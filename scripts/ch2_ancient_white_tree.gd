class_name Ch2AncientWhiteTree
extends Node3D
## Visual Update 02 — Organic Moonlit Silver-White Ancient Trees for Chapter 02.
## Built on the shared OrganicAncientTreeBuilder so every tree across all 12 regions has:
## - Thick irregular curved silver-white trunks with smooth analytic vertex normals (zero faceting)
## - Asymmetric sweeping overarching boughs with wide smoothly flared branch junctions
## - Gradually tapered living branches & fine curved twigs (zero sharp triangles or cut stubs)
## - Large interconnected muscular buttress roots & velvety moonlit moss foundations
## - Deep subterranean root anchoring preserving Update 01 grounding
## - Recessed organic trunk cavities, luminous glass-cyan shelf fungi & swaying silver silk strands
## - Soft rounded painterly moonlit silver-lavender canopy silhouettes.

const FOLIAGE_SHADER_PATH := "res://assets/shaders/canopy_foliage_sss.gdshader"
const CLUSTER_TEX_PATH := "res://assets/textures/leaf_cluster_sprig.png"

@export var tree_seed: int = 0
@export var tree_height: float = 11.5
@export var trunk_radius: float = 0.85
@export var lean_dir: float = 1.0
@export var is_hero_tree: bool = false
@export var is_root_arch: bool = false
@export var root_embed_depth: float = 16.0

static var _trunk_mat_hero: ShaderMaterial = null
static var _trunk_mat_std: ShaderMaterial = null
static var _branch_mat: ShaderMaterial = null
static var _moss_mound_mat: ShaderMaterial = null
static var _cavity_mat: StandardMaterial3D = null
static var _fungi_mat: StandardMaterial3D = null
static var _silk_mat: Material = null
static var _leaf_mat: ShaderMaterial = null
static var _leaf_cluster_mesh: ArrayMesh = null
static var _shared_cavity_mesh: SphereMesh = null
static var _shared_fungi_mesh: CylinderMesh = null
static var _shared_silk_mesh: CylinderMesh = null
static var _last_wind_frame: int = -1

var _silk_strands: Array[Dictionary] = []


static func _get_shared_cavity_mesh() -> SphereMesh:
	if _shared_cavity_mesh == null:
		_shared_cavity_mesh = SphereMesh.new()
		_shared_cavity_mesh.radius = 1.0
		_shared_cavity_mesh.height = 2.0
		_shared_cavity_mesh.radial_segments = 8
		_shared_cavity_mesh.rings = 5
	return _shared_cavity_mesh


static func _get_shared_fungi_mesh() -> CylinderMesh:
	if _shared_fungi_mesh == null:
		_shared_fungi_mesh = CylinderMesh.new()
		_shared_fungi_mesh.top_radius = 1.0
		_shared_fungi_mesh.bottom_radius = 0.32
		_shared_fungi_mesh.height = 1.0
		_shared_fungi_mesh.radial_segments = 8
	return _shared_fungi_mesh


static func _get_shared_silk_mesh() -> CylinderMesh:
	if _shared_silk_mesh == null:
		_shared_silk_mesh = CylinderMesh.new()
		_shared_silk_mesh.top_radius = 0.012
		_shared_silk_mesh.bottom_radius = 0.007
		_shared_silk_mesh.height = 1.0
		_shared_silk_mesh.radial_segments = 5
	return _shared_silk_mesh


func _ready() -> void:
	_ensure_shared_resources()
	_build_tree()


static func _ensure_shared_resources() -> void:
	var bp: Dictionary = EnvironmentConfig.get_bark_palette(2)
	var fc: Dictionary = EnvironmentConfig.get_foliage_config(2)
	var om: Dictionary = EnvironmentConfig.ORGANIC_MATERIALS
	if _trunk_mat_hero == null:
		_trunk_mat_hero = BarkMaterialHelper.create_bark_material({
			"is_hero_tree": true,
			"silver_bark_mix": 1.0,
			"albedo_tint": bp["albedo_tint"],
			"moss_albedo": bp["moss_albedo"],
			"moss_highlight": bp["moss_highlight"],
			"triplanar_scale": 0.26,
			"detail_scale": 1.22,
			"normal_strength": 0.24,
			"detail_normal_strength": 0.09,
			"displacement_strength": 0.024,
			"ao_strength": 0.66,
			"moss_amount": 0.48,
			"wetness": 0.08,
			"base_roughness": float(om["base_roughness_bark"]),
			"caustic_strength": 0.06,
			"cyan_bounce_strength": 0.12,
			"gold_rim_strength": 0.16,
			"underside_cavity_ao": 0.44,
			"humidity_moss_boost": 0.40,
			"branch_wind_strength": 0.0,
			"dapple_shadow_strength": 0.20,
		})
	if _trunk_mat_std == null:
		_trunk_mat_std = BarkMaterialHelper.create_bark_material({
			"is_hero_tree": false,
			"silver_bark_mix": 1.0,
			"albedo_tint": bp["albedo_tint_std"],
			"moss_albedo": bp["moss_albedo"],
			"moss_highlight": bp["moss_highlight"],
			"triplanar_scale": 0.25,
			"detail_scale": 1.18,
			"normal_strength": 0.22,
			"detail_normal_strength": 0.08,
			"displacement_strength": 0.0,
			"ao_strength": 0.64,
			"moss_amount": 0.46,
			"wetness": 0.08,
			"base_roughness": float(om["base_roughness_bark"]),
			"caustic_strength": 0.05,
			"cyan_bounce_strength": 0.10,
			"gold_rim_strength": 0.14,
			"underside_cavity_ao": 0.42,
			"humidity_moss_boost": 0.34,
			"branch_wind_strength": 0.0,
			"dapple_shadow_strength": 0.16,
		})
	if _branch_mat == null:
		_branch_mat = BarkMaterialHelper.create_bark_material({
			"is_hero_tree": false,
			"silver_bark_mix": 1.0,
			"albedo_tint": bp["albedo_tint"],
			"moss_albedo": bp["moss_albedo"],
			"moss_highlight": bp["moss_highlight"],
			"triplanar_scale": 0.34,
			"normal_strength": 0.22,
			"detail_normal_strength": 0.08,
			"displacement_strength": 0.0,
			"ao_strength": 0.62,
			"moss_amount": 0.40,
			"wetness": 0.08,
			"base_roughness": float(om["base_roughness_bark"]),
			"cyan_bounce_strength": 0.10,
			"gold_rim_strength": 0.14,
			"branch_wind_strength": 0.95,
			"dapple_shadow_strength": 0.16,
		})
	if _moss_mound_mat == null:
		_moss_mound_mat = BarkMaterialHelper.create_root_material({
			"is_hero_tree": false,
			"silver_bark_mix": 1.0,
			"albedo_tint": bp["albedo_tint_std"],
			"moss_albedo": bp["moss_albedo"],
			"moss_highlight": bp["moss_highlight"],
			"triplanar_scale": 0.36,
			"normal_strength": 0.15,
			"moss_amount": 0.92,
			"humidity_moss_boost": 0.85,
			"wetness": 0.06,
			"base_roughness": float(om["base_roughness_moss"]),
			"ao_strength": 0.62,
			"gold_rim_strength": 0.12,
			"cyan_bounce_strength": 0.10,
		})
	if _cavity_mat == null:
		_cavity_mat = StandardMaterial3D.new()
		_cavity_mat.albedo_color = bp["cavity_albedo"]
		_cavity_mat.metallic = 0.0
		_cavity_mat.roughness = 0.96
		_cavity_mat.metallic_specular = 0.04
	if _fungi_mat == null:
		_fungi_mat = StandardMaterial3D.new()
		_fungi_mat.albedo_color = EnvironmentConfig.CH2_DESATURATED_SILVER
		_fungi_mat.emission_enabled = true
		_fungi_mat.emission = bp["fungi_emission"]
		_fungi_mat.emission_energy_multiplier = 1.55
		_fungi_mat.roughness = 0.34
	if _silk_mat == null:
		_silk_mat = Ch2EnvironmentProps.get_silk_strand_material()
	if _leaf_mat == null and ResourceLoader.exists(FOLIAGE_SHADER_PATH):
		var sh: Shader = load(FOLIAGE_SHADER_PATH)
		if sh != null:
			_leaf_mat = ShaderMaterial.new()
			_leaf_mat.shader = sh
			if ResourceLoader.exists(CLUSTER_TEX_PATH):
				_leaf_mat.set_shader_parameter("albedo_texture", load(CLUSTER_TEX_PATH))
			_leaf_mat.set_shader_parameter("sun_to_light_dir", fc["sun_to_light_dir"])
			_leaf_mat.set_shader_parameter("sun_sss_color", fc["sun_sss_color"])
			_leaf_mat.set_shader_parameter("edge_glow_color", fc["edge_glow_color"])
			_leaf_mat.set_shader_parameter("deep_shadow_tint", fc["deep_shadow_tint"])
			_leaf_mat.set_shader_parameter("sss_intensity", float(fc["sss_intensity"]))
			_leaf_mat.set_shader_parameter("edge_sss_boost", float(fc["edge_sss_boost"]))
			_leaf_mat.set_shader_parameter("alpha_scissor", float(fc["alpha_scissor"]))
			_leaf_mat.set_shader_parameter("base_roughness", float(fc["base_roughness"]))
			_leaf_mat.set_shader_parameter("wind_sway_scale", float(fc["wind_sway_scale"]))
	if _leaf_cluster_mesh == null:
		_leaf_cluster_mesh = _make_leaf_cluster_mesh()


static func _make_leaf_cluster_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var specs := [
		{"yaw": 0.0, "pitch": 0.16, "roll": 0.06, "sc": Vector2(1.22, 1.28), "off": Vector3(0.0, 0.06, 0.20)},
		{"yaw": 0.80, "pitch": 0.26, "roll": -0.20, "sc": Vector2(1.12, 1.18), "off": Vector3(0.26, -0.02, -0.10)},
		{"yaw": -0.78, "pitch": 0.24, "roll": 0.22, "sc": Vector2(1.14, 1.16), "off": Vector3(-0.26, -0.04, -0.12)},
	]
	for sp in specs:
		var basis := Basis.from_euler(Vector3(float(sp["pitch"]), float(sp["yaw"]), float(sp["roll"])))
		var sc: Vector2 = sp["sc"]
		var off: Vector3 = sp["off"]
		var hw := 0.58 * sc.x
		var h := 1.24 * sc.y
		for r in range(2):
			var v0 := float(r) * 0.5
			var v1 := float(r + 1) * 0.5
			var p00 := basis * Vector3(-hw, v0 * h, sin(v0 * PI) * 0.20) + off
			var p10 := basis * Vector3(hw, v0 * h, sin(v0 * PI) * 0.20) + off
			var p01 := basis * Vector3(-hw, v1 * h, sin(v1 * PI) * 0.20) + off
			var p11 := basis * Vector3(hw, v1 * h, sin(v1 * PI) * 0.20) + off
			var nrm := (basis * Vector3(0.0, 0.35, 1.0)).normalized()
			st.set_normal(nrm)
			st.set_uv(Vector2(0.0, 1.0 - v0))
			st.add_vertex(p00)
			st.set_normal(nrm)
			st.set_uv(Vector2(1.0, 1.0 - v0))
			st.add_vertex(p10)
			st.set_normal(nrm)
			st.set_uv(Vector2(1.0, 1.0 - v1))
			st.add_vertex(p11)
			st.set_normal(nrm)
			st.set_uv(Vector2(0.0, 1.0 - v0))
			st.add_vertex(p00)
			st.set_normal(nrm)
			st.set_uv(Vector2(1.0, 1.0 - v1))
			st.add_vertex(p11)
			st.set_normal(nrm)
			st.set_uv(Vector2(0.0, 1.0 - v1))
			st.add_vertex(p01)
	var m := st.commit()
	if _leaf_mat != null:
		m.surface_set_material(0, _leaf_mat)
	return m


func _build_tree() -> void:
	var rng := RandomNumberGenerator.new()
	var s := tree_seed if tree_seed != 0 else int(absf(position.x * 53.0 + position.y * 19.0 + position.z * 71.0)) + 131
	rng.seed = s

	var data: Dictionary = OrganicAncientTreeBuilder.build_tree({
		"seed": s,
		"height": tree_height,
		"trunk_radius": trunk_radius * 1.12,
		"lean_dir": lean_dir,
		"embed_depth": maxf(root_embed_depth, 14.0),
		"is_hero": is_hero_tree,
		"is_root_arch": is_root_arch,
		"is_hollow": false,
		"crown_spread": 1.24 if not is_root_arch else 1.38,
	})

	var trunk_mesh: ArrayMesh = data["trunk_mesh"]
	var branch_mesh: ArrayMesh = data["branch_mesh"]
	var moss_mesh: ArrayMesh = data["moss_mound_mesh"]
	var trunk_pts: Array = data["trunk_pts"]
	var trunk_rads: Array = data["trunk_rads"]
	var leaf_anchors: Array = data["leaf_anchors"]
	var silk_anchors: Array = data["silk_anchors"]

	# 1. Thick irregular curved silver-white trunk & interconnected roots (stable, zero wind)
	if trunk_mesh != null and trunk_mesh.get_surface_count() > 0:
		var trunk_mi := MeshInstance3D.new()
		trunk_mi.name = "SilverWhiteTrunk"
		trunk_mi.mesh = trunk_mesh
		trunk_mi.material_override = _trunk_mat_hero if is_hero_tree else _trunk_mat_std
		trunk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_hero_tree else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trunk_mi.visibility_range_end = 96.0
		trunk_mi.visibility_range_end_margin = 8.0
		add_child(trunk_mi)

	# 2. Velvety moonlit moss-covered foundation mound around the root flare
	if moss_mesh != null and moss_mesh.get_surface_count() > 0:
		var moss_mi := MeshInstance3D.new()
		moss_mi.name = "MossyRootFoundation"
		moss_mi.mesh = moss_mesh
		moss_mi.material_override = _moss_mound_mat
		moss_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moss_mi.visibility_range_end = 88.0
		moss_mi.visibility_range_end_margin = 8.0
		add_child(moss_mi)

	# 3. Asymmetric sweeping branches with smooth junctions & hierarchical wind sway
	if branch_mesh != null and branch_mesh.get_surface_count() > 0:
		var branch_mi := MeshInstance3D.new()
		branch_mi.name = "SilverWhiteBranches"
		branch_mi.mesh = branch_mesh
		branch_mi.material_override = _branch_mat
		branch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		branch_mi.visibility_range_end = 94.0
		branch_mi.visibility_range_end_margin = 8.0
		add_child(branch_mi)

	# 4. Organic dark trunk cavity (recessed knot hollow flush against curved bark — shared mesh)
	if trunk_pts.size() >= 6:
		var cav_idx := rng.randi_range(2, mini(5, trunk_pts.size() - 2))
		var cav_pt: Vector3 = trunk_pts[cav_idx]
		var cav_r: float = float(trunk_rads[cav_idx])
		var cav_mi := MeshInstance3D.new()
		cav_mi.name = "OrganicCavity"
		cav_mi.mesh = _get_shared_cavity_mesh()
		cav_mi.scale = Vector3(cav_r * 0.40 * 0.68, cav_r * 0.56, cav_r * 0.40 * 0.34)
		cav_mi.position = cav_pt + Vector3(0.0, 0.0, cav_r * 0.66)
		cav_mi.material_override = _cavity_mat
		cav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cav_mi.visibility_range_end = 78.0
		add_child(cav_mi)

	# 5. Batched luminous blue/glass-cyan fungal shelf growths along damp bark seams (1 draw call)
	if trunk_pts.size() >= 6:
		var fungi_count := rng.randi_range(2, 3)
		var f_st := SurfaceTool.new()
		f_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var base_fungi := _get_shared_fungi_mesh()
		for fi in range(fungi_count):
			var f_idx := rng.randi_range(1, mini(6, trunk_pts.size() - 2))
			var f_ang := rng.randf_range(-1.1, 1.1)
			var r_at: float = float(trunk_rads[f_idx])
			var t_pt: Vector3 = trunk_pts[f_idx]
			var f_pos := t_pt + Vector3(sin(f_ang) * r_at * 0.88, rng.randf_range(-0.32, 0.32), cos(f_ang) * r_at * 0.82)
			var fr := rng.randf_range(0.14, 0.28)
			var fh := rng.randf_range(0.05, 0.10)
			var f_basis := Basis.from_euler(Vector3(rng.randf_range(-0.18, 0.18), f_ang, rng.randf_range(-0.22, 0.22))).scaled(Vector3(fr * 1.1, fh, fr * 0.72))
			f_st.append_from(base_fungi, 0, Transform3D(f_basis, f_pos))
		var fungi_mi := MeshInstance3D.new()
		fungi_mi.name = "BatchedFungalShelves"
		fungi_mi.mesh = f_st.commit()
		fungi_mi.material_override = _fungi_mat
		fungi_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fungi_mi.visibility_range_end = 74.0
		add_child(fungi_mi)

	# 6. Sparse delicate hanging silver silk strands draping from outer boughs (shared unit mesh)
	_silk_strands.clear()
	var shared_silk := _get_shared_silk_mesh()
	for sp_idx in range(mini(silk_anchors.size(), 2)):
		var anchor_p: Vector3 = silk_anchors[sp_idx]
		var s_len := rng.randf_range(2.4, 4.6)
		var pivot := Node3D.new()
		pivot.position = anchor_p
		add_child(pivot)
		var strand := MeshInstance3D.new()
		strand.mesh = shared_silk
		strand.scale = Vector3(1.0, s_len, 1.0)
		strand.position = Vector3(0.0, -s_len * 0.5, 0.0)
		strand.material_override = _silk_mat
		strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strand.visibility_range_end = 74.0
		pivot.add_child(strand)
		_silk_strands.append({
			"node": pivot,
			"phase": rng.randf_range(0.0, TAU),
			"stiffness": rng.randf_range(0.55, 0.95),
			"length_factor": clampf(s_len / 3.2, 0.65, 1.65),
			"bend": rng.randf_range(0.10, 0.18),
			"angle": 0.0,
			"vel": 0.0,
		})

	# 7. Soft rounded billowy moonlit silver-lavender canopy leaves (~40% fewer overlapping clusters)
	if _leaf_cluster_mesh != null and leaf_anchors.size() > 0:
		var per_anchor := 2 if is_hero_tree else 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _leaf_cluster_mesh
		mm.instance_count = leaf_anchors.size() * per_anchor

		var idx_inst := 0
		for a_raw in leaf_anchors:
			var a: Dictionary = a_raw
			var base_p: Vector3 = a["pos"]
			var sc_base: float = float(a.get("scale", 1.55)) * 1.12
			for k in range(per_anchor):
				var shell := float(k) / float(maxi(per_anchor - 1, 1))
				var off := Vector3(
					rng.randf_range(-0.85, 0.85),
					rng.randf_range(-0.42, 0.65),
					rng.randf_range(-0.62, 0.62)
				) * lerpf(0.55, 1.15, shell)
				var rot := Basis.from_euler(Vector3(rng.randf_range(-0.42, 0.42), rng.randf_range(0.0, TAU), rng.randf_range(-0.42, 0.42)))
				var sc := sc_base * rng.randf_range(0.84, 1.24) * lerpf(1.08, 0.86, shell)
				mm.set_instance_transform(idx_inst, Transform3D(rot.scaled(Vector3.ONE * sc), base_p + off))
				var tint_r := rng.randf()
				var lcol: Color
				if tint_r < 0.46:
					lcol = Color(0.76, 0.68, 1.0, rng.randf_range(0.55, 1.0))  # Dreamlike lavender #BCA6EF
				elif tint_r < 0.82:
					lcol = Color(0.66, 0.74, 1.0, rng.randf_range(0.50, 0.95)) # Moonlit silver-blue
				else:
					lcol = Color(0.46, 0.76, 1.0, rng.randf_range(0.55, 0.95)) # Glass cyan #83DCEB
				mm.set_instance_color(idx_inst, lcol)
				mm.set_instance_custom_data(idx_inst, Color(
					rng.randf_range(0.0, TAU),      # phase_delay
					rng.randf_range(0.65, 1.0),     # translucency
					rng.randf_range(0.45, 0.90),    # moisture
					rng.randf_range(0.55, 1.0)      # flutter_amp
				))
				idx_inst += 1

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "MoonlitCanopyLeaves"
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 96.0
		mmi.visibility_range_end_margin = 8.0
		mmi.extra_cull_margin = 5.0
		add_child(mmi)


func _process(delta: float) -> void:
	# Update shared canopy leaf wind uniforms once per frame
	var frame := Engine.get_process_frames()
	if frame != _last_wind_frame and _leaf_mat != null:
		_last_wind_frame = frame
		_leaf_mat.set_shader_parameter("sim_time", ForestWind.sim_time)
		_leaf_mat.set_shader_parameter("wind_dir", ForestWind.wind_direction)
		_leaf_mat.set_shader_parameter("wind_strength", ForestWind.wind_strength)

	if _silk_strands.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - global_position.x) > 42.0:
		return
	for s in _silk_strands:
		var sn: Node3D = s["node"]
		if is_instance_valid(sn):
			var res := ForestWind.step_pendulum_sway(
				float(s["angle"]),
				float(s["vel"]),
				sn.global_position,
				delta,
				float(s["phase"]),
				float(s["stiffness"]),
				float(s["length_factor"]),
				float(s["bend"])
			)
			s["angle"] = res.x
			s["vel"] = res.y
			sn.rotation.z = res.x
