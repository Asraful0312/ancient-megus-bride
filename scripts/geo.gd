extends RefCounted
## Batched procedural geometry builder. Everything added is merged into one mesh per material.
## Winding: callers pass quads counter-clockwise as seen from the front; Godot wants clockwise, so we flip.

const Mats = preload("res://scripts/mats.gd")


class Surf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()


var surfs: Dictionary = {}
var col_boxes: Array = []
## > 0: split every material batch into XZ cells of this size so hidden parts can be culled.
var chunk := 0.0
## Height of the batching cells. 0 = one layer (open ground, where splitting by height only adds draw calls).
var chunk_y := 3.2
## When set, only these materials cast sun shadows from this batch.
var shadow_casters: Array = []
## > 0: all shadow casters are merged into plain meshes of this cell size, one draw per cell in the shadow pass.
var shadow_proxy_cell := 0.0

const FACES := [
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
]
# face bits: 1 +X, 2 -X, 4 +Y, 8 -Y, 16 +Z, 32 -Z
const NO_BOTTOM := 63 - 8
const NO_BACK := 63 - 32


func _s(m: String) -> Surf:
	var s: Surf = surfs.get(m)
	if s == null:
		s = Surf.new()
		surfs[m] = s
	return s


static func wuv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z)
	if a.x >= a.z:
		return Vector2(p.z, p.y)
	return Vector2(p.x, p.y)


func tri(m: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, col: Color) -> void:
	var s := _s(m)
	s.v.append(a)
	s.v.append(c)
	s.v.append(b)
	s.n.append(na)
	s.n.append(nc)
	s.n.append(nb)
	s.uv.append(ua)
	s.uv.append(uc)
	s.uv.append(ub)
	s.c.append(col)
	s.c.append(col)
	s.c.append(col)


func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color = Color.WHITE) -> void:
	var nrm := (b - a).cross(c - a)
	if nrm.length_squared() < 1e-14:
		nrm = (c - a).cross(d - a)
	nrm = nrm.normalized()
	var ua := wuv(a, nrm)
	var ub := wuv(b, nrm)
	var uc := wuv(c, nrm)
	var ud := wuv(d, nrm)
	tri(m, a, b, c, nrm, nrm, nrm, ua, ub, uc, col)
	tri(m, a, c, d, nrm, nrm, nrm, ua, uc, ud, col)


func quad_uv(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col: Color = Color.WHITE) -> void:
	var nrm := (b - a).cross(c - a)
	if nrm.length_squared() < 1e-14:
		nrm = (c - a).cross(d - a)
	nrm = nrm.normalized()
	tri(m, a, b, c, nrm, nrm, nrm, ua, ub, uc, col)
	tri(m, a, c, d, nrm, nrm, nrm, ua, uc, ud, col)


## Quad whose facing is decided by a hint direction instead of vertex order.
func quad_facing(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3, col: Color = Color.WHITE) -> void:
	var nrm := (b - a).cross(c - a)
	if nrm.length_squared() < 1e-14:
		nrm = (c - a).cross(d - a)
	if nrm.dot(hint) < 0.0:
		quad(m, a, d, c, b, col)
	else:
		quad(m, a, b, c, d, col)


## Convex polygon; flips to face `hint`.
func poly_facing(m: String, pts: PackedVector3Array, hint: Vector3, col: Color = Color.WHITE) -> void:
	var nrm := Vector3.ZERO
	var cnt := pts.size()
	for i in cnt:
		var p := pts[i]
		var q := pts[(i + 1) % cnt]
		nrm += Vector3((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y))
	# Newell gives the CCW normal (right-handed)
	var ordered := pts
	if nrm.dot(hint) < 0.0:
		ordered = PackedVector3Array()
		for i in range(cnt - 1, -1, -1):
			ordered.append(pts[i])
		nrm = -nrm
	nrm = nrm.normalized()
	for i in range(1, cnt - 1):
		var a := ordered[0]
		var b := ordered[i]
		var c := ordered[i + 1]
		tri(m, a, b, c, nrm, nrm, nrm, wuv(a, nrm), wuv(b, nrm), wuv(c, nrm), col)


## Extrude a planar convex profile along `axis` by `depth` (centred on the profile plane).
func prism(m: String, profile: PackedVector3Array, axis: Vector3, depth: float, col: Color = Color.WHITE) -> void:
	var off := axis.normalized() * depth * 0.5
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var centre := Vector3.ZERO
	for p in profile:
		front.append(p + off)
		back.append(p - off)
		centre += p
	centre /= profile.size()
	poly_facing(m, front, axis, col)
	poly_facing(m, back, -axis, col)
	var cnt := profile.size()
	for i in cnt:
		var j := (i + 1) % cnt
		var mid := (profile[i] + profile[j]) * 0.5
		var hint := mid - centre
		quad_facing(m, back[i], back[j], front[j], front[i], hint, col)


func box(m: String, center: Vector3, size: Vector3, col: Color = Color.WHITE, basis: Basis = Basis.IDENTITY, collide: bool = false, faces: int = 63) -> void:
	var h := size * 0.5
	for i in 6:
		if ((faces >> i) & 1) == 0:
			continue
		var f: Array = FACES[i]
		var n: Vector3 = f[0]
		var t: Vector3 = f[1]
		var b: Vector3 = f[2]
		var fc: Vector3 = n * absf(n.dot(h))
		var tt: Vector3 = t * absf(t.dot(h))
		var bb: Vector3 = b * absf(b.dot(h))
		quad(m, center + basis * (fc - tt - bb), center + basis * (fc + tt - bb), center + basis * (fc + tt + bb), center + basis * (fc - tt + bb), col)
	if collide:
		col_boxes.append([Transform3D(basis, center), size])


## Axis aligned box from min/max corners.
func aabb(m: String, mn: Vector3, mx: Vector3, col: Color = Color.WHITE, collide: bool = false, faces: int = 63) -> void:
	box(m, (mn + mx) * 0.5, (mx - mn).abs(), col, Basis.IDENTITY, collide, faces)


func collider(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	col_boxes.append([Transform3D(basis, center), size])


## Frustum / cylinder along local +Y of xf, base at xf.origin.
func cyl(m: String, xf: Transform3D, r0: float, r1: float, h: float, segs: int = 12, col: Color = Color.WHITE, caps: bool = true) -> void:
	var slope := (r0 - r1) / maxf(h, 0.0001)
	var ravg := (r0 + r1) * 0.5
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var p00 := xf * Vector3(c0 * r0, 0, s0 * r0)
		var p10 := xf * Vector3(c1 * r0, 0, s1 * r0)
		var p11 := xf * Vector3(c1 * r1, h, s1 * r1)
		var p01 := xf * Vector3(c0 * r1, h, s0 * r1)
		var n0 := (xf.basis * Vector3(c0, slope, s0)).normalized()
		var n1 := (xf.basis * Vector3(c1, slope, s1)).normalized()
		var u00 := Vector2(a0 * ravg, 0.0)
		var u10 := Vector2(a1 * ravg, 0.0)
		var u01 := Vector2(a0 * ravg, h)
		var u11 := Vector2(a1 * ravg, h)
		tri(m, p10, p00, p01, n1, n0, n0, u10, u00, u01, col)
		tri(m, p10, p01, p11, n1, n0, n1, u10, u01, u11, col)
		if caps:
			if r1 > 0.0005:
				var ct := xf * Vector3(0, h, 0)
				var nu := (xf.basis * Vector3.UP).normalized()
				tri(m, ct, p11, p01, nu, nu, nu, wuv(ct, nu), wuv(p11, nu), wuv(p01, nu), col)
			if r0 > 0.0005:
				var cb := xf.origin
				var nd := (xf.basis * Vector3.DOWN).normalized()
				tri(m, cb, p00, p10, nd, nd, nd, wuv(cb, nd), wuv(p00, nd), wuv(p10, nd), col)


func ellipsoid(m: String, center: Vector3, r: Vector3, segs: int = 12, rings: int = 8, col: Color = Color.WHITE, basis: Basis = Basis.IDENTITY, t_max: float = PI) -> void:
	for j in rings:
		var t0 := t_max * j / rings
		var t1 := t_max * (j + 1) / rings
		for i in segs:
			var f0 := TAU * i / segs
			var f1 := TAU * (i + 1) / segs
			var d00 := Vector3(sin(t0) * cos(f0), cos(t0), sin(t0) * sin(f0))
			var d01 := Vector3(sin(t0) * cos(f1), cos(t0), sin(t0) * sin(f1))
			var d10 := Vector3(sin(t1) * cos(f0), cos(t1), sin(t1) * sin(f0))
			var d11 := Vector3(sin(t1) * cos(f1), cos(t1), sin(t1) * sin(f1))
			var p00 := center + basis * (d00 * r)
			var p01 := center + basis * (d01 * r)
			var p10 := center + basis * (d10 * r)
			var p11 := center + basis * (d11 * r)
			var n00 := (basis * (d00 / r)).normalized()
			var n01 := (basis * (d01 / r)).normalized()
			var n10 := (basis * (d10 / r)).normalized()
			var n11 := (basis * (d11 / r)).normalized()
			tri(m, p11, p10, p00, n11, n10, n00, wuv(p11, n11), wuv(p10, n10), wuv(p00, n00), col)
			tri(m, p11, p00, p01, n11, n00, n01, wuv(p11, n11), wuv(p00, n00), wuv(p01, n01), col)


func sphere(m: String, center: Vector3, radius: float, segs: int = 12, rings: int = 8, col: Color = Color.WHITE) -> void:
	ellipsoid(m, center, Vector3(radius, radius, radius), segs, rings, col)


## Segment of a box between two points (beams, rails, branches).
func beam(m: String, a: Vector3, b: Vector3, w: float, h: float, col: Color = Color.WHITE, collide: bool = false) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.0001:
		return
	var z := d / L
	var up := Vector3.UP if absf(z.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x).normalized()
	box(m, (a + b) * 0.5, Vector3(w, h, L), col, Basis(x, y, z), collide)


func rod(m: String, a: Vector3, b: Vector3, r: float, segs: int = 8, col: Color = Color.WHITE, r_end: float = -1.0) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.0001:
		return
	var y := d / L
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	cyl(m, Transform3D(Basis(x, y, z), a), r, r if r_end < 0.0 else r_end, L, segs, col)


func _split(s: Surf) -> Array:
	if chunk <= 0.0:
		return [s]
	var buckets := {}
	var n := s.v.size()
	for i in range(0, n, 3):
		var c := (s.v[i] + s.v[i + 1] + s.v[i + 2]) / 3.0
		var key := Vector3i(floori(c.x / chunk), floori(c.y / chunk_y) if chunk_y > 0.0 else 0, floori(c.z / chunk))
		var b: Surf = buckets.get(key)
		if b == null:
			b = Surf.new()
			buckets[key] = b
		b.v.append_array(s.v.slice(i, i + 3))
		b.n.append_array(s.n.slice(i, i + 3))
		b.uv.append_array(s.uv.slice(i, i + 3))
		b.c.append_array(s.c.slice(i, i + 3))
	return buckets.values()


func _casts(m: String) -> bool:
	return Mats.casts_shadow(m) and (shadow_casters.is_empty() or m in shadow_casters)


func _mesh_nodes(target: Node3D) -> void:
	for m in surfs.keys():
		for part in _split(surfs[m]):
			_mesh_node(target, m, part)
	if shadow_proxy_cell > 0.0:
		_shadow_proxy(target)


## One bare mesh per cell standing in for every material in the shadow pass.
func _shadow_proxy(target: Node3D) -> void:
	var cells := {}
	for m in surfs.keys():
		if not _casts(m):
			continue
		var v: PackedVector3Array = surfs[m].v
		for i in range(0, v.size(), 3):
			var c := (v[i] + v[i + 1] + v[i + 2]) / 3.0
			var key := Vector2i(floori(c.x / shadow_proxy_cell), floori(c.z / shadow_proxy_cell))
			if not cells.has(key):
				cells[key] = PackedVector3Array()
			var b: PackedVector3Array = cells[key]
			b.append(v[i])
			b.append(v[i + 1])
			b.append(v[i + 2])
			cells[key] = b
	for key in cells:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = cells[key]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "ShadowProxy_%d_%d" % [key.x, key.y]
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		target.add_child(mi)


func _mesh_node(target: Node3D, m: String, s: Surf) -> void:
		if s.v.is_empty():
			return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_TEX_UV] = s.uv
		arr[Mesh.ARRAY_COLOR] = s.c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, Mats.get_mat(m))
		var mi := MeshInstance3D.new()
		mi.name = m
		mi.mesh = mesh
		if shadow_proxy_cell > 0.0 or not _casts(m):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		target.add_child(mi)


func build(parent: Node, node_name: String = "Geo") -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	parent.add_child(root)
	_mesh_nodes(root)
	if not col_boxes.is_empty():
		var body := StaticBody3D.new()
		body.name = "Collision"
		root.add_child(body)
		_add_shapes(body)
	return root


## Build meshes + shapes directly inside an existing (physics) node using local coordinates.
func build_into(node: Node3D) -> void:
	_mesh_nodes(node)
	if node is CollisionObject3D:
		_add_shapes(node)


func _add_shapes(body: Node3D) -> void:
	for cb in col_boxes:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = cb[1]
		cs.shape = bs
		cs.transform = cb[0]
		body.add_child(cs)
