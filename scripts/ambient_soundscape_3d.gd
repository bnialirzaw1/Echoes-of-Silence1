extends Node3D
## 3D Positional Environmental Soundscape & Dynamic Danger Sensor (Section 24).
## Manages:
## - AudioListener3D aligned with Lumi & orthographic camera for authentic stereo panning
## - Pooled 3D positional waterfall loops dynamically bound to the nearest active waterfalls
## - Coherent wind & rustling leaves bed driven by ForestWind gusts + region enclosure
## - 3D spatialized water droplets (waterfalls & caves), distant birds, tiny insects,
##   and organic moving-branch creaks on swaying/hanging/moving platforms
## - Smooth enemy proximity/awareness sensing for subtle emotional tension underscore

const WATERFALL_LOOP_PATH := "res://assets/audio/env_waterfall_loop.ogg"
const WIND_LOOP_PATH := "res://assets/audio/env_wind_leaves_loop.ogg"
const MAX_ACTIVE_WATERFALLS := 4

var _lumi: Node3D = null
var _camera: Camera3D = null
var _world_root: Node3D = null
var _listener: AudioListener3D = null

var _waterfall_positions: Array[Vector3] = []
var _waterfall_players: Array[AudioStreamPlayer3D] = []
var _wind_player_l: AudioStreamPlayer3D = null
var _wind_player_r: AudioStreamPlayer3D = null

var _droplet_timer: float = 1.2
var _bird_timer: float = 4.5
var _insect_timer: float = 3.2
var _branch_timer: float = 2.4
var _ch2_silk_timer: float = 2.8
var _ch2_leaves_timer: float = 3.4
var _ch2_memory_timer: float = 4.8
var _ch2_crystal_timer: float = 4.2
var _started: bool = false


func setup(lumi: Node3D, camera: Camera3D, world_root: Node3D) -> void:
	_lumi = lumi
	_camera = camera
	_world_root = world_root

	_listener = AudioListener3D.new()
	_listener.name = "ForestAudioListener3D"
	add_child(_listener)
	_listener.make_current()

	_collect_waterfall_positions()
	_build_environmental_loops()
	_defer_start_loops()


func _collect_waterfall_positions() -> void:
	_waterfall_positions.clear()
	if _world_root == null:
		return
	var stack: Array[Node] = [_world_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D:
			var nm := n.name
			if nm.begins_with("Waterfall_") or nm.begins_with("WaterfallCurtain") or nm.contains("Waterfall"):
				_waterfall_positions.append((n as Node3D).global_position)
		for c in n.get_children():
			stack.append(c)


func _build_environmental_loops() -> void:
	var wf_stream: AudioStream = null
	if ResourceLoader.exists(WATERFALL_LOOP_PATH):
		wf_stream = load(WATERFALL_LOOP_PATH)
		if wf_stream is AudioStreamOggVorbis:
			(wf_stream as AudioStreamOggVorbis).loop = true

	for i in range(MAX_ACTIVE_WATERFALLS):
		var p := AudioStreamPlayer3D.new()
		p.name = "WaterfallAudio3D_%d" % i
		p.bus = AudioManager.BUS_AMBIENCE
		p.stream = wf_stream
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = 7.0
		p.max_distance = 36.0
		p.panning_strength = 1.4
		p.volume_db = -14.0
		p.pitch_scale = randf_range(0.95, 1.05)
		p.autoplay = false
		add_child(p)
		_waterfall_players.append(p)

	var wind_stream: AudioStream = null
	if ResourceLoader.exists(WIND_LOOP_PATH):
		wind_stream = load(WIND_LOOP_PATH)
		if wind_stream is AudioStreamOggVorbis:
			(wind_stream as AudioStreamOggVorbis).loop = true

	# Dual stereo-offset 3D wind & rustling leaves emitters that travel with the canopy
	_wind_player_l = AudioStreamPlayer3D.new()
	_wind_player_l.name = "WindLeaves3D_Left"
	_wind_player_l.bus = AudioManager.BUS_AMBIENCE
	_wind_player_l.stream = wind_stream
	_wind_player_l.unit_size = 12.0
	_wind_player_l.max_distance = 45.0
	_wind_player_l.panning_strength = 1.25
	_wind_player_l.volume_db = -24.0
	_wind_player_l.pitch_scale = 0.96
	_wind_player_l.autoplay = false
	add_child(_wind_player_l)

	_wind_player_r = AudioStreamPlayer3D.new()
	_wind_player_r.name = "WindLeaves3D_Right"
	_wind_player_r.bus = AudioManager.BUS_AMBIENCE
	_wind_player_r.stream = wind_stream
	_wind_player_r.unit_size = 12.0
	_wind_player_r.max_distance = 45.0
	_wind_player_r.panning_strength = 1.25
	_wind_player_r.volume_db = -24.0
	_wind_player_r.pitch_scale = 1.04
	_wind_player_r.autoplay = false
	add_child(_wind_player_r)


func _defer_start_loops() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_started = true
	if not AudioManager.muted:
		_start_loop_players()


func _start_loop_players() -> void:
	if _wind_player_l != null and _wind_player_l.stream != null and not _wind_player_l.playing:
		_wind_player_l.play()
	if _wind_player_r != null and _wind_player_r.stream != null and not _wind_player_r.playing:
		_wind_player_r.play(7.5)
	for p in _waterfall_players:
		if p.stream != null and not p.playing:
			p.play(randf_range(0.0, 12.0))


func _input(event: InputEvent) -> void:
	if not _started or AudioManager.muted:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		_start_loop_players()


func _process(delta: float) -> void:
	if _lumi == null or not is_instance_valid(_lumi):
		return

	var dt := minf(delta, 0.1)
	var focus_pos: Vector3 = _lumi.global_position
	if _camera != null and is_instance_valid(_camera):
		# Blend slightly toward camera X/Y so cinematics also hear centered spatial audio
		focus_pos.x = lerpf(_lumi.global_position.x, _camera.global_position.x, 0.25)
		focus_pos.y = lerpf(_lumi.global_position.y, _camera.global_position.y, 0.25)

	if _listener != null:
		_listener.global_position = Vector3(focus_pos.x, focus_pos.y + 0.6, 4.2)

	if AudioManager.muted:
		for p in _waterfall_players:
			if p.playing:
				p.stop()
		if _wind_player_l != null and _wind_player_l.playing:
			_wind_player_l.stop()
		if _wind_player_r != null and _wind_player_r.playing:
			_wind_player_r.stop()
		return
	elif _started:
		if _wind_player_l != null and _wind_player_l.stream != null and not _wind_player_l.playing:
			_start_loop_players()

	_update_waterfalls(focus_pos, dt)
	_update_wind_and_leaves(focus_pos, dt)
	_update_spatial_events(focus_pos, dt)
	_update_danger_tension(dt)


func _update_waterfalls(focus_pos: Vector3, dt: float) -> void:
	if _waterfall_positions.is_empty():
		return
	# Pick up to MAX_ACTIVE_WATERFALLS closest to Lumi
	var closest: Array[Dictionary] = []
	for wp in _waterfall_positions:
		var d2 := wp.distance_squared_to(focus_pos)
		if d2 <= 42.0 * 42.0:
			closest.append({"pos": wp, "d2": d2})
	closest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d2"]) < float(b["d2"]))

	for i in range(_waterfall_players.size()):
		var p: AudioStreamPlayer3D = _waterfall_players[i]
		if i < closest.size():
			var wp: Vector3 = closest[i]["pos"]
			p.global_position = wp
			var dist := sqrt(float(closest[i]["d2"]))
			var proximity := clampf(1.0 - dist / 36.0, 0.0, 1.0)
			var target_db := lerpf(-42.0, -11.5, proximity * proximity)
			p.volume_db = lerpf(p.volume_db, target_db, minf(1.0, dt * 3.5))
		else:
			p.volume_db = lerpf(p.volume_db, -60.0, minf(1.0, dt * 2.5))


func _update_wind_and_leaves(focus_pos: Vector3, dt: float) -> void:
	if _wind_player_l == null or _wind_player_r == null:
		return
	var region := AudioManager.current_region
	var enclosure := 1.0
	if region in ["The Crystal Reflection Cave", "The Flooded Cathedral", "The Black Silk Labyrinth"]:
		enclosure = 0.28
	elif region in ["The Broken Necklace", "The Abandoned Nursery"]:
		enclosure = 0.22
	elif region in ["The Hanging Root Valley", "The Hanging Canopy", "The Palace of Silver Threads"]:
		enclosure = 1.20
	elif region in ["The Shadow Forest", "The Forest of Lost Voices"]:
		enclosure = 0.72

	var gust := ForestWind.get_gust_factor()
	var wind_db := lerpf(-28.0, -14.5, clampf(gust * enclosure, 0.0, 1.0))
	var wind_pitch := lerpf(0.92, 1.12, gust)

	var sway := sin(ForestWind.sim_time * 0.42) * 3.2
	_wind_player_l.global_position = Vector3(focus_pos.x - 6.5 + sway, focus_pos.y + 3.2, -1.5)
	_wind_player_r.global_position = Vector3(focus_pos.x + 6.5 + sway, focus_pos.y + 2.6, -1.5)
	_wind_player_l.volume_db = lerpf(_wind_player_l.volume_db, wind_db, minf(1.0, dt * 2.2))
	_wind_player_r.volume_db = lerpf(_wind_player_r.volume_db, wind_db - 1.2, minf(1.0, dt * 2.2))
	_wind_player_l.pitch_scale = lerpf(_wind_player_l.pitch_scale, wind_pitch * 0.97, minf(1.0, dt * 1.5))
	_wind_player_r.pitch_scale = lerpf(_wind_player_r.pitch_scale, wind_pitch * 1.03, minf(1.0, dt * 1.5))


func _update_spatial_events(focus_pos: Vector3, dt: float) -> void:
	var region := AudioManager.current_region
	var is_ch2 := AudioManager.active_chapter == 2

	# 1. Positional Water Droplets (caves, waterfalls, damp mossy hollows, Ch2 dew/lakes/cathedral)
	_droplet_timer -= dt
	if _droplet_timer <= 0.0:
		var in_watery := region in [
			"The Crystal Reflection Cave",
			"The Turquoise Waterfalls",
			"The Dewlight Gardens",
			"The Mirror Lake",
			"The Flooded Cathedral",
			"The Palace of Silver Threads",
		]
		_droplet_timer = randf_range(0.75, 2.3) if in_watery else randf_range(2.8, 6.2)
		var drop_pos := Vector3(
			focus_pos.x + randf_range(-10.0, 10.0),
			focus_pos.y + randf_range(-1.5, 5.0),
			randf_range(-3.0, 1.0)
		)
		var key := "droplet_%d" % randi_range(1, 3)
		var vol := randf_range(-15.5, -11.5) if in_watery else randf_range(-22.0, -17.5)
		AudioManager.play_sfx_3d(key, drop_pos, vol, randf_range(0.86, 1.18), 26.0, 4.5)

	# 2. Distant Forest Songbirds (Chapter 01 sunlit regions only; silent in nocturnal Chapter 02)
	_bird_timer -= dt
	if _bird_timer <= 0.0:
		var birds_allowed := (not is_ch2) and (region in [
			"The Awakening",
			"The Turquoise Waterfalls",
			"The Glowing Gardens",
			"The Hanging Root Valley",
			"The Memory Tree",
		])
		_bird_timer = randf_range(5.5, 12.5)
		if birds_allowed:
			var side := -1.0 if randf() < 0.5 else 1.0
			var bird_pos := Vector3(
				focus_pos.x + side * randf_range(8.5, 18.0),
				focus_pos.y + randf_range(4.0, 10.5),
				randf_range(-6.0, -2.0)
			)
			var bkey := "bird_%d" % randi_range(1, 2)
			AudioManager.play_sfx_3d(bkey, bird_pos, randf_range(-19.5, -14.5), randf_range(0.88, 1.14), 34.0, 6.5)

	# 3. Tiny Insects & Luminous Fireflies
	_insect_timer -= dt
	if _insect_timer <= 0.0:
		var insects_allowed := region in ["The Awakening", "The Glowing Gardens", "The Shadow Forest", "The Memory Tree", "The Dewlight Gardens"]
		_insect_timer = randf_range(3.8, 8.8)
		if insects_allowed:
			var ins_pos := Vector3(
				focus_pos.x + randf_range(-7.5, 7.5),
				focus_pos.y + randf_range(-0.5, 3.8),
				randf_range(-2.0, 1.2)
			)
			AudioManager.play_sfx_3d("insect_1", ins_pos, randf_range(-24.0, -19.5), randf_range(0.88, 1.16), 18.0, 3.5)

	# 4. Moving Branches & Swaying Hanging Platforms (positional creak/swish)
	_branch_timer -= dt
	if _branch_timer <= 0.0:
		_branch_timer = randf_range(1.8, 3.8)
		var plats := get_tree().get_nodes_in_group("reactive_platform")
		var best_node: Node3D = null
		var best_d2 := 16.0 * 16.0
		for p in plats:
			if p is Node3D:
				var d2 := (p as Node3D).global_position.distance_squared_to(focus_pos)
				if d2 < best_d2:
					best_d2 = d2
					best_node = p as Node3D
		if best_node != null:
			var gust := ForestWind.get_gust_factor()
			if gust > 0.30 or best_d2 < 6.0 * 6.0:
				var vol := lerpf(-23.0, -16.0, gust)
				AudioManager.play_sfx_3d("branch_creak", best_node.global_position, vol, randf_range(0.84, 1.12), 22.0, 4.5)

	# 5. Chapter 02 Exclusive Positional 3D Environmental Sound Effects (Section 29)
	if is_ch2:
		# 5a. Vibrating silk threads (delicate harp/glass harmonic vibration across silver silk regions)
		_ch2_silk_timer -= dt
		if _ch2_silk_timer <= 0.0:
			_ch2_silk_timer = randf_range(2.6, 5.4)
			var silk_pos := Vector3(
				focus_pos.x + randf_range(-11.0, 11.0),
				focus_pos.y + randf_range(0.8, 6.2),
				randf_range(-4.0, 1.2)
			)
			var gust := ForestWind.get_gust_factor()
			var s_vol := lerpf(-22.0, -14.5, clampf(gust + 0.25, 0.0, 1.0))
			AudioManager.play_combat_sfx_3d("ch2_silk_vibrate", silk_pos, AudioManager.BUS_ENVIRONMENTAL, s_vol, randf_range(0.86, 1.22), 0.05)

		# 5b. Rustling white leaves (silvery nocturnal foliage in open canopy & forest regions)
		_ch2_leaves_timer -= dt
		if _ch2_leaves_timer <= 0.0:
			_ch2_leaves_timer = randf_range(3.2, 6.8)
			var leafy := region in [
				"The Silent Passage", "The Dewlight Gardens", "The Hanging Canopy",
				"The Forest of Lost Voices", "The Fallen Knight", "The Queen's Memories",
			]
			if leafy:
				var side := -1.0 if randf() < 0.5 else 1.0
				var leaf_pos := Vector3(
					focus_pos.x + side * randf_range(5.5, 13.0),
					focus_pos.y + randf_range(2.5, 7.5),
					randf_range(-3.5, 0.5)
				)
				AudioManager.play_combat_sfx_3d("ch2_white_leaves_rustle", leaf_pos, AudioManager.BUS_ENVIRONMENTAL, randf_range(-21.0, -15.5), randf_range(0.90, 1.12), 0.04)

		# 5c. Spiritual memories (ethereal bell-choir resonance near memory regions & cocoons)
		_ch2_memory_timer -= dt
		if _ch2_memory_timer <= 0.0:
			_ch2_memory_timer = randf_range(4.5, 8.5)
			var mem_heavy := region in [
				"The Abandoned Nursery", "The Forest of Lost Voices",
				"The Queen's Memories", "The Palace of Silver Threads",
			]
			if mem_heavy or randf() < 0.35:
				var mem_pos := Vector3(
					focus_pos.x + randf_range(-10.0, 10.0),
					focus_pos.y + randf_range(1.5, 6.0),
					randf_range(-4.5, 0.8)
				)
				AudioManager.play_combat_sfx_3d("ch2_spiritual_memory", mem_pos, AudioManager.BUS_ENVIRONMENTAL, randf_range(-22.5, -16.5), randf_range(0.88, 1.14), 0.04)

		# 5d. Crystal reflections (luminous glass harmonic chimes in Mirror Lake, Observatory, Palace)
		_ch2_crystal_timer -= dt
		if _ch2_crystal_timer <= 0.0:
			_ch2_crystal_timer = randf_range(3.8, 7.4)
			var cry_region := region in [
				"The Dewlight Gardens", "The Mirror Lake", "The Silver Observatory",
				"The Palace of Silver Threads",
			]
			if cry_region:
				var cry_pos := Vector3(
					focus_pos.x + randf_range(-12.0, 12.0),
					focus_pos.y + randf_range(1.0, 7.0),
					randf_range(-5.0, 1.0)
				)
				AudioManager.play_combat_sfx_3d("ch2_crystal_reflection", cry_pos, AudioManager.BUS_ENVIRONMENTAL, randf_range(-21.5, -15.5), randf_range(0.90, 1.18), 0.05)


func _update_danger_tension(_dt: float) -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var max_danger := 0.0
	for e in enemies:
		if not (e is Node3D) or not is_instance_valid(e):
			continue
		var en := e as Node3D
		if not en.visible:
			continue
		var dist := en.global_position.distance_to(_lumi.global_position)
		if dist > 18.0:
			continue
		var prox := clampf(1.0 - dist / 18.0, 0.0, 1.0)
		var aware := 0.0
		var aw_val: Variant = en.get("_awareness")
		if aw_val is float or aw_val is int:
			aware = clampf(float(aw_val), 0.0, 1.0)
		var local_danger := clampf(prox * 0.55 + aware * 0.55, 0.0, 1.0)
		max_danger = maxf(max_danger, local_danger)
	AudioManager.set_danger_level(max_danger)
