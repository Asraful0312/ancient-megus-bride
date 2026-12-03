extends RefCounted
## Collects foliage instances (leaf cards, ivy, grass, flowers) and builds MultiMeshes.

const LEAF := "res://shaders/leaf.gdshader"
const GRASS := "res://shaders/grass.gdshader"
const FLOWER := "res://shaders/flower.gdshader"

var data: Dictionary = {}   # kind -> PackedFloat32Array (20 floats per instance)
var counts: Dictionary = {}
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 7711


## xf: instance transform. col: tint. nrm: world volume normal for shading (zero = use card normal). shade: 0..1
func add(kind: String, xf: Transform3D, col: Color, nrm: Vector3 = Vector3.ZERO, shade: float = 1.0) -> void:
	if not data.has(kind):
		data[kind] = PackedFloat32Array()
		counts[kind] = 0
	var a: PackedFloat32Array = data[kind]
	var b := xf.basis
	var o := xf.origin
	a.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z,
		col.r, col.g, col.b, col.a, nrm.x, nrm.y, nrm.z, shade])
	data[kind] = a
	counts[kind] += 1


## A card at `pos` facing roughly `facing`, random roll, given size.
func card(kind: String, pos: Vector3, facing: Vector3, size: float, col: Color, nrm: Vector3 = Vector3.ZERO, shade: float = 1.0, jitter: float = 0.6) -> void:
	var f := (facing.normalized() + Vector3(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter))).normalized()
	if f.length_squared() < 0.01:
		f = Vector3.FORWARD
	var up := Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(f).normalized()
	var y := f.cross(x).normalized()
	var roll := rng.randf_range(-PI, PI)
	var basis := Basis(x, y, f).rotated(f, roll).scaled(Vector3(size, size, size))
	add(kind, Transform3D(basis, pos), col, nrm, shade)


func _leaf_mat(mode: int, wind: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(LEAF)
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("wind_strength", wind)
	return m


func _quad(origin_bottom: bool) -> ArrayMesh:
	var y0 := 0.0 if origin_bottom else -0.5
	var y1 := 1.0 if origin_bottom else 0.5
	var v := PackedVector3Array([Vector3(-0.5, y0, 0), Vector3(0.5, y0, 0), Vector3(0.5, y1, 0), Vector3(-0.5, y1, 0)])
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var n := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var idx := PackedInt32Array([0, 2, 1, 0, 3, 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Clump of 3 tapered grass blades, 1 unit tall.
func _grass_mesh(segs: int = 2) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for b in 3:
		var ang := TAU * b / 3.0 + 0.4
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x)
		var off := dir * 0.08
		var lean := dir * 0.25
		var base := v.size()
		for s in segs + 1:
			var t := float(s) / segs
			var w := 0.035 * (1.0 - t * 0.92)
			var c := off + lean * t * t + Vector3(0, t, 0)
			v.append(c - side * w)
			v.append(c + side * w)
			uv.append(Vector2(0, t))
			uv.append(Vector2(1, t))
			n.append(Vector3.UP)
			n.append(Vector3.UP)
		for s in segs:
			var i := base + s * 2
			idx.append_array([i, i + 2, i + 1, i + 1, i + 2, i + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


const WH_GRASS := "res://shaders/wh_grass.gdshader"
const WH_MESHES := {
	"wh_lush": "grass_lush", "wh_lush_lod": "grass_lush_lod", "wh_short": "grass_short",
	"wh_tall": "grass_tall", "wh_flowers_a": "flowers_a", "wh_flowers_b": "flowers_b",
}
var _wh_grass_mat: ShaderMaterial
var _wh_flower_mat: ShaderMaterial


## Grass / flower clumps from the Driftholm project (anime meadow shader, wind, player push).
func _wh_mesh(kind: String) -> Mesh:
	if _wh_grass_mat == null:
		_wh_grass_mat = ShaderMaterial.new()
		_wh_grass_mat.shader = load(WH_GRASS)
		_wh_flower_mat = ShaderMaterial.new()
		_wh_flower_mat.shader = load(WH_GRASS)
		_wh_flower_mat.set_shader_parameter("use_instance_color", true)
	var scene: Node = load("res://assets/foliage/%s.glb" % WH_MESHES[kind]).instantiate()
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = mi.mesh.duplicate()
	scene.free()
	var flower := kind.begins_with("wh_flowers")
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, _wh_flower_mat if flower else _wh_grass_mat)
	return mesh


## Anime tree cards. kind -> [shader mode, sway]
const TREE_KINDS := {"t_leaf": [0, 1.0], "t_leaf_forest": [0, 0.5], "t_far": [5, 0.0], "t_shrub": [4, 0.7], "t_shrub_far": [4, 0.3],
	"t_fir": [2, 0.5], "t_fir_far": [2, 0.0], "t_bloom": [6, 0.7]}
const FIR_PALETTE := [Color(0.045, 0.165, 0.175), Color(0.075, 0.27, 0.235), Color(0.15, 0.40, 0.27), Color(0.32, 0.56, 0.30), Color(0.52, 0.70, 0.36)]


func _tree_mat(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/tree_leaf.gdshader")
	m.set_shader_parameter("mode", TREE_KINDS[kind][0])
	m.set_shader_parameter("sway", TREE_KINDS[kind][1])
	m.set_shader_parameter("atlas", load("res://assets/foliage/tree_atlas.png"))
	if kind.begins_with("t_fir"):
		for i in 5:
			m.set_shader_parameter("c%d" % i, FIR_PALETTE[i])
	return m


var _mesh_cache: Dictionary = {}


## Shared mesh for streamed grass, so each new chunk does not load its own copy.
func shared_mesh(kind: String) -> Mesh:
	if not _mesh_cache.has(kind):
		_mesh_cache[kind] = _mesh_for(kind)
	return _mesh_cache[kind]


func _mesh_for(kind: String) -> Mesh:
	if WH_MESHES.has(kind):
		return _wh_mesh(kind)
	if TREE_KINDS.has(kind):
		var card := _quad(false)
		card.surface_set_material(0, _tree_mat(kind))
		return card
	var mesh: ArrayMesh
	var mat: Material
	match kind:
		"leaf":
			mesh = _quad(false)
			mat = _leaf_mat(0)
		"leaf_far", "leaf_forest":
			mesh = _quad(false)
			mat = _leaf_mat(0, 0.4)
		"shrub", "shrub_far":
			mesh = _quad(false)
			mat = _leaf_mat(4, 0.5)
		"ivy":
			mesh = _quad(false)
			mat = _leaf_mat(1, 0.25)
		"conifer", "conifer_far":
			mesh = _quad(false)
			mat = _leaf_mat(2, 0.4)
		"frond":
			mesh = _quad(true)
			mat = _leaf_mat(3, 0.6)
		"grass", "grass_tall":
			mesh = _grass_mesh(1 if kind == "grass" else 2)
			var gm := ShaderMaterial.new()
			gm.shader = load(GRASS)
			if kind == "grass":
				gm.set_shader_parameter("root_col", Color(0.20, 0.36, 0.10))
				gm.set_shader_parameter("tip_col", Color(0.42, 0.62, 0.20))
			if kind == "grass_tall":
				gm.set_shader_parameter("root_col", Color(0.22, 0.32, 0.10))
				gm.set_shader_parameter("tip_col", Color(0.66, 0.74, 0.36))
			mat = gm
		"flower":
			mesh = _quad(true)
			var fm := ShaderMaterial.new()
			fm.shader = load(FLOWER)
			mat = fm
		_:
			mesh = _quad(false)
			mat = _leaf_mat(0)
	mesh.surface_set_material(0, mat)
	return mesh


const CHUNK := {"grass": 10.0, "grass_tall": 12.0, "flower": 12.0, "wh_lush": 10.0, "wh_short": 10.0, "wh_lush_lod": 16.0,
	"wh_tall": 12.0, "wh_flowers_a": 12.0, "wh_flowers_b": 12.0, "t_leaf_forest": 36.0, "t_fir_far": 60.0, "t_shrub_far": 40.0, "t_far": 90.0}
const VIS_END := {"grass": 32.0, "grass_tall": 55.0, "flower": 45.0, "ivy": 90.0, "shrub": 80.0,
	"wh_lush": 30.0, "wh_short": 26.0, "wh_lush_lod": 75.0, "wh_tall": 60.0, "wh_flowers_a": 50.0, "wh_flowers_b": 50.0}
const VIS_BEGIN := {"wh_lush_lod": 28.0}
const NO_SHADOW_KINDS := ["grass", "grass_tall", "flower", "leaf_far", "leaf_forest", "conifer_far", "shrub_far",
	"t_leaf_forest", "t_far", "t_shrub_far", "t_fir_far",
	"wh_lush", "wh_lush_lod", "wh_short", "wh_tall", "wh_flowers_a", "wh_flowers_b"]
const ANIME_BASE := Vector3(0.2, 0.47, 0.18)
const LOD_RANGE := {"t_leaf": 30.0, "t_leaf_forest": 40.0, "t_shrub": 20.0, "t_fir": 32.0}
const LOD_KEEP := 3
const LOD_GROW := 1.55


func build(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Foliage"
	parent.add_child(root)
	for kind in data.keys():
		var cnt: int = counts[kind]
		if cnt == 0:
			continue
		var src: PackedFloat32Array = data[kind]
		var cell: float = CHUNK.get(kind, 24.0)
		# bucket instances into spatial chunks so the renderer can frustum / distance cull them
		var buckets := {}
		for i in cnt:
			var o := i * 20
			var key := Vector2i(floori(src[o + 3] / cell), floori(src[o + 11] / cell))
			if not buckets.has(key):
				buckets[key] = PackedFloat32Array()
			var b: PackedFloat32Array = buckets[key]
			b.append_array(src.slice(o, o + 20))
			buckets[key] = b
		var mesh := _mesh_for(kind)
		for key in buckets.keys():
			var buf: PackedFloat32Array = buckets[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = mesh
			mm.instance_count = buf.size() / 20
			mm.buffer = buf
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%d_%d" % [kind, key.x, key.y]
			mmi.multimesh = mm
			if kind in NO_SHADOW_KINDS:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if VIS_END.has(kind):
				mmi.visibility_range_end = VIS_END[kind]
				mmi.visibility_range_end_margin = 4.0
			if VIS_BEGIN.has(kind):
				mmi.visibility_range_begin = VIS_BEGIN[kind]
				mmi.visibility_range_begin_margin = 3.0
			if WH_MESHES.has(kind):
				mmi.set_instance_shader_parameter(&"anime", 1.0)
				mmi.set_instance_shader_parameter(&"anime_base", ANIME_BASE)
			mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			root.add_child(mmi)
			if LOD_RANGE.has(kind):
				_add_lod(root, mmi, kind, buf, mesh)


## Trees: the full set of cards close up. From further away, and in the sun's shadow pass, a third of the cards drawn larger.
func _add_lod(root: Node3D, full: MultiMeshInstance3D, kind: String, buf: PackedFloat32Array, mesh: Mesh) -> void:
	var count := buf.size() / 20
	var lod := PackedFloat32Array()
	lod.resize((count / LOD_KEEP + 1) * 20)
	var n := 0
	for i in range(0, count, LOD_KEEP):
		var o := i * 20
		for k in 20:
			lod[n * 20 + k] = buf[o + k]
		for c in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
			lod[n * 20 + c] *= LOD_GROW
		n += 1
	lod.resize(n * 20)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	mm.buffer = lod
	var range_m: float = LOD_RANGE[kind]
	full.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	full.visibility_range_end = range_m
	full.visibility_range_end_margin = 3.0
	var far := MultiMeshInstance3D.new()
	far.name = str(full.name) + "_lod"
	far.multimesh = mm
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.visibility_range_begin = range_m - 3.0
	far.visibility_range_begin_margin = 3.0
	far.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(far)
	if not (kind in NO_SHADOW_KINDS):
		var sh := MultiMeshInstance3D.new()
		sh.name = str(full.name) + "_shadow"
		sh.multimesh = mm
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		root.add_child(sh)
