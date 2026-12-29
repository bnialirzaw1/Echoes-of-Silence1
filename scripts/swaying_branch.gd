extends AnimatableBody3D
## Moving / Swaying Mossy Forest Branch (Region 02 — The Turquoise Waterfalls).
## Gently sways with coherent forest wind and flexes smoothly under Lumi's
## landing impulse and standing weight using spring-damper physics.

const BRANCH_MODEL_PATH := "res://assets/models/plat_curved_branch.glb"
const FALLBACK_MODEL_PATH := "res://assets/models/moss_platform.glb"
const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const VINES_PATH := "res://assets/models/hanging_vines.glb"
const FLOWER_PATH := "res://assets/models/glowing_flower.glb"

@export var sway_amplitude: Vector2 = Vector2(0.85, 0.55)
@export var sway_speed: float = 0.95
@export var phase_offset: float = 0.0
@export var weight_dip_max: float = 0.42
@export var weight_stiffness: float = 42.0
@export var weight_damping: float = 6.8
@export var tilt_strength: float = 0.095
@export var flip_branch: bool = false
@export var tint: Color = Color(0.52, 0.86, 0.72)

var _origin: Vector3 = Vector3.ZERO
var _phase: float = 0.0
var _prev_pos: Vector3 = Vector3.ZERO
var _current_vel: Vector3 = Vector3.ZERO

# Spring-damper weight & branch flex state
var _weight_offset: float = 0.0
var _weight_vel: float = 0.0
var _standing_weight_target: float = 0.0
var _tilt_angle: float = 0.0
var _tilt_vel: float = 0.0
var _standing_tilt_target: float = 0.0


func _ready() -> void:
	sync_to_physics = true
	add_to_group("reactive_platform")
	_origin = global_position
	_prev_pos = global_position
	_phase = phase_offset
	_build_visual()


func _build_visual() -> void:
	if get_node_or_null("Visual") == null:
		var path := BRANCH_MODEL_PATH if ResourceLoader.exists(BRANCH_MODEL_PATH) else FALLBACK_MODEL_PATH
		if ResourceLoader.exists(path):
			var ps: PackedScene = load(path)
			if ps != null:
				var vis := ps.instantiate() as Node3D
				if vis != null:
					vis.name = "Visual"
					vis.scale = Vector3(-1.05 if flip_branch else 1.05, 0.92, 0.95)
					vis.position = Vector3(0.0, -0.04, 0.0)
					add_child(vis)

	var tex: Texture2D = load("res://assets/textures/mossy_bark.png") if ResourceLoader.exists("res://assets/textures/mossy_bark.png") else null
	var sh: Shader = load(WET_MOSS_SHADER_PATH) if ResourceLoader.exists(WET_MOSS_SHADER_PATH) else null
	if tex != null and sh != null:
		_apply_shader_recursive(self, tex, sh)

	# Draped hanging vine beneath the branch tip to emphasize organic motion
	if ResourceLoader.exists(VINES_PATH):
		var vps: PackedScene = load(VINES_PATH)
		if vps != null:
			var hv := vps.instantiate() as Node3D
			if hv != null:
				hv.name = "BranchVines"
				hv.position = Vector3(-0.65 if flip_branch else 0.65, -0.35, -0.12)
				hv.scale = Vector3(0.55, 0.65, 0.55)
				add_child(hv)

	# Glowing turquoise moss flower accent on the branch
	if ResourceLoader.exists(FLOWER_PATH):
		var fps: PackedScene = load(FLOWER_PATH)
		if fps != null:
			var fl := fps.instantiate() as Node3D
			if fl != null:
				fl.name = "BranchFlower"
				fl.position = Vector3(0.85 if flip_branch else -0.85, 0.02, -0.35)
				fl.scale = Vector3(0.68, 0.68, 0.68)
				add_child(fl)


func _apply_shader_recursive(node: Node, tex: Texture2D, sh: Shader) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.get_active_material(0)
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				if bm.emission_enabled and bm.emission_energy_multiplier > 0.35:
					continue
				var sm := ShaderMaterial.new()
				sm.shader = sh
				sm.set_shader_parameter("bark_texture", tex)
				sm.set_shader_parameter("albedo_tint", bm.albedo_color.lerp(tint, 0.55))
				sm.set_shader_parameter("triplanar_scale", 0.42)
				sm.set_shader_parameter("base_roughness", 0.92)
				sm.set_shader_parameter("wetness", 0.08)
				sm.set_shader_parameter("normal_strength", 0.28)
				sm.set_shader_parameter("detail_normal_strength", 0.12)
				sm.set_shader_parameter("caustic_strength", 0.06)
				sm.set_shader_parameter("cyan_bounce_strength", 0.10)
				sm.set_shader_parameter("gold_rim_strength", 0.12)
				mi.material_override = sm
		_apply_shader_recursive(child, tex, sh)


func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - _origin.x) > 48.0:
		return

	_phase += delta * sway_speed
	var wind := ForestWind.sample_wind_1d(_origin, phase_offset, 0.9, 1.0)
	var sway_x := sin(_phase) * sway_amplitude.x + wind * 0.22
	var sway_y := sin(_phase * 1.45 + 0.6) * sway_amplitude.y
	var natural_tilt := cos(_phase) * 0.045 + wind * 0.025

	# Spring-damper branch bend under Lumi's weight
	var target_dip := -clampf(_standing_weight_target, 0.0, weight_dip_max)
	var acc_y := (target_dip - _weight_offset) * weight_stiffness - _weight_vel * weight_damping
	_weight_vel += acc_y * delta
	_weight_offset = clampf(_weight_offset + _weight_vel * delta, -weight_dip_max * 1.45, weight_dip_max * 0.45)

	var acc_t := (_standing_tilt_target - _tilt_angle) * 32.0 - _tilt_vel * 6.0
	_tilt_vel += acc_t * delta
	_tilt_angle = clampf(_tilt_angle + _tilt_vel * delta, -0.14, 0.14)

	_standing_weight_target = move_toward(_standing_weight_target, 0.0, delta * 2.2)
	_standing_tilt_target = move_toward(_standing_tilt_target, 0.0, delta * 1.7)

	var next_pos := Vector3(_origin.x + sway_x, _origin.y + sway_y + _weight_offset, _origin.z)
	if delta > 0.0001:
		_current_vel = (next_pos - _prev_pos) / delta
	_prev_pos = next_pos

	global_position = next_pos
	rotation.z = natural_tilt + _tilt_angle


func on_player_landed(impact_speed: float, world_pos: Vector3, _player_vel: Vector3) -> void:
	var impulse := clampf(impact_speed * 0.30, 0.60, 3.2)
	_weight_vel -= impulse
	var local_x := clampf((world_pos.x - global_position.x) / maxf(1.6 * absf(scale.x), 0.5), -1.0, 1.0)
	_tilt_vel -= local_x * clampf(impact_speed * 0.08, 0.10, 0.65)


func on_player_standing(world_pos: Vector3, _player_vel: Vector3, _player_accel_x: float, _delta: float) -> void:
	_standing_weight_target = weight_dip_max * 0.70
	var local_x := clampf((world_pos.x - global_position.x) / maxf(1.6 * absf(scale.x), 0.5), -1.0, 1.0)
	_standing_tilt_target = -local_x * tilt_strength


func get_platform_velocity() -> Vector3:
	return _current_vel
