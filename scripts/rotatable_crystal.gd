extends Area3D
## Rotatable Spiritual Light Prism Crystal (Region 06).
## Lumi can rotate the crystal in 45-degree increments via E / Up / Light Burst
## to redirect beams of spiritual light toward ancient symbols.
## When is_emitter = true, serves as the fixed beam source crystal.

signal rotated(crystal: Node3D)

const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var puzzle_id: String = "puzzle_6"
@export var is_emitter: bool = false
## 0=Right(0°), 1=Up-Right(45°), 2=Up(90°), 3=Up-Left(135°),
## 4=Left(180°), 5=Down-Left(225°), 6=Down(270°), 7=Down-Right(315°)
@export_range(0, 7) var angle_index: int = 0
@export var locked_when_solved: bool = false

var is_receiving_beam: bool = false
var _player_inside: bool = false
var _lumi: Node3D = null
var _visual_angle_rad: float = 0.0
var _time: float = 0.0

var _pivot: Node3D
var _crystal_mat: ShaderMaterial
var _pointer_mat: StandardMaterial3D
var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("crystal_puzzle_" + puzzle_id)
	add_to_group("rotatable_crystals")
	if not is_emitter:
		add_to_group("resonance_crystals")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_visual_angle_rad = get_beam_angle_rad()
	_build_visual()
	_update_lighting()


func get_beam_angle_rad() -> float:
	return float(posmod(angle_index, 8)) * (PI * 0.25)


func get_beam_direction() -> Vector2:
	var a := get_beam_angle_rad()
	return Vector2(cos(a), sin(a)).normalized()


func get_core_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.2, 0.0)


func set_beam_receiving(receiving: bool) -> void:
	var active := receiving or is_emitter
	if is_receiving_beam == active:
		return
	is_receiving_beam = active
	_update_lighting()


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.75
	cs.shape = sp
	cs.position = Vector3(0.0, 1.1, 0.0)
	add_child(cs)

	# Carved crystal-veined stone pedestal
	var base := MeshInstance3D.new()
	var base_cyl := CylinderMesh.new()
	base_cyl.top_radius = 0.42
	base_cyl.bottom_radius = 0.62
	base_cyl.height = 0.56
	base_cyl.radial_segments = 8
	base.mesh = base_cyl
	base.position = Vector3(0.0, 0.28, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.16, 0.30)
	bmat.roughness = 0.42
	bmat.metallic = 0.18
	bmat.emission_enabled = true
	bmat.emission = Color(0.24, 0.48, 0.62)
	bmat.emission_energy_multiplier = 0.35
	base.material_override = bmat
	add_child(base)

	# Rotating prism assembly centered at y = 1.2
	_pivot = Node3D.new()
	_pivot.name = "PrismPivot"
	_pivot.position = Vector3(0.0, 1.2, 0.0)
	_pivot.rotation.z = _visual_angle_rad
	add_child(_pivot)

	# Glass-like crystal prism shader
	if ResourceLoader.exists(GLASS_SHADER_PATH):
		_crystal_mat = ShaderMaterial.new()
		_crystal_mat.shader = load(GLASS_SHADER_PATH)
		_crystal_mat.set_shader_parameter("body_tint", Color(0.55, 0.95, 1.0) if is_emitter else Color(0.76, 0.68, 1.0))
		_crystal_mat.set_shader_parameter("transmission_color", Color(0.35, 0.96, 1.0))
		_crystal_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.56))
		_crystal_mat.set_shader_parameter("refraction_strength", 0.036)
		_crystal_mat.set_shader_parameter("fresnel_strength", 1.25)
		_crystal_mat.set_shader_parameter("iridescence_strength", 0.85)
		_crystal_mat.set_shader_parameter("core_glow_energy", 1.45 if is_emitter else 0.72)
		_crystal_mat.set_shader_parameter("base_alpha", 0.86)
		_crystal_mat.set_shader_parameter("roughness_val", 0.04)
		_crystal_mat.set_shader_parameter("gold_fresnel_mix", 0.48)
		_crystal_mat.set_shader_parameter("sunbeam_sparkle_strength", 0.45)

	# Elongated crystal diamond aligned along +X (direction of outgoing beam)
	var core := MeshInstance3D.new()
	var core_cyl := CylinderMesh.new()
	core_cyl.top_radius = 0.10
	core_cyl.bottom_radius = 0.34
	core_cyl.height = 0.96
	core_cyl.radial_segments = 6
	core.mesh = core_cyl
	core.rotation.z = -PI * 0.5
	core.position = Vector3(0.18, 0.0, 0.0)
	if _crystal_mat != null:
		core.material_override = _crystal_mat
	_pivot.add_child(core)

	var tail := MeshInstance3D.new()
	var tail_cyl := CylinderMesh.new()
	tail_cyl.top_radius = 0.34
	tail_cyl.bottom_radius = 0.06
	tail_cyl.height = 0.52
	tail_cyl.radial_segments = 6
	tail.mesh = tail_cyl
	tail.rotation.z = -PI * 0.5
	tail.position = Vector3(-0.56, 0.0, 0.0)
	if _crystal_mat != null:
		tail.material_override = _crystal_mat
	_pivot.add_child(tail)

	# Bright directional emitter tip / chevron so the aiming angle is unmistakable
	var tip := MeshInstance3D.new()
	var tip_cone := CylinderMesh.new()
	tip_cone.top_radius = 0.01
	tip_cone.bottom_radius = 0.14
	tip_cone.height = 0.28
	tip_cone.radial_segments = 6
	tip.mesh = tip_cone
	tip.rotation.z = -PI * 0.5
	tip.position = Vector3(0.76, 0.0, 0.0)
	_pointer_mat = StandardMaterial3D.new()
	_pointer_mat.albedo_color = Color(0.84, 0.98, 1.0)
	_pointer_mat.emission_enabled = true
	_pointer_mat.emission = Color(0.55, 0.96, 1.0)
	_pointer_mat.emission_energy_multiplier = 2.6 if is_emitter else 1.2
	_pointer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tip.material_override = _pointer_mat
	_pivot.add_child(tip)

	# Delicate outer halo ring around the prism
	_ring_mesh = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.68
	tm.rings = 20
	tm.ring_segments = 8
	_ring_mesh.mesh = tm
	_ring_mesh.position = Vector3(0.0, 1.2, 0.0)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(0.72, 0.88, 1.0, 0.72)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(0.52, 0.94, 1.0)
	_ring_mat.emission_energy_multiplier = 1.6 if is_emitter else 0.75
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mesh.material_override = _ring_mat
	add_child(_ring_mesh)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.52, 0.96, 1.0) if is_emitter else Color(0.76, 0.68, 1.0)
	_light.light_energy = 1.65 if is_emitter else 0.75
	_light.omni_range = 7.5
	_light.omni_attenuation = 1.4
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 1.2, 0.8)
	add_child(_light)


func _update_lighting() -> void:
	var lit := is_emitter or is_receiving_beam
	if _crystal_mat != null:
		_crystal_mat.set_shader_parameter("core_glow_energy", 1.55 if lit else 0.62)
		_crystal_mat.set_shader_parameter("body_tint", Color(0.56, 0.96, 1.0) if lit else Color(0.72, 0.62, 0.98))
	if _pointer_mat != null:
		_pointer_mat.emission = Color(0.62, 1.0, 1.0) if lit else Color(0.78, 0.68, 1.0)
		_pointer_mat.emission_energy_multiplier = 3.0 if lit else 1.15
	if _ring_mat != null:
		_ring_mat.emission = Color(0.48, 0.98, 1.0) if lit else Color(0.72, 0.60, 0.96)
		_ring_mat.emission_energy_multiplier = 2.0 if lit else 0.7
	if _light != null:
		_light.light_color = Color(0.46, 0.96, 1.0) if lit else Color(0.74, 0.62, 1.0)
		_light.light_energy = 1.75 if lit else 0.72


func rotate_step() -> void:
	if is_emitter:
		return
	if locked_when_solved and GameState.is_puzzle_solved(puzzle_id):
		return
	angle_index = (angle_index + 1) % 8
	AudioManager.play_sfx("flower_chime", -3.0, 0.92 + float(angle_index) * 0.055)
	rotated.emit(self)


func on_light_burst_hit() -> void:
	rotate_step()


func _process(delta: float) -> void:
	_time += delta
	var target_rad := get_beam_angle_rad()
	# Shortest-path angular lerp for silky rotation
	_visual_angle_rad = lerp_angle(_visual_angle_rad, target_rad, minf(1.0, delta * 12.0))
	if _pivot != null:
		_pivot.rotation.z = _visual_angle_rad
		_pivot.position.y = 1.2 + sin(_time * 2.2) * 0.055
	if _ring_mesh != null:
		_ring_mesh.rotation.y += delta * (1.5 if (is_emitter or is_receiving_beam) else 0.5)
		_ring_mesh.rotation.x = sin(_time * 1.1) * 0.25

	if _player_inside and not is_emitter:
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("move_up"):
			if _lumi != null and is_instance_valid(_lumi) and _lumi.has_method("consume_mechanism_energy"):
				_lumi.call("consume_mechanism_energy", 6.0)
			rotate_step()


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = true
	_lumi = body
	if not is_emitter and _lumi.has_method("set_custom_interact_prompt"):
		var touch := DisplayServer.is_touchscreen_available()
		var prompt := "Tap Grab to Rotate Crystal" if touch else "Press [E] or [↑] to Rotate Crystal"
		_lumi.call("set_custom_interact_prompt", prompt)


func _on_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = false
	if _lumi != null and is_instance_valid(_lumi) and _lumi.has_method("set_custom_interact_prompt"):
		_lumi.call("set_custom_interact_prompt", "")
	_lumi = null
