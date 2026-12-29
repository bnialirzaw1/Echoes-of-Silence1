extends Area3D
## Poisonous Thorns hazard (Region 05 — The Hanging Root Valley).
## Clearly readable dark-crimson & deep-violet twisted thorn clusters with
## bioluminescent toxic tips and subtle miasma motes that damage Lumi on contact.

@export var thorn_width: float = 2.4
@export var thorn_count: int = 7
@export var damage: int = 1
@export var damage_cooldown: float = 0.85

var _cooldown_timer: float = 0.0
var _overlapping_player: Node3D = null
var _tip_mat: StandardMaterial3D
var _time: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3
	add_to_group("hazards")
	_build_thorns()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _build_thorns() -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(0.8, thorn_width * 0.86), 0.68, 1.35)
	cs.shape = box
	cs.position = Vector3(0.0, 0.34, 0.0)
	add_child(cs)

	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.16, 0.05, 0.14)
	base_mat.roughness = 0.58
	base_mat.emission_enabled = true
	base_mat.emission = Color(0.32, 0.06, 0.22)
	base_mat.emission_energy_multiplier = 0.45

	_tip_mat = StandardMaterial3D.new()
	_tip_mat.albedo_color = Color(0.76, 0.14, 0.38)
	_tip_mat.roughness = 0.32
	_tip_mat.emission_enabled = true
	_tip_mat.emission = Color(0.86, 0.16, 0.48)
	_tip_mat.emission_energy_multiplier = 1.95

	# Twisted bramble vine runner along the base
	var runner := MeshInstance3D.new()
	runner.name = "ThornBase"
	var rm := CylinderMesh.new()
	rm.top_radius = 0.12
	rm.bottom_radius = 0.14
	rm.height = thorn_width
	rm.radial_segments = 7
	runner.mesh = rm
	runner.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	runner.position = Vector3(0.0, 0.08, 0.0)
	runner.material_override = base_mat
	add_child(runner)

	# Sculpted cluster of angled dark-crimson/violet thorn spikes with glowing tips
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 41.0 + global_position.y * 89.0)) + 17

	var count := maxi(3, thorn_count)
	for i in range(count):
		var t := (float(i) / float(count - 1)) - 0.5 if count > 1 else 0.0
		var x_pos := t * (thorn_width * 0.88)
		var h := rng.randf_range(0.56, 0.92)
		var tilt_z := rng.randf_range(-0.34, 0.34)
		var z_off := rng.randf_range(-0.24, 0.24)

		var spike_root := Node3D.new()
		spike_root.position = Vector3(x_pos, 0.06, z_off)
		spike_root.rotation.z = tilt_z
		add_child(spike_root)

		var body_mi := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.025
		cone.bottom_radius = rng.randf_range(0.09, 0.13)
		cone.height = h
		cone.radial_segments = 6
		body_mi.mesh = cone
		body_mi.material_override = base_mat
		body_mi.position = Vector3(0.0, h * 0.5, 0.0)
		spike_root.add_child(body_mi)

		var tip_mi := MeshInstance3D.new()
		var tip_cone := CylinderMesh.new()
		tip_cone.top_radius = 0.005
		tip_cone.bottom_radius = 0.048
		tip_cone.height = h * 0.38
		tip_cone.radial_segments = 6
		tip_mi.mesh = tip_cone
		tip_mi.material_override = _tip_mat
		tip_mi.position = Vector3(0.0, h * 0.84, 0.0)
		spike_root.add_child(tip_mi)

	# Subtle floating toxic violet-crimson spore motes
	var spores := GPUParticles3D.new()
	spores.name = "PoisonSpores"
	spores.amount = 10
	spores.lifetime = 1.6
	spores.position = Vector3(0.0, 0.55, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(thorn_width * 0.42, 0.22, 0.28)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.18
	pm.initial_velocity_max = 0.48
	pm.gravity = Vector3(0.0, 0.08, 0.0)
	pm.scale_min = 0.025
	pm.scale_max = 0.06
	pm.color = Color(0.86, 0.22, 0.58, 0.78)
	spores.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	sm.radial_segments = 5
	sm.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.92, 0.28, 0.62, 0.8)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = Color(0.88, 0.20, 0.54)
	smat.emission_energy_multiplier = 2.0
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	spores.draw_pass_1 = sm
	add_child(spores)


func _process(delta: float) -> void:
	_time += delta
	if _tip_mat != null:
		_tip_mat.emission_energy_multiplier = 1.75 + sin(_time * 3.4) * 0.35

	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

	if _overlapping_player != null and is_instance_valid(_overlapping_player) and _cooldown_timer <= 0.0:
		if _overlapping_player.has_method("take_damage"):
			_overlapping_player.call("take_damage", damage, global_position)
			_cooldown_timer = damage_cooldown


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_overlapping_player = body
		if _cooldown_timer <= 0.0 and body.has_method("take_damage"):
			body.call("take_damage", damage, global_position)
			_cooldown_timer = damage_cooldown


func _on_body_exited(body: Node3D) -> void:
	if body == _overlapping_player:
		_overlapping_player = null
