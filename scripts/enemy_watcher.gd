extends ShadowEnemyBase
## ENEMY D — THE WATCHER
## Larger mysterious shadow creature hidden among the ancient background trees.
## Uses individualized reaction delays, continuous procedural noise, spring-damped
## gaze tracking, and atmospheric AI states (IDLE / LISTEN / INVESTIGATE / FOLLOW /
## RETREAT into mist / RECOVER) without attacking directly.

const WATCHER_MODEL_PATH := "res://assets/models/enemy_watcher.glb"
const SHADOW_SHADER_PATH := "res://assets/shaders/shadow_creature.gdshader"
const WRAITH_INK_SHADER_PATH := "res://assets/shaders/wraith_ink.gdshader"

@export var observe_radius: float = 19.0
@export var shy_close_radius: float = 3.2
@export var max_eye_brightness: float = 3.6
@export var base_scale: float = 1.15

var _eye_visibility: float = 0.0
var _gaze_timer: float = 0.0
var _blink_timer: float = 3.5

# Spring-damper secondary motion for head & body sway
var _sway_x: float = 0.0
var _sway_vx: float = 0.0

var _model_root: Node3D
var _head_pivot: Node3D
var _eye_l: MeshInstance3D
var _eye_r: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _shroud_mat: ShaderMaterial
var _eye_mat: StandardMaterial3D
var _eye_light: OmniLight3D


var _wave_cooldown: float = 3.2
var _summon_cooldown: float = 8.5
var _active_summons: int = 0
var _combat_active: bool = false


func _ready() -> void:
	add_to_group("watchers")
	add_to_group("enemies")
	max_hp = 120.0
	hp = max_hp
	detect_radius = observe_radius
	hearing_radius = observe_radius + 4.0
	_init_individuality([Personality.CURIOUS, Personality.TIMID, Personality.STALKER])
	trait_breathe_freq *= 0.55 # Slow, ancient breathing
	_enter_state_immediate(AIState.IDLE, randf_range(1.5, 3.5))
	_blink_timer = randf_range(2.2, 5.4)
	_build_visual()
	_build_floating_hp_bar(4.8 * base_scale)


func _build_visual() -> void:
	var scene: PackedScene = load(WATCHER_MODEL_PATH)
	if scene != null:
		_model_root = scene.instantiate() as Node3D
		_model_root.scale = Vector3.ONE * base_scale
		add_child(_model_root)
	else:
		_model_root = Node3D.new()
		add_child(_model_root)

	var sh_body: Shader = load(SHADOW_SHADER_PATH)
	if sh_body != null:
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = sh_body
		_shadow_mat.set_shader_parameter("core_color", Color(0.035, 0.031, 0.071))   # #090812
		_shadow_mat.set_shader_parameter("mid_color", Color(0.063, 0.094, 0.169))    # #10182B
		_shadow_mat.set_shader_parameter("rim_color", Color(0.188, 0.125, 0.267))    # #302044
		_shadow_mat.set_shader_parameter("accent_color", Color(0.471, 0.169, 0.271)) # #782B45
		_shadow_mat.set_shader_parameter("rim_strength", 0.24)
		_shadow_mat.set_shader_parameter("breathe_amp", 0.015)
		_shadow_mat.set_shader_parameter("breathe_speed", trait_breathe_freq)
		_shadow_mat.set_shader_parameter("fog_fade", 0.44)

	var sh_ink: Shader = load(WRAITH_INK_SHADER_PATH)
	if sh_ink != null:
		_shroud_mat = ShaderMaterial.new()
		_shroud_mat.shader = sh_ink
		_shroud_mat.set_shader_parameter("core_color", Color(0.035, 0.031, 0.071))
		_shroud_mat.set_shader_parameter("fold_color", Color(0.063, 0.094, 0.169))
		_shroud_mat.set_shader_parameter("rim_color", Color(0.188, 0.125, 0.267))
		_shroud_mat.set_shader_parameter("flow_speed", 0.78 * trait_speed_mult)
		_shroud_mat.set_shader_parameter("sway_amp", 0.11)
		_shroud_mat.set_shader_parameter("opacity", 0.56)

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_eye_mat.albedo_color = Color(0.92, 0.56, 0.94, 0.0)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.88, 0.36, 0.68)
	_eye_mat.emission_energy_multiplier = 0.0
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_bind_model_nodes(_model_root)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(0.62, 0.28, 0.56)
	_eye_light.light_energy = 0.0
	_eye_light.omni_range = 6.5
	_eye_light.position = Vector3(0.0, 4.15 * base_scale, 1.2)
	add_child(_eye_light)


func _bind_model_nodes(node: Node) -> void:
	if node == null:
		return
	var n: String = node.name
	if n == "WatcherHead" and node is Node3D:
		_head_pivot = node as Node3D
	elif n == "EyeL" and node is MeshInstance3D:
		_eye_l = node as MeshInstance3D
		_eye_l.material_override = _eye_mat
	elif n == "EyeR" and node is MeshInstance3D:
		_eye_r = node as MeshInstance3D
		_eye_r.material_override = _eye_mat
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if n == "WatcherShroud" and _shroud_mat != null:
			mi.material_override = _shroud_mat
		elif _shadow_mat != null:
			mi.material_override = _shadow_mat
	for child in node.get_children():
		_bind_model_nodes(child)


func _process(delta: float) -> void:
	_tick_reaction_and_timers(delta)
	_sample_player_perception(delta, Vector3(0.0, 3.8 * base_scale, 0.0))

	var target_vis := 0.0
	var target_yaw := smooth_noise(_time * 0.22, noise_seed_a) * 0.16
	var target_pitch := smooth_noise(_time * 0.18, noise_seed_b) * 0.08
	var horiz_dist := 999.0
	var vert_dist := 999.0
	var dx := 0.0
	var dy := 0.0

	if _player_ref != null and is_instance_valid(_player_ref):
		dx = _player_ref.global_position.x - global_position.x
		dy = _player_ref.global_position.y - (global_position.y + 3.8 * base_scale)
		horiz_dist = absf(dx)
		vert_dist = absf(dy)

	var in_view := _player_ref != null and horiz_dist < observe_radius and vert_dist < 14.0

	match _state:
		AIState.IDLE:
			_gaze_timer = maxf(0.0, _gaze_timer - delta * 0.5)
			if in_view:
				_request_state(AIState.LISTEN, 1.2)
		AIState.LISTEN:
			target_vis = 0.42 + 0.12 * smooth_noise(_time * 0.7, noise_seed_c)
			target_yaw = clampf(dx / 14.0, -0.35, 0.35)
			if not in_view:
				_request_state(AIState.IDLE, 0.8)
			elif _state_time >= 0.75:
				_request_state(AIState.FOLLOW, 0.9)
		AIState.INVESTIGATE, AIState.FOLLOW:
			if not in_view:
				_request_state(AIState.RECOVER, 0.9)
			else:
				_gaze_timer += delta
				var pulse := 0.80 + 0.20 * smooth_noise(_time * 0.9, noise_seed_a)
				var edge_fade := clampf(1.0 - (horiz_dist / observe_radius), 0.18, 1.0)
				target_vis = pulse * clampf(edge_fade * 1.35, 0.0, 1.0)
				target_yaw = clampf(dx / 12.0, -1.0, 1.0) * 0.36
				target_pitch = clampf(dy / 10.0, -0.6, 0.6) * 0.22
				# Shyly retreats into the mist if Lumi lingers right beneath or unleashes bright light
				if (horiz_dist < shy_close_radius and _gaze_timer > 4.2 * trait_rest_freq) or (_player_light > 0.95 and horiz_dist < 9.5):
					_gaze_timer = 0.0
					_enter_state_immediate(AIState.RETREAT, randf_range(5.5, 8.5))
		AIState.RETREAT:
			target_vis = 0.0
			target_yaw = -0.25 * signf(dx + 0.01)
			if _state_time >= _state_duration:
				_enter_state_immediate(AIState.RECOVER, 1.8)
		AIState.RECOVER:
			target_vis = 0.0
			if _state_time >= _state_duration:
				_enter_state_immediate(AIState.IDLE)
		_:
			_enter_state_immediate(AIState.IDLE)

	var fade_rate := 1.15 if target_vis > _eye_visibility else 0.72
	_eye_visibility = lerpf(_eye_visibility, target_vis, minf(1.0, delta * fade_rate))

	# Spring-damped ancient breathing & atmospheric canopy sway
	var breath := sin(_breathe_time)
	var target_sway := smooth_noise(_time * 0.32, noise_seed_b) * 0.18
	var ssw := step_spring(_sway_x, _sway_vx, target_sway, 14.0, 4.8, delta)
	_sway_x = ssw.x
	_sway_vx = ssw.y

	if _model_root != null:
		_model_root.position.y = breath * 0.14
		_model_root.position.x = _sway_x

	# Spring-damped head gaze tracking
	var sy := step_spring(_head_yaw, _head_yaw_vel, target_yaw, 20.0, 7.2, delta)
	_head_yaw = sy.x
	_head_yaw_vel = sy.y
	var sp := step_spring(_head_pitch, _head_pitch_vel, -target_pitch, 18.0, 7.0, delta)
	_head_pitch = sp.x
	_head_pitch_vel = sp.y

	if _head_pivot != null:
		_head_pivot.rotation.y = _head_yaw
		_head_pivot.rotation.x = _head_pitch

	# Slow eerie blink
	_blink_timer -= delta
	var blink_scale := 1.0
	if _blink_timer < 0.26:
		blink_scale = 0.08
		if _blink_timer <= 0.0:
			_blink_timer = randf_range(3.4, 7.2)

	if _eye_l != null:
		_eye_l.scale.y = lerpf(_eye_l.scale.y, 0.68 * blink_scale, minf(1.0, delta * 12.0))
	if _eye_r != null:
		_eye_r.scale.y = lerpf(_eye_r.scale.y, 0.68 * blink_scale, minf(1.0, delta * 12.0))

	var eff_vis := _eye_visibility * (0.2 + 0.8 * blink_scale)
	_eye_mat.albedo_color.a = clampf(eff_vis, 0.0, 0.96)
	_eye_mat.emission_energy_multiplier = eff_vis * max_eye_brightness
	if _eye_light != null:
		_eye_light.light_energy = eff_vis * 0.85

	if _shadow_mat != null:
		_shadow_mat.set_shader_parameter("fog_fade", lerpf(0.28, 0.72, _eye_visibility))
		_shadow_mat.set_shader_parameter("rim_strength", lerpf(0.18, 0.55, _eye_visibility))
		_shadow_mat.set_shader_parameter("purify_amount", clampf(purify_progress, 0.0, 1.0))
	if _shroud_mat != null:
		_shroud_mat.set_shader_parameter("opacity", lerpf(0.22, 0.58, _eye_visibility) * (1.0 - clampf(purify_progress, 0.0, 1.0)))
		_shroud_mat.set_shader_parameter("drift_x", clampf(_sway_vx * 0.8, -0.6, 0.6))

	_update_floating_hp_bar(delta)
	if is_purifying:
		_step_purification(delta, 3, 24.0)
		return

	# Combat-active Watcher behavior when Lumi is close on the gameplay plane (abs(z) < 4.5 or damaged)
	if _player_ref != null and is_instance_valid(_player_ref) and (_combat_active or (absf(global_position.z) < 4.5 and horiz_dist < 13.5)):
		if _state == AIState.FOLLOW or _state == AIState.INVESTIGATE:
			_wave_cooldown -= delta
			_summon_cooldown -= delta
			if _wave_cooldown <= 0.0 and not _player_hidden:
				_wave_cooldown = randf_range(3.2, 4.4)
				_cast_dark_energy_wave()
			if _summon_cooldown <= 0.0 and _active_summons < 2 and not _player_hidden:
				_summon_cooldown = 11.0
				_summon_shadow_creature()


func _cast_dark_energy_wave() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	var origin := Vector3(global_position.x, global_position.y + 2.4 * base_scale, 0.12)
	var base_dir := (_player_ref.global_position + Vector3(0.0, 0.4, 0.0) - origin)
	base_dir.z = 0.0
	if base_dir.length_squared() < 0.05:
		base_dir = Vector3.LEFT
	base_dir = base_dir.normalized()
	for spread in [-0.22, 0.0, 0.22]:
		var d := Vector3(
			base_dir.x * cos(spread) - base_dir.y * sin(spread),
			base_dir.x * sin(spread) + base_dir.y * cos(spread),
			0.0
		)
		CombatVFX.spawn_dark_projectile(origin, d * 5.8, 1, 0.62, 3.6, 0.25, 0.65, self)
	AudioManager.play_combat_sfx_3d("enemy_dark_cast", origin, AudioManager.BUS_ENEMY_ATTACKS, -5.5, 0.78, 0.04)


func _summon_shadow_creature() -> void:
	if not ResourceLoader.exists("res://scenes/enemy_hollow.tscn"):
		return
	var ps: PackedScene = load("res://scenes/enemy_hollow.tscn")
	if ps == null or get_parent() == null:
		return
	var h := ps.instantiate() as Node3D
	h.global_position = Vector3(global_position.x + randf_range(-2.2, 2.2), global_position.y + 0.5, 0.0)
	get_parent().add_child(h)
	_active_summons += 1
	CombatVFX.spawn_dark_ink_burst(h.global_position, 1.2)
	h.tree_exited.connect(func() -> void:
		_active_summons = maxi(0, _active_summons - 1)
	)


func _on_combat_damaged(_amount: float, _hit_pos: Vector3, _knockback: Vector3, _source: String) -> void:
	_combat_active = true
	if hp < max_hp * 0.55 and _state != AIState.RETREAT and randf() < 0.35:
		_enter_state_immediate(AIState.RETREAT, 2.8)


func get_hit_center() -> Vector3:
	return Vector3(global_position.x, global_position.y + 2.4 * base_scale, 0.0)


func get_hit_radius() -> float:
	return 1.65
