extends Area3D
## Optional Emotional Memory Fragment — floating iridescent spirit teardrop
## that reveals a poignant forgotten memory of Lumi when collected.

@export var memory_id: String = "mem_1"
@export var memory_title: String = "Mother's Warm Embrace"
@export var memory_text: String = "A warm memory beneath the silver spray: Lumi's mother holds her close and fastens the golden locket."
@export var vignette_lines: PackedStringArray = PackedStringArray()
@export var vignette_image_path: String = ""

var _collected: bool = false
var _time: float = 0.0
var _orb: Node3D
var _light: OmniLight3D
var _golden_halo: GoldenHalo3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_build_visual()
	if GameState.has_memory(memory_id):
		_collected = true
		if GameState.active_chapter == 2:
			_apply_collected_champagne_remnant()
		else:
			visible = false


func _apply_collected_champagne_remnant() -> void:
	# Section 07: Collected memories retain a gentle warm champagne glow (#FFF2BF / #F7E2A8)
	if _orb != null:
		for c in _orb.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = false
	if _golden_halo != null:
		_golden_halo.set_accent(Color(1.0, 0.95, 0.80), 0.42)
		_golden_halo.set_intensity(0.68)
		_golden_halo.set_radius_scale(0.85)
	if _light != null:
		_light.light_color = Color(1.0, 0.94, 0.78)
		_light.light_energy = 0.82
		_light.omni_range = 8.0


func _build_visual() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.35
	cs.shape = sp
	cs.position = Vector3(0.0, 0.9, 0.0)
	add_child(cs)

	_orb = Node3D.new()
	_orb.position = Vector3(0.0, 1.0, 0.0)
	add_child(_orb)

	var is_ch2 := GameState.active_chapter == 2
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.85
	core.mesh = sm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.96, 0.84, 0.94) if is_ch2 else Color(1.0, 0.984, 0.910, 0.94)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.94, 0.76) if is_ch2 else Color(1.0, 0.92, 0.68)
	cmat.emission_energy_multiplier = 2.4
	core.material_override = cmat
	_orb.add_child(core)

	var halo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.56
	tm.outer_radius = 0.64
	halo.mesh = tm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1.0, 0.94, 0.76, 0.82) if is_ch2 else Color(0.75, 0.96, 1.0, 0.8)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.emission_enabled = true
	hmat.emission = Color(1.0, 0.92, 0.72) if is_ch2 else Color(0.65, 0.95, 1.0)
	hmat.emission_energy_multiplier = 2.0
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.material_override = hmat
	_orb.add_child(halo)

	# Section 06/07: 5-layer Multilayered Golden/Champagne Halo around every Memory Fragment
	_golden_halo = GoldenHalo3D.new()
	_golden_halo.name = "MultilayeredGoldenHalo"
	_golden_halo.position = Vector3(0.0, 0.0, 0.08)
	_orb.add_child(_golden_halo)
	_golden_halo.setup({
		"base_radius": 1.56 if is_ch2 else 1.48,
		"base_intensity": 1.08 if is_ch2 else 1.05,
		"enable_env_light": true,
		"env_light_energy": 1.65 if is_ch2 else 1.55,
		"env_light_range": 13.0 if is_ch2 else 12.5,
		"env_light_attenuation": 1.55,
		"env_light_offset": Vector3(0.0, 0.0, 0.72),
		"pulse_speed": 1.25 if is_ch2 else 1.35,
		"accent_tint": Color(1.0, 0.94, 0.76) if is_ch2 else Color(1.0, 0.82, 0.40),
		"accent_mix": 0.36 if is_ch2 else 0.0,
	})

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.94, 0.76) if is_ch2 else Color(1.0, 0.90, 0.68)
	_light.light_energy = 0.72 if is_ch2 else 0.65
	_light.omni_range = 8.0 if is_ch2 else 7.5
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 1.0, 0.6)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if _collected:
		if GameState.active_chapter == 2 and _orb != null:
			_orb.position.y = 1.0 + sin(_time * 1.4) * 0.14
		return
	if _orb != null:
		_orb.position.y = 1.0 + sin(_time * 2.2) * 0.22
		_orb.rotation.y += delta * 1.15
	if _light != null:
		_light.light_energy = 0.55 + sin(_time * 3.0) * 0.16


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	if GameState.active_chapter == 2:
		_apply_collected_champagne_remnant()
	else:
		visible = false
	AudioManager.play_sfx("unlock", -1.5, 1.12)
	GameState.collect_memory(memory_id, memory_title, memory_text)
	if vignette_lines.size() > 0:
		GameState.memory_vignette_requested.emit(memory_id, memory_title, Array(vignette_lines), vignette_image_path)
