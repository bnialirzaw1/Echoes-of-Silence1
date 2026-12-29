extends ShadowEnemyBase
## Forest Shadow Enemy — "wisp" (floating shadow spirit) or "stalker" (patrolling thorn shade).
## Upgraded to full 9-state AI, organic curved/momentum motion, reaction delays,
## spring-damped secondary spikes, and telegraphed attacks.

@export var enemy_type: String = "wisp" # "wisp" or "stalker"
@export var patrol_speed: float = 2.4
@export var chase_speed: float = 4.4

var _lunge_dir: Vector3 = Vector3.RIGHT
var _mesh_root: Node3D
var _spikes: Array[Dictionary] = []
var _core_mat: StandardMaterial3D
var _eye_light: OmniLight3D


func _ready() -> void:
	add_to_group("enemies")
	_init_individuality([Personality.CURIOUS, Personality.STALKER, Personality.AGGRESSIVE])
	_build_visual()


func _build_visual() -> void:
	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	_core_mat = StandardMaterial3D.new()
	if enemy_type == "wisp":
		_core_mat.albedo_color = Color(0.14, 0.05, 0.22)
		_core_mat.emission_enabled = true
		_core_mat.emission = Color(0.75, 0.18, 0.45)
		_core_mat.emission_energy_multiplier = 1.6
	else:
		_core_mat.albedo_color = Color(0.12, 0.07, 0.14)
		_core_mat.emission_enabled = true
		_core_mat.emission = Color(0.88, 0.26, 0.18)
		_core_mat.emission_energy_multiplier = 1.3
	_core_mat.roughness = 0.35

	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42 if enemy_type == "wisp" else 0.52
	sm.height = 0.84 if enemy_type == "wisp" else 0.96
	body.mesh = sm
	body.material_override = _core_mat
	_mesh_root.add_child(body)

	for i in range(5):
		var spike := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.14
		cm.height = 0.55
		cm.radial_segments = 6
		spike.mesh = cm
		spike.material_override = _core_mat
		var ang := i * TAU / 5.0
		spike.position = Vector3(cos(ang) * 0.42, sin(ang) * 0.42, 0.0)
		spike.rotation.z = ang - PI * 0.5
		_mesh_root.add_child(spike)
		_spikes.append({"node": spike, "base_z": ang - PI * 0.5, "rot": 0.0, "vel": 0.0, "seed": randf_range(0.0, TAU)})

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.45, 0.35)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.35, 0.25)
	eye_mat.emission_energy_multiplier = 3.2
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.07
		em.height = 0.14
		eye.mesh = em
		eye.material_override = eye_mat
		eye.position = Vector3(0.22 * side, 0.08, 0.34)
		_mesh_root.add_child(eye)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(0.92, 0.25, 0.38)
	_eye_light.light_energy = 0.85
	_eye_light.omni_range = 4.2
	add_child(_eye_light)


func _on_state_entered(new_state: AIState) -> void:
	if new_state == AIState.ATTACK:
		_attack_phase = 0
		_attack_phase_timer = 0.55
		_telegraph_sfx_played = false
		_lunge_dir = _to_player.normalized() if _to_player.length_squared() > 0.01 else Vector3(_dir, 0.0, 0.0)


func _physics_process(delta: float) -> void:
	_tick_reaction_and_timers(delta)
	_sample_player_perception(delta, Vector3.ZERO)

	_prev_vel = _vel
	var desired := Vector3.ZERO
	var smooth := 3.4
	var is_wisp := enemy_type == "wisp"

	match _state:
		AIState.IDLE:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 3.0)
			if is_wisp:
				desired = Vector3(smooth_noise(_time * 0.4, noise_seed_a) * 0.6, smooth_noise(_time * 0.5, noise_seed_b) * 0.5, 0.0)
			if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
				_interest_pos = _player_ref.global_position
				_request_state(AIState.LISTEN, 0.7)
			elif _state_time >= _state_duration:
				_request_state(AIState.WANDER, 0.25)

		AIState.WANDER:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 3.0)
			var t := _time * (0.55 * trait_speed_mult) + noise_seed_a * 0.1
			var tx := _origin.x + sin(t) * patrol_range * 0.85 + smooth_noise(_time * 0.6, noise_seed_b) * 1.1
			var ty := _origin.y + (cos(t * 1.35) * 1.15 if is_wisp else 0.0)
			desired = (Vector3(tx, ty, 0.0) - global_position) * 1.5
			if desired.length() > patrol_speed * trait_speed_mult:
				desired = desired.normalized() * (patrol_speed * trait_speed_mult)
			if absf(desired.x) > 0.1:
				_steer_facing(desired.x, delta)
			if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
				_interest_pos = _player_ref.global_position
				_request_state(AIState.LISTEN, 0.65)
			elif _state_time >= _state_duration:
				_request_state(AIState.IDLE, 0.25)

		AIState.LISTEN:
			_telegraph_amount = move_toward(_telegraph_amount, 0.2, delta * 2.5)
			if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
				_interest_pos = _player_ref.global_position
				_steer_facing(_to_player.x, delta)
				if _state_time > 0.45:
					_request_state(AIState.INVESTIGATE, 0.6)
			elif _state_time >= _state_duration:
				_request_state(AIState.WANDER, 0.3)

		AIState.INVESTIGATE:
			_telegraph_amount = move_toward(_telegraph_amount, 0.3, delta * 2.5)
			var to_i := _interest_pos - global_position
			to_i.z = 0.0
			if not is_wisp:
				to_i.y = 0.0
			if to_i.length() > 0.5:
				desired = to_i.normalized() * (patrol_speed * 1.1 * trait_speed_mult)
				_steer_facing(to_i.x, delta)
			if _player_ref != null and not _player_hidden and _player_dist < detect_radius * 0.8:
				_request_state(AIState.FOLLOW, 0.6)
			elif _state_time >= _state_duration or to_i.length() <= 0.5:
				_request_state(AIState.LISTEN, 0.4)

		AIState.FOLLOW:
			_telegraph_amount = move_toward(_telegraph_amount, 0.4, delta * 2.5)
			if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.0:
				_request_state(AIState.LISTEN, 0.5)
			else:
				var d := _to_player.normalized()
				if not is_wisp:
					d.y = 0.0
				desired = d * (patrol_speed * 1.2 * trait_speed_mult) if _player_dist > 3.2 else Vector3.ZERO
				_steer_facing(_to_player.x, delta)
				if _player_dist < 4.5 * trait_aggression:
					_request_state(AIState.CHASE, 0.55)

		AIState.CHASE:
			_telegraph_amount = move_toward(_telegraph_amount, 0.55, delta * 2.5)
			if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.5 or absf(global_position.x - _origin.x) > patrol_range + 5.0:
				_request_state(AIState.INVESTIGATE, 0.5)
			else:
				var d := _to_player.normalized()
				if not is_wisp:
					d = Vector3(signf(_to_player.x), 0.0, 0.0)
				desired = d * (chase_speed * trait_speed_mult)
				_steer_facing(_to_player.x, delta)
				if _player_dist < 2.6 and _attack_cooldown <= 0.0:
					_request_state(AIState.ATTACK, 0.30)

		AIState.ATTACK:
			_attack_phase_timer -= delta
			if _attack_phase == 0:
				_telegraph_amount = clampf(1.0 - _attack_phase_timer / 0.55, 0.3, 1.0)
				_play_telegraph_cue(0.66, -10.5)
				if _player_ref != null and _attack_phase_timer > 0.16:
					_lunge_dir = _to_player.normalized() if is_wisp else Vector3(signf(_to_player.x), 0.0, 0.0)
				desired = -_lunge_dir * 1.3
				smooth = 6.0
				if _attack_phase_timer <= 0.0:
					_attack_phase = 1
					_attack_phase_timer = 0.42
					_vel = _lunge_dir * (chase_speed * 2.0 * trait_speed_mult)
			else:
				_telegraph_amount = 1.0
				_vel = _vel.move_toward(Vector3.ZERO, 7.0 * delta)
				global_position += _vel * delta
				if _attack_phase_timer <= 0.0:
					_attack_cooldown = 1.4
					_enter_state_immediate(AIState.RECOVER)

		AIState.RETREAT:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 4.0)
			var away := -_to_player.normalized() if (_player_ref != null and _to_player.length_squared() > 0.01) else Vector3(-_dir, 0.0, 0.0)
			if not is_wisp:
				away.y = 0.0
			desired = away * 4.5
			if _state_time >= _state_duration:
				_enter_state_immediate(AIState.RECOVER)

		AIState.RECOVER:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.5)
			desired = Vector3.ZERO
			if _state_time >= _state_duration:
				_request_state(AIState.IDLE, 0.3)

	if not (_state == AIState.ATTACK and _attack_phase == 1):
		var sep := _compute_soft_separation(is_wisp)
		_vel = _vel.lerp(desired + sep, minf(1.0, delta * smooth))
		global_position += _vel * delta

	_accel = (_vel - _prev_vel) / maxf(delta, 0.001)
	global_position.z = 0.0

	_evaluate_player_contact(
		0.95,
		1.85,
		Vector3.ZERO,
		_state == AIState.ATTACK and _attack_phase == 1
	)

	# Breathing & spring-damped secondary spike motion
	var breath := 1.0 + sin(_breathe_time) * 0.045
	_mesh_root.scale = Vector3.ONE * breath * (0.88 if (_state == AIState.ATTACK and _attack_phase == 0) else 1.0)
	_mesh_root.rotation.y = lerp_angle(_mesh_root.rotation.y, _facing_angle * 0.25 + smooth_noise(_time * 0.9, noise_seed_a) * 0.22, minf(1.0, delta * 5.0))
	for sp in _spikes:
		var sn: Node3D = sp["node"]
		var target_r := clampf(-_accel.x * 0.03, -0.4, 0.4) + smooth_noise(_time * 1.5, float(sp["seed"])) * 0.16
		var res := step_spring(float(sp["rot"]), float(sp["vel"]), target_r, 34.0, 6.2, delta)
		sp["rot"] = res.x
		sp["vel"] = res.y
		sn.rotation.z = float(sp["base_z"]) + res.x
	_core_mat.emission_energy_multiplier = 1.45 + _telegraph_amount * 2.2 + _recoil_amount * 2.0


func repel_from(burst_origin: Vector3) -> void:
	var away := global_position - burst_origin
	away.z = 0.0
	if away.length_squared() < 0.01:
		away = Vector3.RIGHT
	_vel = away.normalized() * 11.2
	_recoil_amount = 1.0
	_telegraph_amount = 0.0
	_enter_state_immediate(AIState.RETREAT, 2.1)
