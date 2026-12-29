extends Node3D
## Cinematic Main Menu for Echoes of Silence (Section 25).
## Live 3D scene: Lumi sitting peacefully beneath a giant ancient tree, her white hair
## swaying in the forest breeze, a luminous waterfall flowing in the distance,
## golden fireflies floating around her, and soft cinematic bokeh in the foreground.
## Minimal Persian RTL menu with Vazirmatn/Persian typography and animated Memory Journal.

var _time: float = 0.0
var _world_env: WorldEnvironment
var _lumi_preview: Node3D
var _lumi_avatar: Node3D
var _cam: Camera3D
var _bokeh_system: Node3D
var _living_forest: Node3D
var _fg_frame: MeshInstance3D
var _mm_title_fireflies: MultiMeshInstance3D
var _mm_title_firefly_halos: MultiMeshInstance3D
var _fireflies: Array[Dictionary] = []

# Section 12: Five-band Atmospheric Depth layers for the Title Screen
var _depth_root: Node3D
var _title_sky_mat: ShaderMaterial
var _title_depth_layers: Array[Dictionary] = []
var _title_fg_fronds: Array[Dictionary] = []

var _continue_btn: Button
var _chapter_select_btn: Button
var _ch3_btn: Button
var _unlock_badge: Label
var _memory_journal: Control
var _chapter_select_overlay: Control
var _chapter_select_list: VBoxContainer
var _settings_overlay: Control
var _about_overlay: Control
var _ch3_notice_overlay: Control
var _quality_val_btn: Button
var _audio_val_btn: Button
var _master_vol_btn: Button
var _music_vol_btn: Button
var _sfx_vol_btn: Button
var _fullscreen_val_btn: Button
var _title_float_holder: Control
var _persian_title_main: Label
var _persian_title_glow: Label
var _chapter_title_lbl: Label
var _gold_line: ColorRect
var _menu_buttons: Array[Button] = []
var _menu_particles: UIGoldParticles
var _title_base_y: float = 0.0
var _title_base_y_captured: bool = false
var _ch2_theme_applied: bool = false

var _bokeh_script: Script = preload("res://scripts/cinematic_bokeh_system.gd")
var _living_forest_script: Script = preload("res://scripts/living_forest_simulation.gd")
var _journal_scene: PackedScene = preload("res://scenes/memory_journal.tscn")
var _contact_shadow_script: Script = preload("res://scripts/contact_shadow.gd")

var _sky_shader: Shader = preload("res://assets/shaders/sky_gradient.gdshader")
var _depth_shader: Shader = preload("res://assets/shaders/depth_layer.gdshader")
var _mist_shader: Shader = preload("res://assets/shaders/forest_mist.gdshader")
var _tex_mountains: Texture2D = preload("res://assets/textures/layer_02_mountains.png")
var _tex_distant_forest: Texture2D = preload("res://assets/textures/layer_03_distant_forest.png")
var _tex_bg_trees: Texture2D = preload("res://assets/textures/bg_trees_mid.png")
var _tex_fg_frame: Texture2D = preload("res://assets/textures/fg_foliage.png")
var _tex_fg_roots: Texture2D = preload("res://assets/textures/layer_11_fg_roots.png")
var _tex_fg_frond: Texture2D = preload("res://assets/textures/layer_12_fg_frond.png")


func _ready() -> void:
	UIThemeHelper.preload_fonts()
	PillowfortGamepad.clear_controls()
	GameState.stop_auto_save()
	AudioManager.restore_normal_audio(1.2)
	_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	CinematicPostProcess.apply_environment(_world_env, GameState.quality_level, 17.4, 45.0)
	_cam = get_node_or_null("Camera3D")
	_lumi_preview = get_node_or_null("LumiPreview")
	if _lumi_preview != null:
		_lumi_avatar = _lumi_preview.get_node_or_null("LumiAvatar")
		if _lumi_avatar != null:
			_lumi_avatar.rotation.y = 0.36
			if _lumi_avatar.has_method("set_awakening_phase"):
				_lumi_avatar.call("set_awakening_phase", "open_eyes")
		if _lumi_preview.get_node_or_null("ContactShadow") == null:
			var cs := MeshInstance3D.new()
			cs.name = "ContactShadow"
			cs.set_script(_contact_shadow_script)
			cs.set("base_radius", 0.66)
			cs.set("max_opacity", 0.52)
			_lumi_preview.add_child(cs)

	_build_title_depth_bands()
	_spawn_golden_fireflies()

	_bokeh_system = Node3D.new()
	_bokeh_system.name = "CinematicBokeh"
	_bokeh_system.set_script(_bokeh_script)
	add_child(_bokeh_system)
	if _bokeh_system.has_method("setup"):
		_bokeh_system.call("setup", _cam, self)
		if _bokeh_system.has_method("set_quality"):
			_bokeh_system.call("set_quality", GameState.quality_level)

	# Full Section 04 Living Forest Movement on the Title Screen:
	# swaying ferns, gently moving moss strands, falling golden leaves, drifting flower petals,
	# tiny falling water droplets, floating forest dust, and small sunlit insects.
	_living_forest = Node3D.new()
	_living_forest.name = "LivingForest"
	_living_forest.set_script(_living_forest_script)
	add_child(_living_forest)
	if _living_forest.has_method("setup_title_screen"):
		_living_forest.call("setup_title_screen", _cam, self)

	if not PerfManager.performance_profile_changed.is_connected(_on_performance_profile_changed):
		PerfManager.performance_profile_changed.connect(_on_performance_profile_changed)
	if not GameState.save_loaded.is_connected(_on_save_loaded):
		GameState.save_loaded.connect(_on_save_loaded)
	_apply_title_quality()
	_build_ui()


func _exit_tree() -> void:
	if PerfManager != null and PerfManager.performance_profile_changed.is_connected(_on_performance_profile_changed):
		PerfManager.performance_profile_changed.disconnect(_on_performance_profile_changed)
	if GameState != null and GameState.save_loaded.is_connected(_on_save_loaded):
		GameState.save_loaded.disconnect(_on_save_loaded)


func _on_performance_profile_changed(_eff_tier: int, _sec_scale: float, _shadow_tier: int, _half_res: bool) -> void:
	if not is_inside_tree():
		return
	_apply_title_quality()


func _apply_title_quality() -> void:
	PerfManager.apply_to_scene(self, _world_env, 17.4, 45.0)
	var eff_tier := PerfManager.get_effective_quality_tier()
	_apply_title_depth_quality(eff_tier)
	if _bokeh_system != null and _bokeh_system.has_method("set_quality"):
		_bokeh_system.call("set_quality", eff_tier)
	if _living_forest != null and _living_forest.has_method("set_quality"):
		_living_forest.call("set_quality", eff_tier)
	var ff_ratio := clampf((1.0 if eff_tier == 2 else (0.78 if eff_tier == 1 else 0.56)) * clampf(PerfManager.get_secondary_effect_scale() + 0.16, 0.55, 1.0), 0.45, 1.0)
	var ff_vis := maxi(14, int(round(float(_fireflies.size()) * ff_ratio)))
	if _mm_title_fireflies != null and _mm_title_fireflies.multimesh != null:
		_mm_title_fireflies.multimesh.visible_instance_count = ff_vis
	if _mm_title_firefly_halos != null and _mm_title_firefly_halos.multimesh != null:
		_mm_title_firefly_halos.multimesh.visible_instance_count = ff_vis


func _make_title_depth_mat(
	tex: Texture2D,
	tint: Color,
	fog_col: Color,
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
	mat.set_shader_parameter("fog_color", fog_col)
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


func _add_title_quad(parent_node: Node3D, quad_name: String, quad_size: Vector2, local_pos: Vector3, mat: Material) -> MeshInstance3D:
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


func _build_title_depth_bands() -> void:
	# Hide legacy flat FarBackdrop quad so the 5-band atmospheric depth stack renders cleanly
	var old_bg := get_node_or_null("FarBackdrop") as MeshInstance3D
	if old_bg != null:
		old_bg.visible = false

	_depth_root = Node3D.new()
	_depth_root.name = "AtmosphericDepthBands"
	add_child(_depth_root)
	_title_depth_layers.clear()
	_title_fg_fronds.clear()

	var fog_col := Color(0.06, 0.27, 0.33, 1.0)
	var warm_mist := Color(0.95, 0.80, 0.45, 1.0)

	# === BAND 5: EXTREME BACKGROUND (z = -25.0..-20.5) ===
	_title_sky_mat = ShaderMaterial.new()
	_title_sky_mat.shader = _sky_shader
	_title_sky_mat.render_priority = -20
	_title_sky_mat.set_shader_parameter("zenith_color", Color(0.014, 0.082, 0.125))
	_title_sky_mat.set_shader_parameter("mid_sky_color", Color(0.062, 0.28, 0.34))
	_title_sky_mat.set_shader_parameter("horizon_color", Color(0.22, 0.64, 0.60))
	_title_sky_mat.set_shader_parameter("sun_glow_color", Color(1.00, 0.84, 0.44))
	_title_sky_mat.set_shader_parameter("altitude_factor", 0.28)
	var sky_quad := _add_title_quad(_depth_root, "ExtremeBg_SkyGradient", Vector2(46.0, 28.0), Vector3(0.0, 1.6, -25.0), _title_sky_mat)
	_title_depth_layers.append({"node": sky_quad, "base_pos": sky_quad.position, "ratio": 0.04, "mat": _title_sky_mat, "base_blur": 0.0, "is_sky": true})

	var mt_mat := _make_title_depth_mat(_tex_mountains, Color(0.56, 0.86, 0.90, 0.90), fog_col, 0.66, 0.74, 0.46, 0.0062, 1.25, 0.0, 0.5, -18)
	mt_mat.set_shader_parameter("warm_mist_color", warm_mist)
	mt_mat.set_shader_parameter("warm_mist_strength", 0.46)
	mt_mat.set_shader_parameter("warm_mist_height", 0.50)
	var mt_quad := _add_title_quad(_depth_root, "ExtremeBg_Mountains", Vector2(44.0, 22.0), Vector3(0.0, 2.4, -20.5), mt_mat)
	_title_depth_layers.append({"node": mt_quad, "base_pos": mt_quad.position, "ratio": 0.10, "mat": mt_mat, "base_blur": 0.0062})

	# === BAND 4: BACKGROUND (z = -15.5..-12.6) ===
	var bg_sil_mat := _make_title_depth_mat(_tex_distant_forest, Color(0.46, 0.86, 0.88, 0.90), fog_col, 0.50, 0.56, 0.60, 0.0044, 1.30, 0.0014, 0.34, -15)
	bg_sil_mat.set_shader_parameter("sway_phase", 1.35)
	bg_sil_mat.set_shader_parameter("warm_mist_color", warm_mist)
	bg_sil_mat.set_shader_parameter("warm_mist_strength", 0.44)
	bg_sil_mat.set_shader_parameter("warm_mist_height", 0.46)
	var bg_sil_quad := _add_title_quad(_depth_root, "Bg_TurquoiseSilhouettes", Vector2(42.0, 20.0), Vector3(0.4, 0.2, -15.5), bg_sil_mat)
	_title_depth_layers.append({"node": bg_sil_quad, "base_pos": bg_sil_quad.position, "ratio": 0.20, "mat": bg_sil_mat, "base_blur": 0.0044})

	var mist_mat := ShaderMaterial.new()
	mist_mat.shader = _mist_shader
	mist_mat.render_priority = -12
	mist_mat.set_shader_parameter("mist_color", Color(0.14, 0.56, 0.62, 1.0))
	mist_mat.set_shader_parameter("warm_gold_color", Color(0.97, 0.83, 0.48, 1.0))
	mist_mat.set_shader_parameter("gold_mix", 0.50)
	mist_mat.set_shader_parameter("drift_speed", 0.12)
	mist_mat.set_shader_parameter("density", 0.26)
	var mist_quad := _add_title_quad(_depth_root, "Bg_GoldenTurquoiseMist", Vector2(40.0, 18.0), Vector3(0.0, 1.4, -12.6), mist_mat)
	_title_depth_layers.append({"node": mist_quad, "base_pos": mist_quad.position, "ratio": 0.32, "mat": mist_mat, "base_blur": 0.0})

	# === BAND 3: MIDGROUND (z = -9.6) ===
	# Enormous ancient trees illuminated by scattered golden sunlight behind the waterfall & hero tree
	var mid_trees_mat := _make_title_depth_mat(_tex_bg_trees, Color(0.60, 0.86, 0.80, 0.92), fog_col, 0.22, 0.20, 0.88, 0.0018, 1.35, 0.0026, 0.62, -9)
	mid_trees_mat.set_shader_parameter("sway_phase", 3.92)
	mid_trees_mat.set_shader_parameter("sunlight_color", Color(1.00, 0.86, 0.48))
	mid_trees_mat.set_shader_parameter("sunlight_strength", 0.48)
	mid_trees_mat.set_shader_parameter("sunlight_scale", 3.4)
	var mid_trees_quad := _add_title_quad(_depth_root, "Midground_SunlitAncientTrees", Vector2(38.0, 19.5), Vector3(1.2, 1.0, -9.6), mid_trees_mat)
	_title_depth_layers.append({"node": mid_trees_quad, "base_pos": mid_trees_quad.position, "ratio": 0.52, "mat": mid_trees_mat, "base_blur": 0.0018})

	# === BAND 1: FOREGROUND (z = +6.2..+7.4) ===
	# Upgrade ForegroundFrame to rich dark emerald/obsidian optical DoF framing with center clearance
	_fg_frame = get_node_or_null("ForegroundFrame") as MeshInstance3D
	if _fg_frame != null:
		var fg_mat := _make_title_depth_mat(_tex_fg_frame, Color(0.018, 0.070, 0.072, 0.76), fog_col, 0.01, 0.14, 1.20, 0.0105, 1.0, 0.0052, 0.84, 11)
		fg_mat.set_shader_parameter("sway_phase", 7.15)
		fg_mat.set_shader_parameter("center_clear_radius", 0.60)
		fg_mat.set_shader_parameter("center_clear_softness", 0.28)
		fg_mat.set_shader_parameter("center_clear_strength", 0.90)
		fg_mat.set_shader_parameter("rim_tint", Color(0.14, 0.38, 0.36))
		fg_mat.set_shader_parameter("rim_strength", 0.12)
		_fg_frame.material_override = fg_mat
		_title_depth_layers.append({"node": _fg_frame, "base_pos": _fg_frame.position, "ratio": 1.24, "mat": fg_mat, "base_blur": 0.0105, "is_fg_frame": true})

	# Softly defocused dark emerald/obsidian ferns & hanging roots framing the camera corners
	var corner_specs := [
		{"name": "FgCorner_BottomLeft", "tex": _tex_fg_frond, "pos": Vector3(-10.2, -3.9, 6.9), "size": Vector2(5.2, 8.8), "flip_x": false, "flip_y": false, "blur": 0.0128, "phase": 1.2},
		{"name": "FgCorner_BottomRight", "tex": _tex_fg_frond, "pos": Vector3(10.6, -4.1, 7.1), "size": Vector2(4.8, 8.2), "flip_x": true, "flip_y": false, "blur": 0.0138, "phase": 3.4},
		{"name": "FgCorner_TopRight", "tex": _tex_fg_frond, "pos": Vector3(10.8, 6.4, 6.7), "size": Vector2(5.0, 7.2), "flip_x": true, "flip_y": true, "blur": 0.0124, "phase": 5.6},
	]
	for spec in corner_specs:
		var cmat := _make_title_depth_mat(
			spec["tex"],
			Color(0.014, 0.058, 0.062, 0.84),
			fog_col,
			0.01,
			0.14,
			1.22,
			float(spec["blur"]),
			1.0,
			0.011,
			1.18,
			12
		)
		cmat.set_shader_parameter("sway_phase", float(spec["phase"]))
		cmat.set_shader_parameter("edge_softness", 0.20)
		cmat.set_shader_parameter("rim_tint", Color(0.14, 0.40, 0.36))
		cmat.set_shader_parameter("rim_strength", 0.14)
		var q := _add_title_quad(_depth_root, str(spec["name"]), spec["size"], spec["pos"], cmat)
		if bool(spec["flip_x"]):
			q.scale.x = -1.0
		if bool(spec["flip_y"]):
			q.scale.y = -1.0
		_title_fg_fronds.append({
			"node": q,
			"base_pos": spec["pos"],
			"mat": cmat,
			"base_blur": float(spec["blur"]),
			"phase": float(spec["phase"]),
		})


func _apply_title_depth_quality(tier: int) -> void:
	var blur_scale := 1.0 if tier == 2 else (0.78 if tier == 1 else 0.50)
	for entry in _title_depth_layers:
		var b: float = float(entry.get("base_blur", 0.0))
		if b > 0.0:
			var m: ShaderMaterial = entry["mat"]
			m.set_shader_parameter("blur_radius", b * blur_scale)
	for entry in _title_fg_fronds:
		var m: ShaderMaterial = entry["mat"]
		m.set_shader_parameter("blur_radius", float(entry["base_blur"]) * blur_scale)


func _spawn_golden_fireflies() -> void:
	var holder := Node3D.new()
	holder.name = "GoldenFireflies"
	add_child(holder)

	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.055
	core_mesh.height = 0.11
	core_mesh.radial_segments = 6
	core_mesh.rings = 4
	var core_mat := StandardMaterial3D.new()
	core_mat.vertex_color_use_as_albedo = true
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.albedo_color = Color(1.000, 0.984, 0.910, 0.95)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.000, 0.920, 0.680)
	core_mat.emission_energy_multiplier = 2.6
	core_mesh.material = core_mat

	var ff_count := 32
	var core_mm := MultiMesh.new()
	core_mm.transform_format = MultiMesh.TRANSFORM_3D
	core_mm.use_colors = true
	core_mm.mesh = core_mesh
	core_mm.instance_count = ff_count

	_mm_title_fireflies = MultiMeshInstance3D.new()
	_mm_title_fireflies.name = "TitleFireflyCores"
	_mm_title_fireflies.multimesh = core_mm
	_mm_title_fireflies.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mm_title_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm_title_fireflies.extra_cull_margin = 16.0
	holder.add_child(_mm_title_fireflies)

	# Section 06 + 13: Single-draw-call GPU-instanced Multilayered Golden Halos
	var halo_sh: Shader = load("res://assets/shaders/golden_halo.gdshader") if ResourceLoader.exists("res://assets/shaders/golden_halo.gdshader") else null
	if halo_sh != null:
		var halo_quad := QuadMesh.new()
		halo_quad.size = Vector2(2.85, 2.85)
		var shared_hmat := ShaderMaterial.new()
		shared_hmat.shader = halo_sh
		shared_hmat.render_priority = 4
		shared_hmat.set_shader_parameter("layer_index", 4)
		shared_hmat.set_shader_parameter("intensity", 0.46)
		shared_hmat.set_shader_parameter("pulse_speed", 1.55)
		shared_hmat.set_shader_parameter("pulse_amount", 0.14)
		shared_hmat.set_shader_parameter("use_instance_custom", 1.0)
		halo_quad.material = shared_hmat

		var halo_mm := MultiMesh.new()
		halo_mm.transform_format = MultiMesh.TRANSFORM_3D
		halo_mm.use_colors = true
		halo_mm.use_custom_data = true
		halo_mm.mesh = halo_quad
		halo_mm.instance_count = ff_count

		_mm_title_firefly_halos = MultiMeshInstance3D.new()
		_mm_title_firefly_halos.name = "TitleFireflyHalos"
		_mm_title_firefly_halos.multimesh = halo_mm
		_mm_title_firefly_halos.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_mm_title_firefly_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mm_title_firefly_halos.extra_cull_margin = 18.0
		holder.add_child(_mm_title_firefly_halos)

	var rng := RandomNumberGenerator.new()
	rng.seed = 25012026
	var origin := _lumi_preview.position if _lumi_preview != null else Vector3(-4.45, -1.78, 0.65)

	_fireflies.clear()
	for i in range(ff_count):
		var base_pos := Vector3(
			origin.x + rng.randf_range(-3.4, 5.4),
			origin.y + rng.randf_range(0.25, 5.0),
			origin.z + rng.randf_range(-1.8, 1.8)
		)
		var sc := rng.randf_range(0.68, 1.38)
		var ph := rng.randf_range(0.0, TAU)
		_fireflies.append({
			"base": base_pos,
			"scale": sc,
			"phase": ph,
			"speed": rng.randf_range(0.45, 1.15),
			"amp": Vector3(rng.randf_range(0.28, 0.85), rng.randf_range(0.22, 0.68), rng.randf_range(0.15, 0.45)),
		})
		var xform := Transform3D(Basis.from_scale(Vector3.ONE * sc), base_pos)
		core_mm.set_instance_transform(i, xform)
		core_mm.set_instance_color(i, Color(1.0, 0.96, 0.82, 0.92))
		if _mm_title_firefly_halos != null and _mm_title_firefly_halos.multimesh != null:
			_mm_title_firefly_halos.multimesh.set_instance_transform(i, xform)
			_mm_title_firefly_halos.multimesh.set_instance_color(i, Color(1.0, 0.91, 0.58, 0.92))
			_mm_title_firefly_halos.multimesh.set_instance_custom_data(i, Color(0.95, ph, 1.0, 1.0))

	# Section 06: Three 5-layer GoldenHalo3D hubs (upper firefly cluster, canopy light gap, waterfall sun crown)
	# Positioned to cast warm golden environmental bounce on tree bark, leaves, moss & Lumi's hair/dress edges
	# without ever covering or washing out Lumi's face.
	var hero_hubs := [
		{"name": "TitleFireflyClusterHalo", "pos": origin + Vector3(0.95, 2.95, -1.25), "radius": 1.55, "intensity": 0.64, "env_light": true, "env_energy": 1.20, "env_range": 13.0},
		{"name": "TitleCanopyCrownHalo", "pos": Vector3(-2.6, 5.8, -2.5), "radius": 2.25, "intensity": 0.72, "env_light": true, "env_energy": 1.05, "env_range": 15.0},
		{"name": "TitleWaterfallSunHalo", "pos": Vector3(4.2, 4.9, -5.2), "radius": 2.05, "intensity": 0.66, "env_light": false, "env_energy": 0.0, "env_range": 10.0},
	]
	for hub in hero_hubs:
		var gh := GoldenHalo3D.new()
		gh.name = str(hub["name"])
		gh.position = hub["pos"]
		holder.add_child(gh)
		gh.setup({
			"base_radius": float(hub["radius"]),
			"base_intensity": float(hub["intensity"]),
			"enable_env_light": bool(hub["env_light"]),
			"env_light_energy": float(hub["env_energy"]),
			"env_light_range": float(hub["env_range"]),
			"env_light_attenuation": 1.60,
			"pulse_speed": 0.88,
		})


func _build_ui() -> void:
	var touch := DisplayServer.is_touchscreen_available()
	var font_display_bold := UIThemeHelper.get_display_bold()
	var font_sahel_bold := UIThemeHelper.get_sahel_bold()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	# Localized right-side dark gradient scrim so typography stays crisp against bright bokeh & waterfall
	# while keeping Lumi beneath the ancient tree on the left completely luminous and unobstructed.
	var scrim := UIThemeHelper.make_localized_gradient_rect(
		Vector2(0.0, 0.5),
		Vector2(1.0, 0.5),
		PackedColorArray([
			Color(0.004, 0.022, 0.032, 0.0),
			Color(0.004, 0.022, 0.032, 0.06),
			Color(0.005, 0.024, 0.036, 0.42),
			Color(0.005, 0.024, 0.036, 0.66),
		]),
		PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
	)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(scrim)

	# Floating golden particles around the hovered/selected Sahel menu option
	_menu_particles = UIGoldParticles.new()
	layer.add_child(_menu_particles)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 62)
	margin.add_theme_constant_override("margin_top", 38)
	margin.add_theme_constant_override("margin_bottom", 34)
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(margin)

	var layout := Control.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_child(layout)

	# Right-aligned minimal cinematic title + RTL Persian menu column
	var right_anchor := Control.new()
	right_anchor.layout_direction = Control.LAYOUT_DIRECTION_LTR
	right_anchor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right_anchor.mouse_filter = Control.MOUSE_FILTER_PASS
	layout.add_child(right_anchor)

	var menu_col := VBoxContainer.new()
	menu_col.layout_direction = Control.LAYOUT_DIRECTION_LTR
	menu_col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	menu_col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu_col.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu_col.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_col.add_theme_constant_override("separation", 8)
	right_anchor.add_child(menu_col)

	# Preserved English Game Logo (Spectral Bold)
	var title_lbl := Label.new()
	title_lbl.text = "ECHOES OF SILENCE"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_lbl.add_theme_font_override("font", font_display_bold)
	title_lbl.add_theme_font_size_override("font_size", 46 if touch else 42)
	title_lbl.add_theme_color_override("font_color", Color(0.97, 0.96, 0.90, 0.96))
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.08, 0.11, 0.86))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.006, 0.024, 0.036, 0.72))
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	title_lbl.add_theme_constant_override("shadow_outline_size", 6)
	menu_col.add_child(title_lbl)

	# 1. MARHEY — Persian Game Title («پژواک سکوت») with golden outer glow, gentle float & luminous pulse
	var marhey_title := UIThemeHelper.make_luminous_marhey_title(
		"پژواک سکوت",
		48 if touch else 44,
		true,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	_title_float_holder = marhey_title["holder"] as Control
	_persian_title_main = marhey_title["main"] as Label
	_persian_title_glow = marhey_title["glow"] as Label
	menu_col.add_child(_title_float_holder)

	var is_ch2_theme := GameState.active_chapter == 2 or GameState.chapter_1_completed or GameState.is_chapter_unlocked(2)
	_ch2_theme_applied = is_ch2_theme

	# 1. MARHEY — Chapter Subtitle (reflects active chapter)
	_chapter_title_lbl = Label.new()
	_chapter_title_lbl.text = "فصل دوم؛ باغ تارهای نقره‌ای" if GameState.active_chapter == 2 else "فصل اول؛ جنگل ارواح فراموش‌شده"
	UIThemeHelper.style_marhey_title(_chapter_title_lbl, 22 if touch else 19, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_chapter_title_lbl.add_theme_color_override(
		"font_color",
		UIThemeHelper.COLOR_CH2_LAVENDER.lerp(UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT, 0.45) if is_ch2_theme else Color("#FFF4D6").lerp(Color("#FFE6AC"), 0.55)
	)
	menu_col.add_child(_chapter_title_lbl)

	# Delicate champagne-gold / lavender hairline divider
	_gold_line = ColorRect.new()
	_gold_line.custom_minimum_size = Vector2(340, 1)
	_gold_line.size_flags_horizontal = Control.SIZE_SHRINK_END
	_gold_line.color = Color(0.95, 0.85, 0.58, 0.56) if is_ch2_theme else Color(1.0, 0.90, 0.67, 0.48)
	menu_col.add_child(_gold_line)

	_unlock_badge = Label.new()
	UIThemeHelper.apply_rtl(_unlock_badge)
	if GameState.chapter_2_completed or GameState.is_chapter_unlocked(3):
		_unlock_badge.text = "✦  فصل دوم به پایان رسید  •  فصل سوم گشوده شد"
	else:
		_unlock_badge.text = "✦  فصل اول به پایان رسید  •  فصل دوم گشوده شد"
	_unlock_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_unlock_badge.add_theme_font_override("font", font_sahel_bold)
	_unlock_badge.add_theme_font_size_override("font_size", 16 if touch else 14)
	_unlock_badge.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT if is_ch2_theme else UIThemeHelper.COLOR_SAHEL_SELECTED)
	_unlock_badge.add_theme_constant_override("outline_size", 1)
	_unlock_badge.add_theme_color_override("font_outline_color", UIThemeHelper.COLOR_CH2_OUTLINE if is_ch2_theme else UIThemeHelper.COLOR_OUTLINE)
	_unlock_badge.visible = GameState.chapter_1_completed or GameState.chapter_2_completed or GameState.is_chapter_unlocked(2) or GameState.is_chapter_unlocked(3)
	menu_col.add_child(_unlock_badge)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	menu_col.add_child(spacer)

	# 2. SAHEL — Delicate Persian RTL menu options with balanced vertical spacing,
	#    smooth 250ms transitions, 1.04 hover scale, golden illumination & floating particles.
	var btn_box := VBoxContainer.new()
	UIThemeHelper.apply_rtl(btn_box)
	btn_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn_box.add_theme_constant_override("separation", 10)
	menu_col.add_child(btn_box)

	_menu_buttons.clear()

	var start_btn := Button.new()
	start_btn.text = "شروع بازی"
	UIThemeHelper.style_chapter_menu_button(start_btn, 24, touch, HORIZONTAL_ALIGNMENT_RIGHT, true, is_ch2_theme)
	UIThemeHelper.attach_sahel_hover_fx(start_btn, HORIZONTAL_ALIGNMENT_RIGHT, _menu_particles)
	start_btn.pressed.connect(_on_begin_pressed)
	btn_box.add_child(start_btn)
	_menu_buttons.append(start_btn)

	_continue_btn = Button.new()
	_continue_btn.text = "ادامه بازی"
	UIThemeHelper.style_chapter_menu_button(_continue_btn, 22, touch, HORIZONTAL_ALIGNMENT_RIGHT, false, is_ch2_theme)
	UIThemeHelper.attach_sahel_hover_fx(_continue_btn, HORIZONTAL_ALIGNMENT_RIGHT, _menu_particles)
	_continue_btn.disabled = not GameState.has_saved_game
	_continue_btn.pressed.connect(_on_continue_pressed)
	btn_box.add_child(_continue_btn)
	_menu_buttons.append(_continue_btn)

	_chapter_select_btn = Button.new()
	_chapter_select_btn.text = "انتخاب فصل"
	UIThemeHelper.style_chapter_menu_button(_chapter_select_btn, 22, touch, HORIZONTAL_ALIGNMENT_RIGHT, false, is_ch2_theme)
	UIThemeHelper.attach_sahel_hover_fx(_chapter_select_btn, HORIZONTAL_ALIGNMENT_RIGHT, _menu_particles)
	_chapter_select_btn.pressed.connect(_on_chapter_select_pressed)
	btn_box.add_child(_chapter_select_btn)
	_menu_buttons.append(_chapter_select_btn)

	var journal_btn := Button.new()
	journal_btn.text = "دفترچه خاطرات"
	UIThemeHelper.style_chapter_menu_button(journal_btn, 21, touch, HORIZONTAL_ALIGNMENT_RIGHT, false, is_ch2_theme)
	UIThemeHelper.attach_sahel_hover_fx(journal_btn, HORIZONTAL_ALIGNMENT_RIGHT, _menu_particles)
	journal_btn.pressed.connect(_on_journal_pressed)
	btn_box.add_child(journal_btn)
	_menu_buttons.append(journal_btn)

	var settings_btn := Button.new()
	settings_btn.text = "تنظیمات"
	UIThemeHelper.style_chapter_menu_button(settings_btn, 21, touch, HORIZONTAL_ALIGNMENT_RIGHT, false, is_ch2_theme)
	UIThemeHelper.attach_sahel_hover_fx(settings_btn, HORIZONTAL_ALIGNMENT_RIGHT, _menu_particles)
	settings_btn.pressed.connect(_on_settings_pressed)
	btn_box.add_child(settings_btn)
	_menu_buttons.append(settings_btn)

	var about_btn := Button.new()
	about_btn.text = "درباره بازی"
	UIThemeHelper.style_chapter_menu_button(about_btn, 21, touch, HORIZONTAL_ALIGNMENT_RIGHT, false, is_ch2_theme)
	UIThemeHelper.attach_sahel_hover_fx(about_btn, HORIZONTAL_ALIGNMENT_RIGHT, _menu_particles)
	about_btn.pressed.connect(_on_about_pressed)
	btn_box.add_child(about_btn)
	_menu_buttons.append(about_btn)

	# Smooth cinematic fade-in for the title & menu column
	menu_col.modulate.a = 0.0
	var intro_tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	intro_tw.tween_property(menu_col, "modulate:a", 1.0, 0.95)
	intro_tw.tween_callback(func() -> void:
		if is_instance_valid(_menu_particles) and is_instance_valid(start_btn):
			_menu_particles.set_focus_control(start_btn)
	)

	# Animated Memory Journal & Modals overlay (layer 20)
	var modal_layer := CanvasLayer.new()
	modal_layer.layer = 20
	add_child(modal_layer)

	_memory_journal = _journal_scene.instantiate() as Control
	modal_layer.add_child(_memory_journal)

	_build_chapter_select_modal(modal_layer, touch)
	_build_settings_modal(modal_layer, touch)
	_build_about_modal(modal_layer, touch)
	_build_ch3_notice_modal(modal_layer, touch)


func _on_save_loaded() -> void:
	if not is_inside_tree():
		return
	if _continue_btn != null:
		_continue_btn.disabled = not GameState.has_saved_game
	if _chapter_title_lbl != null:
		_chapter_title_lbl.text = "فصل دوم؛ باغ تارهای نقره‌ای" if GameState.active_chapter == 2 else "فصل اول؛ جنگل ارواح فراموش‌شده"
	var want_ch2 := GameState.active_chapter == 2 or GameState.chapter_1_completed or GameState.is_chapter_unlocked(2)
	if want_ch2 != _ch2_theme_applied:
		_ch2_theme_applied = want_ch2
		var touch := DisplayServer.is_touchscreen_available()
		for i in range(_menu_buttons.size()):
			var b := _menu_buttons[i]
			if is_instance_valid(b):
				UIThemeHelper.style_chapter_menu_button(b, 24 if i == 0 else (22 if i <= 2 else 21), touch, HORIZONTAL_ALIGNMENT_RIGHT, i == 0, want_ch2)
				UIThemeHelper.attach_sahel_hover_fx(b, HORIZONTAL_ALIGNMENT_RIGHT, _menu_particles)
		if _chapter_title_lbl != null:
			_chapter_title_lbl.add_theme_color_override(
				"font_color",
				UIThemeHelper.COLOR_CH2_LAVENDER.lerp(UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT, 0.45) if want_ch2 else Color("#FFF4D6").lerp(Color("#FFE6AC"), 0.55)
			)
	if _chapter_select_overlay != null and _chapter_select_overlay.visible:
		_refresh_chapter_select_cards()


func _build_chapter_select_modal(parent_layer: CanvasLayer, touch: bool) -> void:
	_chapter_select_overlay = ColorRect.new()
	_chapter_select_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chapter_select_overlay.color = Color(0.024, 0.020, 0.062, 0.84)
	_chapter_select_overlay.visible = false
	parent_layer.add_child(_chapter_select_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chapter_select_overlay.add_child(center)

	# Silver and lavender Chapter 02 menu theme with delicate golden highlights
	var card := PanelContainer.new()
	UIThemeHelper.apply_rtl(card)
	card.custom_minimum_size = Vector2(720 if not touch else 680, 0)
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_chapter_panel(true, 22, 30, 24, false, true)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(vb)
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "انتخاب فصل"
	UIThemeHelper.style_marhey_title(title, 32 if touch else 28, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title)

	var sub := Label.new()
	UIThemeHelper.apply_rtl(sub)
	sub.text = "بازگشت به فصل اول یا تکرار فصل‌ها هیچ‌یک از پیشرفت‌های فصل دوم و مدارک شما را پاک نمی‌کند."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_override("font", UIThemeHelper.get_sahel_regular())
	sub.add_theme_font_size_override("font_size", 16 if touch else 13)
	sub.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_LAVENDER_SOFT)
	vb.add_child(sub)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.95, 0.85, 0.58, 0.45)
	vb.add_child(sep)

	_chapter_select_list = VBoxContainer.new()
	UIThemeHelper.apply_rtl(_chapter_select_list)
	_chapter_select_list.add_theme_constant_override("separation", 12)
	vb.add_child(_chapter_select_list)

	var close_btn := Button.new()
	close_btn.text = "بازگشت"
	UIThemeHelper.style_chapter_action_button(close_btn, false, touch, true)
	close_btn.pressed.connect(func() -> void:
		_chapter_select_overlay.visible = false
	)
	vb.add_child(close_btn)

	_refresh_chapter_select_cards()


func _refresh_chapter_select_cards() -> void:
	if _chapter_select_list == null:
		return
	for child in _chapter_select_list.get_children():
		child.queue_free()
	var touch := DisplayServer.is_touchscreen_available()

	# Chapter 01 Card
	var ch1_pct := GameState.get_chapter_1_completion_percent()
	var ch1_status := "تکمیل شده ✓" if GameState.chapter_1_completed else ("در حال پیشرفت" if GameState.play_time_sec > 1.0 else "آماده شروع")
	var ch1_stats := UIThemeHelper.to_persian_digits(
		"تکمیل: %d٪  •  محراب‌ها: %d از ۱۲  •  خاطرات: %d از ۳  •  ناحیه‌های پنهان: %d از ۸" % [
			ch1_pct,
			GameState.activated_sanctuaries.size(),
			GameState.collected_memories.size(),
			GameState.discovered_secrets.size(),
		]
	)
	_add_chapter_card(
		"فصل اول؛ جنگل ارواح فراموش‌شده",
		ch1_status,
		ch1_stats,
		false,
		true,
		touch,
		func() -> void: _on_play_chapter_01(false),
		func() -> void: _on_play_chapter_01(true),
		"ادامه فصل اول" if GameState.play_time_sec > 1.0 else "ورود به فصل اول",
		"تکرار از ابتدا"
	)

	# Chapter 02 Card (Silver & Lavender Theme highlight)
	var ch2_pct := GameState.get_chapter_2_completion_percent()
	var ch2_status := "تکمیل شده ✓" if GameState.chapter_2_completed else ("در حال پیشرفت" if GameState.ch2_play_time_sec > 1.0 else "گشوده شده")
	var ch2_stats := UIThemeHelper.to_persian_digits(
		"تکمیل: %d٪  •  محراب‌ها: %d از ۱۸  •  خاطرات: %d از ۷  •  ناحیه‌های پنهان: %d از ۱۵" % [
			ch2_pct,
			GameState.ch2_activated_sanctuaries.size(),
			GameState.ch2_collected_memories.size(),
			GameState.ch2_discovered_secrets.size(),
		]
	)
	_add_chapter_card(
		"فصل دوم؛ باغ تارهای نقره‌ای",
		ch2_status,
		ch2_stats,
		true,
		true,
		touch,
		func() -> void: _on_play_chapter_02(false),
		func() -> void: _on_play_chapter_02(true),
		"ادامه فصل دوم" if GameState.ch2_play_time_sec > 1.0 else "ورود به فصل دوم",
		"تکرار از ابتدا"
	)

	# Chapter 03 Card (Unlocked upon finishing Chapter 02)
	var ch3_unlocked := GameState.chapter_2_completed or GameState.is_chapter_unlocked(3)
	var ch3_status := "گشوده شده  •  به‌زودی" if ch3_unlocked else "قفل (با پایان فصل دوم گشوده می‌شود)"
	var ch3_stats := "ادامه‌ی داستان لومی در کوه‌های بلورینِ سپیده‌دم..." if ch3_unlocked else "برای گشودن این فصل، فصل دوم را به پایان برسانید."
	_add_chapter_card(
		"فصل سوم؛ غار قلب‌های بلورین",
		ch3_status,
		ch3_stats,
		true,
		ch3_unlocked,
		touch,
		func() -> void:
			_chapter_select_overlay.visible = false
			_on_chapter_03_pressed(),
		Callable(),
		"مشاهده پیش‌نمایش" if ch3_unlocked else "قفل",
		""
	)


func _add_chapter_card(
	title_fa: String,
	status_fa: String,
	stats_fa: String,
	silver_lavender: bool,
	unlocked: bool,
	touch: bool,
	primary_cb: Callable,
	replay_cb: Callable,
	primary_label: String,
	replay_label: String
) -> void:
	var row_panel := PanelContainer.new()
	UIThemeHelper.apply_rtl(row_panel)
	var bg := Color(0.082, 0.072, 0.172, 0.78) if silver_lavender else Color(0.022, 0.092, 0.122, 0.74)
	var bd := UIThemeHelper.COLOR_CH2_GOLD_BORDER if (silver_lavender and unlocked) else (Color(0.95, 0.85, 0.56, 0.52) if unlocked else Color(0.55, 0.54, 0.68, 0.30))
	row_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(bg, bd, 16, 18, 14, 1))
	_chapter_select_list.add_child(row_panel)

	var hb := HBoxContainer.new()
	UIThemeHelper.apply_rtl(hb)
	hb.add_theme_constant_override("separation", 16)
	row_panel.add_child(hb)

	var info_vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(info_vb)
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 4)
	hb.add_child(info_vb)

	var head_hb := HBoxContainer.new()
	UIThemeHelper.apply_rtl(head_hb)
	head_hb.add_theme_constant_override("separation", 10)
	info_vb.add_child(head_hb)

	var t_lbl := Label.new()
	t_lbl.text = title_fa
	UIThemeHelper.style_marhey_title(t_lbl, 20 if touch else 18, true, HORIZONTAL_ALIGNMENT_RIGHT)
	if not unlocked:
		t_lbl.add_theme_color_override("font_color", Color(0.68, 0.66, 0.78, 0.65))
	head_hb.add_child(t_lbl)

	var st_lbl := Label.new()
	UIThemeHelper.apply_rtl(st_lbl)
	st_lbl.text = status_fa
	st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	st_lbl.add_theme_font_override("font", UIThemeHelper.get_sahel_bold())
	st_lbl.add_theme_font_size_override("font_size", 15 if touch else 13)
	st_lbl.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT if unlocked else Color(0.66, 0.64, 0.76, 0.56))
	head_hb.add_child(st_lbl)

	var stat_lbl := Label.new()
	UIThemeHelper.apply_rtl(stat_lbl)
	stat_lbl.text = stats_fa
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat_lbl.add_theme_font_override("font", UIThemeHelper.get_sahel_regular())
	stat_lbl.add_theme_font_size_override("font_size", 15 if touch else 13)
	stat_lbl.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_SILVER if silver_lavender else UIThemeHelper.COLOR_SAHEL_DEFAULT)
	info_vb.add_child(stat_lbl)

	var act_vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(act_vb)
	act_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	act_vb.add_theme_constant_override("separation", 6)
	hb.add_child(act_vb)

	var play_btn := Button.new()
	play_btn.text = primary_label
	UIThemeHelper.style_chapter_action_button(play_btn, true, touch, silver_lavender)
	play_btn.custom_minimum_size = Vector2(168 if touch else 148, 48 if touch else 36)
	play_btn.disabled = not unlocked
	if unlocked and primary_cb.is_valid():
		play_btn.pressed.connect(primary_cb)
	act_vb.add_child(play_btn)

	if unlocked and replay_cb.is_valid() and not replay_label.is_empty():
		var rep_btn := Button.new()
		rep_btn.text = replay_label
		UIThemeHelper.style_chapter_action_button(rep_btn, false, touch, silver_lavender)
		rep_btn.custom_minimum_size = Vector2(168 if touch else 148, 44 if touch else 32)
		rep_btn.pressed.connect(replay_cb)
		act_vb.add_child(rep_btn)


func _on_chapter_select_pressed() -> void:
	AudioManager.play_sfx("sanctuary", -9.0, 1.12)
	_refresh_chapter_select_cards()
	if _chapter_select_overlay != null:
		_chapter_select_overlay.visible = true


func _on_play_chapter_01(replay_from_start: bool) -> void:
	AudioManager.play_sfx("sanctuary", -4.0, 1.04)
	if GameState.has_saved_game:
		await GameState.load_save()
		if not is_inside_tree():
			return
	GameState.prepare_chapter_01_start(replay_from_start)
	get_tree().change_scene_to_file("res://scenes/chapter_01.tscn")


func _on_play_chapter_02(replay_from_start: bool) -> void:
	AudioManager.play_sfx("sanctuary", -3.5, 1.12)
	if GameState.has_saved_game:
		await GameState.load_save()
		if not is_inside_tree():
			return
	GameState.prepare_chapter_02_start(replay_from_start)
	get_tree().change_scene_to_file("res://scenes/chapter_02.tscn")


func _build_settings_modal(parent_layer: CanvasLayer, touch: bool) -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.008, 0.032, 0.048, 0.78)
	_settings_overlay.visible = false
	parent_layer.add_child(_settings_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	var card := PanelContainer.new()
	UIThemeHelper.apply_rtl(card)
	card.custom_minimum_size = Vector2(480, 0)
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.02, 0.08, 0.11, 0.88), Color(0.96, 0.86, 0.58, 0.62), 20, 30, 24, 1)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(vb)
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "تنظیمات"
	UIThemeHelper.style_marhey_title(title, 30 if touch else 27, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.95, 0.85, 0.56, 0.35)
	vb.add_child(sep)

	# Quality row
	_quality_val_btn = _add_setting_row(vb, "کیفیت تصویر", UIThemeHelper.get_persian_quality_label(GameState.quality_level), touch)
	_quality_val_btn.pressed.connect(func() -> void:
		GameState.cycle_quality()
		_quality_val_btn.text = UIThemeHelper.get_persian_quality_label(GameState.quality_level)
		_apply_title_quality()
		AudioManager.play_sfx("sanctuary", -12.0, 1.2)
	)

	# Audio mute row
	_audio_val_btn = _add_setting_row(vb, "صدا و موسیقی", "بی‌صدا" if AudioManager.muted else "روشن", touch)
	_audio_val_btn.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.muted)
		_audio_val_btn.text = "بی‌صدا" if AudioManager.muted else "روشن"
	)

	# Separate Master / Music / SFX volume settings (Section 29)
	_master_vol_btn = _add_setting_row(vb, "صدای کل", UIThemeHelper.to_persian_digits("%d٪" % int(round(AudioManager.master_volume * 100.0))), touch)
	_master_vol_btn.pressed.connect(func() -> void:
		var v := _cycle_volume_step(AudioManager.master_volume)
		AudioManager.set_master_volume(v)
		GameState.master_volume = v
		GameState.notify_settings_changed()
		_master_vol_btn.text = UIThemeHelper.to_persian_digits("%d٪" % int(round(v * 100.0)))
		AudioManager.play_sfx("sanctuary", -12.0, 1.1)
	)

	_music_vol_btn = _add_setting_row(vb, "صدای موسیقی", UIThemeHelper.to_persian_digits("%d٪" % int(round(AudioManager.music_volume * 100.0))), touch)
	_music_vol_btn.pressed.connect(func() -> void:
		var v := _cycle_volume_step(AudioManager.music_volume)
		AudioManager.set_music_volume(v)
		GameState.music_volume = v
		GameState.notify_settings_changed()
		_music_vol_btn.text = UIThemeHelper.to_persian_digits("%d٪" % int(round(v * 100.0)))
	)

	_sfx_vol_btn = _add_setting_row(vb, "جلوه‌های صوتی", UIThemeHelper.to_persian_digits("%d٪" % int(round(AudioManager.sfx_volume * 100.0))), touch)
	_sfx_vol_btn.pressed.connect(func() -> void:
		var v := _cycle_volume_step(AudioManager.sfx_volume)
		AudioManager.set_sfx_volume(v)
		GameState.sfx_volume = v
		GameState.notify_settings_changed()
		_sfx_vol_btn.text = UIThemeHelper.to_persian_digits("%d٪" % int(round(v * 100.0)))
		AudioManager.play_sfx("sanctuary", -11.0, 1.18)
	)

	# Fullscreen row (toggle directly in gui_input so Web browsers receive a synchronous user input callback)
	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen_val_btn = _add_setting_row(vb, "نمایش تمام‌صفحه", "روشن" if is_fs else "خاموش", touch)
	_fullscreen_val_btn.gui_input.connect(func(event: InputEvent) -> void:
		var trigger := false
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			trigger = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
		elif event is InputEventScreenTouch:
			trigger = (event as InputEventScreenTouch).pressed
		elif event is InputEventKey:
			var ke := event as InputEventKey
			trigger = ke.pressed and not ke.echo and (ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE)
		if not trigger:
			return
		_fullscreen_val_btn.accept_event()
		var cur_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		var target_mode := DisplayServer.WINDOW_MODE_WINDOWED if cur_fs else DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(target_mode)
		var now_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		_fullscreen_val_btn.text = "روشن" if now_fs else "خاموش"
		AudioManager.play_sfx("sanctuary", -12.0, 1.15)
	)

	var close_btn := Button.new()
	close_btn.text = "بازگشت"
	UIThemeHelper.style_frosted_action_button(close_btn, true, touch)
	close_btn.pressed.connect(func() -> void:
		_settings_overlay.visible = false
	)
	vb.add_child(close_btn)


func _cycle_volume_step(cur: float) -> float:
	var steps := [1.0, 0.75, 0.5, 0.25, 0.0]
	for i in range(steps.size()):
		if absf(cur - float(steps[i])) < 0.08:
			return float(steps[(i + 1) % steps.size()])
	return 1.0


func _build_ch3_notice_modal(parent_layer: CanvasLayer, touch: bool) -> void:
	_ch3_notice_overlay = ColorRect.new()
	_ch3_notice_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ch3_notice_overlay.color = Color(0.008, 0.022, 0.046, 0.82)
	_ch3_notice_overlay.visible = false
	parent_layer.add_child(_ch3_notice_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ch3_notice_overlay.add_child(center)

	var card := PanelContainer.new()
	UIThemeHelper.apply_rtl(card)
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.02, 0.06, 0.11, 0.92), Color(1.0, 0.90, 0.67, 0.72), 20, 32, 26, 1)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(vb)
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "«فصل سوم؛ غار قلب‌های بلورین»"
	UIThemeHelper.style_marhey_title(title, 28 if touch else 25, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.95, 0.85, 0.56, 0.35)
	vb.add_child(sep)

	var body := Label.new()
	body.text = (
		"جایگاه فصل سوم با موفقیت گشوده شد.\n\n"
		+ "در پسِ کوه‌های عظیم و بلورینِ سپیده‌دم، ماجرای تازه‌ی لومی در «غار قلب‌های بلورین» به‌زودی آغاز خواهد شد."
	)
	UIThemeHelper.style_gandom_story_label(body, 20 if touch else 18, HORIZONTAL_ALIGNMENT_CENTER, 1.92)
	vb.add_child(body)

	var close_btn := Button.new()
	close_btn.text = "بازگشت"
	UIThemeHelper.style_frosted_action_button(close_btn, true, touch)
	close_btn.pressed.connect(func() -> void:
		_ch3_notice_overlay.visible = false
	)
	vb.add_child(close_btn)


func _add_setting_row(parent_vb: VBoxContainer, label_text: String, value_text: String, touch: bool) -> Button:
	var hb := HBoxContainer.new()
	UIThemeHelper.apply_rtl(hb)
	hb.add_theme_constant_override("separation", 16)
	parent_vb.add_child(hb)

	var lbl := Label.new()
	UIThemeHelper.apply_rtl(lbl)
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", UIThemeHelper.get_sahel_regular())
	lbl.add_theme_font_size_override("font_size", 20 if touch else 17)
	lbl.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_DEFAULT)
	hb.add_child(lbl)

	var btn := Button.new()
	btn.text = value_text
	UIThemeHelper.style_frosted_action_button(btn, false, touch)
	btn.custom_minimum_size = Vector2(150 if touch else 130, 56 if touch else 38)
	hb.add_child(btn)
	return btn


func _build_about_modal(parent_layer: CanvasLayer, touch: bool) -> void:
	_about_overlay = ColorRect.new()
	_about_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_about_overlay.color = Color(0.008, 0.032, 0.048, 0.78)
	_about_overlay.visible = false
	parent_layer.add_child(_about_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_about_overlay.add_child(center)

	var card := PanelContainer.new()
	UIThemeHelper.apply_rtl(card)
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.02, 0.08, 0.11, 0.90), Color(0.96, 0.86, 0.58, 0.62), 20, 32, 26, 1)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(vb)
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "درباره بازی"
	UIThemeHelper.style_marhey_title(title, 30 if touch else 27, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title)

	var en_sub := Label.new()
	en_sub.text = "ECHOES OF SILENCE  •  Chapter 01"
	en_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	en_sub.add_theme_font_override("font", UIThemeHelper.get_display_regular())
	en_sub.add_theme_font_size_override("font_size", 17 if touch else 15)
	en_sub.add_theme_color_override("font_color", UIThemeHelper.COLOR_CYAN_SOFT)
	vb.add_child(en_sub)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.95, 0.85, 0.56, 0.35)
	vb.add_child(sep)

	# 3. GANDOM — Emotional poetic narrative description (#FFF8E9, 1.92x line spacing)
	var body := Label.new()
	body.text = (
		"پژواک سکوت یک ماجراجویی سکوبازی احساسی و شاعرانه در دل جنگل ارواح فراموش‌شده است.\n\n"
		+ "در نقش «لومی»، روح کوچکی با بال‌های شیشه‌ای شفاف، در میان آبشارهای فیروزه‌ای، باغ‌های درخشان و ریشه‌های کهن سفر کنید، خاطرات فراموش‌شده را بیابید و راز گردنبند شکسته را کشف کنید."
	)
	UIThemeHelper.style_gandom_story_label(body, 19 if touch else 17, HORIZONTAL_ALIGNMENT_RIGHT, 1.92)
	vb.add_child(body)

	var close_btn := Button.new()
	close_btn.text = "بازگشت"
	UIThemeHelper.style_frosted_action_button(close_btn, true, touch)
	close_btn.pressed.connect(func() -> void:
		_about_overlay.visible = false
	)
	vb.add_child(close_btn)


func _process(delta: float) -> void:
	_time += delta

	# Gentle floating animation & luminous highlight shimmer (#FFE6AC <-> #FFF4D6) for Marhey Persian title
	if _persian_title_main != null and is_instance_valid(_persian_title_main):
		var float_y := sin(_time * 1.45) * 3.0
		_persian_title_main.position.y = float_y
		var shimmer := 0.5 + 0.5 * sin(_time * 1.85)
		var lit_col := UIThemeHelper.COLOR_MARHEY_GOLD.lerp(UIThemeHelper.COLOR_MARHEY_HIGHLIGHT, shimmer * 0.65)
		_persian_title_main.add_theme_color_override("font_color", lit_col)
		if _persian_title_glow != null and is_instance_valid(_persian_title_glow):
			_persian_title_glow.position.y = float_y
			_persian_title_glow.modulate.a = 0.72 + 0.28 * shimmer

	if _continue_btn != null:
		var want_disabled := not GameState.has_saved_game
		if _continue_btn.disabled != want_disabled:
			_continue_btn.disabled = want_disabled

	if _unlock_badge != null:
		var ch3_unlocked := GameState.chapter_2_completed or GameState.is_chapter_unlocked(3)
		var show_badge := GameState.chapter_1_completed or ch3_unlocked or GameState.is_chapter_unlocked(2)
		if _unlock_badge.visible != show_badge:
			_unlock_badge.visible = show_badge
		if ch3_unlocked:
			_unlock_badge.text = "✦  فصل دوم به پایان رسید  •  فصل سوم گشوده شد"

	if _ch3_btn != null:
		var ch3_un := GameState.chapter_2_completed or GameState.is_chapter_unlocked(3)
		var want_dis := not ch3_un
		if _ch3_btn.disabled != want_dis:
			_ch3_btn.disabled = want_dis
			_ch3_btn.text = "✦  فصل سوم؛ غار قلب‌های بلورین (به‌زودی)" if ch3_un else "فصل سوم؛ غار قلب‌های بلورین (قفل)"

	# Peaceful sitting Lumi beneath the giant tree with soft wind flowing through her white hair
	if _lumi_avatar != null and _lumi_avatar.has_method("update_animation_state"):
		var w_sample := ForestWind.sample_wind_1d(Vector3(-4.35, -2.0, 0.65), 0.35, 1.0, 1.0)
		var breeze := clampf(0.32 + w_sample * 0.45, 0.12, 1.15)
		var ctx: Dictionary = {
			"velocity": Vector3(breeze, 0.0, 0.0),
			"facing": 1.0,
			"on_floor": true,
			"is_gliding": false,
			"is_resting": true,
			"is_hurt": false,
			"hurt_timer": 0.0,
			"updraft_strength": 0.20 + ForestWind.gust_wave_strength * 0.14,
			"idle_time": 12.0,
			"sit_threshold": 6.0,
			"jump_anticipation": 0.0,
			"double_jump_timer": 0.0,
			"land_timer": 0.0,
			"land_heavy": false,
			"balance_edge_dir": 0.0,
			"near_darkness": false,
			"respawn_phase": 0,
			"respawn_progress": 0.0,
			"look_offset": Vector3(1.2, 0.25 + sin(_time * 0.4) * 0.2, 0.0),
			"look_interest": 0.45,
			"foot_left_offset": 0.0,
			"foot_right_offset": 0.0,
			"slope_angle": 0.0,
			"is_crouching": false,
			"low_health": false,
		}
		_lumi_avatar.call("update_animation_state", delta, ctx)
		var lumi_glow: OmniLight3D = _lumi_preview.get_node_or_null("LumiGlow") as OmniLight3D
		if lumi_glow != null and _lumi_avatar.has_method("get_aura_breath"):
			var breath := float(_lumi_avatar.call("get_aura_breath"))
			lumi_glow.light_energy = 1.22 * breath

	# Animate GPU-instanced floating golden fireflies around Lumi and the giant tree
	if _mm_title_fireflies != null and _mm_title_fireflies.multimesh != null:
		var cmm := _mm_title_fireflies.multimesh
		var hmm: MultiMesh = _mm_title_firefly_halos.multimesh if (_mm_title_firefly_halos != null and _mm_title_firefly_halos.multimesh != null) else null
		var vis_count := cmm.visible_instance_count
		if vis_count < 0:
			vis_count = _fireflies.size()
		vis_count = mini(vis_count, _fireflies.size())
		for i in range(vis_count):
			var entry: Dictionary = _fireflies[i]
			var base: Vector3 = entry["base"]
			var sc: float = float(entry["scale"])
			var ph: float = float(entry["phase"])
			var sp: float = float(entry["speed"])
			var amp: Vector3 = entry["amp"]
			var pos := Vector3(
				base.x + sin(_time * sp + ph) * amp.x,
				base.y + cos(_time * sp * 0.82 + ph * 1.3) * amp.y,
				base.z + sin(_time * sp * 0.6 + ph * 0.7) * amp.z
			)
			var glow := 0.55 + 0.45 * sin(_time * (2.2 + sp) + ph * 2.0)
			var core_sc := sc * (0.78 + 0.34 * glow)
			cmm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * core_sc), pos))
			cmm.set_instance_color(i, Color(1.0, 0.96, 0.80, 0.38 + glow * 0.60))
			if hmm != null:
				var halo_sc := sc * (0.88 + 0.28 * glow)
				hmm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * halo_sc), pos))
				hmm.set_instance_color(i, Color(1.0, 0.91, 0.58, 0.40 + glow * 0.58))
				hmm.set_instance_custom_data(i, Color(0.55 + 0.65 * glow, ph, 1.0, 1.0))

	# Gentle breathing camera drift + 5-band atmospheric depth parallax + foreground cinematic bokeh
	if _cam != null:
		var cam_dx := sin(_time * 0.24) * 0.42
		var cam_dy := cos(_time * 0.20) * 0.16
		_cam.position.x = cam_dx
		_cam.position.y = 1.4 + cam_dy

		var fg_w := ForestWind.sample_wind_1d(Vector3(2.4, 1.5, 6.2), 2.7, 0.9, 1.0)
		for entry in _title_depth_layers:
			var n: MeshInstance3D = entry["node"]
			var bp: Vector3 = entry["base_pos"]
			var ratio: float = float(entry["ratio"])
			if bool(entry.get("is_fg_frame", false)):
				n.position.x = bp.x - cam_dx * (ratio - 1.0) + fg_w * 0.14
				n.position.y = bp.y - cam_dy * (ratio - 1.0)
				n.rotation.z = fg_w * 0.010
			else:
				n.position.x = bp.x + cam_dx * (1.0 - ratio)
				n.position.y = bp.y + cam_dy * (1.0 - ratio) * 0.65
				if bool(entry.get("is_sky", false)) and _title_sky_mat != null:
					_title_sky_mat.set_shader_parameter("scroll_phase", cam_dx * 0.18)

		for entry in _title_fg_fronds:
			var fn: MeshInstance3D = entry["node"]
			var bp: Vector3 = entry["base_pos"]
			var ph: float = float(entry["phase"])
			fn.position.x = bp.x - cam_dx * 0.34 + sin(_time * 0.72 + ph) * 0.14 + fg_w * 0.12
			fn.position.y = bp.y - cam_dy * 0.24 + cos(_time * 0.58 + ph) * 0.08

		if _bokeh_system != null and _bokeh_system.has_method("update_bokeh"):
			_bokeh_system.call("update_bokeh", _cam.global_position, _cam.size, delta, false, false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		if _chapter_select_overlay != null and _chapter_select_overlay.visible:
			_chapter_select_overlay.visible = false
			get_viewport().set_input_as_handled()
		elif _settings_overlay != null and _settings_overlay.visible:
			_settings_overlay.visible = false
			get_viewport().set_input_as_handled()
		elif _about_overlay != null and _about_overlay.visible:
			_about_overlay.visible = false
			get_viewport().set_input_as_handled()
		elif _ch3_notice_overlay != null and _ch3_notice_overlay.visible:
			_ch3_notice_overlay.visible = false
			get_viewport().set_input_as_handled()


func _on_begin_pressed() -> void:
	AudioManager.play_sfx("sanctuary", -4.0)
	GameState.reset_new_game()
	get_tree().change_scene_to_file("res://scenes/chapter_01.tscn")


func _on_continue_pressed() -> void:
	if not GameState.has_saved_game:
		return
	AudioManager.play_sfx("sanctuary", -4.0)
	await GameState.load_save()
	if not is_inside_tree():
		return
	if GameState.active_chapter == 2:
		get_tree().change_scene_to_file("res://scenes/chapter_02.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/chapter_01.tscn")


func _on_chapter_02_pressed() -> void:
	AudioManager.play_sfx("sanctuary", -3.5, 1.12)
	if GameState.has_saved_game:
		await GameState.load_save()
		if not is_inside_tree():
			return
	GameState.prepare_chapter_02_start(false)
	get_tree().change_scene_to_file("res://scenes/chapter_02.tscn")


func _on_chapter_03_pressed() -> void:
	if not (GameState.chapter_2_completed or GameState.is_chapter_unlocked(3)):
		return
	AudioManager.play_sfx("ch2_crystal_reflection", -6.0, 1.05)
	if _ch3_notice_overlay != null:
		_ch3_notice_overlay.visible = true


func _on_journal_pressed() -> void:
	if _memory_journal != null and _memory_journal.has_method("open_journal"):
		_memory_journal.call("open_journal")


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("sanctuary", -10.0, 1.1)
	if _quality_val_btn != null:
		_quality_val_btn.text = UIThemeHelper.get_persian_quality_label(GameState.quality_level)
	if _audio_val_btn != null:
		_audio_val_btn.text = "بی‌صدا" if AudioManager.muted else "روشن"
	if _master_vol_btn != null:
		_master_vol_btn.text = UIThemeHelper.to_persian_digits("%d٪" % int(round(AudioManager.master_volume * 100.0)))
	if _music_vol_btn != null:
		_music_vol_btn.text = UIThemeHelper.to_persian_digits("%d٪" % int(round(AudioManager.music_volume * 100.0)))
	if _sfx_vol_btn != null:
		_sfx_vol_btn.text = UIThemeHelper.to_persian_digits("%d٪" % int(round(AudioManager.sfx_volume * 100.0)))
	if _fullscreen_val_btn != null:
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		_fullscreen_val_btn.text = "روشن" if is_fs else "خاموش"
	if _settings_overlay != null:
		_settings_overlay.visible = true


func _on_about_pressed() -> void:
	AudioManager.play_sfx("sanctuary", -10.0, 1.05)
	if _about_overlay != null:
		_about_overlay.visible = true
