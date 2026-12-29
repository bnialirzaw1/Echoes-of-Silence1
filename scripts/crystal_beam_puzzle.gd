extends Node3D
## Region 06 Crystal Beam-Redirection Puzzle Controller.
## Traces spiritual light beams from the emitter through rotatable prism crystals,
## illuminates ancient symbols along the beam paths, renders volumetric-style
## glowing beams & reflection flares, and opens the cave exit gate when all symbols glow.

@export var puzzle_id: String = "puzzle_6"
@export var puzzle_title: String = "Crystal Reflection Prisms"
@export var max_bounces: int = 6
@export var max_beam_length: float = 15.0
@export var prism_hit_radius: float = 1.40

var _emitter: Node3D = null
var _prisms: Array[Node3D] = []
var _runes: Array[Node3D] = []
var _gates: Array[Node3D] = []
var _beam_segments: Array[Dictionary] = []
var _solved: bool = false
var _time: float = 0.0
var _dirty: bool = true

var _core_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _flare_mat: StandardMaterial3D


func _ready() -> void:
	_build_beam_pool()
	call_deferred("_discover_nodes")


func _discover_nodes() -> void:
	if not is_inside_tree():
		return
	_emitter = null
	_prisms.clear()
	_runes.clear()
	_gates.clear()

	var group_nodes := get_tree().get_nodes_in_group("crystal_puzzle_" + puzzle_id)
	for n in group_nodes:
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		if n.is_in_group("rotatable_crystals"):
			if bool(n.get("is_emitter")):
				_emitter = n as Node3D
			else:
				_prisms.append(n as Node3D)
				if n.has_signal("rotated") and not n.is_connected("rotated", _on_prism_rotated):
					n.connect("rotated", _on_prism_rotated)
		elif n.is_in_group("ancient_crystal_runes"):
			_runes.append(n as Node3D)
		elif n.is_in_group("crystal_exit_gates"):
			_gates.append(n as Node3D)

	_solved = GameState.is_puzzle_solved(puzzle_id)
	_dirty = true
	_trace_beams()


func _build_beam_pool() -> void:
	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = Color(0.92, 1.0, 1.0, 0.96)
	_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core_mat.emission_enabled = true
	_core_mat.emission = Color(0.84, 0.99, 1.0)
	_core_mat.emission_energy_multiplier = 3.2
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(0.46, 0.92, 1.0, 0.34)
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(0.56, 0.80, 1.0)
	_glow_mat.emission_energy_multiplier = 2.0
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_flare_mat = StandardMaterial3D.new()
	_flare_mat.albedo_color = Color(0.86, 0.98, 1.0, 0.85)
	_flare_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flare_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flare_mat.emission_enabled = true
	_flare_mat.emission = Color(0.58, 0.96, 1.0)
	_flare_mat.emission_energy_multiplier = 2.8
	_flare_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(max_bounces + 1):
		var root := Node3D.new()
		root.name = "BeamSeg_%d" % i
		root.visible = false
		add_child(root)

		var core := MeshInstance3D.new()
		var core_cyl := CylinderMesh.new()
		core_cyl.top_radius = 0.065
		core_cyl.bottom_radius = 0.065
		core_cyl.height = 1.0
		core_cyl.radial_segments = 8
		core.mesh = core_cyl
		core.material_override = _core_mat
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(core)

		var glow := MeshInstance3D.new()
		var glow_cyl := CylinderMesh.new()
		glow_cyl.top_radius = 0.24
		glow_cyl.bottom_radius = 0.24
		glow_cyl.height = 1.0
		glow_cyl.radial_segments = 10
		glow.mesh = glow_cyl
		glow.material_override = _glow_mat
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(glow)

		var flare := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.34
		sp.height = 0.68
		sp.radial_segments = 10
		sp.rings = 6
		flare.mesh = sp
		flare.material_override = _flare_mat
		flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flare)
		flare.visible = false

		_beam_segments.append({
			"root": root,
			"core": core,
			"glow": glow,
			"flare": flare,
		})


func _on_prism_rotated(_crystal: Node3D) -> void:
	_dirty = true


func _process(delta: float) -> void:
	_time += delta
	if _dirty:
		_dirty = false
		_trace_beams()

	# Gentle living pulse on active beams
	var pulse := 0.90 + 0.10 * sin(_time * 4.5)
	if _glow_mat != null:
		_glow_mat.emission_energy_multiplier = 1.85 * pulse
	if _core_mat != null:
		_core_mat.emission_energy_multiplier = 3.0 + 0.35 * sin(_time * 6.2)


func _trace_beams() -> void:
	# Reset all visual segments
	for seg in _beam_segments:
		(seg["root"] as Node3D).visible = false
		(seg["flare"] as Node3D).visible = false

	if _emitter == null or not is_instance_valid(_emitter):
		return

	var lit_prisms: Dictionary = {}
	var lit_runes: Dictionary = {}
	var visited_prisms: Dictionary = {}

	var origin: Vector3 = _emitter.call("get_core_world_pos")
	var dir2: Vector2 = _emitter.call("get_beam_direction")
	visited_prisms[_emitter] = true

	var seg_idx := 0
	for _bounce in range(max_bounces):
		if seg_idx >= _beam_segments.size():
			break

		# Find closest unvisited prism along ray (origin -> origin + dir2 * max_beam_length)
		var best_t := max_beam_length
		var hit_prism: Node3D = null
		var origin2 := Vector2(origin.x, origin.y)

		for p in _prisms:
			if not is_instance_valid(p) or visited_prisms.has(p):
				continue
			var ppos3: Vector3 = p.call("get_core_world_pos")
			var rel := Vector2(ppos3.x, ppos3.y) - origin2
			var proj := rel.dot(dir2)
			if proj <= 0.35 or proj >= best_t:
				continue
			var perp := absf(rel.x * dir2.y - rel.y * dir2.x)
			if perp <= prism_hit_radius:
				best_t = proj
				hit_prism = p

		var end_pos: Vector3
		if hit_prism != null:
			end_pos = hit_prism.call("get_core_world_pos")
			best_t = Vector2(end_pos.x - origin.x, end_pos.y - origin.y).length()
		else:
			end_pos = Vector3(origin.x + dir2.x * best_t, origin.y + dir2.y * best_t, 0.0)

		# Check all ancient runes along this beam segment (beams pass through & ignite them!)
		for r in _runes:
			if not is_instance_valid(r):
				continue
			var rpos3: Vector3 = r.call("get_center_world_pos")
			var r_rel := Vector2(rpos3.x, rpos3.y) - origin2
			var r_proj := r_rel.dot(dir2)
			if r_proj < 0.0 or r_proj > best_t + 0.4:
				continue
			var r_perp := absf(r_rel.x * dir2.y - r_rel.y * dir2.x)
			var r_rad: float = float(r.get("hit_radius")) if r.get("hit_radius") != null else 1.45
			if r_perp <= r_rad:
				lit_runes[r] = true

		_place_beam_segment(seg_idx, origin, end_pos)
		seg_idx += 1

		if hit_prism != null:
			lit_prisms[hit_prism] = true
			visited_prisms[hit_prism] = true
			origin = end_pos
			dir2 = hit_prism.call("get_beam_direction")
		else:
			break

	# Apply prism receiving states
	for p in _prisms:
		if is_instance_valid(p) and p.has_method("set_beam_receiving"):
			p.call("set_beam_receiving", lit_prisms.has(p))

	# Apply rune illuminated states
	var lit_count := 0
	for r in _runes:
		if is_instance_valid(r) and r.has_method("set_lit"):
			var is_r_lit := lit_runes.has(r) or _solved
			r.call("set_lit", is_r_lit)
			if is_r_lit:
				lit_count += 1

	# Update gate seal progress indicators
	for g in _gates:
		if is_instance_valid(g) and g.has_method("set_lit_rune_count"):
			g.call("set_lit_rune_count", lit_count)

	# Solve puzzle once all ancient runes are simultaneously activated!
	if not _solved and _runes.size() > 0 and lit_count >= _runes.size():
		_solved = true
		GameState.mark_puzzle_solved(puzzle_id, puzzle_title)
		GameState.lore_whisper.emit("Ancient crystal runes sing in harmony — the shimmering cave barrier parts!")
		for g in _gates:
			if is_instance_valid(g) and g.has_method("open_gate"):
				g.call("open_gate")


func _place_beam_segment(idx: int, start_pos: Vector3, end_pos: Vector3) -> void:
	var seg: Dictionary = _beam_segments[idx]
	var root: Node3D = seg["root"]
	var flare: Node3D = seg["flare"]
	var delta_v := end_pos - start_pos
	var dist := delta_v.length()
	if dist < 0.05:
		return
	var mid := (start_pos + end_pos) * 0.5
	var angle := atan2(delta_v.y, delta_v.x)
	root.global_position = Vector3(mid.x, mid.y, 0.0)
	# CylinderMesh defaults along +Y, so rotate by angle - PI/2 around Z
	root.rotation = Vector3(0.0, 0.0, angle - PI * 0.5)
	root.scale = Vector3(1.0, dist, 1.0)
	root.visible = true

	flare.global_position = Vector3(end_pos.x, end_pos.y, 0.05)
	flare.visible = true
