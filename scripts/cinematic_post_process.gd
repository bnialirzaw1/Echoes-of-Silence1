class_name CinematicPostProcess
extends RefCounted
## Section 11: Cinematic Post-Processing Pipeline Configuration.
## Applies unified ACES filmic tone mapping, multi-resolution selective HDR bloom
## (pre-tonemap, excluding 2D UI), depth-aware atmospheric fog, and cinematic
## base adjustments across Title Screen, Chapter 01, and all 3 quality presets.


static func apply_environment(
	world_env: WorldEnvironment,
	quality_tier: int,
	focal_distance: float = 22.0,
	fog_span: float = 54.0,
	adaptive_trim: int = 0
) -> void:
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	var tier := clampi(quality_tier, 0, 2)
	var trim := clampi(adaptive_trim, 0, 3)

	# 1. AgX Filmic Tone Mapping — read from centralized EnvironmentConfig
	env.tonemap_mode = int(EnvironmentConfig.POST_PROCESS["tonemap_mode"])
	env.tonemap_exposure = float(EnvironmentConfig.POST_PROCESS["tonemap_exposure"])
	env.tonemap_white = float(EnvironmentConfig.POST_PROCESS["tonemap_white"])

	# 2. Single Calibrated Selective HDR Bloom (NO duplicate screen-space bloom passes).
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN

	var effective_bloom_tier := tier
	if trim >= 2:
		effective_bloom_tier = 0
	elif trim == 1 and tier == 2:
		effective_bloom_tier = 1

	var bloom_cfg: Dictionary = EnvironmentConfig.get_bloom_tier_config(effective_bloom_tier)
	env.glow_intensity = float(bloom_cfg["intensity"])
	env.glow_strength = float(bloom_cfg["strength"])
	env.glow_bloom = float(bloom_cfg["bloom"])
	env.glow_hdr_threshold = float(bloom_cfg["hdr_threshold"])
	env.glow_hdr_scale = float(bloom_cfg["hdr_scale"])
	env.glow_hdr_luminance_cap = float(bloom_cfg["hdr_luminance_cap"])
	var levels: Array = bloom_cfg["levels"]
	for i in range(mini(levels.size(), 7)):
		env.set_glow_level(i, float(levels[i]))

	# 3. Depth-Aware Atmospheric Fog — begins behind the sharp gameplay focal plane
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = maxf(focal_distance + 1.8, 12.0)
	env.fog_depth_end = env.fog_depth_begin + maxf(fog_span, 24.0)
	env.fog_depth_curve = float(EnvironmentConfig.POST_PROCESS["fog_depth_curve"])

	# 4. Soft painterly base grading from EnvironmentConfig
	env.adjustment_enabled = true
	env.adjustment_brightness = float(EnvironmentConfig.POST_PROCESS["adjustment_brightness"])
	env.adjustment_contrast = float(EnvironmentConfig.POST_PROCESS["adjustment_contrast"])
	env.adjustment_saturation = float(EnvironmentConfig.POST_PROCESS["adjustment_saturation"])
