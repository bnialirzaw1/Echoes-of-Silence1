extends Area3D
## Interactive Memory Root Shrine placed at the climax of each Memory Tree branch (A, B, C).
## Awakens its corresponding glowing root on the Memory Tree via Interact [E] or Light Burst [X/Shift],
## or programmatically when a branch's puzzle or guardian encounter is completed.

const CRYSTAL_MODEL_PATH := "res://assets/models/magic_crystal.glb"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var branch_id: String = "A" # "A", "B", or "C"
@export var root_title: String = "Root of Wind & Memory"
@export var root_color: Color = Color(0.45, 0.96, 1.0)
@export var locked_until_signal: bool = false

var is_awakened: bool = false
var _player_inside: bool = false
var _time: float = 0.0
var _crystal_root: Node3D
var _core_mat: StandardMaterial3D
var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _light: OmniLight3D
var _burst_particles: GPUParticles3D


func _ready() -> void:
	add_to_group("memory_root_nodes")
	add_to_group("resonance_crystals")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_visual()
	if GameState.is_puzzle_solved("r7_root_" + branch_id.to_lower()) or GameState.is_puzzle_solved("puzzle_7"):
		is_awakened = true
		_apply_awakened_visual()


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.4
	cs.shape = sp
	cs.position = Vector3(0.0, 1.2, 0.0)
	add_child(cs)

	# Root pedestal
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 1.05
	cyl.height = 0.42
	cyl.radial_segments = 12
	ped.mesh = cyl
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.16, 0.26, 0.22)
	pmat.roughness = 0.68
	ped.material_override = pmat
	ped.position = Vector3(0.0, 0.20, 0.0)
	add_child(ped)

	# Translucent memory crystal heart
	_crystal_root = Node3D.new()
	_crystal_root.position = Vector3(0.0, 1.35, 0.0)
	add_child(_crystal_root)

	if ResourceLoader.exists(CRYSTAL_MODEL_PATH):
		var sc: PackedScene = load(CRYSTAL_MODEL_PATH)
		if sc != null:
			var inst := sc.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * 1.15
				_crystal_root.add_child(inst)

	var core := MeshInstance3D.new()
	var csp := SphereMesh.new()
	csp.radius = 0.34
	csp.height = 0.68
	csp.radial_segments = 12
	csp.rings = 8
	core.mesh = csp
	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = root_color.lerp(Color.WHITE, 0.3)
	_core_mat.emission_enabled = true
	_core_mat.emission = root_color
	_core_mat.emission_energy_multiplier = 1.2
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = _core_mat
	_crystal_root.add_child(core)

	# Orbiting halo ring
	_ring_mesh = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 0.88
	tm.rings = 24
	tm.ring_segments = 8
	_ring_mesh.mesh = tm
	_ring_mesh.position = Vector3(0.0, 1.35, 0.0)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(root_color.r, root_color.g, root_color.b, 0.65)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.emission_enabled = true
	_ring_mat.emission = root_color
	_ring_mat.emission_energy_multiplier = 1.4
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mesh.material_override = _ring_mat
	add_child(_ring_mesh)

	_light = OmniLight3D.new()
	_light.light_color = root_color
	_light.light_energy = 0.95
	_light.omni_range = 8.5
	_light.omni_attenuation = 1.4
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 1.5, 0.8)
	add_child(_light)

	_burst_particles = GPUParticles3D.new()
	_burst_particles.amount = 36
	_burst_particles.lifetime = 2.0
	_burst_particles.one_shot = true
	_burst_particles.explosiveness = 0.82
	_burst_particles.emitting = false
	_burst_particles.position = Vector3(0.0, 1.35, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.45
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 85.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.2
	pm.gravity = Vector3(0.0, 0.3, 0.0)
	pm.scale_min = 0.05
	pm.scale_max = 0.13
	pm.color = Color(1.0, 0.90, 0.50, 0.95)
	_burst_particles.process_material = pm
	var psp := SphereMesh.new()
	psp.radius = 0.36
	psp.height = 0.72
	psp.radial_segments = 6
	psp.rings = 4
	var bsmat := StandardMaterial3D.new()
	bsmat.albedo_color = Color(1.0, 0.96, 0.78, 0.92)
	bsmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bsmat.emission_enabled = true
	bsmat.emission = Color(1.0, 0.86, 0.44)
	bsmat.emission_energy_multiplier = 2.8
	bsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	psp.material = bsmat
	_burst_particles.draw_pass_1 = psp
	add_child(_burst_particles)


func on_light_burst_hit() -> void:
	if locked_until_signal or is_awakened:
		return
	awaken_root()


func unlock_and_awaken() -> void:
	locked_until_signal = false
	awaken_root()


func awaken_root() -> void:
	if is_awakened:
		return
	is_awakened = true
	_apply_awakened_visual()
	if _burst_particles != null:
		_burst_particles.restart()
		_burst_particles.emitting = true
	for tree in get_tree().get_nodes_in_group("memory_tree_landmark"):
		if is_instance_valid(tree) and tree.has_method("activate_root"):
			tree.call("activate_root", branch_id, root_title)


func _apply_awakened_visual() -> void:
	var gold := Color(1.0, 0.88, 0.44)
	if _core_mat != null:
		_core_mat.albedo_color = Color(1.0, 0.96, 0.80)
		_core_mat.emission = gold
		_core_mat.emission_energy_multiplier = 3.2
	if _ring_mat != null:
		_ring_mat.emission = gold
		_ring_mat.emission_energy_multiplier = 2.8
	if _light != null:
		_light.light_color = gold
		_light.light_energy = 2.4


func _process(delta: float) -> void:
	_time += delta
	if _crystal_root != null:
		_crystal_root.position.y = 1.35 + sin(_time * 2.2) * 0.14
		_crystal_root.rotation.y = _time * (1.4 if is_awakened else 0.55)
	if _ring_mesh != null:
		_ring_mesh.rotation.x = _time * (1.8 if is_awakened else 0.7)
		_ring_mesh.rotation.y = _time * (1.1 if is_awakened else 0.45)

	if _player_inside and not is_awakened and not locked_until_signal:
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("move_up"):
			awaken_root()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		if not is_awakened and not locked_until_signal and body.has_signal("interact_prompt_changed"):
			var touch := DisplayServer.is_touchscreen_available()
			var txt := "Tap Grab or Burst to awaken " + root_title if touch else "[E] or [X] Awaken " + root_title
			body.emit_signal("interact_prompt_changed", txt)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		if body.has_signal("interact_prompt_changed"):
			body.emit_signal("interact_prompt_changed", "")
