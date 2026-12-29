extends Area3D
## Region 04 ("The Shadow Forest") Light Flower.
## Activated by Lumi's Spiritual Light Burst (X / Shift) or pressing E while nearby.
## Blooms into a warm luminous sanctuary zone that repels nearby shadow enemies
## and gently restores Lumi's spiritual energy.

const FLOWER_MODEL_PATH := "res://assets/models/glowing_flower.glb"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var flower_color: Color = Color(0.36, 0.96, 0.88)
@export var safe_radius: float = 6.0
@export var stay_lit: bool = true
@export var lit_duration: float = 20.0
@export var energy_regen_rate: float = 16.0

var is_lit: bool = false

var _flower_root: Node3D
var _petal_mats: Array[Material] = []
var _light: OmniLight3D
var _golden_halo: GoldenHalo3D
var _aura_ring: MeshInstance3D
var _aura_ring_mat: StandardMaterial3D
var _burst_particles: GPUParticles3D

var _time: float = 0.0
var _bloom_t: float = 0.0
var _lit_timer: float = 0.0
var _repel_cooldown: float = 0.0
var _pulse_flash: float = 0.0
var _player_inside: bool = false
var _player_ref: Node3D = null


func _ready() -> void:
	add_to_group("shadow_light_flowers")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_time = fposmod(global_position.x * 0.37, TAU)
	_build_visual()


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.4
	cs.shape = sp
	cs.position = Vector3(0.0, 1.0, 0.0)
	add_child(cs)

	# Dark mossy pedestal base
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.56
	cyl.bottom_radius = 0.78
	cyl.height = 0.30
	cyl.radial_segments = 12
	base.mesh = cyl
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.07, 0.14, 0.19)
	base_mat.roughness = 0.72
	base.material_override = base_mat
	base.position = Vector3(0.0, 0.14, 0.0)
	add_child(base)

	# Luminous glass blossom
	_flower_root = Node3D.new()
	_flower_root.name = "FlowerPivot"
	_flower_root.position = Vector3(0.0, 0.24, 0.0)
	add_child(_flower_root)

	if ResourceLoader.exists(FLOWER_MODEL_PATH):
		var sc: PackedScene = load(FLOWER_MODEL_PATH)
		if sc != null:
			var inst := sc.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * 1.55
				_flower_root.add_child(inst)
				_apply_flower_material(inst)

	# Glowing heart core
	var core := MeshInstance3D.new()
	var core_sp := SphereMesh.new()
	core_sp.radius = 0.22
	core_sp.height = 0.44
	core_sp.radial_segments = 10
	core_sp.rings = 6
	core.mesh = core_sp
	core.position = Vector3(0.0, 0.88, 0.0)
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = flower_color
	core_mat.emission_enabled = true
	core_mat.emission = flower_color
	core_mat.emission_energy_multiplier = 1.2
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = core_mat
	_flower_root.add_child(core)
	_petal_mats.append(core_mat)

	# Ground safe-zone luminous halo ring
	_aura_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = safe_radius * 0.48
	torus.outer_radius = safe_radius * 0.52
	torus.rings = 28
	torus.ring_segments = 8
	_aura_ring.mesh = torus
	_aura_ring.position = Vector3(0.0, 0.08, 0.0)
	_aura_ring.scale = Vector3(1.0, 0.22, 1.0)
	_aura_ring_mat = StandardMaterial3D.new()
	_aura_ring_mat.albedo_color = Color(flower_color.r, flower_color.g, flower_color.b, 0.0)
	_aura_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aura_ring_mat.emission_enabled = true
	_aura_ring_mat.emission = flower_color
	_aura_ring_mat.emission_energy_multiplier = 2.1
	_aura_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura_ring.material_override = _aura_ring_mat
	_aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura_ring.visible = false
	add_child(_aura_ring)

	# Warm protective illumination (cull_mask=1 keeps Lumi's face balanced)
	_light = OmniLight3D.new()
	_light.light_color = flower_color
	_light.light_energy = 0.42
	_light.omni_range = 5.5
	_light.omni_attenuation = 1.45
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 1.25, 0.65)
	add_child(_light)

	# Section 06: 5-layer Multilayered Golden Halo around Shadow Forest light flowers
	_golden_halo = GoldenHalo3D.new()
	_golden_halo.name = "MultilayeredGoldenHalo"
	_golden_halo.position = Vector3(0.0, 1.15, 0.14)
	add_child(_golden_halo)
	_golden_halo.setup({
		"base_radius": 1.62,
		"base_intensity": 1.0,
		"enable_env_light": true,
		"env_light_energy": 1.55,
		"env_light_range": safe_radius * 2.2,
		"env_light_attenuation": 1.55,
		"env_light_offset": Vector3(0.0, 0.25, 0.78),
		"pulse_speed": 1.15,
		"accent_tint": flower_color,
		"accent_mix": 0.22,
	})
	_golden_halo.set_intensity(0.36)
	_golden_halo.set_radius_scale(0.68)

	# Rising luminous pollen burst on activation
	_burst_particles = GPUParticles3D.new()
	_burst_particles.amount = 24
	_burst_particles.lifetime = 1.9
	_burst_particles.one_shot = true
	_burst_particles.explosiveness = 0.80
	_burst_particles.emitting = false
	_burst_particles.position = Vector3(0.0, 0.95, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.55
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 52.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0.0, 0.30, 0.0)
	pm.scale_min = 0.04
	pm.scale_max = 0.095
	pm.color = flower_color
	_burst_particles.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.84
	sm.radial_segments = 6
	sm.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.92, 1.0, 0.98, 0.92)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = flower_color
	smat.emission_energy_multiplier = 2.5
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_burst_particles.draw_pass_1 = sm
	add_child(_burst_particles)


func _apply_flower_material(node: Node) -> void:
	var glass_sh: Shader = load(GLASS_SHADER_PATH) if ResourceLoader.exists(GLASS_SHADER_PATH) else null
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if glass_sh != null:
				var sm := ShaderMaterial.new()
				sm.shader = glass_sh
				sm.set_shader_parameter("body_tint", flower_color.lerp(Color.WHITE, 0.22))
				sm.set_shader_parameter("transmission_color", flower_color)
				sm.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.56))
				sm.set_shader_parameter("refraction_strength", 0.022)
				sm.set_shader_parameter("fresnel_strength", 1.08)
				sm.set_shader_parameter("iridescence_strength", 0.58)
				sm.set_shader_parameter("core_glow_energy", 0.55)
				sm.set_shader_parameter("base_alpha", 0.70)
				sm.set_shader_parameter("gold_fresnel_mix", 0.48)
				sm.set_shader_parameter("sunbeam_sparkle_strength", 0.48)
				mi.material_override = sm
				_petal_mats.append(sm)
			else:
				var bm := StandardMaterial3D.new()
				bm.albedo_color = Color(flower_color.r, flower_color.g, flower_color.b, 0.72)
				bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bm.emission_enabled = true
				bm.emission = flower_color
				bm.emission_energy_multiplier = 0.8
				mi.material_override = bm
				_petal_mats.append(bm)
		_apply_flower_material(child)


func on_light_burst_hit() -> void:
	var newly_lit := not is_lit
	is_lit = true
	_lit_timer = lit_duration
	_pulse_flash = 1.0
	if _burst_particles != null:
		_burst_particles.restart()
		_burst_particles.emitting = true
	AudioManager.play_sfx("flower_chime", -3.0 if newly_lit else -6.0, 1.04 if newly_lit else 1.14)
	_repel_nearby_shadows(safe_radius * 1.25)


func _repel_nearby_shadows(radius: float) -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	for node in enemies:
		if node is Node3D and is_instance_valid(node):
			var d := global_position.distance_to((node as Node3D).global_position)
			if d <= radius and node.has_method("repel_from"):
				node.call("repel_from", global_position)


func _process(delta: float) -> void:
	_time += delta
	if _pulse_flash > 0.0:
		_pulse_flash = maxf(0.0, _pulse_flash - delta * 1.4)

	if is_lit:
		if not stay_lit:
			_lit_timer -= delta
			if _lit_timer <= 0.0:
				is_lit = false
		# Periodically push away shadows encroaching on the illuminated safe zone
		_repel_cooldown -= delta
		if _repel_cooldown <= 0.0:
			_repel_cooldown = 0.45
			_repel_nearby_shadows(safe_radius)

		# Safe illuminated zone: Lumi's central energy regeneration detects lit shadow_light_flowers within safe_radius.

	# Allow pressing E right beside an unlit light flower for accessibility
	if _player_inside and not is_lit and Input.is_action_just_pressed("interact"):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0].has_method("trigger_light_burst_from_interact"):
			players[0].call("trigger_light_burst_from_interact")
		else:
			on_light_burst_hit()

	var target_bloom := 1.0 if is_lit else 0.0
	_bloom_t = lerpf(_bloom_t, target_bloom, minf(1.0, delta * 4.8))

	if _flower_root != null:
		var sxz := 0.82 + _bloom_t * 0.46 + _pulse_flash * 0.14
		var sy := 0.88 + _bloom_t * 0.24
		_flower_root.scale = Vector3(sxz, sy, sxz)
		_flower_root.rotation.y = sin(_time * 0.65) * 0.14 + _bloom_t * 0.35
		_flower_root.rotation.z = sin(_time * 1.2) * 0.04

	var glow_val := (2.5 if is_lit else 0.65) + _pulse_flash * 1.8
	for m in _petal_mats:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("core_glow_energy", 0.50 + _bloom_t * 1.45 + _pulse_flash * 0.9)
		elif m is StandardMaterial3D:
			(m as StandardMaterial3D).emission_energy_multiplier = glow_val

	if _light != null:
		_light.omni_range = lerpf(5.0, safe_radius * 2.0, _bloom_t)
		_light.light_energy = (1.45 if is_lit else 0.35) + sin(_time * 2.4) * 0.08 + _pulse_flash * 0.85
	if _golden_halo != null:
		_golden_halo.set_intensity(0.32 + _bloom_t * 0.96 + _pulse_flash * 0.52)
		_golden_halo.set_radius_scale(0.65 + _bloom_t * 0.62 + _pulse_flash * 0.20)

	if _aura_ring != null:
		_aura_ring.visible = _bloom_t > 0.04
		if _aura_ring.visible:
			var ring_s := 0.65 + _bloom_t * 0.35 + sin(_time * 1.8) * 0.025
			_aura_ring.scale = Vector3(ring_s, 0.22, ring_s)
			_aura_ring_mat.albedo_color.a = clampf(_bloom_t * 0.34 + _pulse_flash * 0.28, 0.0, 0.65)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		_player_ref = body


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		if _player_ref == body:
			_player_ref = null
