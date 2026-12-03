extends RefCounted
## The land beyond the garden walls: open meadow in front, lane and dry-stone walls climbing the hill, woods at the sides and back.

var gd
var t              # terrain
var fol
var rng: RandomNumberGenerator
const WALL_H := 1.05
const DIRT := Color(1.0, 0.82, 0.56)


func setup(garden) -> void:
	gd = garden
	t = garden.terrain
	fol = garden.fol
	rng = garden.rng


func build_near() -> void:
	_lane()
	_track()
	_lane_walls()
	_field_walls()
	_fence()
	_verge()
	_farm(t.at(55.0, 192.0))
	_front_trees()


func _ribbon(a: Vector3, b: Vector3, a2: Vector3, b2: Vector3) -> void:
	gd.g.quad_facing("ground_dirt", a, b, b2, a2, Vector3.UP, DIRT)


func _lane() -> void:
	var z := 26.3
	var step := 1.5
	while z < 430.0:
		var z2 := z + step
		var x: float = t.lane_x(z)
		var x2: float = t.lane_x(z2)
		var w: float = t.LANE_W
		_ribbon(_p(x - w, z), _p(x + w, z), _p(x - w * 0.98, z2) + Vector3(x2 - x, 0, 0), _p(x + w * 0.98, z2) + Vector3(x2 - x, 0, 0))
		z = z2


func _p(x: float, z: float) -> Vector3:
	return Vector3(x, t.H(x, z) + 0.05, z)


func _track() -> void:
	var x := -238.0
	var step := 1.5
	while x < 0.0:
		var x2 := x + step
		var z0: float = t.track_z(x)
		var z1: float = t.track_z(x2)
		var w: float = t.TRACK_W
		gd.g.quad_facing("ground_dirt", _p(x, z0 - w), _p(x, z0 + w), _p(x2, z1 + w), _p(x2, z1 - w), Vector3.UP, DIRT)
		x = x2


## Walled line through (x, z) points. Stones on top only where you can walk up to them.
func dry_wall(pts: Array, detail: bool, gap_every: float = 0.0) -> void:
	var seg := 1.25 if detail else 3.2
	var walked := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var L := a.distance_to(b)
		var n := maxi(int(L / seg), 1)
		var dir := (b - a) / L
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
		for k in n:
			var c := a.lerp(b, (k + 0.5) / n)
			var sl := L / n
			walked += sl
			if gap_every > 0.0 and fmod(walked, gap_every) < 3.0:
				continue
			var y: float = t.H(c.x, c.y)
			gd.g.box("stone_garden", Vector3(c.x, y + WALL_H * 0.5 - 0.2, c.y), Vector3(0.62, WALL_H + 0.4, sl * 1.05), Color.WHITE, basis, false, 63 - 8)
			if detail:
				for s in int(sl / 0.2):
					var hh := rng.randf_range(0.14, 0.24)
					var off := (float(s) + 0.5) / int(sl / 0.2) - 0.5
					var q := c + dir * off * sl
					var qy: float = t.H(q.x, q.y)
					gd.g.box("matte", Vector3(q.x, qy + WALL_H + hh * 0.5, q.y), Vector3(0.56, hh, 0.17), Color(0.52, 0.49, 0.38) * rng.randf_range(0.85, 1.12), basis * Basis(Vector3.FORWARD, rng.randf_range(-0.14, 0.14)))
				gd.g.collider(Vector3(c.x, y + 1.0, c.y), Vector3(0.7, 3.0, sl * 1.05), basis)
			elif t.at(c.x, c.y).x > t.X0 + t.LIMIT and c.x < t.X1 - t.LIMIT and c.y > t.Z0 + t.LIMIT and c.y < t.Z1 - t.LIMIT:
				gd.g.collider(Vector3(c.x, y + 1.0, c.y), Vector3(0.7, 3.0, sl * 1.05), basis)


func _lane_walls() -> void:
	var pts := []
	var z := 33.0
	while z <= 118.0:
		pts.append(Vector2(t.lane_x(z) - 4.3, z))
		z += 4.0
	# ...then away west along the field boundary
	pts.append(Vector2(t.lane_x(122.0) - 7.0, 128.0))
	pts.append(Vector2(-34.0, _field_z(140.0, -34.0)))
	dry_wall(pts, true, 34.0)


func _field_x(u: float, z: float) -> float:
	return u - 14.0 * sin(z * 0.017)


func _field_z(v: float, x: float) -> float:
	return v - 11.0 * sin(x * 0.013)


func _along_v(v: float, x0: float, x1: float) -> Array:
	var pts := []
	var x := x0
	while x < x1:
		pts.append(Vector2(x, _field_z(v, x)))
		x += 7.0
	pts.append(Vector2(x1, _field_z(v, x1)))
	return pts


func _along_u(u: float, z0: float, z1: float) -> Array:
	var pts := []
	var z := z0
	while z < z1:
		pts.append(Vector2(_field_x(u, z), z))
		z += 7.0
	pts.append(Vector2(_field_x(u, z1), z1))
	return pts


func _field_walls() -> void:
	dry_wall(_along_v(70.0, 16.0, 190.0), true, 46.0)
	dry_wall(_along_v(140.0, -218.0, -34.0), false, 52.0)
	dry_wall(_along_v(140.0, 8.0, 245.0), false, 52.0)
	dry_wall(_along_v(210.0, -218.0, -14.0), false, 52.0)
	dry_wall(_along_v(210.0, 22.0, 262.0), false, 52.0)
	dry_wall(_along_v(280.0, -216.0, 245.0), false, 60.0)
	dry_wall(_along_u(120.0, 72.0, 280.0), false, 60.0)
	dry_wall(_along_u(-120.0, 142.0, 280.0), false, 60.0)
	dry_wall(_along_u(240.0, 140.0, 280.0), false, 60.0)


func _fence() -> void:
	var col := Color(0.42, 0.34, 0.26)
	var z := 38.0
	var prev := Vector3.ZERO
	while z < 132.0:
		var x: float = t.lane_x(z) + 5.0
		var p: Vector3 = t.at(x, z)
		gd.g.rod("wood", p + Vector3(0, -0.1, 0), p + Vector3(0, 1.15, 0), 0.05, 6, col)
		if prev != Vector3.ZERO:
			gd.g.rod("matte", prev + Vector3(0, 1.02, 0), p + Vector3(0, 1.02, 0), 0.008, 3, Color(0.3, 0.3, 0.28))
			gd.g.rod("matte", prev + Vector3(0, 0.62, 0), p + Vector3(0, 0.62, 0), 0.008, 3, Color(0.3, 0.3, 0.28))
		prev = p
		z += 3.2


## Long grass, poppies and buttercups along the lane
func _verge() -> void:
	var cols := [Color(0.92, 0.36, 0.5, 1), Color(0.98, 0.84, 0.28, 1), Color(0.95, 0.3, 0.12, 1), Color(1, 0.97, 0.9, 1)]
	var z := 28.0
	while z < 150.0:
		for side in [-1.0, 1.0]:
			var x: float = t.lane_x(z) + side * (t.LANE_W + rng.randf_range(0.0, 2.2))
			var p: Vector3 = t.at(x, z)
			gd.wh("wh_tall", p, 0.8, 1.3)
			if rng.randf() < 0.3:
				gd.wh("wh_flowers_a" if rng.randf() < 0.5 else "wh_flowers_b", p + Vector3(0, 0, 0.2), 1.0, 1.6, cols[rng.randi() % 4])
		z += 0.32


func _farm(p: Vector3) -> void:
	var g = gd.g
	var walls := Color(0.92, 0.88, 0.76)
	var roof_y := p.y + 5.2
	g.box("stone_dressed", p + Vector3(0, 2.0, 0), Vector3(13.0, 7.0, 6.5), walls, Basis(), false, 63 - 8)
	for ex in [-6.5, 6.5]:
		var gable := PackedVector3Array([Vector3(p.x + ex, roof_y + 0.3, p.z + 3.25), Vector3(p.x + ex, roof_y + 0.3, p.z - 3.25), Vector3(p.x + ex, roof_y + 3.0, p.z)])
		g.prism("stone_dressed", gable, Vector3.RIGHT, 0.1, walls)
	g.quad_facing("roof", Vector3(p.x - 6.9, roof_y + 0.3, p.z + 3.8), Vector3(p.x + 6.9, roof_y + 0.3, p.z + 3.8), Vector3(p.x + 6.9, roof_y + 3.2, p.z), Vector3(p.x - 6.9, roof_y + 3.2, p.z), Vector3(0, 1, 1))
	g.quad_facing("roof", Vector3(p.x - 6.9, roof_y + 0.3, p.z - 3.8), Vector3(p.x + 6.9, roof_y + 0.3, p.z - 3.8), Vector3(p.x + 6.9, roof_y + 3.2, p.z), Vector3(p.x - 6.9, roof_y + 3.2, p.z), Vector3(0, 1, -1))
	g.box("stone_dressed", p + Vector3(-9.8, 1.4, 0.6), Vector3(6.5, 5.4, 4.6), walls.darkened(0.05), Basis(), false, 63 - 8)
	g.box("roof", p + Vector3(-9.8, 4.3, 0.6), Vector3(6.9, 0.5, 5.0), Color.WHITE)
	for wx in [-4.0, -1.3, 1.3, 4.0]:
		g.box("glass_dark", p + Vector3(wx, 3.6, 3.27), Vector3(0.9, 1.2, 0.05), Color.WHITE)
		g.box("glass_dark", p + Vector3(wx, 1.0, 3.27), Vector3(0.9, 1.2, 0.05), Color.WHITE)
	g.collider(p + Vector3(0, 2.0, 0), Vector3(13.0, 7.0, 6.5))
	g.collider(p + Vector3(-9.8, 1.4, 0.6), Vector3(6.5, 5.4, 4.6))
	for tp in [Vector2(40.0, 200.0), Vector2(70.0, 203.0), Vector2(36.0, 186.0)]:
		gd.tree(t.at(tp.x, tp.y), 13.0, 5.0, 0.55, false, "t_leaf_forest")


## In front of the house the view stays open: only a hedge, a few clumps and lone trees, as in the anime.
func _front_trees() -> void:
	# hedge across the right of the meadow
	var x := 24.0
	while x < 66.0:
		var s := rng.randf_range(1.1, 1.8)
		var p: Vector3 = t.at(x, 49.0 + sin(x * 0.2) * 1.5)
		gd.shrub(p + Vector3(0, s * 0.7, 0), Vector3(s * 1.45, s, s * 1.45), Color(0.15, 0.34, 0.15), int(26 * s), "t_shrub_far")
		x += s * 1.6
	# lone tree and bushes on the rise
	gd.tree(t.at(27.0, 78.0), 11.0, 4.8, 0.75)
	gd.shrub(t.at(13.0, 100.0) + Vector3(0, 2.2, 0), Vector3(4.2, 3.2, 3.4), Color(0.17, 0.38, 0.17), 170, "t_shrub_far")
	gd.shrub(t.at(17.0, 96.0) + Vector3(0, 1.5, 0), Vector3(2.6, 2.1, 2.4), Color(0.2, 0.42, 0.17), 90, "t_shrub_far")
	gd.shrub(t.at(-30.0, 94.0) + Vector3(0, 1.3, 0), Vector3(2.5, 1.8, 2.2), Color(0.25, 0.44, 0.16), 60, "t_shrub_far")
	# group of firs beside the lane, behind the fence
	for fp in [Vector3(16.0, 11.5, 2.5), Vector3(22.0, 15.0, 3.2), Vector3(27.5, 10.5, 2.4)]:
		gd.conifer(t.at(t.lane_x(60.0) + fp.x, 60.0 + fp.x * 0.4), fp.y, fp.z, 0.9)
	# columns of dark cypress away to the right
	for cp in [Vector3(82.0, 128.0, 17.0), Vector3(88.0, 123.0, 21.0), Vector3(93.5, 129.0, 13.0)]:
		gd.conifer(t.at(cp.x, cp.y), cp.z, cp.z * 0.13, 0.7, "t_fir")
	# clumps of broadleaf out to the left, framing the gap towards the hills
	for cl in [Vector2(-62, 100), Vector2(-74, 112), Vector2(-52, 118), Vector2(-92, 96), Vector2(-112, 106), Vector2(-128, 122)]:
		gd.tree(t.at(cl.x, cl.y), rng.randf_range(13, 19), rng.randf_range(5.0, 7.5), 0.55, false, "t_leaf_forest", _tint())


func _tint() -> Color:
	var r := rng.randf()
	if r < 0.28:
		return Color(1.08, 1.06, 0.82)
	if r < 0.55:
		return Color(0.9, 0.98, 1.04)
	return Color(1, 1, 1)


func _open(x: float, z: float) -> bool:
	if z > 16.0 and absf(x - 12.0) < 42.0 + (z - 16.0) * 1.3:
		return true
	if x > 14.0 and x < 66.0 and z > -24.0 and z < 32.0:
		return true
	if x > -24.0 and x < 22.0 and z > -24.0 and z < 32.0:
		return true
	return t.on_path(x, z, 5.0) or absf(z - t.track_z(clampf(x, -239.0, 0.0))) < 5.0 and x < 0.0


## Runs in the non-shadow forest batch.
func build_far() -> void:
	# woods at the sides and behind the house
	for i in 260:
		var a := rng.randf() * TAU
		var d := rng.randf_range(32.0, 130.0)
		var p := Vector2(cos(a) * d + 8.0, sin(a) * d + 2.0)
		if _open(p.x, p.y):
			continue
		var pos: Vector3 = t.at(p.x, p.y)
		if rng.randf() < 0.24 and (p.x < -20.0 or p.y < -30.0):
			gd.conifer(pos, rng.randf_range(15.0, 25.0), rng.randf_range(3.0, 4.4), 0.6, "t_fir")
		else:
			gd.tree(pos, rng.randf_range(13.0, 23.0), rng.randf_range(4.8, 8.2), 0.55, false, "t_leaf_forest", _tint())
	for i in 300:
		var a2 := rng.randf() * TAU
		var d2 := rng.randf_range(130.0, 250.0)
		var p2 := Vector2(cos(a2) * d2 + 8.0, sin(a2) * d2 + 2.0)
		if _open(p2.x, p2.y):
			continue
		var pos2: Vector3 = t.at(p2.x, p2.y)
		if rng.randf() < 0.22:
			gd.conifer(pos2, rng.randf_range(17.0, 27.0), rng.randf_range(3.5, 5.0), 0.2, "t_fir_far")
		else:
			gd.tree(pos2, rng.randf_range(15.0, 25.0), rng.randf_range(6.0, 9.5), 0.22, false, "t_far", _tint())
	# the tall wood rising behind the house
	for i in 95:
		var bx := rng.randf_range(-44.0, 80.0)
		var bz := rng.randf_range(-74.0, -27.0)
		if rng.randf() < 0.18:
			gd.conifer(t.at(bx, bz), rng.randf_range(24.0, 33.0), rng.randf_range(3.8, 5.2), 0.6, "t_fir")
		else:
			gd.tree(t.at(bx, bz), rng.randf_range(20.0, 30.0), rng.randf_range(7.0, 10.5), 0.55, false, "t_leaf_forest", _tint())
	_tree_lines()
	# bushes at the wood's edge
	for i in 70:
		var a3 := rng.randf() * TAU
		var d3 := rng.randf_range(30.0, 70.0)
		var p3 := Vector2(cos(a3) * d3 + 8.0, sin(a3) * d3 + 2.0)
		if _open(p3.x, p3.y):
			continue
		var s := rng.randf_range(1.0, 2.2)
		gd.shrub(t.at(p3.x, p3.y) + Vector3(0, s * 0.6, 0), Vector3(s * 1.3, s, s * 1.3), Color(0.22, 0.4, 0.15), int(s * 22), "t_shrub_far")


## Hazy belts of woodland along the crests that close the horizon.
func _tree_lines() -> void:
	# along the top of the front field, with gaps that let the far hills show
	var x := -250.0
	while x < 290.0:
		var clump := rng.randi_range(3, 8)
		for i in clump:
			var px := x + i * rng.randf_range(7.0, 11.0)
			var pz := 262.0 + sin(px * 0.021) * 26.0 + rng.randf_range(-7.0, 7.0)
			if rng.randf() < 0.14:
				gd.conifer(t.at(px, pz), rng.randf_range(20.0, 28.0), rng.randf_range(3.6, 5.0), 0.2, "t_fir_far")
			else:
				gd.tree(t.at(px, pz), rng.randf_range(15.0, 23.0), rng.randf_range(6.5, 9.5), 0.2, false, "t_far", _tint())
		x += clump * 9.0 + rng.randf_range(4.0, 46.0)
	# and scattered woods on the far hills all round
	for c in 95:
		var a := rng.randf() * TAU
		var d := rng.randf_range(280.0, 900.0)
		var cx := cos(a) * d + 15.0
		var cz := sin(a) * d + 10.0
		for i in rng.randi_range(4, 11):
			var px2 := cx + rng.randf_range(-48.0, 48.0)
			var pz2 := cz + rng.randf_range(-30.0, 30.0)
			gd.tree(t.at(px2, pz2), rng.randf_range(18.0, 28.0), rng.randf_range(9.0, 14.0), 0.0, false, "t_far", _tint())
