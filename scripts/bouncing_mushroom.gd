extends StaticBody3D
## Elastic, springy Bouncing Mushroom Platform (Region 03 — The Glowing Gardens).
## Launches Lumi upward with squash-and-stretch spring physics, bioluminescent pulse,
## and soft glowing spore/seed particle bursts.

const MUSHROOM_MODEL_PATH := "res://assets/models/giant_mushroom.glb"

@export var bounce_velocity: float = 13.8
@export var boost_hold_velocity: float = 15.6
@export var cap_tint: Color = Color(0.28, 0.96, 0.88)
@export var cap_scale: float = 1.0

var _visual_pivot: Node3D
var _gill_light: OmniLight3D
var _spore_particles: GPUParticles3D
var _cap_mats: Array[StandardMaterial3D] = []

var _squash_y: float = 1.0
var _squash_vel: float = 0.0
var _glow_pulse: float = 0.0
var _bounce_cooldown: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group("bouncing_mushrooms")
	_time = fposmod(global_position.x * 0.37 + global_position.y * 0.21, TAU)
	_build_mushroom()


func _build_mushroom() -> void:
	# Solid cap collision so Lumi can land reliably from any angle
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.48 * cap_scale
	cyl.height = 0.56
	col.shape = cyl
	col.position = Vector3(0.0, -0.18, 0.0)
	add_child(col)

	# Visual pivot anchored near stem base so squash-and-stretch compresses naturally
	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	_visual_pivot.position = Vector3(0.0, -1.55 * cap_scale, 0.0)
	add_child(_visual_pivot)

	if ResourceLoader.exists(MUSHROOM_MODEL_PATH):
		var scene: PackedScene = load(MUSHROOM_MODEL_PATH)
		if scene != null:
			var inst: Node3D = scene.instantiate() as Node3D
			if inst != null:
				inst.name = "MushroomMesh"
				inst.position = Vector3(0.0, -0.58 * cap_scale, 0.0)
				inst.scale = Vector3(0.76 * cap_scale, 0.52 * cap_scale, 0.76 * cap_scale)
				_visual_pivot.add_child(inst)
				_tint_mushroom_meshes(inst)

	# Luminous translucent elastic rim halo on the cap surface (visual affordance for bounce)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.05 * cap_scale
	torus.outer_radius = 1.32 * cap_scale
	torus.rings = 24
	torus.ring_segments = 10
	rim.mesh = torus
	rim.position = Vector3(0.0, 1.56 * cap_scale, 0.0)
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(cap_tint.r, cap_tint.g, cap_tint.b, 0.72)
	rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim_mat.emission_enabled = true
	rim_mat.emission = cap_tint
	rim_mat.emission_energy_multiplier = 1.55
	rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.material_override = rim_mat
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_pivot.add_child(rim)
	_cap_mats.append(rim_mat)

	# Soft bioluminescent gill light
	_gill_light = OmniLight3D.new()
	_gill_light.light_color = cap_tint
	_gill_light.light_energy = 0.85
	_gill_light.omni_range = 6.2
	_gill_light.omni_attenuation = 1.6
	_gill_light.light_cull_mask = 1
	_gill_light.position = Vector3(0.0, 0.15, 0.55)
	add_child(_gill_light)

	# Top bounce trigger Area3D (ensures instantaneous elastic response even on grazing landings)
	var area := Area3D.new()
	area.name = "BounceTrigger"
	var acs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.85 * cap_scale, 0.42, 2.2)
	acs.shape = box
	acs.position = Vector3(0.0, 0.24, 0.0)
	area.add_child(acs)
	area.body_entered.connect(_on_bounce_body_entered)
	add_child(area)

	# One-shot glowing spore/seed burst emitter
	_spore_particles = GPUParticles3D.new()
	_spore_particles.name = "SporeBurst"
	_spore_particles.amount = 26
	_spore_particles.lifetime = 1.35
	_spore_particles.one_shot = true
	_spore_particles.explosiveness = 0.88
	_spore_particles.emitting = false
	_spore_particles.position = Vector3(0.0, 0.18, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	pm.emission_ring_height = 0.15
	pm.emission_ring_radius = 1.15 * cap_scale
	pm.emission_ring_inner_radius = 0.35 * cap_scale
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 58.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 3.6
	pm.gravity = Vector3(0.0, -0.45, 0.0)
	pm.tangential_accel_min = -0.8
	pm.tangential_accel_max = 0.8
	pm.scale_min = 0.04
	pm.scale_max = 0.095
	pm.color = Color(cap_tint.r, cap_tint.g, cap_tint.b, 0.92)
	_spore_particles.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.48
	sm.height = 0.96
	sm.radial_segments = 6
	sm.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.88, 1.0, 0.96, 0.90)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = cap_tint.lerp(Color(0.92, 1.0, 0.72), 0.35)
	smat.emission_energy_multiplier = 2.4
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_spore_particles.draw_pass_1 = sm
	add_child(_spore_particles)


func _tint_mushroom_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.get_active_material(0)
			var dup := StandardMaterial3D.new()
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				dup.albedo_color = bm.albedo_color.lerp(cap_tint, 0.38)
				dup.roughness = 0.32
			else:
				dup.albedo_color = cap_tint.darkened(0.28)
				dup.roughness = 0.34
			dup.emission_enabled = true
			dup.emission = cap_tint
			dup.emission_energy_multiplier = 0.62
			mi.material_override = dup
			_cap_mats.append(dup)
		_tint_mushroom_meshes(child)


func on_player_landed(_impact: float, _pos: Vector3, _vel: Vector3) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0] is Node3D:
		_trigger_bounce(players[0] as Node3D)


func _on_bounce_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if body is CharacterBody3D and (body as CharacterBody3D).velocity.y <= 1.2:
		_trigger_bounce(body)


func _trigger_bounce(player: Node3D) -> void:
	if _bounce_cooldown > 0.0:
		return
	_bounce_cooldown = 0.18

	var target_vel := boost_hold_velocity if Input.is_action_pressed("jump") else bounce_velocity
	if player.has_method("apply_mushroom_bounce"):
		player.call("apply_mushroom_bounce", target_vel, global_position)
	elif player is CharacterBody3D:
		(player as CharacterBody3D).velocity.y = target_vel

	# Elastic squash-and-stretch impulse
	_squash_y = 0.66
	_squash_vel = 5.4
	_glow_pulse = 1.0

	if _spore_particles != null:
		_spore_particles.restart()
		_spore_particles.emitting = true

	AudioManager.play_sfx("mushroom_bounce", -3.0, randf_range(0.94, 1.08))


func _process(delta: float) -> void:
	_time += delta
	if _bounce_cooldown > 0.0:
		_bounce_cooldown = maxf(0.0, _bounce_cooldown - delta)

	# Second-order damped harmonic spring for organic squash-and-stretch
	var dt := minf(delta, 0.05)
	var force := (1.0 - _squash_y) * 165.0 - _squash_vel * 10.5
	_squash_vel += force * dt
	_squash_y = clampf(_squash_y + _squash_vel * dt, 0.56, 1.32)

	if _visual_pivot != null:
		var breathe := 1.0 + sin(_time * 1.9) * 0.018
		var sxz := (1.0 / sqrt(maxf(_squash_y, 0.45))) * breathe
		_visual_pivot.scale = Vector3(sxz, _squash_y * breathe, sxz)

	if _glow_pulse > 0.0:
		_glow_pulse = maxf(0.0, _glow_pulse - delta * 2.1)

	var idle_pulse := 0.90 + 0.10 * sin(_time * 2.2)
	if _gill_light != null:
		_gill_light.light_energy = 0.82 * idle_pulse + _glow_pulse * 1.65

	for idx in range(_cap_mats.size()):
		var m: StandardMaterial3D = _cap_mats[idx]
		var base_e := 1.45 if idx == _cap_mats.size() - 1 else 0.58
		m.emission_energy_multiplier = base_e * idle_pulse + _glow_pulse * 2.2
