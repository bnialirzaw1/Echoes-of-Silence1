extends Node
## Section 13: Performance Optimization & Adaptive Quality Manager (PerfManager).
## Preserves smooth 60 FPS on desktop and strong mobile performance while ALWAYS
## maintaining Echoes of Silence's signature golden lighting, volumetric god rays,
## optical bokeh, and dreamlike atmosphere across Cinematic (2), High (1), and Balanced (0).
##
## Responsibilities:
## - Adaptive FPS / frame-time monitor with hysteresis (avoids oscillation)
## - Priority-ordered secondary effect scaling (dials back secondary particles,
##   DOF/AO/volumetric samples, and shadow softness FIRST when frame times rise)
## - Adaptive directional/positional shadow atlas resolution & MSAA scaling
## - Depth-aware half-resolution volumetric toggle for Balanced / mobile / heavy load
## - Unified broadcast to scene lighting, post-processing, foliage LOD, and particles.

signal performance_profile_changed(
	effective_tier: int,
	secondary_scale: float,
	shadow_tier: int,
	half_res_volumetrics: bool
)
signal webgl_context_state_changed(lost: bool)

var is_mobile_device: bool = false
var adaptive_enabled: bool = true
var webgl_context_lost: bool = false

# 0 = Full selected preset, 1 = Light secondary trim, 2 = Moderate trim + half-res volumetrics, 3 = Mobile/heavy rescue
var adaptive_load_level: int = 0
var avg_frame_ms: float = 16.67
var avg_fps: float = 60.0

var secondary_effect_scale: float = 1.0
var volumetric_half_res: bool = false
var shadow_resolution_tier: int = 2 # 2 = 2048, 1 = 1024, 0 = 512

var _warmup_timer: float = 0.0
var _low_fps_accum: float = 0.0
var _high_fps_accum: float = 0.0
var _last_applied_shadow_size: int = -1
var _last_applied_pos_atlas: int = -1
var _last_applied_msaa: int = -1
var _webgl_lost_cb: JavaScriptObject = null
var _webgl_restored_cb: JavaScriptObject = null
var _was_paused_before_webgl_loss: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_mobile_device = (
		OS.has_feature("web_android")
		or OS.has_feature("web_ios")
		or OS.has_feature("mobile")
	)
	# Default mobile browsers to High (1) for silky 60 FPS out of the box while keeping golden/silver richness
	if is_mobile_device and GameState.quality_level == 2:
		GameState.quality_level = 1
	_recompute_profile(false)
	call_deferred("_apply_viewport_rendering_settings")
	call_deferred("_install_webgl_context_recovery")


func _install_webgl_context_recovery() -> void:
	if not OS.has_feature("web"):
		return
	var doc: Variant = JavaScriptBridge.get_interface("document")
	if doc == null:
		return
	var canvas: Variant = doc.getElementById("canvas")
	if canvas == null:
		canvas = doc.querySelector("canvas")
	if canvas == null:
		return
	_webgl_lost_cb = JavaScriptBridge.create_callback(_on_webgl_context_lost)
	_webgl_restored_cb = JavaScriptBridge.create_callback(_on_webgl_context_restored)
	canvas.addEventListener("webglcontextlost", _webgl_lost_cb, false)
	canvas.addEventListener("webglcontextrestored", _webgl_restored_cb, false)


func _on_webgl_context_lost(args: Array) -> void:
	if args.size() > 0 and args[0] != null:
		var ev: Variant = args[0]
		ev.preventDefault()
	webgl_context_lost = true
	if get_tree() != null:
		_was_paused_before_webgl_loss = get_tree().paused
		get_tree().paused = true
	webgl_context_state_changed.emit(true)


func _on_webgl_context_restored(_args: Array) -> void:
	webgl_context_lost = false
	_last_applied_shadow_size = -1
	_last_applied_pos_atlas = -1
	_last_applied_msaa = -1
	_warmup_timer = 0.0
	_recompute_profile(true)
	if get_tree() != null and not _was_paused_before_webgl_loss:
		get_tree().paused = false
	webgl_context_state_changed.emit(false)


func _process(delta: float) -> void:
	if not adaptive_enabled:
		return
	if DisplayServer.get_name() == "headless":
		return
	if get_tree() == null or get_tree().paused:
		return
	# Ignore first 2.5 seconds after boot/preset change and huge scene-load hitches
	if _warmup_timer < 2.5:
		_warmup_timer += minf(delta, 0.05)
		return
	if delta <= 0.0001 or delta > 0.25:
		return

	var frame_ms := delta * 1000.0
	avg_frame_ms = lerpf(avg_frame_ms, frame_ms, 0.06)
	avg_fps = 1000.0 / maxf(avg_frame_ms, 1.0)

	# Thresholds: target >= 50 FPS smoothly; react faster if dipping under 38 FPS
	if avg_frame_ms > 21.2:
		_high_fps_accum = 0.0
		var urgency := 2.0 if avg_frame_ms > 26.5 else 1.0
		_low_fps_accum += delta * urgency
		if _low_fps_accum >= 2.2 and adaptive_load_level < 3:
			_low_fps_accum = 0.0
			adaptive_load_level += 1
			_recompute_profile(true)
	elif avg_frame_ms < 17.6:
		_low_fps_accum = maxf(0.0, _low_fps_accum - delta * 0.6)
		if adaptive_load_level > 0:
			_high_fps_accum += delta
			if _high_fps_accum >= 4.5:
				_high_fps_accum = 0.0
				adaptive_load_level -= 1
				_recompute_profile(true)
	else:
		_low_fps_accum = maxf(0.0, _low_fps_accum - delta * 0.25)
		_high_fps_accum = maxf(0.0, _high_fps_accum - delta * 0.25)


func notify_user_preset_changed() -> void:
	adaptive_load_level = 0
	_warmup_timer = 0.0
	_low_fps_accum = 0.0
	_high_fps_accum = 0.0
	_recompute_profile(true)


func get_effective_quality_tier() -> int:
	# User preset (0..2) stepped down only under sustained heavy load (level 2/3)
	var base := clampi(GameState.quality_level, 0, 2)
	if adaptive_load_level >= 3:
		return 0
	if adaptive_load_level >= 2:
		return maxi(0, base - 1)
	return base


func get_secondary_effect_scale() -> float:
	return secondary_effect_scale


func is_volumetric_half_res() -> bool:
	return volumetric_half_res


func get_shadow_tier() -> int:
	return shadow_resolution_tier


func get_bloom_trim() -> int:
	return adaptive_load_level


func _recompute_profile(emit_update: bool) -> void:
	var preset := clampi(GameState.quality_level, 0, 2)
	var eff_tier := get_effective_quality_tier()

	# Priority-ordered secondary effect scaling (reduces secondary particles/samples first)
	match adaptive_load_level:
		0:
			secondary_effect_scale = 1.0 if preset == 2 else (0.85 if preset == 1 else 0.68)
		1:
			secondary_effect_scale = 0.74 if preset == 2 else (0.64 if preset == 1 else 0.52)
		2:
			secondary_effect_scale = 0.54 if preset >= 1 else 0.44
		_:
			secondary_effect_scale = 0.38

	# Depth-aware half-resolution volumetrics enabled on Balanced, mobile High, or adaptive level >= 2
	volumetric_half_res = (preset == 0) or (adaptive_load_level >= 2) or (is_mobile_device and preset <= 1)

	# Adaptive shadow resolution tier: 2 = 2048, 1 = 1024, 0 = 512
	if preset == 2 and adaptive_load_level == 0 and not is_mobile_device:
		shadow_resolution_tier = 2
	elif (preset >= 1 and adaptive_load_level <= 1) or (preset == 2 and adaptive_load_level == 1):
		shadow_resolution_tier = 1
	else:
		shadow_resolution_tier = 0

	_apply_viewport_rendering_settings()
	if emit_update:
		performance_profile_changed.emit(
			eff_tier,
			secondary_effect_scale,
			shadow_resolution_tier,
			volumetric_half_res
		)


func _apply_viewport_rendering_settings() -> void:
	if not is_inside_tree():
		return
	var sh_cfg: Dictionary = EnvironmentConfig.get_shadow_settings(shadow_resolution_tier)
	var dir_size: int = int(sh_cfg["directional_atlas_size"])
	if dir_size != _last_applied_shadow_size:
		_last_applied_shadow_size = dir_size
		RenderingServer.directional_shadow_atlas_set_size(dir_size, true)

	var vp := get_viewport()
	if vp == null:
		return

	var pos_size: int = int(sh_cfg["positional_atlas_size"])
	if pos_size != _last_applied_pos_atlas:
		_last_applied_pos_atlas = pos_size
		vp.positional_shadow_atlas_size = pos_size

	# MSAA 2x on desktop Cinematic/High (level 0..1), OFF on Balanced / mobile / heavy adaptive load
	var want_msaa: Viewport.MSAA = Viewport.MSAA_2X
	if GameState.quality_level == 0 or adaptive_load_level >= 2 or is_mobile_device:
		want_msaa = Viewport.MSAA_DISABLED
	if int(want_msaa) != _last_applied_msaa:
		_last_applied_msaa = int(want_msaa)
		vp.msaa_3d = want_msaa


func apply_to_scene(
	scene_root: Node,
	world_env: WorldEnvironment = null,
	focal_distance: float = 22.0,
	fog_span: float = 54.0
) -> void:
	_recompute_profile(false)
	var eff_tier := get_effective_quality_tier()

	if world_env != null:
		CinematicPostProcess.apply_environment(
			world_env,
			GameState.quality_level,
			focal_distance,
			fog_span,
			adaptive_load_level
		)

	# Adaptive DirectionalLight3D shadow softness & distance culling from EnvironmentConfig
	if scene_root != null:
		var sun := scene_root.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
		if sun != null and sun.shadow_enabled:
			var sh_cfg: Dictionary = EnvironmentConfig.get_shadow_settings(shadow_resolution_tier)
			sun.shadow_blur = float(sh_cfg["shadow_blur"])
			sun.directional_shadow_max_distance = float(sh_cfg["directional_max_distance"])
			sun.directional_shadow_mode = int(sh_cfg["directional_mode"])

	# Propagate to all active rendering groups
	var tree := get_tree()
	if tree == null:
		return
	for tree_canopy in tree.get_nodes_in_group("organic_tree_canopy"):
		if is_instance_valid(tree_canopy) and tree_canopy.has_method("set_quality"):
			tree_canopy.call("set_quality", eff_tier)
	for halo in tree.get_nodes_in_group("golden_halos"):
		if is_instance_valid(halo) and halo.has_method("set_quality"):
			# Always preserve signature golden halos across all presets & adaptive levels
			halo.call("set_quality", GameState.quality_level)
	for ray in tree.get_nodes_in_group("volumetric_god_rays"):
		if is_instance_valid(ray) and ray.has_method("set_quality"):
			ray.call("set_quality", eff_tier)
