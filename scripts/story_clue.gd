extends Area3D
## Mandatory Major Story Clue in Sunken Grotto ("The Cracked Starlight Locket").
## Reveals why Lumi awakened in the Forest of Forgotten Souls and unseals the
## Memory Blossom at the summit of Heart of the Forgotten.

@export var clue_title: String = "The Cracked Starlight Locket"
@export var clue_text: String = "Inside the locket rests a faded constellation and a whispered name... Lumi did not wander here by chance. Beyond the spire lies the veil to the waking world."

var _collected: bool = false
var _time: float = 0.0
var _relic: Node3D
var _light: OmniLight3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_build_visual()
	if GameState.story_clue_found:
		_collected = true
		if _light != null:
			_light.light_energy = 0.65


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.0
	cs.shape = sp
	cs.position = Vector3(0.0, 1.2, 0.0)
	add_child(cs)

	# Ancient mossy stone stele
	var stele := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.15, 2.1, 0.55)
	stele.mesh = bm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.16, 0.30, 0.32)
	smat.metallic = 0.0
	smat.roughness = 0.88
	smat.metallic_specular = 0.08
	stele.material_override = smat
	stele.position = Vector3(0.0, 1.0, -0.35)
	add_child(stele)

	# Floating starlight locket relic
	_relic = Node3D.new()
	_relic.position = Vector3(0.0, 1.55, 0.25)
	add_child(_relic)

	var core := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.42
	sph.height = 0.62
	core.mesh = sph
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.85, 0.96, 1.0)
	cmat.emission_enabled = true
	cmat.emission = Color(0.62, 0.95, 1.0)
	cmat.emission_energy_multiplier = 3.2
	core.material_override = cmat
	_relic.add_child(core)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.76
	ring.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.92, 0.64)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.88, 0.52)
	rmat.emission_energy_multiplier = 2.4
	ring.material_override = rmat
	_relic.add_child(ring)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.68, 0.96, 1.0)
	_light.light_energy = 2.1
	_light.omni_range = 9.0
	_light.position = Vector3(0.0, 1.6, 0.9)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if _relic != null:
		_relic.position.y = 1.55 + sin(_time * 2.0) * 0.18
		_relic.rotation.y += delta * (0.5 if _collected else 1.35)


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	AudioManager.play_sfx("unlock", -1.0, 0.95)
	GameState.discover_story_clue(clue_title, clue_text)
