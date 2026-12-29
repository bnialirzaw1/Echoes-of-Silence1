extends Node3D
## Ancient Crystal Symbol / Rune (Region 06).
## Illuminates and chimes when struck by a redirected beam of spiritual light.

@export var puzzle_id: String = "puzzle_6"
@export var rune_index: int = 0
@export var hit_radius: float = 1.45

var is_lit: bool = false
var _time: float = 0.0
var _outer_ring: MeshInstance3D
var _inner_glyph: Node3D
var _ring_mat: StandardMaterial3D
var _glyph_mat: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("crystal_puzzle_" + puzzle_id)
	add_to_group("ancient_crystal_runes")
	_build_visual()
	if GameState.is_puzzle_solved(puzzle_id):
		is_lit = true
	_apply_visual()


func get_center_world_pos() -> Vector3:
	return global_position


func set_lit(active: bool) -> void:
	if is_lit == active:
		return
	is_lit = active
	_apply_visual()
	if is_lit:
		AudioManager.play_sfx("sanctuary", -4.5, 1.15 + float(rune_index) * 0.14)


func _build_visual() -> void:
	# Outer stone-and-crystal halo ring
	_outer_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72
	tm.outer_radius = 0.86
	tm.rings = 24
	tm.ring_segments = 10
	_outer_ring.mesh = tm
	_outer_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(0.26, 0.22, 0.42, 0.88)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(0.48, 0.42, 0.78)
	_ring_mat.emission_energy_multiplier = 0.55
	_outer_ring.material_override = _ring_mat
	add_child(_outer_ring)

	# Inner geometric ancient symbol (crystalline star/diamond sigil)
	_inner_glyph = Node3D.new()
	add_child(_inner_glyph)

	_glyph_mat = StandardMaterial3D.new()
	_glyph_mat.albedo_color = Color(0.45, 0.42, 0.72, 0.85)
	_glyph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glyph_mat.emission_enabled = true
	_glyph_mat.emission = Color(0.54, 0.46, 0.88)
	_glyph_mat.emission_energy_multiplier = 0.65
	_glyph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var bar_count := 3 + (rune_index % 2)
	for i in range(bar_count):
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 1.12, 0.08)
		bar.mesh = bm
		bar.rotation.z = float(i) * (PI / float(bar_count))
		bar.material_override = _glyph_mat
		_inner_glyph.add_child(bar)

	var core_gem := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.24
	gm.height = 0.48
	gm.radial_segments = 10
	gm.rings = 6
	core_gem.mesh = gm
	core_gem.material_override = _glyph_mat
	_inner_glyph.add_child(core_gem)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.56, 0.48, 0.92)
	_light.light_energy = 0.45
	_light.omni_range = 6.5
	_light.omni_attenuation = 1.4
	_light.light_cull_mask = 1
	_light.position = Vector3(0.0, 0.0, 0.8)
	add_child(_light)


func _apply_visual() -> void:
	if _ring_mat != null:
		_ring_mat.albedo_color = Color(0.55, 0.98, 0.98, 0.96) if is_lit else Color(0.26, 0.22, 0.42, 0.88)
		_ring_mat.emission = Color(0.38, 0.98, 0.96) if is_lit else Color(0.48, 0.42, 0.78)
		_ring_mat.emission_energy_multiplier = 2.65 if is_lit else 0.55
	if _glyph_mat != null:
		_glyph_mat.albedo_color = Color(0.95, 0.98, 0.78, 0.98) if is_lit else Color(0.45, 0.42, 0.72, 0.85)
		_glyph_mat.emission = Color(0.75, 1.0, 0.92) if is_lit else Color(0.54, 0.46, 0.88)
		_glyph_mat.emission_energy_multiplier = 3.2 if is_lit else 0.65
	if _light != null:
		_light.light_color = Color(0.46, 0.98, 0.96) if is_lit else Color(0.56, 0.48, 0.92)
		_light.light_energy = 1.95 if is_lit else 0.45


func _process(delta: float) -> void:
	_time += delta
	if _inner_glyph != null:
		_inner_glyph.rotation.z += delta * (1.35 if is_lit else 0.22)
		var sc := (1.12 + sin(_time * 4.2) * 0.06) if is_lit else (0.95 + sin(_time * 1.6) * 0.03)
		_inner_glyph.scale = Vector3.ONE * sc
	if _outer_ring != null:
		_outer_ring.rotation.y = sin(_time * (2.0 if is_lit else 0.7)) * 0.14
