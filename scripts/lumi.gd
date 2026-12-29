extends CharacterBody3D
## Lumi — adorable little white ghost girl with realistic fixed-timestep player physics,
## smooth acceleration & deceleration, momentum, variable jump height, air resistance,
## coyote time (120ms), jump buffer (150ms), slope adaptation, moving-platform attachment,
## collision recovery, and soft landing responses.

signal near_death_dodge
signal rest_state_changed(is_resting: bool)
signal hidden_state_changed(is_hidden: bool)
signal hurt_flash
signal interact_prompt_changed(prompt_text: String)
signal landed(world_pos: Vector3, heavy: bool)
signal stepped(world_pos: Vector3)
signal safe_illumination_changed(is_safe_lit: bool)
signal combat_hit_feedback(world_pos: Vector3, heavy: bool, dir_x: float)
signal shield_parry_triggered(world_pos: Vector3)
signal silver_reflection_triggered(world_pos: Vector3)
signal memory_vision_toggled(active: bool)
signal ultimate_cinematic_started
signal ultimate_cinematic_finished
signal respawned

# Suggested Section 13 gameplay scale & realistic movement feel
@export var character_height: float = 1.2
@export var walk_speed: float = 2.0
@export var run_speed: float = 4.5
@export var accel_ground: float = 14.5
@export var decel_ground: float = 13.5
@export var turn_decel_ground: float = 22.0
@export var accel_air: float = 10.5
@export var turn_decel_air: float = 13.0
@export var air_drag_x: float = 0.55
@export var air_drag_y: float = 0.10

# Gravity, jump height (2.5–3.0 units), coyote (120ms), jump buffer (150ms)
@export var gravity: float = 20.0
@export var fall_gravity_multiplier: float = 1.32
@export var apex_gravity_multiplier: float = 0.85
@export var jump_release_gravity_multiplier: float = 1.65
@export var max_fall_speed: float = 16.0
@export var jump_height: float = 2.8
@export var double_jump_height: float = 2.5
@export var jump_cut_multiplier: float = 0.48
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.15

# Spirit abilities, survival energy & wall movement
@export var glide_max_fall: float = -1.85
@export var glide_energy_cost: float = 16.0
@export var glide_max_duration: float = 4.0
@export var burst_energy_cost: float = 18.0
@export var reveal_pulse_energy_cost: float = 12.0
@export var illuminate_energy_cost: float = 7.5
@export var illuminate_pulse_duration: float = 4.5
@export var energy_regen_ground: float = 6.0
@export var energy_regen_sanctuary: float = 14.0
@export var energy_regen_air: float = 6.0
@export var wall_slide_speed: float = -2.4

const DISSOLVE_PARTICLE_COUNT: int = 240

var combat: LumiCombatController
var spirit_thread: SpiritThreadController
var facing: float = 1.0
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _jump_released_early: bool = false
var _double_jump_available: bool = true
var _is_gliding: bool = false
var _was_gliding: bool = false
var _glide_duration: float = 0.0
var _is_wall_sliding: bool = false
var _wall_normal_x: float = 0.0
var _burst_cooldown: float = 0.0
var _invuln_timer: float = 0.0
var _dodge_cooldown: float = 0.0
var _slowmo_timer: float = 0.0
var _step_timer: float = 0.0
var _breath_timer: float = 3.2
var _was_on_floor: bool = true
var _is_respawning: bool = false
var _cinematic_locked: bool = false
var _is_resting: bool = false
var _is_hidden: bool = false
var _cover_count: int = 0
var _updraft_strength: float = 0.0
var _last_accel_x: float = 0.0
var _current_platform: Node3D = null

var _nearby_vine: Node3D = null
var _attached_vine: Node3D = null
var _nearby_sanctuary: Node3D = null
var _custom_interact_prompt: String = ""

# Spiritual illumination & safe-area regeneration state
var _illumination_timer: float = 0.0
var _is_channeling_light: bool = false
var _in_dark_environment: bool = false
var _is_safe_illuminated: bool = true

# Emotional animation & environmental awareness state
var _time: float = 0.0
var _idle_timer: float = 0.0
var _sit_threshold: float = 7.5
var _jump_anticipation_timer: float = 0.0
var _double_jump_anim_timer: float = 0.0
var _land_anim_timer: float = 0.0
var _land_heavy: bool = false
var _peak_fall_speed: float = 0.0
var _balance_edge_dir: float = 0.0
var _foot_left_offset: float = 0.0
var _foot_right_offset: float = 0.0
var _slope_angle: float = 0.0
var _near_darkness: bool = false
var _look_offset: Vector3 = Vector3.ZERO
var _look_interest: float = 0.0
var _sound_event_pos: Vector3 = Vector3.ZERO
var _sound_event_timer: float = 0.0
var _respawn_phase: int = 0 # 0=active, 1=disappearing into light, 2=reassembling
var _respawn_progress: float = 0.0

# Secondary motion & VFX state
var _burst_ring_scale: float = 0.0
var _burst_ring_alpha: float = 0.0

# Visual nodes
var _avatar: Node3D
var _spirit_light: OmniLight3D
var _burst_ring: MeshInstance3D
var _burst_ring_mat: StandardMaterial3D
var _burst_wave_shell: MeshInstance3D
var _burst_wave_mat: ShaderMaterial
var _burst_particles: GPUParticles3D
var _trail_particles: GPUParticles3D
var _hurt_particles: GPUParticles3D
var _contact_shadow: Node3D = null
var _darkness_intensity: float = 0.0
var _dissolve_multimesh: MultiMeshInstance3D
var _dissolve_mm: MultiMesh
var _dissolve_mat: StandardMaterial3D
var _dp_origin: PackedVector3Array = PackedVector3Array()
var _dp_scatter: PackedVector3Array = PackedVector3Array()
var _dp_phase: PackedFloat32Array = PackedFloat32Array()
var _dp_size: PackedFloat32Array = PackedFloat32Array()
var _dp_delay: PackedFloat32Array = PackedFloat32Array()

# Chapter 02 Permanent Abilities: Silver Thread Grapple, Resonance Pulse, Moonlit Phase, Memory Vision
const MEMORY_VISION_DURATION: float = 8.0
const MEMORY_VISION_ENERGY_COST: float = 20.0
const MEMORY_VISION_COOLDOWN: float = 4.0

var _grapple_active: bool = false
var _grapple_anchor: Node3D = null
var _grapple_timer: float = 0.0
var _grapple_cd: float = 0.0
var _grapple_beam: MeshInstance3D = null
var _resonance_cd: float = 0.0
var _resonance_ring: MeshInstance3D = null
var _resonance_ring_mat: StandardMaterial3D = null
var _resonance_ring_scale: float = 0.0
var _resonance_ring_alpha: float = 0.0
var _phase_timer: float = 0.0
var _phase_cd: float = 0.0
var _phase_afterimage_timer: float = 0.0
var _base_collision_mask: int = 1
var _memory_vision_active: bool = false
var _memory_vision_timer: float = 0.0
var _memory_vision_cd: float = 0.0
var _mv_wave_sphere: MeshInstance3D = null
var _mv_wave_mat: StandardMaterial3D = null
var _mv_wave_scale: float = 0.0
var _mv_wave_alpha: float = 0.0
var _mv_silver_particles: GPUParticles3D = null


func _ready() -> void:
	add_to_group("player")
	axis_lock_linear_z = true
	# Include layer 8 (bit 128) for Chapter 02 Silver-Thread Barriers (phased through by Moonlit Phase)
	collision_mask = collision_mask | 128
	_base_collision_mask = collision_mask

	# Slope detection, moving-platform attachment, & anti-clipping tuning
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.28
	floor_stop_on_slope = true
	floor_constant_speed = true
	floor_block_on_wall = true
	max_slides = 6
	safe_margin = 0.025
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_ADD_VELOCITY

	_sit_threshold = randf_range(6.0, 10.0)
	_avatar = get_node_or_null("LumiAvatar")
	_build_vfx()
	_build_ch2_ability_vfx()

	combat = LumiCombatController.new()
	combat.name = "LumiCombatController"
	add_child(combat)
	combat.setup(self)
	combat.combat_hit_feedback.connect(func(pos: Vector3, heavy: bool, dir_x: float) -> void:
		combat_hit_feedback.emit(pos, heavy, dir_x)
	)
	combat.shield_parry_triggered.connect(func(pos: Vector3) -> void:
		shield_parry_triggered.emit(pos)
	)
	combat.silver_reflection_triggered.connect(func(pos: Vector3) -> void:
		if not GameState.reduced_motion:
			_slowmo_timer = 0.24
			Engine.time_scale = 0.26
		silver_reflection_triggered.emit(pos)
	)
	combat.ultimate_cinematic_started.connect(func() -> void:
		ultimate_cinematic_started.emit()
	)
	combat.ultimate_cinematic_finished.connect(func() -> void:
		ultimate_cinematic_finished.emit()
	)

	spirit_thread = SpiritThreadController.new()
	spirit_thread.name = "SpiritThreadController"
	add_child(spirit_thread)
	spirit_thread.setup(self)


func _build_vfx() -> void:
	# Section 09: Warm golden spiritual aura cast onto nearby grass, roots, flowers, and wet surfaces
	# (cull_mask=1 avoids blowing out Lumi's pearl-white face & eyes on layer 2)
	_spirit_light = OmniLight3D.new()
	_spirit_light.light_color = Color(1.0, 0.87, 0.54)
	_spirit_light.light_energy = 1.18
	_spirit_light.omni_range = 8.4
	_spirit_light.omni_attenuation = 1.45
	_spirit_light.light_cull_mask = 1
	_spirit_light.position = Vector3(0.0, 0.35, 0.65)
	add_child(_spirit_light)

	# Spiritual Light Burst: expanding translucent golden light wave ring + gossamer golden dome
	_burst_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 0.98
	torus.rings = 28
	torus.ring_segments = 12
	_burst_ring.mesh = torus
	_burst_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_burst_ring_mat = StandardMaterial3D.new()
	_burst_ring_mat.albedo_color = Color(1.0, 0.95, 0.76, 0.0)
	_burst_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_burst_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_burst_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_burst_ring_mat.emission_enabled = true
	_burst_ring_mat.emission = Color(1.0, 0.86, 0.48)
	_burst_ring_mat.emission_energy_multiplier = 2.4
	_burst_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_ring.material_override = _burst_ring_mat
	_burst_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst_ring.visible = false
	add_child(_burst_ring)

	_burst_wave_shell = MeshInstance3D.new()
	_burst_wave_shell.name = "GoldenLightWaveShell"
	var wave_sphere := SphereMesh.new()
	wave_sphere.radius = 0.92
	wave_sphere.height = 1.84
	wave_sphere.radial_segments = 24
	wave_sphere.rings = 14
	_burst_wave_shell.mesh = wave_sphere
	if ResourceLoader.exists("res://assets/shaders/golden_light_wave.gdshader"):
		_burst_wave_mat = ShaderMaterial.new()
		_burst_wave_mat.shader = load("res://assets/shaders/golden_light_wave.gdshader")
		_burst_wave_mat.set_shader_parameter("wave_alpha", 0.0)
		_burst_wave_mat.set_shader_parameter("wave_progress", 0.0)
		_burst_wave_shell.material_override = _burst_wave_mat
	_burst_wave_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst_wave_shell.position = Vector3(0.0, 0.12, 0.0)
	_burst_wave_shell.visible = false
	add_child(_burst_wave_shell)

	# Radial golden spark burst emitted with the expanding translucent golden light wave
	_burst_particles = GPUParticles3D.new()
	_burst_particles.name = "GoldenBurstParticles"
	_burst_particles.amount = 34
	_burst_particles.lifetime = 0.85
	_burst_particles.one_shot = true
	_burst_particles.explosiveness = 0.92
	_burst_particles.emitting = false
	_burst_particles.local_coords = false
	_burst_particles.position = Vector3(0.0, 0.14, 0.0)
	var bpm := ParticleProcessMaterial.new()
	bpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	bpm.emission_sphere_radius = 0.25
	bpm.direction = Vector3(0.0, 0.2, 0.0)
	bpm.spread = 180.0
	bpm.initial_velocity_min = 2.6
	bpm.initial_velocity_max = 6.2
	bpm.gravity = Vector3(0.0, 0.25, 0.0)
	bpm.damping_min = 2.8
	bpm.damping_max = 4.6
	bpm.scale_min = 0.024
	bpm.scale_max = 0.064
	var bgrad := Gradient.new()
	bgrad.set_color(0, Color(1.0, 0.99, 0.90, 0.96))
	bgrad.add_point(0.45, Color(1.0, 0.88, 0.52, 0.72))
	bgrad.set_color(bgrad.get_point_count() - 1, Color(0.95, 0.68, 0.24, 0.0))
	var bramp := GradientTexture1D.new()
	bramp.gradient = bgrad
	bpm.color_ramp = bramp
	_burst_particles.process_material = bpm
	var bp_mesh := SphereMesh.new()
	bp_mesh.radius = 0.5
	bp_mesh.height = 1.0
	bp_mesh.radial_segments = 6
	bp_mesh.rings = 4
	var bp_mat := StandardMaterial3D.new()
	bp_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	bp_mat.vertex_color_use_as_albedo = true
	bp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bp_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bp_mesh.material = bp_mat
	_burst_particles.draw_pass_1 = bp_mesh
	_burst_particles.layers = 2
	add_child(_burst_particles)

	# Soft slowly fading golden trailing spirit motes around Lumi
	_trail_particles = GPUParticles3D.new()
	_trail_particles.amount = 24
	_trail_particles.lifetime = 0.95
	_trail_particles.local_coords = false
	_trail_particles.position = Vector3(0.0, 0.05, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.30
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 55.0
	pm.initial_velocity_min = 0.16
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0.0, 0.38, 0.0)
	pm.scale_min = 0.020
	pm.scale_max = 0.050
	pm.color = Color(1.0, 0.93, 0.68, 0.80)
	_trail_particles.process_material = pm
	var pt_mesh := SphereMesh.new()
	pt_mesh.radius = 0.5
	pt_mesh.height = 1.0
	pt_mesh.radial_segments = 6
	pt_mesh.rings = 4
	var pt_mat := StandardMaterial3D.new()
	pt_mat.albedo_color = Color(1.0, 0.96, 0.82, 0.86)
	pt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pt_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pt_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	pt_mat.emission_enabled = true
	pt_mat.emission = Color(1.0, 0.86, 0.48)
	pt_mat.emission_energy_multiplier = 1.55
	pt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pt_mesh.material = pt_mat
	_trail_particles.draw_pass_1 = pt_mesh
	add_child(_trail_particles)

	# Soft luminous droplets emitted when Lumi takes damage (emotional feedback)
	_hurt_particles = GPUParticles3D.new()
	_hurt_particles.name = "SoftHurtParticles"
	_hurt_particles.amount = 28
	_hurt_particles.lifetime = 0.95
	_hurt_particles.one_shot = true
	_hurt_particles.explosiveness = 0.85
	_hurt_particles.emitting = false
	_hurt_particles.position = Vector3(0.0, 0.25, 0.0)
	var hpm := ParticleProcessMaterial.new()
	hpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	hpm.emission_sphere_radius = 0.30
	hpm.direction = Vector3(0.0, 1.0, 0.0)
	hpm.spread = 85.0
	hpm.initial_velocity_min = 0.65
	hpm.initial_velocity_max = 1.85
	hpm.gravity = Vector3(0.0, 0.28, 0.0)
	hpm.damping_min = 1.2
	hpm.damping_max = 2.0
	hpm.scale_min = 0.025
	hpm.scale_max = 0.062
	hpm.color = Color(0.92, 0.96, 1.0, 0.85)
	_hurt_particles.process_material = hpm
	var hp_mesh := SphereMesh.new()
	hp_mesh.radius = 0.5
	hp_mesh.height = 1.0
	hp_mesh.radial_segments = 6
	hp_mesh.rings = 4
	var hp_mat := StandardMaterial3D.new()
	hp_mat.albedo_color = Color(0.94, 0.96, 1.0, 0.88)
	hp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hp_mat.emission_enabled = true
	hp_mat.emission = Color(0.82, 0.92, 1.0)
	hp_mat.emission_energy_multiplier = 1.9
	hp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hp_mesh.material = hp_mat
	_hurt_particles.draw_pass_1 = hp_mesh
	_hurt_particles.layers = 2
	add_child(_hurt_particles)

	_build_dissolve_particles()

	# Soft ground-projected contact shadow under Lumi
	if ResourceLoader.exists("res://scripts/contact_shadow.gd"):
		var cs := MeshInstance3D.new()
		cs.name = "ContactShadow"
		cs.set_script(load("res://scripts/contact_shadow.gd"))
		cs.set("base_radius", 0.52)
		cs.set("max_opacity", 0.48)
		cs.set("max_height", 4.5)
		add_child(cs)
		_contact_shadow = cs


func _build_dissolve_particles() -> void:
	# 240 white glowing particles in a single MultiMesh draw call for defeat dissolve & reverse respawn coalesce
	_dissolve_mm = MultiMesh.new()
	_dissolve_mm.transform_format = MultiMesh.TRANSFORM_3D
	_dissolve_mm.use_colors = true
	_dissolve_mm.instance_count = DISSOLVE_PARTICLE_COUNT

	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = 6
	sp.rings = 4
	_dissolve_mat = StandardMaterial3D.new()
	_dissolve_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	_dissolve_mat.vertex_color_use_as_albedo = true
	_dissolve_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dissolve_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_dissolve_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_dissolve_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp.material = _dissolve_mat
	_dissolve_mm.mesh = sp

	_dissolve_multimesh = MultiMeshInstance3D.new()
	_dissolve_multimesh.name = "DissolveRespawnParticles"
	_dissolve_multimesh.multimesh = _dissolve_mm
	_dissolve_multimesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dissolve_multimesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dissolve_multimesh.layers = 2
	_dissolve_multimesh.visible = false
	add_child(_dissolve_multimesh)

	_dp_origin.resize(DISSOLVE_PARTICLE_COUNT)
	_dp_scatter.resize(DISSOLVE_PARTICLE_COUNT)
	_dp_phase.resize(DISSOLVE_PARTICLE_COUNT)
	_dp_size.resize(DISSOLVE_PARTICLE_COUNT)
	_dp_delay.resize(DISSOLVE_PARTICLE_COUNT)

	for i in range(DISSOLVE_PARTICLE_COUNT):
		# Sample origin points along Lumi's silhouette (dress hem -> torso -> head)
		var h_frac := float(i) / float(DISSOLVE_PARTICLE_COUNT)
		var body_y := lerpf(-0.46, 0.56, h_frac)
		var body_r := lerpf(0.32, 0.16, h_frac) if h_frac < 0.65 else lerpf(0.16, 0.24, (h_frac - 0.65) / 0.35)
		var ang := randf() * TAU
		var r := body_r * sqrt(randf())
		_dp_origin[i] = Vector3(cos(ang) * r, body_y, sin(ang) * r * 0.7)

		# Soft upward-swirling spherical cloud for dispersal / reverse coalescing
		var s_ang := randf() * TAU
		var s_elev := randf_range(-0.35, 1.0)
		var s_rad := randf_range(1.6, 4.4)
		_dp_scatter[i] = Vector3(
			cos(s_ang) * s_rad,
			0.55 + s_elev * s_rad * 0.72,
			sin(s_ang) * s_rad * 0.45
		)
		_dp_phase[i] = randf() * TAU
		_dp_size[i] = randf_range(0.032, 0.088)
		_dp_delay[i] = clampf(h_frac * 0.32 + randf_range(0.0, 0.14), 0.0, 0.45)


func _get_jump_velocity() -> float:
	return sqrt(maxf(0.1, 2.0 * gravity * jump_height))


func _get_double_jump_velocity() -> float:
	return sqrt(maxf(0.1, 2.0 * gravity * double_jump_height))


func _process(delta: float) -> void:
	# Decoupled render-rate visual animation for silky-smooth interpolation over fixed 60Hz physics
	_animate_visuals(delta)


func set_cinematic_control(active: bool) -> void:
	_cinematic_locked = active
	if active:
		velocity = Vector3.ZERO
		_is_gliding = false
		_was_gliding = false
		AudioManager.set_wing_glide_active(false)
		_is_wall_sliding = false
		_attached_vine = null
		if spirit_thread != null:
			spirit_thread.release_thread(false)
		facing = 1.0


func set_cinematic_facing(dir: float) -> void:
	facing = 1.0 if dir >= 0.0 else -1.0


func set_cinematic_velocity(vel: Vector3) -> void:
	velocity = vel


func set_awakening_phase(phase: String) -> void:
	if _avatar != null and _avatar.has_method("set_awakening_phase"):
		_avatar.call("set_awakening_phase", phase)


func trigger_awakening_tear() -> void:
	if _avatar != null and _avatar.has_method("spawn_glowing_tear"):
		_avatar.call("spawn_glowing_tear")


func _physics_process(delta: float) -> void:
	_time += delta
	_update_slowmo(delta)

	if _is_respawning or _cinematic_locked:
		return

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _burst_cooldown > 0.0:
		_burst_cooldown = maxf(0.0, _burst_cooldown - delta)
	if _dodge_cooldown > 0.0:
		_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if _jump_anticipation_timer > 0.0:
		_jump_anticipation_timer = maxf(0.0, _jump_anticipation_timer - delta)
	if _double_jump_anim_timer > 0.0:
		_double_jump_anim_timer = maxf(0.0, _double_jump_anim_timer - delta)
	if _land_anim_timer > 0.0:
		_land_anim_timer = maxf(0.0, _land_anim_timer - delta)
	if _sound_event_timer > 0.0:
		_sound_event_timer = maxf(0.0, _sound_event_timer - delta)

	var input_x := Input.get_axis("move_left", "move_right")
	var input_mag := absf(input_x)
	var wants_walk := Input.is_action_pressed("walk") or (_cover_count > 0 and Input.is_action_pressed("move_down"))

	if input_mag > 0.1:
		# Smoothly commit facing without snapping if reversing at high speed
		if signf(input_x) == signf(velocity.x) or absf(velocity.x) < walk_speed * 0.85:
			facing = 1.0 if input_x > 0.0 else -1.0
		if _is_resting:
			_set_resting(false)

	# Vine pendulum mode
	if _attached_vine != null and is_instance_valid(_attached_vine):
		_idle_timer = 0.0
		_current_platform = null
		_process_vine_swing(delta, input_x)
		return

	# Section 09: Spirit Thread elastic rope swing & target interaction
	if spirit_thread != null:
		var input_y := Input.get_axis("move_up", "move_down")
		if spirit_thread.step_physics(delta, input_x, input_y):
			_idle_timer = 0.0
			_current_platform = null
			_was_on_floor = false
			_update_energy_regeneration(delta, false)
			_recover_from_overlaps()
			global_position.z = 0.0
			return

	# Check grab vine or rest at sanctuary (E or Up/W)
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("move_up"):
		if _nearby_vine != null and is_instance_valid(_nearby_vine):
			_grab_vine(_nearby_vine)
			return
		elif _nearby_sanctuary != null and is_on_floor():
			_set_resting(not _is_resting)

	# Identify floor platform for moving-platform attachment & weight response
	var on_floor_now := is_on_floor()
	if on_floor_now:
		_current_platform = _detect_floor_platform()
	else:
		_current_platform = null

	# Step Spiritual Combat Controller (all 6 abilities, shield, dash, explosion, ultimate)
	if combat != null:
		var cres: Dictionary = combat.step_combat(delta, on_floor_now, facing)
		if bool(cres.get("override_velocity", false)):
			velocity = cres.get("velocity", Vector3.ZERO)
			_is_gliding = false
			_idle_timer = 0.0
			_update_energy_regeneration(delta, on_floor_now)
			move_and_slide()
			_recover_from_overlaps()
			global_position.z = 0.0
			return

	# Update coyote time (120ms), double jump, & soft/heavy landing responses
	if on_floor_now:
		_coyote_timer = coyote_time
		_double_jump_available = true
		_is_gliding = false
		_glide_duration = 0.0
		_is_wall_sliding = false
		_jump_released_early = false
		if not _was_on_floor and velocity.y <= 0.25:
			var impact := _peak_fall_speed
			var landing_intensity := clampf((impact - 2.2) / 9.5, 0.0, 1.0)
			var heavy := impact >= 10.5
			_land_heavy = heavy
			_land_anim_timer = 0.26 if heavy else lerpf(0.08, 0.17, landing_intensity)

			# Soft landing momentum absorption (preserves flow while feeling grounded)
			if impact > 2.8:
				velocity.x *= lerpf(0.96, 0.74, landing_intensity)

			# Transfer landing weight impulse to reactive moving/hanging platforms or bridges
			if _current_platform != null and is_instance_valid(_current_platform) and _current_platform.has_method("on_player_landed"):
				_current_platform.on_player_landed(impact, global_position, velocity)

			if _avatar != null and _avatar.has_method("trigger_landing"):
				_avatar.trigger_landing(heavy, landing_intensity)
			landed.emit(global_position, heavy)
			var vol_db := lerpf(-11.5, -4.2, landing_intensity)
			var pitch := randf_range(0.82, 0.92) if heavy else randf_range(0.95, 1.08)
			AudioManager.play_sfx("land", vol_db, pitch)
		_peak_fall_speed = 0.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		if velocity.y < 0.0:
			_peak_fall_speed = maxf(_peak_fall_speed, -velocity.y)

	# Jump buffer (150ms)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
		if _is_resting:
			_set_resting(false)
		if on_floor_now:
			_jump_anticipation_timer = 0.055
			if _avatar != null and _avatar.has_method("trigger_jump_anticipation"):
				_avatar.trigger_jump_anticipation()
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	# Compute target horizontal speed (2.0 u/s walk, 4.5 u/s run)
	var target_speed := 0.0
	if input_mag > 0.05:
		if wants_walk:
			target_speed = walk_speed * minf(1.0, input_mag / 0.65)
		elif input_mag <= 0.62:
			# Analog stick partial tilt smoothly walks up to walk_speed (2.0 u/s)
			target_speed = walk_speed * (input_mag / 0.62)
		else:
			var run_t := (input_mag - 0.62) / 0.38
			target_speed = lerpf(walk_speed, run_speed, run_t)

	# Slope-aware horizontal scaling when grounded
	var slope_accel_mult := 1.0
	if on_floor_now:
		var fn := get_floor_normal()
		var slope_sin := absf(fn.x)
		if input_mag > 0.05:
			var moving_uphill := (input_x * fn.x) < -0.02
			var moving_downhill := (input_x * fn.x) > 0.02
			if moving_uphill:
				target_speed *= (1.0 - slope_sin * 0.16)
				slope_accel_mult = 1.0 - slope_sin * 0.22
			elif moving_downhill:
				target_speed *= (1.0 + slope_sin * 0.10)
				slope_accel_mult = 1.0 + slope_sin * 0.14

	var target_vx := signf(input_x) * target_speed if input_mag > 0.05 else 0.0
	var prev_vx := velocity.x

	# Smooth acceleration, natural deceleration, slippery wet rock physics, and non-instant direction reversal
	var is_reversing := input_mag > 0.05 and absf(velocity.x) > 0.25 and (signf(input_x) != signf(velocity.x))
	var on_slippery := false
	var slip_mult := 1.0
	if on_floor_now and _current_platform != null and is_instance_valid(_current_platform):
		var slip_flag: Variant = _current_platform.get("is_slippery")
		if slip_flag is bool and bool(slip_flag):
			on_slippery = true
			var sf: Variant = _current_platform.get("slip_friction")
			slip_mult = clampf(float(sf) if (sf is float or sf is int) else 0.26, 0.16, 0.55)

	if on_floor_now:
		var rate: float
		if is_reversing:
			# Smooth braking through zero — glides gently on slippery wet rocks
			rate = turn_decel_ground * (slip_mult * 1.15 if on_slippery else 1.0)
		elif input_mag > 0.05:
			# Gently ease from standstill through walk speed into run speed
			var start_ease := 0.86 if absf(velocity.x) < walk_speed else 1.0
			rate = accel_ground * slope_accel_mult * start_ease * (slip_mult * 1.35 if on_slippery else 1.0)
		else:
			rate = decel_ground * (slip_mult * 0.78 if on_slippery else 1.0)
		velocity.x = move_toward(velocity.x, target_vx, rate * delta)
		if on_slippery:
			var fn := get_floor_normal()
			if absf(fn.x) > 0.04:
				velocity.x = clampf(velocity.x + fn.x * 5.2 * delta, -run_speed * 1.25, run_speed * 1.25)
	else:
		# Air resistance + momentum-preserving air control
		velocity.x -= velocity.x * air_drag_x * delta
		if input_mag > 0.05:
			var air_rate := turn_decel_air if is_reversing else accel_air
			velocity.x = move_toward(velocity.x, target_vx, air_rate * delta)

	_last_accel_x = (velocity.x - prev_vx) / maxf(delta, 0.001)

	# Wall slide detection
	_is_wall_sliding = false
	if not on_floor_now and is_on_wall() and velocity.y < 0.0:
		var wn := get_wall_normal()
		if absf(wn.x) > 0.7:
			_is_wall_sliding = true
			_wall_normal_x = signf(wn.x)
			_is_gliding = false

	# Jump / Wall Jump / Double Jump execution
	var jumped_this_frame := false
	if _jump_buffer > 0.0:
		if _coyote_timer > 0.0:
			var plat_vel := get_platform_velocity()
			velocity.y = _get_jump_velocity() + clampf(plat_vel.y * 0.35, -1.2, 2.2)
			velocity.x += clampf(plat_vel.x * 0.45, -2.5, 2.5)
			_coyote_timer = 0.0
			_jump_buffer = 0.0
			_jump_anticipation_timer = 0.0
			_jump_released_early = false
			jumped_this_frame = true
			# Push down slightly on reactive platform on jump-off (Newton's 3rd law)
			if _current_platform != null and is_instance_valid(_current_platform) and _current_platform.has_method("on_player_landed"):
				_current_platform.on_player_landed(4.2, global_position, velocity)
			if _avatar != null and _avatar.has_method("trigger_jump_launch"):
				_avatar.trigger_jump_launch(false)
			AudioManager.play_sfx("jump", -5.0, randf_range(0.95, 1.06))
		elif _is_wall_sliding:
			velocity.y = _get_jump_velocity() * 0.94
			velocity.x = _wall_normal_x * (run_speed * 1.18)
			facing = _wall_normal_x
			_jump_buffer = 0.0
			_is_wall_sliding = false
			_jump_released_early = false
			jumped_this_frame = true
			if _avatar != null and _avatar.has_method("trigger_jump_launch"):
				_avatar.trigger_jump_launch(false)
			AudioManager.play_sfx("jump", -4.0, 1.15)
		elif _double_jump_available and GameState.has_ability("double_jump"):
			velocity.y = _get_double_jump_velocity()
			_double_jump_available = false
			_jump_buffer = 0.0
			_double_jump_anim_timer = 0.42
			_jump_released_early = false
			jumped_this_frame = true
			if _avatar != null and _avatar.has_method("trigger_jump_launch"):
				_avatar.trigger_jump_launch(true)
			AudioManager.play_sfx("double_jump", -4.5, randf_range(0.96, 1.06))
			AudioManager.play_sfx("wing_flutter", -6.5, randf_range(0.95, 1.08))

	# Variable jump height on early button release
	if Input.is_action_just_released("jump") and velocity.y > 1.8:
		velocity.y *= jump_cut_multiplier
		_jump_released_early = true

	# Graceful Glide (consumes spiritual energy & bounded duration — avoids floating endlessly)
	var wants_glide := (
		not on_floor_now
		and not _is_wall_sliding
		and Input.is_action_pressed("jump")
		and velocity.y < 0.6
		and GameState.has_ability("glide")
		and GameState.energy > 2.0
		and (_glide_duration < glide_max_duration or _updraft_strength > 0.1)
	)
	_is_gliding = wants_glide
	if _is_gliding and not _was_gliding:
		AudioManager.play_sfx("wing_flutter", -9.5, randf_range(0.90, 1.04))
	if _is_gliding != _was_gliding:
		AudioManager.set_wing_glide_active(_is_gliding)
		_was_gliding = _is_gliding
	if _is_gliding:
		if _updraft_strength <= 0.1:
			_glide_duration += delta
		else:
			_glide_duration = maxf(0.0, _glide_duration - delta * 1.5)
		GameState.set_energy(GameState.energy - glide_energy_cost * delta)

	# Gravity, apex lightness, air resistance, & updrafts
	if not on_floor_now or jumped_this_frame:
		var grav_mult := 1.0
		if velocity.y < 0.0:
			grav_mult = fall_gravity_multiplier
		elif _jump_released_early and velocity.y > 0.0:
			grav_mult = jump_release_gravity_multiplier
		elif absf(velocity.y) < 1.25 and not _jump_released_early:
			grav_mult = apex_gravity_multiplier

		velocity.y -= gravity * grav_mult * delta

		# Vertical air resistance & terminal velocity
		if velocity.y < 0.0:
			velocity.y -= velocity.y * air_drag_y * delta
			velocity.y = maxf(velocity.y, -max_fall_speed)

		if _updraft_strength > 0.0:
			var lift := _updraft_strength * (1.75 if _is_gliding else 0.72)
			velocity.y = minf(velocity.y + lift * delta, 8.2 if _is_gliding else 4.8)

		if _is_gliding and velocity.y < glide_max_fall:
			velocity.y = move_toward(velocity.y, glide_max_fall, 32.0 * delta)
		elif _is_wall_sliding and velocity.y < wall_slide_speed:
			velocity.y = wall_slide_speed

	# Apply standing weight to reactive moving platforms, hanging pendulums, & deformable bridges
	if on_floor_now and not jumped_this_frame and _current_platform != null and is_instance_valid(_current_platform):
		if _current_platform.has_method("on_player_standing"):
			_current_platform.on_player_standing(global_position, velocity, _last_accel_x, delta)

	# Spiritual Light Burst / Secret Reveal / Dark Environment Illumination
	if _illumination_timer > 0.0:
		_illumination_timer = maxf(0.0, _illumination_timer - delta)
	_is_channeling_light = false

	if Input.is_action_just_pressed("light_burst") and _burst_cooldown <= 0.0:
		if GameState.has_ability("light_burst"):
			if GameState.consume_energy(burst_energy_cost):
				_trigger_light_burst(true)
		else:
			# Even before unlocking full combat Light Burst, Lumi can pulse spiritual light to
			# reveal secret passages, illuminate dark areas, and awaken nearby mechanisms.
			if GameState.consume_energy(reveal_pulse_energy_cost):
				_trigger_light_burst(false)
	elif Input.is_action_pressed("light_burst") and _in_dark_environment and _burst_cooldown <= 0.15:
		# Holding Light Burst in dark environments sustains a wide luminous aura, consuming spiritual energy
		if GameState.energy > 1.5:
			_is_channeling_light = true
			_illumination_timer = maxf(_illumination_timer, 0.35)
			GameState.set_energy(GameState.energy - illuminate_energy_cost * delta)

	# Chapter 02 Permanent Abilities: Silver Thread Grapple, Resonance Pulse, Moonlit Phase
	_step_ch2_abilities(delta, input_x)

	# Energy regenerates slowly in safe illuminated areas (sanctuaries, lit light flowers, sunlit glades)
	_update_energy_regeneration(delta, on_floor_now)

	# Surface-aware soft footstep audio & shallow puddle ripples tuned to 2.0 u/s walk / 4.5 u/s run
	if on_floor_now and absf(velocity.x) > 0.85:
		_step_timer -= delta
		if _step_timer <= 0.0:
			var is_running := absf(velocity.x) > 2.9
			_step_timer = 0.27 if is_running else 0.42
			stepped.emit(global_position)
			AudioManager.play_footstep(_detect_footstep_surface(), global_position, is_running)
	else:
		_step_timer = 0.08

	_was_on_floor = on_floor_now
	move_and_slide()

	# Maintain clean floor attachment on downward slopes & dipping/swinging platforms
	if _was_on_floor and not jumped_this_frame and velocity.y <= 0.1:
		apply_floor_snap()

	# Collision recovery to prevent clipping through terrain or moving/swinging platforms
	_recover_from_overlaps()
	global_position.z = 0.0

	# Idle timer for 6–10s sit-down & subtle quiet ethereal breathing
	var actively_moving := input_mag > 0.08 or absf(velocity.x) > 0.22 or not is_on_floor() or Input.is_action_pressed("jump")
	if actively_moving:
		if _idle_timer >= _sit_threshold:
			_sit_threshold = randf_range(6.0, 10.0)
		_idle_timer = 0.0
		_breath_timer = 2.6
	else:
		_idle_timer += delta
		if _idle_timer > 2.2 or _is_resting:
			_breath_timer -= delta
			if _breath_timer <= 0.0:
				_breath_timer = randf_range(4.6, 6.4)
				AudioManager.play_sfx("breath_soft", -22.5, randf_range(0.94, 1.06))

	# Terrain foot adaptation, edge balance detection, & environmental awareness
	_update_terrain_and_balance()
	_update_environmental_awareness()

	# Stealth cover status
	var now_hidden := _cover_count > 0 and (absf(velocity.x) < 2.2 or Input.is_action_pressed("move_down"))
	if now_hidden != _is_hidden:
		_is_hidden = now_hidden
		hidden_state_changed.emit(_is_hidden)

	# Fall out of world safety respawn (accommodates deep Sunken Grotto at y=-16)
	if global_position.y < -36.0:
		respawn_at_sanctuary()

	_update_interact_prompt()


func _detect_floor_platform() -> Node3D:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col != null and col.get_normal().y > 0.5:
			var collider := col.get_collider()
			if collider is Node3D:
				return collider as Node3D

	var space := get_world_3d().direct_space_state
	if space != null:
		var origin := global_position + Vector3(0.0, -0.25, 0.0)
		var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3(0.0, -0.55, 0.0))
		q.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			var c: Variant = hit.get("collider", null)
			if c is Node3D:
				return c as Node3D
	return null


func _recover_from_overlaps() -> void:
	var col := KinematicCollision3D.new()
	for _iter in range(4):
		if not test_move(global_transform, Vector3.ZERO, col, 0.002, true):
			break
		var n := col.get_normal()
		var depth := col.get_depth()
		if depth <= 0.001:
			break
		var push_dir := Vector3(n.x, n.y, 0.0)
		if push_dir.length_squared() < 0.0001:
			push_dir = Vector3(0.0, 1.0, 0.0)
		else:
			push_dir = push_dir.normalized()
		# Prefer resolving gently upward onto platform tops rather than pushing into the abyss
		if push_dir.y < -0.35 and is_on_floor():
			push_dir = Vector3(0.0, 1.0, 0.0)
		var step := minf(depth + 0.004, 0.14)
		global_position += push_dir * step


func _update_terrain_and_balance() -> void:
	if not is_on_floor():
		_balance_edge_dir = 0.0
		_foot_left_offset = 0.0
		_foot_right_offset = 0.0
		_slope_angle = 0.0
		return

	var space := get_world_3d().direct_space_state
	if space == null:
		return

	# Floor slope angle from surface normal
	var fn := get_floor_normal()
	_slope_angle = clampf(atan2(fn.x, maxf(0.1, fn.y)), -0.45, 0.45)

	# Foot height probes for uneven terrain adaptation (capsule bottom at -0.48)
	var base_y := global_position.y - 0.48
	var fl_origin := global_position + Vector3(-0.13 * facing, 0.20, 0.0)
	var fr_origin := global_position + Vector3(0.13 * facing, 0.20, 0.0)
	var exclude := [get_rid()]

	var q_fl := PhysicsRayQueryParameters3D.create(fl_origin, fl_origin + Vector3(0.0, -0.92, 0.0))
	q_fl.exclude = exclude
	var hit_fl: Dictionary = space.intersect_ray(q_fl)

	var q_fr := PhysicsRayQueryParameters3D.create(fr_origin, fr_origin + Vector3(0.0, -0.92, 0.0))
	q_fr.exclude = exclude
	var hit_fr: Dictionary = space.intersect_ray(q_fr)

	if not hit_fl.is_empty():
		var pos_fl: Vector3 = hit_fl["position"]
		_foot_left_offset = clampf(pos_fl.y - base_y, -0.11, 0.11)
	else:
		_foot_left_offset = -0.05
	if not hit_fr.is_empty():
		var pos_fr: Vector3 = hit_fr["position"]
		_foot_right_offset = clampf(pos_fr.y - base_y, -0.11, 0.11)
	else:
		_foot_right_offset = -0.05

	# Edge balance probes (detects when Lumi stands right on a platform drop-off)
	if absf(velocity.x) < 1.15 and not _is_resting:
		var edge_l_origin := global_position + Vector3(-0.34, 0.12, 0.0)
		var edge_r_origin := global_position + Vector3(0.34, 0.12, 0.0)
		var q_el := PhysicsRayQueryParameters3D.create(edge_l_origin, edge_l_origin + Vector3(0.0, -0.92, 0.0))
		q_el.exclude = exclude
		var hit_el: Dictionary = space.intersect_ray(q_el)

		var q_er := PhysicsRayQueryParameters3D.create(edge_r_origin, edge_r_origin + Vector3(0.0, -0.92, 0.0))
		q_er.exclude = exclude
		var hit_er: Dictionary = space.intersect_ray(q_er)

		if hit_el.is_empty() and not hit_er.is_empty():
			_balance_edge_dir = -1.0
		elif hit_er.is_empty() and not hit_el.is_empty():
			_balance_edge_dir = 1.0
		else:
			_balance_edge_dir = 0.0
	else:
		_balance_edge_dir = 0.0


func _update_environmental_awareness() -> void:
	# Look toward nearby sounds / enemies / shrines / sanctuaries
	var best_offset := Vector3.ZERO
	var best_interest := 0.0
	var enemy_nearby := false

	if _sound_event_timer > 0.0:
		best_offset = _sound_event_pos - global_position
		best_interest = clampf(_sound_event_timer / 2.2, 0.25, 1.0)

	var enemies := get_tree().get_nodes_in_group("enemies")
	var closest_enemy_dist := 10.5
	for node in enemies:
		if node is Node3D and is_instance_valid(node):
			var d := global_position.distance_to((node as Node3D).global_position)
			if d < closest_enemy_dist:
				closest_enemy_dist = d
				enemy_nearby = true
				var e_interest := clampf(1.0 - d / 10.5, 0.25, 1.0)
				if e_interest > best_interest:
					best_interest = e_interest
					best_offset = (node as Node3D).global_position - global_position

	if best_interest < 0.25 and _nearby_sanctuary != null and is_instance_valid(_nearby_sanctuary):
		best_offset = _nearby_sanctuary.global_position - global_position
		best_interest = 0.55
	elif best_interest < 0.25 and _nearby_vine != null and is_instance_valid(_nearby_vine):
		best_offset = _nearby_vine.global_position - global_position
		best_interest = 0.45

	_look_offset = best_offset
	_look_interest = best_interest

	# Dark / shadowy regions (Region 04 Shadow Forest & Region 06 Crystal Cave) or looming shadow enemy
	var lx := global_position.x
	var in_shadow_region := (lx >= 555.0 and lx <= 740.0) or (lx >= 925.0 and lx <= 1105.0)
	_in_dark_environment = in_shadow_region
	_near_darkness = in_shadow_region or enemy_nearby


func _update_energy_regeneration(delta: float, on_floor_now: bool) -> void:
	var regen_rate := 0.0
	var safe_lit := false

	# 1. Sanctuary checkpoint (always safe & illuminated)
	var near_sanctuary := _nearby_sanctuary != null and is_instance_valid(_nearby_sanctuary)
	if not near_sanctuary:
		var sanctuaries := get_tree().get_nodes_in_group("sanctuaries")
		for s in sanctuaries:
			if s is Node3D and is_instance_valid(s):
				if global_position.distance_to((s as Node3D).global_position) <= 6.8:
					near_sanctuary = true
					break

	# 2. Activated Shadow Light Flower (creates a safe illuminated zone in dark areas)
	var near_lit_flower := false
	var shadow_flowers := get_tree().get_nodes_in_group("shadow_light_flowers")
	for fl in shadow_flowers:
		if fl is Node3D and is_instance_valid(fl) and fl.get("is_lit") == true:
			var raw_rad: Variant = fl.get("safe_radius")
			var rad := float(raw_rad) if (raw_rad is float or raw_rad is int) else 6.0
			if global_position.distance_to((fl as Node3D).global_position) <= rad:
				near_lit_flower = true
				break

	# 3. Check if a hostile shadow creature is right beside Lumi (interrupts passive sunlit regen)
	var enemy_very_close := false
	var enemies := get_tree().get_nodes_in_group("enemies")
	for node in enemies:
		if node is Node3D and is_instance_valid(node):
			if global_position.distance_to((node as Node3D).global_position) <= 6.5:
				enemy_very_close = true
				break

	if near_sanctuary:
		safe_lit = true
		regen_rate = energy_regen_sanctuary * (1.85 if _is_resting else 1.15)
	elif near_lit_flower:
		safe_lit = true
		regen_rate = energy_regen_sanctuary * 0.95
	else:
		# Normal spiritual energy regeneration: 6 units/sec after 1.5s without consumption
		safe_lit = not _in_dark_environment and not enemy_very_close
		regen_rate = energy_regen_ground if on_floor_now else energy_regen_air
		if _in_dark_environment and not enemy_very_close:
			var crystals := get_tree().get_nodes_in_group("resonance_crystals")
			for c in crystals:
				if c is Node3D and is_instance_valid(c):
					var lit_c: bool = (c.get("is_active") == true) or (c.get("is_receiving_beam") == true) or (c.get("is_emitter") == true)
					if lit_c and global_position.distance_to((c as Node3D).global_position) <= 5.5:
						safe_lit = true
						regen_rate = energy_regen_sanctuary * 0.75
						break

	if safe_lit != _is_safe_illuminated:
		_is_safe_illuminated = safe_lit
		safe_illumination_changed.emit(_is_safe_illuminated)

	var can_regen := (combat == null) or combat.can_regen_energy()
	if not _is_gliding and not _is_channeling_light and can_regen and regen_rate > 0.0:
		GameState.set_energy(GameState.energy + regen_rate * delta)


func is_in_safe_illuminated_area() -> bool:
	return _is_safe_illuminated


func _start_golden_light_wave(start_scale: float, start_alpha: float) -> void:
	_burst_ring.visible = true
	_burst_ring_scale = start_scale
	_burst_ring_alpha = start_alpha
	if _burst_wave_shell != null:
		_burst_wave_shell.visible = true
		_burst_wave_shell.scale = Vector3.ONE * start_scale
	if _burst_wave_mat != null:
		_burst_wave_mat.set_shader_parameter("wave_alpha", start_alpha)
		_burst_wave_mat.set_shader_parameter("wave_progress", 0.0)
	if _burst_particles != null:
		_burst_particles.restart()
		_burst_particles.emitting = true
	if _avatar != null and _avatar.has_method("trigger_spiritual_power_pulse"):
		_avatar.call("trigger_spiritual_power_pulse")


func consume_mechanism_energy(cost: float = 8.0) -> bool:
	if GameState.energy >= cost:
		GameState.consume_energy(cost, false)
	elif GameState.energy > 0.5:
		GameState.set_energy(0.0)
	else:
		GameState.energy_depleted_feedback.emit()
	_start_golden_light_wave(0.28, 0.72)
	return true


func notify_nearby_sound(world_pos: Vector3, duration: float = 2.2) -> void:
	_sound_event_pos = world_pos
	_sound_event_timer = maxf(_sound_event_timer, duration)


func apply_mushroom_bounce(bounce_vel: float, _mushroom_pos: Vector3) -> void:
	if _cinematic_locked or _is_respawning:
		return
	velocity.y = bounce_vel
	_coyote_timer = 0.0
	_double_jump_available = true
	_is_gliding = false
	_glide_duration = 0.0
	_is_wall_sliding = false
	_jump_released_early = false
	_idle_timer = 0.0
	if _avatar != null and _avatar.has_method("trigger_jump_launch"):
		_avatar.trigger_jump_launch(false)


func trigger_wing_cinematic_unfurl(duration: float = 2.8) -> void:
	if _avatar != null and _avatar.has_method("trigger_cinematic_wings"):
		_avatar.call("trigger_cinematic_wings", duration)


func _detect_footstep_surface() -> String:
	if _current_platform != null and is_instance_valid(_current_platform):
		var slip_flag: Variant = _current_platform.get("is_slippery")
		if slip_flag is bool and bool(slip_flag):
			return "wet_rock"
		var nm := _current_platform.name.to_lower()
		if nm.contains("crystal") or nm.contains("prism") or nm.contains("mirror"):
			return "crystal"
		if nm.contains("water") or nm.contains("wet") or nm.contains("stone") or nm.contains("rock") or nm.contains("arch"):
			return "wet_rock"
		if nm.contains("branch") or nm.contains("bridge") or nm.contains("plank") or nm.contains("root") or nm.contains("trunk") or nm.contains("wood") or nm.contains("hanging"):
			return "wood"
	if GameState.current_region_name == "The Crystal Reflection Cave":
		return "crystal"
	if GameState.current_region_name == "The Turquoise Waterfalls":
		return "wet_rock"
	return "moss"


func trigger_light_burst_from_interact() -> void:
	if _burst_cooldown <= 0.0 and GameState.has_ability("light_burst") and GameState.consume_energy(burst_energy_cost, false):
		_trigger_light_burst(true)
	else:
		# Channel available spiritual energy to activate nearby ancient mechanism without softlocking
		consume_mechanism_energy(8.0)
		AudioManager.play_sfx("light_burst", -5.0, 1.08)
		AudioManager.play_sfx_3d("magic_energy", global_position, -11.0, randf_range(0.96, 1.08), 24.0, 5.0)
		_notify_light_burst_targets(false)


func _process_vine_swing(delta: float, input_x: float) -> void:
	if _attached_vine.has_method("step_swing"):
		var tip_pos: Vector3 = _attached_vine.step_swing(delta, input_x)
		global_position = Vector3(tip_pos.x, tip_pos.y - 0.3, 0.0)
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("move_down"):
		var launch: Vector3 = Vector3(facing * 5.2, 8.8, 0.0)
		if _attached_vine.has_method("get_launch_velocity"):
			launch = _attached_vine.get_launch_velocity()
		if _attached_vine.has_method("release"):
			_attached_vine.release()
		_attached_vine = null
		velocity = Vector3(clampf(launch.x, -9.5, 9.5), clampf(launch.y + 5.2, 7.0, 12.2), 0.0)
		_double_jump_available = true
		_jump_released_early = false
		if _avatar != null and _avatar.has_method("trigger_jump_launch"):
			_avatar.trigger_jump_launch(false)
		AudioManager.play_sfx("jump", -4.0, 1.12)
		_update_interact_prompt()


func _grab_vine(vine: Node3D) -> void:
	_attached_vine = vine
	_is_gliding = false
	_was_gliding = false
	AudioManager.set_wing_glide_active(false)
	_is_wall_sliding = false
	if vine.has_method("attach"):
		vine.attach(velocity)
	AudioManager.play_sfx("vine_grab", -4.0)
	_update_interact_prompt()


func _trigger_light_burst(can_repel_enemies: bool = true) -> void:
	_burst_cooldown = 0.45
	_idle_timer = 0.0
	_illumination_timer = maxf(_illumination_timer, illuminate_pulse_duration)
	_start_golden_light_wave(0.35, 0.98 if can_repel_enemies else 0.82)
	if _avatar != null and _avatar.has_method("set_wing_burst"):
		_avatar.set_wing_burst()
	AudioManager.play_sfx("light_burst", -3.0 if can_repel_enemies else -5.5, randf_range(0.95, 1.06))
	AudioManager.play_sfx_3d("magic_energy", global_position, -10.5, randf_range(0.94, 1.08), 26.0, 5.5)
	_notify_light_burst_targets(can_repel_enemies)


func _notify_light_burst_targets(can_repel_enemies: bool = true) -> void:
	if can_repel_enemies:
		var enemies := get_tree().get_nodes_in_group("enemies")
		for node in enemies:
			if node is Node3D and is_instance_valid(node):
				var dist := global_position.distance_to((node as Node3D).global_position)
				if dist <= 5.6 and node.has_method("repel_from"):
					node.repel_from(global_position)

	# Reveal nearby concealed secret passages with spiritual light
	var secrets := get_tree().get_nodes_in_group("hidden_areas")
	for sec in secrets:
		if sec is Node3D and is_instance_valid(sec):
			var s_dist := global_position.distance_to((sec as Node3D).global_position)
			if s_dist <= 9.5 and sec.has_method("on_light_burst_hit"):
				sec.call("on_light_burst_hit")

	# Resonate nearby environmental puzzle crystals & ancient mechanisms
	var crystals := get_tree().get_nodes_in_group("resonance_crystals")
	for c in crystals:
		if c is Node3D and is_instance_valid(c):
			var cdist := global_position.distance_to((c as Node3D).global_position)
			if cdist <= 6.2 and c.has_method("on_light_burst_hit"):
				c.call("on_light_burst_hit")

	# Awaken Region 03 Three-Flower Spiritual Light Sequence Puzzle blossoms
	var flowers := get_tree().get_nodes_in_group("light_puzzle_flowers")
	for fl in flowers:
		if fl is Node3D and is_instance_valid(fl):
			var fdist := global_position.distance_to((fl as Node3D).global_position)
			if fdist <= 6.2 and fl.has_method("on_light_burst_hit"):
				fl.call("on_light_burst_hit")

	# Awaken Region 04 Shadow Forest Light Flowers (safe illuminated zones)
	var shadow_flowers := get_tree().get_nodes_in_group("shadow_light_flowers")
	for sfl in shadow_flowers:
		if sfl is Node3D and is_instance_valid(sfl):
			var sfdist := global_position.distance_to((sfl as Node3D).global_position)
			if sfdist <= 6.4 and sfl.has_method("on_light_burst_hit"):
				sfl.call("on_light_burst_hit")

	# Awaken the Luminous Ancient Flower shrine if pulsed nearby
	var shrines := get_tree().get_nodes_in_group("ancient_blossom_shrines")
	for sh in shrines:
		if sh is Node3D and is_instance_valid(sh):
			var sdist := global_position.distance_to((sh as Node3D).global_position)
			if sdist <= 4.5 and sh.has_method("on_light_burst_hit"):
				sh.call("on_light_burst_hit")

	# Friendly shadow creatures react with quiet wonder to Lumi's light
	var friends := get_tree().get_nodes_in_group("friendly_shadows")
	for fr in friends:
		if fr is Node3D and is_instance_valid(fr):
			var fr_dist := global_position.distance_to((fr as Node3D).global_position)
			if fr_dist <= 8.0 and fr.has_method("on_lumi_light_burst"):
				fr.call("on_lumi_light_burst", global_position)

	# Section 06: Illuminate light-dependent ethereal silver threads & ripple/shatter interactive silk threads
	for eth in get_tree().get_nodes_in_group("ethereal_silver_threads"):
		if eth is Node3D and is_instance_valid(eth):
			if global_position.distance_to((eth as Node3D).global_position) <= 13.5 and eth.has_method("on_light_burst_hit"):
				eth.call("on_light_burst_hit")
	for ct in get_tree().get_nodes_in_group("corrupted_silver_threads"):
		if ct is Node3D and is_instance_valid(ct):
			if global_position.distance_to((ct as Node3D).global_position) <= 8.5 and ct.has_method("on_light_burst_hit"):
				ct.call("on_light_burst_hit")
	for st in get_tree().get_nodes_in_group("interactive_silver_threads"):
		if st is Node3D and is_instance_valid(st):
			if global_position.distance_to((st as Node3D).global_position) <= 10.5 and st.has_method("on_magic_impulse"):
				st.call("on_magic_impulse", global_position, 1.15)

	# Section 15: Gently purify frightened Forgotten Children with spiritual light (no attacking required!)
	for fc in get_tree().get_nodes_in_group("forgotten_children"):
		if fc is Node3D and is_instance_valid(fc):
			if global_position.distance_to((fc as Node3D).global_position) <= 8.2 and fc.has_method("on_light_burst_hit"):
				fc.call("on_light_burst_hit", global_position)

	# Section 15: Shatter Silent Weaver's Corrupted Anchor Crystals with spiritual light
	for swc in get_tree().get_nodes_in_group("silent_weaver_crystals"):
		if swc is Node3D and is_instance_valid(swc):
			if global_position.distance_to((swc as Node3D).global_position) <= 6.8 and swc.has_method("on_light_burst_hit"):
				swc.call("on_light_burst_hit")


func take_damage(amount: int, from_pos: Vector3) -> void:
	if _invuln_timer > 0.0 or _is_respawning or _phase_timer > 0.0:
		return
	# Divine Shield block / 0.2s Perfect Parry / Spirit Dash invulnerability / Mother's Embrace protection
	if combat != null and combat.intercept_incoming_damage(from_pos):
		return
	# Near-death dodge check if Lumi is actively evading mid-air/gliding/bursting
	if _dodge_cooldown <= 0.0 and (not is_on_floor() and absf(velocity.y) > 4.2 or _burst_cooldown > 0.25):
		trigger_near_death_dodge()
		return

	# Soft emotional damage reaction: gentle recoil, tear & luminous droplets, tender invulnerability shimmer
	_invuln_timer = 1.45
	_idle_timer = 0.0
	_set_resting(false)
	notify_nearby_sound(from_pos, 2.0)
	GameState.set_health(GameState.health - amount)
	var knock_dir := signf(global_position.x - from_pos.x)
	if absf(knock_dir) < 0.1:
		knock_dir = -facing
	velocity = Vector3(knock_dir * 3.8, 4.1, 0.0)
	if _avatar != null and _avatar.has_method("trigger_damage_recoil"):
		_avatar.trigger_damage_recoil()
	if _hurt_particles != null:
		_hurt_particles.restart()
		_hurt_particles.emitting = true
	AudioManager.play_sfx("hurt", -6.5, randf_range(0.92, 0.98))
	hurt_flash.emit()
	if GameState.health <= 0:
		respawn_at_sanctuary()


func trigger_perfect_dash_dodge() -> void:
	if _dodge_cooldown > 0.0 or _is_respawning:
		return
	_dodge_cooldown = 1.2
	_invuln_timer = 0.45
	if not GameState.reduced_motion:
		_slowmo_timer = 0.25
		Engine.time_scale = 0.30
	GameState.dodges += 1
	GameState.set_energy(GameState.energy + 18.0)
	AudioManager.play_combat_sfx("dash_shimmer", AudioManager.BUS_MAGICAL_ABILITIES, -3.5, 1.12, 0.03)
	CombatVFX.spawn_dash_afterimage(global_position, facing, 0)
	near_death_dodge.emit()


func trigger_near_death_dodge() -> void:
	if _dodge_cooldown > 0.0 or _is_respawning:
		return
	_dodge_cooldown = 1.8
	_invuln_timer = 0.55
	if not GameState.reduced_motion:
		_slowmo_timer = 0.25
		Engine.time_scale = 0.30
	GameState.dodges += 1
	GameState.set_energy(GameState.energy + 25.0)
	GameState.add_ultimate(14.0)
	AudioManager.play_sfx("dodge", -2.0)
	near_death_dodge.emit()


func _update_slowmo(delta: float) -> void:
	if _slowmo_timer > 0.0:
		var real_dt := delta / maxf(Engine.time_scale, 0.05)
		_slowmo_timer -= real_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 1.0


func is_silver_reflection_window_open() -> bool:
	return combat != null and combat.is_silver_reflection_window_open()


func try_silver_reflection(proj_pos: Vector3, proj_vel: Vector3) -> bool:
	return combat != null and combat.try_silver_reflection(proj_pos, proj_vel)


func respawn_at_sanctuary() -> void:
	if _is_respawning:
		return
	_is_respawning = true
	if combat != null:
		combat.reset_on_respawn()
	_end_silver_grapple(false)
	_end_moonlit_phase()
	if _memory_vision_active:
		_deactivate_memory_vision(false)
	_attached_vine = null
	_current_platform = null
	_is_gliding = false
	_is_channeling_light = false
	_idle_timer = 0.0
	_set_resting(false)
	Engine.time_scale = 1.0
	GameState.deaths += 1
	velocity = Vector3.ZERO

	# Phase 1: Lumi gradually dissolves into hundreds of white glowing particles
	_respawn_phase = 1
	_respawn_progress = 0.0
	_trail_particles.emitting = false
	if _dissolve_multimesh != null:
		_dissolve_multimesh.visible = true
	AudioManager.play_sfx("flower_chime", -7.0, 0.78)
	var disappear_dur := 1.20
	var elapsed := 0.0
	while elapsed < disappear_dur:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		elapsed += get_process_delta_time()
		_respawn_progress = clampf(elapsed / disappear_dur, 0.0, 1.0)
		_update_dissolve_particles()

	# Teleport to latest Lotus Sanctuary checkpoint while preserving collected memories, evidence, and abilities
	global_position = GameState.get_active_spawn_pos()
	reset_physics_interpolation()
	GameState.set_health(GameState.max_health)
	GameState.set_energy(GameState.max_energy)
	GameState.save_checkpoint()
	AudioManager.play_sfx("sanctuary", -5.0, 1.12)
	respawned.emit()

	# Phase 2: Beautiful reverse particle animation — hundreds of white glowing particles coalesce back into Lumi
	_respawn_phase = 2
	_respawn_progress = 0.0
	var reassemble_dur := 1.25
	elapsed = 0.0
	while elapsed < reassemble_dur:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		elapsed += get_process_delta_time()
		_respawn_progress = clampf(elapsed / reassemble_dur, 0.0, 1.0)
		_update_dissolve_particles()

	_respawn_phase = 0
	_respawn_progress = 0.0
	if _dissolve_multimesh != null:
		_dissolve_multimesh.visible = false
	_trail_particles.emitting = true
	_invuln_timer = 1.25
	_is_respawning = false


func _update_dissolve_particles() -> void:
	if _dissolve_mm == null or _respawn_phase == 0:
		return
	var is_reverse := (_respawn_phase == 2)
	var p := clampf(_respawn_progress, 0.0, 1.0)

	for i in range(DISSOLVE_PARTICLE_COUNT):
		var delay := _dp_delay[i]
		var local_t := clampf((p - delay * 0.65) / maxf(0.15, 1.0 - delay * 0.65), 0.0, 1.0)
		# Forward dissolve: 0 (on body) -> 1 (dispersed cloud)
		# Reverse coalesce: 1 (dispersed cloud) -> 0 (back onto body)
		var travel := (1.0 - local_t) if is_reverse else local_t
		var ease_t := travel * travel * (3.0 - 2.0 * travel)

		var origin := _dp_origin[i]
		var scatter := _dp_scatter[i]
		var phase := _dp_phase[i]

		# Gentle spiral swirl during dispersal & coalescing
		var swirl_ang := ease_t * 2.4 + phase + _time * 1.4
		var swirl_rad := sin(ease_t * PI) * 0.42
		var swirl := Vector3(cos(swirl_ang) * swirl_rad, sin(ease_t * PI) * 0.26, sin(swirl_ang) * swirl_rad * 0.5)
		var pos := origin.lerp(origin + scatter, ease_t) + swirl

		# Visibility envelope: particles bloom bright as they leave/arrive and fade at outer cloud edge
		var alpha: float
		if not is_reverse:
			var emerge := smoothstep(0.0, 0.16, local_t)
			var fade_out := 1.0 - smoothstep(0.62, 1.0, local_t)
			alpha = emerge * fade_out
		else:
			var fade_in := smoothstep(0.0, 0.25, local_t)
			var absorb := 1.0 - smoothstep(0.82, 1.0, local_t)
			alpha = fade_in * absorb

		var twinkle := 0.80 + 0.20 * sin(_time * 11.0 + phase * 2.0)
		var sc := _dp_size[i] * lerpf(0.45, 1.35, sin(ease_t * PI)) * maxf(0.01, alpha)
		var xform := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos)
		_dissolve_mm.set_instance_transform(i, xform)
		_dissolve_mm.set_instance_color(i, Color(0.95, 0.99, 1.0, clampf(alpha * twinkle * 0.95, 0.0, 1.0)))


func _set_resting(resting: bool) -> void:
	if _is_resting == resting:
		return
	_is_resting = resting
	if resting:
		_idle_timer = 0.0
	rest_state_changed.emit(_is_resting)


func is_hidden_from_enemies() -> bool:
	return _is_hidden


func get_noise_level() -> float:
	if _is_respawning:
		return 0.0
	var noise := 0.0
	if _burst_ring_alpha > 0.15:
		noise = 1.0
	elif _land_anim_timer > 0.0:
		noise = 0.92 if _land_heavy else 0.55
	elif _double_jump_anim_timer > 0.15:
		noise = 0.65
	elif is_on_floor():
		noise = clampf(absf(velocity.x) / maxf(run_speed, 0.1), 0.0, 0.85)
		if _is_hidden:
			noise *= 0.30
	else:
		noise = clampf(velocity.length() / 11.0, 0.0, 0.55)
	return noise


func get_light_intensity() -> float:
	if _is_respawning:
		return 1.0
	if _burst_ring_alpha > 0.1 or _is_channeling_light or _illumination_timer > 0.0:
		return 1.0
	if _is_hidden:
		return 0.12
	if _is_gliding or _double_jump_anim_timer > 0.0:
		return 0.78
	return 0.42


func register_cover(entering: bool) -> void:
	_cover_count = maxi(0, _cover_count + (1 if entering else -1))


func set_updraft(strength: float) -> void:
	_updraft_strength = strength


func set_nearby_vine(vine: Node3D) -> void:
	_nearby_vine = vine
	_update_interact_prompt()


func set_nearby_sanctuary(sanc: Node3D) -> void:
	_nearby_sanctuary = sanc
	if sanc == null and _is_resting:
		_set_resting(false)
	_update_interact_prompt()


func set_custom_interact_prompt(text: String) -> void:
	_custom_interact_prompt = text
	_update_interact_prompt()


func _update_interact_prompt() -> void:
	var touch := DisplayServer.is_touchscreen_available()
	if _attached_vine != null:
		interact_prompt_changed.emit("Tap Jump to Launch" if touch else "Swing [A/D]  •  Launch [Space]")
	elif not _custom_interact_prompt.is_empty():
		interact_prompt_changed.emit(_custom_interact_prompt)
	elif _nearby_vine != null:
		interact_prompt_changed.emit("Tap Grab to Swing" if touch else "Press [E] or [↑] to Grab Vine")
	elif _nearby_sanctuary != null:
		if _is_resting:
			interact_prompt_changed.emit("Resting in Sanctuary Light...")
		else:
			interact_prompt_changed.emit("Tap Grab to Rest" if touch else "Press [E] or [↑] to Rest at Sanctuary")
	else:
		interact_prompt_changed.emit("")


func _animate_visuals(delta: float) -> void:
	if _avatar != null and _avatar.has_method("update_animation_state"):
		var is_crouching := is_on_floor() and Input.is_action_pressed("move_down") and absf(velocity.x) < 0.8 and not _is_resting
		var ctx: Dictionary = {
			"velocity": velocity,
			"facing": facing,
			"on_floor": is_on_floor(),
			"is_gliding": _is_gliding,
			"is_resting": _is_resting,
			"is_hurt": _invuln_timer > 0.72,
			"hurt_timer": _invuln_timer,
			"updraft_strength": _updraft_strength,
			"idle_time": _idle_timer,
			"sit_threshold": _sit_threshold,
			"jump_anticipation": _jump_anticipation_timer,
			"double_jump_timer": _double_jump_anim_timer,
			"land_timer": _land_anim_timer,
			"land_heavy": _land_heavy,
			"balance_edge_dir": _balance_edge_dir,
			"near_darkness": _near_darkness,
			"respawn_phase": _respawn_phase,
			"respawn_progress": _respawn_progress,
			"look_offset": _look_offset,
			"look_interest": _look_interest,
			"foot_left_offset": _foot_left_offset,
			"foot_right_offset": _foot_right_offset,
			"slope_angle": _slope_angle,
			"is_crouching": is_crouching,
			"low_health": GameState.health <= 1,
			"on_vine": _attached_vine != null,
			"is_wall_sliding": _is_wall_sliding,
			"combat_action": combat.combat_pose_name if combat != null else "",
			"combat_progress": (1.0 - combat.combat_pose_timer / maxf(combat.combat_pose_dur, 0.01)) if combat != null else 0.0,
			"ultimate_ready": GameState.is_ultimate_ready() and GameState.has_ability("mothers_embrace"),
			"is_dashing": combat.dash_active if combat != null else false,
		}
		_avatar.update_animation_state(delta, ctx)
	elif _avatar != null and _avatar.has_method("update_animation"):
		var is_hurt := _invuln_timer > 0.72
		_avatar.update_animation(
			delta,
			velocity,
			facing,
			is_on_floor(),
			_is_gliding,
			_is_resting,
			is_hurt,
			_updraft_strength
		)

	# Aura dims subtly when hidden in fern cover, breathes organically, and expands warmly when illuminating
	var aura_breath := 1.0
	if _avatar != null and _avatar.has_method("get_aura_breath"):
		aura_breath = float(_avatar.call("get_aura_breath"))
	var illuminating := _is_channeling_light or _illumination_timer > 0.0
	var target_light := (0.30 if _is_hidden else (
		1.35 if _respawn_phase > 0 else (
		1.25 if illuminating else (
		0.88 if (_is_gliding or _burst_ring_alpha > 0.1) else 0.62
	)))) * aura_breath
	var target_range := 5.2 if _is_hidden else (
		12.0 if _respawn_phase > 0 else (
		13.5 if illuminating else (
		9.5 if _is_gliding else 7.6
	)))
	_spirit_light.light_energy = lerpf(_spirit_light.light_energy, target_light, minf(1.0, delta * 5.5))
	_spirit_light.omni_range = lerpf(_spirit_light.omni_range, target_range, minf(1.0, delta * 5.0))
	_spirit_light.light_color = Color(1.0, 0.88, 0.58).lerp(Color(0.369, 0.176, 0.549), _darkness_intensity)
	if _trail_particles != null and not _is_respawning:
		_trail_particles.emitting = (_darkness_intensity < 0.15)

	if _avatar != null:
		_avatar.visible = true

	# Expanding translucent golden light wave + shockwave ring animation
	if _burst_ring_alpha > 0.0:
		_burst_ring_scale += delta * 11.8
		_burst_ring_alpha = maxf(0.0, _burst_ring_alpha - delta * 1.85)
		var wave_prog := clampf((_burst_ring_scale - 0.35) / 6.0, 0.0, 1.0)
		_burst_ring.scale = Vector3.ONE * _burst_ring_scale
		_burst_ring_mat.albedo_color.a = _burst_ring_alpha * 0.85
		if _burst_wave_shell != null:
			_burst_wave_shell.scale = Vector3.ONE * (_burst_ring_scale * 0.96)
			if _burst_wave_mat != null:
				_burst_wave_mat.set_shader_parameter("wave_alpha", _burst_ring_alpha)
				_burst_wave_mat.set_shader_parameter("wave_progress", wave_prog)
		if _burst_ring_alpha <= 0.01:
			_burst_ring.visible = false
			if _burst_wave_shell != null:
				_burst_wave_shell.visible = false


func get_camera_state() -> Dictionary:
	var emotional := 0.0
	var face_pos := global_position + Vector3(0.0, 0.56, 0.0)
	if _avatar != null and is_instance_valid(_avatar):
		if _avatar.has_method("get_emotional_focus_intensity"):
			emotional = float(_avatar.call("get_emotional_focus_intensity"))
		if _avatar.has_method("get_face_world_position"):
			face_pos = _avatar.call("get_face_world_position")

	var on_dynamic_platform := false
	if _current_platform != null and is_instance_valid(_current_platform):
		var pname := _current_platform.name.to_lower()
		if (
			pname.contains("moving")
			or pname.contains("hanging")
			or pname.contains("swing")
			or pname.contains("collaps")
			or pname.contains("rotat")
			or pname.contains("bridge")
			or pname.contains("wheel")
		):
			on_dynamic_platform = true

	return {
		"facing": facing,
		"velocity": velocity,
		"on_floor": is_on_floor(),
		"is_resting": _is_resting,
		"is_gliding": _is_gliding,
		"is_wall_sliding": _is_wall_sliding,
		"on_vine": _attached_vine != null and is_instance_valid(_attached_vine),
		"updraft_strength": _updraft_strength,
		"idle_time": _idle_timer,
		"sit_threshold": _sit_threshold,
		"is_respawning": _is_respawning,
		"on_dynamic_platform": on_dynamic_platform,
		"emotional_intensity": emotional,
		"face_world_pos": face_pos,
		"near_darkness": _near_darkness,
	}


# ==============================================================================
# CHAPTER 02 PERMANENT ABILITIES:
#   1. Silver Thread Grapple (F / LB) — latch onto silver anchors & pull/swing
#   2. Resonance Pulse       (V / RB) — harmonic wave reveals bridges & stuns
#   3. Moonlit Phase         (G / L2) — phase through silver barriers & hazards
# ==============================================================================

func _build_ch2_ability_vfx() -> void:
	# Luminous silver-gold grapple thread beam
	_grapple_beam = MeshInstance3D.new()
	_grapple_beam.name = "SilverGrappleThread"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.045
	cyl.height = 1.0
	cyl.radial_segments = 8
	_grapple_beam.mesh = cyl
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.92, 0.96, 1.0, 0.95)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gmat.emission_enabled = true
	gmat.emission = Color(0.84, 0.92, 1.0)
	gmat.emission_energy_multiplier = 3.2
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_grapple_beam.material_override = gmat
	_grapple_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grapple_beam.visible = false
	add_child(_grapple_beam)

	# Harmonic Silver-Gold Resonance Pulse Ring
	_resonance_ring = MeshInstance3D.new()
	_resonance_ring.name = "ResonancePulseRing"
	var rt := TorusMesh.new()
	rt.inner_radius = 0.88
	rt.outer_radius = 1.02
	rt.rings = 32
	rt.ring_segments = 12
	_resonance_ring.mesh = rt
	_resonance_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_resonance_ring_mat = StandardMaterial3D.new()
	_resonance_ring_mat.albedo_color = Color(0.82, 0.92, 1.0, 0.0)
	_resonance_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_resonance_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_resonance_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_resonance_ring_mat.emission_enabled = true
	_resonance_ring_mat.emission = Color(0.76, 0.90, 1.0)
	_resonance_ring_mat.emission_energy_multiplier = 2.8
	_resonance_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_resonance_ring.material_override = _resonance_ring_mat
	_resonance_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_resonance_ring.visible = false
	add_child(_resonance_ring)

	# Section 10: Memory Vision soft expanding spherical wave of golden and silver light
	_mv_wave_sphere = MeshInstance3D.new()
	_mv_wave_sphere.name = "MemoryVisionWaveSphere"
	var mvs := SphereMesh.new()
	mvs.radius = 0.85
	mvs.height = 1.70
	mvs.radial_segments = 24
	mvs.rings = 14
	_mv_wave_sphere.mesh = mvs
	_mv_wave_mat = StandardMaterial3D.new()
	_mv_wave_mat.albedo_color = Color(0.96, 0.93, 0.80, 0.0)
	_mv_wave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mv_wave_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mv_wave_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mv_wave_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mv_wave_mat.emission_enabled = true
	_mv_wave_mat.emission = Color(1.0, 0.90, 0.58)
	_mv_wave_mat.emission_energy_multiplier = 2.0
	_mv_wave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mv_wave_sphere.material_override = _mv_wave_mat
	_mv_wave_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mv_wave_sphere.visible = false
	add_child(_mv_wave_sphere)

	# Section 10: Floating silver-gold particles drifting around Lumi during Memory Vision
	_mv_silver_particles = GPUParticles3D.new()
	_mv_silver_particles.name = "MemoryVisionSilverParticles"
	_mv_silver_particles.amount = 42
	_mv_silver_particles.lifetime = 2.4
	_mv_silver_particles.local_coords = false
	_mv_silver_particles.emitting = false
	_mv_silver_particles.position = Vector3(0.0, 0.45, 0.25)
	var mpm := ParticleProcessMaterial.new()
	mpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mpm.emission_box_extents = Vector3(11.0, 6.2, 2.2)
	mpm.direction = Vector3(0.0, 1.0, 0.0)
	mpm.spread = 35.0
	mpm.initial_velocity_min = 0.25
	mpm.initial_velocity_max = 0.72
	mpm.gravity = Vector3(0.0, 0.14, 0.0)
	mpm.scale_min = 0.025
	mpm.scale_max = 0.068
	var mgrad := Gradient.new()
	mgrad.set_color(0, Color(0.92, 0.96, 1.0, 0.0))
	mgrad.add_point(0.25, Color(0.95, 0.97, 1.0, 0.88))
	mgrad.add_point(0.65, Color(1.0, 0.90, 0.58, 0.72))
	mgrad.set_color(mgrad.get_point_count() - 1, Color(0.86, 0.92, 1.0, 0.0))
	var mramp := GradientTexture1D.new()
	mramp.gradient = mgrad
	mpm.color_ramp = mramp
	_mv_silver_particles.process_material = mpm
	var mp_mesh := SphereMesh.new()
	mp_mesh.radius = 0.5
	mp_mesh.height = 1.0
	mp_mesh.radial_segments = 6
	mp_mesh.rings = 4
	var mp_mat := StandardMaterial3D.new()
	mp_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	mp_mat.vertex_color_use_as_albedo = true
	mp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mp_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mp_mesh.material = mp_mat
	_mv_silver_particles.draw_pass_1 = mp_mesh
	_mv_silver_particles.layers = 2
	add_child(_mv_silver_particles)


func is_moonlit_phasing() -> bool:
	return _phase_timer > 0.0


func is_memory_vision_active() -> bool:
	return _memory_vision_active


func get_all_ability_cooldowns() -> Dictionary:
	var cd_map: Dictionary = {}
	if combat != null and combat.has_method("get_hud_cooldowns"):
		cd_map = combat.call("get_hud_cooldowns")
	var st_unlocked := spirit_thread != null and spirit_thread.is_unlocked()
	var st_cd := spirit_thread.get_cooldown() if spirit_thread != null else 0.0
	var st_max := spirit_thread.get_max_cooldown() if spirit_thread != null else 0.55
	var st_ctx := spirit_thread != null and spirit_thread.has_valid_target()
	var st_act := spirit_thread != null and spirit_thread.is_active()
	cd_map["spirit_thread"] = {
		"unlocked": st_unlocked,
		"cd": st_cd,
		"max_cd": st_max,
		"contextual_ready": st_ctx,
		"active": st_act,
	}
	cd_map["silver_grapple"] = cd_map["spirit_thread"]
	cd_map["resonance_pulse"] = {
		"unlocked": GameState.has_ability("resonance_pulse") and not GameState.has_ability("memory_vision"),
		"cd": _resonance_cd,
		"max_cd": 3.2,
	}
	cd_map["memory_vision"] = {
		"unlocked": GameState.has_ability("memory_vision"),
		"cd": _memory_vision_cd,
		"max_cd": MEMORY_VISION_COOLDOWN,
		"active": _memory_vision_active,
		"remaining": _memory_vision_timer,
		"duration": MEMORY_VISION_DURATION,
	}
	cd_map["moonlit_phase"] = {
		"unlocked": GameState.has_ability("moonlit_phase"),
		"cd": _phase_cd,
		"max_cd": 3.6,
	}
	return cd_map


func _step_ch2_abilities(delta: float, _input_x: float) -> void:
	_grapple_cd = maxf(0.0, _grapple_cd - delta)
	_resonance_cd = maxf(0.0, _resonance_cd - delta)
	_phase_cd = maxf(0.0, _phase_cd - delta)
	_memory_vision_cd = maxf(0.0, _memory_vision_cd - delta)

	# Animate expanding Resonance Pulse ring
	if _resonance_ring_alpha > 0.0 and _resonance_ring != null:
		_resonance_ring_scale += delta * 18.0
		_resonance_ring_alpha = maxf(0.0, _resonance_ring_alpha - delta * 1.45)
		_resonance_ring.scale = Vector3.ONE * _resonance_ring_scale
		_resonance_ring_mat.albedo_color.a = _resonance_ring_alpha * 0.90
		if _resonance_ring_alpha <= 0.01:
			_resonance_ring.visible = false

	# Animate expanding Memory Vision golden-silver spherical wave
	if _mv_wave_alpha > 0.0 and _mv_wave_sphere != null:
		_mv_wave_scale += delta * 24.0
		_mv_wave_alpha = maxf(0.0, _mv_wave_alpha - delta * 1.15)
		_mv_wave_sphere.scale = Vector3.ONE * _mv_wave_scale
		_mv_wave_mat.albedo_color.a = _mv_wave_alpha * 0.34
		if _mv_wave_alpha <= 0.01:
			_mv_wave_sphere.visible = false

	# (Spirit Thread is handled in _physics_process by SpiritThreadController)

	# 2. Section 10: Memory Vision (V) — supersedes/enhances Resonance Pulse once unlocked in Region 05
	if Input.is_action_just_pressed("resonance_pulse"):
		if GameState.has_ability("memory_vision"):
			if _memory_vision_active:
				# Early deactivation allowed at any time
				_deactivate_memory_vision(true)
			elif _memory_vision_cd > 0.0:
				GameState.ability_unavailable_feedback.emit("memory_vision", "دیدِ خاطره در حال بازیابی")
			elif GameState.consume_energy(MEMORY_VISION_ENERGY_COST):
				if combat != null:
					combat.notify_energy_spent()
				_activate_memory_vision()
		elif GameState.has_ability("resonance_pulse"):
			if _resonance_cd > 0.0:
				GameState.ability_unavailable_feedback.emit("resonance_pulse", "پالس هم‌آوایی در حال بازیابی")
			elif GameState.consume_energy(14.0):
				_trigger_resonance_pulse()

	if _memory_vision_active:
		_memory_vision_timer -= delta
		if _memory_vision_timer <= 0.0:
			_deactivate_memory_vision(false)

	# 3. Moonlit Phase input & active shimmer
	if Input.is_action_just_pressed("moonlit_phase") and GameState.has_ability("moonlit_phase"):
		if _phase_cd > 0.0:
			GameState.ability_unavailable_feedback.emit("moonlit_phase", "گذر مهتابی در حال بازیابی")
		elif GameState.consume_energy(12.0):
			_start_moonlit_phase()

	if _phase_timer > 0.0:
		_phase_timer -= delta
		_phase_afterimage_timer -= delta
		if _phase_afterimage_timer <= 0.0:
			_phase_afterimage_timer = 0.14
			CombatVFX.spawn_dash_afterimage(global_position, facing, 1)
		if _phase_timer <= 0.0:
			_end_moonlit_phase()


func _activate_memory_vision() -> void:
	_memory_vision_active = true
	_memory_vision_timer = MEMORY_VISION_DURATION
	_idle_timer = 0.0
	_illumination_timer = maxf(_illumination_timer, MEMORY_VISION_DURATION)
	GameState.set_memory_vision_active(true)
	memory_vision_toggled.emit(true)

	# Lumi briefly closes her eyes and releases a soft spherical wave of golden and silver light
	if combat != null:
		combat.play_memory_vision_pose(0.42)
	if _avatar != null and _avatar.has_method("trigger_spiritual_power_pulse"):
		_avatar.call("trigger_spiritual_power_pulse")
	if _mv_wave_sphere != null:
		_mv_wave_sphere.visible = true
		_mv_wave_scale = 0.45
		_mv_wave_alpha = 1.0
		_mv_wave_sphere.scale = Vector3.ONE * _mv_wave_scale
	if _mv_silver_particles != null:
		_mv_silver_particles.emitting = true
	if _resonance_ring != null:
		_resonance_ring.visible = true
		_resonance_ring_scale = 0.55
		_resonance_ring_alpha = 0.92
		_resonance_ring.scale = Vector3.ONE * _resonance_ring_scale

	AudioManager.play_sfx("memory_vision_on", -3.5, 1.0)
	AudioManager.set_memory_mode(true)

	# Also pulse nearby silver-thread bridges, harmonic bells, and hidden areas so V remains 100% compatible with Region 04+ puzzles
	for br in get_tree().get_nodes_in_group("silver_thread_bridges"):
		if br is Node3D and is_instance_valid(br):
			if global_position.distance_to((br as Node3D).global_position) <= 14.0 and br.has_method("on_resonance_pulse_hit"):
				br.call("on_resonance_pulse_hit")
	for pnode in get_tree().get_nodes_in_group("ch2_resonance_targets"):
		if pnode is Node3D and is_instance_valid(pnode):
			if global_position.distance_to((pnode as Node3D).global_position) <= 13.0 and pnode.has_method("on_resonance_pulse_hit"):
				pnode.call("on_resonance_pulse_hit")
	_notify_light_burst_targets(false)


func _deactivate_memory_vision(early: bool = false) -> void:
	if not _memory_vision_active:
		return
	_memory_vision_active = false
	_memory_vision_timer = 0.0
	_memory_vision_cd = MEMORY_VISION_COOLDOWN
	GameState.set_memory_vision_active(false)
	memory_vision_toggled.emit(false)
	if _mv_silver_particles != null:
		_mv_silver_particles.emitting = false
	AudioManager.play_sfx("memory_vision_off", -5.5 if early else -6.5, 1.05 if early else 0.96)
	AudioManager.set_memory_mode(false)


func _find_nearest_grapple_anchor() -> Node3D:
	var best: Node3D = null
	var best_score: float = 9999.0
	for node in get_tree().get_nodes_in_group("silver_grapple_anchors"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var an := node as Node3D
		if not an.is_visible_in_tree():
			continue
		var diff := an.global_position - global_position
		var dist := Vector2(diff.x, diff.y).length()
		if dist < 1.2 or dist > 14.5:
			continue
		# Gently prefer anchors in front of or above Lumi
		var dir_bonus := 0.72 if (diff.x * facing >= -1.0) else 1.18
		var score := dist * dir_bonus
		if score < best_score:
			best_score = score
			best = an
	return best


func _try_start_silver_grapple() -> void:
	var anchor := _find_nearest_grapple_anchor()
	if anchor == null:
		GameState.ability_unavailable_feedback.emit("silver_grapple", "گره نقره‌ای در دسترس نیست")
		return
	if not GameState.consume_energy(8.0):
		return
	_grapple_active = true
	_grapple_anchor = anchor
	_grapple_timer = 0.0
	_grapple_cd = 1.2
	_is_gliding = false
	_double_jump_available = true
	if anchor.has_method("on_grapple_latched"):
		anchor.call("on_grapple_latched")
	AudioManager.play_sfx("vine_grab", -2.5, 1.32)
	AudioManager.play_sfx("flower_chime", -7.0, 1.45)


func _step_silver_grapple(delta: float, input_x: float) -> void:
	if _grapple_anchor == null or not is_instance_valid(_grapple_anchor):
		_end_silver_grapple(false)
		return
	_grapple_timer += delta
	var anchor_pos := _grapple_anchor.global_position
	var to_anchor := Vector3(anchor_pos.x - global_position.x, anchor_pos.y - global_position.y, 0.0)
	var dist := to_anchor.length()
	if dist < 1.35 or _grapple_timer > 0.62 or Input.is_action_just_pressed("jump"):
		_end_silver_grapple(true)
		return

	var pull_dir := to_anchor / maxf(dist, 0.001)
	var pull_speed := lerpf(11.5, 15.5, clampf(_grapple_timer / 0.35, 0.0, 1.0))
	velocity = Vector3(
		pull_dir.x * pull_speed + input_x * 2.2,
		pull_dir.y * pull_speed + 1.8,
		0.0
	)
	if absf(pull_dir.x) > 0.15:
		facing = signf(pull_dir.x)

	# Update luminous silver thread beam between Lumi and anchor
	if _grapple_beam != null:
		_grapple_beam.visible = true
		var mid := (global_position + Vector3(0.0, 0.45, 0.0) + anchor_pos) * 0.5
		_grapple_beam.global_position = mid
		var angle := atan2(to_anchor.y, to_anchor.x) - PI * 0.5
		_grapple_beam.rotation = Vector3(0.0, 0.0, angle)
		_grapple_beam.scale = Vector3(1.0, maxf(0.2, dist), 1.0)


func _end_silver_grapple(with_boost: bool) -> void:
	if not _grapple_active:
		return
	_grapple_active = false
	if _grapple_beam != null:
		_grapple_beam.visible = false
	if with_boost:
		velocity.y = maxf(velocity.y, 8.2)
		velocity.x = clampf(velocity.x * 0.82 + facing * 2.4, -10.5, 10.5)
		_double_jump_available = true
		AudioManager.play_sfx("wing_flutter", -6.0, 1.18)
	_grapple_anchor = null


func _trigger_resonance_pulse() -> void:
	_resonance_cd = 3.2
	_idle_timer = 0.0
	_illumination_timer = maxf(_illumination_timer, 5.5)
	if _resonance_ring != null:
		_resonance_ring.visible = true
		_resonance_ring_scale = 0.45
		_resonance_ring_alpha = 0.96
		_resonance_ring.scale = Vector3.ONE * _resonance_ring_scale
	if _avatar != null and _avatar.has_method("trigger_spiritual_power_pulse"):
		_avatar.call("trigger_spiritual_power_pulse")
	AudioManager.play_sfx("flower_chime", -2.0, 0.92)
	AudioManager.play_sfx("magic_energy", -5.0, 1.18)

	# 1. Reveal hidden silver-thread bridges
	for br in get_tree().get_nodes_in_group("silver_thread_bridges"):
		if br is Node3D and is_instance_valid(br):
			if global_position.distance_to((br as Node3D).global_position) <= 13.5 and br.has_method("on_resonance_pulse_hit"):
				br.call("on_resonance_pulse_hit")

	# 2. Chime harmonic bells & Chapter 02 environmental puzzle nodes
	for pnode in get_tree().get_nodes_in_group("ch2_resonance_targets"):
		if pnode is Node3D and is_instance_valid(pnode):
			if global_position.distance_to((pnode as Node3D).global_position) <= 12.5 and pnode.has_method("on_resonance_pulse_hit"):
				pnode.call("on_resonance_pulse_hit")

	# 3. Stun & shatter armor on Chapter 02 enemies and bosses
	for en in get_tree().get_nodes_in_group("enemies"):
		if en is Node3D and is_instance_valid(en):
			if global_position.distance_to((en as Node3D).global_position) <= 10.5:
				if en.has_method("on_resonance_pulse_hit"):
					en.call("on_resonance_pulse_hit", global_position)
				elif en.has_method("repel_from"):
					en.call("repel_from", global_position)
	for bs in get_tree().get_nodes_in_group("boss_targets"):
		if bs is Node3D and is_instance_valid(bs):
			if global_position.distance_to((bs as Node3D).global_position) <= 12.5 and bs.has_method("on_resonance_pulse_hit"):
				bs.call("on_resonance_pulse_hit", global_position)

	# 4. Also reveal hidden areas
	_notify_light_burst_targets(false)


func _start_moonlit_phase() -> void:
	_phase_timer = 0.85
	_phase_cd = 3.6
	_phase_afterimage_timer = 0.0
	# Disable collision with layer 8 (bit 128) so Lumi phases cleanly through silver-thread barriers
	collision_mask = _base_collision_mask & (~128)
	velocity.x = facing * maxf(absf(velocity.x), run_speed * 1.42)
	velocity.y = maxf(velocity.y, 1.4)
	AudioManager.play_combat_sfx("dash_shimmer", AudioManager.BUS_MAGICAL_ABILITIES, -3.0, 1.24, 0.02)
	CombatVFX.spawn_dash_afterimage(global_position, facing, 0)


func _end_moonlit_phase() -> void:
	_phase_timer = 0.0
	collision_mask = _base_collision_mask


func set_darkness_foreshadow(intensity: float) -> void:
	## Section 25: Subtle narrative foreshadowing — briefly shifts Lumi's golden aura to dark violet,
	## darkens the lower hem of her white dress, adds a faint crimson eye reflection, turns golden
	## particles into dark floating ash, and slightly enlarges her shadow. Does NOT unlock any dark form.
	_darkness_intensity = clampf(intensity, 0.0, 1.0)
	if _avatar != null and _avatar.has_method("set_darkness_foreshadow"):
		_avatar.call("set_darkness_foreshadow", _darkness_intensity)
	if _contact_shadow != null and is_instance_valid(_contact_shadow) and _contact_shadow.has_method("set_darkness_shadow"):
		_contact_shadow.call("set_darkness_shadow", _darkness_intensity)
	var ch2_halo := get_node_or_null("Ch2LumiGoldenAuraHalo")
	if ch2_halo != null and is_instance_valid(ch2_halo) and ch2_halo.has_method("set_accent"):
		if _darkness_intensity > 0.01:
			ch2_halo.call("set_accent", Color(0.369, 0.176, 0.549), _darkness_intensity)
		else:
			ch2_halo.call("set_accent", Color(1.0, 0.89, 0.56), 0.24)


func set_dark_frozen_pose(active: bool) -> void:
	if _avatar != null and _avatar.has_method("set_dark_frozen_pose"):
		_avatar.call("set_dark_frozen_pose", active)


func set_fearful_hands_pose(active: bool) -> void:
	if _avatar != null and _avatar.has_method("set_fearful_hands_pose"):
		_avatar.call("set_fearful_hands_pose", active)


func release_uncontrolled_dark_pulse() -> void:
	## Section 25: Releases a powerful uncontrolled dark-violet energy pulse (#5E2D8C / #2D124D)
	## that shakes the surrounding silk structures and pushes back nearby threats without harming Lumi.
	var center := global_position + Vector3(0.0, 0.55, 0.0)
	AudioManager.play_sfx("boss_slam", -2.5, 0.64)
	AudioManager.play_sfx("magic_energy", -2.8, 0.58)
	CombatVFX.spawn_dark_ink_burst(center, 2.2)

	# Expanding dark-violet shockwave ring + translucent violet pulse dome
	var parent_world := get_parent()
	if parent_world != null and is_instance_valid(parent_world):
		var pulse_root := Node3D.new()
		pulse_root.name = "LumiUncontrolledDarkPulse"
		parent_world.add_child(pulse_root)
		pulse_root.global_position = center

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.82
		tm.outer_radius = 1.05
		tm.rings = 32
		ring.mesh = tm
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.369, 0.176, 0.549, 0.92)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		rmat.emission_enabled = true
		rmat.emission = Color(0.46, 0.18, 0.72)
		rmat.emission_energy_multiplier = 3.6
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pulse_root.add_child(ring)

		var dome := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.95
		sp.height = 1.9
		sp.radial_segments = 20
		sp.rings = 10
		dome.mesh = sp
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color(0.176, 0.071, 0.302, 0.42)
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		dmat.emission_enabled = true
		dmat.emission = Color(0.369, 0.176, 0.549)
		dmat.emission_energy_multiplier = 2.2
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dome.material_override = dmat
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pulse_root.add_child(dome)

		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector3.ONE * 16.5, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(rmat, "albedo_color:a", 0.0, 0.72)
		tw.tween_property(dome, "scale", Vector3.ONE * 13.5, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(dmat, "albedo_color:a", 0.0, 0.65)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(pulse_root):
				pulse_root.queue_free()
		)

	# Gently push back nearby shadow enemies without harming Lumi
	for en in get_tree().get_nodes_in_group("enemies"):
		if en is Node3D and is_instance_valid(en):
			if global_position.distance_to((en as Node3D).global_position) <= 15.0:
				if en.has_method("repel_from"):
					en.call("repel_from", global_position)
				elif en.has_method("on_resonance_pulse_hit"):
					en.call("on_resonance_pulse_hit", global_position)



