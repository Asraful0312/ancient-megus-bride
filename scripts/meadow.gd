extends Node3D
## Wild meadow grass and wildflowers that follow the player, so the open country stays lush however far you walk.
## Chunks are generated from their own seed, so a place always looks the same when you come back to it.

const Foliage = preload("res://scripts/foliage.gd")

const TIERS := [
	{"cell": 12.0, "radius": 3, "grass": {"wh_lush": 2.3, "wh_short": 0.45}},
	{"cell": 24.0, "radius": 3, "grass": {"wh_lush_lod": 1.15, "wh_tall": 0.26}},
]
const DAISY := Color(1.0, 0.98, 0.92, 1.0)
const POPPY := Color(0.96, 0.36, 0.10, 1.0)
const BUTTERCUP := Color(0.98, 0.84, 0.28, 1.0)
const FAR_FLOWERS := ["wh_flowers_a", "wh_flowers_b"]
const PER_FRAME := 1

var terrain
var fol
var target: Node3D
var excluded: Array = []          # Rect2 zones laid out by hand (the gardens)
var _live: Array = [{}, {}]       # per tier: Vector2i -> Array of MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()
var _drift := FastNoiseLite.new()
var _queue: Array = []
var _last_centre: Array = [Vector2i(99999, 0), Vector2i(99999, 0)]


func _ready() -> void:
	_drift.seed = 58
	_drift.frequency = 0.035
	_drift.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_drift.fractal_type = FastNoiseLite.FRACTAL_NONE


## Builds everything around the player at once (used at start-up so nothing pops in).
func fill_now() -> void:
	_sync()
	for q in _queue:
		_build(q[0], q[1])
	_queue.clear()


func _process(_dt: float) -> void:
	_sync()
	for i in mini(PER_FRAME, _queue.size()):
		var q: Array = _queue.pop_front()
		if _wanted(q[0], q[1]) and _live[q[0]].has(q[1]) and _live[q[0]][q[1]].is_empty():
			_build(q[0], q[1])


func _centre(tier: int) -> Vector2i:
	var cell: float = TIERS[tier].cell
	return Vector2i(floori(target.global_position.x / cell), floori(target.global_position.z / cell))


func _wanted(tier: int, key: Vector2i) -> bool:
	var c: Vector2i = _centre(tier)
	var r: int = TIERS[tier].radius
	return absi(key.x - c.x) <= r and absi(key.y - c.y) <= r


func _sync() -> void:
	for tier in TIERS.size():
		var c: Vector2i = _centre(tier)
		if c == _last_centre[tier]:
			continue
		_last_centre[tier] = c
		var live: Dictionary = _live[tier]
		for key in live.keys():
			if not _wanted(tier, key):
				for n in live[key]:
					n.queue_free()
				live.erase(key)
		var r: int = TIERS[tier].radius
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				var key := c + Vector2i(i, j)
				if not live.has(key):
					live[key] = []          # reserved, filled when its turn comes
					_queue.append([tier, key])


func _skip(x: float, z: float) -> bool:
	for rz in excluded:
		var rr: Rect2 = rz
		if x > rr.position.x and x < rr.end.x and z > rr.position.y and z < rr.end.y:
			return true
	return terrain.on_path(x, z, 0.05)


func _scatter(kind: String, count: int, ox: float, oz: float, cell: float) -> void:
	var buf := PackedFloat32Array()
	buf.resize(count * 20)
	var used := 0
	for i in count:
		var x := ox + _rng.randf() * cell
		var z := oz + _rng.randf() * cell
		if _skip(x, z):
			continue
		used = _write(buf, used, x, z, _rng.randf_range(0.85, 1.3), Color(0, 0, 0, 0))
	_commit(kind, buf, used)


func _write(buf: PackedFloat32Array, used: int, x: float, z: float, sc: float, col: Color) -> int:
	var a := _rng.randf() * TAU
	var cs := cos(a) * sc
	var sn := sin(a) * sc
	var o := used * 20
	buf[o] = cs
	buf[o + 1] = 0.0
	buf[o + 2] = sn
	buf[o + 3] = x
	buf[o + 4] = 0.0
	buf[o + 5] = sc * _rng.randf_range(0.85, 1.15)
	buf[o + 6] = 0.0
	buf[o + 7] = terrain.H(x, z)
	buf[o + 8] = -sn
	buf[o + 9] = 0.0
	buf[o + 10] = cs
	buf[o + 11] = z
	buf[o + 12] = 1.0
	buf[o + 13] = 1.0
	buf[o + 14] = 1.0
	buf[o + 15] = 1.0
	buf[o + 16] = col.r
	buf[o + 17] = col.g
	buf[o + 18] = col.b
	buf[o + 19] = col.a
	return used + 1


func _flowers(kind: String, ox: float, oz: float, cell: float) -> void:
	var count := int(cell * cell * 0.5)
	var buf := PackedFloat32Array()
	buf.resize(count * 20)
	var used := 0
	for i in count:
		var x := ox + _rng.randf() * cell
		var z := oz + _rng.randf() * cell
		var d := _drift.get_noise_2d(x, z)
		var d2 := _drift.get_noise_2d(z + 400.0, x - 300.0)
		var col := DAISY
		if d2 > 0.48:
			col = POPPY
		elif d < 0.2 and d2 < -0.5:
			col = BUTTERCUP
		elif d < 0.2:
			continue
		if _skip(x, z):
			continue
		used = _write(buf, used, x, z, _rng.randf_range(1.0, 1.7), col)
	_commit(kind, buf, used)


func _commit(kind: String, buf: PackedFloat32Array, used: int) -> void:
	if used == 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = fol.shared_mesh(kind)
	mm.instance_count = used
	mm.buffer = buf.slice(0, used * 20)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mmi.visibility_range_end = Foliage.VIS_END[kind]
	mmi.visibility_range_end_margin = 4.0
	if Foliage.VIS_BEGIN.has(kind):
		mmi.visibility_range_begin = Foliage.VIS_BEGIN[kind]
		mmi.visibility_range_begin_margin = 3.0
	mmi.set_instance_shader_parameter(&"anime", 1.0)
	mmi.set_instance_shader_parameter(&"anime_base", Foliage.ANIME_BASE)
	add_child(mmi)
	_pending_nodes.append(mmi)


var _pending_nodes: Array = []


func _build(tier: int, key: Vector2i) -> void:
	var t: Dictionary = TIERS[tier]
	var cell: float = t.cell
	var ox := key.x * cell
	var oz := key.y * cell
	_rng.seed = hash([tier, key.x, key.y])
	_pending_nodes = []
	# a chunk wholly inside a garden stays empty
	if not (_skip(ox + 0.5, oz + 0.5) and _skip(ox + cell - 0.5, oz + 0.5) and _skip(ox + 0.5, oz + cell - 0.5) and _skip(ox + cell - 0.5, oz + cell - 0.5)
			and _skip(ox + cell * 0.5, oz + cell * 0.5)):
		for kind in t.grass:
			_scatter(kind, int(cell * cell * float(t.grass[kind])), ox, oz, cell)
		if tier == 1:
			for k in FAR_FLOWERS:
				_flowers(k, ox, oz, cell)
	_live[tier][key] = _pending_nodes
