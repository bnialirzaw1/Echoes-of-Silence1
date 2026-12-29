extends ShadowEnemyBase
## Mysterious Shadow Guardian for Region 07 — Branch C ("The Hollow Memory").
## A regal, towering shadow entity prowling beneath the Memory Tree's deep roots.
## Lumi can hide in mossy fern cover, ignite Shadow Light Flowers for safe zones,
## and repel the guardian 3 times with Spiritual Light Burst [X / Shift] to dissolve
## its darkness into golden memories and awaken Root C.

signal guardian_purified

const WRAITH_MODEL_PATH := "res://assets/models/enemy_wraith.glb"
const SHADOW_SHADER_PATH := "res://assets/shaders/shadow_creature.gdshader"
const WRAITH_INK_SHADER_PATH := "res://assets/shaders/wraith_ink.gdshader"

@export var hits_required: int = 3
@export var guardian_scale: float = 1.55
@export var drift_speed: float = 2.6
@export var chase_speed: float = 4.1
@export var lunge_speed: float = 10.8
@export var strike_range: float = 5.2
@export var target_root_branch: String = "C"

var _hits_taken: int = 0
var _purified: bool = false
var _hit_invuln: float = 0.0
var _lunge_dir: Vector3 = Vector3.RIGHT
var _orbit_side: float = 1.0

var _model_root: Node3D
var _hood_mat: ShaderMaterial
var _ink_mat: ShaderMaterial
var _eye_mat: StandardMaterial3D
var _eye_light: OmniLight3D
var _telegraph_ring: MeshInstance3D
var _telegraph_ring_mat: StandardMaterial3D
var _seal_orbit: Node3D
var _seal_orbs: Array[MeshInstance3D] = []
var _purify_particles: GPUParticles3D


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("memory_shadow_guardian")
	detect_radius = 13.5
	hearing_radius = 15.0
	personal_space_radius = 2.4
	_init_individuality([Personality.STALKER, Personality.AGGRESSIVE])
	_build_visual()
	if GameState.is_puzzle_solved("r7_root_" + target_root_branch.to_lower()) or GameState.is_puzzle_solved("puzzle_7"):
		_purified = true
		visible = false
		set_physics_process(false)


func _build_visual() -> void:
	var scene: PackedScene = load(WRAITH_MODEL_PATH)
	if scene != null:
		_model_root = scene.instantiate() as Node3D
		_model_root.scale = Vector3.ONE * guardian_scale
		add_child(_model_root)
	else:
		_model_root = Node3D.new()
		add_child(_model_root)

	var sh_core: Shader = load(SHADOW_SHADER_PATH)
	if sh_core != null:
		_hood_mat = ShaderMaterial.new()
		_hood_mat.shader = sh_core
		_hood_mat.set_shader_parameter("core_color", Color(0.03, 0.02, 0.08))
		_hood_mat.set_shader_parameter("mid_color", Color(0.09, 0.06, 0.22))
		_hood_mat.set_shader_parameter("rim_color", Color(0.38, 0.16, 0.48))
		_hood_mat.set_shader_parameter("accent_color", Color(0.82, 0.24, 0.42))
		_hood_mat.set_shader_parameter("rim_strength", 1.25)
		_hood_mat.set_shader_parameter("breathe_speed", trait_breathe_freq)

	var sh_ink: Shader = load(WRAITH_INK_SHADER_PATH)
	if sh_ink != null:
		_ink_mat = ShaderMaterial.new()
		_ink_mat.shader = sh_ink
		_ink_mat.set_shader_parameter("core_color", Color(0.03, 0.02, 0.08))
		_ink_mat.set_shader_parameter("fold_color", Color(0.09, 0.07, 0.22))
		_ink_mat.set_shader_parameter("rim_color", Color(0.36, 0.16, 0.48))
		_ink_mat.set_shader_parameter("telegraph_color", Color(0.86, 0.26, 0.44))
		_ink_mat.set_shader_parameter("flow_speed", 2.4)
		_ink_mat.set_shader_parameter("sway_amp", 0.24)
		_ink_mat.set_shader_parameter("opacity", 0.96)

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.95, 0.42, 0.72)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.92, 0.28, 0.62)
	_eye_mat.emission_energy_multiplier = 3.8
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_apply_materials(_model_root)

	# 3 orbiting shadow seal orbs indicating remaining Light Bursts required
	_seal_orbit = Node3D.new()
	_seal_orbit.position = Vector3(0.0, 1.95, 0.35)
	add_child(_seal_orbit)
	_seal_orbs.clear()
	for i in range(hits_required):
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.19
		sm.height = 0.38
		sm.radial_segments = 10
		sm.rings = 6
		orb.mesh = sm
		var omat := StandardMaterial3D.new()
		omat.albedo_color = Color(0.92, 0.32, 0.56)
		omat.emission_enabled = true
		omat.emission = Color(0.92, 0.26, 0.52)
		omat.emission_energy_multiplier = 2.8
		omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		orb.material_override = omat
		var ang := (float(i) / float(hits_required)) * TAU
		orb.position = Vector3(cos(ang) * 0.95, sin(ang) * 0.42, 0.0)
		_seal_orbit.add_child(orb)
		_seal_orbs.append(orb)

	# Telegraph charge ring
	_telegraph_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.02
	torus.rings = 24
	torus.ring_segments = 10
	_telegraph_ring.mesh = torus
	_telegraph_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_telegraph_ring.position = Vector3(0.0, 0.5, 0.0)
	_telegraph_ring_mat = StandardMaterial3D.new()
	_telegraph_ring_mat.albedo_color = Color(0.88, 0.24, 0.44, 0.0)
	_telegraph_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_ring_mat.emission_enabled = true
	_telegraph_ring_mat.emission = Color(0.92, 0.26, 0.46)
	_telegraph_ring_mat.emission_energy_multiplier = 3.5
	_telegraph_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_ring.material_override = _telegraph_ring_mat
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(0.75, 0.28, 0.68)
	_eye_light.light_energy = 1.1
	_eye_light.omni_range = 7.0
	_eye_light.position = Vector3(0.0, 0.65, 0.85)
	add_child(_eye_light)

	# Golden purification burst particles
	_purify_particles = GPUParticles3D.new()
	_purify_particles.amount = 48
	_purify_particles.lifetime = 2.2
	_purify_particles.one_shot = true
	_purify_particles.explosiveness = 0.85
	_purify_particles.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.8
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 120.0
	pm.initial_velocity_min = 1.8
	pm.initial_velocity_max = 5.2
	pm.gravity = Vector3(0.0, 0.4, 0.0)
	pm.scale_min = 0.06
	pm.scale_max = 0.16
	pm.color = Color(1.0, 0.90, 0.50, 0.96)
	_purify_particles.process_material = pm
	var psp := SphereMesh.new()
	psp.radius = 0.4
	psp.height = 0.8
	psp.radial_segments = 6
	psp.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.95, 0.74, 0.94)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.88, 0.46)
	pmat.emission_energy_multiplier = 3.0
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	psp.material = pmat
	_purify_particles.draw_pass_1 = psp
	add_child(_purify_particles)


func _apply_materials(node: Node) -> void:
	if node == null:
		return
	var n: String = node.name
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
	if new_state == AIState.ATTACK:
		_attack_phase = 0
		_attack_phase_timer = 0.72
		_telegraph_sfx_played = false
		if _player_ref != null and _to_player.length_squared() > 0.01:
			_lunge_dir = _to_player.normalized()
	elif new_state == AIState.RETREAT:
		_telegraph_amount = 0.0


func _physics_process(delta: float) -> void:
	if _purified:
		return
	if _hit_invuln > 0.0:
		_hit_invuln = maxf(0.0, _hit_invuln - delta)

	_tick_reaction_and_timers(delta)
	_sample_player_perception(delta, Vector3(0.0, 0.5, 0.0))

	var desired_vel := Vector3.ZERO
	var steer_smooth := 3.0
	var buoyancy_y := smooth_noise(_time * 0.55, noise_seed_c) * 0.50

	match _state:
		AIState.IDLE, AIState.WANDER:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.5)
			var t := _time * 0.55 + noise_seed_a * 0.1
			var target := Vector3(
				_origin.x + sin(t) * patrol_range * 0.85,
				_origin.y + cos(t * 1.25) * 1.4,
				0.0
			)
			desired_vel = (target - global_position) * 1.4
			if desired_vel.length() > drift_speed:
				desired_vel = desired_vel.normalized() * drift_speed
			if absf(_vel.x) > 0.15:
				_steer_facing(_vel.x, delta)
			if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
				_request_state(AIState.CHASE, 0.35)

		AIState.LISTEN, AIState.INVESTIGATE, AIState.FOLLOW:
			_telegraph_amount = move_toward(_telegraph_amount, 0.25, delta * 2.0)
			desired_vel = Vector3(smooth_noise(_time * 0.8, noise_seed_a) * 0.6, buoyancy_y, 0.0)
			if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
				_request_state(AIState.CHASE, 0.35)
			elif _state_time >= _state_duration:
				_request_state(AIState.WANDER, 0.35)

		AIState.CHASE:
			_telegraph_amount = move_toward(_telegraph_amount, 0.45, delta * 2.2)
			if _player_ref == null or _player_hidden or _player_dist > detect_radius + 4.5 or absf(global_position.x - _origin.x) > patrol_range + 8.0:
				_request_state(AIState.LISTEN, 0.45)
			else:
				var dir_to := _to_player.normalized()
				var perp := Vector3(-dir_to.y, dir_to.x, 0.0)
				desired_vel = (dir_to + perp * sin(_time * 2.0) * 0.35).normalized() * chase_speed
				_steer_facing(_to_player.x, delta)
				if _player_dist < strike_range and _attack_cooldown <= 0.0:
					_request_state(AIState.ATTACK, 0.25)

		AIState.ATTACK:
			_attack_phase_timer -= delta
			if _attack_phase == 0:
				_telegraph_amount = clampf(1.0 - (_attack_phase_timer / 0.72), 0.25, 1.0)
				_play_telegraph_cue(0.50, -8.5)
				if _player_ref != null and not _player_hidden and _attack_phase_timer > 0.20:
					_lunge_dir = _to_player.normalized()
					_steer_facing(_lunge_dir.x, delta * 1.6)
				desired_vel = -_lunge_dir * 1.9
				steer_smooth = 6.0
				if _attack_phase_timer <= 0.0:
					_attack_phase = 1
					_attack_phase_timer = 0.54
					_vel = _lunge_dir * lunge_speed
					AudioManager.play_sfx("jump", -5.5, 0.52)
			else:
				_telegraph_amount = 1.0
				global_position += _vel * delta
				_vel = _vel.move_toward(Vector3.ZERO, 6.0 * delta)
				if _attack_phase_timer <= 0.0:
					_attack_cooldown = 1.65
					_enter_state_immediate(AIState.RECOVER, 1.1)

		AIState.RETREAT:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 4.0)
			var away := -_to_player.normalized() if (_player_ref != null and _to_player.length_squared() > 0.01) else Vector3(-_dir, 0.4, 0.0).normalized()
			desired_vel = (away + Vector3(0.0, 0.45, 0.0)).normalized() * 5.2
			if _state_time >= _state_duration:
				_enter_state_immediate(AIState.RECOVER, 0.9)

		AIState.RECOVER:
			_telegraph_amount = move_toward(_telegraph_amount, 0.0, delta * 2.5)
			desired_vel = Vector3(0.0, buoyancy_y, 0.0)
			if _state_time >= _state_duration:
				_request_state(AIState.WANDER, 0.35)

	if not (_state == AIState.ATTACK and _attack_phase == 1):
		_vel = _vel.lerp(desired_vel, minf(1.0, delta * steer_smooth))
		global_position += _vel * delta

	# Keep guardian inside the Root Hollow bounds
	global_position.x = clampf(global_position.x, _origin.x - patrol_range - 3.5, _origin.x + patrol_range + 3.5)
	global_position.y = clampf(global_position.y, _origin.y - 2.6, _origin.y + 4.8)
	global_position.z = 0.0

	_evaluate_player_contact(
		1.25 if (_state == AIState.ATTACK and _attack_phase == 1) else 0.98,
		2.35,
		Vector3.ZERO,
		_state == AIState.ATTACK and _attack_phase == 1
	)
	_animate_guardian(delta)


func _animate_guardian(delta: float) -> void:
	if _model_root != null:
		var cam_bias := -0.32 if cos(_facing_angle) >= 0.0 else 0.32
		_model_root.rotation.y = lerp_angle(_model_root.rotation.y, _facing_angle + cam_bias, minf(1.0, delta * 5.0))
		_model_root.position.y = sin(_breathe_time) * 0.08
	if _seal_orbit != null:
		_seal_orbit.rotation.y = _time * 1.45
		_seal_orbit.position.y = 1.95 + sin(_time * 2.2) * 0.12
	if _telegraph_ring != null:
		if _state == AIState.ATTACK and _attack_phase == 0:
			_telegraph_ring.visible = true
			_telegraph_ring.scale = Vector3.ONE * lerpf(1.6, 0.5, _telegraph_amount)
			_telegraph_ring_mat.albedo_color.a = clampf(_telegraph_amount * 0.85, 0.0, 0.85)
		else:
			_telegraph_ring.visible = false
	if _ink_mat != null:
		_ink_mat.set_shader_parameter("telegraph_amount", _telegraph_amount)
		_ink_mat.set_shader_parameter("recoil_amount", _recoil_amount)
	if _hood_mat != null:
		_hood_mat.set_shader_parameter("telegraph_amount", _telegraph_amount)
		_hood_mat.set_shader_parameter("recoil_amount", _recoil_amount)


func repel_from(burst_origin: Vector3) -> void:
	if _purified:
		return
	var away := global_position - burst_origin
	away.z = 0.0
	if away.length_squared() < 0.01:
		away = Vector3.RIGHT
	_vel = away.normalized() * 12.0
	_recoil_amount = 1.0
	_telegraph_amount = 0.0
	_enter_state_immediate(AIState.RETREAT, 1.8)

	if _hit_invuln > 0.0:
		return
	_hit_invuln = 0.85
	_hits_taken += 1

	# Extinguish one orbiting shadow seal orb per Light Burst hit
	var rem_idx := hits_required - _hits_taken
	if rem_idx >= 0 and rem_idx < _seal_orbs.size():
		_seal_orbs[rem_idx].visible = false

	AudioManager.play_sfx("flower_chime", -2.5, 0.85 + float(_hits_taken) * 0.18)

	if _hits_taken >= hits_required:
		_purify_guardian()
	else:
		var remaining := hits_required - _hits_taken
		GameState.lore_whisper.emit("Lumi's spirit light fractures the shadow guardian (%d seal%s remaining)!" % [remaining, "" if remaining == 1 else "s"])


func _purify_guardian() -> void:
	_purified = true
	set_physics_process(false)
	if _model_root != null:
		_model_root.visible = false
	if _seal_orbit != null:
		_seal_orbit.visible = false
	if _telegraph_ring != null:
		_telegraph_ring.visible = false
	if _eye_light != null:
		_eye_light.light_energy = 0.0
	if _purify_particles != null:
		_purify_particles.restart()
		_purify_particles.emitting = true

	AudioManager.play_sfx("sanctuary", -2.0, 1.15)
	GameState.lore_whisper.emit("The mysterious shadow dissolves into drifting golden memories...")
	guardian_purified.emit()

	# Awaken Branch C's Memory Root Shrine automatically
	for node in get_tree().get_nodes_in_group("memory_root_nodes"):
		if is_instance_valid(node) and str(node.get("branch_id")) == target_root_branch:
			if node.has_method("unlock_and_awaken"):
				node.call("unlock_and_awaken")
			return
	# Fallback: notify the Memory Tree directly if root node isn't present
	for tree in get_tree().get_nodes_in_group("memory_tree_landmark"):
		if is_instance_valid(tree) and tree.has_method("activate_root"):
			tree.call("activate_root", target_root_branch, "Root of Stillness")
