extends RefCounted
## The walled garden on the right of the house: double rose arch, brick walk, glass gazebo on its stone plinth, lily pond.

const X1 := 60.0
const Z0 := -18.0
const Z1 := 26.0
const AXIS_Z := 1.9
const GATE_X0 := 44.0
const GATE_X1 := 46.6

var gd
var g
var fol
var rng: RandomNumberGenerator

const CENTER := Vector3(38.0, 0.0, AXIS_Z)
const PLINTH_Y := 1.0
const R := 2.7
const SAGE := Color(0.60, 0.67, 0.52)
const STONE := Color(0.76, 0.75, 0.62)
const POND := Vector3(27.0, 0.0, -10.5)
const POND_A := 7.4
const POND_B := 4.6


func build(garden) -> void:
	gd = garden
	g = garden.g
	fol = garden.fol
	rng = garden.rng
	_walls()
	_paths()
	_rose_arch(18.4, 1.15, 3.5)
	_rose_arch(21.2, 0.95, 2.95)
	_gazebo()
	_pond()
	_borders()
	_side_trees()


func _walls() -> void:
	gd._wall_seg(Vector3(gd.GX1, 0, Z1), Vector3(GATE_X0, 0, Z1))
	gd._wall_seg(Vector3(GATE_X1, 0, Z1), Vector3(X1, 0, Z1))
	gd._wall_seg(Vector3(X1, 0, Z0), Vector3(X1, 0, Z1))
	gd._wall_seg(Vector3(gd.GX1, 0, Z0), Vector3(X1, 0, Z0))


func _pavers(x0: float, z0: float, x1: float, z1: float) -> void:
	var cols := [Color(0.80, 0.74, 0.58), Color(0.72, 0.62, 0.42), Color(0.58, 0.60, 0.40), Color(0.76, 0.52, 0.32), Color(0.84, 0.80, 0.66), Color(0.46, 0.46, 0.34)]
	g.aabb("ground_dirt", Vector3(x0, -0.05, z0), Vector3(x1, 0.012, z1), Color(0.7, 0.72, 0.6), false, 4)
	gd._blk(x0, z0, x1, z1)
	gd.paved.append([Rect2(x0, z0, x1 - x0, z1 - z0), "stone"])
	var row := 0
	var x := x0
	while x < x1 - 0.05:
		var z := z0 + (0.25 if row % 2 == 1 else 0.0)
		while z < z1 - 0.1:
			var lz := rng.randf_range(0.42, 0.56)
			var z_e := minf(z + lz, z1)
			var c: Color = cols[rng.randi() % cols.size()]
			g.aabb("matte", Vector3(x + 0.012, -0.03, z + 0.012), Vector3(minf(x + 0.21, x1) - 0.012, 0.035 + rng.randf_range(-0.004, 0.004), z_e - 0.012), c * rng.randf_range(0.9, 1.06), false, 1 + 2 + 4 + 16 + 32)
			z = z_e
		row += 1
		x += 0.215


func _paths() -> void:
	gd._flag(18.3, 1.2, 25.0, 2.6)
	gd._flag(23.4, -5.7, 25.0, 1.2)
	_pavers(25.0, AXIS_Z - 1.0, CENTER.x - 6.4, AXIS_Z + 1.0)
	gd._flag(GATE_X0 + 0.5, 12.0, GATE_X1 - 0.5, Z1 + 0.3)
	gd._flag(GATE_X0 + 0.5, AXIS_Z + 5.4, GATE_X1 - 0.5, 12.0)


func _rose_arch(x: float, hw: float, top: float) -> void:
	var ac := Vector3(x, 0, AXIS_Z)
	var wc := Color(0.9, 0.9, 0.86)
	var spring := top - hw
	var depth := 0.3
	for side in [-1.0, 1.0]:
		for dx in [-depth, depth]:
			var base := ac + Vector3(dx, 0, side * hw)
			g.rod("paint", base, base + Vector3(0, spring, 0), 0.03, 6, wc)
		g.collider(ac + Vector3(0, spring * 0.5, side * (hw + 0.06)), Vector3(depth * 2.0 + 0.2, spring, 0.16))
	for k in 12:
		var a0 := PI * k / 12.0
		var a1 := PI * (k + 1) / 12.0
		for dx in [-depth, depth]:
			g.rod("paint", ac + Vector3(dx, spring + sin(a0) * hw, cos(a0) * hw), ac + Vector3(dx, spring + sin(a1) * hw, cos(a1) * hw), 0.03, 6, wc)
	var blooms := [Color(0.42, 0.56, 1.0), Color(0.55, 0.68, 1.0), Color(0.72, 0.8, 1.0), Color(0.9, 0.93, 1.0)]
	var centre := ac + Vector3(0, spring, 0)
	for k in 520:
		var p: Vector3
		if rng.randf() < 0.5:
			var sd := -1.0 if rng.randf() < 0.5 else 1.0
			p = ac + Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(0.0, spring), sd * (hw + rng.randf_range(-0.14, 0.36)))
		else:
			var a := PI * rng.randf()
			var rr := hw + rng.randf_range(-0.14, 0.36)
			p = ac + Vector3(rng.randf_range(-0.55, 0.55), spring + sin(a) * rr, cos(a) * rr)
		var n := (p - centre).normalized()
		if p.y < spring:
			n = Vector3(0, 0, signf(p.z - ac.z))
		n = (n + Vector3(0, 0.45, 0)).normalized()
		fol.add("t_shrub", Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.42, 0.6)), p), Color(0.82, 0.92, 0.78), n, clampf(p.y / (top + 0.3), 0.15, 0.82))
		if rng.randf() < 0.42:
			fol.add("t_bloom", Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.17, 0.26)), p + n * 0.22), blooms[rng.randi() % 4], n, 1.0)


## Round solid approximated by four nested rectangles: fits a circle with no corners sticking out.
func _disc_collider(c: Vector3, y0: float, h: float, r: float) -> void:
	for k in [1.0, 3.0, 5.0, 7.0]:
		var a: float = k * PI / 16.0
		g.collider(c + Vector3(0, y0 + h * 0.5, 0), Vector3(2.0 * r * cos(a), h, 2.0 * r * sin(a)))


func _gazebo() -> void:
	var c := CENTER
	var xf := Transform3D(Basis.IDENTITY, c)
	g.cyl("stone_dressed", xf, 5.05, 5.0, 0.2, 48, STONE)
	g.cyl("stone_dressed", Transform3D(Basis.IDENTITY, c + Vector3(0, 0.2, 0)), 4.55, 4.6, 0.68, 48, STONE)
	g.cyl("stone_dressed", Transform3D(Basis.IDENTITY, c + Vector3(0, 0.88, 0)), 4.6, 4.78, 0.12, 48, STONE.lightened(0.08))
	_disc_collider(c, -0.2, 0.4, 5.0)
	_disc_collider(c, -0.2, PLINTH_Y + 0.2, 4.72)
	gd._blk(c.x - 5.3, c.z - 5.3, c.x + 5.3, c.z + 5.3)
	# flight of steps on the garden side
	for i in 4:
		var h := (i + 1) * 0.25
		var xo := c.x - 4.6 - 0.45 * (4 - i)
		g.aabb("stone_dressed", Vector3(xo, 0, c.z - 1.75), Vector3(c.x - 4.0, h, c.z + 1.75), STONE * 0.97, true, 63 - 8)
	gd._blk(c.x - 6.45, c.z - 1.9, c.x - 4.0, c.z + 1.9)
	gd.paved.append([Rect2(c.x - 6.45, c.z - 5.1, 11.6, 10.2), "stone"])
	# invisible ramp over the nosings, like the house stairs, so the steps never catch your feet
	var r0 := Vector3(c.x - 6.85, 0.0, c.z)
	var r1 := Vector3(c.x - 5.05, 1.0, c.z)
	var ang := atan2(r1.y - r0.y, r1.x - r0.x)
	var nrm := Vector3(-sin(ang), cos(ang), 0.0)
	g.collider((r0 + r1) * 0.5 - nrm * 0.04, Vector3(r0.distance_to(r1), 0.1, 3.5), Basis(Vector3(0, 0, 1), ang))

	var y := PLINTH_Y
	g.cyl("flagstone", Transform3D(Basis.IDENTITY, c + Vector3(0, y - 0.06, 0)), 4.5, 4.5, 0.08, 40, Color.WHITE)
	var n := 12
	var w := 2.0 * R * tan(PI / n)
	for i in n:
		var a := TAU * i / n
		var door := i == 6
		var out := Vector3(cos(a), 0, sin(a))
		var b := Basis(Vector3.UP, atan2(out.x, out.z))
		var p := c + out * R
		if not door:
			g.box("stone_dressed", p + Vector3(0, y + 0.36, 0), Vector3(w, 0.72, 0.2), STONE, b, true)
			g.box("glass", p + Vector3(0, y + 1.36, 0), Vector3(w - 0.12, 1.28, 0.02), Color.WHITE, b)
			for k in 3:
				g.box("paint", p + Vector3(0, y + 1.04 + k * 0.32, 0), Vector3(w - 0.1, 0.03, 0.05), SAGE, b)
			g.box("paint", p + Vector3(0, y + 0.74, 0), Vector3(w, 0.06, 0.1), SAGE, b)
			g.box("paint", p + Vector3(0, y + 2.26, 0), Vector3(w - 0.1, 0.52, 0.06), SAGE, b)
		else:
			g.box("paint", p + Vector3(0, y + 2.42, 0), Vector3(w - 0.1, 0.2, 0.06), SAGE, b)
		g.box("glass", p + Vector3(0, y + 2.82, 0), Vector3(w - 0.12, 0.56, 0.02), Color.WHITE, b)
		g.box("paint", p + Vector3(0, y + 3.25, 0), Vector3(w * 1.08, 0.3, 0.28), SAGE.lightened(0.12), b)
		# posts at the facet corners
		var ca := a + PI / n
		var cp := c + Vector3(cos(ca), 0, sin(ca)) * (R / cos(PI / n))
		var pb := Basis(Vector3.UP, atan2(cos(ca), sin(ca)))
		g.box("paint", cp + Vector3(0, y + 1.7, 0), Vector3(0.13, 3.4, 0.13), SAGE, pb, true)
		g.box("stone_dressed", cp + Vector3(0, y + 0.4, 0), Vector3(0.26, 0.8, 0.26), STONE.darkened(0.05), pb)
	# dome
	var base_y := y + 3.42
	var rings := 6
	var ra := R * 1.06
	var dh := 1.95
	g.cyl("paint", Transform3D(Basis.IDENTITY, c + Vector3(0, base_y - 0.04, 0)), ra * 1.06, ra * 1.02, 0.12, 36, SAGE.lightened(0.18))
	for j in rings:
		var p0 := deg_to_rad(84.0) * j / rings
		var p1 := deg_to_rad(84.0) * (j + 1) / rings
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var v00 := c + Vector3(cos(a0) * cos(p0) * ra, base_y + sin(p0) * dh, sin(a0) * cos(p0) * ra)
			var v10 := c + Vector3(cos(a1) * cos(p0) * ra, base_y + sin(p0) * dh, sin(a1) * cos(p0) * ra)
			var v11 := c + Vector3(cos(a1) * cos(p1) * ra, base_y + sin(p1) * dh, sin(a1) * cos(p1) * ra)
			var v01 := c + Vector3(cos(a0) * cos(p1) * ra, base_y + sin(p1) * dh, sin(a0) * cos(p1) * ra)
			g.quad_facing("glass_dome", v00, v10, v11, v01, Vector3(cos(a0), 0.6, sin(a0)))
			g.rod("paint", v00, v01, 0.03, 5, SAGE.lightened(0.15))
			if j == 2 or j == 4:
				g.rod("paint", v00, v10, 0.018, 4, SAGE.lightened(0.15))
	var top := base_y + sin(deg_to_rad(84.0)) * dh
	g.cyl("paint", Transform3D(Basis.IDENTITY, c + Vector3(0, top - 0.04, 0)), 0.32, 0.14, 0.14, 12, SAGE)
	g.cyl("paint", Transform3D(Basis.IDENTITY, c + Vector3(0, top + 0.1, 0)), 0.1, 0.07, 0.22, 10, SAGE)
	g.sphere("paint", c + Vector3(0, top + 0.38, 0), 0.1, 10, 6, SAGE)
	# a little round table and two potted ferns inside
	var tf := c + Vector3(0.5, y, 0)
	g.cyl("wood", Transform3D(Basis.IDENTITY, tf), 0.05, 0.04, 0.72, 10, Color(0.5, 0.38, 0.26))
	g.cyl("wood", Transform3D(Basis.IDENTITY, tf + Vector3(0, 0.72, 0)), 0.48, 0.48, 0.04, 22, Color(0.56, 0.42, 0.28))
	g.collider(tf + Vector3(0, 0.38, 0), Vector3(0.7, 0.76, 0.7))
	for off in [Vector3(1.5, y, 1.5), Vector3(1.5, y, -1.5)]:
		var pp: Vector3 = c + off
		g.cyl("matte", Transform3D(Basis.IDENTITY, pp), 0.17, 0.24, 0.36, 14, Color(0.68, 0.40, 0.26))
		_iris_clump(pp + Vector3(0, 0.34, 0), 9, 0.65, Color(0.30, 0.55, 0.22), false)


func _iris_clump(base: Vector3, leaves: int, h: float, col: Color, blooms: bool) -> void:
	for i in leaves:
		var a := rng.randf() * TAU
		var tilt := rng.randf_range(0.05, 0.42)
		var dir := Vector3(cos(a) * sin(tilt), cos(tilt), sin(a) * sin(tilt)).normalized()
		var side := Vector3(-sin(a), 0, cos(a))
		var fwd := dir.cross(side).normalized()
		var sc := h * rng.randf_range(0.7, 1.15)
		fol.add("frond", Transform3D(Basis(side, dir, fwd).scaled(Vector3(sc * 0.13, sc, sc * 0.13)), base), col * rng.randf_range(0.85, 1.15), dir, 0.85)
	if blooms:
		for i in 5:
			var a2 := rng.randf() * TAU
			var q := base + Vector3(cos(a2) * 0.2, h * rng.randf_range(0.95, 1.2), sin(a2) * 0.2)
			var pc := Color(0.45, 0.36, 0.86) if rng.randf() < 0.7 else Color(0.62, 0.52, 0.95)
			for k in 3:
				var pa := a2 + TAU * k / 3.0
				g.ellipsoid("matte", q + Vector3(cos(pa) * 0.07, -0.02, sin(pa) * 0.07), Vector3(0.075, 0.04, 0.075), 6, 3, pc)
			g.ellipsoid("matte", q + Vector3(0, 0.06, 0), Vector3(0.04, 0.08, 0.04), 6, 3, pc.lightened(0.15))


func _pond() -> void:
	var c := POND
	var water_y := 0.1
	g.cyl("water", Transform3D(Basis.IDENTITY.scaled(Vector3(POND_A, 1.0, POND_B)), c + Vector3(0, -0.02, 0)), 1.0, 1.0, water_y + 0.02, 48, Color.WHITE)
	gd._blk(c.x - POND_A - 0.9, c.z - POND_B - 0.9, c.x + POND_A + 0.9, c.z + POND_B + 0.9)
	var bricks := [Color(0.72, 0.36, 0.24), Color(0.62, 0.30, 0.21), Color(0.78, 0.44, 0.30), Color(0.68, 0.40, 0.30)]
	var segs := 44
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := c + Vector3(cos(a0) * (POND_A + 0.3), 0, sin(a0) * (POND_B + 0.3))
		var p1 := c + Vector3(cos(a1) * (POND_A + 0.3), 0, sin(a1) * (POND_B + 0.3))
		var d := p1 - p0
		var b := Basis(Vector3.UP, atan2(d.x, d.z))
		var mid := (p0 + p1) * 0.5
		var c0: Color = bricks[rng.randi() % 4]
		var ht := rng.randf_range(0.42, 0.5)
		g.box("stone_red", mid + Vector3(0, ht * 0.5, 0), Vector3(0.62, ht, d.length() * 1.04), c0.lightened(0.4), b)
		g.collider(mid + Vector3(0, 0.45, 0), Vector3(0.66, 0.9, d.length() * 1.05), b)
		if i % 3 != 0:
			var c1: Color = bricks[rng.randi() % 4]
			g.box("stone_red", mid + Vector3(0, ht + 0.08, 0), Vector3(0.4, 0.16, d.length() * 0.8), c1.lightened(0.3), b)
	# lily pads and water lilies
	for i in 46:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf_range(0.12, 0.8))
		var p := c + Vector3(cos(a) * POND_A * rr, water_y + 0.012, sin(a) * POND_B * rr)
		var pr := rng.randf_range(0.26, 0.56)
		_lily_pad(p, pr)
		if i % 6 == 0:
			_lily_flower(p + Vector3(pr * 0.3, 0.03, 0))
	# irises along the far edge, tubs at the right, as in the anime
	for i in 12:
		var a2 := lerpf(PI * 1.1, PI * 1.85, float(i) / 11.0) + rng.randf_range(-0.06, 0.06)
		_iris_clump(c + Vector3(cos(a2) * POND_A * 0.9, water_y, sin(a2) * POND_B * 0.86), 15, 1.15, Color(0.17, 0.42, 0.20), true)
	for t in [Vector3(35.9, 0, -7.2), Vector3(36.6, 0, -9.1)]:
		_tub(t)


func _lily_pad(p: Vector3, r: float) -> void:
	var pts := PackedVector3Array()
	pts.append(p)
	var rot := rng.randf() * TAU
	var steps := 14
	for k in steps + 1:
		var a := rot + 0.28 + (TAU - 0.56) * k / steps
		pts.append(p + Vector3(cos(a) * r, 0, sin(a) * r))
	g.poly_facing("matte", pts, Vector3.UP, Color(0.28, 0.56, 0.20).lerp(Color(0.46, 0.68, 0.24), rng.randf()))


func _lily_flower(p: Vector3) -> void:
	for layer in 2:
		var cnt := 9 - layer * 2
		var rr := 0.16 - layer * 0.06
		for k in cnt:
			var a := TAU * k / cnt + layer * 0.3
			var dir := Vector3(cos(a), 0, sin(a))
			var b := Basis(dir.cross(Vector3.UP).normalized(), deg_to_rad(-34.0 - layer * 20.0))
			g.ellipsoid("matte", p + dir * rr + Vector3(0, 0.05 + layer * 0.05, 0), Vector3(0.05, 0.022, 0.13).abs(), 6, 3, Color(0.98, 0.95, 0.97).lerp(Color(0.95, 0.75, 0.82), layer * 0.4), b * Basis(Vector3.UP, a))
	g.sphere("matte", p + Vector3(0, 0.12, 0), 0.04, 6, 4, Color(0.98, 0.82, 0.25))


func _tub(p: Vector3) -> void:
	var wc := Color(0.62, 0.46, 0.28)
	g.cyl("wood", Transform3D(Basis.IDENTITY, p), 0.52, 0.64, 0.7, 18, wc)
	for yy in [0.14, 0.55]:
		g.cyl("metal", Transform3D(Basis.IDENTITY, p + Vector3(0, yy, 0)), 0.56 + yy * 0.16, 0.57 + yy * 0.16, 0.05, 18, Color(0.3, 0.3, 0.3))
	g.cyl("ground_soil", Transform3D(Basis.IDENTITY, p + Vector3(0, 0.62, 0)), 0.58, 0.58, 0.04, 16, Color.WHITE)
	g.collider(p + Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 1.2))
	gd._blk(p.x - 0.7, p.z - 0.7, p.x + 0.7, p.z + 0.7)
	gd._flowers_in(Rect2(p.x - 0.42, p.z - 0.42, 0.84, 0.84), 16, [Color(0.9, 0.2, 0.15), Color(0.98, 0.72, 0.25), Color(0.98, 0.98, 0.95)], [0.0], 0.3, 0.45)
	for i in 8:
		var q := p + Vector3(rng.randf_range(-0.4, 0.4), 0.68, rng.randf_range(-0.4, 0.4))
		gd.wh("wh_short", q, 0.5, 0.75)


func _big_daisies(cx: float, cz: float, rad: float, n: int) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var r := rad * sqrt(rng.randf())
		var x := cx + cos(a) * r
		var z := cz + sin(a) * r
		if gd._is_blocked(x, z, 0.0) and not gd._is_bed(x, z):
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.3, rng.randf_range(0.65, 1.0), 0.3))
		fol.add("flower", Transform3D(b, Vector3(x, 0.02, z)), Color(0.99, 0.98, 0.94), Vector3.ZERO, 0.0)


func _borders() -> void:
	var border := [Color(0.98, 0.98, 0.95), Color(0.9, 0.38, 0.72), Color(0.82, 0.14, 0.14), Color(0.98, 0.82, 0.22), Color(0.72, 0.42, 0.9), Color(0.98, 0.62, 0.74)]
	var gc := [Color(0.98, 0.98, 0.95), Color(0.98, 0.82, 0.22), Color(0.55, 0.5, 0.95)]
	gd._bed(Rect2(25.3, AXIS_Z - 3.3, 6.0, 2.1), border, [0.0, 1.0, 2.0, 3.0], 58, 3)
	gd._bed(Rect2(25.3, AXIS_Z + 1.2, 6.0, 2.1), border, [0.0, 1.0, 2.0, 3.0], 58, 3)
	_big_daisies(26.8, AXIS_Z - 2.3, 1.7, 55)
	_big_daisies(26.8, AXIS_Z + 2.3, 1.7, 55)
	# curved bed behind the gazebo and flowers at its feet
	gd._bed(Rect2(CENTER.x + 5.6, -5.0, 3.0, 13.8), border, [0.0, 1.0, 2.0, 3.0], 48, 6)
	gd._bed(Rect2(CENTER.x - 5.0, -6.2, 10.0, 0.9), gc, [0.0, 2.0], 50, 3)
	gd._bed(Rect2(CENTER.x - 5.0, 9.1, 10.0, 0.9), gc, [0.0, 2.0], 50, 3)
	# against the walls
	gd._bed(Rect2(19.4, Z0 + 0.3, 16.0, 1.5), border, [0.0, 1.0, 2.0, 3.0], 42, 5)
	gd._bed(Rect2(19.0, Z1 - 1.9, 24.0, 1.5), border, [0.0, 1.0, 2.0, 3.0], 40, 6)
	gd._bed(Rect2(47.2, Z1 - 1.9, 12.4, 1.5), border, [0.0, 1.0, 2.0, 3.0], 40, 3)


func _side_trees() -> void:
	# tall silver birches by the arch
	gd.tree(Vector3(20.8, 0, -1.3), 15.0, 4.0, 1.0, true, "t_leaf", Color(1.05, 1.03, 0.92), 0.34)
	gd.tree(Vector3(19.8, 0, 6.2), 14.0, 3.6, 0.9, true, "t_leaf", Color(1.05, 1.03, 0.92), 0.3)
	# great trees leaning over the gazebo
	gd.tree(Vector3(48.5, 0, -3.5), 17.5, 7.5, 1.0)
	gd.tree(Vector3(50.0, 0, 11.5), 16.0, 6.5, 0.9, false, "t_leaf", Color(1.06, 1.05, 0.86))
	gd.tree(Vector3(41.0, 0, -14.0), 15.0, 6.0, 0.9)
	gd.tree(Vector3(30.0, 0, 19.0), 12.0, 4.6, 0.9, false, "t_leaf", Color(0.96, 1.02, 0.96))
	gd.tree(Vector3(56.0, 0, 21.0), 13.0, 5.0, 0.8)
	for bp in [Vector3(58.0, 0, -13.0), Vector3(58.3, 0, -6.0), Vector3(58.2, 0, 3.0), Vector3(47.5, 0, 24.0), Vector3(21.0, 0, 13.0), Vector3(32.0, 0, -16.5), Vector3(38.0, 0, 15.0)]:
		var s := rng.randf_range(0.9, 1.4)
		gd.shrub(bp + Vector3(0, s * 0.7, 0), Vector3(s * 1.2, s, s * 1.2), Color(0.25, 0.44, 0.16))
		gd._blk(bp.x - s, bp.z - s, bp.x + s, bp.z + s)
