extends Area3D
## Floating iridescent spirit relic that unlocks a new movement or light ability.

@export var ability_id: String = "double_jump"
@export var ability_title: String = "Glass Wings"
@export var ability_desc: String = "Press Jump in mid-air to unfurl your crystalline wings."

var _crystal: MeshInstance3D
var _light: OmniLight3D
var _collected: bool = false
var _time: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_build_visual()
	if GameState.has_ability(ability_id):
		_collected = true
		visible = false


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.25
	cs.shape = sp
	add_child(cs)

	_crystal = MeshInstance3D.new()
	var oct := PrismMesh.new()
	oct.size = Vector3(0.65, 1.05, 0.65)
	_crystal.mesh = oct
	var mat := ShaderMaterial.new()
	if ResourceLoader.exists("res://assets/shaders/iridescent_wing.gdshader"):
		mat.shader = load("res://assets/shaders/iridescent_wing.gdshader")
	mat.set_shader_parameter("shimmer_boost", 2.2)
	mat.set_shader_parameter("base_alpha", 0.78)
	_crystal.material_override = mat
	add_child(_crystal)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.68, 0.96, 1.0)
	_light.light_energy = 1.8
	_light.omni_range = 6.5
	add_child(_light)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	_crystal.position.y = sin(_time * 2.8) * 0.22
	_crystal.rotation.y += delta * 1.4
	_light.light_energy = 1.6 + sin(_time * 3.5) * 0.35


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	visible = false
	AudioManager.play_sfx("unlock", -2.0)
	GameState.unlock_ability(ability_id, ability_title, ability_desc)
