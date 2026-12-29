extends StaticBody3D
## Translucent Crystal Exit Gate for Region 06.
## Displays 3 embedded ancient rune seals showing activation progress, and
## smoothly dissolves/retracts into the cave floor once all runes are lit.

const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var puzzle_id: String = "puzzle_6"
@export var gate_height: float = 6.2

var _is_open: bool = false
var _closed_y: float = 0.0
var _open_progress: float = 0.0
var _collider: CollisionShape3D
var _visual: Node3D
var _seal_mats: Array[StandardMaterial3D] = []
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("crystal_puzzle_" + puzzle_id)
	add_to_group("crystal_exit_gates")
	_closed_y = position.y
	_build_visual()
	if GameState.is_puzzle_solved(puzzle_id):
		_is_open = true
		_open_progress = 1.0
		_apply_open_state(true)


func _build_visual() -> void:
	_collider = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, gate_height, 2.8)
	_collider.shape = box
	_collider.position = Vector3(0.0, gate_height * 0.5, 0.0)
	add_child(_collider)

	_visual = Node3D.new()
	_visual.name = "CrystalBarrierVisual"
	add_child(_visual)

	var glass_mat: Material
	if ResourceLoader.exists(GLASS_SHADER_PATH):
		var sm := ShaderMaterial.new()
		sm.shader = load(GLASS_SHADER_PATH)
		sm.set_shader_parameter("body_tint", Color(0.68, 0.58, 0.98))
		sm.set_shader_parameter("transmission_color", Color(0.36, 0.92, 0.98))
		sm.set_shader_parameter("refraction_strength", 0.036)
		sm.set_shader_parameter("fresnel_strength", 1.2)
		sm.set_shader_parameter("iridescence_strength", 0.78)
		sm.set_shader_parameter("core_glow_energy", 1.05)
		sm.set_shader_parameter("base_alpha", 0.86)
		glass_mat = sm
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.62, 0.58, 0.96, 0.85)
		fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fallback.emission_enabled = true
		fallback.emission = Color(0.45, 0.85, 0.98)
		glass_mat = fallback

	# Interlocking translucent crystal barrier spires
	for i in range(5):
		var spire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08 + float(i % 2) * 0.05
		cm.bottom_radius = 0.28 + float((i + 1) % 2) * 0.07
		cm.height = gate_height * (0.86 + float(i % 3) * 0.08)
		cm.radial_segments = 6
		spire.mesh = cm
		spire.material_override = glass_mat
		var ox := (float(i) - 2.0) * 0.22
		var oz := sin(float(i) * 1.8) * 0.42
		spire.position = Vector3(ox, cm.height * 0.5, oz)
		spire.rotation_degrees = Vector3(sin(float(i) * 2.1) * 5.0, float(i) * 32.0, cos(float(i) * 1.6) * 4.5)
		_visual.add_child(spire)

	# 3 embedded rune seal medallions showing lit progress (0..3)
	_seal_mats.clear()
	for j in range(3):
		var seal := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.30
		tm.outer_radius = 0.40
		tm.rings = 16
		tm.ring_segments = 8
		seal.mesh = tm
		seal.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		seal.position = Vector3(0.0, 1.5 + float(j) * 1.65, 0.55)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.32, 0.26, 0.52)
		smat.emission_enabled = true
		smat.emission = Color(0.48, 0.40, 0.78)
		smat.emission_energy_multiplier = 0.65
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		seal.material_override = smat
		_visual.add_child(seal)
		_seal_mats.append(smat)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.68, 0.62, 1.0)
	_light.light_energy = 1.2
	_light.omni_range = 8.5
	_light.omni_attenuation = 1.4
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, gate_height * 0.5, 1.0)
	add_child(_light)


func set_lit_rune_count(lit_count: int) -> void:
	for i in range(_seal_mats.size()):
		var active := i < lit_count
		var smat: StandardMaterial3D = _seal_mats[i]
		smat.albedo_color = Color(0.55, 1.0, 0.98) if active else Color(0.32, 0.26, 0.52)
		smat.emission = Color(0.38, 0.98, 0.96) if active else Color(0.48, 0.40, 0.78)
		smat.emission_energy_multiplier = 2.8 if active else 0.65


func open_gate() -> void:
	if _is_open:
		return
	_is_open = true
	set_lit_rune_count(3)
	if _collider != null:
		_collider.set_deferred("disabled", true)
	AudioManager.play_sfx("unlock", -2.0, 1.06)


func _apply_open_state(instant: bool) -> void:
	if _collider != null:
		_collider.disabled = _is_open
	if instant and _is_open:
		position.y = _closed_y - gate_height - 1.0
		visible = false


func _process(delta: float) -> void:
	if _is_open and _open_progress < 1.0:
		_open_progress = minf(1.0, _open_progress + delta * 0.72)
		var ease_t := _open_progress * _open_progress * (3.0 - 2.0 * _open_progress)
		position.y = lerpf(_closed_y, _closed_y - gate_height - 1.0, ease_t)
		if _light != null:
			_light.light_energy = lerpf(2.2, 0.0, ease_t)
		if _open_progress >= 1.0:
			visible = false
