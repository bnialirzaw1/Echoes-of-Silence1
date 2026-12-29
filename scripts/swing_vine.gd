extends Node3D
## Pendulum swinging vine with realistic angular physics and momentum transfer.

@export var vine_length: float = 5.5
@export var gravity_strength: float = 24.0
@export var pump_torque: float = 4.2
@export var damping: float = 0.992
@export var travel_offset: Vector3 = Vector3.ZERO
@export var travel_speed: float = 0.0
@export var travel_phase: float = 0.0
@export var natural_swing_amp: float = 0.0

var angle: float = 0.0
var angular_vel: float = 0.0
var _attached: bool = false
var _pivot: Node3D
var _grab_area: Area3D
var _time: float = 0.0
var _anchor_origin: Vector3 = Vector3.ZERO


func _ready() -> void:
	_anchor_origin = global_position
	_build_vine()


func _build_vine() -> void:
	_pivot = Node3D.new()
	_pivot.name = "VinePivot"
	add_child(_pivot)

	var mat_vine := StandardMaterial3D.new()
	mat_vine.albedo_color = Color(0.20, 0.44, 0.24)
	mat_vine.emission_enabled = true
	mat_vine.emission = Color(0.22, 0.55, 0.35)
	mat_vine.emission_energy_multiplier = 0.25
	mat_vine.metallic = 0.0
	mat_vine.roughness = 0.88
	mat_vine.metallic_specular = 0.06

	var rope := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = 0.06
	cm.height = vine_length
	cm.radial_segments = 8
	rope.mesh = cm
	rope.material_override = mat_vine
	rope.position = Vector3(0.0, -vine_length * 0.5, 0.0)
	_pivot.add_child(rope)

	# Glowing vine tip blossom so player clearly sees the grab point
	var tip := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	tip.mesh = sm
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color(0.55, 0.96, 0.85)
	tip_mat.emission_enabled = true
	tip_mat.emission = Color(0.35, 0.95, 0.82)
	tip_mat.emission_energy_multiplier = 2.0
	tip.material_override = tip_mat
	tip.position = Vector3(0.0, -vine_length, 0.0)
	_pivot.add_child(tip)

	_grab_area = Area3D.new()
	_grab_area.position = Vector3(0.0, -vine_length * 0.82, 0.0)
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 1.15
	shape.height = vine_length * 0.55
	cs.shape = shape
	_grab_area.add_child(cs)
	_grab_area.body_entered.connect(_on_body_entered)
	_grab_area.body_exited.connect(_on_body_exited)
	_pivot.add_child(_grab_area)


func _physics_process(delta: float) -> void:
	_time += delta
	if travel_speed > 0.001 and travel_offset.length_squared() > 0.001:
		var travel_wave := sin(_time * travel_speed + travel_phase)
		global_position = _anchor_origin + travel_offset * travel_wave

	if not _attached:
		var wind_push := ForestWind.sample_wind_1d(global_position, 0.75, 0.85, 1.35)
		var natural_wave := sin(_time * 1.35 + travel_phase) * natural_swing_amp
		var idle_sway := clampf(wind_push * 0.14 + natural_wave, -0.58, 0.58)
		var acc := -(gravity_strength / maxf(vine_length, 1.5)) * sin(angle - idle_sway)
		angular_vel = (angular_vel + acc * delta) * 0.975
		angle = clampf(angle + angular_vel * delta, -1.25, 1.25)
		_pivot.rotation.z = angle


func attach(player_vel: Vector3) -> void:
	_attached = true
	angular_vel = clampf(player_vel.x / maxf(vine_length, 1.5), -2.8, 2.8)


func step_swing(delta: float, input_x: float) -> Vector3:
	var acc := -(gravity_strength / maxf(vine_length, 1.5)) * sin(angle) + input_x * pump_torque
	angular_vel = (angular_vel + acc * delta) * damping
	angular_vel = clampf(angular_vel, -3.4, 3.4)
	angle = clampf(angle + angular_vel * delta, -1.25, 1.25)
	_pivot.rotation.z = angle
	return global_position + Vector3(sin(angle) * vine_length, -cos(angle) * vine_length, 0.0)


func get_launch_velocity() -> Vector3:
	var tang_speed := angular_vel * vine_length
	return Vector3(cos(angle) * tang_speed * 1.25, sin(angle) * tang_speed * 0.85, 0.0)


func release() -> void:
	_attached = false


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("set_nearby_vine"):
		body.set_nearby_vine(self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("set_nearby_vine"):
		body.set_nearby_vine(null)
