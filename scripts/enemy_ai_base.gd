class_name ShadowEnemyBase
extends Node3D
## Shared advanced AI, organic physics, continuous procedural noise, spring-damper
## secondary motion, and 9-state behavior machine for all Echoes of Silence shadow enemies.

enum AIState {
	IDLE,
	WANDER,
	LISTEN,
	INVESTIGATE,
	FOLLOW,
	CHASE,
	ATTACK,
	RETREAT,
	RECOVER,
}

enum Personality {
	TIMID,
	CURIOUS,
	STALKER,
	AGGRESSIVE,
}

@export var patrol_range: float = 4.6
@export var detect_radius: float = 7.5
@export var hearing_radius: float = 10.5
@export var personal_space_radius: float = 1.45

# Per-instance randomized individuality traits (anti-synchronization)
var personality: Personality = Personality.CURIOUS
var trait_speed_mult: float = 1.0
var trait_reaction_delay: float = 0.28
var trait_turn_rate: float = 5.4
var trait_rest_freq: float = 1.0
var trait_curiosity: float = 1.0
var trait_aggression: float = 1.0
var trait_breathe_freq: float = 1.85
var trait_breathe_phase: float = 0.0
var noise_seed_a: float = 0.0
var noise_seed_b: float = 0.0
var noise_seed_c: float = 0.0

# Core state machine
var _state: AIState = AIState.IDLE
var _prev_state: AIState = AIState.IDLE
var _pending_state: int = -1
var _reaction_timer: float = 0.0
var _state_time: float = 0.0
var _state_duration: float = 2.0
var _time: float = 0.0
var _breathe_time: float = 0.0

# Spatial & physics kinematics
var _origin: Vector3 = Vector3.ZERO
var _vel: Vector3 = Vector3.ZERO
var _accel: Vector3 = Vector3.ZERO
var _prev_vel: Vector3 = Vector3.ZERO
var _dir: float = 1.0
var _facing_angle: float = 0.0 # Smoothly interpolated heading in radians (0 = +X, PI = -X)
var _interest_pos: Vector3 = Vector3.ZERO
var _wander_target: Vector3 = Vector3.ZERO
var _look_target: Vector3 = Vector3.ZERO
var _has_look_target: bool = false

# Attack & cooldowns
var _attack_phase: int = 0 # 0 = anticipation wind-up, 1 = active strike
var _attack_phase_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _telegraph_amount: float = 0.0
var _recoil_amount: float = 0.0
var _telegraph_sfx_played: bool = false

# Jump anticipation & airborne state (ground enemies)
var _jump_windup_timer: float = 0.0
var _jump_windup_duration: float = 0.20
var _jump_queued_vel: Vector3 = Vector3.ZERO
var _is_airborne: bool = false
var _land_squash: float = 0.0

# Awareness perception cache
var _player_ref: Node3D = null
var _player_hidden: bool = false
var _player_dist: float = 999.0
var _to_player: Vector3 = Vector3.ZERO
var _player_noise: float = 0.0
var _player_light: float = 0.0
var _awareness: float = 0.0 # 0..1 smooth perception buildup

# Combat health, resistance, weak point & purification state (Sections 10, 12)
@export var max_hp: float = 35.0
@export var damage_resistance: float = 0.0
var hp: float = 35.0
var is_purifying: bool = false
var purify_progress: float = 0.0
var weak_point_exposed: bool = false
var _hp_bar_root: Node3D = null
var _hp_bar_fill: MeshInstance3D = null
var _hp_bar_timer: float = 0.0
var _purify_butterfly_spawned: bool = false
var _purify_dust_timer: float = 0.0
var _weak_point_sigil: Node3D = null
var _weak_point_mat: StandardMaterial3D = null
var _weak_point_reveal: float = 0.0

# Reusable spring state for head tracking (yaw, pitch, roll)
var _head_yaw: float = 0.0
var _head_yaw_vel: float = 0.0
var _head_pitch: float = 0.0
var _head_pitch_vel: float = 0.0
var _head_roll: float = 0.0
var _head_roll_vel: float = 0.0


func _init_individuality(default_personalities: Array[Personality]) -> void:
	_origin = global_position
	_wander_target = _origin
	_interest_pos = _origin

	# Combine world position hash + node name + runtime jitter so even identical scenes never sync
	var rng := RandomNumberGenerator.new()
	var pos_hash: int = int(roundf(global_position.x * 137.0)) * 73856093 ^ int(roundf(global_position.y * 193.0)) * 19349663
	rng.seed = pos_hash ^ name.hash() ^ int(Time.get_ticks_usec() & 0xFFFF)

	if default_personalities.size() > 0:
		personality = default_personalities[rng.randi() % default_personalities.size()]
	else:
		personality = Personality.CURIOUS

	trait_speed_mult = rng.randf_range(0.86, 1.16)
	trait_reaction_delay = rng.randf_range(0.18, 0.48)
	trait_turn_rate = rng.randf_range(4.2, 7.4)
	trait_rest_freq = rng.randf_range(0.75, 1.42)
	trait_curiosity = rng.randf_range(0.72, 1.38)
	trait_aggression = rng.randf_range(0.72, 1.35)
	trait_breathe_freq = rng.randf_range(1.35, 2.35)
	trait_breathe_phase = rng.randf_range(0.0, TAU)

	# Bias traits by personality so each creature feels genuinely distinct
	match personality:
		Personality.TIMID:
			trait_curiosity *= 1.15
			trait_aggression *= 0.72
			trait_reaction_delay *= 0.88
			trait_rest_freq *= 1.20
		Personality.CURIOUS:
			trait_curiosity *= 1.30
			trait_aggression *= 0.90
		Personality.STALKER:
			trait_speed_mult *= 1.04
			trait_turn_rate *= 1.10
			trait_aggression *= 1.12
		Personality.AGGRESSIVE:
			trait_speed_mult *= 1.08
			trait_aggression *= 1.28
			trait_rest_freq *= 0.80
			trait_reaction_delay *= 0.85

	noise_seed_a = rng.randf_range(0.0, 100.0)
	noise_seed_b = rng.randf_range(0.0, 100.0)
	noise_seed_c = rng.randf_range(0.0, 100.0)

	_dir = 1.0 if rng.randf() > 0.5 else -1.0
	_facing_angle = 0.0 if _dir >= 0.0 else PI
	_time = rng.randf_range(0.0, 12.0)
	_breathe_time = trait_breathe_phase

	# Desynchronize initial state & duration across instances
	if rng.randf() < 0.45:
		_enter_state_immediate(AIState.IDLE, rng.randf_range(0.8, 2.6) * trait_rest_freq)
	else:
		_enter_state_immediate(AIState.WANDER, rng.randf_range(1.6, 3.8))

	# Soft ground-projected contact shadow under shadow enemies (Section 11)
	if get_node_or_null("ContactShadow") == null and ResourceLoader.exists("res://scripts/contact_shadow.gd"):
		var cs := MeshInstance3D.new()
		cs.name = "ContactShadow"
		cs.set_script(load("res://scripts/contact_shadow.gd"))
		cs.set("base_radius", 0.72)
		cs.set("max_opacity", 0.56)
		cs.set("max_height", 5.0)
		add_child(cs)


## Continuous, C-infinity smooth 1D procedural noise in [-1.0, 1.0] (never frame-by-frame jitter).
func smooth_noise(t: float, seed_val: float) -> float:
	var a := sin(t * 0.73 + seed_val) * 0.52
	var b := sin(t * 1.6180339 + seed_val * 2.13 + 1.4) * 0.31
	var c := cos(t * 3.1415926 + seed_val * 0.71 - 0.8) * 0.17
	return a + b + c


## Second-order spring-damper step. Returns Vector2(new_pos, new_vel).
func step_spring(pos: float, vel: float, target: float, stiffness: float, damping: float, dt: float) -> Vector2:
	var clamped_dt := minf(dt, 0.05)
	var force := (target - pos) * stiffness - vel * damping
	var new_vel := vel + force * clamped_dt
	var new_pos := pos + new_vel * clamped_dt
	return Vector2(new_pos, new_vel)


## Smoothly queue a state transition respecting individual reaction delay.
func _request_state(next_state: AIState, delay_scale: float = 1.0) -> void:
	if _state == next_state:
		_pending_state = -1
		return
	if _pending_state == int(next_state):
		return
	var delay := trait_reaction_delay * delay_scale
	if delay <= 0.02:
		_enter_state_immediate(next_state)
	else:
		_pending_state = int(next_state)
		_reaction_timer = delay


func _enter_state_immediate(next_state: AIState, custom_duration: float = -1.0) -> void:
	_prev_state = _state
	_state = next_state
	_pending_state = -1
	_reaction_timer = 0.0
	_state_time = 0.0
	_state_duration = custom_duration if custom_duration > 0.0 else _default_state_duration(next_state)
	_on_state_entered(next_state)


func _default_state_duration(st: AIState) -> float:
	match st:
		AIState.IDLE:
			return randf_range(1.1, 2.8) * trait_rest_freq
		AIState.WANDER:
			return randf_range(2.2, 4.8)
		AIState.LISTEN:
			return randf_range(0.95, 2.15)
		AIState.INVESTIGATE:
			return randf_range(2.8, 4.6)
		AIState.FOLLOW:
			return randf_range(3.2, 5.5)
		AIState.CHASE:
			return 6.0
		AIState.ATTACK:
			return 1.2
		AIState.RETREAT:
			return randf_range(1.3, 2.1)
		AIState.RECOVER:
			return randf_range(0.85, 1.45)
	return 2.0


func _on_state_entered(_new_state: AIState) -> void:
	pass


func _tick_reaction_and_timers(delta: float) -> void:
	_time += delta
	_state_time += delta
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_recoil_amount = move_toward(_recoil_amount, 0.0, delta * 1.9)
	_land_squash = move_toward(_land_squash, 0.0, delta * 5.2)
	_update_memory_weak_point(delta)

	# Independent breathing frequency modulated by arousal state
	var breath_rate := trait_breathe_freq
	match _state:
		AIState.IDLE:
			breath_rate *= 0.85
		AIState.LISTEN:
			breath_rate *= 0.55 # Holds breath subtly while listening
		AIState.CHASE, AIState.ATTACK:
			breath_rate *= 1.48
		AIState.RETREAT, AIState.RECOVER:
			breath_rate *= 1.65
	_breathe_time += delta * breath_rate

	# Process queued reaction delay
	if _pending_state >= 0:
		_reaction_timer -= delta
		if _reaction_timer <= 0.0:
			var target_st: AIState = _pending_state as AIState
			_enter_state_immediate(target_st)


func _sample_player_perception(delta: float, eye_offset: Vector3 = Vector3(0.0, 0.45, 0.0)) -> void:
	_player_ref = _get_player()
	_player_hidden = false
	_player_dist = 999.0
	_to_player = Vector3.ZERO
	_player_noise = 0.0
	_player_light = 0.0

	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.has_method("is_hidden_from_enemies"):
			_player_hidden = _player_ref.is_hidden_from_enemies()
		_to_player = (_player_ref.global_position + Vector3(0.0, 0.35, 0.0)) - (global_position + eye_offset)
		_to_player.z = 0.0
		_player_dist = _to_player.length()

		if _player_ref.has_method("get_noise_level"):
			_player_noise = float(_player_ref.get_noise_level())
		elif _player_ref is CharacterBody3D:
			var pvel: Vector3 = (_player_ref as CharacterBody3D).velocity
			_player_noise = clampf(pvel.length() / 7.5, 0.0, 1.0)

		if _player_ref.has_method("get_light_intensity"):
			_player_light = float(_player_ref.get_light_intensity())
		elif _player_ref is CharacterBody3D:
			var pvel2: Vector3 = (_player_ref as CharacterBody3D).velocity
			_player_light = 0.8 if (not _player_hidden and pvel2.length() > 5.5) else 0.25

	var eff_detect := detect_radius * (0.85 + 0.3 * trait_curiosity)
	var eff_hear := hearing_radius * trait_curiosity
	var sight_sig := 0.0
	if _player_ref != null and not _player_hidden and _player_dist < eff_detect:
		sight_sig = clampf(1.0 - _player_dist / eff_detect, 0.0, 1.0)
	var sound_sig := 0.0
	if _player_ref != null and _player_dist < eff_hear and _player_noise > 0.18:
		sound_sig = clampf((1.0 - _player_dist / eff_hear) * _player_noise * 1.2, 0.0, 1.0)

	var target_awareness := maxf(sight_sig, sound_sig)
	var rate := (2.2 / maxf(trait_reaction_delay, 0.15)) if target_awareness > _awareness else 0.75
	_awareness = lerpf(_awareness, target_awareness, minf(1.0, delta * rate))


## Soft separation force between neighboring enemies to avoid stacking or synchronized clusters.
func _compute_soft_separation(include_vertical: bool = false) -> Vector3:
	var push := Vector3.ZERO
	var peers := get_tree().get_nodes_in_group("enemies")
	for node in peers:
		if node == self or not (node is Node3D) or not is_instance_valid(node):
			continue
		var diff := global_position - (node as Node3D).global_position
		diff.z = 0.0
		if not include_vertical:
			diff.y = 0.0
		var d := diff.length()
		if d > 0.001 and d < personal_space_radius:
			var weight := (personal_space_radius - d) / personal_space_radius
			push += (diff / d) * (weight * weight * 4.5)
	return push


## Smoothly turn _facing_angle toward desired X direction with natural turning arc.
func _steer_facing(desired_dir_x: float, delta: float) -> void:
	if absf(desired_dir_x) > 0.06:
		_dir = signf(desired_dir_x)
	var target_angle := 0.0 if _dir >= 0.0 else PI
	_facing_angle = lerp_angle(_facing_angle, target_angle, minf(1.0, delta * trait_turn_rate))


## Alignment factor in [-1, 1] between current facing arc and desired direction.
func _facing_alignment(desired_dir_x: float) -> float:
	if absf(desired_dir_x) < 0.01:
		return 1.0
	var fx := cos(_facing_angle)
	return clampf(fx * signf(desired_dir_x), -1.0, 1.0)


## Update spring-damped procedural head/eye tracking toward _look_target or organic noise drift.
func _update_head_tracking(delta: float, head_world_pos: Vector3) -> void:
	var target_yaw := smooth_noise(_time * 0.42, noise_seed_a) * 0.24
	var target_pitch := smooth_noise(_time * 0.35, noise_seed_b) * 0.12
	var target_roll := smooth_noise(_time * 0.50, noise_seed_c) * 0.08

	if _has_look_target:
		var rel := _look_target - head_world_pos
		var horiz := rel.x * _dir
		target_yaw = clampf(atan2(rel.z + 0.65, maxf(absf(horiz), 0.35)) - PI * 0.35, -0.45, 0.45)
		if horiz < -0.15:
			target_yaw = clampf(-0.42 * signf(rel.x), -0.48, 0.48)
		target_pitch = clampf(atan2(rel.y, maxf(absf(rel.x), 0.6)), -0.38, 0.38)

	match _state:
		AIState.LISTEN:
			target_roll = 0.26 * signf(smooth_noise(_time * 0.6, noise_seed_b) + 0.01)
		AIState.INVESTIGATE:
			target_roll = 0.16
		AIState.ATTACK:
			target_pitch *= 0.5
			target_roll = -0.18 if _attack_phase == 0 else 0.12
		AIState.RETREAT:
			target_roll = -0.28

	var sy := step_spring(_head_yaw, _head_yaw_vel, target_yaw, 58.0, 11.5, delta)
	_head_yaw = sy.x
	_head_yaw_vel = sy.y

	var sp := step_spring(_head_pitch, _head_pitch_vel, target_pitch, 54.0, 11.0, delta)
	_head_pitch = sp.x
	_head_pitch_vel = sp.y

	var sr := step_spring(_head_roll, _head_roll_vel, target_roll, 48.0, 10.5, delta)
	_head_roll = sr.x
	_head_roll_vel = sr.y


## Check ground ahead at given horizontal offset (for smooth ledge avoidance).
func _has_ground_at(offset_x: float, ray_up: float = 0.75, ray_down: float = 2.0) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var probe := global_position + Vector3(offset_x, ray_up, 0.0)
	var query := PhysicsRayQueryParameters3D.create(probe, probe + Vector3(0.0, -ray_down, 0.0))
	var hit: Dictionary = space.intersect_ray(query)
	return not hit.is_empty()


## Check wall/obstacle ahead at given horizontal distance.
func _has_wall_ahead(dir_x: float, dist: float = 0.85, height: float = 0.55) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var from := global_position + Vector3(0.0, height, 0.0)
	var to := from + Vector3(signf(dir_x) * dist, 0.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit: Dictionary = space.intersect_ray(query)
	return not hit.is_empty()


## Queue a hop/leap with readable jump anticipation crouch before launching.
func _begin_jump_anticipation(launch_vel: Vector3, windup_dur: float = 0.18) -> void:
	if _is_airborne or _jump_windup_timer > 0.0:
		return
	_jump_windup_duration = windup_dur
	_jump_windup_timer = windup_dur
	_jump_queued_vel = launch_vel


## Shared contact / soft collision / near-death dodge evaluation.
func _evaluate_player_contact(hit_radius: float, dodge_radius: float, contact_center_offset: Vector3, active_strike: bool) -> void:
	if _player_ref == null or not is_instance_valid(_player_ref) or _player_hidden:
		return
	if _state == AIState.RETREAT:
		return

	var center := global_position + contact_center_offset
	var to_p := _player_ref.global_position - center
	to_p.z = 0.0
	var dist := to_p.length()

	# Soft body pushback if Lumi brushes against a non-striking enemy in RECOVER/IDLE
	if dist < hit_radius * 1.18 and dist > 0.05 and not active_strike and _state == AIState.RECOVER:
		var push_away := -to_p.normalized()
		_vel.x += push_away.x * 2.4 * get_physics_process_delta_time() * 10.0

	if dist < hit_radius and _attack_cooldown <= 0.0:
		_attack_cooldown = 1.15
		if _player_ref.has_method("take_damage"):
			_player_ref.take_damage(1, global_position)
		# Soft recoil momentum on impact
		if absf(to_p.x) > 0.01:
			_vel.x -= signf(to_p.x) * 2.2
	elif dist < dodge_radius and _attack_cooldown <= 0.0 and _player_ref is CharacterBody3D:
		var pvel: Vector3 = (_player_ref as CharacterBody3D).velocity
		var fast_evade := (active_strike and pvel.length() > 4.6) or (pvel.length() > 7.8 and pvel.dot(to_p.normalized()) > 2.0)
		if fast_evade:
			if _player_ref.has_method("trigger_near_death_dodge"):
				_player_ref.trigger_near_death_dodge()
				_attack_cooldown = 1.25


func _play_telegraph_cue(pitch: float = 0.62, volume_db: float = -10.5) -> void:
	if _telegraph_sfx_played:
		return
	_telegraph_sfx_played = true
	if _player_dist < 14.0:
		AudioManager.play_sfx("dodge", volume_db, pitch)


func _get_player() -> Node3D:
	var nodes := get_tree().get_nodes_in_group("player")
	if nodes.size() > 0 and nodes[0] is Node3D:
		return nodes[0] as Node3D
	return null


func get_state_name() -> String:
	return AIState.keys()[_state]


func get_hit_center() -> Vector3:
	return global_position + Vector3(0.0, 0.65, 0.0)


func get_hit_radius() -> float:
	return 1.05


func _build_floating_hp_bar(height_offset: float = 1.45) -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.name = "FloatingHPBar"
	_hp_bar_root.position = Vector3(0.0, height_offset, 0.35)
	_hp_bar_root.visible = false
	add_child(_hp_bar_root)

	var bg := MeshInstance3D.new()
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(1.12, 0.13)
	bg.mesh = bg_q
	var bg_m := StandardMaterial3D.new()
	bg_m.albedo_color = Color(0.04, 0.03, 0.08, 0.72)
	bg_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg.material_override = bg_m
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fg_q := QuadMesh.new()
	fg_q.size = Vector2(1.04, 0.075)
	_hp_bar_fill.mesh = fg_q
	_hp_bar_fill.position = Vector3(0.0, 0.0, 0.02)
	var fg_m := StandardMaterial3D.new()
	fg_m.albedo_color = Color(0.98, 0.86, 0.52, 0.94)
	fg_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fg_m.emission_enabled = true
	fg_m.emission = Color(1.0, 0.85, 0.45)
	fg_m.emission_energy_multiplier = 1.6
	fg_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_bar_fill.material_override = fg_m
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(_hp_bar_fill)


func _update_floating_hp_bar(delta: float) -> void:
	if _hp_bar_root == null:
		return
	if _hp_bar_timer > 0.0 and not is_purifying:
		_hp_bar_timer = maxf(0.0, _hp_bar_timer - delta)
		_hp_bar_root.visible = true
		var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
		if _hp_bar_fill != null:
			_hp_bar_fill.scale.x = maxf(0.001, ratio)
			_hp_bar_fill.position.x = -0.52 * (1.0 - ratio)
	else:
		_hp_bar_root.visible = false


func _ensure_weak_point_sigil() -> void:
	if _weak_point_sigil != null or not is_inside_tree():
		return
	_weak_point_sigil = Node3D.new()
	_weak_point_sigil.name = "MemoryWeakPointSigil"
	_weak_point_sigil.visible = false
	add_child(_weak_point_sigil)

	_weak_point_mat = StandardMaterial3D.new()
	_weak_point_mat.albedo_color = Color(1.0, 0.90, 0.52, 0.0)
	_weak_point_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_weak_point_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_weak_point_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_weak_point_mat.emission_enabled = true
	_weak_point_mat.emission = Color(1.0, 0.86, 0.44)
	_weak_point_mat.emission_energy_multiplier = 3.2
	_weak_point_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var core := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(0.42, 0.56, 0.42)
	core.mesh = pr
	core.material_override = _weak_point_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_weak_point_sigil.add_child(core)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.46
	tm.outer_radius = 0.54
	ring.mesh = tm
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.material_override = _weak_point_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_weak_point_sigil.add_child(ring)


func _update_memory_weak_point(delta: float) -> void:
	var want_show := (GameState.is_memory_vision_active() or weak_point_exposed) and not is_purifying
	if want_show and _weak_point_sigil == null:
		_ensure_weak_point_sigil()
	if _weak_point_sigil == null:
		return
	_weak_point_reveal = move_toward(_weak_point_reveal, 1.0 if want_show else 0.0, delta * 3.4)
	_weak_point_sigil.visible = _weak_point_reveal > 0.02
	if _weak_point_sigil.visible:
		_weak_point_sigil.position = get_hit_center() - global_position + Vector3(0.0, 0.0, 0.48)
		_weak_point_sigil.rotation.z += delta * 2.4
		var pulse := 0.92 + 0.14 * sin(_time * 6.0)
		_weak_point_sigil.scale = Vector3.ONE * pulse
		if _weak_point_mat != null:
			_weak_point_mat.albedo_color.a = _weak_point_reveal * 0.90


func on_silver_reflection_hit(amount: float, hit_pos: Vector3, knockback: Vector3) -> void:
	if is_purifying or hp <= 0.0:
		return
	weak_point_exposed = true
	damage_resistance = 0.0
	take_combat_damage(maxf(amount, 55.0), hit_pos, knockback, "silver_reflection")


func take_combat_damage(amount: float, hit_pos: Vector3, knockback: Vector3, source: String) -> void:
	if is_purifying or hp <= 0.0:
		return
	var eff_dmg := amount
	var mv_weak := GameState.is_memory_vision_active()
	if weak_point_exposed or mv_weak or source == "silver_reflection":
		eff_dmg *= 1.5
	else:
		eff_dmg *= (1.0 - clampf(damage_resistance, 0.0, 0.75))
	hp = maxf(0.0, hp - maxf(1.0, eff_dmg))
	_recoil_amount = 1.0
	_hp_bar_timer = 3.2
	_vel += knockback * (0.45 if damage_resistance > 0.25 and not weak_point_exposed else 0.82)
	_on_combat_damaged(eff_dmg, hit_pos, knockback, source)
	if hp <= 0.0:
		_begin_purification()


func _on_combat_damaged(_amount: float, _hit_pos: Vector3, _knockback: Vector3, _source: String) -> void:
	pass


func _begin_purification() -> void:
	if is_purifying:
		return
	is_purifying = true
	purify_progress = 0.0
	_purify_butterfly_spawned = false
	_telegraph_amount = 0.0
	if _hp_bar_root != null:
		_hp_bar_root.visible = false
	AudioManager.play_combat_sfx_3d("enemy_purify", global_position, AudioManager.BUS_MAGICAL_ABILITIES, -5.0, 1.0, 0.04)
	GameState.record_enemy_purified()


func _step_purification(delta: float, butterfly_count: int = 1, energy_reward: float = 12.0) -> bool:
	if not is_purifying:
		return false
	purify_progress += delta * 0.85
	_vel = _vel.lerp(Vector3.ZERO, minf(1.0, delta * 5.0))
	global_position += _vel * delta
	_purify_dust_timer -= delta
	if _purify_dust_timer <= 0.0:
		_purify_dust_timer = 0.09
		CombatVFX.spawn_soft_sprite({
			"tex": "petal",
			"pos": get_hit_center() + Vector3(randf_range(-0.5, 0.5), randf_range(-0.4, 0.5), 0.25),
			"vel": Vector3(randf_range(-0.6, 0.6), randf_range(1.2, 2.6), 0.0),
			"curve_amp": 0.45,
			"start_scale": Vector3.ONE * randf_range(0.18, 0.34),
			"end_scale": Vector3.ONE * 0.06,
			"life": 0.65,
			"opacity": 0.88,
		})
	if purify_progress >= 0.48 and not _purify_butterfly_spawned:
		_purify_butterfly_spawned = true
		CombatVFX.spawn_flower_impact_burst(get_hit_center(), 1.15)
		for i in range(maxi(1, butterfly_count)):
			CombatVFX.spawn_purification_butterfly(
				get_hit_center() + Vector3(randf_range(-0.35, 0.35), randf_range(-0.2, 0.35), 0.0),
				true,
				energy_reward / float(maxi(1, butterfly_count))
			)
	if purify_progress >= 1.15:
		queue_free()
		return true
	return true
