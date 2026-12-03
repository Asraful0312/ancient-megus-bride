extends RefCounted
## Central material registry. Every batched surface refers to a material by name.

const STONE := "res://shaders/stone.gdshader"
const ROOF := "res://shaders/roof.gdshader"
const WOOD := "res://shaders/wood.gdshader"
const BRICK := "res://shaders/brick.gdshader"
const PLASTER := "res://shaders/plaster.gdshader"
const TILE := "res://shaders/tile.gdshader"
const FABRIC := "res://shaders/fabric.gdshader"
const RUG := "res://shaders/rug.gdshader"
const GROUND := "res://shaders/ground.gdshader"
const FLAME := "res://shaders/flame.gdshader"

const NO_SHADOW := ["glass", "glass_dark", "lampshade", "bulb", "flame", "potion", "glow_plant", "rug_blue", "rug_red", "rug_green", "rug_cream", "ground_soil",
	"book", "ceramic", "brass", "copper", "metal", "mirror", "tile_hearth", "glass_dome", "water"]

static var _cache: Dictionary = {}
static var _shaders: Dictionary = {}
static var lamp_emission: float = 0.2


static func casts_shadow(m: String) -> bool:
	return not (m in NO_SHADOW)


static func _shader(path: String) -> Shader:
	if not _shaders.has(path):
		_shaders[path] = load(path)
	return _shaders[path]


static func _sm(path: String, params: Dictionary = {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader(path)
	for k in params:
		mat.set_shader_parameter(k, params[k])
	return mat


static func _std(rough: float, metal: float = 0.0, spec: float = 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	return m


static func get_mat(m: String) -> Material:
	if _cache.has(m):
		return _cache[m]
	var mat: Material = _make(m)
	_cache[m] = mat
	return mat


static func set_lamp_emission(e: float) -> void:
	lamp_emission = e
	for n in ["lampshade", "bulb"]:
		var mat := get_mat(n) as StandardMaterial3D
		mat.emission_energy_multiplier = e * (2.5 if n == "bulb" else 1.0)


static func _make(m: String) -> Material:
	match m:
		"stone":
			return _sm(STONE, {"mode": 0})
		"stone_dressed":
			return _sm(STONE, {"mode": 1, "col_a": Color(0.87, 0.80, 0.65), "col_b": Color(0.76, 0.69, 0.55)})
		"stone_chimney":
			return _sm(STONE, {"mode": 0, "course": 0.16, "col_a": Color(0.80, 0.73, 0.60), "col_b": Color(0.62, 0.57, 0.50)})
		"stone_garden":
			return _sm(STONE, {"mode": 2, "col_a": Color(0.84, 0.78, 0.63), "col_b": Color(0.68, 0.63, 0.52), "mortar": Color(0.50, 0.46, 0.38), "bump": 1.1})
		"stone_red":
			return _sm(STONE, {"mode": 2, "course": 0.24, "col_a": Color(0.56, 0.26, 0.17), "col_b": Color(0.44, 0.20, 0.14), "mortar": Color(0.30, 0.20, 0.16), "bump": 1.2})
		"flagstone":
			return _sm(STONE, {"mode": 3, "col_a": Color(0.84, 0.79, 0.68), "col_b": Color(0.72, 0.68, 0.60), "mortar": Color(0.55, 0.55, 0.45)})
		"stone_floor":
			return _sm(STONE, {"mode": 4, "col_a": Color(0.70, 0.66, 0.58), "col_b": Color(0.58, 0.55, 0.50), "mortar": Color(0.45, 0.43, 0.40)})
		"roof":
			return _sm(ROOF)
		"wood":
			return _sm(WOOD, {"mode": 0})
		"wood_gloss":
			return _sm(WOOD, {"mode": 0, "gloss": 0.85})
		"wood_floor":
			return _sm(WOOD, {"mode": 1})
		"wood_floor_wide":
			return _sm(WOOD, {"mode": 1, "plank_w": 0.24})
		"paint":
			return _sm(WOOD, {"mode": 2})
		"bark":
			return _sm(WOOD, {"mode": 3})
		"birch":
			return _sm(WOOD, {"mode": 4})
		"brick":
			return _sm(BRICK)
		"brick_soot":
			return _sm(BRICK, {"soot": 0.8})
		"plaster":
			return _sm(PLASTER, {"mode": 0})
		"plaster_blocks":
			return _sm(PLASTER, {"mode": 1})
		"tile_bath":
			return _sm(TILE, {"mode": 0})
		"tile_kitchen":
			return _sm(TILE, {"mode": 1})
		"tile_checker":
			return _sm(TILE, {"mode": 2})
		"tile_terracotta":
			return _sm(TILE, {"mode": 3})
		"tile_hearth":
			return _sm(TILE, {"mode": 4})
		"fabric":
			return _sm(FABRIC, {"mode": 0})
		"leather":
			return _sm(FABRIC, {"mode": 1})
		"carpet":
			return _sm(FABRIC, {"mode": 2})
		"sheer":
			var sm := _sm(FABRIC, {"mode": 3})
			return sm
		"rug_blue":
			return _sm(RUG, {"field": Color(0.82, 0.82, 0.80), "border": Color(0.20, 0.24, 0.52), "stripe": Color(0.93, 0.93, 0.92), "size": Vector2(3.0, 2.2)})
		"rug_red":
			return _sm(RUG, {"field": Color(0.55, 0.16, 0.12), "border": Color(0.22, 0.12, 0.10), "stripe": Color(0.85, 0.70, 0.40), "size": Vector2(2.4, 1.6), "pattern": 1})
		"rug_green":
			return _sm(RUG, {"field": Color(0.30, 0.42, 0.30), "border": Color(0.55, 0.45, 0.30), "stripe": Color(0.85, 0.80, 0.62), "size": Vector2(2.0, 1.4), "pattern": 1})
		"rug_cream":
			return _sm(RUG, {"field": Color(0.86, 0.80, 0.68), "border": Color(0.55, 0.28, 0.22), "stripe": Color(0.35, 0.45, 0.35), "size": Vector2(1.8, 1.2)})
		"ground_lawn":
			return _sm(GROUND, {"mode": 0})
		"ground_dirt":
			return _sm(GROUND, {"mode": 1})
		"ground_soil":
			return _sm(GROUND, {"mode": 2})
		"ground_meadow":
			return _sm(GROUND, {"mode": 3})
		"water":
			return _sm("res://shaders/water.gdshader")
		"brick_dark":
			return _sm(BRICK, {"b1": Color(0.34, 0.22, 0.19), "b2": Color(0.24, 0.16, 0.15), "mortar": Color(0.36, 0.32, 0.29)})
		"tree_core":
			var tc := StandardMaterial3D.new()
			tc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tc.vertex_color_use_as_albedo = true
			return tc
		"glass_dome":
			var gdm := StandardMaterial3D.new()
			gdm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gdm.albedo_color = Color(0.62, 0.76, 0.86, 0.42)
			gdm.roughness = 0.06
			gdm.metallic_specular = 0.9
			gdm.cull_mode = BaseMaterial3D.CULL_DISABLED
			return gdm
		"flame":
			return _sm(FLAME)
		"book":
			return _std(0.7)
		"ceramic":
			return _std(0.18, 0.0, 0.6)
		"metal":
			return _std(0.42, 0.85)
		"brass":
			var b := _std(0.3, 1.0)
			return b
		"brass_horn":
			var bh := _std(0.34, 1.0)
			bh.cull_mode = BaseMaterial3D.CULL_DISABLED
			return bh
		"copper":
			return _std(0.32, 1.0)
		"matte":
			return _std(0.9)
		"mirror":
			var mm := StandardMaterial3D.new()
			mm.albedo_color = Color(0.9, 0.92, 0.95)
			mm.metallic = 1.0
			mm.roughness = 0.03
			return mm
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.72, 0.80, 0.85, 0.16)
			g.roughness = 0.04
			g.metallic_specular = 0.9
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			return g
		"glass_dark":
			var gd := StandardMaterial3D.new()
			gd.albedo_color = Color(0.12, 0.16, 0.2)
			gd.roughness = 0.05
			gd.metallic = 0.3
			return gd
		"potion":
			var p := StandardMaterial3D.new()
			p.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			p.vertex_color_use_as_albedo = true
			p.albedo_color = Color(1, 1, 1, 0.7)
			p.emission_enabled = true
			p.emission = Color(0.2, 0.25, 0.2)
			p.roughness = 0.05
			return p
		"glow_plant":
			var gp := StandardMaterial3D.new()
			gp.vertex_color_use_as_albedo = true
			gp.emission_enabled = true
			gp.emission = Color(0.35, 0.8, 1.0)
			gp.emission_energy_multiplier = 1.4
			return gp
		"lampshade":
			var ls := StandardMaterial3D.new()
			ls.vertex_color_use_as_albedo = true
			ls.emission_enabled = true
			ls.emission = Color(1.0, 0.78, 0.45)
			ls.emission_energy_multiplier = lamp_emission
			ls.roughness = 0.8
			ls.cull_mode = BaseMaterial3D.CULL_DISABLED
			return ls
		"bulb":
			var bl := StandardMaterial3D.new()
			bl.albedo_color = Color(1.0, 0.95, 0.8)
			bl.emission_enabled = true
			bl.emission = Color(1.0, 0.85, 0.6)
			bl.emission_energy_multiplier = lamp_emission * 2.5
			return bl
	push_warning("Unknown material " + m)
	return _std(0.8)
