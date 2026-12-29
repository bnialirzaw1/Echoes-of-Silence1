extends Area3D
## Sanctuary Checkpoint — glows softly, heals Lumi, auto-saves progress, and allows resting.

@export var sanctuary_id: int = 1
@export var sanctuary_name: String = "Whispering Glade Sanctuary"

var _activated: bool = false
var _light: OmniLight3D
var _crystal: Node3D
var _particles: GPUParticles3D
var _golden_halo: GoldenHalo3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group("sanctuaries")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_light = get_node_or_null("SanctuaryLight")
	_crystal = get_node_or_null("LotusVisual")
	_particles = get_node_or_null("SanctuaryParticles")
	if _light != null:
		_light.light_cull_mask = 1

	var ch := 2 if (GameState.active_chapter == 2 or sanctuary_id >= 200) else 1
	_golden_halo = GoldenHalo3D.new()
	_golden_halo.name = "MultilayeredGoldenHalo"
	_golden_halo.position = Vector3(0.0, 1.15, -0.26)
	add_child(_golden_halo)
	_golden_halo.setup(EnvironmentConfig.get_halo_config(ch, "sanctuary"))

	_calibrate_lotus_materials()

	if sanctuary_id in GameState.activated_sanctuaries or sanctuary_id in GameState.ch2_activated_sanctuaries:
		_activated = true
	_apply_visual_state()


func _calibrate_lotus_materials() -> void:
	if _crystal == null:
		return
	_calibrate_lotus_recursive(_crystal)


func _calibrate_lotus_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if dup.emission_enabled:
						dup.emission_energy_multiplier = minf(dup.emission_energy_multiplier, 0.85)
					dup.albedo_color = Color(
						minf(dup.albedo_color.r, 0.88),
						minf(dup.albedo_color.g, 0.92),
						minf(dup.albedo_color.b, 0.90),
						dup.albedo_color.a
					)
					dup.roughness = maxf(dup.roughness, 0.42)
					mi.set_surface_override_material(s, dup)
	for child in node.get_children():
		_calibrate_lotus_recursive(child)


func _process(delta: float) -> void:
	_time += delta
	if _crystal != null:
		_crystal.rotation.y += delta * (0.8 if _activated else 0.25)
	if _light != null:
		var base := 0.40 if _activated else 0.20
		_light.light_energy = base + sin(_time * 2.6) * 0.06


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if body.has_method("set_nearby_sanctuary"):
		body.set_nearby_sanctuary(self)
	var cur_last_id := GameState.ch2_last_sanctuary_id if (GameState.active_chapter == 2 or sanctuary_id >= 200) else GameState.last_sanctuary_id
	if not _activated or cur_last_id != sanctuary_id:
		_activated = true
		_apply_visual_state()
		AudioManager.play_sfx("sanctuary", -3.0)
		GameState.activate_sanctuary(sanctuary_id, sanctuary_name, global_position)
	else:
		# Still gently restore health & energy when passing an active sanctuary
		GameState.set_health(GameState.max_health)
		GameState.set_energy(GameState.max_energy)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("set_nearby_sanctuary"):
		body.set_nearby_sanctuary(null)


func _apply_visual_state() -> void:
	var is_ch2 := (GameState.active_chapter == 2 or sanctuary_id >= 200)
	if _light != null:
		if is_ch2:
			_light.light_color = EnvironmentConfig.CH2_PALE_MOONLIGHT if _activated else EnvironmentConfig.CH2_LAVENDER_MIST
		else:
			_light.light_color = EnvironmentConfig.CH1_SOFT_TURQUOISE if _activated else EnvironmentConfig.CH1_ATMOSPHERIC_TEAL
		_light.light_energy = 0.40 if _activated else 0.20
		_light.omni_range = 7.6 if _activated else 5.8
	if _golden_halo != null:
		_golden_halo.set_intensity(0.56 if _activated else 0.36)
		_golden_halo.set_radius_scale(1.08 if _activated else 0.88)
	if _particles != null:
		_particles.emitting = _activated
