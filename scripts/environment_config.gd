class_name EnvironmentConfig
extends RefCounted
## Visual Update 09/10 — Centralized Global Art Consistency Configuration.
## Single source of truth controlling both Chapter 01 ("The Forest of Forgotten Souls")
## and Chapter 02 ("The Garden of Silver Threads") across all regions, templates,
## procedural builders, sanctuaries, hidden areas, boss arenas, cinematics, and streamed zones:
##   1. Tree placement
##   2. Root grounding
##   3. Tree geometry
##   4. Organic material properties
##   5. Foliage rendering
##   6. Texture filtering
##   7. Moss-covered platform design
##   8. Environmental density
##   9. Lighting intensity
##  10. Golden halos
##  11. Bloom
##  12. Bokeh
##  13. Atmospheric depth
##  14. Particle density
##  15. Shadow softness
##  16. Color grading

# ==============================================================================
# EXACT CHAPTER COLOR PALETTES
# ==============================================================================

# CHAPTER 01 — The Forest of Forgotten Souls
const CH1_DARK_EMERALD := Color(0.0706, 0.2235, 0.1843, 1.0)      # #12392F
const CH1_ATMOSPHERIC_TEAL := Color(0.1569, 0.4784, 0.4510, 1.0)  # #287A73
const CH1_SOFT_TURQUOISE := Color(0.4118, 0.7216, 0.6588, 1.0)    # #69B8A8
const CH1_NATURAL_MOSS := Color(0.4000, 0.5529, 0.2157, 1.0)      # #668D37
const CH1_WARM_CHAMPAGNE := Color(0.9686, 0.8980, 0.6549, 1.0)    # #F7E5A7
const CH1_SOFT_SUNLIGHT := Color(1.0000, 0.9176, 0.7059, 1.0)     # #FFEAB4

# CHAPTER 02 — The Garden of Silver Threads
const CH2_DEEP_MIDNIGHT := Color(0.0980, 0.1373, 0.2353, 1.0)     # #19233C
const CH2_SOFT_MOONLIT_BLUE := Color(0.2706, 0.4039, 0.5373, 1.0) # #456789
const CH2_DESATURATED_SILVER := Color(0.6549, 0.7373, 0.8000, 1.0)# #A7BCCC
const CH2_LAVENDER_MIST := Color(0.5765, 0.5373, 0.7137, 1.0)     # #9389B6
const CH2_PALE_MOONLIGHT := Color(0.8431, 0.8941, 0.9176, 1.0)    # #D7E4EA
const CH2_SPIRITUAL_GOLD := Color(1.0000, 0.8980, 0.6510, 1.0)    # #FFE5A6


static func get_chapter_palette(chapter: int) -> Dictionary:
	if chapter == 2:
		return {
			"primary_dark": CH2_DEEP_MIDNIGHT,
			"mid_atmosphere": CH2_SOFT_MOONLIT_BLUE,
			"accent_mist": CH2_LAVENDER_MIST,
			"highlight_cool": CH2_DESATURATED_SILVER,
			"light_key": CH2_PALE_MOONLIGHT,
			"warm_gold": CH2_SPIRITUAL_GOLD,
		}
	return {
		"primary_dark": CH1_DARK_EMERALD,
		"mid_atmosphere": CH1_ATMOSPHERIC_TEAL,
		"accent_mist": CH1_SOFT_TURQUOISE,
		"natural_moss": CH1_NATURAL_MOSS,
		"warm_champagne": CH1_WARM_CHAMPAGNE,
		"light_key": CH1_SOFT_SUNLIGHT,
		"warm_gold": CH1_WARM_CHAMPAGNE,
	}


# ==============================================================================
# 1. TREE PLACEMENT & 8. ENVIRONMENTAL DENSITY
# ==============================================================================
const TREE_PLACEMENT := {
	"ch2_scenery_step_x": 56.0,
	"ch2_start_offset_first_region": 32.0,
	"ch2_start_offset_other_region": 20.0,
	"ch2_z_base": -5.4,
	"ch2_z_band_step": 1.95,
	"ch2_height_base": 12.6,
	"ch2_height_step": 2.4,
	"ch2_radius_base": 0.94,
	"ch2_radius_step": 0.24,
	"ch1_awakening_height": 11.2,
	"ch1_awakening_radius": 1.18,
	"ch1_height_min": 9.4,
	"ch1_height_max": 12.6,
	"ch1_hollow_height_min": 9.8,
	"ch1_hollow_height_max": 12.2,
	"ch1_radius_min": 0.88,
	"ch1_radius_max": 1.16,
	"ch1_hollow_radius_min": 1.02,
	"ch1_hollow_radius_max": 1.24,
	"ch1_hero_z_threshold": 4.5,
	"ch1_crown_spread_min": 1.12,
	"ch1_crown_spread_max": 1.32,
	"ch1_awakening_crown_spread": 1.26,
}

const ENVIRONMENTAL_DENSITY := {
	"ch2_ruin_mod": 3,
	"ch2_statue_mod": 4,
	"ch2_god_ray_mod": 4,
	"ch2_silk_curtain_mod": 4,
	"ch2_lantern_cocoon_mod": 4,
	"ch2_ambient_thread_mod": 2,
	"ch1_crystal_prob": 0.24,
	"ch1_hanging_vine_prob": 0.35,
	"foliage_visibility_max": 82.0,
	"trunk_visibility_end": 98.0,
	"branch_visibility_end": 94.0,
	"moss_visibility_end": 90.0,
	"platform_visibility_end": 92.0,
	"contact_shadow_visibility_end": 68.0,
}


# ==============================================================================
# 2. ROOT GROUNDING & 3. TREE GEOMETRY
# ==============================================================================
const ROOT_GROUNDING := {
	"min_embed_depth": 10.0,
	"default_embed_depth": 14.0,
	"ch1_landmark_embed_depth": 15.0,
	"ch2_tree_embed_depth": 16.0,
	"trunk_extension_embed_depth": 11.5,
	"ruin_pedestal_min_embed": 8.0,
	"supported_tree_sink_y": 0.55,
	"unsupported_tree_sink_y": 1.15,
	"valley_fallback_sink_y": 0.85,
	"ruin_sink_y": 0.25,
	"buttress_roots_hero_min": 5,
	"buttress_roots_hero_max": 6,
	"buttress_roots_std_min": 4,
	"buttress_roots_std_max": 5,
	"suspended_tendrils_min": 3,
	"suspended_tendrils_max": 5,
}

const TREE_GEOMETRY := {
	"trunk_sides_hero": 12,
	"trunk_sides_std": 10,
	"above_segs_hero": 14,
	"above_segs_std": 11,
	"sub_segs": 4,
	"base_flute_amp": 0.14,
	"upper_flute_amp": 0.045,
	"base_flare_strength": 0.68,
	"upper_taper_min": 0.36,
}


# ==============================================================================
# 4. ORGANIC MATERIAL PROPERTIES
# ==============================================================================
const ORGANIC_MATERIALS := {
	"metallic": 0.0,
	"metallic_specular": 0.06,
	"triplanar_scale_default": 0.26,
	"triplanar_scale_min": 0.20,
	"triplanar_scale_max": 0.38,
	"detail_scale_default": 1.12,
	"detail_scale_min": 0.85,
	"detail_scale_max": 1.25,
	"normal_strength_hero": 0.22,
	"normal_strength_std": 0.18,
	"normal_strength_max": 0.26,
	"detail_normal_strength_hero": 0.08,
	"detail_normal_strength_std": 0.06,
	"detail_normal_strength_max": 0.10,
	"displacement_strength_hero": 0.075,
	"ao_strength_default": 0.62,
	"ao_strength_max": 0.68,
	"moss_amount_default": 0.44,
	"wetness_default": 0.08,
	"base_roughness_bark": 0.92,
	"base_roughness_root": 0.94,
	"base_roughness_moss": 0.98,
	"base_roughness_soil": 0.95,
	"caustic_strength_default": 0.06,
	"cyan_bounce_strength_default": 0.10,
	"gold_rim_strength_default": 0.14,
	"underside_cavity_ao_default": 0.32,
	"underside_cavity_ao_max": 0.48,
	"humidity_moss_boost_default": 0.22,
	"dapple_shadow_strength_default": 0.20,
	"dapple_shadow_strength_max": 0.28,
}


static func get_bark_palette(chapter: int, region_hint: String = "") -> Dictionary:
	if chapter == 2:
		return {
			"silver_bark_mix": 1.0,
			"albedo_tint": CH2_PALE_MOONLIGHT.lerp(CH2_DESATURATED_SILVER, 0.30),
			"albedo_tint_std": CH2_DESATURATED_SILVER.lerp(CH2_PALE_MOONLIGHT, 0.45),
			"moss_albedo": CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.42),
			"moss_highlight": CH2_DESATURATED_SILVER.lerp(CH2_PALE_MOONLIGHT, 0.25),
			"soil_albedo": CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.18),
			"cavity_albedo": CH2_DEEP_MIDNIGHT.darkened(0.55),
			"cliff_albedo": CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.18),
			"fungi_emission": CH2_PALE_MOONLIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.35),
		}
	# Chapter 01 palette harmonized with Dark emerald (#12392F), Atmospheric teal (#287A73), Natural moss (#668D37)
	var moss_base := CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.24)
	var moss_hi := CH1_NATURAL_MOSS.lerp(CH1_WARM_CHAMPAGNE, 0.14)
	match region_hint:
		"shadow_forest":
			moss_base = CH1_DARK_EMERALD.darkened(0.24)
			moss_hi = CH1_ATMOSPHERIC_TEAL.lerp(CH1_NATURAL_MOSS, 0.32)
		"crystal_cave":
			moss_base = CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.34)
			moss_hi = CH1_SOFT_TURQUOISE.lerp(CH1_NATURAL_MOSS, 0.28)
		"memory_tree":
			moss_base = CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.38)
			moss_hi = CH1_NATURAL_MOSS.lerp(CH1_WARM_CHAMPAGNE, 0.26)
	return {
		"silver_bark_mix": 0.0,
		"albedo_tint": Color(0.76, 0.72, 0.62),
		"albedo_tint_std": Color(0.72, 0.68, 0.58),
		"moss_albedo": moss_base,
		"moss_highlight": moss_hi,
		"soil_albedo": Color(0.26, 0.18, 0.12),
		"cavity_albedo": CH1_DARK_EMERALD.darkened(0.62),
		"cliff_albedo": CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.22),
		"fungi_emission": CH1_SOFT_TURQUOISE,
	}


# ==============================================================================
# 5. FOLIAGE RENDERING
# ==============================================================================
static func get_foliage_config(chapter: int) -> Dictionary:
	if chapter == 2:
		return {
			"sun_to_light_dir": Vector3(0.36, 0.78, 0.50).normalized(),
			"sun_sss_color": CH2_PALE_MOONLIGHT,
			"edge_glow_color": CH2_LAVENDER_MIST.lerp(CH2_PALE_MOONLIGHT, 0.35),
			"deep_shadow_tint": CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.35),
			"sss_intensity": 1.08,
			"edge_sss_boost": 0.56,
			"alpha_scissor": 0.36,
			"base_roughness": 0.90,
			"wind_sway_scale": 0.26,
			"grass_root_tint": CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.40),
			"grass_tip_tint": CH2_DESATURATED_SILVER.lerp(CH2_PALE_MOONLIGHT, 0.25),
			"grass_subsurface": 0.30,
			"fern_root_tint": CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.30),
			"fern_tip_tint": CH2_DESATURATED_SILVER.lerp(CH2_LAVENDER_MIST, 0.32),
			"fern_subsurface": 0.34,
			"moss_root_tint": CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.48),
			"moss_tip_tint": CH2_PALE_MOONLIGHT.lerp(CH2_DESATURATED_SILVER, 0.40),
			"moss_subsurface": 0.34,
			"root_strand_root_tint": CH2_SOFT_MOONLIT_BLUE.lerp(CH2_LAVENDER_MIST, 0.35),
			"root_strand_tip_tint": CH2_DESATURATED_SILVER,
			"root_strand_subsurface": 0.24,
		}
	return {
		"sun_to_light_dir": Vector3(-0.35, 0.72, 0.60).normalized(),
		"sun_sss_color": CH1_SOFT_SUNLIGHT,
		"edge_glow_color": CH1_WARM_CHAMPAGNE,
		"deep_shadow_tint": CH1_DARK_EMERALD,
		"sss_intensity": 0.65,
		"edge_sss_boost": 0.45,
		"hero_sss_color": CH1_SOFT_SUNLIGHT.lerp(Color.WHITE, 0.14),
		"hero_deep_shadow_tint": CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.16),
		"hero_sss_intensity": 0.72,
		"hero_edge_sss_boost": 0.48,
		"alpha_scissor": 0.38,
		"hero_alpha_scissor": 0.36,
		"base_roughness": 0.90,
		"wind_sway_scale": 0.22,
		"hero_wind_sway_scale": 0.28,
		"grass_root_tint": CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.24),
		"grass_tip_tint": CH1_NATURAL_MOSS.lerp(CH1_WARM_CHAMPAGNE, 0.16),
		"grass_subsurface": 0.26,
		"fern_root_tint": CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.22),
		"fern_tip_tint": CH1_NATURAL_MOSS.lerp(CH1_SOFT_TURQUOISE, 0.18),
		"fern_subsurface": 0.30,
		"moss_root_tint": CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.28),
		"moss_tip_tint": CH1_NATURAL_MOSS.lerp(CH1_SOFT_TURQUOISE, 0.12),
		"moss_subsurface": 0.30,
		"root_strand_root_tint": Color(0.22, 0.17, 0.12),
		"root_strand_tip_tint": CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.42),
		"root_strand_subsurface": 0.14,
	}


# ==============================================================================
# 6. TEXTURE FILTERING
# ==============================================================================
const TEXTURE_FILTERING := {
	"canvas_default_filter": 2, # Linear Mipmap
	"anisotropic_level": 3,     # 8x anisotropic filtering
	"mipmaps_enabled": true,
	"lossy_quality": 0.9,
}


static func get_standard_texture_filter() -> BaseMaterial3D.TextureFilter:
	return BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


# ==============================================================================
# 7. MOSS-COVERED PLATFORM DESIGN
# ==============================================================================
static func get_platform_config(is_ch2: bool) -> Dictionary:
	if is_ch2:
		return {
			"silver_bark_mix": 1.0,
			"bark_albedo_tint": CH2_DESATURATED_SILVER.lerp(CH2_PALE_MOONLIGHT, 0.45),
			"moss_albedo": CH2_SOFT_MOONLIT_BLUE.lerp(CH2_DEEP_MIDNIGHT, 0.34),
			"moss_highlight": CH2_DESATURATED_SILVER.lerp(CH2_PALE_MOONLIGHT, 0.28),
			"moss_cap_albedo_tint": CH2_DESATURATED_SILVER.lerp(CH2_LAVENDER_MIST, 0.18),
			"soil_albedo": CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.22),
			"soil_albedo_tint": CH2_DESATURATED_SILVER.lerp(CH2_SOFT_MOONLIT_BLUE, 0.28),
			"contact_shadow_color": Color(CH2_DEEP_MIDNIGHT.r * 0.38, CH2_DEEP_MIDNIGHT.g * 0.36, CH2_DEEP_MIDNIGHT.b * 0.52, 0.26),
			"moss_roughness": 0.98,
			"soil_roughness": 0.95,
			"bark_roughness": 0.92,
			"cap_thickness_ratio": 0.42,
			"cap_thickness_min": 0.22,
			"cap_thickness_max": 0.36,
			"soil_thickness_min": 0.46,
			"soil_thickness_max": 0.92,
			"visibility_end": 92.0,
			"contact_visibility_end": 68.0,
		}
	return {
		"silver_bark_mix": 0.0,
		"bark_albedo_tint": Color(0.84, 0.78, 0.66),
		"moss_albedo": CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.36),
		"moss_highlight": CH1_NATURAL_MOSS.lerp(CH1_WARM_CHAMPAGNE, 0.18),
		"moss_cap_albedo_tint": CH1_NATURAL_MOSS.lerp(CH1_DARK_EMERALD, 0.28),
		"soil_albedo": Color(0.28, 0.19, 0.13),
		"soil_albedo_tint": Color(0.76, 0.66, 0.54),
		"contact_shadow_color": Color(CH1_DARK_EMERALD.r * 0.36, CH1_DARK_EMERALD.g * 0.40, CH1_DARK_EMERALD.b * 0.32, 0.26),
		"moss_roughness": 0.98,
		"soil_roughness": 0.95,
		"bark_roughness": 0.92,
		"cap_thickness_ratio": 0.42,
		"cap_thickness_min": 0.22,
		"cap_thickness_max": 0.36,
		"soil_thickness_min": 0.46,
		"soil_thickness_max": 0.92,
		"visibility_end": 92.0,
		"contact_visibility_end": 68.0,
	}


# ==============================================================================
# 9. LIGHTING INTENSITY & REGION ATMOSPHERE PRESETS
# ==============================================================================
static func get_lighting_config(chapter: int, region_key: String = "default") -> Dictionary:
	if chapter == 2:
		var ch2_default := {
			"bg_color": CH2_DEEP_MIDNIGHT.darkened(0.42),
			"ambient_color": CH2_SOFT_MOONLIT_BLUE.lerp(CH2_LAVENDER_MIST, 0.26).darkened(0.24),
			"ambient_energy": 0.46,
			"fog_color": CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.18),
			"fog_density": 0.56,
			"sun_color": CH2_PALE_MOONLIGHT.lerp(CH2_DESATURATED_SILVER, 0.22),
			"sun_energy": 0.72,
		}
		if region_key == "silent_passage_entrance":
			return {
				"bg_color": CH1_DARK_EMERALD.lerp(CH2_SPIRITUAL_GOLD, 0.10).darkened(0.45),
				"ambient_color": CH2_SPIRITUAL_GOLD.lerp(CH1_DARK_EMERALD, 0.62),
				"ambient_energy": 0.48,
				"fog_color": CH1_DARK_EMERALD.lerp(CH2_SPIRITUAL_GOLD, 0.18).darkened(0.18),
				"fog_density": 0.58,
				"sun_color": CH2_SPIRITUAL_GOLD,
				"sun_energy": 0.84,
			}
		return ch2_default

	# Chapter 01 baseline harmonized to Dark emerald (#12392F), Atmospheric teal (#287A73),
	# Soft turquoise (#69B8A8), Warm champagne (#F7E5A7), Soft sunlight (#FFEAB4)
	var ch1_base := {
		"bg_color": CH1_DARK_EMERALD.darkened(0.58),
		"ambient_color": CH1_ATMOSPHERIC_TEAL.lerp(CH1_DARK_EMERALD, 0.34),
		"ambient_energy": 0.44,
		"fog_color": CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.42),
		"fog_density": 0.62,
		"sun_color": CH1_SOFT_SUNLIGHT,
		"sun_energy": 0.94,
	}
	match region_key:
		"shadow_forest":
			return {
				"bg_color": CH1_DARK_EMERALD.lerp(CH2_DEEP_MIDNIGHT, 0.62).darkened(0.52),
				"ambient_color": CH1_DARK_EMERALD.lerp(CH2_DEEP_MIDNIGHT, 0.46),
				"ambient_energy": 0.31,
				"fog_color": CH1_DARK_EMERALD.lerp(CH2_DEEP_MIDNIGHT, 0.56).darkened(0.24),
				"fog_density": 0.82,
				"sun_color": CH1_SOFT_TURQUOISE.lerp(CH2_DESATURATED_SILVER, 0.38),
				"sun_energy": 0.58,
			}
		"hanging_valley":
			return {
				"bg_color": CH1_DARK_EMERALD.darkened(0.54),
				"ambient_color": CH1_DARK_EMERALD.lerp(CH1_NATURAL_MOSS, 0.32),
				"ambient_energy": 0.40,
				"fog_color": CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.24).darkened(0.18),
				"fog_density": 0.78,
				"sun_color": CH1_SOFT_SUNLIGHT.lerp(CH1_NATURAL_MOSS, 0.16),
				"sun_energy": 0.92,
			}
		"crystal_cave":
			return {
				"bg_color": CH1_DARK_EMERALD.lerp(CH2_DEEP_MIDNIGHT, 0.55).darkened(0.42),
				"ambient_color": CH1_ATMOSPHERIC_TEAL.lerp(CH2_LAVENDER_MIST, 0.42),
				"ambient_energy": 0.46,
				"fog_color": CH1_ATMOSPHERIC_TEAL.lerp(CH2_LAVENDER_MIST, 0.38).darkened(0.36),
				"fog_density": 0.72,
				"sun_color": CH1_SOFT_TURQUOISE.lerp(CH2_LAVENDER_MIST, 0.42),
				"sun_energy": 0.84,
			}
		"memory_tree":
			return {
				"bg_color": CH1_DARK_EMERALD.lerp(CH1_WARM_CHAMPAGNE, 0.06).darkened(0.48),
				"ambient_color": CH1_ATMOSPHERIC_TEAL.lerp(CH1_WARM_CHAMPAGNE, 0.28),
				"ambient_energy": 0.48,
				"fog_color": CH1_DARK_EMERALD.lerp(CH1_WARM_CHAMPAGNE, 0.18),
				"fog_density": 0.60,
				"sun_color": CH1_WARM_CHAMPAGNE.lerp(CH1_SOFT_SUNLIGHT, 0.48),
				"sun_energy": 0.98,
			}
		_:
			return ch1_base


static func apply_chapter_lighting(
	chapter: int,
	world_env: WorldEnvironment,
	dir_light: DirectionalLight3D = null,
	region_key: String = "default"
) -> void:
	var cfg := get_lighting_config(chapter, region_key)
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		env.background_color = cfg["bg_color"]
		env.ambient_light_color = cfg["ambient_color"]
		env.ambient_light_energy = float(cfg["ambient_energy"])
		env.fog_light_color = cfg["fog_color"]
		env.fog_density = float(cfg["fog_density"])
	if dir_light != null:
		dir_light.light_color = cfg["sun_color"]
		dir_light.light_energy = float(cfg["sun_energy"])


# ==============================================================================
# 10. GOLDEN HALOS
# ==============================================================================
const GOLDEN_HALO_LAYER_SPECS := [
	{"name": "Layer1_LuminousCore", "radius_scale": 0.34, "energy": 0.12, "priority": 6, "pulse_amt": 0.04, "speed_mul": 1.35, "falloff": 1.12, "z_off": 0.06, "vis_end": 86.0},
	{"name": "Layer2_InnerGoldenGlow", "radius_scale": 1.02, "energy": 0.13, "priority": 5, "pulse_amt": 0.06, "speed_mul": 1.05, "falloff": 1.02, "z_off": 0.04, "vis_end": 82.0},
	{"name": "Layer3_SoftGoldenBloom", "radius_scale": 2.30, "energy": 0.12, "priority": 4, "pulse_amt": 0.08, "speed_mul": 0.82, "falloff": 0.96, "z_off": 0.02, "vis_end": 74.0},
	{"name": "Layer4_AtmosphericScatter", "radius_scale": 3.65, "energy": 0.085, "priority": 3, "pulse_amt": 0.10, "speed_mul": 0.62, "falloff": 0.92, "z_off": -0.02, "vis_end": 62.0},
]


static func get_halo_config(chapter: int, role: String = "sanctuary") -> Dictionary:
	if role == "lumi_ch2":
		return {
			"base_radius": 1.82,
			"base_intensity": 0.24,
			"enable_env_light": false,
			"env_light_range": 10.5,
			"pulse_speed": 1.15,
			"accent_tint": CH2_SPIRITUAL_GOLD,
			"accent_mix": 0.28,
		}
	if chapter == 2:
		return {
			"base_radius": 1.68,
			"base_intensity": 0.34,
			"enable_env_light": true,
			"env_light_energy": 0.50,
			"env_light_range": 9.5,
			"env_light_attenuation": 1.75,
			"env_light_offset": Vector3(0.0, 0.25, 0.85),
			"pulse_speed": 1.05,
			"accent_tint": CH2_LAVENDER_MIST.lerp(CH2_PALE_MOONLIGHT, 0.45),
			"accent_mix": 0.22,
			"env_light_base_color": CH2_SPIRITUAL_GOLD,
		}
	return {
		"base_radius": 1.68,
		"base_intensity": 0.34,
		"enable_env_light": true,
		"env_light_energy": 0.52,
		"env_light_range": 9.5,
		"env_light_attenuation": 1.75,
		"env_light_offset": Vector3(0.0, 0.25, 0.85),
		"pulse_speed": 1.05,
		"accent_tint": CH1_SOFT_TURQUOISE,
		"accent_mix": 0.16,
		"env_light_base_color": CH1_WARM_CHAMPAGNE,
	}


# ==============================================================================
# 11. BLOOM & 16. COLOR GRADING
# ==============================================================================
const POST_PROCESS := {
	"tonemap_mode": Environment.TONE_MAPPER_AGX,
	"tonemap_exposure": 0.96,
	"tonemap_white": 6.0,
	"fog_depth_curve": 0.78,
	"adjustment_brightness": 0.99,
	"adjustment_contrast": 1.02,
	"adjustment_saturation": 1.05,
}


static func get_bloom_tier_config(effective_tier: int) -> Dictionary:
	match clampi(effective_tier, 0, 2):
		2:
			return {
				"intensity": 0.52,
				"strength": 0.55,
				"bloom": 0.0,
				"hdr_threshold": 1.25,
				"hdr_scale": 1.45,
				"hdr_luminance_cap": 3.8,
				"levels": [0.0, 0.26, 0.58, 0.48, 0.26, 0.08, 0.0],
			}
		1:
			return {
				"intensity": 0.48,
				"strength": 0.52,
				"bloom": 0.0,
				"hdr_threshold": 1.28,
				"hdr_scale": 1.40,
				"hdr_luminance_cap": 3.6,
				"levels": [0.0, 0.22, 0.52, 0.40, 0.18, 0.0, 0.0],
			}
		_:
			return {
				"intensity": 0.44,
				"strength": 0.48,
				"bloom": 0.0,
				"hdr_threshold": 1.30,
				"hdr_scale": 1.35,
				"hdr_luminance_cap": 3.4,
				"levels": [0.0, 0.18, 0.46, 0.26, 0.0, 0.0, 0.0],
			}


static func get_color_grading_config(chapter: int, quality_tier: int) -> Dictionary:
	var veil := 0.025 if quality_tier == 2 else (0.020 if quality_tier == 1 else 0.015)
	var grade := 0.85 if quality_tier == 2 else (0.80 if quality_tier == 1 else 0.74)
	if chapter == 2:
		return {
			"diffusion_tint": CH2_PALE_MOONLIGHT,
			"golden_scatter_tint": CH2_LAVENDER_MIST,
			"amber_veil_tint": CH2_SOFT_MOONLIT_BLUE.lerp(CH2_DEEP_MIDNIGHT, 0.35),
			"sun_screen_pos": Vector2(0.64, 0.16),
			"nocturnal_mode": 1.0,
			"golden_veil_strength": veil,
			"grading_strength": grade,
		}
	return {
		"diffusion_tint": CH1_WARM_CHAMPAGNE,
		"golden_scatter_tint": CH1_SOFT_SUNLIGHT,
		"amber_veil_tint": CH1_ATMOSPHERIC_TEAL.lerp(CH1_WARM_CHAMPAGNE, 0.42),
		"sun_screen_pos": Vector2(0.26, 0.06),
		"nocturnal_mode": 0.0,
		"golden_veil_strength": veil,
		"grading_strength": grade,
	}


# ==============================================================================
# 12. BOKEH
# ==============================================================================
const BOKEH_SETTINGS := {
	"focal_plane_z": 0.0,
	"focal_deadzone": 2.15,
	"bg_blur_range": 10.2,
	"fg_blur_range": 3.4,
	"far_count": 16,
	"bg_count": 16,
	"mid_fg_count": 7,
	"fg_count": 8,
}


static func get_bokeh_palette(nocturnal: bool) -> Dictionary:
	if nocturnal:
		return {
			"primary": CH2_PALE_MOONLIGHT,
			"secondary": CH2_LAVENDER_MIST,
			"tertiary": CH2_DESATURATED_SILVER,
			"warm_accent": CH2_SPIRITUAL_GOLD,
			"shaft_core": CH2_PALE_MOONLIGHT.lerp(Color.WHITE, 0.35),
			"shaft_ray": CH2_PALE_MOONLIGHT,
			"shaft_mid": CH2_LAVENDER_MIST,
			"shaft_edge": CH2_DESATURATED_SILVER,
			"shaft_scatter": CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.45),
			"shaft_mist_scatter": CH2_SOFT_MOONLIT_BLUE.lerp(CH2_PALE_MOONLIGHT, 0.32),
		}
	return {
		"primary": CH1_SOFT_SUNLIGHT,
		"secondary": CH1_WARM_CHAMPAGNE,
		"tertiary": CH1_SOFT_TURQUOISE,
		"warm_accent": CH1_WARM_CHAMPAGNE.lerp(CH1_SOFT_SUNLIGHT, 0.5),
		"subtle_silver": CH1_SOFT_TURQUOISE.lerp(Color.WHITE, 0.52),
		"shaft_core": CH1_SOFT_SUNLIGHT.lerp(Color.WHITE, 0.32),
		"shaft_ray": CH1_SOFT_SUNLIGHT,
		"shaft_mid": CH1_WARM_CHAMPAGNE,
		"shaft_edge": CH1_WARM_CHAMPAGNE.lerp(CH1_NATURAL_MOSS, 0.14),
		"shaft_scatter": CH1_ATMOSPHERIC_TEAL.lerp(CH1_WARM_CHAMPAGNE, 0.38),
		"shaft_mist_scatter": CH1_SOFT_TURQUOISE,
	}


# ==============================================================================
# 13. ATMOSPHERIC DEPTH (12-Layer Parallax & Sky)
# ==============================================================================
static func get_sky_and_depth_palette(nocturnal: bool) -> Dictionary:
	if nocturnal:
		return {
			"atmospheric_fog": CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.16),
			"zenith": CH2_DEEP_MIDNIGHT.darkened(0.56),
			"mid_sky": CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.12),
			"ocean_sky": CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.32),
			"horizon": CH2_SOFT_MOONLIT_BLUE.lerp(CH2_LAVENDER_MIST, 0.25),
			"moon_color": CH2_PALE_MOONLIGHT,
			"lavender_glow": CH2_LAVENDER_MIST,
			"cyan_glow": CH2_DESATURATED_SILVER,
			"mountains_tint": Color(CH2_SOFT_MOONLIT_BLUE.r, CH2_SOFT_MOONLIT_BLUE.g, CH2_SOFT_MOONLIT_BLUE.b, 0.92),
			"distant_forest_tint": Color(CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.58).r, CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.58).g, CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.58).b, 0.92),
			"bg_trees_tint": Color(CH2_SOFT_MOONLIT_BLUE.lerp(CH2_DESATURATED_SILVER, 0.28).r, CH2_SOFT_MOONLIT_BLUE.lerp(CH2_DESATURATED_SILVER, 0.28).g, CH2_SOFT_MOONLIT_BLUE.lerp(CH2_DESATURATED_SILVER, 0.28).b, 0.90),
			"warm_mist_far": CH2_LAVENDER_MIST.lerp(CH2_PALE_MOONLIGHT, 0.22),
			"warm_mist_mid": CH2_PALE_MOONLIGHT.lerp(CH2_LAVENDER_MIST, 0.32),
			"mist_deep_color": Color(CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.28).r, CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.28).g, CH2_DEEP_MIDNIGHT.lerp(CH2_LAVENDER_MIST, 0.28).b, 1.0),
			"mist_far_color": Color(CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.32).r, CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.32).g, CH2_DEEP_MIDNIGHT.lerp(CH2_SOFT_MOONLIT_BLUE, 0.32).b, 1.0),
			"mist_mid_color": Color(CH2_SOFT_MOONLIT_BLUE.lerp(CH2_LAVENDER_MIST, 0.24).r, CH2_SOFT_MOONLIT_BLUE.lerp(CH2_LAVENDER_MIST, 0.24).g, CH2_SOFT_MOONLIT_BLUE.lerp(CH2_LAVENDER_MIST, 0.24).b, 1.0),
		}
	return {
		"atmospheric_fog": CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.56),
		"zenith": CH1_DARK_EMERALD.darkened(0.58),
		"mid_sky": CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.55),
		"horizon": CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.58),
		"sun_glow": CH1_SOFT_SUNLIGHT,
		"mountains_tint": Color(CH1_SOFT_TURQUOISE.r, CH1_SOFT_TURQUOISE.g, CH1_SOFT_TURQUOISE.b, 0.90),
		"distant_forest_tint": Color(CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.52).r, CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.52).g, CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.52).b, 0.90),
		"bg_trees_tint": Color(CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.38).r, CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.38).g, CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.38).b, 0.90),
		"warm_mist_far": CH1_WARM_CHAMPAGNE,
		"warm_mist_mid": CH1_SOFT_SUNLIGHT,
		"mist_deep_color": Color(CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.62).r, CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.62).g, CH1_DARK_EMERALD.lerp(CH1_ATMOSPHERIC_TEAL, 0.62).b, 1.0),
		"mist_far_color": Color(CH1_ATMOSPHERIC_TEAL.r, CH1_ATMOSPHERIC_TEAL.g, CH1_ATMOSPHERIC_TEAL.b, 1.0),
		"mist_mid_color": Color(CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.45).r, CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.45).g, CH1_ATMOSPHERIC_TEAL.lerp(CH1_SOFT_TURQUOISE, 0.45).b, 1.0),
	}


# ==============================================================================
# 14. PARTICLE DENSITY
# ==============================================================================
const PARTICLE_DENSITY := {
	"firefly_max": 24,
	"insect_max": 8,
	"moss_fleck_max": 24,
	"region_spore_amount": 38,
	"region_seed_amount": 42,
	"region_pollen_amount": 38,
	"region_crystal_dust_amount": 34,
	"region_shimmer_amount": 22,
	"region_memory_mote_amount": 34,
	"region_falling_leaf_amount": 26,
	"tier_scale_cinematic": 1.0,
	"tier_scale_high": 0.75,
	"tier_scale_balanced": 0.48,
}


static func get_particle_tier_scale(quality_tier: int) -> float:
	match clampi(quality_tier, 0, 2):
		2:
			return float(PARTICLE_DENSITY["tier_scale_cinematic"])
		1:
			return float(PARTICLE_DENSITY["tier_scale_high"])
		_:
			return float(PARTICLE_DENSITY["tier_scale_balanced"])


# ==============================================================================
# 15. SHADOW SOFTNESS
# ==============================================================================
static func get_shadow_settings(shadow_tier: int) -> Dictionary:
	match clampi(shadow_tier, 0, 2):
		2:
			return {
				"shadow_blur": 2.4,
				"directional_max_distance": 72.0,
				"directional_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
				"directional_atlas_size": 2048,
				"positional_atlas_size": 1024,
			}
		1:
			return {
				"shadow_blur": 1.6,
				"directional_max_distance": 56.0,
				"directional_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
				"directional_atlas_size": 1024,
				"positional_atlas_size": 512,
			}
		_:
			return {
				"shadow_blur": 1.0,
				"directional_max_distance": 44.0,
				"directional_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
				"directional_atlas_size": 512,
				"positional_atlas_size": 256,
			}
