extends ShadowEnemyBase
## ENEMY B — THE WRAITH
## Floating shadow with flowing smoky fabric that drifts along organic curved
## underwater-ink paths with gentle vertical drift, stalks Lumi through a full
## 9-state AI, and performs clearly telegraphed curved lunge attacks.

const WRAITH_MODEL_PATH := "res://assets/models/enemy_wraith.glb"
const SHADOW_SHADER_PATH := "res://assets/shaders/shadow_creature.gdshader"
const WRAITH_INK_SHADER_PATH := "res://assets/shaders/wraith_ink.gdshader"

@export var drift_speed: float = 2.15
@export var stalk_speed: float = 2.65
@export var chase_speed: float = 3.55
@export var lunge_speed: float = 10.2
@export var strike_range: float = 4.6

var _lunge_dir: Vector3 = Vector3.RIGHT
var _orbit_side: float = 1.0

# Spring-damper secondary motion state (banking, pitch, smoky cloak lag, tendrils)
var _bank_rot: float = 0.0
var _bank_vel: float = 0.0
var _pitch_rot: float = 0.0
var _pitch_vel: float = 0.0
var _cloak_lag_x: float = 0.0
var _cloak_lag_vx: float = 0.0
var _tendrils: Array[Dictionary] = []

var _model_root: Node3D
var _hood_node: Node3D
var _hood_mat: ShaderMaterial
var _ink_mat: ShaderMaterial
var _eye_mat: StandardMaterial3D
var _eye_light: OmniLight3D
var _telegraph_ring: MeshInstance3D
var _telegraph_ring_mat: StandardMaterial3D
var _ink_particles: GPUParticles3D


func _ready() -> void:
	add_to_group("enemies")
	max_hp = 50.0
	hp = max_hp
	detect_radius = 9.4
	hearing_radius = 11.5
	personal_space_radius = 2.1
	_init_individuality([Personality.STALKER, Personality.AGGRESSIVE, Personality.CURIOUS])
	_orbit_side = 1.0 if randf() > 0.5 else -1.0
	_build_visual()
	_build_floating_hp_bar(1.55)


func _build_visual() -> void:
	var scene: PackedScene = load(WRAITH_MODEL_PATH)
	if scene != null:
		_model_root = scene.instantiate() as Node3D
		add_child(_model_root)
	else:
		_model_root = Node3D.new()
		add_child(_model_root)

	var sh_core: Shader = load(SHADOW_SHADER_PATH)
	if sh_core != null:
		_hood_mat = ShaderMaterial.new()
		_hood_mat.shader = sh_core
		_hood_mat.set_shader_parameter("core_color", Color(0.035, 0.031, 0.071))   # #090812
		_hood_mat.set_shader_parameter("mid_color", Color(0.063, 0.094, 0.169))    # #10182B
		_hood_mat.set_shader_parameter("rim_color", Color(0.188, 0.125, 0.267))    # #302044
		_hood_mat.set_shader_parameter("accent_color", Color(0.471, 0.169, 0.271)) # #782B45
		_hood_mat.set_shader_parameter("rim_strength", 1.05)
		_hood_mat.set_shader_parameter("breathe_speed", trait_breathe_freq)

	var sh_ink: Shader = load(WRAITH_INK_SHADER_PATH)
	if sh_ink != null:
		_ink_mat = ShaderMaterial.new()
		_ink_mat.shader = sh_ink
		_ink_mat.set_shader_parameter("core_color", Color(0.035, 0.031, 0.071))      # #090812
		_ink_mat.set_shader_parameter("fold_color", Color(0.063, 0.094, 0.169))      # #10182B
		_ink_mat.set_shader_parameter("rim_color", Color(0.188, 0.125, 0.267))       # #302044
		_ink_mat.set_shader_parameter("telegraph_color", Color(0.471, 0.169, 0.271)) # #782B45
		_ink_mat.set_shader_parameter("flow_speed", 2.2)
		_ink_mat.set_shader_parameter("sway_amp", 0.22)
		_ink_mat.set_shader_parameter("opacity", 0.94)

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.80, 0.44, 0.94)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.74, 0.34, 0.88)
	_eye_mat.emission_energy_multiplier = 3.2
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_apply_materials(_model_root)

	# Telegraph charge ring (visible & pulsing during attack anticipation)
	_telegraph_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.56
	torus.outer_radius = 0.68
	torus.rings = 20
	torus.ring_segments = 10
	_telegraph_ring.mesh = torus
	_telegraph_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_telegraph_ring.position = Vector3(0.0, 0.35, 0.0)
	_telegraph_ring_mat = StandardMaterial3D.new()
	_telegraph_ring_mat.albedo_color = Color(0.68, 0.22, 0.38, 0.0)
	_telegraph_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_ring_mat.emission_enabled = true
	_telegraph_ring_mat.emission = Color(0.78, 0.24, 0.42)
	_telegraph_ring_mat.emission_energy_multiplier = 3.2
	_telegraph_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_ring.material_override = _telegraph_ring_mat
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	# Trailing dark ink-smoke motes
	_ink_particles = GPUParticles3D.new()
	_ink_particles.amount = 16
	_ink_particles.lifetime = 1.2
	_ink_particles.position = Vector3(0.0, -0.25, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.34
	pm.direction = Vector3(0.0, -0.4, 0.0)
	pm.spread = 65.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0.0, 0.25, 0.0)
	pm.scale_min = 0.05
	pm.scale_max = 0.14
	pm.color = Color(0.090, 0.075, 0.157, 0.65)
	_ink_particles.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	sm.radial_segments = 6
	sm.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.08, 0.06, 0.14, 0.55)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.emission_enabled = true
	pmat.emission = Color(0.24, 0.14, 0.36)
	pmat.emission_energy_multiplier = 0.8
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = pmat
	_ink_particles.draw_pass_1 = sm
	add_child(_ink_particles)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(0.55, 0.24, 0.62)
	_eye_light.light_energy = 0.65
	_eye_light.omni_range = 4.2
	_eye_light.position = Vector3(0.0, 0.45, 0.45)
	add_child(_eye_light)


func _apply_materials(node: Node) -> void:
	if node == null:
		return
	var n: String = node.name
	if (n == "WraithHood" or n == "HeadPivot") and node is Node3D:
		_hood_node = node as Node3D
	if n.begins_with("WraithTendril") and node is Node3D:
		_tendrils.append({
			"node": node as Node3D,
			"base_rot": (node as Node3D).rotation,
			"angle": 0.0,
			"vel": 0.0,
			"seed": randf_range(0.0, TAU),
		})
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if n == "EyeL" or n == "EyeR":
			mi.material_override = _eye_mat
		elif n == "WraithCloak" or n.begins_with("WraithTendril"):
			if _ink_mat != null:
				mi.material_override = _ink_mat
		elif _hood_mat != null:
			mi.material_override = _hood_mat
	for child in node.get_children():
		_apply_materials(child)


func _on_state_entered(new_state: AIState) -> void:
	match new_state:
		AIState.ATTACK:
			_attack_phase = 0
			_attack_phase_timer = lerpf(0.74, 0.58, clampf(trait_aggression - 0.5, 0.0, 1.0))
			_telegraph_sfx_played = false
			if _player_ref != null and _to_player.length_squared() > 0.01:
				_lunge_dir = _to_player.normalized()
		AIState.FOLLOW:
			_orbit_side = -_orbit_side if randf() < 0.45 else _orbit_side
		AIState.RETREAT:
			_telegraph_amount = 0.0


func _physics_process(delta: float) -> void:
	_update_floating_hp_bar(delta)
	if is_purifying:
		_step_purification(delta, 2, 16.0)
		if _hood_mat != null:
			_hood_mat.set_shader_parameter("purify_amount", clampf(purify_progress, 0.0, 1.0))
		if _ink_mat != null:
			_ink_mat.set_shader_parameter("opacity", 0.94 * (1.0 - clampf(purify_progress, 0.0, 1.0)))
		_animate_wraith(delta)
		return
	_tick_reaction_and_timers(delta)
	_sample_player_perception(delta, Vector3(0.0, 0.35, 0.0))

	_prev_vel = _vel
	var desired_vel := Vector3.ZERO
	var steer_smooth := 2.8
	_has_look_target = false

	# Gentle organic underwater vertical drift present across floating states
	var buoyancy_y := smooth_noise(_time * 0.52, noise_seed_c) * 0.45

	match _state:
		AIState.IDLE:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.5)
			# Suspended underwater-ink hover with slow micro-current
			var hover_target := Vector3(
				_origin.x + smooth_noise(_time * 0.25, noise_seed_a) * 1.4,
				_origin.y + smooth_noise(_time * 0.38, noise_seed_b) * 0.85,
				0.0
			)
			desired_vel = (hover_target - global_position) * 0.9 + Vector3(0.0, buoyancy_y * 0.4, 0.0)
			steer_smooth = 1.9

			if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
				_interest_pos = _player_ref.global_position
				_request_state(AIState.LISTEN, 0.65)
			elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.35:
				_interest_pos = _player_ref.global_position
				_request_state(AIState.LISTEN, 0.85)
			elif _state_time >= _state_duration:
				_request_state(AIState.WANDER, 0.25)

		AIState.WANDER:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.5)
			# Organic curved ink-ribbon Lissajous + continuous noise path
			var t := _time * (0.48 * trait_speed_mult) + noise_seed_a * 0.1
			var curve_x := sin(t) * patrol_range * 0.72 + sin(t * 2.19 + noise_seed_b) * patrol_range * 0.28
			var curve_y := cos(t * 1.31 + noise_seed_c) * 1.55 + smooth_noise(_time * 0.45, noise_seed_b) * 0.85
			var target := Vector3(_origin.x + curve_x, _origin.y + curve_y, 0.0)
			desired_vel = (target - global_position) * 1.45
			var max_spd := drift_speed * trait_speed_mult
			if desired_vel.length() > max_spd:
				desired_vel = desired_vel.normalized() * max_spd
			steer_smooth = 2.4

			if absf(_vel.x) > 0.15:
				_steer_facing(_vel.x, delta)

			if _player_ref != null and not _player_hidden and _player_dist < detect_radius and absf(global_position.x - _origin.x) < patrol_range + 5.0:
				_interest_pos = _player_ref.global_position
				_request_state(AIState.LISTEN, 0.60)
			elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.42:
				_interest_pos = _player_ref.global_position
				_request_state(AIState.LISTEN, 0.80)
			elif _state_time >= _state_duration:
				_request_state(AIState.IDLE if randf() < 0.65 else AIState.LISTEN, 0.3)

		AIState.LISTEN:
			_telegraph_amount = move_toward(_telegraph_amount, 0.18, delta * 2.0)
			desired_vel = Vector3(smooth_noise(_time * 0.6, noise_seed_a) * 0.35, buoyancy_y * 0.65, 0.0)
			steer_smooth = 2.5
			_has_look_target = true
			if _player_ref != null and (not _player_hidden or _player_noise > 0.35) and _player_dist < hearing_radius:
				_interest_pos = _player_ref.global_position
			_look_target = _interest_pos
			_steer_facing(_interest_pos.x - global_position.x, delta * 0.85)

			if _state_time >= _state_duration * 0.45:
				if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
					_request_state(AIState.FOLLOW if _player_dist > strike_range * 1.15 else AIState.CHASE, 0.65)
				elif _player_ref != null and _player_dist < hearing_radius and _player_noise > 0.32:
					_request_state(AIState.INVESTIGATE, 0.75)
			if _state_time >= _state_duration:
				_request_state(AIState.WANDER, 0.3)

		AIState.INVESTIGATE:
			_telegraph_amount = move_toward(_telegraph_amount, 0.25, delta * 2.0)
			_has_look_target = true
			if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
				_interest_pos = _player_ref.global_position + Vector3(0.0, 1.1, 0.0)
			_look_target = _interest_pos
			var to_int := (_interest_pos + Vector3(0.0, 1.0, 0.0)) - global_position
			to_int.z = 0.0
			if to_int.length() > 0.85:
				var d := to_int.normalized()
				var perp := Vector3(-d.y, d.x, 0.0)
				var sway := smooth_noise(_time * 1.1, noise_seed_b) * 0.55
				desired_vel = (d + perp * sway).normalized() * (stalk_speed * 0.85 * trait_speed_mult)
				_steer_facing(to_int.x, delta)
			steer_smooth = 2.6

			if _player_ref != null and not _player_hidden and _player_dist < detect_radius * 0.82:
				_request_state(AIState.FOLLOW, 0.65)
			elif _player_hidden or _state_time >= _state_duration or to_int.length() <= 0.85:
				_request_state(AIState.LISTEN, 0.45)

		AIState.FOLLOW:
			_telegraph_amount = move_toward(_telegraph_amount, 0.32, delta * 2.2)
			if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.4 or absf(global_position.x - _origin.x) > patrol_range + 7.2:
				_request_state(AIState.LISTEN, 0.55)
			else:
				_has_look_target = true
				_look_target = _player_ref.global_position + Vector3(0.0, 0.4, 0.0)
				_interest_pos = _player_ref.global_position
				# Curved stalking vantage offset above & to the side of Lumi
				var orbit_x := _orbit_side * (3.6 + smooth_noise(_time * 0.55, noise_seed_a) * 1.1)
				var orbit_y := 1.7 + smooth_noise(_time * 0.72, noise_seed_b) * 0.95
				var vantage := _player_ref.global_position + Vector3(orbit_x, orbit_y, 0.0)
				var to_v := vantage - global_position
				to_v.z = 0.0
				var speed := stalk_speed * trait_speed_mult
				desired_vel = to_v.normalized() * minf(to_v.length() * 1.4, speed) if to_v.length() > 0.25 else Vector3(0.0, buoyancy_y, 0.0)
				_steer_facing(_to_player.x, delta)
				steer_smooth = 3.0

				if _player_dist < strike_range * 1.25 * trait_aggression:
					_request_state(AIState.CHASE, 0.60)
				elif _state_time >= _state_duration:
					_request_state(AIState.CHASE if trait_aggression > 0.95 else AIState.LISTEN, 0.50)

		AIState.CHASE:
			_telegraph_amount = move_toward(_telegraph_amount, 0.48, delta * 2.4)
			if _player_ref == null or _player_hidden or _player_dist > detect_radius + 3.8 or absf(global_position.x - _origin.x) > patrol_range + 7.5:
				_request_state(AIState.INVESTIGATE, 0.55)
			else:
				_has_look_target = true
				_look_target = _player_ref.global_position + Vector3(0.0, 0.4, 0.0)
				_interest_pos = _player_ref.global_position
				var dir_to := _to_player.normalized()
				var perp := Vector3(-dir_to.y, dir_to.x, 0.0)
				var curve_sway := smooth_noise(_time * 1.45, noise_seed_a) * 0.58
				desired_vel = (dir_to + perp * curve_sway).normalized() * (chase_speed * trait_speed_mult)
				_steer_facing(_to_player.x, delta)
				steer_smooth = 3.3

				if _player_dist < strike_range and _attack_cooldown <= 0.0:
					_request_state(AIState.ATTACK, 0.30)

		AIState.ATTACK:
			_has_look_target = true
			if _player_ref != null:
				_look_target = _player_ref.global_position + Vector3(0.0, 0.35, 0.0)
			_attack_phase_timer -= delta
			if _attack_phase == 0:
				# Readable coil-back telegraph with pulsing dark crimson ring & audio cue
				var windup_dur := lerpf(0.74, 0.58, clampf(trait_aggression - 0.5, 0.0, 1.0))
				_telegraph_amount = clampf(1.0 - (_attack_phase_timer / maxf(windup_dur, 0.1)), 0.25, 1.0)
				_play_telegraph_cue(0.56, -9.5)
				if _player_ref != null and not _player_hidden and _attack_phase_timer > 0.18:
					_lunge_dir = _to_player.normalized()
					_steer_facing(_lunge_dir.x, delta * 1.5)
				# Keep distance if Lumi gets too close (Wraith avoids direct close-range confrontation)
				desired_vel = -_lunge_dir * (2.6 if _player_dist < 3.4 else 1.1)
				steer_smooth = 5.5
				if _attack_phase_timer <= 0.0:
					_attack_phase = 1
					_attack_phase_timer = 0.42
					# Cast dark underwater-ink spiritual projectile toward Lumi!
					var cast_pos := global_position + Vector3(_dir * 0.45, 0.25, 0.12)
					CombatVFX.spawn_dark_projectile(cast_pos, _lunge_dir * 6.8, 1, 0.52, 3.0, 1.1, 0.85, self)
					AudioManager.play_combat_sfx_3d("enemy_dark_cast", cast_pos, AudioManager.BUS_ENEMY_ATTACKS, -6.5, 1.0, 0.05)
					# Drift back & reposition gracefully
					_orbit_side = -_orbit_side
					_vel = Vector3(-_lunge_dir.x * 3.8, 1.6, 0.0)
			else:
				_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 3.0)
				desired_vel = Vector3(_orbit_side * 2.8, 1.2 + buoyancy_y, 0.0)
				steer_smooth = 3.5
				if _attack_phase_timer <= 0.0:
					_attack_cooldown = randf_range(1.65, 2.35)
					_enter_state_immediate(AIState.RECOVER)

		AIState.RETREAT:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 4.5)
			var away := -_to_player.normalized() if (_player_ref != null and _to_player.length_squared() > 0.01) else Vector3(-_dir, 0.35, 0.0).normalized()
			desired_vel = (away + Vector3(0.0, 0.35 + buoyancy_y * 0.4, 0.0)).normalized() * (4.2 * trait_speed_mult)
			steer_smooth = 3.2
			if _state_time >= _state_duration:
				_enter_state_immediate(AIState.RECOVER)

		AIState.RECOVER:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.2)
			desired_vel = Vector3(0.0, buoyancy_y * 0.75, 0.0)
			steer_smooth = 2.6
			if _state_time >= _state_duration:
				if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
					_request_state(AIState.FOLLOW, 0.45)
				else:
					_request_state(AIState.IDLE, 0.35)

	# Smooth momentum & soft obstacle/peer separation (except during active strike burst)
	if not (_state == AIState.ATTACK and _attack_phase == 1):
		var sep := _compute_soft_separation(true)
		var target_v := desired_vel + sep
		# Gentle floor clearance so Wraith never clips into mossy platforms
		var floor_push := _compute_floor_clearance_push()
		target_v.y += floor_push
		_vel = _vel.lerp(target_v, minf(1.0, delta * steer_smooth))
		global_position += _vel * delta

	_accel = (_vel - _prev_vel) / maxf(delta, 0.001)
	global_position.z = 0.0

	_evaluate_player_contact(
		1.02 if (_state == AIState.ATTACK and _attack_phase == 1) else 0.84,
		2.08,
		Vector3.ZERO,
		_state == AIState.ATTACK and _attack_phase == 1
	)
	_update_head_tracking(delta, global_position + Vector3(0.0, 0.42, 0.0))
	_animate_wraith(delta)


func _compute_floor_clearance_push() -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return 0.0
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0.0, -1.65, 0.0))
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		var hit_y: float = (hit["position"] as Vector3).y
		var dist := global_position.y - hit_y
		if dist < 1.35:
			return (1.35 - dist) * 2.6
	return 0.0


func _animate_wraith(delta: float) -> void:
	if _model_root == null:
		return

	var cam_bias := -0.34 if cos(_facing_angle) >= 0.0 else 0.34
	_model_root.rotation.y = lerp_angle(_model_root.rotation.y, _facing_angle + cam_bias, minf(1.0, delta * (trait_turn_rate * 1.25)))

	# Spring-damped banking & pitch into curved underwater motion
	var target_bank := clampf(-_vel.x * 0.055 - _accel.x * 0.012, -0.38, 0.38)
	var target_pitch := clampf(_vel.y * 0.045, -0.24, 0.24)
	if _state == AIState.ATTACK and _attack_phase == 0:
		target_bank = 0.30 * _dir
		target_pitch = -0.18
	elif _state == AIState.RETREAT:
		target_bank = 0.24 * _dir + sin(_time * 10.0) * 0.14

	var sb := step_spring(_bank_rot, _bank_vel, target_bank, 38.0, 7.2, delta)
	_bank_rot = sb.x
	_bank_vel = sb.y
	var sp := step_spring(_pitch_rot, _pitch_vel, target_pitch, 34.0, 6.8, delta)
	_pitch_rot = sp.x
	_pitch_vel = sp.y

	_model_root.rotation.z = _bank_rot
	_model_root.rotation.x = _pitch_rot

	# Independent breathing & telegraph contraction
	var breath := sin(_breathe_time)
	_model_root.position.y = breath * 0.045
	var target_scale := Vector3.ONE * (1.0 + breath * 0.028)
	if _state == AIState.ATTACK and _attack_phase == 0:
		var pulse := 1.0 + sin(_time * 24.0) * 0.055
		target_scale = Vector3(0.86 * pulse, 1.14 * pulse, 0.86 * pulse)
	elif _state == AIState.ATTACK and _attack_phase == 1:
		target_scale = Vector3(1.18, 0.88, 0.90)
	_model_root.scale = _model_root.scale.lerp(target_scale, minf(1.0, delta * 10.0))

	if _hood_node != null:
		_hood_node.rotation.y = _head_yaw * 0.7
		_hood_node.rotation.x = _head_pitch * 0.55

	# Spring-damper secondary motion for smoky cloak drag & hanging tendrils
	var scl := step_spring(_cloak_lag_x, _cloak_lag_vx, clampf(_vel.x * 0.20, -1.45, 1.45), 24.0, 5.4, delta)
	_cloak_lag_x = scl.x
	_cloak_lag_vx = scl.y

	for td in _tendrils:
		var node: Node3D = td["node"]
		if not is_instance_valid(node):
			continue
		var seed_v: float = td["seed"]
		var target_ang := clampf(-_cloak_lag_x * 0.24, -0.45, 0.45) + smooth_noise(_time * 1.15, seed_v) * 0.22
		var st := step_spring(float(td["angle"]), float(td["vel"]), target_ang, 22.0, 4.6, delta)
		td["angle"] = st.x
		td["vel"] = st.y
		var base_r: Vector3 = td["base_rot"]
		node.rotation.z = base_r.z + st.x

	# Drive ink & hood shaders
	if _ink_mat != null:
		_ink_mat.set_shader_parameter("drift_x", _cloak_lag_x)
		_ink_mat.set_shader_parameter("telegraph_amount", _telegraph_amount)
		_ink_mat.set_shader_parameter("recoil_amount", _recoil_amount)
		_ink_mat.set_shader_parameter("flow_speed", 1.9 + _vel.length() * 0.16 + _telegraph_amount * 2.2)
		_ink_mat.set_shader_parameter("sway_amp", 0.18 + clampf(_vel.length() * 0.02, 0.0, 0.12))
	if _hood_mat != null:
		_hood_mat.set_shader_parameter("telegraph_amount", _telegraph_amount)
		_hood_mat.set_shader_parameter("recoil_amount", _recoil_amount)

	# Eye color shifts from haunting violet to bright muted crimson on telegraph/lunge
	var eye_col := Color(0.55, 0.28, 0.78).lerp(Color(0.95, 0.24, 0.42), _telegraph_amount)
	_eye_mat.emission = eye_col
	_eye_mat.emission_energy_multiplier = 2.6 + _telegraph_amount * 2.4
	if _eye_light != null:
		_eye_light.light_color = eye_col
		_eye_light.light_energy = 0.62 + _telegraph_amount * 0.95

	# Telegraph ring visual
	if _telegraph_ring != null:
		if _state == AIState.ATTACK and _attack_phase == 0:
			_telegraph_ring.visible = true
			var s := lerpf(1.48, 0.42, _telegraph_amount)
			_telegraph_ring.scale = Vector3.ONE * s
			_telegraph_ring_mat.albedo_color.a = clampf(_telegraph_amount * 0.85, 0.0, 0.85)
		else:
			_telegraph_ring.visible = false


func repel_from(burst_origin: Vector3) -> void:
	var away := global_position - burst_origin
	away.z = 0.0
	if away.length_squared() < 0.01:
		away = Vector3.RIGHT
	_vel = away.normalized() * 11.0
	_recoil_amount = 1.0
	_telegraph_amount = 0.0
	_enter_state_immediate(AIState.RETREAT, randf_range(1.8, 2.5))
