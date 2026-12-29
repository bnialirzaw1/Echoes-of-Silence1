extends Area3D
## Floating Spiritual Energy Orb / Wisp (Region 02 — The Turquoise Waterfalls).
## Drifts gently above cascades, moving branches, and streams; collecting it
## restores Lumi's Spirit Light energy with a luminous burst and soft chime.

@export var energy_restore: float = 35.0
@export var respawn_time: float = 10.0
@export var drift_radius: Vector2 = Vector2(0.32, 0.42)
@export var drift_speed: float = 1.65
@export var orb_color: Color = Color(0.45, 0.96, 1.0)

var _collected: bool = false
var _respawn_timer: float = 0.0
var _time: float = 0.0
var _visual: Node3D
var _core_mat: StandardMaterial3D
var _halo: MeshInstance3D
var _light: OmniLight3D
var _burst_particles: GPUParticles3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_time = randf_range(0.0, TAU)
	_build_visual()


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.05
	cs.shape = sp
	add_child(cs)

	_visual = Node3D.new()
	_visual.name = "OrbVisual"
	add_child(_visual)

	# Luminous inner core with golden-champagne Fresnel & specular glints
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	sm.radial_segments = 12
	sm.rings = 8
	core.mesh = sm
	var glass_sh: Shader = load("res://assets/shaders/glass_droplet_crystal.gdshader") if ResourceLoader.exists("res://assets/shaders/glass_droplet_crystal.gdshader") else null
	if glass_sh != null:
		var smat := ShaderMaterial.new()
		smat.shader = glass_sh
		smat.set_shader_parameter("body_tint", orb_color.lerp(Color(1.0, 0.96, 0.82), 0.38))
		smat.set_shader_parameter("transmission_color", orb_color)
		smat.set_shader_parameter("sun_glint_color", Color(1.0, 0.91, 0.56))
		smat.set_shader_parameter("enable_refraction", 0.0)
		smat.set_shader_parameter("fresnel_power", 2.0)
		smat.set_shader_parameter("fresnel_strength", 1.35)
		smat.set_shader_parameter("iridescence_strength", 0.58)
		smat.set_shader_parameter("core_glow_energy", 1.65)
		smat.set_shader_parameter("base_alpha", 0.90)
		smat.set_shader_parameter("gold_fresnel_mix", 0.58)
		smat.set_shader_parameter("sunbeam_sparkle_strength", 0.65)
		core.material_override = smat
	else:
		_core_mat = StandardMaterial3D.new()
		_core_mat.albedo_color = Color(0.92, 1.0, 1.0, 0.94)
		_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_core_mat.emission_enabled = true
		_core_mat.emission = orb_color
		_core_mat.emission_energy_multiplier = 2.6
		_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core.material_override = _core_mat
	_visual.add_child(core)

	# Delicate orbiting energy ribbon
	_halo = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.40
	tm.rings = 16
	tm.ring_segments = 8
	_halo.mesh = tm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(orb_color.r, orb_color.g, orb_color.b, 0.72)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.emission_enabled = true
	hmat.emission = orb_color.lerp(Color(1.0, 0.94, 0.72), 0.28)
	hmat.emission_energy_multiplier = 2.1
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.material_override = hmat
	_visual.add_child(_halo)

	# Soft local glow
	_light = OmniLight3D.new()
	_light.light_color = orb_color
	_light.light_energy = 0.95
	_light.omni_range = 4.5
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 0.0, 0.45)
	_visual.add_child(_light)

	# One-shot sparkle burst on pickup
	_burst_particles = GPUParticles3D.new()
	_burst_particles.one_shot = true
	_burst_particles.emitting = false
	_burst_particles.explosiveness = 0.92
	_burst_particles.amount = 16
	_burst_particles.lifetime = 0.65
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.20
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 3.2
	pm.gravity = Vector3(0.0, 0.6, 0.0)
	pm.scale_min = 0.03
	pm.scale_max = 0.065
	pm.color = Color(0.72, 1.0, 1.0, 0.90)
	_burst_particles.process_material = pm
	var pt_mesh := SphereMesh.new()
	pt_mesh.radius = 0.5
	pt_mesh.height = 1.0
	pt_mesh.radial_segments = 6
	pt_mesh.rings = 4
	var pt_mat := StandardMaterial3D.new()
	pt_mat.albedo_color = Color(0.85, 1.0, 1.0, 0.90)
	pt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pt_mat.emission_enabled = true
	pt_mat.emission = orb_color
	pt_mat.emission_energy_multiplier = 2.0
	pt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pt_mesh.material = pt_mat
	_burst_particles.draw_pass_1 = pt_mesh
	add_child(_burst_particles)


func _process(delta: float) -> void:
	_time += delta
	if _collected:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_collected = false
			if _visual != null:
				_visual.visible = true
				_visual.scale = Vector3(0.15, 0.15, 0.15)
		return

	if _visual != null:
		_visual.position = Vector3(
			sin(_time * drift_speed * 0.72) * drift_radius.x,
			sin(_time * drift_speed) * drift_radius.y,
			0.0
		)
		if _visual.scale.x < 0.99:
			var s := lerpf(_visual.scale.x, 1.0, minf(1.0, delta * 5.0))
			_visual.scale = Vector3(s, s, s)
	if _halo != null:
		_halo.rotation.x = _time * 1.6
		_halo.rotation.y = _time * 2.3
	if _light != null:
		_light.light_energy = 0.82 + sin(_time * 3.1) * 0.22


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	_respawn_timer = respawn_time
	if _visual != null:
		_visual.visible = false
	if _burst_particles != null:
		_burst_particles.restart()
		_burst_particles.emitting = true
	GameState.set_energy(GameState.energy + energy_restore)
	AudioManager.play_sfx("sanctuary", -7.5, randf_range(1.38, 1.54))
