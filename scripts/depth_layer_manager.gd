extends Node3D
## Manages 12 independently controlled environmental depth layers with distinct Z-depths,
## continuous parallax movement ratios, gradual atmospheric perspective falloff (layers 01-06),
## sharp focal gameplay plane (layers 09-10), and softly blurred foreground framing/bokeh (layers 11-12).

const LAYER_COUNT := 12

@export_group("Parallax Ratios")
@export var ratio_01_sky: float = 0.02
@export var ratio_02_mountains: float = 0.08
@export var ratio_03_distant_forest: float = 0.16
@export var ratio_04_distant_waterfalls: float = 0.24
@export var ratio_05_volumetric_mist: float = 0.34
@export var ratio_06_background_trees: float = 0.48
@export var ratio_07_midground_vegetation: float = 0.66
@export var ratio_08_secondary_structures: float = 0.84
@export var ratio_09_interactive_terrain: float = 1.00
@export var ratio_10_characters_objects: float = 1.00
@export var ratio_11_foreground_foliage: float = 1.18
@export var ratio_12_extreme_foreground: float = 1.38

@export_group("Atmospheric Perspective")
@export var atmospheric_fog_color: Color = Color(0.06, 0.27, 0.33, 1.0)
@export var world_max_height: float = 76.0
@export var nocturnal_moonlit_mode: bool = false

var _sky_shader: Shader = preload("res://assets/shaders/sky_gradient.gdshader")
var _ch2_sky_shader: Shader = preload("res://assets/shaders/ch2_moonlit_sky.gdshader")
var _depth_shader: Shader = preload("res://assets/shaders/depth_layer.gdshader")
var _mist_shader: Shader = preload("res://assets/shaders/forest_mist.gdshader")
var _waterfall_shader: Shader = preload("res://assets/shaders/waterfall.gdshader")

var _tex_mountains: Texture2D = preload("res://assets/textures/layer_02_mountains.png")
var _tex_distant_forest: Texture2D = preload("res://assets/textures/layer_03_distant_forest.png")
var _tex_bg_trees: Texture2D = preload("res://assets/textures/bg_trees_mid.png")
var _tex_mid_veg: Texture2D = preload("res://assets/textures/layer_07_mid_vegetation.png")
var _tex_fg_roots: Texture2D = preload("res://assets/textures/layer_11_fg_roots.png")
var _tex_fg_frame: Texture2D = preload("res://assets/textures/fg_foliage.png")
var _tex_fg_frond: Texture2D = preload("res://assets/textures/layer_12_fg_frond.png")

var _arch_scene: PackedScene = preload("res://scenes/stone_arch.tscn")
var _ruin_scene: PackedScene = preload("res://scenes/ancient_ruin.tscn")

# 14 independent layer containers / references (12 core + 2 nocturnal atmospheric/foreground layers)
var _layer_01_sky: Node3D
var _layer_02_mountains: Node3D
var _layer_03_distant_forest: Node3D
var _layer_04_waterfalls: Node3D
var _layer_05b_lavender_mist: Node3D
var _layer_05_mist: Node3D
var _layer_06_bg_trees: Node3D
var _layer_07_mid_veg: Node3D
var _layer_08_structures: Node3D
var _layer_09_terrain: Node3D
var _layer_10_characters: Node3D
var _layer_11_fg_foliage: Node3D
var _layer_11b_fg_veil: Node3D
var _layer_12_extreme_fg: Node3D

# Shader materials updated continuously for UV parallax & altitude atmosphere
var _mat_01_sky: ShaderMaterial
var _mat_02_mountains: ShaderMaterial
var _mat_03_distant_forest: ShaderMaterial
var _mat_05b_lavender_mist: ShaderMaterial
var _mat_05_mist_far: ShaderMaterial
var _mat_05_mist_mid: ShaderMaterial
var _mat_06_bg_trees: ShaderMaterial
var _mat_06_mid_haze: ShaderMaterial
var _mat_07_mid_veg: ShaderMaterial
var _mat_11_fg_roots: ShaderMaterial
var _mat_11b_fg_veil: ShaderMaterial
var _mat_12_fg_vignette: ShaderMaterial

# Passing foreground plant nodes in Layer 12
var _passing_fronds: Array[Dictionary] = []
var _elapsed: float = 0.0
var _quality_tier: int = 2

# Metadata registry for runtime inspection / verification
var layer_manifest: Array[Dictionary] = []


func _ready() -> void:
	_layer_09_terrain = get_node_or_null("../WorldGeometry")
	if _layer_09_terrain == null:
		_layer_09_terrain = get_node_or_null("../Chapter02World")
	_layer_10_characters = get_node_or_null("../Interactables")
	if _layer_10_characters == null:
		_layer_10_characters = get_node_or_null("../Lumi")
	_build_depth_layers()
	_register_manifest()


func set_quality(tier_or_high: Variant) -> void:
	if tier_or_high is bool:
		_quality_tier = 2 if tier_or_high else 0
	else:
		_quality_tier = clampi(int(tier_or_high), 0, 2)
	var blur_scale := 1.0 if _quality_tier == 2 else (0.82 if _quality_tier == 1 else 0.58)
	if _mat_12_fg_vignette != null:
		_mat_12_fg_vignette.set_shader_parameter("blur_radius", 0.0132 * blur_scale)
	if _mat_11b_fg_veil != null:
		_mat_11b_fg_veil.set_shader_parameter("blur_radius", 0.0096 * blur_scale)
	if _mat_11_fg_roots != null:
		_mat_11_fg_roots.set_shader_parameter("blur_radius", 0.0064 * blur_scale)
	if _mat_02_mountains != null:
		_mat_02_mountains.set_shader_parameter("blur_radius", 0.0072 * blur_scale)
	if _mat_03_distant_forest != null:
		_mat_03_distant_forest.set_shader_parameter("blur_radius", 0.0052 * blur_scale)
	if _mat_06_bg_trees != null:
		_mat_06_bg_trees.set_shader_parameter("blur_radius", 0.0036 * blur_scale)
	if _mat_07_mid_veg != null:
		_mat_07_mid_veg.set_shader_parameter("blur_radius", 0.0014 * blur_scale)
	for entry in _passing_fronds:
		var fmat: ShaderMaterial = entry["mat"]
		var base_blur: float = float(entry.get("base_blur", 0.0135))
		fmat.set_shader_parameter("blur_radius", base_blur * blur_scale)


func get_layer_count() -> int:
	return layer_manifest.size()


func get_layer_manifest() -> Array[Dictionary]:
	return layer_manifest


var _shadow_weight: float = 0.0
var _valley_weight: float = 0.0
var _cave_weight: float = 0.0
var _memory_tree_weight: float = 0.0


func set_shadow_forest_weight(w: float) -> void:
	_shadow_weight = clampf(w, 0.0, 1.0)
	_apply_region_palette()


func set_hanging_valley_weight(w: float) -> void:
	_valley_weight = clampf(w, 0.0, 1.0)
	_apply_region_palette()


func set_crystal_cave_weight(w: float) -> void:
	_cave_weight = clampf(w, 0.0, 1.0)
	_apply_region_palette()


func set_memory_tree_weight(w: float) -> void:
	_memory_tree_weight = clampf(w, 0.0, 1.0)
	_apply_region_palette()


func _apply_region_palette() -> void:
	var ts := _shadow_weight
	var tv := _valley_weight
	var tc := _cave_weight
	var tm := _memory_tree_weight
	var shadow_fog := Color(0.063, 0.094, 0.169, 1.0) # #10182B
	var valley_fog := Color(0.036, 0.175, 0.135, 1.0) # Deep forest green fog
	var cave_fog := Color(0.095, 0.085, 0.22, 1.0)    # Pale violet & turquoise cave mist
	var tree_fog := Color(0.14, 0.24, 0.20, 1.0)      # Warm golden-emerald Memory Tree mist
	var cur_fog := atmospheric_fog_color.lerp(shadow_fog, ts).lerp(valley_fog, tv).lerp(cave_fog, tc).lerp(tree_fog, tm)

	# Warm golden atmospheric mist color adapts gracefully per region
	var cur_warm_mist := Color(0.95, 0.80, 0.45) \
		.lerp(Color(0.16, 0.28, 0.42), ts) \
		.lerp(Color(0.66, 0.84, 0.48), tv) \
		.lerp(Color(0.68, 0.56, 0.92), tc) \
		.lerp(Color(1.00, 0.86, 0.48), tm)
	var warm_mist_scale := clampf(1.0 - ts * 0.65 - tc * 0.25 + tm * 0.15, 0.28, 1.15)
	var cur_sun_tint := Color(1.00, 0.86, 0.48) \
		.lerp(Color(0.32, 0.56, 0.72), ts) \
		.lerp(Color(0.86, 0.96, 0.52), tv) \
		.lerp(Color(0.76, 0.68, 1.00), tc) \
		.lerp(Color(1.00, 0.90, 0.54), tm)

	if _mat_01_sky != null:
		var zenith := Color(0.014, 0.082, 0.125).lerp(Color(0.035, 0.031, 0.071), ts).lerp(Color(0.014, 0.088, 0.068), tv).lerp(Color(0.042, 0.028, 0.098), tc).lerp(Color(0.055, 0.085, 0.095), tm)
		var mid_sky := Color(0.062, 0.28, 0.34).lerp(Color(0.063, 0.094, 0.169), ts).lerp(Color(0.042, 0.24, 0.22), tv).lerp(Color(0.14, 0.11, 0.28), tc).lerp(Color(0.18, 0.28, 0.22), tm)
		var horizon := Color(0.22, 0.64, 0.60).lerp(Color(0.090, 0.075, 0.157), ts).lerp(Color(0.12, 0.68, 0.72), tv).lerp(Color(0.24, 0.64, 0.78), tc).lerp(Color(0.56, 0.62, 0.36), tm)
		var sun_glow := Color(1.00, 0.84, 0.44).lerp(Color(0.16, 0.38, 0.44), ts).lerp(Color(0.82, 0.96, 0.46), tv).lerp(Color(0.72, 0.64, 1.0), tc).lerp(Color(1.0, 0.88, 0.46), tm)
		_mat_01_sky.set_shader_parameter("zenith_color", zenith)
		_mat_01_sky.set_shader_parameter("mid_sky_color", mid_sky)
		_mat_01_sky.set_shader_parameter("horizon_color", horizon)
		_mat_01_sky.set_shader_parameter("sun_glow_color", sun_glow)

	if _mat_05_mist_far != null:
		var m_far := Color(0.09, 0.44, 0.52, 1.0).lerp(Color(0.063, 0.094, 0.169, 1.0), ts).lerp(Color(0.06, 0.36, 0.28, 1.0), tv).lerp(Color(0.26, 0.20, 0.46, 1.0), tc).lerp(Color(0.32, 0.44, 0.30, 1.0), tm)
		_mat_05_mist_far.set_shader_parameter("mist_color", m_far)
		_mat_05_mist_far.set_shader_parameter("warm_gold_color", cur_warm_mist)
		_mat_05_mist_far.set_shader_parameter("gold_mix", 0.24 * warm_mist_scale)
		_mat_05_mist_far.set_shader_parameter("density", lerpf(lerpf(lerpf(lerpf(0.28, 0.38, ts), 0.38, tv), 0.34, tc), 0.28, tm))
	if _mat_05_mist_mid != null:
		var m_mid := Color(0.14, 0.56, 0.62, 1.0).lerp(Color(0.090, 0.075, 0.157, 1.0), ts).lerp(Color(0.16, 0.66, 0.62, 1.0), tv).lerp(Color(0.28, 0.78, 0.88, 1.0), tc).lerp(Color(0.62, 0.66, 0.36, 1.0), tm)
		_mat_05_mist_mid.set_shader_parameter("mist_color", m_mid)
		_mat_05_mist_mid.set_shader_parameter("warm_gold_color", cur_warm_mist)
		_mat_05_mist_mid.set_shader_parameter("gold_mix", 0.34 * warm_mist_scale)
		_mat_05_mist_mid.set_shader_parameter("density", lerpf(lerpf(lerpf(lerpf(0.19, 0.24, ts), 0.25, tv), 0.24, tc), 0.22, tm))
	if _mat_06_mid_haze != null:
		var m_sep := Color(0.11, 0.46, 0.54, 1.0).lerp(Color(0.07, 0.10, 0.18, 1.0), ts).lerp(Color(0.10, 0.44, 0.38, 1.0), tv).lerp(Color(0.22, 0.26, 0.52, 1.0), tc).lerp(Color(0.46, 0.52, 0.34, 1.0), tm)
		_mat_06_mid_haze.set_shader_parameter("mist_color", m_sep)
		_mat_06_mid_haze.set_shader_parameter("warm_gold_color", cur_warm_mist)
		_mat_06_mid_haze.set_shader_parameter("gold_mix", 0.26 * warm_mist_scale)

	if _mat_02_mountains != null:
		_mat_02_mountains.set_shader_parameter("fog_color", cur_fog)
		_mat_02_mountains.set_shader_parameter("warm_mist_color", cur_warm_mist)
		_mat_02_mountains.set_shader_parameter("warm_mist_strength", 0.28 * warm_mist_scale)
		_mat_02_mountains.set_shader_parameter("tint_color", Color(0.36, 0.76, 0.84, 0.92).lerp(Color(0.26, 0.36, 0.52, 0.94), ts).lerp(Color(0.32, 0.72, 0.64, 0.92), tv).lerp(Color(0.46, 0.38, 0.72, 0.94), tc).lerp(Color(0.68, 0.74, 0.56, 0.92), tm))
	if _mat_03_distant_forest != null:
		_mat_03_distant_forest.set_shader_parameter("fog_color", cur_fog)
		_mat_03_distant_forest.set_shader_parameter("warm_mist_color", cur_warm_mist)
		_mat_03_distant_forest.set_shader_parameter("warm_mist_strength", 0.22 * warm_mist_scale)
		_mat_03_distant_forest.set_shader_parameter("tint_color", Color(0.28, 0.72, 0.78, 0.92).lerp(Color(0.20, 0.36, 0.46, 0.94), ts).lerp(Color(0.28, 0.68, 0.56, 0.92), tv).lerp(Color(0.36, 0.34, 0.64, 0.94), tc).lerp(Color(0.56, 0.72, 0.48, 0.92), tm))
	if _mat_06_bg_trees != null:
		_mat_06_bg_trees.set_shader_parameter("fog_color", cur_fog)
		_mat_06_bg_trees.set_shader_parameter("warm_mist_color", cur_warm_mist)
		_mat_06_bg_trees.set_shader_parameter("warm_mist_strength", 0.14 * warm_mist_scale)
		_mat_06_bg_trees.set_shader_parameter("tint_color", Color(0.26, 0.66, 0.70, 0.92).lerp(Color(0.16, 0.34, 0.40, 0.94), ts).lerp(Color(0.32, 0.70, 0.50, 0.92), tv).lerp(Color(0.32, 0.42, 0.68, 0.92), tc).lerp(Color(0.58, 0.74, 0.44, 0.92), tm))
	if _mat_07_mid_veg != null:
		_mat_07_mid_veg.set_shader_parameter("fog_color", cur_fog)
		_mat_07_mid_veg.set_shader_parameter("sunlight_color", cur_sun_tint)
		_mat_07_mid_veg.set_shader_parameter("sunlight_strength", 0.42 * clampf(1.0 - ts * 0.68, 0.25, 1.0))
		_mat_07_mid_veg.set_shader_parameter("tint_color", Color(0.64, 0.88, 0.80, 0.96).lerp(Color(0.24, 0.44, 0.44, 0.96), ts).lerp(Color(0.48, 0.84, 0.56, 0.96), tv).lerp(Color(0.42, 0.54, 0.78, 0.95), tc).lerp(Color(0.76, 0.84, 0.52, 0.96), tm))
	if _mat_11_fg_roots != null:
		_mat_11_fg_roots.set_shader_parameter("fog_color", cur_fog)
		_mat_11_fg_roots.set_shader_parameter("tint_color", Color(0.032, 0.105, 0.102, 0.92).lerp(Color(0.022, 0.042, 0.075, 0.94), ts).lerp(Color(0.024, 0.092, 0.072, 0.94), tv).lerp(Color(0.055, 0.050, 0.135, 0.92), tc).lerp(Color(0.068, 0.102, 0.068, 0.92), tm))
	if _mat_12_fg_vignette != null:
		_mat_12_fg_vignette.set_shader_parameter("fog_color", cur_fog)
		_mat_12_fg_vignette.set_shader_parameter("tint_color", Color(0.016, 0.062, 0.068, 0.68).lerp(Color(0.014, 0.018, 0.045, 0.74), ts).lerp(Color(0.015, 0.058, 0.050, 0.70), tv).lerp(Color(0.038, 0.032, 0.105, 0.70), tc).lerp(Color(0.048, 0.068, 0.042, 0.66), tm))


func _build_depth_layers() -> void:
	var noct := nocturnal_moonlit_mode
	var pal: Dictionary = EnvironmentConfig.get_sky_and_depth_palette(noct)
	atmospheric_fog_color = pal["atmospheric_fog"]

	# === BAND 5: EXTREME BACKGROUND (z = -46..-38) ===
	# 01. Distant sky gradient (Ch01 emerald-teal-turquoise-sunlight OR Ch02 deep midnight-moonlit-lavender)
	_layer_01_sky = _ensure_layer_node("Layer01_SkyGradient", -46.0)
	_mat_01_sky = ShaderMaterial.new()
	_mat_01_sky.shader = _ch2_sky_shader if noct else _sky_shader
	_mat_01_sky.render_priority = -20
	if noct:
		_mat_01_sky.set_shader_parameter("zenith_color", pal["zenith"])
		_mat_01_sky.set_shader_parameter("mid_sky_color", pal["mid_sky"])
		_mat_01_sky.set_shader_parameter("ocean_sky_color", pal["ocean_sky"])
		_mat_01_sky.set_shader_parameter("horizon_color", pal["horizon"])
		_mat_01_sky.set_shader_parameter("moon_color", pal["moon_color"])
		_mat_01_sky.set_shader_parameter("lavender_glow", pal["lavender_glow"])
		_mat_01_sky.set_shader_parameter("cyan_glow", pal["cyan_glow"])
	else:
		_mat_01_sky.set_shader_parameter("zenith_color", pal["zenith"])
		_mat_01_sky.set_shader_parameter("mid_sky_color", pal["mid_sky"])
		_mat_01_sky.set_shader_parameter("horizon_color", pal["horizon"])
		_mat_01_sky.set_shader_parameter("sun_glow_color", pal["sun_glow"])
	_add_quad(_layer_01_sky, "SkyGradientQuad", Vector2(56.0, 34.0), Vector3(0.0, 0.0, 0.0), _mat_01_sky)

	# 02. Distant mountain & ridge silhouettes (z = -38.0, ratio = 0.08)
	_layer_02_mountains = _ensure_layer_node("Layer02_DistantMountains", -38.0)
	_mat_02_mountains = _make_depth_mat(
		_tex_mountains,
		pal["mountains_tint"],
		0.60,
		0.74 if noct else 0.66,
		0.46,
		0.0072,
		1.35,
		0.0,
		0.6,
		-16
	)
	_mat_02_mountains.set_shader_parameter("warm_mist_color", pal["warm_mist_far"])
	_mat_02_mountains.set_shader_parameter("warm_mist_strength", 0.30 if noct else 0.28)
	_mat_02_mountains.set_shader_parameter("warm_mist_height", 0.56)
	_add_quad(_layer_02_mountains, "MountainQuad", Vector2(54.0, 26.0), Vector3(0.0, 2.2, 0.0), _mat_02_mountains)

	# === BAND 4: BACKGROUND (z = -30..-13.5) ===
	# 03. Distant forest silhouettes fading into mist (z = -30.0, ratio = 0.16)
	_layer_03_distant_forest = _ensure_layer_node("Layer03_DistantForest", -30.0)
	_mat_03_distant_forest = _make_depth_mat(
		_tex_distant_forest,
		pal["distant_forest_tint"],
		0.46,
		0.70 if noct else 0.48,
		0.58,
		0.0052,
		1.45,
		0.0014,
		0.34,
		-14
	)
	_mat_03_distant_forest.set_shader_parameter("sway_phase", 1.13)
	_mat_03_distant_forest.set_shader_parameter("noise_scale", 1.35)
	_mat_03_distant_forest.set_shader_parameter("warm_mist_color", pal["warm_mist_far"])
	_mat_03_distant_forest.set_shader_parameter("warm_mist_strength", 0.26 if noct else 0.22)
	_mat_03_distant_forest.set_shader_parameter("warm_mist_height", 0.56)
	_add_quad(_layer_03_distant_forest, "DistantForestQuad", Vector2(54.0, 28.0), Vector3(0.0, -2.4, 0.0), _mat_03_distant_forest)

	# 04. Distant waterfalls (z = -24.0, ratio = 0.24)
	_layer_04_waterfalls = _ensure_layer_node("Layer04_DistantWaterfalls", -24.0)
	_populate_distant_waterfalls()

	# 04B / 05B. Deep valley atmospheric mist layer (z = -21.2, ratio = 0.29)
	_layer_05b_lavender_mist = _ensure_layer_node("Layer05B_DeepLavenderMist", -21.2)
	_mat_05b_lavender_mist = ShaderMaterial.new()
	_mat_05b_lavender_mist.shader = _mist_shader
	_mat_05b_lavender_mist.render_priority = -11
	_mat_05b_lavender_mist.set_shader_parameter("mist_color", pal["mist_deep_color"])
	_mat_05b_lavender_mist.set_shader_parameter("warm_gold_color", pal["warm_mist_far"])
	_mat_05b_lavender_mist.set_shader_parameter("gold_mix", 0.46 if noct else 0.20)
	_mat_05b_lavender_mist.set_shader_parameter("drift_speed", 0.09 if noct else 0.08)
	_mat_05b_lavender_mist.set_shader_parameter("density", 0.28 if noct else 0.16)
	_add_quad(_layer_05b_lavender_mist, "DeepLavenderMistQuad", Vector2(54.0, 22.0), Vector3(0.0, -2.4, 0.0), _mat_05b_lavender_mist)

	# 05. Volumetric atmospheric mist (z = -18.5, ratio = 0.34)
	_layer_05_mist = _ensure_layer_node("Layer05_VolumetricMist", -18.5)
	_mat_05_mist_far = ShaderMaterial.new()
	_mat_05_mist_far.shader = _mist_shader
	_mat_05_mist_far.render_priority = -10
	_mat_05_mist_far.set_shader_parameter("mist_color", pal["mist_far_color"])
	_mat_05_mist_far.set_shader_parameter("warm_gold_color", pal["warm_mist_far"])
	_mat_05_mist_far.set_shader_parameter("gold_mix", 0.38 if noct else 0.24)
	_mat_05_mist_far.set_shader_parameter("drift_speed", 0.12 if noct else 0.11)
	_mat_05_mist_far.set_shader_parameter("density", 0.36 if noct else 0.28)
	_add_quad(_layer_05_mist, "VolumetricMistLow", Vector2(54.0, 19.5 if noct else 18.5), Vector3(0.0, -3.6, 0.0), _mat_05_mist_far)

	_mat_05_mist_mid = ShaderMaterial.new()
	_mat_05_mist_mid.shader = _mist_shader
	_mat_05_mist_mid.render_priority = -9
	_mat_05_mist_mid.set_shader_parameter("mist_color", pal["mist_mid_color"])
	_mat_05_mist_mid.set_shader_parameter("warm_gold_color", pal["warm_mist_mid"])
	_mat_05_mist_mid.set_shader_parameter("gold_mix", 0.42 if noct else 0.34)
	_mat_05_mist_mid.set_shader_parameter("drift_speed", 0.17 if noct else 0.16)
	_mat_05_mist_mid.set_shader_parameter("density", 0.24 if noct else 0.19)
	_add_quad(_layer_05_mist, "VolumetricMistHigh", Vector2(54.0, 18.5), Vector3(0.0, 2.4, 0.8), _mat_05_mist_mid)

	# 06. Background trees — simplified painted trees with low contrast & softened details (z = -13.5, ratio = 0.48)
	_layer_06_bg_trees = _ensure_layer_node("Layer06_BackgroundTrees", -13.5)
	_mat_06_bg_trees = _make_depth_mat(
		_tex_bg_trees,
		pal["bg_trees_tint"],
		0.34 if noct else 0.32,
		0.78 if noct else 0.34,
		0.72,
		0.0036,
		1.55,
		0.0024,
		0.59,
		-8
	)
	_mat_06_bg_trees.set_shader_parameter("sway_phase", 3.47)
	_mat_06_bg_trees.set_shader_parameter("noise_scale", 1.95)
	_mat_06_bg_trees.set_shader_parameter("warm_mist_color", Color(0.76, 0.78, 0.96) if noct else Color(0.94, 0.78, 0.44))
	_mat_06_bg_trees.set_shader_parameter("warm_mist_strength", 0.20 if noct else 0.14)
	_mat_06_bg_trees.set_shader_parameter("warm_mist_height", 0.54)
	_add_quad(_layer_06_bg_trees, "BackgroundTreesQuad", Vector2(52.0, 27.5), Vector3(0.0, -2.2, 0.0), _mat_06_bg_trees)

	# Delicate atmospheric separation veil between Background and Midground (z = -10.8)
	_mat_06_mid_haze = ShaderMaterial.new()
	_mat_06_mid_haze.shader = _mist_shader
	_mat_06_mid_haze.render_priority = -7
	_mat_06_mid_haze.set_shader_parameter("mist_color", Color(0.16, 0.20, 0.38, 1.0) if noct else Color(0.11, 0.46, 0.54, 1.0))
	_mat_06_mid_haze.set_shader_parameter("warm_gold_color", Color(0.78, 0.84, 0.96, 1.0) if noct else Color(0.95, 0.80, 0.45, 1.0))
	_mat_06_mid_haze.set_shader_parameter("gold_mix", 0.34 if noct else 0.26)
	_mat_06_mid_haze.set_shader_parameter("drift_speed", 0.14 if noct else 0.13)
	_mat_06_mid_haze.set_shader_parameter("density", 0.14 if noct else 0.10)
	_add_quad(_layer_06_bg_trees, "MidgroundSeparationHaze", Vector2(52.0, 23.0), Vector3(0.0, 0.0, 2.7), _mat_06_mid_haze)

	# === BAND 3: MIDGROUND (z = -8.5..-4.2) ===
	# 07. Midground curved organic vegetation with moderate detail (z = -8.5, ratio = 0.66)
	_layer_07_mid_veg = _ensure_layer_node("Layer07_MidgroundVegetation", -8.5)
	_mat_07_mid_veg = _make_depth_mat(
		_tex_mid_veg,
		Color(0.56, 0.62, 0.78, 0.94) if noct else Color(0.64, 0.88, 0.80, 0.96),
		0.19 if noct else 0.16,
		0.84 if noct else 0.14,
		0.90,
		0.0014,
		1.75,
		0.0042,
		0.91,
		-6
	)
	_mat_07_mid_veg.set_shader_parameter("sway_phase", 5.81)
	_mat_07_mid_veg.set_shader_parameter("noise_scale", 2.85)
	_mat_07_mid_veg.set_shader_parameter("sunlight_color", Color(0.86, 0.91, 0.98) if noct else Color(1.00, 0.86, 0.48))
	_mat_07_mid_veg.set_shader_parameter("sunlight_strength", 0.46 if noct else 0.42)
	_mat_07_mid_veg.set_shader_parameter("sunlight_scale", 3.4)
	_add_quad(_layer_07_mid_veg, "MidgroundVegetationQuad", Vector2(50.0, 27.5), Vector3(0.0, -3.4, 0.0), _mat_07_mid_veg)

	# 08. Secondary environmental structures (z = -4.2, ratio = 0.84)
	_layer_08_structures = _ensure_layer_node("Layer08_SecondaryStructures", -4.2)
	_populate_secondary_structures()

	# === BAND 1: FOREGROUND (z = +4.6..+7.8) ===
	# 11. Limited dark softly defocused foreground foliage & hanging roots (strictly outer edges)
	_layer_11_fg_foliage = _ensure_layer_node("Layer11_ForegroundFoliage", 4.6)
	_mat_11_fg_roots = _make_depth_mat(
		_tex_fg_roots,
		Color(0.052, 0.046, 0.112, 0.68) if noct else Color(0.028, 0.098, 0.096, 0.68),
		0.02,
		0.72 if noct else 0.14,
		1.12,
		0.0064,
		1.45,
		0.0072,
		1.18,
		8
	)
	_mat_11_fg_roots.set_shader_parameter("sway_phase", 8.29)
	_mat_11_fg_roots.set_shader_parameter("noise_scale", 3.40)
	_mat_11_fg_roots.set_shader_parameter("center_clear_radius", 0.78)
	_mat_11_fg_roots.set_shader_parameter("center_clear_softness", 0.24)
	_mat_11_fg_roots.set_shader_parameter("center_clear_strength", 0.98)
	_mat_11_fg_roots.set_shader_parameter("rim_tint", Color(0.56, 0.62, 0.86) if noct else Color(0.14, 0.42, 0.38))
	_mat_11_fg_roots.set_shader_parameter("rim_strength", 0.13 if noct else 0.10)
	_add_quad(_layer_11_fg_foliage, "ForegroundRootsQuad", Vector2(44.0, 21.0), Vector3(0.0, 0.6, 0.0), _mat_11_fg_roots)

	# 11B. Near-foreground softly defocused vegetation veil (kept strictly to lower/outer perimeter)
	_layer_11b_fg_veil = _ensure_layer_node("Layer11B_NearForegroundFoliageVeil", 6.1)
	_mat_11b_fg_veil = _make_depth_mat(
		_tex_mid_veg,
		Color(0.040, 0.036, 0.095, 0.30) if noct else Color(0.020, 0.072, 0.070, 0.26),
		0.01,
		0.78 if noct else 0.16,
		1.14,
		0.0096,
		1.28,
		0.0095,
		1.28,
		9
	)
	_mat_11b_fg_veil.set_shader_parameter("sway_phase", 9.65)
	_mat_11b_fg_veil.set_shader_parameter("noise_scale", 2.95)
	_mat_11b_fg_veil.set_shader_parameter("center_clear_radius", 0.82)
	_mat_11b_fg_veil.set_shader_parameter("center_clear_softness", 0.22)
	_mat_11b_fg_veil.set_shader_parameter("center_clear_strength", 0.99)
	_mat_11b_fg_veil.set_shader_parameter("rim_tint", Color(0.64, 0.62, 0.92) if noct else Color(0.16, 0.44, 0.38))
	_mat_11b_fg_veil.set_shader_parameter("rim_strength", 0.14 if noct else 0.09)
	_add_quad(_layer_11b_fg_veil, "NearForegroundVeilQuad", Vector2(40.0, 19.6), Vector3(0.0, -4.4, 0.0), _mat_11b_fg_veil)

	# 12. Extreme foreground blurred framing vegetation (outer corners only, zero central obstruction)
	_layer_12_extreme_fg = _ensure_layer_node("Layer12_ExtremeForegroundBokeh", 7.8)
	_mat_12_fg_vignette = _make_depth_mat(
		_tex_fg_frame,
		Color(0.032, 0.028, 0.075, 0.42) if noct else Color(0.014, 0.056, 0.062, 0.40),
		0.01,
		0.75 if noct else 0.14,
		1.15,
		0.0132,
		1.0,
		0.0058,
		0.80,
		11
	)
	_mat_12_fg_vignette.set_shader_parameter("sway_phase", 11.43)
	_mat_12_fg_vignette.set_shader_parameter("noise_scale", 2.65)
	_mat_12_fg_vignette.set_shader_parameter("center_clear_radius", 0.84)
	_mat_12_fg_vignette.set_shader_parameter("center_clear_softness", 0.22)
	_mat_12_fg_vignette.set_shader_parameter("center_clear_strength", 0.99)
	_mat_12_fg_vignette.set_shader_parameter("rim_tint", Color(0.52, 0.56, 0.82) if noct else Color(0.12, 0.36, 0.34))
	_mat_12_fg_vignette.set_shader_parameter("rim_strength", 0.11 if noct else 0.08)
	_add_quad(_layer_12_extreme_fg, "ExtremeFgVignette", Vector2(33.0, 18.6), Vector3(0.0, 0.0, -0.4), _mat_12_fg_vignette)
	_populate_extreme_foreground_fronds()


func _ensure_layer_node(node_name: String, z_depth: float) -> Node3D:
	var existing: Node = get_node_or_null(node_name)
	if existing is Node3D:
		var n3 := existing as Node3D
		n3.position.z = z_depth
		return n3
	var n := Node3D.new()
	n.name = node_name
	n.position = Vector3(0.0, 0.0, z_depth)
	add_child(n)
	return n


func _make_depth_mat(
	tex: Texture2D,
	tint: Color,
	fog_mix: float,
	desat: float,
	contrast_val: float,
	blur_rad: float,
	uv_scale_x: float,
	sway_str: float,
	sway_spd: float,
	priority: int
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _depth_shader
	mat.render_priority = priority
	mat.set_shader_parameter("albedo_texture", tex)
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("fog_color", atmospheric_fog_color)
	mat.set_shader_parameter("fog_mix", fog_mix)
	mat.set_shader_parameter("desaturation", desat)
	mat.set_shader_parameter("contrast", contrast_val)
	mat.set_shader_parameter("blur_radius", blur_rad)
	mat.set_shader_parameter("uv_scale_x", uv_scale_x)
	mat.set_shader_parameter("uv_offset_x", 0.0)
	mat.set_shader_parameter("sway_strength", sway_str)
	mat.set_shader_parameter("sway_speed", sway_spd)
	mat.set_shader_parameter("alpha_scale", 1.0)
	mat.set_shader_parameter("edge_softness", 0.0)
	return mat


func _add_quad(parent_node: Node3D, quad_name: String, quad_size: Vector2, local_pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = quad_name
	var qm := QuadMesh.new()
	qm.size = quad_size
	qm.material = mat
	mi.mesh = qm
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(mi)
	return mi


func _populate_distant_waterfalls() -> void:
	# Distant luminous turquoise cascades calibrated to parallax ratio_04 (0.24)
	# Placed so they frame key vistas across all 8 expanded regions (x = 0..1450)
	var vistas := [
		{"cam_x": 38.0, "cam_y": 5.0, "w": 3.8, "h": 26.0, "speed": 0.95},
		{"cam_x": 140.0, "cam_y": 9.0, "w": 4.4, "h": 28.0, "speed": 1.02},
		{"cam_x": 202.0, "cam_y": 11.0, "w": 7.2, "h": 36.0, "speed": 1.24},
		{"cam_x": 238.0, "cam_y": 14.0, "w": 8.4, "h": 38.0, "speed": 1.28},
		{"cam_x": 280.0, "cam_y": 19.0, "w": 6.8, "h": 36.0, "speed": 1.18},
		{"cam_x": 322.0, "cam_y": 20.0, "w": 7.6, "h": 36.0, "speed": 1.20},
		{"cam_x": 455.0, "cam_y": 8.0, "w": 3.4, "h": 26.0, "speed": 0.90},
		{"cam_x": 625.0, "cam_y": 18.0, "w": 6.0, "h": 34.0, "speed": 1.22},
		{"cam_x": 715.0, "cam_y": 26.0, "w": 4.8, "h": 32.0, "speed": 1.08},
		{"cam_x": 845.0, "cam_y": 38.0, "w": 4.4, "h": 30.0, "speed": 1.05},
		{"cam_x": 1005.0, "cam_y": 4.0, "w": 5.4, "h": 30.0, "speed": 1.00},
		{"cam_x": 1165.0, "cam_y": 34.0, "w": 4.2, "h": 32.0, "speed": 1.10},
		{"cam_x": 1245.0, "cam_y": 52.0, "w": 4.6, "h": 34.0, "speed": 1.06},
		{"cam_x": 1390.0, "cam_y": 58.0, "w": 5.5, "h": 34.0, "speed": 1.02},
	]
	# Share 3 speed-bucketed ShaderMaterials across all distant waterfalls
	var shared_wf_mats: Array[ShaderMaterial] = []
	for spd in [0.95, 1.10, 1.24]:
		var mat := ShaderMaterial.new()
		mat.shader = _waterfall_shader
		mat.render_priority = -12
		mat.set_shader_parameter("speed", float(spd))
		if nocturnal_moonlit_mode:
			mat.set_shader_parameter("deep_tint", Color(0.10, 0.20, 0.38, 1.0))
			mat.set_shader_parameter("foam_tint", Color(0.76, 0.88, 0.98, 1.0))
		else:
			mat.set_shader_parameter("deep_tint", Color(0.09, 0.38, 0.44, 1.0))
			mat.set_shader_parameter("foam_tint", Color(0.38, 0.72, 0.76, 1.0))
		shared_wf_mats.append(mat)

	if nocturnal_moonlit_mode:
		vistas.append_array([
			{"cam_x": 1580.0, "cam_y": 14.0, "w": 5.8, "h": 34.0, "speed": 1.08},
			{"cam_x": 1820.0, "cam_y": 16.0, "w": 6.4, "h": 36.0, "speed": 1.16},
			{"cam_x": 2080.0, "cam_y": 20.0, "w": 5.2, "h": 34.0, "speed": 1.04},
			{"cam_x": 2360.0, "cam_y": 18.0, "w": 7.2, "h": 38.0, "speed": 1.22},
			{"cam_x": 2620.0, "cam_y": 22.0, "w": 6.6, "h": 36.0, "speed": 1.12},
		])

	for i in range(vistas.size()):
		var v: Dictionary = vistas[i]
		var spd_val := float(v["speed"])
		var mat_idx := 0 if spd_val < 1.03 else (1 if spd_val < 1.16 else 2)
		var local_x := float(v["cam_x"]) * ratio_04_distant_waterfalls
		var local_y := float(v["cam_y"]) * ratio_04_distant_waterfalls
		var mi := _add_quad(
			_layer_04_waterfalls,
			"DistantWaterfall_%d" % i,
			Vector2(float(v["w"]), float(v["h"])),
			Vector3(local_x, local_y, -0.3 * float(i % 3)),
			shared_wf_mats[mat_idx]
		)
		mi.visibility_range_end = 92.0
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _populate_secondary_structures() -> void:
	# Secondary mossy stone arches & ancient ruins parallaxing at ratio_08 (0.84)
	# behind the 1.00x gameplay plane across all regions for strong depth separation.
	var placements := [
		{"kind": "arch", "cam_x": 45.0, "cam_y": 2.0, "scale": Vector3(1.15, 1.12, 1.0)},
		{"kind": "ruin", "cam_x": 135.0, "cam_y": 5.0, "scale": Vector3(1.12, 1.12, 1.0)},
		{"kind": "arch", "cam_x": 204.0, "cam_y": 6.5, "scale": Vector3(1.26, 1.22, 1.0)},
		{"kind": "arch", "cam_x": 245.0, "cam_y": 11.0, "scale": Vector3(-1.24, 1.18, 1.0)},
		{"kind": "arch", "cam_x": 288.0, "cam_y": 16.5, "scale": Vector3(1.28, 1.22, 1.0)},
		{"kind": "ruin", "cam_x": 340.0, "cam_y": 15.0, "scale": Vector3(1.18, 1.16, 1.0)},
		{"kind": "arch", "cam_x": 445.0, "cam_y": 6.0, "scale": Vector3(-1.20, 1.15, 1.0)},
		{"kind": "ruin", "cam_x": 525.0, "cam_y": 10.0, "scale": Vector3(1.12, 1.12, 1.0)},
		{"kind": "arch", "cam_x": 640.0, "cam_y": 20.0, "scale": Vector3(1.20, 1.16, 1.0)},
		{"kind": "ruin", "cam_x": 775.0, "cam_y": 30.0, "scale": Vector3(-1.16, 1.15, 1.0)},
		{"kind": "arch", "cam_x": 885.0, "cam_y": 42.0, "scale": Vector3(1.18, 1.14, 1.0)},
		{"kind": "ruin", "cam_x": 1010.0, "cam_y": -4.0, "scale": Vector3(-1.15, 1.15, 1.0)},
		{"kind": "arch", "cam_x": 1155.0, "cam_y": 26.0, "scale": Vector3(1.22, 1.18, 1.0)},
		{"kind": "ruin", "cam_x": 1240.0, "cam_y": 50.0, "scale": Vector3(-1.18, 1.18, 1.0)},
		{"kind": "arch", "cam_x": 1370.0, "cam_y": 54.0, "scale": Vector3(1.24, 1.20, 1.0)},
		{"kind": "ruin", "cam_x": 1430.0, "cam_y": 56.0, "scale": Vector3(1.20, 1.20, 1.0)},
	]
	if nocturnal_moonlit_mode:
		# Softly atmospheric distant nocturnal stone arches & ruins in Layer 08 (ratio 0.84)
		# spanning Chapter 02's 12 regions (x = 0..2740) for genuine 14-layer parallax depth.
		var ch2_placements := [
			{"kind": "arch", "cam_x": 64.0, "cam_y": 2.2, "scale": Vector3(1.18, 1.14, 1.0)},
			{"kind": "ruin", "cam_x": 185.0, "cam_y": 4.0, "scale": Vector3(-1.14, 1.12, 1.0)},
			{"kind": "arch", "cam_x": 320.0, "cam_y": 6.8, "scale": Vector3(1.22, 1.18, 1.0)},
			{"kind": "ruin", "cam_x": 490.0, "cam_y": 5.4, "scale": Vector3(1.15, 1.15, 1.0)},
			{"kind": "arch", "cam_x": 645.0, "cam_y": 6.6, "scale": Vector3(-1.20, 1.16, 1.0)},
			{"kind": "ruin", "cam_x": 815.0, "cam_y": 8.4, "scale": Vector3(1.18, 1.14, 1.0)},
			{"kind": "arch", "cam_x": 985.0, "cam_y": 7.0, "scale": Vector3(1.24, 1.20, 1.0)},
			{"kind": "ruin", "cam_x": 1190.0, "cam_y": 4.2, "scale": Vector3(-1.16, 1.14, 1.0)},
			{"kind": "arch", "cam_x": 1435.0, "cam_y": 8.8, "scale": Vector3(1.22, 1.18, 1.0)},
			{"kind": "ruin", "cam_x": 1685.0, "cam_y": 9.2, "scale": Vector3(-1.20, 1.16, 1.0)},
			{"kind": "arch", "cam_x": 1930.0, "cam_y": 9.0, "scale": Vector3(1.18, 1.16, 1.0)},
			{"kind": "ruin", "cam_x": 2180.0, "cam_y": 18.5, "scale": Vector3(1.20, 1.18, 1.0)},
			{"kind": "arch", "cam_x": 2415.0, "cam_y": 11.4, "scale": Vector3(-1.22, 1.18, 1.0)},
			{"kind": "ruin", "cam_x": 2610.0, "cam_y": 12.6, "scale": Vector3(1.24, 1.20, 1.0)},
		]
		for i in range(ch2_placements.size()):
			var p: Dictionary = ch2_placements[i]
			var is_arch := str(p["kind"]) == "arch"
			var scene_res: PackedScene = _arch_scene if is_arch else _ruin_scene
			var inst: Node = scene_res.instantiate()
			if inst is Node3D:
				var n3 := inst as Node3D
				n3.name = "NocturnalParallaxStructure_%d" % i
				var lx := float(p["cam_x"]) * ratio_08_secondary_structures
				var ly := float(p["cam_y"]) * ratio_08_secondary_structures
				n3.position = Vector3(lx, ly, -0.8 * float(i % 2))
				n3.scale = p["scale"]
				TerrainGroundingHelper.build_grounded_ruin_pedestal(n3, 6.2 if is_arch else 4.6, 2.0, 14.0, 500 + i, true)
				_apply_visibility_range_recursive(n3, 72.0)
				_layer_08_structures.add_child(n3)
		return
	for i in range(placements.size()):
		var p: Dictionary = placements[i]
		var is_arch := str(p["kind"]) == "arch"
		var scene_res: PackedScene = _arch_scene if is_arch else _ruin_scene
		var inst: Node = scene_res.instantiate()
		if inst is Node3D:
			var n3 := inst as Node3D
			n3.name = "ParallaxStructure_%d" % i
			var lx := float(p["cam_x"]) * ratio_08_secondary_structures
			var ly := float(p["cam_y"]) * ratio_08_secondary_structures
			n3.position = Vector3(lx, ly, -0.6 * float(i % 2))
			n3.scale = p["scale"]
			TerrainGroundingHelper.build_grounded_ruin_pedestal(n3, 6.2 if is_arch else 4.6, 2.0, 14.0, 300 + i, false)
			_apply_visibility_range_recursive(n3, 74.0)
			_layer_08_structures.add_child(n3)


func _apply_visibility_range_recursive(node: Node, max_dist: float) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			var gi := child as GeometryInstance3D
			gi.visibility_range_end = max_dist
			gi.visibility_range_end_margin = 6.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_apply_visibility_range_recursive(child, max_dist)


func _populate_extreme_foreground_fronds() -> void:
	# Sparse, softly defocused dark foreground fern silhouettes strictly at outer top/bottom edges
	# so the center gameplay corridor around Lumi stays completely clear.
	var noct := nocturnal_moonlit_mode
	var frond_specs := [
		{"phase_x": 0.0, "y_offset": -7.1, "size": Vector2(4.0, 7.2), "flip_x": false, "flip_y": false, "blur": 0.0128},
		{"phase_x": 29.0, "y_offset": 7.2, "size": Vector2(3.8, 6.8), "flip_x": true, "flip_y": true, "blur": 0.0136},
		{"phase_x": 58.0, "y_offset": -7.2, "size": Vector2(4.2, 7.4), "flip_x": true, "flip_y": false, "blur": 0.0140},
	]
	for i in range(frond_specs.size()):
		var spec: Dictionary = frond_specs[i]
		var mat := _make_depth_mat(
			_tex_fg_frond,
			Color(0.038, 0.034, 0.088, 0.64) if noct else Color(0.014, 0.058, 0.062, 0.62),
			0.01,
			0.74 if noct else 0.14,
			1.18,
			float(spec["blur"]),
			1.0,
			0.016,
			1.30 + float(i) * 0.14,
			12
		)
		mat.set_shader_parameter("sway_phase", float(i) * 2.17 + 1.15)
		mat.set_shader_parameter("noise_scale", 2.4 + float(i) * 0.45)
		mat.set_shader_parameter("edge_softness", 0.18)
		mat.set_shader_parameter("rim_tint", Color(0.54, 0.58, 0.86) if noct else Color(0.14, 0.40, 0.36))
		mat.set_shader_parameter("rim_strength", 0.14 if noct else 0.11)
		var mi := _add_quad(
			_layer_12_extreme_fg,
			"PassingFgFrond_%d" % i,
			spec["size"],
			Vector3(0.0, float(spec["y_offset"]), 0.25 * float(i % 2)),
			mat
		)
		if bool(spec["flip_x"]):
			mi.scale.x = -1.0
		if bool(spec["flip_y"]):
			mi.scale.y = -1.0
		_passing_fronds.append({
			"node": mi,
			"mat": mat,
			"phase_x": float(spec["phase_x"]),
			"y_offset": float(spec["y_offset"]),
			"base_blur": float(spec["blur"]),
			"period": 88.0,
		})


func _register_manifest() -> void:
	layer_manifest = [
		{"index": 1, "name": "Distant atmospheric sky gradients", "node": _layer_01_sky, "z": -46.0, "ratio": ratio_01_sky},
		{"index": 2, "name": "Distant mountain silhouettes", "node": _layer_02_mountains, "z": -38.0, "ratio": ratio_02_mountains},
		{"index": 3, "name": "Enormous distant forest silhouettes", "node": _layer_03_distant_forest, "z": -30.0, "ratio": ratio_03_distant_forest},
		{"index": 4, "name": "Distant waterfalls", "node": _layer_04_waterfalls, "z": -24.0, "ratio": ratio_04_distant_waterfalls},
		{"index": 5, "name": "Deep valley lavender atmospheric mist", "node": _layer_05b_lavender_mist, "z": -21.2, "ratio": 0.29},
		{"index": 6, "name": "Volumetric mist", "node": _layer_05_mist, "z": -18.5, "ratio": ratio_05_volumetric_mist},
		{"index": 7, "name": "Background trees", "node": _layer_06_bg_trees, "z": -13.5, "ratio": ratio_06_background_trees},
		{"index": 8, "name": "Midground vegetation", "node": _layer_07_mid_veg, "z": -8.5, "ratio": ratio_07_midground_vegetation},
		{"index": 9, "name": "Secondary environmental structures", "node": _layer_08_structures, "z": -4.2, "ratio": ratio_08_secondary_structures},
		{"index": 10, "name": "Interactive platforms and terrain", "node": _layer_09_terrain, "z": 0.0, "ratio": ratio_09_interactive_terrain},
		{"index": 11, "name": "Characters and interactive objects", "node": _layer_10_characters, "z": 0.0, "ratio": ratio_10_characters_objects},
		{"index": 12, "name": "Foreground foliage and hanging roots", "node": _layer_11_fg_foliage, "z": 4.6, "ratio": ratio_11_foreground_foliage},
		{"index": 13, "name": "Near-foreground defocused vegetation veil", "node": _layer_11b_fg_veil, "z": 6.1, "ratio": 1.28},
		{"index": 14, "name": "Extreme foreground blurred vegetation and bokeh", "node": _layer_12_extreme_fg, "z": 7.8, "ratio": ratio_12_extreme_foreground},
	]


func update_parallax(cam_pos: Vector3, ortho_size: float, dt: float) -> void:
	_elapsed += dt
	var alt_factor := clampf((cam_pos.y + 4.0) / maxf(world_max_height, 1.0), 0.0, 1.0)

	# 01. Sky gradient (ratio 0.02)
	if _layer_01_sky != null:
		_layer_01_sky.position.x = cam_pos.x
		_layer_01_sky.position.y = cam_pos.y
		if _mat_01_sky != null:
			_mat_01_sky.set_shader_parameter("altitude_factor", alt_factor)
			_mat_01_sky.set_shader_parameter("scroll_phase", cam_pos.x * ratio_01_sky * 0.05)

	# 02. Distant mountains (ratio 0.08)
	if _layer_02_mountains != null:
		_layer_02_mountains.position.x = cam_pos.x
		_layer_02_mountains.position.y = cam_pos.y - clampf((cam_pos.y - 6.0) * ratio_02_mountains, -2.5, 4.5)
		if _mat_02_mountains != null:
			_mat_02_mountains.set_shader_parameter("uv_offset_x", cam_pos.x * ratio_02_mountains / 40.0)

	# 03. Enormous distant forest silhouettes (ratio 0.16)
	if _layer_03_distant_forest != null:
		_layer_03_distant_forest.position.x = cam_pos.x
		_layer_03_distant_forest.position.y = cam_pos.y - clampf((cam_pos.y - 6.0) * ratio_03_distant_forest * 0.55, -2.8, 4.2)
		if _mat_03_distant_forest != null:
			_mat_03_distant_forest.set_shader_parameter("uv_offset_x", cam_pos.x * ratio_03_distant_forest / 36.0)

	# 04. Distant waterfalls (ratio 0.24)
	if _layer_04_waterfalls != null:
		_layer_04_waterfalls.position.x = cam_pos.x * (1.0 - ratio_04_distant_waterfalls)
		_layer_04_waterfalls.position.y = cam_pos.y * (1.0 - ratio_04_distant_waterfalls)

	# 05B. Deep valley lavender mist (ratio 0.29)
	if _layer_05b_lavender_mist != null:
		_layer_05b_lavender_mist.position.x = cam_pos.x + cos(_elapsed * 0.18 + cam_pos.x * 0.025) * 1.6
		_layer_05b_lavender_mist.position.y = cam_pos.y - clampf((cam_pos.y - 6.0) * 0.06, -2.0, 2.4)

	# 05. Volumetric mist (ratio 0.34)
	if _layer_05_mist != null:
		_layer_05_mist.position.x = cam_pos.x + sin(_elapsed * 0.22 + cam_pos.x * ratio_05_volumetric_mist * 0.08) * 1.4
		_layer_05_mist.position.y = cam_pos.y - clampf((cam_pos.y - 6.0) * 0.08, -2.0, 2.6)

	# 06. Background trees (ratio 0.48)
	if _layer_06_bg_trees != null:
		_layer_06_bg_trees.position.x = cam_pos.x
		_layer_06_bg_trees.position.y = cam_pos.y - clampf((cam_pos.y - 6.0) * 0.10, -2.2, 3.0)
		if _mat_06_bg_trees != null:
			_mat_06_bg_trees.set_shader_parameter("uv_offset_x", cam_pos.x * ratio_06_background_trees / 32.0)

	# 07. Midground vegetation (ratio 0.66)
	if _layer_07_mid_veg != null:
		_layer_07_mid_veg.position.x = cam_pos.x
		_layer_07_mid_veg.position.y = cam_pos.y - clampf((cam_pos.y - 6.0) * 0.14, -2.5, 3.4)
		if _mat_07_mid_veg != null:
			_mat_07_mid_veg.set_shader_parameter("uv_offset_x", cam_pos.x * ratio_07_midground_vegetation / 27.5)

	# 08. Secondary environmental structures (ratio 0.84)
	if _layer_08_structures != null:
		_layer_08_structures.position.x = cam_pos.x * (1.0 - ratio_08_secondary_structures)
		_layer_08_structures.position.y = cam_pos.y * (1.0 - ratio_08_secondary_structures)

	# 09 & 10. Interactive terrain & characters remain world-locked at 1.00x (z = 0.0)

	# Coherent wind modulation across depth layers with distinct depth delays
	var w_gust := ForestWind.wind_strength
	if _mat_05b_lavender_mist != null:
		_mat_05b_lavender_mist.set_shader_parameter("drift_speed", 0.07 + w_gust * 0.06)
	if _mat_05_mist_far != null:
		_mat_05_mist_far.set_shader_parameter("drift_speed", 0.09 + w_gust * 0.07)
	if _mat_05_mist_mid != null:
		_mat_05_mist_mid.set_shader_parameter("drift_speed", 0.13 + w_gust * 0.09)
	if _mat_06_mid_haze != null:
		_mat_06_mid_haze.set_shader_parameter("drift_speed", 0.11 + w_gust * 0.08)
	if _mat_06_bg_trees != null:
		_mat_06_bg_trees.set_shader_parameter("sway_strength", 0.0022 * (0.65 + w_gust * 0.75))
	if _mat_07_mid_veg != null:
		_mat_07_mid_veg.set_shader_parameter("sway_strength", 0.0042 * (0.65 + w_gust * 0.85))

	# 11. Foreground foliage and hanging roots (ratio 1.18)
	if _layer_11_fg_foliage != null:
		_layer_11_fg_foliage.position.x = cam_pos.x
		_layer_11_fg_foliage.position.y = cam_pos.y + sin(cam_pos.y * 0.18) * 0.35
		if _mat_11_fg_roots != null:
			_mat_11_fg_roots.set_shader_parameter("uv_offset_x", cam_pos.x * ratio_11_foreground_foliage / 30.0)
			_mat_11_fg_roots.set_shader_parameter("sway_strength", 0.0078 * (0.65 + w_gust * 0.95))

	# 11B. Near-foreground softly defocused vegetation veil (ratio 1.28)
	if _layer_11b_fg_veil != null:
		_layer_11b_fg_veil.position.x = cam_pos.x
		_layer_11b_fg_veil.position.y = cam_pos.y + cos(cam_pos.y * 0.16) * 0.28
		if _mat_11b_fg_veil != null:
			_mat_11b_fg_veil.set_shader_parameter("uv_offset_x", cam_pos.x * 1.28 / 26.0)
			_mat_11b_fg_veil.set_shader_parameter("sway_strength", 0.0105 * (0.65 + w_gust * 0.95))

	# 12. Extreme foreground blurred vegetation and optical bokeh (ratio 1.38)
	if _layer_12_extreme_fg != null:
		_layer_12_extreme_fg.position.x = cam_pos.x
		_layer_12_extreme_fg.position.y = cam_pos.y
		var zoom_scale := ortho_size / 13.5
		var half_w := 12.5 * zoom_scale
		for entry in _passing_fronds:
			var frond_node: MeshInstance3D = entry["node"]
			var frond_mat: ShaderMaterial = entry["mat"]
			var period: float = float(entry["period"])
			var phase_x: float = float(entry["phase_x"])
			var raw_x := fposmod(phase_x - cam_pos.x * ratio_12_extreme_foreground, period) - period * 0.5
			frond_node.position.x = raw_x
			frond_node.position.y = float(entry["y_offset"]) * zoom_scale + sin(_elapsed * 0.8 + phase_x) * 0.18
			frond_mat.set_shader_parameter("sway_strength", 0.0155 * (0.65 + w_gust * 0.90))
			# Keep playable center clear while framing camera edges richly
			var center_dist := absf(raw_x)
			var edge_visibility := smoothstep(half_w * 0.44, half_w * 0.86, center_dist)
			var outer_visibility := 1.0 - smoothstep(half_w * 1.15, half_w * 1.55, center_dist)
			var alpha_val := clampf(edge_visibility * outer_visibility, 0.0, 1.0)
			frond_node.visible = alpha_val > 0.008
			if frond_node.visible:
				frond_mat.set_shader_parameter("alpha_scale", alpha_val)
