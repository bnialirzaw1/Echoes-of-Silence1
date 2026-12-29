extends Node3D
## Section 08: Cinematic Optical Bokeh & Depth-of-Field Rendering System.
##
## Features:
## 1. Dedicated Depth-of-Field + Lens Diffusion + Soft Light Scattering post-process pass
##    attached to the active Camera3D, keeping Lumi, enemies, interactive objects, and
##    playable platform edges 100% sharp and in focus while progressively blurring distant
##    backgrounds and nearby foreground vegetation.
## 2. Five-layer depth-dependent GPU-instanced optical bokeh:
##    - Layer A: Far Distant Delicate Champagne Highlights (z = -28.0, parallax 0.18x)
##    - Layer B: Background Defocused Canopy Sunlight & Overlapping Honey Discs (z = -12.5, parallax 0.44x)
##    - Layer C: World-Anchored Out-of-Focus Environmental Highlights (sunbeams, water droplets,
##               waterfalls, magical flowers, fireflies, reflective canopy leaves, crystals, sanctuaries)
##    - Layer D: Mid-Foreground Translucent Honey & Iridescent Light Circles (z = +4.6, parallax 1.16x)
##    - Layer E: Near-Camera Large Soft Feathered Golden Foreground Bokeh (z = +7.8, parallax 1.36x)
## 3. Adaptive quality support: Cinematic (2), High (1), Balanced (0).

const PALETTE_PEARL_GOLD := Color(1.000, 0.986, 0.920, 1.0)     # #FFFBE8 Bright pearl gold
const PALETTE_CHAMPAGNE := Color(1.000, 0.952, 0.765, 1.0)      # #FFF2BF Delicate champagne
const PALETTE_CELESTIAL_GOLD := Color(1.000, 0.892, 0.610, 1.0) # #FFE399 Warm celestial gold
const PALETTE_SUNLIGHT_GOLD := Color(1.000, 0.818, 0.410, 1.0)  # #FFD166 Rich sunlight gold
const PALETTE_HONEY_GOLD := Color(1.000, 0.715, 0.295, 1.0)     # #FFB84D Translucent honey gold
const PALETTE_AMBER_ATMOS := Color(0.920, 0.595, 0.215, 1.0)    # #E99A35 Amber atmospheric light
const PALETTE_WARM_GOLD := PALETTE_SUNLIGHT_GOLD
const PALETTE_AMBER_SUN := PALETTE_HONEY_GOLD
const PALETTE_PALE_CYAN := Color(0.62, 0.95, 0.95, 1.0)
const PALETTE_TURQUOISE := Color(0.46, 0.90, 0.89, 1.0)
const PALETTE_SUBTLE_SILVER := Color(0.875, 0.925, 0.968, 1.0)   # Soft silver reflection
const PALETTE_OPAL_BLOSSOM := Color(0.86, 0.84, 0.98, 1.0)
const PALETTE_PEARL_MIST := PALETTE_CHAMPAGNE

# Chapter 02 Nocturnal Moonlit Palette
const NOCT_SILVER := Color(0.863, 0.906, 0.949, 1.0)       # #DCE7F2 Moonlit silver
const NOCT_LAVENDER := Color(0.737, 0.651, 0.937, 1.0)     # #BCA6EF Dreamlike lavender
const NOCT_GLASS_CYAN := Color(0.514, 0.863, 0.922, 1.0)   # #83DCEB Glass cyan
const NOCT_OCEAN := Color(0.24, 0.44, 0.68, 1.0)           # Luminous ocean-blue bokeh
const NOCT_VIOLET := Color(0.46, 0.38, 0.78, 1.0)          # Soft nocturnal violet

@export var focal_plane_z: float = 0.0
@export var focal_deadzone: float = 2.15
@export var bg_blur_range: float = 10.2
@export var fg_blur_range: float = 3.4
@export var enable_world_highlight_scan: bool = true
@export var nocturnal_moonlit_mode: bool = false

var _bokeh_shader: Shader = preload("res://assets/shaders/optical_bokeh.gdshader")
var _bokeh_tex: Texture2D = preload("res://assets/textures/vfx/bokeh_disc_soft.png")
var _diffusion_shader: Shader = preload("res://assets/shaders/lens_diffusion.gdshader")
var _god_ray_shader: Shader = preload("res://assets/shaders/god_ray.gdshader")

var _camera: Camera3D
var _lumi: Node3D
var _dof_quad: MeshInstance3D
var _dof_mat: ShaderMaterial
var _diffusion_layer: CanvasLayer
var _diffusion_rect: ColorRect
var _diffusion_mat: ShaderMaterial
var _ambient_shafts: Array[Dictionary] = []

var _mm_far: MultiMeshInstance3D
var _mm_bg: MultiMeshInstance3D
var _mm_mid_highlights: MultiMeshInstance3D
var _mm_mid_fg: MultiMeshInstance3D
var _mm_fg: MultiMeshInstance3D
var _mm_irregular: MultiMeshInstance3D

var _mat_far: ShaderMaterial
var _mat_bg: ShaderMaterial
var _mat_mid: ShaderMaterial
var _mat_mid_fg: ShaderMaterial
var _mat_fg: ShaderMaterial
var _mat_irregular: ShaderMaterial

var _far_orbs: Array[Dictionary] = []
var _bg_orbs: Array[Dictionary] = []
var _mid_orbs: Array[Dictionary] = []
var _mid_fg_orbs: Array[Dictionary] = []
var _fg_orbs: Array[Dictionary] = []
var _irregular_orbs: Array[Dictionary] = []

var _quality_tier: int = 2 # 2 = Cinematic, 1 = High, 0 = Balanced
var _elapsed: float = 0.0
var _prev_cam_pos: Vector3 = Vector3.ZERO
var _cam_speed_smooth: float = 0.0
var _focus_boost: float = 0.0 # Gentle optical bokeh expansion during sanctuary rest or ethereal dodge
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 104729
	_build_bokeh_planes()
	_build_ambient_golden_shafts()
	_build_lens_diffusion_pass()


func setup(cam: Camera3D, scene_root: Node = null) -> void:
	_camera = cam
	if scene_root != null:
		_lumi = scene_root.get_node_or_null("Lumi") as Node3D
		if _lumi == null:
			_lumi = scene_root.get_node_or_null("LumiPreview") as Node3D
	if _camera != null:
		_prev_cam_pos = _camera.global_position
	# Visual Update 08/10: Intentionally omit full-screen Depth-of-Field post-process pass.
	# Depth hierarchy is achieved via precomputed optical bokeh sprites, painted parallax layers,
	# and distance-based atmospheric perspective — keeping Lumi & gameplay 100% sharp at full FPS.
	if enable_world_highlight_scan and scene_root != null:
		_populate_world_highlight_bokeh(scene_root)
	set_quality(GameState.quality_level)
	if _camera != null:
		update_bokeh(_camera.global_position, _camera.size, 0.0, false, false)


func refresh_world_highlight_bokeh(scene_root: Node) -> void:
	if not enable_world_highlight_scan or scene_root == null:
		return
	_populate_world_highlight_bokeh(scene_root)
	_apply_visible_counts()


func set_quality(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	var half_res_val := 1.0 if PerfManager.is_volumetric_half_res() else 0.0

	# Scale subtle iridescent edge reflection & canopy leaf-dapple modulation gracefully with quality
	var iri_scale := 1.0 if _quality_tier == 2 else (0.72 if _quality_tier == 1 else 0.0)
	var dapple_scale := 1.0 if _quality_tier == 2 else (0.65 if _quality_tier == 1 else 0.0)
	if _mat_far != null:
		_mat_far.set_shader_parameter("iridescence_strength", 0.10 * iri_scale)
		_mat_far.set_shader_parameter("canopy_dapple_strength", 0.10 * dapple_scale)
	if _mat_bg != null:
		_mat_bg.set_shader_parameter("iridescence_strength", 0.16 * iri_scale)
		_mat_bg.set_shader_parameter("canopy_dapple_strength", 0.28 * dapple_scale)
	if _mat_mid != null:
		_mat_mid.set_shader_parameter("iridescence_strength", 0.18 * iri_scale)
		_mat_mid.set_shader_parameter("canopy_dapple_strength", 0.18 * dapple_scale)
	if _mat_mid_fg != null:
		_mat_mid_fg.set_shader_parameter("iridescence_strength", 0.20 * iri_scale)
		_mat_mid_fg.set_shader_parameter("canopy_dapple_strength", 0.12 * dapple_scale)
	if _mat_fg != null:
		_mat_fg.set_shader_parameter("iridescence_strength", 0.22 * iri_scale)
		_mat_fg.set_shader_parameter("canopy_dapple_strength", 0.10 * dapple_scale)

	if _diffusion_mat != null and _diffusion_rect != null:
		var cg: Dictionary = EnvironmentConfig.get_color_grading_config(2 if nocturnal_moonlit_mode else 1, _quality_tier)
		_diffusion_rect.visible = true
		_diffusion_mat.set_shader_parameter("quality_tier", _quality_tier)
		_diffusion_mat.set_shader_parameter("half_res_volumetric", half_res_val)
		# Single selective HDR bloom lives exclusively in WorldEnvironment; keep CanvasLayer 5
		# strictly for edge-selective FXAA + linear split-tone color grading + subtle upper corner veil.
		_diffusion_mat.set_shader_parameter("diffusion_strength", 0.0)
		_diffusion_mat.set_shader_parameter("scatter_strength", 0.0)
		_diffusion_mat.set_shader_parameter("volumetric_scatter_strength", 0.0)
		_diffusion_mat.set_shader_parameter("bright_threshold", 0.95)
		_diffusion_mat.set_shader_parameter("diffusion_tint", cg["diffusion_tint"])
		_diffusion_mat.set_shader_parameter("golden_scatter_tint", cg["golden_scatter_tint"])
		_diffusion_mat.set_shader_parameter("amber_veil_tint", cg["amber_veil_tint"])
		_diffusion_mat.set_shader_parameter("sun_screen_pos", cg["sun_screen_pos"])
		_diffusion_mat.set_shader_parameter("nocturnal_mode", float(cg["nocturnal_mode"]))
		_diffusion_mat.set_shader_parameter("golden_veil_strength", float(cg["golden_veil_strength"]))
		_diffusion_mat.set_shader_parameter("grading_strength", float(cg["grading_strength"]))

	# Scale multi-depth ambient golden canopy shafts cleanly across quality tiers
	for idx in range(_ambient_shafts.size()):
		var sh: Dictionary = _ambient_shafts[idx]
		var node: MeshInstance3D = sh["node"]
		var mat: ShaderMaterial = sh["mat"]
		var base_int: float = float(sh["base_intensity"])
		var min_tier: int = int(sh.get("min_tier", 0))
		if is_instance_valid(node):
			node.visible = _quality_tier >= min_tier
			var q_scale := 1.0 if _quality_tier == 2 else (0.88 if _quality_tier == 1 else 0.76)
			mat.set_shader_parameter("intensity", base_int * q_scale)
			mat.set_shader_parameter("half_res_volumetric", half_res_val)

	_apply_visible_counts()


func _build_ambient_golden_shafts() -> void:
	# Curated sculptural sunlight/moonlight shafts in background depth (keeping center clear & calm)
	var bp: Dictionary = EnvironmentConfig.get_bokeh_palette(nocturnal_moonlit_mode)
	var specs := [
		{
			"offset": Vector3(-5.8, 4.0, -7.2),
			"size": Vector2(6.8, 22.0),
			"rot_z": -0.38,
			"intensity": 0.22,
			"parallax": 0.18,
			"priority": -4,
			"softness": 0.56,
			"sharpness": 1.35,
			"occlusion": 0.78,
			"mist": 0.55,
			"depth_scatter": 0.22,
			"min_tier": 0,
		},
		{
			"offset": Vector3(5.2, 4.8, -13.5),
			"size": Vector2(11.5, 25.0),
			"rot_z": -0.32,
			"intensity": 0.18,
			"parallax": 0.34,
			"priority": -7,
			"softness": 1.12,
			"sharpness": 0.80,
			"occlusion": 0.62,
			"mist": 0.78,
			"depth_scatter": 0.40,
			"min_tier": 1,
		},
	]
	_ambient_shafts.clear()
	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var mat := ShaderMaterial.new()
		mat.shader = _god_ray_shader
		mat.render_priority = int(sp["priority"])
		mat.set_shader_parameter("pearl_core_color", bp["shaft_core"])
		mat.set_shader_parameter("ray_color", bp["shaft_ray"])
		mat.set_shader_parameter("mid_gold_color", bp["shaft_mid"])
		mat.set_shader_parameter("honey_color", bp["shaft_edge"])
		mat.set_shader_parameter("scatter_tint", bp["shaft_scatter"])
		mat.set_shader_parameter("mist_scatter_tint", bp["shaft_mist_scatter"])
		mat.set_shader_parameter("intensity", float(sp["intensity"]) * (0.90 if nocturnal_moonlit_mode else 1.0))
		mat.set_shader_parameter("beam_softness", float(sp["softness"]))
		mat.set_shader_parameter("shaft_sharpness", float(sp["sharpness"]))
		mat.set_shader_parameter("canopy_occlusion", float(sp["occlusion"]))
		mat.set_shader_parameter("mist_interaction", float(sp["mist"]))
		mat.set_shader_parameter("depth_scatter_mix", float(sp["depth_scatter"]))
		mat.set_shader_parameter("phase_offset", float(i) * 2.37 + 0.85)

		var qm := QuadMesh.new()
		qm.size = sp["size"]
		qm.material = mat

		var mi := MeshInstance3D.new()
		mi.name = "AmbientGoldenShaft_%d" % i
		mi.mesh = qm
		mi.rotation.z = -float(sp["rot_z"]) if nocturnal_moonlit_mode else float(sp["rot_z"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 48.0
		add_child(mi)
		_ambient_shafts.append({
			"node": mi,
			"mat": mat,
			"offset": sp["offset"],
			"parallax": float(sp["parallax"]),
			"base_intensity": float(sp["intensity"]) * (0.90 if nocturnal_moonlit_mode else 1.0),
			"min_tier": int(sp["min_tier"]),
			"phase": float(i) * 2.15 + 0.7,
		})


func _build_lens_diffusion_pass() -> void:
	_diffusion_layer = CanvasLayer.new()
	_diffusion_layer.name = "LensDiffusionLayer"
	_diffusion_layer.layer = 5 # Above 3D scene, below HUD (layer = 10)
	add_child(_diffusion_layer)

	var cg: Dictionary = EnvironmentConfig.get_color_grading_config(2 if nocturnal_moonlit_mode else 1, _quality_tier)
	_diffusion_mat = ShaderMaterial.new()
	_diffusion_mat.shader = _diffusion_shader
	_diffusion_mat.set_shader_parameter("diffusion_strength", 0.0)
	_diffusion_mat.set_shader_parameter("scatter_strength", 0.0)
	_diffusion_mat.set_shader_parameter("volumetric_scatter_strength", 0.0)
	_diffusion_mat.set_shader_parameter("bright_threshold", 0.95)
	_diffusion_mat.set_shader_parameter("diffusion_tint", cg["diffusion_tint"])
	_diffusion_mat.set_shader_parameter("golden_scatter_tint", cg["golden_scatter_tint"])
	_diffusion_mat.set_shader_parameter("amber_veil_tint", cg["amber_veil_tint"])
	_diffusion_mat.set_shader_parameter("sun_screen_pos", cg["sun_screen_pos"])
	_diffusion_mat.set_shader_parameter("nocturnal_mode", float(cg["nocturnal_mode"]))
	_diffusion_mat.set_shader_parameter("golden_veil_strength", float(cg["golden_veil_strength"]))
	_diffusion_mat.set_shader_parameter("radius_px", 18.0)
	_diffusion_mat.set_shader_parameter("grading_strength", float(cg["grading_strength"]))
	_diffusion_mat.set_shader_parameter("quality_tier", _quality_tier)

	_diffusion_rect = ColorRect.new()
	_diffusion_rect.name = "LensDiffusionRect"
	_diffusion_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_diffusion_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diffusion_rect.material = _diffusion_mat
	_diffusion_layer.add_child(_diffusion_rect)


func _apply_visible_counts() -> void:
	var adapt_sec := clampf(PerfManager.get_secondary_effect_scale() + 0.16, 0.50, 1.0)
	var scale_ratio := (1.0 if _quality_tier == 2 else (0.72 if _quality_tier == 1 else 0.45)) * adapt_sec
	if _mm_far != null and _mm_far.multimesh != null:
		_mm_far.multimesh.visible_instance_count = maxi(4, int(round(float(_far_orbs.size()) * scale_ratio)))
	if _mm_bg != null and _mm_bg.multimesh != null:
		_mm_bg.multimesh.visible_instance_count = maxi(4, int(round(float(_bg_orbs.size()) * scale_ratio)))
	if _mm_mid_highlights != null and _mm_mid_highlights.multimesh != null:
		_mm_mid_highlights.multimesh.visible_instance_count = maxi(4, int(round(float(_mid_orbs.size()) * scale_ratio)))
	if _mm_mid_fg != null and _mm_mid_fg.multimesh != null:
		var mid_fg_count := 0 if (_quality_tier == 0 or PerfManager.adaptive_load_level >= 2) else maxi(3, int(round(float(_mid_fg_orbs.size()) * scale_ratio)))
		_mm_mid_fg.visible = mid_fg_count > 0
		_mm_mid_fg.multimesh.visible_instance_count = mid_fg_count
	if _mm_fg != null and _mm_fg.multimesh != null:
		_mm_fg.multimesh.visible_instance_count = maxi(3, int(round(float(_fg_orbs.size()) * scale_ratio)))
	if _mm_irregular != null:
		_mm_irregular.visible = false


func _create_bokeh_multimesh(
	node_name: String,
	count: int,
	z_depth: float,
	priority: int,
	pulse_spd: float,
	intensity: float,
	iridescence: float = 0.18,
	canopy_dapple: float = 0.16,
	overlap_soft: float = 0.50,
	is_irregular_particles: bool = false
) -> Dictionary:
	var mat := ShaderMaterial.new()
	mat.shader = _bokeh_shader
	mat.render_priority = priority
	mat.set_shader_parameter("bokeh_texture", _bokeh_tex)
	mat.set_shader_parameter("global_intensity", intensity)
	mat.set_shader_parameter("pulse_speed", pulse_spd)
	mat.set_shader_parameter("camera_shimmer", 0.0)
	mat.set_shader_parameter("iridescence_strength", iridescence)
	mat.set_shader_parameter("canopy_dapple_strength", canopy_dapple)
	mat.set_shader_parameter("overlap_softness", overlap_soft)
	mat.set_shader_parameter("nocturnal_mode", 1.0 if nocturnal_moonlit_mode else 0.0)
	mat.set_shader_parameter("particle_mode", 1.0 if is_irregular_particles else 0.0)

	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	qm.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = qm
	mm.instance_count = maxi(count, 1)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.position = Vector3(0.0, 0.0, z_depth)
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 64.0
	add_child(mmi)

	return {"node": mmi, "mat": mat}


func _pick_color_temp(kind: String) -> Color:
	var r := _rng.randf()
	var bp: Dictionary = EnvironmentConfig.get_bokeh_palette(nocturnal_moonlit_mode)
	if nocturnal_moonlit_mode:
		match kind:
			"far":
				if r < 0.40:
					return bp["primary"]
				elif r < 0.68:
					return bp["secondary"]
				elif r < 0.88:
					return bp["tertiary"]
				return bp["warm_accent"]
			"bg":
				if r < 0.36:
					return bp["primary"]
				elif r < 0.64:
					return bp["secondary"]
				elif r < 0.86:
					return bp["tertiary"]
				return bp["warm_accent"]
			"mid_fg":
				if r < 0.44:
					return bp["primary"]
				elif r < 0.72:
					return bp["tertiary"]
				elif r < 0.90:
					return bp["secondary"]
				return bp["warm_accent"]
			"fg":
				if r < 0.54:
					return bp["primary"]
				elif r < 0.78:
					return bp["tertiary"]
				elif r < 0.92:
					return bp["secondary"]
				return bp["warm_accent"]
			_:
				return bp["primary"]
	# Chapter 01 Forest Harmony from EnvironmentConfig
	match kind:
		"far":
			if r < 0.34:
				return bp["secondary"]
			elif r < 0.56:
				return bp["primary"]
			elif r < 0.74:
				return bp["tertiary"]
			elif r < 0.88:
				return bp["subtle_silver"]
			return bp["tertiary"]
		"bg":
			if r < 0.28:
				return bp["primary"]
			elif r < 0.52:
				return bp["secondary"]
			elif r < 0.72:
				return bp["warm_accent"]
			elif r < 0.88:
				return bp["tertiary"]
			return bp["subtle_silver"]
		"mid_fg":
			if r < 0.30:
				return bp["primary"]
			elif r < 0.56:
				return bp["secondary"]
			elif r < 0.76:
				return bp["tertiary"]
			elif r < 0.90:
				return bp["subtle_silver"]
			return bp["warm_accent"]
		"fg":
			if r < 0.36:
				return bp["primary"]
			elif r < 0.62:
				return bp["secondary"]
			elif r < 0.80:
				return bp["warm_accent"]
			elif r < 0.92:
				return bp["tertiary"]
			return bp["subtle_silver"]
		_:
			return bp["secondary"]


func _build_bokeh_planes() -> void:
	# 1. Far distant delicate champagne, pale turquoise & silver atmospheric highlights (z = -28.0, parallax 0.18x)
	var far_count := 16
	var far_pack := _create_bokeh_multimesh("BokehPlane_FarDistant", far_count, -28.0, -7, 0.56, 0.96, 0.10, 0.10, 0.42)
	_mm_far = far_pack["node"]
	_mat_far = far_pack["mat"]
	_far_orbs.clear()
	for i in range(far_count):
		var col := _pick_color_temp("far")
		col.a = _rng.randf_range(0.09, 0.20)
		var sz := _rng.randf_range(0.65, 1.45)
		_far_orbs.append({
			"base_x": _rng.randf_range(-19.0, 19.0),
			"base_y": _rng.randf_range(-7.5, 10.2),
			"z_off": _rng.randf_range(-2.0, 2.0),
			"size": sz,
			"drift_x": _rng.randf_range(-0.10, 0.14),
			"drift_y": _rng.randf_range(0.03, 0.12),
			"sway_amp": _rng.randf_range(0.14, 0.42),
			"sway_spd": _rng.randf_range(0.16, 0.42),
			"phase": _rng.randf_range(0.0, TAU),
			"softness": _rng.randf_range(0.50, 0.74),
			"ring_bias": _rng.randf_range(0.08, 0.20),
			"brightness": _rng.randf_range(0.84, 1.18),
			"color": col,
			"wrap_x": 38.0,
			"wrap_y": 19.0,
		})

	# 2. Background defocused canopy sunlight & large soft golden/champagne/turquoise discs (z = -12.5, parallax 0.44x)
	var bg_count := 16
	var bg_pack := _create_bokeh_multimesh("BokehPlane_Background", bg_count, -12.5, -5, 0.46, 0.94, 0.16, 0.26, 0.50)
	_mm_bg = bg_pack["node"]
	_mat_bg = bg_pack["mat"]
	_bg_orbs.clear()
	var i_bg := 0
	while i_bg < bg_count:
		var is_cluster := (i_bg < 6) and (i_bg % 3 == 0) and (i_bg + 2 < bg_count)
		if is_cluster:
			var cx := _rng.randf_range(-17.0, 17.0)
			var cy := _rng.randf_range(3.4, 9.4)
			var cluster_drift_x := _rng.randf_range(-0.14, 0.18)
			var cluster_drift_y := _rng.randf_range(0.04, 0.14)
			for k in range(3):
				var col: Color
				if nocturnal_moonlit_mode:
					col = NOCT_SILVER if k == 0 else (NOCT_LAVENDER if k == 1 else NOCT_GLASS_CYAN)
				else:
					col = PALETTE_SUNLIGHT_GOLD if k == 0 else (PALETTE_CHAMPAGNE if k == 1 else PALETTE_PALE_CYAN)
				col.a = _rng.randf_range(0.09, 0.18)
				_bg_orbs.append({
					"base_x": cx + _rng.randf_range(-1.5, 1.5),
					"base_y": cy + _rng.randf_range(-1.0, 1.0),
					"z_off": _rng.randf_range(-1.6, 1.6),
					"size": _rng.randf_range(1.35, 2.65) * (1.08 if k == 0 else 0.88),
					"drift_x": cluster_drift_x + _rng.randf_range(-0.03, 0.03),
					"drift_y": cluster_drift_y + _rng.randf_range(-0.02, 0.02),
					"sway_amp": _rng.randf_range(0.24, 0.65),
					"sway_spd": _rng.randf_range(0.16, 0.38),
					"phase": _rng.randf_range(0.0, TAU),
					"softness": _rng.randf_range(0.62, 0.84),
					"ring_bias": _rng.randf_range(0.12, 0.26),
					"brightness": _rng.randf_range(0.84, 1.20),
					"color": col,
					"wrap_x": 38.0,
					"wrap_y": 19.0,
				})
			i_bg += 3
		else:
			var col := _pick_color_temp("bg")
			col.a = _rng.randf_range(0.08, 0.18)
			# Bias background bokeh toward upper canopy and outer lower corners
			var y_bg := _rng.randf_range(2.8, 9.6) if (i_bg % 3 != 0) else _rng.randf_range(-8.8, -3.6)
			_bg_orbs.append({
				"base_x": _rng.randf_range(-19.0, 19.0),
				"base_y": y_bg,
				"z_off": _rng.randf_range(-2.0, 2.0),
				"size": _rng.randf_range(1.15, 2.45),
				"drift_x": _rng.randf_range(-0.18, 0.22),
				"drift_y": _rng.randf_range(0.04, 0.18),
				"sway_amp": _rng.randf_range(0.24, 0.72),
				"sway_spd": _rng.randf_range(0.16, 0.40),
				"phase": _rng.randf_range(0.0, TAU),
				"softness": _rng.randf_range(0.62, 0.84),
				"ring_bias": _rng.randf_range(0.12, 0.24),
				"brightness": _rng.randf_range(0.82, 1.18),
				"color": col,
				"wrap_x": 38.0,
				"wrap_y": 19.0,
			})
			i_bg += 1

	# 3. Mid-foreground translucent golden/champagne/silver circles (z = +4.6, parallax 1.16x; outer frame only)
	var mid_fg_count := 7
	var mid_fg_pack := _create_bokeh_multimesh("BokehPlane_MidForeground", mid_fg_count, 4.6, 14, 0.40, 0.84, 0.20, 0.12, 0.56)
	_mm_mid_fg = mid_fg_pack["node"]
	_mat_mid_fg = mid_fg_pack["mat"]
	_mid_fg_orbs.clear()
	for i in range(mid_fg_count):
		var col := _pick_color_temp("mid_fg")
		col.a = _rng.randf_range(0.06, 0.13)
		var y_band := _rng.randf_range(4.4, 9.4) if (i % 2 == 0) else _rng.randf_range(-9.2, -4.6)
		_mid_fg_orbs.append({
			"base_x": _rng.randf_range(-19.0, 19.0),
			"base_y": y_band,
			"z_off": _rng.randf_range(-0.8, 1.0),
			"size": _rng.randf_range(1.75, 3.15),
			"drift_x": _rng.randf_range(-0.22, 0.28),
			"drift_y": _rng.randf_range(0.05, 0.18),
			"sway_amp": _rng.randf_range(0.26, 0.72),
			"sway_spd": _rng.randf_range(0.14, 0.34),
			"phase": _rng.randf_range(0.0, TAU),
			"softness": _rng.randf_range(0.74, 0.90),
			"ring_bias": _rng.randf_range(0.14, 0.28),
			"brightness": _rng.randf_range(0.76, 1.10),
			"color": col,
			"wrap_x": 38.0,
			"wrap_y": 19.0,
		})

	# 4. Near-camera large soft feathered foreground bokeh (z = +7.8, parallax 1.36x; upper canopy & outer edges only)
	var fg_count := 8
	var fg_pack := _create_bokeh_multimesh("BokehPlane_Foreground", fg_count, 7.8, 16, 0.34, 0.82, 0.22, 0.10, 0.62)
	_mm_fg = fg_pack["node"]
	_mat_fg = fg_pack["mat"]
	_fg_orbs.clear()
	var i_fg := 0
	while i_fg < fg_count:
		var is_pair := (i_fg < 4) and (i_fg % 2 == 0) and (i_fg + 1 < fg_count)
		if is_pair:
			var fx := _rng.randf_range(-18.0, 18.0)
			var fy := _rng.randf_range(5.2, 9.6) if (i_fg % 4 == 0) else _rng.randf_range(-9.4, -5.2)
			var fdx := _rng.randf_range(-0.24, 0.30)
			var fdy := _rng.randf_range(0.06, 0.18)
			for k in range(2):
				var col: Color
				if nocturnal_moonlit_mode:
					col = NOCT_SILVER if k == 0 else NOCT_GLASS_CYAN
				else:
					col = PALETTE_SUNLIGHT_GOLD if k == 0 else PALETTE_CHAMPAGNE
				col.a = _rng.randf_range(0.06, 0.12)
				_fg_orbs.append({
					"base_x": fx + _rng.randf_range(-1.8, 1.8),
					"base_y": fy + _rng.randf_range(-1.0, 1.0),
					"z_off": _rng.randf_range(-0.8, 1.4),
					"size": _rng.randf_range(2.65, 4.75) * (1.0 if k == 0 else 0.78),
					"drift_x": fdx + _rng.randf_range(-0.04, 0.04),
					"drift_y": fdy + _rng.randf_range(-0.03, 0.03),
					"sway_amp": _rng.randf_range(0.30, 0.85),
					"sway_spd": _rng.randf_range(0.12, 0.30),
					"phase": _rng.randf_range(0.0, TAU),
					"softness": _rng.randf_range(0.82, 0.96),
					"ring_bias": _rng.randf_range(0.16, 0.30),
					"brightness": _rng.randf_range(0.74, 1.06),
					"color": col,
					"wrap_x": 38.0,
					"wrap_y": 19.0,
				})
			i_fg += 2
		else:
			var col := _pick_color_temp("fg")
			col.a = _rng.randf_range(0.05, 0.12)
			var y_band := _rng.randf_range(5.0, 9.6) if (i_fg % 2 == 0) else _rng.randf_range(-9.4, -5.0)
			_fg_orbs.append({
				"base_x": _rng.randf_range(-19.0, 19.0),
				"base_y": y_band,
				"z_off": _rng.randf_range(-1.0, 1.6),
				"size": _rng.randf_range(2.40, 4.60),
				"drift_x": _rng.randf_range(-0.26, 0.32),
				"drift_y": _rng.randf_range(0.06, 0.22),
				"sway_amp": _rng.randf_range(0.32, 0.88),
				"sway_spd": _rng.randf_range(0.14, 0.32),
				"phase": _rng.randf_range(0.0, TAU),
				"softness": _rng.randf_range(0.80, 0.96),
				"ring_bias": _rng.randf_range(0.16, 0.30),
				"brightness": _rng.randf_range(0.72, 1.08),
				"color": col,
				"wrap_x": 38.0,
				"wrap_y": 19.0,
			})
			i_fg += 1

	# Small distracting irregular particles intentionally omitted in Visual Update 08/10
	_irregular_orbs.clear()
	_mm_irregular = null
	_mat_irregular = null


func _push_world_orb(
	pos: Vector3,
	sz: float,
	col: Color,
	amp: Vector2,
	spd: float,
	softness: float,
	ring_bias: float,
	brightness: float
) -> void:
	# Strictly keep world-anchored optical bokeh out of the sharp gameplay plane (z = 0 +/- 2.2)
	var safe_z := pos.z
	if absf(safe_z - focal_plane_z) < 2.35:
		safe_z = focal_plane_z - 2.65 if safe_z <= focal_plane_z else focal_plane_z + 2.65
	_mid_orbs.append({
		"world_pos": Vector3(pos.x, pos.y, safe_z),
		"size": sz,
		"drift_amp": amp,
		"drift_spd": spd,
		"phase": _rng.randf_range(0.0, TAU),
		"softness": softness,
		"ring_bias": ring_bias,
		"brightness": brightness,
		"color": col,
	})


func _populate_world_highlight_bokeh(scene_root: Node) -> void:
	# Anchor natural out-of-focus bokeh highlights directly to bright environmental elements:
	# - Defocused sunlight & canopy leaves (GodRays, CurvedTrees, AncientTrunks, MemoryTree)
	# - Bright water droplets & mist reflections (Waterfalls, WaterfallCurtains, StreamPools, AwakeningPools)
	# - Magical flowers & shrines (LightSequenceFlowers, ShadowLightFlowers, AncientBlossomShrine, Sanctuaries)
	# - Fireflies & luminous orbs (SpiritEnergyOrbs, MemoryFragments, TitleScreen GoldenFireflies)
	# - Crystals & glowing mushrooms (MagicCrystals, CrystalFormations, ResonanceCrystals, GiantMushrooms)
	_mid_orbs.clear()

	# 1. Atmosphere container (sunbeams, waterfalls, stream pools) — ~50% fewer highlight orbs
	var atmosphere := scene_root.get_node_or_null("Atmosphere")
	if atmosphere != null:
		for child in atmosphere.get_children():
			if not (child is Node3D):
				continue
			var n3 := child as Node3D
			var cname := n3.name
			if cname.begins_with("GodRay") or cname.begins_with("AwakeningGodRay") or cname.begins_with("ValleyGodRay"):
				for j in range(2):
					var col := PALETTE_HONEY_GOLD if (j == 0) else PALETTE_CHAMPAGNE
					col.a = _rng.randf_range(0.08, 0.17)
					_push_world_orb(
						n3.global_position + Vector3(_rng.randf_range(-2.8, 2.8), _rng.randf_range(-3.6, 4.8), _rng.randf_range(-4.2, -2.6)),
						_rng.randf_range(0.55, 1.48),
						col,
						Vector2(_rng.randf_range(0.22, 0.60), _rng.randf_range(0.28, 0.72)),
						_rng.randf_range(0.24, 0.54),
						_rng.randf_range(0.56, 0.80),
						_rng.randf_range(0.14, 0.30),
						_rng.randf_range(0.84, 1.32)
					)
			elif cname.begins_with("Waterfall") or cname.begins_with("SmallWaterfall") or cname.begins_with("StreamPool") or cname.begins_with("AwakeningPool"):
				var col := PALETTE_TURQUOISE if (_rng.randf() < 0.65) else PALETTE_PALE_CYAN
				col.a = _rng.randf_range(0.09, 0.19)
				_push_world_orb(
					n3.global_position + Vector3(_rng.randf_range(-2.2, 2.2), _rng.randf_range(-2.2, 3.0), _rng.randf_range(-4.4, -2.6)),
					_rng.randf_range(0.42, 1.18),
					col,
					Vector2(_rng.randf_range(0.18, 0.48), _rng.randf_range(0.32, 0.78)),
					_rng.randf_range(0.30, 0.68),
					_rng.randf_range(0.48, 0.74),
					_rng.randf_range(0.14, 0.28),
					_rng.randf_range(0.84, 1.28)
				)

	# 2. Interactables container (magical flowers, spirit orbs, sanctuaries, waterfall curtains)
	var interactables := scene_root.get_node_or_null("Interactables")
	if interactables != null:
		var orb_idx := 0
		for child in interactables.get_children():
			if not (child is Node3D):
				continue
			var n3 := child as Node3D
			var cname := n3.name
			if cname.begins_with("LightSequenceFlower") or cname.begins_with("ShadowLightFlower") or cname.begins_with("AncientBlossomShrine") or cname.begins_with("FlowerSequencePuzzle"):
				var col := PALETTE_OPAL_BLOSSOM if cname.begins_with("AncientBlossom") else PALETTE_CHAMPAGNE
				col.a = _rng.randf_range(0.10, 0.19)
				_push_world_orb(
					n3.global_position + Vector3(_rng.randf_range(-1.4, 1.4), _rng.randf_range(0.5, 2.2), _rng.randf_range(-3.8, -2.5)),
					_rng.randf_range(0.42, 1.02),
					col,
					Vector2(_rng.randf_range(0.16, 0.40), _rng.randf_range(0.22, 0.52)),
					_rng.randf_range(0.30, 0.62),
					_rng.randf_range(0.50, 0.74),
					_rng.randf_range(0.14, 0.28),
					_rng.randf_range(0.86, 1.32)
				)
			elif cname.begins_with("Sanctuary") or cname.begins_with("AbilityShrine"):
				var col := PALETTE_CHAMPAGNE
				col.a = _rng.randf_range(0.10, 0.19)
				_push_world_orb(
					n3.global_position + Vector3(_rng.randf_range(-1.8, 1.8), _rng.randf_range(0.8, 3.0), _rng.randf_range(-4.2, -2.6)),
					_rng.randf_range(0.55, 1.25),
					col,
					Vector2(_rng.randf_range(0.20, 0.48), _rng.randf_range(0.24, 0.56)),
					_rng.randf_range(0.26, 0.54),
					_rng.randf_range(0.54, 0.78),
					_rng.randf_range(0.16, 0.30),
					_rng.randf_range(0.88, 1.34)
				)
			elif cname.begins_with("SpiritEnergyOrb") or cname.begins_with("MemoryFragment"):
				orb_idx += 1
				if orb_idx % 3 == 0 or cname.begins_with("MemoryFragment"):
					var col := PALETTE_CHAMPAGNE if cname.begins_with("MemoryFragment") else PALETTE_SUNLIGHT_GOLD
					col.a = _rng.randf_range(0.10, 0.20)
					_push_world_orb(
						n3.global_position + Vector3(_rng.randf_range(-1.1, 1.1), _rng.randf_range(-0.4, 1.4), _rng.randf_range(-3.6, -2.5)),
						_rng.randf_range(0.36, 0.86),
						col,
						Vector2(_rng.randf_range(0.22, 0.48), _rng.randf_range(0.24, 0.52)),
						_rng.randf_range(0.38, 0.72),
						_rng.randf_range(0.46, 0.70),
						_rng.randf_range(0.14, 0.26),
						_rng.randf_range(0.88, 1.34)
					)
			elif cname.begins_with("WaterfallCurtain"):
				var col := PALETTE_PALE_CYAN
				col.a = _rng.randf_range(0.10, 0.19)
				_push_world_orb(
					n3.global_position + Vector3(_rng.randf_range(-1.8, 1.8), _rng.randf_range(-1.8, 2.4), _rng.randf_range(-4.0, -2.6)),
					_rng.randf_range(0.46, 1.12),
					col,
					Vector2(_rng.randf_range(0.18, 0.42), _rng.randf_range(0.34, 0.76)),
					_rng.randf_range(0.34, 0.68),
					_rng.randf_range(0.48, 0.72),
					_rng.randf_range(0.14, 0.28),
					_rng.randf_range(0.86, 1.30)
				)

	# 3. Landmarks container (reflective canopy leaves, crystals, giant mushrooms, Memory Tree)
	var landmarks := scene_root.get_node_or_null("Landmarks")
	if landmarks != null:
		var tree_idx := 0
		for child in landmarks.get_children():
			if not (child is Node3D):
				continue
			var n3 := child as Node3D
			var cname := n3.name
			if cname.begins_with("CurvedTree") or cname.begins_with("AwakeningAncientTree") or cname.begins_with("HollowTree"):
				tree_idx += 1
				if tree_idx % 3 == 1 or cname.begins_with("AwakeningAncientTree"):
					var count_l := 2 if cname.begins_with("AwakeningAncientTree") else 1
					for j in range(count_l):
						var col := PALETTE_CHAMPAGNE if (j % 2 == 0) else PALETTE_HONEY_GOLD
						col.a = _rng.randf_range(0.09, 0.18)
						_push_world_orb(
							n3.global_position + Vector3(_rng.randf_range(-3.6, 3.6), _rng.randf_range(4.2, 9.2), _rng.randf_range(-5.2, -2.8)),
							_rng.randf_range(0.62, 1.55),
							col,
							Vector2(_rng.randf_range(0.18, 0.44), _rng.randf_range(0.16, 0.40)),
							_rng.randf_range(0.20, 0.44),
							_rng.randf_range(0.58, 0.80),
							_rng.randf_range(0.16, 0.30),
							_rng.randf_range(0.86, 1.30)
						)
			elif cname.begins_with("MagicCrystal") or cname.begins_with("GiantMushroom"):
				var col := PALETTE_PALE_CYAN if cname.begins_with("MagicCrystal") else PALETTE_CHAMPAGNE
				col.a = _rng.randf_range(0.09, 0.18)
				_push_world_orb(
					n3.global_position + Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(0.5, 2.6), _rng.randf_range(-4.0, -2.5)),
					_rng.randf_range(0.38, 0.96),
					col,
					Vector2(_rng.randf_range(0.18, 0.42), _rng.randf_range(0.22, 0.52)),
					_rng.randf_range(0.32, 0.68),
					_rng.randf_range(0.48, 0.72),
					_rng.randf_range(0.14, 0.26),
					_rng.randf_range(0.84, 1.28)
				)
			elif cname.begins_with("CrystalFormation"):
				var col := PALETTE_OPAL_BLOSSOM if (_rng.randf() < 0.5) else PALETTE_TURQUOISE
				col.a = _rng.randf_range(0.10, 0.20)
				_push_world_orb(
					n3.global_position + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-1.4, 2.0), _rng.randf_range(-4.4, -2.6)),
					_rng.randf_range(0.50, 1.35),
					col,
					Vector2(_rng.randf_range(0.22, 0.52), _rng.randf_range(0.26, 0.60)),
					_rng.randf_range(0.28, 0.58),
					_rng.randf_range(0.54, 0.80),
					_rng.randf_range(0.14, 0.30),
					_rng.randf_range(0.86, 1.34)
				)
			elif cname.begins_with("MemoryTreeLandmark"):
				for j in range(9):
					var col := PALETTE_HONEY_GOLD if (j % 3 == 0) else (PALETTE_CHAMPAGNE if (j % 3 == 1) else PALETTE_PALE_CYAN)
					col.a = _rng.randf_range(0.11, 0.22)
					_push_world_orb(
						n3.global_position + Vector3(_rng.randf_range(-34.0, 34.0), _rng.randf_range(-4.0, 44.0), _rng.randf_range(-5.2, -2.8)),
						_rng.randf_range(0.60, 1.85),
						col,
						Vector2(_rng.randf_range(0.28, 0.66), _rng.randf_range(0.32, 0.78)),
						_rng.randf_range(0.24, 0.50),
						_rng.randf_range(0.56, 0.82),
						_rng.randf_range(0.14, 0.30),
						_rng.randf_range(0.92, 1.40)
					)

	# 3B. Chapter 02 World container (~50% fewer world highlight discs so moonlit atmosphere stays calm)
	var ch2_world := scene_root.get_node_or_null("Chapter02World")
	if ch2_world != null:
		for reg in ch2_world.get_children():
			for child in reg.get_children():
				if not (child is Node3D):
					continue
				var n3 := child as Node3D
				var cname := n3.name
				if cname.begins_with("MemoryFragment") or child.is_in_group("memory_fragments"):
					for j in range(2):
						var col := PALETTE_CHAMPAGNE if (j == 0) else PALETTE_CELESTIAL_GOLD
						col.a = _rng.randf_range(0.11, 0.22)
						var z_off := _rng.randf_range(-4.0, -2.6)
						_push_world_orb(
							n3.global_position + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-0.8, 2.2), z_off),
							_rng.randf_range(0.50, 1.22),
							col,
							Vector2(_rng.randf_range(0.20, 0.45), _rng.randf_range(0.22, 0.50)),
							_rng.randf_range(0.28, 0.56),
							_rng.randf_range(0.58, 0.82),
							_rng.randf_range(0.14, 0.28),
							_rng.randf_range(0.90, 1.32)
						)
				elif child.is_in_group("ch2_memory_droplets"):
					for j in range(2):
						var col := PALETTE_CHAMPAGNE if j == 0 else NOCT_GLASS_CYAN
						col.a = _rng.randf_range(0.10, 0.20)
						_push_world_orb(
							n3.global_position + Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.2, 2.0), _rng.randf_range(-3.8, -2.6)),
							_rng.randf_range(0.40, 1.12),
							col,
							Vector2(_rng.randf_range(0.18, 0.42), _rng.randf_range(0.24, 0.60)),
							_rng.randf_range(0.32, 0.62),
							_rng.randf_range(0.54, 0.78),
							_rng.randf_range(0.14, 0.28),
							_rng.randf_range(0.88, 1.28)
						)
				elif cname.begins_with("Waterfall") or cname.begins_with("WaterPool") or cname.begins_with("DarkReflectiveLake"):
					var col := NOCT_GLASS_CYAN if (_rng.randf() < 0.5) else NOCT_SILVER
					col.a = _rng.randf_range(0.09, 0.18)
					_push_world_orb(
						n3.global_position + Vector3(_rng.randf_range(-2.4, 2.4), _rng.randf_range(-1.2, 2.4), _rng.randf_range(-4.4, -2.6)),
						_rng.randf_range(0.38, 1.08),
						col,
						Vector2(_rng.randf_range(0.16, 0.42), _rng.randf_range(0.28, 0.70)),
						_rng.randf_range(0.32, 0.66),
						_rng.randf_range(0.50, 0.76),
						_rng.randf_range(0.14, 0.28),
						_rng.randf_range(0.84, 1.26)
					)
				elif cname.begins_with("Sanctuary") or cname.begins_with("AbilityShrine"):
					var col := PALETTE_CHAMPAGNE
					col.a = _rng.randf_range(0.10, 0.18)
					_push_world_orb(
						n3.global_position + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(0.6, 2.8), _rng.randf_range(-4.2, -2.6)),
						_rng.randf_range(0.52, 1.20),
						col,
						Vector2(_rng.randf_range(0.20, 0.44), _rng.randf_range(0.24, 0.54)),
						_rng.randf_range(0.26, 0.52),
						_rng.randf_range(0.58, 0.80),
						_rng.randf_range(0.14, 0.28),
						_rng.randf_range(0.86, 1.28)
					)

	# 4. Compact scenes (such as TitleScreen)
	if _mid_orbs.is_empty():
		for child in scene_root.get_children():
			if not (child is Node3D):
				continue
			var n3 := child as Node3D
			var cname := n3.name
			if cname.begins_with("GodRay") or cname.begins_with("Sanctuary") or cname.begins_with("GiantTreeCanopy"):
				var is_canopy := cname.begins_with("GiantTreeCanopy")
				var count_t := 4 if is_canopy else 2
				for j in range(count_t):
					var col := PALETTE_HONEY_GOLD if (j % 3 == 0) else (PALETTE_SUNLIGHT_GOLD if (j % 3 == 1) else PALETTE_CHAMPAGNE)
					col.a = _rng.randf_range(0.12, 0.24)
					var y_off := _rng.randf_range(2.6, 7.6) if is_canopy else _rng.randf_range(-2.4, 3.8)
					_push_world_orb(
						n3.global_position + Vector3(_rng.randf_range(-3.4, 3.4), y_off, _rng.randf_range(-4.8, -2.5)),
						_rng.randf_range(0.60, 1.65),
						col,
						Vector2(_rng.randf_range(0.22, 0.52), _rng.randf_range(0.22, 0.58)),
						_rng.randf_range(0.26, 0.56),
						_rng.randf_range(0.54, 0.78),
						_rng.randf_range(0.16, 0.30),
						_rng.randf_range(0.95, 1.42)
					)
			elif cname.begins_with("Waterfall"):
				for j in range(3):
					var col := PALETTE_TURQUOISE if (j % 2 == 0) else PALETTE_PALE_CYAN
					col.a = _rng.randf_range(0.12, 0.22)
					_push_world_orb(
						n3.global_position + Vector3(_rng.randf_range(-2.4, 2.4), _rng.randf_range(-2.8, 3.6), _rng.randf_range(-6.8, -3.2)),
						_rng.randf_range(0.42, 1.20),
						col,
						Vector2(_rng.randf_range(0.18, 0.45), _rng.randf_range(0.32, 0.74)),
						_rng.randf_range(0.32, 0.66),
						_rng.randf_range(0.48, 0.72),
						_rng.randf_range(0.14, 0.28),
						_rng.randf_range(0.92, 1.38)
					)
			elif cname == "GoldenFireflies":
				var ff_children := n3.get_children()
				var step := maxi(1, int(ff_children.size() / 5))
				for idx in range(0, ff_children.size(), step):
					var fc := ff_children[idx] as Node3D
					if fc == null or fc.name.begins_with("Title"):
						continue
					var col := PALETTE_CHAMPAGNE if (idx % 2 == 0) else PALETTE_SUNLIGHT_GOLD
					col.a = _rng.randf_range(0.12, 0.22)
					var z_push := -3.2 if (idx % 3 != 0) else 3.1
					_push_world_orb(
						Vector3(fc.global_position.x, fc.global_position.y, z_push),
						_rng.randf_range(0.40, 1.02),
						col,
						Vector2(_rng.randf_range(0.24, 0.56), _rng.randf_range(0.22, 0.52)),
						_rng.randf_range(0.35, 0.72),
						_rng.randf_range(0.50, 0.74),
						_rng.randf_range(0.14, 0.28),
						_rng.randf_range(0.92, 1.38)
					)

	if _mid_orbs.is_empty():
		return

	if _mm_mid_highlights != null and is_instance_valid(_mm_mid_highlights):
		_mm_mid_highlights.queue_free()

	var mid_pack := _create_bokeh_multimesh("BokehPlane_WorldHighlights", _mid_orbs.size(), 0.0, -3, 0.86, 0.98, 0.28, 0.24, 0.44)
	_mm_mid_highlights = mid_pack["node"]
	_mat_mid = mid_pack["mat"]

	# Initialize static transform, color & custom optical attributes once
	var mm := _mm_mid_highlights.multimesh
	for i in range(_mid_orbs.size()):
		var orb: Dictionary = _mid_orbs[i]
		var wp: Vector3 = orb["world_pos"]
		var sz: float = float(orb["size"])
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sz, sz, 1.0)), wp))
		mm.set_instance_color(i, orb["color"])
		mm.set_instance_custom_data(i, Color(
			float(orb["softness"]),
			float(orb["phase"]),
			float(orb["ring_bias"]),
			float(orb["brightness"])
		))


func update_bokeh(
	cam_pos: Vector3,
	ortho_size: float,
	dt: float,
	is_resting: bool = false,
	is_dodging: bool = false,
	focus_depth_boost: float = 0.0,
	focus_plane_offset: float = 0.0
) -> void:
	_elapsed += dt
	var cam_vel := Vector3.ZERO
	if dt > 0.0001:
		cam_vel = (cam_pos - _prev_cam_pos) / dt
	_prev_cam_pos = cam_pos
	var speed_mag := clampf(Vector2(cam_vel.x, cam_vel.y).length() * 0.08, 0.0, 1.0)
	_cam_speed_smooth = lerpf(_cam_speed_smooth, speed_mag, minf(1.0, dt * 4.5) if dt > 0.0 else 1.0)

	# Depth-aware focus transitions:
	var zoom_shallow := clampf((13.5 - ortho_size) / 7.5, 0.0, 1.0)
	var wide_clarity := clampf((ortho_size - 13.5) / 5.0, 0.0, 1.0)
	var state_boost := 0.35 if is_resting else (0.25 if is_dodging else 0.0)
	var target_boost := clampf(maxf(state_boost, focus_depth_boost) + zoom_shallow * 0.28 - wide_clarity * 0.16, -0.18, 0.72)
	_focus_boost = lerpf(_focus_boost, target_boost, minf(1.0, dt * 2.8) if dt > 0.0 else 1.0)

	var zoom_scale := ortho_size / 13.5
	var has_lumi := _lumi != null and is_instance_valid(_lumi) and _lumi.is_inside_tree()
	var lumi_rel := Vector2.ZERO
	if has_lumi:
		var lp := _lumi.global_position
		lumi_rel = Vector2(lp.x - cam_pos.x, lp.y - cam_pos.y)

	# Update camera-following heavenly golden canopy shafts with gentle parallax & breathing
	for sh in _ambient_shafts:
		var snode: MeshInstance3D = sh["node"]
		if not is_instance_valid(snode) or not snode.visible:
			continue
		var off: Vector3 = sh["offset"]
		var pr: float = float(sh["parallax"])
		var ph: float = float(sh["phase"])
		var wrap_w := 28.0 * zoom_scale
		var px := fposmod(off.x - cam_pos.x * pr + wrap_w * 0.5, wrap_w) - wrap_w * 0.5
		snode.position = Vector3(
			cam_pos.x + px + sin(_elapsed * 0.22 + ph) * 0.65,
			cam_pos.y + off.y * zoom_scale,
			off.z
		)
		snode.scale = Vector3.ONE * zoom_scale

	# Update depth-dependent parallax bokeh planes (keeping Lumi, enemies & platforms completely unobstructed)
	_update_parallax_plane(_mm_far, _mat_far, _far_orbs, cam_pos, 0.18, zoom_scale, 0.35, has_lumi, lumi_rel)
	_update_parallax_plane(_mm_bg, _mat_bg, _bg_orbs, cam_pos, 0.44, zoom_scale, 0.12, has_lumi, lumi_rel)
	if _mm_mid_fg != null and _mm_mid_fg.visible:
		_update_parallax_plane(_mm_mid_fg, _mat_mid_fg, _mid_fg_orbs, cam_pos, 1.16, zoom_scale, 0.0, has_lumi, lumi_rel)
	_update_parallax_plane(_mm_fg, _mat_fg, _fg_orbs, cam_pos, 1.36, zoom_scale, 0.0, has_lumi, lumi_rel)

	# Update nearby world-anchored environmental highlight bokeh (frustum-culled for 60 FPS across all regions)
	if _mm_mid_highlights != null and _mm_mid_highlights.multimesh != null:
		var mm := _mm_mid_highlights.multimesh
		if _mat_mid != null:
			_mat_mid.set_shader_parameter("camera_shimmer", _cam_speed_smooth)
		var vis_count := mm.visible_instance_count
		if vis_count < 0:
			vis_count = _mid_orbs.size()
		var active_half_x := 28.0 * maxf(zoom_scale, 1.0)
		var active_half_y := 18.0 * maxf(zoom_scale, 1.0)
		var lumi_world := _lumi.global_position if has_lumi else Vector3(99999.0, 99999.0, 0.0)
		for i in range(mini(vis_count, _mid_orbs.size())):
			var orb: Dictionary = _mid_orbs[i]
			var wp: Vector3 = orb["world_pos"]
			if absf(wp.x - cam_pos.x) > active_half_x or absf(wp.y - cam_pos.y) > active_half_y:
				continue
			var ph: float = float(orb["phase"])
			var spd: float = float(orb["drift_spd"])
			var amp: Vector2 = orb["drift_amp"]
			var pos := Vector3(
				wp.x + sin(_elapsed * spd + ph) * amp.x,
				wp.y + cos(_elapsed * spd * 0.85 + ph * 1.3) * amp.y,
				minf(wp.z, -3.2)
			)
			var sz := float(orb["size"]) * (0.94 + 0.06 * sin(_elapsed * 0.9 + ph)) * (1.0 + _focus_boost * 0.14)
			var xform := Transform3D(Basis.from_scale(Vector3(sz, sz, 1.0)), pos)
			mm.set_instance_transform(i, xform)
			var col: Color = orb["color"]
			if has_lumi:
				var d_lumi := Vector2(pos.x - lumi_world.x, pos.y - lumi_world.y).length()
				col.a *= smoothstep(1.8, 4.6, d_lumi)
			mm.set_instance_color(i, col)


func _update_parallax_plane(
	mmi: MultiMeshInstance3D,
	mat: ShaderMaterial,
	orbs: Array[Dictionary],
	cam_pos: Vector3,
	parallax_ratio: float,
	zoom_scale: float,
	center_min_alpha: float,
	has_lumi: bool,
	lumi_rel: Vector2
) -> void:
	if mmi == null or mmi.multimesh == null:
		return
	mmi.position.x = cam_pos.x
	mmi.position.y = cam_pos.y
	if mat != null:
		mat.set_shader_parameter("camera_shimmer", _cam_speed_smooth)

	var mm := mmi.multimesh
	var vis_count := mm.visible_instance_count
	if vis_count < 0:
		vis_count = orbs.size()

	var half_w := 12.2 * zoom_scale
	var is_foreground := center_min_alpha <= 0.01
	for i in range(mini(vis_count, orbs.size())):
		var orb: Dictionary = orbs[i]
		var wrap_x: float = float(orb["wrap_x"])
		var wrap_y: float = float(orb["wrap_y"])
		var ph: float = float(orb["phase"])

		var raw_x := float(orb["base_x"]) + _elapsed * float(orb["drift_x"]) - cam_pos.x * parallax_ratio
		var lx := fposmod(raw_x + wrap_x * 0.5, wrap_x) - wrap_x * 0.5
		lx += sin(_elapsed * float(orb["sway_spd"]) + ph) * float(orb["sway_amp"])

		var raw_y := float(orb["base_y"]) + _elapsed * float(orb["drift_y"]) - cam_pos.y * parallax_ratio * 0.48
		var ly := fposmod(raw_y + wrap_y * 0.5, wrap_y) - wrap_y * 0.5
		ly += cos(_elapsed * float(orb["sway_spd"]) * 0.8 + ph) * float(orb["sway_amp"]) * 0.55

		var sz := float(orb["size"]) * zoom_scale * (1.0 + _focus_boost * 0.18)
		var xform := Transform3D(Basis.from_scale(Vector3(sz, sz, 1.0)), Vector3(lx, ly, float(orb["z_off"])))
		mm.set_instance_transform(i, xform)

		var col: Color = orb["color"]
		# Keep large bokeh highlights away from Lumi, enemies, platforms & central gameplay corridor
		var dist_center := Vector2(lx / maxf(half_w, 1.0), ly / maxf(half_w * 0.56, 1.0)).length()
		var inner_r := 0.48 if is_foreground else 0.30
		var outer_r := 0.90 if is_foreground else 0.82
		var edge_factor := lerpf(center_min_alpha, 1.0, smoothstep(inner_r, outer_r, dist_center))
		if has_lumi:
			var dist_lumi := Vector2(lx - lumi_rel.x, ly - lumi_rel.y).length()
			var lumi_clear := smoothstep(2.4 * zoom_scale, 5.4 * zoom_scale, dist_lumi)
			edge_factor *= lerpf(center_min_alpha, 1.0, lumi_clear)
		col.a *= edge_factor
		mm.set_instance_color(i, col)
		mm.set_instance_custom_data(i, Color(
			clampf(float(orb["softness"]) + _focus_boost * 0.05, 0.18, 0.96),
			ph,
			float(orb["ring_bias"]),
			float(orb["brightness"]) * (1.0 + _focus_boost * 0.10)
		))
