extends ShadowEnemyBase
## ENEMY C — THE THORN CRAWLER
## Dark insect-like forest creature with articulated 6-leg 2-bone IK terrain adaptation,
## full 9-state AI, organic scuttling momentum, spring-damped carapace suspension &
## mandibles, jump anticipation, and telegraphed rear-up thorn pounce attacks.

const CRAWLER_MODEL_PATH := "res://assets/models/enemy_thorn_crawler.glb"
const SHADOW_SHADER_PATH := "res://assets/shaders/shadow_creature.gdshader"
const FEMUR_LEN := 0.42
const TIBIA_LEN := 0.52

@export var crawl_speed: float = 2.1
@export var chase_speed: float = 3.75
@export var retreat_speed: float = 3.9

var _gait_phase: float = 0.0
var _ground_y: float = 0.0

# Spring-damper body suspension & secondary mandible/thorn springs
var _susp_y: float = 0.58
var _susp_vy: float = 0.0
var _pitch_spring: float = 0.0
var _pitch_v: float = 0.0
var _mandible_angle: float = 0.0
var _mandible_vel: float = 0.0

var _model_root: Node3D
var _body_pivot: Node3D
var _shell_mat: ShaderMaterial
var _thorn_mat: ShaderMaterial
var _eye_mat: StandardMaterial3D
var _eye_light: OmniLight3D
var _telegraph_ring: MeshInstance3D
var _telegraph_ring_mat: StandardMaterial3D

var _legs: Array[Dictionary] = []
var _mandibles: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("enemies")
	max_hp = 70.0
	hp = max_hp
	damage_resistance = 0.45 # Protected by thorn armor until weak point is exposed
	detect_radius = 7.4
	hearing_radius = 10.0
	personal_space_radius = 1.75
	_ground_y = global_position.y
	_init_individuality([Personality.AGGRESSIVE, Personality.STALKER, Personality.CURIOUS])
	_pick_new_wander_target()
	_build_visual()
	_build_floating_hp_bar(1.45)


func _build_visual() -> void:
	var scene: PackedScene = load(CRAWLER_MODEL_PATH)
	if scene != null:
		_model_root = scene.instantiate() as Node3D
		add_child(_model_root)
	else:
		_model_root = Node3D.new()
		add_child(_model_root)

	var sh: Shader = load(SHADOW_SHADER_PATH)
	if sh != null:
		_shell_mat = ShaderMaterial.new()
		_shell_mat.shader = sh
		_shell_mat.set_shader_parameter("core_color", Color(0.035, 0.031, 0.071))   # #090812
		_shell_mat.set_shader_parameter("mid_color", Color(0.063, 0.094, 0.169))    # #10182B
		_shell_mat.set_shader_parameter("rim_color", Color(0.188, 0.125, 0.267))    # #302044
		_shell_mat.set_shader_parameter("accent_color", Color(0.471, 0.169, 0.271)) # #782B45
		_shell_mat.set_shader_parameter("rim_strength", 0.90)
		_shell_mat.set_shader_parameter("breathe_amp", 0.009)
		_shell_mat.set_shader_parameter("breathe_speed", trait_breathe_freq)

		_thorn_mat = ShaderMaterial.new()
		_thorn_mat.shader = sh
		_thorn_mat.set_shader_parameter("core_color", Color(0.090, 0.075, 0.157))   # #171328
		_thorn_mat.set_shader_parameter("mid_color", Color(0.188, 0.125, 0.267))    # #302044
		_thorn_mat.set_shader_parameter("rim_color", Color(0.471, 0.169, 0.271))    # #782B45
		_thorn_mat.set_shader_parameter("accent_color", Color(0.68, 0.22, 0.36))
		_thorn_mat.set_shader_parameter("rim_strength", 1.15)
		_thorn_mat.set_shader_parameter("breathe_amp", 0.005)
		_thorn_mat.set_shader_parameter("breathe_speed", trait_breathe_freq)

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.88, 0.30, 0.48)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.92, 0.28, 0.48)
	_eye_mat.emission_energy_multiplier = 3.4
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_bind_model_nodes(_model_root)
	_register_legs()

	# Subtle crimson telegraph ring for rear-up pounce anticipation
	_telegraph_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.52
	torus.outer_radius = 0.64
	torus.rings = 18
	torus.ring_segments = 8
	_telegraph_ring.mesh = torus
	_telegraph_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_telegraph_ring.position = Vector3(0.0, 0.58, 0.0)
	_telegraph_ring_mat = StandardMaterial3D.new()
	_telegraph_ring_mat.albedo_color = Color(0.76, 0.22, 0.38, 0.0)
	_telegraph_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_ring_mat.emission_enabled = true
	_telegraph_ring_mat.emission = Color(0.85, 0.24, 0.42)
	_telegraph_ring_mat.emission_energy_multiplier = 3.0
	_telegraph_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_ring.material_override = _telegraph_ring_mat
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(0.78, 0.24, 0.40)
	_eye_light.light_energy = 0.50
	_eye_light.omni_range = 3.4
	_eye_light.position = Vector3(0.0, 0.55, 0.40)
	add_child(_eye_light)


func _bind_model_nodes(node: Node) -> void:
	if node == null:
		return
	var n: String = node.name
	if n == "BodyPivot" and node is Node3D:
		_body_pivot = node as Node3D
	elif n.begins_with("Mandible") and node is Node3D:
		var side := 1.0 if n.ends_with("L") or _mandibles.size() % 2 == 0 else -1.0
		_mandibles.append({"node": node as Node3D, "base_rot": (node as Node3D).rotation, "side": side})

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if n == "EyeL" or n == "EyeR":
			mi.material_override = _eye_mat
		elif n.begins_with("Thorn") or n.begins_with("Mandible") or n.begins_with("Tibia") or n.begins_with("KneeSpur"):
			if _thorn_mat != null:
				mi.material_override = _thorn_mat
		elif _shell_mat != null:
			mi.material_override = _shell_mat

	for child in node.get_children():
		_bind_model_nodes(child)


func _register_legs() -> void:
	if _body_pivot == null:
		return
	var x_offsets := [0.28, -0.02, -0.34]
	for side_tag in ["Front", "Back"]:
		var z_sign := 1.0 if side_tag == "Front" else -1.0
		for li in range(3):
			var hip: Node3D = _body_pivot.get_node_or_null("Hip_%s_%d" % [side_tag, li]) as Node3D
			if hip == null:
				continue
			var knee: Node3D = hip.get_node_or_null("Knee_%s_%d" % [side_tag, li]) as Node3D
			if knee == null:
				continue
			var tripod := 0.0 if ((side_tag == "Front" and li % 2 == 0) or (side_tag == "Back" and li % 2 == 1)) else PI
			_legs.append({
				"hip": hip,
				"knee": knee,
				"local_x": float(x_offsets[li]),
				"index": li,
				"z_sign": z_sign,
				"phase": tripod + float(li) * 0.24,
				"foot_y": global_position.y,
			})


func _on_state_entered(new_state: AIState) -> void:
	match new_state:
		AIState.WANDER:
			_pick_new_wander_target()
		AIState.ATTACK:
			_attack_phase = 0
			_attack_phase_timer = lerpf(0.62, 0.48, clampf(trait_aggression - 0.5, 0.0, 1.0))
			_telegraph_sfx_played = false
			if _player_ref != null and absf(_to_player.x) > 0.08:
				_dir = signf(_to_player.x)
		AIState.RETREAT:
			_telegraph_amount = 0.0


func _pick_new_wander_target() -> void:
	var n := smooth_noise(_time * 0.28, noise_seed_a)
	var span := patrol_range * randf_range(0.38, 0.96)
	var cx := _origin.x + clampf(n * 1.4, -1.0, 1.0) * span
	if absf(cx - global_position.x) < 1.3:
		cx = _origin.x - signf(global_position.x - _origin.x + 0.01) * randf_range(1.6, patrol_range * 0.85)
	_wander_target = Vector3(clampf(cx, _origin.x - patrol_range, _origin.x + patrol_range), _origin.y, 0.0)


func _physics_process(delta: float) -> void:
	_update_floating_hp_bar(delta)
	if is_purifying:
		_step_purification(delta, 2, 18.0)
		_adapt_body_and_legs(delta, false)
		return
	_tick_reaction_and_timers(delta)
	_sample_player_perception(delta, Vector3(0.0, 0.45, 0.0))

	_prev_vel = _vel
	var desired_vx := 0.0
	var accel_rate := 8.5
	var decel_rate := 11.5
	_has_look_target = false

	# Handle jump anticipation wind-up before pounce/hop launch
	if _jump_windup_timer > 0.0:
		_jump_windup_timer = maxf(0.0, _jump_windup_timer - delta)
		_vel.x = move_toward(_vel.x, 0.0, 16.0 * delta)
		if _jump_windup_timer <= 0.0:
			_vel = _jump_queued_vel
			_is_airborne = true

	if _jump_windup_timer <= 0.0:
		match _state:
			AIState.IDLE:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 3.0)
				desired_vx = 0.0
				if _player_ref != null and not _player_hidden and _player_dist < detect_radius and absf(_to_player.y) < 3.4:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.65)
				elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.36:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.85)
				elif _state_time >= _state_duration:
					_request_state(AIState.WANDER, 0.25)

			AIState.WANDER:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.8)
				var dx := _wander_target.x - global_position.x
				# Insectoid irregular scuttling burst cadence via smooth procedural noise
				var burst_wave := 0.72 + 0.42 * smooth_noise(_time * 1.15, noise_seed_a)
				if absf(dx) > 0.40:
					_steer_facing(dx, delta)
					var approach := clampf(absf(dx) / 1.5, 0.28, 1.0)
					var align := maxf(0.12, _facing_alignment(dx))
					desired_vx = signf(dx) * crawl_speed * trait_speed_mult * burst_wave * approach * align
					accel_rate = 8.0
				else:
					desired_vx = 0.0
					if _state_time > 0.55:
						_request_state(AIState.IDLE if randf() < 0.6 else AIState.LISTEN, 0.25)

				var md := signf(desired_vx) if absf(desired_vx) > 0.05 else _dir
				if not _has_ground_at(md * 0.92, 0.85, 2.2) or _has_wall_ahead(md, 0.90):
					desired_vx = 0.0
					_wander_target.x = clampf(global_position.x - md * randf_range(1.8, patrol_range * 0.85), _origin.x - patrol_range, _origin.x + patrol_range)
					_request_state(AIState.LISTEN, 0.20)

				if _player_ref != null and not _player_hidden and _player_dist < detect_radius and absf(_to_player.y) < 3.4:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.60)
				elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.38:
					_interest_pos = _player_ref.global_position
					_request_state(AIState.LISTEN, 0.80)
				elif _state_time >= _state_duration:
					_request_state(AIState.IDLE, 0.22)

			AIState.LISTEN:
				_telegraph_amount = move_toward(_telegraph_amount, 0.22, delta * 2.5)
				desired_vx = 0.0
				decel_rate = 14.0
				_has_look_target = true
				if _player_ref != null and (not _player_hidden or _player_noise > 0.35) and _player_dist < hearing_radius:
					_interest_pos = _player_ref.global_position
				_look_target = _interest_pos
				_steer_facing(_interest_pos.x - global_position.x, delta * 0.85)

				if _state_time >= _state_duration * 0.40:
					if _player_ref != null and not _player_hidden and _player_dist < detect_radius and absf(_to_player.y) < 3.2:
						_request_state(AIState.CHASE if personality == Personality.AGGRESSIVE else AIState.FOLLOW, 0.55)
					elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.32:
						_request_state(AIState.INVESTIGATE, 0.70)
				if _state_time >= _state_duration:
					_request_state(AIState.WANDER, 0.25)

			AIState.INVESTIGATE:
				_telegraph_amount = move_toward(_telegraph_amount, 0.32, delta * 2.4)
				_has_look_target = true
				if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
					_interest_pos = _player_ref.global_position
				_look_target = _interest_pos
				var dx := _interest_pos.x - global_position.x
				var within_home := absf(global_position.x - _origin.x) < patrol_range + 3.4
				if absf(dx) > 0.6 and within_home:
					_steer_facing(dx, delta)
					var md := signf(dx)
					if _has_ground_at(md * 0.90, 0.85, 2.2) and not _has_wall_ahead(md, 0.88):
						desired_vx = md * crawl_speed * 1.18 * trait_speed_mult * maxf(0.15, _facing_alignment(dx))
						accel_rate = 9.5

				if _player_ref != null and not _player_hidden and _player_dist < detect_radius * 0.82 and absf(_to_player.y) < 3.2:
					_request_state(AIState.FOLLOW if _player_dist > 3.8 else AIState.CHASE, 0.55)
				elif _player_hidden or _state_time >= _state_duration or absf(dx) <= 0.6:
					_request_state(AIState.LISTEN, 0.45)

			AIState.FOLLOW:
				_telegraph_amount = move_toward(_telegraph_amount, 0.42, delta * 2.5)
				if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.2 or absf(_to_player.y) > 4.0:
					_request_state(AIState.LISTEN, 0.50)
				else:
					_has_look_target = true
					_look_target = _player_ref.global_position + Vector3(0.0, 0.35, 0.0)
					_interest_pos = _player_ref.global_position
					var dx := _to_player.x
					_steer_facing(dx, delta)
					var stalk_dist := 3.4 + smooth_noise(_time * 0.8, noise_seed_b) * 0.6
					var within_home := absf(global_position.x - _origin.x) < patrol_range + 3.8
					if absf(dx) > stalk_dist and within_home:
						var md := signf(dx)
						if _has_ground_at(md * 0.90, 0.85, 2.2) and not _has_wall_ahead(md, 0.85):
							desired_vx = md * crawl_speed * 1.25 * trait_speed_mult * maxf(0.2, _facing_alignment(dx))
							accel_rate = 10.5
					if _player_dist < 4.2 * trait_aggression:
						_request_state(AIState.CHASE, 0.50)
					elif _state_time >= _state_duration:
						_request_state(AIState.CHASE if trait_aggression > 0.9 else AIState.LISTEN, 0.45)

			AIState.CHASE:
				_telegraph_amount = move_toward(_telegraph_amount, 0.60, delta * 2.6)
				if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.6 or absf(_to_player.y) > 4.2 or absf(global_position.x - _origin.x) > patrol_range + 4.4:
					_request_state(AIState.INVESTIGATE, 0.50)
				else:
					_has_look_target = true
					_look_target = _player_ref.global_position + Vector3(0.0, 0.35, 0.0)
					_interest_pos = _player_ref.global_position
					var dx := _to_player.x
					_steer_facing(dx, delta)
					var md := signf(dx) if absf(dx) > 0.1 else _dir
					if _has_ground_at(md * 0.88, 0.85, 2.2) and not _has_wall_ahead(md, 0.82):
						desired_vx = md * chase_speed * trait_speed_mult * maxf(0.12, _facing_alignment(dx))
						accel_rate = 13.0
					elif not _is_airborne and _has_wall_ahead(md, 0.85) and _to_player.y > 0.35 and _to_player.y < 1.9:
						_begin_jump_anticipation(Vector3(md * 3.6, 5.8, 0.0), 0.20)

					if _player_dist < 2.45 and absf(_to_player.y) < 1.9 and _attack_cooldown <= 0.0 and not _is_airborne:
						_request_state(AIState.ATTACK, 0.30)

			AIState.ATTACK:
				_has_look_target = true
				if _player_ref != null:
					_look_target = _player_ref.global_position + Vector3(0.0, 0.3, 0.0)
				_attack_phase_timer -= delta
				if _attack_phase == 0:
					# Readable rear-up wind-up: front legs lift, carapace pitches back, thorns flare crimson
					var windup_dur := lerpf(0.62, 0.48, clampf(trait_aggression - 0.5, 0.0, 1.0))
					_telegraph_amount = clampf(1.0 - (_attack_phase_timer / maxf(windup_dur, 0.1)), 0.32, 1.0)
					_play_telegraph_cue(0.48, -10.0)
					if _player_ref != null and _attack_phase_timer > 0.18 and absf(_to_player.x) > 0.1:
						_steer_facing(_to_player.x, delta * 1.4)
					desired_vx = -_dir * 0.85
					accel_rate = 10.0
					if _attack_phase_timer <= 0.0:
						_attack_phase = 1
						_attack_phase_timer = 0.42
						_vel = Vector3(_dir * (6.6 * trait_speed_mult), 3.6, 0.0)
						_is_airborne = true
						AudioManager.play_sfx("step", -6.0, 0.58)
				else:
					_telegraph_amount = 1.0
					if _attack_phase_timer <= 0.0:
						_attack_cooldown = randf_range(1.25, 1.80)
						_enter_state_immediate(AIState.RECOVER)

			AIState.RETREAT:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 4.0)
				var away := -signf(_to_player.x) if (_player_ref != null and absf(_to_player.x) > 0.08) else -_dir
				if _has_ground_at(away * 0.88, 0.85, 2.2) and not _has_wall_ahead(away, 0.85):
					desired_vx = away * retreat_speed * trait_speed_mult * (0.65 if _state_time < 0.7 else 1.0)
					accel_rate = 12.0
				else:
					desired_vx = 0.0
					decel_rate = 14.0
				if _state_time >= _state_duration:
					_enter_state_immediate(AIState.RECOVER)

			AIState.RECOVER:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.4)
				desired_vx = 0.0
				decel_rate = 10.0
				if _state_time >= _state_duration:
					_request_state(AIState.LISTEN if _awareness > 0.25 else AIState.IDLE, 0.35)

		var sep := _compute_soft_separation(false)
		var target_vx := desired_vx + sep.x
		var rate := accel_rate if absf(target_vx) > absf(_vel.x) else decel_rate
		if _state == AIState.ATTACK and _attack_phase == 1:
			_vel.x = move_toward(_vel.x, 0.0, 6.0 * delta)
		else:
			_vel.x = move_toward(_vel.x, target_vx, rate * delta)

	if not _is_airborne and absf(_vel.x) > 0.08:
		var sd := signf(_vel.x)
		if not _has_ground_at(sd * 0.80, 0.85, 2.2) or _has_wall_ahead(sd, 0.78):
			_vel.x = move_toward(_vel.x, 0.0, 26.0 * delta)

	global_position.x += _vel.x * delta
	if _is_airborne:
		_vel.y -= 19.0 * delta
		global_position.y += _vel.y * delta
		var gy := _sample_center_ground_y()
		if _vel.y <= 0.0 and global_position.y <= gy + 0.04:
			global_position.y = gy
			_vel.y = 0.0
			_is_airborne = false
			_land_squash = 1.0

	_accel = (_vel - _prev_vel) / maxf(delta, 0.001)
	global_position.z = 0.0
	_gait_phase += delta * (2.0 + absf(_vel.x) * 4.3)

	_evaluate_player_contact(
		1.02 if (_state == AIState.ATTACK and _attack_phase == 1) else 0.92,
		1.90,
		Vector3(0.0, 0.45, 0.0),
		_state == AIState.ATTACK and _attack_phase == 1
	)
	_adapt_body_and_legs(delta, _state == AIState.RETREAT and _state_time < 0.9)


func _sample_center_ground_y() -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return _ground_y
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 0.9, 0.0), global_position + Vector3(0.0, -2.4, 0.0))
	var h: Dictionary = space.intersect_ray(q)
	if not h.is_empty():
		_ground_y = (h["position"] as Vector3).y
	return _ground_y


func _adapt_body_and_legs(delta: float, curled: bool) -> void:
	if _model_root == null or _body_pivot == null:
		return

	# Smooth turning arc yaw
	var cam_bias := -0.22 if cos(_facing_angle) >= 0.0 else 0.22
	_model_root.rotation.y = lerp_angle(_model_root.rotation.y, _facing_angle + cam_bias, minf(1.0, delta * (trait_turn_rate * 1.45)))

	# Sample front and rear terrain height for uneven root/slope adaptation
	var space := get_world_3d().direct_space_state
	var front_y := global_position.y
	var rear_y := global_position.y
	var has_front := false
	var has_rear := false

	if space != null and not _is_airborne:
		var pf := global_position + Vector3(_dir * 0.48, 0.95, 0.0)
		var qf := PhysicsRayQueryParameters3D.create(pf, pf + Vector3(0.0, -2.5, 0.0))
		var hf: Dictionary = space.intersect_ray(qf)
		if not hf.is_empty():
			front_y = (hf["position"] as Vector3).y
			has_front = true

		var pr := global_position + Vector3(-_dir * 0.48, 0.95, 0.0)
		var qr := PhysicsRayQueryParameters3D.create(pr, pr + Vector3(0.0, -2.5, 0.0))
		var hr: Dictionary = space.intersect_ray(qr)
		if not hr.is_empty():
			rear_y = (hr["position"] as Vector3).y
			has_rear = true

	var ground_y := global_position.y
	if has_front and has_rear:
		ground_y = (front_y + rear_y) * 0.5
	elif has_front:
		ground_y = front_y
	elif has_rear:
		ground_y = rear_y

	if not _is_airborne:
		global_position.y = lerpf(global_position.y, ground_y, minf(1.0, delta * 14.0))

	# Spring-damper carapace suspension with breathing, crouch anticipation, & landing squash
	var breath := sin(_breathe_time)
	var target_clearance := 0.58 + sin(_gait_phase * 2.0) * 0.025 + breath * 0.018
	if curled:
		target_clearance = 0.27
	elif _jump_windup_timer > 0.0:
		target_clearance = 0.34
	elif _state == AIState.LISTEN:
		target_clearance = 0.46 + breath * 0.010
	elif _state == AIState.ATTACK and _attack_phase == 0:
		target_clearance = 0.68 + sin(_time * 20.0) * 0.02
	elif _land_squash > 0.01:
		target_clearance -= _land_squash * 0.20

	var sy := step_spring(_susp_y, _susp_vy, target_clearance, 72.0, 11.0, delta)
	_susp_y = sy.x
	_susp_vy = sy.y
	_body_pivot.position.y = _susp_y

	# Spring-damped slope & rear-up pitch
	var slope_pitch := 0.0
	if has_front and has_rear:
		slope_pitch = clampf(atan2(front_y - rear_y, 0.96), -0.52, 0.52)
	var target_pitch := slope_pitch - clampf(_accel.x * 0.010 * _dir, -0.14, 0.14)
	if _state == AIState.ATTACK and _attack_phase == 0:
		target_pitch += 0.38 # Threatening rear-up anticipation
	elif _state == AIState.ATTACK and _attack_phase == 1:
		target_pitch -= 0.22
	elif _state == AIState.LISTEN:
		target_pitch -= 0.10

	var sp := step_spring(_pitch_spring, _pitch_v, target_pitch, 58.0, 10.0, delta)
	_pitch_spring = sp.x
	_pitch_v = sp.y
	_body_pivot.rotation.z = _pitch_spring

	# Secondary spring motion for mandibles
	var target_mand := breath * 0.06
	if _state == AIState.LISTEN or _state == AIState.INVESTIGATE:
		target_mand = 0.14 + smooth_noise(_time * 4.5, noise_seed_b) * 0.10
	elif _state == AIState.ATTACK:
		target_mand = 0.36 if _attack_phase == 0 else -0.22
	var sm := step_spring(_mandible_angle, _mandible_vel, target_mand, 65.0, 8.5, delta)
	_mandible_angle = sm.x
	_mandible_vel = sm.y
	for m in _mandibles:
		var mn: Node3D = m["node"]
		if is_instance_valid(mn):
			var br: Vector3 = m["base_rot"]
			mn.rotation.y = br.y + _mandible_angle * float(m["side"])

	# Procedural 2-bone analytical IK for all 6 articulated legs
	var speed_ratio := clampf(absf(_vel.x) / maxf(crawl_speed, 0.1), 0.0, 1.5)
	var rearing := _state == AIState.ATTACK and _attack_phase == 0
	for leg in _legs:
		var hip: Node3D = leg["hip"]
		var knee: Node3D = leg["knee"]
		var lx: float = leg["local_x"]
		var li: int = leg["index"]
		var z_sign: float = leg["z_sign"]
		var phase: float = _gait_phase + float(leg["phase"])

		var stride_x := sin(phase) * 0.18 * speed_ratio
		var lift_y := maxf(0.0, cos(phase)) * 0.17 * speed_ratio
		if curled or _is_airborne:
			stride_x = 0.0
			lift_y = 0.24
		elif rearing and li == 0:
			# Front legs raise up in readable attack anticipation
			stride_x = 0.24
			lift_y = 0.46 + sin(_time * 16.0 + z_sign) * 0.06

		var foot_world_x := global_position.x + (lx + stride_x) * _dir
		var foot_world_z := z_sign * 0.42
		var target_ground_y := ground_y
		if space != null and not curled and not _is_airborne and not (rearing and li == 0):
			var ray_from := Vector3(foot_world_x, global_position.y + 1.0, foot_world_z * 0.4)
			var q_leg := PhysicsRayQueryParameters3D.create(ray_from, ray_from + Vector3(0.0, -2.5, 0.0))
			var h_leg: Dictionary = space.intersect_ray(q_leg)
			if not h_leg.is_empty():
				target_ground_y = (h_leg["position"] as Vector3).y

		var smooth_fy: float = lerpf(float(leg["foot_y"]), target_ground_y, minf(1.0, delta * 18.0))
		leg["foot_y"] = smooth_fy

		var hip_world_y := global_position.y + _body_pivot.position.y + 0.02
		var dx := stride_x + (0.08 if lx > 0.1 else (-0.08 if lx < -0.15 else 0.0))
		var dy := (smooth_fy + lift_y) - hip_world_y
		dy = clampf(dy, -(FEMUR_LEN + TIBIA_LEN - 0.06), -0.06)

		var dist := sqrt(dx * dx + dy * dy)
		dist = clampf(dist, 0.18, FEMUR_LEN + TIBIA_LEN - 0.02)

		var cos_a := clampf((FEMUR_LEN * FEMUR_LEN + dist * dist - TIBIA_LEN * TIBIA_LEN) / (2.0 * FEMUR_LEN * dist), -1.0, 1.0)
		var ang_a := acos(cos_a)
		var cos_b := clampf((FEMUR_LEN * FEMUR_LEN + TIBIA_LEN * TIBIA_LEN - dist * dist) / (2.0 * FEMUR_LEN * TIBIA_LEN), -1.0, 1.0)
		var ang_b := acos(cos_b)

		var base_ang := atan2(dx, -dy)
		var bend_dir := 1.0 if lx >= 0.0 else -1.0
		hip.rotation.z = base_ang + bend_dir * ang_a
		hip.rotation.x = z_sign * (0.72 if curled else 0.42)
		knee.rotation.z = -bend_dir * (PI - ang_b)

	# Expose weak point temporarily during RECOVER after charging!
	weak_point_exposed = (_state == AIState.RECOVER)

	# Update shaders & telegraph visuals
	if _shell_mat != null:
		_shell_mat.set_shader_parameter("telegraph_amount", _telegraph_amount * 0.72 + (0.45 if weak_point_exposed else 0.0))
		_shell_mat.set_shader_parameter("recoil_amount", _recoil_amount)
		_shell_mat.set_shader_parameter("purify_amount", clampf(purify_progress, 0.0, 1.0))
	if _thorn_mat != null:
		_thorn_mat.set_shader_parameter("telegraph_amount", _telegraph_amount)
		_thorn_mat.set_shader_parameter("recoil_amount", _recoil_amount)
		_thorn_mat.set_shader_parameter("purify_amount", clampf(purify_progress, 0.0, 1.0))
	if _eye_light != null:
		_eye_light.light_energy = 0.46 + _telegraph_amount * 0.75

	if _telegraph_ring != null:
		if _state == AIState.ATTACK and _attack_phase == 0:
			_telegraph_ring.visible = true
			var s := lerpf(1.42, 0.46, _telegraph_amount)
			_telegraph_ring.scale = Vector3.ONE * s
			_telegraph_ring_mat.albedo_color.a = clampf(_telegraph_amount * 0.82, 0.0, 0.82)
		else:
			_telegraph_ring.visible = false


func repel_from(burst_origin: Vector3) -> void:
	var away_x := global_position.x - burst_origin.x
	if absf(away_x) < 0.05:
		away_x = 1.0
	_vel = Vector3(signf(away_x) * 8.8, 2.2, 0.0)
	_is_airborne = true
	_recoil_amount = 1.0
	_telegraph_amount = 0.0
	_enter_state_immediate(AIState.RETREAT, randf_range(1.7, 2.4))
