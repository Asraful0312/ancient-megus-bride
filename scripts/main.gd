extends Node3D
## Builds the world of Elias' house, sets up lighting / time of day, the player and the HUD.

const House = preload("res://scripts/house.gd")
const Garden = preload("res://scripts/garden.gd")
const Foliage = preload("res://scripts/foliage.gd")
const Player = preload("res://scripts/player.gd")
const Mats = preload("res://scripts/mats.gd")
const Meadow = preload("res://scripts/meadow.gd")
const Sound = preload("res://scripts/sound.gd")
const MusicMenu = preload("res://scripts/music_menu.gd")
const F = preload("res://scripts/furniture.gd")

const TOD := [
	{"name": "Morning", "sun": Vector2(-38, 30), "col": Color(1.0, 0.95, 0.86), "e": 1.55,
		"top": Color(0.13, 0.42, 0.87), "hor": Color(0.70, 0.90, 0.98), "cloud": Color(1, 1, 1), "cshadow": Color(0.46, 0.62, 0.92), "gain": 1.32,
		"amb": 0.45, "fog": Color(0.74, 0.86, 0.96), "vfog": 0.0008, "lamps": 0.0, "stars": 0.0, "cover": 0.45},
	{"name": "Golden autumn evening", "sun": Vector2(-9, 62), "col": Color(1.0, 0.66, 0.38), "e": 1.35,
		"top": Color(0.32, 0.42, 0.72), "hor": Color(1.0, 0.74, 0.52), "cloud": Color(1.0, 0.86, 0.72), "cshadow": Color(0.62, 0.50, 0.60), "gain": 1.4,
		"amb": 0.5, "fog": Color(1.0, 0.76, 0.56), "vfog": 0.006, "lamps": 0.6, "stars": 0.0, "cover": 0.5},
	{"name": "Night", "sun": Vector2(-42, -35), "col": Color(0.55, 0.66, 1.0), "e": 0.16,
		"top": Color(0.01, 0.02, 0.06), "hor": Color(0.05, 0.07, 0.15), "cloud": Color(0.14, 0.16, 0.24), "cshadow": Color(0.05, 0.06, 0.1), "gain": 1.0,
		"amb": 0.22, "fog": Color(0.08, 0.1, 0.18), "vfog": 0.008, "lamps": 1.0, "stars": 1.0, "cover": 0.35},
	{"name": "Misty dawn", "sun": Vector2(-16, 40), "col": Color(1.0, 0.86, 0.72), "e": 1.0,
		"top": Color(0.45, 0.6, 0.82), "hor": Color(0.88, 0.88, 0.88), "cloud": Color(1, 0.97, 0.95), "cshadow": Color(0.75, 0.75, 0.8), "gain": 1.45,
		"amb": 0.7, "fog": Color(0.86, 0.88, 0.9), "vfog": 0.035, "lamps": 0.15, "stars": 0.0, "cover": 0.6},
]

const QUALITY := [
	{"name": "Performance", "sdfgi": false, "vfog": false, "ssil": false, "ssr": false, "splits": 2, "scale": 0.6, "ssao": false, "glow": false, "shadow_m": 38.0},
	{"name": "Balanced", "sdfgi": true, "vfog": true, "ssil": false, "ssr": false, "splits": 2, "scale": 0.77, "ssao": true, "glow": true, "shadow_m": 65.0},
	{"name": "High", "sdfgi": true, "vfog": true, "ssil": true, "ssr": true, "splits": 4, "scale": 1.0, "ssao": true, "glow": true, "shadow_m": 65.0},
]

var quality := 1
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var house
var player
var tod := 0
var hud_hint: Label
var hud_help: Label
var hud_toast: Label
var hud_root: CanvasLayer
var toast_t := 0.0
var fireflies: GPUParticles3D
var fire_base: Dictionary = {}
var garden
var sound
var music_menu


func _ready() -> void:
	_setup_input()
	_setup_env()
	var t0 := Time.get_ticks_msec()
	var fol = Foliage.new()
	house = House.new()
	house.build(self, fol)
	garden = Garden.new()
	garden.build(self, fol)
	fol.build(self)
	_particles()
	print("World built in %d ms" % (Time.get_ticks_msec() - t0))
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.set_pose(Vector3(0.5, 0.05, 17.0), 0.0, 4.0)
	var meadow = Meadow.new()
	meadow.name = "Meadow"
	meadow.terrain = garden.terrain
	meadow.fol = fol
	meadow.target = player
	meadow.excluded = [Rect2(garden.GX0 - 0.4, garden.GZ0 - 0.4, garden.GX1 - garden.GX0 + 0.8, garden.GZ1 - garden.GZ0 + 0.8), Rect2(garden.GX1, garden.GZ0 - 0.4, 42.4, 44.8)]
	add_child(meadow)
	meadow.fill_now()
	print("World + meadow built in %d ms" % (Time.get_ticks_msec() - t0))
	for l in house.fire_lights:
		fire_base[l] = l.light_energy
	_hud()
	_setup_audio()
	RenderingServer.gi_set_use_half_resolution(true)
	apply_quality(1)
	apply_tod(0)
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	if "--profile" in OS.get_cmdline_user_args():
		_run_profile.call_deferred()
	elif "--soundtest" in OS.get_cmdline_user_args():
		_run_soundtest.call_deferred(shots)
	elif "--startest" in OS.get_cmdline_user_args():
		_run_startest.call_deferred(shots)
	elif "--doortest" in OS.get_cmdline_user_args():
		_run_doortest.call_deferred()
	elif "--perf" in OS.get_cmdline_user_args():
		_run_perf.call_deferred()
	elif shots != "":
		_run_shots.call_deferred(shots)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _setup_audio() -> void:
	sound = Sound.new()
	sound.name = "Sound"
	add_child(sound)
	music_menu = MusicMenu.new()
	music_menu.name = "MusicMenu"
	music_menu.sound = sound
	music_menu.player = player
	add_child(music_menu)
	sound.track_changed.connect(func(t: String): _toast("Now playing: " + t))
	_toast("Now playing: " + sound.title())
	house.record_player.set("sound", sound)
	house.record_player.set("menu", music_menu)
	for l in house.fire_lights:
		sound.add_fire(l.global_position)
	player.on_step = _on_step


func _on_step(pos: Vector3, mode: Variant) -> void:
	var landing: bool = typeof(mode) == TYPE_INT and mode == -1
	var running: bool = typeof(mode) == TYPE_BOOL and mode
	sound.step(surface_at(pos), 3.0 if landing else (1.5 if running else 0.0))


func in_house(pos: Vector3) -> bool:
	return pos.x > -8.2 and pos.x < 8.2 and pos.z > -11.0 and pos.z < house.LF + 0.2 and pos.y > 0.08


## Which footstep sound belongs under this position.
func surface_at(pos: Vector3) -> String:
	if not in_house(pos):
		return garden.surface_at(pos.x, pos.z)
	for r in F.rug_areas:
		var c: Vector3 = r[0]
		if absf(pos.y - c.y) < 0.4 and absf(pos.x - c.x) < r[1] * 0.5 and absf(pos.z - c.z) < r[2] * 0.5:
			return "carpet"
	if pos.z < -7.15:
		return "stone"       # conservatory tiles
	var best := "wood"
	for f in house.floors:
		if absf(pos.y - float(f[4])) < 1.0 and pos.x >= f[0] and pos.x <= f[2] and pos.z >= f[1] and pos.z <= f[3]:
			var m: String = f[5]
			if m.begins_with("tile") or m.begins_with("stone"):
				best = "stone"
			elif m == "carpet":
				best = "carpet"
			else:
				best = "wood"
	return best


func _key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _setup_input() -> void:
	_key("move_forward", [KEY_W, KEY_UP])
	_key("move_back", [KEY_S, KEY_DOWN])
	_key("move_left", [KEY_A, KEY_LEFT])
	_key("move_right", [KEY_D, KEY_RIGHT])
	_key("run", [KEY_SHIFT])
	_key("jump", [KEY_SPACE])
	_key("crouch", [KEY_C, KEY_CTRL])
	_key("interact", [KEY_E])
	_key("toggle_fly", [KEY_V])
	_key("time", [KEY_T])
	_key("help", [KEY_H])
	_key("gfx_gi", [KEY_G])
	_key("gfx_fog", [KEY_F])
	_key("screenshot", [KEY_P])
	_key("quality", [KEY_Q])


func _setup_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("clouds", load("res://assets/sky/clouds.png"))
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 3.5
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 1.6
	env.ssil_enabled = true
	env.ssil_intensity = 0.8
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_min_cell_size = 0.12
	env.sdfgi_cascades = 4
	env.sdfgi_energy = 1.1
	env.sdfgi_bounce_feedback = 0.6
	# the house never moves and the sun only moves when you press T, so global light can refresh slowly and cheaply
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_8)
	RenderingServer.environment_set_sdfgi_frames_to_update_light(RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_16_FRAMES)
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 2.0
	env.fog_enabled = true
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_length = 80.0
	env.volumetric_fog_ambient_inject = 0.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.light_angular_distance = 0.6
	sun.shadow_blur = 1.2
	sun.light_volumetric_fog_energy = 1.4
	add_child(sun)


func apply_tod(i: int) -> void:
	tod = i
	var p: Dictionary = TOD[i]
	var s: Vector2 = p.sun
	sun.rotation_degrees = Vector3(s.x, s.y, 0)
	sun.light_color = p.col
	sun.light_energy = p.e
	RenderingServer.global_shader_parameter_set(&"toon_sun_dir", Basis.from_euler(sun.rotation).z)
	if sound:
		sound.set_time_of_day(i)
	sky_mat.set_shader_parameter("top_col", p.top)
	sky_mat.set_shader_parameter("horizon_col", p.hor)
	sky_mat.set_shader_parameter("cloud_col", p.cloud)
	sky_mat.set_shader_parameter("cloud_shadow", p.cshadow)
	sky_mat.set_shader_parameter("stars", p.stars)
	sky_mat.set_shader_parameter("cloud_gain", p.gain)
	(Mats.get_mat("tree_core") as StandardMaterial3D).albedo_color = Color.WHITE * lerpf(1.0, 0.14, p.stars)
	sky_mat.set_shader_parameter("cloud_cover", p.cover)
	sky_mat.set_shader_parameter("ground_col", (p.hor as Color).darkened(0.6))
	env.ambient_light_energy = p.amb
	env.fog_light_color = p.fog
	env.volumetric_fog_density = p.vfog
	env.volumetric_fog_albedo = (p.fog as Color).lightened(0.3)
	var nf: float = p.lamps
	var comp := 1.0 if env.sdfgi_enabled else 1.9
	for entry in house.lights:
		var l: OmniLight3D = entry[0]
		l.light_energy = lerpf(entry[1] * comp, entry[2], nf)
		l.visible = l.light_energy > 0.01
	for l in house.fire_lights:
		fire_base[l] = l.light_energy
	Mats.set_lamp_emission(lerpf(0.15, 2.2, nf))
	if fireflies:
		fireflies.emitting = nf > 0.9
	_toast(p.name)


func apply_quality(i: int) -> void:
	quality = i
	var q: Dictionary = QUALITY[i]
	env.sdfgi_enabled = q.sdfgi
	env.volumetric_fog_enabled = q.vfog
	env.ssil_enabled = q.ssil
	env.ssr_enabled = q.ssr
	env.ssao_enabled = q.ssao
	env.glow_enabled = q.glow
	sun.directional_shadow_max_distance = q.shadow_m
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q.splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var vp := get_viewport()
	var sc: float = q.scale
	if sc < 0.99:
		# the upscaler was the single biggest cost in the frame: use the lightest one that keeps temporal smoothing
		var metal := RenderingServer.get_current_rendering_driver_name() == "metal"
		if i == 0:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.use_taa = true
		else:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if metal else Viewport.SCALING_3D_MODE_FSR2
			vp.use_taa = false
		vp.scaling_3d_scale = sc
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.0
		vp.use_taa = true
	if house:
		apply_tod(tod)
	_toast("Quality: " + q.name)


func _toast(text: String) -> void:
	if hud_toast:
		hud_toast.text = text
		toast_t = 2.5


var _wind_t := 0.0


func _process(dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var gust := 0.5 + 0.5 * sin(t * 0.21) * sin(t * 0.53 + 1.3)
	var ws := 0.5 * (0.75 + 0.5 * gust)
	_wind_t += dt * (0.6 + ws * 0.8)
	RenderingServer.global_shader_parameter_set(&"wind_time", _wind_t)
	RenderingServer.global_shader_parameter_set(&"wind_strength", ws)
	RenderingServer.global_shader_parameter_set(&"player_pos", player.global_position)
	if sound:
		sound.indoor = in_house(player.global_position)
	for l in house.fire_lights:
		var b: float = fire_base.get(l, 1.0)
		l.light_energy = b * (0.82 + 0.12 * sin(t * 9.0 + l.position.x) + 0.08 * sin(t * 23.0 + l.position.z))
	if hud_hint:
		var f = player.focus
		hud_hint.text = ("[E] " + f.hint()) if (f and f.has_method("hint")) else ""
	if toast_t > 0.0:
		toast_t -= dt
		hud_toast.modulate.a = clampf(toast_t, 0.0, 1.0)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("time"):
		apply_tod((tod + 1) % TOD.size())
	elif e.is_action_pressed("help"):
		hud_help.visible = not hud_help.visible
	elif e.is_action_pressed("quality"):
		apply_quality((quality + 1) % QUALITY.size())
	elif e.is_action_pressed("gfx_gi"):
		env.sdfgi_enabled = not env.sdfgi_enabled
		_toast("Global illumination " + ("on" if env.sdfgi_enabled else "off"))
	elif e.is_action_pressed("gfx_fog"):
		env.volumetric_fog_enabled = not env.volumetric_fog_enabled
		_toast("Volumetric light " + ("on" if env.volumetric_fog_enabled else "off"))
	elif e.is_action_pressed("screenshot"):
		var img := get_viewport().get_texture().get_image()
		var path := "user://screenshot_%d.png" % Time.get_unix_time_from_system()
		img.save_png(path)
		_toast("Saved " + ProjectSettings.globalize_path(path))
	elif e.is_action_pressed("toggle_fly"):
		_toast("Fly mode " + ("on" if not player.fly else "off"))


func _hud() -> void:
	hud_root = CanvasLayer.new()
	add_child(hud_root)
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.75)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position -= Vector2(2, 2)
	hud_root.add_child(dot)
	hud_hint = Label.new()
	hud_hint.set_anchors_preset(Control.PRESET_CENTER)
	hud_hint.position += Vector2(-80, 18)
	hud_hint.custom_minimum_size = Vector2(160, 0)
	hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hud_hint.add_theme_constant_override("outline_size", 6)
	hud_root.add_child(hud_hint)
	hud_help = Label.new()
	hud_help.position = Vector2(18, 14)
	hud_help.text = "Elias' House\n\nWASD  move      Shift  run      Space  jump\nMouse  look     E  open doors, use the record player in the living room\nT  time of day   V  fly mode (Space/C up/down)\nQ  graphics quality   G  global illumination   F  volumetric light\nP  screenshot   H  hide this help   Esc  free mouse"
	hud_help.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	hud_help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	hud_help.add_theme_constant_override("outline_size", 5)
	hud_help.add_theme_font_size_override("font_size", 15)
	hud_root.add_child(hud_help)
	hud_toast = Label.new()
	hud_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_toast.position += Vector2(-200, 40)
	hud_toast.custom_minimum_size = Vector2(400, 0)
	hud_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_toast.add_theme_font_size_override("font_size", 26)
	hud_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	hud_toast.add_theme_constant_override("outline_size", 8)
	hud_root.add_child(hud_toast)


func _soft_tex() -> GradientTexture2D:
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


func _make_particles(pos: Vector3, extents: Vector3, amount: int, life: float, size: float, col: Color, additive: bool, vel: Vector3, spread: float, grow: float = 1.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.visibility_aabb = AABB(-extents - Vector3(4, 4, 4), (extents + Vector3(4, 4, 4)) * 2.0 + Vector3(0, 6, 0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.gravity = Vector3.ZERO
	pm.direction = vel.normalized() if vel.length() > 0 else Vector3.UP
	pm.initial_velocity_min = vel.length() * 0.5
	pm.initial_velocity_max = vel.length()
	pm.spread = spread
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 3.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(col.r, col.g, col.b, 0))
	ramp.set_color(1, Color(col.r, col.g, col.b, 0))
	ramp.add_point(0.2, col)
	ramp.add_point(0.75, col)
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	if grow != 1.0:
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.4))
		curve.add_point(Vector2(1, 1.0))
		var ct := CurveTexture.new()
		ct.curve = curve
		pm.scale_curve = ct
		pm.scale_min = grow * 0.6
		pm.scale_max = grow
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_tex()
	m.disable_receive_shadows = true
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _particles() -> void:
	# fairy sparkles drifting in the library
	_make_particles(Vector3(-4.5, 1.9, -5.3), Vector3(2.8, 1.0, 2.2), 70, 7.0, 0.018, Color(0.55, 1.0, 0.45, 0.9), true, Vector3(0, 0.05, 0), 180)
	# dust motes in the living room light
	_make_particles(Vector3(-4.5, 1.6, -0.36), Vector3(2.8, 1.2, 2.2), 70, 9.0, 0.012, Color(1.0, 0.95, 0.8, 0.5), true, Vector3(0, 0.02, 0), 180)
	# garden fairies near the flowers
	_make_particles(Vector3(0.5, 0.8, 8.0), Vector3(14.0, 0.7, 14.0), 60, 8.0, 0.04, Color(1.0, 0.95, 0.6, 0.8), true, Vector3(0, 0.08, 0), 180)
	# fireflies (night only)
	fireflies = _make_particles(Vector3(0.5, 0.9, 5.0), Vector3(20.0, 1.0, 22.0), 220, 6.0, 0.06, Color(0.85, 1.0, 0.45, 1.0), true, Vector3(0, 0.1, 0), 180)
	fireflies.emitting = false
	# chimney smoke curling from the kitchen chimney
	var ys: float = 6.3 + 3.95 * 1.15 + 1.75
	_make_particles(Vector3(7.78, ys, -3.5), Vector3(0.1, 0.05, 0.1), 40, 7.0, 0.7, Color(0.85, 0.85, 0.88, 0.22), false, Vector3(0.25, 0.9, 0.1), 12, 3.0)


func garden_h(pos: Vector3) -> float:
	return pos.y + get_node("Garden") .get_meta("terrain").H(pos.x, pos.z) + 0.02 if get_node("Garden").has_meta("terrain") else pos.y


func _run_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	hud_root.visible = false
	player.frozen = true
	var shots := [
		["01_front", Vector3(0.6, 0, 18.0), Vector3(0.6, 4.5, -3.0), 0],
		["02_front_wide", Vector3(-9.0, 0, 24.0), Vector3(0.0, 4.0, -3.0), 0],
		["03_back", Vector3(9.0, 0, -24.0), Vector3(2.0, 3.0, -6.0), 0],
		["04_living", Vector3(-1.9, GF_Y, 1.5), Vector3(-5.0, 1.2, -2.3), 0],
		["05_library", Vector3(-2.0, GF_Y, -3.3), Vector3(-5.0, 1.1, -7.3), 0],
		["06_dining", Vector3(7.2, GF_Y, -0.7), Vector3(2.5, 1.4, -2.8), 0],
		["07_kitchen", Vector3(3.2, GF_Y, -3.9), Vector3(6.5, 1.2, -6.4), 0],
		["08_hall", Vector3(0.3, GF_Y, -0.5), Vector3(1.4, 2.4, -5.0), 0],
		["09_chise", Vector3(2.5, FF_Y, -0.55), Vector3(7.5, 4.3, -2.8), 0],
		["10_elias", Vector3(-1.7, FF_Y, -3.4), Vector3(-5.5, 4.2, -7.6), 0],
		["11_conservatory", Vector3(0.4, GF_Y, -7.9), Vector3(6.0, 1.6, -10.6), 0],
		["12_bath", Vector3(-1.6, FF_Y, -1.5), Vector3(-3.4, 4.0, 1.5), 0],
		["13_evening", Vector3(-4.0, 0, 14.0), Vector3(0.0, 4.0, -3.0), 1],
		["14_night", Vector3(-4.0, 0, 14.0), Vector3(0.0, 4.0, -3.0), 2],
		["15_night_living", Vector3(-1.9, GF_Y, 1.5), Vector3(-5.0, 1.2, -2.3), 2],
		["16_misty", Vector3(-9.0, 0, 24.0), Vector3(0.0, 4.0, -3.0), 3],
	]
	if "--outside" in OS.get_cmdline_user_args():
		shots = [
			["a_meadow_to_house", Vector3(-24.0, 0, 92.0), Vector3(14.0, 7.0, 0.0), 0],
			["b_gate_lane", Vector3(0.6, 0, 14.0), Vector3(0.6, 3.0, 70.0), 0],
			["c_lane_hill", Vector3(0.0, 0, 42.0), Vector3(4.0, 6.0, 110.0), 0],
			["d_sky", Vector3(4.0, 0, 34.0), Vector3(30.0, 42.0, 130.0), 0],
			["e_arch", Vector3(15.0, 0, 1.9), Vector3(26.0, 2.0, 1.9), 0],
			["f_gazebo", Vector3(25.0, 0, 8.5), Vector3(38.0, 2.6, 1.9), 0],
			["g_pond", Vector3(25.0, 0, -3.0), Vector3(29.0, 0.0, -11.0), 0],
			["h_house_trees", Vector3(4.0, 0, 34.0), Vector3(2.0, 6.0, -8.0), 0],
			["i_back_woods", Vector3(-3.0, 0, -16.0), Vector3(-6.0, 9.0, -70.0), 0],
			["j_left_woods", Vector3(-15.0, 0, 8.0), Vector3(-70.0, 9.0, 8.0), 0],
			["k_evening", Vector3(-24.0, 0, 92.0), Vector3(14.0, 7.0, 0.0), 1],
			["l_night", Vector3(-24.0, 0, 92.0), Vector3(14.0, 7.0, 0.0), 2],
			["m_inside_gazebo", Vector3(36.2, 1.02, 1.9), Vector3(30.0, 2.2, 1.9), 0],
		]
	var last_tod := -1
	if "--quick" in OS.get_cmdline_user_args():
		shots = [shots[0], shots[1], shots[2], shots[3], shots[4], shots[7], shots[8],
			["18_stair_top", Vector3(0.3, GF_Y, -1.0), Vector3(1.4, 3.6, -4.2), 0],
			["19_cons_door", Vector3(1.6, GF_Y, -9.3), Vector3(-1.0, 1.3, -9.3), 0],
			["20_hall_door", Vector3(0.2, GF_Y, -4.6), Vector3(0.2, 1.6, -7.0), 0],
			["21_front_side", Vector3(6.0, 0, 8.0), Vector3(-2.0, 2.5, 0.5), 0]]
	for s in shots:
		if s[3] != last_tod:
			apply_tod(s[3])
			last_tod = s[3]
		var pos: Vector3 = s[1]
		var target: Vector3 = s[2]
		var d := target - (pos + Vector3(0, 1.52, 0))
		var yaw := rad_to_deg(atan2(-d.x, -d.z))
		var pitch := rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
		player.set_pose(Vector3(pos.x, garden_h(pos), pos.z), yaw, pitch)
		# count frames actually drawn: macOS stops drawing while the window is covered
		var drawn_at := Engine.get_frames_drawn()
		var waited := 0
		while Engine.get_frames_drawn() - drawn_at < 70 and waited < 1500:
			await get_tree().process_frame
			waited += 1
		var img := get_viewport().get_texture().get_image()
		img.save_jpg(dir.path_join(s[0] + ".jpg"), 0.85)
		print("shot ", s[0], "  fps ", Engine.get_frames_per_second())
	get_tree().quit()


const GF_Y := 0.16
const FF_Y := 3.41


func _measure(label: String) -> void:
	for i in 40:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - t0) / 60000.0
	var vp := get_viewport().get_viewport_rid()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("%-28s %.1f ms  (%.0f fps)  gpu %.1f  cpu %.1f  prims %dk draws %d" % [label, ms, 1000.0 / ms, gpu, cpu, prims / 1000, draws])


## Saves the night sky held still and at the end of a camera pan, to measure whether stars trail behind the view.
func _run_startest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	hud_root.visible = false
	player.frozen = true
	apply_tod(2)
	var pos := Vector3(0.5, 0.05, 17.0)
	player.set_pose(pos, 200.0, 48.0)
	for i in 90:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("a_still.png"))
	for i in 40:
		player.set_pose(pos, 200.0 + (i + 1) * 0.15, 48.0)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("b_moving.png"))
	for i in 90:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("c_settled.png"))
	get_tree().quit()


## Checks music, the record player menu and which footstep sound plays where.
func _run_soundtest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	hud_root.visible = false
	var a: float = 0.0
	await get_tree().create_timer(1.5).timeout
	print("music: ", sound.title(), " playing=", sound.is_playing(), " pos=", sound._music_a.get_playback_position())
	a = sound._music_a.get_playback_position()
	await get_tree().create_timer(1.0).timeout
	print("music advanced by ", sound._music_a.get_playback_position() - a)
	for i in sound.tracks.size():
		sound.play_track(i)
		await get_tree().create_timer(0.3).timeout
		print("track ", i, " ", sound.title(), " playing=", sound.is_playing(), " len=", sound._music_a.stream.get_length())
	sound.play_track(0)
	var checks := [["library carpet", Vector3(-4.5, GF_Y, -6.5), "carpet"], ["living wood", Vector3(-7.5, GF_Y, -2.0), "wood"], ["living rug", Vector3(-4.7, GF_Y, -0.3), "carpet"],
		["kitchen", Vector3(5.0, GF_Y, -5.0), "stone"], ["conservatory", Vector3(3.0, GF_Y, -9.0), "stone"], ["bathroom", Vector3(-2.5, FF_Y, 1.5), "stone"], ["Chise room", Vector3(3.0, FF_Y, -1.0), "wood"],
		["front path", Vector3(0.5, 0.03, 15.0), "stone"], ["lawn", Vector3(8.0, 0.0, 20.0), "grass"], ["gravel by house", Vector3(9.8, 0.0, -4.0), "gravel"], ["lane", Vector3(0.55, 0.1, 40.0), "gravel"],
		["footpath", Vector3(-52.0, 3.0, 49.0), "dirt"], ["meadow", Vector3(-20.0, 0.5, 60.0), "grass"], ["gazebo", Vector3(38.0, 1.0, 1.9), "stone"], ["brick walk", Vector3(28.0, 0.03, 1.9), "stone"]]
	for c in checks:
		var got := surface_at(c[1])
		print("%-18s %-7s %s" % [c[0], got, "OK" if got == c[2] else "WRONG, expected " + String(c[2])])
	# real walk: footsteps fire on the way
	var steps := [0]
	player.on_step = func(p, m): steps[0] += 1; _on_step(p, m)
	await _walk_test("walk across lawn", Vector3(8.0, 0.05, 20.0), Vector3(1, 0, 0), 5.0)
	print("footsteps heard: ", steps[0])
	player.on_step = _on_step
	# the record player: stand in front of it and use it
	var rp: Node3D = house.record_player
	var front: Vector3 = rp.global_transform * Vector3(0, 0, 1.1)
	front.y = GF_Y
	var look: Vector3 = rp.global_position + Vector3(0, 0.9, 0) - (front + Vector3(0, 1.52, 0))
	player.frozen = false
	player.set_pose(front, rad_to_deg(atan2(-look.x, -look.z)), rad_to_deg(atan2(look.y, Vector2(look.x, look.z).length())))
	for i in 20:
		await get_tree().physics_frame
	print("focus on record player: ", player.focus == rp, " hint: ", player.focus.hint() if player.focus else "none")
	hud_root.visible = true
	for i in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(dir.path_join("a_record_player.jpg"), 0.85)
	if player.focus:
		player.focus.interact()
	await get_tree().create_timer(0.2).timeout
	print("menu open: ", music_menu.is_open(), " frozen: ", player.frozen)
	if music_menu._buttons.size() > 3:
		music_menu._buttons[3].pressed.emit()
	else:
		music_menu._stop.pressed.emit()
	await get_tree().create_timer(0.5).timeout
	print("after click: ", sound.title(), " playing=", sound.is_playing())
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(dir.path_join("b_menu.jpg"), 0.85)
	music_menu.close()
	print("menu open after close: ", music_menu.is_open(), " frozen: ", player.frozen)
	get_tree().quit()


func _frame_ms(frames: int = 90) -> float:
	for i in 45:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t0) / (frames * 1000.0)


## Uncapped frame cost in several places, then what each feature costs by switching it off alone.
func _run_profile() -> void:
	hud_root.visible = false
	player.frozen = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for i in 180:
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--q="):
			apply_quality(int(a.substr(4)))
	var views := [["garden", Vector3(0.6, 0, 18.0), 0.0, 4.0], ["living", Vector3(-2.6, GF_Y, -0.5), -60.0, -5.0], ["library", Vector3(-2.0, GF_Y, -3.3), 30.0, -5.0],
		["meadow", Vector3(-24.0, 1.0, 92.0), 200.0, 5.0], ["side garden", Vector3(25.0, 0, 8.5), -115.0, 5.0]]
	for v in views:
		player.set_pose(Vector3(v[1].x, garden.terrain.H(v[1].x, v[1].z) + 0.05 if v[1].y < 0.1 else v[1].y, v[1].z), v[2], v[3])
		var base: float = await _frame_ms()
		var rd := RenderingServer
		print("== %-12s %.1f ms (%.0f fps)  draws %d  prims %dk  shadow-pass draws %d" % [v[0], base, 1000.0 / base, rd.get_rendering_info(rd.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rd.get_rendering_info(rd.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			rd.viewport_get_render_info(get_viewport().get_viewport_rid(), rd.VIEWPORT_RENDER_INFO_TYPE_SHADOW, rd.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		if "--base" in OS.get_cmdline_user_args():
			continue
		var tests := {
			"sun shadows": func(on): sun.shadow_enabled = on,
			"SDFGI": func(on): env.sdfgi_enabled = on,
			"SSAO": func(on): env.ssao_enabled = on,
			"volumetric fog": func(on): env.volumetric_fog_enabled = on,
			"glow": func(on): env.glow_enabled = on,
			"foliage": func(on): get_node("Foliage").visible = on,
			"meadow grass": func(on): get_node("Meadow").visible = on,
			"terrain": func(on): get_node("Garden/Terrain").visible = on,
			"reflection probes": func(on):
				for n in find_children("*", "ReflectionProbe", true, false):
					n.visible = on,
		}
		for k in tests:
			tests[k].call(false)
			var ms: float = await _frame_ms(60)
			tests[k].call(true)
			print("   without %-18s %6.1f ms  saves %5.1f" % [k, ms, base - ms])
	var stats := {}
	for n in find_children("*", "GeometryInstance3D", true, false):
		var key := str(n.get_parent().name)
		if n.get_parent().name == "Foliage":
			key = "Foliage/" + str(n.name).get_slice("_", 0) + "_" + str(n.name).get_slice("_", 1)
		stats[key] = stats.get(key, 0) + 1
	print("nodes per group: ", stats)
	get_tree().quit()


func _run_perf() -> void:
	hud_root.visible = false
	player.frozen = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	player.set_pose(Vector3(0.6, 0, 18.0), 0.0, 4.0)
	print("viewport size ", get_viewport().get_visible_rect().size, " window ", DisplayServer.window_get_size(), " scale ", DisplayServer.screen_get_scale())
	var stats := []
	for n in find_children("*", "GeometryInstance3D", true, false):
		var tris := 0
		if n is MeshInstance3D and n.mesh:
			for si in n.mesh.get_surface_count():
				var arr: Array = n.mesh.surface_get_arrays(si)
				var idx = arr[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		elif n is MultiMeshInstance3D:
			var mm: MultiMesh = n.multimesh
			var arr2: Array = mm.mesh.surface_get_arrays(0)
			var idx2 = arr2[Mesh.ARRAY_INDEX]
			var per: int = (idx2.size() if idx2 != null else (arr2[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			tris = per * mm.instance_count
		stats.append([tris, str(n.get_parent().name) + "/" + str(n.name), n.cast_shadow])
	stats.sort_custom(func(a, b): return a[0] > b[0])
	for i in 22:
		print("  %7dk  %s  shadow=%d" % [stats[i][0] / 1000, stats[i][1], stats[i][2]])
	apply_quality(1)
	player.set_pose(Vector3(0.6, 0, 18.0), 0.0, 4.0)
	await _measure("balanced garden")
	get_viewport().use_occlusion_culling = false
	await _measure("no occlusion culling")
	get_viewport().use_occlusion_culling = true
	for c in get_node("Foliage").get_children():
		if str(c.name).begins_with("wh_"):
			c.visible = false
	await _measure("no wh grass")
	for c in get_node("Foliage").get_children():
		c.visible = true
	for n in find_children("*", "ReflectionProbe", true, false):
		n.visible = false
	await _measure("no probes")
	player.set_pose(Vector3(-2.6, GF_Y, -0.5), -60.0, -5.0)
	await _measure("living")
	get_node("Foliage").visible = false
	get_node("Garden").visible = false
	await _measure("living no garden")
	get_tree().quit()


func _walk_test(label: String, start: Vector3, dir: Vector3, dist: float) -> void:
	player.frozen = false
	var yaw := rad_to_deg(atan2(-dir.x, -dir.z))
	player.set_pose(start, yaw, 0.0)
	for i in 10:
		await get_tree().physics_frame
	Input.action_press("move_forward")
	var t := 0.0
	while t < 4.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if (player.global_position - start).dot(dir) > dist:
			break
	Input.action_release("move_forward")
	var moved: float = (player.global_position - start).dot(dir)
	for ci in player.get_slide_collision_count():
		var kc: KinematicCollision3D = player.get_slide_collision(ci)
		var col_obj = kc.get_collider()
		print("    hit ", col_obj.get_parent().name if col_obj else "?", "/", col_obj.name if col_obj else "?", " at ", kc.get_position(), " n ", kc.get_normal(), " shape ", kc.get_collider_shape_index())
	print("%-34s %s  moved %.2f/%.2f  end %s" % [label, "OK " if moved > dist else "STUCK", moved, dist, player.global_position])


func _run_doortest() -> void:
	hud_root.visible = false
	for d in house.doors:
		if not d.has_meta("o"):
			continue
		var o: Dictionary = d.get_meta("o")
		if not d.is_open:
			d.interact()
		for i in 60:
			await get_tree().physics_frame
		print("  door open=", d.is_open, " rot=", d.rotation_degrees, " phys=", PhysicsServer3D.body_get_state(d.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM).basis.get_euler() * 57.3, " pos ", d.global_position)
		var n := Vector3(0, 0, 1) if o.axis == 0 else Vector3(1, 0, 0)
		var c := Vector3(o.a, o.y0 + 0.02, o.c) if o.axis == 0 else Vector3(o.c, o.y0 + 0.02, o.a)
		if o.out != 0:
			c.y = 0.05 if o.y0 < 1.0 else c.y
			await _walk_test("door %s in" % [str(c)], c + n * float(o.out) * 1.3, -n * float(o.out), 2.2)
		else:
			await _walk_test("door %s +" % [str(c)], c - n * 1.0, n, 1.8)
			await _walk_test("door %s -" % [str(c)], c + n * 1.0, -n, 1.8)
	await _walk_test("into Chise's room past the bed", Vector3(1.2, 3.42, -1.0), Vector3(1, 0, 0), 3.0)
	await _walk_test("across the library", Vector3(-2.3, GF_Y, -3.4), Vector3(0, 0, -1), 3.0)
	await _walk_test("garden gate", Vector3(0.5, 0.05, 30.0), Vector3(0, 0, -1), 6.0)
	await _walk_test("stairs up", Vector3(1.42, 0.2, -1.2), Vector3(0, 0, -1), 4.5)
	await _walk_test("through the rose arches", Vector3(16.0, 0.05, 1.9), Vector3(1, 0, 0), 8.0)
	await _walk_test("up the gazebo steps", Vector3(30.0, 0.05, 1.9), Vector3(1, 0, 0), 7.5)
	await _walk_test("out of the side garden", Vector3(45.3, 0.05, 22.0), Vector3(0, 0, 1), 8.0)
	await _walk_test("up the lane", Vector3(0.55, 0.1, 34.0), Vector3(0, 0, 1), 8.0)
	await _walk_test("across the meadow", Vector3(-20.0, 0.1, 50.0), Vector3(1, 0, 0.0), 8.0)
	get_tree().quit()
