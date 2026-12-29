extends ShadowEnemyBase
## ENEMY A — THE HOLLOW
## Small obsidian shadow creature with rounded organic body, thin flexible limbs,
## and two dim violet eyes. Uses full 9-state AI with reaction delays, acceleration/inertia,
## turning arcs, jump anticipation, spring-damped arms & head, and light-shy retreat.

const HOLLOW_MODEL_PATH := "res://assets/models/enemy_hollow.glb"
const SHADOW_SHADER_PATH := "res://assets/shaders/shadow_creature.gdshader"

@export var walk_speed: float = 1.85
@export var investigate_speed: float = 2.55
@export var chase_speed: float = 3.85
@export var retreat_speed: float = 4.9

var _walk_phase: float = 0.0
var _blink_timer: float = 2.6
var _ground_y: float = 0.0
var _slope_pitch: float = 0.0

# Spring-damper secondary motion state
var _arm_l_rot: float = 0.0
var _arm_l_vel: float = 0.0
var _arm_r_rot: float = 0.0
var _arm_r_vel: float = 0.0
var _body_tilt: float = 0.0
var _body_tilt_vel: float = 0.0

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
var _telegraph_ring: MeshInstance3D
var _telegraph_ring_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("enemies")
	max_hp = 35.0
	hp = max_hp
	detect_radius = 7.4
	hearing_radius = 10.2
	_ground_y = global_position.y
	_init_individuality([Personality.TIMID, Personality.CURIOUS, Personality.STALKER])
	_blink_timer = randf_range(1.6, 4.4)
	_pick_new_wander_target()
	_build_visual()
	_build_floating_hp_bar(1.38)


func _build_visual() -> void:
	var scene: PackedScene = load(HOLLOW_MODEL_PATH)
	if scene != null:
		_model_root = scene.instantiate() as Node3D
		add_child(_model_root)
	else:
		_model_root = Node3D.new()
		add_child(_model_root)

	var sh: Shader = load(SHADOW_SHADER_PATH)
	if sh != null:
		_body_mat = ShaderMaterial.new()
		_body_mat.shader = sh
		_body_mat.set_shader_parameter("core_color", Color(0.035, 0.031, 0.071))   # #090812
		_body_mat.set_shader_parameter("mid_color", Color(0.090, 0.075, 0.157))    # #171328
		_body_mat.set_shader_parameter("rim_color", Color(0.188, 0.125, 0.267))    # #302044
		_body_mat.set_shader_parameter("accent_color", Color(0.471, 0.169, 0.271)) # #782B45
		_body_mat.set_shader_parameter("rim_strength", 0.95)
		_body_mat.set_shader_parameter("breathe_amp", 0.013)
		_body_mat.set_shader_parameter("breathe_speed", trait_breathe_freq)

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.58, 0.36, 0.88)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.62, 0.38, 0.96)
	_eye_mat.emission_energy_multiplier = 2.4
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_bind_model_nodes(_model_root)

	# Subtle crimson-violet telegraph ring for readable attack anticipation
	_telegraph_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.44
	torus.outer_radius = 0.54
	torus.rings = 18
	torus.ring_segments = 8
	_telegraph_ring.mesh = torus
	_telegraph_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_telegraph_ring.position = Vector3(0.0, 0.52, 0.0)
	_telegraph_ring_mat = StandardMaterial3D.new()
	_telegraph_ring_mat.albedo_color = Color(0.68, 0.22, 0.42, 0.0)
	_telegraph_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_ring_mat.emission_enabled = true
	_telegraph_ring_mat.emission = Color(0.76, 0.24, 0.44)
	_telegraph_ring_mat.emission_energy_multiplier = 2.8
	_telegraph_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_ring.material_override = _telegraph_ring_mat
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(0.45, 0.26, 0.72)
	_eye_light.light_energy = 0.42
	_eye_light.omni_range = 3.0
	_eye_light.position = Vector3(0.0, 0.75, 0.35)
	add_child(_eye_light)


func _bind_model_nodes(node: Node) -> void:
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
		_bind_model_nodes(child)


func _on_state_entered(new_state: AIState) -> void:
	match new_state:
		AIState.WANDER:
			_pick_new_wander_target()
		AIState.ATTACK:
			_attack_phase = 0
			_attack_phase_timer = lerpf(0.58, 0.44, clampf(trait_aggression - 0.5, 0.0, 1.0))
			_telegraph_sfx_played = false
			if _player_ref != null and absf(_to_player.x) > 0.08:
				_dir = signf(_to_player.x)
		AIState.RETREAT:
			_telegraph_amount = 0.0
			if _player_ref != null and absf(_to_player.x) > 0.06:
				_dir = -signf(_to_player.x)


func _pick_new_wander_target() -> void:
	var n := smooth_noise(_time * 0.31 + float(Time.get_ticks_msec() % 1000) * 0.001, noise_seed_a)
	var span := patrol_range * randf_range(0.35, 0.96)
	var candidate_x := _origin.x + clampf(n * 1.4, -1.0, 1.0) * span
	if absf(candidate_x - global_position.x) < 1.1:
		candidate_x = _origin.x - signf(global_position.x - _origin.x + 0.01) * randf_range(1.4, patrol_range * 0.85)
	_wander_target = Vector3(clampf(candidate_x, _origin.x - patrol_range, _origin.x + patrol_range), _origin.y, 0.0)


func _physics_process(delta: float) -> void:
	_update_floating_hp_bar(delta)
	if is_purifying:
		_step_purification(delta, 1, 12.0)
		_animate_hollow(delta)
		return
	_tick_reaction_and_timers(delta)
	_sample_player_perception(delta, Vector3(0.0, 0.55, 0.0))

	_prev_vel = _vel
	var desired_vx := 0.0
	var accel_rate := 7.5
	var decel_rate := 9.5
	_has_look_target = false

	# Strong radiance check for timid/curious Hollows
	var intense_light_close := (not _player_hidden) and _player_dist < 2.8 and _player_light > 0.72
	if intense_light_close and personality == Personality.TIMID and _state != AIState.RETREAT and _state != AIState.RECOVER:
		_recoil_amount = maxf(_recoil_amount, 0.65)
		_request_state(AIState.RETREAT, 0.45)

	# Process jump anticipation countdown before launching
	if _jump_windup_timer > 0.0:
		_jump_windup_timer = maxf(0.0, _jump_windup_timer - delta)
		_vel.x = move_toward(_vel.x, 0.0, 14.0 * delta)
		if _jump_windup_timer <= 0.0:
			_vel = _jump_queued_vel
			_is_airborne = true

	if _jump_windup_timer <= 0.0:
		match _state:
			AIState.IDLE:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 3.0)
				desired_vx = 0.0
				if _player_ref != null and not _player_hidden and _player_dist < detect_radius * 0.85:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.75)
				elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.35:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.90)
				elif _state_time >= _state_duration:
					if randf() < 0.25 * trait_curiosity:
						_request_state(AIState.LISTEN, 0.3)
					else:
						_request_state(AIState.WANDER, 0.25)

			AIState.WANDER:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.8)
				var dx := _wander_target.x - global_position.x
				var noise_mod := 1.0 + smooth_noise(_time * 0.75, noise_seed_a) * 0.28
				if absf(dx) > 0.35:
					_steer_facing(dx, delta)
					var approach_slow := clampf(absf(dx) / 1.4, 0.25, 1.0)
					var align := maxf(0.15, _facing_alignment(dx))
					desired_vx = signf(dx) * walk_speed * trait_speed_mult * noise_mod * approach_slow * align
					accel_rate = 6.2
				else:
					desired_vx = 0.0
					if _state_time > 0.6:
						_request_state(AIState.IDLE if randf() < 0.65 else AIState.LISTEN, 0.3)

				# Smooth ledge / wall avoidance
				var move_dir := signf(desired_vx) if absf(desired_vx) > 0.05 else _dir
				if not _has_ground_at(move_dir * 0.82) or _has_wall_ahead(move_dir, 0.80):
					desired_vx = 0.0
					_wander_target.x = global_position.x - move_dir * randf_range(1.6, patrol_range * 0.85)
					_wander_target.x = clampf(_wander_target.x, _origin.x - patrol_range, _origin.x + patrol_range)
					_request_state(AIState.LISTEN, 0.2)

				if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.70)
				elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.38:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.85)
				elif _state_time >= _state_duration:
					_request_state(AIState.IDLE, 0.2)

			AIState.LISTEN:
				_telegraph_amount = move_toward(_telegraph_amount, 0.14, delta * 2.2)
				desired_vx = 0.0
				decel_rate = 11.0
				_has_look_target = true
				_look_target = _interest_pos
				if _player_ref != null and (not _player_hidden or _player_noise > 0.35):
					if _player_dist < hearing_radius:
						_interest_pos = _player_ref.global_position
						_look_target = _interest_pos
						_steer_facing(_interest_pos.x - global_position.x, delta * 0.7)

				if _state_time >= _state_duration * 0.45:
					if _player_ref != null and not _player_hidden and _player_dist < detect_radius * 0.72 and trait_aggression > 0.95:
						_request_state(AIState.FOLLOW, 0.65)
					elif _player_ref != null and (_player_dist < detect_radius and not _player_hidden or (_player_dist < hearing_radius and _player_noise > 0.3)):
						_request_state(AIState.INVESTIGATE, 0.75)
				if _state_time >= _state_duration:
					_request_state(AIState.WANDER if randf() < 0.7 else AIState.IDLE, 0.25)

			AIState.INVESTIGATE:
				_telegraph_amount = move_toward(_telegraph_amount, 0.28, delta * 2.2)
				_has_look_target = true
				if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
					_interest_pos = _player_ref.global_position
				_look_target = _interest_pos
				var dx := _interest_pos.x - global_position.x
				var within_home := absf(global_position.x - _origin.x) < patrol_range + 3.4
				if absf(dx) > 0.55 and within_home:
					_steer_facing(dx, delta)
					var move_d := signf(dx)
					if _has_ground_at(move_d * 0.78) and not _has_wall_ahead(move_d, 0.75):
						var noise_mod := 1.0 + smooth_noise(_time * 0.9, noise_seed_b) * 0.18
						desired_vx = move_d * investigate_speed * trait_speed_mult * noise_mod * maxf(0.15, _facing_alignment(dx))
						accel_rate = 8.5

				if _player_ref != null and not _player_hidden and _player_dist < detect_radius * 0.72 and absf(_to_player.y) < 3.0:
					if personality == Personality.STALKER or trait_aggression > 1.05:
						_request_state(AIState.CHASE, 0.75)
					else:
						_request_state(AIState.FOLLOW, 0.70)
				elif _player_hidden or _state_time >= _state_duration or absf(dx) <= 0.55:
					_request_state(AIState.LISTEN, 0.45)

			AIState.FOLLOW:
				_telegraph_amount = move_toward(_telegraph_amount, 0.32, delta * 2.2)
				if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.0:
					_request_state(AIState.LISTEN, 0.5)
				else:
					_has_look_target = true
					_look_target = _player_ref.global_position + Vector3(0.0, 0.4, 0.0)
					_interest_pos = _player_ref.global_position
					var dx := _to_player.x
					_steer_facing(dx, delta)
					var preferred_dist := 3.1 + smooth_noise(_time * 0.65, noise_seed_a) * 0.75
					var within_home := absf(global_position.x - _origin.x) < patrol_range + 4.0
					if absf(dx) > preferred_dist + 0.35 and within_home:
						var md := signf(dx)
						if _has_ground_at(md * 0.78) and not _has_wall_ahead(md, 0.75):
							desired_vx = md * investigate_speed * trait_speed_mult * maxf(0.2, _facing_alignment(dx))
							accel_rate = 9.0
					elif absf(dx) < preferred_dist - 0.85 and personality == Personality.TIMID:
						var away := -signf(dx)
						if _has_ground_at(away * 0.78):
							desired_vx = away * walk_speed * 0.85
							accel_rate = 7.0

					# Escalate to CHASE if Lumi gets close or aggression builds
					if _player_dist < 2.85 * trait_aggression and absf(_to_player.y) < 2.5:
						_request_state(AIState.CHASE, 0.65)
					elif _state_time >= _state_duration:
						_request_state(AIState.LISTEN, 0.4)

			AIState.CHASE:
				_telegraph_amount = move_toward(_telegraph_amount, 0.45, delta * 2.5)
				if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.8 or absf(global_position.x - _origin.x) > patrol_range + 5.0:
					_request_state(AIState.INVESTIGATE, 0.55)
				else:
					_has_look_target = true
					_look_target = _player_ref.global_position + Vector3(0.0, 0.4, 0.0)
					_interest_pos = _player_ref.global_position
					var dx := _to_player.x
					_steer_facing(dx, delta)
					var md := signf(dx) if absf(dx) > 0.1 else _dir
					if _has_ground_at(md * 0.75) and not _has_wall_ahead(md, 0.72):
						var align := maxf(0.1, _facing_alignment(dx))
						desired_vx = md * chase_speed * trait_speed_mult * align
						accel_rate = 11.5
					elif not _is_airborne and _has_wall_ahead(md, 0.75) and _to_player.y > 0.45 and _to_player.y < 2.2:
						# Anticipate and hop over a low root/step
						_begin_jump_anticipation(Vector3(md * 3.4, 6.2, 0.0), 0.18)

					if _player_dist < 2.05 and absf(_to_player.y) < 1.8 and _attack_cooldown <= 0.0 and not _is_airborne:
						_request_state(AIState.ATTACK, 0.35)

			AIState.ATTACK:
				_has_look_target = true
				if _player_ref != null:
					_look_target = _player_ref.global_position + Vector3(0.0, 0.35, 0.0)
				_attack_phase_timer -= delta
				if _attack_phase == 0:
					# Readable anticipation crouch & coil back
					var windup_dur := lerpf(0.58, 0.44, clampf(trait_aggression - 0.5, 0.0, 1.0))
					_telegraph_amount = clampf(1.0 - (_attack_phase_timer / maxf(windup_dur, 0.1)), 0.3, 1.0)
					_play_telegraph_cue(0.78, -11.0)
					if _player_ref != null and _attack_phase_timer > 0.16 and absf(_to_player.x) > 0.1:
						_steer_facing(_to_player.x, delta * 1.4)
					desired_vx = -_dir * 0.95
					accel_rate = 9.0
					if _attack_phase_timer <= 0.0:
						_attack_phase = 1
						_attack_phase_timer = 0.38
						var leap_x := _dir * (5.6 * trait_speed_mult)
						_vel = Vector3(leap_x, 4.4, 0.0)
						_is_airborne = true
						AudioManager.play_sfx("step", -7.5, 0.72)
				else:
					_telegraph_amount = 1.0
					desired_vx = _vel.x * 0.94
					accel_rate = 2.5
					if _attack_phase_timer <= 0.0:
						_attack_cooldown = randf_range(1.25, 1.85)
						_enter_state_immediate(AIState.RECOVER)

			AIState.RETREAT:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 4.0)
				var away_dir := _dir
				if _player_ref != null and absf(_to_player.x) > 0.06:
					away_dir = -signf(_to_player.x)
				_steer_facing(away_dir, delta * 1.3)
				if _has_ground_at(away_dir * 0.78) and not _has_wall_ahead(away_dir, 0.75):
					desired_vx = away_dir * retreat_speed * trait_speed_mult
					accel_rate = 13.5
				else:
					desired_vx = 0.0
					decel_rate = 14.0
				if _state_time >= _state_duration:
					_enter_state_immediate(AIState.RECOVER)

			AIState.RECOVER:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.5)
				desired_vx = 0.0
				decel_rate = 8.5
				if _state_time >= _state_duration:
					_request_state(AIState.LISTEN if _awareness > 0.25 else AIState.IDLE, 0.3)

		# Apply horizontal momentum, inertia, and soft enemy separation
		var sep := _compute_soft_separation(false)
		var target_vx := desired_vx + sep.x
		var rate := accel_rate if absf(target_vx) > absf(_vel.x) else decel_rate
		if _state == AIState.ATTACK and _attack_phase == 1:
			_vel.x = move_toward(_vel.x, 0.0, 5.5 * delta)
		else:
			_vel.x = move_toward(_vel.x, target_vx, rate * delta)

	# Prevent walking off ledges when grounded
	if not _is_airborne and absf(_vel.x) > 0.08:
		var step_dir := signf(_vel.x)
		if not _has_ground_at(step_dir * 0.65) or _has_wall_ahead(step_dir, 0.65):
			_vel.x = move_toward(_vel.x, 0.0, 26.0 * delta)

	# Integrate horizontal & airborne vertical physics
	global_position.x += _vel.x * delta
	if _is_airborne:
		_vel.y -= 18.5 * delta
		global_position.y += _vel.y * delta
		var g_y := _sample_ground_y()
		if _vel.y <= 0.0 and global_position.y <= g_y + 0.04:
			global_position.y = g_y + 0.02
			_vel.y = 0.0
			_is_airborne = false
			_land_squash = 1.0
	else:
		_snap_to_ground(delta)

	_accel = (_vel - _prev_vel) / maxf(delta, 0.001)
	global_position.z = 0.0

	_evaluate_player_contact(
		0.88 if (_state == AIState.ATTACK and _attack_phase == 1) else 0.78,
		1.85,
		Vector3(0.0, 0.48, 0.0),
		_state == AIState.ATTACK and _attack_phase == 1
	)
	_update_head_tracking(delta, global_position + Vector3(0.0, 0.78, 0.0))
	_animate_hollow(delta)


func _sample_ground_y() -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return _ground_y
	var origin := global_position + Vector3(0.0, 0.85, 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3(0.0, -2.5, 0.0))
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		_ground_y = hit_pos.y
		var n: Vector3 = hit["normal"]
		_slope_pitch = clampf(atan2(n.x, maxf(0.1, n.y)), -0.4, 0.4)
	return _ground_y


func _snap_to_ground(delta: float) -> void:
	var target_y := _sample_ground_y()
	global_position.y = lerpf(global_position.y, target_y + 0.02, minf(1.0, delta * 14.0))


func _animate_hollow(delta: float) -> void:
	if _model_root == null:
		return

	# Smooth turning arc yaw (angled slightly toward camera +Z so eyes remain readable)
	var cam_bias := -0.34 if cos(_facing_angle) >= 0.0 else 0.34
	_model_root.rotation.y = lerp_angle(_model_root.rotation.y, _facing_angle + cam_bias, minf(1.0, delta * (trait_turn_rate * 1.45)))

	var speed := absf(_vel.x)
	_walk_phase += delta * (2.2 + speed * 3.1)

	# Independent breathing cycle
	var breath := sin(_breathe_time)
	var breath_scale := 1.0 + breath * 0.032

	# Jump anticipation crouch / landing squash / attack coil
	var squash_y := 1.0
	if _jump_windup_timer > 0.0:
		var t := 1.0 - (_jump_windup_timer / maxf(_jump_windup_duration, 0.05))
		squash_y = lerpf(1.0, 0.74, sin(t * PI * 0.85))
	elif _state == AIState.ATTACK and _attack_phase == 0:
		squash_y = 0.78 + sin(_time * 22.0) * 0.03
	elif _is_airborne:
		squash_y = 1.14
	elif _land_squash > 0.01:
		squash_y = 1.0 - _land_squash * 0.22

	var stretch_xz := 1.0 / sqrt(maxf(squash_y, 0.5))
	_model_root.scale = _model_root.scale.lerp(
		Vector3(stretch_xz * breath_scale, squash_y * breath_scale, stretch_xz * breath_scale),
		minf(1.0, delta * 14.0)
	)

	# Spring-damped body lean from acceleration, slope, & state posture
	var bob := absf(sin(_walk_phase)) * clampf(speed * 0.030, 0.0, 0.075) if not _is_airborne else 0.0
	_model_root.position.y = bob + breath * 0.012
	var target_hunch := -0.06 - clampf(_accel.x * 0.014 * _dir, -0.18, 0.18) - _slope_pitch * 0.35 * _dir
	match _state:
		AIState.INVESTIGATE, AIState.FOLLOW:
			target_hunch -= 0.10
		AIState.CHASE:
			target_hunch -= 0.18
		AIState.ATTACK:
			target_hunch = 0.26 if _attack_phase == 0 else -0.32
		AIState.RETREAT:
			target_hunch = 0.22
		AIState.RECOVER:
			target_hunch = -0.14 + breath * 0.06
	var st := step_spring(_body_tilt, _body_tilt_vel, target_hunch, 62.0, 10.5, delta)
	_body_tilt = st.x
	_body_tilt_vel = st.y
	_model_root.rotation.z = _body_tilt

	# Legs
	var stride := sin(_walk_phase) * clampf(speed * 0.26, 0.0, 0.68)
	if _is_airborne:
		stride = 0.42
	if _leg_l != null:
		_leg_l.rotation.z = lerpf(_leg_l.rotation.z, stride, minf(1.0, delta * 16.0))
	if _leg_r != null:
		_leg_r.rotation.z = lerpf(_leg_r.rotation.z, -stride, minf(1.0, delta * 16.0))

	# Spring-damper secondary motion on thin hanging arms
	var arm_lag := clampf(-_accel.x * 0.025 * _dir, -0.42, 0.42)
	var target_arm_l := -stride * 0.72 + arm_lag + breath * 0.06
	var target_arm_r := stride * 0.72 + arm_lag - breath * 0.06
	if _state == AIState.RETREAT:
		target_arm_l = -0.88
		target_arm_r = -0.88
	elif _state == AIState.ATTACK and _attack_phase == 0:
		target_arm_l = 0.78
		target_arm_r = 0.65
	elif _state == AIState.ATTACK and _attack_phase == 1:
		target_arm_l = -1.15
		target_arm_r = -0.95

	var sal := step_spring(_arm_l_rot, _arm_l_vel, target_arm_l, 46.0, 7.8, delta)
	_arm_l_rot = sal.x
	_arm_l_vel = sal.y
	var sar := step_spring(_arm_r_rot, _arm_r_vel, target_arm_r, 46.0, 7.8, delta)
	_arm_r_rot = sar.x
	_arm_r_vel = sar.y
	if _arm_l != null:
		_arm_l.rotation.z = _arm_l_rot
	if _arm_r != null:
		_arm_r.rotation.z = _arm_r_rot

	# Procedural spring-damped head tracking
	if _head_pivot != null:
		_head_pivot.rotation.y = _head_yaw
		_head_pivot.rotation.x = _head_roll
		_head_pivot.rotation.z = _head_pitch * 0.65

	# Expressive eyes & blinking
	_blink_timer -= delta
	var eye_scale_y := 1.0
	if _blink_timer < 0.14:
		eye_scale_y = 0.18
		if _blink_timer <= 0.0:
			_blink_timer = randf_range(2.2, 5.4)
	elif _state == AIState.LISTEN or _state == AIState.INVESTIGATE:
		eye_scale_y = 1.24
	elif _state == AIState.ATTACK:
		eye_scale_y = 1.35 if _attack_phase == 0 else 0.85
	elif _state == AIState.RETREAT:
		eye_scale_y = 0.52

	if _eye_l != null:
		_eye_l.scale.y = lerpf(_eye_l.scale.y, 1.18 * eye_scale_y, minf(1.0, delta * 16.0))
	if _eye_r != null:
		_eye_r.scale.y = lerpf(_eye_r.scale.y, 1.18 * eye_scale_y, minf(1.0, delta * 16.0))

	var eye_col := Color(0.62, 0.38, 0.96).lerp(Color(0.95, 0.28, 0.48), _telegraph_amount)
	_eye_mat.emission = eye_col
	var target_eye_energy := 2.0 + _telegraph_amount * 2.2
	if _state == AIState.RETREAT:
		target_eye_energy = 1.05
	_eye_mat.emission_energy_multiplier = lerpf(_eye_mat.emission_energy_multiplier, target_eye_energy, minf(1.0, delta * 7.0))
	if _eye_light != null:
		_eye_light.light_color = eye_col
		_eye_light.light_energy = 0.36 + _telegraph_amount * 0.55

	if _body_mat != null:
		_body_mat.set_shader_parameter("recoil_amount", _recoil_amount)
		_body_mat.set_shader_parameter("telegraph_amount", _telegraph_amount)
		_body_mat.set_shader_parameter("purify_amount", clampf(purify_progress, 0.0, 1.0))

	if _telegraph_ring != null:
		if _state == AIState.ATTACK and _attack_phase == 0:
			_telegraph_ring.visible = true
			var s := lerpf(1.35, 0.45, _telegraph_amount)
			_telegraph_ring.scale = Vector3.ONE * s
			_telegraph_ring_mat.albedo_color.a = clampf(_telegraph_amount * 0.78, 0.0, 0.78)
		else:
			_telegraph_ring.visible = false


func _on_combat_damaged(_amount: float, hit_pos: Vector3, _knockback: Vector3, _source: String) -> void:
	# Hollow retreats cautiously after receiving damage
	var away_x := global_position.x - hit_pos.x
	if absf(away_x) < 0.05:
		away_x = 1.0
	_dir = signf(away_x)
	_is_airborne = true
	_vel.y = maxf(_vel.y, 2.2)
	_enter_state_immediate(AIState.RETREAT, randf_range(0.95, 1.45))


func repel_from(burst_origin: Vector3) -> void:
	var away_x := global_position.x - burst_origin.x
	if absf(away_x) < 0.05:
		away_x = 1.0
	_dir = signf(away_x)
	_vel = Vector3(_dir * 9.6, 2.4, 0.0)
	_is_airborne = true
	_recoil_amount = 1.0
	_telegraph_amount = 0.0
	_enter_state_immediate(AIState.RETREAT, randf_range(1.6, 2.3))
