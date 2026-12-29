extends Node3D
## Chapter 01 ("The Forest of Forgotten Souls") world orchestrator.
## Wires Lumi, ForestCamera, HUD, 8 expanded interconnected regions (88+ screen-widths),
## Cinematic Opening & Ending sequences, LivingForestSimulation, adaptive quality,
## and PillowfortGamepad touch controls.

const REGIONS := [
	{"name": "The Awakening", "sub": "Beneath the ancient boughs, a quiet spirit opens her eyes.", "min_x": -30.0, "max_x": 185.0},
	{"name": "The Turquoise Waterfalls", "sub": "Enormous turquoise cascades sing beneath mossy arches and warm golden light.", "min_x": 185.0, "max_x": 365.0},
	{"name": "The Glowing Gardens", "sub": "Enormous luminous mushrooms, crystal blossoms, and floating seeds illuminate the glade.", "min_x": 365.0, "max_x": 555.0},
	{"name": "The Shadow Forest", "sub": "Dark emerald boughs and deep navy mists shelter restless shadows — let your spirit light guide the way.", "min_x": 555.0, "max_x": 740.0},
	{"name": "The Hanging Root Valley", "sub": "Enormous ancient trees, emerald mist, and vine-hung mossy islands sway across the chasm.", "min_x": 740.0, "max_x": 925.0},
	{"name": "The Crystal Reflection Cave", "sub": "Translucent crystals and reflective pools shimmer in pale violet light.", "min_x": 925.0, "max_x": 1105.0},
	{"name": "The Memory Tree", "sub": "An enormous ancient tree cradles thousands of glowing memories among its three roots.", "min_x": 1105.0, "max_x": 1280.0},
	{"name": "The Broken Necklace", "sub": "Inside the quiet heart of the ancient tree, a faint golden gleam waits beneath the roots.", "min_x": 1280.0, "max_x": 1520.0},
]

var _lumi: CharacterBody3D
var _camera: Camera3D
var _hud: CanvasLayer
var _world_env: WorldEnvironment
var _depth_manager: Node3D
var _bokeh_system: Node3D
var _living_forest: Node3D
var _soundscape: Node3D
var _visibility_optimizer: RegionVisibilityOptimizer

var _in_cinematic: bool = false
var _skip_cinematic: bool = false
var _advance_beat: bool = false
var _ending_lock_skip: bool = false
var _active_chamber: Node3D = null
var _revealed_vistas: Dictionary = {}

const ENVIRONMENTAL_REVEALS := [
	{"id": "r2_waterfalls", "min_x": 190.0, "max_x": 208.0, "focus": Vector3(208.0, 9.5, 0.0), "size": 16.4, "duration": 4.4, "blend": 0.44},
	{"id": "r3_gardens", "min_x": 370.0, "max_x": 388.0, "focus": Vector3(388.0, 10.5, 0.0), "size": 15.8, "duration": 4.0, "blend": 0.42},
	{"id": "r4_shadow", "min_x": 560.0, "max_x": 578.0, "focus": Vector3(578.0, 16.0, 0.0), "size": 14.8, "duration": 3.8, "blend": 0.38},
	{"id": "r5_valley", "min_x": 745.0, "max_x": 765.0, "focus": Vector3(772.0, 32.0, 0.0), "size": 17.2, "duration": 4.6, "blend": 0.46},
	{"id": "r6_cave", "min_x": 932.0, "max_x": 952.0, "focus": Vector3(954.0, 7.5, 0.0), "size": 15.6, "duration": 4.2, "blend": 0.42},
	{"id": "r7_memory_tree", "min_x": 1114.0, "max_x": 1142.0, "focus": Vector3(1192.0, 22.0, 0.0), "size": 18.2, "duration": 4.8, "blend": 0.48},
	{"id": "r8_necklace", "min_x": 1295.0, "max_x": 1320.0, "focus": Vector3(1335.0, 56.5, 0.0), "size": 14.6, "duration": 3.8, "blend": 0.38},
]

# Region 01 & 02 gentle onboarding cue state
var _cue_walk_done: bool = false
var _cue_jump_done: bool = false
var _cue_start_x: float = 4.0
var _active_cue_id: String = ""

var _living_forest_script: Script = preload("res://scripts/living_forest_simulation.gd")
var _soundscape_script: Script = preload("res://scripts/ambient_soundscape_3d.gd")


func _ready() -> void:
	GameState.active_chapter = 1
	_lumi = get_node_or_null("Lumi")
	_camera = get_node_or_null("ForestCamera")
	_hud = get_node_or_null("HUD")
	_world_env = get_node_or_null("WorldEnvironment")
	_depth_manager = get_node_or_null("ParallaxLayers")
	_bokeh_system = get_node_or_null("CinematicBokeh")

	if _lumi != null:
		_lumi.global_position = GameState.spawn_pos
		_lumi.reset_physics_interpolation()
		_cue_start_x = GameState.spawn_pos.x
		_lumi.near_death_dodge.connect(_on_near_death_dodge)
		_lumi.rest_state_changed.connect(_on_rest_state_changed)
		_lumi.hidden_state_changed.connect(_on_hidden_state_changed)
		_lumi.hurt_flash.connect(_on_hurt_flash)
		_lumi.interact_prompt_changed.connect(_on_interact_prompt)
		if _lumi.has_signal("landed"):
			_lumi.landed.connect(_on_lumi_landed)
		if _lumi.has_signal("safe_illumination_changed"):
			_lumi.safe_illumination_changed.connect(_on_safe_illumination_changed)
		if _lumi.has_signal("combat_hit_feedback"):
			_lumi.combat_hit_feedback.connect(_on_combat_hit_feedback)
		if _lumi.has_signal("shield_parry_triggered"):
			_lumi.shield_parry_triggered.connect(_on_shield_parry)
		if _lumi.has_signal("ultimate_cinematic_started"):
			_lumi.ultimate_cinematic_started.connect(_on_ultimate_started)
		if _lumi.has_signal("ultimate_cinematic_finished"):
			_lumi.ultimate_cinematic_finished.connect(_on_ultimate_finished)

	CombatVFX.attach_to_world(self)
	_wire_boss_arena()

	if _hud != null:
		_hud.resume_requested.connect(_enable_touch_controls)
		_hud.restart_requested.connect(_on_respawn_requested)
		_hud.title_requested.connect(_on_return_to_title)
		_hud.quality_toggled.connect(_apply_quality)
		if _hud.has_signal("continue_after_ending_requested"):
			_hud.continue_after_ending_requested.connect(_on_continue_after_ending)
		if _hud.has_signal("next_chapter_requested"):
			_hud.next_chapter_requested.connect(func() -> void:
				Engine.time_scale = 1.0
				get_tree().paused = false
				GameState.prepare_chapter_02_start(false)
				get_tree().change_scene_to_file("res://scenes/chapter_02.tscn")
			)

	if not GameState.ending_cinematic_requested.is_connected(_on_ending_cinematic_requested):
		GameState.ending_cinematic_requested.connect(_on_ending_cinematic_requested)
	if not GameState.broken_necklace_cinematic_requested.is_connected(_on_broken_necklace_cinematic_requested):
		GameState.broken_necklace_cinematic_requested.connect(_on_broken_necklace_cinematic_requested)
	if not GameState.memory_vignette_requested.is_connected(_on_memory_vignette_requested):
		GameState.memory_vignette_requested.connect(_on_memory_vignette_requested)
	if not GameState.ancient_flower_cinematic_requested.is_connected(_on_ancient_flower_cinematic_requested):
		GameState.ancient_flower_cinematic_requested.connect(_on_ancient_flower_cinematic_requested)
	if not GameState.memory_tree_cinematic_requested.is_connected(_on_memory_tree_cinematic_requested):
		GameState.memory_tree_cinematic_requested.connect(_on_memory_tree_cinematic_requested)

	if _bokeh_system != null and _bokeh_system.has_method("setup"):
		_bokeh_system.call("setup", _camera, self)

	_living_forest = get_node_or_null("LivingForest")
	if _living_forest == null:
		_living_forest = Node3D.new()
		_living_forest.name = "LivingForest"
		_living_forest.set_script(_living_forest_script)
		add_child(_living_forest)
	if _living_forest.has_method("setup"):
		_living_forest.call("setup", _lumi, _camera, self)

	AudioManager.set_active_chapter(1)
	AudioManager.set_memory_mode(false)
	AudioManager.set_danger_level(0.0)
	AudioManager.set_region(GameState.current_region_name)

	_soundscape = get_node_or_null("AmbientSoundscape3D")
	if _soundscape == null:
		_soundscape = Node3D.new()
		_soundscape.name = "AmbientSoundscape3D"
		_soundscape.set_script(_soundscape_script)
		add_child(_soundscape)
	if _soundscape.has_method("setup"):
		_soundscape.call("setup", _lumi, _camera, self)

	# Visual Update 10/10: Spatial chunk visibility culling + bounded dynamic light budgeter
	_visibility_optimizer = RegionVisibilityOptimizer.new()
	_visibility_optimizer.name = "RegionVisibilityOptimizer"
	add_child(_visibility_optimizer)
	_visibility_optimizer.setup(self, _camera, true)

	if not PerfManager.performance_profile_changed.is_connected(_on_performance_profile_changed):
		PerfManager.performance_profile_changed.connect(_on_performance_profile_changed)

	EnvironmentConfig.apply_chapter_lighting(1, _world_env, get_node_or_null("DirectionalLight3D") as DirectionalLight3D, "default")
	_apply_quality()
	GameState.start_auto_save()

	if not GameState.opening_seen and GameState.play_time_sec < 1.5:
		_play_opening_cinematic()
	else:
		_cue_walk_done = true
		_cue_jump_done = true
		_enable_touch_controls()
		if _hud != null:
			_hud.show_toast("فصل اول؛ جنگل ارواح فراموش‌شده", "نور محراب‌ها را در میان شاخسار کهن دنبال کن.", 4.2)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	CombatVFX.cleanup_world()
	if PerfManager != null and PerfManager.performance_profile_changed.is_connected(_on_performance_profile_changed):
		PerfManager.performance_profile_changed.disconnect(_on_performance_profile_changed)
	AudioManager.set_danger_level(0.0)
	AudioManager.set_memory_mode(false)
	AudioManager.set_wing_glide_active(false)
	ForestWind.clear_lumi_state()
	PillowfortGamepad.clear_controls()
	GameState.stop_auto_save()


func _unhandled_input(event: InputEvent) -> void:
	if _in_cinematic:
		if event.is_action_pressed("jump") or event.is_action_pressed("interact") or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
			_advance_beat = true
			if not _ending_lock_skip:
				_skip_cinematic = true
		elif event.is_action_pressed("pause"):
			_advance_beat = true
			if not _ending_lock_skip:
				_skip_cinematic = true
		return
	if event.is_action_pressed("pause") and _hud != null:
		_hud.toggle_pause()
	elif event.is_action_pressed("memory_journal"):
		if _hud != null and _hud.has_method("toggle_memory_journal"):
			_hud.call("toggle_memory_journal")


func _process(_delta: float) -> void:
	if _lumi == null or not is_instance_valid(_lumi):
		return
	if _hud != null and _hud.has_method("set_combat_cooldowns") and _lumi.get("combat") != null:
		var c: Variant = _lumi.get("combat")
		if c != null and c.has_method("get_hud_cooldowns"):
			_hud.call("set_combat_cooldowns", c.call("get_hud_cooldowns"))
	var lx := _lumi.global_position.x
	for reg in REGIONS:
		if lx >= float(reg["min_x"]) and lx < float(reg["max_x"]):
			var rname := str(reg["name"])
			GameState.notify_region(rname, str(reg["sub"]))
			AudioManager.set_region(rname)
			if _camera != null and _camera.has_method("set_region_profile"):
				_camera.call("set_region_profile", rname)
			break
	if not _in_cinematic:
		_update_region01_cues()
		_check_environmental_reveals(lx)


func _check_environmental_reveals(lx: float) -> void:
	if _camera == null or not _camera.has_method("trigger_environmental_reveal"):
		return
	for v in ENVIRONMENTAL_REVEALS:
		var vid := str(v["id"])
		if _revealed_vistas.has(vid):
			continue
		if lx >= float(v["min_x"]) and lx <= float(v["max_x"]):
			_revealed_vistas[vid] = true
			_camera.call(
				"trigger_environmental_reveal",
				v["focus"],
				float(v["size"]),
				float(v["duration"]),
				float(v["blend"])
			)
			break


func _update_region01_cues() -> void:
	if _hud == null or not _hud.has_method("set_tutorial_cue"):
		return
	var lx := _lumi.global_position.x
	if absf(lx - _cue_start_x) > 2.4:
		_cue_walk_done = true
	if not _lumi.is_on_floor() and _lumi.velocity.y > 2.5:
		_cue_jump_done = true

	var touch := DisplayServer.is_touchscreen_available()
	var want_id := ""
	var title := ""
	var sub := ""

	if not _cue_walk_done and lx < 12.0:
		want_id = "walk"
		title = "Move  •  Left Stick" if touch else "Walk  •  A / D  or  Arrow Keys"
		sub = "Explore the ancient tree roots and shallow turquoise pools"
	elif not _cue_jump_done and lx >= 13.0 and lx <= 26.0:
		want_id = "jump"
		title = "Jump  •  Tap Jump" if touch else "Jump  •  Space  or  Z"
		sub = "Hold briefly to leap gently across the mossy ledges"
	elif lx >= 129.0 and lx <= 138.0 and not GameState.is_puzzle_solved("puzzle_1"):
		want_id = "interact"
		title = "Interact  •  Tap Grab" if touch else "Interact  •  E  or  Up Arrow"
		sub = "Resonate with the glowing forest crystals to part the roots"
	elif lx >= 306.0 and lx <= 324.0 and not GameState.is_puzzle_solved("puzzle_2"):
		want_id = "water_wheel"
		title = "Natural Water-Wheel"
		sub = "Awaken both waterfall sluice crystals to turn the ancient wheel"
	elif lx >= 371.0 and lx <= 391.0:
		want_id = "bouncing_mushrooms"
		title = "Bouncing Mushrooms"
		sub = "Hold Jump on landing for a higher elastic bounce" if touch else "Land on glowing caps — hold Space for a higher elastic bounce"
	elif lx >= 474.0 and lx <= 512.0 and not GameState.is_puzzle_solved("puzzle_3"):
		want_id = "three_flowers"
		title = "Three-Flower Harmony"
		sub = "Tap Burst near each blossom in chime order (1 → 2 → 3)" if touch else "Pulse Spiritual Light [X / Shift] on the blossoms in chime order (1 → 2 → 3)"
	elif lx >= 560.0 and lx <= 573.0:
		want_id = "r4_light_flowers"
		title = "Shadow Light Flowers"
		sub = "Tap Burst near a flower to illuminate a safe zone and repel shadows" if touch else "Pulse Spiritual Light [X / Shift] near a flower to create a safe zone and repel shadows"
	elif lx >= 624.0 and lx <= 637.0 and _lumi.global_position.y < 34.5:
		want_id = "r4_stealth_roots"
		title = "Hide Behind Mossy Roots"
		sub = "Pause inside fern & root cover to evade patrols, or climb upper canopy paths peacefully"
	elif lx >= 770.0 and lx <= 786.0:
		want_id = "r5_swinging_platforms"
		title = "Suspended Vine Platforms"
		sub = "Ride the pendulum sway, avoid crimson thorns, and double-jump upward into the canopy"
	elif lx >= 790.0 and lx <= 804.0:
		want_id = "r5_collapsing_branches"
		title = "Collapsing Branches"
		sub = "Amber-cracked branches shudder and drop quickly — leap off before they snap"
	elif lx >= 835.0 and lx <= 854.0:
		want_id = "r5_rotating_roots"
		title = "Rotating Roots & Moving Vines"
		sub = "Ride the turning mossy roots and tap Grab to catch moving vines across the chasm" if touch else "Ride the turning mossy roots and press E / Up to grab moving vines across the chasm"
	elif lx >= 1048.0 and lx <= 1094.0 and not GameState.is_puzzle_solved("puzzle_6"):
		want_id = "r6_crystal_beams"
		title = "Crystal Light Reflection"
		sub = "Tap Grab near prism crystals to rotate beams through all three ancient symbols" if touch else "Press E / Up near prism crystals to redirect spiritual light through all three ancient symbols"
	elif lx >= 1176.0 and lx <= 1206.0 and _lumi.global_position.y >= 11.0 and _lumi.global_position.y <= 18.0:
		if GameState.is_puzzle_solved("puzzle_7"):
			want_id = "r7_chamber_open"
			title = "The Central Chamber Is Open"
			sub = "Hold Jump inside the golden heart updraft to enter the heart of the ancient tree" if touch else "Hold Space inside the golden heart updraft to ascend toward Region 08: The Broken Necklace"
		else:
			want_id = "r7_hub"
			title = "The Memory Tree"
			sub = "Explore the three branches (Upper West, Upper East, and Lower Root Hollow) to awaken all three glowing roots"
	elif lx >= 1216.0 and lx <= 1254.0 and _lumi.global_position.y >= 17.0 and _lumi.global_position.y <= 32.0 and not GameState.is_puzzle_solved("r7_root_b"):
		want_id = "r7_branch_b"
		title = "Branch B  •  Spiritual Light Harmony"
		sub = "Tap Burst on the three memory blossoms in chime order (1 → 2 → 3)" if touch else "Pulse Spiritual Light [X / Shift] on the three blossoms in chime order (1 → 2 → 3)"
	elif lx >= 1172.0 and lx <= 1226.0 and _lumi.global_position.y < 10.5 and not GameState.is_puzzle_solved("r7_root_c"):
		want_id = "r7_branch_c"
		title = "Branch C  •  The Hollow Memory"
		sub = "Use fern cover & light flowers, then tap Burst 3 times to purify the shadow guardian" if touch else "Hide in fern cover or light flowers, then strike with Light Burst [X / Shift] 3 times"

	if want_id != _active_cue_id:
		_active_cue_id = want_id
		if want_id.is_empty():
			_hud.call("clear_tutorial_cue")
		else:
			_hud.call("set_tutorial_cue", title, sub)


func _wait_cinematic(seconds: float) -> bool:
	var elapsed := 0.0
	while elapsed < seconds and not _skip_cinematic:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		elapsed += get_process_delta_time()
	return is_inside_tree()


func _play_opening_cinematic() -> void:
	_in_cinematic = true
	_skip_cinematic = false
	GameState.opening_seen = true
	PillowfortGamepad.clear_controls()

	# Ground Lumi sleeping beneath the enormous ancient tree
	var spawn := Vector3(GameState.spawn_pos.x, 0.48, 0.0)
	GameState.spawn_pos = spawn
	_cue_start_x = spawn.x
	if _lumi != null:
		_lumi.global_position = spawn
		_lumi.reset_physics_interpolation()
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", true)
		if _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "sleep")

	# Beat 1: Complete darkness — fade in gentle forest wind and distant waterfalls first
	AudioManager.set_awakening_audio_start()
	if _hud != null:
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_blackout_alpha"):
			_hud.call("set_blackout_alpha", 1.0)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "فصل اول؛ جنگل ارواح فراموش‌شده")

	# Intimate camera framing on Lumi curled beneath the ancient tree (screen is blacked out)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(spawn.x + 0.15, spawn.y + 0.42, 22.0), 4.6, true)

	if not await _wait_cinematic(2.0):
		return

	# Beat 2: Slowly reveal the breathtaking turquoise forest & drifting luminous particles
	if not _skip_cinematic:
		if _hud != null:
			if _hud.has_method("fade_blackout"):
				_hud.call("fade_blackout", 0.0, 2.6)
			if _hud.has_method("set_cinematic_caption"):
				_hud.call("set_cinematic_caption", "Region 01  •  The Awakening")
		if _camera != null and _camera.has_method("set_cinematic_target"):
			_camera.call("set_cinematic_target", Vector3(spawn.x + 0.10, spawn.y + 0.50, 22.0), 5.1, 0.45)
		if not await _wait_cinematic(2.6):
			return

	# Beat 3: Lumi slowly opens her eyes as her snow-white hair moves gently in the wind
	if not _skip_cinematic:
		if _lumi != null and _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "open_eyes")
		AudioManager.restore_normal_audio(4.6)
		if _hud != null and _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "Beneath the enormous ancient tree, Lumi slowly opens her eyes...")
		if not await _wait_cinematic(2.3):
			return

	# Beat 4: She touches her broken golden necklace; a small glowing tear falls from her cheek
	if not _skip_cinematic:
		if _lumi != null and _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "touch_necklace")
		if _hud != null and _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "She holds her broken golden necklace as a glowing tear drifts into light.")
		if not await _wait_cinematic(0.95):
			return
		if not _skip_cinematic and _lumi != null and _lumi.has_method("trigger_awakening_tear"):
			_lumi.call("trigger_awakening_tear")
		if not await _wait_cinematic(2.05):
			return

	# Beat 5: Lumi rises gently as the camera slowly pulls back to reveal the wider turquoise forest
	if not _skip_cinematic:
		if _lumi != null and _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "stand_up")
		if _camera != null and _camera.has_method("set_cinematic_target"):
			_camera.call("set_cinematic_target", Vector3(spawn.x + 2.6, spawn.y + 2.2, 22.0), 13.5, 0.72)
		if _hud != null and _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "Beyond the glowing roots, the quiet forest awaits.")
		if not await _wait_cinematic(3.0):
			return

	# Clean handoff into gameplay control (also reached immediately on skip)
	_in_cinematic = false
	AudioManager.restore_normal_audio(1.2)
	if _hud != null:
		if _hud.has_method("set_blackout_alpha"):
			_hud.call("set_blackout_alpha", 0.0)
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", false)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if _lumi != null:
		if _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "")
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", false)
	_enable_touch_controls()
	if _hud != null:
		_hud.show_toast("The Awakening", "Beneath the ancient boughs, a quiet spirit opens her eyes.", 3.6)


func _wait_memory_beat(seconds: float) -> bool:
	_advance_beat = false
	var elapsed := 0.0
	while elapsed < seconds and not _advance_beat:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		elapsed += get_process_delta_time()
	return is_inside_tree()


func _on_memory_vignette_requested(_memory_id: String, title: String, lines: Array, image_path: String) -> void:
	if _in_cinematic or lines.is_empty():
		return
	_play_memory_vignette(title, lines, image_path)


func _play_memory_vignette(title: String, lines: Array, image_path: String) -> void:
	_in_cinematic = true
	_skip_cinematic = false
	_advance_beat = false
	PillowfortGamepad.clear_controls()
	AudioManager.set_memory_mode(true)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	var anchor := _lumi.global_position if _lumi != null else Vector3(240.0, 3.5, 0.0)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(anchor.x, anchor.y + 1.2, 22.0), 12.2)
		_camera.call("set_cinematic_target", Vector3(anchor.x, anchor.y + 1.0, 22.0), 9.2, 1.1)

	if _hud != null and _hud.has_method("show_memory_vignette"):
		_hud.call("show_memory_vignette", "Memory Fragment  •  " + title, str(lines[0]), image_path)
		_hud.flash_screen(Color(1.0, 0.92, 0.66), 0.34)

	for i in range(lines.size()):
		if i > 0 and _hud != null and _hud.has_method("set_memory_vignette_line"):
			_hud.call("set_memory_vignette_line", str(lines[i]))
		if not await _wait_memory_beat(3.8):
			AudioManager.set_memory_mode(false)
			return

	_in_cinematic = false
	AudioManager.set_memory_mode(false)
	if _hud != null and _hud.has_method("hide_memory_vignette"):
		_hud.call("hide_memory_vignette")
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_enable_touch_controls()


func _on_ancient_flower_cinematic_requested(flower_node: Node3D) -> void:
	if _in_cinematic:
		return
	_play_ancient_flower_cinematic(flower_node)


func _play_ancient_flower_cinematic(flower_node: Node3D) -> void:
	_in_cinematic = true
	_skip_cinematic = false
	PillowfortGamepad.clear_controls()

	var flower_pos := flower_node.global_position if (flower_node != null and is_instance_valid(flower_node)) else (_lumi.global_position if _lumi != null else Vector3(531.0, 7.0, 0.0))
	var start_lumi_pos := _lumi.global_position if _lumi != null else flower_pos

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", true)
		_hud.call("set_cinematic_caption", "The luminous ancient flower unfolds its crystalline petals to Lumi's spirit...")

	if flower_node != null and is_instance_valid(flower_node) and flower_node.has_method("trigger_cinematic_bloom"):
		flower_node.call("trigger_cinematic_bloom")
	AudioManager.play_sfx("flower_chime", -2.0, 1.06)

	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(_camera.global_position.x, _camera.global_position.y, 22.0), _camera.size)
		_camera.call("set_cinematic_target", Vector3(flower_pos.x, flower_pos.y + 1.5, 22.0), 7.6, 1.8)

	if not await _wait_cinematic(1.75):
		return

	# Beat 2: Lumi floats gently upward as her ethereal glass wings unfurl in iridescent light
	if not _skip_cinematic:
		if _lumi != null and _lumi.has_method("trigger_wing_cinematic_unfurl"):
			_lumi.call("trigger_wing_cinematic_unfurl", 3.4)
		AudioManager.play_sfx("unlock", -1.5, 1.04)
		if _hud != null:
			_hud.flash_screen(Color(0.68, 0.99, 1.0), 0.42)
			_hud.call("set_cinematic_caption", "A memory of flight awakens — translucent glass wings unfurl from her light.")
		# Gently levitate Lumi slightly above the glowing petals
		var lift_t := 0.0
		while lift_t < 2.1 and not _skip_cinematic:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			lift_t += get_process_delta_time()
			if _lumi != null and is_instance_valid(_lumi):
				var ease_h := sin(clampf(lift_t / 2.1, 0.0, 1.0) * PI) * 0.85
				_lumi.global_position = Vector3(start_lumi_pos.x, start_lumi_pos.y + ease_h, 0.0)

	# Beat 3: Camera pulls back gracefully to reveal the glowing exit terrace
	if not _skip_cinematic:
		if _camera != null and _camera.has_method("set_cinematic_target"):
			_camera.call("set_cinematic_target", Vector3(flower_pos.x + 2.2, flower_pos.y + 2.4, 22.0), 12.8, 1.4)
		if _hud != null and _hud.has_method("set_cinematic_caption"):
			var touch := DisplayServer.is_touchscreen_available()
			var hint := "Tap Jump again in mid-air to soar on glass wings." if touch else "Press Space or Z again in mid-air to soar on glass wings."
			_hud.call("set_cinematic_caption", "Spiritual Double Jump Awakened  •  " + hint)
		if not await _wait_cinematic(1.85):
			return

	# Clean handoff back to player (also reached immediately on skip)
	_in_cinematic = false
	if _lumi != null and is_instance_valid(_lumi):
		_lumi.global_position = Vector3(start_lumi_pos.x, start_lumi_pos.y, 0.0)
		_lumi.reset_physics_interpolation()
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", false)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", false)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")

	GameState.unlock_ability(
		"double_jump",
		"Spiritual Double Jump",
		"Press Jump in mid-air to unfurl Lumi's ethereal glass wings."
	)
	_enable_touch_controls()


func _on_memory_tree_cinematic_requested(tree_node: Node3D) -> void:
	if _in_cinematic:
		if tree_node != null and is_instance_valid(tree_node) and tree_node.has_method("finalize_chamber_open"):
			tree_node.call("finalize_chamber_open")
		return
	_play_memory_tree_cinematic(tree_node)


func _play_memory_tree_cinematic(tree_node: Node3D) -> void:
	_in_cinematic = true
	_skip_cinematic = false
	PillowfortGamepad.clear_controls()

	var tree_pos := tree_node.global_position if (tree_node != null and is_instance_valid(tree_node)) else Vector3(1192.0, 14.0, -3.8)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", true)
		_hud.call("set_cinematic_caption", "All three ancient roots glow as one, pouring starlight into the Memory Tree's heart...")
		_hud.flash_screen(Color(1.0, 0.90, 0.56), 0.36)

	if tree_node != null and is_instance_valid(tree_node) and tree_node.has_method("trigger_chamber_opening_cinematic"):
		tree_node.call("trigger_chamber_opening_cinematic")

	# Beat 1: Frame the Central Chamber doors parting amidst expanding golden light waves
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(_camera.global_position.x, _camera.global_position.y, 22.0), _camera.size)
		_camera.call("set_cinematic_target", Vector3(tree_pos.x, tree_pos.y + 4.8, 22.0), 15.2, 1.45)

	if not await _wait_cinematic(2.6):
		return

	# Beat 2: Pull back gracefully to showcase falling golden leaves, glowing roots & the open Central Chamber
	if not _skip_cinematic:
		if _camera != null and _camera.has_method("set_cinematic_target"):
			_camera.call("set_cinematic_target", Vector3(tree_pos.x, tree_pos.y + 7.2, 22.0), 21.5, 1.05)
		if _hud != null:
			_hud.flash_screen(Color(0.58, 0.98, 1.0), 0.28)
			_hud.call("set_cinematic_caption", "Golden leaves drift through expanding waves of light as the Central Chamber opens.")
		if not await _wait_cinematic(2.8):
			return

	# Beat 3: Return focus gently to Lumi and reveal the ascending golden updraft into Region 08
	if not _skip_cinematic:
		if _camera != null and _camera.has_method("set_cinematic_target"):
			_camera.call("set_cinematic_target", Vector3(tree_pos.x, tree_pos.y + 7.5, 22.0), 15.0, 1.4)
		if _hud != null and _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "A radiant updraft rises from the tree's heart — the way to the Heart of the Forgotten is open.")
		if not await _wait_cinematic(2.2):
			return

	# Clean handoff back to gameplay (also reached immediately on skip)
	_in_cinematic = false
	if tree_node != null and is_instance_valid(tree_node) and tree_node.has_method("finalize_chamber_open"):
		tree_node.call("finalize_chamber_open")
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", false)
		_hud.show_toast("Central Chamber Opened", "Ride the golden heart updraft inside the Memory Tree to reach Region 08.", 4.5)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_enable_touch_controls()


func _on_broken_necklace_cinematic_requested(chamber_node: Node3D) -> void:
	if _in_cinematic:
		return
	_play_broken_necklace_ending(chamber_node)


func _on_ending_cinematic_requested() -> void:
	if _in_cinematic:
		return
	var chambers := get_tree().get_nodes_in_group("broken_necklace_chamber")
	var chamber: Node3D = chambers[0] as Node3D if not chambers.is_empty() else null
	_play_broken_necklace_ending(chamber)


func _wait_ending_beat(seconds: float, min_hold: float = 0.65) -> bool:
	_advance_beat = false
	var elapsed := 0.0
	while elapsed < seconds:
		if elapsed >= min_hold and _advance_beat:
			break
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		elapsed += get_process_delta_time()
	_advance_beat = false
	return is_inside_tree()


func _play_broken_necklace_ending(chamber_node: Node3D) -> void:
	_in_cinematic = true
	_ending_lock_skip = true
	_skip_cinematic = false
	_advance_beat = false
	_active_chamber = chamber_node
	PillowfortGamepad.clear_controls()

	if _hud != null and _hud.has_method("clear_tutorial_cue"):
		_hud.call("clear_tutorial_cue")

	var necklace_pos := Vector3(1436.2, 56.2, 0.0)
	var stop_pos := Vector3(1435.0, 56.48, 0.0)
	if chamber_node != null and is_instance_valid(chamber_node):
		if chamber_node.has_method("get_necklace_world_position"):
			necklace_pos = chamber_node.call("get_necklace_world_position")
		if chamber_node.has_method("get_approach_stop_position"):
			stop_pos = chamber_node.call("get_approach_stop_position")

	if _lumi != null:
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", true)
		if _lumi.has_method("set_cinematic_facing"):
			_lumi.call("set_cinematic_facing", 1.0 if stop_pos.x >= _lumi.global_position.x else -1.0)
		if _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "ending_approach")

	if _hud != null:
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_cinematic_bars_visible"):
			_hud.call("set_cinematic_bars_visible", true)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "Deep inside the ancient tree, a faint golden gleam rests beneath the roots...")

	# Beat 1: The environment becomes silent as Lumi slowly approaches the buried golden object
	AudioManager.fade_to_silence(3.4)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(_camera.global_position.x, _camera.global_position.y, 22.0), _camera.size)
		_camera.call("set_cinematic_target", Vector3((stop_pos.x + necklace_pos.x) * 0.5, stop_pos.y + 1.0, 22.0), 8.6, 0.75)

	if _lumi != null and is_instance_valid(_lumi):
		var start_p := _lumi.global_position
		var dist := absf(stop_pos.x - start_p.x)
		var walk_dur := clampf(dist / 0.95, 2.2, 4.4)
		var wt := 0.0
		while wt < walk_dur:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			wt += get_process_delta_time()
			var frac := clampf(wt / walk_dur, 0.0, 1.0)
			var smooth := frac * frac * (3.0 - 2.0 * frac)
			if _lumi != null and is_instance_valid(_lumi):
				_lumi.global_position = Vector3(
					lerpf(start_p.x, stop_pos.x, smooth),
					stop_pos.y,
					0.0
				)
				if _lumi.has_method("set_cinematic_velocity"):
					_lumi.call("set_cinematic_velocity", Vector3(0.9, 0.0, 0.0))
		if _lumi != null and is_instance_valid(_lumi):
			_lumi.global_position = stop_pos
			_lumi.reset_physics_interpolation()
			if _lumi.has_method("set_cinematic_velocity"):
				_lumi.call("set_cinematic_velocity", Vector3.ZERO)
			if _lumi.has_method("set_cinematic_facing"):
				_lumi.call("set_cinematic_facing", 1.0)

	# Beat 2: Lumi's eyes fill with tears as the camera moves smoothly closer to her face
	if _lumi != null and is_instance_valid(_lumi):
		if _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "ending_tears")
		if _lumi.has_method("trigger_awakening_tear"):
			_lumi.call("trigger_awakening_tear")
	if _camera != null and _camera.has_method("set_cinematic_target"):
		_camera.call("set_cinematic_target", Vector3(stop_pos.x + 0.12, stop_pos.y + 0.72, 22.0), 4.2, 0.58)
	if _hud != null and _hud.has_method("set_cinematic_caption"):
		_hud.call("set_cinematic_caption", "Silence settles over the chamber. Tears gather softly in Lumi's eyes.")
	if not await _wait_ending_beat(3.8, 1.2):
		return

	if _lumi != null and is_instance_valid(_lumi) and _lumi.has_method("trigger_awakening_tear"):
		_lumi.call("trigger_awakening_tear")

	# Beat 3: Close-up detail of the broken golden necklace engraved with crescent + three vertical lines
	if _hud != null and _hud.has_method("show_relic_closeup"):
		_hud.call(
			"show_relic_closeup",
			"Evidence 01  •  Mother's Broken Necklace",
			"A fractured golden pendant engraved with a crescent symbol crossed by three vertical lines.",
			"res://assets/textures/broken_necklace_closeup.png"
		)
	if _hud != null and _hud.has_method("set_cinematic_caption"):
		_hud.call("set_cinematic_caption", "")
	if not await _wait_ending_beat(4.8, 1.4):
		return
	if _hud != null and _hud.has_method("hide_relic_closeup"):
		_hud.call("hide_relic_closeup")
	if not await _wait_ending_beat(0.8, 0.4):
		return

	# Beat 4: Fragmented memory vision — Mother, Father, and an unidentified distant shadow
	AudioManager.set_memory_mode(true)
	AudioManager.fade_music(-11.0, 2.2)
	if _hud != null and _hud.has_method("show_memory_vignette"):
		_hud.call(
			"show_memory_vignette",
			"Fragmented Memory",
			"Her mother's warm smile... her father beside her... and far in the mist, an unidentified shadow.",
			"res://assets/textures/memory_broken_necklace.png"
		)
		_hud.flash_screen(Color(1.0, 0.92, 0.66), 0.24)
	if not await _wait_ending_beat(6.2, 1.8):
		return
	if _hud != null and _hud.has_method("hide_memory_vignette"):
		_hud.call("hide_memory_vignette")
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", true)
	if not await _wait_ending_beat(0.9, 0.4):
		return

	# Beat 5: Lumi holds the broken necklace against her chest + Persian Dialogue Lines 1 & 2
	if chamber_node != null and is_instance_valid(chamber_node) and chamber_node.has_method("set_necklace_picked_up"):
		chamber_node.call("set_necklace_picked_up", true)
	if _lumi != null and is_instance_valid(_lumi):
		if _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "ending_hold_necklace")
		if _lumi.has_method("trigger_awakening_tear"):
			_lumi.call("trigger_awakening_tear")
	if _camera != null and _camera.has_method("set_cinematic_target"):
		_camera.call("set_cinematic_target", Vector3(stop_pos.x + 0.08, stop_pos.y + 0.66, 22.0), 4.0, 0.6)

	if _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "لومی", "«مامان... این گردنبند توئه...»", false)
	if not await _wait_ending_beat(4.8, 1.2):
		return

	if _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "لومی", "«پس چرا اینجا پیداش کردم؟»", false)
	if not await _wait_ending_beat(4.8, 1.2):
		return

	# Beat 6: A distant whisper appears
	AudioManager.play_sfx("flower_chime", -11.0, 0.72)
	if _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "نجوای دوردست", "«لومی... هنوز برای فهمیدن حقیقت زوده...»", true)
	if not await _wait_ending_beat(5.4, 1.4):
		return

	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")
	if not await _wait_ending_beat(0.8, 0.4):
		return

	# Beat 7: The necklace begins to glow warmly & an ancient passage opens beneath the tree
	AudioManager.play_sfx("sanctuary", -5.5, 0.88)
	if _lumi != null and is_instance_valid(_lumi) and _lumi.has_method("set_awakening_phase"):
		_lumi.call("set_awakening_phase", "ending_necklace_glow")
	if chamber_node != null and is_instance_valid(chamber_node) and chamber_node.has_method("trigger_necklace_glow"):
		chamber_node.call("trigger_necklace_glow", 2.0)
	if _hud != null:
		_hud.flash_screen(Color(1.0, 0.90, 0.54), 0.34)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "The broken golden necklace begins to glow warmly against Lumi's heart...")
	if _camera != null and _camera.has_method("set_cinematic_target"):
		_camera.call("set_cinematic_target", Vector3(stop_pos.x + 1.8, stop_pos.y + 1.2, 22.0), 9.4, 0.62)
	if not await _wait_ending_beat(2.8, 1.0):
		return

	AudioManager.play_sfx("unlock", -4.0, 0.82)
	if chamber_node != null and is_instance_valid(chamber_node) and chamber_node.has_method("open_ancient_passage"):
		chamber_node.call("open_ancient_passage")
	if _hud != null and _hud.has_method("set_cinematic_caption"):
		_hud.call("set_cinematic_caption", "Beneath the ancient roots, a hidden passage slowly opens into luminous depths.")
	if not await _wait_ending_beat(4.2, 1.4):
		return

	# Beat 8: Lumi looks back toward the forest
	if _lumi != null and is_instance_valid(_lumi):
		if _lumi.has_method("set_cinematic_facing"):
			_lumi.call("set_cinematic_facing", -1.0)
		if _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "ending_look_back")
	if _camera != null and _camera.has_method("set_cinematic_target"):
		_camera.call("set_cinematic_target", Vector3(stop_pos.x - 1.2, stop_pos.y + 1.8, 22.0), 12.6, 0.48)
	if _hud != null and _hud.has_method("set_cinematic_caption"):
		_hud.call("set_cinematic_caption", "Lumi looks back one last time toward the quiet emerald forest...")
	if not await _wait_ending_beat(4.4, 1.4):
		return

	# Beat 9: Fade slowly to complete black
	AudioManager.fade_to_silence(3.2)
	if _hud != null:
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "")
		if _hud.has_method("set_cinematic_bars_visible"):
			_hud.call("set_cinematic_bars_visible", false)
		if _hud.has_method("fade_blackout"):
			_hud.call("fade_blackout", 1.0, 3.2)
	if not await _wait_ending_beat(3.6, 1.2):
		return

	# Beat 10: Save Evidence 01, mark Chapter 01 complete, unlock Chapter 02 (without generating it),
	# and display «پایان فصل اول» on the black screen
	GameState.save_evidence("evidence_01")
	GameState.unlock_chapter(2)
	if _hud != null and _hud.has_method("show_chapter_end_card"):
		_hud.call("show_chapter_end_card", "«پایان فصل اول»")
	GameState.record_chapter_complete()

	if not await _wait_ending_beat(2.6, 0.8):
		return
	if _hud != null and _hud.has_method("reveal_chapter_end_actions"):
		_hud.call("reveal_chapter_end_actions")

	_in_cinematic = false
	_ending_lock_skip = false


func _on_continue_after_ending() -> void:
	_in_cinematic = false
	_ending_lock_skip = false
	AudioManager.restore_normal_audio(2.2)
	if _hud != null:
		if _hud.has_method("set_blackout_alpha"):
			_hud.call("set_blackout_alpha", 0.0)
		if _hud.has_method("set_cinematic_bars_visible"):
			_hud.call("set_cinematic_bars_visible", true)
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", false)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if _lumi != null and is_instance_valid(_lumi):
		if _lumi.has_method("set_awakening_phase"):
			_lumi.call("set_awakening_phase", "")
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", false)
	_enable_touch_controls()


func _on_performance_profile_changed(_eff_tier: int, _sec_scale: float, _shadow_tier: int, _half_res: bool) -> void:
	if not is_inside_tree():
		return
	_apply_quality()


func _apply_quality() -> void:
	PerfManager.apply_to_scene(self, _world_env, 22.0, 54.0)
	var eff_tier := PerfManager.get_effective_quality_tier()
	if _depth_manager != null and _depth_manager.has_method("set_quality"):
		_depth_manager.call("set_quality", eff_tier)
	if _bokeh_system != null and _bokeh_system.has_method("set_quality"):
		_bokeh_system.call("set_quality", eff_tier)
	if _living_forest != null and _living_forest.has_method("set_quality"):
		_living_forest.call("set_quality", eff_tier)


func _enable_touch_controls() -> void:
	if _in_cinematic:
		return
	# Use our custom ergonomic MobileCombatControls on touch devices (avoid duplicate PillowfortGamepad overlay)
	PillowfortGamepad.clear_controls()
	if _hud != null and _hud.has_method("set_mobile_controls_enabled"):
		_hud.call("set_mobile_controls_enabled", true)


func _disable_touch_controls() -> void:
	PillowfortGamepad.clear_controls()
	if _hud != null and _hud.has_method("set_mobile_controls_enabled"):
		_hud.call("set_mobile_controls_enabled", false)


func _on_combat_hit_feedback(_world_pos: Vector3, heavy: bool, dir_x: float) -> void:
	if _camera != null:
		if _camera.has_method("trigger_combat_impulse"):
			_camera.call("trigger_combat_impulse", dir_x, 0.45 if heavy else 0.22)
		if heavy and _camera.has_method("trigger_heavy_zoom"):
			_camera.call("trigger_heavy_zoom", 0.45)


func _on_shield_parry(_world_pos: Vector3) -> void:
	if _camera != null and _camera.has_method("trigger_dodge_pulse"):
		_camera.call("trigger_dodge_pulse")
	if _hud != null:
		_hud.flash_screen(Color(1.0, 0.92, 0.62), 0.28)
		_hud.show_toast("دفع بلورین!", "پالس نور روحانی بازتاب یافت.", 1.8)


func _on_ultimate_started() -> void:
	if _camera != null and _camera.has_method("trigger_heavy_zoom"):
		_camera.call("trigger_heavy_zoom", 2.8)
	if _hud != null:
		_hud.flash_screen(Color(1.0, 0.92, 0.88), 0.26)
		if _hud.has_method("show_persian_dialogue"):
			_hud.call("show_persian_dialogue", "نجوای مادر", "«نترس عزیزم... من کنارتم.»", true)


func _on_ultimate_finished() -> void:
	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")


func _wire_boss_arena() -> void:
	var arenas := get_tree().get_nodes_in_group("boss_arena")
	if arenas.is_empty():
		return
	var arena: Node3D = arenas[0] as Node3D
	if arena == null:
		return
	var boss_node: Variant = arena.get("boss")
	if boss_node != null and boss_node is Node3D:
		var bn := boss_node as Node3D
		if bn.has_signal("intro_requested"):
			bn.connect("intro_requested", _on_boss_intro_requested)
		if bn.has_signal("purification_ending_requested"):
			bn.connect("purification_ending_requested", _on_boss_purification_requested)


func _on_boss_intro_requested(boss_node: Node3D) -> void:
	if _in_cinematic or boss_node == null or not is_instance_valid(boss_node):
		return
	_play_boss_intro_cinematic(boss_node)


func _play_boss_intro_cinematic(boss_node: Node3D) -> void:
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_danger_level(0.75)
	AudioManager.duck_ambience(-8.0, 3.2)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", true)
		_hud.call("set_cinematic_caption", "جنگل در سکوتی عمیق فرو می‌رود... مه تاریک میان درختان گرد می‌آید.")

	var bpos := boss_node.global_position
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(_camera.global_position.x, _camera.global_position.y, 22.0), _camera.size)
		_camera.call("set_cinematic_target", Vector3(bpos.x - 1.5, bpos.y + 3.8, 22.0), 15.5, 1.3)

	if not await _wait_cinematic(1.8):
		return
	if not _skip_cinematic:
		AudioManager.play_combat_sfx_3d("boss_roar", bpos, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.90, 0.02)
		if _hud != null and _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "«نگهبان نفرین‌شده جنگل»")
		if not await _wait_cinematic(2.2):
			return

	_in_cinematic = false
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", false)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	if boss_node != null and is_instance_valid(boss_node) and boss_node.has_method("finish_intro_and_begin_fight"):
		boss_node.call("finish_intro_and_begin_fight")
	_enable_touch_controls()


func _on_boss_purification_requested(boss_node: Node3D) -> void:
	if _in_cinematic or boss_node == null or not is_instance_valid(boss_node):
		return
	_play_boss_purification_ending(boss_node)


func _play_boss_purification_ending(boss_node: Node3D) -> void:
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_danger_level(0.0)
	AudioManager.set_memory_mode(true)

	var bpos := boss_node.global_position
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _hud != null:
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "لومی به آرامی دست کوچکش را بر بلور نفرین‌شده نگهبان می‌گذارد...")

	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(_camera.global_position.x, _camera.global_position.y, 22.0), _camera.size)
		_camera.call("set_cinematic_target", Vector3(bpos.x - 1.2, bpos.y + 2.4, 22.0), 9.6, 1.1)

	# Lumi gently approaches the exhausted Guardian
	if _lumi != null and is_instance_valid(_lumi):
		var start_p := _lumi.global_position
		var stop_p := Vector3(bpos.x - 2.1, bpos.y + 0.48, 0.0)
		var t := 0.0
		while t < 1.8 and not _skip_cinematic:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			t += get_process_delta_time()
			var f := clampf(t / 1.8, 0.0, 1.0)
			_lumi.global_position = start_p.lerp(stop_p, f * f * (3.0 - 2.0 * f))

	# Golden light spreads through the enormous roots & thousands of luminous butterflies emerge
	var pt := 0.0
	while pt < 2.2 and not _skip_cinematic:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		pt += get_process_delta_time()
		var frac := clampf(pt / 2.2, 0.0, 1.0)
		if boss_node != null and is_instance_valid(boss_node) and boss_node.has_method("apply_purification_visual"):
			boss_node.call("apply_purification_visual", frac)
		if randf() < 0.35:
			CombatVFX.spawn_purification_butterfly(bpos + Vector3(randf_range(-2.2, 2.2), randf_range(0.8, 4.5), 0.0), false, 0.0)

	if boss_node != null and is_instance_valid(boss_node) and boss_node.has_method("apply_purification_visual"):
		boss_node.call("apply_purification_visual", 1.0)
	CombatVFX.spawn_light_explosion_wave(bpos + Vector3(0.0, 2.4, 0.0), 6.5)

	# The purified Guardian speaks in Persian (Gandom)
	var lines := [
		"«دختر کوچک نور...»",
		"«مادرت یک بار جان این جنگل را نجات داد.»",
		"«و حالا تو مرا نجات دادی...»",
	]
	for line in lines:
		if _skip_cinematic:
			break
		if _hud != null and _hud.has_method("show_persian_dialogue"):
			_hud.call("show_persian_dialogue", "نگهبان جنگل", line, false)
		if not await _wait_cinematic(3.4):
			return

	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")

	# Open hidden passage to Region 08 Broken Necklace chamber & save boss completion permanently
	for arena in get_tree().get_nodes_in_group("boss_arena"):
		if is_instance_valid(arena) and arena.has_method("open_exit_passage"):
			arena.call("open_exit_passage")
	GameState.mark_boss_defeated()

	_in_cinematic = false
	AudioManager.set_memory_mode(false)
	AudioManager.restore_normal_audio(1.8)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", false)
		_hud.show_toast("نگهبان پاکسازی شد", "گذرگاه کهن به سوی گردنبند شکسته گشوده شد.", 4.5)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_enable_touch_controls()


func _on_near_death_dodge() -> void:
	if _camera != null and _camera.has_method("trigger_dodge_pulse"):
		_camera.trigger_dodge_pulse()
	if _hud != null:
		_hud.flash_screen(Color(0.55, 0.98, 1.0), 0.30)
		_hud.show_toast("گریز روحانی", "زمان برای لحظه‌ای آرام می‌گیرد.", 1.8)


func _on_rest_state_changed(is_resting: bool) -> void:
	if _camera != null and _camera.has_method("set_resting"):
		_camera.set_resting(is_resting)


func _on_hidden_state_changed(is_hidden: bool) -> void:
	if _hud != null:
		_hud.set_hidden_indicator(is_hidden)


func _on_hurt_flash() -> void:
	if _camera != null and _camera.has_method("trigger_hurt_shake"):
		_camera.trigger_hurt_shake()
	if _hud != null:
		# Soft emotional mist tint rather than harsh red arcade flash
		_hud.flash_screen(Color(0.76, 0.68, 0.88), 0.16)


func _on_lumi_landed(_world_pos: Vector3, heavy: bool) -> void:
	if _camera != null and _camera.has_method("trigger_landing_impact"):
		_camera.call("trigger_landing_impact", 0.92 if heavy else 0.34)


func _on_safe_illumination_changed(is_safe_lit: bool) -> void:
	if _hud != null and _hud.has_method("set_energy_recharging"):
		_hud.call("set_energy_recharging", is_safe_lit)


func _on_interact_prompt(text: String) -> void:
	if _hud != null:
		_hud.set_interact_prompt(text)


func _on_respawn_requested() -> void:
	if _lumi != null and _lumi.has_method("respawn_at_sanctuary"):
		_lumi.respawn_at_sanctuary()


func _on_return_to_title() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
