extends Node3D
## Chapter 02 ("The Garden of Silver Threads" — «فصل دوم؛ باغ تارهای نقره‌ای»)
## Complete cinematic chapter orchestrator:
## - Wires Lumi, ForestCamera (expanded 2,740u bounds), HUD, ParallaxLayers, Bokeh, LivingForest
## - Spawns persistent Golden Butterfly guide companion leading Lumi from the ancient root passage
## - Manages 12 interconnected regions with smooth region streaming/visibility culling
## - Plays Persian RTL Chapter 02 opening continuity, ability tutorials, Arachna's 4-phase boss intro,
##   and emotional purification ending (Evidence 02 + Chapter 03 unlock).

const REGIONS := [
	{"name": "The Silent Passage", "name_fa": "گذرگاه خاموش", "sub": "در پسِ ریشه‌های کهنِ گشوده‌شده، نور طلایی جنگل آرام‌آرام به مهتابِ سردِ نقره‌ای بدل می‌شود.", "min_x": -30.0, "max_x": 220.0},
	{"name": "The Dewlight Gardens", "name_fa": "باغ‌های نورِ شبنم", "sub": "قطره‌های عظیم و شفاف شبنم و گل‌های درخشان، نور مهتاب را میان تارهای ابریشمی می‌تابانند.", "min_x": 220.0, "max_x": 440.0},
	{"name": "The Hanging Canopy", "name_fa": "تاجِ آویزان", "sub": "جنگلی عمودی و سر به فلک کشیده از شاخه‌های درهم‌تنیده، پل‌های ابریشمی و سکوهای معلق در مهتاب.", "min_x": 440.0, "max_x": 660.0},
	{"name": "The Abandoned Nursery", "name_fa": "مهدِ متروک", "sub": "سکونتگاهی خاموش در دل درختانِ توخالی؛ جایی که گهواره‌های خالی و جعبه‌موسیقی‌ها هنوز نجوا می‌کنند.", "min_x": 660.0, "max_x": 880.0},
	{"name": "The Mirror Lake", "name_fa": "دریاچه‌ی آینه", "sub": "دریاچه‌ای تاریک و آرام که ماهِ نقره‌ایِ غول‌پیکر و سازه‌هایی ناپیدا در دنیای بالا را بازتاب می‌دهد.", "min_x": 880.0, "max_x": 1120.0},
	{"name": "The Flooded Cathedral", "name_fa": "کلیسای غرق‌شده", "sub": "کلیسایی باشکوه و متروک زیر آب‌های نقره‌ای؛ با پنجره‌های شکسته، مرمرهای درخشان و ریشه‌های سرکش.", "min_x": 1120.0, "max_x": 1350.0},
	{"name": "The Forest of Lost Voices", "name_fa": "جنگل صداهای گمشده", "sub": "جنگلی مرموز و شبانه که در هزاران تارِ نقره‌ای‌اش، گفتگوها و نجواهای دوردستِ گذشته زنده مانده‌اند.", "min_x": 1350.0, "max_x": 1590.0},
	{"name": "The Silver Observatory", "name_fa": "رصدخانه‌ی نقره‌ای", "sub": "رصدخانه‌ای کهن پیرامون درختی نقره‌ای و عظیم؛ با حلقه‌های آسمانی چرخان، عدسی‌های شیشه‌ای و آسمان پرستاره.", "min_x": 1590.0, "max_x": 1830.0},
	{"name": "The Black Silk Labyrinth", "name_fa": "هزارتوی ابریشم سیاه", "sub": "هزارتویی گسترده از ابریشمِ سیاهِ فاسد و درختان سفیدِ درهم‌پیچیده؛ آتشدان‌ها و نشانه‌ها راهت را روشن نگه می‌دارند.", "min_x": 1830.0, "max_x": 2050.0},
	{"name": "The Fallen Knight", "name_fa": "شوالیه‌ی سقوط‌کرده", "sub": "میدان نبردی فراموش‌شده معلق میان درختان عظیمِ ابریشم‌پوش؛ جایی که شوالیه‌ی تارهای سیاه در بند ایستاده است.", "min_x": 2050.0, "max_x": 2300.0},
	{"name": "The Queen's Memories", "name_fa": "خاطراتِ ملکه", "sub": "دره‌ای آرام و اندوهگین پیش از رویارویی نهایی؛ جایی که گذشته‌ی غم‌انگیز آراخنا در مهتاب آشکار می‌شود.", "min_x": 2300.0, "max_x": 2530.0},
	{"name": "The Palace of Silver Threads", "name_fa": "کاخِ تارهای نقره‌ای", "sub": "کاخی باشکوه معلق بر فراز پرتگاه بی‌پایانِ مهتابی؛ ساخته از تارهای ابریشم، ریشه‌های سفید و بلورهای درخشان.", "min_x": 2530.0, "max_x": 2760.0},
]

var _lumi: CharacterBody3D
var _camera: Camera3D
var _hud: CanvasLayer
var _world_env: WorldEnvironment
var _dir_light: DirectionalLight3D
var _depth_manager: Node3D
var _bokeh_system: Node3D
var _living_forest: Node3D
var _soundscape: Node3D
var _visibility_optimizer: RegionVisibilityOptimizer
var _world_builder: Chapter02WorldBuilder
var _butterfly: Ch2GoldenButterfly

var _in_cinematic: bool = false
var _skip_cinematic: bool = false
var _can_skip_cinematic: bool = true
var _active_region_idx: int = -1
var _active_cue_id: String = ""
var _passage_light_t: float = -1.0

# Section 10: Memory Vision full-screen spiritual transition overlay (CanvasLayer 5, below HUD 10)
var _mv_layer: CanvasLayer = null
var _mv_rect: ColorRect = null
var _mv_mat: ShaderMaterial = null
var _mv_amount: float = 0.0
var _mv_wave_radius: float = 0.0
var _mv_wave_expanding: bool = false

# Section 27: Second Major Story Clue ("Evidence 02 — The Stranger's Ring")
var _cottage_cinematic: Ch2CottageMemoryCinematic = null
var _familiar_golden_fragment: Ch2Region1112.Ch2FamiliarGoldenFragment = null
var _cottage_rain_player: AudioStreamPlayer = null

# Section 28: Chapter Ending ("The Crystal Mountains at Dawn" & Chapter 03 Unlock)
var _ending_cinematic: Ch2ChapterEndingCinematic = null

var _living_forest_script: Script = preload("res://scripts/living_forest_simulation.gd")
var _soundscape_script: Script = preload("res://scripts/ambient_soundscape_3d.gd")


func _ready() -> void:
	GameState.active_chapter = 2
	GameState.prepare_chapter_02_start(false)

	_lumi = get_node_or_null("Lumi")
	_camera = get_node_or_null("ForestCamera")
	_hud = get_node_or_null("HUD")
	_world_env = get_node_or_null("WorldEnvironment")
	_dir_light = get_node_or_null("DirectionalLight3D")
	_depth_manager = get_node_or_null("ParallaxLayers")
	_bokeh_system = get_node_or_null("CinematicBokeh")

	# Expand camera world bounds for Chapter 02's 155+ screen-widths
	if _camera != null:
		_camera.set("world_min_x", 4.0)
		_camera.set("world_max_x", 2745.0)
		_camera.set("world_min_y", -32.0)
		_camera.set("world_max_y", 112.0)

	# Initialize true on-demand Region Streaming (only active +/- 1 regions ever loaded in memory!)
	_world_builder = Chapter02WorldBuilder.new()
	_world_builder.name = "Chapter02World"
	add_child(_world_builder)
	_world_builder.init_streaming()
	_world_builder.region_loaded.connect(_on_region_loaded)
	_world_builder.region_unloaded.connect(_on_region_unloaded)

	var spawn_x := GameState.get_active_spawn_pos().x
	var start_region_idx := _find_region_index_for_x(spawn_x)
	_active_region_idx = start_region_idx
	_world_builder.stream_around_region(start_region_idx)

	_build_memory_vision_overlay()

	# Section 27: Dedicated full-screen childhood cottage memory & Stranger's Ring cinematic overlay
	_cottage_cinematic = Ch2CottageMemoryCinematic.new()
	_cottage_cinematic.name = "Ch2CottageMemoryCinematic"
	add_child(_cottage_cinematic)

	# Section 28: Dedicated Chapter Ending cinematic overlay (Crystal Mountains at Dawn & Chapter 03 unlock)
	_ending_cinematic = Ch2ChapterEndingCinematic.new()
	_ending_cinematic.name = "Ch2ChapterEndingCinematic"
	_ending_cinematic.return_to_title_requested.connect(_on_return_to_title)
	_ending_cinematic.continue_exploring_requested.connect(_on_continue_after_ending)
	add_child(_ending_cinematic)

	if GameState.boss_silver_loom_defeated and not GameState.has_evidence("evidence_02"):
		_spawn_familiar_golden_fragment(Vector3(SilverLoomBoss.ARENA_CENTER_X + 1.8, SilverLoomBoss.ARENA_FLOOR_Y + 1.35, 0.0))

	if _lumi != null:
		_lumi.global_position = GameState.get_active_spawn_pos()
		_lumi.reset_physics_interpolation()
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
		if _lumi.has_signal("silver_reflection_triggered"):
			_lumi.silver_reflection_triggered.connect(_on_silver_reflection)
		if _lumi.has_signal("memory_vision_toggled"):
			_lumi.memory_vision_toggled.connect(_on_memory_vision_toggled)
		if _lumi.has_signal("ultimate_cinematic_started"):
			_lumi.ultimate_cinematic_started.connect(_on_ultimate_started)
		if _lumi.has_signal("ultimate_cinematic_finished"):
			_lumi.ultimate_cinematic_finished.connect(_on_ultimate_finished)
		if _lumi.has_signal("respawned"):
			_lumi.respawned.connect(_on_lumi_respawned)

		# Section 07: Soft warm golden spiritual halo behind Lumi contrasting with cold silver moonlight,
		# illuminating nearby roots, silk strands, flowers, and water droplets via fw_gold_halo_pos
		# without blowing out Lumi's pearl-white face or UI.
		var lumi_halo := GoldenHalo3D.new()
		lumi_halo.name = "Ch2LumiGoldenAuraHalo"
		lumi_halo.position = Vector3(0.0, 0.22, -0.50)
		_lumi.add_child(lumi_halo)
		lumi_halo.setup(EnvironmentConfig.get_halo_config(2, "lumi_ch2"))

	# Spawn persistent mysterious Golden Butterfly companion
	_butterfly = Ch2GoldenButterfly.new()
	_butterfly.name = "GoldenButterflyGuide"
	add_child(_butterfly)
	_butterfly.setup(_lumi)

	CombatVFX.attach_to_world(self)
	_wire_major_boss()

	if _hud != null:
		_hud.resume_requested.connect(_enable_touch_controls)
		_hud.restart_requested.connect(_on_respawn_requested)
		_hud.title_requested.connect(_on_return_to_title)
		_hud.quality_toggled.connect(_apply_quality)
		if _hud.has_signal("continue_after_ending_requested"):
			_hud.continue_after_ending_requested.connect(_on_continue_after_ending)

	if not GameState.memory_vignette_requested.is_connected(_on_memory_vignette_requested):
		GameState.memory_vignette_requested.connect(_on_memory_vignette_requested)

	if _bokeh_system != null and _bokeh_system.has_method("setup"):
		_bokeh_system.call("setup", _camera, self)

	_living_forest = Node3D.new()
	_living_forest.name = "LivingForest"
	_living_forest.set_script(_living_forest_script)
	add_child(_living_forest)
	if _living_forest.has_method("setup"):
		_living_forest.call("setup", _lumi, _camera, self)

	AudioManager.set_active_chapter(2)
	AudioManager.set_memory_mode(false)
	AudioManager.set_danger_level(0.0)
	AudioManager.set_region("The Silent Passage")

	_soundscape = Node3D.new()
	_soundscape.name = "AmbientSoundscape3D"
	_soundscape.set_script(_soundscape_script)
	add_child(_soundscape)
	if _soundscape.has_method("setup"):
		_soundscape.call("setup", _lumi, _camera, self)

	# Visual Update 10/10: Bounded dynamic light budgeter for streamed Chapter 02 regions
	_visibility_optimizer = RegionVisibilityOptimizer.new()
	_visibility_optimizer.name = "RegionVisibilityOptimizer"
	add_child(_visibility_optimizer)
	_visibility_optimizer.setup(self, _camera, false)

	if not PerfManager.performance_profile_changed.is_connected(_on_performance_profile_changed):
		PerfManager.performance_profile_changed.connect(_on_performance_profile_changed)

	_apply_quality()
	GameState.start_auto_save()
	if _lumi != null:
		_update_silent_passage_lighting(_lumi.global_position.x)

	if not GameState.ch2_opening_seen and GameState.ch2_play_time_sec < 2.0:
		_play_ch2_opening_cinematic()
	else:
		_enable_touch_controls()
		if _hud != null:
			_hud.show_toast("فصل دوم؛ باغ تارهای نقره‌ای", "پروانه‌ی طلایی را میان تارهای نقره‌ای و قطره‌های خاطره دنبال کن.", 4.5)


func _find_region_index_for_x(lx: float) -> int:
	for i in range(REGIONS.size()):
		var reg: Dictionary = REGIONS[i]
		if lx >= float(reg["min_x"]) and lx < float(reg["max_x"]):
			return i
	return 0 if lx < float(REGIONS[0]["min_x"]) else (REGIONS.size() - 1)


func _on_region_loaded(region_idx: int, root: Node3D) -> void:
	match region_idx:
		0:
			if _world_builder.mother_echo_droplet != null and not _world_builder.mother_echo_droplet.mother_droplet_touched.is_connected(_on_mother_echo_droplet_touched):
				_world_builder.mother_echo_droplet.mother_droplet_touched.connect(_on_mother_echo_droplet_touched)
		4:
			if _world_builder.lake_reflection_spot != null and not _world_builder.lake_reflection_spot.reflection_moment_requested.is_connected(_on_lake_reflection_requested):
				_world_builder.lake_reflection_spot.reflection_moment_requested.connect(_on_lake_reflection_requested)
		7:
			if _world_builder.observatory_constellation_puzzle != null and not _world_builder.observatory_constellation_puzzle.constellation_aligned.is_connected(_on_observatory_constellation_aligned):
				_world_builder.observatory_constellation_puzzle.constellation_aligned.connect(_on_observatory_constellation_aligned)
		9:
			if _world_builder.fallen_knight_boss != null and not _world_builder.fallen_knight_boss.purification_requested.is_connected(_on_fallen_knight_purification_requested):
				_world_builder.fallen_knight_boss.purification_requested.connect(_on_fallen_knight_purification_requested)
		10:
			if _world_builder.silver_flower_crown_shrine != null and not _world_builder.silver_flower_crown_shrine.crown_discovered.is_connected(_on_silver_flower_crown_discovered):
				_world_builder.silver_flower_crown_shrine.crown_discovered.connect(_on_silver_flower_crown_discovered)
		11:
			_wire_major_boss()
	if _living_forest != null and _living_forest.has_method("populate_region_foliage"):
		_living_forest.call("populate_region_foliage", region_idx, root)
	if _bokeh_system != null and _bokeh_system.has_method("refresh_world_highlight_bokeh"):
		_bokeh_system.call("refresh_world_highlight_bokeh", self)
	if _visibility_optimizer != null and is_instance_valid(_visibility_optimizer):
		_visibility_optimizer.mark_lights_dirty()


func _on_region_unloaded(region_idx: int) -> void:
	if _living_forest != null and _living_forest.has_method("clear_region_foliage"):
		_living_forest.call("clear_region_foliage", region_idx)
	if _visibility_optimizer != null and is_instance_valid(_visibility_optimizer):
		_visibility_optimizer.mark_lights_dirty()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	_stop_cottage_rain_ambience()
	GameState.set_memory_vision_active(false)
	CombatVFX.cleanup_world()
	if PerfManager != null and PerfManager.performance_profile_changed.is_connected(_on_performance_profile_changed):
		PerfManager.performance_profile_changed.disconnect(_on_performance_profile_changed)
	AudioManager.set_boss_phase(0)
	AudioManager.set_ch2_ending_mode(false)
	AudioManager.set_danger_level(0.0)
	AudioManager.set_memory_mode(false)
	AudioManager.set_wing_glide_active(false)
	ForestWind.clear_lumi_state()
	PillowfortGamepad.clear_controls()
	GameState.stop_auto_save()


func _unhandled_input(event: InputEvent) -> void:
	if _in_cinematic:
		if _can_skip_cinematic and (event.is_action_pressed("jump") or event.is_action_pressed("interact") or event.is_action_pressed("pause") or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)):
			_skip_cinematic = true
		return
	if event.is_action_pressed("pause") and _hud != null:
		_hud.toggle_pause()
	elif event.is_action_pressed("memory_journal"):
		if _hud != null and _hud.has_method("toggle_memory_journal"):
			_hud.call("toggle_memory_journal")


func _process(delta: float) -> void:
	_update_memory_vision_overlay(delta)
	if _lumi == null or not is_instance_valid(_lumi):
		return
	if _hud != null and _hud.has_method("set_combat_cooldowns") and _lumi.has_method("get_all_ability_cooldowns"):
		_hud.call("set_combat_cooldowns", _lumi.call("get_all_ability_cooldowns"))

	# Feed Lumi's live golden aura position & intensity into ForestWind and dark reflective lakes
	var light_i: float = float(_lumi.call("get_light_intensity")) if _lumi.has_method("get_light_intensity") else 0.72
	ForestWind.update_lumi_state(_lumi.global_position, _lumi.velocity, light_i)
	Ch2EnvironmentProps.update_dark_lake_lumi(_lumi.global_position, light_i)

	var lx := _lumi.global_position.x
	_update_silent_passage_lighting(lx)
	for i in range(REGIONS.size()):
		var reg: Dictionary = REGIONS[i]
		if lx >= float(reg["min_x"]) and lx < float(reg["max_x"]):
			if i != _active_region_idx:
				_active_region_idx = i
				_update_region_culling(i)
				var rname := str(reg["name"])
				GameState.notify_region(str(reg["name_fa"]), str(reg["sub"]))
				AudioManager.set_region(rname)
				if _camera != null and _camera.has_method("set_region_profile"):
					_camera.call("set_region_profile", rname)
			break

	if not _in_cinematic:
		_update_ch2_tutorial_cues(lx)


func _update_silent_passage_lighting(lx: float) -> void:
	# Section 12: Gradually transition ambient & directional lighting from warm golden forest light
	# at the ancient root passage entrance (x <= 10) into cold silver moonlight deeper in (x >= 115).
	var target_t := clampf((lx - 10.0) / 105.0, 0.0, 1.0)
	if absf(target_t - _passage_light_t) < 0.004:
		return
	_passage_light_t = target_t
	var s := smoothstep(0.0, 1.0, target_t)

	var warm_cfg: Dictionary = EnvironmentConfig.get_lighting_config(2, "silent_passage_entrance")
	var moon_cfg: Dictionary = EnvironmentConfig.get_lighting_config(2, "default")

	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		env.background_color = (warm_cfg["bg_color"] as Color).lerp(moon_cfg["bg_color"], s)
		env.ambient_light_color = (warm_cfg["ambient_color"] as Color).lerp(moon_cfg["ambient_color"], s)
		env.ambient_light_energy = lerpf(float(warm_cfg["ambient_energy"]), float(moon_cfg["ambient_energy"]), s)
		env.fog_light_color = (warm_cfg["fog_color"] as Color).lerp(moon_cfg["fog_color"], s)

	if _dir_light != null:
		_dir_light.light_color = (warm_cfg["sun_color"] as Color).lerp(moon_cfg["sun_color"], s)
		_dir_light.light_energy = lerpf(float(warm_cfg["sun_energy"]), float(moon_cfg["sun_energy"]), s)


func _update_region_culling(active_idx: int) -> void:
	if _world_builder == null:
		return
	# True on-demand region streaming: unload regions outside active +/- 1 and load neighbors on demand
	_world_builder.stream_around_region(active_idx, 1)


func _update_ch2_tutorial_cues(lx: float) -> void:
	if _hud == null or not _hud.has_method("set_tutorial_cue"):
		return
	var touch := DisplayServer.is_touchscreen_available()
	var want_id := ""
	var title := ""
	var sub := ""

	if lx >= 452.0 and lx < 498.0 and (GameState.has_ability("spirit_thread") or GameState.has_ability("silver_grapple")):
		want_id = "ch2_spirit_thread_intro"
		title = "رشته‌ی روح — تابِ آغازین"
		sub = "دکمه‌ی «رشته» را نزدیک نقطه‌ی طلایی لمس کن؛ با A/D تاب بخور و با پرش رها شو" if touch else "کلید F را نزدیک نقطه‌ی طلایی بزن تا رشته‌ی روح ببندی؛ با A/D تاب بخور و با Space بپر"
	elif lx >= 534.0 and lx < 576.0 and (GameState.has_ability("spirit_thread") or GameState.has_ability("silver_grapple")):
		want_id = "ch2_spirit_thread_moving"
		title = "نقاط اتصال متحرک"
		sub = "زمان‌بندی کن و هنگام نزدیک شدن نقطه‌ی متحرک، دکمه‌ی «رشته» را لمس کن؛ مسیرهای بالا را نیز بگرد" if touch else "لحظه‌ی نزدیک شدن نقطه‌ی اتصال متحرک کلید F را بزن؛ با W بالا برو تا به مسیرهای پنهان تاجِ آویزان برسی"
	elif lx >= 576.0 and lx < 620.0 and (GameState.has_ability("spirit_thread") or GameState.has_ability("silver_grapple")):
		want_id = "ch2_spirit_thread_chain"
		title = "تاب‌های پیاپی در بلندا"
		sub = "در هوا از یک نقطه‌ی طلایی به نقطه‌ی بعدی رشته بزن؛ کلبه‌ی درختی متروک در مسیرِ بالایی پنهان است" if touch else "در میانهٔ پرواز کلید F را روی نقطه‌ی بعدی بزن تا تاب‌های پیاپی بسازی؛ کلبه‌ی متروک در شاخه‌های بالا نهفته است"
	elif lx >= 676.0 and lx < 742.0:
		want_id = "ch2_nursery_children"
		title = "کودکانِ فراموش‌شده"
		sub = "نیازی به حمله نیست؛ با نور روحانی، جعبه‌موسیقی یا لمس «تعامل» کنار هر کودک او را آرام کن" if touch else "به کودکانِ فراموش‌شده حمله نکن؛ با نور روحانی (C/E) یا نواختن جعبه‌موسیقی آنان را با مهربانی آرام کن"
	elif lx >= 814.0 and lx < 868.0 and not GameState.is_miniboss_defeated("silent_weaver"):
		want_id = "ch2_silent_weaver"
		title = "بافنده‌ی خاموش"
		sub = "از تله‌های ابریشمی بگریز و با «رشته» به سکوهای بالا برو تا سه بلور لنگرِ فاسد را بشکنی" if touch else "از تله‌های ابریشمی بگریز و با رشته‌ی روح (F) به سکوهای بالا برو تا سه بلور لنگرِ فاسد را درهم بشکنی"
	elif lx >= 898.0 and lx < 964.0 and GameState.has_ability("memory_vision"):
		want_id = "ch2_memory_vision"
		title = "دیدِ خاطره — دریاچه‌ی آینه"
		sub = "دکمه‌ی «خاطره» را لمس کن تا پل‌های نامرئی، سکوهای بازتاب‌یافته و ردپاهای روحانی آشکار شوند (لمس دوباره برای خاموش کردن)" if touch else "کلید V را بزن تا پل‌های نامرئی، سکوهای بازتاب‌یافته در آب و ردپاهای روحانی آشکار شوند (دوباره V برای خاموش کردن)"
	elif lx >= 964.0 and lx < 992.0:
		want_id = "ch2_mirror_spirits"
		title = "ارواحِ آینه‌ای"
		sub = "ارواحِ آینه‌ای حرکات اخیر تو را با اندکی تأخیر تقلید می‌کنند؛ با مسیر حرکت خودت جای آن‌ها را هدایت کن"
	elif lx >= 1150.0 and lx < 1262.0:
		want_id = "ch2_floodgates"
		title = "دروازه‌های سیلاب کلیسا"
		sub = "سه دروازه‌ی سیلاب را باز یا بسته کن تا سطح آبِ نقره‌ای بالا و پایین برود و سکوهای شناور را به مسیرهای پنهان برساند"
	elif lx >= 1268.0 and lx < 1330.0 and not GameState.is_miniboss_defeated("mirror_warden"):
		want_id = "ch2_mirror_warden"
		title = "نگهبان آینه"
		sub = "از حملات بازتابیِ تأخیردار بگریز و با دکمه‌ی «خاطره» نگهبانِ واقعی را از بازتاب‌های آبی‌اش تشخیص بده" if touch else "از حملات بازتابیِ تأخیردار بگریز و با دیدِ خاطره (V) پیکر واقعی نگهبان آینه را از بازتاب‌هایش تشخیص بده"
	elif lx >= 1370.0 and lx < 1445.0 and not GameState.is_puzzle_solved("ch2_puzzle_6"):
		want_id = "ch2_lost_voices_puzzle"
		title = "جنگل صداهای گمشده — ردپای صدای پدر"
		sub = "به صدای گرم پدر گوش بسپار یا حلقه‌های طلایی و لرزشِ رشته‌های نقره‌ای را دنبال کن و با [E] مسیر درست را برگزین" if not touch else "به صدای گرم پدر گوش بسپار یا حلقه‌های طلاییِ رشته‌ها را دنبال کن و «تعامل» را لمس کن"
	elif lx >= 1612.0 and lx <= 1732.0 and GameState.has_ability("silver_reflection") and not GameState.is_puzzle_solved("ch2_puzzle_7"):
		want_id = "ch2_silver_reflection"
		title = "بازتاب نقره‌ای — رصدخانه‌ی نقره‌ای"
		sub = "با سپر (۰.۲۲ ثانیه) پرتابه‌های جادویی را بازتاب بده یا با گوی روح / «تعامل» سه عدسی و آینه‌ی بلوری را تراز کن" if touch else "با سپر الهی (L در ۰.۲۲ ثانیه) پرتابه‌ها را بازتاب بده یا با گوی روح (J) و [E] سه عدسی و آینه‌ی بلوری را برای تراز صورت فلکی تنظیم کن"
	elif lx >= 1864.0 and lx < 1990.0:
		want_id = "ch2_black_silk_labyrinth"
		title = "هزارتوی ابریشم سیاه — نگهبانانِ بیوه‌سیاه"
		sub = "آتشدان‌های نقره‌ای را روشن کن و زرهِ ابریشم سیاهِ نگهبانان را با بازتاب نقره‌ای (سپر) یا نور روحانی بشکن؛ میان‌بُرها از سوی دیگر باز می‌شوند" if touch else "آتشدان‌های نقره‌ای را روشن کن و زرهِ ابریشم سیاهِ نگهبانان را با بازتاب نقره‌ای (L) یا نور روحانی (C/V) بشکن؛ میان‌بُرها از سوی دیگر باز می‌شوند"
	elif lx >= 2168.0 and lx < 2270.0 and not GameState.is_miniboss_defeated("knight_of_black_threads"):
		want_id = "ch2_fallen_knight"
		title = "شوالیه‌ی تارهای سیاه"
		sub = "سه لنگرِ تارهای سیاه را با «رشته»، «بازتاب نقره‌ای» و «دیدِ خاطره» نابود کن تا شوالیه از بند رها شود" if touch else "سه لنگرِ تارهای سیاه را با رشته‌ی روح (F)، بازتاب نقره‌ای (L) و دیدِ خاطره (V) نابود کن تا شوالیه از بند رها شود"

	if want_id != _active_cue_id:
		_active_cue_id = want_id
		if want_id.is_empty():
			_hud.call("clear_tutorial_cue")
		else:
			_hud.call("set_tutorial_cue", title, sub)


func _wait_cinematic(seconds: float) -> bool:
	var t := 0.0
	while t < seconds and not _skip_cinematic:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		t += get_process_delta_time()
	return true


func _play_ch2_opening_cinematic() -> void:
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	GameState.ch2_opening_seen = true
	GameState.save_checkpoint()

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", true)
		_hud.call("set_cinematic_caption", "فصل دوم؛ باغ تارهای نقره‌ای")

	# Position Golden Butterfly emerging from the ancient root passage behind Lumi
	var start_pos := _lumi.global_position if _lumi != null else Vector3(6.0, 1.2, 0.0)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.global_position = Vector3(start_pos.x - 3.6, start_pos.y + 2.2, 0.2)
		_butterfly.set_cinematic_guide(true, start_pos + Vector3(-1.4, 2.0, 0.35))

	if not await _wait_cinematic(2.4):
		return

	# Beat 1: Immediately after discovering the broken golden necklace & purifying the Cursed Guardian,
	# the Guardian opens an ancient passage concealed behind enormous tree roots.
	if not _skip_cinematic:
		AudioManager.play_sfx("unlock", -5.0, 0.86)
		if _world_builder != null and _world_builder.has_method("open_ancient_root_passage"):
			_world_builder.open_ancient_root_passage()
		if _hud != null:
			_hud.call("set_cinematic_caption", "نگهبانِ رهاشده گذرگاهی کهن را در پسِ ریشه‌های عظیم درخت خاطرات می‌گشاید...")
		if _butterfly != null and is_instance_valid(_butterfly):
			_butterfly.set_cinematic_guide(true, start_pos + Vector3(0.4, 1.9, 0.45))
		if not await _wait_cinematic(3.0):
			return

	# Beat 2: The Golden Butterfly circles Lumi warmly and glides forward into the sunless forest
	if not _skip_cinematic:
		AudioManager.play_sfx("flower_chime", -7.0, 1.22)
		if _butterfly != null and is_instance_valid(_butterfly):
			_butterfly.set_cinematic_guide(true, start_pos + Vector3(5.6, 2.4, 0.3))
		if _hud != null:
			_hud.call("set_cinematic_caption", "پروانه‌ای طلایی از دلِ تاریکی سر برمی‌آورد و لومی را به جنگلی بی‌آفتاب فرا می‌خواند...")
		if not await _wait_cinematic(3.1):
			return

	# Beat 3: Establishing the sunless forest of silver threads & suspended memory droplets
	if not _skip_cinematic and _hud != null:
		_hud.call("set_cinematic_caption", "قرن‌هاست آفتاب از این باغ رفته؛ اما خاطراتِ ارواح هنوز در میلیون‌ها تارِ نقره‌ای و قطره‌های معلق می‌درخشند...")
		if not await _wait_cinematic(3.2):
			return

	_in_cinematic = false
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(false)
		_butterfly.trigger_warm_pulse()
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", false)
		_hud.show_toast("فصل دوم؛ باغ تارهای نقره‌ای", "پروانه‌ی طلایی را میان تارهای نقره‌ای و قطره‌های خاطره دنبال کن.", 4.8)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_enable_touch_controls()


func _wire_major_boss() -> void:
	if _world_builder == null or _world_builder.major_boss == null:
		return
	var b := _world_builder.major_boss
	if not b.intro_requested.is_connected(_on_boss_intro_requested):
		b.intro_requested.connect(_on_boss_intro_requested)
	if not b.purification_ending_requested.is_connected(_on_boss_purification_requested):
		b.purification_ending_requested.connect(_on_boss_purification_requested)
	if b.has_signal("phase_changed") and not b.phase_changed.is_connected(_on_boss_phase_changed):
		b.phase_changed.connect(_on_boss_phase_changed)
	if b.has_signal("darkness_foreshadow_requested") and not b.darkness_foreshadow_requested.is_connected(_on_darkness_foreshadow_requested):
		b.darkness_foreshadow_requested.connect(_on_darkness_foreshadow_requested)
	if b.has_signal("palace_collapse_changed") and not b.palace_collapse_changed.is_connected(_on_palace_collapse_changed):
		b.palace_collapse_changed.connect(_on_palace_collapse_changed)


func _on_boss_phase_changed(new_phase: int) -> void:
	AudioManager.set_boss_phase(new_phase)


func _on_palace_collapse_changed(intensity: float) -> void:
	if _world_builder != null and _world_builder.palace_of_silver_threads != null and is_instance_valid(_world_builder.palace_of_silver_threads):
		if _world_builder.palace_of_silver_threads.has_method("set_collapse_intensity"):
			_world_builder.palace_of_silver_threads.call("set_collapse_intensity", intensity)
	if intensity > 0.5 and _hud != null:
		_hud.flash_screen(Color(0.72, 0.28, 0.98), 0.28)


func _on_darkness_foreshadow_requested(boss_node: Node3D) -> void:
	if _in_cinematic or boss_node == null:
		return
	_play_darkness_foreshadow_moment(boss_node)


func _play_darkness_foreshadow_moment(boss_node: Node3D) -> void:
	## Section 25: First Sign of Lumi's Darkness (subtle narrative foreshadowing during Arachna Phase 4).
	## Arachna conjures a brief translucent illusion of Lumi's mother calling for help, which suddenly shatters.
	## For ~2 seconds Lumi's sadness briefly turns into anger (dark violet aura, blackened dress hem,
	## faint crimson eye reflection, dark floating ash, larger shadow), releasing an uncontrolled dark pulse
	## before immediately returning to normal and whispering «این... چی بود؟» as the golden butterfly approaches.
	_in_cinematic = true
	_skip_cinematic = false
	_can_skip_cinematic = false
	_disable_touch_controls()

	if is_instance_valid(boss_node) and boss_node.has_method("set_cinematic_paused"):
		boss_node.call("set_cinematic_paused", true)
	if _lumi != null:
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", true)
		_lumi.velocity = Vector3.ZERO

	var lpos := _lumi.global_position if _lumi != null else Vector3(2636.0, 12.1, 0.0)
	var bpos := boss_node.global_position if is_instance_valid(boss_node) else Vector3(2644.0, 12.1, 0.0)
	var dir_to_boss := 1.0 if (bpos.x >= lpos.x) else -1.0
	if _lumi != null:
		_lumi.set("facing", dir_to_boss)

	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(lpos.x + dir_to_boss * 2.2, lpos.y + 1.8, 22.0), 9.6, false)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_cinematic_skippable"):
			_hud.call("set_cinematic_skippable", false)
		_hud.call("set_cinematic_caption", "")

	# 1. Arachna conjures a brief translucent illusion of Lumi's mother calling for help
	var illusion_root := Node3D.new()
	illusion_root.name = "ArachnaMotherIllusion"
	add_child(illusion_root)
	var ill_pos := Vector3(lpos.x + dir_to_boss * 4.4, lpos.y + 1.9, 0.25)
	illusion_root.global_position = ill_pos

	var ill_mesh := MeshInstance3D.new()
	var iqm := QuadMesh.new()
	iqm.size = Vector2(2.6, 3.4)
	ill_mesh.mesh = iqm
	var imat := StandardMaterial3D.new()
	imat.albedo_color = Color(0.92, 0.86, 1.0, 0.72)
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	imat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	imat.cull_mode = BaseMaterial3D.CULL_DISABLED
	imat.emission_enabled = true
	imat.emission = Color(0.84, 0.76, 1.0)
	imat.emission_energy_multiplier = 2.1
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if ResourceLoader.exists("res://assets/textures/vfx/mother_silhouette.png"):
		var mtex: Texture2D = load("res://assets/textures/vfx/mother_silhouette.png")
		imat.albedo_texture = mtex
		imat.emission_texture = mtex
	ill_mesh.material_override = imat
	ill_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	illusion_root.add_child(ill_mesh)

	AudioManager.play_sfx("vo_ch2_mother_whisper", -2.0, 0.94)
	if _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "پژواکِ فریبنده‌ی مادر", "«لومی... کمکم کن...»", true)
	if not await _wait_cinematic(1.55):
		_cleanup_darkness_foreshadow_state(illusion_root, boss_node)
		return

	# 2. The illusion suddenly shatters!
	if _hud != null:
		if _hud.has_method("hide_persian_dialogue"):
			_hud.call("hide_persian_dialogue")
		_hud.flash_screen(Color(0.58, 0.28, 0.88), 0.26)
	AudioManager.play_sfx("crystal_chime", -3.0, 0.62)
	CombatVFX.spawn_dark_ink_burst(ill_pos, 1.65)
	CombatVFX.spawn_silver_reflection_burst(ill_pos)
	if is_instance_valid(illusion_root):
		illusion_root.queue_free()

	# 3. Lumi freezes — for ~2 seconds her sadness briefly turns into anger
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(lpos.x + dir_to_boss * 0.4, lpos.y + 1.15, 22.0), 6.8, false)
	if _lumi != null:
		if _lumi.has_method("set_dark_frozen_pose"):
			_lumi.call("set_dark_frozen_pose", true)
		if _lumi.has_method("set_darkness_foreshadow"):
			_lumi.call("set_darkness_foreshadow", 1.0)
	AudioManager.play_sfx("magic_energy", -5.5, 0.56)

	if not await _wait_cinematic(1.25):
		_cleanup_darkness_foreshadow_state(null, boss_node)
		return

	# 4. Lumi releases a powerful uncontrolled dark-violet energy pulse; surrounding silk trembles
	if _lumi != null and _lumi.has_method("release_uncontrolled_dark_pulse"):
		_lumi.call("release_uncontrolled_dark_pulse")
	if _world_builder != null and _world_builder.palace_of_silver_threads != null and is_instance_valid(_world_builder.palace_of_silver_threads):
		_world_builder.palace_of_silver_threads.set_palace_tremble(1.0)
	if is_instance_valid(boss_node) and boss_node.has_method("on_dark_pulse_tremor"):
		boss_node.call("on_dark_pulse_tremor")
	if _camera != null:
		if _camera.has_method("trigger_hurt_shake"):
			_camera.call("trigger_hurt_shake")
		if _camera.has_method("start_cinematic_override"):
			_camera.call("start_cinematic_override", Vector3(lpos.x + dir_to_boss * 0.8, lpos.y + 1.35, 22.0), 8.2, false)
	if _hud != null:
		_hud.flash_screen(Color(0.369, 0.176, 0.549), 0.34)

	if not await _wait_cinematic(0.75):
		_cleanup_darkness_foreshadow_state(null, boss_node)
		return

	# 5. Immediately returns to her normal pearl-white spiritual appearance & looks at her hands with fear
	if _lumi != null:
		if _lumi.has_method("set_darkness_foreshadow"):
			_lumi.call("set_darkness_foreshadow", 0.0)
		if _lumi.has_method("set_dark_frozen_pose"):
			_lumi.call("set_dark_frozen_pose", false)
		if _lumi.has_method("set_fearful_hands_pose"):
			_lumi.call("set_fearful_hands_pose", true)

	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(true, lpos + Vector3(dir_to_boss * 0.95, 1.25, 0.45))
		_butterfly.trigger_warm_pulse()

	if _hud != null and _hud.has_method("show_persian_dialogue"):
		AudioManager.play_sfx("flower_chime", -9.5, 0.86)
		_hud.call("show_persian_dialogue", "لومی", "«این... چی بود؟»", true)

	if not await _wait_cinematic(2.65):
		_cleanup_darkness_foreshadow_state(null, boss_node)
		return

	_cleanup_darkness_foreshadow_state(null, boss_node)


func _cleanup_darkness_foreshadow_state(illusion_root: Node3D, boss_node: Node3D) -> void:
	if illusion_root != null and is_instance_valid(illusion_root):
		illusion_root.queue_free()
	if _lumi != null and is_instance_valid(_lumi):
		if _lumi.has_method("set_darkness_foreshadow"):
			_lumi.call("set_darkness_foreshadow", 0.0)
		if _lumi.has_method("set_dark_frozen_pose"):
			_lumi.call("set_dark_frozen_pose", false)
		if _lumi.has_method("set_fearful_hands_pose"):
			_lumi.call("set_fearful_hands_pose", false)
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", false)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(false)
	if _hud != null:
		if _hud.has_method("hide_persian_dialogue"):
			_hud.call("hide_persian_dialogue")
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", false)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if boss_node != null and is_instance_valid(boss_node) and boss_node.has_method("set_cinematic_paused"):
		boss_node.call("set_cinematic_paused", false)
	_in_cinematic = false
	_can_skip_cinematic = true
	_enable_touch_controls()


func _on_boss_intro_requested(boss_node: Node3D) -> void:
	if _in_cinematic or boss_node == null:
		return
	_play_boss_intro(boss_node)


func _play_boss_intro(boss_node: Node3D) -> void:
	## Section 23 & 24: Emotional cinematic introduction in The Palace of Silver Threads.
	## Automatically secures the retry checkpoint directly before the boss intro (Sanctuary 218),
	## allows skipping after the first attempt, and transitions seamlessly into Arachna's 4-phase fight.
	GameState.activate_sanctuary(218, "محرابِ آستانه‌ی کاخِ تارهای نقره‌ای", Vector3(2574.0, 12.2, 0.0))

	_in_cinematic = true
	_skip_cinematic = false
	var can_skip := GameState.ch2_arachna_intro_seen
	_can_skip_cinematic = can_skip
	_disable_touch_controls()
	AudioManager.set_memory_mode(true)
	AudioManager.set_danger_level(0.35)

	var bpos := boss_node.global_position
	var lpos := _lumi.global_position if _lumi != null else Vector3(bpos.x - 16.0, bpos.y, 0.0)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3((lpos.x + bpos.x) * 0.5 + 3.0, bpos.y + 3.6, 22.0), 14.8, false)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_cinematic_skippable"):
			_hud.call("set_cinematic_skippable", can_skip)
		_hud.call("set_cinematic_caption", "در قلبِ کاخِ تارهای نقره‌ای، میان میلیون‌ها پیله‌ی شفاف، «آراخنا» بر تختِ مهتابی نشسته است...")
	if not await _wait_cinematic(2.6):
		return

	# Arachna speaks (Persian, RTL, Gandom font):
	var arachna_lines := [
		"«چه خاطرات زیبایی داری، دختر کوچک...»",
		"«آن‌ها را به من بده.»",
		"«در عوض، دیگر هیچ‌وقت دلتنگ نخواهی شد.»",
	]
	if not _skip_cinematic and _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(bpos.x - 1.5, bpos.y + 4.4, 22.0), 11.4, false)
	for line in arachna_lines:
		if _skip_cinematic:
			break
		AudioManager.play_sfx("flower_chime", -9.0, 0.68)
		if _hud != null and _hud.has_method("show_persian_dialogue"):
			_hud.call("show_persian_dialogue", "آراخنا؛ ملکه عنکبوت‌های سایه‌ای", line, false)
		if not await _wait_cinematic(2.8):
			return

	# Lumi holds her broken necklace and replies (Persian, RTL, Gandom font):
	if not _skip_cinematic:
		if _camera != null and _camera.has_method("start_cinematic_override"):
			_camera.call("start_cinematic_override", Vector3(lpos.x + 1.2, lpos.y + 1.6, 22.0), 8.6, false)
		if _butterfly != null and is_instance_valid(_butterfly):
			_butterfly.trigger_warm_pulse()
		AudioManager.play_sfx("sanctuary", -7.0, 1.18)
		if _hud != null:
			_hud.flash_screen(Color(1.0, 0.92, 0.68), 0.22)
			if _hud.has_method("set_cinematic_caption"):
				_hud.call("set_cinematic_caption", "لومی گردنبند شکسته‌ی مادرش را در دستان کوچکش می‌فشارد...")
		if not await _wait_cinematic(1.5):
			return

	var lumi_lines := [
		"«اگه دیگه دلتنگشون نشم...»",
		"«از کجا بفهمم چقدر دوستشون داشتم؟»",
	]
	for line in lumi_lines:
		if _skip_cinematic:
			break
		if _hud != null and _hud.has_method("show_persian_dialogue"):
			_hud.call("show_persian_dialogue", "لومی", line, false)
		if not await _wait_cinematic(2.8):
			return

	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")

	# Mark intro as seen so subsequent attempts can skip the cinematic immediately!
	if not GameState.ch2_arachna_intro_seen:
		GameState.ch2_arachna_intro_seen = true
		GameState.save_checkpoint()

	# The palace begins trembling — the queen rises!
	AudioManager.set_memory_mode(false)
	AudioManager.set_danger_level(0.86)
	if _world_builder != null and _world_builder.palace_of_silver_threads != null and is_instance_valid(_world_builder.palace_of_silver_threads):
		_world_builder.palace_of_silver_threads.set_palace_tremble(1.0)
	if not _skip_cinematic:
		AudioManager.play_sfx("boss_slam", -2.5, 0.78)
		if _camera != null and _camera.has_method("start_cinematic_override"):
			_camera.call("start_cinematic_override", Vector3(bpos.x - 4.5, bpos.y + 4.8, 22.0), 16.4, false)
		if _hud != null:
			_hud.flash_screen(Color(0.58, 0.36, 0.94), 0.26)
			if _hud.has_method("set_cinematic_caption"):
				_hud.call("set_cinematic_caption", "کاخِ تارهای نقره‌ای به لرزه درمی‌آید... ملکه از تختِ مهتابی برمی‌خیزد!")
		if is_instance_valid(boss_node) and boss_node.has_method("rise_for_battle"):
			boss_node.call("rise_for_battle")
		if not await _wait_cinematic(1.1):
			return
		if not _skip_cinematic:
			AudioManager.play_sfx("boss_roar", -3.0, 0.88)
			CombatVFX.spawn_light_explosion_wave(bpos + Vector3(0.0, 4.2, 0.0), 9.0)
			if not await _wait_cinematic(1.9):
				return

	if _world_builder != null and _world_builder.palace_of_silver_threads != null and is_instance_valid(_world_builder.palace_of_silver_threads):
		_world_builder.palace_of_silver_threads.set_palace_tremble(0.18)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	_in_cinematic = false
	_can_skip_cinematic = true
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	if boss_node != null and is_instance_valid(boss_node) and boss_node.has_method("finish_intro_and_begin_fight"):
		boss_node.call("finish_intro_and_begin_fight")
	AudioManager.set_boss_phase(1)
	_enable_touch_controls()


func _on_boss_purification_requested(boss_node: Node3D) -> void:
	if _in_cinematic or boss_node == null:
		return
	_play_ch2_ending_cinematic(boss_node)


func _spawn_placed_silver_flower_crown(world_pos: Vector3) -> Node3D:
	## Section 26: Miniature silver flower crown placed gently beside Arachna by Lumi.
	var crown_root := Node3D.new()
	crown_root.name = "PlacedSilverFlowerCrown"
	add_child(crown_root)
	crown_root.global_position = world_pos

	var silver_vine_mat := StandardMaterial3D.new()
	silver_vine_mat.albedo_color = Color(0.92, 0.96, 1.0)
	silver_vine_mat.metallic = 0.78
	silver_vine_mat.roughness = 0.22
	silver_vine_mat.emission_enabled = true
	silver_vine_mat.emission = Color(0.84, 0.92, 1.0)
	silver_vine_mat.emission_energy_multiplier = 1.9

	var petal_mat := StandardMaterial3D.new()
	petal_mat.albedo_color = Color(0.96, 0.94, 1.0)
	petal_mat.emission_enabled = true
	petal_mat.emission = Color(0.92, 0.90, 1.0)
	petal_mat.emission_energy_multiplier = 2.6
	petal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var wreath := MeshInstance3D.new()
	var wtm := TorusMesh.new()
	wtm.inner_radius = 0.30
	wtm.outer_radius = 0.37
	wtm.rings = 24
	wreath.mesh = wtm
	wreath.material_override = silver_vine_mat
	wreath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown_root.add_child(wreath)

	for fi in range(7):
		var ang := (float(fi) / 7.0) * TAU
		var fl := MeshInstance3D.new()
		var fsp := SphereMesh.new()
		fsp.radius = 0.095
		fsp.height = 0.14
		fl.mesh = fsp
		fl.position = Vector3(cos(ang) * 0.34, 0.06, sin(ang) * 0.34)
		fl.scale = Vector3(1.2, 0.72, 1.2)
		fl.material_override = petal_mat
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crown_root.add_child(fl)

	var light := OmniLight3D.new()
	light.light_color = Color(0.94, 0.96, 1.0)
	light.light_energy = 1.45
	light.omni_range = 7.0
	light.light_cull_mask = 1
	light.position = Vector3(0.0, 0.4, 0.2)
	crown_root.add_child(light)
	return crown_root


func _play_ch2_ending_cinematic(boss_node: Node3D) -> void:
	## Section 26: Emotional Boss Purification Cinematic in The Palace of Silver Threads.
	_in_cinematic = true
	_skip_cinematic = false
	_can_skip_cinematic = true
	_disable_touch_controls()
	AudioManager.set_boss_phase(0)
	AudioManager.set_danger_level(0.0)
	AudioManager.set_memory_mode(true)
	if _world_builder != null and _world_builder.palace_of_silver_threads != null and is_instance_valid(_world_builder.palace_of_silver_threads):
		_world_builder.palace_of_silver_threads.set_palace_tremble(0.0)

	var bpos := Vector3(SilverLoomBoss.ARENA_CENTER_X, SilverLoomBoss.ARENA_FLOOR_Y, 0.0)
	if is_instance_valid(boss_node):
		bpos = Vector3(boss_node.global_position.x, SilverLoomBoss.ARENA_FLOOR_Y, 0.0)
		if boss_node.has_method("begin_collapse_pose"):
			boss_node.call("begin_collapse_pose")
	if _lumi != null:
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", true)
		if _lumi.has_method("set_darkness_foreshadow"):
			_lumi.call("set_darkness_foreshadow", 0.0)
		_lumi.velocity = Vector3.ZERO
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(bpos.x - 1.2, bpos.y + 2.6, 22.0), 11.4, false)
	if _hud != null:
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "آراخنا میان تارهای نقره‌ایِ گسسته فرو می‌افتد...")

	# 1. Her dark outer shell dissolves into violet mist, revealing her original gentle spiritual form
	AudioManager.play_sfx("flower_chime", -6.0, 0.72)
	var dt_acc := 0.0
	while dt_acc < 2.4 and not _skip_cinematic:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		dt_acc += get_process_delta_time()
		var frac := clampf(dt_acc / 2.4, 0.0, 1.0)
		if is_instance_valid(boss_node) and boss_node.has_method("dissolve_dark_shell_to_spiritual_form"):
			boss_node.call("dissolve_dark_shell_to_spiritual_form", frac)
		if randf() < 0.24:
			CombatVFX.spawn_dark_ink_burst(bpos + Vector3(randf_range(-1.8, 1.8), randf_range(0.8, 3.8), 0.1), 0.65)
	if is_instance_valid(boss_node) and boss_node.has_method("dissolve_dark_shell_to_spiritual_form"):
		boss_node.call("dissolve_dark_shell_to_spiritual_form", 1.0)

	# 2. Arachna quietly asks in Persian (Gandom font, RTL)
	var arachna_q := [
		"«اگه خاطراتش رو رها کنم...»",
		"«دیگه چطور صورتش رو به یاد بیارم؟»",
	]
	for q_line in arachna_q:
		if _skip_cinematic:
			break
		if _hud != null and _hud.has_method("show_persian_dialogue"):
			_hud.call("show_persian_dialogue", "آراخنا", q_line, true)
		if not await _wait_cinematic(2.9):
			return

	# 3. Lumi gently approaches Arachna and places the miniature silver flower crown beside her
	if not _skip_cinematic:
		if _hud != null:
			if _hud.has_method("hide_persian_dialogue"):
				_hud.call("hide_persian_dialogue")
			if _hud.has_method("set_cinematic_caption"):
				_hud.call("set_cinematic_caption", "لومی آرام به او نزدیک می‌شود و تاج کوچک گل‌های نقره‌ای را کنار ملکه می‌گذارد...")
		if _camera != null and _camera.has_method("start_cinematic_override"):
			_camera.call("start_cinematic_override", Vector3(bpos.x - 1.4, bpos.y + 1.8, 22.0), 8.6, false)
		var target_lumi_x := bpos.x - 2.65
		var walk_t := 0.0
		var start_lumi_pos := _lumi.global_position if _lumi != null else Vector3(target_lumi_x - 3.5, bpos.y, 0.0)
		if _lumi != null:
			_lumi.set("facing", 1.0 if target_lumi_x >= start_lumi_pos.x else -1.0)
		while walk_t < 1.55 and not _skip_cinematic:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			walk_t += get_process_delta_time()
			if _lumi != null and is_instance_valid(_lumi):
				var wf := smoothstep(0.0, 1.0, clampf(walk_t / 1.55, 0.0, 1.0))
				_lumi.global_position = Vector3(
					lerpf(start_lumi_pos.x, target_lumi_x, wf),
					lerpf(start_lumi_pos.y, bpos.y, wf),
					0.0
				)
				_lumi.set("facing", 1.0)
		AudioManager.play_sfx("flower_chime", -5.0, 1.18)
		_spawn_placed_silver_flower_crown(Vector3(bpos.x - 1.45, bpos.y + 0.14, 0.35))
		CombatVFX.spawn_flower_impact_burst(Vector3(bpos.x - 1.45, bpos.y + 0.35, 0.35), 0.75, Color(0.95, 0.97, 1.0, 1.0))
		if not await _wait_cinematic(0.85):
			return

	# 4. Lumi speaks gently in Persian (Gandom font, RTL)
	var lumi_reply := [
		"«شاید لازم نباشه همیشه صورتش رو یادت بمونه...»",
		"«کافیه یادت باشه چقدر دوستش داشتی.»",
	]
	for l_line in lumi_reply:
		if _skip_cinematic:
			break
		if _hud != null and _hud.has_method("show_persian_dialogue"):
			_hud.call("show_persian_dialogue", "لومی", l_line, false)
		if not await _wait_cinematic(3.1):
			return

	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")

	# 5. Arachna begins crying silver tears; thousands of trapped memories are released
	if is_instance_valid(boss_node) and boss_node.has_method("spawn_silver_tears"):
		boss_node.call("spawn_silver_tears")
	AudioManager.play_sfx("sanctuary", -4.0, 1.08)
	if _hud != null:
		_hud.flash_screen(Color(0.96, 0.98, 1.0), 0.22)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "اشک‌های نقره‌ایِ ملکه فرو می‌ریزد... هزاران خاطره‌ی اسیر از پیله‌ها آزاد می‌شوند و پس از قرن‌ها، پرتو گرمی از آفتاب به باغ می‌تابد...")
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(bpos.x, bpos.y + 4.4, 22.0), 15.6, false)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(true, bpos + Vector3(-1.4, 3.2, 0.6))
		_butterfly.trigger_warm_pulse()

	# Breathtaking purification release sequence:
	# - Millions of silver & golden particles fill the palace
	# - White butterflies emerge from darkness
	# - Corrupted silk becomes transparent
	# - Faint warm sunbeam enters the garden for the first time in centuries
	# - Arachna peacefully dissolves into silver light
	var release_t := 0.0
	var release_dur := 4.8
	while release_t < release_dur and not _skip_cinematic:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		release_t += get_process_delta_time()
		var frac := clampf(release_t / release_dur, 0.0, 1.0)
		if _world_builder != null and _world_builder.palace_of_silver_threads != null and is_instance_valid(_world_builder.palace_of_silver_threads):
			_world_builder.palace_of_silver_threads.set_purification_release(frac)
		if is_instance_valid(boss_node) and boss_node.has_method("dissolve_into_silver_light"):
			boss_node.call("dissolve_into_silver_light", clampf((frac - 0.18) / 0.82, 0.0, 1.0))
		# Gently warm the sunless garden's directional light as the first warm sunbeam enters
		if _dir_light != null:
			_dir_light.light_color = Color(0.75, 0.86, 1.0).lerp(Color(1.0, 0.92, 0.72), smoothstep(0.25, 1.0, frac) * 0.75)
			_dir_light.light_energy = lerpf(0.88, 1.12, smoothstep(0.25, 1.0, frac))
		if randf() < 0.30:
			CombatVFX.spawn_purification_butterfly(bpos + Vector3(randf_range(-5.5, 5.5), randf_range(0.8, 6.2), 0.0), false, 0.0)

	if _world_builder != null and _world_builder.palace_of_silver_threads != null and is_instance_valid(_world_builder.palace_of_silver_threads):
		_world_builder.palace_of_silver_threads.set_purification_release(1.0)
	if is_instance_valid(boss_node) and boss_node.has_method("dissolve_into_silver_light"):
		boss_node.call("dissolve_into_silver_light", 1.0)
	CombatVFX.spawn_light_explosion_wave(bpos + Vector3(0.0, 3.2, 0.0), 8.2)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(false)

	# 6. Section 27: Among the released memories, a familiar golden fragment descends for Lumi to touch
	GameState.mark_boss_defeated()
	var frag_pos := Vector3(bpos.x + 1.8, bpos.y + 1.35, 0.0)
	_spawn_familiar_golden_fragment(frag_pos)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(true, frag_pos + Vector3(0.0, 1.05, 0.35))
		_butterfly.trigger_warm_pulse()
	AudioManager.play_sfx("flower_chime", -4.5, 1.18)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(bpos.x + 0.4, bpos.y + 2.4, 22.0), 11.2, false)
	if _hud != null and _hud.has_method("set_cinematic_caption"):
		_hud.call("set_cinematic_caption", "در میان خاطراتِ آزادشده، قطعه‌ای طلایی و آشنا آرام در برابر لومی فرود می‌آید...")
	if not await _wait_cinematic(2.6):
		return

	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(false)
	if _hud != null:
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "")
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", false)
		var touch := DisplayServer.is_touchscreen_available()
		var hint := "به قطعه‌ی طلایی نزدیک شو یا «تعامل» را لمس کن." if touch else "به قطعه‌ی طلایی نزدیک شو یا کلید [E] را بزن."
		_hud.show_toast("قطعه‌ی طلایی آشنا", hint, 5.2)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_in_cinematic = false
	_can_skip_cinematic = true
	_enable_touch_controls()


func _spawn_familiar_golden_fragment(world_pos: Vector3) -> void:
	if _familiar_golden_fragment != null and is_instance_valid(_familiar_golden_fragment):
		_familiar_golden_fragment.queue_free()
	var frag := Ch2Region1112.create_familiar_golden_fragment(world_pos)
	add_child(frag)
	frag.fragment_touched.connect(_on_familiar_golden_fragment_touched)
	_familiar_golden_fragment = frag


func _on_familiar_golden_fragment_touched(frag_node: Node3D) -> void:
	if _in_cinematic or frag_node == null:
		return
	_play_evidence_02_cottage_memory_cinematic(frag_node)


func _start_cottage_rain_ambience() -> void:
	_stop_cottage_rain_ambience()
	if not ResourceLoader.exists("res://assets/audio/sfx_rain_cottage.wav"):
		return
	var stream: AudioStream = load("res://assets/audio/sfx_rain_cottage.wav")
	if stream == null:
		return
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	_cottage_rain_player = AudioStreamPlayer.new()
	_cottage_rain_player.name = "CottageRainAmbience"
	_cottage_rain_player.stream = stream
	_cottage_rain_player.volume_db = -7.5
	_cottage_rain_player.bus = AudioManager.BUS_AMBIENCE
	add_child(_cottage_rain_player)
	_cottage_rain_player.play()


func _stop_cottage_rain_ambience() -> void:
	if _cottage_rain_player != null and is_instance_valid(_cottage_rain_player):
		_cottage_rain_player.stop()
		_cottage_rain_player.queue_free()
	_cottage_rain_player = null


func _play_evidence_02_cottage_memory_cinematic(frag_node: Node3D) -> void:
	## Section 27: Second Major Story Clue ("Evidence 02 — The Stranger's Ring").
	## When Lumi touches the familiar golden fragment, transition into a cinematic memory
	## from the night her parents died inside her childhood cottage.
	_in_cinematic = true
	_skip_cinematic = false
	_can_skip_cinematic = GameState.has_evidence("evidence_02")
	_disable_touch_controls()
	AudioManager.set_danger_level(0.0)
	AudioManager.set_memory_mode(true)

	if _lumi != null:
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", true)
		_lumi.velocity = Vector3.ZERO
	if _hud != null:
		if _hud.has_method("set_cinematic_mode"):
			_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_cinematic_skippable"):
			_hud.call("set_cinematic_skippable", _can_skip_cinematic)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "")
		_hud.flash_screen(Color(1.0, 0.90, 0.58), 0.34)

	AudioManager.play_sfx("sanctuary", -4.5, 1.12)
	if not await _wait_cinematic(0.75):
		_stop_cottage_rain_ambience()
		return

	# 1. Enter the childhood cottage memory (warm fireplace, heavy rain outside, Arian & shadowed stranger)
	_start_cottage_rain_ambience()
	if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
		_cottage_cinematic.open_cottage_scene()
		_cottage_cinematic.set_caption("شبی بارانی در کلبه‌ی کودکیِ لومی... نور گرم شومینه بر میز چوبی می‌تابد و مردی با چهره‌ای پنهان در سایه روبه‌روی پدرش ایستاده است.")
	if not await _wait_cinematic(2.6):
		_stop_cottage_rain_ambience()
		return

	if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
		_cottage_cinematic.set_caption("")

	# 2. Exact Persian RTL dialogue (Gandom font):
	var cottage_dialogue := [
		{"speaker": "مرد ناشناس", "line": "«تو قول داده بودی دروازه رو باز کنی، آریان.»", "stranger": true, "dur": 3.4},
		{"speaker": "آریان", "line": "«وقتی فهمیدم بهایش چیه، دیگه نمی‌تونستم.»", "stranger": false, "dur": 3.4},
		{"speaker": "مرد ناشناس", "line": "«حتی برای نجات اون؟»", "stranger": true, "dur": 2.7},
		{"speaker": "آریان", "line": "«حتی برای اون.»", "stranger": false, "dur": 2.7},
	]
	for beat in cottage_dialogue:
		if _skip_cinematic:
			break
		if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
			_cottage_cinematic.show_dialogue(str(beat["speaker"]), str(beat["line"]), bool(beat["stranger"]))
		if not await _wait_cinematic(float(beat["dur"])):
			_stop_cottage_rain_ambience()
			return

	# 3. The stranger strikes the wooden table -> slow camera focus onto his silver ring
	if not _skip_cinematic:
		if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
			_cottage_cinematic.hide_dialogue()
			_cottage_cinematic.transition_to_ring_focus()
			_cottage_cinematic.set_caption("مرد ناشناس دستش را بر میز چوبی می‌کوبد...")
		AudioManager.play_sfx("table_strike", -1.5, 0.96)
		if not await _wait_cinematic(1.75):
			_stop_cottage_rain_ambience()
			return
		if not _skip_cinematic and _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
			_cottage_cinematic.set_caption("بر انگشتر نقره‌ای او، همان هلال ماه با سه خط عمودی نقش بسته است...")
		if not await _wait_cinematic(2.65):
			_stop_cottage_rain_ambience()
			return

	# 4. Three loud knocks echo through the cottage
	if not _skip_cinematic:
		if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
			_cottage_cinematic.set_caption("سه ضربه‌ی بلند در کلبه می‌پیچد...")
		var knock_pitches := [0.97, 0.94, 0.91]
		for ki in range(3):
			if _skip_cinematic:
				break
			AudioManager.play_sfx("door_knock", -0.5 + float(ki) * 0.4, knock_pitches[ki])
			if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
				_cottage_cinematic.trigger_knock_tremor(ki + 1)
			if not await _wait_cinematic(0.76 if ki < 2 else 0.58):
				_stop_cottage_rain_ambience()
				return

	# 5. The memory suddenly shatters!
	_stop_cottage_rain_ambience()
	AudioManager.play_sfx("memory_shatter", -1.0, 1.0)
	if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
		_cottage_cinematic.trigger_memory_shatter()
	if not await _wait_cinematic(0.68):
		if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
			_cottage_cinematic.close_immediately()
		return
	if _cottage_cinematic != null and is_instance_valid(_cottage_cinematic):
		_cottage_cinematic.close_immediately()

	# Consume the golden fragment inside the Silver Palace
	if is_instance_valid(frag_node) and frag_node.has_method("consume_with_burst"):
		frag_node.call("consume_with_burst")
	_familiar_golden_fragment = null

	# 6. Return to Lumi inside the Silver Palace
	var lpos := _lumi.global_position if _lumi != null else Vector3(SilverLoomBoss.ARENA_CENTER_X, SilverLoomBoss.ARENA_FLOOR_Y, 0.0)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		_camera.call("start_cinematic_override", Vector3(lpos.x, lpos.y + 1.35, 22.0), 7.8, false)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(true, lpos + Vector3(0.95, 1.35, 0.45))
		_butterfly.trigger_warm_pulse()
	if _hud != null:
		_hud.flash_screen(Color(0.98, 0.96, 0.90), 0.30)
	if not await _wait_cinematic(0.85):
		return

	# Lumi whispers (Persian, Gandom font, RTL):
	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		AudioManager.play_sfx("flower_chime", -9.0, 0.88)
		_hud.call("show_persian_dialogue", "لومی", "«بابا... تو اون مرد رو می‌شناختی؟»", true)
		if not await _wait_cinematic(3.2):
			return
	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")

	# Lumi looks at her mother's necklace
	if not _skip_cinematic and _hud != null and _hud.has_method("show_relic_closeup"):
		AudioManager.play_sfx("sanctuary", -6.5, 1.08)
		_hud.call(
			"show_relic_closeup",
			"سرنخ دوم؛ انگشتر مرد ناشناس",
			"لومی به گردنبند مادرش نگاه می‌کند... همان هلال ماه با سه خط عمودی.",
			"res://assets/textures/broken_necklace_closeup.png"
		)
		if not await _wait_cinematic(3.4):
			return
	if _hud != null and _hud.has_method("hide_relic_closeup"):
		_hud.call("hide_relic_closeup")

	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(false)

	# 7. Save Evidence 02 — The Stranger's Ring and transition seamlessly into Section 28: Chapter Ending
	GameState.save_evidence("evidence_02")
	await _play_ch2_chapter_ending_sequence()


func _play_ch2_chapter_ending_sequence() -> void:
	## Section 28: Chapter Ending ("The Crystal Mountains at Dawn")
	## 1. Golden butterfly leads Lumi to the edge of the silver palace.
	## 2. Far beyond the garden, enormous mountains covered in luminous crystals become visible
	##    with the first rays of dawn appearing behind them.
	## 3. Lumi looks toward the mountains, holds her broken golden necklace, and quietly says:
	##      «بابا... دارم میام پیدات کنم.»
	## 4. Camera slowly moves backward while released memories rise like thousands of floating stars.
	## 5. Fade gradually to black -> display «پایان فصل دوم» -> then «فصل سوم؛ غار قلب‌های بلورین».
	## 6. Unlock Chapter 03 menu slot in local save + main menu UI.
	_in_cinematic = true
	_skip_cinematic = false
	_can_skip_cinematic = GameState.chapter_2_completed
	_disable_touch_controls()
	AudioManager.set_boss_phase(0)
	AudioManager.set_danger_level(0.0)
	AudioManager.set_memory_mode(false)
	AudioManager.set_ch2_ending_mode(true)

	if _lumi != null:
		if _lumi.has_method("set_cinematic_control"):
			_lumi.call("set_cinematic_control", true)
		_lumi.velocity = Vector3.ZERO
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", true)
		if _hud.has_method("set_cinematic_skippable"):
			_hud.call("set_cinematic_skippable", _can_skip_cinematic)
		if _hud.has_method("set_cinematic_caption"):
			_hud.call("set_cinematic_caption", "پروانه‌ی طلایی آرام پیش می‌رود و لومی را به لبه‌ی کاخِ تارهای نقره‌ای هدایت می‌کند...")

	# 1. Golden butterfly leads Lumi across the palace floor to the eastern edge of the Silver Palace
	var start_lpos := _lumi.global_position if _lumi != null else Vector3(SilverLoomBoss.ARENA_CENTER_X, SilverLoomBoss.ARENA_FLOOR_Y, 0.0)
	var edge_pos := Vector3(2690.5, SilverLoomBoss.ARENA_FLOOR_Y, 0.0)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(true, edge_pos + Vector3(2.8, 2.3, 0.45))
		_butterfly.trigger_warm_pulse()
	if _lumi != null:
		_lumi.set("facing", 1.0)

	var walk_t := 0.0
	var walk_dur := 2.8
	while walk_t < walk_dur and not _skip_cinematic:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		walk_t += get_process_delta_time()
		var wf := smoothstep(0.0, 1.0, clampf(walk_t / walk_dur, 0.0, 1.0))
		if _lumi != null and is_instance_valid(_lumi):
			_lumi.global_position = Vector3(
				lerpf(start_lpos.x, edge_pos.x, wf),
				lerpf(start_lpos.y, edge_pos.y, wf),
				0.0
			)
			_lumi.set("facing", 1.0)
		if _camera != null and _camera.has_method("start_cinematic_override"):
			_camera.call("start_cinematic_override", Vector3(lerpf(start_lpos.x + 2.0, edge_pos.x + 3.5, wf), edge_pos.y + 2.4, 22.0), lerpf(9.6, 12.6, wf), false)
		# Gently warm the palace sky as the first rays of dawn approach
		if _dir_light != null:
			_dir_light.light_color = Color(0.86, 0.90, 0.98).lerp(Color(1.0, 0.90, 0.68), wf)
			_dir_light.light_energy = lerpf(1.02, 1.24, wf)

	if _hud != null and _hud.has_method("set_cinematic_caption"):
		_hud.call("set_cinematic_caption", "")

	# 2. Reveal the enormous crystal mountains & first rays of dawn far beyond the garden
	AudioManager.play_sfx("ch2_crystal_reflection", -6.5, 0.96)
	if _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		_ending_cinematic.open_dawn_vista()
		_ending_cinematic.set_caption("در دوردستِ باغ، کوه‌های عظیم و پوشیده از بلورهای درخشان پدیدار می‌شوند... و نخستین پرتوهای سپیده‌دم از پسِ قله‌ها سر می‌زنند.")
	if not await _wait_cinematic(3.6):
		return

	# 3. Lumi looks toward the mountains, holds her broken golden necklace, and quietly speaks (Gandom font, RTL)
	if not _skip_cinematic and _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		_ending_cinematic.set_caption("لومی به کوه‌های بلورین چشم می‌دوزد و گردنبند شکسته‌ی مادرش را در دست می‌فشارد...")
		if not await _wait_cinematic(1.75):
			return
		_ending_cinematic.set_caption("")
		AudioManager.play_sfx("ch2_spiritual_memory", -7.5, 1.02)
		_ending_cinematic.show_lumi_line("«بابا... دارم میام پیدات کنم.»")
		if not await _wait_cinematic(3.8):
			return

	# 4. Camera slowly moves backward as released memories rise into the sky like thousands of floating stars
	if not _skip_cinematic and _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		_ending_cinematic.hide_dialogue()
		_ending_cinematic.begin_camera_pullback_and_rising_stars()
		_ending_cinematic.set_caption("خاطراتِ آزادشده همچون هزاران ستاره‌ی شناور در آسمان سپیده‌دم اوج می‌گیرند...")
		AudioManager.play_sfx("ch2_silk_vibrate", -8.0, 1.08)
		if not await _wait_cinematic(4.6):
			return

	# 5. Fade gradually to black
	if _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		_ending_cinematic.fade_gradually_to_black(3.0)
	if not await _wait_cinematic(3.1):
		return

	# 6. Unlock Chapter 03 in local save + records (before displaying final titles)
	GameState.record_chapter_2_complete()

	# Display «پایان فصل دوم» in Marhey champagne-gold (#FFE6AC), RTL
	if _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		AudioManager.play_sfx("sanctuary", -8.5, 0.94)
		_ending_cinematic.show_end_of_chapter_2_title()
	if not await _wait_cinematic(3.0):
		return

	# Then display «فصل سوم؛ غار قلب‌های بلورین» in Marhey champagne-gold (#FFE6AC), RTL
	if _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		AudioManager.play_sfx("ch2_crystal_reflection", -7.5, 1.06)
		_ending_cinematic.show_chapter_3_teaser_title()
	if not await _wait_cinematic(2.6):
		return

	if _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		_ending_cinematic.reveal_final_actions()
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.set_cinematic_guide(false)
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	_in_cinematic = false
	_can_skip_cinematic = true


func _on_mother_echo_droplet_touched(droplet_node: Node3D) -> void:
	if _in_cinematic or droplet_node == null:
		return
	_play_mother_echo_beat(droplet_node)


func _play_mother_echo_beat(droplet_node: Node3D) -> void:
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_memory_mode(true)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _camera != null and _camera.has_method("set_emotional_focus"):
		_camera.call("set_emotional_focus", true)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.trigger_warm_pulse()

	# Play mother's gentle voice audio cue
	AudioManager.play_sfx("vo_ch2_mother_whisper", -2.5, 1.0)
	if _hud != null:
		_hud.flash_screen(Color(1.0, 0.94, 0.78), 0.22)

	if not await _wait_cinematic(0.85):
		return

	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "لومی", "«مامان؟»", false)
		if not await _wait_cinematic(2.1):
			return

	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "لومی", "«تو اینجایی؟»", false)
		if not await _wait_cinematic(2.2):
			return

	# Shatter the hanging water droplet into soft glowing particles
	if is_instance_valid(droplet_node) and droplet_node.has_method("shatter_into_particles"):
		droplet_node.call("shatter_into_particles")
	if _hud != null:
		_hud.flash_screen(Color(0.92, 0.96, 1.0), 0.20)
	if not await _wait_cinematic(1.45):
		return

	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")
	if _camera != null and _camera.has_method("set_emotional_focus"):
		_camera.call("set_emotional_focus", false)
	AudioManager.set_memory_mode(false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_in_cinematic = false
	_enable_touch_controls()


func _on_lake_reflection_requested(spot_node: Node3D) -> void:
	if _in_cinematic or spot_node == null:
		return
	_play_lake_reflection_moment(spot_node)


func _play_lake_reflection_moment(spot_node: Node3D) -> void:
	## Peaceful Mirror Lake moment: Lumi sits beside the lake and touches her reflection;
	## her reflection briefly continues moving after Lumi becomes still. No explanation is given.
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_memory_mode(true)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _camera != null and _camera.has_method("set_emotional_focus"):
		_camera.call("set_emotional_focus", true)

	# Beat 1: Lumi sits quietly by the mirror water and gently touches her reflection
	if is_instance_valid(spot_node) and spot_node.has_method("set_reflection_phase"):
		spot_node.call("set_reflection_phase", 1)
	AudioManager.play_sfx("flower_chime", -9.0, 0.92)
	if not await _wait_cinematic(2.2):
		return

	# Beat 2: Lumi becomes completely still — her reflection briefly continues moving on its own (unexplained)
	if not _skip_cinematic and is_instance_valid(spot_node) and spot_node.has_method("set_reflection_phase"):
		spot_node.call("set_reflection_phase", 2)
		if not await _wait_cinematic(2.9):
			return

	if is_instance_valid(spot_node) and spot_node.has_method("set_reflection_phase"):
		spot_node.call("set_reflection_phase", 0)
	if _camera != null and _camera.has_method("set_emotional_focus"):
		_camera.call("set_emotional_focus", false)
	AudioManager.set_memory_mode(false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_in_cinematic = false
	_enable_touch_controls()


func _on_observatory_constellation_aligned(constellation_node: Node3D) -> void:
	if _in_cinematic or constellation_node == null:
		return
	_play_observatory_constellation_beat(constellation_node)


func _play_observatory_constellation_beat(constellation_node: Node3D) -> void:
	## Region 08 Constellation Alignment reveal: frames the Crescent Crossed by Three Vertical Lines
	## constellation in the open Silver Observatory sky and displays Lumi's Persian realization.
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_memory_mode(true)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		var cpos := constellation_node.global_position
		_camera.call("start_cinematic_override", Vector3(cpos.x, cpos.y - 3.6, 22.0), 14.8, false)
	if _hud != null:
		_hud.flash_screen(Color(1.0, 0.95, 0.78), 0.24)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.trigger_warm_pulse()

	if not await _wait_cinematic(1.35):
		return

	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "لومی", "«این نشونه...»", false)
		if not await _wait_cinematic(2.3):
			return

	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "لومی", "«روی گردنبند مامان هم بود.»", false)
		if not await _wait_cinematic(2.9):
			return

	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")
	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	AudioManager.set_memory_mode(false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_in_cinematic = false
	_enable_touch_controls()


func _on_fallen_knight_purification_requested(knight_node: Node3D) -> void:
	if _in_cinematic or knight_node == null:
		return
	_play_fallen_knight_purification_beat(knight_node)


func _play_fallen_knight_purification_beat(knight_node: Node3D) -> void:
	## Region 10 Mini-Boss 03 Purification:
	## The Knight of Black Threads kneels, speaks in Persian (Gandom font):
	##   «پدرت هم زمانی این نشان را بر دست داشت...»
	##   «اما او تنها نگهبان دروازه نبود.»
	## Gives Lumi the Broken Silver Seal (saved to GameState) and unlocks Memory Fragment 06.
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_memory_mode(true)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		var kpos := knight_node.global_position
		_camera.call("start_cinematic_override", Vector3(kpos.x, kpos.y + 1.8, 22.0), 10.6, false)
	if _hud != null:
		_hud.flash_screen(Color(1.0, 0.95, 0.80), 0.24)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.trigger_warm_pulse()

	if not await _wait_cinematic(1.25):
		return

	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "شوالیه‌ی تارهای سیاه", "«پدرت هم زمانی این نشان را بر دست داشت...»", false)
		if not await _wait_cinematic(3.1):
			return

	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		_hud.call("show_persian_dialogue", "شوالیه‌ی تارهای سیاه", "«اما او تنها نگهبان دروازه نبود.»", false)
		if not await _wait_cinematic(3.2):
			return

	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")

	# Present Broken Silver Seal relic close-up and persist as key collectible in GameState
	GameState.save_evidence("broken_silver_seal")
	AudioManager.play_sfx("unlock", -3.0, 1.08)
	if not _skip_cinematic and _hud != null and _hud.has_method("show_relic_closeup"):
		_hud.call(
			"show_relic_closeup",
			"مهر نقره‌ای شکسته",
			"نشان نقره‌ای شکسته‌ای که شوالیه‌ی رهاشده به لومی سپرد؛ بر سطح آن هلال ماه و سه خط عمودی حک شده است.",
			"res://assets/textures/relic_broken_silver_seal.png"
		)
		if not await _wait_cinematic(3.4):
			return
	if _hud != null and _hud.has_method("hide_relic_closeup"):
		_hud.call("hide_relic_closeup")

	# Unlock Memory Fragment 06 (saved to GameState + Memory Journal)
	GameState.collect_memory(
		"ch2_mem_6",
		"خاطره‌ی ۰۶: شوالیه‌ی تارهای سیاه",
		"«پدرت هم زمانی این نشان را بر دست داشت... اما او تنها نگهبان دروازه نبود.»"
	)

	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	AudioManager.set_memory_mode(false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_in_cinematic = false
	_enable_touch_controls()
	if _hud != null:
		_hud.show_toast("مهر نقره‌ای شکسته و خاطره‌ی ۰۶", "شوالیه‌ی تارهای سیاه رها شد و پلِ ابریشمی به سوی «خاطراتِ ملکه» گشوده گردید.", 4.6)


func _on_silver_flower_crown_discovered(shrine_node: Node3D) -> void:
	if _in_cinematic or shrine_node == null:
		return
	_play_silver_flower_crown_beat(shrine_node)


func _play_silver_flower_crown_beat(shrine_node: Node3D) -> void:
	## Section 22: Discovering the abandoned miniature crown made from silver flowers.
	## Unlocks Memory Fragment 07 and triggers Lumi's quiet Persian whisper (Gandom font, RTL):
	## «شاید اونم فقط دلش برای یکی تنگ شده...»
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_memory_mode(true)

	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	if _camera != null and _camera.has_method("start_cinematic_override"):
		var spos := shrine_node.global_position
		_camera.call("start_cinematic_override", Vector3(spos.x, spos.y + 1.4, 22.0), 8.8, false)
	if _butterfly != null and is_instance_valid(_butterfly):
		_butterfly.trigger_warm_pulse()
	if _hud != null:
		_hud.flash_screen(Color(0.92, 0.94, 1.0), 0.22)

	if not await _wait_cinematic(0.85):
		return

	# Show illustrated Memory Fragment 07 vignette with miniature silver flower crown
	if not _skip_cinematic and _hud != null and _hud.has_method("show_memory_vignette"):
		_hud.call(
			"show_memory_vignette",
			"خاطره‌ی ۰۷: تاج کوچک گل‌های نقره‌ای",
			"تاجی کوچک و رهاشده از گل‌های نقره‌ای؛ یادگارِ روزگاری که آراخنا در آرامش کنار دختر کوچکش می‌زیست...",
			"res://assets/textures/memory_ch02_silver_flower_crown.png"
		)
		if not await _wait_cinematic(3.4):
			return
	if _hud != null and _hud.has_method("hide_memory_vignette"):
		_hud.call("hide_memory_vignette")

	# Lumi quietly whispers (Gandom font, RTL):
	if not _skip_cinematic and _hud != null and _hud.has_method("show_persian_dialogue"):
		AudioManager.play_sfx("flower_chime", -8.0, 0.96)
		_hud.call("show_persian_dialogue", "لومی", "«شاید اونم فقط دلش برای یکی تنگ شده...»", false)
		if not await _wait_cinematic(3.2):
			return
	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")

	# Unlock Memory Fragment 07 (saved to GameState + Memory Journal)
	GameState.collect_memory(
		"ch2_mem_7",
		"خاطره‌ی ۰۷: تاج کوچک گل‌های نقره‌ای",
		"«شاید اونم فقط دلش برای یکی تنگ شده...»"
	)

	if _camera != null and _camera.has_method("end_cinematic_override"):
		_camera.call("end_cinematic_override")
	AudioManager.set_memory_mode(false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_in_cinematic = false
	_enable_touch_controls()


func _on_memory_vignette_requested(_mid: String, title: String, lines: Array, image_path: String) -> void:
	if _in_cinematic or _hud == null:
		return
	_in_cinematic = true
	_skip_cinematic = false
	_disable_touch_controls()
	AudioManager.set_memory_mode(true)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", true)
	var first_line := str(lines[0]) if lines.size() > 0 else ""
	_hud.call("show_memory_vignette", title, first_line, image_path)
	if not await _wait_cinematic(3.6):
		return
	for li in range(1, lines.size()):
		if _skip_cinematic:
			break
		if _hud.has_method("set_memory_vignette_line"):
			_hud.call("set_memory_vignette_line", str(lines[li]))
		if not await _wait_cinematic(3.6):
			return
	_hud.call("hide_memory_vignette")
	AudioManager.set_memory_mode(false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_in_cinematic = false
	_enable_touch_controls()


func _on_continue_after_ending() -> void:
	_in_cinematic = false
	AudioManager.set_boss_phase(0)
	AudioManager.set_ch2_ending_mode(false)
	AudioManager.set_memory_mode(false)
	AudioManager.restore_normal_audio(1.8)
	if _hud != null and _hud.has_method("set_cinematic_mode"):
		_hud.call("set_cinematic_mode", false)
	if _lumi != null and _lumi.has_method("set_cinematic_control"):
		_lumi.call("set_cinematic_control", false)
	_enable_touch_controls()


func _on_performance_profile_changed(_eff_tier: int, _sec_scale: float, _shadow_tier: int, _half_res: bool) -> void:
	if is_inside_tree():
		_apply_quality()


func _apply_quality() -> void:
	PerfManager.apply_to_scene(self, _world_env, 22.0, 56.0)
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
		_hud.flash_screen(Color(0.84, 0.94, 1.0), 0.28)
		_hud.show_toast("دفع بلورین!", "پالس نور نقره‌ای بازتاب یافت.", 1.8)


func _on_silver_reflection(_world_pos: Vector3) -> void:
	if _camera != null and _camera.has_method("trigger_dodge_pulse"):
		_camera.call("trigger_dodge_pulse")
	if _hud != null:
		_hud.flash_screen(Color(0.94, 0.98, 1.0), 0.30)
		_hud.show_toast("بازتاب نقره‌ای!", "پرتابه‌ی جادویی با نور مرواریدی بازگردانده شد.", 1.9)


func _build_memory_vision_overlay() -> void:
	if not ResourceLoader.exists("res://assets/shaders/memory_vision_overlay.gdshader"):
		return
	_mv_layer = CanvasLayer.new()
	_mv_layer.name = "MemoryVisionOverlayLayer"
	_mv_layer.layer = 5
	add_child(_mv_layer)

	_mv_rect = ColorRect.new()
	_mv_rect.name = "MemoryVisionRect"
	_mv_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mv_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mv_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_mv_mat = ShaderMaterial.new()
	_mv_mat.shader = load("res://assets/shaders/memory_vision_overlay.gdshader")
	_mv_mat.set_shader_parameter("vision_amount", 0.0)
	_mv_mat.set_shader_parameter("wave_radius", 0.0)
	_mv_mat.set_shader_parameter("wave_center", Vector2(0.5, 0.5))
	_mv_rect.material = _mv_mat
	_mv_rect.visible = false
	_mv_layer.add_child(_mv_rect)


func _on_memory_vision_toggled(active: bool) -> void:
	if active:
		_mv_wave_radius = 0.02
		_mv_wave_expanding = true
		if _mv_rect != null:
			_mv_rect.visible = true
		if _hud != null:
			_hud.flash_screen(Color(1.0, 0.93, 0.72), 0.16)
	else:
		_mv_wave_expanding = false


func _update_memory_vision_overlay(delta: float) -> void:
	if _mv_rect == null or _mv_mat == null:
		return
	var active := GameState.is_memory_vision_active()
	var target := 1.0 if active else 0.0
	_mv_amount = move_toward(_mv_amount, target, delta * (2.6 if active else 2.2))

	if _mv_wave_expanding:
		_mv_wave_radius += delta * 2.4
		if _mv_wave_radius >= 2.35:
			_mv_wave_expanding = false
	elif not active:
		_mv_wave_radius = move_toward(_mv_wave_radius, 0.0, delta * 3.2)

	var center_uv := Vector2(0.5, 0.5)
	if _camera != null and _lumi != null and is_instance_valid(_lumi):
		var vp_size := get_viewport().get_visible_rect().size
		if vp_size.x > 1.0 and vp_size.y > 1.0:
			var sp := _camera.unproject_position(_lumi.global_position + Vector3(0.0, 0.45, 0.0))
			center_uv = Vector2(clampf(sp.x / vp_size.x, 0.05, 0.95), clampf(sp.y / vp_size.y, 0.05, 0.95))

	_mv_mat.set_shader_parameter("vision_amount", _mv_amount)
	_mv_mat.set_shader_parameter("wave_radius", _mv_wave_radius)
	_mv_mat.set_shader_parameter("wave_center", center_uv)
	_mv_mat.set_shader_parameter("distortion_scale", 0.25 if GameState.reduced_motion else 1.0)
	_mv_mat.set_shader_parameter("flash_scale", 0.45 if GameState.reduced_flash else 1.0)
	_mv_rect.visible = (_mv_amount > 0.004 or _mv_wave_radius > 0.01)


func _on_ultimate_started() -> void:
	if _camera != null and _camera.has_method("trigger_heavy_zoom"):
		_camera.call("trigger_heavy_zoom", 2.8)
	if _hud != null:
		_hud.flash_screen(Color(1.0, 0.94, 0.88), 0.26)
		if _hud.has_method("show_persian_dialogue"):
			_hud.call("show_persian_dialogue", "نجوای مادر", "«نترس عزیزم... من کنارتم.»", true)


func _on_ultimate_finished() -> void:
	if _hud != null and _hud.has_method("hide_persian_dialogue"):
		_hud.call("hide_persian_dialogue")


func _on_near_death_dodge() -> void:
	if _camera != null and _camera.has_method("trigger_dodge_pulse"):
		_camera.trigger_dodge_pulse()
	if _hud != null:
		_hud.flash_screen(Color(0.72, 0.96, 1.0), 0.28)
		_hud.show_toast("گریز مهتابی", "زمان برای لحظه‌ای آرام می‌گیرد.", 1.8)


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
		_hud.flash_screen(Color(0.76, 0.68, 0.88), 0.16)


func _on_lumi_landed(world_pos: Vector3, heavy: bool) -> void:
	if _camera != null and _camera.has_method("trigger_landing_impact"):
		_camera.call("trigger_landing_impact", 0.92 if heavy else 0.34)
	for br in get_tree().get_nodes_in_group("silver_thread_bridges"):
		if br is Node3D and is_instance_valid(br):
			var b3 := br as Node3D
			if absf(b3.global_position.x - world_pos.x) <= 6.0 and absf(b3.global_position.y - world_pos.y) <= 1.6:
				if b3.has_method("on_landing_impulse"):
					b3.call("on_landing_impulse", world_pos, heavy)
				AudioManager.play_combat_sfx_3d("ch2_silk_vibrate", world_pos, AudioManager.BUS_ENVIRONMENTAL, -11.5 if heavy else -15.5, randf_range(0.92, 1.12), 0.04)


func _on_safe_illumination_changed(is_safe_lit: bool) -> void:
	if _hud != null and _hud.has_method("set_energy_recharging"):
		_hud.call("set_energy_recharging", is_safe_lit)


func _on_interact_prompt(text: String) -> void:
	if _hud != null:
		_hud.set_interact_prompt(text)


func _on_lumi_respawned() -> void:
	if _lumi != null and is_instance_valid(_lumi):
		var ridx := _find_region_index_for_x(_lumi.global_position.x)
		if ridx != _active_region_idx:
			_active_region_idx = ridx
			_update_region_culling(ridx)
	if _world_builder != null and _world_builder.major_boss != null and is_instance_valid(_world_builder.major_boss):
		if _world_builder.major_boss.has_method("reset_encounter"):
			_world_builder.major_boss.call("reset_encounter")
	AudioManager.set_boss_phase(0)
	AudioManager.set_danger_level(0.0)


func _on_respawn_requested() -> void:
	if _lumi != null and _lumi.has_method("respawn_at_sanctuary"):
		_lumi.respawn_at_sanctuary()


func _on_return_to_title() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
