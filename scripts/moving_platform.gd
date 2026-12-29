extends AnimatableBody3D
## Moving mossy spirit platform with smooth fixed-timestep motion,
## spring-damper weight response when Lumi lands or stands on it,
## and subtle edge-torque tilt.

const MODEL_PATH := "res://assets/models/plat_hanging_garden.glb"
const FALLBACK_MODEL_PATH := "res://assets/models/moss_platform.glb"
const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"

@export var travel_offset: Vector3 = Vector3(3.2, 0.0, 0.0)
@export var travel_speed: float = 0.72
@export var phase_offset: float = 0.0
@export var weight_dip_max: float = 0.24
@export var weight_stiffness: float = 54.0
@export var weight_damping: float = 8.4
@export var tilt_strength: float = 0.055
@export var tint: Color = Color(0.56, 0.90, 0.84)
@export var puzzle_id: String = ""
@export var active_by_default: bool = true
@export var required_crystals: int = 1

var _origin: Vector3 = Vector3.ZERO
var _phase: float = 0.0
var _prev_pos: Vector3 = Vector3.ZERO
var _current_vel: Vector3 = Vector3.ZERO
var _is_moving: bool = true

# Spring-damper weight & tilt state
var _weight_offset: float = 0.0
var _weight_vel: float = 0.0
var _standing_weight_target: float = 0.0
var _tilt_angle: float = 0.0
var _tilt_vel: float = 0.0
var _standing_tilt_target: float = 0.0

var _rune_light: OmniLight3D


func _ready() -> void:
	sync_to_physics = true
	add_to_group("reactive_platform")
	_origin = global_position
	_prev_pos = global_position
	_phase = phase_offset
	_is_moving = active_by_default
	if not puzzle_id.is_empty():
		add_to_group("puzzle_listener_" + puzzle_id)
		if GameState.is_puzzle_solved(puzzle_id):
			_is_moving = true
	_build_visual_if_needed()


func evaluate_puzzle() -> void:
	if puzzle_id.is_empty() or _is_moving:
		return
	var crystals := get_tree().get_nodes_in_group("puzzle_" + puzzle_id)
	var lit_count := 0
	for c in crystals:
		if is_instance_valid(c) and bool(c.get("is_active")):
			lit_count += 1
	if lit_count >= required_crystals:
		_is_moving = true
		GameState.mark_puzzle_solved(puzzle_id, "Chasm Spirit Ferry")
		AudioManager.play_sfx("unlock", -2.5, 1.05)


func _build_visual_if_needed() -> void:
	if get_node_or_null("Visual") == null:
		var path := MODEL_PATH if ResourceLoader.exists(MODEL_PATH) else FALLBACK_MODEL_PATH
		if ResourceLoader.exists(path):
			var ps: PackedScene = load(path)
			if ps != null:
				var vis := ps.instantiate() as Node3D
				if vis != null:
					vis.name = "Visual"
					vis.scale = Vector3(0.76, 0.88, 0.85)
					add_child(vis)

	var is_ch2 := GameState.active_chapter == 2
	var seed_val := int(absf(_origin.x * 31.0 + _origin.y * 73.0 + _origin.z * 17.0)) + 19
	var plat_mat := OrganicPlatformBuilder.get_platform_bark_material(is_ch2, tint, false)
	if plat_mat != null:
		_apply_shader_recursive(self, plat_mat)

	OrganicPlatformBuilder.dress_platform(self, 1.44, 0.94, is_ch2, seed_val, 0.64)

	# Soft cyan spirit glow underneath so players immediately read it as a drifting platform
	var glow_orb := MeshInstance3D.new()
	glow_orb.name = "SpiritCore"
	var sm := SphereMesh.new()
	sm.radius = 0.26
	sm.height = 0.18
	sm.radial_segments = 10
	sm.rings = 6
	glow_orb.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.96, 0.98, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.94, 0.96)
	mat.emission_energy_multiplier = 2.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_orb.material_override = mat
	glow_orb.position = Vector3(0.0, -0.58, 0.0)
	add_child(glow_orb)


func _apply_shader_recursive(node: Node, plat_mat: ShaderMaterial) -> void:
	for child in node.get_children():
		if child.name == "NaturalPlatformVisual" or child.name == "SpiritCore":
			continue
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.get_active_material(0)
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				if bm.emission_enabled and bm.emission_energy_multiplier > 0.35:
					continue
				mi.material_override = plat_mat
		_apply_shader_recursive(child, plat_mat)


func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - _origin.x) > 48.0:
		return

	if _is_moving:
		_phase += delta * travel_speed
	var s := 0.5 - 0.5 * cos(_phase)
	var base_pos := _origin + travel_offset * s

	# Spring-damper response to Lumi's weight
	var target_dip := -clampf(_standing_weight_target, 0.0, weight_dip_max)
	var acc_y := (target_dip - _weight_offset) * weight_stiffness - _weight_vel * weight_damping
	_weight_vel += acc_y * delta
	_weight_offset = clampf(_weight_offset + _weight_vel * delta, -weight_dip_max * 1.45, weight_dip_max * 0.45)

	# Spring-damper edge tilt response
	var acc_t := (_standing_tilt_target - _tilt_angle) * 38.0 - _tilt_vel * 7.2
	_tilt_vel += acc_t * delta
	_tilt_angle = clampf(_tilt_angle + _tilt_vel * delta, -0.10, 0.10)

	# Decay standing load each tick (refreshed when Lumi is standing on platform)
	_standing_weight_target = move_toward(_standing_weight_target, 0.0, delta * 2.4)
	_standing_tilt_target = move_toward(_standing_tilt_target, 0.0, delta * 1.8)

	var next_pos := Vector3(base_pos.x, base_pos.y + _weight_offset, _origin.z)
	if delta > 0.0001:
		_current_vel = (next_pos - _prev_pos) / delta
	_prev_pos = next_pos

	global_position = next_pos
	rotation.z = _tilt_angle


func on_player_landed(impact_speed: float, world_pos: Vector3, _player_vel: Vector3) -> void:
	var impulse := clampf(impact_speed * 0.24, 0.45, 2.8)
	_weight_vel -= impulse
	var local_x := clampf((world_pos.x - global_position.x) / maxf(1.4 * absf(scale.x), 0.5), -1.0, 1.0)
	_tilt_vel -= local_x * clampf(impact_speed * 0.06, 0.08, 0.55)


func on_player_standing(world_pos: Vector3, _player_vel: Vector3, _player_accel_x: float, _delta: float) -> void:
	_standing_weight_target = weight_dip_max * 0.62
	var local_x := clampf((world_pos.x - global_position.x) / maxf(1.4 * absf(scale.x), 0.5), -1.0, 1.0)
	_standing_tilt_target = -local_x * tilt_strength


func get_platform_velocity() -> Vector3:
	return _current_vel
