extends AnimatableBody3D
## Collapsing Forest Branch (Region 05 — The Hanging Root Valley).
## Flexes under Lumi's weight, shudders with falling bark/moss warning particles
## for `shudder_duration` seconds, snaps & tumbles into the chasm, then regrows
## cleanly with an emerald-cyan spirit shimmer after `respawn_delay` seconds.

const BRANCH_MODEL_PATH := "res://assets/models/plat_curved_branch.glb"
const FALLBACK_MODEL_PATH := "res://assets/models/moss_platform.glb"
const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"

enum BranchState { INTACT, SHUDDERING, FALLING, REGROWING }

@export var shudder_duration: float = 0.78
@export var respawn_delay: float = 3.2
@export var flip_branch: bool = false
@export var tint: Color = Color(0.74, 0.72, 0.44)

var _origin: Vector3 = Vector3.ZERO
var _state: BranchState = BranchState.INTACT
var _state_timer: float = 0.0
var _fall_vel: float = 0.0
var _fall_rot_vel: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _prev_pos: Vector3 = Vector3.ZERO
var _current_vel: Vector3 = Vector3.ZERO

var _visual_root: Node3D
var _collider: CollisionShape3D
var _crack_particles: GPUParticles3D
var _seam_glow: MeshInstance3D
var _seam_mat: StandardMaterial3D


func _ready() -> void:
	sync_to_physics = true
	add_to_group("reactive_platform")
	_origin = global_position
	_prev_pos = global_position
	_base_scale = scale
	_collider = get_node_or_null("CollisionShape3D") as CollisionShape3D
	_build_visual()


func _build_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "BranchVisualRoot"
	add_child(_visual_root)

	var path := BRANCH_MODEL_PATH if ResourceLoader.exists(BRANCH_MODEL_PATH) else FALLBACK_MODEL_PATH
	if ResourceLoader.exists(path):
		var ps: PackedScene = load(path)
		if ps != null:
			var vis := ps.instantiate() as Node3D
			if vis != null:
				vis.name = "BranchMesh"
				vis.scale = Vector3(-1.02 if flip_branch else 1.02, 0.88, 0.90)
				vis.position = Vector3(0.0, -0.05, 0.0)
				_visual_root.add_child(vis)

	var is_ch2 := GameState.active_chapter == 2
	var seed_val := int(absf(_origin.x * 29.0 + _origin.y * 59.0)) + 7
	var plat_mat := OrganicPlatformBuilder.get_platform_bark_material(is_ch2, tint, false)
	if plat_mat != null:
		_apply_shader_recursive(_visual_root, plat_mat)

	OrganicPlatformBuilder.dress_platform(_visual_root, 1.40, 0.86, is_ch2, seed_val, 0.52)

	# Subtle dry-amber fracture seam across the branch so players recognize it is fragile
	_seam_glow = MeshInstance3D.new()
	_seam_glow.name = "FractureSeam"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.24, 1.35)
	_seam_glow.mesh = bm
	_seam_glow.position = Vector3(0.0, -0.18, 0.0)
	_seam_glow.rotation_degrees = Vector3(0.0, 0.0, 18.0 if not flip_branch else -18.0)
	_seam_mat = StandardMaterial3D.new()
	_seam_mat.albedo_color = Color(0.95, 0.78, 0.34, 0.88)
	_seam_mat.emission_enabled = true
	_seam_mat.emission = Color(0.95, 0.76, 0.28)
	_seam_mat.emission_energy_multiplier = 0.85
	_seam_mat.roughness = 0.55
	_seam_glow.material_override = _seam_mat
	_visual_root.add_child(_seam_glow)

	# Falling bark & moss warning crumbs during shudder / snap
	_crack_particles = GPUParticles3D.new()
	_crack_particles.name = "CrackParticles"
	_crack_particles.amount = 24
	_crack_particles.lifetime = 0.95
	_crack_particles.emitting = false
	_crack_particles.position = Vector3(0.0, -0.25, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.2, 0.15, 0.45)
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 38.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.scale_min = 0.045
	pm.scale_max = 0.11
	pm.color = Color(0.76, 0.68, 0.36, 0.92)
	_crack_particles.process_material = pm

	var crumb := BoxMesh.new()
	crumb.size = Vector3(0.45, 0.32, 0.35)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.48, 0.42, 0.24)
	cmat.emission_enabled = true
	cmat.emission = Color(0.75, 0.66, 0.28)
	cmat.emission_energy_multiplier = 0.65
	crumb.material = cmat
	_crack_particles.draw_pass_1 = crumb
	add_child(_crack_particles)


func _apply_shader_recursive(node: Node, plat_mat: ShaderMaterial) -> void:
	for child in node.get_children():
		if child.name == "NaturalPlatformVisual" or child.name == "FractureSeam":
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
	var next_pos := global_position

	match _state:
		BranchState.INTACT:
			next_pos = _origin
			rotation.z = lerpf(rotation.z, 0.0, minf(1.0, delta * 8.0))
			if _visual_root != null:
				_visual_root.position = Vector3.ZERO
				_visual_root.scale = Vector3.ONE
				_visual_root.visible = true
			if _seam_mat != null:
				_seam_mat.emission_energy_multiplier = 0.85

		BranchState.SHUDDERING:
			_state_timer += delta
			var frac := clampf(_state_timer / maxf(shudder_duration, 0.1), 0.0, 1.0)
			var shake_amp := lerpf(0.04, 0.14, frac)
			if _visual_root != null:
				_visual_root.position = Vector3(
					sin(_state_timer * 58.0) * shake_amp,
					-frac * 0.20 + cos(_state_timer * 46.0) * (shake_amp * 0.5),
					0.0
				)
			rotation.z = (-0.06 if not flip_branch else 0.06) * frac + sin(_state_timer * 42.0) * 0.035
			if _seam_mat != null:
				_seam_mat.emission_energy_multiplier = lerpf(1.2, 3.6, frac)
			if _state_timer >= shudder_duration:
				_begin_fall()

		BranchState.FALLING:
			_state_timer += delta
			_fall_vel += 19.5 * delta
			next_pos = Vector3(global_position.x, global_position.y - _fall_vel * delta, _origin.z)
			rotation.z += _fall_rot_vel * delta
			if _visual_root != null:
				var shrink := clampf(1.0 - (_state_timer / 1.1), 0.0, 1.0)
				_visual_root.scale = Vector3.ONE * maxf(0.01, shrink)
				if shrink <= 0.02:
					_visual_root.visible = false
			if _state_timer >= respawn_delay:
				_begin_regrow()

		BranchState.REGROWING:
			_state_timer += delta
			var t := clampf(_state_timer / 0.55, 0.0, 1.0)
			var ease_t := 1.0 - pow(1.0 - t, 3.0)
			next_pos = _origin
			rotation.z = lerpf(rotation.z, 0.0, minf(1.0, delta * 12.0))
			if _visual_root != null:
				_visual_root.visible = true
				_visual_root.position = Vector3.ZERO
				_visual_root.scale = Vector3.ONE * maxf(0.05, ease_t)
			if _seam_mat != null:
				_seam_mat.emission = Color(0.32, 0.96, 0.88).lerp(Color(0.95, 0.76, 0.28), t)
				_seam_mat.emission_energy_multiplier = lerpf(2.8, 0.85, t)
			if t >= 1.0:
				_state = BranchState.INTACT
				if _collider != null:
					_collider.disabled = false

	if delta > 0.0001:
		_current_vel = (next_pos - _prev_pos) / delta
	_prev_pos = next_pos
	global_position = next_pos


func _trigger_shudder() -> void:
	if _state != BranchState.INTACT:
		return
	_state = BranchState.SHUDDERING
	_state_timer = 0.0
	if _crack_particles != null:
		_crack_particles.emitting = true
	AudioManager.play_sfx("step", -5.5, 0.62)


func _begin_fall() -> void:
	_state = BranchState.FALLING
	_state_timer = 0.0
	_fall_vel = 1.6
	_fall_rot_vel = -1.35 if not flip_branch else 1.35
	if _collider != null:
		_collider.disabled = true
	if _crack_particles != null:
		_crack_particles.emitting = false
	AudioManager.play_sfx("land", -6.0, 0.58)


func _begin_regrow() -> void:
	_state = BranchState.REGROWING
	_state_timer = 0.0
	global_position = _origin
	_prev_pos = _origin
	rotation.z = 0.0
	if _visual_root != null:
		_visual_root.visible = true
		_visual_root.scale = Vector3.ONE * 0.05


func on_player_landed(_impact_speed: float, _world_pos: Vector3, _player_vel: Vector3) -> void:
	_trigger_shudder()


func on_player_standing(_world_pos: Vector3, _player_vel: Vector3, _player_accel_x: float, _delta: float) -> void:
	_trigger_shudder()


func get_platform_velocity() -> Vector3:
	return _current_vel
