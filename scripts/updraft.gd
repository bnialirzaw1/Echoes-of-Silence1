extends Area3D
## Gentle luminous forest updraft column that lifts Lumi gracefully (strongest while gliding).

@export var column_height: float = 12.0
@export var column_width: float = 3.2
@export var lift_strength: float = 28.0
@export var puzzle_id: String = ""
@export var active_by_default: bool = true
@export var required_crystals: int = 1

var _is_active: bool = true
var _particles: GPUParticles3D
var _player_inside: Node3D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_is_active = active_by_default
	if not puzzle_id.is_empty():
		add_to_group("puzzle_listener_" + puzzle_id)
		if GameState.is_puzzle_solved(puzzle_id):
			_is_active = true
	_build_visual()
	_apply_active_visual()


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(column_width, column_height, 3.0)
	cs.shape = box
	cs.position = Vector3(0.0, column_height * 0.5, 0.0)
	add_child(cs)

	var gp := GPUParticles3D.new()
	gp.amount = 30
	gp.lifetime = 1.8
	gp.position = Vector3(0.0, 0.4, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(column_width * 0.42, 0.4, 0.6)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 8.0
	pm.initial_velocity_min = column_height * 0.45
	pm.initial_velocity_max = column_height * 0.68
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.05
	pm.scale_max = 0.14
	pm.color = Color(0.52, 0.98, 0.92, 0.72)
	gp.process_material = pm

	var ribbon := CylinderMesh.new()
	ribbon.top_radius = 0.06
	ribbon.bottom_radius = 0.02
	ribbon.height = 1.6
	ribbon.radial_segments = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.98, 0.92, 0.48)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.96, 0.90)
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ribbon.material = mat
	gp.draw_pass_1 = ribbon
	add_child(gp)
	_particles = gp


func evaluate_puzzle() -> void:
	if puzzle_id.is_empty():
		return
	var crystals := get_tree().get_nodes_in_group("puzzle_" + puzzle_id)
	var lit_count := 0
	for c in crystals:
		if is_instance_valid(c) and bool(c.get("is_active")):
			lit_count += 1
	var should_be_active := (lit_count >= required_crystals) or GameState.is_puzzle_solved(puzzle_id)
	if should_be_active != _is_active:
		_is_active = should_be_active
		_apply_active_visual()
		if _is_active and not GameState.is_puzzle_solved(puzzle_id):
			GameState.mark_puzzle_solved(puzzle_id, "Canopy Wind-Chime Currents")
		if _player_inside != null and is_instance_valid(_player_inside) and _player_inside.has_method("set_updraft"):
			_player_inside.set_updraft(lift_strength if _is_active else 0.0)


func _apply_active_visual() -> void:
	if _particles != null:
		_particles.emitting = _is_active


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = body
		if _is_active and body.has_method("set_updraft"):
			body.set_updraft(lift_strength)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		if _player_inside == body:
			_player_inside = null
		if body.has_method("set_updraft"):
			body.set_updraft(0.0)
