extends RefCounted
## The rolling countryside: height field, visible ground, collision, and the course of the lane and the footpath.

const Mats = preload("res://scripts/mats.gd")

const CELL := 2.0
const NC := 256              # cells per side of the walkable grid
const X0 := -236.0
const Z0 := -216.0
const X1 := X0 + CELL * NC
const Z1 := Z0 + CELL * NC
const LIMIT := 14.0          # invisible edge of the world, this far inside the grid
const TILE := 32
const FAR_EXTENT := 1700.0
const FAR_CELL := 42.5
# the house, its garden and the side garden sit on level ground
const FLAT_X0 := -26.0
const FLAT_X1 := 68.0
const FLAT_Z0 := -30.0
const FLAT_Z1 := 37.0

# (z, x) keypoints: the lane leaves the garden gate and climbs away over the hill
const LANE_KEYS := [Vector2(26, 0.55), Vector2(44, 0.55), Vector2(62, 3.5), Vector2(82, -1.5), Vector2(102, -13.0), Vector2(124, -17.0),
	Vector2(146, -8.0), Vector2(170, 4.0), Vector2(200, 8.0), Vector2(240, -2.0), Vector2(300, -22.0), Vector2(420, -40.0), Vector2(800, -60.0)]
# (x, z) keypoints: the footpath that branches off to the west
const TRACK_KEYS := [Vector2(-240, 62), Vector2(-190, 54), Vector2(-140, 60), Vector2(-95, 47), Vector2(-52, 49), Vector2(-22, 37), Vector2(0, 33)]
const LANE_W := 1.75
const TRACK_W := 1.15

var heights := PackedFloat32Array()
var lane_tab := PackedFloat32Array()
var track_tab := PackedFloat32Array()
var _n_roll := FastNoiseLite.new()
var _n_fine := FastNoiseLite.new()
var _n_far := FastNoiseLite.new()


func _init() -> void:
	for n: FastNoiseLite in [_n_roll, _n_fine, _n_far]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
	_n_roll.seed = 91
	_n_roll.frequency = 0.0062
	_n_fine.seed = 17
	_n_fine.frequency = 0.021
	_n_far.seed = 305
	_n_far.frequency = 0.0021
	lane_tab = _tabulate(LANE_KEYS, 26.0, 800.0)
	track_tab = _tabulate(TRACK_KEYS, -240.0, 0.0)
	_fill()


## Catmull-Rom through the keypoints, stored once per metre.
static func _tabulate(keys: Array, a: float, b: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var seg := 0
	var t := a
	while t <= b + 0.001:
		while seg < keys.size() - 2 and t > keys[seg + 1].x:
			seg += 1
		var p0: Vector2 = keys[maxi(seg - 1, 0)]
		var p1: Vector2 = keys[seg]
		var p2: Vector2 = keys[seg + 1]
		var p3: Vector2 = keys[mini(seg + 2, keys.size() - 1)]
		var f := clampf((t - p1.x) / (p2.x - p1.x), 0.0, 1.0)
		var m1 := (p2.y - p0.y) / maxf(p2.x - p0.x, 0.01) * (p2.x - p1.x)
		var m2 := (p3.y - p1.y) / maxf(p3.x - p1.x, 0.01) * (p2.x - p1.x)
		out.append(((2 * f * f * f - 3 * f * f + 1) * p1.y + (f * f * f - 2 * f * f + f) * m1 + (-2 * f * f * f + 3 * f * f) * p2.y + (f * f * f - f * f) * m2))
		t += 1.0
	return out


func lane_x(z: float) -> float:
	var i := clampf(z - 26.0, 0.0, 773.0)
	var k := int(i)
	return lerpf(lane_tab[k], lane_tab[k + 1], i - k)


func track_z(x: float) -> float:
	var i := clampf(x + 240.0, 0.0, 239.0)
	var k := int(i)
	return lerpf(track_tab[k], track_tab[k + 1], i - k)


func on_path(x: float, z: float, margin: float = 0.0) -> bool:
	if z > 26.0 and absf(x - lane_x(z)) < LANE_W + margin:
		return true
	return x < 0.0 and x > -240.0 and absf(z - track_z(x)) < TRACK_W + margin


static func _smooth(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func raw_height(x: float, z: float) -> float:
	var dx := maxf(maxf(FLAT_X0 - x, x - FLAT_X1), 0.0)
	var dz := maxf(maxf(FLAT_Z0 - z, z - FLAT_Z1), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	if d <= 0.0:
		return 0.0
	var k := _smooth(0.0, 48.0, d)
	var h := (1.6 + _n_roll.get_noise_2d(x, z) * 5.5 + _n_fine.get_noise_2d(x, z) * 0.9) * k
	# woodland slopes behind and beside the house, a soft crest out front that the lane climbs
	h += _smooth(-34.0, -170.0, z) * 13.0
	h += _smooth(-30.0, -190.0, x) * 6.0 + _smooth(72.0, 240.0, x) * 7.0
	h += _smooth(70.0, 165.0, z) * (1.0 - _smooth(190.0, 330.0, z) * 0.55) * 8.0
	# the far hills close the horizon
	var r := Vector2(x - 15.0, z - 10.0).length()
	h += _smooth(230.0, 1250.0, r) * (46.0 + 48.0 * _n_far.get_noise_2d(x, z))
	return h


func _fill() -> void:
	var n := NC + 1
	heights.resize(n * n)
	var i := 0
	for j in n:
		var z := Z0 + j * CELL
		for ix in n:
			heights[i] = raw_height(X0 + ix * CELL, z)
			i += 1


## Ground height anywhere in the world.
func H(x: float, z: float) -> float:
	var fx := (x - X0) / CELL
	var fz := (z - Z0) / CELL
	if fx < 0.0 or fz < 0.0 or fx >= NC or fz >= NC:
		return raw_height(x, z)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var w := NC + 1
	var a := iz * w + ix
	var h0 := heights[a] + (heights[a + 1] - heights[a]) * tx
	var h1 := heights[a + w] + (heights[a + w + 1] - heights[a + w]) * tx
	return h0 + (h1 - h0) * tz


func at(x: float, z: float) -> Vector3:
	return Vector3(x, H(x, z), z)


func build(root: Node3D) -> void:
	var node := Node3D.new()
	node.name = "Terrain"
	root.add_child(node)
	var mat := Mats.get_mat("ground_meadow")
	for tj in range(0, NC, TILE):
		for ti in range(0, NC, TILE):
			_tile(node, mat, ti, tj)
	_far_ring(node, mat)
	_physics(root)


func _tile(node: Node3D, mat: Material, ti: int, tj: int) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var w := NC + 1
	var cnt := TILE + 1
	v.resize(cnt * cnt)
	n.resize(cnt * cnt)
	var k := 0
	for j in cnt:
		var gz := tj + j
		for i in cnt:
			var gx := ti + i
			v[k] = Vector3(X0 + gx * CELL, heights[gz * w + gx], Z0 + gz * CELL)
			var hl := heights[gz * w + maxi(gx - 1, 0)]
			var hr := heights[gz * w + mini(gx + 1, NC)]
			var hd := heights[maxi(gz - 1, 0) * w + gx]
			var hu := heights[mini(gz + 1, NC) * w + gx]
			n[k] = Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
			k += 1
	for j in TILE:
		for i in TILE:
			var a := j * cnt + i
			idx.append_array([a, a + 1, a + cnt, a + 1, a + cnt + 1, a + cnt])
	_mesh(node, mat, v, n, idx, "tile_%d_%d" % [ti, tj])


## Coarse ground out to the horizon. It tucks under the walkable grid so the two can never show a gap.
func _far_ring(node: Node3D, mat: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var cnt := int(FAR_EXTENT * 2.0 / FAR_CELL) + 1
	for j in cnt:
		var z := -FAR_EXTENT + j * FAR_CELL
		for i in cnt:
			var x := -FAR_EXTENT + i * FAR_CELL
			var y := raw_height(x, z)
			if x > X0 + FAR_CELL and x < X1 - FAR_CELL and z > Z0 + FAR_CELL and z < Z1 - FAR_CELL:
				y -= 5.0
			v.append(Vector3(x, y, z))
			var dx := raw_height(x + 8.0, z) - raw_height(x - 8.0, z)
			var dz := raw_height(x, z + 8.0) - raw_height(x, z - 8.0)
			n.append(Vector3(-dx, 16.0, -dz).normalized())
	for j in cnt - 1:
		for i in cnt - 1:
			var a := j * cnt + i
			idx.append_array([a, a + 1, a + cnt, a + 1, a + cnt + 1, a + cnt])
	_mesh(node, mat, v, n, idx, "far_ring")


func _mesh(node: Node3D, mat: Material, v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, nm: String) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED if nm == "far_ring" else GeometryInstance3D.GI_MODE_STATIC
	node.add_child(mi)


func _physics(root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	root.add_child(body)
	# 1 m samples, filled in from the 2 m grid
	var size := NC * 2 + 1
	var w := NC + 1
	var data := PackedFloat32Array()
	data.resize(size * size)
	var i := 0
	for sj in size:
		var j0 := sj >> 1
		var fj := sj & 1
		for si in size:
			var i0 := si >> 1
			var fi := si & 1
			var a := j0 * w + i0
			var h := heights[a]
			if fi == 1 and fj == 0:
				h = (h + heights[a + 1]) * 0.5
			elif fi == 0 and fj == 1:
				h = (h + heights[a + w]) * 0.5
			elif fi == 1 and fj == 1:
				h = (h + heights[a + 1] + heights[a + w] + heights[a + w + 1]) * 0.25
			data[i] = h
			i += 1
	var shape := HeightMapShape3D.new()
	shape.map_width = size
	shape.map_depth = size
	shape.map_data = data
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3((X0 + X1) * 0.5, 0, (Z0 + Z1) * 0.5)
	body.add_child(cs)
	# edge of the world
	var a0 := X0 + LIMIT
	var a1 := X1 - LIMIT
	var b0 := Z0 + LIMIT
	var b1 := Z1 - LIMIT
	for wall in [[Vector3((a0 + a1) * 0.5, 40, b0), Vector3(a1 - a0, 160, 1)], [Vector3((a0 + a1) * 0.5, 40, b1), Vector3(a1 - a0, 160, 1)],
			[Vector3(a0, 40, (b0 + b1) * 0.5), Vector3(1, 160, b1 - b0)], [Vector3(a1, 40, (b0 + b1) * 0.5), Vector3(1, 160, b1 - b0)]]:
		var ws := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = wall[1]
		ws.shape = bs
		ws.position = wall[0]
		body.add_child(ws)
