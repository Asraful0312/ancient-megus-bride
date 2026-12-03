extends RefCounted
## The garden around Elias' house and the surrounding English woodland.

const Geo = preload("res://scripts/geo.gd")
const F = preload("res://scripts/furniture.gd")
const Terrain = preload("res://scripts/terrain.gd")
const SideGarden = preload("res://scripts/side_garden.gd")
const Landscape = preload("res://scripts/landscape.gd")

var terrain
var g: Geo
var fol
var rng := RandomNumberGenerator.new()
var root: Node3D

const WALL_H := 1.15
const GX0 := -18.0
const GX1 := 18.0
const GZ0 := -18.0
const GZ1 := 26.0

# rectangles (x0, z0, x1, z1) that are paved / built — no grass there
var blocked: Array = []
var lawns: Array = []
var paved: Array = []              # [Rect2, sound name] for footsteps; later entries win
var beds: Array = []


func build(parent: Node3D, foliage) -> void:
	rng.seed = 2024
	fol = foliage
	g = Geo.new()
	g.chunk = 16.0
	g.shadow_proxy_cell = 22.0
	g.chunk_y = 0.0
	root = Node3D.new()
	root.name = "Garden"
	parent.add_child(root)
	terrain = Terrain.new()
	terrain.build(root)
	root.set_meta("terrain", terrain)
	_ground()
	_paths()
	_walls()
	_fence()
	_beds()
	_garden_props()
	SideGarden.new().build(self)
	var land = Landscape.new()
	land.setup(self)
	land.build_near()
	_trees()
	_grass()
	g.build(root, "GardenGeo")
	# background woodland: its own mesh batch without shadow casting (keeps the shadow pass cheap)
	g = Geo.new()
	g.chunk = 60.0
	g.chunk_y = 0.0
	land.build_far()
	var fnode := g.build(root, "ForestGeo")
	for c in fnode.get_children():
		if c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _blk(x0: float, z0: float, x1: float, z1: float) -> void:
	blocked.append(Rect2(x0, z0, x1 - x0, z1 - z0))


## Footstep sound for a point outdoors.
func surface_at(x: float, z: float) -> String:
	for i in range(paved.size() - 1, -1, -1):
		if (paved[i][0] as Rect2).has_point(Vector2(x, z)):
			return paved[i][1]
	if z > 26.0 and absf(x - terrain.lane_x(z)) < terrain.LANE_W + 0.1:
		return "gravel"
	if x < 0.0 and x > -240.0 and absf(z - terrain.track_z(x)) < terrain.TRACK_W + 0.1:
		return "dirt"
	if _is_bed(x, z):
		return "dirt"
	return "grass"


func _is_bed(x: float, z: float) -> bool:
	for r in beds:
		if (r as Rect2).has_point(Vector2(x, z)):
			return true
	return false


func _is_blocked(x: float, z: float, margin: float = 0.0) -> bool:
	for r in blocked:
		var rr: Rect2 = r
		if x > rr.position.x - margin and x < rr.end.x + margin and z > rr.position.y - margin and z < rr.end.y + margin:
			return true
	return false


func _ground() -> void:
	# house footprint
	_blk(-8.4, -8.4, 8.4, 0.6)
	_blk(-8.4, 0.6, -0.7, 2.6)
	_blk(-0.6, -11.1, 7.6, -7.2)


func _flag(x0: float, z0: float, x1: float, z1: float) -> void:
	g.aabb("flagstone", Vector3(x0, -0.05, z0), Vector3(x1, 0.03, z1), Color.WHITE, false, 63 - 8)
	_blk(x0, z0, x1, z1)
	paved.append([Rect2(x0, z0, x1 - x0, z1 - z0), "stone"])


func _gravel(x0: float, z0: float, x1: float, z1: float) -> void:
	g.aabb("ground_dirt", Vector3(x0, -0.05, z0), Vector3(x1, 0.012, z1), Color.WHITE, false, 4)
	_blk(x0, z0, x1, z1)
	paved.append([Rect2(x0, z0, x1 - x0, z1 - z0), "gravel"])


func _paths() -> void:
	# terrace along the facade
	_flag(-0.75, 1.1, 9.5, 3.1)
	_flag(-9.5, 3.1, -0.15, 4.8)
	_flag(-7.0, 2.55, -5.6, 3.1)
	_flag(-3.6, 2.55, -2.2, 3.1)
	_flag(-0.15, 0.25, 1.25, 1.1)
	# main path to the gate, cross path and side path to the rose arch
	_flag(-0.15, 3.1, 1.25, GZ1 + 0.3)
	_flag(GX0 + 0.5, 11.0, GX1 - 0.5, 12.2)
	_flag(9.5, 1.2, GX1 + 0.3, 2.6)
	# gravel round the house to the back garden
	_gravel(-10.6, -12.6, -9.1, 3.1)
	_gravel(-10.6, -13.0, 10.6, -11.5)
	_gravel(9.1, -12.6, 10.6, 2.8)
	_gravel(-7.2, -11.5, -6.0, -8.3)
	_gravel(-1.4, -9.8, -0.5, -8.8)
	lawns = [Rect2(-17.5, 2.8, 17.35, 8.2), Rect2(1.25, 2.8, 16.25, 8.2), Rect2(-16.2, 12.2, 16.05, 12.2), Rect2(1.25, 12.2, 14.95, 12.2),
		Rect2(18.4, -17.6, 41.2, 43.2)]


func _wall_seg(a: Vector3, b: Vector3, brick: bool = false) -> void:
	var d := b - a
	var L := d.length()
	var dir := d / L
	var c := (a + b) * 0.5
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.z))
	g.box("brick_dark" if brick else "stone_garden", c + Vector3(0, WALL_H / 2, 0), Vector3(0.55, WALL_H, L), Color.WHITE, basis, true)
	if brick:
		g.box("stone_dressed", c + Vector3(0, WALL_H + 0.05, 0), Vector3(0.66, 0.1, L), Color(0.62, 0.58, 0.52), basis)
	else:
		# rough coping of upright stones
		var n := int(L / 0.16)
		for k in n:
			var p := a + dir * (L * (k + 0.5) / n)
			var hh := rng.randf_range(0.14, 0.22)
			g.box("matte", p + Vector3(0, WALL_H + hh / 2, 0), Vector3(0.5, hh, 0.13), Color(0.50, 0.47, 0.37) * rng.randf_range(0.85, 1.12), basis * Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)))
	if dir.x == 0.0:
		_blk(a.x - 0.4, minf(a.z, b.z), a.x + 0.4, maxf(a.z, b.z))
	else:
		_blk(minf(a.x, b.x), a.z - 0.4, maxf(a.x, b.x), a.z + 0.4)


func _pier(p: Vector3) -> void:
	g.aabb("brick_dark", p + Vector3(-0.4, 0, -0.4), p + Vector3(0.4, 1.7, 0.4), Color.WHITE, true)
	g.aabb("stone_dressed", p + Vector3(-0.47, 1.7, -0.47), p + Vector3(0.47, 1.8, 0.47), Color(0.62, 0.58, 0.52))
	# dark stone urn on top
	var urn := Color(0.32, 0.31, 0.28)
	g.cyl("matte", Transform3D(Basis.IDENTITY, p + Vector3(0, 1.8, 0)), 0.17, 0.11, 0.12, 14, urn)
	g.ellipsoid("matte", p + Vector3(0, 2.1, 0), Vector3(0.26, 0.23, 0.26), 16, 9, urn)
	g.cyl("matte", Transform3D(Basis.IDENTITY, p + Vector3(0, 2.28, 0)), 0.2, 0.25, 0.08, 14, urn.lightened(0.08))


func _walls() -> void:
	_wall_seg(Vector3(GX0, 0, GZ1), Vector3(-0.8, 0, GZ1), true)
	_wall_seg(Vector3(1.9, 0, GZ1), Vector3(GX1, 0, GZ1), true)
	_wall_seg(Vector3(GX0, 0, GZ0), Vector3(GX0, 0, GZ1))
	_wall_seg(Vector3(GX0, 0, GZ0), Vector3(GX1, 0, GZ0))
	_wall_seg(Vector3(GX1, 0, 14.0), Vector3(GX1, 0, GZ1))
	_pier(Vector3(-0.8, 0, GZ1))
	_pier(Vector3(1.9, 0, GZ1))


func _fence() -> void:
	var fc := Color(0.95, 0.94, 0.88)
	var x := GX1
	var z := GZ0
	while z < 14.0:
		if z > 0.6 and z < 3.2:
			z += 0.2
			continue
		g.box("paint", Vector3(x, 0.55, z), Vector3(0.05, 1.1, 0.09), fc.lerp(Color(0.8, 0.78, 0.7), rng.randf() * 0.3), Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)))
		g.box("paint", Vector3(x, 1.12, z), Vector3(0.05, 0.06, 0.06), fc, Basis(Vector3.RIGHT, 0.785))
		z += 0.2
	for yy in [0.3, 0.85]:
		g.aabb("paint", Vector3(x - 0.07, yy, GZ0), Vector3(x - 0.03, yy + 0.08, 0.6), fc.darkened(0.08), true)
		g.aabb("paint", Vector3(x - 0.07, yy, 3.2), Vector3(x - 0.03, yy + 0.08, 14.0), fc.darkened(0.08), true)
	var pz := GZ0
	while pz <= 14.0:
		if pz < 0.6 or pz > 3.2:
			g.aabb("paint", Vector3(x - 0.12, 0, pz - 0.05), Vector3(x - 0.04, 1.2, pz + 0.05), fc.darkened(0.1))
		pz += 2.0
	g.collider(Vector3(x, 0.6, (GZ0 + 0.6) / 2), Vector3(0.2, 1.2, 0.6 - GZ0))
	g.collider(Vector3(x, 0.6, (3.2 + 14.0) / 2), Vector3(0.2, 1.2, 14.0 - 3.2))


## Driftholm grass / flower clump. Flowers carry their colour in the instance custom data.
func wh(kind: String, pos: Vector3, smin: float, smax: float, col: Color = Color(0, 0, 0, 0)) -> void:
	var sc := rng.randf_range(smin, smax)
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.15), sc))
	fol.add(kind, Transform3D(b, pos), Color.WHITE, Vector3(col.r, col.g, col.b), col.a)


func _flowers_in(r: Rect2, count: int, palette: Array, kinds: Array, hmin: float = 0.3, hmax: float = 0.6) -> void:
	for i in count:
		var x := rng.randf_range(r.position.x, r.end.x)
		var z := rng.randf_range(r.position.y, r.end.y)
		var col: Color = palette[rng.randi() % palette.size()]
		col = Color(col.r, col.g, col.b, 1.0)
		var k := "wh_flowers_b" if (2.0 in kinds and rng.randf() < 0.6) or rng.randf() < 0.35 else "wh_flowers_a"
		var s := (hmin + hmax) * 2.0
		wh(k, Vector3(x, 0.03, z), s * 0.8, s * 1.2, col)


func shrub(pos: Vector3, r: Vector3, col: Color, cards: int = -1, kind: String = "t_shrub") -> void:
	g.ellipsoid("tree_core", pos, r * 0.78, 10, 6, CORE_COL)
	var n := cards if cards > 0 else int((r.x * r.z + r.y * r.x) * 26.0) + 12
	var tint := Color(col.r / 0.25, col.g / 0.44, col.b / 0.16).lerp(Color.WHITE, 0.6)
	for i in n:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1), rng.randf_range(-1, 1)).normalized()
		var p := pos + d * r * rng.randf_range(0.7, 1.0)
		var shade := clampf(0.45 + d.y * 0.55, 0.15, 1.0)
		fol.add(kind, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.75, 1.05) * maxf(r.x, 0.55)), p), tint * rng.randf_range(0.95, 1.05), d, shade)


func _bed(r: Rect2, palette: Array, kinds: Array, density: float = 60.0, shrubs: int = 0) -> void:
	g.aabb("ground_soil", Vector3(r.position.x, -0.05, r.position.y), Vector3(r.end.x, 0.04, r.end.y), Color.WHITE, false, 4 + 1 + 2 + 16 + 32)
	_blk(r.position.x, r.position.y, r.end.x, r.end.y)
	beds.append(r)
	_flowers_in(r, int(r.get_area() * density), palette, kinds)
	for i in int(r.get_area() * 2.5):
		var x := rng.randf_range(r.position.x, r.end.x)
		var z := rng.randf_range(r.position.y, r.end.y)
		wh("wh_tall" if rng.randf() < 0.08 else "wh_short", Vector3(x, 0.03, z), 0.5, 0.8)
	for i in shrubs:
		var p := Vector3(rng.randf_range(r.position.x + 0.4, r.end.x - 0.4), 0.3, rng.randf_range(r.position.y + 0.3, r.end.y - 0.3))
		var s := rng.randf_range(0.4, 0.75)
		shrub(p + Vector3(0, s * 0.4, 0), Vector3(s, s * 0.8, s), Color(0.24, 0.42, 0.16))


func _beds() -> void:
	var cottage := [Color(0.95, 0.45, 0.15), Color(0.98, 0.98, 0.95), Color(0.62, 0.48, 0.85), Color(0.98, 0.75, 0.25), Color(0.95, 0.55, 0.65), Color(0.85, 0.2, 0.15)]
	var poppies := [Color(0.98, 0.42, 0.12), Color(0.95, 0.3, 0.1), Color(0.98, 0.98, 0.95)]
	var lav := [Color(0.55, 0.45, 0.85), Color(0.62, 0.5, 0.9)]
	# beds along the facade
	_bed(Rect2(-8.3, 2.6, 1.3, 0.5), lav, [2.0], 70)
	_bed(Rect2(-5.6, 2.6, 2.0, 0.5), lav, [2.0], 70)
	_bed(Rect2(-2.2, 2.6, 1.45, 0.5), cottage, [0.0, 3.0], 60)
	_bed(Rect2(1.3, 0.3, 6.9, 0.8), poppies, [1.0, 0.0], 70)
	# borders inside the garden walls
	_bed(Rect2(GX0 + 0.3, 12.2, 1.5, GZ1 - 12.5), cottage, [0.0, 1.0, 2.0, 3.0], 40, 6)
	_bed(Rect2(GX0 + 0.3, 2.8, 1.5, 8.2), cottage, [0.0, 1.0, 3.0], 40, 4)
	_bed(Rect2(-16.0, GZ1 - 1.7, 15.6, 1.4), cottage, [0.0, 1.0, 2.0, 3.0], 40, 6)
	_bed(Rect2(2.1, GZ1 - 1.7, 15.6, 1.4), cottage, [0.0, 1.0, 2.0, 3.0], 40, 6)
	_bed(Rect2(GX1 - 1.8, 14.0, 1.5, GZ1 - 14.3), poppies, [1.0, 0.0], 45, 3)
	# back garden herb beds (raised wooden boxes)
	for hb in [Vector2(-6.0, -15.2), Vector2(-2.0, -15.2), Vector2(2.0, -15.2), Vector2(6.0, -15.2)]:
		var r := Rect2(hb.x - 1.2, hb.y - 0.6, 2.4, 1.2)
		g.aabb("wood", Vector3(r.position.x - 0.05, 0, r.position.y - 0.05), Vector3(r.end.x + 0.05, 0.35, r.end.y + 0.05), Color(0.5, 0.38, 0.26), true, 63 - 4 - 8)
		g.aabb("ground_soil", Vector3(r.position.x, 0.0, r.position.y), Vector3(r.end.x, 0.3, r.end.y), Color.WHITE, false, 4)
		_blk(r.position.x, r.position.y, r.end.x, r.end.y)
		for i in 26:
			var p := Vector3(rng.randf_range(r.position.x + 0.15, r.end.x - 0.15), 0.3, rng.randf_range(r.position.y + 0.15, r.end.y - 0.15))
			var d := Vector3(rng.randf_range(-1, 1), 1.0, rng.randf_range(-1, 1)).normalized()
			fol.add("t_shrub", Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.3, 0.42)), p + Vector3(0, 0.12, 0)), Color(1.0, 1.0, 0.92), d, 0.75)
		_flowers_in(Rect2(r.position.x + 0.1, r.position.y + 0.1, r.size.x - 0.2, r.size.y - 0.2), 25, lav + [Color(0.98, 0.98, 0.95)], [2.0, 0.0], 0.25, 0.45)


func _garden_props() -> void:
	# big terracotta urn at the junction of the two blocks (as in the anime)
	var up := Vector3(-0.33, 0, 2.0)
	g.cyl("matte", Transform3D(Basis.IDENTITY, up), 0.2, 0.25, 0.1, 16, Color(0.75, 0.6, 0.48))
	g.ellipsoid("matte", up + Vector3(0, 0.45, 0), Vector3(0.38, 0.38, 0.38), 18, 10, Color(0.82, 0.68, 0.55))
	g.cyl("matte", Transform3D(Basis.IDENTITY, up + Vector3(0, 0.75, 0)), 0.26, 0.3, 0.1, 16, Color(0.82, 0.68, 0.55))
	g.collider(up + Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.7))
	# little stone statue by the door
	var sp := Vector3(2.2, 0, 1.6)
	g.aabb("stone_dressed", sp + Vector3(-0.18, 0, -0.18), sp + Vector3(0.18, 0.45, 0.18), Color(0.85, 0.85, 0.82), true)
	g.ellipsoid("stone_dressed", sp + Vector3(0, 0.62, 0), Vector3(0.12, 0.18, 0.1), 10, 6, Color(0.8, 0.8, 0.78))
	g.sphere("stone_dressed", sp + Vector3(0, 0.86, 0.02), 0.09, 10, 6, Color(0.8, 0.8, 0.78))
	for s in [-1.0, 1.0]:
		g.ellipsoid("stone_dressed", sp + Vector3(s * 0.04, 1.0, 0.0), Vector3(0.025, 0.09, 0.02), 6, 4, Color(0.8, 0.8, 0.78))
	# boot scraper / watering can by the conservatory
	g.cyl("metal", Transform3D(Basis.IDENTITY, Vector3(-0.85, 0, -8.3)), 0.13, 0.11, 0.25, 12, Color(0.35, 0.45, 0.4))
	# garden benches
	_bench(Vector3(9.0, 0, 12.9), 180)
	_bench(Vector3(-9.0, 0, -14.3), 0)
	# bird bath on the lawn
	var bb := Vector3(8.5, 0, 18.0)
	g.cyl("stone_dressed", Transform3D(Basis.IDENTITY, bb), 0.25, 0.2, 0.1, 14, Color(0.85, 0.83, 0.78))
	g.cyl("stone_dressed", Transform3D(Basis.IDENTITY, bb + Vector3(0, 0.1, 0)), 0.09, 0.12, 0.7, 12, Color(0.85, 0.83, 0.78))
	g.cyl("stone_dressed", Transform3D(Basis.IDENTITY, bb + Vector3(0, 0.8, 0)), 0.45, 0.35, 0.12, 18, Color(0.88, 0.86, 0.8))
	g.cyl("glass", Transform3D(Basis.IDENTITY, bb + Vector3(0, 0.9, 0)), 0.38, 0.38, 0.01, 18, Color.WHITE)
	g.collider(bb + Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.6))
	_blk(bb.x - 0.5, bb.z - 0.5, bb.x + 0.5, bb.z + 0.5)
	# washing line with sheets
	for px in [-15.0, -11.0]:
		g.rod("wood", Vector3(px, 0, -13.5), Vector3(px, 2.2, -13.5), 0.04, 8, Color(0.5, 0.4, 0.3))
	g.rod("matte", Vector3(-15.0, 2.1, -13.5), Vector3(-11.0, 2.1, -13.5), 0.006, 4, Color(0.9, 0.9, 0.85))
	for sh in [[-14.4, 0.9, Color(0.97, 0.97, 0.95)], [-13.2, 1.0, Color(0.93, 0.9, 0.82)], [-12.0, 0.8, Color(0.8, 0.86, 0.95)]]:
		var x0: float = sh[0]
		var w: float = sh[1]
		F.curtain(g, Vector3(x0, 2.1, -13.5), Vector3(x0 + w, 2.1, -13.5), 1.1, Vector3(0, 0, 1), sh[2], "sheer", 4)
	# woodpile against the back wall
	for row in 4:
		for k in 10:
			var lp := Vector3(10.5 + k * 0.24 + (row % 2) * 0.12, 0.12 + row * 0.22, -17.4)
			g.rod("bark", lp + Vector3(0, 0, -0.3), lp + Vector3(0, 0, 0.3), 0.11, 7, Color(0.55, 0.45, 0.35))
	g.collider(Vector3(11.6, 0.45, -17.4), Vector3(2.6, 0.9, 0.7))


func _bench(pos: Vector3, rot: float) -> void:
	var xf := F.X(pos.x, pos.y, pos.z, rot)
	var c := Color(0.55, 0.42, 0.28)
	for sx in [-0.7, 0.7]:
		F.B(g, "wood", xf, Vector3(sx, 0.22, 0.15), Vector3(0.06, 0.44, 0.06), c)
		F.B(g, "wood", xf, Vector3(sx, 0.45, -0.15), Vector3(0.06, 0.9, 0.06), c)
		F.B(g, "wood", xf, Vector3(sx, 0.62, 0.0), Vector3(0.06, 0.05, 0.42), c)
	for k in 4:
		F.B(g, "wood", xf, Vector3(0, 0.45, 0.17 - k * 0.1), Vector3(1.6, 0.03, 0.08), c)
	for k in 3:
		F.B(g, "wood", xf, Vector3(0, 0.6 + k * 0.11, -0.17), Vector3(1.6, 0.07, 0.025), c)
	g.collider(xf * Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 0.5), xf.basis)


# ------------------------------------------------------------------ trees

const CORE_COL := Color(0.018, 0.075, 0.062)


## An anime background tree: a trunk that forks into a crown of distinct rounded lobes, each one wrapped in painted leaf clumps.
func tree(pos: Vector3, h: float, crown_r: float, detail: float = 1.0, birch: bool = false, kind: String = "t_leaf", tint: Color = Color.WHITE, trunk_r: float = -1.0) -> void:
	var trunk_col := Color(0.45, 0.39, 0.33)
	# distant trunks use plain vertex colour instead of the bark shader
	var trunk_m := ("birch" if birch else "bark") if kind == "t_leaf" else "matte"
	var trunk_h := h * (0.62 if birch else 0.42)
	var r0 := trunk_r if trunk_r > 0.0 else crown_r * (0.06 if birch else 0.1)
	if detail >= 0.15:
		g.cyl(trunk_m, Transform3D(Basis.IDENTITY, pos + Vector3(0, -0.6, 0)), r0 * 1.3, r0 * 0.7, trunk_h + 0.6, 10 if detail > 0.5 else 6, trunk_col, false)
	if detail > 0.5 and not birch:
		for i in 4:
			var a := TAU * i / 4.0 + rng.randf()
			g.rod("bark", pos + Vector3(0, 0.4, 0), pos + Vector3(cos(a) * r0 * 2.6, -0.1, sin(a) * r0 * 2.6), r0 * 0.5, 6, trunk_col, r0 * 0.15)
	var center := pos + Vector3(0, h - crown_r * 0.85, 0)
	var n_lobes := int(lerpf(4.0, 14.0, detail)) + (1 if detail > 0.5 else 0)
	var phase := rng.randf() * TAU
	var far := kind == "t_far"
	for i in n_lobes:
		var yy := lerpf(1.0, -0.42, (i + 0.5) / n_lobes)
		var rad := sqrt(maxf(1.0 - yy * yy, 0.0))
		var phi := phase + i * 2.39996
		var d := Vector3(cos(phi) * rad, yy, sin(phi) * rad)
		var lc := center + Vector3(d.x * crown_r * 0.66, d.y * crown_r * 0.56, d.z * crown_r * 0.66) + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1)) * crown_r
		var lr := crown_r * rng.randf_range(0.40, 0.58)
		if detail > 0.4 and i < 7:
			g.rod(trunk_m, pos + Vector3(0, trunk_h * 0.82, 0), lc, r0 * 0.42, 6, trunk_col, r0 * 0.1)
		if detail > 0.5:
			g.ellipsoid("tree_core", lc, Vector3(lr, lr * 0.85, lr) * 0.55, 8, 5, CORE_COL)
		elif detail >= 0.15 and i < 3:
			g.ellipsoid("tree_core", lc, Vector3(lr, lr * 0.85, lr) * 0.62, 6, 3, CORE_COL)
		var nc := int(lerpf(5.0, 42.0, detail) * clampf(lr / 2.0, 0.75, 1.5))
		for k in nc:
			var nd := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
			if nd.dot(d) < -0.3:
				nd = -nd
			var p := lc + nd * lr * rng.randf_range(0.55, 0.98)
			var vn := (nd * 0.72 + d * 0.28).normalized()
			var hgt := clampf((p.y - (center.y - crown_r * 0.8)) / (crown_r * 1.7), 0.0, 1.0)
			var sz := lr * rng.randf_range(0.9, 1.25) * (1.7 if far else 1.0)
			fol.add(kind, Transform3D(Basis().scaled(Vector3.ONE * sz), p), tint * rng.randf_range(0.96, 1.04), vn, clampf(0.12 + 0.88 * hgt, 0.0, 1.0))
	if detail >= 0.15:
		_blk(pos.x - r0 * 2, pos.z - r0 * 2, pos.x + r0 * 2, pos.z + r0 * 2)
		g.collider(pos + Vector3(0, 1.5, 0), Vector3(r0 * 2, 3.0, r0 * 2))


## A tiered fir: painted fir silhouettes stacked up the trunk, or one or two whole silhouettes when far away.
func conifer(pos: Vector3, h: float, r: float, detail: float = 1.0, kind: String = "t_fir") -> void:
	var tint := Color.WHITE * rng.randf_range(0.94, 1.06)
	if detail < 0.3:
		for i in 2:
			var a := rng.randf() * TAU
			var n := Vector3(cos(a), 0.3, sin(a)).normalized() if i > 0 else Vector3(0.0, 1.0, 0.0)
			fol.add(kind, Transform3D(Basis().scaled(Vector3(r * 2.4, h * 1.04, 1.0)), pos + Vector3(0, h * 0.52, 0) + Vector3(cos(a), 0, sin(a)) * r * 0.2), tint, n, 0.3 + 0.3 * i)
		return
	var tc := Color(0.38, 0.3, 0.24)
	g.cyl("bark", Transform3D(Basis.IDENTITY, pos + Vector3(0, -0.5, 0)), r * 0.1, r * 0.04, h * 0.95, 8, tc, false)
	g.cyl("tree_core", Transform3D(Basis.IDENTITY, pos + Vector3(0, h * 0.2, 0)), r * 0.26, 0.04, h * 0.66, 8, CORE_COL, false)
	var tiers := int(lerpf(5.0, 11.0, detail))
	for l in tiers:
		var t := float(l) / (tiers - 1)
		var y := h * lerpf(0.26, 0.86, t)
		var wide := r * lerpf(2.5, 0.75, pow(t, 0.85))
		var tall := h * lerpf(0.42, 0.28, t)
		var cards := 1 if t > 0.85 else (5 if detail > 0.7 else 3)
		for k in cards:
			var a2 := TAU * k / cards + rng.randf() * 1.2
			var off := Vector3(cos(a2), 0, sin(a2)) * wide * (0.2 if cards > 1 else 0.0)
			var n2 := (Vector3(cos(a2), 0.55, sin(a2))).normalized()
			fol.add(kind, Transform3D(Basis().scaled(Vector3(wide, tall, 1.0)), pos + Vector3(0, y, 0) + off), tint, n2, clampf(0.12 + t * 0.7, 0.0, 1.0))
	g.collider(pos + Vector3(0, 1.5, 0), Vector3(r * 0.2, 3.0, r * 0.2))


func _trees() -> void:
	# silver birch beside the house, just like the anime
	tree(Vector3(11.8, 0, 5.5), 10.5, 2.6, 1.0, true)
	tree(Vector3(13.6, 0, -3.0), 9.0, 2.2, 0.9, true)
	# big broadleaf trees round the house
	tree(Vector3(-13.0, 0, -4.0), 15.0, 5.0, 1.0)
	tree(Vector3(-12.0, 0, -14.5), 13.0, 4.5, 0.9)
	tree(Vector3(6.0, 0, -22.0), 17.0, 6.0, 0.9)
	tree(Vector3(-4.0, 0, -24.0), 16.0, 5.5, 0.8)
	tree(Vector3(15.5, 0, -12.0), 12.0, 4.0, 0.9)
	tree(Vector3(12.5, 0, 21.0), 7.5, 3.0, 1.0, false, "t_leaf", Color(1.05, 1.04, 0.9))
	# conifers to the left like in the opening shot
	conifer(Vector3(-22.0, 0, 2.0), 16.0, 3.4)
	conifer(Vector3(-24.5, 0, -7.0), 18.0, 3.8)
	conifer(Vector3(-21.0, 0, 11.0), 13.0, 3.0)
	conifer(Vector3(-26.0, 0, 16.0), 15.0, 3.2)
	# bushes against the walls
	for bp in [Vector3(-15.5, 0, 3.6), Vector3(-15.8, 0, 6.5), Vector3(-15.2, 0, 9.0), Vector3(-11.6, 0, 3.8), Vector3(10.6, 0, 3.4),
			Vector3(15.6, 0, 9.0), Vector3(-16.0, 0, -9.0), Vector3(-16.0, 0, -12.0), Vector3(16.2, 0, -7.5), Vector3(-9.5, 0, -16.5), Vector3(16.0, 0, -16.0)]:
		var s := rng.randf_range(0.8, 1.3)
		shrub(bp + Vector3(0, s * 0.7, 0), Vector3(s * 1.2, s, s * 1.2), Color(0.25, 0.44, 0.16))
		_blk(bp.x - s, bp.z - s, bp.x + s, bp.z + s)
	# clipped round shrubs flanking the terrace
	for bp in [Vector3(-10.1, 0, 3.95), Vector3(10.1, 0, 2.0)]:
		shrub(bp + Vector3(0, 0.55, 0), Vector3(0.6, 0.55, 0.6), Color(0.22, 0.42, 0.15))


func _grass() -> void:
	# lush anime lawn (Driftholm grass): lush clumps + short tufts, a cheap LOD subset further away
	for r in lawns:
		var rr: Rect2 = r
		var n := int(rr.get_area() * 3.2)
		for i in n:
			var x := rng.randf_range(rr.position.x, rr.end.x)
			var z := rng.randf_range(rr.position.y, rr.end.y)
			if _is_blocked(x, z, 0.1):
				continue
			var p := Vector3(x, 0, z)
			wh("wh_lush", p, 0.75, 1.1)
			if rng.randf() < 0.45:
				wh("wh_lush_lod", p, 0.85, 1.2)
			if rng.randf() < 0.3:
				wh("wh_short", p + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), 0.8, 1.2)
		# a sprinkle of wildflowers in the lawn like the home island
		for i in int(rr.get_area() * 0.12):
			var fx := rng.randf_range(rr.position.x, rr.end.x)
			var fz := rng.randf_range(rr.position.y, rr.end.y)
			if not _is_blocked(fx, fz, 0.1):
				var fc: Color = [Color(1, 0.97, 0.9), Color(0.98, 0.84, 0.3), Color(0.97, 0.62, 0.74), Color(0.55, 0.68, 0.95)][rng.randi() % 4]
				wh("wh_flowers_a" if rng.randf() < 0.6 else "wh_flowers_b", Vector3(fx, 0, fz), 0.8, 1.2, fc)
	# long grass along the house walls & edges of paths
	for i in 1800:
		var x2 := rng.randf_range(-10.0, 10.0)
		var z2 := rng.randf_range(-12.0, 5.2)
		if _is_blocked(x2, z2, 0.0) or not _is_blocked(x2, z2, 0.6):
			continue
		wh("wh_tall", Vector3(x2, 0, z2), 0.5, 0.85)
