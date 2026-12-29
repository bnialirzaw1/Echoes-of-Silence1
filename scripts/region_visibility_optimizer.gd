class_name RegionVisibilityOptimizer
extends Node
## Visual Update 10/10 — Spatial Chunk Visibility Culling & Bounded Dynamic Light Budgeter.
## Used by both Chapter 01 and Chapter 02 to:
## 1. Cull offscreen static/dynamic world chunks outside the active camera window
##    (setting visible = false and disabling _process on distant decorative/enemy nodes)
##    without ever removing gameplay state or altering native rendering resolution.
## 2. Maintain a cached, bounded dynamic OmniLight3D/SpotLight3D budget around the camera
##    (sorted by distance) so gl_compatibility / WebGL2 never evaluates dozens of distant
##    lights per frame while keeping all nearby golden/moonlit illumination 100% intact.

const CHUNK_WIDTH: float = 48.0
const ACTIVE_HALF_SPAN: float = 78.0
const PROCESS_DISABLE_SPAN: float = 88.0
const LIGHT_MAX_DIST_X: float = 34.0
const LIGHT_MAX_DIST_Y: float = 22.0
const LIGHT_UPDATE_INTERVAL: float = 0.20

var _scene_root: Node = null
var _camera: Camera3D = null
var _enable_chunk_culling: bool = false

# Spatial buckets: chunk_idx (int) -> Array[Dictionary] {node, disable_process}
var _chunks: Dictionary = {}
var _chunk_states: Dictionary = {} # chunk_idx -> bool (active)
var _last_chunk_cam_x: float = -1e9

# Cached dynamic lights (OmniLight3D / SpotLight3D) managed by distance budget
var _managed_lights: Array[Light3D] = []
var _light_update_accum: float = 0.0
var _last_light_cam_pos: Vector3 = Vector3(-1e9, -1e9, 0.0)
var _lights_dirty: bool = true


func setup(scene_root: Node, cam: Camera3D, enable_chunk_culling: bool) -> void:
	_scene_root = scene_root
	_camera = cam
	_enable_chunk_culling = enable_chunk_culling
	_chunks.clear()
	_chunk_states.clear()
	_managed_lights.clear()
	_last_chunk_cam_x = -1e9
	_last_light_cam_pos = Vector3(-1e9, -1e9, 0.0)
	_lights_dirty = true

	if _enable_chunk_culling and _scene_root != null:
		_index_chapter01_chunks()
	call_deferred("refresh_light_cache")


func refresh_light_cache() -> void:
	_managed_lights.clear()
	_lights_dirty = false
	if _scene_root == null or not is_instance_valid(_scene_root):
		return
	var stack: Array[Node] = [_scene_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		# Skip always-active hero/VFX/camera/directional light subtrees
		var nm := n.name
		if nm == "Lumi" or nm == "CombatVFXPoolRoot" or nm == "HUD" or nm == "ForestCamera":
			continue
		if n is OmniLight3D or n is SpotLight3D:
			var l := n as Light3D
			# Keep boss lights and firefly cluster light always self-managed
			if nm != "FireflyClusterEnvLight" and not nm.contains("Boss") and not nm.contains("Heart"):
				_managed_lights.append(l)
		for c in n.get_children():
			stack.append(c)
	_last_light_cam_pos = Vector3(-1e9, -1e9, 0.0)
	_update_light_budget(true)


func mark_lights_dirty() -> void:
	_lights_dirty = true


func _index_chapter01_chunks() -> void:
	var containers := [
		{"name": "WorldGeometry", "disable_proc": false},
		{"name": "Landmarks", "disable_proc": true},
		{"name": "Atmosphere", "disable_proc": true},
		{"name": "Interactables", "disable_proc": false},
		{"name": "Enemies", "disable_proc": true},
	]
	for spec in containers:
		var cname: String = str(spec["name"])
		var can_disable_proc: bool = bool(spec["disable_proc"])
		var container := _scene_root.get_node_or_null(cname)
		if container == null:
			continue
		for child in container.get_children():
			if not (child is Node3D):
				continue
			var n3 := child as Node3D
			# Never disable processing on global atmosphere controllers or boss arena
			var nm := n3.name
			if nm.ends_with("Atmosphere") or nm == "BossArena" or nm.contains("BrokenNecklace"):
				continue
			var wx := n3.global_position.x if n3.is_inside_tree() else n3.position.x
			var cidx := int(floor(wx / CHUNK_WIDTH))
			if not _chunks.has(cidx):
				_chunks[cidx] = []
				_chunk_states[cidx] = true
			(_chunks[cidx] as Array).append({
				"node": n3,
				"disable_proc": can_disable_proc,
			})


func _process(delta: float) -> void:
	if _scene_root == null or not is_instance_valid(_scene_root):
		return
	if _camera == null or not is_instance_valid(_camera):
		_camera = get_viewport().get_camera_3d()
		if _camera == null:
			return

	var cam_pos := _camera.global_position

	# 1. Spatial chunk culling for Chapter 01 (triggered only when camera shifts > 6u)
	if _enable_chunk_culling and absf(cam_pos.x - _last_chunk_cam_x) >= 6.0:
		_last_chunk_cam_x = cam_pos.x
		_update_chunks(cam_pos.x)

	# 2. Throttled dynamic light budgeting (both chapters)
	_light_update_accum += delta
	if _lights_dirty:
		refresh_light_cache()
		_light_update_accum = 0.0
	elif _light_update_accum >= LIGHT_UPDATE_INTERVAL or cam_pos.distance_squared_to(_last_light_cam_pos) >= 16.0:
		_light_update_accum = 0.0
		_update_light_budget(false)


func _update_chunks(cam_x: float) -> void:
	for cidx_raw in _chunks.keys():
		var cidx: int = int(cidx_raw)
		var center_x := (float(cidx) + 0.5) * CHUNK_WIDTH
		var dist_x := absf(center_x - cam_x)
		var was_active: bool = bool(_chunk_states.get(cidx, true))
		var should_be_active := dist_x <= (ACTIVE_HALF_SPAN if not was_active else PROCESS_DISABLE_SPAN)
		if should_be_active == was_active:
			continue
		_chunk_states[cidx] = should_be_active
		var entries: Array = _chunks[cidx]
		for entry_raw in entries:
			var entry: Dictionary = entry_raw
			var n3: Node3D = entry["node"]
			if not is_instance_valid(n3):
				continue
			n3.visible = should_be_active
			if bool(entry["disable_proc"]):
				n3.process_mode = Node.PROCESS_MODE_INHERIT if should_be_active else Node.PROCESS_MODE_DISABLED


func _update_light_budget(force: bool) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	var cam_pos := _camera.global_position
	if not force and cam_pos.distance_squared_to(_last_light_cam_pos) < 4.0:
		return
	_last_light_cam_pos = cam_pos

	var tier: int = PerfManager.get_effective_quality_tier() if PerfManager != null else 2
	var max_active := 10 if tier == 2 else (8 if tier == 1 else 6)

	var candidates: Array[Dictionary] = []
	var valid_lights: Array[Light3D] = []
	for l in _managed_lights:
		if not is_instance_valid(l) or not l.is_inside_tree():
			continue
		valid_lights.append(l)
		var lp := l.global_position
		var dx := absf(lp.x - cam_pos.x)
		var dy := absf(lp.y - cam_pos.y)
		if dx <= LIGHT_MAX_DIST_X and dy <= LIGHT_MAX_DIST_Y:
			# Priority score: closer lights & stronger sanctuary/hero lights win
			var d2 := dx * dx + dy * dy * 1.4
			var boost := 0.55 if l.light_energy >= 1.1 else 1.0
			candidates.append({"light": l, "score": d2 * boost})
		else:
			if l.visible:
				l.visible = false

	_managed_lights = valid_lights

	if candidates.size() <= max_active:
		for c in candidates:
			var l: Light3D = c["light"]
			if not l.visible:
				l.visible = true
		return

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) < float(b["score"])
	)
	for i in range(candidates.size()):
		var l: Light3D = candidates[i]["light"]
		var want_vis := i < max_active
		if l.visible != want_vis:
			l.visible = want_vis


func _exit_tree() -> void:
	_chunks.clear()
	_chunk_states.clear()
	_managed_lights.clear()
	_scene_root = null
	_camera = null
