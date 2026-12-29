extends Area3D
## Luminous transparent puzzle flower for Region 03's Three-Flower Spiritual Light Sequence Puzzle.
## Displays 1, 2, or 3 orbiting rune orbs (visual sequence clue) and rings with a distinct
## harmonic chime pitch (audio sequence clue) when awakened by Lumi's Spiritual Light Burst.

signal flower_pulsed(flower: Node3D)

const FLOWER_MODEL_PATH := "res://assets/models/glowing_flower.glb"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var puzzle_id: String = "puzzle_3"
@export var sequence_index: int = 1 # 1, 2, or 3
@export var flower_color: Color = Color(0.32, 0.96, 1.0)
@export var chime_pitch: float = 0.85

var is_active: bool = false

var _flower_root: Node3D
var _rune_orbit: Node3D
var _rune_mats: Array[StandardMaterial3D] = []
var _petal_mats: Array[Material] = []
var _light: OmniLight3D
var _golden_halo: GoldenHalo3D
var _seed_burst: GPUParticles3D

var _time: float = 0.0
var _bloom_t: float = 0.0
var _hint_pulse: float = 0.0
var _error_flash: float = 0.0
var _player_inside: bool = false


func _ready() -> void:
	add_to_group("light_puzzle_flowers")
	add_to_group("puzzle_" + puzzle_id)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_time = float(sequence_index) * 1.15
	_build_visual()
	if GameState.is_puzzle_solved(puzzle_id):
		is_active = true
		_bloom_t = 1.0
		_apply_visual_state()


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.0
	cs.shape = sp
	cs.position = Vector3(0.0, 1.0, 0.0)
	add_child(cs)

	# Mossy stone pedestal with sequence-index rings
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.62
	cyl.bottom_radius = 0.82
	cyl.height = 0.34
	cyl.radial_segments = 12
	base.mesh = cyl
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.11, 0.25, 0.22)
	base_mat.roughness = 0.68
	base.material_override = base_mat
	base.position = Vector3(0.0, 0.16, 0.0)
	add_child(base)

	# Transparent luminous flower model
	_flower_root = Node3D.new()
	_flower_root.name = "FlowerPivot"
	_flower_root.position = Vector3(0.0, 0.26, 0.0)
	add_child(_flower_root)

	if ResourceLoader.exists(FLOWER_MODEL_PATH):
		var sc: PackedScene = load(FLOWER_MODEL_PATH)
		if sc != null:
			var inst := sc.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * 1.65
				_flower_root.add_child(inst)
				_apply_transparent_flower_material(inst)

	# Glowing heart core orb inside the blossom
	var core := MeshInstance3D.new()
	var core_sp := SphereMesh.new()
	core_sp.radius = 0.24
	core_sp.height = 0.48
	core_sp.radial_segments = 12
	core_sp.rings = 8
	core.mesh = core_sp
	core.position = Vector3(0.0, 0.92, 0.0)
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = flower_color
	core_mat.emission_enabled = true
	core_mat.emission = flower_color
	core_mat.emission_energy_multiplier = 1.4
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = core_mat
	_flower_root.add_child(core)
	_petal_mats.append(core_mat)

	# Orbiting glowing rune orbs (1, 2, or 3 orbs clearly communicate sequence order!)
	_rune_orbit = Node3D.new()
	_rune_orbit.name = "SequenceRunes"
	_rune_orbit.position = Vector3(0.0, 2.75, 0.38)
	add_child(_rune_orbit)

	var orb_count := clampi(sequence_index, 1, 3)
	for i in range(orb_count):
		var orb := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.145
		om.height = 0.29
		om.radial_segments = 10
		om.rings = 6
		orb.mesh = om
		var omat := StandardMaterial3D.new()
		omat.albedo_color = Color(0.92, 1.0, 0.98, 0.94)
		omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		omat.emission_enabled = true
		omat.emission = flower_color
		omat.emission_energy_multiplier = 1.5
		omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		orb.material_override = omat
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if orb_count == 1:
			orb.position = Vector3(0.0, 0.0, 0.0)
		elif orb_count == 2:
			orb.position = Vector3(-0.34 if i == 0 else 0.34, 0.0, 0.0)
		else:
			var ang := (float(i) / 3.0) * TAU + PI * 0.5
			orb.position = Vector3(cos(ang) * 0.42, sin(ang) * 0.34, 0.0)
		_rune_orbit.add_child(orb)
		_rune_mats.append(omat)

	# Soft luminous bloom light
	_light = OmniLight3D.new()
	_light.light_color = flower_color
	_light.light_energy = 0.65
	_light.omni_range = 6.5
	_light.omni_attenuation = 1.55
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 1.15, 0.65)
	add_child(_light)

	# Section 06: 5-layer Multilayered Golden Halo around luminous sequence flowers
	_golden_halo = GoldenHalo3D.new()
	_golden_halo.name = "MultilayeredGoldenHalo"
	_golden_halo.position = Vector3(0.0, 1.18, 0.12)
	add_child(_golden_halo)
	_golden_halo.setup({
		"base_radius": 1.38,
		"base_intensity": 0.95,
		"enable_env_light": true,
		"env_light_energy": 1.25,
		"env_light_range": 10.5,
		"env_light_attenuation": 1.60,
		"env_light_offset": Vector3(0.0, 0.20, 0.75),
		"pulse_speed": 1.25,
		"accent_tint": flower_color,
		"accent_mix": 0.24,
	})
	_golden_halo.set_intensity(0.45)
	_golden_halo.set_radius_scale(0.76)

	# Rising luminous seed particles when activated
	_seed_burst = GPUParticles3D.new()
	_seed_burst.amount = 22
	_seed_burst.lifetime = 1.8
	_seed_burst.one_shot = true
	_seed_burst.explosiveness = 0.78
	_seed_burst.emitting = false
	_seed_burst.position = Vector3(0.0, 1.0, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.55
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 42.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(0.0, 0.35, 0.0)
	pm.scale_min = 0.04
	pm.scale_max = 0.09
	pm.color = flower_color
	_seed_burst.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.90
	sm.radial_segments = 6
	sm.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 1.0, 0.98, 0.9)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = flower_color
	smat.emission_energy_multiplier = 2.5
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_seed_burst.draw_pass_1 = sm
	add_child(_seed_burst)


func _apply_transparent_flower_material(node: Node) -> void:
	var glass_sh: Shader = load(GLASS_SHADER_PATH) if ResourceLoader.exists(GLASS_SHADER_PATH) else null
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if glass_sh != null:
				var sm := ShaderMaterial.new()
				sm.shader = glass_sh
				sm.set_shader_parameter("body_tint", flower_color.lerp(Color.WHITE, 0.25))
				sm.set_shader_parameter("transmission_color", flower_color)
				sm.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.56))
				sm.set_shader_parameter("refraction_strength", 0.025)
				sm.set_shader_parameter("fresnel_strength", 1.12)
				sm.set_shader_parameter("iridescence_strength", 0.65)
				sm.set_shader_parameter("core_glow_energy", 0.85)
				sm.set_shader_parameter("base_alpha", 0.72)
				sm.set_shader_parameter("gold_fresnel_mix", 0.50)
				sm.set_shader_parameter("sunbeam_sparkle_strength", 0.52)
				mi.material_override = sm
				_petal_mats.append(sm)
			else:
				var bm := StandardMaterial3D.new()
				bm.albedo_color = Color(flower_color.r, flower_color.g, flower_color.b, 0.72)
				bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bm.emission_enabled = true
				bm.emission = flower_color
				bm.emission_energy_multiplier = 0.9
				mi.material_override = bm
				_petal_mats.append(bm)
		_apply_transparent_flower_material(child)


func on_light_burst_hit() -> void:
	if GameState.is_puzzle_solved(puzzle_id):
		return
	flower_pulsed.emit(self)


func set_lit(lit: bool, play_chime: bool = true) -> void:
	is_active = lit
	if lit:
		_hint_pulse = 1.0
		if _seed_burst != null:
			_seed_burst.restart()
			_seed_burst.emitting = true
		if play_chime:
			AudioManager.play_sfx("flower_chime", -3.0, chime_pitch)
	_apply_visual_state()


func play_hint_pulse(play_soft_chime: bool = true) -> void:
	_hint_pulse = 1.0
	if play_soft_chime:
		AudioManager.play_sfx("flower_chime", -11.5, chime_pitch)


func play_reset_flash() -> void:
	is_active = false
	_error_flash = 1.0
	_apply_visual_state()


func _apply_visual_state() -> void:
	if _light != null:
		_light.light_energy = 2.05 if is_active else 0.62


func _process(delta: float) -> void:
	_time += delta
	if _hint_pulse > 0.0:
		_hint_pulse = maxf(0.0, _hint_pulse - delta * 1.45)
	if _error_flash > 0.0:
		_error_flash = maxf(0.0, _error_flash - delta * 1.8)

	var target_bloom := 1.0 if is_active else (_hint_pulse * 0.65)
	_bloom_t = lerpf(_bloom_t, target_bloom, minf(1.0, delta * 5.2))

	if _flower_root != null:
		var sxz := 0.86 + _bloom_t * 0.42
		var sy := 0.90 + _bloom_t * 0.24
		_flower_root.scale = Vector3(sxz, sy, sxz)
		_flower_root.rotation.y = sin(_time * 0.7) * 0.14 + _bloom_t * 0.45
		_flower_root.rotation.z = sin(_time * 1.3) * 0.045

	if _rune_orbit != null:
		_rune_orbit.position.y = 2.75 + sin(_time * 2.1) * 0.14 + _bloom_t * 0.24
		_rune_orbit.rotation.z = sin(_time * 1.1) * 0.10
		var r_scale := 1.0 + _hint_pulse * 0.36 + (0.22 if is_active else 0.0)
		_rune_orbit.scale = Vector3.ONE * r_scale

	var active_col := flower_color.lerp(Color(0.95, 0.42, 0.58), _error_flash)
	var glow_boost := (2.6 if is_active else 0.85) + _hint_pulse * 2.1 + _error_flash * 1.4
	for m in _petal_mats:
		if m is ShaderMaterial:
			var sm := m as ShaderMaterial
			sm.set_shader_parameter("core_glow_energy", 0.75 + _bloom_t * 1.35 + _hint_pulse * 1.1)
			sm.set_shader_parameter("transmission_color", active_col)
		elif m is StandardMaterial3D:
			var bm := m as StandardMaterial3D
			bm.emission = active_col
			bm.emission_energy_multiplier = glow_boost
	for om in _rune_mats:
		om.emission = active_col
		om.emission_energy_multiplier = (2.8 if is_active else 1.25) + _hint_pulse * 2.2

	if _light != null:
		_light.light_color = active_col
		_light.light_energy = (1.35 if is_active else 0.45) + _hint_pulse * 0.95
	if _golden_halo != null:
		_golden_halo.set_intensity(0.42 + _bloom_t * 0.82 + _hint_pulse * 0.58)
		_golden_halo.set_radius_scale(0.72 + _bloom_t * 0.48 + _hint_pulse * 0.22)

	# Also allow pressing E right next to a flower if player has light_burst (accessibility + clarity)
	if _player_inside and not is_active and not GameState.is_puzzle_solved(puzzle_id):
		if Input.is_action_just_pressed("interact") and GameState.has_ability("light_burst"):
			var players := get_tree().get_nodes_in_group("player")
			if players.size() > 0 and players[0].has_method("trigger_light_burst_from_interact"):
				players[0].call("trigger_light_burst_from_interact")
			else:
				on_light_burst_hit()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = true


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
