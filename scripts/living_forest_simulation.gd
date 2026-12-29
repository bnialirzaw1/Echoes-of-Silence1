extends Node3D
## Living Forest Simulation (Section 12).
## Keeps the entire forest continuously alive even when Lumi is stationary, and
## drives dynamic reactions to her presence, spiritual light, and heavy landings:
## - GPU-instanced wind-reactive & Lumi-bending grass blades across all platforms
## - GPU-instanced individual fern leaves with distinct phase delays & flexibility
## - GPU-instanced swaying hanging root tendrils under suspended ledges
## - Interactive bioluminescent firefly swarm that gently moves away from Lumi's body
## - Suspended platform falling moss particles detaching from underside ledges
## - Thousands of optimized GPU particles: pollen, dust motes, distant fireflies,
##   water droplets, falling leaves, flower petals, and rising magical energy
## - Heavy landing canopy leaf burst triggered when Lumi lands hard
## - Full scaling across Cinematic (2), High (1), and Balanced (0) quality presets.

const FOLIAGE_SHADER_PATH := "res://assets/shaders/living_foliage.gdshader"
const HERO_LEAF_TEX_PATH := "res://assets/textures/leaf_single_hero.png"
const FERN_TEX_PATH := "res://assets/textures/fern_frond_painterly.png"
const SOFT_MOTE_TEX_PATH := "res://assets/textures/vfx/soft_mote_radial.png"
const PETAL_TEX_PATH := "res://assets/textures/vfx/light_petal_particle.png"

var _lumi: Node3D
var _camera: Camera3D
var _quality_tier: int = 2
var _is_title_mode: bool = false
var _rng := RandomNumberGenerator.new()

# Shared living foliage shader & MultiMeshes
var _foliage_mat_grass: ShaderMaterial
var _foliage_mat_fern: ShaderMaterial
var _foliage_mat_moss_strand: ShaderMaterial
var _foliage_mat_root: ShaderMaterial
var _mesh_grass_shared: ArrayMesh
var _mesh_fern_shared: ArrayMesh
var _mesh_moss_strand_shared: ArrayMesh
var _mesh_root_shared: ArrayMesh
var _mm_grass: MultiMeshInstance3D
var _mm_ferns: MultiMeshInstance3D
var _mm_moss_strands: MultiMeshInstance3D
var _mm_roots: MultiMeshInstance3D
var _region_foliage_nodes: Dictionary = {}
var _grass_total: int = 0
var _fern_total: int = 0
var _moss_strand_total: int = 0
var _root_total: int = 0

# Interactive fireflies (repelled gently by Lumi's body) + Section 06 multilayered golden halos
var _mm_fireflies: MultiMeshInstance3D
var _mm_firefly_halos: MultiMeshInstance3D
var _firefly_cluster_light: OmniLight3D
var _fireflies: Array[Dictionary] = []
const FIREFLY_MAX := 24

# Small sunlit forest insects (subtle soft radial motes, never rectangular)
var _mm_insects: MultiMeshInstance3D
var _insects: Array[Dictionary] = []
const INSECT_MAX := 8

# Suspended platform falling moss flecks (soft organic textured flecks, never bright rectangles)
var _mm_moss: MultiMeshInstance3D
var _moss_particles: Array[Dictionary] = []
var _suspended_sources: Array[Dictionary] = []
const MOSS_MAX := 24

# GPU ambient particle emitters
var _gpu_pollen: GPUParticles3D
var _gpu_dust: GPUParticles3D
var _gpu_bg_fireflies: GPUParticles3D
var _gpu_droplets: GPUParticles3D
var _gpu_leaves: GPUParticles3D
var _gpu_golden_leaves: GPUParticles3D
var _gpu_petals: GPUParticles3D
var _gpu_magic: GPUParticles3D
var _gpu_heavy_leaves: GPUParticles3D

var _pm_pollen: ParticleProcessMaterial
var _pm_dust: ParticleProcessMaterial
var _pm_droplets: ParticleProcessMaterial
var _pm_leaves: ParticleProcessMaterial
var _pm_golden_leaves: ParticleProcessMaterial
var _pm_petals: ParticleProcessMaterial
var _pm_heavy_leaves: ParticleProcessMaterial

var _wind_update_accum: float = 0.0


func _ready() -> void:
	_rng.seed = 20261227


func setup(lumi: Node3D, cam: Camera3D, scene_root: Node) -> void:
	_is_title_mode = false
	_lumi = lumi
	_camera = cam
	if _lumi != null and _lumi.has_signal("landed") and not _lumi.is_connected("landed", _on_lumi_landed):
		_lumi.connect("landed", _on_lumi_landed)

	_build_foliage_materials()
	_populate_world_foliage(scene_root)
	_build_interactive_fireflies()
	_build_small_insects(Vector3(4.0, 2.0, 0.0))
	_build_suspended_moss()
	_build_gpu_particle_systems()
	set_quality(GameState.quality_level)


func setup_title_screen(cam: Camera3D, scene_root: Node) -> void:
	_is_title_mode = true
	_lumi = scene_root.get_node_or_null("LumiPreview") if scene_root != null else null
	_camera = cam
	_rng.seed = 20260404
	_build_foliage_materials()
	_populate_title_foliage()
	_build_small_insects(Vector3(-2.6, 0.8, 0.4))
	_build_gpu_particle_systems()
	set_quality(GameState.quality_level)


func _build_foliage_materials() -> void:
	var sh: Shader = load(FOLIAGE_SHADER_PATH)
	if sh == null:
		return
	var fern_tex: Texture2D = load(FERN_TEX_PATH) if ResourceLoader.exists(FERN_TEX_PATH) else null
	var ch := 2 if ((not _is_title_mode) and GameState.active_chapter == 2) else 1
	var fc: Dictionary = EnvironmentConfig.get_foliage_config(ch)

	_foliage_mat_grass = ShaderMaterial.new()
	_foliage_mat_grass.shader = sh
	_foliage_mat_grass.set_shader_parameter("use_texture", 0.0)
	_foliage_mat_grass.set_shader_parameter("root_tint", fc["grass_root_tint"])
	_foliage_mat_grass.set_shader_parameter("tip_tint", fc["grass_tip_tint"])
	_foliage_mat_grass.set_shader_parameter("subsurface_glow", float(fc["grass_subsurface"]))
	_foliage_mat_grass.set_shader_parameter("lumi_interact_radius", 2.35)

	_foliage_mat_fern = ShaderMaterial.new()
	_foliage_mat_fern.shader = sh
	if fern_tex != null:
		_foliage_mat_fern.set_shader_parameter("foliage_texture", fern_tex)
		_foliage_mat_fern.set_shader_parameter("use_texture", 1.0)
		_foliage_mat_fern.set_shader_parameter("alpha_scissor", 0.34)
	else:
		_foliage_mat_fern.set_shader_parameter("use_texture", 0.0)
	_foliage_mat_fern.set_shader_parameter("root_tint", fc["fern_root_tint"])
	_foliage_mat_fern.set_shader_parameter("tip_tint", fc["fern_tip_tint"])
	_foliage_mat_fern.set_shader_parameter("subsurface_glow", float(fc["fern_subsurface"]))
	_foliage_mat_fern.set_shader_parameter("lumi_interact_radius", 2.65)

	_foliage_mat_moss_strand = ShaderMaterial.new()
	_foliage_mat_moss_strand.shader = sh
	_foliage_mat_moss_strand.set_shader_parameter("use_texture", 0.0)
	_foliage_mat_moss_strand.set_shader_parameter("root_tint", fc["moss_root_tint"])
	_foliage_mat_moss_strand.set_shader_parameter("tip_tint", fc["moss_tip_tint"])
	_foliage_mat_moss_strand.set_shader_parameter("subsurface_glow", float(fc["moss_subsurface"]))
	_foliage_mat_moss_strand.set_shader_parameter("lumi_interact_radius", 2.10)

	_foliage_mat_root = ShaderMaterial.new()
	_foliage_mat_root.shader = sh
	_foliage_mat_root.set_shader_parameter("use_texture", 0.0)
	_foliage_mat_root.set_shader_parameter("root_tint", fc["root_strand_root_tint"])
	_foliage_mat_root.set_shader_parameter("tip_tint", fc["root_strand_tip_tint"])
	_foliage_mat_root.set_shader_parameter("subsurface_glow", float(fc["root_strand_subsurface"]))
	_foliage_mat_root.set_shader_parameter("lumi_interact_radius", 1.8)

	_mesh_grass_shared = _make_grass_blade_mesh()
	_mesh_fern_shared = _make_fern_frond_mesh()
	_mesh_moss_strand_shared = _make_moss_strand_mesh()
	_mesh_root_shared = _make_hanging_root_mesh()


func _make_grass_blade_mesh() -> ArrayMesh:
	# Delicate natural 3-blade grass tuft fanning softly from a shared root (UV.y: 0 root -> 1 tip)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := [0.0, 0.16, 0.34, 0.52]
	var widths := [0.032, 0.025, 0.015, 0.002]
	var uvs := [0.0, 0.32, 0.68, 1.0]
	var blades := [
		{"ox": 0.0, "oz": 0.0, "yaw": 0.0, "h_mul": 1.0, "lean_x": 0.04, "lean_z": 0.09},
		{"ox": -0.055, "oz": 0.025, "yaw": 0.42, "h_mul": 0.80, "lean_x": -0.11, "lean_z": 0.06},
		{"ox": 0.055, "oz": -0.022, "yaw": -0.48, "h_mul": 0.72, "lean_x": 0.10, "lean_z": -0.05},
	]

	for b in blades:
		var ox: float = float(b["ox"])
		var oz: float = float(b["oz"])
		var yaw: float = float(b["yaw"])
		var hm: float = float(b["h_mul"])
		var lx: float = float(b["lean_x"])
		var lz: float = float(b["lean_z"])
		var cy := cos(yaw)
		var sy := sin(yaw)

		for seg in range(3):
			var t0: float = float(uvs[seg])
			var t1: float = float(uvs[seg + 1])
			var y0: float = float(heights[seg]) * hm
			var y1: float = float(heights[seg + 1]) * hm
			var w0: float = float(widths[seg])
			var w1: float = float(widths[seg + 1])
			var c0 := t0 * t0
			var c1 := t1 * t1

			var cx0 := ox + lx * c0
			var cz0 := oz + lz * c0
			var cx1 := ox + lx * c1
			var cz1 := oz + lz * c1

			var p00 := Vector3(cx0 - w0 * cy, y0, cz0 - w0 * sy)
			var p10 := Vector3(cx0 + w0 * cy, y0, cz0 + w0 * sy)
			var p01 := Vector3(cx1 - w1 * cy, y1, cz1 - w1 * sy)
			var p11 := Vector3(cx1 + w1 * cy, y1, cz1 + w1 * sy)

			st.set_uv(Vector2(0.0, t0))
			st.add_vertex(p00)
			st.set_uv(Vector2(1.0, t0))
			st.add_vertex(p10)
			st.set_uv(Vector2(1.0, t1))
			st.add_vertex(p11)

			st.set_uv(Vector2(0.0, t0))
			st.add_vertex(p00)
			st.set_uv(Vector2(1.0, t1))
			st.add_vertex(p11)
			st.set_uv(Vector2(0.0, t1))
			st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()
	if _foliage_mat_grass != null:
		mesh.surface_set_material(0, _foliage_mat_grass)
	return mesh


func _make_fern_frond_mesh() -> ArrayMesh:
	# Gracefully arched, gently cupped botanical fern frond displaying our alpha-padded
	# painterly fern texture (UV.y: 0 at stem base -> 1 at frond tip).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 4
	var cols := 2
	var hw := 0.44
	var h := 0.92

	for r in range(rows):
		var v0 := float(r) / float(rows)
		var v1 := float(r + 1) / float(rows)
		for c in range(cols):
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)

			var p00 := _eval_fern_pt(u0, v0, hw, h)
			var p10 := _eval_fern_pt(u1, v0, hw, h)
			var p01 := _eval_fern_pt(u0, v1, hw, h)
			var p11 := _eval_fern_pt(u1, v1, hw, h)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()
	if _foliage_mat_fern != null:
		mesh.surface_set_material(0, _foliage_mat_fern)
	return mesh


func _eval_fern_pt(u: float, v: float, hw: float, h: float) -> Vector3:
	var x := (u - 0.5) * 2.0 * hw
	# Graceful outward arch: rises smoothly then nods gently toward the tip
	var y := sin(v * PI * 0.62) * h * 0.78 + v * h * 0.12
	var arch_z := v * v * 0.48
	var cup_y := -absf(u - 0.5) * 0.08 * sin(v * PI)
	return Vector3(x, y + cup_y, arch_z)


func _make_hanging_root_mesh() -> ArrayMesh:
	# Slender drooping hanging root tendril (UV.y: 0 at top anchor -> 1 at hanging tip)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts_y := [0.0, -0.45, -0.95, -1.55]
	var pts_x := [0.0, 0.04, -0.05, 0.02]
	var widths := [0.048, 0.036, 0.022, 0.008]
	var uvs := [0.0, 0.33, 0.68, 1.0]

	for seg in range(3):
		var y0: float = float(pts_y[seg])
		var y1: float = float(pts_y[seg + 1])
		var x0: float = float(pts_x[seg])
		var x1: float = float(pts_x[seg + 1])
		var w0: float = float(widths[seg])
		var w1: float = float(widths[seg + 1])
		var v0: float = float(uvs[seg])
		var v1: float = float(uvs[seg + 1])

		var p00 := Vector3(x0 - w0, y0, 0.0)
		var p10 := Vector3(x0 + w0, y0, 0.0)
		var p01 := Vector3(x1 - w1, y1, 0.0)
		var p11 := Vector3(x1 + w1, y1, 0.0)

		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(p10)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)

		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()
	if _foliage_mat_root != null:
		mesh.surface_set_material(0, _foliage_mat_root)
	return mesh


var _ch1_foliage_chunks: Dictionary = {} # chunk_idx -> Node3D
var _last_foliage_chunk_cam_x: float = -1e9
const CH1_FOLIAGE_CHUNK_W: float = 96.0


func _populate_world_foliage(scene_root: Node) -> void:
	if scene_root == null:
		return
	var world_geo := scene_root.get_node_or_null("WorldGeometry")
	if world_geo == null:
		# Chapter 02 uses streamed regions under Chapter02World
		var ch2_world := scene_root.get_node_or_null("Chapter02World")
		if ch2_world != null and ch2_world.get("region_roots") is Array:
			var roots: Array = ch2_world.get("region_roots")
			for i in range(roots.size()):
				var rr: Variant = roots[i]
				if rr is Node3D and is_instance_valid(rr):
					populate_region_foliage(i, rr as Node3D)
		return

	_suspended_sources.clear()
	_ch1_foliage_chunks.clear()
	var data := _collect_foliage_entries_for_container(world_geo, true)
	var grass_entries: Array[Dictionary] = data["grass"]
	var fern_entries: Array[Dictionary] = data["ferns"]
	var moss_strand_entries: Array[Dictionary] = data["moss"]
	var root_entries: Array[Dictionary] = data["roots"]

	_grass_total = grass_entries.size()
	_fern_total = fern_entries.size()
	_moss_strand_total = moss_strand_entries.size()
	_root_total = root_entries.size()

	# Partition Chapter 01 foliage into spatial X-chunks so frustum & visibility culling skips ~85% of offscreen foliage!
	var chunk_buckets: Dictionary = {}
	for kind_pair in [
		["grass", grass_entries],
		["ferns", fern_entries],
		["moss", moss_strand_entries],
		["roots", root_entries],
	]:
		var kname: String = str(kind_pair[0])
		var arr: Array = kind_pair[1]
		for e_raw in arr:
			var e: Dictionary = e_raw
			var xf: Transform3D = e["xform"]
			var cidx := int(floor(xf.origin.x / CH1_FOLIAGE_CHUNK_W))
			if not chunk_buckets.has(cidx):
				chunk_buckets[cidx] = {"grass": [], "ferns": [], "moss": [], "roots": []}
			(chunk_buckets[cidx][kname] as Array).append(e)

	for cidx_raw in chunk_buckets.keys():
		var cidx: int = int(cidx_raw)
		var b: Dictionary = chunk_buckets[cidx]
		var holder := Node3D.new()
		holder.name = "Ch1FoliageChunk_%d" % cidx
		add_child(holder)
		var g_list: Array[Dictionary] = []
		g_list.assign(b["grass"])
		var f_list: Array[Dictionary] = []
		f_list.assign(b["ferns"])
		var m_list: Array[Dictionary] = []
		m_list.assign(b["moss"])
		var r_list: Array[Dictionary] = []
		r_list.assign(b["roots"])
		if not g_list.is_empty():
			_create_foliage_multimesh("ChunkGrass", _mesh_grass_shared, g_list, holder)
		if not f_list.is_empty():
			_create_foliage_multimesh("ChunkFerns", _mesh_fern_shared, f_list, holder)
		if not m_list.is_empty():
			_create_foliage_multimesh("ChunkMoss", _mesh_moss_strand_shared, m_list, holder)
		if not r_list.is_empty():
			_create_foliage_multimesh("ChunkRoots", _mesh_root_shared, r_list, holder)
		_ch1_foliage_chunks[cidx] = holder

	_last_foliage_chunk_cam_x = -1e9


func _update_ch1_foliage_chunks(cam_x: float) -> void:
	if _ch1_foliage_chunks.is_empty():
		return
	if absf(cam_x - _last_foliage_chunk_cam_x) < 12.0:
		return
	_last_foliage_chunk_cam_x = cam_x
	var active_cidx := int(floor(cam_x / CH1_FOLIAGE_CHUNK_W))
	for cidx_raw in _ch1_foliage_chunks.keys():
		var cidx: int = int(cidx_raw)
		var holder: Node3D = _ch1_foliage_chunks[cidx]
		if is_instance_valid(holder):
			holder.visible = absi(cidx - active_cidx) <= 1


func populate_region_foliage(region_idx: int, region_root: Node3D) -> void:
	if region_root == null or not is_instance_valid(region_root):
		return
	clear_region_foliage(region_idx)
	if _mesh_grass_shared == null:
		_build_foliage_materials()
	var data := _collect_foliage_entries_for_container(region_root, false)
	var grass_entries: Array[Dictionary] = data["grass"]
	var fern_entries: Array[Dictionary] = data["ferns"]
	var moss_strand_entries: Array[Dictionary] = data["moss"]
	var root_entries: Array[Dictionary] = data["roots"]
	if grass_entries.is_empty() and fern_entries.is_empty() and moss_strand_entries.is_empty() and root_entries.is_empty():
		return

	var holder := Node3D.new()
	holder.name = "RegionFoliage_%02d" % region_idx
	add_child(holder)
	_create_foliage_multimesh("RegionGrass", _mesh_grass_shared, grass_entries, holder)
	_create_foliage_multimesh("RegionFerns", _mesh_fern_shared, fern_entries, holder)
	_create_foliage_multimesh("RegionMossStrands", _mesh_moss_strand_shared, moss_strand_entries, holder)
	_create_foliage_multimesh("RegionHangingRoots", _mesh_root_shared, root_entries, holder)
	_region_foliage_nodes[region_idx] = holder


func clear_region_foliage(region_idx: int) -> void:
	if _region_foliage_nodes.has(region_idx):
		var old_holder: Variant = _region_foliage_nodes[region_idx]
		_region_foliage_nodes.erase(region_idx)
		if old_holder is Node and is_instance_valid(old_holder):
			var hn := old_holder as Node
			for child in hn.get_children():
				if child is MultiMeshInstance3D:
					(child as MultiMeshInstance3D).multimesh = null
			if hn.get_parent() == self:
				remove_child(hn)
			hn.queue_free()


func _collect_foliage_entries_for_container(container: Node, register_suspended: bool) -> Dictionary:
	var grass_entries: Array[Dictionary] = []
	var fern_entries: Array[Dictionary] = []
	var moss_strand_entries: Array[Dictionary] = []
	var root_entries: Array[Dictionary] = []

	for child in container.get_children():
		if not (child is Node3D):
			continue
		var n3 := child as Node3D
		var is_moss := n3.name.begins_with("MossPlat")
		var is_isl := n3.name.begins_with("HangingIsl")
		if not is_moss and not is_isl:
			continue

		var half_w := (1.22 if is_isl else 1.88) * absf(n3.scale.x)
		var half_d := (0.92 if is_isl else 0.98) * absf(n3.scale.z)
		var wp := n3.global_position if n3.is_inside_tree() else n3.position

		if register_suspended and (is_isl or wp.y >= 0.4):
			_suspended_sources.append({
				"pos": wp,
				"half_w": half_w * 0.90,
				"half_d": half_d * 0.72,
				"bottom_y": wp.y - (1.05 if is_isl else 0.65),
				"weight": 1.6 if is_isl else 1.0,
			})

		if is_isl:
			continue

		# 1. Delicate small grass tufts grouped naturally along platform tops & rounded edges
		var blade_count := clampi(int(round(half_w * 4.8)), 8, 16)
		for i in range(blade_count):
			var edge_side := -1.0 if (i % 2 == 0) else 1.0
			var gx := wp.x + (edge_side * _rng.randf_range(half_w * 0.34, half_w * 0.94) if (i % 3 != 0) else _rng.randf_range(-half_w * 0.86, half_w * 0.86))
			var gz := wp.z + _rng.randf_range(-half_d * 0.74, half_d * 0.74)
			var gy := wp.y + _rng.randf_range(0.01, 0.06)
			var h_scale := _rng.randf_range(0.68, 1.28)
			var w_scale := _rng.randf_range(0.85, 1.22)
			var yaw := _rng.randf_range(0.0, TAU)
			var tilt := _rng.randf_range(-0.18, 0.18)
			var basis := Basis.from_euler(Vector3(tilt, yaw, _rng.randf_range(-0.14, 0.14))).scaled(Vector3(w_scale, h_scale, w_scale))
			var shade := _rng.randf_range(0.80, 1.16)
			var col := Color(
				shade * _rng.randf_range(0.88, 1.06),
				shade * _rng.randf_range(0.95, 1.12),
				shade * _rng.randf_range(0.88, 1.08),
				1.0
			)
			var custom := Color(
				_rng.randf_range(0.0, 2.8),
				_rng.randf_range(0.75, 1.30),
				_rng.randf_range(0.85, 1.40),
				0.0 # nimble grass
			)
			grass_entries.append({"xform": Transform3D(basis, Vector3(gx, gy, gz)), "color": col, "custom": custom})

		# 2. Delicate painterly ferns arching gracefully from platform edges
		var fern_count := clampi(int(round(half_w * 1.35)), 2, 4)
		for i in range(fern_count):
			var side := -1.0 if (i % 2 == 0) else 1.0
			var fx := wp.x + side * _rng.randf_range(half_w * 0.48, half_w * 0.94)
			var fz := wp.z + _rng.randf_range(-half_d * 0.72, half_d * 0.58)
			var fy := wp.y + _rng.randf_range(-0.02, 0.04)
			var f_scale := _rng.randf_range(0.68, 1.16)
			# Orient fronds softly outward from platform edge so delicate leaflets face the camera nicely
			var yaw := (0.28 * side) + _rng.randf_range(-0.62, 0.62)
			var pitch := _rng.randf_range(-0.16, 0.22)
			var basis := Basis.from_euler(Vector3(pitch, yaw, side * _rng.randf_range(-0.34, -0.08))).scaled(Vector3.ONE * f_scale)
			var shade := _rng.randf_range(0.82, 1.16)
			var col := Color(shade * 0.92, shade * 1.06, shade * 0.96, 1.0)
			var custom := Color(
				_rng.randf_range(0.45, 3.2),
				_rng.randf_range(0.58, 0.95),
				_rng.randf_range(1.00, 1.55),
				0.45 # fern frond
			)
			fern_entries.append({"xform": Transform3D(basis, Vector3(fx, fy, fz)), "color": col, "custom": custom})

		# 3. Gently moving hanging moss strands draping from platform undersides
		var is_ch2_fol := (not _is_title_mode) and GameState.active_chapter == 2
		var strand_count := clampi(int(round(half_w * 1.35)), 2, 5)
		for i in range(strand_count):
			var mx := wp.x + _rng.randf_range(-half_w * 0.88, half_w * 0.88)
			var mz := wp.z + _rng.randf_range(-half_d * 0.62, half_d * 0.68)
			var my := wp.y - _rng.randf_range(0.24, 0.46)
			var len_sc := _rng.randf_range(0.55, 1.34)
			var w_sc := _rng.randf_range(0.75, 1.25)
			var yaw := _rng.randf_range(-0.65, 0.65)
			var basis := Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3(w_sc, len_sc, w_sc))
			var shade := _rng.randf_range(0.80, 1.14)
			var col := Color(shade * 0.86, shade * 0.90, shade * 1.08, 1.0) if is_ch2_fol else Color(shade * 0.88, shade * 1.08, shade * 0.84, 1.0)
			var custom := Color(
				_rng.randf_range(0.25, 4.8),
				_rng.randf_range(0.48, 0.85),
				_rng.randf_range(1.00, 1.55),
				0.78 # hanging moss strand
			)
			moss_strand_entries.append({"xform": Transform3D(basis, Vector3(mx, my, mz)), "color": col, "custom": custom})

		# 4. Hanging root tendrils draping from platform undersides
		var root_count := clampi(int(round(half_w * 0.95)), 2, 3)
		for i in range(root_count):
			var rx := wp.x + _rng.randf_range(-half_w * 0.82, half_w * 0.82)
			var rz := wp.z + _rng.randf_range(-half_d * 0.55, half_d * 0.55)
			var ry := wp.y - 0.46
			var len_scale := _rng.randf_range(0.65, 1.58)
			var w_scale := _rng.randf_range(0.75, 1.25)
			var yaw := _rng.randf_range(-0.55, 0.55)
			var basis := Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3(w_scale, len_scale, w_scale))
			var shade := _rng.randf_range(0.76, 1.12)
			var col := Color(shade * 0.92, shade * 1.00, shade * 0.94, 1.0)
			var custom := Color(
				_rng.randf_range(0.95, 3.6),
				_rng.randf_range(0.85, 1.45),
				_rng.randf_range(0.85, 1.45),
				1.0 # hanging root
			)
			root_entries.append({"xform": Transform3D(basis, Vector3(rx, ry, rz)), "color": col, "custom": custom})

	return {
		"grass": grass_entries,
		"ferns": fern_entries,
		"moss": moss_strand_entries,
		"roots": root_entries,
	}


func _make_moss_strand_mesh() -> ArrayMesh:
	# Delicate scalloped hanging forest moss curtain (UV.y: 0 at top anchor -> 1 at trailing tip)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts_y := [0.0, -0.32, -0.68, -1.05, -1.42]
	var pts_x := [0.0, 0.03, -0.025, 0.02, -0.01]
	var widths := [0.095, 0.115, 0.088, 0.052, 0.014]
	var uvs := [0.0, 0.24, 0.52, 0.78, 1.0]

	for seg in range(4):
		var y0: float = float(pts_y[seg])
		var y1: float = float(pts_y[seg + 1])
		var x0: float = float(pts_x[seg])
		var x1: float = float(pts_x[seg + 1])
		var w0: float = float(widths[seg])
		var w1: float = float(widths[seg + 1])
		var v0: float = float(uvs[seg])
		var v1: float = float(uvs[seg + 1])

		var p00 := Vector3(x0 - w0, y0, 0.0)
		var p10 := Vector3(x0 + w0, y0, 0.0)
		var p01 := Vector3(x1 - w1, y1, 0.0)
		var p11 := Vector3(x1 + w1, y1, 0.0)

		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(p10)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)

		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()
	if _foliage_mat_moss_strand != null:
		mesh.surface_set_material(0, _foliage_mat_moss_strand)
	return mesh


func _populate_title_foliage() -> void:
	# Lush swaying ferns, grass tufts, and gently moving moss strands framing Lumi on TitleScreen
	var grass_entries: Array[Dictionary] = []
	var fern_entries: Array[Dictionary] = []
	var moss_strand_entries: Array[Dictionary] = []

	# 1. Swaying grass along MossPlatform (-3.4, -2.6, 0) & HeroRootSystem
	for i in range(44):
		var gx := _rng.randf_range(-6.6, -0.3)
		var gz := _rng.randf_range(-1.4, 1.3)
		var gy := -2.56 + _rng.randf_range(-0.08, 0.08)
		var h_sc := _rng.randf_range(0.65, 1.35)
		var w_sc := _rng.randf_range(0.85, 1.25)
		var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.15, 0.15))).scaled(Vector3(w_sc, h_sc, w_sc))
		var shade := _rng.randf_range(0.78, 1.16)
		grass_entries.append({
			"xform": Transform3D(basis, Vector3(gx, gy, gz)),
			"color": Color(shade * 0.88, shade * 1.06, shade * 0.90, 1.0),
			"custom": Color(_rng.randf_range(0.0, 4.2), _rng.randf_range(0.75, 1.25), _rng.randf_range(0.90, 1.45), 0.0),
		})

	# 2. Expressive swaying ferns around Lumi's mossy platform & foreground edges
	var fern_spots := [
		Vector3(-6.2, -2.52, 0.85), Vector3(-5.5, -2.55, -0.55), Vector3(-2.1, -2.56, 0.72),
		Vector3(-1.3, -2.55, -0.45), Vector3(-0.6, -2.58, 0.42), Vector3(-6.8, -2.45, -0.20),
		Vector3(-3.1, -2.58, -0.95), Vector3(-4.9, -2.55, 1.05), Vector3(0.4, -2.62, -1.65),
		Vector3(1.4, -2.62, -1.85), Vector3(-7.4, -2.40, 0.40), Vector3(-1.8, -2.56, 0.95),
	]
	for sp in fern_spots:
		for k in range(2):
			var off := Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.04, 0.04), _rng.randf_range(-0.35, 0.35))
			var sc := _rng.randf_range(0.85, 1.48)
			var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.22, 0.22), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.18, 0.18))).scaled(Vector3.ONE * sc)
			var shade := _rng.randf_range(0.82, 1.18)
			fern_entries.append({
				"xform": Transform3D(basis, sp + off),
				"color": Color(shade * 0.86, shade * 1.08, shade * 0.96, 1.0),
				"custom": Color(_rng.randf_range(0.3, 5.2), _rng.randf_range(0.55, 0.92), _rng.randf_range(1.10, 1.65), 0.45),
			})

	# 3. Gently moving hanging moss strands draping from GiantTreeCanopy boughs & platform underside
	for i in range(26):
		var is_canopy := i < 18
		var pos := Vector3(
			_rng.randf_range(-7.2, 2.2) if is_canopy else _rng.randf_range(-6.2, -0.6),
			_rng.randf_range(3.2, 6.2) if is_canopy else _rng.randf_range(-3.0, -2.75),
			_rng.randf_range(-2.6, 1.2) if is_canopy else _rng.randf_range(-0.8, 0.9)
		)
		var len_sc := _rng.randf_range(0.95, 2.25) if is_canopy else _rng.randf_range(0.55, 1.15)
		var w_sc := _rng.randf_range(0.85, 1.45)
		var basis := Basis.from_euler(Vector3(0.0, _rng.randf_range(-0.6, 0.6), 0.0)).scaled(Vector3(w_sc, len_sc, w_sc))
		var shade := _rng.randf_range(0.78, 1.18)
		moss_strand_entries.append({
			"xform": Transform3D(basis, pos),
			"color": Color(shade * 0.88, shade * 1.10, shade * 0.82, 1.0),
			"custom": Color(_rng.randf_range(0.0, 6.2), _rng.randf_range(0.45, 0.82), _rng.randf_range(1.10, 1.70), 0.78),
		})

	_grass_total = grass_entries.size()
	_fern_total = fern_entries.size()
	_moss_strand_total = moss_strand_entries.size()
	_root_total = 0

	_mm_grass = _create_foliage_multimesh("LivingGrass", _make_grass_blade_mesh(), grass_entries)
	_mm_ferns = _create_foliage_multimesh("LivingFerns", _make_fern_frond_mesh(), fern_entries)
	_mm_moss_strands = _create_foliage_multimesh("LivingMossStrands", _make_moss_strand_mesh(), moss_strand_entries)


func _create_foliage_multimesh(node_name: String, mesh: Mesh, entries: Array[Dictionary], parent_node: Node = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = maxi(entries.size(), 1)
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		mm.set_instance_transform(i, e["xform"])
		mm.set_instance_color(i, e["color"])
		mm.set_instance_custom_data(i, e["custom"])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 12.0
	if parent_node != null:
		parent_node.add_child(mmi)
	else:
		add_child(mmi)
	return mmi


func _build_small_insects(origin: Vector3) -> void:
	# Subtle sunlit forest midges using smooth radial feathered circular sprites (zero rectangles)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.96, 0.82, 0.65)
	if ResourceLoader.exists(SOFT_MOTE_TEX_PATH):
		mat.albedo_texture = load(SOFT_MOTE_TEX_PATH)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = qm
	mm.instance_count = INSECT_MAX

	_mm_insects = MultiMeshInstance3D.new()
	_mm_insects.name = "SmallForestInsects"
	_mm_insects.multimesh = mm
	_mm_insects.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mm_insects.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm_insects.extra_cull_margin = 28.0
	add_child(_mm_insects)

	_insects.clear()
	for i in range(INSECT_MAX):
		var is_moth := _rng.randf() < 0.32
		var pos := origin + Vector3(
			_rng.randf_range(-11.0, 11.0),
			_rng.randf_range(-3.5, 6.0),
			_rng.randf_range(-2.2, 2.0)
		)
		var col := Color(0.96, 0.92, 0.72, 0.82) if is_moth else Color(0.92, 0.96, 0.78, 0.68)
		_insects.append({
			"pos": pos,
			"vel": Vector3.ZERO,
			"phase": _rng.randf_range(0.0, TAU),
			"dart_freq": _rng.randf_range(2.2, 4.8) if not is_moth else _rng.randf_range(1.4, 2.6),
			"flutter_spd": _rng.randf_range(12.0, 22.0),
			"size": _rng.randf_range(0.95, 1.55) if is_moth else _rng.randf_range(0.45, 0.82),
			"color": col,
			"is_moth": is_moth,
		})


func _build_interactive_fireflies() -> void:
	var m := SphereMesh.new()
	m.radius = 0.052
	m.height = 0.104
	m.radial_segments = 6
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.984, 0.910, 0.96)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.92, 0.66)
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = FIREFLY_MAX

	_mm_fireflies = MultiMeshInstance3D.new()
	_mm_fireflies.name = "InteractiveFireflies"
	_mm_fireflies.multimesh = mm
	_mm_fireflies.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mm_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm_fireflies.extra_cull_margin = 32.0
	add_child(_mm_fireflies)

	# Section 06: Single-draw-call GPU-instanced Multilayered Golden Halos around interactive fireflies
	var halo_sh: Shader = load("res://assets/shaders/golden_halo.gdshader") if ResourceLoader.exists("res://assets/shaders/golden_halo.gdshader") else null
	if halo_sh != null:
		var hmat := ShaderMaterial.new()
		hmat.shader = halo_sh
		hmat.render_priority = 4
		hmat.set_shader_parameter("layer_index", 4)
		hmat.set_shader_parameter("intensity", 0.20)
		hmat.set_shader_parameter("pulse_speed", 1.8)
		hmat.set_shader_parameter("pulse_amount", 0.10)
		hmat.set_shader_parameter("use_instance_custom", 1.0)

		var hq := QuadMesh.new()
		hq.size = Vector2(1.25, 1.25)
		hq.material = hmat

		var hmm := MultiMesh.new()
		hmm.transform_format = MultiMesh.TRANSFORM_3D
		hmm.use_colors = true
		hmm.use_custom_data = true
		hmm.mesh = hq
		hmm.instance_count = FIREFLY_MAX

		_mm_firefly_halos = MultiMeshInstance3D.new()
		_mm_firefly_halos.name = "InteractiveFireflyGoldenHalos"
		_mm_firefly_halos.multimesh = hmm
		_mm_firefly_halos.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_mm_firefly_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mm_firefly_halos.extra_cull_margin = 36.0
		add_child(_mm_firefly_halos)

	var noct := (not _is_title_mode) and GameState.active_chapter == 2
	# Section 06 Layer 5: Dynamic cluster light (warm gold in Ch01, moonlit silver-lavender in Ch02)
	_firefly_cluster_light = OmniLight3D.new()
	_firefly_cluster_light.name = "FireflyClusterEnvLight"
	_firefly_cluster_light.light_color = Color(0.74, 0.80, 1.0) if noct else Color(1.0, 0.85, 0.48)
	_firefly_cluster_light.light_energy = 0.72 if noct else 0.85
	_firefly_cluster_light.omni_range = 10.5
	_firefly_cluster_light.omni_attenuation = 1.65
	_firefly_cluster_light.light_cull_mask = 1
	add_child(_firefly_cluster_light)

	var origin := _lumi.global_position if _lumi != null else Vector3(4.0, 2.0, 0.0)
	_fireflies.clear()
	for i in range(FIREFLY_MAX):
		var pos := origin + Vector3(
			_rng.randf_range(-16.0, 16.0),
			_rng.randf_range(-6.5, 9.5),
			_rng.randf_range(-2.6, 2.4)
		)
		var is_gold := _rng.randf() < 0.66
		var base_col: Color
		if noct:
			var r_col := _rng.randf()
			if r_col < 0.45:
				base_col = Color(0.863, 0.906, 0.949, 0.96) # Moonlit silver #DCE7F2
			elif r_col < 0.78:
				base_col = Color(0.737, 0.651, 0.937, 0.95) # Dreamlike lavender #BCA6EF
			else:
				base_col = Color(0.514, 0.863, 0.922, 0.94) # Glass cyan #83DCEB
		else:
			base_col = Color(1.0, 0.91, 0.56, 0.96) if is_gold else Color(0.54, 0.98, 0.92, 0.94)
		_fireflies.append({
			"pos": pos,
			"vel": Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.2, 0.3), 0.0),
			"phase": _rng.randf_range(0.0, TAU),
			"blink_spd": _rng.randf_range(1.4, 3.2),
			"wander_spd": _rng.randf_range(0.55, 1.35),
			"size": _rng.randf_range(0.68, 1.42),
			"color": base_col,
			"is_gold": is_gold and not noct,
		})


func _build_suspended_moss() -> void:
	var noct := (not _is_title_mode) and GameState.active_chapter == 2
	var m := QuadMesh.new()
	m.size = Vector2(0.14, 0.14)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.54, 0.62, 0.78, 0.52) if noct else Color(0.28, 0.58, 0.38, 0.58)
	if ResourceLoader.exists(SOFT_MOTE_TEX_PATH):
		mat.albedo_texture = load(SOFT_MOTE_TEX_PATH)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = MOSS_MAX

	_mm_moss = MultiMeshInstance3D.new()
	_mm_moss.name = "SuspendedPlatformMoss"
	_mm_moss.multimesh = mm
	_mm_moss.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mm_moss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm_moss.extra_cull_margin = 40.0
	add_child(_mm_moss)

	_moss_particles.clear()
	for i in range(MOSS_MAX):
		var col := Color(
			_rng.randf_range(0.56, 0.76),
			_rng.randf_range(0.62, 0.80),
			_rng.randf_range(0.76, 0.90),
			0.55
		) if noct else Color(
			_rng.randf_range(0.22, 0.38),
			_rng.randf_range(0.50, 0.68),
			_rng.randf_range(0.32, 0.48),
			0.58
		)
		_moss_particles.append({
			"pos": Vector3(0.0, -999.0, 0.0),
			"vel": Vector3.ZERO,
			"age": _rng.randf_range(0.0, 3.8),
			"life": _rng.randf_range(2.4, 4.2),
			"rot": _rng.randf_range(0.0, TAU),
			"rot_spd": _rng.randf_range(-2.4, 2.4),
			"scale": _rng.randf_range(0.55, 1.15),
			"color": col,
		})


func _build_gpu_particle_systems() -> void:
	var noct := (not _is_title_mode) and GameState.active_chapter == 2
	# 1. Floating Silver Pollen (Ch02) / Sunlit Pollen (Ch01) — calm, sparse soft radial motes
	_pm_pollen = ParticleProcessMaterial.new()
	_pm_pollen.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm_pollen.emission_box_extents = Vector3(17.5, 10.0, 5.5)
	_pm_pollen.direction = Vector3(0.85, 0.18, 0.0)
	_pm_pollen.spread = 48.0
	_pm_pollen.initial_velocity_min = 0.25
	_pm_pollen.initial_velocity_max = 0.80
	_pm_pollen.gravity = Vector3(0.24, 0.04, 0.0)
	_pm_pollen.tangential_accel_min = -0.25
	_pm_pollen.tangential_accel_max = 0.25
	_pm_pollen.scale_min = 0.10
	_pm_pollen.scale_max = 0.22
	_pm_pollen.color = Color(0.863, 0.906, 0.949, 0.48) if noct else Color(0.98, 0.94, 0.72, 0.52)
	var pollen_mesh := _make_mote_mesh(
		Color(0.88, 0.92, 0.98, 0.48) if noct else Color(0.98, 0.95, 0.74, 0.52),
		Color(0.82, 0.88, 0.98) if noct else Color(0.96, 0.90, 0.58),
		1.0
	)
	_gpu_pollen = _make_gpu_emitter("PollenParticles", 38, 6.8, _pm_pollen, pollen_mesh)

	# 2. Atmospheric Dust Motes drifting gently inside moonbeams / sunbeams
	_pm_dust = ParticleProcessMaterial.new()
	_pm_dust.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm_dust.emission_box_extents = Vector3(18.0, 10.5, 6.5)
	_pm_dust.direction = Vector3(0.45, -0.12, 0.0)
	_pm_dust.spread = 95.0
	_pm_dust.initial_velocity_min = 0.08
	_pm_dust.initial_velocity_max = 0.28
	_pm_dust.gravity = Vector3(0.10, -0.02, 0.0)
	_pm_dust.scale_min = 0.08
	_pm_dust.scale_max = 0.18
	_pm_dust.color = Color(0.78, 0.84, 0.96, 0.36) if noct else Color(0.90, 0.97, 0.92, 0.38)
	var dust_mesh := _make_mote_mesh(
		Color(0.82, 0.86, 0.98, 0.36) if noct else Color(0.92, 0.98, 0.94, 0.38),
		Color(0.74, 0.70, 0.95) if noct else Color(0.86, 0.94, 0.82),
		0.85
	)
	_gpu_dust = _make_gpu_emitter("DustMotes", 32, 7.8, _pm_dust, dust_mesh)

	# 3. Deeper Ambient Fireflies / Nocturnal Lavender-Cyan Wisps
	var pm_bg_ff := ParticleProcessMaterial.new()
	pm_bg_ff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm_bg_ff.emission_box_extents = Vector3(19.0, 10.5, 4.5)
	pm_bg_ff.direction = Vector3(0.25, 0.65, 0.0)
	pm_bg_ff.spread = 85.0
	pm_bg_ff.initial_velocity_min = 0.18
	pm_bg_ff.initial_velocity_max = 0.58
	pm_bg_ff.gravity = Vector3(0.06, 0.04, 0.0)
	pm_bg_ff.tangential_accel_min = -0.45
	pm_bg_ff.tangential_accel_max = 0.45
	pm_bg_ff.scale_min = 0.14
	pm_bg_ff.scale_max = 0.28
	pm_bg_ff.color = Color(0.74, 0.66, 0.95, 0.58) if noct else Color(0.72, 0.98, 0.86, 0.58)
	var bg_ff_mesh := _make_mote_mesh(
		Color(0.78, 0.72, 0.98, 0.58) if noct else Color(0.82, 0.98, 0.86, 0.58),
		Color(0.62, 0.82, 0.96) if noct else Color(0.62, 0.96, 0.84),
		1.1
	)
	_gpu_bg_fireflies = _make_gpu_emitter("AmbientFireflyMotes", 22, 6.2, pm_bg_ff, bg_ff_mesh)

	# 4. Canopy Water Droplets & Dew Spray
	_pm_droplets = ParticleProcessMaterial.new()
	_pm_droplets.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm_droplets.emission_box_extents = Vector3(13.0 if _is_title_mode else 16.0, 3.2, 3.5)
	_pm_droplets.direction = Vector3(0.12, -1.0, 0.0)
	_pm_droplets.spread = 8.0
	_pm_droplets.initial_velocity_min = 2.4
	_pm_droplets.initial_velocity_max = 4.4
	_pm_droplets.gravity = Vector3(0.25, -4.2, 0.0)
	_pm_droplets.scale_min = 0.036
	_pm_droplets.scale_max = 0.068
	var drop_m := SphereMesh.new()
	drop_m.radius = 0.26
	drop_m.height = 1.18
	drop_m.radial_segments = 6
	drop_m.rings = 4
	var glass_sh: Shader = load("res://assets/shaders/glass_droplet_crystal.gdshader") if ResourceLoader.exists("res://assets/shaders/glass_droplet_crystal.gdshader") else null
	if glass_sh != null:
		var drop_sm := ShaderMaterial.new()
		drop_sm.shader = glass_sh
		drop_sm.set_shader_parameter("body_tint", Color(0.84, 0.92, 0.98) if noct else Color(0.76, 0.96, 1.0))
		drop_sm.set_shader_parameter("transmission_color", Color(0.514, 0.863, 0.922) if noct else Color(0.50, 0.94, 1.0))
		drop_sm.set_shader_parameter("sun_glint_color", Color(0.863, 0.906, 0.949) if noct else Color(1.0, 0.90, 0.52))
		drop_sm.set_shader_parameter("enable_refraction", 0.0)
		drop_sm.set_shader_parameter("fresnel_power", 2.0)
		drop_sm.set_shader_parameter("fresnel_strength", 1.15)
		drop_sm.set_shader_parameter("iridescence_strength", 0.44)
		drop_sm.set_shader_parameter("core_glow_energy", 0.45)
		drop_sm.set_shader_parameter("base_alpha", 0.62)
		drop_sm.set_shader_parameter("roughness_val", 0.03)
		drop_sm.set_shader_parameter("gold_fresnel_mix", 0.32 if noct else 0.55)
		drop_sm.set_shader_parameter("sunbeam_sparkle_strength", 1.40)
		drop_sm.set_shader_parameter("normal_ripple_strength", 0.12)
		drop_m.material = drop_sm
	else:
		var drop_mat := StandardMaterial3D.new()
		drop_mat.albedo_color = Color(0.76, 0.92, 1.0, 0.54)
		drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		drop_mat.emission_enabled = true
		drop_mat.emission = Color(0.52, 0.86, 0.94)
		drop_mat.emission_energy_multiplier = 1.10
		drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		drop_m.material = drop_mat
	_gpu_droplets = _make_gpu_emitter("WaterDroplets", 24, 2.5, _pm_droplets, drop_m)

	# 5. Continuously Falling Leaves (textured hero leaf, never rectangular quads)
	_pm_leaves = ParticleProcessMaterial.new()
	_pm_leaves.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm_leaves.emission_box_extents = Vector3(14.0 if _is_title_mode else 17.5, 6.2, 4.2)
	_pm_leaves.direction = Vector3(0.72, -0.58, 0.0)
	_pm_leaves.spread = 32.0
	_pm_leaves.initial_velocity_min = 0.55
	_pm_leaves.initial_velocity_max = 1.25
	_pm_leaves.gravity = Vector3(0.38, -0.35, 0.0)
	_pm_leaves.angular_velocity_min = -2.4
	_pm_leaves.angular_velocity_max = 2.4
	_pm_leaves.scale_min = 0.15
	_pm_leaves.scale_max = 0.28
	_pm_leaves.color = Color(0.78, 0.84, 0.94, 0.82) if noct else Color(0.34, 0.76, 0.54, 0.82)
	var leaf_m := _make_textured_leaf_mesh(
		Color(0.78, 0.84, 0.94, 0.82) if noct else Color(0.32, 0.74, 0.52, 0.82),
		Color(0.60, 0.66, 0.86) if noct else Color(0.18, 0.52, 0.36),
		0.45 if noct else 0.42
	)
	_gpu_leaves = _make_gpu_emitter("FallingLeaves", 18, 7.2, _pm_leaves, leaf_m)

	# 5b. Falling Lavender-Silver Leaves (Ch02) / Golden Leaves (Ch01)
	_pm_golden_leaves = ParticleProcessMaterial.new()
	_pm_golden_leaves.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm_golden_leaves.emission_box_extents = Vector3(13.5 if _is_title_mode else 17.0, 6.0, 4.0)
	_pm_golden_leaves.direction = Vector3(0.78, -0.46, 0.0)
	_pm_golden_leaves.spread = 38.0
	_pm_golden_leaves.initial_velocity_min = 0.42
	_pm_golden_leaves.initial_velocity_max = 1.05
	_pm_golden_leaves.gravity = Vector3(0.46, -0.26, 0.0)
	_pm_golden_leaves.tangential_accel_min = -0.32
	_pm_golden_leaves.tangential_accel_max = 0.32
	_pm_golden_leaves.angular_velocity_min = -2.8
	_pm_golden_leaves.angular_velocity_max = 2.8
	_pm_golden_leaves.scale_min = 0.16
	_pm_golden_leaves.scale_max = 0.28
	_pm_golden_leaves.color = Color(0.76, 0.70, 0.96, 0.84) if noct else Color(1.0, 0.86, 0.38, 0.86)
	var gold_leaf_m := _make_textured_leaf_mesh(
		Color(0.78, 0.74, 0.96, 0.84) if noct else Color(1.0, 0.84, 0.36, 0.86),
		Color(0.68, 0.64, 0.94) if noct else Color(0.96, 0.76, 0.28),
		0.55
	)
	_gpu_golden_leaves = _make_gpu_emitter("FallingGoldenLeaves", 18, 7.6, _pm_golden_leaves, gold_leaf_m)

	# 6. Drifting Luminous Flower Petals (textured petal sprite, never untextured rectangles)
	_pm_petals = ParticleProcessMaterial.new()
	_pm_petals.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm_petals.emission_box_extents = Vector3(14.0 if _is_title_mode else 17.0, 7.2, 4.2)
	_pm_petals.direction = Vector3(0.62, -0.42, 0.0)
	_pm_petals.spread = 36.0
	_pm_petals.initial_velocity_min = 0.38
	_pm_petals.initial_velocity_max = 0.95
	_pm_petals.gravity = Vector3(0.24, -0.14, 0.0)
	_pm_petals.angular_velocity_min = -2.0
	_pm_petals.angular_velocity_max = 2.0
	_pm_petals.scale_min = 0.14
	_pm_petals.scale_max = 0.26
	_pm_petals.color = Color(0.78, 0.68, 0.96, 0.62) if noct else Color(0.72, 0.95, 0.96, 0.62)
	var pet_m := _make_petal_sprite_mesh(
		Color(0.80, 0.72, 0.98, 0.62) if noct else Color(0.76, 0.96, 0.98, 0.62)
	)
	_gpu_petals = _make_gpu_emitter("FlowerPetals", 18, 7.5, _pm_petals, pet_m)

	# 7. Rising Magical Forest Energy Motes (calm soft radial glow sprites)
	var pm_magic := ParticleProcessMaterial.new()
	pm_magic.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm_magic.emission_box_extents = Vector3(17.0, 8.5, 4.8)
	pm_magic.direction = Vector3(0.12, 1.0, 0.0)
	pm_magic.spread = 34.0
	pm_magic.initial_velocity_min = 0.28
	pm_magic.initial_velocity_max = 0.85
	pm_magic.gravity = Vector3(0.10, 0.20, 0.0)
	pm_magic.tangential_accel_min = -0.45
	pm_magic.tangential_accel_max = 0.45
	pm_magic.scale_min = 0.12
	pm_magic.scale_max = 0.28
	pm_magic.color = Color(0.68, 0.84, 0.98, 0.56) if noct else Color(0.65, 0.96, 0.94, 0.56)
	var magic_m := _make_mote_mesh(
		Color(0.76, 0.88, 0.98, 0.56) if noct else Color(0.62, 0.96, 0.96, 0.56),
		Color(0.66, 0.76, 0.96) if noct else Color(0.45, 0.94, 0.96),
		1.0
	)
	_gpu_magic = _make_gpu_emitter("MagicalEnergy", 22, 5.8, pm_magic, magic_m)

	# 8. Heavy Landing Canopy Leaf Shower (one-shot burst triggered above Lumi on heavy landing)
	_pm_heavy_leaves = ParticleProcessMaterial.new()
	_pm_heavy_leaves.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm_heavy_leaves.emission_box_extents = Vector3(4.8, 0.9, 1.6)
	_pm_heavy_leaves.direction = Vector3(0.35, -1.0, 0.0)
	_pm_heavy_leaves.spread = 48.0
	_pm_heavy_leaves.initial_velocity_min = 0.9
	_pm_heavy_leaves.initial_velocity_max = 2.6
	_pm_heavy_leaves.gravity = Vector3(0.55, -1.25, 0.0)
	_pm_heavy_leaves.angular_velocity_min = -3.8
	_pm_heavy_leaves.angular_velocity_max = 3.8
	_pm_heavy_leaves.scale_min = 0.16
	_pm_heavy_leaves.scale_max = 0.28
	_gpu_heavy_leaves = _make_gpu_emitter("HeavyLandingLeaves", 28, 3.6, _pm_heavy_leaves, gold_leaf_m)
	_gpu_heavy_leaves.one_shot = true
	_gpu_heavy_leaves.explosiveness = 0.82
	_gpu_heavy_leaves.emitting = false


func _make_gpu_emitter(node_name: String, amount: int, lifetime: float, pm: ParticleProcessMaterial, mesh: Mesh) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = node_name
	gp.amount = amount
	gp.lifetime = lifetime
	gp.preprocess = 1.5
	gp.visibility_aabb = AABB(Vector3(-24, -18, -12), Vector3(48, 36, 24))
	gp.process_material = pm
	gp.draw_pass_1 = mesh
	add_child(gp)
	return gp


func _make_mote_mesh(albedo: Color, _emission: Color, _energy: float) -> QuadMesh:
	# Smooth radial feathered circular sprite billboard (zero hard edges or rectangular artifacts)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	if ResourceLoader.exists(SOFT_MOTE_TEX_PATH):
		mat.albedo_texture = load(SOFT_MOTE_TEX_PATH)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat
	return qm


func _make_petal_sprite_mesh(albedo: Color) -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(0.85, 0.85)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	if ResourceLoader.exists(PETAL_TEX_PATH):
		mat.albedo_texture = load(PETAL_TEX_PATH)
	elif ResourceLoader.exists(SOFT_MOTE_TEX_PATH):
		mat.albedo_texture = load(SOFT_MOTE_TEX_PATH)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat
	return qm


func _make_textured_leaf_mesh(albedo: Color, emission: Color, energy: float) -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(0.85, 0.95)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	if ResourceLoader.exists(HERO_LEAF_TEX_PATH):
		var tex: Texture2D = load(HERO_LEAF_TEX_PATH)
		if tex != null:
			mat.albedo_texture = tex
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.42
		else:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat
	return qm


func set_quality(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	var adapt_sec := PerfManager.get_secondary_effect_scale()
	var ratio := (1.0 if _quality_tier == 2 else (0.62 if _quality_tier == 1 else 0.30)) * clampf(adapt_sec + 0.14, 0.45, 1.0)
	var title_mult := 0.55 if _is_title_mode else 1.0
	var particle_scale := title_mult * clampf(adapt_sec, 0.38, 1.0)

	# Scale GPU-instanced foliage density smoothly (handles both TitleScreen and chunked Chapter 01 MultiMeshes)
	if _mm_grass != null and _mm_grass.multimesh != null:
		_mm_grass.multimesh.visible_instance_count = maxi(1, int(round(float(_grass_total) * ratio)))
	if _mm_ferns != null and _mm_ferns.multimesh != null:
		_mm_ferns.multimesh.visible_instance_count = maxi(1, int(round(float(_fern_total) * ratio)))
	if _mm_moss_strands != null and _mm_moss_strands.multimesh != null:
		_mm_moss_strands.multimesh.visible_instance_count = maxi(1, int(round(float(_moss_strand_total) * ratio)))
	if _mm_roots != null and _mm_roots.multimesh != null and _root_total > 0:
		_mm_roots.multimesh.visible_instance_count = maxi(1, int(round(float(_root_total) * ratio)))
	for holder_raw in _ch1_foliage_chunks.values():
		if holder_raw is Node and is_instance_valid(holder_raw):
			for child in (holder_raw as Node).get_children():
				if child is MultiMeshInstance3D:
					var mmi := child as MultiMeshInstance3D
					if mmi.multimesh != null:
						mmi.multimesh.visible_instance_count = maxi(1, int(round(float(mmi.multimesh.instance_count) * ratio)))

	# Scale interactive fireflies, subtle insects & suspended moss flecks calmly
	var ff_base := FIREFLY_MAX if _quality_tier == 2 else (16 if _quality_tier == 1 else 10)
	var ff_count := maxi(8, int(round(float(ff_base) * clampf(adapt_sec + 0.18, 0.58, 1.0))))
	if _mm_fireflies != null and _mm_fireflies.multimesh != null:
		_mm_fireflies.multimesh.visible_instance_count = ff_count
	if _mm_firefly_halos != null and _mm_firefly_halos.multimesh != null:
		_mm_firefly_halos.multimesh.visible_instance_count = ff_count
	if _firefly_cluster_light != null:
		_firefly_cluster_light.light_energy = 0.68 if _quality_tier >= 1 else 0.48
		_firefly_cluster_light.distance_fade_enabled = true
		_firefly_cluster_light.distance_fade_begin = 32.0
		_firefly_cluster_light.distance_fade_length = 10.0
	if _mm_insects != null and _mm_insects.multimesh != null:
		var ins_base := INSECT_MAX if _quality_tier == 2 else (5 if _quality_tier == 1 else 0)
		_mm_insects.visible = ins_base > 0
		if ins_base > 0:
			_mm_insects.multimesh.visible_instance_count = maxi(2, int(round(float(ins_base) * (0.65 if _is_title_mode else 1.0) * adapt_sec)))
	if _mm_moss != null and _mm_moss.multimesh != null:
		var moss_base := MOSS_MAX if _quality_tier == 2 else (16 if _quality_tier == 1 else 8)
		_mm_moss.multimesh.visible_instance_count = maxi(6, int(round(float(moss_base) * adapt_sec)))

	# Scale GPU particle counts cleanly (calm, spacious air without small distracting speck clutter)
	if _gpu_pollen != null:
		_gpu_pollen.amount = maxi(8, int(round(float(38 if _quality_tier == 2 else (24 if _quality_tier == 1 else 12)) * particle_scale)))
	if _gpu_dust != null:
		_gpu_dust.amount = maxi(8, int(round(float(32 if _quality_tier == 2 else (20 if _quality_tier == 1 else 10)) * particle_scale)))
	if _gpu_bg_fireflies != null:
		_gpu_bg_fireflies.amount = maxi(6, int(round(float(22 if _quality_tier == 2 else (14 if _quality_tier == 1 else 8)) * clampf(particle_scale + 0.12, 0.45, 1.0))))
	if _gpu_droplets != null:
		_gpu_droplets.amount = maxi(6, int(round(float(24 if _quality_tier == 2 else (16 if _quality_tier == 1 else 8)) * particle_scale)))
	if _gpu_leaves != null:
		_gpu_leaves.amount = maxi(6, int(round(float(18 if _quality_tier == 2 else (12 if _quality_tier == 1 else 6)) * particle_scale)))
	if _gpu_golden_leaves != null:
		_gpu_golden_leaves.amount = maxi(6, int(round(float(18 if _quality_tier == 2 else (12 if _quality_tier == 1 else 6)) * (0.72 if _is_title_mode else 1.0) * clampf(adapt_sec + 0.10, 0.50, 1.0))))
	if _gpu_petals != null:
		_gpu_petals.amount = maxi(6, int(round(float(18 if _quality_tier == 2 else (12 if _quality_tier == 1 else 6)) * particle_scale)))
	if _gpu_magic != null:
		_gpu_magic.amount = maxi(6, int(round(float(22 if _quality_tier == 2 else (14 if _quality_tier == 1 else 8)) * particle_scale)))
	if _gpu_heavy_leaves != null:
		_gpu_heavy_leaves.amount = 28 if _quality_tier == 2 else (20 if _quality_tier == 1 else 12)


func _on_lumi_landed(world_pos: Vector3, heavy: bool) -> void:
	if not heavy or _gpu_heavy_leaves == null or not is_inside_tree():
		return
	# Trigger a lush shower of leaves shaking loose from canopy branches above Lumi
	var wind := ForestWind.get_wind_vector()
	_pm_heavy_leaves.gravity = Vector3(wind.x * 0.95, -1.35, 0.0)
	_gpu_heavy_leaves.global_position = Vector3(world_pos.x, world_pos.y + 6.2, 0.25)
	_gpu_heavy_leaves.restart()
	_gpu_heavy_leaves.emitting = true


func _process(delta: float) -> void:
	var focus_pos := Vector3(4.0, 2.0, 0.0)
	var lumi_pos := Vector3(-999.0, 0.0, 0.0)
	var lumi_vel := Vector3.ZERO
	var lumi_light := 0.45

	if _lumi != null and is_instance_valid(_lumi):
		lumi_pos = _lumi.global_position
		if not _is_title_mode:
			focus_pos = lumi_pos
		elif _camera != null and is_instance_valid(_camera):
			focus_pos = Vector3(_camera.global_position.x, _camera.global_position.y, 0.0)
		if _lumi is CharacterBody3D:
			lumi_vel = (_lumi as CharacterBody3D).velocity
		if _lumi.has_method("get_light_intensity"):
			lumi_light = float(_lumi.call("get_light_intensity"))
		elif _is_title_mode:
			lumi_light = 0.78
		ForestWind.update_lumi_state(lumi_pos, lumi_vel, lumi_light)
	elif _camera != null and is_instance_valid(_camera):
		focus_pos = Vector3(_camera.global_position.x, _camera.global_position.y, 0.0)

	# 1. Push coherent wind & Lumi uniforms to GPU-instanced grass, ferns, moss strands, and roots
	_update_foliage_uniforms(lumi_pos, lumi_vel, lumi_light)
	_update_ch1_foliage_chunks(focus_pos.x)

	# 2. Keep ambient GPU particle volumes centered around Lumi / camera & modulate wind drift
	_update_gpu_emitters(focus_pos, delta)

	# 3. Update interactive fireflies (gently moving away from Lumi's body)
	_update_interactive_fireflies(focus_pos, lumi_pos, delta)

	# 4. Update small darting forest insects & moths in sunbeams
	_update_small_insects(focus_pos, lumi_pos, delta)

	# 5. Update suspended platform falling moss particles
	_update_suspended_moss(focus_pos, delta)


func _update_foliage_uniforms(lumi_pos: Vector3, lumi_vel: Vector3, lumi_light: float) -> void:
	var mats := [_foliage_mat_grass, _foliage_mat_fern, _foliage_mat_moss_strand, _foliage_mat_root]
	for mat in mats:
		if mat == null:
			continue
		mat.set_shader_parameter("sim_time", ForestWind.sim_time)
		mat.set_shader_parameter("wind_dir", ForestWind.wind_direction)
		mat.set_shader_parameter("wind_strength", ForestWind.wind_strength)
		mat.set_shader_parameter("wave_speed", ForestWind.wave_speed)
		mat.set_shader_parameter("spatial_freq", ForestWind.spatial_freq)
		mat.set_shader_parameter("lumi_world_pos", lumi_pos)
		mat.set_shader_parameter("lumi_world_vel", lumi_vel)
		mat.set_shader_parameter("lumi_light_intensity", lumi_light)


func _update_gpu_emitters(focus_pos: Vector3, delta: float) -> void:
	if _gpu_pollen != null:
		_gpu_pollen.global_position = Vector3(focus_pos.x, focus_pos.y + 2.2, 0.8)
	if _gpu_dust != null:
		_gpu_dust.global_position = Vector3(focus_pos.x, focus_pos.y + 2.5, -1.2)
	if _gpu_bg_fireflies != null:
		_gpu_bg_fireflies.global_position = Vector3(focus_pos.x, focus_pos.y + 2.0, -3.5)
	if _gpu_droplets != null:
		_gpu_droplets.global_position = Vector3(focus_pos.x, focus_pos.y + 7.5, 0.4)
	if _gpu_leaves != null:
		_gpu_leaves.global_position = Vector3(focus_pos.x - 1.5, focus_pos.y + 6.5, 0.6)
	if _gpu_golden_leaves != null:
		_gpu_golden_leaves.global_position = Vector3(focus_pos.x - 1.8, focus_pos.y + 6.2, 0.95)
	if _gpu_petals != null:
		_gpu_petals.global_position = Vector3(focus_pos.x - 1.0, focus_pos.y + 5.8, 1.1)
	if _gpu_magic != null:
		_gpu_magic.global_position = Vector3(focus_pos.x, focus_pos.y + 0.5, -0.8)

	# Periodically sync coherent wind gusts into GPU particle gravity vectors
	_wind_update_accum += delta
	if _wind_update_accum >= 0.12:
		_wind_update_accum = 0.0
		var w := ForestWind.get_wind_vector()
		var gust_boost := 1.0 + ForestWind.gust_wave_strength * 0.85
		if _pm_pollen != null:
			_pm_pollen.gravity = Vector3(w.x * 0.52 * gust_boost, w.y * 0.25 + 0.04, 0.0)
		if _pm_dust != null:
			_pm_dust.gravity = Vector3(w.x * 0.24 * gust_boost, -0.02, 0.0)
		if _pm_droplets != null:
			_pm_droplets.gravity = Vector3(w.x * 0.42 * gust_boost, -4.2, 0.0)
		if _pm_leaves != null:
			_pm_leaves.gravity = Vector3(w.x * 0.78 * gust_boost, -0.34, 0.0)
		if _pm_golden_leaves != null:
			_pm_golden_leaves.gravity = Vector3(w.x * 0.86 * gust_boost, -0.25 + w.y * 0.12, 0.0)
		if _pm_petals != null:
			_pm_petals.gravity = Vector3(w.x * 0.62 * gust_boost, -0.14 + w.y * 0.10, 0.0)


func _update_small_insects(focus_pos: Vector3, lumi_pos: Vector3, delta: float) -> void:
	if _mm_insects == null or _mm_insects.multimesh == null:
		return
	var mm := _mm_insects.multimesh
	var vis_count := mm.visible_instance_count
	if vis_count < 0:
		vis_count = _insects.size()
	vis_count = mini(vis_count, _insects.size())

	var t := ForestWind.sim_time
	var wind := ForestWind.get_wind_vector()
	var half_x := 13.5 if _is_title_mode else 16.5
	var half_y := 7.5 if _is_title_mode else 9.5

	for i in range(vis_count):
		var ins: Dictionary = _insects[i]
		var pos: Vector3 = ins["pos"]
		var vel: Vector3 = ins["vel"]
		var ph: float = float(ins["phase"])
		var dfreq: float = float(ins["dart_freq"])
		var is_moth: bool = bool(ins["is_moth"])

		# Quick organic figure-eight & darting micro-flight driven by coherent noise + gentle breeze
		var nx := (ForestWind.value_noise1d(t * dfreq + ph) - 0.5) * 2.0
		var ny := (ForestWind.value_noise1d(t * dfreq * 1.17 + ph * 1.7 + 11.3) - 0.5) * 2.0
		var dart_amp := 1.45 if is_moth else 2.05
		var target_vel := Vector3(
			nx * dart_amp + wind.x * 0.35,
			ny * (dart_amp * 0.72) + wind.y * 0.18,
			sin(t * dfreq * 0.8 + ph) * 0.35
		)
		vel = vel.lerp(target_vel, minf(1.0, delta * (4.2 if is_moth else 6.5)))

		# Subtle avoidance if Lumi walks right into them
		if not _is_title_mode:
			var diff := pos - (lumi_pos + Vector3(0.0, 0.5, 0.0))
			var dsq := diff.x * diff.x + diff.y * diff.y
			if dsq < 4.0 and dsq > 0.001:
				var d := sqrt(dsq)
				vel += (diff / d) * (1.0 - d * 0.5) * 4.5 * delta

		pos += vel * delta
		var dx := pos.x - focus_pos.x
		var dy := pos.y - focus_pos.y
		if dx > half_x:
			pos.x -= half_x * 2.0
		elif dx < -half_x:
			pos.x += half_x * 2.0
		if dy > half_y:
			pos.y -= half_y * 2.0
		elif dy < -half_y * 0.85:
			pos.y += half_y * 1.85
		pos.z = clampf(pos.z, -2.4, 2.2)

		ins["pos"] = pos
		ins["vel"] = vel

		# Wing flutter scale modulation
		var flap := 0.45 + 0.55 * absf(sin(t * float(ins["flutter_spd"]) + ph))
		var sz := float(ins["size"])
		var tilt := clampf(vel.x * 0.35, -0.6, 0.6)
		var basis := Basis.from_euler(Vector3(0.0, 0.0, tilt)).scaled(Vector3(sz, sz * flap, sz))
		mm.set_instance_transform(i, Transform3D(basis, pos))
		var col: Color = ins["color"]
		col.a = (0.48 + 0.42 * flap) if is_moth else (0.35 + 0.45 * flap)
		mm.set_instance_color(i, col)


func _update_interactive_fireflies(focus_pos: Vector3, lumi_pos: Vector3, delta: float) -> void:
	if _mm_fireflies == null or _mm_fireflies.multimesh == null:
		return
	var mm := _mm_fireflies.multimesh
	var hmm: MultiMesh = _mm_firefly_halos.multimesh if (_mm_firefly_halos != null and _mm_firefly_halos.multimesh != null) else null
	var vis_count := mm.visible_instance_count
	if vis_count < 0:
		vis_count = _fireflies.size()
	vis_count = mini(vis_count, _fireflies.size())

	var t := ForestWind.sim_time
	var wind := ForestWind.get_wind_vector()
	var lumi_center := lumi_pos + Vector3(0.0, 0.45, 0.0)
	var repel_radius := 2.85

	var cluster_sum := Vector3.ZERO
	var cluster_weight := 0.0

	for i in range(vis_count):
		var ff: Dictionary = _fireflies[i]
		var pos: Vector3 = ff["pos"]
		var vel: Vector3 = ff["vel"]
		var ph: float = float(ff["phase"])
		var wspd: float = float(ff["wander_spd"])
		var is_gold: bool = bool(ff.get("is_gold", true))

		# Organic wandering force + gentle wind drift
		var wander := Vector3(
			sin(t * wspd + ph) * 0.95 + wind.x * 0.42,
			cos(t * wspd * 0.82 + ph * 1.4) * 0.72 + wind.y * 0.25,
			sin(t * wspd * 0.6 + ph * 2.1) * 0.35
		)
		vel = vel.lerp(wander, minf(1.0, delta * 2.2))

		# Gently move away from Lumi's body when she gets close
		var diff := pos - lumi_center
		var dist_sq := diff.x * diff.x + diff.y * diff.y + diff.z * diff.z * 0.35
		if dist_sq < repel_radius * repel_radius and dist_sq > 0.0001:
			var dist := sqrt(dist_sq)
			var push_factor := (1.0 - dist / repel_radius)
			var push_dir := diff / dist
			vel += push_dir * (push_factor * push_factor * 7.5 * delta)

		pos += vel * delta

		# Seamlessly wrap fireflies within the active camera window around Lumi
		var dx := pos.x - focus_pos.x
		var dy := pos.y - focus_pos.y
		if dx > 17.5:
			pos.x -= 35.0
		elif dx < -17.5:
			pos.x += 35.0
		if dy > 10.5:
			pos.y -= 18.5
		elif dy < -8.0:
			pos.y += 18.5
		pos.z = clampf(pos.z, -2.8, 2.5)

		ff["pos"] = pos
		ff["vel"] = vel

		var blink := 0.42 + 0.58 * (0.5 + 0.5 * sin(t * float(ff["blink_spd"]) + ph))
		var sz := float(ff["size"]) * (0.68 + 0.48 * blink)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sz), pos))
		var col: Color = ff["color"]
		col.a = 0.32 + 0.68 * blink
		mm.set_instance_color(i, col)

		if hmm != null:
			var h_scale := float(ff["size"]) * (0.88 + 0.36 * blink) * (1.15 if is_gold else 0.78)
			hmm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * h_scale), pos))
			hmm.set_instance_color(i, col)
			hmm.set_instance_custom_data(i, Color(
				(0.45 + 0.75 * blink) * (1.05 if is_gold else 0.65),
				ph,
				1.0 if is_gold else 0.0,
				1.0
			))

		if is_gold and absf(dx) < 8.5 and absf(dy) < 5.5:
			var w := blink / (1.0 + (dx * dx + dy * dy) * 0.08)
			cluster_sum += pos * w
			cluster_weight += w

	if _firefly_cluster_light != null and cluster_weight > 0.01:
		var target_pos := (cluster_sum / cluster_weight) + Vector3(0.0, 0.2, 0.85)
		_firefly_cluster_light.global_position = _firefly_cluster_light.global_position.lerp(target_pos, minf(1.0, delta * 3.5))


var _nearby_moss_sources: Array[Dictionary] = []
var _last_moss_focus_pos: Vector3 = Vector3(-1e9, -1e9, 0.0)


func _update_suspended_moss(focus_pos: Vector3, delta: float) -> void:
	if _mm_moss == null or _mm_moss.multimesh == null or _suspended_sources.is_empty():
		return
	var mm := _mm_moss.multimesh
	var vis_count := mm.visible_instance_count
	if vis_count < 0:
		vis_count = _moss_particles.size()
	vis_count = mini(vis_count, _moss_particles.size())

	# Cache nearby suspended platforms — refresh only when camera moves > 6 units
	if _nearby_moss_sources.is_empty() or focus_pos.distance_squared_to(_last_moss_focus_pos) >= 36.0:
		_last_moss_focus_pos = focus_pos
		_nearby_moss_sources.clear()
		for src in _suspended_sources:
			var sp: Vector3 = src["pos"]
			if absf(sp.x - focus_pos.x) <= 24.0 and absf(sp.y - focus_pos.y) <= 18.0:
				_nearby_moss_sources.append(src)
		if _nearby_moss_sources.is_empty():
			_nearby_moss_sources.append(_suspended_sources[0])

	var wind := ForestWind.get_wind_vector()
	var n_src := _nearby_moss_sources.size()

	for i in range(vis_count):
		var mp: Dictionary = _moss_particles[i]
		var age: float = float(mp["age"]) + delta
		var life: float = float(mp["life"])

		if age >= life:
			age = fmod(age, life)
			var src: Dictionary = _nearby_moss_sources[_rng.randi_range(0, n_src - 1)]
			var sp: Vector3 = src["pos"]
			var hw: float = float(src["half_w"])
			var hd: float = float(src["half_d"])
			var by: float = float(src["bottom_y"])
			mp["pos"] = Vector3(
				sp.x + _rng.randf_range(-hw, hw),
				by + _rng.randf_range(-0.12, 0.08),
				sp.z + _rng.randf_range(-hd, hd)
			)
			mp["vel"] = Vector3(
				wind.x * _rng.randf_range(0.18, 0.52),
				_rng.randf_range(-0.35, -0.10),
				_rng.randf_range(-0.12, 0.12)
			)
			mp["rot"] = _rng.randf_range(0.0, TAU)
		else:
			var vel: Vector3 = mp["vel"]
			vel.x = lerpf(vel.x, wind.x * 0.45, minf(1.0, delta * 1.4))
			vel.y = maxf(vel.y - 1.15 * delta, -2.6)
			mp["vel"] = vel
			mp["pos"] = (mp["pos"] as Vector3) + vel * delta
			mp["rot"] = float(mp["rot"]) + float(mp["rot_spd"]) * delta

		mp["age"] = age
		var t_norm := clampf(age / maxf(life, 0.1), 0.0, 1.0)
		var fade := smoothstep(0.0, 0.12, t_norm) * (1.0 - smoothstep(0.72, 1.0, t_norm))
		var sc := float(mp["scale"]) * maxf(fade, 0.001)
		var rot: float = float(mp["rot"])
		var basis := Basis.from_euler(Vector3(rot * 0.6, rot, rot * 0.4)).scaled(Vector3.ONE * sc)
		mm.set_instance_transform(i, Transform3D(basis, mp["pos"]))
		var col: Color = mp["color"]
		col.a = fade * 0.88
		mm.set_instance_color(i, col)
