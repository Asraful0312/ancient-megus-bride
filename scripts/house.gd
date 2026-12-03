extends RefCounted
## Elias' house — a twin-gabled Cotswold stone cottage with a rear conservatory.
## Coordinates: metres. Front facade faces +Z. Left block (taller, deeper) x[-8,-1]; right block x[-1,8].
## Ground floor: living room (front-left), library (back-left), hall + stairs, dining (front-right), kitchen (back-right).
## First floor: storage + bathroom (front-left), Elias' room (back-left), landing, Chise's room (front-right), spare room.

const Geo = preload("res://scripts/geo.gd")
const F = preload("res://scripts/furniture.gd")
const DoorScript = preload("res://scripts/door.gd")

const AX := 0   # wall runs along X (constant z)
const AZ := 1   # wall runs along Z (constant x)
const EXT := 0.5
const INT := 0.16
const GF := 0.15
const GC := 3.15
const FF := 3.4
const FC := 6.15
const EAVE := 6.3
const PITCH := 1.15
const ROOF_T := 0.2
# left block: front wall centre line, partition between front/back rooms (also the ridge + central chimney)
const LF := 2.3
const LP := -2.85
const LFO := LF + 0.25   # outer face of the front wall
const LFI := LF - 0.25   # inner face of the front wall
const LEAVE := LF + 0.45 # front eave
const LEFT_PITCH := 1.0

const WHITE := Color(1, 1, 1)
const FRAME_CREAM := Color(0.86, 0.84, 0.77)
const FRAME_DARK := Color(0.30, 0.20, 0.13)
const CONS_FRAME := Color(0.33, 0.36, 0.31)

var ext: Geo
var inn: Geo
var fol
var root: Node3D
var openings: Array = []
var lights: Array = []        # [OmniLight3D, day_energy, night_energy]
var fire_lights: Array = []
var floors: Array = []            # [x0, z0, x1, z1, y, material] of each room, for footstep sounds
var record_player: StaticBody3D
var doors: Array = []
var rng := RandomNumberGenerator.new()
var occ_v := PackedVector3Array()
var occ_i := PackedInt32Array()


func _occ_box(mn: Vector3, mx: Vector3) -> void:
	var b := occ_v.size()
	for k in 8:
		occ_v.append(Vector3(mx.x if k & 1 else mn.x, mx.y if k & 2 else mn.y, mx.z if k & 4 else mn.z))
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		occ_i.append_array([b + f[0], b + f[1], b + f[2], b + f[0], b + f[2], b + f[3]])


func _occ_quad(a: Vector3, b2: Vector3, c: Vector3, d: Vector3) -> void:
	var b := occ_v.size()
	occ_v.append_array([a, b2, c, d])
	occ_i.append_array([b, b + 1, b + 2, b, b + 2, b + 3])


func _build_occluders() -> void:
	var occ := ArrayOccluder3D.new()
	occ.set_arrays(occ_v, occ_i)
	var oi := OccluderInstance3D.new()
	oi.name = "HouseOccluders"
	oi.occluder = occ
	root.add_child(oi)


func build(parent: Node3D, foliage) -> void:
	rng.seed = 1234
	F.rng.seed = 4321
	fol = foliage
	root = Node3D.new()
	root.name = "EliasHouse"
	parent.add_child(root)
	ext = Geo.new()
	inn = Geo.new()
	inn.chunk = 3.5
	inn.shadow_proxy_cell = 8.0
	ext.shadow_proxy_cell = 100.0
	# the outer walls and roof already shade the rooms: furniture needs no share of the sun shadow pass
	inn.shadow_casters = ["plaster", "plaster_blocks", "stone", "brick", "wood_floor", "wood_floor_wide", "stone_floor", "tile_checker", "tile_bath", "tile_kitchen", "carpet"]
	_define_openings()
	_shell()
	_partitions()
	_slabs()
	_chimney_breast()
	_rooms()
	_roofs()
	_chimney_stacks()
	_quoins()
	_eaves_details()
	_porch()
	for o in openings:
		_opening_unit(o)
	_stairs()
	_furnish_living()
	_furnish_library()
	_furnish_hall()
	_furnish_dining()
	_furnish_kitchen()
	_furnish_storage()
	_furnish_bath()
	_furnish_elias()
	_furnish_landing()
	_furnish_chise()
	_furnish_spare()
	_conservatory()
	_ivy()
	_probes()
	_build_occluders()
	ext.build(root, "Exterior")
	inn.build(root, "Interior")


# =================================================================== openings

func op(axis: int, c: float, a: float, w: float, y0: float, y1: float, kind: String, out: int, t: float, cols: int = 3, rows: int = 4, extra: Dictionary = {}) -> Dictionary:
	var d := {"axis": axis, "c": c, "a": a, "w": w, "y0": y0, "y1": y1, "kind": kind, "out": out, "t": t, "cols": cols, "rows": rows}
	d.merge(extra)
	openings.append(d)
	return d


func _define_openings() -> void:
	var cream_cur := {"curtain": Color(0.88, 0.84, 0.72)}
	var green_cur := {"curtain": Color(0.16, 0.36, 0.24)}
	var sheer := {"curtain": Color(0.96, 0.95, 0.92), "cur_mat": "sheer"}
	var olive_cur := {"curtain": Color(0.42, 0.50, 0.40)}
	var rose_cur := {"curtain": Color(0.80, 0.62, 0.58)}
	# --- front, left block (z = 0.3)
	op(AX, LF, -6.3, 1.3, GF, 2.55, "french", 1, EXT, 3, 5, cream_cur)
	op(AX, LF, -2.9, 1.3, GF, 2.55, "french", 1, EXT, 3, 5, cream_cur)
	op(AX, LF, -6.3, 0.8, 4.2, 5.4, "win", 1, EXT, 3, 4)
	op(AX, LF, -2.9, 0.8, 4.2, 5.4, "win", 1, EXT, 3, 4, sheer)
	# --- front, right block (z = 0)
	op(AX, 0.0, 0.55, 1.0, GF, 2.35, "door_front", 1, EXT)
	op(AX, 0.0, 2.65, 0.75, 1.0, 2.2, "win", 1, EXT, 2, 3, sheer)
	op(AX, 0.0, 5.6, 2.3, 0.95, 2.25, "win2", 1, EXT, 3, 3, sheer)
	op(AX, 0.0, 0.55, 0.8, 4.2, 5.4, "win", 1, EXT, 3, 4)
	op(AX, 0.0, 5.6, 2.3, 4.2, 5.45, "win2", 1, EXT, 3, 3, {"curtain": Color(0.93, 0.90, 0.80)})
	# --- back, left block (z = -8)
	op(AX, -8.0, -6.6, 1.2, GF, 2.55, "french", -1, EXT, 3, 5, green_cur)
	op(AX, -8.0, -2.6, 1.4, 0.9, 2.5, "win", -1, EXT, 4, 4, green_cur)
	op(AX, -8.0, -6.0, 0.9, 4.1, 5.4, "win", -1, EXT, 3, 4, olive_cur)
	op(AX, -8.0, -2.8, 0.9, 4.1, 5.4, "win", -1, EXT, 3, 4, olive_cur)
	# --- back, right block (z = -7)
	op(AX, -7.0, 0.2, 0.9, GF, 2.25, "door_glazed", -1, EXT, 3, 4, {"picture": 22})
	op(AX, -7.0, 4.2, 1.3, 1.15, 2.3, "win", -1, EXT, 3, 3)
	op(AX, -7.0, 6.6, 0.9, GF, 2.25, "door_glazed", -1, EXT)
	op(AX, -7.0, 0.4, 0.8, 4.25, 5.4, "win", -1, EXT, 3, 4)
	op(AX, -7.0, 4.8, 2.0, 4.25, 5.4, "win2", -1, EXT, 3, 3, rose_cur)
	# --- left gable (x = -8)
	op(AZ, -8.0, -0.4, 0.8, 1.0, 2.3, "win", -1, EXT, 2, 4, cream_cur)
	op(AZ, -8.0, -5.4, 0.9, 1.0, 2.4, "win", -1, EXT, 3, 4, green_cur)
	op(AZ, -8.0, -0.4, 0.6, 4.3, 5.2, "win", -1, EXT, 2, 3)
	op(AZ, -8.0, -5.4, 0.8, 4.2, 5.4, "win", -1, EXT, 3, 4, olive_cur)
	# --- right gable (x = 8)
	op(AZ, 8.0, -1.8, 0.8, 1.0, 2.3, "win", 1, EXT, 2, 4, sheer)
	op(AZ, 8.0, -5.6, 0.7, 1.2, 2.2, "win", 1, EXT, 2, 3)
	op(AZ, 8.0, -1.6, 0.9, 4.1, 5.4, "win", 1, EXT, 3, 4, {"curtain": Color(0.93, 0.90, 0.80)})
	op(AZ, 8.0, -5.4, 0.8, 4.2, 5.4, "win", 1, EXT, 3, 4, rose_cur)
	# --- interior doors, ground floor
	op(AZ, -1.0, -1.7, 0.9, GF, 2.25, "door", 0, EXT, 0, 0, {"open": true})
	op(AZ, -1.0, -5.6, 0.9, GF, 2.25, "door", 0, EXT)
	op(AX, LP, -2.0, 0.9, GF, 2.25, "door", 0, INT)
	op(AZ, 2.0, -1.0, 0.9, GF, 2.25, "door", 0, INT, 0, 0, {"open": true})
	op(AX, -3.5, 4.6, 2.2, GF, 2.4, "arch", 0, INT)
	# --- interior doors, first floor
	op(AZ, -1.0, -1.5, 0.85, FF, 5.5, "door", 0, EXT)
	op(AZ, -1.0, -6.1, 0.9, FF, 5.5, "door", 0, EXT)
	op(AX, LP, -7.0, 0.85, FF, 5.5, "door", 0, INT)
	op(AZ, 2.0, -1.0, 0.85, FF, 5.5, "door", 0, INT, 0, 0, {"open": true})
	op(AZ, 2.0, -6.2, 0.85, FF, 5.5, "door", 0, INT)


func holes_for(axis: int, c: float, a0: float, a1: float, y0: float, y1: float) -> Array:
	var res := []
	for o in openings:
		if o.axis != axis or absf(o.c - c) > 0.01:
			continue
		var h0: float = o.a - o.w / 2.0
		var h1: float = o.a + o.w / 2.0
		if h1 <= a0 or h0 >= a1:
			continue
		var hy0: float = maxf(o.y0, y0)
		var hy1: float = minf(o.y1, y1)
		if hy1 <= hy0:
			continue
		res.append(Vector4(maxf(h0, a0), minf(h1, a1), hy0, hy1))
	res.sort_custom(func(p, q): return p.x < q.x)
	return res


func _wpiece(g: Geo, m: String, axis: int, c: float, a0: float, a1: float, y0: float, y1: float, t: float, col: Color, collide: bool) -> void:
	if collide and t > 0.1:
		# occluder slightly thinner than the wall so it never pokes out of the surface
		if axis == AX:
			_occ_box(Vector3(a0, y0, c - t * 0.3), Vector3(a1, y1, c + t * 0.3))
		else:
			_occ_box(Vector3(c - t * 0.3, y0, a0), Vector3(c + t * 0.3, y1, a1))
	if axis == AX:
		g.aabb(m, Vector3(a0, y0, c - t / 2), Vector3(a1, y1, c + t / 2), col, collide)
	else:
		g.aabb(m, Vector3(c - t / 2, y0, a0), Vector3(c + t / 2, y1, a1), col, collide)


func wall(g: Geo, m: String, axis: int, c_line: float, c_pos: float, a0: float, a1: float, y0: float, y1: float, t: float, col: Color, collide: bool = true) -> void:
	var holes := holes_for(axis, c_line, a0, a1, y0, y1)
	var cur := a0
	for h in holes:
		if h.x > cur + 0.001:
			_wpiece(g, m, axis, c_pos, cur, h.x, y0, y1, t, col, collide)
		if h.z > y0 + 0.001:
			_wpiece(g, m, axis, c_pos, h.x, h.y, y0, h.z, t, col, collide)
		if h.w < y1 - 0.001:
			_wpiece(g, m, axis, c_pos, h.x, h.y, h.w, y1, t, col, collide)
		cur = maxf(cur, h.y)
	if a1 > cur + 0.001:
		_wpiece(g, m, axis, c_pos, cur, a1, y0, y1, t, col, collide)


## Point in an opening's local frame: da along the wall, absolute y, dn along outward normal from the wall centre line.
func _op_pt(o: Dictionary, da: float, y: float, dn: float) -> Vector3:
	var s: float = 1.0 if o.out == 0 else float(o.out)
	if o.axis == AX:
		return Vector3(o.a + da, y, o.c + dn * s)
	return Vector3(o.c + dn * s, y, o.a + da)


func _lb(g: Geo, m: String, o: Dictionary, da: float, y: float, dn: float, sa: float, sy: float, sn: float, col: Color, collide: bool = false) -> void:
	var p := _op_pt(o, da, y, dn)
	var size := Vector3(sa, sy, sn) if o.axis == AX else Vector3(sn, sy, sa)
	g.box(m, p, size, col, Basis.IDENTITY, collide)


func _out_normal(o: Dictionary) -> Vector3:
	var s: float = 1.0 if o.out == 0 else float(o.out)
	return Vector3(0, 0, s) if o.axis == AX else Vector3(s, 0, 0)


func _opening_unit(o: Dictionary) -> void:
	var kind: String = o.kind
	var t: float = o.t
	var w: float = o.w
	var y0: float = o.y0
	var y1: float = o.y1
	var h := y1 - y0
	var mid := (y0 + y1) / 2
	var exterior: bool = o.out != 0
	if exterior:
		# dressed stone surround
		var so := t / 2 + 0.03
		var sc := Color(1, 1, 1)
		_lb(ext, "stone_dressed", o, -w / 2 - 0.08, mid, so, 0.16, h, 0.06, sc)
		_lb(ext, "stone_dressed", o, w / 2 + 0.08, mid, so, 0.16, h, 0.06, sc)
		_lb(ext, "stone_dressed", o, 0, y1 + 0.11, so + 0.005, w + 0.36, 0.22, 0.07, sc)
		if y0 > GF + 0.1:
			_lb(ext, "stone_dressed", o, 0, y0 - 0.05, t / 2 + 0.05, w + 0.3, 0.1, 0.16, sc)
		else:
			_lb(ext, "stone_dressed", o, 0, y0 - 0.06, t / 2 + 0.1, w + 0.2, 0.12, 0.24, sc)
	match kind:
		"win", "win2":
			var fd := t / 2 - 0.14
			if kind == "win2":
				_lb(ext, "stone_dressed", o, 0, mid, 0.0, 0.14, h, t, WHITE)
				_glazing(o, -w / 2, -0.07, y0, y1, fd, o.cols, o.rows, FRAME_CREAM)
				_glazing(o, 0.07, w / 2, y0, y1, fd, o.cols, o.rows, FRAME_CREAM)
			else:
				_glazing(o, -w / 2, w / 2, y0, y1, fd, o.cols, o.rows, FRAME_CREAM)
			# interior sill board
			var inner := -t / 2 - 0.04
			_lb(inn, "wood", o, 0, y0 + 0.015, (fd + inner) / 2, w + 0.1, 0.03, fd - inner, F.WALNUT)
			_curtains(o)
		"french":
			var fd2 := t / 2 - 0.16
			var half := w / 2
			_glazing(o, -half, 0.0, y0, y1, fd2, o.cols, o.rows, FRAME_DARK, 0.07)
			_glazing(o, 0.0, half, y0, y1, fd2, o.cols, o.rows, FRAME_DARK, 0.07)
			_lb(ext, "brass", o, -0.05, y0 + 1.05, fd2 - 0.05, 0.02, 0.12, 0.03, F.BRASS)
			_lb(ext, "brass", o, 0.05, y0 + 1.05, fd2 - 0.05, 0.02, 0.12, 0.03, F.BRASS)
			_curtains(o)
		"door", "door_front", "door_glazed":
			_door_unit(o)
		"arch":
			_architrave(o, F.WALNUT)


func _glazing(o: Dictionary, a0: float, a1: float, y0: float, y1: float, fd: float, cols: int, rows: int, fc: Color, fw: float = 0.06) -> void:
	var w := a1 - a0
	var h := y1 - y0
	var am := (a0 + a1) / 2
	var mid := (y0 + y1) / 2
	_lb(ext, "paint", o, a0 + fw / 2, mid, fd, fw, h, 0.09, fc)
	_lb(ext, "paint", o, a1 - fw / 2, mid, fd, fw, h, 0.09, fc)
	_lb(ext, "paint", o, am, y1 - fw / 2, fd, w, fw, 0.09, fc)
	_lb(ext, "paint", o, am, y0 + fw / 2, fd, w, fw * 1.3, 0.1, fc)
	var iw := w - 2 * fw
	var ih := h - 2 * fw
	var mc := fc.darkened(0.45) if fc.r > 0.5 else fc
	for k in range(1, cols):
		_lb(ext, "paint", o, a0 + fw + iw * k / cols, mid, fd, 0.022, ih, 0.035, mc)
	for k in range(1, rows):
		_lb(ext, "paint", o, am, y0 + fw + ih * k / rows, fd, iw, 0.022, 0.035, mc)
	_lb(ext, "glass", o, am, mid, fd, iw, ih, 0.008, WHITE, true)


func _curtains(o: Dictionary) -> void:
	if not o.has("curtain"):
		return
	var col: Color = o.curtain
	var m: String = o.get("cur_mat", "fabric")
	var t: float = o.t
	var w: float = o.w
	var top: float = o.y1 + 0.22
	var h: float = top - o.y0 + (0.0 if o.y0 < GF + 0.2 else 0.25)
	if o.y0 < GF + 0.2:
		h = top - o.y0 - 0.02
	var dn := -t / 2 - 0.09
	var n := -_out_normal(o)
	var pw := 0.42 + w * 0.12
	F.curtain(inn, _op_pt(o, -w / 2 - 0.18, top, dn), _op_pt(o, -w / 2 - 0.18 + pw, top, dn), h, n, col, m, 5)
	F.curtain(inn, _op_pt(o, w / 2 + 0.18 - pw, top, dn), _op_pt(o, w / 2 + 0.18, top, dn), h, n, col, m, 5)


func _architrave(o: Dictionary, col: Color) -> void:
	var t: float = o.t
	var w: float = o.w
	var y0: float = o.y0
	var y1: float = o.y1
	var h := y1 - y0
	for side in [-1.0, 1.0]:
		var dn: float = side * (t / 2 + 0.012)
		_lb(inn, "wood", o, -w / 2 - 0.045, y0 + (h + 0.09) / 2, dn, 0.09, h + 0.09, 0.024, col)
		_lb(inn, "wood", o, w / 2 + 0.045, y0 + (h + 0.09) / 2, dn, 0.09, h + 0.09, 0.024, col)
		_lb(inn, "wood", o, 0, y1 + 0.045, dn, w + 0.18, 0.09, 0.03, col)
	# reveal lining
	_lb(inn, "wood", o, -w / 2 + 0.01, (y0 + y1) / 2, 0.0, 0.02, h, t, col.lightened(0.05))
	_lb(inn, "wood", o, w / 2 - 0.01, (y0 + y1) / 2, 0.0, 0.02, h, t, col.lightened(0.05))
	_lb(inn, "wood", o, 0, y1 - 0.01, 0.0, w, 0.02, t, col.lightened(0.05))


func _door_unit(o: Dictionary) -> void:
	var kind: String = o.kind
	var t: float = o.t
	var w: float = o.w
	var y0: float = o.y0
	var y1: float = o.y1
	var h := y1 - y0
	var exterior: bool = o.out != 0
	var leaf_col := F.DARK_WOOD if kind != "door_glazed" else Color(0.36, 0.24, 0.15)
	if kind == "door_front":
		leaf_col = Color(0.26, 0.15, 0.10)
	if not exterior:
		_architrave(o, F.WALNUT)
	else:
		# inner architrave + reveal
		var dn_in := -t / 2 - 0.012
		_lb(inn, "wood", o, -w / 2 - 0.045, y0 + (h + 0.09) / 2, dn_in, 0.09, h + 0.09, 0.024, F.WALNUT)
		_lb(inn, "wood", o, w / 2 + 0.045, y0 + (h + 0.09) / 2, dn_in, 0.09, h + 0.09, 0.024, F.WALNUT)
		_lb(inn, "wood", o, 0, y1 + 0.045, dn_in, w + 0.18, 0.09, 0.03, F.WALNUT)
		_lb(ext, "wood", o, -w / 2 + 0.03, (y0 + y1) / 2, -t / 2 + 0.12, 0.06, h, 0.1, leaf_col)
		_lb(ext, "wood", o, w / 2 - 0.03, (y0 + y1) / 2, -t / 2 + 0.12, 0.06, h, 0.1, leaf_col)
		_lb(ext, "wood", o, 0, y1 - 0.03, -t / 2 + 0.12, w, 0.06, 0.1, leaf_col)
	# hinged leaf
	var lw := w - 0.08 if exterior else w - 0.02
	var lh := h - (0.04 if exterior else 0.01)
	var dn := (-t / 2 + 0.12) if exterior else 0.0
	var body := AnimatableBody3D.new()
	body.set_script(DoorScript)
	body.name = "Door"
	body.sync_to_physics = false
	var hinge := _op_pt(o, -lw / 2, y0 + 0.005, dn)
	var rot := 0.0 if o.axis == AX else -PI / 2
	var sgn: float = 1.0 if o.out == 0 else float(o.out)
	body.position = hinge
	var g := Geo.new()
	var th := 0.05
	g.box("wood", Vector3(lw / 2, lh / 2, 0), Vector3(lw, lh, th), leaf_col, Basis.IDENTITY, true)
	for side in [-1.0, 1.0]:
		var z: float = side * (th / 2 + 0.006)
		if kind == "door_glazed":
			for r in 3:
				for c in 2:
					var px := lw * (0.3 + c * 0.4)
					var py := lh * 0.55 + r * lh * 0.13 + 0.06
					g.box("glass", Vector3(px, py, 0), Vector3(lw * 0.36, lh * 0.11, 0.01), WHITE)
			g.box("wood", Vector3(lw / 2, lh * 0.28, z), Vector3(lw * 0.7, lh * 0.32, 0.012), leaf_col.lightened(0.08))
		else:
			var rows := 3
			for r in rows:
				for c in 2:
					var pw := lw * 0.32
					var ph := lh * (0.18 if r == 1 else 0.24)
					var py: float = lh * [0.2, 0.48, 0.76][r]
					g.box("wood", Vector3(lw * (0.29 + c * 0.42), py, z), Vector3(pw, ph, 0.012), leaf_col.lightened(0.07))
		g.sphere("brass", Vector3(lw - 0.08, 1.0, side * 0.06), 0.03, 10, 6, F.BRASS)
		g.box("brass", Vector3(lw - 0.08, 1.0, side * 0.035), Vector3(0.05, 0.12, 0.012), F.BRASS)
	if kind == "door_front":
		g.box("brass", Vector3(lw / 2, 1.45, th / 2 + 0.02), Vector3(0.1, 0.12, 0.02), F.BRASS)
		g.sphere("brass", Vector3(lw / 2, 1.38, th / 2 + 0.04), 0.03, 8, 5, F.BRASS)
	if o.has("picture"):
		F.picture(g, Transform3D(Basis.IDENTITY, Vector3(lw / 2, 1.6, th / 2 + 0.008)), 0.5, 0.4, F.DARK_WOOD, int(o.picture))
	g.build_into(body)
	body.set_meta("o", o)
	body.call("setup", rot, sgn, bool(o.get("open", false)))
	root.add_child(body)
	doors.append(body)


# =================================================================== structure

func _shell() -> void:
	var bands := [[0.0, 3.275], [3.275, EAVE]]
	for b in bands:
		var y0: float = b[0]
		var y1: float = b[1]
		wall(ext, "stone", AX, LF, LF, -8.25, -0.75, y0, y1, EXT, WHITE)
		wall(ext, "stone", AX, -8.0, -8.0, -8.25, -0.75, y0, y1, EXT, WHITE)
		wall(ext, "stone", AZ, -8.0, -8.0, -7.75, LFI, y0, y1, EXT, WHITE)
		wall(ext, "stone", AZ, -1.0, -1.0, -7.75, LFI, y0, y1, EXT, WHITE)
		wall(ext, "stone", AX, 0.0, 0.0, -0.75, 8.25, y0, y1, EXT, WHITE)
		wall(ext, "stone", AX, -7.0, -7.0, -0.75, 8.25, y0, y1, EXT, WHITE)
		wall(ext, "stone", AZ, 8.0, 8.0, -6.75, -0.25, y0, y1, EXT, WHITE)
	# plinth course
	var pc := Color(0.82, 0.8, 0.76)
	ext.aabb("stone_dressed", Vector3(-8.3, 0, LFO), Vector3(-0.75, 0.3, LFO + 0.05), pc)
	ext.aabb("stone_dressed", Vector3(-0.75, 0, 0.25), Vector3(-0.7, 0.3, LFO + 0.05), pc)
	ext.aabb("stone_dressed", Vector3(-0.75, 0, 0.25), Vector3(8.3, 0.3, 0.3), pc)
	ext.aabb("stone_dressed", Vector3(-8.3, 0, -8.3), Vector3(-0.75, 0.3, -8.25), pc)
	ext.aabb("stone_dressed", Vector3(-8.3, 0, -8.3), Vector3(-8.25, 0.3, LFO + 0.05), pc)
	ext.aabb("stone_dressed", Vector3(8.25, 0, -7.3), Vector3(8.3, 0.3, 0.3), pc)


func _partitions() -> void:
	var c := Color(0.85, 0.82, 0.74)
	wall(inn, "plaster", AX, LP, LP, -7.75, -1.25, GF, GC, INT, c)
	wall(inn, "plaster", AZ, 2.0, 2.0, -6.75, -0.25, GF, GC, INT, c)
	wall(inn, "plaster", AX, -3.5, -3.5, 2.08, 7.75, GF, GC, INT, c)
	wall(inn, "plaster", AZ, -4.5, -4.5, LP + 0.08, LFI, FF, FC, INT, c)
	wall(inn, "plaster", AX, LP, LP, -7.75, -1.25, FF, FC, INT, c)
	wall(inn, "plaster", AZ, 2.0, 2.0, -6.75, -0.25, FF, FC, INT, c)
	wall(inn, "plaster", AX, -3.6, -3.6, 2.08, 7.75, FF, FC, INT, c)


func _slabs() -> void:
	var c := Color(0.7, 0.7, 0.7)
	# ground slabs
	inn.aabb("stone", Vector3(-7.75, 0, -7.75), Vector3(-1.25, GF, LFI), c, true, 4)
	inn.aabb("stone", Vector3(-0.75, 0, -6.75), Vector3(7.75, GF, -0.25), c, true, 4)
	# first floor slab (with stair hole x[0.9,1.92] z[-5.55,-1.9])
	inn.aabb("plaster", Vector3(-7.75, GC, -7.75), Vector3(-1.25, FF, LFI), c, true)
	inn.aabb("plaster", Vector3(-0.75, GC, -6.75), Vector3(0.9, FF, -0.25), c, true)
	inn.aabb("plaster", Vector3(1.92, GC, -6.75), Vector3(7.75, FF, -0.25), c, true)
	inn.aabb("plaster", Vector3(0.9, GC, -1.9), Vector3(1.92, FF, -0.25), c, true)
	inn.aabb("plaster", Vector3(0.9, GC, -6.75), Vector3(1.92, FF, -5.55), c, true)
	for r in [[-7.75, -7.75, -1.25, LFI], [-0.75, -6.75, 0.9, -0.25], [1.92, -6.75, 7.75, -0.25], [0.9, -1.9, 1.92, -0.25], [0.9, -6.75, 1.92, -5.55]]:
		_occ_box(Vector3(r[0], GC + 0.05, r[1]), Vector3(r[2], FF - 0.05, r[3]))
	_occ_box(Vector3(-7.75, FC + 0.03, -7.75), Vector3(-1.25, EAVE - 0.03, LFI))
	_occ_box(Vector3(-0.75, FC + 0.03, -6.75), Vector3(7.75, EAVE - 0.03, -0.25))
	# first floor ceiling / attic floor
	inn.aabb("plaster", Vector3(-7.75, FC, -7.75), Vector3(-1.25, EAVE, LFI), c)
	inn.aabb("plaster", Vector3(-0.75, FC, -6.75), Vector3(7.75, EAVE, -0.25), c)


func _skin(axis: int, c_line: float, c_pos: float, nsign: float, a0: float, a1: float, y0: float, y1: float, col: Color, m: String, skirting: bool) -> void:
	wall(inn, m, axis, c_line, c_pos, a0, a1, y0, y1, 0.02, col, false)
	if not skirting:
		return
	var holes := holes_for(axis, c_line, a0, a1, y0, y0 + 0.2)
	var cur := a0
	var segs := []
	for h in holes:
		if h.z <= y0 + 0.05:
			if h.x > cur:
				segs.append([cur, h.x])
			cur = h.y
	if a1 > cur:
		segs.append([cur, a1])
	for s in segs:
		var p := c_pos + nsign * 0.025
		var sk := Color(0.32, 0.2, 0.13)
		if axis == AX:
			inn.aabb("wood", Vector3(s[0], y0, p - 0.012), Vector3(s[1], y0 + 0.15, p + 0.012), sk)
		else:
			inn.aabb("wood", Vector3(p - 0.012, y0, s[0]), Vector3(p + 0.012, y0 + 0.15, s[1]), sk)


## Finishes a room. Rect given by wall centre lines and each wall's thickness [x0, x1, z0, z1].
func room(x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, t: Array, col: Color, wall_m: String, floor_m: String, floor_col: Color, ceil_col: Color, wains: Dictionary = {}, no_ceil: bool = false) -> Rect2:
	if y0 < y1:
		floors.append([x0, z0, x1, z1, y0, floor_m])
	var ix0: float = x0 + t[0] / 2
	var ix1: float = x1 - t[1] / 2
	var iz0: float = z0 + t[2] / 2
	var iz1: float = z1 - t[3] / 2
	var bands := []
	if wains.is_empty():
		bands.append([y0, y1, wall_m, col, true])
	else:
		bands.append([y0, y0 + float(wains.h), wains.m, wains.col, false])
		bands.append([y0 + float(wains.h), y1, wall_m, col, false])
	for b in bands:
		var by0: float = b[0]
		var by1: float = b[1]
		var bm: String = b[2]
		var bc: Color = b[3]
		var sk: bool = b[4]
		_skin(AZ, x0, ix0 + 0.01, 1.0, iz0, iz1, by0, by1, bc, bm, sk)
		_skin(AZ, x1, ix1 - 0.01, -1.0, iz0, iz1, by0, by1, bc, bm, sk)
		_skin(AX, z0, iz0 + 0.01, 1.0, ix0, ix1, by0, by1, bc, bm, sk)
		_skin(AX, z1, iz1 - 0.01, -1.0, ix0, ix1, by0, by1, bc, bm, sk)
	if floor_m != "":
		inn.aabb(floor_m, Vector3(ix0, y0 - 0.02, iz0), Vector3(ix1, y0 + 0.004, iz1), floor_col, false, 4)
	if not no_ceil:
		inn.aabb("plaster", Vector3(ix0, y1 - 0.012, iz0), Vector3(ix1, y1, iz1), ceil_col, false, 8)
	return Rect2(ix0, iz0, ix1 - ix0, iz1 - iz0)


func _rooms() -> void:
	var E := EXT
	var I := INT
	var ceil := Color(0.93, 0.91, 0.85)
	var floor_dark := Color(0.42, 0.28, 0.18)
	var floor_mid := Color(0.55, 0.38, 0.24)
	var floor_light := Color(0.72, 0.55, 0.36)
	# ground floor
	room(-8, LP, -1, LF, GF, GC, [E, E, I, E], Color(0.70, 0.70, 0.60), "plaster_blocks", "wood_floor", floor_dark, ceil)
	room(-8, -8, -1, LP, GF, GC, [E, E, E, I], Color(0.36, 0.27, 0.19), "plaster", "carpet", Color(0.12, 0.30, 0.21), Color(0.36, 0.30, 0.24))
	room(-1, -7, 2, 0, GF, GC, [E, I, E, E], Color(0.86, 0.81, 0.68), "plaster", "wood_floor", floor_mid, ceil, {}, true)
	# hall ceiling leaves the stairwell open
	for hc in [[-0.75, -6.75, 0.9, -0.25], [0.9, -1.9, 1.92, -0.25], [0.9, -6.75, 1.92, -5.55]]:
		inn.aabb("plaster", Vector3(hc[0], GC - 0.012, hc[1]), Vector3(hc[2], GC, hc[3]), ceil, false, 8)
	room(2, -3.5, 8, 0, GF, GC, [I, E, I, E], Color(0.68, 0.71, 0.64), "plaster_blocks", "wood_floor", floor_mid, ceil)
	room(2, -7, 8, -3.5, GF, GC, [I, E, E, I], Color(0.88, 0.74, 0.50), "plaster", "stone_floor", WHITE, ceil)
	# first floor
	room(-8, LP, -4.5, LF, FF, FC, [E, I, I, E], Color(0.72, 0.68, 0.60), "plaster", "wood_floor_wide", floor_mid, ceil)
	room(-4.5, LP, -1, LF, FF, FC, [I, E, I, E], Color(0.88, 0.88, 0.84), "plaster", "tile_checker", WHITE, ceil, {"h": 1.25, "m": "tile_bath", "col": WHITE})
	room(-8, -8, -1, LP, FF, FC, [E, E, E, I], Color(0.74, 0.72, 0.64), "plaster", "wood_floor_wide", floor_dark, ceil)
	room(-1, -7, 2, 0, FF, FC, [E, I, E, E], Color(0.86, 0.81, 0.68), "plaster", "", floor_mid, ceil)
	room(2, -3.6, 8, 0, FF, FC, [I, E, I, E], Color(0.90, 0.86, 0.76), "plaster", "wood_floor_wide", floor_light, ceil)
	room(2, -7, 8, -3.6, FF, FC, [I, E, E, I], Color(0.84, 0.74, 0.70), "plaster", "wood_floor", floor_light, ceil)
	# landing floor around stair hole
	inn.aabb("wood_floor", Vector3(-0.75, FF - 0.02, -6.75), Vector3(0.9, FF + 0.004, -0.25), floor_mid, false, 4)
	inn.aabb("wood_floor", Vector3(0.9, FF - 0.02, -1.9), Vector3(1.92, FF + 0.004, -0.25), floor_mid, false, 4)
	inn.aabb("wood_floor", Vector3(0.9, FF - 0.02, -6.75), Vector3(1.92, FF + 0.004, -5.55), floor_mid, false, 4)
	# stair-hole edge trims
	inn.aabb("wood", Vector3(0.88, GC - 0.02, -5.55), Vector3(0.92, FF + 0.01, -1.9), F.WALNUT)
	inn.aabb("wood", Vector3(0.9, GC - 0.02, -1.92), Vector3(1.92, FF + 0.01, -1.88), F.WALNUT)
	# ceiling beams
	var beam := Color(0.26, 0.17, 0.11)
	for i in 7:
		var x := -7.25 + i * 0.9
		inn.aabb("wood", Vector3(x - 0.07, GC - 0.17, LP + 0.08), Vector3(x + 0.07, GC - 0.01, LFI), beam)
	inn.aabb("wood", Vector3(-7.75, GC - 0.3, -0.5), Vector3(-1.25, GC - 0.01, -0.25), beam)
	for i in 4:
		var x2 := 3.0 + i * 1.4
		inn.aabb("wood", Vector3(x2 - 0.08, GC - 0.2, -3.42), Vector3(x2 + 0.08, GC - 0.01, -0.25), beam)
		inn.aabb("wood", Vector3(x2 - 0.08, GC - 0.2, -6.75), Vector3(x2 + 0.08, GC - 0.01, -3.58), beam)
	# library coffered ceiling
	var lb := Color(0.30, 0.18, 0.11)
	for z in [-3.95, -4.9, -5.85, -6.8]:
		inn.aabb("wood", Vector3(-7.75, GC - 0.26, z - 0.1), Vector3(-1.25, GC - 0.01, z + 0.1), lb)
	for x3 in [-6.45, -5.15, -3.85, -2.55]:
		inn.aabb("wood", Vector3(x3 - 0.1, GC - 0.26, -7.75), Vector3(x3 + 0.1, GC - 0.01, LP - 0.08), lb)
	inn.aabb("wood", Vector3(-7.75, GC - 0.18, -7.75), Vector3(-1.25, GC - 0.01, -7.6), lb)
	inn.aabb("wood", Vector3(-7.75, GC - 0.18, LP - 0.23), Vector3(-1.25, GC - 0.01, LP - 0.08), lb)
	# Chise's exposed rafters & Elias' beams
	for i in 9:
		var x4 := 2.6 + i * 0.6
		inn.aabb("wood", Vector3(x4 - 0.05, FC - 0.14, -3.52), Vector3(x4 + 0.05, FC - 0.01, -0.25), Color(0.45, 0.30, 0.18))
	for i in 3:
		var x5 := -6.4 + i * 1.6
		inn.aabb("wood", Vector3(x5 - 0.09, FC - 0.2, -7.75), Vector3(x5 + 0.09, FC - 0.01, LP - 0.08), beam)


func _chimney_breast() -> void:
	var lc := Color(0.70, 0.70, 0.60)
	var libc := Color(0.36, 0.27, 0.19)
	var x0 := -5.6
	var x1 := -4.2
	var ow := 0.9
	var oh := 0.85
	var nx0 := -4.9 - ow / 2
	var nx1 := -4.9 + ow / 2
	# living side (front half, faces +z at z=LP + 0.55)
	inn.aabb("plaster_blocks", Vector3(x0, GF, LP), Vector3(nx0, GC, LP + 0.55), lc, true)
	inn.aabb("plaster_blocks", Vector3(nx1, GF, LP), Vector3(x1, GC, LP + 0.55), lc, true)
	inn.aabb("plaster_blocks", Vector3(nx0, GF + oh, LP), Vector3(nx1, GC, LP + 0.55), lc, true)
	inn.aabb("plaster", Vector3(nx0, GF, LP), Vector3(nx1, GF + oh, LP + 0.15), lc, true)
	# library side (faces -z at z=LP - 0.55)
	inn.aabb("plaster", Vector3(x0, GF, LP - 0.55), Vector3(nx0, GC, LP), libc, true)
	inn.aabb("plaster", Vector3(nx1, GF, LP - 0.55), Vector3(x1, GC, LP), libc, true)
	inn.aabb("plaster", Vector3(nx0, GF + oh, LP - 0.55), Vector3(nx1, GC, LP), libc, true)
	inn.aabb("plaster", Vector3(nx0, GF, LP - 0.15), Vector3(nx1, GF + oh, LP), libc, true)
	# first floor
	inn.aabb("plaster", Vector3(x0, FF, LP), Vector3(x1, FC, LP + 0.55), Color(0.72, 0.68, 0.60), true)
	inn.aabb("plaster", Vector3(x0, FF, LP - 0.55), Vector3(x1, FC, LP), Color(0.74, 0.72, 0.64), true)


# =================================================================== roof

func _roof_y(z: float, z_eave_f: float, z_ridge: float) -> float:
	var s := z_eave_f - z_ridge
	return EAVE + (s - absf(z - z_ridge)) * (LEFT_PITCH if z_eave_f > 1.0 else PITCH)


func _quv(g: Geo, m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, hint: Vector3, col: Color = WHITE) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(hint) < 0.0:
		g.quad_uv(m, a, d, c, b, ua, ud, uc, ub, col)
	else:
		g.quad_uv(m, a, b, c, d, ua, ub, uc, ud, col)


func _roof_slope(x0: float, x1: float, z_eave: float, z_ridge: float, y_eave: float, y_ridge: float) -> void:
	var t := ROOF_T
	var L := Vector2(z_eave - z_ridge, y_ridge - y_eave).length()
	var dirz := signf(z_eave - z_ridge)
	var up_hint := Vector3(0, 1, dirz * 0.8)
	var a := Vector3(x0, y_eave + t, z_eave)
	var b := Vector3(x1, y_eave + t, z_eave)
	var c := Vector3(x1, y_ridge + t, z_ridge)
	var d := Vector3(x0, y_ridge + t, z_ridge)
	_quv(ext, "roof", a, b, c, d, Vector2(x0, L), Vector2(x1, L), Vector2(x1, 0), Vector2(x0, 0), up_hint)
	var lo := Vector3(0, 0.05, 0)
	_occ_quad(a - lo, b - lo, c - lo, d - lo)
	# soffit
	var a2 := Vector3(x0, y_eave, z_eave)
	var b2 := Vector3(x1, y_eave, z_eave)
	var c2 := Vector3(x1, y_ridge, z_ridge)
	var d2 := Vector3(x0, y_ridge, z_ridge)
	ext.quad_facing("wood", a2, b2, c2, d2, -up_hint, Color(0.3, 0.24, 0.2))
	# eave edge
	ext.quad_facing("roof", a2, b2, b, a, Vector3(0, 0, dirz), Color(0.7, 0.7, 0.7))
	# ends
	ext.quad_facing("roof", a2, a, d, d2, Vector3(-1, 0, 0), Color(0.6, 0.6, 0.6))
	ext.quad_facing("roof", b2, b, c, c2, Vector3(1, 0, 0), Color(0.6, 0.6, 0.6))


func _gable(xc: float, zf: float, zb: float, z_eave_f: float, z_ridge: float) -> void:
	var ytop := func(z: float) -> float: return _roof_y(z, z_eave_f, z_ridge) + ROOF_T + 0.12
	var prof := PackedVector3Array([
		Vector3(xc, EAVE, zf), Vector3(xc, ytop.call(zf), zf), Vector3(xc, ytop.call(z_ridge), z_ridge),
		Vector3(xc, ytop.call(zb), zb), Vector3(xc, EAVE, zb)])
	ext.prism("stone", prof, Vector3(1, 0, 0), EXT, WHITE)
	# coping stones along both rakes
	for side in [[zf, 1.0], [zb, -1.0]]:
		var z_end: float = side[0]
		var p0 := Vector3(xc, ytop.call(z_end), z_end)
		var p1 := Vector3(xc, ytop.call(z_ridge), z_ridge)
		var d := p1 - p0
		var L := d.length()
		var zdir := d / L
		var xa := Vector3(1, 0, 0)
		var ya := zdir.cross(xa)
		if ya.y < 0:
			zdir = -zdir
			ya = zdir.cross(xa)
		var basis := Basis(xa, ya, zdir)
		var n := int(L / 0.46)
		for k in n:
			var p := p0 + d * ((k + 0.5) / n)
			ext.box("stone_dressed", p + ya * 0.07, Vector3(EXT + 0.1, 0.14, L / n - 0.025), Color(0.95, 0.93, 0.9), basis)
		# kneeler
		ext.box("stone_dressed", Vector3(xc, EAVE + 0.2, z_end - side[1] * 0.12), Vector3(EXT + 0.12, 0.4, 0.5), WHITE)
	# small attic window on the gable face
	for s in [-1.0, 1.0]:
		var face: float = xc + s * (EXT / 2 + 0.005)
		var wy := EAVE + 1.6
		ext.box("glass_dark", Vector3(face, wy, z_ridge), Vector3(0.012, 0.6, 0.38), WHITE)
		ext.box("stone_dressed", Vector3(face + s * 0.02, wy + 0.36, z_ridge), Vector3(0.06, 0.12, 0.62), WHITE)
		ext.box("stone_dressed", Vector3(face + s * 0.02, wy - 0.34, z_ridge), Vector3(0.08, 0.08, 0.6), WHITE)
		ext.box("paint", Vector3(face + s * 0.006, wy, z_ridge), Vector3(0.02, 0.6, 0.03), FRAME_CREAM)
		ext.box("paint", Vector3(face + s * 0.006, wy, z_ridge), Vector3(0.02, 0.03, 0.38), FRAME_CREAM)


func _ridge(x0: float, x1: float, z: float, y: float) -> void:
	var n := int((x1 - x0) / 0.42)
	var seg := (x1 - x0) / n
	for k in n:
		var x := x0 + seg * (k + 0.5)
		ext.box("stone_dressed", Vector3(x, y + 0.05, z), Vector3(seg - 0.02, 0.16, 0.36), Color(0.9, 0.86, 0.8))


func _roofs() -> void:
	# left block: eaves z 0.75 / -8.45, ridge -3.85
	var zr := LP
	var yr := _roof_y(zr, LEAVE, zr)
	_roof_slope(-7.75, -1.25, LEAVE, zr, EAVE, yr)
	_roof_slope(-7.75, -1.25, -8.45, zr, EAVE, yr)
	_ridge(-7.75, -1.25, zr, yr + ROOF_T)
	_gable(-8.0, LFO, -8.25, LEAVE, zr)
	_gable(-1.0, LFO, -8.25, LEAVE, zr)
	# right block: eaves z 0.45 / -7.45, ridge -3.5
	var zr2 := -3.5
	var yr2 := _roof_y(zr2, 0.45, zr2)
	_roof_slope(-0.75, 7.75, 0.45, zr2, EAVE, yr2)
	_roof_slope(-0.75, 7.75, -7.45, zr2, EAVE, yr2)
	_ridge(-0.75, 7.75, zr2, yr2 + ROOF_T)
	_gable(8.0, 0.25, -7.25, 0.45, zr2)
	# attic infill under roofs (closes the triangle at the inside of the gables)
	ext.aabb("stone", Vector3(-8.25, EAVE - 0.01, -8.25), Vector3(-0.75, EAVE, LFO), Color(0.5, 0.5, 0.5), false, 8)


func _stack(x0: float, x1: float, z0: float, z1: float, yb: float, yt: float) -> void:
	var c := WHITE
	ext.aabb("stone_chimney", Vector3(x0, yb, z0), Vector3(x1, yt, z1), c)
	ext.aabb("stone_dressed", Vector3(x0 - 0.08, yt - 0.35, z0 - 0.08), Vector3(x1 + 0.08, yt - 0.2, z1 + 0.08), c)
	ext.aabb("stone_dressed", Vector3(x0 - 0.04, yt - 0.2, z0 - 0.04), Vector3(x1 + 0.04, yt, z1 + 0.04), c)
	ext.aabb("stone_dressed", Vector3(x0 + 0.05, yt, z0 + 0.05), Vector3(x1 - 0.05, yt + 0.08, z1 - 0.05), Color(0.8, 0.78, 0.74))
	var cx := (x0 + x1) / 2
	var cz := (z0 + z1) / 2
	var n := 2 if (x1 - x0) > 0.9 else 1
	for i in n:
		var px := cx + (i - (n - 1) * 0.5) * 0.42
		ext.cyl("matte", Transform3D(Basis.IDENTITY, Vector3(px, yt + 0.08, cz)), 0.13, 0.11, 0.42, 12, Color(0.62, 0.38, 0.26))
		ext.cyl("matte", Transform3D(Basis.IDENTITY, Vector3(px, yt + 0.5, cz)), 0.14, 0.14, 0.05, 12, Color(0.55, 0.33, 0.22))
		ext.cyl("metal", Transform3D(Basis.IDENTITY, Vector3(px, yt + 0.54, cz)), 0.1, 0.1, 0.01, 10, Color(0.05, 0.05, 0.05))


func _chimney_stacks() -> void:
	var yrL := _roof_y(LP, LEAVE, LP)
	var yrR := _roof_y(-3.5, 0.45, -3.5)
	_stack(-5.55, -4.25, LP - 0.5, LP + 0.5, yrL - 1.0, yrL + 1.55)
	_stack(-1.55, -0.6, LP - 0.45, LP + 0.45, yrL - 0.6, yrL + 0.95)
	_stack(7.3, 8.25, -3.95, -3.05, yrR - 0.6, yrR + 1.2)


func _quoin_corner(x: float, z: float, sx: float, sz: float, max_x: float, max_z: float) -> void:
	var y := 0.3
	var k := 0
	var c := Color(0.97, 0.95, 0.9)
	while y < EAVE - 0.1:
		var h := minf(0.27, EAVE - y - 0.02)
		var la := minf(0.58 if k % 2 == 0 else 0.32, max_x)
		var lb := minf(0.32 if k % 2 == 0 else 0.58, max_z)
		var p := 0.025
		ext.aabb("stone_dressed", Vector3(minf(x, x - sx * la), y, minf(z, z + sz * p)), Vector3(maxf(x + sx * p, x - sx * la), y + h, maxf(z, z + sz * p)), c)
		ext.aabb("stone_dressed", Vector3(minf(x, x + sx * p), y, minf(z, z - sz * lb)), Vector3(maxf(x, x + sx * p), y + h, maxf(z, z - sz * lb)), c)
		y += h + 0.02
		k += 1


func _quoins() -> void:
	_quoin_corner(-8.25, LFO, -1, 1, 2.0, 2.0)
	_quoin_corner(-0.75, LFO, 1, 1, 2.0, 2.0)
	_quoin_corner(-8.25, -8.25, -1, -1, 2.0, 2.0)
	_quoin_corner(-0.75, -8.25, 1, -1, 2.0, 0.5)
	_quoin_corner(8.25, 0.25, 1, 1, 2.0, 2.0)
	_quoin_corner(8.25, -7.25, 1, -1, 2.0, 2.0)


func _eaves_details() -> void:
	var c := Color(0.92, 0.88, 0.82)
	var gc := Color(0.18, 0.18, 0.17)
	# cornice course under the eaves
	ext.aabb("stone_dressed", Vector3(-8.25, EAVE - 0.16, LFO), Vector3(-0.75, EAVE, LFO + 0.1), c)
	ext.aabb("stone_dressed", Vector3(-8.25, EAVE - 0.16, -8.35), Vector3(-0.75, EAVE, -8.25), c)
	ext.aabb("stone_dressed", Vector3(-0.75, EAVE - 0.16, 0.25), Vector3(8.25, EAVE, 0.35), c)
	ext.aabb("stone_dressed", Vector3(-0.75, EAVE - 0.16, -7.35), Vector3(8.25, EAVE, -7.25), c)
	# gutters
	for gu in [[-7.75, -1.25, LF + 0.5], [-7.75, -1.25, -8.5], [-0.75, 7.75, 0.5], [-0.75, 7.75, -7.5]]:
		ext.rod("metal", Vector3(gu[0], EAVE + 0.02, gu[2]), Vector3(gu[1], EAVE + 0.02, gu[2]), 0.06, 8, gc)
	# downpipes
	for dp in [[-7.85, LF + 0.5], [7.7, 0.5], [-7.85, -8.5], [7.7, -7.5], [8.4, -3.0]]:
		var px: float = dp[0]
		var pz: float = dp[1]
		ext.rod("metal", Vector3(px, 0.05, pz), Vector3(px, EAVE, pz), 0.045, 8, gc)
		ext.cyl("metal", Transform3D(Basis.IDENTITY, Vector3(px, 0.0, pz)), 0.08, 0.06, 0.12, 8, gc)
	ext.rod("metal", Vector3(8.4, 6.0, -3.0), Vector3(8.3, EAVE + 0.02, -3.0), 0.045, 8, gc)


func _porch() -> void:
	var x0 := -0.75
	var x1 := 3.35
	var zw := 0.25
	var ze := 1.3
	var yw := 3.05
	var ye := 2.72
	var t := 0.1
	var L := Vector2(ze - zw, yw - ye).length()
	_quv(ext, "roof", Vector3(x0, ye + t, ze), Vector3(x1, ye + t, ze), Vector3(x1, yw + t, zw), Vector3(x0, yw + t, zw), Vector2(x0, L + 2.0), Vector2(x1, L + 2.0), Vector2(x1, 2.0), Vector2(x0, 2.0), Vector3(0, 1, 0.3))
	ext.quad_facing("wood", Vector3(x0, ye, ze), Vector3(x1, ye, ze), Vector3(x1, yw, zw), Vector3(x0, yw, zw), Vector3(0, -1, 0), Color(0.3, 0.22, 0.16))
	ext.aabb("wood", Vector3(x0, ye - 0.08, ze - 0.04), Vector3(x1, ye + t, ze + 0.02), Color(0.28, 0.2, 0.14))
	ext.aabb("roof", Vector3(x0 - 0.001, ye - 0.0, zw), Vector3(x0 + 0.04, yw + t, ze), Color(0.5, 0.5, 0.5))
	ext.aabb("roof", Vector3(x1 - 0.04, ye - 0.0, zw), Vector3(x1 + 0.001, yw + t, ze), Color(0.5, 0.5, 0.5))
	ext.aabb("stone_dressed", Vector3(x0, yw + 0.05, zw), Vector3(x1, yw + 0.25, zw + 0.08), WHITE)
	var bc := Color(0.3, 0.2, 0.13)
	for bx in [x0 + 0.12, x1 - 0.12]:
		ext.aabb("wood", Vector3(bx - 0.05, 2.15, zw), Vector3(bx + 0.05, yw, zw + 0.1), bc)
		ext.beam("wood", Vector3(bx, 2.25, zw + 0.05), Vector3(bx, ye - 0.05, ze - 0.12), 0.08, 0.08, bc)
		ext.beam("wood", Vector3(bx, ye - 0.04, zw + 0.05), Vector3(bx, ye - 0.04, ze - 0.05), 0.08, 0.08, bc)
	# door step
	ext.aabb("stone_dressed", Vector3(-0.05, 0, 0.25), Vector3(1.15, GF, 0.75), Color(0.85, 0.82, 0.76), true)
	# lantern by the door
	var lp := Vector3(1.35, 2.05, 0.3)
	ext.aabb("metal", lp + Vector3(-0.02, -0.02, -0.05), lp + Vector3(0.02, 0.02, 0.12), F.IRON)
	ext.aabb("metal", lp + Vector3(-0.08, -0.2, 0.06), lp + Vector3(0.08, -0.18, 0.22), F.IRON)
	ext.aabb("metal", lp + Vector3(-0.09, 0.02, 0.05), lp + Vector3(0.09, 0.05, 0.23), F.IRON)
	ext.aabb("lampshade", lp + Vector3(-0.07, -0.18, 0.07), lp + Vector3(0.07, 0.02, 0.21), Color(1, 0.9, 0.7))
	add_light(lp + Vector3(0, -0.08, 0.35), Color(1.0, 0.75, 0.45), 0.0, 1.6, 6.0)
	# house sign / number plaque
	ext.aabb("brass", Vector3(1.2, 1.6, 0.25), Vector3(1.32, 1.72, 0.27), F.BRASS)


# =================================================================== stairs

func _stairs() -> void:
	var r := (FF - GF) / 15.0
	var run := 0.26
	var z0 := -1.9
	var tread := Color(0.38, 0.24, 0.15)
	var runner := Color(0.55, 0.16, 0.12)
	for k in 14:
		var top := GF + (k + 1) * r
		var za := z0 - (k + 1) * run
		var zb := z0 - k * run
		inn.aabb("wood", Vector3(0.95, GF, za), Vector3(1.9, top - 0.03, zb), Color(0.86, 0.82, 0.74), false, 63 - 8)
		inn.aabb("wood_gloss", Vector3(0.93, top - 0.035, za), Vector3(1.9, top, zb + 0.025), tread, false, 63 - 8)
		inn.aabb("fabric", Vector3(1.15, top, za), Vector3(1.75, top + 0.008, zb), runner, false, 4)
		inn.aabb("fabric", Vector3(1.15, top - r, zb - 0.002), Vector3(1.75, top - 0.035, zb + 0.004), runner, false, 16)
		# balusters
		for j in 2:
			var bz := zb - run * (0.25 + j * 0.5)
			inn.rod("wood", Vector3(0.99, top, bz), Vector3(0.99, top + 0.86, bz), 0.016, 6, Color(0.9, 0.88, 0.82))
	# collision ramp
	var rise := FF - GF
	var length := 14 * run + 0.01
	var ang := atan2(rise, length)
	var basis := Basis(Vector3.RIGHT, ang)
	var cen := Vector3(1.425, (GF + FF) / 2 - 0.06, z0 - length / 2)
	inn.collider(cen, Vector3(0.95, 0.1, Vector2(length, rise).length() + 0.1), basis)
	# handrail & newels
	var hr := Color(0.3, 0.18, 0.11)
	inn.beam("wood_gloss", Vector3(0.99, GF + r + 0.9, z0), Vector3(0.99, FF + 0.9, z0 - length), 0.06, 0.05, hr)
	for np in [[z0 + 0.05, GF], [z0 - length - 0.02, FF - 0.0]]:
		var nz: float = np[0]
		var ny: float = np[1]
		inn.aabb("wood", Vector3(0.94, ny, nz - 0.05), Vector3(1.04, ny + 1.1, nz + 0.05), hr, true)
		inn.sphere("wood_gloss", Vector3(0.99, ny + 1.17, nz), 0.06, 10, 6, hr)
	# under-stair cupboard door panel
	inn.aabb("wood", Vector3(0.935, GF + 0.05, -5.3), Vector3(0.95, GF + 1.9, -4.5), F.WALNUT)
	inn.sphere("brass", Vector3(0.92, GF + 1.0, -4.6), 0.025, 6, 4, F.BRASS)
	# first floor railing around the hole
	var rail_y := FF + 0.9
	inn.beam("wood_gloss", Vector3(0.9, rail_y, -1.9), Vector3(0.9, rail_y, -5.55), 0.06, 0.05, hr, false)
	inn.beam("wood_gloss", Vector3(0.9, rail_y, -1.9), Vector3(1.92, rail_y, -1.9), 0.06, 0.05, hr, false)
	inn.collider(Vector3(0.9, FF + 0.5, -3.725), Vector3(0.08, 1.0, 3.65))
	inn.collider(Vector3(1.41, FF + 0.5, -1.9), Vector3(1.02, 1.0, 0.08))
	var z := -1.9
	while z > -5.5:
		inn.rod("wood", Vector3(0.9, FF, z), Vector3(0.9, rail_y, z), 0.016, 6, Color(0.9, 0.88, 0.82))
		z -= 0.13
	var x := 0.9
	while x < 1.9:
		inn.rod("wood", Vector3(x, FF, -1.9), Vector3(x, rail_y, -1.9), 0.016, 6, Color(0.9, 0.88, 0.82))
		x += 0.13
	inn.aabb("wood", Vector3(0.85, FF, -1.95), Vector3(0.95, rail_y + 0.12, -1.85), hr)
	inn.sphere("wood_gloss", Vector3(0.9, rail_y + 0.17, -1.9), 0.055, 10, 6, hr)


# =================================================================== lights helper

func add_light(pos: Vector3, col: Color, day: float, night: float, rng_m: float, shadow: bool = false, fire: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.omni_range = rng_m
	l.omni_attenuation = 1.2
	l.shadow_enabled = false  # omni cube shadows re-render the whole merged interior each frame — too costly
	l.light_energy = day
	root.add_child(l)
	lights.append([l, day, night])
	if fire:
		fire_lights.append(l)
	return l


# =================================================================== rooms: furnishing

func _furnish_living() -> void:
	var g := inn
	var y := GF
	var fp := F.fireplace(g, F.X(-4.9, y, LP + 0.55, 0), 0.9, 0.85, 0.4, true)
	add_light(fp, Color(1.0, 0.55, 0.25), 0.9, 1.6, 6.0, true, true)
	# mantel dressing (clock + two blue-rimmed plates as in the anime)
	var my := y + 0.85 + 0.5
	F.mantel_clock(g, F.X(-5.55, my, -2.15, 0))
	F.plate(g, Vector3(-5.0, my + 0.14, -2.22), Vector3(0, 0.25, 1), 0.13)
	F.plate(g, Vector3(-4.6, my + 0.14, -2.22), Vector3(0, 0.25, 1), 0.13)
	F.candle(g, Vector3(-4.2, my, -2.15))
	F.cup(g, Vector3(-4.05, my, -2.12), F.WHITE)
	F.picture(g, F.X(-5.25, y + 2.3, -2.3, 0), 0.62, 0.48, Color(0.35, 0.25, 0.15), 11)
	F.picture(g, F.X(-4.4, y + 2.35, -2.3, 0), 0.5, 0.4, Color(0.25, 0.18, 0.12), 12)
	# bookshelves & cabinet along the back wall
	F.glass_cabinet(g, F.X(-7.2, y, -2.55, 0), 1.0, 2.2, 0.42, F.WALNUT)
	F.bookshelf(g, F.X(-6.15, y, -2.58, 0), 0.95, 2.5, 0.36, 7, F.WALNUT)
	F.bookshelf(g, F.X(-3.4, y, -2.58, 0), 1.45, 2.5, 0.36, 7, F.WALNUT)
	# front wall: bookshelf between the French windows
	F.bookshelf(g, F.X(-4.6, y, LFI - 0.23, 180), 1.6, 2.5, 0.36, 7, F.WALNUT)
	# seating around the hearth
	F.rug(g, Vector3(-4.7, y, -0.36), 3.0, 2.2, 0, "rug_blue")
	F.sofa(g, F.X(-4.7, y, 0.75, 180), 2.0, Color(0.50, 0.24, 0.18))
	F.table(g, F.X(-4.7, y, -0.55, 0), 1.0, 0.6, 0.45, F.LIGHT_OAK, F.OAK, false)
	F.armchair(g, F.X(-6.5, y, -0.7, 90), Color(0.55, 0.26, 0.2))
	F.armchair(g, F.X(-2.75, y, -0.7, -90), Color(0.52, 0.25, 0.19))
	F.round_table(g, F.X(-7.1, y, -1.6, 0), 0.25, 0.62, F.OAK)
	var tl := F.table_lamp(g, F.X(-7.1, y + 0.62, -1.6, 0), Color(0.95, 0.9, 0.8))
	add_light(tl, Color(1.0, 0.8, 0.55), 0.0, 1.0, 4.5)
	var fl := F.floor_lamp(g, F.X(-1.7, y, 1.6, 0))
	add_light(fl, Color(1.0, 0.8, 0.55), 0.0, 1.2, 5.0)
	F.book_stack(g, Vector3(-4.9, y + 0.45, -0.6), 3)
	F.teapot(g, Vector3(-4.4, y + 0.45, -0.5), F.WHITE)
	F.cup(g, Vector3(-4.2, y + 0.45, -0.65), F.WHITE)
	# writing bureau by the side window
	F.bureau(g, F.X(-7.35, y, 0.8, 90), F.MAHOGANY)
	F.chair(g, F.X(-6.75, y, 0.8, -90), F.MAHOGANY, Color(0.45, 0.2, 0.15))
	F.potted_plant(g, fol, Vector3(-1.7, y, 0.2), 0.2, 0.32, 0.7, Color(0.3, 0.48, 0.2))
	F.potted_plant(g, fol, Vector3(-7.45, y, 1.75), 0.16, 0.3, 0.5, Color(0.35, 0.5, 0.22), "frond")
	_record_player(F.X(-1.34, y, -0.4, -90))
	# chandelier
	for p in F.chandelier(g, Vector3(-4.7, GC - 0.3, -0.36), 5, 0.38, 0.55):
		pass
	add_light(Vector3(-4.7, GC - 1.0, -0.36), Color(1.0, 0.85, 0.65), 0.35, 1.8, 7.5)


## Wind-up gramophone on a small cabinet: use it to choose the music.
func _record_player(xf: Transform3D) -> void:
	var g := inn
	var wood := Color(0.42, 0.25, 0.14)
	F.B(g, "wood_gloss", xf, Vector3(0, 0.4, 0), Vector3(0.78, 0.56, 0.42), wood)
	F.B(g, "wood_gloss", xf, Vector3(0, 0.7, 0), Vector3(0.84, 0.04, 0.46), wood.lightened(0.08))
	for sx in [-0.33, 0.33]:
		for sz in [-0.15, 0.15]:
			F.B(g, "wood_gloss", xf, Vector3(sx, 0.06, sz), Vector3(0.06, 0.12, 0.06), wood.darkened(0.2))
	F.B(g, "wood_gloss", xf, Vector3(0, 0.84, 0), Vector3(0.42, 0.24, 0.36), wood.lightened(0.14))
	var top := xf * Vector3(0, 0.96, 0)
	g.cyl("brass", Transform3D(Basis.IDENTITY, top), 0.155, 0.155, 0.012, 24, Color.WHITE)
	# crank on the side
	g.rod("brass", xf * Vector3(0.21, 0.84, 0.0), xf * Vector3(0.31, 0.84, 0.0), 0.009, 6, Color.WHITE)
	g.rod("brass", xf * Vector3(0.31, 0.84, 0.0), xf * Vector3(0.31, 0.93, 0.0), 0.009, 6, Color.WHITE)
	g.sphere("wood_gloss", xf * Vector3(0.31, 0.95, 0.0), 0.022, 8, 5, wood.darkened(0.3))
	# tone arm rising into the brass horn
	var base := xf * Vector3(0.1, 0.96, -0.13)
	g.rod("brass", base, base + Vector3(0, 0.1, 0), 0.016, 8, Color.WHITE)
	var arm_end := xf * Vector3(0.02, 1.015, 0.04)
	g.rod("brass", base + Vector3(0, 0.1, 0), arm_end, 0.008, 6, Color.WHITE)
	var axis := (xf.basis * Vector3(0.0, 0.76, 0.65)).normalized()
	var ref := Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD
	var bx := ref.cross(axis).normalized()
	var bz := bx.cross(axis).normalized()
	var hb := Basis(bx, axis, bz)
	var p := base + Vector3(0, 0.1, 0)
	var r0 := 0.018
	var steps := 9
	for i in steps:
		var t := float(i + 1) / steps
		var r1 := 0.018 + 0.24 * t * t * t
		g.cyl("brass_horn", Transform3D(hb, p), r0, r1, 0.06, 20, Color.WHITE, false)
		p += axis * 0.06
		r0 = r1
	var body := StaticBody3D.new()
	body.name = "RecordPlayer"
	body.set_script(preload("res://scripts/record_player.gd"))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, 1.5, 0.75)
	cs.shape = bs
	cs.position = Vector3(0, 0.75, 0.12)
	body.add_child(cs)
	body.transform = xf
	# a dark disc that really turns while music plays
	var rec := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.145
	disc.bottom_radius = 0.145
	disc.height = 0.006
	disc.radial_segments = 32
	rec.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.03, 0.03, 0.035)
	mat.roughness = 0.28
	mat.metallic_specular = 0.7
	rec.material_override = mat
	rec.position = Vector3(0, 0.977, 0)
	body.add_child(rec)
	var lab := MeshInstance3D.new()
	var ld := CylinderMesh.new()
	ld.top_radius = 0.045
	ld.bottom_radius = 0.045
	ld.height = 0.002
	ld.radial_segments = 16
	lab.mesh = ld
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.72, 0.2, 0.14)
	lab.material_override = lm
	lab.position = Vector3(0.03, 0.004, 0)
	rec.add_child(lab)
	body.set("record", rec)
	root.add_child(body)
	record_player = body


func _furnish_library() -> void:
	var g := inn
	var y := GF
	var wood := Color(0.36, 0.20, 0.12)
	var fp := F.fireplace(g, F.X(-4.9, y, LP - 0.55, 180), 0.9, 0.85, 0.4, false)
	add_light(fp, Color(1.0, 0.55, 0.25), 0.8, 1.5, 6.0, false, true)
	# full height bookshelves on every wall
	F.bookshelf(g, F.X(-7.57, y, -5.625, 90), 4.15, 2.85, 0.36, 8, wood, 0.94, true)
	F.bookshelf(g, F.X(-1.43, y, -6.95, -90), 1.5, 2.85, 0.36, 8, wood, 0.94, true)
	F.bookshelf(g, F.X(-1.43, y, -4.3, -90), 1.5, 2.85, 0.36, 8, wood, 0.94, true)
	F.bookshelf(g, F.X(-4.6, y, -7.57, 0), 2.3, 2.85, 0.36, 8, wood, 0.94, true)
	F.bookshelf(g, F.X(-6.6, y, LP - 0.26, 180), 1.9, 2.85, 0.36, 8, wood, 0.94, true)
	F.bookshelf(g, F.X(-3.3, y, LP - 0.26, 180), 1.55, 2.85, 0.36, 8, wood, 0.94, true)
	# desk with lamp in front of the back shelves
	F.desk(g, F.X(-4.6, y, -5.7, 180), 1.7, 0.85, F.MAHOGANY)
	F.armchair(g, F.X(-4.6, y, -6.72, 0), Color(0.5, 0.22, 0.14), false)
	var dl := F.table_lamp(g, F.X(-4.0, y + 0.76, -5.55, 0), Color(1.0, 0.82, 0.4))
	add_light(dl, Color(1.0, 0.75, 0.4), 0.5, 1.4, 5.0, true)
	F.book_stack(g, Vector3(-5.1, y + 0.76, -5.65), 4)
	F.book_stack(g, Vector3(-4.6, y + 0.76, -5.5), 2)
	F.potion(g, Vector3(-5.3, y + 0.76, -5.45), Color(0.4, 0.9, 0.6))
	F.candle(g, Vector3(-3.8, y + 0.76, -5.85))
	# wingback chair + ottoman (the iconic library corner)
	F.armchair(g, F.X(-6.3, y, -4.4, 150), Color(0.42, 0.2, 0.14), true)
	F.round_table(g, F.X(-6.75, y, -6.3, 0), 0.25, 0.6, wood)
	F.globe(g, F.X(-2.4, y, -7.1, 30))
	F.ladder(g, Vector3(-7.0, y, -6.3), Vector3(-7.32, y + 2.75, -6.3), F.OAK)
	# piles of books on the floor
	var piles := [Vector3(-6.9, y, -7.1), Vector3(-6.55, y, -7.3), Vector3(-3.2, y, -5.0), Vector3(-3.05, y, -5.35),
		Vector3(-5.9, y, -3.9), Vector3(-3.6, y, -6.9), Vector3(-2.3, y, -6.4), Vector3(-7.0, y, -3.7), Vector3(-5.5, y, -7.2)]
	for p in piles:
		F.book_stack(g, p, F.rng.randi_range(4, 11), F.rng.randf() * 3.0)
	# brass sconces
	for s in [[-7.38, -4.7, 90], [-7.38, -7.0, 90], [-1.62, -6.15, -90], [-1.62, -4.0, -90]]:
		var sp := F.sconce(g, F.X(s[0], y + 2.2, s[1], s[2]))
		add_light(sp, Color(1.0, 0.72, 0.4), 0.45, 1.2, 4.5)
	add_light(Vector3(-4.5, GC - 0.6, -5.3), Color(1.0, 0.8, 0.55), 0.3, 0.6, 7.0)


func _furnish_hall() -> void:
	var g := inn
	var y := GF
	F.rug(g, Vector3(0.45, y, -1.0), 0.9, 1.5, 0, "rug_red")
	F.coat_rack(g, F.X(-0.73, y, -0.75, 90), Color(0.07, 0.06, 0.07))
	F.umbrella_stand(g, Vector3(-0.5, y, -0.4))
	F.table(g, F.X(-0.55, y, -3.6, 90), 1.0, 0.35, 0.8, F.MAHOGANY, F.MAHOGANY)
	F.vase_flowers(g, fol, Vector3(-0.55, y + 0.8, -3.85), Color(0.95, 0.6, 0.65))
	F.mirror(g, F.X(-0.75, y + 1.6, -3.6, 90), 0.6, 0.8, F.MAHOGANY)
	F.picture(g, F.X(-0.75, y + 1.6, -4.6, 90), 0.4, 0.5, F.DARK_WOOD, 21)
	F.wall_clock(g, F.X(-0.75, y + 2.1, -2.6, 90))
	var p := F.pendant_bowl(g, Vector3(0.3, GC, -1.2), 0.5)
	add_light(p, Color(1.0, 0.85, 0.65), 0.35, 1.5, 6.0)
	var p2 := F.pendant_bowl(g, Vector3(0.0, GC, -5.8), 0.5)
	add_light(p2, Color(1.0, 0.85, 0.65), 0.25, 1.0, 5.0)


func _furnish_dining() -> void:
	var g := inn
	var y := GF
	F.table(g, F.X(5.0, y, -1.85, 0), 1.8, 0.95, 0.76, Color(0.78, 0.58, 0.36), F.DARK_WOOD)
	for cx in [4.45, 5.55]:
		F.chair(g, F.X(cx, y, -1.15, 180), F.DARK_WOOD)
		F.chair(g, F.X(cx, y, -2.55, 0), F.DARK_WOOD)
	F.chair(g, F.X(3.85, y, -1.85, 90), F.DARK_WOOD)
	F.chair(g, F.X(6.15, y, -1.85, -90), F.DARK_WOOD)
	# table setting like the breakfast scene
	var ty := y + 0.76
	for s in [[4.45, -1.5], [5.55, -1.5], [4.45, -2.2], [5.55, -2.2]]:
		F.plate(g, Vector3(s[0], ty, s[1]), Vector3.UP, 0.12, Color(0.92, 0.92, 0.9))
		g.cyl("ceramic", Transform3D(Basis.IDENTITY, Vector3(s[0], ty + 0.015, s[1])), 0.06, 0.05, 0.03, 12, Color(0.85, 0.7, 0.45))
		g.cyl("potion", Transform3D(Basis.IDENTITY, Vector3(s[0] + 0.18, ty, s[1])), 0.03, 0.03, 0.1, 10, Color(0.95, 0.6, 0.2))
	g.cyl("potion", Transform3D(Basis.IDENTITY, Vector3(5.0, ty, -1.85)), 0.06, 0.07, 0.2, 12, Color(0.95, 0.55, 0.15))
	F.cup(g, Vector3(4.8, ty, -1.75), F.WHITE)
	F.dresser_plates(g, F.X(2.38, y, -2.45, 90), 1.4, Color(0.42, 0.26, 0.15))
	F.cork_board(g, F.X(7.73, y + 1.55, -2.9, -90), 0.6, 0.45)
	F.chest_drawers(g, F.X(5.6, y, -0.5, 180), 1.6, 0.8, 0.42, F.WALNUT, false)
	F.vase_flowers(g, fol, Vector3(5.2, y + 0.83, -0.5), Color(0.98, 0.95, 0.85))
	F.potted_plant(g, fol, Vector3(7.4, y, -0.5), 0.18, 0.3, 0.6)
	F.picture(g, F.X(2.1, y + 1.7, -0.6, 90), 0.4, 0.3, F.DARK_WOOD, 31)
	var lights_pos := F.chandelier(g, Vector3(5.0, GC - 0.2, -1.85), 3, 0.3, 0.6, Color(0.92, 0.9, 0.82))
	add_light(Vector3(5.0, GC - 1.0, -1.85), Color(1.0, 0.85, 0.65), 0.35, 1.8, 7.0)


func _furnish_kitchen() -> void:
	var g := inn
	var y := GF
	var cab := Color(0.40, 0.19, 0.11)
	# back wall run with sink under the window
	F.base_cabinets(g, F.X(4.0, y, -6.45, 0), 3.8, cab, 0.2, -1.3)
	F.wall_cabinets(g, F.X(2.9, y, -6.45, 0), 1.6, cab)
	F.wall_cabinets(g, F.X(5.4, y, -6.45, 0), 1.0, cab)
	g.aabb("tile_kitchen", Vector3(2.1, y + 0.9, -6.735), Vector3(5.9, y + 1.5, -6.72), WHITE, false, 16)
	# range on the right wall with hood + tiles
	F.range_cooker(g, F.X(7.42, y, -4.45, -90))
	F.range_hood(g, F.X(7.45, y, -4.45, -90), GC)
	g.aabb("tile_kitchen", Vector3(7.72, y + 0.9, -5.2), Vector3(7.735, y + 1.7, -3.7), WHITE, false, 2)
	# hanging pans on a rail
	g.rod("brass", Vector3(7.68, y + 1.62, -5.15), Vector3(7.68, y + 1.62, -3.75), 0.012, 6, F.BRASS)
	for i in 4:
		var pz := -5.0 + i * 0.35
		g.rod("metal", Vector3(7.66, y + 1.62, pz), Vector3(7.66, y + 1.45, pz), 0.005, 4, F.IRON)
		g.cyl("copper", Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(7.68, y + 1.3, pz)), 0.12 - i * 0.012, 0.12 - i * 0.012, 0.02, 14, Color(0.85, 0.5, 0.32))
	F.fridge(g, F.X(2.5, y, -6.35, 0))
	# open shelf with jars on the left wall
	g.aabb("wood", Vector3(2.08, y + 1.6, -5.5), Vector3(2.38, y + 1.63, -3.9), F.WALNUT)
	g.aabb("wood", Vector3(2.08, y + 1.95, -5.5), Vector3(2.38, y + 1.98, -3.9), F.WALNUT)
	for i in 6:
		var cz := -5.35 + i * 0.26
		F.jar(g, Vector3(2.23, y + 1.63, cz), F.rng.randf_range(0.12, 0.22), 0.055, Color(0.9, 0.82, 0.6).lerp(Color(0.55, 0.75, 0.45), F.rng.randf()))
		F.jar(g, Vector3(2.23, y + 1.98, cz + 0.1), F.rng.randf_range(0.1, 0.18), 0.05, Color(0.85, 0.6, 0.3).lerp(Color(0.7, 0.3, 0.3), F.rng.randf()))
	# small work table
	F.table(g, F.X(4.6, y, -5.0, 0), 1.2, 0.7, 0.86, Color(0.82, 0.68, 0.48), F.WALNUT, false)
	g.aabb("wood", Vector3(4.2, y + 0.86, -5.2), Vector3(4.6, y + 0.885, -4.9), Color(0.85, 0.7, 0.5))
	g.ellipsoid("matte", Vector3(4.95, y + 0.92, -5.0), Vector3(0.14, 0.07, 0.08), 10, 6, Color(0.85, 0.62, 0.35))
	F.basket(g, Vector3(4.3, y + 0.86, -4.8), 0.13, 0.1)
	for i in 4:
		g.sphere("ceramic", Vector3(4.25 + F.rng.randf_range(-0.05, 0.05), y + 0.98, -4.8 + F.rng.randf_range(-0.05, 0.05)), 0.04, 8, 5, Color(0.85, 0.2, 0.15))
	F.stool(g, F.X(4.2, y, -4.4, 0), F.WALNUT)
	# herbs drying from the beams
	for i in 8:
		F.herb_bundle(g, Vector3(3.0 + i * 0.2, GC - 0.2, -5.4 + (i % 2) * 0.1), Color(0.45, 0.55, 0.3) if i % 3 else Color(0.55, 0.45, 0.6))
	g.rod("wood", Vector3(2.9, GC - 0.2, -5.4), Vector3(4.6, GC - 0.2, -5.4), 0.015, 6, F.OAK)
	add_light(Vector3(4.6, GC - 0.5, -5.0), Color(1.0, 0.86, 0.65), 0.35, 1.6, 6.5)
	add_light(Vector3(7.2, y + 1.6, -4.45), Color(1.0, 0.85, 0.6), 0.0, 0.8, 3.0)


func _furnish_storage() -> void:
	var g := inn
	var y := FF
	F.crate(g, F.X(-7.4, y, -0.9, 10), 0.5)
	F.crate(g, F.X(-7.4, y + 0.5, -0.9, 25), 0.4)
	F.crate(g, F.X(-7.4, y, -1.55, -15), 0.45)
	F.trunk(g, F.X(-5.4, y, -1.7, 0))
	F.barrel(g, F.X(-5.0, y, -0.6, 0))
	F.sheet_covered(g, F.X(-6.0, y, 0.4, 20), 1.2, 0.9, 0.6)
	F.mannequin(g, F.X(-5.1, y, 1.4, -150), Color(0.30, 0.25, 0.4))
	F.wardrobe(g, F.X(-7.5, y, 1.1, 90), 1.0, 2.0, 0.5, F.WALNUT, true)
	# shelf of jars and potions — Elias' "stash"
	g.aabb("wood", Vector3(-6.4, y, -2.77), Vector3(-5.65, y + 1.8, -2.45), F.DARK_WOOD)
	for k in 4:
		var sy := y + 0.25 + k * 0.42
		g.aabb("wood", Vector3(-6.4, sy, -2.77), Vector3(-5.65, sy + 0.02, -2.4), F.DARK_WOOD.lightened(0.1))
		for i in 4:
			var px := -6.3 + i * 0.18
			if (i + k) % 2 == 0:
				F.potion(g, Vector3(px, sy + 0.02, -2.55), Color.from_hsv(F.rng.randf(), 0.6, 0.9))
			else:
				F.jar(g, Vector3(px, sy + 0.02, -2.58), 0.18, 0.06, Color(0.7, 0.8, 0.6))
	F.broom(g, Vector3(-4.75, y, 1.8), Vector3(-4.7, y + 1.4, 1.75))
	F.book_stack(g, Vector3(-6.6, y, -1.0), 8)
	F.book_stack(g, Vector3(-6.3, y, -1.3), 5)
	add_light(F.pendant_cone(g, Vector3(-6.2, FC, -0.4), 0.4), Color(1.0, 0.85, 0.6), 0.25, 1.0, 5.0)


func _furnish_bath() -> void:
	var g := inn
	var y := FF
	F.bathtub(g, F.X(-2.6, y, 1.55, 90))
	F.toilet(g, F.X(-4.15, y, -1.8, 90))
	F.pedestal_sink(g, F.X(-2.4, y, -2.55, 0))
	F.mirror(g, F.X(-2.4, y + 1.6, -2.75, 0), 0.5, 0.65, F.WALNUT)
	F.towel_rail(g, F.X(-1.55, y, 0.5, -90), Color(0.85, 0.88, 0.9))
	F.basket(g, Vector3(-1.6, y, -2.4), 0.2, 0.45, Color(0.82, 0.72, 0.5))
	g.aabb("wood", Vector3(-4.42, y + 1.5, -0.6), Vector3(-4.2, y + 1.53, 0.4), F.WALNUT)
	for i in 4:
		F.jar(g, Vector3(-4.31, y + 1.53, -0.45 + i * 0.25), 0.15, 0.04, Color(0.8, 0.9, 0.95), "ceramic")
	F.rug(g, Vector3(-2.6, y, 0.4), 1.2, 0.7, 0, "rug_cream")
	add_light(F.pendant_bowl(g, Vector3(-2.8, FC, -0.4), 0.35), Color(1.0, 0.9, 0.75), 0.35, 1.3, 5.0)


func _furnish_elias() -> void:
	var g := inn
	var y := FF
	# huge bed for someone of his stature, between the two windows
	F.bed(g, F.X(-4.4, y, -6.3, 0), 1.9, 2.75, F.DARK_WOOD, Color(0.92, 0.92, 0.9), Color(0.22, 0.24, 0.30), 1.3)
	F.rug(g, Vector3(-4.4, y, -4.7), 3.0, 2.0, 0, "rug_red")
	F.armchair(g, F.X(-7.1, y, -5.35, 110), Color(0.4, 0.42, 0.45), false, false)
	F.chest_drawers(g, F.X(-1.55, y, -4.2, -90), 1.0, 1.0, 0.5, F.DARK_WOOD, true)
	F.wardrobe(g, F.X(-7.45, y, -6.6, 90), 1.4, 2.2, 0.6, F.DARK_WOOD)
	F.round_table(g, F.X(-6.4, y, -7.3, 0), 0.22, 0.6, F.DARK_WOOD)
	add_light(F.table_lamp(g, F.X(-6.4, y + 0.6, -7.3, 0), Color(0.9, 0.85, 0.75)), Color(1.0, 0.8, 0.55), 0.0, 0.9, 4.0)
	F.book_stack(g, Vector3(-1.55, y + 1.03, -4.0), 3)
	F.picture(g, F.X(-4.9, y + 1.8, LP - 0.55, 180), 0.6, 0.45, F.DARK_WOOD, 41)
	add_light(Vector3(-4.4, FC - 0.5, -5.3), Color(1.0, 0.85, 0.65), 0.3, 1.2, 7.0)


func _furnish_landing() -> void:
	var g := inn
	var y := FF
	F.rug(g, Vector3(0.05, y, -3.7), 0.8, 3.0, 0, "rug_green")
	F.table(g, F.X(-0.5, y, -3.5, 90), 0.8, 0.35, 0.78, F.WALNUT, F.WALNUT)
	F.potted_plant(g, fol, Vector3(-0.5, y + 0.78, -3.5), 0.12, 0.18, 0.4, Color(0.35, 0.55, 0.22), "frond")
	F.picture(g, F.X(-0.75, y + 1.6, -2.6, 90), 0.4, 0.5, F.DARK_WOOD, 51)
	F.picture(g, F.X(-0.75, y + 1.6, -4.4, 90), 0.4, 0.5, F.DARK_WOOD, 52)
	F.bookshelf(g, F.X(0.5, y, -6.55, 0), 0.9, 1.2, 0.3, 3, F.WALNUT, 0.8)
	add_light(F.pendant_bowl(g, Vector3(0.0, FC, -3.0), 0.45), Color(1.0, 0.85, 0.65), 0.3, 1.2, 6.0)


func _furnish_chise() -> void:
	var g := inn
	var y := FF
	# bed along window 1 (front wall)
	F.bed(g, F.X(5.6, y, -0.78, 90), 0.95, 2.0, Color(0.55, 0.38, 0.24), Color(0.95, 0.94, 0.9), Color(0.62, 0.30, 0.25), 0.9)
	# work desk with tilting panel at window 2 + mini stove + shelves
	var dx := F.X(7.35, y, -1.6, -90)
	F.B(g, "wood", dx, Vector3(0, 0.72, 0), Vector3(1.1, 0.04, 0.6), F.OAK)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			F.B(g, "wood", dx, Vector3(sx * 0.5, 0.36, sz * 0.25), Vector3(0.05, 0.72, 0.05), F.OAK)
	g.box("wood", dx * Vector3(0.1, 0.84, 0.05), Vector3(0.6, 0.02, 0.45), F.LIGHT_OAK, dx.basis * Basis(Vector3.RIGHT, -0.35))
	g.box("matte", dx * Vector3(0.1, 0.855, 0.05), Vector3(0.42, 0.005, 0.32), Color(0.95, 0.93, 0.85), dx.basis * Basis(Vector3.RIGHT, -0.35))
	F.chair(g, F.X(6.7, y, -1.6, 90), F.OAK)
	F.jar(g, Vector3(7.5, y + 0.74, -1.15), 0.12, 0.04, Color(0.6, 0.5, 0.4), "ceramic")
	for i in 3:
		g.rod("wood", Vector3(7.5, y + 0.8, -1.15), Vector3(7.5 + F.rng.randf_range(-0.03, 0.03), y + 0.95, -1.15 + F.rng.randf_range(-0.03, 0.03)), 0.005, 4, Color(0.3, 0.2, 0.1))
	F.potion(g, Vector3(7.45, y + 0.74, -2.0), Color(0.6, 0.85, 0.95))
	F.mini_stove(g, F.X(7.35, y, -2.75, -90), Vector3(7.75, y + 2.1, -2.75))
	g.cyl("metal", Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(7.75, y + 2.1, -2.75)), 0.09, 0.09, 0.03, 12, F.IRON)
	# shelves above the desk on the back wall corner
	for k in 3:
		var sy := y + 1.3 + k * 0.38
		g.aabb("wood", Vector3(6.2, sy, -3.5), Vector3(7.73, sy + 0.025, -3.22), F.OAK)
		F.books(g, F.X(6.95, 0, -3.36, 0), -0.7, 0.2, sy + 0.025, 0.3, -0.13, 0.24, 0.85)
	F.crate(g, F.X(7.45, y + 1.33, -3.36, 5), 0.2, Color(0.85, 0.75, 0.6))
	F.basket(g, Vector3(7.45, y + 1.71, -3.36), 0.1, 0.12)
	# precious-things shelf by window 2
	g.aabb("wood", Vector3(7.5, y + 1.0, -0.95), Vector3(7.73, y + 1.6, -0.45), F.OAK)
	for k in 3:
		F.potion(g, Vector3(7.62, y + 1.03 + k * 0.19, -0.7), Color.from_hsv(0.1 + k * 0.25, 0.4, 0.95))
	# cabinet (A) and dresser (B)
	F.wardrobe(g, F.X(2.37, y, -2.75, 90), 0.85, 1.9, 0.45, Color(0.45, 0.3, 0.18), true)
	F.chest_drawers(g, F.X(3.3, y, -3.25, 0), 0.9, 0.95, 0.45, Color(0.5, 0.34, 0.2), true)
	F.vase_flowers(g, fol, Vector3(3.1, y + 0.98, -3.25), Color(0.95, 0.85, 0.35))
	# rail with hanging herbs + robe on the back wall
	g.rod("wood", Vector3(4.2, y + 1.95, -3.47), Vector3(6.0, y + 1.95, -3.47), 0.018, 6, F.OAK)
	for i in 4:
		F.herb_bundle(g, Vector3(5.0 + i * 0.25, y + 1.95, -3.44), [Color(0.5, 0.6, 0.35), Color(0.6, 0.5, 0.7), Color(0.75, 0.6, 0.3), Color(0.45, 0.55, 0.3)][i])
	g.cyl("fabric", Transform3D(Basis.IDENTITY, Vector3(4.45, y + 0.75, -3.36)), 0.22, 0.09, 1.18, 12, Color(0.9, 0.88, 0.82), false)
	g.cyl("fabric", Transform3D(Basis.IDENTITY, Vector3(4.85, y + 1.0, -3.36)), 0.2, 0.08, 0.93, 12, Color(0.55, 0.2, 0.18), false)
	F.rug(g, Vector3(5.3, y, -2.1), 1.8, 1.2, 0, "rug_cream")
	# slippers
	for sx in [-0.06, 0.06]:
		g.ellipsoid("fabric", Vector3(4.9 + sx, y + 0.02, -1.5), Vector3(0.045, 0.025, 0.11), 8, 4, Color(0.85, 0.8, 0.7))
	F.potted_plant(g, fol, Vector3(7.45, y + 0.0, -0.55), 0.13, 0.2, 0.45, Color(0.35, 0.55, 0.25))
	var pl := F.pendant_cone(g, Vector3(5.0, FC, -1.9), 0.45)
	add_light(pl, Color(1.0, 0.82, 0.55), 0.3, 1.5, 6.0)
	add_light(F.X(7.35, y, -2.75, -90) * Vector3(0, 0.3, 0.3), Color(1.0, 0.5, 0.2), 0.0, 0.5, 2.0, false, true)


func _furnish_spare() -> void:
	var g := inn
	var y := FF
	F.bed(g, F.X(6.7, y, -5.2, -90), 1.0, 2.0, Color(0.6, 0.45, 0.32), Color(0.95, 0.94, 0.9), Color(0.5, 0.58, 0.7), 1.0)
	F.wardrobe(g, F.X(2.4, y, -5.0, 90), 1.0, 2.0, 0.5, Color(0.55, 0.4, 0.28))
	# sewing table with machine — Silky's corner
	F.table(g, F.X(4.6, y, -6.35, 0), 1.0, 0.55, 0.75, F.WALNUT, F.WALNUT)
	g.aabb("metal", Vector3(4.35, y + 0.75, -6.45), Vector3(4.85, y + 0.85, -6.25), Color(0.1, 0.1, 0.1))
	g.aabb("metal", Vector3(4.35, y + 0.85, -6.45), Vector3(4.45, y + 1.05, -6.25), Color(0.1, 0.1, 0.1))
	g.aabb("metal", Vector3(4.35, y + 1.0, -6.45), Vector3(4.85, y + 1.06, -6.25), Color(0.1, 0.1, 0.1))
	g.aabb("brass", Vector3(4.6, y + 0.86, -6.256), Vector3(4.82, y + 0.9, -6.25), F.BRASS)
	F.chair(g, F.X(4.6, y, -5.8, 180), F.WALNUT, Color(0.7, 0.5, 0.5))
	F.mannequin(g, F.X(3.2, y, -6.3, 30), Color(0.88, 0.75, 0.82))
	F.basket(g, Vector3(5.4, y, -6.4), 0.2, 0.25)
	for i in 4:
		g.sphere("fabric", Vector3(5.35 + F.rng.randf_range(-0.08, 0.08), y + 0.28, -6.4 + F.rng.randf_range(-0.08, 0.08)), 0.07, 8, 5, Color.from_hsv(F.rng.randf(), 0.45, 0.85))
	F.rug(g, Vector3(5.0, y, -5.0), 1.8, 1.2, 0, "rug_green")
	add_light(F.pendant_bowl(g, Vector3(5.0, FC, -5.1), 0.4), Color(1.0, 0.85, 0.65), 0.3, 1.2, 6.0)


# =================================================================== conservatory

func _conservatory() -> void:
	var x0 := -0.5
	var x1 := 7.5
	var zw := -7.25   # house wall face
	var z1 := -11.0
	var g := ext
	var fc := CONS_FRAME
	# floor + stone plinth
	g.aabb("stone", Vector3(x0, 0, z1), Vector3(x1, GF - 0.004, zw), WHITE, true, 4 + 1 + 2 + 16 + 32)
	g.aabb("tile_terracotta", Vector3(x0 + 0.2, GF - 0.01, z1 + 0.2), Vector3(x1 - 0.2, GF + 0.002, zw), WHITE, false, 4)
	var ph := 0.5
	g.aabb("stone_dressed", Vector3(x0, 0, z1), Vector3(x1, ph, z1 + 0.2), WHITE, true)
	# left side has the garden door in z[-9.75, -8.85]
	var dz0 := -9.75
	var dz1 := -8.85
	g.aabb("stone_dressed", Vector3(x0, 0, z1), Vector3(x0 + 0.2, ph, dz0), WHITE, true)
	g.aabb("stone_dressed", Vector3(x0, 0, dz1), Vector3(x0 + 0.2, ph, zw), WHITE, true)
	g.aabb("stone_dressed", Vector3(x1 - 0.2, 0, z1), Vector3(x1, ph, zw), WHITE, true)
	g.collider(Vector3(x0 + 0.1, 1.5, (z1 + dz0) / 2), Vector3(0.2, 3.0, dz0 - z1))
	g.collider(Vector3(x0 + 0.1, 1.5, (dz1 + zw) / 2), Vector3(0.2, 3.0, zw - dz1))
	g.collider(Vector3(x1 - 0.1, 1.5, (z1 + zw) / 2), Vector3(0.2, 3.0, zw - z1))
	var eave := 2.75
	var top := 4.0
	# front (back of garden) glass wall
	var n := 10
	var span := (x1 - x0) / n
	for i in n + 1:
		var x := x0 + i * span
		g.aabb("paint", Vector3(x - 0.04, ph, z1 + 0.06), Vector3(x + 0.04, eave, z1 + 0.14), fc)
	g.aabb("paint", Vector3(x0, ph, z1 + 0.06), Vector3(x1, ph + 0.06, z1 + 0.14), fc)
	g.aabb("paint", Vector3(x0, 2.1, z1 + 0.07), Vector3(x1, 2.16, z1 + 0.13), fc)
	g.aabb("paint", Vector3(x0, eave - 0.08, z1 + 0.04), Vector3(x1, eave + 0.04, z1 + 0.16), fc)
	g.aabb("glass", Vector3(x0, ph, z1 + 0.095), Vector3(x1, eave, z1 + 0.105), WHITE, true)
	# side walls (sloping top)
	for sx in [x0 + 0.1, x1 - 0.1]:
		var m := 5
		for k in m + 1:
			var z := z1 + 0.1 + k * (zw - z1 - 0.1) / m
			if sx < 0.0 and z > dz0 - 0.1 and z < dz1 + 0.1:
				continue
			var yt := lerpf(eave, top, (z - z1) / (zw - z1))
			g.aabb("paint", Vector3(sx - 0.04, ph, z - 0.04), Vector3(sx + 0.04, yt, z + 0.04), fc)
		if sx < 0.0:
			g.aabb("paint", Vector3(sx - 0.04, 2.1, z1), Vector3(sx + 0.04, 2.16, dz0), fc)
			g.aabb("paint", Vector3(sx - 0.04, 2.1, dz1), Vector3(sx + 0.04, 2.16, zw), fc)
		else:
			g.aabb("paint", Vector3(sx - 0.04, 2.1, z1), Vector3(sx + 0.04, 2.16, zw), fc)
		var segs_z := [[z1 + 0.1, zw]] if sx > 0.0 else [[z1 + 0.1, dz0], [dz1, zw]]
		for sz in segs_z:
			var za: float = sz[0]
			var zb: float = sz[1]
			var gp := PackedVector3Array([Vector3(sx, ph, za), Vector3(sx, ph, zb), Vector3(sx, lerpf(eave, top, (zb - z1) / (zw - z1)), zb), Vector3(sx, lerpf(eave, top, (za - z1) / (zw - z1)), za)])
			g.poly_facing("glass", gp, Vector3(1, 0, 0), WHITE)
			g.poly_facing("glass", gp, Vector3(-1, 0, 0), WHITE)
		if sx < 0.0:
			var ya := lerpf(eave, top, (dz0 - z1) / (zw - z1))
			var yb := lerpf(eave, top, (dz1 - z1) / (zw - z1))
			var gp2 := PackedVector3Array([Vector3(sx, 2.25, dz0), Vector3(sx, 2.25, dz1), Vector3(sx, yb, dz1), Vector3(sx, ya, dz0)])
			g.poly_facing("glass", gp2, Vector3(1, 0, 0), WHITE)
			g.poly_facing("glass", gp2, Vector3(-1, 0, 0), WHITE)
			g.aabb("paint", Vector3(sx - 0.05, 2.2, dz0), Vector3(sx + 0.05, 2.28, dz1), fc)
			for ez in [dz0, dz1]:
				g.aabb("paint", Vector3(sx - 0.05, 0, ez - 0.04), Vector3(sx + 0.05, 2.28, ez + 0.04), fc)
	# door in the left side
	var dbody_o := {"axis": AZ, "c": x0 + 0.1, "a": -9.3, "w": 0.9, "y0": GF, "y1": 2.2, "out": -1, "t": 0.1, "kind": "door_glazed"}
	g.aabb("stone_dressed", Vector3(x0, 0, -9.8), Vector3(x0 + 0.2, GF, -8.8), WHITE)
	_cons_door(dbody_o)
	# roof: rafters + glass
	var L := Vector2(zw - z1, top - eave).length()
	for i in n + 1:
		var x := x0 + i * span
		g.beam("paint", Vector3(x, eave + 0.06, z1 + 0.1), Vector3(x, top + 0.06, zw), 0.06, 0.1, fc)
	g.beam("paint", Vector3(x0 + 0.1, top + 0.05, zw + 0.05), Vector3(x1 - 0.1, top + 0.05, zw + 0.05), 0.12, 0.12, fc)
	var ga := Vector3(x0 + 0.1, eave + 0.1, z1 + 0.1)
	var gb := Vector3(x1 - 0.1, eave + 0.1, z1 + 0.1)
	var gc := Vector3(x1 - 0.1, top + 0.1, zw)
	var gd := Vector3(x0 + 0.1, top + 0.1, zw)
	g.quad_facing("glass", ga, gb, gc, gd, Vector3(0, 1, -0.3), WHITE)
	g.rod("metal", Vector3(x0, eave + 0.02, z1 + 0.02), Vector3(x1, eave + 0.02, z1 + 0.02), 0.06, 8, Color(0.2, 0.2, 0.2))
	# interior: benches, plants, hanging dried flowers
	var y := GF
	for side in [[x0 + 0.55, 90], [x1 - 0.55, -90]]:
		var bx: float = side[0]
		var bzs := [-10.0, -8.4] if bx > 3.0 else []
		for bz in bzs:
			F.table(g, F.X(bx, y, bz, side[1]), 1.4, 0.6, 0.8, Color(0.6, 0.48, 0.34), Color(0.4, 0.32, 0.22), false)
			for j in 4:
				var pz: float = bz - 0.5 + j * 0.33
				F.potted_plant(g, fol, Vector3(bx + F.rng.randf_range(-0.1, 0.1), y + 0.8, pz), 0.09, 0.14, F.rng.randf_range(0.25, 0.5), Color(0.3, 0.5, 0.2).lerp(Color(0.45, 0.6, 0.25), F.rng.randf()), "frond" if j % 2 == 0 else "shrub")
	for i in 7:
		var px := x0 + 1.5 + i * 0.85
		F.potted_plant(g, fol, Vector3(px, y, z1 + 0.5), 0.2, 0.35, F.rng.randf_range(0.6, 1.2), Color(0.25, 0.48, 0.2).lerp(Color(0.4, 0.6, 0.25), F.rng.randf()), "frond" if i % 2 == 0 else "shrub")
	# big palm in the corner
	F.pot(g, Vector3(6.6, y, -10.3), 0.32, 0.5)
	g.rod("bark", Vector3(6.6, y + 0.5, -10.3), Vector3(6.5, y + 2.5, -10.2), 0.09, 8, Color(0.5, 0.42, 0.32), 0.06)
	for i in 10:
		var a := TAU * i / 10.0
		var dir := Vector3(cos(a), 0.4, sin(a)).normalized()
		var side_v := Vector3(-sin(a), 0, cos(a))
		var b := Basis(side_v, dir, dir.cross(side_v).normalized()).scaled(Vector3(0.5, 1.4, 0.5))
		fol.add("frond", Transform3D(b, Vector3(6.5, y + 2.45, -10.2)), Color(0.3, 0.55, 0.22), dir, 0.9)
	# glowing magical flowers on the work table
	F.table(g, F.X(3.5, y, -9.3, 0), 1.6, 0.8, 0.82, Color(0.55, 0.42, 0.3), Color(0.38, 0.28, 0.2))
	for i in 5:
		var gp2 := Vector3(2.9 + i * 0.3, y + 0.82, -9.3 + F.rng.randf_range(-0.15, 0.15))
		F.pot(g, gp2, 0.07, 0.1, Color(0.5, 0.55, 0.65))
		for k in 5:
			g.sphere("glow_plant", gp2 + Vector3(F.rng.randf_range(-0.05, 0.05), 0.18 + F.rng.randf() * 0.12, F.rng.randf_range(-0.05, 0.05)), 0.022, 6, 4, Color(0.6, 0.9, 1.0))
			g.rod("matte", gp2 + Vector3(0, 0.1, 0), gp2 + Vector3(0, 0.22, 0), 0.004, 4, Color(0.3, 0.5, 0.25))
	g.cyl("metal", Transform3D(Basis.IDENTITY, Vector3(4.1, y + 0.82, -9.1)), 0.09, 0.08, 0.18, 10, Color(0.35, 0.45, 0.4))
	g.rod("metal", Vector3(4.18, y + 0.92, -9.1), Vector3(4.35, y + 1.02, -9.1), 0.015, 6, Color(0.35, 0.45, 0.4))
	add_light(Vector3(3.5, y + 1.3, -9.3), Color(0.5, 0.85, 1.0), 0.0, 0.7, 3.0)
	# hanging lavender & dried flowers (as seen through the glass)
	for i in 14:
		var hx := x0 + 0.8 + i * 0.5
		var hz := lerpf(-10.6, -8.6, float(i % 3) / 2.0)
		var hy := lerpf(eave, top, (hz - z1) / (zw - z1)) - 0.05
		var col: Color = [Color(0.55, 0.45, 0.75), Color(0.9, 0.55, 0.25), Color(0.75, 0.7, 0.85), Color(0.95, 0.7, 0.35)][i % 4]
		F.herb_bundle(g, Vector3(hx, hy, hz), col)
		g.ellipsoid("fabric", Vector3(hx, hy - 0.38, hz), Vector3(0.06, 0.1, 0.06), 8, 5, col)
	add_light(Vector3(3.5, 2.6, -9.0), Color(1.0, 0.9, 0.75), 0.0, 0.6, 7.0)


func _cons_door(o: Dictionary) -> void:
	var body := AnimatableBody3D.new()
	body.set_script(DoorScript)
	body.name = "ConservatoryDoor"
	body.sync_to_physics = false
	body.position = Vector3(o.c, GF, o.a - 0.45)
	var g := Geo.new()
	var fcol := CONS_FRAME
	g.box("paint", Vector3(0.45, 1.0, 0), Vector3(0.9, 0.08, 0.05), fcol, Basis.IDENTITY, true)
	g.box("paint", Vector3(0.45, 2.02, 0), Vector3(0.9, 0.06, 0.05), fcol)
	g.box("paint", Vector3(0.03, 1.02, 0), Vector3(0.06, 2.05, 0.05), fcol)
	g.box("paint", Vector3(0.87, 1.02, 0), Vector3(0.06, 2.05, 0.05), fcol)
	g.box("paint", Vector3(0.45, 0.25, 0), Vector3(0.8, 0.5, 0.04), fcol)
	g.box("glass", Vector3(0.45, 1.5, 0), Vector3(0.8, 1.0, 0.01), WHITE, Basis.IDENTITY, true)
	g.box("glass", Vector3(0.45, 0.75, 0), Vector3(0.8, 0.5, 0.01), WHITE)
	g.sphere("brass", Vector3(0.8, 1.0, 0.05), 0.025, 8, 5, F.BRASS)
	g.collider(Vector3(0.45, 0.25, 0), Vector3(0.9, 0.5, 0.05))
	g.build_into(body)
	body.set_meta("o", o)
	body.call("setup", -PI / 2, 1.0, false)
	root.add_child(body)
	doors.append(body)


# =================================================================== reflection probes

func _probes() -> void:
	var rooms := [
		[-7.75, GF, LP + 0.08, -1.25, GC, LFI], [-7.75, GF, -7.75, -1.25, GC, LP - 0.08], [-0.75, GF, -6.75, 1.92, GC, -0.25],
		[2.08, GF, -3.42, 7.75, GC, -0.25], [2.08, GF, -6.75, 7.75, GC, -3.58],
		[-7.75, FF, LP + 0.08, -4.58, FC, LFI], [-4.42, FF, LP + 0.08, -1.25, FC, LFI], [-7.75, FF, -7.75, -1.25, FC, LP - 0.08],
		[-0.75, FF, -6.75, 1.92, FC, -0.25], [2.08, FF, -3.52, 7.75, FC, -0.25], [2.08, FF, -6.75, 7.75, FC, -3.68],
	]
	for r in rooms:
		var mn := Vector3(r[0], r[1], r[2])
		var mx := Vector3(r[3], r[4], r[5])
		var pr := ReflectionProbe.new()
		pr.position = (mn + mx) * 0.5
		pr.size = mx - mn + Vector3(0.1, 0.1, 0.1)
		pr.box_projection = true
		pr.interior = true
		pr.update_mode = ReflectionProbe.UPDATE_ONCE
		pr.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		pr.blend_distance = 0.3
		root.add_child(pr)


# =================================================================== ivy

func _in_opening(axis: int, c_line: float, a: float, y: float) -> bool:
	for o in openings:
		if o.axis != axis or absf(o.c - c_line) > 0.01:
			continue
		if absf(a - o.a) < o.w / 2.0 - 0.02 and y > o.y0 + 0.02 and y < o.y1 - 0.02:
			return true
	return false


func _ivy_patch(axis: int, c_line: float, c_face: float, outn: float, a0: float, a1: float, y0: float, y1: float, stems: int, density: int, seed_v: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var n := Vector3(0, 0, outn) if axis == AX else Vector3(outn, 0, 0)
	var greens := [Color(0.24, 0.42, 0.14), Color(0.34, 0.52, 0.18), Color(0.44, 0.60, 0.22), Color(0.20, 0.35, 0.12), Color(0.50, 0.62, 0.26)]
	for s in stems:
		var a := r.randf_range(a0, a1)
		var y := y0 + r.randf_range(0.0, 0.3)
		var top := r.randf_range(lerpf(y0, y1, 0.55), y1)
		while y < top:
			var spread := 0.32 * (1.0 + 0.7 * sin(y * 1.7 + s))
			for k in density * 2:
				var la := a + r.randf_range(-spread, spread)
				var ly := y + r.randf_range(-0.12, 0.12)
				if _in_opening(axis, c_line, la, ly):
					continue
				var off := r.randf_range(0.03, 0.16)
				var p := (Vector3(la, ly, c_face) if axis == AX else Vector3(c_face, ly, la)) + n * off
				var face := n + Vector3(0, -0.25, 0)
				var vn := (n + Vector3(r.randf_range(-0.4, 0.4), 0.5, r.randf_range(-0.4, 0.4))).normalized()
				var col: Color = greens[r.randi() % greens.size()]
				col = col * r.randf_range(0.85, 1.15)
				fol.card("ivy", p, face, r.randf_range(0.15, 0.26), col, vn, clampf(off * 6.0, 0.3, 1.0), 0.5)
			y += 0.1
			a = clampf(a + r.randf_range(-0.12, 0.12), a0 - 0.2, a1 + 0.2)
		# a few hanging tendrils
		if r.randf() < 0.5:
			var ty := top
			var ta := a
			for k in 12:
				var p2 := (Vector3(ta, ty, c_face) if axis == AX else Vector3(c_face, ty, ta)) + n * 0.06
				if not _in_opening(axis, c_line, ta, ty):
					fol.card("ivy", p2, n, 0.14, greens[k % 5], n, 0.8, 0.5)
				ty -= 0.09
				ta += r.randf_range(-0.04, 0.04)


func _ivy() -> void:
	# front of left block (z face = 0.55)
	_ivy_patch(AX, LF, LFO, 1, -8.35, -7.3, 0.0, 6.2, 6, 4, 1)
	_ivy_patch(AX, LF, LFO, 1, -7.4, -5.5, 3.9, 6.25, 5, 4, 2)
	_ivy_patch(AX, LF, LFO, 1, -5.4, -4.7, 0.2, 4.6, 3, 3, 3)
	_ivy_patch(AX, LF, LFO, 1, -4.3, -3.6, 3.8, 6.0, 2, 3, 4)
	# right block above porch + vine down beside window
	_ivy_patch(AX, 0.0, 0.25, 1, 1.5, 4.2, 3.2, 6.25, 6, 4, 5)
	_ivy_patch(AX, 0.0, 0.25, 1, 3.25, 3.7, 0.0, 3.4, 2, 3, 6)
	_ivy_patch(AX, 0.0, 0.25, 1, 6.9, 7.6, 3.8, 6.0, 2, 3, 7)
	# back & gables
	_ivy_patch(AX, -8.0, -8.25, -1, -1.9, -0.8, 0.0, 6.2, 5, 4, 8)
	_ivy_patch(AX, -7.0, -7.25, -1, 2.3, 3.7, 3.9, 6.25, 4, 4, 9)
	_ivy_patch(AZ, -8.0, -8.25, -1, 1.1, 2.5, 0.0, 5.4, 4, 4, 10)
	_ivy_patch(AZ, 8.0, 8.25, 1, -7.2, -6.2, 0.0, 6.0, 4, 4, 11)
