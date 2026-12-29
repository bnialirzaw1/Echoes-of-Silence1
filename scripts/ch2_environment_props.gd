class_name Ch2EnvironmentProps
extends RefCounted
## Section 04: Chapter 02 Nocturnal Moonlit Environmental Art Elements & Reskinning Factory.
## Provides shared, cached WebGL2-friendly builders for:
## - Silver spiderweb bridges (decorative & catenary woven silk spans)
## - Hanging silk curtains (billowing silver-lavender veils)
## - Transparent glass-like dew drops (refractive glass_droplet_crystal.gdshader)
## - Bioluminescent lavender flowers (#BCA6EF + #83DCEB)
## - Luminous blue mushrooms (#83DCEB + deep nocturnal blue)
## - Dark reflective lakes (#17132D / #10263C / #DCE7F2 reflections)
## - Broken marble ruins & Forgotten statues (weathered moonlit silver marble)
## - Hanging lantern-like cocoons (gently swaying & pulsing silk lanterns)
## - Nocturnal reskinning helpers for Chapter 02 platforms, god rays, waterfalls & water pools.

const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"
const WATER_SHADER_PATH := "res://assets/shaders/water_pool.gdshader"
const SILVER_SILK_SHADER_PATH := "res://assets/shaders/silver_thread_silk.gdshader"
const GOD_RAY_SHADER_PATH := "res://assets/shaders/god_ray.gdshader"

static var _plat_bark_mat: ShaderMaterial = null
static var _plat_moss_mat: ShaderMaterial = null
static var _marble_mat: StandardMaterial3D = null
static var _marble_moss_mat: StandardMaterial3D = null
static var _silk_curtain_mat: Material = null
static var _silk_strand_mat: Material = null
static var _ethereal_silk_mat: ShaderMaterial = null
static var _corrupted_silk_mat: ShaderMaterial = null
static var _dew_mat: ShaderMaterial = null
static var _lavender_petal_mat: StandardMaterial3D = null
static var _lavender_core_mat: StandardMaterial3D = null
static var _blue_mush_cap_mat: StandardMaterial3D = null
static var _blue_mush_stem_mat: StandardMaterial3D = null
static var _cocoon_mat: StandardMaterial3D = null
static var _dark_lake_mat: ShaderMaterial = null


static func get_silk_strand_material() -> Material:
	_ensure_mats()
	return _silk_strand_mat


static func get_silk_curtain_material() -> Material:
	_ensure_mats()
	return _silk_curtain_mat


static func get_ethereal_silk_material() -> ShaderMaterial:
	_ensure_mats()
	return _ethereal_silk_mat


static func get_corrupted_silk_material() -> ShaderMaterial:
	_ensure_mats()
	return _corrupted_silk_mat


static func get_dew_material() -> ShaderMaterial:
	_ensure_mats()
	return _dew_mat


static func update_dark_lake_lumi(lumi_pos: Vector3, lumi_glow: float) -> void:
	if _dark_lake_mat != null:
		_dark_lake_mat.set_shader_parameter("lumi_world_pos", lumi_pos)
		_dark_lake_mat.set_shader_parameter("lumi_glow_strength", clampf(lumi_glow * 1.15, 0.25, 1.85))


static func _ensure_mats() -> void:
	if _plat_bark_mat == null:
		_plat_bark_mat = OrganicPlatformBuilder.get_platform_bark_material(true, EnvironmentConfig.CH2_PALE_MOONLIGHT, false)
	if _plat_moss_mat == null:
		_plat_moss_mat = OrganicPlatformBuilder.get_moss_cap_material(true)
	if _marble_mat == null:
		_marble_mat = StandardMaterial3D.new()
		_marble_mat.albedo_color = EnvironmentConfig.CH2_SOFT_MOONLIT_BLUE.lerp(EnvironmentConfig.CH2_DESATURATED_SILVER, 0.38)
		_marble_mat.roughness = 0.88
		_marble_mat.metallic = 0.0
		_marble_mat.metallic_specular = 0.08
		_marble_mat.emission_enabled = true
		_marble_mat.emission = EnvironmentConfig.CH2_DEEP_MIDNIGHT
		_marble_mat.emission_energy_multiplier = 0.14
	if _marble_moss_mat == null:
		_marble_moss_mat = StandardMaterial3D.new()
		_marble_moss_mat.albedo_color = EnvironmentConfig.CH2_DEEP_MIDNIGHT.lerp(EnvironmentConfig.CH2_SOFT_MOONLIT_BLUE, 0.48)
		_marble_moss_mat.metallic = 0.0
		_marble_moss_mat.roughness = 0.98
		_marble_moss_mat.metallic_specular = 0.04

	var silk_sh: Shader = load(SILVER_SILK_SHADER_PATH) if ResourceLoader.exists(SILVER_SILK_SHADER_PATH) else null
	if _silk_curtain_mat == null:
		if silk_sh != null:
			var scm := ShaderMaterial.new()
			scm.shader = silk_sh
			scm.set_shader_parameter("silk_base_color", EnvironmentConfig.CH2_PALE_MOONLIGHT)
			scm.set_shader_parameter("moonlight_tint", EnvironmentConfig.CH2_DESATURATED_SILVER)
			scm.set_shader_parameter("gold_aura_tint", EnvironmentConfig.CH2_SPIRITUAL_GOLD)
			scm.set_shader_parameter("base_alpha", 0.34)
			scm.set_shader_parameter("edge_softness", 2.2)
			scm.set_shader_parameter("fresnel_power", 2.0)
			scm.set_shader_parameter("fresnel_strength", 1.30)
			scm.set_shader_parameter("iridescence_strength", 0.78)
			scm.set_shader_parameter("dispersion_strength", 0.48)
			scm.set_shader_parameter("transmission_strength", 1.10)
			scm.set_shader_parameter("droplet_density", 2.8)
			scm.set_shader_parameter("droplet_speed", 0.34)
			scm.set_shader_parameter("droplet_glow", 1.35)
			scm.set_shader_parameter("wind_sway_amp", 0.065)
			scm.set_shader_parameter("anchor_mode", 1.0)
			_silk_curtain_mat = scm
		else:
			var fallback_c := StandardMaterial3D.new()
			fallback_c.albedo_color = Color(EnvironmentConfig.CH2_PALE_MOONLIGHT.r, EnvironmentConfig.CH2_PALE_MOONLIGHT.g, EnvironmentConfig.CH2_PALE_MOONLIGHT.b, 0.20)
			fallback_c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fallback_c.cull_mode = BaseMaterial3D.CULL_DISABLED
			fallback_c.emission_enabled = true
			fallback_c.emission = EnvironmentConfig.CH2_LAVENDER_MIST
			fallback_c.emission_energy_multiplier = 0.65
			_silk_curtain_mat = fallback_c

	if _silk_strand_mat == null:
		if silk_sh != null:
			var ssm := ShaderMaterial.new()
			ssm.shader = silk_sh
			ssm.set_shader_parameter("silk_base_color", EnvironmentConfig.CH2_PALE_MOONLIGHT)
			ssm.set_shader_parameter("moonlight_tint", EnvironmentConfig.CH2_DESATURATED_SILVER)
			ssm.set_shader_parameter("gold_aura_tint", EnvironmentConfig.CH2_SPIRITUAL_GOLD)
			ssm.set_shader_parameter("base_alpha", 0.52)
			ssm.set_shader_parameter("edge_softness", 1.85)
			ssm.set_shader_parameter("fresnel_power", 2.2)
			ssm.set_shader_parameter("fresnel_strength", 1.15)
			ssm.set_shader_parameter("iridescence_strength", 0.76)
			ssm.set_shader_parameter("dispersion_strength", 0.45)
			ssm.set_shader_parameter("transmission_strength", 1.05)
			ssm.set_shader_parameter("droplet_density", 4.0)
			ssm.set_shader_parameter("droplet_speed", 0.45)
			ssm.set_shader_parameter("droplet_glow", 1.55)
			ssm.set_shader_parameter("wind_sway_amp", 0.032)
			ssm.set_shader_parameter("anchor_mode", 0.0)
			_silk_strand_mat = ssm
		else:
			var fallback_s := StandardMaterial3D.new()
			fallback_s.albedo_color = Color(EnvironmentConfig.CH2_PALE_MOONLIGHT.r, EnvironmentConfig.CH2_PALE_MOONLIGHT.g, EnvironmentConfig.CH2_PALE_MOONLIGHT.b, 0.56)
			fallback_s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fallback_s.emission_enabled = true
			fallback_s.emission = EnvironmentConfig.CH2_DESATURATED_SILVER
			fallback_s.emission_energy_multiplier = 1.25
			fallback_s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_silk_strand_mat = fallback_s

	if _ethereal_silk_mat == null and silk_sh != null:
		_ethereal_silk_mat = ShaderMaterial.new()
		_ethereal_silk_mat.shader = silk_sh
		_ethereal_silk_mat.set_shader_parameter("silk_base_color", EnvironmentConfig.CH2_PALE_MOONLIGHT)
		_ethereal_silk_mat.set_shader_parameter("moonlight_tint", EnvironmentConfig.CH2_DESATURATED_SILVER)
		_ethereal_silk_mat.set_shader_parameter("gold_aura_tint", EnvironmentConfig.CH2_SPIRITUAL_GOLD)
		_ethereal_silk_mat.set_shader_parameter("base_alpha", 0.74)
		_ethereal_silk_mat.set_shader_parameter("iridescence_strength", 0.92)
		_ethereal_silk_mat.set_shader_parameter("dispersion_strength", 0.62)
		_ethereal_silk_mat.set_shader_parameter("fresnel_strength", 1.65)
		_ethereal_silk_mat.set_shader_parameter("droplet_density", 4.5)
		_ethereal_silk_mat.set_shader_parameter("droplet_speed", 0.52)
		_ethereal_silk_mat.set_shader_parameter("light_reveal_mode", 1.0)
		_ethereal_silk_mat.set_shader_parameter("reveal_radius", 10.5)
		_ethereal_silk_mat.set_shader_parameter("wind_sway_amp", 0.04)

	if _corrupted_silk_mat == null and silk_sh != null:
		_corrupted_silk_mat = ShaderMaterial.new()
		_corrupted_silk_mat.shader = silk_sh
		_corrupted_silk_mat.set_shader_parameter("silk_base_color", EnvironmentConfig.CH2_LAVENDER_MIST)
		_corrupted_silk_mat.set_shader_parameter("corrupted_tint", Color(0.48, 0.22, 0.72))
		_corrupted_silk_mat.set_shader_parameter("corruption_amount", 0.85)
		_corrupted_silk_mat.set_shader_parameter("base_alpha", 0.78)
		_corrupted_silk_mat.set_shader_parameter("fresnel_strength", 1.50)
		_corrupted_silk_mat.set_shader_parameter("iridescence_strength", 0.65)
		_corrupted_silk_mat.set_shader_parameter("droplet_density", 2.2)
		_corrupted_silk_mat.set_shader_parameter("wind_sway_amp", 0.03)

	if _dew_mat == null and ResourceLoader.exists(GLASS_SHADER_PATH):
		var sh: Shader = load(GLASS_SHADER_PATH)
		if sh != null:
			_dew_mat = ShaderMaterial.new()
			_dew_mat.shader = sh
			_dew_mat.set_shader_parameter("body_tint", EnvironmentConfig.CH2_PALE_MOONLIGHT)
			_dew_mat.set_shader_parameter("transmission_color", EnvironmentConfig.CH2_DESATURATED_SILVER)
			_dew_mat.set_shader_parameter("sun_glint_color", EnvironmentConfig.CH2_SPIRITUAL_GOLD)
			_dew_mat.set_shader_parameter("refraction_strength", 0.038)
			_dew_mat.set_shader_parameter("fresnel_power", 2.1)
			_dew_mat.set_shader_parameter("fresnel_strength", 1.32)
			_dew_mat.set_shader_parameter("iridescence_strength", 0.72)
			_dew_mat.set_shader_parameter("core_glow_energy", 0.65)
			_dew_mat.set_shader_parameter("base_alpha", 0.84)
			_dew_mat.set_shader_parameter("roughness_val", 0.03)
			_dew_mat.set_shader_parameter("gold_fresnel_mix", 0.32)
			_dew_mat.set_shader_parameter("sunbeam_sparkle_strength", 1.35)
	if _lavender_petal_mat == null:
		_lavender_petal_mat = StandardMaterial3D.new()
		_lavender_petal_mat.albedo_color = EnvironmentConfig.CH2_LAVENDER_MIST
		_lavender_petal_mat.emission_enabled = true
		_lavender_petal_mat.emission = EnvironmentConfig.CH2_LAVENDER_MIST
		_lavender_petal_mat.emission_energy_multiplier = 1.15
		_lavender_petal_mat.roughness = 0.30
		_lavender_petal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if _lavender_core_mat == null:
		_lavender_core_mat = StandardMaterial3D.new()
		_lavender_core_mat.albedo_color = EnvironmentConfig.CH2_PALE_MOONLIGHT
		_lavender_core_mat.emission_enabled = true
		_lavender_core_mat.emission = EnvironmentConfig.CH2_DESATURATED_SILVER
		_lavender_core_mat.emission_energy_multiplier = 1.45
		_lavender_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _blue_mush_cap_mat == null:
		_blue_mush_cap_mat = StandardMaterial3D.new()
		_blue_mush_cap_mat.albedo_color = EnvironmentConfig.CH2_SOFT_MOONLIT_BLUE.lerp(EnvironmentConfig.CH2_DESATURATED_SILVER, 0.25)
		_blue_mush_cap_mat.emission_enabled = true
		_blue_mush_cap_mat.emission = EnvironmentConfig.CH2_DESATURATED_SILVER
		_blue_mush_cap_mat.emission_energy_multiplier = 1.10
		_blue_mush_cap_mat.roughness = 0.28
	if _blue_mush_stem_mat == null:
		_blue_mush_stem_mat = StandardMaterial3D.new()
		_blue_mush_stem_mat.albedo_color = EnvironmentConfig.CH2_PALE_MOONLIGHT
		_blue_mush_stem_mat.emission_enabled = true
		_blue_mush_stem_mat.emission = Color(0.45, 0.62, 0.86)
		_blue_mush_stem_mat.emission_energy_multiplier = 0.40
		_blue_mush_stem_mat.roughness = 0.65
	if _cocoon_mat == null:
		_cocoon_mat = StandardMaterial3D.new()
		_cocoon_mat.albedo_color = Color(0.82, 0.78, 0.96, 0.84)
		_cocoon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cocoon_mat.emission_enabled = true
		_cocoon_mat.emission = Color(0.72, 0.64, 0.94)
		_cocoon_mat.emission_energy_multiplier = 1.15
		_cocoon_mat.roughness = 0.38
	if _dark_lake_mat == null and ResourceLoader.exists(WATER_SHADER_PATH):
		var wsh: Shader = load(WATER_SHADER_PATH)
		if wsh != null:
			_dark_lake_mat = ShaderMaterial.new()
			_dark_lake_mat.shader = wsh
			_dark_lake_mat.set_shader_parameter("deep_color", Color(0.032, 0.028, 0.082))      # Deep moonlit obsidian-indigo
			_dark_lake_mat.set_shader_parameter("reflect_color", Color(0.48, 0.58, 0.86))       # Crisp cold silver-lavender moon reflection
			_dark_lake_mat.set_shader_parameter("caustic_color", Color(0.514, 0.863, 0.94))     # #83DCEB Glass cyan caustics
			_dark_lake_mat.set_shader_parameter("gold_sun_color", Color(0.88, 0.93, 1.0))       # Cold silver moonlit specular crests
			_dark_lake_mat.set_shader_parameter("gold_caustic_color", Color(0.76, 0.86, 1.0))   # Secondary silver-blue caustics
			_dark_lake_mat.set_shader_parameter("gold_reflect_strength", 1.12)
			_dark_lake_mat.set_shader_parameter("gold_caustic_strength", 0.92)
			_dark_lake_mat.set_shader_parameter("flow_speed", 0.48)
			_dark_lake_mat.set_shader_parameter("ripple_scale", 6.4)
			_dark_lake_mat.set_shader_parameter("alpha_strength", 0.93)


static func apply_nocturnal_platform_skin(plat: Node3D) -> void:
	_ensure_mats()
	# Defer one frame so mossy_surface.gd's _ready() finishes swapping archetypes & dressings first
	if plat.is_inside_tree():
		plat.call_deferred("set_meta", "_ch2_skinned", true)
	var skinner := _Ch2PlatformSkinner.new()
	plat.add_child(skinner)


static func _skin_platform_recursive(node: Node) -> void:
	_ensure_mats()
	for child in node.get_children():
		if child.name == "NaturalPlatformVisual":
			OrganicPlatformBuilder.reskin_nocturnal(node)
			continue
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var n_low := mi.name.to_lower()
			if n_low.contains("shallowpool") or n_low.contains("poolmesh"):
				if _dark_lake_mat != null:
					mi.material_override = _dark_lake_mat
			elif n_low.contains("flower") or n_low.contains("petal") or n_low.contains("blossom"):
				mi.material_override = _lavender_petal_mat
			elif n_low.contains("crystal"):
				if _dew_mat != null:
					mi.material_override = _dew_mat
			elif n_low.contains("vine"):
				mi.material_override = _silk_strand_mat
			elif n_low.contains("contactshadow"):
				continue
			elif n_low.contains("moss") and not n_low.begins_with("mossplat"):
				if _plat_moss_mat != null:
					mi.material_override = _plat_moss_mat
			elif not n_low.contains("cavit"):
				if _plat_bark_mat != null:
					mi.material_override = _plat_bark_mat
		_skin_platform_recursive(child)


static var _noct_god_ray_mat: ShaderMaterial = null
static var _noct_moonbeam_mats: Array[ShaderMaterial] = []
static var _noct_waterfall_mat: ShaderMaterial = null
static var _unit_quad_mesh: QuadMesh = null
static var _unit_plane_mesh: PlaneMesh = null
static var _unit_cyl_mesh: CylinderMesh = null
static var _unit_droplet_mesh: SphereMesh = null
static var _cocoon_body_mesh: SphereMesh = null
static var _cocoon_core_mesh: SphereMesh = null
static var _flower_cluster_variants: Array[ArrayMesh] = []
static var _mushroom_cluster_variants: Array[ArrayMesh] = []


static func _ensure_shared_prop_meshes() -> void:
	if _unit_quad_mesh == null:
		_unit_quad_mesh = QuadMesh.new()
		_unit_quad_mesh.size = Vector2(1.0, 1.0)
	if _unit_plane_mesh == null:
		_unit_plane_mesh = PlaneMesh.new()
		_unit_plane_mesh.size = Vector2(1.0, 1.0)
	if _unit_cyl_mesh == null:
		_unit_cyl_mesh = CylinderMesh.new()
		_unit_cyl_mesh.top_radius = 1.0
		_unit_cyl_mesh.bottom_radius = 1.0
		_unit_cyl_mesh.height = 1.0
		_unit_cyl_mesh.radial_segments = 5
	if _unit_droplet_mesh == null:
		_unit_droplet_mesh = SphereMesh.new()
		_unit_droplet_mesh.radius = 0.052
		_unit_droplet_mesh.height = 0.12
		_unit_droplet_mesh.radial_segments = 6
		_unit_droplet_mesh.rings = 4
	if _cocoon_body_mesh == null:
		_cocoon_body_mesh = SphereMesh.new()
		_cocoon_body_mesh.radius = 0.38
		_cocoon_body_mesh.height = 1.15
		_cocoon_body_mesh.radial_segments = 10
		_cocoon_body_mesh.rings = 6
	if _cocoon_core_mesh == null:
		_cocoon_core_mesh = SphereMesh.new()
		_cocoon_core_mesh.radius = 0.16
		_cocoon_core_mesh.height = 0.38
		_cocoon_core_mesh.radial_segments = 8
		_cocoon_core_mesh.rings = 5


static func _append_silk_segment_to_st(st: SurfaceTool, p0: Vector3, p1: Vector3, rad: float) -> void:
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.02:
		return
	var mid := (p0 + p1) * 0.5
	var up := diff / length
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var right := up.cross(ref).normalized()
	var fwd := right.cross(up).normalized()
	var basis := Basis(right * rad, up * length, fwd * rad)
	st.append_from(_unit_cyl_mesh, 0, Transform3D(basis, mid))


static func apply_nocturnal_god_ray(ray: Node3D) -> void:
	if ray is MeshInstance3D:
		var mi := ray as MeshInstance3D
		if _noct_god_ray_mat == null and mi.mesh != null and mi.mesh.surface_get_material(0) is ShaderMaterial:
			var sm := (mi.mesh.surface_get_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
			sm.set_shader_parameter("pearl_core_color", Color(0.92, 0.96, 1.0))      # Bright silver-pearl moonlight core
			sm.set_shader_parameter("ray_color", Color(0.78, 0.88, 1.0))             # Cold silver moonbeam
			sm.set_shader_parameter("mid_gold_color", Color(0.66, 0.72, 0.96))       # Dreamlike silver-lavender
			sm.set_shader_parameter("honey_color", Color(0.46, 0.80, 0.92))          # Glass cyan edge scatter
			sm.set_shader_parameter("scatter_tint", Color(0.14, 0.20, 0.42))         # Deep nocturnal indigo scatter
			sm.set_shader_parameter("mist_scatter_tint", Color(0.56, 0.88, 0.98))    # Illuminated silver mist
			sm.set_shader_parameter("intensity", 0.36)
			sm.set_shader_parameter("beam_softness", 0.95)
			sm.set_shader_parameter("canopy_occlusion", 0.72)
			sm.set_shader_parameter("mist_interaction", 0.74)
			sm.set_shader_parameter("dust_intensity", 1.18)
			_noct_god_ray_mat = sm
		if _noct_god_ray_mat != null:
			mi.material_override = _noct_god_ray_mat
		ray.rotation.z = -absf(ray.rotation.z)


static func create_volumetric_moonbeam(pos: Vector3, width: float = 11.0, height: float = 22.0, angle_deg: float = -18.0, seed_val: int = 1) -> MeshInstance3D:
	## Section 07: Wide diffused volumetric silver moonbeam using shared cached QuadMesh & 3 phase-bucketed ShaderMaterials.
	_ensure_shared_prop_meshes()
	if _noct_moonbeam_mats.is_empty() and ResourceLoader.exists(GOD_RAY_SHADER_PATH):
		var sh: Shader = load(GOD_RAY_SHADER_PATH)
		if sh != null:
			for k in range(3):
				var sm := ShaderMaterial.new()
				sm.shader = sh
				sm.set_shader_parameter("pearl_core_color", Color(0.92, 0.96, 1.0))
				sm.set_shader_parameter("ray_color", Color(0.76, 0.87, 1.0))
				sm.set_shader_parameter("mid_gold_color", Color(0.64, 0.70, 0.95))
				sm.set_shader_parameter("honey_color", Color(0.45, 0.78, 0.92))
				sm.set_shader_parameter("scatter_tint", Color(0.13, 0.19, 0.40))
				sm.set_shader_parameter("mist_scatter_tint", Color(0.58, 0.90, 0.98))
				sm.set_shader_parameter("intensity", 0.24)
				sm.set_shader_parameter("beam_softness", 1.08)
				sm.set_shader_parameter("shaft_sharpness", 1.15)
				sm.set_shader_parameter("canopy_occlusion", 0.74)
				sm.set_shader_parameter("mist_interaction", 0.78)
				sm.set_shader_parameter("dust_intensity", 1.25)
				sm.set_shader_parameter("distance_fade_power", 0.85)
				sm.set_shader_parameter("depth_fade_distance", 2.8)
				sm.set_shader_parameter("phase_offset", float(k) * 2.09)
				_noct_moonbeam_mats.append(sm)
	var mi := MeshInstance3D.new()
	mi.name = "VolumetricMoonbeam"
	mi.mesh = _unit_quad_mesh
	mi.scale = Vector3(width, height, 1.0)
	mi.position = pos
	mi.rotation_degrees = Vector3(0.0, 0.0, angle_deg)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 96.0
	if not _noct_moonbeam_mats.is_empty():
		mi.material_override = _noct_moonbeam_mats[posmod(seed_val, _noct_moonbeam_mats.size())]
	return mi


static func apply_nocturnal_waterfall(wf: Node3D) -> void:
	for child in wf.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.get_active_material(0)
			if mat is ShaderMaterial:
				if _noct_waterfall_mat == null:
					var sm := (mat as ShaderMaterial).duplicate() as ShaderMaterial
					sm.set_shader_parameter("deep_tint", Color(0.08, 0.18, 0.36, 1.0))
					sm.set_shader_parameter("foam_tint", Color(0.74, 0.86, 0.96, 1.0))
					_noct_waterfall_mat = sm
				mi.material_override = _noct_waterfall_mat
		apply_nocturnal_waterfall(child)


static func apply_nocturnal_water_pool(wp: Node3D) -> void:
	_ensure_mats()
	for child in wp.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.name.to_lower().contains("pool"):
				if _dark_lake_mat != null:
					mi.material_override = _dark_lake_mat
			else:
				if _plat_bark_mat != null:
					mi.material_override = _plat_bark_mat
		apply_nocturnal_water_pool(child)


static func create_dark_reflective_lake(pos: Vector3, size: Vector2) -> Node3D:
	_ensure_mats()
	_ensure_shared_prop_meshes()
	var root := Node3D.new()
	root.name = "DarkReflectiveLake"
	root.position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_plane_mesh
	mi.scale = Vector3(size.x, 1.0, size.y)
	if _dark_lake_mat != null:
		mi.material_override = _dark_lake_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 96.0
	root.add_child(mi)
	return root


static func create_spiderweb_bridge_decor(pos: Vector3, width: float = 9.0) -> Node3D:
	_ensure_mats()
	_ensure_shared_prop_meshes()
	var root := _Ch2SlidingDropletWeb.new()
	root.name = "SilverSpiderwebSpan"
	root.position = pos
	root.span_width = width
	root.sag_depth = 0.48

	# Static geometry batching: combine all ~36 catenary cables & cross-threads into ONE single ArrayMesh (1 draw call)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 12
	for rail in [-1.0, 1.0]:
		for i in range(segs):
			var t0 := float(i) / float(segs)
			var t1 := float(i + 1) / float(segs)
			var x0 := (t0 - 0.5) * width
			var x1 := (t1 - 0.5) * width
			var cat0 := -4.0 * t0 * (1.0 - t0) * 0.48
			var cat1 := -4.0 * t1 * (1.0 - t1) * 0.48
			var sag0 := cat0 + (0.68 if rail > 0.0 else 0.0)
			var sag1 := cat1 + (0.68 if rail > 0.0 else 0.0)
			var p0 := Vector3(x0, sag0, rail * 0.56)
			var p1 := Vector3(x1, sag1, rail * 0.56)
			_append_silk_segment_to_st(st, p0, p1, 0.017)
			if rail > 0.0 and i > 0 and i % 2 == 0:
				var bot_f := Vector3(x0, cat0, 0.56)
				var bot_b := Vector3(x0, cat0, -0.56)
				var top_b := Vector3(x0, sag0, -0.56)
				_append_silk_segment_to_st(st, p0, bot_f, 0.009)
				_append_silk_segment_to_st(st, top_b, bot_b, 0.009)
				if i % 4 == 0:
					_append_silk_segment_to_st(st, bot_f, bot_b, 0.008)
	var web_mi := MeshInstance3D.new()
	web_mi.name = "BatchedSpiderweb"
	web_mi.mesh = st.commit()
	web_mi.material_override = _silk_strand_mat
	web_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	web_mi.visibility_range_end = 78.0
	root.add_child(web_mi)

	# Add tiny refractive sliding water droplets gliding along the catenary silk cable (shared mesh)
	for d_idx in range(2):
		var drop := MeshInstance3D.new()
		drop.mesh = _unit_droplet_mesh
		if _dew_mat != null:
			drop.material_override = _dew_mat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.visibility_range_end = 56.0
		root.add_child(drop)
		root.register_catenary_droplet(drop, float(d_idx) * 0.48, 0.56 if d_idx % 2 == 0 else -0.56, 0.14 + float(d_idx) * 0.04)
	return root


static func _add_silk_segment(parent: Node3D, p0: Vector3, p1: Vector3, rad: float, custom_mat: Material = null) -> MeshInstance3D:
	_ensure_shared_prop_meshes()
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.02:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_cyl_mesh
	mi.material_override = custom_mat if custom_mat != null else _silk_strand_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 78.0
	var mid := (p0 + p1) * 0.5
	var up := diff / length
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var right := up.cross(ref).normalized()
	var fwd := right.cross(up).normalized()
	mi.transform = Transform3D(Basis(right * rad, up * length, fwd * rad), mid)
	parent.add_child(mi)
	return mi


static func create_hanging_silk_curtain(pos: Vector3, width: float = 3.2, height: float = 8.5, seed_val: int = 1) -> Node3D:
	_ensure_mats()
	_ensure_shared_prop_meshes()
	var curtain := _Ch2SwayProp.new()
	curtain.name = "HangingSilkCurtain"
	curtain.position = pos
	curtain.sway_phase = float(seed_val) * 1.73
	curtain.sway_bend = 0.14
	curtain.interactive_silk = true

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 409
	# Batch all vertical filaments + cross-strands into 1 ArrayMesh (7 draw calls -> 1 draw call)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strands := 4
	var tips: Array[Vector3] = []
	for i in range(strands):
		var frac := (float(i) / float(strands - 1)) - 0.5
		var arch := 1.0 - absf(frac) * 0.52
		var h := height * arch * rng.randf_range(0.76, 1.06)
		var sx := frac * width
		var sz := rng.randf_range(-0.24, 0.24)
		_append_silk_segment_to_st(st, Vector3(sx, 0.0, sz), Vector3(sx, -h, sz), 0.014)
		tips.append(Vector3(sx, -h * 0.62, sz))
		if i == 1:
			var drop := MeshInstance3D.new()
			drop.mesh = _unit_droplet_mesh
			if _dew_mat != null:
				drop.material_override = _dew_mat
			drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			drop.visibility_range_end = 56.0
			curtain.add_child(drop)
			curtain.register_sliding_droplet(drop, Vector3(sx, 0.0, sz), h * 0.85, rng.randf_range(0.0, 1.0), rng.randf_range(0.12, 0.24))
	for i in range(tips.size() - 1):
		_append_silk_segment_to_st(st, tips[i], tips[i + 1], 0.007)
	var mi := MeshInstance3D.new()
	mi.name = "BatchedSilkCurtain"
	mi.mesh = st.commit()
	mi.material_override = _silk_curtain_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 82.0
	curtain.add_child(mi)
	return curtain


static func create_dew_drop_cluster(pos: Vector3, seed_val: int = 1) -> Node3D:
	_ensure_mats()
	_ensure_shared_prop_meshes()
	var root := Node3D.new()
	root.name = "GlassDewDropCluster"
	root.position = pos
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 911
	var thread_st := SurfaceTool.new()
	thread_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(2):
		var r := rng.randf_range(0.08, 0.14)
		var len_t := rng.randf_range(0.7, 2.0)
		var ox := (float(i) - 0.5) * rng.randf_range(0.45, 0.80)
		var oz := rng.randf_range(-0.22, 0.22)
		var drop := MeshInstance3D.new()
		drop.mesh = _unit_droplet_mesh
		var sc := r / 0.052
		drop.scale = Vector3(sc, sc * 1.05, sc)
		drop.position = Vector3(ox, -len_t, oz)
		if _dew_mat != null:
			drop.material_override = _dew_mat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.visibility_range_end = 68.0
		root.add_child(drop)
		_append_silk_segment_to_st(thread_st, Vector3(ox, 0.0, oz), Vector3(ox, -len_t + r, oz), 0.007)
	var t_mi := MeshInstance3D.new()
	t_mi.mesh = thread_st.commit()
	t_mi.material_override = _silk_strand_mat
	t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t_mi.visibility_range_end = 68.0
	root.add_child(t_mi)
	return root


static func _ensure_batched_flower_variants() -> void:
	if not _flower_cluster_variants.is_empty():
		return
	_ensure_mats()
	var unit_stem := CylinderMesh.new()
	unit_stem.top_radius = 0.018
	unit_stem.bottom_radius = 0.026
	unit_stem.height = 1.0
	unit_stem.radial_segments = 5
	var unit_pet := SphereMesh.new()
	unit_pet.radius = 0.11
	unit_pet.height = 0.28
	unit_pet.radial_segments = 6
	unit_pet.rings = 4
	var unit_core := SphereMesh.new()
	unit_core.radius = 0.065
	unit_core.height = 0.13
	unit_core.radial_segments = 6
	unit_core.rings = 4

	for v in range(3):
		var rng := RandomNumberGenerator.new()
		rng.seed = 313 + v * 97
		var st_stem := SurfaceTool.new()
		st_stem.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_pet := SurfaceTool.new()
		st_pet.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_core := SurfaceTool.new()
		st_core.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count := 1 if v == 0 else 2
		for i in range(count):
			var fl_p := Vector3(rng.randf_range(-0.68, 0.68), 0.0, rng.randf_range(-0.36, 0.26))
			var h := rng.randf_range(0.42, 0.82)
			st_stem.append_from(unit_stem, 0, Transform3D(Basis.from_scale(Vector3(1.0, h, 1.0)), fl_p + Vector3(0.0, h * 0.5, 0.0)))
			var bl_p := fl_p + Vector3(0.0, h, 0.0)
			for p in range(5):
				var ang := (float(p) / 5.0) * TAU
				var pb := Basis.from_euler(Vector3(sin(ang) * 0.62, -ang, -cos(ang) * 0.62)).scaled(Vector3(0.65, 1.0, 0.24))
				var pp := bl_p + Vector3(cos(ang) * 0.11, 0.05, sin(ang) * 0.11)
				st_pet.append_from(unit_pet, 0, Transform3D(pb, pp))
			st_core.append_from(unit_core, 0, Transform3D(Basis.IDENTITY, bl_p))
		var mesh := ArrayMesh.new()
		st_stem.commit(mesh)
		mesh.surface_set_material(0, _blue_mush_stem_mat)
		st_pet.commit(mesh)
		mesh.surface_set_material(1, _lavender_petal_mat)
		st_core.commit(mesh)
		mesh.surface_set_material(2, _lavender_core_mat)
		_flower_cluster_variants.append(mesh)


static func create_lavender_flower_cluster(pos: Vector3, seed_val: int = 1) -> Node3D:
	_ensure_batched_flower_variants()
	var mi := MeshInstance3D.new()
	mi.name = "BioluminescentLavenderFlowers"
	mi.position = pos
	mi.mesh = _flower_cluster_variants[posmod(seed_val, _flower_cluster_variants.size())]
	if seed_val % 2 == 1:
		mi.scale.x = -1.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 68.0
	return mi


static func _ensure_batched_mushroom_variants() -> void:
	if not _mushroom_cluster_variants.is_empty():
		return
	_ensure_mats()
	var unit_stem := CylinderMesh.new()
	unit_stem.top_radius = 0.045
	unit_stem.bottom_radius = 0.075
	unit_stem.height = 0.42
	unit_stem.radial_segments = 6
	var unit_cap := SphereMesh.new()
	unit_cap.radius = 0.24
	unit_cap.height = 0.26
	unit_cap.radial_segments = 8
	unit_cap.rings = 5

	for v in range(3):
		var rng := RandomNumberGenerator.new()
		rng.seed = 577 + v * 109
		var st_stem := SurfaceTool.new()
		st_stem.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_cap := SurfaceTool.new()
		st_cap.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count := 2 if v < 2 else 3
		for i in range(count):
			var sc := rng.randf_range(0.55, 1.32)
			var mp := Vector3(rng.randf_range(-0.70, 0.70), 0.0, rng.randf_range(-0.40, 0.32))
			var m_rot := Basis.from_euler(Vector3(0.0, 0.0, rng.randf_range(-0.22, 0.22)))
			var m_xf := Transform3D(m_rot, mp)
			st_stem.append_from(unit_stem, 0, m_xf * Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3(0.0, 0.21 * sc, 0.0)))
			st_cap.append_from(unit_cap, 0, m_xf * Transform3D(Basis.from_scale(Vector3(1.15 * sc, 0.65 * sc, 1.15 * sc)), Vector3(0.0, 0.42 * sc, 0.0)))
		var mesh := ArrayMesh.new()
		st_stem.commit(mesh)
		mesh.surface_set_material(0, _blue_mush_stem_mat)
		st_cap.commit(mesh)
		mesh.surface_set_material(1, _blue_mush_cap_mat)
		_mushroom_cluster_variants.append(mesh)


static func create_luminous_blue_mushroom_cluster(pos: Vector3, seed_val: int = 1) -> Node3D:
	_ensure_batched_mushroom_variants()
	var mi := MeshInstance3D.new()
	mi.name = "LuminousBlueMushrooms"
	mi.position = pos
	mi.mesh = _mushroom_cluster_variants[posmod(seed_val, _mushroom_cluster_variants.size())]
	if seed_val % 2 == 1:
		mi.scale.x = -1.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	return mi


static var _cached_ancient_ruin: PackedScene = null
static var _cached_stone_arch: PackedScene = null
static var _cached_ruin_roots: PackedScene = null


static func _ensure_sculpted_ruins() -> void:
	if _cached_ancient_ruin == null and ResourceLoader.exists("res://scenes/ancient_ruin.tscn"):
		_cached_ancient_ruin = load("res://scenes/ancient_ruin.tscn")
	if _cached_stone_arch == null and ResourceLoader.exists("res://scenes/stone_arch.tscn"):
		_cached_stone_arch = load("res://scenes/stone_arch.tscn")
	if _cached_ruin_roots == null and ResourceLoader.exists("res://assets/models/root_ruin_wrap.glb"):
		_cached_ruin_roots = load("res://assets/models/root_ruin_wrap.glb")


static func _skin_nocturnal_ruin_recursive(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var n_low := mi.name.to_lower()
			if "moss" in n_low:
				mi.material_override = _plat_moss_mat if _plat_moss_mat != null else _marble_moss_mat
			elif "root" in n_low or "bark" in n_low:
				mi.material_override = _plat_bark_mat if _plat_bark_mat != null else _marble_mat
			else:
				mi.material_override = _marble_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 86.0
		_skin_nocturnal_ruin_recursive(child)


static func create_broken_marble_ruin(pos: Vector3, seed_val: int = 1) -> Node3D:
	_ensure_mats()
	_ensure_sculpted_ruins()
	var root := Node3D.new()
	root.name = "BrokenMarbleRuin"
	root.position = pos
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 733

	# Grounded organic cliff/rock foundation extending deeply downward so ruins never float
	TerrainGroundingHelper.build_grounded_ruin_pedestal(root, 4.8, 2.2, 13.0, seed_val, true)

	if _cached_ancient_ruin != null:
		var ruin := _cached_ancient_ruin.instantiate() as Node3D
		if ruin != null:
			ruin.name = "SculptedRuin"
			var sc := rng.randf_range(0.86, 1.12)
			ruin.scale = Vector3(sc if rng.randf() < 0.5 else -sc, sc, sc)
			ruin.position = Vector3(0.0, -0.15, 0.0)
			root.add_child(ruin)
			_skin_nocturnal_ruin_recursive(ruin)

	if _cached_ruin_roots != null:
		var wrap := _cached_ruin_roots.instantiate() as Node3D
		if wrap != null:
			wrap.name = "RuinWrapRoots"
			wrap.scale = Vector3(0.72, 0.72, 0.72)
			wrap.position = Vector3(0.0, -0.10, 0.15)
			root.add_child(wrap)
			_skin_nocturnal_ruin_recursive(wrap)

	# Draped silver silk thread across ruin arch
	_add_silk_segment(root, Vector3(-1.8, 3.2, 0.15), Vector3(1.8, 2.6, 0.15), 0.014)
	return root


static func create_forgotten_statue(pos: Vector3, seed_val: int = 1) -> Node3D:
	## Sculpted nocturnal moonlit shrine arch wrapped in ancient silver roots with a soft
	## spirit light (replaces primitive cylinder/sphere placeholder mannequin geometry).
	_ensure_mats()
	_ensure_shared_prop_meshes()
	_ensure_sculpted_ruins()
	var root := Node3D.new()
	root.name = "ForgottenShrine"
	root.position = pos
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 827

	# Grounded organic mossy rock foundation extending deeply into terrain/valley
	TerrainGroundingHelper.build_grounded_ruin_pedestal(root, 4.2, 2.0, 13.0, seed_val + 17, true)

	if _cached_stone_arch != null:
		var arch := _cached_stone_arch.instantiate() as Node3D
		if arch != null:
			arch.name = "SculptedShrineArch"
			var sc := rng.randf_range(0.58, 0.72)
			arch.scale = Vector3(sc if rng.randf() < 0.5 else -sc, sc, sc)
			arch.position = Vector3(0.0, -0.12, 0.0)
			root.add_child(arch)
			_skin_nocturnal_ruin_recursive(arch)
	elif _cached_ancient_ruin != null:
		var ruin := _cached_ancient_ruin.instantiate() as Node3D
		if ruin != null:
			ruin.name = "SculptedShrineRuin"
			ruin.scale = Vector3(0.85, 0.85, 0.85)
			root.add_child(ruin)
			_skin_nocturnal_ruin_recursive(ruin)

	# Subtle lavender moonlit spirit glow cradled inside the carved stone shrine (shared mesh)
	var orb := MeshInstance3D.new()
	orb.mesh = _cocoon_core_mesh
	orb.scale = Vector3(1.0, 0.84, 1.0)
	orb.position = Vector3(0.0, 1.55, 0.18)
	orb.material_override = _lavender_core_mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.visibility_range_end = 74.0
	root.add_child(orb)
	return root


static func create_hanging_lantern_cocoon(pos: Vector3, thread_len: float = 4.2, seed_val: int = 1) -> Node3D:
	_ensure_mats()
	_ensure_shared_prop_meshes()
	var lantern := _Ch2SwayProp.new()
	lantern.name = "HangingLanternCocoon"
	lantern.position = pos
	lantern.sway_phase = float(seed_val) * 2.13
	lantern.sway_bend = 0.14
	lantern.pulse_light = true

	# Suspension silver thread (shared unit cylinder)
	var th := MeshInstance3D.new()
	th.mesh = _unit_cyl_mesh
	th.scale = Vector3(0.013, thread_len, 0.013)
	th.position = Vector3(0.0, -thread_len * 0.5, 0.0)
	th.material_override = _silk_strand_mat
	th.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	th.visibility_range_end = 80.0
	lantern.add_child(th)

	# Translucent ovoid silk cocoon body (shared mesh)
	var body := MeshInstance3D.new()
	body.mesh = _cocoon_body_mesh
	body.position = Vector3(0.0, -thread_len - 0.45, 0.0)
	body.material_override = _cocoon_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.visibility_range_end = 80.0
	lantern.add_child(body)

	# Soft inner spirit glow (shared mesh)
	var core := MeshInstance3D.new()
	core.mesh = _cocoon_core_mesh
	core.position = body.position
	core.material_override = _lavender_core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.visibility_range_end = 72.0
	lantern.add_child(core)

	# Soft nocturnal lantern light (culled gently by distance_fade + RegionVisibilityOptimizer)
	var light := OmniLight3D.new()
	light.position = body.position + Vector3(0.0, 0.0, 0.45)
	light.light_color = Color(0.76, 0.72, 0.98) if (seed_val % 2 == 0) else Color(0.514, 0.863, 0.922)
	light.light_energy = 0.72
	light.omni_range = 6.5
	light.omni_attenuation = 1.65
	light.light_cull_mask = 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26.0
	light.distance_fade_length = 8.0
	lantern.add_child(light)
	lantern.lantern_light = light
	return lantern


class _Ch2PlatformSkinner extends Node:
	func _ready() -> void:
		call_deferred("_apply")

	func _apply() -> void:
		var p := get_parent()
		if is_instance_valid(p):
			Ch2EnvironmentProps._skin_platform_recursive(p)
		queue_free()


class _Ch2SwayProp extends Node3D:
	var sway_phase: float = 0.0
	var sway_bend: float = 0.12
	var pulse_light: bool = false
	var interactive_silk: bool = false
	var lantern_light: OmniLight3D = null
	var _angle: float = 0.0
	var _vel: float = 0.0
	var _t: float = 0.0
	var _droplets: Array[Dictionary] = []

	func _ready() -> void:
		if interactive_silk:
			add_to_group("interactive_silver_threads")

	func register_sliding_droplet(node: MeshInstance3D, top_pos: Vector3, travel_len: float, start_t: float, speed: float) -> void:
		_droplets.append({
			"node": node,
			"top": top_pos,
			"len": travel_len,
			"t": start_t,
			"spd": speed,
		})

	func on_magic_impulse(hit_pos: Vector3, strength: float = 1.0) -> void:
		var dx := global_position.x - hit_pos.x
		var dir := 1.0 if dx >= 0.0 else -1.0
		_vel += dir * clampf(strength * 0.95, 0.25, 2.4)

	func _process(delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam != null and absf(cam.global_position.x - global_position.x) > 44.0:
			return
		_t += delta
		if interactive_silk:
			# React smoothly when Lumi or enemies brush near the hanging silk curtain
			if ForestWind.lumi_active:
				var d_lumi := global_position - Vector3(0.0, 3.5, 0.0) - ForestWind.lumi_pos
				if absf(d_lumi.x) < 2.6 and absf(d_lumi.y) < 4.5:
					_vel += clampf(ForestWind.lumi_vel.x * 0.14, -1.2, 1.2) * delta * 6.0
		var res := ForestWind.step_pendulum_sway(_angle, _vel, global_position, delta, sway_phase, 0.72, 1.15, sway_bend)
		_angle = res.x
		_vel = res.y
		rotation.z = _angle
		if pulse_light and lantern_light != null:
			lantern_light.light_energy = 0.62 + 0.24 * sin(_t * 2.1 + sway_phase)
		for d in _droplets:
			var dn: MeshInstance3D = d["node"]
			if not is_instance_valid(dn):
				continue
			var nt := float(d["t"]) + delta * float(d["spd"])
			if nt >= 1.0:
				nt = fposmod(nt, 1.0)
				# Tiny water droplet falling off the bottom gives a subtle spring pluck
				_vel += (0.08 if fmod(_t, 2.0) > 1.0 else -0.08)
			d["t"] = nt
			var top_p: Vector3 = d["top"]
			dn.position = top_p + Vector3(0.0, -nt * float(d["len"]), 0.0)
			var sc := sin(nt * PI) * 0.45 + 0.65
			dn.scale = Vector3(sc, sc * (1.0 + nt * 0.35), sc)


class _Ch2SlidingDropletWeb extends Node3D:
	var span_width: float = 9.0
	var sag_depth: float = 0.48
	var _droplets: Array[Dictionary] = []

	func register_catenary_droplet(node: MeshInstance3D, start_t: float, z_off: float, speed: float) -> void:
		_droplets.append({
			"node": node,
			"t": start_t,
			"z": z_off,
			"spd": speed,
		})

	func _process(delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam != null and absf(cam.global_position.x - global_position.x) > 46.0:
			return
		for d in _droplets:
			var dn: MeshInstance3D = d["node"]
			if not is_instance_valid(dn):
				continue
			var nt := fposmod(float(d["t"]) + delta * float(d["spd"]), 1.0)
			d["t"] = nt
			var x := (nt - 0.5) * span_width
			var y := -4.0 * nt * (1.0 - nt) * sag_depth - 0.05
			dn.position = Vector3(x, y, float(d["z"]))

