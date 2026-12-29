extends Area3D
## Forest Resonance Crystal — environmental puzzle trigger.
## Activates when Lumi approaches and interacts (E), touches it, or pulses Spiritual Light Burst.
## Supports optional timed decay for timed environmental puzzles.

signal state_changed(crystal: Node3D, is_active: bool)

@export var puzzle_id: String = "puzzle_1"
@export var crystal_color: Color = Color(0.38, 0.96, 0.94)
@export var require_light_burst: bool = false
@export var timed_duration: float = 0.0 # 0 = stays lit permanently once activated
@export var whisper_on_activate: String = ""

const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

var is_active: bool = false
var _timer: float = 0.0
var _time: float = 0.0
var _crystal_mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _shader_mat: ShaderMaterial
var _light: OmniLight3D
var _ring: MeshInstance3D
var _player_inside: bool = false


func _ready() -> void:
	add_to_group("resonance_crystals")
	add_to_group("puzzle_" + puzzle_id)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_visual()
	if GameState.is_puzzle_solved(puzzle_id):
		is_active = true
		_apply_visual()


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.45
	cs.shape = sp
	cs.position = Vector3(0.0, 0.8, 0.0)
	add_child(cs)

	# Pedestal base
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.34
	cyl.bottom_radius = 0.48
	cyl.height = 0.35
	cyl.radial_segments = 8
	base.mesh = cyl
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.14, 0.28, 0.24)
	base_mat.roughness = 0.72
	base.material_override = base_mat
	base.position = Vector3(0.0, 0.16, 0.0)
	add_child(base)

	# Crystal prism (glass optical refraction + golden Fresnel reflections)
	_crystal_mesh = MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.55, 1.15, 0.55)
	_crystal_mesh.mesh = prism
	_crystal_mesh.position = Vector3(0.0, 0.95, 0.0)
	if ResourceLoader.exists(GLASS_SHADER_PATH):
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = load(GLASS_SHADER_PATH)
		_shader_mat.set_shader_parameter("body_tint", Color(0.38, 0.78, 0.84))
		_shader_mat.set_shader_parameter("transmission_color", crystal_color)
		_shader_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.56))
		_shader_mat.set_shader_parameter("refraction_strength", 0.032)
		_shader_mat.set_shader_parameter("fresnel_strength", 1.10)
		_shader_mat.set_shader_parameter("iridescence_strength", 0.65)
		_shader_mat.set_shader_parameter("core_glow_energy", 0.42)
		_shader_mat.set_shader_parameter("base_alpha", 0.86)
		_shader_mat.set_shader_parameter("roughness_val", 0.04)
		_shader_mat.set_shader_parameter("gold_fresnel_mix", 0.48)
		_shader_mat.set_shader_parameter("sunbeam_sparkle_strength", 0.45)
		_crystal_mesh.material_override = _shader_mat
	else:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.24, 0.46, 0.50, 0.92)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.roughness = 0.14
		_mat.metallic = 0.15
		_mat.emission_enabled = true
		_mat.emission = crystal_color
		_mat.emission_energy_multiplier = 0.35
		_crystal_mesh.material_override = _mat
	add_child(_crystal_mesh)

	# Orbiting resonance halo
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.48
	tm.outer_radius = 0.56
	tm.rings = 16
	tm.ring_segments = 8
	_ring.mesh = tm
	_ring.position = Vector3(0.0, 0.95, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = crystal_color
	rmat.emission_enabled = true
	rmat.emission = crystal_color
	rmat.emission_energy_multiplier = 1.8
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = rmat
	_ring.visible = false
	add_child(_ring)

	_light = OmniLight3D.new()
	_light.light_color = crystal_color
	_light.light_energy = 0.35
	_light.omni_range = 5.5
	_light.position = Vector3(0.0, 1.0, 0.6)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if _crystal_mesh != null:
		_crystal_mesh.position.y = 0.95 + sin(_time * (3.2 if is_active else 1.6)) * 0.10
		_crystal_mesh.rotation.y += delta * (1.8 if is_active else 0.45)
	if _ring != null and _ring.visible:
		_ring.rotation.x = _time * 1.4
		_ring.rotation.y = _time * 2.1

	if is_active and timed_duration > 0.0 and not GameState.is_puzzle_solved(puzzle_id):
		_timer -= delta
		if _light != null:
			var frac := clampf(_timer / timed_duration, 0.0, 1.0)
			_light.light_energy = 1.65 * (0.35 + 0.65 * frac)
		if _timer <= 0.0:
			is_active = false
			_apply_visual()
			state_changed.emit(self, false)
			_notify_puzzle_listeners()

	if _player_inside and not is_active and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("move_up")):
		if not require_light_burst or GameState.has_ability("light_burst"):
			var players := get_tree().get_nodes_in_group("player")
			if players.size() > 0 and players[0].has_method("consume_mechanism_energy"):
				players[0].call("consume_mechanism_energy", 8.0)
			activate()


func activate() -> void:
	if is_active and timed_duration <= 0.0:
		return
	var was_active := is_active
	is_active = true
	_timer = timed_duration
	_apply_visual()
	if not was_active:
		AudioManager.play_sfx("sanctuary", -4.5, 1.28)
		if not whisper_on_activate.is_empty():
			GameState.lore_whisper.emit(whisper_on_activate)
		state_changed.emit(self, true)
	_notify_puzzle_listeners()


func on_light_burst_hit() -> void:
	activate()


func _notify_puzzle_listeners() -> void:
	var listeners := get_tree().get_nodes_in_group("puzzle_listener_" + puzzle_id)
	if listeners.is_empty():
		var members := get_tree().get_nodes_in_group("puzzle_" + puzzle_id)
		var all_active := not members.is_empty()
		for m in members:
			if is_instance_valid(m) and not bool(m.get("is_active")):
				all_active = false
				break
		if all_active:
			GameState.mark_puzzle_solved(puzzle_id, "Hanging Root Chime" if puzzle_id == "puzzle_5" else puzzle_id)
		return
	for node in listeners:
		if is_instance_valid(node) and node.has_method("evaluate_puzzle"):
			node.call("evaluate_puzzle")


func _apply_visual() -> void:
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("body_tint", crystal_color.lerp(Color(1.0, 0.96, 0.85), 0.28) if is_active else Color(0.38, 0.78, 0.84))
		_shader_mat.set_shader_parameter("core_glow_energy", 1.85 if is_active else 0.42)
		_shader_mat.set_shader_parameter("fresnel_strength", 1.45 if is_active else 1.05)
	if _mat != null:
		_mat.albedo_color = crystal_color if is_active else Color(0.24, 0.46, 0.50, 0.92)
		_mat.emission_energy_multiplier = 2.6 if is_active else 0.35
	if _light != null:
		_light.light_energy = 1.75 if is_active else 0.35
	if _ring != null:
		_ring.visible = is_active


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = true
	if not require_light_burst:
		activate()
	elif not is_active:
		if GameState.has_ability("light_burst"):
			GameState.lore_whisper.emit("Pulse Spiritual Light Burst (X / Shift) or press E to awaken this crystal.")
		else:
			GameState.lore_whisper.emit("This dormant crystal resonates with Spiritual Light.")


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
