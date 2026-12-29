extends Area3D
## Luminous Ancient Flower at the heart of Region 03 — The Glowing Gardens.
## Interacting with this radiant blossom triggers an emotional cinematic sequence
## that unlocks Lumi's Spiritual Double Jump ability and unfurls her ethereal glass wings.

const FLOWER_MODEL_PATH := "res://assets/models/glowing_flower.glb"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"
const WING_SHADER_PATH := "res://assets/shaders/iridescent_wing.gdshader"

@export var ability_id: String = "double_jump"

var _flower_pivot: Node3D
var _core_orb: MeshInstance3D
var _halo_ring: MeshInstance3D
var _light: OmniLight3D
var _golden_halo: GoldenHalo3D
var _ambient_petals: GPUParticles3D
var _cinematic_burst: GPUParticles3D
var _petal_mats: Array[Material] = []

var _player_inside: bool = false
var _awakened: bool = false
var _cinematic_bloom: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group("ancient_blossom_shrines")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_visual()
	if GameState.has_ability(ability_id):
		_awakened = true
		_cinematic_bloom = 1.0


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.75
	cs.shape = sp
	cs.position = Vector3(0.0, 1.2, 0.0)
	add_child(cs)

	# Sculpted mossy stone dais
	var dais := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.15
	cyl.bottom_radius = 1.55
	cyl.height = 0.42
	cyl.radial_segments = 16
	dais.mesh = cyl
	var dais_mat := StandardMaterial3D.new()
	dais_mat.albedo_color = Color(0.10, 0.24, 0.22)
	dais_mat.metallic = 0.0
	dais_mat.roughness = 0.88
	dais_mat.metallic_specular = 0.08
	dais.material_override = dais_mat
	dais.position = Vector3(0.0, 0.20, 0.0)
	add_child(dais)

	_flower_pivot = Node3D.new()
	_flower_pivot.name = "AncientFlowerPivot"
	_flower_pivot.position = Vector3(0.0, 0.36, 0.0)
	add_child(_flower_pivot)

	if ResourceLoader.exists(FLOWER_MODEL_PATH):
		var sc: PackedScene = load(FLOWER_MODEL_PATH)
		if sc != null:
			var inst := sc.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * 2.55
				_flower_pivot.add_child(inst)
				_apply_iridescent_petals(inst)

	# Radiant spirit core orb floating in the heart of the blossom
	_core_orb = MeshInstance3D.new()
	var orb_m := SphereMesh.new()
	orb_m.radius = 0.36
	orb_m.height = 0.72
	orb_m.radial_segments = 16
	orb_m.rings = 10
	_core_orb.mesh = orb_m
	_core_orb.position = Vector3(0.0, 1.55, 0.0)
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(0.88, 1.0, 0.98, 0.96)
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(0.62, 0.98, 1.0)
	orb_mat.emission_energy_multiplier = 2.6
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_orb.material_override = orb_mat
	_flower_pivot.add_child(_core_orb)
	_petal_mats.append(orb_mat)

	# Delicate iridescent halo ring framing the ancient flower
	_halo_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.08
	tm.outer_radius = 1.22
	tm.rings = 28
	tm.ring_segments = 10
	_halo_ring.mesh = tm
	_halo_ring.position = Vector3(0.0, 1.55, 0.0)
	if ResourceLoader.exists(WING_SHADER_PATH):
		var wmat := ShaderMaterial.new()
		wmat.shader = load(WING_SHADER_PATH)
		wmat.set_shader_parameter("shimmer_boost", 1.8)
		wmat.set_shader_parameter("base_alpha", 0.65)
		_halo_ring.material_override = wmat
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.68, 0.98, 1.0, 0.72)
		fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fallback.emission_enabled = true
		fallback.emission = Color(0.55, 0.96, 1.0)
		fallback.emission_energy_multiplier = 1.9
		_halo_ring.material_override = fallback
	_flower_pivot.add_child(_halo_ring)

	# Warm turquoise-moonlight beacon
	_light = OmniLight3D.new()
	_light.light_color = Color(0.58, 0.98, 1.0)
	_light.light_energy = 1.15
	_light.omni_range = 9.0
	_light.omni_attenuation = 1.45
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 1.65, 0.85)
	add_child(_light)

	# Section 06: 5-layer Multilayered Golden Halo around the Ancient Blossom Shrine
	_golden_halo = GoldenHalo3D.new()
	_golden_halo.name = "MultilayeredGoldenHalo"
	_golden_halo.position = Vector3(0.0, 1.55, 0.14)
	add_child(_golden_halo)
	_golden_halo.setup({
		"base_radius": 2.05,
		"base_intensity": 1.02,
		"enable_env_light": true,
		"env_light_energy": 1.65,
		"env_light_range": 14.5,
		"env_light_attenuation": 1.55,
		"env_light_offset": Vector3(0.0, 0.25, 0.90),
		"pulse_speed": 1.0,
		"accent_tint": Color(0.56, 0.96, 1.0),
		"accent_mix": 0.20,
	})

	# Gentle rising luminous petals around the ancient flower
	_ambient_petals = _make_petal_particles(24, 3.2, false, 0.0)
	_ambient_petals.position = Vector3(0.0, 1.2, 0.0)
	add_child(_ambient_petals)

	# One-shot cinematic petal fountain
	_cinematic_burst = _make_petal_particles(56, 2.8, true, 0.72)
	_cinematic_burst.position = Vector3(0.0, 1.35, 0.0)
	_cinematic_burst.emitting = false
	add_child(_cinematic_burst)


func _make_petal_particles(amount: int, lifetime: float, one_shot: bool, explosiveness: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = amount
	gp.lifetime = lifetime
	gp.one_shot = one_shot
	gp.explosiveness = explosiveness
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.15
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 65.0
	pm.initial_velocity_min = 0.65 if not one_shot else 1.8
	pm.initial_velocity_max = 1.55 if not one_shot else 4.2
	pm.gravity = Vector3(0.0, 0.22, 0.0)
	pm.tangential_accel_min = -1.1
	pm.tangential_accel_max = 1.1
	pm.angular_velocity_min = -2.4
	pm.angular_velocity_max = 2.4
	pm.scale_min = 0.08
	pm.scale_max = 0.19
	pm.color = Color(0.74, 0.98, 1.0, 0.92)
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.85, 0.85)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 1.0, 0.98, 0.84)
	mat.albedo_texture = load("res://assets/textures/vfx/light_petal_particle.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat
	gp.draw_pass_1 = qm
	return gp


func _apply_iridescent_petals(node: Node) -> void:
	var glass_sh: Shader = load(GLASS_SHADER_PATH) if ResourceLoader.exists(GLASS_SHADER_PATH) else null
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if glass_sh != null:
				var sm := ShaderMaterial.new()
				sm.shader = glass_sh
				sm.set_shader_parameter("body_tint", Color(0.76, 0.98, 1.0))
				sm.set_shader_parameter("transmission_color", Color(0.42, 0.96, 0.94))
				sm.set_shader_parameter("refraction_strength", 0.032)
				sm.set_shader_parameter("fresnel_strength", 1.15)
				sm.set_shader_parameter("iridescence_strength", 0.85)
				sm.set_shader_parameter("core_glow_energy", 1.25)
				sm.set_shader_parameter("base_alpha", 0.78)
				mi.material_override = sm
				_petal_mats.append(sm)
		_apply_iridescent_petals(child)


func trigger_cinematic_bloom() -> void:
	_awakened = true
	if _cinematic_burst != null:
		_cinematic_burst.restart()
		_cinematic_burst.emitting = true


func on_light_burst_hit() -> void:
	if not _awakened:
		_request_unlock_cinematic()


func _request_unlock_cinematic() -> void:
	if _awakened:
		return
	_awakened = true
	_clear_prompt()
	GameState.ancient_flower_cinematic_requested.emit(self)


func _process(delta: float) -> void:
	_time += delta
	var target_b := 1.0 if _awakened else (0.35 + 0.12 * sin(_time * 1.6))
	_cinematic_bloom = lerpf(_cinematic_bloom, target_b, minf(1.0, delta * 2.2))

	if _flower_pivot != null:
		var sxz := 0.88 + _cinematic_bloom * 0.34
		var sy := 0.92 + _cinematic_bloom * 0.18
		_flower_pivot.scale = Vector3(sxz, sy, sxz)
		_flower_pivot.rotation.y = sin(_time * 0.55) * 0.16

	if _core_orb != null:
		_core_orb.position.y = 1.55 + sin(_time * 2.2) * 0.14
	if _halo_ring != null:
		_halo_ring.rotation.x = _time * 0.75
		_halo_ring.rotation.y = _time * 1.15
		_halo_ring.scale = Vector3.ONE * (0.95 + _cinematic_bloom * 0.35)
	if _light != null:
		_light.light_energy = 1.05 + _cinematic_bloom * 1.05 + sin(_time * 2.6) * 0.14
	if _golden_halo != null:
		_golden_halo.set_intensity(0.68 + _cinematic_bloom * 0.65)
		_golden_halo.set_radius_scale(0.88 + _cinematic_bloom * 0.38)

	if _player_inside and not _awakened:
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("move_up"):
			_request_unlock_cinematic()


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = true
	if not _awakened and body.has_method("set_custom_interact_prompt"):
		var touch := DisplayServer.is_touchscreen_available()
		body.call("set_custom_interact_prompt", "Tap Grab to Touch Ancient Blossom" if touch else "Press [E] or [↑] to Touch the Luminous Ancient Flower")


func _on_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = false
	_clear_prompt()


func _clear_prompt() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0].has_method("set_custom_interact_prompt"):
		players[0].call("set_custom_interact_prompt", "")
