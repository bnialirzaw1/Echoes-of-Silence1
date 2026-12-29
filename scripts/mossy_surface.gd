extends StaticBody3D
## Applies wet mossy bark & root Fresnel shader materials (Section 11), selects unique
## organic platform archetypes, and dresses platforms with glowing blue flowers,
## light-scattering glass crystals, hanging vines, reflective interactive shallow pools,
## and refractive hanging water droplets.

const ARCHETYPE_PATHS: Array[String] = [
	"res://assets/models/plat_twisted_roots.glb",
	"res://assets/models/plat_curved_branch.glb",
	"res://assets/models/plat_moss_boulder.glb",
	"res://assets/models/plat_fallen_log.glb",
	"res://assets/models/plat_hanging_garden.glb",
	"res://assets/models/plat_ruin_ledge.glb",
]

const FLOWER_PATH := "res://assets/models/glowing_flower.glb"
const CRYSTAL_PATH := "res://assets/models/magic_crystal.glb"
const VINES_PATH := "res://assets/models/hanging_vines.glb"
const WATER_POOL_SHADER_PATH := "res://assets/shaders/water_pool.gdshader"
const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"
const WATER_POOL_CTRL_PATH := "res://scripts/water_pool_controller.gd"
const INTERACTIVE_FLOWER_SCRIPT_PATH := "res://scripts/interactive_flower.gd"

@export var tint: Color = Color(0.68, 0.88, 0.76)
@export var triplanar_scale: float = 0.36
## -1 = auto-select unique organic archetype based on world position (only for MossPlatform).
## -2 = keep existing Visual child as-is (for AncientTrunk / HangingIsland).
@export var archetype_index: int = -1
@export var enable_organic_dressing: bool = true
@export var enable_water_drips: bool = true
@export var is_slippery: bool = false
@export var slip_friction: float = 0.26

static var _cached_bark_tex: Texture2D = null
static var _cached_wet_shader: Shader = null
static var _cached_glass_shader: Shader = null
static var _cached_water_mat: ShaderMaterial = null
static var _cached_water_ctrl_script: Script = null
static var _cached_flower_script: Script = null
static var _cached_droplet_mesh: SphereMesh = null
static var _cached_crystal_mat: ShaderMaterial = null
static var _cached_archetypes: Array[PackedScene] = []
static var _cached_flower: PackedScene = null
static var _cached_crystal: PackedScene = null
static var _cached_vines: PackedScene = null

static var _cached_cavity_mat: ShaderMaterial = null
static var _cached_hero_trunk_mat: ShaderMaterial = null
static var _cached_trunk_ext_mat: ShaderMaterial = null
static var _cached_puddle_mesh: PlaneMesh = null

var _drips: Array[Dictionary] = []
var _draped_vines: Array[Dictionary] = []


func _ready() -> void:
	_ensure_shared_resources()

	var seed_val := int(absf(global_position.x * 37.0 + global_position.y * 91.0 + global_position.z * 13.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 17

	var is_moss_plat := name.begins_with("MossPlat") or archetype_index >= 0
	var is_hanging_isl := name.begins_with("HangingIsl")

	# Swap visual mesh to one of 6 unique organic sculpted platform archetypes
	if is_moss_plat and archetype_index != -2 and _cached_archetypes.size() > 0:
		var chosen_idx: int = archetype_index if archetype_index >= 0 else (seed_val % _cached_archetypes.size())
		chosen_idx = posmod(chosen_idx, _cached_archetypes.size())
		var old_vis := get_node_or_null("Visual")
		if old_vis != null:
			old_vis.queue_free()
		var new_vis: Node3D = _cached_archetypes[chosen_idx].instantiate() as Node3D
		if new_vis != null:
			new_vis.name = "Visual"
			if rng.randf() < 0.5:
				new_vis.scale.x = -1.0
			new_vis.scale.y = rng.randf_range(0.92, 1.16)
			new_vis.position.y = rng.randf_range(-0.02, 0.02)
			add_child(new_vis)

	var local_tint := Color(
		clampf(tint.r + rng.randf_range(-0.08, 0.08), 0.35, 0.95),
		clampf(tint.g + rng.randf_range(-0.08, 0.08), 0.55, 1.0),
		clampf(tint.b + rng.randf_range(-0.08, 0.12), 0.50, 1.0)
	)
	var wet_roughness := rng.randf_range(0.34, 0.52)
	var wetness_val := rng.randf_range(0.52, 0.78)
	if is_slippery:
		# Glossy turquoise-sheen wet river stone visual cue for slippery rocks
		local_tint = local_tint.lerp(Color(0.38, 0.76, 0.84), 0.45)
		wet_roughness = 0.14
		wetness_val = 0.96

	var is_ch2 := GameState.active_chapter == 2
	if _cached_bark_tex != null:
		_apply_to_children(self, _cached_bark_tex, local_tint, wet_roughness, wetness_val)

	if is_moss_plat or is_hanging_isl:
		OrganicPlatformBuilder.dress_platform(
			self,
			1.24 if is_hanging_isl else 1.92,
			0.96 if is_hanging_isl else 1.04,
			is_ch2,
			seed_val,
			0.92 if is_hanging_isl else 0.72
		)

	if enable_organic_dressing and (is_moss_plat or is_hanging_isl):
		_add_organic_dressings(rng, is_hanging_isl)
		if is_moss_plat and get_node_or_null("NaturalRootSupports") == null:
			TerrainGroundingHelper.build_suspended_platform_root_support(self, 1.75, is_ch2, seed_val)

	if enable_water_drips and (is_moss_plat or is_hanging_isl):
		_spawn_underside_drips(rng, is_hanging_isl)

	if name.begins_with("AncientTrunk"):
		_attach_trunk_canopy()
		if get_node_or_null("GroundedRootFoundation") == null:
			if _cached_trunk_ext_mat == null:
				_cached_trunk_ext_mat = BarkMaterialHelper.create_bark_material({
					"is_hero_tree": false,
					"albedo_tint": Color(0.86, 0.80, 0.72).lerp(tint, 0.28),
					"triplanar_scale": 0.24,
					"base_roughness": 0.85,
					"wetness": 0.42,
					"moss_amount": 0.48,
				})
			TerrainGroundingHelper.build_grounded_trunk_extension(self, -2.6, 11.5, 1.15, seed_val, _cached_trunk_ext_mat, is_ch2)

	# Visibility-based update optimization: disable _process completely if no vines or drips exist
	if _draped_vines.is_empty() and _drips.is_empty():
		set_process(false)


func _ensure_shared_resources() -> void:
	if _cached_bark_tex == null and ResourceLoader.exists("res://assets/textures/mossy_bark.png"):
		_cached_bark_tex = load("res://assets/textures/mossy_bark.png")
	if _cached_wet_shader == null and ResourceLoader.exists(WET_MOSS_SHADER_PATH):
		_cached_wet_shader = load(WET_MOSS_SHADER_PATH)
	if _cached_glass_shader == null and ResourceLoader.exists(GLASS_SHADER_PATH):
		_cached_glass_shader = load(GLASS_SHADER_PATH)
	if _cached_water_ctrl_script == null and ResourceLoader.exists(WATER_POOL_CTRL_PATH):
		_cached_water_ctrl_script = load(WATER_POOL_CTRL_PATH)
	if _cached_flower_script == null and ResourceLoader.exists(INTERACTIVE_FLOWER_SCRIPT_PATH):
		_cached_flower_script = load(INTERACTIVE_FLOWER_SCRIPT_PATH)
	if _cached_archetypes.is_empty():
		for p in ARCHETYPE_PATHS:
			if ResourceLoader.exists(p):
				var ps: PackedScene = load(p)
				if ps != null:
					_cached_archetypes.append(ps)
	if _cached_flower == null and ResourceLoader.exists(FLOWER_PATH):
		_cached_flower = load(FLOWER_PATH)
	if _cached_crystal == null and ResourceLoader.exists(CRYSTAL_PATH):
		_cached_crystal = load(CRYSTAL_PATH)
	if _cached_vines == null and ResourceLoader.exists(VINES_PATH):
		_cached_vines = load(VINES_PATH)
	if _cached_water_mat == null and ResourceLoader.exists(WATER_POOL_SHADER_PATH):
		var sh: Shader = load(WATER_POOL_SHADER_PATH)
		if sh != null:
			_cached_water_mat = ShaderMaterial.new()
			_cached_water_mat.shader = sh
	if _cached_crystal_mat == null and _cached_glass_shader != null:
		_cached_crystal_mat = ShaderMaterial.new()
		_cached_crystal_mat.shader = _cached_glass_shader
		_cached_crystal_mat.set_shader_parameter("body_tint", Color(0.46, 0.90, 0.96))
		_cached_crystal_mat.set_shader_parameter("transmission_color", Color(0.30, 0.88, 0.96))
		_cached_crystal_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.56))
		_cached_crystal_mat.set_shader_parameter("refraction_strength", 0.034)
		_cached_crystal_mat.set_shader_parameter("fresnel_strength", 1.05)
		_cached_crystal_mat.set_shader_parameter("iridescence_strength", 0.58)
		_cached_crystal_mat.set_shader_parameter("core_glow_energy", 0.95)
		_cached_crystal_mat.set_shader_parameter("base_alpha", 0.88)
		_cached_crystal_mat.set_shader_parameter("gold_fresnel_mix", 0.48)
		_cached_crystal_mat.set_shader_parameter("sunbeam_sparkle_strength", 0.42)
	if _cached_droplet_mesh == null:
		_cached_droplet_mesh = SphereMesh.new()
		_cached_droplet_mesh.radius = 0.052
		_cached_droplet_mesh.height = 0.145
		_cached_droplet_mesh.radial_segments = 8
		_cached_droplet_mesh.rings = 5
		if _cached_glass_shader != null:
			var dmat := ShaderMaterial.new()
			dmat.shader = _cached_glass_shader
			dmat.set_shader_parameter("body_tint", Color(0.76, 0.96, 1.0))
			dmat.set_shader_parameter("transmission_color", Color(0.48, 0.92, 0.96))
			dmat.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.54))
			dmat.set_shader_parameter("refraction_strength", 0.038)
			dmat.set_shader_parameter("fresnel_power", 2.15)
			dmat.set_shader_parameter("fresnel_strength", 1.15)
			dmat.set_shader_parameter("iridescence_strength", 0.52)
			dmat.set_shader_parameter("core_glow_energy", 0.45)
			dmat.set_shader_parameter("base_alpha", 0.82)
			dmat.set_shader_parameter("roughness_val", 0.03)
			dmat.set_shader_parameter("gold_fresnel_mix", 0.56)
			dmat.set_shader_parameter("sunbeam_sparkle_strength", 1.55)
			dmat.set_shader_parameter("normal_ripple_strength", 0.14)
			_cached_droplet_mesh.material = dmat
		else:
			var fallback := StandardMaterial3D.new()
			fallback.albedo_color = Color(0.62, 0.96, 1.0, 0.72)
			fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fallback.roughness = 0.05
			_cached_droplet_mesh.material = fallback


func _add_organic_dressings(rng: RandomNumberGenerator, is_hanging_isl: bool) -> void:
	var half_w := 1.05 if is_hanging_isl else 1.75
	var dress_root := Node3D.new()
	dress_root.name = "OrganicDressing"
	add_child(dress_root)

	# 1. Interactive glowing blue flowers grouped naturally at outer terrain edges
	if _cached_flower != null:
		var n_flowers := 1 if is_hanging_isl else rng.randi_range(1, 2)
		for i in range(n_flowers):
			var fl: Node3D = _cached_flower.instantiate() as Node3D
			if fl != null:
				var side := -1.0 if (i % 2 == 0) else 1.0
				fl.position = Vector3(side * rng.randf_range(half_w * 0.56, half_w * 0.94), 0.0, rng.randf_range(-0.62, -0.22))
				fl.rotation.y = rng.randf_range(0.0, TAU)
				var sc := rng.randf_range(0.55, 0.90)
				fl.scale = Vector3(sc / maxf(absf(scale.x), 0.5), sc, sc)
				if _cached_flower_script != null:
					fl.set_script(_cached_flower_script)
				dress_root.add_child(fl)

	# 2. Magical glass crystals with soft cyan light scatter on nearby moss (~24% of platforms)
	if _cached_crystal != null and rng.randf() < 0.24:
		var cr: Node3D = _cached_crystal.instantiate() as Node3D
		if cr != null:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			cr.position = Vector3(side * rng.randf_range(half_w * 0.60, half_w * 0.90), -0.04, rng.randf_range(-0.72, -0.34))
			cr.rotation.y = rng.randf_range(0.0, TAU)
			var sc := rng.randf_range(0.45, 0.74)
			cr.scale = Vector3(sc / maxf(absf(scale.x), 0.5), sc, sc)
			if _cached_crystal_mat != null:
				_apply_glass_to_meshes(cr, _cached_crystal_mat)
			dress_root.add_child(cr)

	# 3. Extra draped hanging vines underneath ~35% of platforms (wind-animated in _process)
	if _cached_vines != null and rng.randf() < 0.35:
		var hv: Node3D = _cached_vines.instantiate() as Node3D
		if hv != null:
			hv.position = Vector3(rng.randf_range(-0.5, 0.5), -0.45, rng.randf_range(-0.35, 0.35))
			hv.rotation.y = rng.randf_range(-0.4, 0.4)
			var vs := rng.randf_range(0.45, 0.76)
			hv.scale = Vector3(vs / maxf(absf(scale.x), 0.5), vs, vs)
			dress_root.add_child(hv)
			_draped_vines.append({
				"node": hv,
				"phase_delay": rng.randf_range(0.4, 2.8),
				"stiffness": rng.randf_range(0.68, 1.05),
				"bend": rng.randf_range(0.11, 0.18),
				"length_factor": rng.randf_range(0.70, 1.25),
				"angle": 0.0,
				"vel": 0.0,
			})

	# 4. Reflective shallow water puddle with interactive Lumi ripples (~38% chance on wider platforms)
	if not is_hanging_isl and _cached_water_mat != null and scale.x >= 1.4 and rng.randf() < 0.38:
		var puddle := MeshInstance3D.new()
		puddle.name = "ShallowPool"
		var pw := rng.randf_range(1.4, 2.15)
		var pd := rng.randf_range(0.90, 1.30)
		if _cached_puddle_mesh == null:
			_cached_puddle_mesh = PlaneMesh.new()
			_cached_puddle_mesh.size = Vector2(1.0, 1.0)
			_cached_puddle_mesh.material = _cached_water_mat
		puddle.mesh = _cached_puddle_mesh
		puddle.scale = Vector3(pw, 1.0, pd)
		puddle.position = Vector3(rng.randf_range(-0.45, 0.45), 0.028, rng.randf_range(-0.15, 0.15))
		if _cached_water_ctrl_script != null:
			puddle.set_script(_cached_water_ctrl_script)
			puddle.set("pool_radius_x", pw * 0.55)
			puddle.set("pool_radius_z", pd * 0.55)
			puddle.set("enable_ambient_drips", false)
		dress_root.add_child(puddle)
	_apply_dressing_visibility_range(dress_root, 64.0)


func _apply_dressing_visibility_range(node: Node, max_dist: float) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			var gi := child as GeometryInstance3D
			gi.visibility_range_end = max_dist
			gi.visibility_range_end_margin = 5.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_apply_dressing_visibility_range(child, max_dist)


func _spawn_underside_drips(rng: RandomNumberGenerator, is_hanging_isl: bool) -> void:
	if _cached_droplet_mesh == null:
		return
	var count := 1 if is_hanging_isl else rng.randi_range(1, 2)
	var half_w := 0.85 if is_hanging_isl else 1.50
	for i in range(count):
		var drop := MeshInstance3D.new()
		drop.mesh = _cached_droplet_mesh
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.visibility_range_end = 36.0
		drop.visibility_range_end_margin = 4.0
		drop.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var ox := rng.randf_range(-half_w, half_w)
		var oy := rng.randf_range(-1.25, -0.72)
		var oz := rng.randf_range(-0.35, 0.45)
		drop.position = Vector3(ox, oy, oz)
		drop.scale = Vector3(1.0 / maxf(absf(scale.x), 0.5), 1.0, 1.0)
		add_child(drop)
		_drips.append({
			"node": drop,
			"origin": Vector3(ox, oy, oz),
			"phase": rng.randf_range(0.0, 2.8),
			"period": rng.randf_range(2.1, 3.6),
			"fall_dist": rng.randf_range(2.2, 3.8),
		})


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - global_position.x) > 38.0:
		return

	# Gravity + wind damped pendulum secondary motion on draped platform hanging vines
	if not _draped_vines.is_empty():
		for v in _draped_vines:
			var vn: Node3D = v["node"]
			if is_instance_valid(vn):
				var res := ForestWind.step_pendulum_sway(
					float(v["angle"]),
					float(v["vel"]),
					vn.global_position,
					delta,
					float(v["phase_delay"]),
					float(v["stiffness"]),
					float(v["length_factor"]),
					float(v["bend"])
				)
				v["angle"] = res.x
				v["vel"] = res.y
				vn.rotation.z = res.x

	if _drips.is_empty():
		return
	if PerfManager.get_effective_quality_tier() == 0 or PerfManager.adaptive_load_level >= 2:
		for d in _drips:
			var n: Node3D = d["node"]
			if n.visible:
				n.visible = false
		return

	for d in _drips:
		var n: Node3D = d["node"]
		if not n.visible:
			n.visible = true
		var phase: float = float(d["phase"]) + delta
		var period: float = float(d["period"])
		if phase >= period:
			phase -= period
		d["phase"] = phase
		var origin: Vector3 = d["origin"]
		var fall_dist: float = float(d["fall_dist"])
		var t := phase / period
		# First 38% hangs & swells glistening at the leaf/root tip, remaining 62% drops
		if t < 0.38:
			var s := clampf(t / 0.38, 0.25, 1.05)
			n.position = origin + Vector3(0.0, -s * 0.04, 0.0)
			n.scale = Vector3(s / maxf(absf(scale.x), 0.5), s, s)
		else:
			var ft := (t - 0.38) / 0.62
			var y_drop := fall_dist * ft * ft
			n.position = origin + Vector3(0.0, -y_drop, 0.0)
			var stretch := 1.0 + ft * 0.85
			var fade := clampf(1.0 - maxf(0.0, (ft - 0.75) / 0.25), 0.05, 1.0)
			n.scale = Vector3(fade * 0.85 / maxf(absf(scale.x), 0.5), fade * stretch, fade * 0.85)


func _apply_glass_to_meshes(node: Node, glass_mat: ShaderMaterial) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = glass_mat
		_apply_glass_to_meshes(child, glass_mat)


func _apply_to_children(node: Node, tex: Texture2D, local_tint: Color, wet_roughness: float, wetness_val: float) -> void:
	var is_hero_trunk := name.begins_with("AncientTrunk") or name.begins_with("GiantTree")
	var is_ch2 := GameState.active_chapter == 2
	for child in node.get_children():
		if child.name.begins_with("ButtressRoots") or child.name.begins_with("RootSystem") or child.name.begins_with("RootContactShadows") or child.name == "NaturalPlatformVisual":
			continue
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child as MeshInstance3D
			var n_low := mi.name.to_lower()
			if "mushcap" in n_low or "mushstem" in n_low:
				continue
			if "cavit" in n_low:
				if _cached_cavity_mat == null:
					_cached_cavity_mat = BarkMaterialHelper.create_root_material({
						"albedo_tint": Color(0.10, 0.14, 0.11),
						"moss_amount": 0.28,
						"wetness": 0.08,
						"base_roughness": 0.96,
						"ao_strength": 0.62,
						"underside_cavity_ao": 0.42,
						"gold_rim_strength": 0.0,
						"cyan_bounce_strength": 0.06,
						"caustic_strength": 0.0,
					})
				if _cached_cavity_mat != null:
					mi.material_override = _cached_cavity_mat
				continue
			if "moss" in n_low and not n_low.begins_with("mossplat"):
				var m_sm := OrganicPlatformBuilder.get_moss_cap_material(is_ch2)
				if m_sm != null:
					mi.material_override = m_sm
				continue
			var mat := mi.get_active_material(0)
			if mat is BaseMaterial3D:
				var bm := (mat as BaseMaterial3D)
				# Preserve glowing mushrooms, flowers, crystals, and hollow spirits
				if bm.emission_enabled and bm.emission_energy_multiplier > 0.35:
					continue
				var sm: ShaderMaterial
				if is_hero_trunk:
					if _cached_hero_trunk_mat == null:
						_cached_hero_trunk_mat = BarkMaterialHelper.create_bark_material({
							"is_hero_tree": true,
							"albedo_tint": Color(0.86, 0.80, 0.72).lerp(tint, 0.28),
							"triplanar_scale": 0.24,
							"normal_strength": 0.26,
							"detail_normal_strength": 0.10,
							"base_roughness": 0.92,
							"wetness": 0.08,
							"moss_amount": 0.42,
							"displacement_strength": 0.085,
							"caustic_strength": 0.06,
							"cyan_bounce_strength": 0.10,
							"gold_rim_strength": 0.14,
							"underside_cavity_ao": 0.38,
							"humidity_moss_boost": 0.30,
						})
					sm = _cached_hero_trunk_mat
				else:
					sm = OrganicPlatformBuilder.get_platform_bark_material(is_ch2, local_tint, is_slippery)
				if sm != null:
					mi.material_override = sm
				else:
					var dup := bm.duplicate() as StandardMaterial3D
					if dup != null:
						dup.albedo_texture = tex
						dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						dup.albedo_color = dup.albedo_color.lerp(local_tint, 0.48)
						dup.uv1_triplanar = true
						dup.uv1_scale = Vector3.ONE * clampf(triplanar_scale, 0.20, 0.38)
						dup.roughness = 0.92
						dup.metallic = 0.0
						dup.metallic_specular = 0.04
						mi.material_override = dup
		_apply_to_children(child, tex, local_tint, wet_roughness, wetness_val)


func _attach_trunk_canopy() -> void:
	if get_node_or_null("OrganicTreeCanopy") != null:
		return
	var canopy := OrganicTreeCanopy.new()
	canopy.name = "OrganicTreeCanopy"
	canopy.tree_archetype = "ancient_trunk"
	canopy.is_hero_tree = absf(global_position.z) < 4.5
	canopy.bark_tint = Color(0.84, 0.78, 0.70)
	if global_position.x >= 555.0 and global_position.x < 740.0:
		canopy.foliage_tint = Color(0.74, 0.88, 0.86)
		canopy.sun_exposure_boost = 0.76
	elif global_position.x >= 1105.0:
		canopy.foliage_tint = Color(1.06, 1.04, 0.86)
		canopy.sun_exposure_boost = 1.15
	else:
		canopy.foliage_tint = Color(0.98, 1.02, 0.94)
	add_child(canopy)

