class_name GoldenHalo3D
extends Node3D
## Section 06: Sophisticated 5-Layer Multilayered Golden Halo System.
## Every important golden light source instantiates this component to provide
## five independent illumination layers with smooth physically inspired radial falloff:
##   Layer 1 — Luminous Core (#FFFBE8 warm pearl-white center with preserved internal detail)
##   Layer 2 — Inner Golden Glow (#FFF2BF / #FFE399 bright champagne-gold surround)
##   Layer 3 — Soft Golden Bloom (#FFD166 broad diffused feathered golden halo)
##   Layer 4 — Atmospheric Scattering (#FFB84D / #E99A35 translucent mist fade)
##   Layer 5 — Environmental Light Response (dynamic OmniLight3D + global shader bounce)

const HALO_SHADER_PATH := "res://assets/shaders/golden_halo.gdshader"

@export var base_radius: float = 2.4
@export var base_intensity: float = 1.0
@export var enable_env_light: bool = true
@export var env_light_energy: float = 1.45
@export var env_light_range: float = 11.5
@export var env_light_attenuation: float = 1.65
@export var env_light_offset: Vector3 = Vector3(0.0, 0.0, 0.65)
@export var pulse_speed: float = 1.15
@export var accent_tint: Color = Color(1.0, 0.82, 0.40)
@export var accent_mix: float = 0.0

static var _shared_halo_shader: Shader = null
static var _shared_unit_quad: QuadMesh = null

var _layer_meshes: Array[MeshInstance3D] = []
var _layer_mats: Array[ShaderMaterial] = []
var _env_light: OmniLight3D

var _intensity_mult: float = 1.0
var _radius_mult: float = 1.0
var _quality_tier: int = 2
var _phase: float = 0.0
var _built: bool = false

# Independent radius multipliers (in world units relative to base_radius) & base energies
# Tuned for ~2.4x–3x broader heavenly presence than legacy single-glow sprites.
const LAYER_SPECS := [
	# Layer 1: Soft Champagne Core — reduced central intensity so internal details never blow out
	{"name": "Layer1_LuminousCore", "radius_scale": 0.34, "energy": 0.12, "priority": 6, "pulse_amt": 0.04, "speed_mul": 1.35, "falloff": 1.12, "z_off": 0.06, "vis_end": 86.0},
	# Layer 2: Inner Champagne-Gold Glow — warm surround without white clipping
	{"name": "Layer2_InnerGoldenGlow", "radius_scale": 1.02, "energy": 0.13, "priority": 5, "pulse_amt": 0.06, "speed_mul": 1.05, "falloff": 1.02, "z_off": 0.04, "vis_end": 82.0},
	# Layer 3: Wide Soft Golden Bloom (#FFD166) — broad feathered golden halo
	{"name": "Layer3_SoftGoldenBloom", "radius_scale": 2.30, "energy": 0.12, "priority": 4, "pulse_amt": 0.08, "speed_mul": 0.82, "falloff": 0.96, "z_off": 0.02, "vis_end": 74.0},
	# Layer 4: Atmospheric Scattering (#FFB84D / #E99A35) — expansive mist fade
	{"name": "Layer4_AtmosphericScatter", "radius_scale": 3.65, "energy": 0.085, "priority": 3, "pulse_amt": 0.10, "speed_mul": 0.62, "falloff": 0.92, "z_off": -0.02, "vis_end": 62.0},
]


func _ready() -> void:
	add_to_group("golden_halos")
	if not _built:
		_build_layers()
	set_quality(GameState.quality_level)


func setup(config: Dictionary = {}) -> void:
	base_radius = float(config.get("base_radius", base_radius))
	base_intensity = float(config.get("base_intensity", base_intensity))
	enable_env_light = bool(config.get("enable_env_light", enable_env_light))
	env_light_energy = float(config.get("env_light_energy", env_light_energy))
	env_light_range = float(config.get("env_light_range", env_light_range))
	env_light_attenuation = float(config.get("env_light_attenuation", env_light_attenuation))
	if config.has("env_light_offset"):
		env_light_offset = config["env_light_offset"]
	pulse_speed = float(config.get("pulse_speed", pulse_speed))
	if config.has("accent_tint"):
		accent_tint = config["accent_tint"]
	accent_mix = float(config.get("accent_mix", accent_mix))

	if not _built:
		_build_layers()
	else:
		_refresh_layers()
	set_quality(GameState.quality_level)


func _build_layers() -> void:
	_built = true
	_phase = fposmod(position.x * 0.73 + position.y * 0.41 + float(get_instance_id() % 97) * 0.19, TAU)

	if _shared_halo_shader == null and ResourceLoader.exists(HALO_SHADER_PATH):
		_shared_halo_shader = load(HALO_SHADER_PATH)
	if _shared_unit_quad == null:
		_shared_unit_quad = QuadMesh.new()
		_shared_unit_quad.size = Vector2(2.0, 2.0)

	_layer_meshes.clear()
	_layer_mats.clear()

	var specs: Array = EnvironmentConfig.GOLDEN_HALO_LAYER_SPECS
	for i in range(specs.size()):
		var spec: Dictionary = specs[i]

		var mat := ShaderMaterial.new()
		if _shared_halo_shader != null:
			mat.shader = _shared_halo_shader
		mat.render_priority = int(spec["priority"])
		mat.set_shader_parameter("layer_index", i)
		mat.set_shader_parameter("intensity", float(spec["energy"]) * base_intensity * _intensity_mult)
		mat.set_shader_parameter("falloff_power", float(spec["falloff"]))
		mat.set_shader_parameter("phase_offset", _phase + float(i) * 0.85)
		mat.set_shader_parameter("pulse_speed", pulse_speed * float(spec["speed_mul"]))
		mat.set_shader_parameter("pulse_amount", float(spec["pulse_amt"]))
		mat.set_shader_parameter("accent_tint", accent_tint)
		mat.set_shader_parameter("accent_mix", accent_mix if i >= 2 else accent_mix * 0.35)

		var mi := MeshInstance3D.new()
		mi.name = str(spec["name"])
		mi.mesh = _shared_unit_quad
		mi.material_override = mat
		var r := base_radius * float(spec["radius_scale"]) * _radius_mult
		mi.scale = Vector3(r, r, r)
		mi.position = Vector3(0.0, 0.0, float(spec["z_off"]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = maxf(4.0, r * 1.25)
		mi.visibility_range_end = float(spec["vis_end"])
		mi.visibility_range_end_margin = 6.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)

		_layer_meshes.append(mi)
		_layer_mats.append(mat)

	# LAYER 5 — ENVIRONMENTAL LIGHT RESPONSE
	var base_gold := EnvironmentConfig.CH2_SPIRITUAL_GOLD if GameState.active_chapter == 2 else EnvironmentConfig.CH1_WARM_CHAMPAGNE
	if enable_env_light:
		_env_light = OmniLight3D.new()
		_env_light.name = "Layer5_EnvironmentalLight"
		_env_light.light_color = base_gold
		_env_light.light_energy = env_light_energy * _intensity_mult
		_env_light.omni_range = env_light_range * _radius_mult
		_env_light.omni_attenuation = env_light_attenuation
		_env_light.light_cull_mask = 1
		_env_light.distance_fade_enabled = true
		_env_light.distance_fade_begin = 34.0
		_env_light.distance_fade_length = 10.0
		_env_light.position = env_light_offset
		add_child(_env_light)


func _refresh_layers() -> void:
	var specs: Array = EnvironmentConfig.GOLDEN_HALO_LAYER_SPECS
	for i in range(mini(_layer_meshes.size(), specs.size())):
		var spec: Dictionary = specs[i]
		var mi := _layer_meshes[i]
		var mat := _layer_mats[i]
		var r := base_radius * float(spec["radius_scale"]) * _radius_mult
		if is_instance_valid(mi):
			mi.scale = Vector3(r, r, r)
			mi.extra_cull_margin = maxf(6.0, r * 1.5)
		if mat != null:
			var q_mul := _get_quality_intensity_mult(i)
			mat.set_shader_parameter("intensity", float(spec["energy"]) * base_intensity * _intensity_mult * q_mul)
			mat.set_shader_parameter("accent_tint", accent_tint)
			var eff_mix := accent_mix if (i >= 2 or accent_mix > 0.5) else accent_mix * 0.35
			mat.set_shader_parameter("accent_mix", eff_mix)

	if _env_light != null and is_instance_valid(_env_light):
		var light_q := 1.0 if _quality_tier >= 1 else 0.78
		var base_gold := EnvironmentConfig.CH2_SPIRITUAL_GOLD if GameState.active_chapter == 2 else EnvironmentConfig.CH1_WARM_CHAMPAGNE
		_env_light.light_energy = env_light_energy * _intensity_mult * light_q
		_env_light.omni_range = env_light_range * _radius_mult
		_env_light.omni_attenuation = env_light_attenuation
		_env_light.light_color = base_gold.lerp(accent_tint, accent_mix * 0.85 if accent_mix > 0.5 else accent_mix * 0.45)


func _get_quality_intensity_mult(layer_idx: int) -> float:
	if _quality_tier == 2:
		return 1.0
	if _quality_tier == 1:
		return 0.94 if layer_idx < 3 else 0.82
	# Balanced (tier 0): keep Layers 1–3 lush & warm, slightly trim Layer 4 overdraw
	return 0.90 if layer_idx < 2 else (0.76 if layer_idx == 2 else 0.50)


func set_intensity(value: float) -> void:
	_intensity_mult = maxf(value, 0.0)
	_refresh_layers()


func set_radius_scale(value: float) -> void:
	_radius_mult = clampf(value, 0.1, 4.0)
	_refresh_layers()


func set_accent(tint: Color, mix_amount: float) -> void:
	accent_tint = tint
	accent_mix = clampf(mix_amount, 0.0, 1.0)
	_refresh_layers()


func set_quality(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	if _layer_meshes.size() >= 4 and is_instance_valid(_layer_meshes[3]):
		# Keep Layer 4 visible on all tiers, just softer on Balanced so the 5-layer look persists
		_layer_meshes[3].visible = true
	_refresh_layers()


func get_effective_env_radius() -> float:
	return maxf(env_light_range * _radius_mult, base_radius * 4.0 * _radius_mult)


func get_effective_env_energy() -> float:
	if not visible or not is_visible_in_tree():
		return 0.0
	return clampf(base_intensity * _intensity_mult, 0.0, 2.0)
