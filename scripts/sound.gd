extends Node
## Music, ambience and sound effects.

signal track_changed(title: String)

const MUSIC_DIR := "res://assets/bg-musics/"
const SFX_DIR := "res://assets/sfx/"
const TRACKS := [
	{"file": "Chise’s Pastoral.mp3", "title": "Chise's Pastoral"},
	{"file": "The Ancient Magus Bride's Main Theme.mp3", "title": "The Ancient Magus' Bride Main Theme"},
	{"file": "精霊の舞～Dance of the Spirit.mp3", "title": "Dance of the Spirits"},
	{"file": "陽だまり猫に窓.mp3", "title": "A Cat in the Sunny Window"},
	{"file": "いにしえの魔法伝説.mp3", "title": "Legend of Ancient Magic"},
	{"file": "魔雫のカケラ.mp3", "title": "Fragments of a Magic Drop"},
	{"file": "弓のアンソロジー.mp3", "title": "Anthology of the Bow"},
]
const SURFACE_DB := {"wood": -9.0, "carpet": -9.0, "stone": -11.0, "gravel": -10.0, "grass": -10.0, "dirt": -9.0}
const VARIANTS := 3
const FADE := 1.2
const AMB_FULL_DB := {"birds": -11.0, "wind": -17.0, "crickets": -14.0}
# how loud each outdoor layer is at each time of day: Morning, Evening, Night, Misty dawn
const AMB_MIX := {"birds": [1.0, 0.55, 0.0, 0.7], "wind": [0.6, 0.7, 0.9, 0.9], "crickets": [0.0, 0.4, 1.0, 0.0]}
const INDOOR_MIX := 0.22

var current := 0                   # index in tracks, -1 = music off
## The TRACKS whose files are actually in assets/bg-musics (the soundtrack is not shipped with the source).
var tracks: Array = []
var music_volume := 0.75
var indoor := false
var _tod := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _fade: Tween
var _steps: Dictionary = {}
var _last_step: Dictionary = {}
var _step_pool: Array = []
var _step_next := 0
var _doors: Dictionary = {"open": [], "close": []}
var _amb: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _bus(bus_name: String, db: float) -> void:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(i, db)


func _ready() -> void:
	add_to_group("sound")
	_rng.randomize()
	_bus("Music", linear_to_db(music_volume))
	_bus("SFX", 0.0)
	_bus("Ambience", 0.0)
	_music_a = _player("Music")
	_music_b = _player("Music")
	for s in SURFACE_DB:
		var bank := []
		var n := 1
		while ResourceLoader.exists(SFX_DIR + "step_%s_%d.wav" % [s, n]):
			bank.append(load(SFX_DIR + "step_%s_%d.wav" % [s, n]))
			n += 1
		_steps[s] = bank
	for i in VARIANTS:
		_doors.open.append(load(SFX_DIR + "door_open_%d.wav" % (i + 1)))
		_doors.close.append(load(SFX_DIR + "door_close_%d.wav" % (i + 1)))
	for i in 4:
		_step_pool.append(_player("SFX"))
	for k in AMB_MIX:
		var stream := _looped(SFX_DIR + "amb_%s.wav" % k)
		var p := _player("Ambience")
		p.stream = stream
		p.volume_db = -60.0
		p.play(_rng.randf() * maxf(stream.get_length() - 1.0, 0.0))
		_amb[k] = p
	for t in TRACKS:
		if ResourceLoader.exists(MUSIC_DIR + String(t.file)):
			tracks.append(t)
	play_track(0 if not tracks.is_empty() else -1)


func _looped(path: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func title() -> String:
	return "No music" if current < 0 else String(tracks[current].title)


func is_playing() -> bool:
	return current >= 0 and _music_a.playing


func play_track(i: int) -> void:
	if i >= tracks.size():
		i = -1
	current = i
	if _fade:
		_fade.kill()
	# the old track fades out on B while the new one fades in on A
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(_music_b, "volume_db", -60.0, FADE)
	if i >= 0:
		var stream: AudioStreamMP3 = load(MUSIC_DIR + String(tracks[i].file))
		stream.loop = true
		_music_a.stream = stream
		_music_a.volume_db = -60.0
		_music_a.play()
		_fade.tween_property(_music_a, "volume_db", 0.0, FADE)
	_fade.chain().tween_callback(_music_b.stop)
	track_changed.emit(title())


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	var i := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(music_volume, 0.0001)))
	AudioServer.set_bus_mute(i, music_volume <= 0.001)


func step(surface: String, loud: float = 0.0) -> void:
	var bank: Array = _steps.get(surface, [])
	if bank.is_empty():
		return
	var pick := _rng.randi() % bank.size()
	if bank.size() > 1 and pick == _last_step.get(surface, -1):
		pick = (pick + 1) % bank.size()
	_last_step[surface] = pick
	var p: AudioStreamPlayer = _step_pool[_step_next]
	_step_next = (_step_next + 1) % _step_pool.size()
	p.stream = bank[pick]
	p.pitch_scale = _rng.randf_range(0.93, 1.07)
	p.volume_db = float(SURFACE_DB[surface]) + loud + _rng.randf_range(-1.5, 1.0)
	p.play()


func _spatial(stream: AudioStream, pos: Vector3, db: float, unit: float, max_d: float, parent: Node) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.stream = stream
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = max_d
	parent.add_child(p)
	p.global_position = pos
	return p


func door(pos: Vector3, opening: bool) -> void:
	var bank: Array = _doors.open if opening else _doors.close
	var p := _spatial(bank[_rng.randi() % bank.size()], pos, -8.0, 3.0, 24.0, self)
	p.pitch_scale = _rng.randf_range(0.96, 1.04)
	p.finished.connect(p.queue_free)
	p.play()


## A crackling fire you can hear as you come near the hearth.
func add_fire(pos: Vector3) -> void:
	var stream := _looped(SFX_DIR + "amb_fire.wav")
	var p := _spatial(stream, pos, -10.0, 1.6, 10.0, self)
	p.play(_rng.randf() * maxf(stream.get_length() - 1.0, 0.0))


func set_time_of_day(i: int) -> void:
	_tod = i


func _process(dt: float) -> void:
	var inside := INDOOR_MIX if indoor else 1.0
	for k in _amb:
		var want: float = float(AMB_MIX[k][_tod]) * inside
		var db := float(AMB_FULL_DB[k]) + linear_to_db(maxf(want, 0.001))
		var p: AudioStreamPlayer = _amb[k]
		p.volume_db = move_toward(p.volume_db, db, dt * 22.0)
