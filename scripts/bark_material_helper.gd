extends RefCounted
class_name BarkMaterialHelper
## Shared PBR Bark Material factory for Echoes of Silence.
## Caches the seamless high-resolution bark texture set (Albedo, Normal, Roughness,
## Ambient Occlusion, Height, and Detail Normal) and constructs ShaderMaterials
## using wet_moss_root.gdshader with hero-tree vertex displacement or distant normal-map LOD.

const SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const ALBEDO_PATH := "res://assets/textures/bark_albedo.png"
const FALLBACK_ALBEDO_PATH := "res://assets/textures/mossy_bark.png"
const NORMAL_PATH := "res://assets/textures/bark_normal.data.png"
const ROUGHNESS_PATH := "res://assets/textures/bark_roughness.data.png"
const AO_PATH := "res://assets/textures/bark_ao.data.png"
const HEIGHT_PATH := "res://assets/textures/bark_height.data.png"
const DETAIL_NORMAL_PATH := "res://assets/textures/bark_detail_normal.data.png"

static var _shader: Shader = null
static var _albedo: Texture2D = null
static var _normal: Texture2D = null
static var _roughness: Texture2D = null
static var _ao: Texture2D = null
static var _height: Texture2D = null
static var _detail_normal: Texture2D = null
static var _material_cache: Dictionary = {}


static func _ensure_loaded() -> void:
	if _shader == null and ResourceLoader.exists(SHADER_PATH):
		_shader = load(SHADER_PATH)
	if _albedo == null:
		if ResourceLoader.exists(ALBEDO_PATH):
			_albedo = load(ALBEDO_PATH)
		elif ResourceLoader.exists(FALLBACK_ALBEDO_PATH):
			_albedo = load(FALLBACK_ALBEDO_PATH)
	if _normal == null and ResourceLoader.exists(NORMAL_PATH):
		_normal = load(NORMAL_PATH)
	if _roughness == null and ResourceLoader.exists(ROUGHNESS_PATH):
		_roughness = load(ROUGHNESS_PATH)
	if _ao == null and ResourceLoader.exists(AO_PATH):
		_ao = load(AO_PATH)
	if _height == null and ResourceLoader.exists(HEIGHT_PATH):
		_height = load(HEIGHT_PATH)
	if _detail_normal == null and ResourceLoader.exists(DETAIL_NORMAL_PATH):
		_detail_normal = load(DETAIL_NORMAL_PATH)


static func _q_float(v: float, step: float = 0.05) -> int:
	return int(round(v / step))


static func _q_color(c: Color, step: float = 0.04) -> String:
	return "%d_%d_%d" % [_q_float(c.r, step), _q_float(c.g, step), _q_float(c.b, step)]


static func create_bark_material(opts: Dictionary = {}) -> ShaderMaterial:
	_ensure_loaded()
	if _shader == null:
		return null

	var om: Dictionary = EnvironmentConfig.ORGANIC_MATERIALS
	var is_hero: bool = bool(opts.get("is_hero_tree", false))
	var albedo_tint: Color = opts.get("albedo_tint", Color(0.84, 0.78, 0.70))
	var moss_albedo: Color = opts.get("moss_albedo", EnvironmentConfig.CH1_DARK_EMERALD.lerp(EnvironmentConfig.CH1_NATURAL_MOSS, 0.24))
	var moss_highlight: Color = opts.get("moss_highlight", EnvironmentConfig.CH1_NATURAL_MOSS.lerp(EnvironmentConfig.CH1_WARM_CHAMPAGNE, 0.14))
	var triplanar_scale: float = clampf(float(opts.get("triplanar_scale", om["triplanar_scale_default"])), float(om["triplanar_scale_min"]), float(om["triplanar_scale_max"]))
	var detail_scale: float = clampf(float(opts.get("detail_scale", om["detail_scale_default"])), float(om["detail_scale_min"]), float(om["detail_scale_max"]))
	var normal_strength: float = clampf(float(opts.get("normal_strength", om["normal_strength_hero"] if is_hero else om["normal_strength_std"])), 0.0, float(om["normal_strength_max"]))
	var detail_normal_strength: float = clampf(float(opts.get("detail_normal_strength", om["detail_normal_strength_hero"] if is_hero else om["detail_normal_strength_std"])), 0.0, float(om["detail_normal_strength_max"]))
	var displacement_strength: float = float(opts.get("displacement_strength", om["displacement_strength_hero"] if is_hero else 0.0))
	var ao_strength: float = clampf(float(opts.get("ao_strength", om["ao_strength_default"])), 0.0, float(om["ao_strength_max"]))
	var moss_amount: float = float(opts.get("moss_amount", om["moss_amount_default"]))
	var wetness: float = float(opts.get("wetness", om["wetness_default"]))
	var base_roughness: float = float(opts.get("base_roughness", om["base_roughness_bark"]))
	var caustic_strength: float = float(opts.get("caustic_strength", om["caustic_strength_default"]))
	var cyan_bounce_strength: float = float(opts.get("cyan_bounce_strength", om["cyan_bounce_strength_default"]))
	var gold_rim_strength: float = float(opts.get("gold_rim_strength", om["gold_rim_strength_default"]))
	var underside_cavity_ao: float = clampf(float(opts.get("underside_cavity_ao", om["underside_cavity_ao_default"])), 0.0, float(om["underside_cavity_ao_max"]))
	var humidity_moss_boost: float = float(opts.get("humidity_moss_boost", om["humidity_moss_boost_default"]))
	var branch_wind_strength: float = float(opts.get("branch_wind_strength", 0.0))
	var dapple_shadow_strength: float = clampf(float(opts.get("dapple_shadow_strength", om["dapple_shadow_strength_default"])), 0.0, float(om["dapple_shadow_strength_max"]))
	var silver_bark_mix: float = float(opts.get("silver_bark_mix", 0.0))
	var soil_albedo: Color = opts.get("soil_albedo", Color(0.26, 0.18, 0.12))
	var soil_amount: float = clampf(float(opts.get("soil_amount", 0.0)), 0.0, 1.0)

	# Share ShaderMaterials across platforms/landmarks/trees with matching quantized parameters
	if not bool(opts.get("unique_instance", false)):
		var key := "%d|%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [
			1 if is_hero else 0,
			_q_color(albedo_tint, 0.05),
			_q_color(moss_albedo, 0.06),
			_q_float(triplanar_scale, 0.06),
			_q_float(displacement_strength, 0.03),
			_q_float(moss_amount, 0.10),
			_q_float(wetness, 0.12),
			_q_float(base_roughness, 0.10),
			_q_float(gold_rim_strength, 0.12),
			_q_float(underside_cavity_ao, 0.12),
			_q_float(branch_wind_strength, 0.10),
			_q_float(silver_bark_mix, 0.10),
			_q_float(soil_amount, 0.12),
		]
		if _material_cache.has(key):
			var cached: ShaderMaterial = _material_cache[key]
			if cached != null:
				return cached
		var sm_shared := _build_bark_shader_material(
			albedo_tint, moss_albedo, moss_highlight, triplanar_scale, detail_scale,
			normal_strength, detail_normal_strength, displacement_strength, ao_strength,
			moss_amount, wetness, base_roughness, caustic_strength, cyan_bounce_strength,
			gold_rim_strength, underside_cavity_ao, humidity_moss_boost, branch_wind_strength,
			dapple_shadow_strength, silver_bark_mix, soil_albedo, soil_amount
		)
		_material_cache[key] = sm_shared
		return sm_shared

	return _build_bark_shader_material(
		albedo_tint, moss_albedo, moss_highlight, triplanar_scale, detail_scale,
		normal_strength, detail_normal_strength, displacement_strength, ao_strength,
		moss_amount, wetness, base_roughness, caustic_strength, cyan_bounce_strength,
		gold_rim_strength, underside_cavity_ao, humidity_moss_boost, branch_wind_strength,
		dapple_shadow_strength, silver_bark_mix, soil_albedo, soil_amount
	)


static func _build_bark_shader_material(
	albedo_tint: Color,
	moss_albedo: Color,
	moss_highlight: Color,
	triplanar_scale: float,
	detail_scale: float,
	normal_strength: float,
	detail_normal_strength: float,
	displacement_strength: float,
	ao_strength: float,
	moss_amount: float,
	wetness: float,
	base_roughness: float,
	caustic_strength: float,
	cyan_bounce_strength: float,
	gold_rim_strength: float,
	underside_cavity_ao: float,
	humidity_moss_boost: float,
	branch_wind_strength: float,
	dapple_shadow_strength: float,
	silver_bark_mix: float = 0.0,
	soil_albedo: Color = Color(0.26, 0.18, 0.12),
	soil_amount: float = 0.0
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	if _albedo != null:
		sm.set_shader_parameter("bark_texture", _albedo)
	if _normal != null:
		sm.set_shader_parameter("normal_texture", _normal)
	if _roughness != null:
		sm.set_shader_parameter("roughness_texture", _roughness)
	if _ao != null:
		sm.set_shader_parameter("ao_texture", _ao)
	if _height != null:
		sm.set_shader_parameter("height_texture", _height)
	if _detail_normal != null:
		sm.set_shader_parameter("detail_normal_texture", _detail_normal)

	sm.set_shader_parameter("albedo_tint", albedo_tint)
	sm.set_shader_parameter("moss_albedo", moss_albedo)
	sm.set_shader_parameter("moss_highlight", moss_highlight)
	sm.set_shader_parameter("triplanar_scale", triplanar_scale)
	sm.set_shader_parameter("detail_scale", detail_scale)
	sm.set_shader_parameter("normal_strength", normal_strength)
	sm.set_shader_parameter("detail_normal_strength", detail_normal_strength)
	sm.set_shader_parameter("displacement_strength", displacement_strength)
	sm.set_shader_parameter("ao_strength", ao_strength)
	sm.set_shader_parameter("moss_amount", moss_amount)
	sm.set_shader_parameter("wetness", wetness)
	sm.set_shader_parameter("base_roughness", base_roughness)
	sm.set_shader_parameter("caustic_strength", caustic_strength)
	sm.set_shader_parameter("cyan_bounce_strength", cyan_bounce_strength)
	sm.set_shader_parameter("gold_rim_strength", gold_rim_strength)
	sm.set_shader_parameter("underside_cavity_ao", underside_cavity_ao)
	sm.set_shader_parameter("humidity_moss_boost", humidity_moss_boost)
	sm.set_shader_parameter("branch_wind_strength", branch_wind_strength)
	sm.set_shader_parameter("dapple_shadow_strength", dapple_shadow_strength)
	sm.set_shader_parameter("silver_bark_mix", silver_bark_mix)
	sm.set_shader_parameter("soil_albedo", soil_albedo)
	sm.set_shader_parameter("soil_amount", soil_amount)
	return sm


static func create_root_material(opts: Dictionary = {}) -> ShaderMaterial:
	var merged: Dictionary = opts.duplicate()
	if not merged.has("triplanar_scale"):
		merged["triplanar_scale"] = 0.32
	if not merged.has("moss_amount"):
		merged["moss_amount"] = 0.58
	if not merged.has("wetness"):
		merged["wetness"] = 0.10
	if not merged.has("base_roughness"):
		merged["base_roughness"] = 0.94
	if not merged.has("ao_strength"):
		merged["ao_strength"] = 0.86
	if not merged.has("underside_cavity_ao"):
		merged["underside_cavity_ao"] = 0.58
	if not merged.has("humidity_moss_boost"):
		merged["humidity_moss_boost"] = 0.45
	if not merged.has("caustic_strength"):
		merged["caustic_strength"] = 0.08
	return create_bark_material(merged)

