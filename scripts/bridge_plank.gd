extends AnimatableBody3D
## Individual plank segment of a DeformableBridge.
## Forwards player weight and landing impulses to the parent bridge simulation.

var bridge_owner: Node3D = null
var segment_index: int = 0
var _prev_pos: Vector3 = Vector3.ZERO
var _current_vel: Vector3 = Vector3.ZERO


func _ready() -> void:
	sync_to_physics = true
	add_to_group("reactive_platform")
	_prev_pos = global_position


func update_segment_transform(target_pos: Vector3, target_rot_z: float, delta: float) -> void:
	if delta > 0.0001:
		_current_vel = (target_pos - _prev_pos) / delta
	_prev_pos = target_pos
	global_position = target_pos
	rotation.z = target_rot_z


func on_player_landed(impact_speed: float, world_pos: Vector3, _player_vel: Vector3) -> void:
	if bridge_owner != null and is_instance_valid(bridge_owner) and bridge_owner.has_method("apply_landing_pressure"):
		bridge_owner.apply_landing_pressure(world_pos.x, impact_speed)


func on_player_standing(world_pos: Vector3, _player_vel: Vector3, _player_accel_x: float, _delta: float) -> void:
	if bridge_owner != null and is_instance_valid(bridge_owner) and bridge_owner.has_method("apply_standing_pressure"):
		bridge_owner.apply_standing_pressure(world_pos.x)


func get_platform_velocity() -> Vector3:
	return _current_vel
