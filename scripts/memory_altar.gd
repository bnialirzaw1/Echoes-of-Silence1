extends Area3D
## Memory Blossom Altar at the summit of Heart of the Forgotten — completes Chapter 01.

var _triggered: bool = false
var _time: float = 0.0
var _blossom: Node3D
var _light: OmniLight3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_build_altar()


func _build_altar() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.4
	cs.shape = sp
	cs.position = Vector3(0.0, 1.4, 0.0)
	add_child(cs)

	_blossom = Node3D.new()
	_blossom.position = Vector3(0.0, 1.8, 0.0)
	add_child(_blossom)

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.96, 0.82)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.85, 0.98, 1.0)
	core_mat.emission_energy_multiplier = 3.2

	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.65
	sm.height = 1.3
	core.mesh = sm
	core.material_override = core_mat
	_blossom.add_child(core)

	var ring_mat := ShaderMaterial.new()
	if ResourceLoader.exists("res://assets/shaders/iridescent_wing.gdshader"):
		ring_mat.shader = load("res://assets/shaders/iridescent_wing.gdshader")
	ring_mat.set_shader_parameter("shimmer_boost", 2.5)
	ring_mat.set_shader_parameter("base_alpha", 0.72)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.15
	tm.outer_radius = 1.38
	ring.mesh = tm
	ring.material_override = ring_mat
	_blossom.add_child(ring)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.75, 0.98, 1.0)
	_light.light_energy = 2.2
	_light.omni_range = 12.0
	_light.position = Vector3(0.0, 2.0, 1.0)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if _blossom != null:
		_blossom.rotation.y += delta * 0.9
		_blossom.position.y = 1.8 + sin(_time * 2.0) * 0.25


func _on_body_entered(body: Node3D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	if not GameState.story_clue_found:
		GameState.lore_whisper.emit("The Memory Blossom slumbers... Seek the Cracked Starlight Locket in the Sunken Grotto below.")
		return
	_triggered = true
	AudioManager.play_sfx("unlock", -1.0)
	GameState.ending_cinematic_requested.emit()
