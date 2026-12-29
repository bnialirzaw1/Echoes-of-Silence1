extends Node3D
## Enormous Ancient Memory Tree landmark & Central Chamber controller (Region 07).
## Features:
## - Towering sculpted ancient trunk & canopy boughs with wet mossy bark shading
## - 1,200 GPU-instanced tiny glowing golden & cyan memory motes shimmering in the boughs
## - Three glowing roots (A, B, C) linking the three exploration branches to the tree heart
## - Sealed Central Chamber doors that slowly part with expanding waves of light,
##   falling golden leaves, and an ascending golden updraft into Region 08 once all 3 roots awaken.

signal root_activated(branch_id: String, active_count: int)
signal chamber_opened

const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const BARK_TEX_PATH := "res://assets/textures/mossy_bark.png"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var puzzle_id: String = "puzzle_7"

var _roots_active: Dictionary = {"A": false, "B": false, "C": false}
var _chamber_open: bool = false
var _chamber_open_t: float = 0.0
var _time: float = 0.0

var _memories_mm: MultiMeshInstance3D
var _memory_specs: Array[Dictionary] = []

var _root_vein_mats: Dictionary = {} # branch_id -> Array[StandardMaterial3D]
var _root_pulse_orbs: Dictionary = {} # branch_id -> Dictionary
var _medallion_mats: Array[StandardMaterial3D] = []

var _door_left: Node3D
var _door_right: Node3D
var _chamber_glow_mesh: MeshInstance3D
var _chamber_glow_mat: StandardMaterial3D
var _heart_light: OmniLight3D
var _heart_updraft_area: Area3D
var _heart_updraft_particles: GPUParticles3D
var _chamber_updraft_bodies: Array[Node3D] = []

# Expanding waves of warm golden/cyan light during cinematic
var _light_waves: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("memory_tree_landmark")
	_load_persisted_state()
	_build_ancient_tree_structure()
	_build_glowing_memories_cloud()
	_build_three_glowing_roots()
	_build_central_chamber()
	_build_light_wave_rings()
	_apply_initial_visuals()


func _load_persisted_state() -> void:
	_roots_active["A"] = GameState.is_puzzle_solved("r7_root_a")
	_roots_active["B"] = GameState.is_puzzle_solved("r7_root_b")
	_roots_active["C"] = GameState.is_puzzle_solved("r7_root_c")
	if GameState.is_puzzle_solved(puzzle_id):
		_roots_active["A"] = true
		_roots_active["B"] = true
		_roots_active["C"] = true
		_chamber_open = true
		_chamber_open_t = 1.0


func get_active_root_count() -> int:
	var c := 0
	for k in ["A", "B", "C"]:
		if bool(_roots_active.get(k, false)):
			c += 1
	return c


func is_root_active(branch_id: String) -> bool:
	return bool(_roots_active.get(branch_id, false))


func is_chamber_open() -> bool:
	return _chamber_open


func activate_root(branch_id: String, root_title: String = "") -> void:
	if not _roots_active.has(branch_id) or bool(_roots_active[branch_id]):
		return
	_roots_active[branch_id] = true
	var save_key := "r7_root_" + branch_id.to_lower()
	if not GameState.is_puzzle_solved(save_key):
		GameState.solved_puzzles.append(save_key)
		GameState.save_checkpoint()

	var count := get_active_root_count()
	_update_root_visuals()
	root_activated.emit(branch_id, count)

	# Trigger pulse wave on the central tree
	_spawn_light_wave(Color(1.0, 0.88, 0.48), 16.0, 1.8)
	AudioManager.play_sfx("flower_chime", -2.5, 0.88 + float(count) * 0.14)

	var label := root_title if not root_title.is_empty() else ("Memory Root " + branch_id)
	if count < 3:
		GameState.lore_whisper.emit("%s awakens (%d/3) — golden light flows back toward the Memory Tree's heart." % [label, count])
	else:
		GameState.lore_whisper.emit("All three ancient roots shine as one — the Memory Tree awakens!")
		if not _chamber_open:
			_chamber_open = true
			GameState.memory_tree_cinematic_requested.emit(self)


func trigger_chamber_opening_cinematic() -> void:
	_chamber_open = true
	AudioManager.play_sfx("unlock", -1.5, 0.92)
	# Trigger golden leaf cascade in atmosphere
	for atm in get_tree().get_nodes_in_group("memory_tree_atmosphere"):
		if is_instance_valid(atm) and atm.has_method("trigger_golden_leaf_shower"):
			atm.call("trigger_golden_leaf_shower", global_position + Vector3(0.0, 10.0, 0.0))
	# Launch 3 staggered expanding waves of warm gold & pale cyan light
	_spawn_light_wave(Color(1.0, 0.86, 0.42), 42.0, 3.2)
	_launch_delayed_waves()


func _launch_delayed_waves() -> void:
	await get_tree().create_timer(0.85).timeout
	if not is_inside_tree():
		return
	_spawn_light_wave(Color(0.45, 0.96, 0.98), 46.0, 3.4)
	AudioManager.play_sfx("flower_chime", -2.0, 1.12)
	await get_tree().create_timer(0.95).timeout
	if not is_inside_tree():
		return
	_spawn_light_wave(Color(1.0, 0.92, 0.56), 52.0, 3.8)
	AudioManager.play_sfx("sanctuary", -2.0, 1.05)


func finalize_chamber_open() -> void:
	_chamber_open = true
	_chamber_open_t = 1.0
	_apply_chamber_door_progress(1.0)
	if not GameState.is_puzzle_solved(puzzle_id):
		GameState.mark_puzzle_solved(puzzle_id, "The Memory Tree Chamber")
	chamber_opened.emit()


func _make_bark_material() -> Material:
	var sm := BarkMaterialHelper.create_bark_material({
		"is_hero_tree": true,
		"albedo_tint": Color(0.84, 0.78, 0.68),
		"triplanar_scale": 0.14,
		"normal_strength": 0.30,
		"detail_normal_strength": 0.14,
		"base_roughness": 0.92,
		"wetness": 0.08,
		"moss_amount": 0.42,
		"displacement_strength": 0.12,
		"ao_strength": 0.84,
		"gold_rim_strength": 0.18,
		"cyan_bounce_strength": 0.10,
	})
	if sm != null:
		return sm
	var std := StandardMaterial3D.new()
	std.albedo_color = Color(0.24, 0.20, 0.16)
	std.metallic = 0.0
	std.roughness = 0.92
	std.metallic_specular = 0.06
	return std


func _apply_bark_recursive(node: Node, mat: Material) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_apply_bark_recursive(child, mat)


func _build_ancient_tree_structure() -> void:
	var bark_mat := _make_bark_material()

	var structure := Node3D.new()
	structure.name = "TreeTrunkAndBoughs"
	add_child(structure)

	# 1. Colossal sculpted organic ancient Memory Tree (irregular gnarled trunk, fluted ridges,
	#    sprawling buttress roots, sweeping asymmetric boughs, broken ancient snags & bark cavities)
	const MEMORY_TREE_GLB := "res://assets/models/memory_tree_trunk.glb"
	if ResourceLoader.exists(MEMORY_TREE_GLB):
		var ps: PackedScene = load(MEMORY_TREE_GLB)
		if ps != null:
			var sculpted := ps.instantiate() as Node3D
			if sculpted != null:
				sculpted.name = "SculptedMemoryTree"
				structure.add_child(sculpted)
				_apply_bark_recursive(sculpted, bark_mat)

	# 2. Colossal hierarchical ancient boughs & dense multilayered SSS canopy foliage (Section 03)
	var mem_canopy := OrganicTreeCanopy.new()
	mem_canopy.name = "MemoryTreeOrganicCanopy"
	mem_canopy.tree_archetype = "memory_tree"
	mem_canopy.tree_seed = 707031
	mem_canopy.is_hero_tree = true
	mem_canopy.bark_tint = Color(0.84, 0.78, 0.68)
	mem_canopy.foliage_tint = Color(1.08, 1.05, 0.84)
	mem_canopy.sun_exposure_boost = 1.18
	mem_canopy.visibility_range_max = 0.0
	structure.add_child(mem_canopy)


func _build_glowing_memories_cloud() -> void:
	# 1,200 GPU-instanced tiny glowing golden & pale-cyan memories nestled within
	# the ancient Memory Tree's trunk hollows, sweeping boughs, and vast canopy.
	var count := 1200
	var rng := RandomNumberGenerator.new()
	rng.seed = 707707

	var sp := SphereMesh.new()
	sp.radius = 0.24
	sp.height = 0.48
	sp.radial_segments = 6
	sp.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.88, 0.56)
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sp
	mm.instance_count = count

	_memories_mm = MultiMeshInstance3D.new()
	_memories_mm.name = "ThousandsOfMemories"
	_memories_mm.multimesh = mm
	_memories_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_memories_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_memories_mm.extra_cull_margin = 48.0
	add_child(_memories_mm)

	_memory_specs.clear()
	for i in range(count):
		var pos: Vector3
		var zone := rng.randf()
		if zone < 0.56:
			# Vast arching canopy dome
			var ang := rng.randf_range(0.0, TAU)
			var rad := sqrt(rng.randf())
			pos = Vector3(
				cos(ang) * rad * 46.0,
				32.0 + sin(ang) * rad * 15.0 + rng.randf_range(-3.0, 5.0),
				rng.randf_range(-3.6, -1.2)
			)
		elif zone < 0.86:
			# Along the enormous trunk and central boughs (cleanly visible in front of the bark!)
			pos = Vector3(
				rng.randf_range(-11.5, 11.5),
				rng.randf_range(0.5, 34.0),
				rng.randf_range(-2.6, -1.1)
			)
		else:
			# Deep roots & hanging memory garlands
			pos = Vector3(
				rng.randf_range(-24.0, 24.0),
				rng.randf_range(-10.0, 12.0),
				rng.randf_range(-2.8, -1.2)
			)

		var col: Color
		var cpick := rng.randf()
		if cpick < 0.52:
			col = Color(1.0, 0.88, 0.44, rng.randf_range(0.75, 1.0)) # Warm golden memory
		elif cpick < 0.82:
			col = Color(0.46, 0.96, 1.0, rng.randf_range(0.70, 0.95)) # Pale cyan spirit memory
		else:
			col = Color(1.0, 0.96, 0.82, rng.randf_range(0.80, 1.0)) # Pearl starlight memory

		var base_sz := rng.randf_range(0.28, 0.82)
		mm.set_instance_color(i, col)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * base_sz), pos))

		# Store subset of 180 hero motes for gentle per-frame twinkle/bobbing (low CPU cost in WebAssembly)
		if i < 180:
			_memory_specs.append({
				"idx": i,
				"pos": pos,
				"size": base_sz,
				"phase": rng.randf_range(0.0, TAU),
				"spd": rng.randf_range(0.9, 2.2),
			})


func _build_three_glowing_roots() -> void:
	# Three sculpted glowing root paths leading from the 3 branches into the Central Chamber heart (0, 2.5, -1.6)
	var branch_paths := {
		"A": [
			Vector3(-48.0, 22.5, -1.6),
			Vector3(-34.0, 17.0, -2.0),
			Vector3(-20.0, 10.5, -2.2),
			Vector3(-9.5, 5.2, -2.0),
			Vector3(-3.0, 3.2, -1.8),
		],
		"B": [
			Vector3(44.0, 15.0, -1.6),
			Vector3(31.0, 11.5, -2.0),
			Vector3(19.0, 7.5, -2.2),
			Vector3(9.5, 4.5, -2.0),
			Vector3(3.0, 3.2, -1.8),
		],
		"C": [
			Vector3(28.0, -8.0, -1.6),
			Vector3(16.0, -9.2, -2.0),
			Vector3(6.5, -6.2, -2.1),
			Vector3(2.2, -1.8, -1.9),
			Vector3(0.0, 1.6, -1.8),
		],
	}

	var roots_holder := Node3D.new()
	roots_holder.name = "GlowingRoots"
	add_child(roots_holder)

	var bark_mat := BarkMaterialHelper.create_root_material({
		"is_hero_tree": true,
		"albedo_tint": Color(0.76, 0.72, 0.64),
		"triplanar_scale": 0.20,
		"moss_amount": 0.48,
		"wetness": 0.45,
		"gold_rim_strength": 0.66,
	})

	for bid in ["A", "B", "C"]:
		var pts: Array = branch_paths[bid]
		var mats: Array[StandardMaterial3D] = []
		var total_segs := pts.size() - 1
		for i in range(total_segs):
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[i + 1]
			# Subdivide each span into 3 organic undulating segments that flare thicker toward the trunk
			var sub_steps := 3
			for s in range(sub_steps):
				var f0 := float(s) / float(sub_steps)
				var f1 := float(s + 1) / float(sub_steps)
				var g0 := (float(i) + f0) / float(total_segs)
				var g1 := (float(i) + f1) / float(total_segs)
				var sp0 := p0.lerp(p1, f0) + Vector3(0.0, sin(g0 * PI * 3.0) * 0.42, cos(g0 * PI * 2.5) * 0.28)
				var sp1 := p0.lerp(p1, f1) + Vector3(0.0, sin(g1 * PI * 3.0) * 0.42, cos(g1 * PI * 2.5) * 0.28)
				var mid := (sp0 + sp1) * 0.5
				var seg_vec := sp1 - sp0
				var seg_len := seg_vec.length()
				var up_dir := seg_vec.normalized()
				var angle_z := atan2(up_dir.y, up_dir.x) - PI * 0.5

				# Thick gnarled outer bark root (flares smoothly from 0.28 at outer tip to 0.92 at trunk heart!)
				var r0 := lerpf(0.28, 0.92, g0 * g0)
				var r1 := lerpf(0.28, 0.92, g1 * g1)
				if bark_mat != null:
					var bark_mi := MeshInstance3D.new()
					var bcm := CylinderMesh.new()
					bcm.bottom_radius = r0
					bcm.top_radius = r1
					bcm.height = seg_len + 0.35
					bcm.radial_segments = 9
					bark_mi.mesh = bcm
					bark_mi.material_override = bark_mat
					bark_mi.position = mid + Vector3(0.0, 0.0, -0.18)
					bark_mi.rotation.z = angle_z
					bark_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					roots_holder.add_child(bark_mi)

				# Luminous sap vein running organically along the front ridge of the root
				var mi := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.bottom_radius = r0 * 0.44
				cm.top_radius = r1 * 0.44
				cm.height = seg_len + 0.24
				cm.radial_segments = 8
				mi.mesh = cm

				var rmat := StandardMaterial3D.new()
				rmat.albedo_color = Color(0.24, 0.32, 0.28)
				rmat.emission_enabled = true
				rmat.emission = Color(0.26, 0.42, 0.38)
				rmat.emission_energy_multiplier = 0.35
				rmat.roughness = 0.55
				mi.material_override = rmat
				mi.position = mid + Vector3(0.0, 0.0, 0.16)
				mi.rotation.z = angle_z
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				roots_holder.add_child(mi)
				mats.append(rmat)

		_root_vein_mats[bid] = mats

		# Traveling luminous pulse orb that glides along the root into the trunk when active
		var orb := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.48
		om.height = 0.96
		om.radial_segments = 10
		om.rings = 6
		orb.mesh = om
		var omat := StandardMaterial3D.new()
		omat.albedo_color = Color(1.0, 0.95, 0.72)
		omat.emission_enabled = true
		omat.emission = Color(1.0, 0.86, 0.42)
		omat.emission_energy_multiplier = 3.2
		omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		orb.material_override = omat
		orb.visible = false
		roots_holder.add_child(orb)
		_root_pulse_orbs[bid] = {
			"node": orb,
			"points": pts,
			"t": 0.0,
		}


func _build_central_chamber() -> void:
	var chamber := Node3D.new()
	chamber.name = "CentralChamber"
	chamber.position = Vector3(0.0, 0.0, -1.6)
	add_child(chamber)

	var bark_mat := _make_bark_material()

	# Archway frame carved into the ancient trunk
	var arch_l := MeshInstance3D.new()
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.85
	pillar.bottom_radius = 1.15
	pillar.height = 8.4
	pillar.radial_segments = 10
	arch_l.mesh = pillar
	arch_l.material_override = bark_mat
	arch_l.position = Vector3(-3.2, 4.2, 0.0)
	chamber.add_child(arch_l)

	var arch_r := MeshInstance3D.new()
	arch_r.mesh = pillar
	arch_r.material_override = bark_mat
	arch_r.position = Vector3(3.2, 4.2, 0.0)
	chamber.add_child(arch_r)

	var arch_top := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.65
	torus.outer_radius = 3.65
	torus.rings = 20
	torus.ring_segments = 10
	arch_top.mesh = torus
	arch_top.material_override = bark_mat
	arch_top.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arch_top.position = Vector3(0.0, 7.2, 0.0)
	chamber.add_child(arch_top)

	# 3 Root Seal Medallions crowning the Central Chamber Arch (shows 0/3 .. 3/3 progress)
	_medallion_mats.clear()
	var med_positions := [
		Vector3(-2.1, 9.2, 0.9),
		Vector3(0.0, 10.2, 0.9),
		Vector3(2.1, 9.2, 0.9),
	]
	for i in range(3):
		var med := MeshInstance3D.new()
		var msp := SphereMesh.new()
		msp.radius = 0.44
		msp.height = 0.88
		msp.radial_segments = 12
		msp.rings = 8
		med.mesh = msp
		med.position = med_positions[i]
		var mmat := StandardMaterial3D.new()
		mmat.albedo_color = Color(0.24, 0.34, 0.36)
		mmat.emission_enabled = true
		mmat.emission = Color(0.28, 0.44, 0.46)
		mmat.emission_energy_multiplier = 0.55
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		med.material_override = mmat
		chamber.add_child(med)
		_medallion_mats.append(mmat)

	# Radiant golden-cyan inner chamber portal glow (revealed as doors part)
	_chamber_glow_mesh = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(5.4, 7.6)
	_chamber_glow_mesh.mesh = qm
	_chamber_glow_mesh.position = Vector3(0.0, 4.0, -0.45)
	_chamber_glow_mat = StandardMaterial3D.new()
	_chamber_glow_mat.albedo_color = Color(1.0, 0.92, 0.62, 0.25)
	_chamber_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_chamber_glow_mat.emission_enabled = true
	_chamber_glow_mat.emission = Color(1.0, 0.86, 0.44)
	_chamber_glow_mat.emission_energy_multiplier = 0.8
	_chamber_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_chamber_glow_mesh.material_override = _chamber_glow_mat
	chamber.add_child(_chamber_glow_mesh)

	# Parting ancient root doors (Left & Right halves)
	_door_left = Node3D.new()
	_door_left.name = "ChamberDoorLeft"
	_door_left.position = Vector3(-1.35, 3.8, 0.15)
	chamber.add_child(_door_left)

	_door_right = Node3D.new()
	_door_right.name = "ChamberDoorRight"
	_door_right.position = Vector3(1.35, 3.8, 0.15)
	chamber.add_child(_door_right)

	var door_box := BoxMesh.new()
	door_box.size = Vector2(2.65, 7.4).x * Vector3(1.0, 0.0, 0.0) + Vector3(0.0, 7.4, 0.72)
	var dl_mesh := MeshInstance3D.new()
	dl_mesh.mesh = door_box
	dl_mesh.material_override = bark_mat
	_door_left.add_child(dl_mesh)

	var dr_mesh := MeshInstance3D.new()
	dr_mesh.mesh = door_box
	dr_mesh.material_override = bark_mat
	_door_right.add_child(dr_mesh)

	# Heart OmniLight3D
	_heart_light = OmniLight3D.new()
	_heart_light.light_color = Color(1.0, 0.88, 0.52)
	_heart_light.light_energy = 1.2
	_heart_light.omni_range = 18.0
	_heart_light.omni_attenuation = 1.3
	_heart_light.light_cull_mask = 1
	_heart_light.position = Vector3(0.0, 5.0, 1.8)
	chamber.add_child(_heart_light)

	# Radiant Golden Chamber Updraft (activates once the Central Chamber opens,
	# lifting Lumi effortlessly up through the luminous heart to the golden canopy bridge at y = 49.0!)
	_heart_updraft_area = Area3D.new()
	_heart_updraft_area.name = "ChamberGoldenUpdraft"
	_heart_updraft_area.position = Vector3(0.0, 19.0, 1.6)
	var ucs := CollisionShape3D.new()
	var ubox := BoxShape3D.new()
	ubox.size = Vector3(6.2, 38.0, 4.0)
	ucs.shape = ubox
	_heart_updraft_area.add_child(ucs)
	_heart_updraft_area.body_entered.connect(_on_updraft_body_entered)
	_heart_updraft_area.body_exited.connect(_on_updraft_body_exited)
	chamber.add_child(_heart_updraft_area)

	_heart_updraft_particles = GPUParticles3D.new()
	_heart_updraft_particles.amount = 65
	_heart_updraft_particles.lifetime = 3.2
	_heart_updraft_particles.emitting = false
	_heart_updraft_particles.position = Vector3(0.0, 2.0, 1.2)
	_heart_updraft_particles.visibility_aabb = AABB(Vector3(-5, -2, -4), Vector3(10, 40, 8))
	var upm := ParticleProcessMaterial.new()
	upm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	upm.emission_box_extents = Vector3(2.4, 1.5, 1.2)
	upm.direction = Vector3(0.0, 1.0, 0.0)
	upm.spread = 8.0
	upm.initial_velocity_min = 9.5
	upm.initial_velocity_max = 13.5
	upm.gravity = Vector3(0.0, 0.5, 0.0)
	upm.scale_min = 0.06
	upm.scale_max = 0.16
	upm.color = Color(1.0, 0.92, 0.56, 0.90)
	_heart_updraft_particles.process_material = upm
	var usp := SphereMesh.new()
	usp.radius = 0.35
	usp.height = 0.70
	usp.radial_segments = 6
	usp.rings = 4
	var umat := StandardMaterial3D.new()
	umat.albedo_color = Color(1.0, 0.95, 0.72, 0.88)
	umat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	umat.emission_enabled = true
	umat.emission = Color(1.0, 0.86, 0.44)
	umat.emission_energy_multiplier = 2.8
	umat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	usp.material = umat
	_heart_updraft_particles.draw_pass_1 = usp
	chamber.add_child(_heart_updraft_particles)


func _build_light_wave_rings() -> void:
	# Pool of 4 reusable expanding volumetric light-wave rings
	for i in range(4):
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.88
		tm.outer_radius = 1.0
		tm.rings = 32
		tm.ring_segments = 10
		mi.mesh = tm
		mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		mi.position = Vector3(0.0, 4.5, 0.6)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.88, 0.48, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.86, 0.44)
		mat.emission_energy_multiplier = 3.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_light_waves.append({
			"node": mi,
			"mat": mat,
			"active": false,
			"t": 0.0,
			"duration": 2.5,
			"max_scale": 32.0,
		})


func _spawn_light_wave(color: Color, max_scale: float, duration: float) -> void:
	for w in _light_waves:
		if not bool(w["active"]):
			w["active"] = true
			w["t"] = 0.0
			w["duration"] = duration
			w["max_scale"] = max_scale
			var mat: StandardMaterial3D = w["mat"]
			mat.albedo_color = Color(color.r, color.g, color.b, 0.82)
			mat.emission = color
			var node: MeshInstance3D = w["node"]
			node.visible = true
			node.scale = Vector3.ONE * 1.2
			return


func _apply_initial_visuals() -> void:
	_update_root_visuals()
	_apply_chamber_door_progress(_chamber_open_t)


func _update_root_visuals() -> void:
	var branch_colors := {
		"A": Color(0.45, 0.96, 1.0),
		"B": Color(1.0, 0.88, 0.44),
		"C": Color(0.68, 0.94, 0.78),
	}
	var order := ["A", "B", "C"]
	for idx in range(order.size()):
		var bid: String = order[idx]
		var active := bool(_roots_active.get(bid, false))
		var col: Color = branch_colors[bid]
		if _root_vein_mats.has(bid):
			var mats: Array = _root_vein_mats[bid]
			for m in mats:
				var rmat := m as StandardMaterial3D
				rmat.albedo_color = col.lerp(Color.WHITE, 0.25) if active else Color(0.24, 0.32, 0.28)
				rmat.emission = col if active else Color(0.24, 0.38, 0.34)
				rmat.emission_energy_multiplier = 2.45 if active else 0.32
		if _root_pulse_orbs.has(bid):
			var orb_info: Dictionary = _root_pulse_orbs[bid]
			var orb_node: MeshInstance3D = orb_info["node"]
			orb_node.visible = active
		if idx < _medallion_mats.size():
			var mmat: StandardMaterial3D = _medallion_mats[idx]
			mmat.albedo_color = Color(1.0, 0.94, 0.68) if active else Color(0.24, 0.34, 0.36)
			mmat.emission = Color(1.0, 0.86, 0.42) if active else Color(0.28, 0.44, 0.46)
			mmat.emission_energy_multiplier = 3.2 if active else 0.55


func _apply_chamber_door_progress(t: float) -> void:
	var ease_t := t * t * (3.0 - 2.0 * t)
	if _door_left != null:
		_door_left.position.x = lerpf(-1.35, -4.15, ease_t)
	if _door_right != null:
		_door_right.position.x = lerpf(1.35, 4.15, ease_t)
	if _chamber_glow_mat != null:
		_chamber_glow_mat.albedo_color.a = lerpf(0.18, 0.88, ease_t)
		_chamber_glow_mat.emission_energy_multiplier = lerpf(0.75, 3.1, ease_t)
	if _heart_light != null:
		_heart_light.light_energy = lerpf(1.15, 2.85, ease_t)
	if _heart_updraft_particles != null:
		_heart_updraft_particles.emitting = ease_t > 0.35


func _on_updraft_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body not in _chamber_updraft_bodies:
		_chamber_updraft_bodies.append(body)
		if _chamber_open_t > 0.35 and body.has_method("set_updraft"):
			body.call("set_updraft", 36.0)


func _on_updraft_body_exited(body: Node3D) -> void:
	if body in _chamber_updraft_bodies:
		_chamber_updraft_bodies.erase(body)
		if body.has_method("set_updraft"):
			body.call("set_updraft", 0.0)


func _process(delta: float) -> void:
	_time += delta

	# Smoothly open the Central Chamber doors once all three roots are active
	if _chamber_open and _chamber_open_t < 1.0:
		_chamber_open_t = minf(1.0, _chamber_open_t + delta * 0.28)
		_apply_chamber_door_progress(_chamber_open_t)
		if _chamber_open_t > 0.35:
			for b in _chamber_updraft_bodies:
				if is_instance_valid(b) and b.has_method("set_updraft"):
					b.call("set_updraft", 36.0)

	# Animate traveling light pulses along active roots toward the central heart
	for bid in ["A", "B", "C"]:
		if not bool(_roots_active.get(bid, false)):
			continue
		var info: Dictionary = _root_pulse_orbs[bid]
		var pts: Array = info["points"]
		var t: float = fmod(float(info["t"]) + delta * 0.42, 1.0)
		info["t"] = t
		var seg_f := t * float(pts.size() - 1)
		var seg_i := mini(int(seg_f), pts.size() - 2)
		var local_t := seg_f - float(seg_i)
		var p0: Vector3 = pts[seg_i]
		var p1: Vector3 = pts[seg_i + 1]
		var orb: MeshInstance3D = info["node"]
		orb.position = p0.lerp(p1, local_t)

	# Animate hero memory motes twinkling gently
	if _memories_mm != null and _memories_mm.multimesh != null:
		var mm := _memories_mm.multimesh
		for spec in _memory_specs:
			var idx: int = int(spec["idx"])
			var base_pos: Vector3 = spec["pos"]
			var ph: float = float(spec["phase"])
			var spd: float = float(spec["spd"])
			var sz := float(spec["size"]) * (0.78 + 0.32 * sin(_time * spd + ph))
			var p := base_pos + Vector3(sin(_time * 0.55 + ph) * 0.22, cos(_time * 0.7 + ph) * 0.28, 0.0)
			mm.set_instance_transform(idx, Transform3D(Basis.from_scale(Vector3.ONE * sz), p))

	# Animate expanding golden/cyan light waves
	for w in _light_waves:
		if not bool(w["active"]):
			continue
		w["t"] = float(w["t"]) + delta
		var frac := float(w["t"]) / maxf(float(w["duration"]), 0.1)
		var node: MeshInstance3D = w["node"]
		var mat: StandardMaterial3D = w["mat"]
		if frac >= 1.0:
			w["active"] = false
			node.visible = false
		else:
			var ease_out := 1.0 - pow(1.0 - frac, 2.2)
			var s := lerpf(1.2, float(w["max_scale"]), ease_out)
			node.scale = Vector3.ONE * s
			mat.albedo_color.a = clampf((1.0 - frac) * 0.78, 0.0, 0.78)
			mat.emission_energy_multiplier = lerpf(3.4, 0.4, frac)
