extends StaticBody3D
## Ancient woven root barrier that retracts smoothly into the forest floor
## once its environmental puzzle crystals are resonating (or story clue is found).

@export var puzzle_id: String = "puzzle_1"
@export var puzzle_title: String = "Ancient Root Barrier"
@export var required_crystals: int = 2
@export var gate_height: float = 5.4
@export var requires_story_clue: bool = false

var _is_open: bool = false
var _closed_y: float = 0.0
var _open_progress: float = 0.0
var _collider: CollisionShape3D
var _visual: Node3D
var _glow_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("puzzle_listener_" + puzzle_id)
	_closed_y = position.y
	_build_visual()
	if (not requires_story_clue and GameState.is_puzzle_solved(puzzle_id)) or (requires_story_clue and GameState.story_clue_found):
		_is_open = true
		_open_progress = 1.0
		_apply_open_state(true)
	if requires_story_clue and not GameState.story_clue_unlocked.is_connected(_on_story_clue_found):
		GameState.story_clue_unlocked.connect(_on_story_clue_found)


func _build_visual() -> void:
	_collider = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.15, gate_height, 2.6)
	_collider.shape = box
	_collider.position = Vector3(0.0, gate_height * 0.5, 0.0)
	add_child(_collider)

	_visual = Node3D.new()
	_visual.name = "RootBarrierVisual"
	add_child(_visual)

	var bark_mat: Material = BarkMaterialHelper.create_root_material({
		"is_hero_tree": true,
		"albedo_tint": Color(0.68, 0.76, 0.64),
		"triplanar_scale": 0.36,
		"moss_amount": 0.64,
		"wetness": 0.56,
		"underside_cavity_ao": 0.52,
		"humidity_moss_boost": 0.48,
	})
	if bark_mat == null:
		var fb := StandardMaterial3D.new()
		fb.albedo_color = Color(0.14, 0.24, 0.18)
		fb.roughness = 0.84
		bark_mat = fb

	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(0.45, 0.94, 0.90)
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(0.35, 0.95, 0.92)
	_glow_mat.emission_energy_multiplier = 1.65

	# Intertwined organic gnarled root strands (curved multi-segment tapering roots + base flare)
	for i in range(5):
		var fi := float(i)
		var ox_base := (fi - 2.0) * 0.24
		var oz_base := sin(fi * 1.85) * 0.46
		var segs := 5
		var seg_h := gate_height / float(segs)
		for s in range(segs):
			var fs0 := float(s) / float(segs)
			var fs1 := float(s + 1) / float(segs)
			var y0 := fs0 * gate_height
			var y1 := fs1 * gate_height
			var p0 := Vector3(ox_base + sin(fs0 * PI * 2.0 + fi * 1.3) * 0.22, y0, oz_base + cos(fs0 * PI * 1.8 + fi) * 0.20)
			var p1 := Vector3(ox_base + sin(fs1 * PI * 2.0 + fi * 1.3) * 0.22, y1, oz_base + cos(fs1 * PI * 1.8 + fi) * 0.20)
			var mid := (p0 + p1) * 0.5
			var dv := p1 - p0
			var col := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.bottom_radius = lerpf(0.32, 0.12, fs0) * (0.85 + float(i % 2) * 0.22)
			cm.top_radius = lerpf(0.32, 0.12, fs1) * (0.85 + float(i % 2) * 0.22)
			cm.height = dv.length() + 0.14
			cm.radial_segments = 8
			col.mesh = cm
			col.material_override = bark_mat
			col.position = mid
			var up_n := dv.normalized()
			col.rotation.z = atan2(up_n.y, up_n.x) - PI * 0.5
			col.rotation.x = clampf(up_n.z * 0.6, -0.45, 0.45)
			_visual.add_child(col)

	# Glowing rune seal bands across the roots
	for j in range(2):
		var band := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.42
		tm.outer_radius = 0.54
		tm.rings = 14
		tm.ring_segments = 8
		band.mesh = tm
		band.material_override = _glow_mat
		band.position = Vector3(0.0, gate_height * (0.32 + float(j) * 0.36), 0.0)
		_visual.add_child(band)


func _on_story_clue_found() -> void:
	if requires_story_clue and not _is_open:
		_open_gate()


func evaluate_puzzle() -> void:
	if _is_open:
		return
	var crystals := get_tree().get_nodes_in_group("puzzle_" + puzzle_id)
	var lit_count := 0
	for c in crystals:
		if is_instance_valid(c) and bool(c.get("is_active")):
			lit_count += 1
	if lit_count >= required_crystals:
		GameState.mark_puzzle_solved(puzzle_id, puzzle_title)
		_open_gate()


func _open_gate() -> void:
	_is_open = true
	if _collider != null:
		_collider.set_deferred("disabled", true)
	AudioManager.play_sfx("unlock", -2.5, 0.92)


func _apply_open_state(instant: bool) -> void:
	if _collider != null:
		_collider.disabled = _is_open
	if instant and _is_open:
		position.y = _closed_y - gate_height - 0.8
		visible = false


func _process(delta: float) -> void:
	if _is_open and _open_progress < 1.0:
		_open_progress = minf(1.0, _open_progress + delta * 0.85)
		var ease_t := _open_progress * _open_progress * (3.0 - 2.0 * _open_progress)
		position.y = lerpf(_closed_y, _closed_y - gate_height - 0.8, ease_t)
		if _open_progress >= 1.0:
			visible = false
