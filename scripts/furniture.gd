extends RefCounted
## Procedural furniture & props. Local convention: origin on the floor at the footprint centre,
## the "front" of the object faces local +Z, Y is up. All functions take a world transform `xf`.

const Geo = preload("res://scripts/geo.gd")

const DARK_WOOD := Color(0.28, 0.16, 0.10)
const MAHOGANY := Color(0.40, 0.19, 0.11)
const WALNUT := Color(0.36, 0.24, 0.15)
const OAK := Color(0.66, 0.47, 0.28)
const LIGHT_OAK := Color(0.80, 0.62, 0.40)
const CREAM := Color(0.92, 0.89, 0.80)
const WHITE := Color(0.95, 0.95, 0.93)
const BRASS := Color(0.85, 0.66, 0.32)
const IRON := Color(0.12, 0.12, 0.12)
const LEATHER_RED := Color(0.44, 0.15, 0.10)
const LEATHER_BROWN := Color(0.45, 0.24, 0.15)

const BOOK_COLS := [
	Color(0.45, 0.10, 0.08), Color(0.12, 0.26, 0.16), Color(0.10, 0.16, 0.32), Color(0.36, 0.22, 0.12),
	Color(0.62, 0.47, 0.28), Color(0.14, 0.10, 0.08), Color(0.52, 0.30, 0.14), Color(0.24, 0.30, 0.36),
	Color(0.58, 0.52, 0.36), Color(0.32, 0.08, 0.12), Color(0.18, 0.34, 0.34), Color(0.70, 0.62, 0.45),
]

static var rng := RandomNumberGenerator.new()


static func X(x: float, y: float, z: float, rot_deg: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(rot_deg)), Vector3(x, y, z))


static func B(g: Geo, m: String, xf: Transform3D, c: Vector3, s: Vector3, col: Color, collide: bool = false, faces: int = 63) -> void:
	g.box(m, xf * c, s, col, xf.basis, collide, faces)


static func C(g: Geo, m: String, xf: Transform3D, base: Vector3, r0: float, r1: float, h: float, segs: int, col: Color) -> void:
	g.cyl(m, xf * Transform3D(Basis.IDENTITY, base), r0, r1, h, segs, col)


static func S(g: Geo, m: String, xf: Transform3D, c: Vector3, r: Vector3, col: Color, segs: int = 10, rings: int = 6) -> void:
	g.ellipsoid(m, xf * c, r, segs, rings, col, xf.basis)


static func R(g: Geo, m: String, xf: Transform3D, a: Vector3, b: Vector3, r: float, col: Color, segs: int = 8) -> void:
	g.rod(m, xf * a, xf * b, r, segs, col)


static func vary(c: Color, amt: float = 0.15) -> Color:
	var f := rng.randf_range(1.0 - amt, 1.0 + amt)
	return Color(c.r * f, c.g * f, c.b * f, c.a)


static func turned_leg(g: Geo, m: String, xf: Transform3D, pos: Vector3, h: float, col: Color, r: float = 0.028) -> void:
	B(g, m, xf, pos + Vector3(0, h - 0.07, 0), Vector3(r * 2.2, 0.14, r * 2.2), col)
	C(g, m, xf, pos, r * 0.8, r, h * 0.32, 8, col)
	S(g, m, xf, pos + Vector3(0, h * 0.42, 0), Vector3(r * 1.6, h * 0.1, r * 1.6), col, 8, 5)
	C(g, m, xf, pos + Vector3(0, h * 0.5, 0), r * 0.9, r * 1.1, h * 0.5 - 0.14, 8, col)


# ------------------------------------------------------------------ tables & seating

static func table(g: Geo, xf: Transform3D, w: float, d: float, h: float, top_col: Color, leg_col: Color, turned: bool = true) -> void:
	B(g, "wood_gloss", xf, Vector3(0, h - 0.022, 0), Vector3(w, 0.044, d), top_col)
	B(g, "wood", xf, Vector3(0, h - 0.1, d / 2 - 0.07), Vector3(w - 0.14, 0.11, 0.025), leg_col)
	B(g, "wood", xf, Vector3(0, h - 0.1, -d / 2 + 0.07), Vector3(w - 0.14, 0.11, 0.025), leg_col)
	B(g, "wood", xf, Vector3(w / 2 - 0.07, h - 0.1, 0), Vector3(0.025, 0.11, d - 0.14), leg_col)
	B(g, "wood", xf, Vector3(-w / 2 + 0.07, h - 0.1, 0), Vector3(0.025, 0.11, d - 0.14), leg_col)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var p := Vector3(sx * (w / 2 - 0.08), 0, sz * (d / 2 - 0.08))
			if turned:
				turned_leg(g, "wood", xf, p, h - 0.044, leg_col, 0.03)
			else:
				B(g, "wood", xf, p + Vector3(0, (h - 0.044) / 2, 0), Vector3(0.055, h - 0.044, 0.055), leg_col)
	g.collider(xf * Vector3(0, h / 2, 0), Vector3(w, h, d), xf.basis)


static func round_table(g: Geo, xf: Transform3D, r: float, h: float, col: Color) -> void:
	C(g, "wood_gloss", xf, Vector3(0, h - 0.035, 0), r, r, 0.035, 20, col)
	C(g, "wood", xf, Vector3(0, 0.08, 0), 0.04, 0.035, h - 0.1, 10, col)
	S(g, "wood", xf, Vector3(0, h * 0.45, 0), Vector3(0.06, 0.08, 0.06), col)
	for i in 3:
		var a := TAU * i / 3.0
		g.beam("wood", xf * Vector3(0, 0.08, 0), xf * Vector3(cos(a) * r * 0.7, 0.02, sin(a) * r * 0.7), 0.04, 0.04, col)


static func chair(g: Geo, xf: Transform3D, col: Color, cushion: Color = Color(0, 0, 0, 0)) -> void:
	B(g, "wood", xf, Vector3(0, 0.45, 0), Vector3(0.44, 0.04, 0.42), col)
	for sx in [-1, 1]:
		B(g, "wood", xf, Vector3(sx * 0.19, 0.215, 0.18), Vector3(0.035, 0.43, 0.035), col)
		B(g, "wood", xf, Vector3(sx * 0.19, 0.48, -0.19), Vector3(0.04, 0.96, 0.04), col)
		B(g, "wood", xf, Vector3(sx * 0.19, 0.12, 0), Vector3(0.02, 0.025, 0.36), col)
	B(g, "wood", xf, Vector3(0, 0.9, -0.19), Vector3(0.42, 0.09, 0.035), col)
	B(g, "wood", xf, Vector3(0, 0.62, -0.19), Vector3(0.38, 0.03, 0.025), col)
	for i in 3:
		B(g, "wood", xf, Vector3(-0.09 + i * 0.09, 0.76, -0.19), Vector3(0.035, 0.26, 0.018), col)
	if cushion.a > 0.0:
		B(g, "fabric", xf, Vector3(0, 0.485, 0.01), Vector3(0.38, 0.035, 0.36), cushion)


static func sofa(g: Geo, xf: Transform3D, w: float, col: Color, leather: bool = true, pillows: Color = Color(0.82, 0.78, 0.68)) -> void:
	var m := "leather" if leather else "fabric"
	B(g, m, xf, Vector3(0, 0.26, 0), Vector3(w, 0.3, 0.86), col)
	var n := 3 if w > 1.9 else 2
	var cw := (w - 0.36) / n
	for i in n:
		var x := -w / 2 + 0.18 + cw * (i + 0.5)
		B(g, m, xf, Vector3(x, 0.47, 0.06), Vector3(cw - 0.015, 0.13, 0.68), vary(col, 0.04))
		B(g, m, xf, Vector3(x, 0.72, -0.24), Vector3(cw - 0.02, 0.38, 0.16), vary(col, 0.04), false)
	B(g, m, xf, Vector3(0, 0.62, -0.36), Vector3(w - 0.2, 0.62, 0.14), col)
	for sx in [-1, 1]:
		B(g, m, xf, Vector3(sx * (w / 2 - 0.1), 0.45, 0.0), Vector3(0.2, 0.32, 0.86), col)
		R(g, m, xf, Vector3(sx * (w / 2 - 0.1), 0.62, -0.43), Vector3(sx * (w / 2 - 0.1), 0.62, 0.45), 0.12, col, 10)
		for sz in [-1, 1]:
			C(g, "wood", xf, Vector3(sx * (w / 2 - 0.08), 0, sz * 0.36), 0.025, 0.035, 0.11, 8, DARK_WOOD)
	S(g, "fabric", xf, Vector3(-w / 2 + 0.38, 0.68, -0.18), Vector3(0.2, 0.18, 0.07), pillows)
	S(g, "fabric", xf, Vector3(w / 2 - 0.38, 0.68, -0.18), Vector3(0.2, 0.18, 0.07), pillows.darkened(0.15))
	g.collider(xf * Vector3(0, 0.42, 0), Vector3(w, 0.84, 0.86), xf.basis)


static func armchair(g: Geo, xf: Transform3D, col: Color, wing: bool = false, leather: bool = true) -> void:
	var m := "leather" if leather else "fabric"
	B(g, m, xf, Vector3(0, 0.26, 0.02), Vector3(0.9, 0.3, 0.82), col)
	B(g, m, xf, Vector3(0, 0.47, 0.07), Vector3(0.56, 0.13, 0.64), vary(col, 0.05))
	var bh := 1.05 if wing else 0.82
	B(g, m, xf, Vector3(0, 0.25 + bh / 2, -0.32), Vector3(0.7, bh, 0.18), col)
	R(g, m, xf, Vector3(-0.35, 0.25 + bh, -0.32), Vector3(0.35, 0.25 + bh, -0.32), 0.09, col)
	for sx in [-1, 1]:
		B(g, m, xf, Vector3(sx * 0.37, 0.48, 0.02), Vector3(0.17, 0.36, 0.82), col)
		R(g, m, xf, Vector3(sx * 0.37, 0.66, -0.38), Vector3(sx * 0.37, 0.66, 0.43), 0.1, col, 10)
		if wing:
			B(g, m, xf, Vector3(sx * 0.36, 0.98, -0.2), Vector3(0.12, 0.5, 0.36), col)
		for sz in [-1, 1]:
			C(g, "wood", xf, Vector3(sx * 0.38, 0, sz * 0.33), 0.022, 0.032, 0.11, 8, DARK_WOOD)
	if wing:
		# button tufting on the back
		for iy in 3:
			for ix in 3:
				S(g, m, xf, Vector3(-0.2 + ix * 0.2, 0.62 + iy * 0.2, -0.225), Vector3(0.018, 0.018, 0.01), col.darkened(0.35), 6, 4)
	g.collider(xf * Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.85), xf.basis)


static func ottoman(g: Geo, xf: Transform3D, col: Color) -> void:
	B(g, "leather", xf, Vector3(0, 0.33, 0), Vector3(0.62, 0.2, 0.46), col)
	for iy in 2:
		for ix in 3:
			S(g, "leather", xf, Vector3(-0.18 + ix * 0.18, 0.43, -0.08 + iy * 0.16), Vector3(0.016, 0.01, 0.016), col.darkened(0.35), 6, 4)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			turned_leg(g, "wood", xf, Vector3(sx * 0.26, 0, sz * 0.18), 0.23, DARK_WOOD, 0.022)


static func stool(g: Geo, xf: Transform3D, col: Color) -> void:
	C(g, "wood", xf, Vector3(0, 0.6, 0), 0.17, 0.17, 0.04, 14, col)
	for i in 3:
		var a := TAU * i / 3.0
		g.beam("wood", xf * Vector3(cos(a) * 0.1, 0.6, sin(a) * 0.1), xf * Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), 0.03, 0.03, col)


# ------------------------------------------------------------------ storage

static func books(g: Geo, xf: Transform3D, x0: float, x1: float, y: float, max_h: float, zb: float, depth: float, fill: float = 0.92) -> void:
	var x := x0 + 0.01
	while x < x1 - 0.03:
		var r := rng.randf()
		if r > fill:
			x += rng.randf_range(0.04, 0.18)
			continue
		if r < 0.05 and x1 - x > 0.32:
			var n := rng.randi_range(2, 5)
			var yy := y
			var bw := rng.randf_range(0.16, 0.25)
			for k in n:
				var th := rng.randf_range(0.025, 0.05)
				B(g, "book", xf, Vector3(x + bw / 2 + rng.randf_range(-0.01, 0.01), yy + th / 2, zb + depth * 0.45), Vector3(bw, th, depth * 0.85), vary(BOOK_COLS[rng.randi() % BOOK_COLS.size()], 0.2), false, Geo.NO_BOTTOM)
				yy += th
			x += bw + 0.02
			continue
		var bt := rng.randf_range(0.022, 0.055)
		var bh := minf(rng.randf_range(0.17, 0.31), max_h)
		var bd := rng.randf_range(depth * 0.75, depth)
		var col: Color = vary(BOOK_COLS[rng.randi() % BOOK_COLS.size()], 0.22)
		B(g, "book", xf, Vector3(x + bt / 2, y + bh / 2, zb + bd / 2), Vector3(bt, bh, bd), col, false, 63 - 8 - 32)
		if rng.randf() < 0.3:
			B(g, "brass", xf, Vector3(x + bt / 2, y + bh * 0.8, zb + bd + 0.001), Vector3(bt * 0.8, 0.01, 0.002), BRASS, false, 16)
		x += bt + 0.002


static func bookshelf(g: Geo, xf: Transform3D, w: float, h: float, d: float, shelves: int, wood: Color, fill: float = 0.92, base_cab: bool = false) -> void:
	var t := 0.03
	B(g, "wood", xf, Vector3(-w / 2 + t / 2, h / 2, 0), Vector3(t, h, d), wood)
	B(g, "wood", xf, Vector3(w / 2 - t / 2, h / 2, 0), Vector3(t, h, d), wood)
	B(g, "wood", xf, Vector3(0, h - t / 2, 0), Vector3(w, t, d), wood)
	B(g, "wood", xf, Vector3(0, h / 2, -d / 2 + 0.01), Vector3(w, h, 0.02), wood.darkened(0.2))
	B(g, "wood", xf, Vector3(0, 0.05, 0.005), Vector3(w, 0.1, d - 0.01), wood)
	B(g, "wood", xf, Vector3(0, h + 0.03, 0.015), Vector3(w + 0.06, 0.06, d + 0.03), wood)
	var y0 := 0.1
	if base_cab:
		y0 = 0.86
		B(g, "wood", xf, Vector3(0, 0.45, 0.04), Vector3(w, 0.82, d + 0.08), wood)
		B(g, "wood", xf, Vector3(0, 0.875, 0.05), Vector3(w + 0.02, 0.03, d + 0.12), wood)
		var nd := maxi(1, int(round(w / 0.5)))
		var dw := (w - 0.08) / nd
		for i in nd:
			var x := -w / 2 + 0.04 + dw * (i + 0.5)
			B(g, "wood", xf, Vector3(x, 0.45, d / 2 + 0.085), Vector3(dw - 0.08, 0.62, 0.012), wood.lightened(0.05))
			S(g, "brass", xf, Vector3(x + (dw / 2 - 0.08) * (1 if i % 2 == 0 else -1), 0.55, d / 2 + 0.1), Vector3(0.012, 0.012, 0.012), BRASS, 6, 4)
	var dividers := maxi(1, int(round(w / 0.9)))
	var sec := (w - t * 2) / dividers
	for k in range(1, dividers):
		B(g, "wood", xf, Vector3(-w / 2 + t + sec * k, (y0 + h) / 2, 0), Vector3(0.025, h - y0, d - 0.02), wood)
	var gap := (h - t - y0) / shelves
	for s in shelves:
		var sy := y0 + s * gap
		B(g, "wood", xf, Vector3(0, sy + t / 2, 0.0), Vector3(w - 2 * t, t, d - 0.02), wood)
		for k in dividers:
			var sx0 := -w / 2 + t + sec * k + 0.015
			books(g, xf, sx0, sx0 + sec - 0.03, sy + t, gap - t - 0.03, -d / 2 + 0.025, d - 0.05, fill)
	g.collider(xf * Vector3(0, h / 2, 0), Vector3(w, h, d), xf.basis)


static func glass_cabinet(g: Geo, xf: Transform3D, w: float, h: float, d: float, col: Color) -> void:
	B(g, "wood", xf, Vector3(0, h / 2, -d / 2 + 0.01), Vector3(w, h, 0.02), col.darkened(0.2))
	B(g, "wood", xf, Vector3(-w / 2 + 0.02, h / 2, 0), Vector3(0.04, h, d), col)
	B(g, "wood", xf, Vector3(w / 2 - 0.02, h / 2, 0), Vector3(0.04, h, d), col)
	B(g, "wood", xf, Vector3(0, h + 0.04, 0.01), Vector3(w + 0.08, 0.08, d + 0.04), col)
	B(g, "wood", xf, Vector3(0, 0.42, 0.0), Vector3(w, 0.84, d), col)
	B(g, "wood", xf, Vector3(0, 0.85, 0.015), Vector3(w + 0.03, 0.03, d + 0.04), col)
	for sx in [-1, 1]:
		B(g, "wood", xf, Vector3(sx * w / 4, 0.42, d / 2 + 0.006), Vector3(w / 2 - 0.06, 0.66, 0.012), col.lightened(0.06))
		S(g, "brass", xf, Vector3(sx * 0.04, 0.6, d / 2 + 0.02), Vector3(0.012, 0.012, 0.012), BRASS, 6, 4)
	# glazed upper doors with leaded tracery
	var gy0 := 0.88
	var gh := h - gy0 - 0.02
	for sx in [-1, 1]:
		var cx: float = sx * w / 4
		var dw := w / 2 - 0.03
		B(g, "wood", xf, Vector3(cx, gy0 + gh / 2, d / 2 - 0.01), Vector3(dw, 0.05, 0.03), col, false)
		for e in [[0.0, gy0 + 0.025, dw, 0.05], [0.0, gy0 + gh - 0.025, dw, 0.05], [-dw / 2 + 0.025, gy0 + gh / 2, 0.05, gh], [dw / 2 - 0.025, gy0 + gh / 2, 0.05, gh]]:
			B(g, "wood", xf, Vector3(cx + e[0], e[1], d / 2 - 0.01), Vector3(e[2], e[3], 0.03), col)
		for k in 3:
			var yy := gy0 + gh * (k + 1) / 4.0
			g.beam("metal", xf * Vector3(cx - dw / 2 + 0.05, yy, d / 2 - 0.008), xf * Vector3(cx, yy + 0.12, d / 2 - 0.008), 0.008, 0.008, IRON)
			g.beam("metal", xf * Vector3(cx, yy + 0.12, d / 2 - 0.008), xf * Vector3(cx + dw / 2 - 0.05, yy, d / 2 - 0.008), 0.008, 0.008, IRON)
		B(g, "glass", xf, Vector3(cx, gy0 + gh / 2, d / 2 - 0.012), Vector3(dw - 0.08, gh - 0.08, 0.004), Color.WHITE)
	for k in 3:
		var sy := gy0 + 0.02 + k * gh / 3.0
		B(g, "wood", xf, Vector3(0, sy, 0), Vector3(w - 0.08, 0.02, d - 0.06), col)
		var n := int((w - 0.2) / 0.16)
		for i in n:
			var px := -w / 2 + 0.14 + i * 0.16
			if k == 1:
				cup(g, xf * Vector3(px, sy + 0.01, 0.0), WHITE)
			else:
				plate(g, xf * Vector3(px, sy + 0.12, -d / 2 + 0.06), xf.basis * Vector3(0, 0.25, 1).normalized(), 0.1)
	g.collider(xf * Vector3(0, h / 2, 0), Vector3(w, h, d), xf.basis)


static func plate(g: Geo, center: Vector3, facing: Vector3, r: float, rim: Color = Color(0.25, 0.35, 0.65)) -> void:
	var y := facing.normalized()
	var ref := Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	var b := Basis(x, y, z)
	g.cyl("ceramic", Transform3D(b, center), r, r, 0.012, 18, rim)
	g.cyl("ceramic", Transform3D(b, center + y * 0.012), r * 0.8, r * 0.8, 0.003, 18, WHITE)


static func cup(g: Geo, pos: Vector3, col: Color) -> void:
	g.cyl("ceramic", Transform3D(Basis.IDENTITY, pos), 0.028, 0.038, 0.06, 10, col)
	g.cyl("ceramic", Transform3D(Basis.IDENTITY, pos), 0.06, 0.06, 0.006, 12, col)


static func teapot(g: Geo, pos: Vector3, col: Color) -> void:
	g.ellipsoid("ceramic", pos + Vector3(0, 0.08, 0), Vector3(0.09, 0.08, 0.09), 12, 8, col)
	g.sphere("ceramic", pos + Vector3(0, 0.17, 0), 0.02, 8, 5, col)
	g.rod("ceramic", pos + Vector3(0.07, 0.06, 0), pos + Vector3(0.15, 0.13, 0), 0.015, 6, col, 0.008)
	g.rod("ceramic", pos + Vector3(-0.08, 0.13, 0), pos + Vector3(-0.12, 0.05, 0), 0.01, 6, col)


static func dresser_plates(g: Geo, xf: Transform3D, w: float, col: Color) -> void:
	# lower cabinet
	B(g, "wood", xf, Vector3(0, 0.44, 0), Vector3(w, 0.8, 0.5), col)
	B(g, "wood_gloss", xf, Vector3(0, 0.86, 0.01), Vector3(w + 0.04, 0.04, 0.54), col)
	B(g, "wood", xf, Vector3(0, 0.03, 0), Vector3(w + 0.02, 0.06, 0.52), col.darkened(0.2))
	for i in 3:
		var x := -w / 3 + i * w / 3
		B(g, "wood", xf, Vector3(x, 0.72, 0.255), Vector3(w / 3 - 0.04, 0.14, 0.012), col.lightened(0.05))
		S(g, "brass", xf, Vector3(x, 0.72, 0.27), Vector3(0.03, 0.012, 0.012), BRASS, 6, 4)
		B(g, "wood", xf, Vector3(x, 0.35, 0.255), Vector3(w / 3 - 0.04, 0.5, 0.012), col.lightened(0.05))
		S(g, "brass", xf, Vector3(x + 0.1, 0.4, 0.27), Vector3(0.012, 0.012, 0.012), BRASS, 6, 4)
	# hutch
	var hy := 0.88
	var hh := 1.2
	B(g, "wood", xf, Vector3(0, hy + hh / 2, -0.24), Vector3(w, hh, 0.02), col.darkened(0.25))
	for sx in [-1, 1]:
		B(g, "wood", xf, Vector3(sx * (w / 2 - 0.02), hy + hh / 2, -0.11), Vector3(0.04, hh, 0.28), col)
	B(g, "wood", xf, Vector3(0, hy + hh + 0.03, -0.1), Vector3(w + 0.08, 0.06, 0.34), col)
	B(g, "wood", xf, Vector3(0, hy + hh - 0.06, 0.02), Vector3(w - 0.04, 0.1, 0.02), col)
	# side cupboard on left like in the anime dresser
	B(g, "wood", xf, Vector3(-w / 2 + 0.2, hy + 0.5, 0.025), Vector3(0.34, 0.95, 0.012), col.lightened(0.05))
	B(g, "wood", xf, Vector3(-w / 2 + 0.38, hy + hh / 2, -0.11), Vector3(0.03, hh, 0.26), col)
	var shelf_ys := [hy + 0.3, hy + 0.58, hy + 0.86]
	for sy in shelf_ys:
		B(g, "wood", xf, Vector3(0.19, sy, -0.12), Vector3(w - 0.42, 0.025, 0.24), col)
	var x0 := -w / 2 + 0.5
	var nplates := int((w - 0.55) / 0.27)
	for i in nplates:
		plate(g, xf * Vector3(x0 + i * 0.27, shelf_ys[2] + 0.13, -0.2), xf.basis * Vector3(0, 0.2, 1).normalized(), 0.12)
	for i in nplates + 1:
		cup(g, xf * Vector3(x0 + i * 0.22, shelf_ys[1] + 0.012, -0.1), WHITE)
		cup(g, xf * Vector3(x0 + i * 0.22, shelf_ys[0] + 0.012, -0.12), WHITE)
	teapot(g, xf * Vector3(w / 2 - 0.25, shelf_ys[0] + 0.012, -0.08), WHITE)
	g.collider(xf * Vector3(0, 0.5, 0), Vector3(w, 1.0, 0.52), xf.basis)


static func chest_drawers(g: Geo, xf: Transform3D, w: float, h: float, d: float, col: Color, cabriole: bool = true) -> void:
	var lh := 0.12 if cabriole else 0.05
	B(g, "wood", xf, Vector3(0, lh + (h - lh) / 2, 0), Vector3(w, h - lh, d), col)
	B(g, "wood_gloss", xf, Vector3(0, h + 0.015, 0.01), Vector3(w + 0.04, 0.03, d + 0.03), col)
	var rows := 4
	var rh := (h - lh - 0.06) / rows
	for r in rows:
		var y := lh + 0.03 + rh * (r + 0.5)
		if r == rows - 1:
			for sx in [-1, 1]:
				B(g, "wood", xf, Vector3(sx * w / 4, y, d / 2 + 0.006), Vector3(w / 2 - 0.05, rh - 0.03, 0.012), col.lightened(0.05))
				B(g, "metal", xf, Vector3(sx * w / 4, y, d / 2 + 0.02), Vector3(0.1, 0.012, 0.012), IRON)
		else:
			B(g, "wood", xf, Vector3(0, y, d / 2 + 0.006), Vector3(w - 0.05, rh - 0.03, 0.012), col.lightened(0.05))
			for sx in [-1, 1]:
				B(g, "metal", xf, Vector3(sx * w / 4, y, d / 2 + 0.02), Vector3(0.12, 0.012, 0.012), IRON)
	if cabriole:
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				g.rod("wood", xf * Vector3(sx * (w / 2 - 0.04), lh + 0.01, sz * (d / 2 - 0.04)), xf * Vector3(sx * (w / 2 - 0.02), 0, sz * (d / 2 - 0.02)), 0.025, 6, col, 0.015)
	g.collider(xf * Vector3(0, h / 2, 0), Vector3(w, h, d), xf.basis)


static func wardrobe(g: Geo, xf: Transform3D, w: float, h: float, d: float, col: Color, glazed: bool = false) -> void:
	B(g, "wood", xf, Vector3(0, h / 2 + 0.04, 0), Vector3(w, h - 0.08, d), col)
	B(g, "wood", xf, Vector3(0, h + 0.03, 0.01), Vector3(w + 0.06, 0.07, d + 0.04), col)
	B(g, "wood", xf, Vector3(0, 0.04, 0), Vector3(w + 0.02, 0.08, d + 0.02), col.darkened(0.2))
	for sx in [-1, 1]:
		var cx: float = sx * w / 4
		var dw := w / 2 - 0.04
		if glazed:
			for yy in [[0.08, 0.6], [0.7, h - 0.12]]:
				var y0: float = yy[0]
				var y1: float = yy[1]
				var hh := y1 - y0
				for e in [[0.0, y0 + 0.025, dw, 0.05], [0.0, y1 - 0.025, dw, 0.05], [-dw / 2 + 0.025, (y0 + y1) / 2, 0.05, hh], [dw / 2 - 0.025, (y0 + y1) / 2, 0.05, hh]]:
					B(g, "wood", xf, Vector3(cx + e[0], e[1], d / 2 + 0.01), Vector3(e[2], e[3], 0.025), col)
				B(g, "wood", xf, Vector3(cx, (y0 + y1) / 2, d / 2 + 0.01), Vector3(0.025, hh, 0.02), col)
				for k in range(1, 4):
					B(g, "wood", xf, Vector3(cx, y0 + hh * k / 4.0, d / 2 + 0.01), Vector3(dw, 0.02, 0.02), col)
				B(g, "glass_dark", xf, Vector3(cx, (y0 + y1) / 2, d / 2 + 0.002), Vector3(dw - 0.06, hh - 0.06, 0.004), Color.WHITE)
		else:
			B(g, "wood", xf, Vector3(cx, h / 2, d / 2 + 0.008), Vector3(dw, h - 0.24, 0.016), col.lightened(0.04))
			B(g, "wood", xf, Vector3(cx, h * 0.72, d / 2 + 0.02), Vector3(dw - 0.14, h * 0.35, 0.012), col.lightened(0.08))
			B(g, "wood", xf, Vector3(cx, h * 0.3, d / 2 + 0.02), Vector3(dw - 0.14, h * 0.35, 0.012), col.lightened(0.08))
		S(g, "brass", xf, Vector3(sx * 0.05, h * 0.5, d / 2 + 0.03), Vector3(0.015, 0.015, 0.015), BRASS, 6, 4)
	g.collider(xf * Vector3(0, h / 2, 0), Vector3(w, h, d), xf.basis)


static func desk(g: Geo, xf: Transform3D, w: float, d: float, col: Color, top_col: Color = Color(0.2, 0.32, 0.22)) -> void:
	var h := 0.76
	B(g, "wood_gloss", xf, Vector3(0, h - 0.02, 0), Vector3(w, 0.04, d), col)
	B(g, "leather", xf, Vector3(0, h + 0.001, 0.02), Vector3(w - 0.3, 0.004, d - 0.2), top_col, false, 4)
	for sx in [-1, 1]:
		var px: float = sx * (w / 2 - 0.23)
		B(g, "wood", xf, Vector3(px, (h - 0.04) / 2, 0), Vector3(0.44, h - 0.04, d - 0.04), col)
		for k in 3:
			var y := 0.14 + k * 0.2
			B(g, "wood", xf, Vector3(px, y, d / 2 - 0.01), Vector3(0.38, 0.17, 0.012), col.lightened(0.06))
			B(g, "brass", xf, Vector3(px, y, d / 2 + 0.005), Vector3(0.08, 0.012, 0.012), BRASS)
	B(g, "wood", xf, Vector3(0, h - 0.1, d / 2 - 0.03), Vector3(w - 0.9, 0.12, 0.02), col.lightened(0.06))
	B(g, "wood", xf, Vector3(0, h / 2, -d / 2 + 0.03), Vector3(w - 0.9, h - 0.1, 0.02), col)
	g.collider(xf * Vector3(0, h / 2, 0), Vector3(w, h, d), xf.basis)


static func bureau(g: Geo, xf: Transform3D, col: Color) -> void:
	desk(g, xf, 1.3, 0.62, col)
	# pigeon-hole hutch on top (as in the drawing-room sketch)
	var y := 0.78
	B(g, "wood", xf, Vector3(0, y + 0.3, -0.24), Vector3(1.3, 0.6, 0.14), col)
	B(g, "wood", xf, Vector3(0, y + 0.62, -0.2), Vector3(1.36, 0.04, 0.24), col)
	for i in 5:
		B(g, "wood", xf, Vector3(-0.5 + i * 0.25, y + 0.3, -0.16), Vector3(0.02, 0.56, 0.02), col.darkened(0.1))
	for k in 2:
		B(g, "wood", xf, Vector3(0, y + 0.2 + k * 0.2, -0.16), Vector3(1.26, 0.02, 0.02), col.darkened(0.1))
	for i in 6:
		B(g, "book", xf, Vector3(-0.55 + i * 0.22, y + 0.08, -0.18), Vector3(0.16, 0.1, 0.06), Color(0.9, 0.86, 0.75))


static func bed(g: Geo, xf: Transform3D, w: float, L: float, frame: Color, sheet: Color, blanket: Color, head_h: float = 1.1) -> void:
	# headboard at local -Z
	B(g, "wood", xf, Vector3(0, head_h / 2, -L / 2 + 0.03), Vector3(w + 0.08, head_h, 0.06), frame, true)
	B(g, "wood", xf, Vector3(0, head_h + 0.02, -L / 2 + 0.03), Vector3(w + 0.14, 0.05, 0.09), frame)
	B(g, "wood", xf, Vector3(0, 0.33, L / 2 - 0.03), Vector3(w + 0.08, 0.66, 0.06), frame)
	for sx in [-1, 1]:
		B(g, "wood", xf, Vector3(sx * (w / 2 + 0.02), 0.26, 0), Vector3(0.05, 0.18, L - 0.06), frame)
		C(g, "wood", xf, Vector3(sx * (w / 2 + 0.02), 0, -L / 2 + 0.03), 0.04, 0.04, head_h + 0.08, 8, frame)
		C(g, "wood", xf, Vector3(sx * (w / 2 + 0.02), 0, L / 2 - 0.03), 0.04, 0.04, 0.74, 8, frame)
		S(g, "wood", xf, Vector3(sx * (w / 2 + 0.02), 0.76, L / 2 - 0.03), Vector3(0.05, 0.05, 0.05), frame, 8, 5)
	B(g, "fabric", xf, Vector3(0, 0.42, 0), Vector3(w, 0.2, L - 0.1), sheet)
	B(g, "fabric", xf, Vector3(0, 0.535, 0.18), Vector3(w + 0.06, 0.04, L - 0.5), blanket)
	B(g, "fabric", xf, Vector3(0, 0.38, 0.18), Vector3(w + 0.1, 0.28, 0.02), blanket, false, 63)
	for sx in [-1, 1]:
		B(g, "fabric", xf, Vector3(sx * (w / 2 + 0.04), 0.38, 0.18), Vector3(0.02, 0.32, L - 0.5), blanket)
	var np := 2 if w > 1.2 else 1
	for i in np:
		var px := 0.0 if np == 1 else (i - 0.5) * w * 0.5
		S(g, "fabric", xf, Vector3(px, 0.6, -L / 2 + 0.3), Vector3(w / np * 0.42, 0.08, 0.2), sheet.lightened(0.1))
	g.collider(xf * Vector3(0, 0.3, 0), Vector3(w + 0.1, 0.6, L), xf.basis)


# ------------------------------------------------------------------ lights (return light positions in world space)

static func floor_lamp(g: Geo, xf: Transform3D, shade: Color = Color(0.92, 0.88, 0.78)) -> Vector3:
	C(g, "brass", xf, Vector3.ZERO, 0.15, 0.13, 0.03, 14, BRASS.darkened(0.3))
	C(g, "brass", xf, Vector3(0, 0.03, 0), 0.012, 0.012, 1.45, 8, BRASS.darkened(0.3))
	C(g, "lampshade", xf, Vector3(0, 1.3, 0), 0.22, 0.13, 0.3, 16, shade)
	S(g, "bulb", xf, Vector3(0, 1.38, 0), Vector3(0.04, 0.04, 0.04), Color.WHITE, 6, 4)
	return xf * Vector3(0, 1.4, 0)


static func table_lamp(g: Geo, xf: Transform3D, shade: Color = Color(0.95, 0.82, 0.45)) -> Vector3:
	C(g, "brass", xf, Vector3.ZERO, 0.07, 0.06, 0.02, 12, BRASS)
	C(g, "brass", xf, Vector3(0, 0.02, 0), 0.012, 0.012, 0.28, 8, BRASS)
	S(g, "brass", xf, Vector3(0, 0.12, 0), Vector3(0.035, 0.05, 0.035), BRASS)
	C(g, "lampshade", xf, Vector3(0, 0.24, 0), 0.13, 0.07, 0.17, 14, shade)
	return xf * Vector3(0, 0.3, 0)


static func sconce(g: Geo, xf: Transform3D, shade: Color = Color(0.98, 0.85, 0.55)) -> Vector3:
	# xf origin on the wall surface, +Z pointing into room
	B(g, "brass", xf, Vector3(0, 0, 0.01), Vector3(0.08, 0.14, 0.02), BRASS)
	g.beam("brass", xf * Vector3(0, -0.02, 0.01), xf * Vector3(0, 0.05, 0.15), 0.015, 0.015, BRASS)
	C(g, "lampshade", xf, Vector3(0, 0.05, 0.15), 0.08, 0.05, 0.13, 12, shade)
	return xf * Vector3(0, 0.1, 0.16)


static func chandelier(g: Geo, pos: Vector3, arms: int, r: float, drop: float, shade: Color = Color(0.95, 0.92, 0.82)) -> Array:
	var lights := []
	g.rod("metal", pos, pos + Vector3(0, -drop, 0), 0.01, 6, IRON)
	var c := pos + Vector3(0, -drop, 0)
	g.ellipsoid("brass", c, Vector3(0.06, 0.1, 0.06), 10, 6, BRASS.darkened(0.4))
	for i in arms:
		var a := TAU * i / arms
		var tip := c + Vector3(cos(a) * r, 0.02, sin(a) * r)
		g.rod("metal", c, c + Vector3(cos(a) * r * 0.5, -0.1, sin(a) * r * 0.5), 0.01, 5, IRON)
		g.rod("metal", c + Vector3(cos(a) * r * 0.5, -0.1, sin(a) * r * 0.5), tip, 0.01, 5, IRON)
		g.cyl("brass", Transform3D(Basis.IDENTITY, tip), 0.025, 0.03, 0.04, 8, BRASS.darkened(0.4))
		g.cyl("lampshade", Transform3D(Basis.IDENTITY, tip + Vector3(0, -0.12, 0)), 0.1, 0.06, 0.16, 8, shade)
		g.sphere("bulb", tip + Vector3(0, -0.06, 0), 0.03, 6, 4, Color.WHITE)
		lights.append(tip + Vector3(0, -0.08, 0))
	return lights


static func pendant_cone(g: Geo, pos: Vector3, drop: float, col: Color = Color(0.08, 0.08, 0.08)) -> Vector3:
	g.rod("metal", pos, pos + Vector3(0, -drop, 0), 0.006, 5, IRON)
	var c := pos + Vector3(0, -drop, 0)
	g.cyl("metal", Transform3D(Basis.IDENTITY, c + Vector3(0, -0.16, 0)), 0.3, 0.03, 0.16, 18, col, false)
	g.sphere("bulb", c + Vector3(0, -0.2, 0), 0.05, 8, 5, Color.WHITE)
	return c + Vector3(0, -0.25, 0)


static func pendant_bowl(g: Geo, pos: Vector3, drop: float, shade: Color = Color(0.96, 0.94, 0.86)) -> Vector3:
	g.rod("metal", pos, pos + Vector3(0, -drop, 0), 0.008, 5, IRON)
	var c := pos + Vector3(0, -drop, 0)
	g.ellipsoid("lampshade", c, Vector3(0.2, 0.12, 0.2), 14, 6, shade, Basis.IDENTITY, PI)
	return c + Vector3(0, -0.05, 0)


# ------------------------------------------------------------------ fireplace

## Built on the face of a chimney breast. xf origin at floor level on the breast face, +Z into the room.
## The niche (opening) must already exist in the breast geometry: ow x oh x depth.
static func fireplace(g: Geo, xf: Transform3D, ow: float, oh: float, depth: float, white: bool = true) -> Vector3:
	var mcol := Color(0.93, 0.91, 0.86) if white else Color(0.55, 0.5, 0.44)
	var mm := "paint" if white else "stone_dressed"
	# brick lining
	B(g, "brick_soot", xf, Vector3(0, oh / 2, -depth + 0.01), Vector3(ow, oh, 0.02), Color.WHITE)
	for sx in [-1, 1]:
		B(g, "brick", xf, Vector3(sx * (ow / 2 - 0.01), oh / 2, -depth / 2), Vector3(0.02, oh, depth), Color.WHITE)
	B(g, "brick_soot", xf, Vector3(0, oh - 0.01, -depth / 2), Vector3(ow, 0.02, depth), Color.WHITE)
	B(g, "brick", xf, Vector3(0, 0.01, -depth / 2), Vector3(ow, 0.02, depth), Color(0.6, 0.6, 0.6))
	# brick slips around opening
	B(g, "brick", xf, Vector3(0, oh + 0.09, 0.01), Vector3(ow + 0.36, 0.18, 0.02), Color.WHITE)
	for sx in [-1, 1]:
		B(g, "brick", xf, Vector3(sx * (ow / 2 + 0.09), oh / 2, 0.01), Vector3(0.18, oh, 0.02), Color.WHITE)
	# mantel surround
	var sw := ow + 0.36
	for sx in [-1, 1]:
		var px: float = sx * (sw / 2 + 0.1)
		B(g, mm, xf, Vector3(px, (oh + 0.18) / 2, 0.06), Vector3(0.2, oh + 0.18, 0.12), mcol)
		B(g, mm, xf, Vector3(px, (oh + 0.18) / 2, 0.125), Vector3(0.12, oh + 0.1, 0.02), mcol.darkened(0.04))
		B(g, mm, xf, Vector3(px, 0.06, 0.07), Vector3(0.24, 0.12, 0.14), mcol)
		# scroll corbel
		R(g, mm, xf, Vector3(px - 0.1, oh + 0.3, 0.1), Vector3(px + 0.1, oh + 0.3, 0.1), 0.06, mcol)
	var fw := sw + 0.4
	B(g, mm, xf, Vector3(0, oh + 0.3, 0.06), Vector3(fw, 0.24, 0.12), mcol)
	# dentil frieze
	var nd := int(fw / 0.06)
	for i in nd:
		if i % 2 == 0:
			B(g, mm, xf, Vector3(-fw / 2 + 0.03 + i * 0.06, oh + 0.33, 0.13), Vector3(0.035, 0.06, 0.025), mcol)
	B(g, mm, xf, Vector3(0, oh + 0.25, 0.135), Vector3(fw - 0.1, 0.02, 0.02), mcol)
	B(g, mm, xf, Vector3(0, oh + 0.44, 0.1), Vector3(fw + 0.12, 0.05, 0.22), mcol)
	B(g, mm, xf, Vector3(0, oh + 0.475, 0.11), Vector3(fw + 0.18, 0.025, 0.26), mcol)
	# hearth
	B(g, "tile_hearth", xf, Vector3(0, 0.015, 0.35), Vector3(fw, 0.03, 0.6), Color.WHITE, false, 63 - 8)
	B(g, "stone_dressed", xf, Vector3(0, 0.02, 0.665), Vector3(fw + 0.04, 0.04, 0.04), Color(0.7, 0.66, 0.6))
	# grate + logs
	var gp := Vector3(0, 0.02, -depth * 0.45)
	for sx in [-1, 1]:
		B(g, "metal", xf, gp + Vector3(sx * 0.22, 0.12, 0.1), Vector3(0.025, 0.24, 0.025), IRON)
	for k in 4:
		B(g, "metal", xf, gp + Vector3(0, 0.08, -0.08 + k * 0.06), Vector3(0.48, 0.015, 0.015), IRON)
	R(g, "bark", xf, gp + Vector3(-0.2, 0.12, 0.02), gp + Vector3(0.2, 0.13, -0.04), 0.05, Color(0.3, 0.22, 0.16))
	R(g, "bark", xf, gp + Vector3(-0.18, 0.14, -0.08), gp + Vector3(0.19, 0.15, 0.06), 0.045, Color(0.32, 0.24, 0.17))
	R(g, "bark", xf, gp + Vector3(-0.05, 0.2, -0.1), gp + Vector3(0.08, 0.22, 0.08), 0.04, Color(0.25, 0.18, 0.12))
	# flames (crossed quads)
	for k in 4:
		var a := deg_to_rad(-60.0 + k * 40.0)
		var dx := Vector3(cos(a), 0, sin(a)) * 0.2
		var base := xf * (gp + Vector3(0, 0.12, 0))
		var up := xf.basis * Vector3(0, 0.42, 0)
		var dxw := xf.basis * dx
		var tint := Color(float(k) * 0.23, 0, 0)
		g.quad_uv("flame", base - dxw, base + dxw, base + dxw + up, base - dxw + up, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), tint)
	# fire tools stand (as in the anime frame)
	var tp := Vector3(sw / 2 + 0.38, 0, 0.42)
	C(g, "metal", xf, tp, 0.09, 0.09, 0.02, 10, IRON)
	R(g, "metal", xf, tp, tp + Vector3(0, 0.62, 0), 0.01, IRON)
	for k in 3:
		var off := Vector3(-0.04 + k * 0.04, 0, 0.02)
		R(g, "metal", xf, tp + off + Vector3(0, 0.08, 0), tp + off + Vector3(0, 0.66, 0), 0.006, IRON)
		S(g, "brass", xf, tp + off + Vector3(0, 0.68, 0), Vector3(0.015, 0.02, 0.015), BRASS, 6, 4)
	return xf * (gp + Vector3(0, 0.3, 0.1))


static func mantel_clock(g: Geo, xf: Transform3D) -> void:
	B(g, "wood_gloss", xf, Vector3(0, 0.02, 0), Vector3(0.26, 0.04, 0.12), MAHOGANY)
	B(g, "wood_gloss", xf, Vector3(0, 0.14, 0), Vector3(0.2, 0.2, 0.1), MAHOGANY)
	R(g, "wood_gloss", xf, Vector3(0, 0.24, -0.05), Vector3(0, 0.24, 0.05), 0.1, MAHOGANY, 14)
	C(g, "ceramic", xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Vector3(0, 0.05, -0.2), 0.065, 0.065, 0.005, 16, Color(0.96, 0.94, 0.86))
	B(g, "metal", xf, Vector3(0.015, 0.215, 0.056), Vector3(0.035, 0.006, 0.002), IRON)
	B(g, "metal", xf, Vector3(0, 0.235, 0.056), Vector3(0.005, 0.05, 0.002), IRON)


static func candle(g: Geo, pos: Vector3) -> void:
	g.cyl("brass", Transform3D(Basis.IDENTITY, pos), 0.05, 0.04, 0.02, 10, BRASS)
	g.cyl("brass", Transform3D(Basis.IDENTITY, pos), 0.012, 0.012, 0.12, 6, BRASS)
	g.cyl("matte", Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.12, 0)), 0.012, 0.012, 0.1, 8, Color(0.95, 0.92, 0.82))
	g.sphere("bulb", pos + Vector3(0, 0.235, 0), 0.008, 5, 4, Color.WHITE)


# ------------------------------------------------------------------ wall dressing

static func picture(g: Geo, xf: Transform3D, w: float, h: float, frame: Color, seed_v: int) -> void:
	# xf origin at picture centre on the wall, +Z out of the wall
	var t := 0.05
	B(g, "wood_gloss", xf, Vector3(0, h / 2 - t / 2, 0.02), Vector3(w, t, 0.04), frame)
	B(g, "wood_gloss", xf, Vector3(0, -h / 2 + t / 2, 0.02), Vector3(w, t, 0.04), frame)
	B(g, "wood_gloss", xf, Vector3(-w / 2 + t / 2, 0, 0.02), Vector3(t, h - 2 * t, 0.04), frame)
	B(g, "wood_gloss", xf, Vector3(w / 2 - t / 2, 0, 0.02), Vector3(t, h - 2 * t, 0.04), frame)
	B(g, "matte", xf, Vector3(0, 0, 0.012), Vector3(w - 2 * t, h - 2 * t, 0.01), Color(0.92, 0.9, 0.84))
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var iw := w - 2 * t - 0.06
	var ih := h - 2 * t - 0.06
	var sky := Color(0.45, 0.58, 0.68).lerp(Color(0.7, 0.62, 0.5), r.randf())
	var hill := Color(0.28, 0.38, 0.22).lerp(Color(0.18, 0.25, 0.3), r.randf())
	var horizon := r.randf_range(0.3, 0.55)
	B(g, "matte", xf, Vector3(0, ih * (horizon / 2), 0.018), Vector3(iw, ih * (1 - horizon), 0.004), sky)
	B(g, "matte", xf, Vector3(0, -ih / 2 + ih * horizon / 2, 0.018), Vector3(iw, ih * horizon, 0.004), hill)
	for k in 3:
		var hx := r.randf_range(-iw / 3, iw / 3)
		var hw := r.randf_range(iw * 0.3, iw * 0.6)
		var hh2 := r.randf_range(ih * 0.08, ih * 0.22)
		g.ellipsoid("matte", xf * Vector3(hx, -ih / 2 + ih * horizon, 0.02), Vector3(hw / 2, hh2, 0.003), 10, 4, hill.darkened(0.1 + k * 0.08), xf.basis, PI / 2)
	if r.randf() < 0.6:
		g.ellipsoid("matte", xf * Vector3(r.randf_range(-iw / 3, iw / 3), ih * 0.25, 0.021), Vector3(0.025, 0.025, 0.002), 8, 4, Color(0.95, 0.9, 0.7), xf.basis)


## Rectangles of floor covered by rugs: [centre, w, d], used to pick the footstep sound.
static var rug_areas: Array = []


static func rug(g: Geo, center: Vector3, w: float, d: float, rot_deg: float, m: String) -> void:
	rug_areas.append([center, w, d])
	var b := Basis(Vector3.UP, deg_to_rad(rot_deg))
	var c := center + Vector3(0, 0.006, 0)
	var a := c + b * Vector3(-w / 2, 0, d / 2)
	var bb := c + b * Vector3(w / 2, 0, d / 2)
	var cc := c + b * Vector3(w / 2, 0, -d / 2)
	var dd := c + b * Vector3(-w / 2, 0, -d / 2)
	g.quad_uv(m, a, bb, cc, dd, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


## Gathered curtain hanging from `top_a` to `top_b`, `normal` points away from the window into the room.
static func curtain(g: Geo, top_a: Vector3, top_b: Vector3, h: float, normal: Vector3, col: Color, m: String = "fabric", folds: int = 8, gather: float = 0.0) -> void:
	var along := top_b - top_a
	var L := along.length()
	var ah := along / L
	var n := normal.normalized()
	var segs := folds * 6
	var amp := 0.03
	var k := TAU * folds / L
	var front_ok := ah.cross(Vector3.UP).dot(n) > 0.0
	var pts := []
	var nrms := []
	for i in segs + 1:
		var t := float(i) / segs
		var d := amp * sin(t * TAU * folds)
		var dd := amp * k * cos(t * TAU * folds)
		pts.append(top_a + along * t + n * d)
		nrms.append((n - ah * dd).normalized())
	var down := Vector3(0, -h, 0)
	for side in [1.0, -1.0]:
		var off: Vector3 = Vector3.ZERO if side > 0 else -n * 0.012
		var c2 := col if side > 0 else col.darkened(0.12)
		for i in segs:
			var p0: Vector3 = pts[i] + off
			var p1: Vector3 = pts[i + 1] + off
			var q0 := p0 + down
			var q1 := p1 + down
			var n0: Vector3 = nrms[i] * side
			var n1: Vector3 = nrms[i + 1] * side
			var u0 := Vector2(float(i) / segs * L, 0)
			var u1 := Vector2(float(i + 1) / segs * L, 0)
			var u0t := Vector2(u0.x, h)
			var u1t := Vector2(u1.x, h)
			if front_ok == (side > 0):
				g.tri(m, q0, q1, p1, n0, n1, n1, u0, u1, u1t, c2)
				g.tri(m, q0, p1, p0, n0, n1, n0, u0, u1t, u0t, c2)
			else:
				g.tri(m, q0, p1, q1, n0, n1, n1, u0, u1t, u1, c2)
				g.tri(m, q0, p0, p1, n0, n0, n1, u0, u0t, u1t, c2)
	g.rod("brass", top_a - ah * 0.12 + Vector3(0, 0.04, 0), top_b + ah * 0.12 + Vector3(0, 0.04, 0), 0.012, 6, BRASS.darkened(0.3))


static func cork_board(g: Geo, xf: Transform3D, w: float, h: float) -> void:
	B(g, "wood", xf, Vector3(0, 0, 0.012), Vector3(w + 0.06, h + 0.06, 0.024), OAK)
	B(g, "matte", xf, Vector3(0, 0, 0.026), Vector3(w, h, 0.006), Color(0.72, 0.56, 0.38))
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for i in 5:
		var pw := r.randf_range(0.12, 0.2)
		var ph := r.randf_range(0.14, 0.24)
		var px := r.randf_range(-w / 2 + pw / 2 + 0.02, w / 2 - pw / 2 - 0.02)
		var py := r.randf_range(-h / 2 + ph / 2 + 0.02, h / 2 - ph / 2 - 0.02)
		B(g, "matte", xf, Vector3(px, py, 0.031 + i * 0.0005), Vector3(pw, ph, 0.002), Color(0.96, 0.95, 0.9))
		for k in 3:
			B(g, "matte", xf, Vector3(px, py + ph * 0.25 - k * 0.04, 0.033 + i * 0.0005), Vector3(pw * 0.7, 0.006, 0.001), Color(0.3, 0.3, 0.35))
		S(g, "ceramic", xf, Vector3(px, py + ph / 2 - 0.02, 0.035), Vector3(0.008, 0.008, 0.008), Color(0.8, 0.2, 0.15), 6, 4)


static func wall_clock(g: Geo, xf: Transform3D) -> void:
	C(g, "wood_gloss", xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Vector3(0, 0, 0), 0.17, 0.17, 0.04, 20, DARK_WOOD)
	C(g, "ceramic", xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Vector3(0, 0.04, 0), 0.14, 0.14, 0.006, 20, CREAM)
	B(g, "metal", xf, Vector3(0.03, 0.0, 0.05), Vector3(0.07, 0.008, 0.003), IRON)
	B(g, "metal", xf, Vector3(0, 0.05, 0.051), Vector3(0.006, 0.1, 0.003), IRON)


static func mirror(g: Geo, xf: Transform3D, w: float, h: float, frame: Color) -> void:
	B(g, "wood_gloss", xf, Vector3(0, 0, 0.015), Vector3(w + 0.08, h + 0.08, 0.03), frame)
	B(g, "mirror", xf, Vector3(0, 0, 0.032), Vector3(w, h, 0.004), Color.WHITE)


# ------------------------------------------------------------------ kitchen & bath

static func base_cabinets(g: Geo, xf: Transform3D, w: float, col: Color, sink_at: float = 999.0, washer_at: float = 999.0) -> void:
	var h := 0.88
	var d := 0.6
	B(g, "wood", xf, Vector3(0, 0.06, -0.03), Vector3(w, 0.12, d - 0.06), col.darkened(0.35))
	B(g, "wood", xf, Vector3(0, 0.5, -0.02), Vector3(w, 0.76, d - 0.04), col)
	B(g, "stone_dressed", xf, Vector3(0, h + 0.02, 0.01), Vector3(w + 0.02, 0.04, d + 0.02), Color(0.92, 0.88, 0.8))
	var n := int(round(w / 0.5))
	var dw := w / n
	for i in n:
		var x := -w / 2 + dw * (i + 0.5)
		if absf(x - washer_at) < dw * 0.6:
			B(g, "paint", xf, Vector3(x, 0.47, d / 2 - 0.02), Vector3(dw - 0.02, 0.8, 0.02), WHITE)
			C(g, "metal", xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Vector3(x, d / 2 - 0.02, -0.42), 0.17, 0.17, 0.02, 20, Color(0.6, 0.62, 0.65))
			C(g, "glass_dark", xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Vector3(x, d / 2, -0.42), 0.13, 0.13, 0.01, 20, Color.WHITE)
			continue
		B(g, "wood", xf, Vector3(x, 0.78, d / 2 - 0.02), Vector3(dw - 0.03, 0.14, 0.02), col.lightened(0.05))
		B(g, "wood", xf, Vector3(x, 0.4, d / 2 - 0.02), Vector3(dw - 0.03, 0.55, 0.02), col.lightened(0.05))
		B(g, "wood", xf, Vector3(x, 0.4, d / 2 - 0.005), Vector3(dw - 0.13, 0.4, 0.012), col.lightened(0.1))
		S(g, "brass", xf, Vector3(x, 0.78, d / 2 + 0.005), Vector3(0.025, 0.01, 0.01), BRASS, 6, 4)
		S(g, "brass", xf, Vector3(x + dw / 2 - 0.07, 0.55, d / 2 + 0.005), Vector3(0.012, 0.012, 0.012), BRASS, 6, 4)
	if sink_at < 900.0:
		B(g, "ceramic", xf, Vector3(sink_at, h + 0.05, 0.02), Vector3(0.62, 0.03, 0.46), WHITE)
		B(g, "metal", xf, Vector3(sink_at, h + 0.066, 0.02), Vector3(0.52, 0.004, 0.36), Color(0.42, 0.44, 0.46), false, 4)
		B(g, "metal", xf, Vector3(sink_at, h + 0.07, 0.02), Vector3(0.05, 0.002, 0.05), Color(0.15, 0.15, 0.15), false, 4)
		var fp := Vector3(sink_at, h + 0.065, -0.22)
		C(g, "metal", xf, fp, 0.02, 0.018, 0.25, 8, Color(0.75, 0.75, 0.78))
		R(g, "metal", xf, fp + Vector3(0, 0.25, 0), fp + Vector3(0, 0.3, 0.12), 0.013, Color(0.75, 0.75, 0.78))
		R(g, "metal", xf, fp + Vector3(0, 0.3, 0.12), fp + Vector3(0, 0.22, 0.2), 0.012, Color(0.75, 0.75, 0.78))
	g.collider(xf * Vector3(0, h / 2, 0), Vector3(w, h, d), xf.basis)


static func wall_cabinets(g: Geo, xf: Transform3D, w: float, col: Color) -> void:
	# xf origin on floor under the cabinets against the wall
	var y0 := 1.5
	var h := 0.8
	var d := 0.34
	B(g, "wood", xf, Vector3(0, y0 + h / 2, -0.3 + d / 2), Vector3(w, h, d), col)
	B(g, "wood", xf, Vector3(0, y0 + h + 0.03, -0.3 + d / 2 + 0.01), Vector3(w + 0.04, 0.06, d + 0.04), col)
	var n := int(round(w / 0.45))
	var dw := w / n
	for i in n:
		var x := -w / 2 + dw * (i + 0.5)
		B(g, "wood", xf, Vector3(x, y0 + h / 2, -0.3 + d + 0.008), Vector3(dw - 0.03, h - 0.04, 0.016), col.lightened(0.05))
		B(g, "wood", xf, Vector3(x, y0 + h / 2, -0.3 + d + 0.02), Vector3(dw - 0.14, h - 0.18, 0.012), col.lightened(0.1))
		S(g, "brass", xf, Vector3(x + dw / 2 - 0.06, y0 + 0.1, -0.3 + d + 0.03), Vector3(0.012, 0.012, 0.012), BRASS, 6, 4)
	# under-cabinet lights
	B(g, "bulb", xf, Vector3(0, y0 - 0.005, -0.3 + d - 0.05), Vector3(w - 0.2, 0.01, 0.03), Color.WHITE)


static func range_cooker(g: Geo, xf: Transform3D, col: Color = Color(0.32, 0.42, 0.34)) -> void:
	var w := 1.0
	B(g, "paint", xf, Vector3(0, 0.45, 0), Vector3(w, 0.9, 0.65), col)
	B(g, "metal", xf, Vector3(0, 0.92, 0), Vector3(w + 0.02, 0.04, 0.67), IRON)
	for sx in [-1, 1]:
		B(g, "paint", xf, Vector3(sx * w / 4, 0.42, 0.33), Vector3(w / 2 - 0.06, 0.5, 0.02), col.lightened(0.08))
		B(g, "brass", xf, Vector3(sx * w / 4, 0.64, 0.36), Vector3(0.3, 0.02, 0.02), Color(0.8, 0.8, 0.8))
		for sz in [-1, 1]:
			C(g, "metal", xf, Vector3(sx * 0.24, 0.94, sz * 0.15), 0.09, 0.09, 0.015, 12, Color(0.2, 0.2, 0.2))
	for i in 5:
		S(g, "brass", xf, Vector3(-0.3 + i * 0.15, 0.78, 0.34), Vector3(0.022, 0.022, 0.02), Color(0.85, 0.85, 0.85), 8, 4)
	# copper kettle + pot
	g.ellipsoid("copper", xf * Vector3(0.24, 1.02, 0.15), Vector3(0.1, 0.08, 0.1), 12, 6, Color(0.85, 0.48, 0.3))
	g.cyl("copper", xf * Transform3D(Basis.IDENTITY, Vector3(-0.24, 0.95, -0.15)), 0.13, 0.13, 0.14, 14, Color(0.85, 0.48, 0.3))
	g.collider(xf * Vector3(0, 0.45, 0), Vector3(w, 0.9, 0.65), xf.basis)


static func range_hood(g: Geo, xf: Transform3D, ceiling_y: float) -> void:
	var y := 1.7
	B(g, "paint", xf, Vector3(0, y + 0.1, -0.02), Vector3(1.1, 0.2, 0.6), CREAM)
	g.prism("paint", PackedVector3Array([xf * Vector3(-0.55, y + 0.2, 0.28), xf * Vector3(0.55, y + 0.2, 0.28), xf * Vector3(0.3, y + 0.55, 0.0), xf * Vector3(-0.3, y + 0.55, 0.0)]), xf.basis * Vector3(0, 0, 1), 0.01, CREAM)
	B(g, "paint", xf, Vector3(0, y + 0.37, -0.15), Vector3(1.1, 0.35, 0.3), CREAM)
	B(g, "paint", xf, Vector3(0, (y + 0.55 + ceiling_y) / 2, -0.14), Vector3(0.5, ceiling_y - y - 0.55, 0.32), CREAM)
	B(g, "bulb", xf, Vector3(0, y - 0.002, 0.05), Vector3(0.6, 0.01, 0.05), Color.WHITE)


static func fridge(g: Geo, xf: Transform3D) -> void:
	B(g, "paint", xf, Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.66), Color(0.9, 0.9, 0.86))
	B(g, "paint", xf, Vector3(0, 1.2, 0.335), Vector3(0.68, 1.15, 0.01), Color(0.93, 0.93, 0.9))
	B(g, "metal", xf, Vector3(0.28, 1.2, 0.36), Vector3(0.025, 0.3, 0.03), Color(0.7, 0.7, 0.7))
	B(g, "metal", xf, Vector3(0.28, 0.4, 0.36), Vector3(0.025, 0.2, 0.03), Color(0.7, 0.7, 0.7))
	g.collider(xf * Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.66), xf.basis)


static func bathtub(g: Geo, xf: Transform3D) -> void:
	var L := 1.65
	var w := 0.75
	# outer shell as a squashed open ellipsoid + rim
	var c := xf * Vector3(0, 0.6, 0)
	g.ellipsoid("ceramic", c, Vector3(w / 2, 0.42, L / 2), 20, 6, WHITE, xf.basis * Basis(Vector3.RIGHT, PI), PI / 2)
	g.ellipsoid("ceramic", c + Vector3(0, 0.005, 0), -Vector3(w / 2 - 0.05, 0.37, L / 2 - 0.05), 20, 6, WHITE, xf.basis, PI / 2)
	for i in 48:
		var a := TAU * i / 48.0
		var a2 := TAU * (i + 1) / 48.0
		var p0 := xf * Vector3(cos(a) * (w / 2 - 0.025), 0.6, sin(a) * (L / 2 - 0.025))
		var p1 := xf * Vector3(cos(a2) * (w / 2 - 0.025), 0.6, sin(a2) * (L / 2 - 0.025))
		g.rod("ceramic", p0, p1, 0.03, 6, WHITE)
	g.ellipsoid("ceramic", c + Vector3(0, -0.12, 0), Vector3(w / 2 - 0.08, 0.005, L / 2 - 0.12), 16, 2, Color(0.75, 0.85, 0.92), xf.basis, PI / 2)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var p := Vector3(sx * 0.25, 0, sz * 0.6)
			S(g, "brass", xf, p + Vector3(0, 0.08, 0), Vector3(0.05, 0.08, 0.05), BRASS, 8, 5)
	var tp := Vector3(0, 0.56, -L / 2 + 0.05)
	R(g, "brass", xf, tp, tp + Vector3(0, 0.3, 0), 0.015, BRASS)
	R(g, "brass", xf, tp + Vector3(0, 0.3, 0), tp + Vector3(0, 0.3, 0.15), 0.013, BRASS)
	g.collider(xf * Vector3(0, 0.3, 0), Vector3(w, 0.6, L), xf.basis)


static func toilet(g: Geo, xf: Transform3D) -> void:
	C(g, "ceramic", xf, Vector3(0, 0, 0.05), 0.12, 0.17, 0.38, 14, WHITE)
	g.ellipsoid("ceramic", xf * Vector3(0, 0.4, 0.08), Vector3(0.19, 0.04, 0.24), 14, 4, WHITE, xf.basis)
	B(g, "ceramic", xf, Vector3(0, 0.62, -0.2), Vector3(0.44, 0.38, 0.18), WHITE)
	B(g, "wood_gloss", xf, Vector3(0, 0.82, -0.2), Vector3(0.48, 0.03, 0.22), DARK_WOOD)
	B(g, "brass", xf, Vector3(0.16, 0.74, -0.1), Vector3(0.06, 0.015, 0.02), BRASS)
	g.collider(xf * Vector3(0, 0.4, -0.05), Vector3(0.45, 0.8, 0.55), xf.basis)


static func pedestal_sink(g: Geo, xf: Transform3D) -> void:
	C(g, "ceramic", xf, Vector3(0, 0, -0.1), 0.12, 0.08, 0.72, 12, WHITE)
	B(g, "ceramic", xf, Vector3(0, 0.8, -0.05), Vector3(0.58, 0.16, 0.44), WHITE)
	B(g, "metal", xf, Vector3(0, 0.885, -0.03), Vector3(0.44, 0.004, 0.3), Color(0.8, 0.84, 0.88), false, 4)
	for sx in [-1, 1]:
		C(g, "brass", xf, Vector3(sx * 0.12, 0.88, -0.22), 0.018, 0.015, 0.08, 8, BRASS)
		S(g, "brass", xf, Vector3(sx * 0.12, 0.97, -0.22), Vector3(0.03, 0.015, 0.03), BRASS, 8, 4)


static func towel_rail(g: Geo, xf: Transform3D, col: Color) -> void:
	for sx in [-1, 1]:
		R(g, "brass", xf, Vector3(sx * 0.3, 0, 0), Vector3(sx * 0.3, 0.95, 0), 0.015, BRASS)
	R(g, "brass", xf, Vector3(-0.3, 0.9, 0), Vector3(0.3, 0.9, 0), 0.012, BRASS)
	R(g, "brass", xf, Vector3(-0.3, 0.6, 0), Vector3(0.3, 0.6, 0), 0.012, BRASS)
	B(g, "fabric", xf, Vector3(0, 0.72, 0.025), Vector3(0.5, 0.38, 0.02), col)
	B(g, "fabric", xf, Vector3(0, 0.72, -0.025), Vector3(0.5, 0.38, 0.02), col)


static func mini_stove(g: Geo, xf: Transform3D, pipe_to: Vector3) -> void:
	# heat resistant bricks
	B(g, "brick", xf, Vector3(0, 0.04, 0), Vector3(0.6, 0.08, 0.6), Color.WHITE)
	C(g, "metal", xf, Vector3(0, 0.08, 0), 0.17, 0.2, 0.42, 14, Color(0.15, 0.14, 0.13))
	C(g, "metal", xf, Vector3(0, 0.5, 0), 0.21, 0.17, 0.05, 14, Color(0.12, 0.12, 0.12))
	B(g, "metal", xf, Vector3(0, 0.24, 0.17), Vector3(0.14, 0.12, 0.04), Color(0.1, 0.1, 0.1))
	B(g, "bulb", xf, Vector3(0, 0.24, 0.192), Vector3(0.1, 0.06, 0.002), Color.WHITE)
	g.cyl("copper", xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), 0.07, 0.06, 0.1, 10, Color(0.8, 0.45, 0.28))
	var p0 := xf * Vector3(0.0, 0.55, -0.12)
	var p1 := Vector3(p0.x, pipe_to.y, p0.z)
	g.rod("metal", p0, p1, 0.05, 10, Color(0.12, 0.12, 0.12))
	g.rod("metal", p1, pipe_to, 0.05, 10, Color(0.12, 0.12, 0.12))
	g.sphere("metal", p1, 0.055, 8, 6, Color(0.12, 0.12, 0.12))


# ------------------------------------------------------------------ small props

static func book_stack(g: Geo, pos: Vector3, n: int, rot: float = 0.0) -> void:
	var y := pos.y
	for k in n:
		var th := rng.randf_range(0.03, 0.07)
		var bw := rng.randf_range(0.18, 0.3)
		var bd := rng.randf_range(0.14, 0.22)
		var b := Basis(Vector3.UP, rot + rng.randf_range(-0.25, 0.25))
		g.box("book", Vector3(pos.x, y + th / 2, pos.z), Vector3(bw, th, bd), vary(BOOK_COLS[rng.randi() % BOOK_COLS.size()], 0.2), b)
		g.box("matte", Vector3(pos.x, y + th / 2, pos.z), Vector3(bw - 0.01, th - 0.008, bd + 0.004), Color(0.92, 0.88, 0.76), b, false, 16 + 32)
		y += th


static func crate(g: Geo, xf: Transform3D, s: float, col: Color = Color(0.6, 0.45, 0.3)) -> void:
	B(g, "wood", xf, Vector3(0, s / 2, 0), Vector3(s, s, s), col, true)
	for sy in [0.05, s - 0.05]:
		for f in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
			var sz := Vector3(s + 0.02, 0.06, 0.02) if f.x == 0 else Vector3(0.02, 0.06, s + 0.02)
			B(g, "wood", xf, Vector3(0, sy, 0) + f * (s / 2 + 0.005), sz, col.darkened(0.2))


static func trunk(g: Geo, xf: Transform3D, col: Color = Color(0.35, 0.2, 0.12)) -> void:
	B(g, "wood", xf, Vector3(0, 0.22, 0), Vector3(0.9, 0.44, 0.5), col, true)
	g.ellipsoid("wood", xf * Vector3(0, 0.44, 0), Vector3(0.45, 0.12, 0.25), 12, 4, col, xf.basis, PI / 2)
	for sx in [-0.3, 0.3]:
		B(g, "metal", xf, Vector3(sx, 0.3, 0), Vector3(0.04, 0.6, 0.52), IRON)
	B(g, "brass", xf, Vector3(0, 0.4, 0.255), Vector3(0.08, 0.1, 0.01), BRASS)


static func barrel(g: Geo, xf: Transform3D, col: Color = Color(0.5, 0.34, 0.2)) -> void:
	C(g, "wood", xf, Vector3.ZERO, 0.24, 0.29, 0.4, 14, col)
	C(g, "wood", xf, Vector3(0, 0.4, 0), 0.29, 0.24, 0.4, 14, col)
	for y in [0.08, 0.35, 0.45, 0.72]:
		C(g, "metal", xf, Vector3(0, y, 0), 0.27, 0.27, 0.03, 14, IRON)
	g.collider(xf * Vector3(0, 0.4, 0), Vector3(0.55, 0.8, 0.55), xf.basis)


static func jar(g: Geo, pos: Vector3, h: float, r: float, col: Color, m: String = "potion") -> void:
	g.cyl(m, Transform3D(Basis.IDENTITY, pos), r, r, h, 10, col)
	g.cyl("wood", Transform3D(Basis.IDENTITY, pos + Vector3(0, h, 0)), r * 0.7, r * 0.6, 0.03, 8, Color(0.6, 0.45, 0.3))


static func potion(g: Geo, pos: Vector3, col: Color) -> void:
	g.ellipsoid("potion", pos + Vector3(0, 0.05, 0), Vector3(0.045, 0.05, 0.045), 10, 6, col)
	g.cyl("potion", Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.09, 0)), 0.015, 0.015, 0.06, 6, col)
	g.cyl("wood", Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.15, 0)), 0.017, 0.015, 0.02, 6, Color(0.55, 0.4, 0.25))


static func pot(g: Geo, pos: Vector3, r: float, h: float, col: Color = Color(0.70, 0.40, 0.25)) -> void:
	g.cyl("matte", Transform3D(Basis.IDENTITY, pos), r * 0.75, r, h, 12, col)
	g.cyl("matte", Transform3D(Basis.IDENTITY, pos + Vector3(0, h - 0.03, 0)), r * 1.08, r * 1.08, 0.04, 12, col.darkened(0.08))
	g.cyl("ground_soil", Transform3D(Basis.IDENTITY, pos + Vector3(0, h - 0.02, 0)), r * 0.95, r * 0.95, 0.025, 12, Color.WHITE)


## Potted plant: pot + leafy clump
static func potted_plant(g: Geo, fol, pos: Vector3, r: float, h: float, plant_h: float, col: Color = Color(0.3, 0.5, 0.2), kind: String = "shrub") -> void:
	pot(g, pos, r, h)
	var top := pos + Vector3(0, h, 0)
	if kind == "frond":
		for i in 9:
			var a := TAU * i / 9.0 + rng.randf() * 0.4
			var tilt := rng.randf_range(0.2, 0.9)
			var dir := Vector3(cos(a) * sin(tilt), cos(tilt), sin(a) * sin(tilt)).normalized()
			var side := Vector3(-sin(a), 0, cos(a))
			var fwd := dir.cross(side).normalized()
			var b := Basis(side, dir, fwd).scaled(Vector3(plant_h * 0.35, plant_h, plant_h * 0.35))
			fol.add("frond", Transform3D(b, top), vary(col, 0.15), dir, 0.9)
	else:
		var n := int(18 + plant_h * 50)
		for i in n:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1.0), rng.randf_range(-1, 1)).normalized()
			var p := top + Vector3(d.x * r * 1.4, plant_h * (0.25 + 0.6 * d.y), d.z * r * 1.4)
			fol.card(kind, p, d, plant_h * 0.45, vary(col, 0.18), d, 0.6 + d.y * 0.4)


static func vase_flowers(g: Geo, fol, pos: Vector3, col: Color) -> void:
	g.ellipsoid("ceramic", pos + Vector3(0, 0.1, 0), Vector3(0.07, 0.1, 0.07), 10, 6, Color(0.85, 0.88, 0.92))
	g.cyl("ceramic", Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.18, 0)), 0.04, 0.05, 0.08, 10, Color(0.85, 0.88, 0.92))
	for i in 9:
		var a := rng.randf() * TAU
		var t := rng.randf_range(0.0, 0.5)
		var basis := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, t)
		fol.add("flower", Transform3D(basis.scaled(Vector3(0.12, 0.42, 0.12)), pos + Vector3(0, 0.18, 0)), vary(col, 0.2), Vector3.ZERO, float(i % 2) * 3.0)


static func herb_bundle(g: Geo, top: Vector3, col: Color) -> void:
	g.rod("matte", top, top + Vector3(0, -0.08, 0), 0.005, 4, Color(0.6, 0.5, 0.35))
	for k in 7:
		var off := Vector3(rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.04, 0.04))
		g.rod("matte", top + Vector3(0, -0.06, 0), top + Vector3(0, -0.35, 0) + off * 2.0, 0.008, 4, vary(col, 0.2), 0.02)
	g.cyl("matte", Transform3D(Basis.IDENTITY, top + Vector3(0, -0.1, 0)), 0.02, 0.02, 0.025, 6, Color(0.7, 0.6, 0.4))


static func ladder(g: Geo, base: Vector3, top: Vector3, col: Color) -> void:
	var dir := (top - base)
	var side := dir.cross(Vector3.UP).normalized() * 0.2
	g.rod("wood", base - side, top - side, 0.022, 6, col)
	g.rod("wood", base + side, top + side, 0.022, 6, col)
	var n := int(dir.length() / 0.3)
	for k in range(1, n):
		var p := base + dir * (float(k) / n)
		g.rod("wood", p - side, p + side, 0.015, 6, col)


static func globe(g: Geo, xf: Transform3D) -> void:
	for i in 3:
		var a := TAU * i / 3.0
		g.beam("wood", xf * Vector3(0, 0.55, 0), xf * Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), 0.03, 0.03, WALNUT)
	C(g, "wood", xf, Vector3(0, 0.5, 0), 0.04, 0.03, 0.15, 8, WALNUT)
	g.sphere("ceramic", xf * Vector3(0, 0.92, 0), 0.25, 18, 12, Color(0.55, 0.62, 0.55))
	g.ellipsoid("ceramic", xf * Vector3(0.08, 1.0, 0.19), Vector3(0.1, 0.1, 0.08), 10, 6, Color(0.75, 0.62, 0.38), xf.basis)
	g.ellipsoid("ceramic", xf * Vector3(-0.15, 0.85, 0.15), Vector3(0.08, 0.12, 0.08), 10, 6, Color(0.75, 0.62, 0.38), xf.basis)
	g.rod("brass", xf * Vector3(0, 0.62, 0), xf * Vector3(0, 1.22, 0), 0.008, 6, BRASS)
	for i in 24:
		var a := PI * i / 23.0
		g.box("brass", xf * Vector3(0, 0.92 + cos(a) * 0.28, sin(a) * 0.28), Vector3(0.012, 0.03, 0.015), BRASS, xf.basis * Basis(Vector3.RIGHT, -a))


static func coat_rack(g: Geo, xf: Transform3D, cloak: Color) -> void:
	# wall board with hooks; xf on wall, +Z out
	B(g, "wood", xf, Vector3(0, 1.7, 0.015), Vector3(1.0, 0.12, 0.03), WALNUT)
	for i in 4:
		var x := -0.36 + i * 0.24
		R(g, "brass", xf, Vector3(x, 1.7, 0.03), Vector3(x, 1.76, 0.12), 0.01, BRASS)
	# Elias' long black cloak + a lighter cape
	var cp := Vector3(-0.12, 1.72, 0.12)
	g.cyl("fabric", xf * Transform3D(Basis.IDENTITY, cp + Vector3(0, -1.55, 0)), 0.26, 0.09, 1.55, 12, cloak, false)
	g.cyl("fabric", xf * Transform3D(Basis.IDENTITY, Vector3(0.36, 1.74 - 0.8, 0.1)), 0.18, 0.07, 0.8, 10, Color(0.75, 0.22, 0.2), false)


static func umbrella_stand(g: Geo, pos: Vector3) -> void:
	g.cyl("ceramic", Transform3D(Basis.IDENTITY, pos), 0.12, 0.13, 0.5, 14, Color(0.25, 0.35, 0.5))
	g.rod("metal", pos + Vector3(0.03, 0.1, 0), pos + Vector3(0.08, 0.95, 0.03), 0.012, 6, IRON)
	g.rod("wood", pos + Vector3(-0.03, 0.1, 0.02), pos + Vector3(-0.1, 0.85, 0.05), 0.015, 6, WALNUT)


static func basket(g: Geo, pos: Vector3, r: float, h: float, col: Color = Color(0.72, 0.56, 0.34)) -> void:
	g.cyl("fabric", Transform3D(Basis.IDENTITY, pos), r * 0.85, r, h, 14, col)
	g.cyl("wood", Transform3D(Basis.IDENTITY, pos + Vector3(0, h, 0)), r * 1.03, r * 1.03, 0.02, 14, col.darkened(0.15))


static func mannequin(g: Geo, xf: Transform3D, dress: Color) -> void:
	C(g, "wood", xf, Vector3.ZERO, 0.18, 0.15, 0.03, 10, WALNUT)
	C(g, "wood", xf, Vector3(0, 0.03, 0), 0.015, 0.015, 0.8, 6, WALNUT)
	C(g, "fabric", xf, Vector3(0, 0.55, 0), 0.32, 0.13, 0.55, 14, dress)
	C(g, "fabric", xf, Vector3(0, 1.1, 0), 0.13, 0.15, 0.3, 12, dress.lightened(0.1))
	S(g, "fabric", xf, Vector3(0, 1.42, 0), Vector3(0.17, 0.06, 0.1), dress.lightened(0.1))
	S(g, "matte", xf, Vector3(0, 1.5, 0), Vector3(0.04, 0.06, 0.04), Color(0.85, 0.8, 0.7))


static func broom(g: Geo, base: Vector3, top: Vector3) -> void:
	g.rod("wood", base, top, 0.015, 6, LIGHT_OAK)
	g.cyl("matte", Transform3D(Basis.IDENTITY, base - Vector3(0, 0.02, 0)), 0.12, 0.04, 0.32, 10, Color(0.75, 0.62, 0.35))


static func sheet_covered(g: Geo, xf: Transform3D, w: float, h: float, d: float) -> void:
	B(g, "fabric", xf, Vector3(0, h / 2, 0), Vector3(w, h, d), Color(0.9, 0.89, 0.85), true)
	S(g, "fabric", xf, Vector3(0, h, 0), Vector3(w / 2, 0.08, d / 2), Color(0.9, 0.89, 0.85), 10, 4)
