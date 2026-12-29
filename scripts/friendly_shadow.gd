extends Node3D
## First Harmless Shadow Creature (Region 03 — The Glowing Gardens).
## A small, shy, curious Hollow that observes Lumi, tilts its head, keeps a gentle distance,
## reacts with wonder to her Spiritual Light Burst, and NEVER deals damage.

const HOLLOW_MODEL_PATH := "res://assets/models/enemy_hollow.glb"
const SHADOW_SHADER_PATH := "res://assets/shaders/shadow_creature.gdshader"

@export var patrol_range: float = 3.2
@export var shy_distance: float = 2.4
@export var curious_distance: float = 9.5
@export var whisper_on_light: String = "The shy shadow tilts its head in quiet wonder at Lumi's gentle light..."

var _origin: Vector3 = Vector3.ZERO
var _vel_x: float = 0.0
var _vel_y: float = 0.0
var _is_airborne: bool = false
var _ground_y: float = 0.0
var _dir: float = -1.0
var _facing_angle: float = PI

var _time: float = 0.0
var _walk_phase: float = 0.0
var _blink_timer: float = 2.2
var _light_awe_timer: float = 0.0
var _whisper_sent: bool = false
var _head_tilt: float = 0.0
var _head_tilt_vel: float = 0.0
var _squash_y: float = 1.0

var _model_root: Node3D
var _head_pivot: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _eye_l: MeshInstance3D
var _eye_r: MeshInstance3D
var _body_mat: ShaderMaterial
var _eye_mat: StandardMaterial3D
var _eye_light: OmniLight3D


func _ready() -> void:
	# Explicitly NOT in "enemies" group — completely harmless & never triggers fear or damage!
	add_to_group("friendly_shadows")
	_origin = global_position
	_ground_y = global_position.y
	_time = randf_range(0.0, 6.0)
	_build_visual()


func _build_visual() -> void:
	if ResourceLoader.exists(HOLLOW_MODEL_PATH):
		var sc: PackedScene = load(HOLLOW_MODEL_PATH)
		if sc != null:
			_model_root = sc.instantiate() as Node3D
			_model_root.scale = Vector3.ONE * 0.82
			add_child(_model_root)
	if _model_root == null:
		_model_root = Node3D.new()
		add_child(_model_root)

	if ResourceLoader.exists(SHADOW_SHADER_PATH):
		var sh: Shader = load(SHADOW_SHADER_PATH)
		if sh != null:
			_body_mat = ShaderMaterial.new()
			_body_mat.shader = sh
			_body_mat.set_shader_parameter("core_color", Color(0.045, 0.055, 0.105))
			_body_mat.set_shader_parameter("mid_color", Color(0.10, 0.12, 0.22))
			_body_mat.set_shader_parameter("rim_color", Color(0.24, 0.48, 0.62))
			_body_mat.set_shader_parameter("accent_color", Color(0.32, 0.78, 0.84))
			_body_mat.set_shader_parameter("rim_strength", 0.85)
			_body_mat.set_shader_parameter("breathe_amp", 0.015)
			_body_mat.set_shader_parameter("breathe_speed", 1.75)

	# Gentle curious luminous teal-violet eyes (clearly friendly, not crimson/hostile)
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.62, 0.88, 1.0)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.56, 0.88, 1.0)
	_eye_mat.emission_energy_multiplier = 2.1
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_bind_nodes(_model_root)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(0.52, 0.84, 0.98)
	_eye_light.light_energy = 0.35
	_eye_light.omni_range = 3.2
	_eye_light.light_cull_mask = 1
	_eye_light.position = Vector3(0.0, 0.65, 0.35)
	add_child(_eye_light)

	if ResourceLoader.exists("res://scripts/contact_shadow.gd"):
		var cs := MeshInstance3D.new()
		cs.name = "ContactShadow"
		cs.set_script(load("res://scripts/contact_shadow.gd"))
		cs.set("base_radius", 0.58)
		cs.set("max_opacity", 0.44)
		cs.set("max_height", 4.0)
		add_child(cs)


func _bind_nodes(node: Node) -> void:
	if node == null:
		return
	var n: String = node.name
	if n == "HeadPivot" and node is Node3D:
		_head_pivot = node as Node3D
	elif n == "ArmL" and node is Node3D:
		_arm_l = node as Node3D
	elif n == "ArmR" and node is Node3D:
		_arm_r = node as Node3D
	elif n == "LegL" and node is Node3D:
		_leg_l = node as Node3D
	elif n == "LegR" and node is Node3D:
		_leg_r = node as Node3D
	elif n == "EyeL" and node is MeshInstance3D:
		_eye_l = node as MeshInstance3D
		_eye_l.material_override = _eye_mat
	elif n == "EyeR" and node is MeshInstance3D:
		_eye_r = node as MeshInstance3D
		_eye_r.material_override = _eye_mat
	elif node is MeshInstance3D and _body_mat != null:
		(node as MeshInstance3D).material_override = _body_mat

	for child in node.get_children():
		_bind_nodes(child)


func on_lumi_light_burst(burst_origin: Vector3) -> void:
	_light_awe_timer = 2.8
	# Cute startled little hop of wonder (not hurt, not hostile)
	if not _is_airborne:
		_is_airborne = true
		_vel_y = 3.8
		var away := signf(global_position.x - burst_origin.x)
		if absf(away) < 0.05:
			away = 1.0
		_vel_x = away * 1.65
		_squash_y = 1.24
	AudioManager.play_sfx("flower_chime", -11.5, 1.58)
	if not _whisper_sent and not whisper_on_light.is_empty():
		_whisper_sent = true
		GameState.lore_whisper.emit(whisper_on_light)


func _physics_process(delta: float) -> void:
	_time += delta
	if _light_awe_timer > 0.0:
		_light_awe_timer = maxf(0.0, _light_awe_timer - delta)

	var player := _get_player()
	var desired_vx := 0.0
	var target_tilt := sin(_time * 0.9) * 0.08

	if player != null and is_instance_valid(player):
		var dx := player.global_position.x - global_position.x
		var dist := absf(dx)
		var player_speed := 0.0
		if player is CharacterBody3D:
			player_speed = absf((player as CharacterBody3D).velocity.x)

		if dist < curious_distance:
			# Always turn curiously to face Lumi
			if absf(dx) > 0.15:
				_dir = signf(dx)
			if _light_awe_timer > 0.0:
				# Stand entranced & tilt head in wonder at Lumi's glow
				desired_vx = 0.0
				target_tilt = 0.34 * sin(_time * 2.2)
			elif dist < shy_distance:
				# Shyly step back if Lumi gets very close
				var away := -signf(dx) if absf(dx) > 0.05 else 1.0
				var cand := global_position.x + away * 0.6
				if absf(cand - _origin.x) <= patrol_range:
					desired_vx = away * (2.3 if player_speed > 2.0 else 1.35)
				target_tilt = -0.22
			elif dist > 3.8 and dist < 7.2 and player_speed < 0.65:
				# Creep a tiny bit closer with innocent curiosity when Lumi stands still
				var toward := signf(dx)
				var cand2 := global_position.x + toward * 0.6
				if absf(cand2 - _origin.x) <= patrol_range:
					desired_vx = toward * 1.05
				target_tilt = 0.24
			else:
				# Pause and watch her quietly
				desired_vx = 0.0
				target_tilt = 0.20 * sin(_time * 1.1)
	else:
		# Gentle idle sway near home
		var home_dx := _origin.x + sin(_time * 0.45) * (patrol_range * 0.5) - global_position.x
		if absf(home_dx) > 0.25:
			desired_vx = signf(home_dx) * 0.85
			_dir = signf(home_dx)

	_vel_x = move_toward(_vel_x, desired_vx, 7.5 * delta)
	var next_x := clampf(global_position.x + _vel_x * delta, _origin.x - patrol_range, _origin.x + patrol_range)
	global_position.x = next_x
	global_position.z = 0.0

	if _is_airborne:
		_vel_y -= 16.5 * delta
		global_position.y += _vel_y * delta
		if _vel_y <= 0.0 and global_position.y <= _ground_y + 0.02:
			global_position.y = _ground_y
			_vel_y = 0.0
			_is_airborne = false
			_squash_y = 0.80
	else:
		global_position.y = lerpf(global_position.y, _ground_y, minf(1.0, delta * 12.0))

	_animate_creature(delta, target_tilt)


func _animate_creature(delta: float, target_tilt: float) -> void:
	if _model_root == null:
		return
	var target_ang := 0.0 if _dir >= 0.0 else PI
	_facing_angle = lerp_angle(_facing_angle, target_ang, minf(1.0, delta * 5.2))
	var cam_bias := -0.38 if cos(_facing_angle) >= 0.0 else 0.38
	_model_root.rotation.y = lerp_angle(_model_root.rotation.y, _facing_angle + cam_bias, minf(1.0, delta * 7.0))

	var speed := absf(_vel_x)
	_walk_phase += delta * (2.0 + speed * 3.2)
	var breath := sin(_time * 2.1)
	_squash_y = lerpf(_squash_y, 1.0 + breath * 0.03, minf(1.0, delta * 10.0))
	var sxz := 1.0 / sqrt(maxf(_squash_y, 0.5))
	_model_root.scale = Vector3(0.82 * sxz, 0.82 * _squash_y, 0.82 * sxz)
	_model_root.position.y = absf(sin(_walk_phase)) * clampf(speed * 0.025, 0.0, 0.06)

	# Spring-damped curious head tilt
	var dt := minf(delta, 0.05)
	var f := (target_tilt - _head_tilt) * 42.0 - _head_tilt_vel * 8.5
	_head_tilt_vel += f * dt
	_head_tilt += _head_tilt_vel * dt
	if _head_pivot != null:
		_head_pivot.rotation.x = _head_tilt
		_head_pivot.rotation.z = sin(_time * 1.4) * 0.06

	var stride := sin(_walk_phase) * clampf(speed * 0.28, 0.0, 0.55)
	if _leg_l != null:
		_leg_l.rotation.z = lerpf(_leg_l.rotation.z, stride, minf(1.0, delta * 14.0))
	if _leg_r != null:
		_leg_r.rotation.z = lerpf(_leg_r.rotation.z, -stride, minf(1.0, delta * 14.0))
	if _arm_l != null:
		var arm_target := -0.55 if _light_awe_timer > 1.8 else (-stride * 0.55 + breath * 0.06)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, arm_target, minf(1.0, delta * 10.0))
	if _arm_r != null:
		var arm_target_r := -0.55 if _light_awe_timer > 1.8 else (stride * 0.55 - breath * 0.06)
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, arm_target_r, minf(1.0, delta * 10.0))

	# Natural blinking & bright awe glow when Lumi pulses light
	_blink_timer -= delta
	var eye_sy := 1.15
	if _blink_timer < 0.14:
		eye_sy = 0.18
		if _blink_timer <= 0.0:
			_blink_timer = randf_range(2.0, 4.8)
	elif _light_awe_timer > 0.0:
		eye_sy = 1.38
	if _eye_l != null:
		_eye_l.scale.y = lerpf(_eye_l.scale.y, eye_sy, minf(1.0, delta * 15.0))
	if _eye_r != null:
		_eye_r.scale.y = lerpf(_eye_r.scale.y, eye_sy, minf(1.0, delta * 15.0))

	var awe_t := clampf(_light_awe_timer / 2.2, 0.0, 1.0)
	var col := Color(0.56, 0.86, 1.0).lerp(Color(0.76, 1.0, 0.88), awe_t)
	if _eye_mat != null:
		_eye_mat.emission = col
		_eye_mat.emission_energy_multiplier = 2.0 + awe_t * 2.2
	if _eye_light != null:
		_eye_light.light_color = col
		_eye_light.light_energy = 0.35 + awe_t * 0.65


func _get_player() -> Node3D:
	var nodes := get_tree().get_nodes_in_group("player")
	if nodes.size() > 0 and nodes[0] is Node3D:
		return nodes[0] as Node3D
	return null
