extends Node3D
## Ancient Mossy Natural Water-Wheel Puzzle Mechanism (Region 02 — The Turquoise Waterfalls).
## Responds to Region 02's sluice Resonance Crystals (puzzle_id = "puzzle_2"):
## - 1/2 sluice crystals lit: gentle trickle begins turning the wheel slowly.
## - 2/2 sluice crystals lit: full luminous turquoise cascade pours over the mossy
##   wooden paddles, spinning the water-wheel to full speed, splashing mist, and
##   powering the counterweighted upper falls gate & ferry!

const WATERFALL_SHADER_PATH := "res://assets/shaders/waterfall.gdshader"
const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"

@export var puzzle_id: String = "puzzle_2"
@export var puzzle_title: String = "Turquoise Falls Water-Wheel"
@export var required_crystals: int = 2
@export var wheel_radius: float = 2.65
@export var paddle_count: int = 8

var _wheel_pivot: Node3D
var _sluice_stream: MeshInstance3D
var _sluice_mat: ShaderMaterial
var _hub_mat: StandardMaterial3D
var _hub_light: OmniLight3D
var _splash_particles: GPUParticles3D

var _lit_count: int = 0
var _angular_vel: float = 0.0
var _target_vel: float = 0.0
var _is_solved: bool = false


func _ready() -> void:
	add_to_group("puzzle_listener_" + puzzle_id)
	_build_wheel()
	if GameState.is_puzzle_solved(puzzle_id):
		_lit_count = required_crystals
		_is_solved = true
		_apply_flow_state(true)
	else:
		_apply_flow_state(true)


func _build_wheel() -> void:
	var wood_mat := _create_wood_material()

	# Mossy stone axle support pillar behind the wheel
	var pillar := MeshInstance3D.new()
	pillar.name = "AxlePillar"
	var pmesh := CylinderMesh.new()
	pmesh.top_radius = 0.42
	pmesh.bottom_radius = 0.62
	pmesh.height = wheel_radius * 2.15
	pmesh.radial_segments = 10
	pillar.mesh = pmesh
	pillar.material_override = wood_mat
	pillar.position = Vector3(0.0, -wheel_radius * 0.45, -0.78)
	add_child(pillar)

	# Rotating wheel assembly
	_wheel_pivot = Node3D.new()
	_wheel_pivot.name = "WheelPivot"
	add_child(_wheel_pivot)

	# Central glowing rune hub
	var hub := MeshInstance3D.new()
	hub.name = "RuneHub"
	var hmesh := CylinderMesh.new()
	hmesh.top_radius = 0.56
	hmesh.bottom_radius = 0.56
	hmesh.height = 0.72
	hmesh.radial_segments = 12
	hub.mesh = hmesh
	hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_hub_mat = StandardMaterial3D.new()
	_hub_mat.albedo_color = Color(0.22, 0.52, 0.56)
	_hub_mat.roughness = 0.35
	_hub_mat.emission_enabled = true
	_hub_mat.emission = Color(0.32, 0.94, 0.96)
	_hub_mat.emission_energy_multiplier = 0.45
	hub.material_override = _hub_mat
	_wheel_pivot.add_child(hub)

	# Outer mossy wooden wheel rim
	var rim := MeshInstance3D.new()
	rim.name = "OuterRim"
	var rmesh := TorusMesh.new()
	rmesh.inner_radius = wheel_radius - 0.24
	rmesh.outer_radius = wheel_radius
	rmesh.rings = 24
	rmesh.ring_segments = 10
	rim.mesh = rmesh
	rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rim.material_override = wood_mat
	_wheel_pivot.add_child(rim)

	# Inner structural ring
	var inner_rim := MeshInstance3D.new()
	inner_rim.name = "InnerRim"
	var irmesh := TorusMesh.new()
	irmesh.inner_radius = wheel_radius * 0.54
	irmesh.outer_radius = wheel_radius * 0.62
	irmesh.rings = 18
	irmesh.ring_segments = 8
	inner_rim.mesh = irmesh
	inner_rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	inner_rim.material_override = wood_mat
	_wheel_pivot.add_child(inner_rim)

	# Spokes & moss-covered wooden water paddles
	var spoke_mesh := BoxMesh.new()
	spoke_mesh.size = Vector3(0.20, wheel_radius * 1.96, 0.24)
	var paddle_mesh := BoxMesh.new()
	paddle_mesh.size = Vector3(0.76, 0.16, 1.05)

	var n_spokes := maxi(4, paddle_count / 2)
	for i in range(n_spokes):
		var spoke := MeshInstance3D.new()
		spoke.mesh = spoke_mesh
		spoke.material_override = wood_mat
		spoke.rotation.z = float(i) * PI / float(n_spokes)
		_wheel_pivot.add_child(spoke)

	for i in range(paddle_count):
		var ang := float(i) * TAU / float(paddle_count)
		var paddle := MeshInstance3D.new()
		paddle.mesh = paddle_mesh
		paddle.material_override = wood_mat
		paddle.position = Vector3(cos(ang) * (wheel_radius + 0.18), sin(ang) * (wheel_radius + 0.18), 0.0)
		paddle.rotation.z = ang + PI * 0.5
		_wheel_pivot.add_child(paddle)

	# Luminous turquoise sluice stream pouring from above onto the right-side paddles
	_sluice_stream = MeshInstance3D.new()
	_sluice_stream.name = "SluiceStream"
	var qm := QuadMesh.new()
	qm.size = Vector2(1.85, wheel_radius * 3.1)
	_sluice_stream.mesh = qm
	_sluice_stream.position = Vector3(wheel_radius * 0.72, wheel_radius * 0.75, 0.28)
	_sluice_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wf_sh: Shader = load(WATERFALL_SHADER_PATH) if ResourceLoader.exists(WATERFALL_SHADER_PATH) else null
	if wf_sh != null:
		_sluice_mat = ShaderMaterial.new()
		_sluice_mat.shader = wf_sh
		_sluice_mat.render_priority = 2
		_sluice_mat.set_shader_parameter("speed", 1.85)
		_sluice_mat.set_shader_parameter("deep_tint", Color(0.10, 0.66, 0.80, 1.0))
		_sluice_mat.set_shader_parameter("foam_tint", Color(0.72, 0.99, 1.0, 1.0))
		_sluice_stream.material_override = _sluice_mat
	_sluice_stream.visible = false
	add_child(_sluice_stream)

	# Spray droplets kicked up by the turning paddles
	_splash_particles = GPUParticles3D.new()
	_splash_particles.name = "WheelSpray"
	_splash_particles.amount = 24
	_splash_particles.lifetime = 0.95
	_splash_particles.emitting = false
	_splash_particles.position = Vector3(wheel_radius * 0.75, -wheel_radius * 0.25, 0.35)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.55, 1.4, 0.45)
	pm.direction = Vector3(0.5, 0.6, 0.2)
	pm.spread = 65.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0.0, -4.5, 0.0)
	pm.scale_min = 0.035
	pm.scale_max = 0.085
	pm.color = Color(0.66, 0.97, 1.0, 0.80)
	_splash_particles.process_material = pm
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.5
	drop_mesh.height = 1.0
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 4
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.78, 0.98, 1.0, 0.85)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.emission_enabled = true
	drop_mat.emission = Color(0.45, 0.94, 0.98)
	drop_mat.emission_energy_multiplier = 1.6
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = drop_mat
	_splash_particles.draw_pass_1 = drop_mesh
	add_child(_splash_particles)

	_hub_light = OmniLight3D.new()
	_hub_light.light_color = Color(0.32, 0.94, 0.98)
	_hub_light.light_energy = 0.55
	_hub_light.omni_range = 9.5
	_hub_light.light_cull_mask = 1
	_hub_light.position = Vector3(0.0, 0.0, 1.4)
	add_child(_hub_light)


func _create_wood_material() -> Material:
	var tex: Texture2D = load("res://assets/textures/mossy_bark.png") if ResourceLoader.exists("res://assets/textures/mossy_bark.png") else null
	var sh: Shader = load(WET_MOSS_SHADER_PATH) if ResourceLoader.exists(WET_MOSS_SHADER_PATH) else null
	if tex != null and sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("bark_texture", tex)
		sm.set_shader_parameter("albedo_tint", Color(0.42, 0.64, 0.52))
		sm.set_shader_parameter("triplanar_scale", 0.45)
		sm.set_shader_parameter("base_roughness", 0.90)
		sm.set_shader_parameter("wetness", 0.12)
		sm.set_shader_parameter("normal_strength", 0.28)
		sm.set_shader_parameter("detail_normal_strength", 0.12)
		sm.set_shader_parameter("caustic_strength", 0.08)
		sm.set_shader_parameter("cyan_bounce_strength", 0.12)
		sm.set_shader_parameter("gold_rim_strength", 0.10)
		return sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.38, 0.30)
	mat.metallic = 0.0
	mat.roughness = 0.90
	mat.metallic_specular = 0.08
	return mat


func evaluate_puzzle() -> void:
	var crystals := get_tree().get_nodes_in_group("puzzle_" + puzzle_id)
	var count := 0
	for c in crystals:
		if is_instance_valid(c) and bool(c.get("is_active")):
			count += 1
	_lit_count = count
	if _lit_count >= required_crystals and not _is_solved:
		_is_solved = true
		GameState.mark_puzzle_solved(puzzle_id, puzzle_title)
		AudioManager.play_sfx("unlock", -2.0, 0.98)
	_apply_flow_state(false)


func _apply_flow_state(instant: bool) -> void:
	if _is_solved or _lit_count >= required_crystals:
		_target_vel = -1.45 # Clockwise turn driven by right-side cascade
		if _sluice_stream != null:
			_sluice_stream.visible = true
			_sluice_stream.scale = Vector3(1.0, 1.0, 1.0)
		if _splash_particles != null:
			_splash_particles.emitting = true
		if _hub_mat != null:
			_hub_mat.emission_energy_multiplier = 2.6
		if _hub_light != null:
			_hub_light.light_energy = 1.65
	elif _lit_count > 0:
		_target_vel = -0.38 # Slow creaking turn with partial sluice flow
		if _sluice_stream != null:
			_sluice_stream.visible = true
			_sluice_stream.scale = Vector3(0.45, 1.0, 1.0)
		if _splash_particles != null:
			_splash_particles.emitting = true
		if _hub_mat != null:
			_hub_mat.emission_energy_multiplier = 1.25
		if _hub_light != null:
			_hub_light.light_energy = 1.05
	else:
		_target_vel = 0.0
		if _sluice_stream != null:
			_sluice_stream.visible = false
		if _splash_particles != null:
			_splash_particles.emitting = false
		if _hub_mat != null:
			_hub_mat.emission_energy_multiplier = 0.42
		if _hub_light != null:
			_hub_light.light_energy = 0.50

	if instant:
		_angular_vel = _target_vel


func _process(delta: float) -> void:
	_angular_vel = move_toward(_angular_vel, _target_vel, delta * 0.95)
	if _wheel_pivot != null and absf(_angular_vel) > 0.001:
		_wheel_pivot.rotation.z += _angular_vel * delta
