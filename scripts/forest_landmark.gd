extends Node3D
## Applies wet mossy bark & root Fresnel shader materials (Section 11) to sculpted
## forest landmarks, turns MagicCrystal landmarks into refractive thin-film glass
## crystals that softly scatter light onto nearby moss, and hangs refractive water
## droplets from HangingVines.

const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var tint: Color = Color(0.58, 0.82, 0.74)
@export var triplanar_scale: float = 0.22
@export var wet_roughness: float = 0.45
@export var gentle_sway: bool = false
@export var sway_speed: float = 1.1
@export var sway_amount: float = 0.035

static var _bark_tex: Texture2D = null
static var _wet_shader: Shader = null
static var _glass_shader: Shader = null
static var _crystal_mat: ShaderMaterial = null
static var _droplet_mesh: SphereMesh = null
static var _shared_tree_mats: Dictionary = {}
static var _shared_cavity_mat: StandardMaterial3D = null
static var _shared_cavity_mesh: SphereMesh = null
static var _shared_landmark_bark_mats: Dictionary = {}

var _base_rot_z: float = 0.0
var _base_rot_x: float = 0.0
var _phase: float = 0.0
var _pendulum_angle: float = 0.0
var _pendulum_vel: float = 0.0
var _pendulum_z_angle: float = 0.0
var _pendulum_z_vel: float = 0.0
var _vine_length_factor: float = 1.0
var _scatter_light: OmniLight3D = null
var _vine_droplets: Array[MeshInstance3D] = []


func _ready() -> void:
	_base_rot_z = rotation.z
	_base_rot_x = rotation.x
	_phase = global_position.x * 0.37 + global_position.y * 0.19 + global_position.z * 0.53
	_vine_length_factor = clampf(absf(scale.y), 0.55, 1.85)
	_ensure_shared()

	if name.begins_with("MagicCrystal"):
		_setup_glass_crystal()
	else:
		if _bark_tex != null:
			_apply_recursive(self, _bark_tex)
		if name.begins_with("HangingVines"):
			_hang_vine_droplets()
			gentle_sway = true
			if sway_amount < 0.06:
				sway_amount = 0.085
		elif name.begins_with("CurvedTree") or name.begins_with("HollowTree") or name == "AwakeningAncientTree":
			# Visual Update 02: Replace repetitive static .glb trunks (with sharp branch stubs)
			# with unique, world-seeded organic emerald ancient trees with smooth vertex normals,
			# curved irregular trunks, asymmetric overarching boughs, interconnected roots, and
			# lush moss-covered foundations (preserving Update 01 grounding & Chapter 01 emerald identity).
			gentle_sway = false
			_build_organic_emerald_tree()
		elif name == "GiantTreeCanopy":
			gentle_sway = false
			_attach_organic_canopy()
		elif name.begins_with("StoneArch") or name.begins_with("AncientRuin"):
			_attach_grounded_ruin_foundation()

	# Visibility-based update optimization: disable _process on static landmarks
	if not gentle_sway and _vine_droplets.is_empty() and _scatter_light == null:
		set_process(false)


func _build_organic_emerald_tree() -> void:
	# Hide repetitive static .glb trunk & redundant buttress roots so the unified organic tree shines cleanly
	var old_vis := get_node_or_null("Visual")
	if old_vis is Node3D:
		(old_vis as Node3D).visible = false
	var old_roots := get_node_or_null("ButtressRoots")
	if old_roots is Node3D:
		(old_roots as Node3D).visible = false

	var tp: Dictionary = EnvironmentConfig.TREE_PLACEMENT
	var rg: Dictionary = EnvironmentConfig.ROOT_GROUNDING
	var wp := global_position
	var is_awakening := (name == "AwakeningAncientTree")
	var is_hollow := name.begins_with("HollowTree")
	var is_hero := is_awakening or absf(wp.z) < float(tp["ch1_hero_z_threshold"])
	var seed_v := 101037 if is_awakening else int(absf(wp.x * 47.3 + wp.y * 23.7 + wp.z * 31.1)) + hash(name) % 997 + 173
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v

	# Naturally varied heights & thick muscular trunks from EnvironmentConfig
	var base_h := float(tp["ch1_awakening_height"]) if is_awakening else (
		rng.randf_range(float(tp["ch1_height_min"]), float(tp["ch1_height_max"])) if not is_hollow
		else rng.randf_range(float(tp["ch1_hollow_height_min"]), float(tp["ch1_hollow_height_max"]))
	)
	var base_r := float(tp["ch1_awakening_radius"]) if is_awakening else (
		rng.randf_range(float(tp["ch1_radius_min"]), float(tp["ch1_radius_max"])) if not is_hollow
		else rng.randf_range(float(tp["ch1_hollow_radius_min"]), float(tp["ch1_hollow_radius_max"]))
	)
	var lean := 1.0 if is_awakening else (-1.0 if scale.x < 0.0 else 1.0)
	if not is_awakening and rng.randf() < 0.35:
		lean = -lean

	var data: Dictionary = OrganicAncientTreeBuilder.build_tree({
		"seed": seed_v,
		"height": base_h,
		"trunk_radius": base_r,
		"lean_dir": lean,
		"embed_depth": float(rg["ch1_landmark_embed_depth"]),
		"is_hero": is_hero,
		"is_root_arch": false,
		"is_hollow": is_hollow,
		"crown_spread": float(tp["ch1_awakening_crown_spread"]) if is_awakening else rng.randf_range(float(tp["ch1_crown_spread_min"]), float(tp["ch1_crown_spread_max"])),
	})

	var region_hint := ""
	if wp.x >= 555.0 and wp.x < 740.0:
		region_hint = "shadow_forest"
	elif wp.x >= 925.0 and wp.x < 1105.0:
		region_hint = "crystal_cave"
	elif wp.x >= 1105.0:
		region_hint = "memory_tree"

	# Share ShaderMaterials by (region_hint, is_hero) across all Chapter 01 trees
	var mat_key := "%s_%d" % [region_hint, 1 if is_hero else 0]
	var pack: Dictionary
	if _shared_tree_mats.has(mat_key):
		pack = _shared_tree_mats[mat_key]
	else:
		var bp: Dictionary = EnvironmentConfig.get_bark_palette(1, region_hint)
		var bark_base: Color = bp["albedo_tint"]
		var bark_tint_col := bark_base.lerp(tint, 0.28)
		var moss_base: Color = bp["moss_albedo"]
		var moss_hi: Color = bp["moss_highlight"]
		pack = {
			"trunk": BarkMaterialHelper.create_bark_material({
				"is_hero_tree": is_hero,
				"albedo_tint": bark_tint_col,
				"moss_albedo": moss_base,
				"moss_highlight": moss_hi,
				"triplanar_scale": 0.22,
				"normal_strength": 0.24,
				"detail_normal_strength": 0.09,
				"displacement_strength": 0.045 if is_hero else 0.0,
				"base_roughness": float(EnvironmentConfig.ORGANIC_MATERIALS["base_roughness_bark"]),
				"wetness": 0.08,
				"moss_amount": 0.52,
				"humidity_moss_boost": 0.36,
				"caustic_strength": 0.06,
				"cyan_bounce_strength": 0.10,
				"gold_rim_strength": 0.14,
				"branch_wind_strength": 0.0,
			}),
			"branch": BarkMaterialHelper.create_bark_material({
				"is_hero_tree": false,
				"albedo_tint": bark_tint_col,
				"moss_albedo": moss_base,
				"moss_highlight": moss_hi,
				"triplanar_scale": 0.28,
				"normal_strength": 0.22,
				"detail_normal_strength": 0.08,
				"displacement_strength": 0.0,
				"base_roughness": float(EnvironmentConfig.ORGANIC_MATERIALS["base_roughness_bark"]),
				"wetness": 0.08,
				"moss_amount": 0.48,
				"caustic_strength": 0.05,
				"cyan_bounce_strength": 0.08,
				"gold_rim_strength": 0.14,
				"branch_wind_strength": 0.62,
				"dapple_shadow_strength": 0.20,
			}),
			"moss": BarkMaterialHelper.create_root_material({
				"is_hero_tree": false,
				"albedo_tint": bark_tint_col * 0.85,
				"moss_albedo": moss_base,
				"moss_highlight": moss_hi,
				"triplanar_scale": 0.36,
				"normal_strength": 0.15,
				"moss_amount": 0.92,
				"humidity_moss_boost": 0.86,
				"wetness": 0.06,
				"base_roughness": float(EnvironmentConfig.ORGANIC_MATERIALS["base_roughness_moss"]),
				"ao_strength": 0.64,
				"gold_rim_strength": 0.12,
				"cyan_bounce_strength": 0.08,
			}),
		}
		_shared_tree_mats[mat_key] = pack

	var trunk_mat: ShaderMaterial = pack["trunk"]
	var branch_mat: ShaderMaterial = pack["branch"]
	var moss_mound_mat: ShaderMaterial = pack["moss"]

	var trunk_mesh: ArrayMesh = data["trunk_mesh"]
	if trunk_mesh != null and trunk_mesh.get_surface_count() > 0:
		var t_mi := MeshInstance3D.new()
		t_mi.name = "OrganicEmeraldTrunk"
		t_mi.mesh = trunk_mesh
		t_mi.material_override = trunk_mat
		t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t_mi.visibility_range_end = 98.0
		t_mi.visibility_range_end_margin = 8.0
		t_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(t_mi)

	var moss_mesh: ArrayMesh = data["moss_mound_mesh"]
	if moss_mesh != null and moss_mesh.get_surface_count() > 0:
		var m_mi := MeshInstance3D.new()
		m_mi.name = "MossyRootFoundation"
		m_mi.mesh = moss_mesh
		m_mi.material_override = moss_mound_mat
		m_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m_mi.visibility_range_end = 90.0
		m_mi.visibility_range_end_margin = 8.0
		add_child(m_mi)

	var branch_mesh: ArrayMesh = data["branch_mesh"]
	if branch_mesh != null and branch_mesh.get_surface_count() > 0:
		var b_mi := MeshInstance3D.new()
		b_mi.name = "OrganicEmeraldBranches"
		b_mi.mesh = branch_mesh
		b_mi.material_override = branch_mat
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b_mi.visibility_range_end = 94.0
		b_mi.visibility_range_end_margin = 8.0
		b_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(b_mi)

	# For HollowTree landmarks, recess a dark organic hollow cavity into the lower trunk (shared mesh/mat)
	if is_hollow:
		var t_pts: Array = data["trunk_pts"]
		var t_rads: Array = data["trunk_rads"]
		if t_pts.size() >= 5:
			var h_idx := 3
			var h_pt: Vector3 = t_pts[h_idx]
			var h_rad: float = float(t_rads[h_idx])
			if _shared_cavity_mesh == null:
				_shared_cavity_mesh = SphereMesh.new()
				_shared_cavity_mesh.radius = 1.0
				_shared_cavity_mesh.height = 2.0
				_shared_cavity_mesh.radial_segments = 8
				_shared_cavity_mesh.rings = 5
			if _shared_cavity_mat == null:
				_shared_cavity_mat = StandardMaterial3D.new()
				_shared_cavity_mat.albedo_color = Color(0.02, 0.06, 0.07)
				_shared_cavity_mat.roughness = 0.96
			var cav := MeshInstance3D.new()
			cav.name = "OrganicHollowCavity"
			cav.mesh = _shared_cavity_mesh
			cav.scale = Vector3(h_rad * 0.44 * 0.72, h_rad * 0.625, h_rad * 0.44 * 0.36)
			cav.position = h_pt + Vector3(0.0, 0.0, h_rad * 0.68)
			cav.material_override = _shared_cavity_mat
			cav.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cav.visibility_range_end = 82.0
			add_child(cav)

	# Attach GPU-instanced painterly emerald foliage driven by the exact organic branch anchors!
	_attach_organic_canopy(data)


func _attach_grounded_root_foundation() -> void:
	if get_node_or_null("GroundedRootFoundation") != null:
		return
	var is_hollow := name.begins_with("HollowTree")
	var start_y := -1.85 if is_hollow else -1.15
	var top_rad := 1.15 if is_hollow else 1.25
	var seed_v := int(absf(global_position.x * 31.0 + global_position.y * 17.0)) + 97
	var key := "root_fnd"
	if not _shared_landmark_bark_mats.has(key):
		_shared_landmark_bark_mats[key] = BarkMaterialHelper.create_bark_material({
			"is_hero_tree": false,
			"albedo_tint": Color(0.84, 0.79, 0.72).lerp(tint, 0.32),
			"triplanar_scale": triplanar_scale,
			"normal_strength": 0.30,
			"base_roughness": 0.92,
			"wetness": 0.08,
			"moss_amount": 0.56,
			"caustic_strength": 0.06,
			"cyan_bounce_strength": 0.10,
			"gold_rim_strength": 0.12,
		})
	TerrainGroundingHelper.build_grounded_trunk_extension(self, start_y, 14.0, top_rad, seed_v, _shared_landmark_bark_mats[key], false)


func _attach_grounded_ruin_foundation() -> void:
	if get_node_or_null("GroundedCliffFoundation") != null:
		return
	var w := 6.4 if name.begins_with("StoneArch") else 4.6
	var seed_v := int(absf(global_position.x * 23.0 + global_position.y * 41.0)) + 13
	TerrainGroundingHelper.build_grounded_ruin_pedestal(self, w, 2.2, 12.0, seed_v, false)


static func _ensure_shared() -> void:
	if _bark_tex == null and ResourceLoader.exists("res://assets/textures/mossy_bark.png"):
		_bark_tex = load("res://assets/textures/mossy_bark.png")
	if _wet_shader == null and ResourceLoader.exists(WET_MOSS_SHADER_PATH):
		_wet_shader = load(WET_MOSS_SHADER_PATH)
	if _glass_shader == null and ResourceLoader.exists(GLASS_SHADER_PATH):
		_glass_shader = load(GLASS_SHADER_PATH)
	if _crystal_mat == null and _glass_shader != null:
		_crystal_mat = ShaderMaterial.new()
		_crystal_mat.shader = _glass_shader
		_crystal_mat.set_shader_parameter("body_tint", Color(0.46, 0.90, 0.96))
		_crystal_mat.set_shader_parameter("transmission_color", Color(0.28, 0.88, 0.96))
		_crystal_mat.set_shader_parameter("refraction_strength", 0.032)
		_crystal_mat.set_shader_parameter("fresnel_strength", 1.0)
		_crystal_mat.set_shader_parameter("iridescence_strength", 0.62)
		_crystal_mat.set_shader_parameter("core_glow_energy", 1.05)
		_crystal_mat.set_shader_parameter("base_alpha", 0.88)
	if _droplet_mesh == null:
		_droplet_mesh = SphereMesh.new()
		_droplet_mesh.radius = 0.062
		_droplet_mesh.height = 0.175
		_droplet_mesh.radial_segments = 8
		_droplet_mesh.rings = 5
		if _glass_shader != null:
			var dm := ShaderMaterial.new()
			dm.shader = _glass_shader
			dm.set_shader_parameter("body_tint", Color(0.76, 0.96, 1.0))
			dm.set_shader_parameter("transmission_color", Color(0.45, 0.92, 0.96))
			dm.set_shader_parameter("refraction_strength", 0.042)
			dm.set_shader_parameter("fresnel_power", 2.1)
			dm.set_shader_parameter("fresnel_strength", 1.1)
			dm.set_shader_parameter("iridescence_strength", 0.56)
			dm.set_shader_parameter("core_glow_energy", 0.42)
			dm.set_shader_parameter("base_alpha", 0.80)
			dm.set_shader_parameter("roughness_val", 0.03)
			_droplet_mesh.material = dm


func _setup_glass_crystal() -> void:
	if _crystal_mat != null:
		_apply_crystal_recursive(self)
	# Soft cyan-turquoise scatter light illuminating nearby moss without overexposing Lumi
	_scatter_light = OmniLight3D.new()
	_scatter_light.name = "CrystalScatterLight"
	_scatter_light.position = Vector3(0.0, 0.85, 0.45)
	_scatter_light.light_color = Color(0.32, 0.92, 0.96)
	_scatter_light.light_energy = 0.68
	_scatter_light.omni_range = 4.6
	_scatter_light.omni_attenuation = 1.65
	_scatter_light.light_cull_mask = 1
	_scatter_light.distance_fade_enabled = true
	_scatter_light.distance_fade_begin = 28.0
	_scatter_light.distance_fade_length = 8.0
	add_child(_scatter_light)


func _apply_crystal_recursive(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			mi.material_override = _crystal_mat
			mi.visibility_range_end = 78.0
			mi.visibility_range_end_margin = 6.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_apply_crystal_recursive(child)


func _hang_vine_droplets() -> void:
	if _droplet_mesh == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 53.0 + global_position.y * 29.0)) + 7
	for i in range(3):
		var drop := MeshInstance3D.new()
		drop.mesh = _droplet_mesh
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.visibility_range_end = 36.0
		drop.visibility_range_end_margin = 4.0
		drop.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		drop.position = Vector3(
			rng.randf_range(-0.85, 0.85),
			rng.randf_range(-4.8, -1.6),
			rng.randf_range(-0.25, 0.25)
		)
		add_child(drop)
		_vine_droplets.append(drop)


func _process(delta: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam != null and absf(cam.global_position.x - global_position.x) > 42.0:
		return

	_phase += delta * sway_speed
	if gentle_sway:
		var is_vine := name.begins_with("HangingVines")
		if is_vine:
			# Smooth gravity + wind pendulum secondary motion (independent X/Z lag)
			var res := ForestWind.step_pendulum_sway(
				_pendulum_angle, _pendulum_vel, global_position, delta,
				_phase * 0.03 + 0.65, 0.72, _vine_length_factor, sway_amount * 1.45
			)
			_pendulum_angle = res.x
			_pendulum_vel = res.y
			var res_z := ForestWind.step_pendulum_sway(
				_pendulum_z_angle, _pendulum_z_vel, global_position + Vector3(3.7, 0.0, 2.1), delta,
				_phase * 0.02 + 2.15, 0.88, _vine_length_factor * 1.15, sway_amount * 0.55
			)
			_pendulum_z_angle = res_z.x
			_pendulum_z_vel = res_z.y
			rotation.z = _base_rot_z + _pendulum_angle
			rotation.x = _base_rot_x + _pendulum_z_angle
		else:
			var w := ForestWind.sample_wind_1d(global_position, _phase * 0.05 + 1.85, 2.25, 1.0)
			rotation.z = _base_rot_z + w * sway_amount

	var eff_tier := PerfManager.get_effective_quality_tier()
	if _scatter_light != null:
		_scatter_light.visible = eff_tier >= 1 and PerfManager.adaptive_load_level < 2
		if _scatter_light.visible:
			_scatter_light.light_energy = (0.68 if eff_tier == 2 else 0.52) * (0.90 + 0.10 * sin(_phase * 1.4))

	if not _vine_droplets.is_empty():
		var show_drops := eff_tier >= 1 and PerfManager.adaptive_load_level < 2
		for idx in range(_vine_droplets.size()):
			var d := _vine_droplets[idx]
			d.visible = show_drops
			if show_drops:
				var pulse := 0.88 + 0.16 * sin(_phase * 1.6 + float(idx) * 2.1)
				d.scale = Vector3(pulse, pulse * 1.15, pulse)


func _apply_recursive(node: Node, tex: Texture2D) -> void:
	var is_hero_tree := (
		name.begins_with("CurvedTree")
		or name.begins_with("HollowTree")
		or name.begins_with("GiantTree")
		or absf(global_position.z) < 4.5
	)
	var is_title_hero := (name == "GiantTreeCanopy" or name == "GiantTreeTrunk")
	for child in node.get_children():
		if child.name.begins_with("ButtressRoots") or child.name.begins_with("RuinWrapRoots") or child.name.begins_with("RootSystem"):
			continue
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child as MeshInstance3D
			if not is_title_hero:
				mi.visibility_range_end = 94.0
				mi.visibility_range_end_margin = 8.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			var mat := mi.get_active_material(0)
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				if bm.emission_enabled and bm.emission_energy_multiplier > 0.35:
					continue
				var lkey := "lm_%d" % [1 if is_hero_tree else 0]
				if not _shared_landmark_bark_mats.has(lkey):
					_shared_landmark_bark_mats[lkey] = BarkMaterialHelper.create_bark_material({
						"is_hero_tree": is_hero_tree,
						"albedo_tint": Color(0.84, 0.79, 0.72).lerp(tint, 0.32),
						"triplanar_scale": triplanar_scale,
						"normal_strength": 0.30,
						"detail_normal_strength": 0.14,
						"base_roughness": 0.92,
						"wetness": 0.08,
						"moss_amount": 0.42,
						"displacement_strength": 0.085 if is_hero_tree else 0.0,
						"caustic_strength": 0.06,
						"cyan_bounce_strength": 0.10,
						"gold_rim_strength": 0.14,
					})
				var sm: ShaderMaterial = _shared_landmark_bark_mats[lkey] as ShaderMaterial
				if sm != null:
					mi.material_override = sm
				else:
					var dup := bm.duplicate() as StandardMaterial3D
					if dup != null:
						dup.albedo_texture = tex
						dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						dup.albedo_color = dup.albedo_color.lerp(tint, 0.45)
						dup.uv1_triplanar = true
						dup.uv1_scale = Vector3.ONE * clampf(triplanar_scale, 0.20, 0.38)
						dup.roughness = 0.92
						dup.metallic = 0.0
						dup.metallic_specular = 0.06
						mi.material_override = dup
		_apply_recursive(child, tex)


func _attach_organic_canopy(tree_data: Dictionary = {}) -> void:
	if get_node_or_null("OrganicTreeCanopy") != null:
		return
	var canopy := OrganicTreeCanopy.new()
	canopy.name = "OrganicTreeCanopy"

	var wp := global_position
	var is_title_hero := (name == "GiantTreeCanopy")
	var is_awakening_hero := (name == "AwakeningAncientTree")
	if is_title_hero:
		canopy.tree_archetype = "hero_title"
		canopy.tree_seed = 250103
		canopy.is_hero_tree = true
		canopy.sun_exposure_boost = 1.15
		canopy.visibility_range_max = 0.0
	elif is_awakening_hero:
		canopy.tree_archetype = "awakening_hero"
		canopy.tree_seed = 101037
		canopy.is_hero_tree = true
		canopy.sun_exposure_boost = 1.12
	elif name.begins_with("HollowTree"):
		canopy.tree_archetype = "hollow_ancient"
		canopy.is_hero_tree = absf(wp.z) < 5.5
	else:
		canopy.tree_archetype = "curved_ancient"
		canopy.is_hero_tree = absf(wp.z) < 5.5

	if not tree_data.is_empty():
		canopy.use_external_anchors = true
		canopy.external_crown_origin = tree_data.get("crown_origin", Vector3(0.0, 6.0, 0.0))
		var raw_clusters: Array = tree_data.get("leaf_anchors", [])
		for a_raw in raw_clusters:
			if a_raw is Dictionary:
				canopy.external_cluster_anchors.append(a_raw as Dictionary)
		var raw_hero: Array = tree_data.get("hero_leaf_anchors", [])
		for h_raw in raw_hero:
			if h_raw is Dictionary:
				canopy.external_hero_anchors.append(h_raw as Dictionary)

	canopy.lean_direction = -1.0 if scale.x < 0.0 else 1.0
	canopy.bark_tint = Color(0.84, 0.79, 0.72).lerp(tint, 0.30)

	# Subtle region-aware foliage tinting across Chapter 01
	if wp.x >= 555.0 and wp.x < 740.0:
		# Shadow Forest: deeper nocturnal emerald-teal leaves
		canopy.foliage_tint = Color(0.72, 0.88, 0.86)
		canopy.sun_exposure_boost = 0.74
	elif wp.x >= 925.0 and wp.x < 1105.0:
		# Crystal Reflection Cave: cool cyan-emerald sheen
		canopy.foliage_tint = Color(0.82, 0.96, 1.04)
		canopy.sun_exposure_boost = 0.88
	elif wp.x >= 1105.0:
		# Memory Tree & Heart: warm golden-emerald sunlit canopy
		canopy.foliage_tint = Color(1.06, 1.04, 0.86)
		canopy.sun_exposure_boost = 1.16
	else:
		canopy.foliage_tint = Color(0.98, 1.02, 0.94)

	add_child(canopy)

