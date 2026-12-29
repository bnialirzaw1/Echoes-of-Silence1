extends Node3D
class_name OrganicTreeCanopy
## Procedural Hierarchical Branching & Dense Multilayered Foliage system (Section 03).
## Generates unique, seed-controlled ancient forest branch networks with:
## - Natural tapering & gradual parent-to-child thickness transitions
## - Flared branch collars at intersections for organic junctions
## - Gravity-influenced downward/outward bough curvature
## - Asymmetric growth & phototropism (upper/outer branches reaching toward canopy sunlight)
## - Aged & broken branch tips (weathered jagged snags)
## - Dense, multilayered 3D leaf clusters (non-flat angled multi-card botanical sprigs)
## - Individually visible, varied hero leaves in nearest depth layers
## - Subsurface-scattering-inspired leaf shading with warm backlit yellow-green glow.

const FOLIAGE_SHADER_PATH := "res://assets/shaders/canopy_foliage_sss.gdshader"
const CLUSTER_TEX_PATH := "res://assets/textures/leaf_cluster_sprig.png"
const SINGLE_LEAF_TEX_PATH := "res://assets/textures/leaf_single_hero.png"

@export_enum("hero_title", "awakening_hero", "curved_ancient", "hollow_ancient", "ancient_trunk", "memory_tree")
var tree_archetype: String = "curved_ancient"
@export var tree_seed: int = 0
@export var is_hero_tree: bool = false
@export var lean_direction: float = 1.0
@export var bark_tint: Color = Color(0.84, 0.78, 0.70)
@export var foliage_tint: Color = Color(1.0, 1.0, 1.0)
@export var sun_exposure_boost: float = 1.0
@export var visibility_range_max: float = 82.0

# Shared cached meshes & materials (keeps draw calls & WebGL2 shader compiles minimal!)
static var _foliage_shader: Shader = null
static var _cluster_tex: Texture2D = null
static var _single_leaf_tex: Texture2D = null
static var _cluster_mat: ShaderMaterial = null
static var _single_leaf_mat: ShaderMaterial = null
static var _cluster_mesh: ArrayMesh = null
static var _single_leaf_mesh: ArrayMesh = null
static var _impostor_quad: QuadMesh = null
static var _impostor_mat_cache: Dictionary = {}
static var _last_wind_frame: int = -1

var _branch_mesh_inst: MeshInstance3D = null
var _mm_clusters: MultiMeshInstance3D = null
var _mm_hero_leaves: MultiMeshInstance3D = null
var _impostor_card: MeshInstance3D = null
var _cluster_total: int = 0
var _hero_leaf_total: int = 0
var _last_quality: int = -1
var _last_adaptive_level: int = -1

# Collected attachment anchors during hierarchical branch growth
var _cluster_anchors: Array[Dictionary] = []
var _hero_leaf_anchors: Array[Dictionary] = []
var use_external_anchors: bool = false
var external_cluster_anchors: Array[Dictionary] = []
var external_hero_anchors: Array[Dictionary] = []
var external_crown_origin: Vector3 = Vector3(0.0, 6.0, 0.0)


func _ready() -> void:
	add_to_group("organic_tree_canopy")
	_ensure_shared_resources()
	_build_tree_canopy()
	set_quality(GameState.quality_level)


static func _ensure_shared_resources() -> void:
	if _foliage_shader == null and ResourceLoader.exists(FOLIAGE_SHADER_PATH):
		_foliage_shader = load(FOLIAGE_SHADER_PATH)
	if _cluster_tex == null and ResourceLoader.exists(CLUSTER_TEX_PATH):
		_cluster_tex = load(CLUSTER_TEX_PATH)
	if _single_leaf_tex == null and ResourceLoader.exists(SINGLE_LEAF_TEX_PATH):
		_single_leaf_tex = load(SINGLE_LEAF_TEX_PATH)

	var fc: Dictionary = EnvironmentConfig.get_foliage_config(1)
	if _cluster_mat == null and _foliage_shader != null:
		_cluster_mat = ShaderMaterial.new()
		_cluster_mat.shader = _foliage_shader
		if _cluster_tex != null:
			_cluster_mat.set_shader_parameter("albedo_texture", _cluster_tex)
		_cluster_mat.set_shader_parameter("sun_to_light_dir", fc["sun_to_light_dir"])
		_cluster_mat.set_shader_parameter("sun_sss_color", fc["sun_sss_color"])
		_cluster_mat.set_shader_parameter("edge_glow_color", fc["edge_glow_color"])
		_cluster_mat.set_shader_parameter("deep_shadow_tint", fc["deep_shadow_tint"])
		_cluster_mat.set_shader_parameter("sss_intensity", float(fc["sss_intensity"]))
		_cluster_mat.set_shader_parameter("edge_sss_boost", float(fc["edge_sss_boost"]))
		_cluster_mat.set_shader_parameter("alpha_scissor", float(fc["alpha_scissor"]))
		_cluster_mat.set_shader_parameter("base_roughness", float(fc["base_roughness"]))
		_cluster_mat.set_shader_parameter("wind_sway_scale", float(fc["wind_sway_scale"]))

	if _single_leaf_mat == null and _foliage_shader != null:
		_single_leaf_mat = ShaderMaterial.new()
		_single_leaf_mat.shader = _foliage_shader
		if _single_leaf_tex != null:
			_single_leaf_mat.set_shader_parameter("albedo_texture", _single_leaf_tex)
		_single_leaf_mat.set_shader_parameter("sun_to_light_dir", fc["sun_to_light_dir"])
		_single_leaf_mat.set_shader_parameter("sun_sss_color", fc["hero_sss_color"])
		_single_leaf_mat.set_shader_parameter("edge_glow_color", fc["edge_glow_color"])
		_single_leaf_mat.set_shader_parameter("deep_shadow_tint", fc["hero_deep_shadow_tint"])
		_single_leaf_mat.set_shader_parameter("sss_intensity", float(fc["hero_sss_intensity"]))
		_single_leaf_mat.set_shader_parameter("edge_sss_boost", float(fc["hero_edge_sss_boost"]))
		_single_leaf_mat.set_shader_parameter("alpha_scissor", float(fc["hero_alpha_scissor"]))
		_single_leaf_mat.set_shader_parameter("base_roughness", float(fc["base_roughness"]))
		_single_leaf_mat.set_shader_parameter("wind_sway_scale", float(fc["hero_wind_sway_scale"]))

	if _cluster_mesh == null:
		_cluster_mesh = _make_3d_leaf_cluster_mesh()
	if _single_leaf_mesh == null:
		_single_leaf_mesh = _make_3d_single_leaf_mesh()


static func _make_3d_leaf_cluster_mesh() -> ArrayMesh:
	# Softly splayed non-intersecting 3D botanical sprig bouquet (avoids harsh crossed-card seams)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var card_specs := [
		{"yaw": 0.0, "pitch": 0.14, "roll": 0.06, "scale": Vector2(1.08, 1.16), "cup": 0.16, "off": Vector3(0.0, 0.06, 0.18)},
		{"yaw": 0.78, "pitch": 0.26, "roll": -0.22, "scale": Vector2(0.96, 1.08), "cup": 0.16, "off": Vector3(0.24, -0.02, -0.10)},
		{"yaw": -0.76, "pitch": 0.24, "roll": 0.24, "scale": Vector2(0.98, 1.06), "cup": 0.15, "off": Vector3(-0.24, -0.04, -0.12)},
	]

	for spec in card_specs:
		var basis := Basis.from_euler(Vector3(float(spec["pitch"]), float(spec["yaw"]), float(spec["roll"])))
		var sc: Vector2 = spec["scale"]
		var cup: float = float(spec["cup"])
		var off: Vector3 = spec["off"]
		var hw := 0.55 * sc.x
		var h := 1.15 * sc.y

		# 3x3 curved grid per sprig card (arched outward + cupped along center midrib)
		var rows := 3
		var cols := 2
		for r in range(rows):
			var v0 := float(r) / float(rows)
			var v1 := float(r + 1) / float(rows)
			for c in range(cols):
				var u0 := float(c) / float(cols)
				var u1 := float(c + 1) / float(cols)

				var p00 := _eval_sprig_pt(u0, v0, hw, h, cup, basis) + off
				var p10 := _eval_sprig_pt(u1, v0, hw, h, cup, basis) + off
				var p01 := _eval_sprig_pt(u0, v1, hw, h, cup, basis) + off
				var p11 := _eval_sprig_pt(u1, v1, hw, h, cup, basis) + off

				# Texture UV: v=1 is stem bottom, v=0 is sprig tip top
				var uv00 := Vector2(u0, 1.0 - v0)
				var uv10 := Vector2(u1, 1.0 - v0)
				var uv01 := Vector2(u0, 1.0 - v1)
				var uv11 := Vector2(u1, 1.0 - v1)

				st.set_uv(uv00)
				st.add_vertex(p00)
				st.set_uv(uv10)
				st.add_vertex(p10)
				st.set_uv(uv11)
				st.add_vertex(p11)

				st.set_uv(uv00)
				st.add_vertex(p00)
				st.set_uv(uv11)
				st.add_vertex(p11)
				st.set_uv(uv01)
				st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()
	if _cluster_mat != null:
		mesh.surface_set_material(0, _cluster_mat)
	return mesh


static func _eval_sprig_pt(u: float, v: float, hw: float, h: float, cup: float, basis: Basis) -> Vector3:
	var x := (u - 0.5) * 2.0 * hw
	var y := v * h
	# Natural outward arch along length + subtle V-cup along width
	var arch_z := sin(v * PI) * cup - v * v * (cup * 0.85)
	var v_fold := absf(u - 0.5) * 2.0 * (cup * 0.45)
	return basis * Vector3(x, y, arch_z + v_fold)


static func _make_3d_single_leaf_mesh() -> ArrayMesh:
	# Individually sculpted 3D leaf blade with subtle midrib V-fold and graceful tip arch.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := 0.24
	var h := 0.56
	var rows := 3
	var cols := 2
	for r in range(rows):
		var v0 := float(r) / float(rows)
		var v1 := float(r + 1) / float(rows)
		for c in range(cols):
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)

			var p00 := _eval_leaf_pt(u0, v0, hw, h)
			var p10 := _eval_leaf_pt(u1, v0, hw, h)
			var p01 := _eval_leaf_pt(u0, v1, hw, h)
			var p11 := _eval_leaf_pt(u1, v1, hw, h)

			var uv00 := Vector2(u0, 1.0 - v0)
			var uv10 := Vector2(u1, 1.0 - v0)
			var uv01 := Vector2(u0, 1.0 - v1)
			var uv11 := Vector2(u1, 1.0 - v1)

			st.set_uv(uv00)
			st.add_vertex(p00)
			st.set_uv(uv10)
			st.add_vertex(p10)
			st.set_uv(uv11)
			st.add_vertex(p11)

			st.set_uv(uv00)
			st.add_vertex(p00)
			st.set_uv(uv11)
			st.add_vertex(p11)
			st.set_uv(uv01)
			st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()
	if _single_leaf_mat != null:
		mesh.surface_set_material(0, _single_leaf_mat)
	return mesh


static func _eval_leaf_pt(u: float, v: float, hw: float, h: float) -> Vector3:
	var x := (u - 0.5) * 2.0 * hw
	var y := v * h
	# Graceful downward droop near tip + gentle V-shaped midrib crease
	var droop_z := sin(v * PI * 0.85) * 0.045 - v * v * 0.075
	var crease_z := absf(u - 0.5) * 0.055 * sin(v * PI)
	return Vector3(x, y, droop_z + crease_z)


func _compute_effective_seed() -> int:
	if tree_seed != 0:
		return tree_seed
	var wp := global_position
	var h := int(round(wp.x * 73.13 + wp.y * 197.7 + wp.z * 41.9))
	h = h ^ hash(get_parent().name if get_parent() != null else name)
	return abs(h) + 101


func _get_archetype_config() -> Dictionary:
	match tree_archetype:
		"hero_title":
			return {
				"crown_origin": Vector3(0.35, 4.55, 0.45),
				"primary_count": 4,
				"primary_len": Vector2(3.6, 5.8),
				"primary_radius": Vector2(0.24, 0.38),
				"max_depth": 2,
				"spread_x": 1.45,
				"spread_y": 0.72,
				"gravity_sag": 0.34,
				"phototropism": 0.32,
				"broken_chance": 0.18,
				"cluster_scale": Vector2(0.95, 1.55),
				"clusters_per_tip": 2,
				"spawn_hero_leaves": true,
				"hero_leaf_scale": Vector2(0.72, 1.30),
				"hero_leaves_per_tip": 3,
				"ring_sides": 7,
				"segs_per_branch": 6,
				"bias_right": 0.72,
			}
		"awakening_hero":
			return {
				"crown_origin": Vector3(0.25, 5.2, 0.2),
				"primary_count": 4,
				"primary_len": Vector2(4.2, 6.6),
				"primary_radius": Vector2(0.26, 0.42),
				"max_depth": 2,
				"spread_x": 1.30,
				"spread_y": 0.95,
				"gravity_sag": 0.28,
				"phototropism": 0.38,
				"broken_chance": 0.20,
				"cluster_scale": Vector2(1.08, 1.78),
				"clusters_per_tip": 2,
				"spawn_hero_leaves": true,
				"hero_leaf_scale": Vector2(0.80, 1.42),
				"hero_leaves_per_tip": 2,
				"ring_sides": 7,
				"segs_per_branch": 6,
				"bias_right": 0.32,
			}
		"memory_tree":
			return {
				"crown_origin": Vector3(0.0, 29.0, -9.8),
				"primary_count": 7,
				"primary_len": Vector2(16.0, 29.0),
				"primary_radius": Vector2(0.95, 1.65),
				"max_depth": 2,
				"spread_x": 1.65,
				"spread_y": 0.86,
				"gravity_sag": 0.32,
				"phototropism": 0.40,
				"broken_chance": 0.16,
				"cluster_scale": Vector2(3.6, 6.2),
				"clusters_per_tip": 3,
				"spawn_hero_leaves": true,
				"hero_leaf_scale": Vector2(1.85, 3.20),
				"hero_leaves_per_tip": 2,
				"ring_sides": 8,
				"segs_per_branch": 7,
				"bias_right": 0.0,
			}
		"hollow_ancient":
			return {
				"crown_origin": Vector3(0.0, 6.1, 0.0),
				"primary_count": 3,
				"primary_len": Vector2(3.4, 5.4),
				"primary_radius": Vector2(0.22, 0.34),
				"max_depth": 2,
				"spread_x": 1.22,
				"spread_y": 0.92,
				"gravity_sag": 0.26,
				"phototropism": 0.36,
				"broken_chance": 0.24,
				"cluster_scale": Vector2(1.05, 1.72),
				"clusters_per_tip": 2,
				"spawn_hero_leaves": is_hero_tree,
				"hero_leaf_scale": Vector2(0.75, 1.28),
				"hero_leaves_per_tip": 2,
				"ring_sides": 6,
				"segs_per_branch": 5,
				"bias_right": 0.0,
			}
		"ancient_trunk":
			return {
				"crown_origin": Vector3(0.0, 2.75, 0.0),
				"primary_count": 3,
				"primary_len": Vector2(3.2, 5.2),
				"primary_radius": Vector2(0.20, 0.32),
				"max_depth": 2,
				"spread_x": 1.25,
				"spread_y": 0.90,
				"gravity_sag": 0.24,
				"phototropism": 0.42,
				"broken_chance": 0.20,
				"cluster_scale": Vector2(1.00, 1.64),
				"clusters_per_tip": 2,
				"spawn_hero_leaves": is_hero_tree,
				"hero_leaf_scale": Vector2(0.75, 1.25),
				"hero_leaves_per_tip": 2,
				"ring_sides": 6,
				"segs_per_branch": 5,
				"bias_right": 0.0,
			}
		_: # "curved_ancient"
			return {
				"crown_origin": Vector3(0.22 * lean_direction, 5.4, 0.0),
				"primary_count": 3,
				"primary_len": Vector2(3.6, 5.6),
				"primary_radius": Vector2(0.22, 0.35),
				"max_depth": 2,
				"spread_x": 1.28,
				"spread_y": 0.92,
				"gravity_sag": 0.28,
				"phototropism": 0.38,
				"broken_chance": 0.20,
				"cluster_scale": Vector2(1.05, 1.75),
				"clusters_per_tip": 2,
				"spawn_hero_leaves": is_hero_tree,
				"hero_leaf_scale": Vector2(0.75, 1.30),
				"hero_leaves_per_tip": 2,
				"ring_sides": 6,
				"segs_per_branch": 5,
				"bias_right": 0.22 * lean_direction,
			}


func _build_tree_canopy() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _compute_effective_seed()
	var cfg := _get_archetype_config()

	_cluster_anchors.clear()
	_hero_leaf_anchors.clear()

	# When OrganicAncientTreeBuilder has already built smooth curved trunk + organic branches,
	# consume its foliage anchors directly so we never duplicate branches or create disjointed joints.
	if use_external_anchors:
		cfg["crown_origin"] = external_crown_origin
		for a in external_cluster_anchors:
			_cluster_anchors.append(a)
		for ha in external_hero_anchors:
			_hero_leaf_anchors.append(ha)
		_build_foliage_multimeshes(rng, cfg)
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var origin: Vector3 = cfg["crown_origin"]
	var primary_count: int = int(cfg["primary_count"])
	var len_range: Vector2 = cfg["primary_len"]
	var rad_range: Vector2 = cfg["primary_radius"]
	var max_depth: int = int(cfg["max_depth"])
	var bias_right: float = float(cfg["bias_right"])
	var spread_x: float = float(cfg["spread_x"])
	var spread_y: float = float(cfg["spread_y"])

	# Asymmetric azimuthal distribution around the crown so silhouettes are never mirror-symmetric
	var base_phase := rng.randf_range(0.0, TAU)
	for i in range(primary_count):
		var frac := float(i) / float(maxi(primary_count, 1))
		# Distribute primary boughs primarily across the X-Y camera plane with natural Z depth
		var side_angle := lerpf(-1.28, 1.28, frac) + rng.randf_range(-0.24, 0.24) + bias_right * 0.45
		var depth_angle := sin(base_phase + float(i) * 2.39996) * 0.58 + rng.randf_range(-0.22, 0.22)
		var elev := lerpf(0.24, 0.88, 1.0 - absf(frac - 0.5) * 1.45) + rng.randf_range(-0.18, 0.22)

		var dir := Vector3(
			sin(side_angle) * spread_x,
			elev * spread_y,
			sin(depth_angle) * 0.62
		).normalized()

		# Asymmetric limb dominance: some limbs grow longer/stouter, some shorter
		var dominance := rng.randf_range(0.76, 1.24)
		if i == 0 or i == primary_count - 1:
			# Lower sweeping lateral limbs curve outward more strongly
			dir.y *= 0.68
			dir = dir.normalized()

		var b_len := rng.randf_range(len_range.x, len_range.y) * dominance
		var b_rad := rng.randf_range(rad_range.x, rad_range.y) * lerpf(0.84, 1.15, dominance - 0.76)

		# Slight vertical stagger along the upper trunk so limbs don't radiate from a single point
		var start_pos := origin + Vector3(
			rng.randf_range(-0.35, 0.35) * (b_rad * 2.5),
			rng.randf_range(-0.65, 0.85) * (b_len * 0.16),
			rng.randf_range(-0.28, 0.28) * (b_rad * 2.5)
		)

		_grow_branch_recursive(
			st,
			rng,
			cfg,
			start_pos,
			dir,
			b_len,
			b_rad,
			0,
			max_depth
		)

	var branch_mesh := st.commit()
	if branch_mesh != null and branch_mesh.get_surface_count() > 0:
		var bw_str := 0.72 if tree_archetype == "hero_title" else (0.44 if tree_archetype == "memory_tree" else 0.65)
		var bark_mat := BarkMaterialHelper.create_bark_material({
			"is_hero_tree": is_hero_tree or tree_archetype == "memory_tree",
			"albedo_tint": bark_tint,
			"triplanar_scale": 0.24 if tree_archetype != "memory_tree" else 0.14,
			"normal_strength": 0.28,
			"detail_normal_strength": 0.12,
			"moss_amount": 0.46,
			"base_roughness": 0.92,
			"wetness": 0.08,
			"displacement_strength": 0.045 if is_hero_tree else 0.0,
			"gold_rim_strength": 0.14,
			"cyan_bounce_strength": 0.10,
			"branch_wind_strength": bw_str,
			"dapple_shadow_strength": 0.20,
		})
		if bark_mat != null:
			branch_mesh.surface_set_material(0, bark_mat)

		_branch_mesh_inst = MeshInstance3D.new()
		_branch_mesh_inst.name = "HierarchicalBranches"
		_branch_mesh_inst.mesh = branch_mesh
		_branch_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if visibility_range_max > 0.0 and tree_archetype != "memory_tree" and tree_archetype != "hero_title":
			_branch_mesh_inst.visibility_range_end = visibility_range_max + 14.0
		add_child(_branch_mesh_inst)

	_build_foliage_multimeshes(rng, cfg)


func _grow_branch_recursive(
	st: SurfaceTool,
	rng: RandomNumberGenerator,
	cfg: Dictionary,
	start_pos: Vector3,
	start_dir: Vector3,
	length: float,
	base_radius: float,
	depth: int,
	max_depth: int
) -> void:
	var segs: int = maxi(4, int(cfg["segs_per_branch"]) - depth)
	var sides: int = maxi(5, int(cfg["ring_sides"]) - depth)
	var gravity_sag: float = float(cfg["gravity_sag"])
	var phototropism: float = float(cfg["phototropism"])

	# All branches taper organically into rounded living tips (no abruptly cut broken snags)
	var is_broken := false
	var eff_len := length
	var tip_radius := base_radius * rng.randf_range(0.15, 0.24)

	# Recess start slightly into parent axis for seamless flared branch collar
	var collar_start := start_pos - start_dir * (base_radius * 0.55)

	# Build curved organic spine points with gravity sag, phototropism, and gnarled twist
	var spine_pts: Array[Vector3] = []
	var spine_dirs: Array[Vector3] = []
	var spine_rads: Array[float] = []

	var cur_pos := collar_start
	var cur_dir := start_dir.normalized()
	var step_len := (eff_len + base_radius * 0.55) / float(segs)
	var gnarl_phase := rng.randf_range(0.0, TAU)
	var gnarl_axis := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.4, 0.4), rng.randf_range(-1.0, 1.0)).normalized()
	var sun_dir := Vector3(-0.22, 0.94, 0.14).normalized()

	# Horizontal factor: lower/flatter boughs sag more under gravity; upper limbs reach for sunlight
	var horiz_factor := 1.0 - absf(cur_dir.y)
	var upper_factor := clampf(cur_dir.y * 0.5 + 0.5, 0.0, 1.0)

	for s in range(segs + 1):
		var t := float(s) / float(segs)
		spine_pts.append(cur_pos)
		spine_dirs.append(cur_dir)

		# Smooth power-law tapering + flared branch collar at base (t < 0.22)
		var r := lerpf(base_radius, tip_radius, pow(t, 0.84))
		if t < 0.22:
			var collar_t := 1.0 - (t / 0.22)
			var flare := 1.0 + collar_t * collar_t * (0.44 if depth == 0 else 0.36)
			r *= flare
		if is_broken and s == segs:
			# Blunted jagged snag step at broken tip
			r *= 0.86
		spine_rads.append(maxf(r, 0.014))

		if s < segs:
			# Apply gravity sag (heaviest in mid-span of horizontal boughs)
			var sag := Vector3(0.0, -gravity_sag * (0.45 + 0.85 * horiz_factor) * (0.35 + t * 0.9), 0.0)
			# Apply phototropism (stronger on upper/outer twigs reaching toward canopy sunlight)
			var photo_w := phototropism * (0.28 + 0.72 * upper_factor) * (0.4 + 0.6 * t) * (1.0 + float(depth) * 0.28)
			var photo := sun_dir * photo_w
			# Subtle organic gnarl wave
			var gnarl := gnarl_axis * (sin(t * PI * 2.2 + gnarl_phase) * 0.14 * (1.0 - t * 0.35))

			cur_dir = (cur_dir + (sag + photo + gnarl) * (1.0 / float(segs)) * 2.2).normalized()
			cur_pos = cur_pos + cur_dir * step_len

	# Emit tubular bark geometry along the curved spine with hierarchical vertex wind weights:
	# COLOR.r = thick-branch sway weight (0 at trunk collar, slow heavy motion along thick boughs)
	# COLOR.g = thin-branch bend weight (0 on thick primary limbs, supple bend on thin branches/twigs)
	# COLOR.b = unique per-branch phase seed (prevents neighboring branches from swaying in sync)
	var branch_seed := rng.randf()
	var base_thick := 0.0 if depth == 0 else (0.16 if depth == 1 else (0.42 if depth == 2 else 0.68))
	var tip_thick := 0.20 if depth == 0 else (0.46 if depth == 1 else (0.72 if depth == 2 else 0.94))
	var base_thin := 0.0 if depth == 0 else (0.04 if depth == 1 else (0.34 if depth == 2 else 0.68))
	var tip_thin := 0.06 if depth == 0 else (0.38 if depth == 1 else (0.74 if depth == 2 else 1.0))
	_append_branch_tube(st, spine_pts, spine_dirs, spine_rads, sides, is_broken, rng, base_thick, tip_thick, base_thin, tip_thin, branch_seed)

	# Spawn child hierarchical branches (~50% fewer secondary twigs for cleaner silhouettes)
	if depth < max_depth:
		var child_count := 2 if depth == 0 else 1
		if is_broken:
			child_count = maxi(1, child_count - 1)

		for c in range(child_count):
			var attach_t := lerpf(0.42, 0.84, float(c) / float(maxi(child_count - 1, 1))) + rng.randf_range(-0.08, 0.08)
			attach_t = clampf(attach_t, 0.32, 0.90)
			if is_broken and attach_t > 0.76:
				attach_t = rng.randf_range(0.32, 0.70)

			var seg_f := attach_t * float(segs)
			var si := mini(int(seg_f), segs - 1)
			var local_t := seg_f - float(si)
			var attach_pos: Vector3 = spine_pts[si].lerp(spine_pts[si + 1], local_t)
			var parent_dir: Vector3 = spine_dirs[si].lerp(spine_dirs[si + 1], local_t).normalized()
			var parent_r: float = lerpf(spine_rads[si], spine_rads[si + 1], local_t)

			# Asymmetric branching angle (alternating left/right/outward with organic randomness)
			var side_sign := -1.0 if ((c + depth) % 2 == 0) else 1.0
			var yaw_off := side_sign * rng.randf_range(0.42, 0.92)
			var pitch_off := rng.randf_range(-0.18, 0.42) + (0.14 if depth >= 1 else 0.0)
			var rot := Basis.from_euler(Vector3(pitch_off, yaw_off, side_sign * rng.randf_range(0.18, 0.52)))
			var child_dir := (rot * parent_dir).normalized()
			# Slight upward phototropism bias on child shoots
			child_dir = (child_dir + Vector3(0.0, 0.24, 0.0)).normalized()

			# Gradual thickness transition (pipe-model ratio)
			var child_r := parent_r * rng.randf_range(0.56, 0.72)
			var child_len := eff_len * rng.randf_range(0.56, 0.74)

			_grow_branch_recursive(
				st,
				rng,
				cfg,
				attach_pos,
				child_dir,
				child_len,
				child_r,
				depth + 1,
				max_depth
			)

	# Record foliage attachment anchors along live outer branches (~40% fewer overlapping clusters)
	if not is_broken and depth >= 1:
		var tip_pos: Vector3 = spine_pts[segs]
		var tip_dir: Vector3 = spine_dirs[segs]
		var sun_exp := clampf(0.35 + (tip_pos.y - float(cfg["crown_origin"].y)) * 0.08 + float(depth) * 0.16, 0.15, 1.0) * sun_exposure_boost
		_cluster_anchors.append({
			"pos": tip_pos,
			"dir": tip_dir,
			"sun": clampf(sun_exp, 0.15, 1.0),
			"depth": depth,
			"is_tip": true,
		})
		if depth == 1 and segs >= 4:
			var mid_idx := int(segs * 0.62)
			_cluster_anchors.append({
				"pos": spine_pts[mid_idx],
				"dir": spine_dirs[mid_idx],
				"sun": clampf(sun_exp * 0.72, 0.12, 0.95),
				"depth": depth,
				"is_tip": false,
			})
		# Individual hero leaves on outer twigs of nearest/hero trees
		if bool(cfg["spawn_hero_leaves"]) and depth >= maxi(1, max_depth - 1):
			_hero_leaf_anchors.append({
				"pos": tip_pos,
				"dir": tip_dir,
				"sun": clampf(sun_exp * 1.08, 0.25, 1.0),
			})


func _append_branch_tube(
	st: SurfaceTool,
	pts: Array[Vector3],
	dirs: Array[Vector3],
	rads: Array[float],
	sides: int,
	is_broken: bool,
	rng: RandomNumberGenerator,
	base_thick: float,
	tip_thick: float,
	base_thin: float,
	tip_thin: float,
	branch_seed: float
) -> void:
	var rings: Array[Array] = []
	var ring_colors: Array[Color] = []
	var ring_count := pts.size()

	# Build parallel-transported orthonormal frames along the spine
	var prev_right := Vector3.RIGHT
	for i in range(ring_count):
		var frac := float(i) / float(maxi(ring_count - 1, 1))
		var bend_curve := frac * frac
		ring_colors.append(Color(
			lerpf(base_thick, tip_thick, bend_curve),
			lerpf(base_thin, tip_thin, bend_curve),
			branch_seed,
			1.0
		))

		var fwd: Vector3 = dirs[i].normalized()
		var up_ref := Vector3.UP if absf(fwd.dot(Vector3.UP)) < 0.92 else Vector3.FORWARD
		var right := fwd.cross(up_ref).normalized()
		if i > 0 and right.dot(prev_right) < 0.0:
			right = -right
		prev_right = right
		var bitan := right.cross(fwd).normalized()

		var r: float = rads[i]
		var ring: Array[Vector3] = []
		for s in range(sides):
			var ang := (float(s) / float(sides)) * TAU
			# Slight organic fluting / roughness on cross-section
			var flute := 1.0 + sin(ang * 3.0 + float(i) * 0.7) * 0.06
			if is_broken and i == ring_count - 1:
				# Jagged splintered broken branch tip
				var jag := rng.randf_range(-0.18, 0.24) * r
				var p := pts[i] + (right * cos(ang) + bitan * sin(ang)) * (r * flute) + fwd * jag
				ring.append(p)
			else:
				var p := pts[i] + (right * cos(ang) + bitan * sin(ang)) * (r * flute)
				ring.append(p)
		rings.append(ring)

	# Compute exact smooth analytic vertex normals across every ring and UV seam
	var normals: Array[Array] = []
	for i in range(ring_count):
		var nring: Array[Vector3] = []
		var ip := maxi(i - 1, 0)
		var inx := mini(i + 1, ring_count - 1)
		var center: Vector3 = pts[i]
		for s in range(sides):
			var sp := (s - 1 + sides) % sides
			var sn := (s + 1) % sides
			var dp_s: Vector3 = rings[i][sn] - rings[i][sp]
			var dp_i: Vector3 = rings[inx][s] - rings[ip][s]
			var n := dp_s.cross(dp_i)
			if n.length_squared() < 0.00001:
				n = (rings[i][s] - center).normalized()
			else:
				n = n.normalized()
			if n.dot(rings[i][s] - center) < 0.0:
				n = -n
			nring.append(n)
		normals.append(nring)

	# Connect rings into smooth-shaded quads
	for i in range(ring_count - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var n0: Array = normals[i]
		var n1: Array = normals[i + 1]
		var c0: Color = ring_colors[i]
		var c1: Color = ring_colors[i + 1]
		var v0 := float(i) / float(ring_count - 1)
		var v1 := float(i + 1) / float(ring_count - 1)
		for s in range(sides):
			var sn := (s + 1) % sides
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)

			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[sn]
			var p01: Vector3 = r1[s]
			var p11: Vector3 = r1[sn]

			st.set_color(c0)
			st.set_normal(n0[s])
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(c0)
			st.set_normal(n0[sn])
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_color(c1)
			st.set_normal(n1[sn])
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_color(c0)
			st.set_normal(n0[s])
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(c1)
			st.set_normal(n1[sn])
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_color(c1)
			st.set_normal(n1[s])
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

	# Smooth rounded living tip dome
	var last_ring: Array = rings[ring_count - 1]
	var last_norms: Array = normals[ring_count - 1]
	var last_col: Color = ring_colors[ring_count - 1]
	var tip_dir: Vector3 = dirs[ring_count - 1].normalized()
	var tip_center: Vector3 = pts[ring_count - 1] + tip_dir * (rads[ring_count - 1] * 0.85)
	for s in range(sides):
		var sn := (s + 1) % sides
		st.set_color(last_col)
		st.set_normal(last_norms[s])
		st.set_uv(Vector2(float(s) / float(sides), 1.0))
		st.add_vertex(last_ring[s])
		st.set_color(last_col)
		st.set_normal(last_norms[sn])
		st.set_uv(Vector2(float(s + 1) / float(sides), 1.0))
		st.add_vertex(last_ring[sn])
		st.set_color(last_col)
		st.set_normal(tip_dir)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(tip_center)


func _build_foliage_multimeshes(rng: RandomNumberGenerator, cfg: Dictionary) -> void:
	# 1. Dense Multilayered Leaf Clusters (MultiMeshInstance3D)
	var cluster_entries: Array[Dictionary] = []
	var c_scale_range: Vector2 = cfg["cluster_scale"]
	var clusters_per_tip: int = int(cfg["clusters_per_tip"])

	for anchor in _cluster_anchors:
		var pos: Vector3 = anchor["pos"]
		var b_dir: Vector3 = anchor["dir"]
		var sun_exp: float = float(anchor["sun"])
		var is_tip: bool = bool(anchor["is_tip"])
		var count := clusters_per_tip if is_tip else maxi(2, clusters_per_tip - 1)

		for k in range(count):
			# Multi-shell radial placement around the branch anchor (inner shaded -> outer sunlit)
			var shell := float(k) / float(maxi(count - 1, 1))
			var sc := rng.randf_range(c_scale_range.x, c_scale_range.y) * lerpf(1.12, 0.78, shell)
			var offset_r := sc * rng.randf_range(0.18, 0.58)
			var offset := Vector3(
				rng.randf_range(-1.0, 1.0),
				rng.randf_range(-0.55, 0.85),
				rng.randf_range(-0.85, 0.85)
			).normalized() * offset_r

			# Orient cluster organically outward along branch + controlled random tilt
			var yaw := rng.randf_range(0.0, TAU)
			var pitch := rng.randf_range(-0.52, 0.68) + b_dir.y * 0.25
			var roll := rng.randf_range(-0.48, 0.48)
			var basis := Basis.from_euler(Vector3(pitch, yaw, roll)).scaled(
				Vector3(sc * rng.randf_range(0.88, 1.15), sc * rng.randf_range(0.88, 1.15), sc * rng.randf_range(0.88, 1.15))
			)

			var local_sun := clampf(sun_exp * lerpf(0.68, 1.16, shell) + offset.y * 0.12, 0.14, 1.0)
			var leaf_vars := _sample_leaf_variation(rng, local_sun)
			cluster_entries.append({
				"xform": Transform3D(basis, pos + offset),
				"color": leaf_vars["color"],
				"custom": leaf_vars["custom"],
			})

	_cluster_total = cluster_entries.size()
	if _cluster_total > 0 and _cluster_mesh != null:
		_mm_clusters = _create_multimesh("CanopyLeafClusters", _cluster_mesh, cluster_entries)

	# 2. Individually Visible Hero Leaves in Nearest Depth Layers (MultiMeshInstance3D)
	var hero_entries: Array[Dictionary] = []
	if bool(cfg["spawn_hero_leaves"]) and not _hero_leaf_anchors.is_empty():
		var hl_scale_range: Vector2 = cfg["hero_leaf_scale"]
		var hl_per_tip: int = int(cfg["hero_leaves_per_tip"])
		for anchor in _hero_leaf_anchors:
			var pos: Vector3 = anchor["pos"]
			var sun_exp: float = float(anchor["sun"])
			for k in range(hl_per_tip):
				var sc := rng.randf_range(hl_scale_range.x, hl_scale_range.y)
				# Fan individual leaves gracefully around outer twigs & silhouette edges
				var off := Vector3(
					rng.randf_range(-0.95, 0.95),
					rng.randf_range(-0.70, 0.85),
					rng.randf_range(-0.35, 0.78) # slightly forward-biased so clearly visible in nearest depth!
				) * (sc * 0.78)
				var yaw := rng.randf_range(-1.35, 1.35)
				var pitch := rng.randf_range(-0.45, 0.75)
				var roll := rng.randf_range(-1.15, 1.15)
				var basis := Basis.from_euler(Vector3(pitch, yaw, roll)).scaled(
					Vector3(sc * rng.randf_range(0.82, 1.22), sc * rng.randf_range(0.85, 1.25), sc)
				)
				var local_sun := clampf(sun_exp * rng.randf_range(0.82, 1.18), 0.25, 1.0)
				var leaf_vars := _sample_leaf_variation(rng, local_sun)
				hero_entries.append({
					"xform": Transform3D(basis, pos + off),
					"color": leaf_vars["color"],
					"custom": leaf_vars["custom"],
				})

	_hero_leaf_total = hero_entries.size()
	if _hero_leaf_total > 0 and _single_leaf_mesh != null:
		_mm_hero_leaves = _create_multimesh("IndividualHeroLeaves", _single_leaf_mesh, hero_entries)

	# 3. LOD2 Distant Tree Canopy Impostor Card (2-triangle far-field silhouette replacement)
	if tree_archetype != "hero_title" and tree_archetype != "memory_tree":
		_build_impostor_card(cfg)


func _build_impostor_card(cfg: Dictionary) -> void:
	if _cluster_tex == null:
		return
	if _impostor_quad == null:
		_impostor_quad = QuadMesh.new()
		_impostor_quad.size = Vector2(1.0, 1.0)

	var tint_key := "%d_%d_%d" % [
		int(round(foliage_tint.r * 10.0)),
		int(round(foliage_tint.g * 10.0)),
		int(round(foliage_tint.b * 10.0)),
	]
	var imp_mat: StandardMaterial3D
	if _impostor_mat_cache.has(tint_key):
		imp_mat = _impostor_mat_cache[tint_key]
	else:
		imp_mat = StandardMaterial3D.new()
		imp_mat.albedo_texture = _cluster_tex
		imp_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		imp_mat.albedo_color = Color(
			clampf(foliage_tint.r * 0.54, 0.25, 0.85),
			clampf(foliage_tint.g * 0.72, 0.35, 0.92),
			clampf(foliage_tint.b * 0.62, 0.30, 0.88),
			0.92
		)
		imp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		imp_mat.alpha_scissor_threshold = 0.36
		imp_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		imp_mat.roughness = 0.86
		imp_mat.metallic = 0.0
		imp_mat.metallic_specular = 0.07
		imp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_impostor_mat_cache[tint_key] = imp_mat

	var crown_origin: Vector3 = cfg["crown_origin"]
	var len_range: Vector2 = cfg["primary_len"]
	var spread_x: float = float(cfg["spread_x"])
	var card_w := clampf(len_range.y * spread_x * 1.38, 6.2, 13.5)
	var card_h := clampf(len_range.y * 1.18, 5.2, 10.5)

	_impostor_card = MeshInstance3D.new()
	_impostor_card.name = "CanopyImpostorLOD2"
	_impostor_card.mesh = _impostor_quad
	_impostor_card.material_override = imp_mat
	_impostor_card.position = crown_origin + Vector3(0.0, card_h * 0.26, -0.35)
	_impostor_card.scale = Vector3(card_w, card_h, 1.0)
	_impostor_card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_impostor_card.extra_cull_margin = 6.0
	_impostor_card.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(_impostor_card)


func _sample_leaf_variation(rng: RandomNumberGenerator, sun_exposure: float) -> Dictionary:
	# Rich botanical variation across leaf age, color, saturation, translucency & moisture:
	# - Young sunlit tips: warm translucent yellow-green / fresh emerald, high saturation, dewy
	# - Mature mid-canopy: deep vibrant emerald-forest green, balanced translucency
	# - Aged / shaded leaves: muted olive-moss & deep forest teal, lower translucency, matte
	var age_roll := rng.randf()
	var tint_col: Color
	var translucency: float
	var moisture: float

	if age_roll < 0.30 + sun_exposure * 0.22:
		# Fresh young / sunlit leaves (warm yellow-green & bright emerald)
		tint_col = Color(
			rng.randf_range(0.96, 1.24),
			rng.randf_range(1.04, 1.26),
			rng.randf_range(0.56, 0.84),
			sun_exposure
		)
		translucency = rng.randf_range(0.76, 1.00)
		moisture = rng.randf_range(0.55, 0.92)
	elif age_roll < 0.78:
		# Mature healthy ancient forest foliage (rich deep emerald & jade)
		tint_col = Color(
			rng.randf_range(0.68, 0.94),
			rng.randf_range(0.86, 1.08),
			rng.randf_range(0.68, 0.94),
			sun_exposure
		)
		translucency = rng.randf_range(0.48, 0.78)
		moisture = rng.randf_range(0.35, 0.74)
	else:
		# Aged / weathered / mossy leaves (muted olive-gold & deep forest moss)
		tint_col = Color(
			rng.randf_range(0.74, 0.96),
			rng.randf_range(0.72, 0.90),
			rng.randf_range(0.46, 0.68),
			sun_exposure * 0.85
		)
		translucency = rng.randf_range(0.28, 0.56)
		moisture = rng.randf_range(0.14, 0.44)

	# Apply tree/region foliage tint
	tint_col.r *= foliage_tint.r
	tint_col.g *= foliage_tint.g
	tint_col.b *= foliage_tint.b

	var custom := Color(
		rng.randf_range(0.0, TAU),        # r: wind phase delay
		translucency,                     # g: subsurface translucency / light transmission
		moisture,                         # b: surface moisture (roughness / dewy sheen)
		rng.randf_range(0.55, 1.45)       # a: leaf flutter amplitude
	)
	return {"color": tint_col, "custom": custom}


func _create_multimesh(node_name: String, mesh: Mesh, entries: Array[Dictionary]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = entries.size()
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		mm.set_instance_transform(i, e["xform"])
		mm.set_instance_color(i, e["color"])
		mm.set_instance_custom_data(i, e["custom"])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 6.0 if tree_archetype != "memory_tree" else 28.0
	if visibility_range_max > 0.0 and tree_archetype != "memory_tree" and tree_archetype != "hero_title":
		mmi.visibility_range_end = visibility_range_max
		mmi.visibility_range_end_margin = 4.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)
	return mmi


func set_quality(tier: int) -> void:
	var t := clampi(tier, 0, 2)
	var adapt_lvl := PerfManager.adaptive_load_level
	if t == _last_quality and adapt_lvl == _last_adaptive_level:
		return
	_last_quality = t
	_last_adaptive_level = adapt_lvl

	var sec_scale := clampf(PerfManager.get_secondary_effect_scale() + 0.15, 0.50, 1.0)
	var cluster_ratio := (1.0 if t == 2 else (0.72 if t == 1 else 0.45)) * sec_scale
	var hero_ratio := (1.0 if t == 2 else (0.65 if t == 1 else 0.30)) * sec_scale

	if _mm_clusters != null and _mm_clusters.multimesh != null and _cluster_total > 0:
		_mm_clusters.multimesh.visible_instance_count = maxi(1, int(round(float(_cluster_total) * cluster_ratio)))
	if _mm_hero_leaves != null and _mm_hero_leaves.multimesh != null and _hero_leaf_total > 0:
		_mm_hero_leaves.multimesh.visible_instance_count = maxi(1, int(round(float(_hero_leaf_total) * hero_ratio)))

	# 3-Tier Vegetation LOD ranges (LOD0 Hero Leaves -> LOD1 3D Canopy -> LOD2 Distant Impostor Card)
	if visibility_range_max > 0.0 and tree_archetype != "memory_tree" and tree_archetype != "hero_title":
		var lod1_end := (68.0 if t == 2 else (56.0 if t == 1 else 44.0))
		if not is_hero_tree:
			lod1_end *= 0.85
		var lod0_end := (42.0 if t == 2 else (34.0 if t == 1 else 26.0))
		if _branch_mesh_inst != null and is_instance_valid(_branch_mesh_inst):
			_branch_mesh_inst.visibility_range_end = lod1_end + 8.0
			_branch_mesh_inst.visibility_range_end_margin = 4.0
			_branch_mesh_inst.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if _mm_clusters != null and is_instance_valid(_mm_clusters):
			_mm_clusters.visibility_range_end = lod1_end
		if _mm_hero_leaves != null and is_instance_valid(_mm_hero_leaves):
			_mm_hero_leaves.visibility_range_end = lod0_end
		if _impostor_card != null and is_instance_valid(_impostor_card):
			_impostor_card.visibility_range_begin = maxf(lod1_end - 4.0, 22.0)
			_impostor_card.visibility_range_begin_margin = 4.0
			_impostor_card.visibility_range_end = 152.0
			_impostor_card.visibility_range_end_margin = 8.0


func _process(_delta: float) -> void:
	# Update shared ForestWind shader uniforms once per frame across all canopy trees
	var frame := Engine.get_process_frames()
	if frame != _last_wind_frame:
		_last_wind_frame = frame
		_sync_shared_wind_uniforms()

	var eff_q := PerfManager.get_effective_quality_tier()
	if eff_q != _last_quality or PerfManager.adaptive_load_level != _last_adaptive_level:
		set_quality(eff_q)


static func _sync_shared_wind_uniforms() -> void:
	for mat in [_cluster_mat, _single_leaf_mat]:
		if mat == null:
			continue
		mat.set_shader_parameter("sim_time", ForestWind.sim_time)
		mat.set_shader_parameter("wind_dir", ForestWind.wind_direction)
		mat.set_shader_parameter("wind_strength", ForestWind.wind_strength)
		mat.set_shader_parameter("wave_speed", ForestWind.wave_speed)
		mat.set_shader_parameter("spatial_freq", ForestWind.spatial_freq)
