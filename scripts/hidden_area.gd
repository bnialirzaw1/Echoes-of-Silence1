extends Area3D
## Hidden Exploration Area — rewards curious explorers who discover secret alcoves,
## behind-waterfall grottos, and high canopy perches across the 8 regions.
## Responds to Lumi's Spiritual Light Pulse to reveal concealed secret passages.

@export var secret_id: String = "secret_1"
@export var secret_name: String = "Mossy Root Alcove"
@export var secret_desc: String = "A quiet pocket of glowing dew hidden beneath the roots."
@export var area_size: Vector3 = Vector3(6.5, 4.5, 4.0)

var _discovered: bool = false
var _revealed: bool = false
var _light: OmniLight3D
var _veil_mesh: MeshInstance3D
var _veil_mat: StandardMaterial3D
var _reveal_particles: GPUParticles3D
var _veil_alpha: float = 0.28
var _time: float = 0.0


func _ready() -> void:
	add_to_group("hidden_areas")
	body_entered.connect(_on_body_entered)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = area_size
	cs.shape = box
	add_child(cs)

	var is_ch2 := GameState.active_chapter == 2
	var accent_col := EnvironmentConfig.CH2_PALE_MOONLIGHT if is_ch2 else EnvironmentConfig.CH1_SOFT_TURQUOISE
	var veil_col := EnvironmentConfig.CH2_LAVENDER_MIST if is_ch2 else EnvironmentConfig.CH1_ATMOSPHERIC_TEAL

	_light = OmniLight3D.new()
	_light.light_color = accent_col
	_light.light_energy = 0.48
	_light.omni_range = 7.5
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 0.8, 0.5)
	add_child(_light)

	# Subtle shimmering mist veil that parts when illuminated by Lumi's spiritual light
	_veil_mesh = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(maxf(2.6, area_size.x * 0.58), maxf(2.4, area_size.y * 0.62))
	_veil_mesh.mesh = qm
	_veil_mesh.position = Vector3(0.0, 0.6, 0.8)
	_veil_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil_mat = StandardMaterial3D.new()
	_veil_mat.albedo_color = Color(veil_col.r, veil_col.g, veil_col.b, 0.26)
	_veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_veil_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_veil_mat.emission_enabled = true
	_veil_mat.emission = accent_col
	_veil_mat.emission_energy_multiplier = 0.65
	_veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_veil_mesh.material_override = _veil_mat
	add_child(_veil_mesh)

	# Luminous reveal motes when Lumi pulses spiritual light near this secret passage
	_reveal_particles = GPUParticles3D.new()
	_reveal_particles.amount = 26
	_reveal_particles.lifetime = 1.6
	_reveal_particles.one_shot = true
	_reveal_particles.explosiveness = 0.78
	_reveal_particles.emitting = false
	_reveal_particles.position = Vector3(0.0, 0.6, 0.4)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(area_size.x * 0.35, area_size.y * 0.35, 0.5)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.9
	pm.gravity = Vector3(0.0, 0.35, 0.0)
	pm.scale_min = 0.035
	pm.scale_max = 0.085
	pm.color = Color(accent_col.r, accent_col.g, accent_col.b, 0.90)
	_reveal_particles.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.90
	sm.radial_segments = 6
	sm.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.92)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = accent_col
	smat.emission_energy_multiplier = 2.1
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_reveal_particles.draw_pass_1 = sm
	add_child(_reveal_particles)

	if GameState.has_secret(secret_id):
		_discovered = true
		_revealed = true
		_veil_alpha = 0.0
		_veil_mesh.visible = false
		_light.light_energy = 1.25


func _process(delta: float) -> void:
	_time += delta
	if _veil_mesh != null and _veil_mesh.visible:
		if _revealed or _discovered:
			_veil_alpha = move_toward(_veil_alpha, 0.0, delta * 0.95)
			_veil_mat.albedo_color.a = _veil_alpha
			_veil_mesh.scale = Vector3.ONE * lerpf(1.35, 1.0, clampf(_veil_alpha / 0.28, 0.0, 1.0))
			if _veil_alpha <= 0.005:
				_veil_mesh.visible = false
		else:
			var shimmer := 0.16 + 0.10 * (0.5 + 0.5 * sin(_time * 2.2 + global_position.x * 0.3))
			_veil_mat.albedo_color.a = shimmer


func on_light_burst_hit() -> void:
	if _revealed:
		return
	_revealed = true
	if _light != null:
		_light.light_energy = 1.65
		_light.omni_range = 10.0
	if _reveal_particles != null:
		_reveal_particles.restart()
		_reveal_particles.emitting = true
	AudioManager.play_sfx("flower_chime", -4.0, 1.22)
	if not _discovered:
		GameState.lore_whisper.emit("Spiritual light parts the veil — a hidden passage shimmers ahead.")


func _on_body_entered(body: Node3D) -> void:
	if _discovered or not body.is_in_group("player"):
		return
	_discovered = true
	_revealed = true
	if _light != null:
		_light.light_energy = 1.45
	if _reveal_particles != null:
		_reveal_particles.restart()
		_reveal_particles.emitting = true
	AudioManager.play_sfx("sanctuary", -3.0, 1.18)
	GameState.set_health(GameState.max_health)
	GameState.set_energy(GameState.max_energy)
	GameState.discover_secret(secret_id, secret_name, secret_desc)

