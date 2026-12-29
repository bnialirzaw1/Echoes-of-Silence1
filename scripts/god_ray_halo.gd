extends MeshInstance3D
## Section 07: Volumetric Golden God Ray Assembly (with Section 06 Canopy Halo Crown).
## Upgrades every god ray instance into a depth-aware multi-layered volumetric sunlight
## system featuring:
##   1. Wide soft primary golden sunlight beam (with depth-aware scattering & canopy gobo)
##   2. Narrow secondary light shafts at offset Z-depths for true spatial parallax
##   3. Broad layered atmospheric scattering veil interacting with forest mist
##   4. Visible 3D floating dust motes illuminated inside the diagonal sunlight volume
##   5. Projected golden light pool with moving leaf shadows on platforms / forest floor
##   6. Multilayered Golden Halo crown at the upper canopy opening
## Scales cleanly across Cinematic (2), High (1), and Balanced (0) quality tiers.

const GOD_RAY_SHADER_PATH := "res://assets/shaders/god_ray.gdshader"
const LIGHT_POOL_SHADER_PATH := "res://assets/shaders/sun_light_pool.gdshader"
const HALO_SHADER_PATH := "res://assets/shaders/golden_halo.gdshader"

@export var crown_offset_y: float = 8.4
@export var crown_radius: float = 2.65
@export var crown_intensity: float = 0.46
@export var enable_crown_env_light: bool = false

@export_group("Section 07 Volumetric Rays")
@export var enable_secondary_shafts: bool = true
@export var enable_scatter_veil: bool = true
@export var enable_dust_motes: bool = true
@export var enable_ground_pool: bool = true
@export var enable_pool_bounce_light: bool = false
@export var beam_softness_override: float = -1.0
@export var depth_scatter_override: float = -1.0
@export var pool_scale: float = 1.0
@export var pool_intensity: float = 0.34
@export var dust_count: int = 8

static var _cached_ray_shader: Shader = null
static var _cached_pool_shader: Shader = null
static var _cached_halo_shader: Shader = null
static var _cached_dust_quad: QuadMesh = null

var _crown_halo: GoldenHalo3D
var _primary_mat: ShaderMaterial
var _primary_base_intensity: float = 0.66
var _secondary_shafts: Array[Dictionary] = []
var _scatter_veil: MeshInstance3D
var _scatter_mat: ShaderMaterial
var _scatter_base_intensity: float = 0.24

var _dust_mmi: MultiMeshInstance3D
var _dust_particles: Array[Dictionary] = []
var _dust_base_size: Vector2 = Vector2(10.4, 28.0)

var _pool_root: Node3D
var _pool_mesh: MeshInstance3D
var _pool_mat: ShaderMaterial
var _pool_light: OmniLight3D

var _phase: float = 0.0
var _quality_tier: int = 2
var _elapsed: float = 0.0
var _dust_update_accum: float = 0.0
var _is_near_layer: bool = false


func _ready() -> void:
	add_to_group("volumetric_god_rays")
	_ensure_shared_shaders()

	var wp := global_position
	_phase = fposmod(wp.x * 0.67 + wp.y * 0.43 + wp.z * 1.13 + float(get_instance_id() % 89) * 0.29, TAU * 4.0)
	_is_near_layer = wp.z > 0.35

	if mesh is QuadMesh:
		_dust_base_size = (mesh as QuadMesh).size

	_setup_primary_material()

	# Section 06 canopy crown halo (skip on near-foreground wispy shafts so Lumi stays crisp)
	if not _is_near_layer and crown_intensity > 0.02:
		_crown_halo = GoldenHalo3D.new()
		_crown_halo.name = "CanopySunbeamGoldenHalo"
		_crown_halo.position = Vector3(0.0, crown_offset_y, 0.18)
		add_child(_crown_halo)
		_crown_halo.setup({
			"base_radius": crown_radius,
			"base_intensity": crown_intensity,
			"enable_env_light": enable_crown_env_light,
			"env_light_energy": 0.95,
			"env_light_range": 14.0,
			"env_light_attenuation": 1.60,
			"pulse_speed": 0.68,
		})

	if enable_secondary_shafts and not _is_near_layer:
		_build_secondary_shafts()

	if enable_scatter_veil and not _is_near_layer:
		_build_atmospheric_scatter_veil()

	if enable_dust_motes and dust_count > 0:
		_build_sunlit_dust_motes()

	set_quality(GameState.quality_level)

	# Defer ground light-pool raycast so all platform colliders are registered in the physics world
	if enable_ground_pool and absf(wp.z) <= 6.2:
		call_deferred("_project_ground_light_pool")


func _ensure_shared_shaders() -> void:
	if _cached_ray_shader == null and ResourceLoader.exists(GOD_RAY_SHADER_PATH):
		_cached_ray_shader = load(GOD_RAY_SHADER_PATH)
	if _cached_pool_shader == null and ResourceLoader.exists(LIGHT_POOL_SHADER_PATH):
		_cached_pool_shader = load(LIGHT_POOL_SHADER_PATH)
	if _cached_halo_shader == null and ResourceLoader.exists(HALO_SHADER_PATH):
		_cached_halo_shader = load(HALO_SHADER_PATH)


func _compute_depth_scatter() -> float:
	if depth_scatter_override >= 0.0:
		return clampf(depth_scatter_override, 0.0, 0.72)
	var z := global_position.z
	if z > 0.25:
		return 0.04
	# Deeper negative Z blends progressively more with cool emerald-amber forest mist
	return clampf(inverse_lerp(-1.5, -14.0, z) * 0.48, 0.06, 0.52)


func _setup_primary_material() -> void:
	var src_mat: Material = material_override
	if src_mat == null and mesh != null and mesh.get_surface_count() > 0:
		src_mat = mesh.surface_get_material(0)
	if src_mat is ShaderMaterial:
		_primary_mat = (src_mat as ShaderMaterial).duplicate() as ShaderMaterial
	else:
		_primary_mat = ShaderMaterial.new()
		if _cached_ray_shader != null:
			_primary_mat.shader = _cached_ray_shader

	var existing_int: Variant = _primary_mat.get_shader_parameter("intensity")
	_primary_base_intensity = float(existing_int) if (existing_int is float or existing_int is int) else 0.66
	if _is_near_layer:
		_primary_base_intensity = minf(_primary_base_intensity, 0.24)

	var softness := beam_softness_override if beam_softness_override > 0.0 else (1.15 if _is_near_layer else 0.88)
	var d_scatter := _compute_depth_scatter()
	_primary_mat.set_shader_parameter("phase_offset", _phase)
	_primary_mat.set_shader_parameter("beam_softness", softness)
	_primary_mat.set_shader_parameter("shaft_sharpness", 0.92 if _is_near_layer else 1.05)
	_primary_mat.set_shader_parameter("canopy_occlusion", 0.56 if _is_near_layer else 0.72)
	_primary_mat.set_shader_parameter("mist_interaction", 0.42 if _is_near_layer else 0.62)
	_primary_mat.set_shader_parameter("dust_intensity", 0.55 if _is_near_layer else 0.78)
	_primary_mat.set_shader_parameter("distance_fade_power", 1.05 if _is_near_layer else 0.88)
	_primary_mat.set_shader_parameter("depth_fade_distance", 1.8 if _is_near_layer else 2.5)
	_primary_mat.set_shader_parameter("depth_scatter_mix", d_scatter)
	_primary_mat.render_priority = 2 if _is_near_layer else (-2 if global_position.z < -6.0 else 0)

	material_override = _primary_mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 18.0
	visibility_range_end = 74.0
	visibility_range_end_margin = 8.0
	visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _build_secondary_shafts() -> void:
	# Two narrow secondary light shafts slicing diagonally at offset X and Z depths
	# to give authentic multi-layered spatial depth and crisp canopy-gap filaments.
	var d_scatter := _compute_depth_scatter()
	var specs := [
		{
			"name": "NarrowSecondaryShaft_Near",
			"pos": Vector3(-_dust_base_size.x * 0.24, -0.45, 0.95),
			"size": Vector2(_dust_base_size.x * 0.34, _dust_base_size.y * 0.96),
			"rot_z": 0.045,
			"softness": 0.36,
			"sharpness": 1.65,
			"intensity_mul": 0.62,
			"priority": 1,
			"phase_add": 1.85,
		},
		{
			"name": "NarrowSecondaryShaft_Deep",
			"pos": Vector3(_dust_base_size.x * 0.27, 0.35, -0.85),
			"size": Vector2(_dust_base_size.x * 0.40, _dust_base_size.y * 1.04),
			"rot_z": -0.055,
			"softness": 0.44,
			"sharpness": 1.45,
			"intensity_mul": 0.54,
			"priority": -1,
			"phase_add": 3.70,
		},
	]

	_secondary_shafts.clear()
	for sp in specs:
		var mat := _primary_mat.duplicate() as ShaderMaterial
		var base_int := _primary_base_intensity * float(sp["intensity_mul"])
		mat.render_priority = int(sp["priority"])
		mat.set_shader_parameter("intensity", base_int)
		mat.set_shader_parameter("beam_softness", float(sp["softness"]))
		mat.set_shader_parameter("shaft_sharpness", float(sp["sharpness"]))
		mat.set_shader_parameter("canopy_occlusion", 0.78)
		mat.set_shader_parameter("mist_interaction", 0.52)
		mat.set_shader_parameter("dust_intensity", 0.95)
		mat.set_shader_parameter("depth_scatter_mix", clampf(d_scatter + (0.08 if float(sp["pos"].z) < 0.0 else -0.04), 0.02, 0.60))
		mat.set_shader_parameter("phase_offset", _phase + float(sp["phase_add"]))

		var qm := QuadMesh.new()
		qm.size = sp["size"]
		qm.material = mat

		var mi := MeshInstance3D.new()
		mi.name = str(sp["name"])
		mi.mesh = qm
		mi.position = sp["pos"]
		mi.rotation.z = float(sp["rot_z"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 14.0
		mi.visibility_range_end = 56.0
		mi.visibility_range_end_margin = 6.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)

		_secondary_shafts.append({
			"node": mi,
			"mat": mat,
			"base_intensity": base_int,
		})


func _build_atmospheric_scatter_veil() -> void:
	# Wide, ultra-soft atmospheric scattering layer behind the primary beam that
	# smoothly diffuses golden sunlight into the surrounding turquoise forest mist.
	_scatter_mat = _primary_mat.duplicate() as ShaderMaterial
	_scatter_base_intensity = _primary_base_intensity * 0.38
	_scatter_mat.render_priority = -3
	_scatter_mat.set_shader_parameter("intensity", _scatter_base_intensity)
	_scatter_mat.set_shader_parameter("beam_softness", 1.38)
	_scatter_mat.set_shader_parameter("shaft_sharpness", 0.35)
	_scatter_mat.set_shader_parameter("canopy_occlusion", 0.38)
	_scatter_mat.set_shader_parameter("mist_interaction", 0.92)
	_scatter_mat.set_shader_parameter("dust_intensity", 0.20)
	_scatter_mat.set_shader_parameter("distance_fade_power", 0.76)
	_scatter_mat.set_shader_parameter("depth_scatter_mix", clampf(_compute_depth_scatter() + 0.16, 0.14, 0.65))
	_scatter_mat.set_shader_parameter("phase_offset", _phase + 5.15)

	var qm := QuadMesh.new()
	qm.size = Vector2(_dust_base_size.x * 1.55, _dust_base_size.y * 1.06)
	qm.material = _scatter_mat

	_scatter_veil = MeshInstance3D.new()
	_scatter_veil.name = "AtmosphericScatterVeil"
	_scatter_veil.mesh = qm
	_scatter_veil.position = Vector3(0.0, -0.35, -1.20)
	_scatter_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scatter_veil.extra_cull_margin = 18.0
	_scatter_veil.visibility_range_end = 54.0
	_scatter_veil.visibility_range_end_margin = 6.0
	_scatter_veil.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(_scatter_veil)


func _build_sunlit_dust_motes() -> void:
	# Visible 3D floating dust motes illuminated inside the diagonal sunlight volume.
	# Shares a single QuadMesh & ShaderMaterial across all god ray instances.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = dust_count

	if _cached_dust_quad == null:
		_cached_dust_quad = QuadMesh.new()
		_cached_dust_quad.size = Vector2(1.0, 1.0)
		if _cached_halo_shader != null:
			var mat := ShaderMaterial.new()
			mat.shader = _cached_halo_shader
			mat.render_priority = 3
			mat.set_shader_parameter("layer_index", 4)
			mat.set_shader_parameter("intensity", 0.64)
			mat.set_shader_parameter("pulse_speed", 1.75)
			mat.set_shader_parameter("pulse_amount", 0.24)
			mat.set_shader_parameter("use_instance_custom", 1.0)
			_cached_dust_quad.material = mat
		else:
			var smat := StandardMaterial3D.new()
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			smat.albedo_color = Color(1.0, 0.94, 0.72, 0.80)
			_cached_dust_quad.material = smat
	mm.mesh = _cached_dust_quad

	_dust_mmi = MultiMeshInstance3D.new()
	_dust_mmi.name = "SunlitDustMotes"
	_dust_mmi.multimesh = mm
	_dust_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dust_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust_mmi.extra_cull_margin = 12.0
	_dust_mmi.visibility_range_end = 42.0
	_dust_mmi.visibility_range_end_margin = 5.0
	_dust_mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(_dust_mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 53.0 + global_position.y * 29.0 + global_position.z * 17.0)) + 707
	var half_w := _dust_base_size.x * 0.34
	var half_h := _dust_base_size.y * 0.42

	_dust_particles.clear()
	for i in range(dust_count):
		var base_p := Vector3(
			rng.randf_range(-half_w, half_w),
			rng.randf_range(-half_h, half_h * 0.72),
			rng.randf_range(-1.35, 1.35)
		)
		var size := rng.randf_range(0.16, 0.42)
		var ph := rng.randf_range(0.0, TAU)
		var spd := rng.randf_range(0.32, 0.95)
		var amp := Vector2(rng.randf_range(0.25, 0.78), rng.randf_range(0.22, 0.72))
		var bright := rng.randf_range(0.55, 1.15)
		_dust_particles.append({
			"base": base_p,
			"size": size,
			"phase": ph,
			"speed": spd,
			"amp": amp,
			"bright": bright,
		})
		mm.set_instance_color(i, Color(1.0, 0.92, 0.62, 0.88))
		mm.set_instance_custom_data(i, Color(bright, ph, 1.0, size))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, base_p))


func _project_ground_light_pool() -> void:
	if not is_inside_tree() or _cached_pool_shader == null:
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return

	# Cast along the diagonal sunlight axis in the playable gameplay plane (z = 0.0)
	# so midground god rays cast luminous golden pools onto the mossy platforms & forest floor.
	var basis_y := global_transform.basis.y.normalized()
	var sun_down := Vector3(-basis_y.x, -basis_y.y, 0.0)
	if sun_down.y > -0.15:
		sun_down = Vector3(-0.36, -0.93, 0.0)
	sun_down = sun_down.normalized()

	var beam_center := global_position
	var ray_start := Vector3(beam_center.x - sun_down.x * (_dust_base_size.y * 0.35), beam_center.y - sun_down.y * (_dust_base_size.y * 0.35), 0.0)
	var ray_end := ray_start + sun_down * (_dust_base_size.y * 1.15 + 14.0)

	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(query)

	# If primary diagonal ray missed a gap between platforms, try two slight horizontal offsets
	if hit.is_empty():
		for x_off in [-1.6, 1.6]:
			var q2 := PhysicsRayQueryParameters3D.create(
				ray_start + Vector3(x_off, 0.0, 0.0),
				ray_end + Vector3(x_off, 0.0, 0.0),
				1
			)
			q2.collide_with_areas = false
			q2.collide_with_bodies = true
			hit = space.intersect_ray(q2)
			if not hit.is_empty():
				break

	if hit.is_empty():
		return

	var hit_pos: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
	# Only project pools onto upward-facing walkable surfaces / forest floor
	if hit_normal.y < 0.45:
		return

	_pool_root = Node3D.new()
	_pool_root.name = "GoldenLightPool"
	_pool_root.top_level = true
	add_child(_pool_root)
	_pool_root.global_position = Vector3(hit_pos.x, hit_pos.y + 0.08, 0.14)

	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = _cached_pool_shader
	_pool_mat.render_priority = 2
	_pool_mat.set_shader_parameter("intensity", pool_intensity)
	_pool_mat.set_shader_parameter("canopy_gobo_strength", 0.58)
	_pool_mat.set_shader_parameter("phase_offset", _phase)
	_pool_mat.set_shader_parameter("depth_softness", 1.15)

	var pool_w := clampf(_dust_base_size.x * 0.54 * pool_scale, 3.4, 8.4)
	var pool_d := clampf(pool_w * 0.56, 2.0, 4.6)
	var qm := QuadMesh.new()
	qm.size = Vector2(pool_w, pool_d)
	qm.orientation = PlaneMesh.FACE_Y
	qm.material = _pool_mat

	_pool_mesh = MeshInstance3D.new()
	_pool_mesh.name = "PoolProjectionQuad"
	_pool_mesh.mesh = qm
	_pool_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool_mesh.extra_cull_margin = 4.0
	_pool_mesh.visibility_range_end = 52.0
	_pool_mesh.visibility_range_end_margin = 5.0
	_pool_mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	# Tilt gently toward the orthographic side-view camera (x) and follow platform slope (z)
	var slope_z := clampf(atan2(-hit_normal.x, maxf(hit_normal.y, 0.1)), -0.35, 0.35)
	_pool_mesh.rotation = Vector3(0.32, 0.0, slope_z)
	_pool_root.add_child(_pool_mesh)

	# Soft low-lying golden bounce rim hugging the moss surface so the light pool reads
	# unmistakably from the side-view orthographic camera without obscuring platform edges.
	var aura_mat := _pool_mat.duplicate() as ShaderMaterial
	aura_mat.set_shader_parameter("intensity", pool_intensity * 0.52)
	var aura_qm := QuadMesh.new()
	aura_qm.size = Vector2(pool_w * 0.96, clampf(pool_w * 0.24, 0.85, 1.65))
	aura_qm.material = aura_mat
	var aura_mi := MeshInstance3D.new()
	aura_mi.name = "PoolGroundAura"
	aura_mi.mesh = aura_qm
	aura_mi.position = Vector3(0.0, 0.24, 0.28)
	aura_mi.rotation.z = slope_z
	aura_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_mi.extra_cull_margin = 4.0
	aura_mi.visibility_range_end = 46.0
	aura_mi.visibility_range_end_margin = 5.0
	aura_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_pool_root.add_child(aura_mi)

	# Subtle warm bounce OmniLight3D on hero beams (light_cull_mask = 1 keeps Lumi's face on layer 2 crisp!)
	if enable_pool_bounce_light:
		_pool_light = OmniLight3D.new()
		_pool_light.name = "PoolWarmBounceLight"
		_pool_light.light_color = Color(1.0, 0.85, 0.48)
		_pool_light.light_energy = 0.88
		_pool_light.omni_range = clampf(pool_w * 1.15, 4.8, 8.5)
		_pool_light.omni_attenuation = 1.75
		_pool_light.light_cull_mask = 1
		_pool_light.distance_fade_enabled = true
		_pool_light.distance_fade_begin = 32.0
		_pool_light.distance_fade_length = 10.0
		_pool_light.position = Vector3(0.0, 0.95, 0.65)
		_pool_root.add_child(_pool_light)

	_apply_pool_quality()


func _process(delta: float) -> void:
	if _dust_mmi == null or not _dust_mmi.visible or _dust_particles.is_empty():
		return

	_elapsed += delta
	_dust_update_accum += delta
	# Update dust motes at ~30 Hz and cull distant beams in Chapter 01 for silky web performance
	if _dust_update_accum < 0.033:
		return
	_dust_update_accum = 0.0

	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam != null:
		var dx := absf(cam.global_position.x - global_position.x)
		if dx > 34.0:
			return

	var mm := _dust_mmi.multimesh
	if mm == null:
		return
	var vis_count := mm.visible_instance_count
	if vis_count < 0:
		vis_count = _dust_particles.size()

	var t := ForestWind.sim_time if ForestWind != null else _elapsed
	var wind_push := (ForestWind.wind_strength if ForestWind != null else 0.65) * 0.26
	var count := mini(vis_count, _dust_particles.size())
	for i in range(count):
		var d: Dictionary = _dust_particles[i]
		var base_p: Vector3 = d["base"]
		var ph: float = float(d["phase"])
		var sp: float = float(d["speed"])
		var amp: Vector2 = d["amp"]
		var sz: float = float(d["size"])
		var bright: float = float(d["bright"])

		var px := base_p.x + sin(t * sp + ph) * amp.x + sin(t * 0.35 + ph * 1.7) * wind_push
		var py := base_p.y + cos(t * sp * 0.78 + ph * 1.3) * amp.y
		var pz := base_p.z + sin(t * sp * 0.52 + ph * 0.6) * 0.24
		# Gentle twinkle as dust drifts through sunlit & shadowed canopy streaks
		var twinkle := 0.42 + 0.58 * (0.5 + 0.5 * sin(t * (1.45 + sp) + ph * 2.1))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(px, py, pz)))
		mm.set_instance_custom_data(i, Color(bright * twinkle, ph, 1.0, sz))


func set_quality(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	var half_res_val := 1.0 if PerfManager.is_volumetric_half_res() else 0.0
	var sec_scale := PerfManager.get_secondary_effect_scale()

	var primary_q := 1.0 if _quality_tier == 2 else (0.90 if _quality_tier == 1 else 0.78)
	if _primary_mat != null:
		_primary_mat.set_shader_parameter("intensity", _primary_base_intensity * primary_q)
		_primary_mat.set_shader_parameter("half_res_volumetric", half_res_val)

	for idx in range(_secondary_shafts.size()):
		var entry: Dictionary = _secondary_shafts[idx]
		var node: MeshInstance3D = entry["node"]
		var mat: ShaderMaterial = entry["mat"]
		var b_int: float = float(entry["base_intensity"])
		if is_instance_valid(node):
			node.visible = (_quality_tier >= 1) or (idx == 0)
		if mat != null:
			var sq := 1.0 if _quality_tier == 2 else (0.86 if _quality_tier == 1 else 0.70)
			mat.set_shader_parameter("intensity", b_int * sq)
			mat.set_shader_parameter("half_res_volumetric", half_res_val)

	if _scatter_veil != null and is_instance_valid(_scatter_veil):
		_scatter_veil.visible = _quality_tier >= 1 and sec_scale > 0.48
		if _scatter_mat != null:
			_scatter_mat.set_shader_parameter("intensity", _scatter_base_intensity * (1.0 if _quality_tier == 2 else 0.80))
			_scatter_mat.set_shader_parameter("half_res_volumetric", half_res_val)

	if _dust_mmi != null and is_instance_valid(_dust_mmi) and _dust_mmi.multimesh != null:
		if _quality_tier == 2 and sec_scale > 0.55:
			_dust_mmi.visible = true
			_dust_mmi.multimesh.visible_instance_count = maxi(4, int(round(float(_dust_particles.size()) * sec_scale)))
		elif _quality_tier == 1 and sec_scale > 0.50:
			_dust_mmi.visible = true
			_dust_mmi.multimesh.visible_instance_count = maxi(4, int(round(float(_dust_particles.size()) * 0.60 * sec_scale)))
		else:
			_dust_mmi.visible = false

	_apply_pool_quality()


func _apply_pool_quality() -> void:
	var pq := 1.0 if _quality_tier == 2 else (0.88 if _quality_tier == 1 else 0.72)
	if _pool_mesh != null and is_instance_valid(_pool_mesh):
		_pool_mesh.visible = true
	if _pool_mat != null:
		_pool_mat.set_shader_parameter("intensity", pool_intensity * pq)
	if _pool_root != null and is_instance_valid(_pool_root):
		var aura := _pool_root.get_node_or_null("PoolGroundAura") as MeshInstance3D
		if aura != null:
			aura.visible = _quality_tier >= 1
			if aura.mesh != null and aura.mesh.get_surface_count() > 0:
				var amat := aura.mesh.surface_get_material(0) as ShaderMaterial
				if amat != null:
					amat.set_shader_parameter("intensity", pool_intensity * 0.52 * pq)
	if _pool_light != null and is_instance_valid(_pool_light):
		_pool_light.visible = _quality_tier >= 1
		_pool_light.light_energy = 0.88 if _quality_tier == 2 else 0.66
