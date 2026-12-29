extends Node
## Global progression, chapter architecture, and persistent save manager.
## Prepared for 10 chapters; Chapter 01 ("The Forest of Forgotten Souls") is active.

signal stats_changed
signal region_changed(region_name: String, subtitle: String)
signal ability_unlocked(ability_id: String, title: String, desc: String)
signal lore_whisper(text: String)
signal sanctuary_activated(sanctuary_id: int, sanctuary_name: String)
signal memory_collected(title: String, text: String, count: int)
signal memory_vignette_requested(memory_id: String, title: String, lines: Array, image_path: String)
signal secret_discovered(secret_name: String, desc: String, count: int)
signal puzzle_solved(puzzle_id: String, title: String, count: int)
signal story_clue_unlocked
signal ancient_flower_cinematic_requested(flower_node: Node3D)
signal memory_tree_cinematic_requested(tree_node: Node3D)
signal broken_necklace_cinematic_requested(chamber_node: Node3D)
signal ending_cinematic_requested
signal chapter_completed
signal energy_depleted_feedback
signal ultimate_changed(value: float, max_value: float)
signal combat_state_changed(in_combat: bool)
signal boss_encounter_started(boss_name_fa: String, max_hp: float)
signal boss_health_changed(hp: float, max_hp: float, phase: int)
signal boss_defeated
signal ability_unavailable_feedback(ability_id: String, reason: String)
signal settings_changed
signal side_quest_updated(quest_id: String, title: String, status_text: String)
signal ch2_ending_cinematic_requested
signal memory_vision_changed(active: bool)
signal save_loaded

const SAVE_KEY := "echoes_ch01_save"
const RECORDS_KEY := "echoes_records"
const CURRENT_SCHEMA_VERSION := 6

const EVIDENCE_CATALOG := {
	"evidence_01": {
		"code": "Evidence 01",
		"title": "Mother's Broken Necklace",
		"title_fa": "مدرک ۰۱؛ گردنبند شکسته مادر",
		"description": "A fractured golden pendant engraved with a crescent symbol crossed by three vertical lines, found buried inside the ancient Memory Tree.",
	},
	"evidence_02": {
		"key": "Evidence 02 — The Stranger's Ring",
		"code": "Evidence 02",
		"title": "The Stranger's Ring",
		"title_fa": "سرنخ دوم؛ انگشتر مرد ناشناس",
		"description": "A mysterious man spoke with Arian on the night of the tragedy. His silver ring bore the exact same crescent symbol crossed by three vertical lines found on Lumi's mother's necklace.",
		"description_fa": "مردی در شب حادثه با پدرم صحبت می‌کرد.\nروی انگشترش همان نشانی بود که روی گردنبند\nمادرم پیدا کردم. او از دروازه‌ای حرف می‌زد\nکه پدرم حاضر نبود آن را باز کند.",
	},
	"broken_silver_seal": {
		"code": "Relic",
		"title": "Broken Silver Seal",
		"title_fa": "مهر نقره‌ای شکسته",
		"description": "A fractured silver guardian seal entrusted to Lumi by the purified Knight of Black Threads, bearing the crescent-and-three-lines crest once worn by her father.",
	},
}

const CHAPTERS := {
	1: {
		"title": "Chapter 01",
		"name": "The Forest of Forgotten Souls",
		"name_fa": "فصل اول؛ جنگل ارواح فراموش‌شده",
		"scene": "res://scenes/chapter_01.tscn",
		"sanctuary_count": 13,
		"memory_count": 3,
		"secret_count": 8,
		"puzzle_count": 7,
	},
	2: {
		"title": "Chapter 02",
		"name": "The Garden of Silver Threads",
		"name_fa": "فصل دوم؛ باغ تارهای نقره‌ای",
		"scene": "res://scenes/chapter_02.tscn",
		"sanctuary_count": 18,
		"memory_count": 7,
		"secret_count": 15,
		"puzzle_count": 10,
	},
	3: {
		"title": "Chapter 03",
		"name": "The Cavern of Crystal Hearts",
		"name_fa": "فصل سوم؛ غار قلب‌های بلورین",
		"scene": "",
		"unlocked_only": true,
	},
}

const DEFAULT_SAVE := {
	"schemaVersion": CURRENT_SCHEMA_VERSION,
	"chapter": 1,
	"currentRegion": "The Awakening",
	"ch1CurrentRegion": "The Awakening",
	"ch2CurrentRegion": "The Silent Passage",
	"maxHealth": 5,
	"health": 5,
	"maxEnergy": 100.0,
	"energy": 100.0,
	"maxUltimate": 100.0,
	"ultimate": 0.0,
	"lastSanctuaryId": 1,
	"spawnPos": {"x": 4.0, "y": 0.48, "z": 0.0},
	"activatedSanctuaries": [1],
	"unlockedAbilities": [],
	"collectedMemories": [],
	"discoveredSecrets": [],
	"solvedPuzzles": [],
	"collectedEvidence": [],
	"chapter1Completed": false,
	"chapter2Completed": false,
	"bossCursedGuardianDefeated": false,
	"bossSilverLoomDefeated": false,
	"ch2LastSanctuaryId": 201,
	"ch2SpawnPos": {"x": 6.0, "y": 1.2, "z": 0.0},
	"ch2ActivatedSanctuaries": [201],
	"ch2CollectedMemories": [],
	"ch2DiscoveredSecrets": [],
	"ch2SolvedPuzzles": [],
	"ch2CompletedQuests": [],
	"ch2QuestProgress": {},
	"ch2DefeatedMinibosses": [],
	"ch2OpeningSeen": false,
	"ch2ArachnaIntroSeen": false,
	"ch2PlayTimeSec": 0.0,
	"knotKnowledgeLearned": false,
	"enemiesPurified": 0,
	"unlockedChapters": [1],
	"storyClueFound": false,
	"openingSeen": false,
	"playTimeSec": 0.0,
	"deaths": 0,
	"dodges": 0,
	"reducedMotion": false,
	"reducedFlash": false,
	"mobileBtnScale": 1.0,
	"mobileBtnOpacity": 0.85,
	"mobileLeftHanded": false,
	"mobileHaptics": true,
	"mobileBtnOffsetY": 0.0,
	"masterVolume": 1.0,
	"musicVolume": 1.0,
	"sfxVolume": 1.0,
}

var active_chapter: int = 1
var max_health: int = 5
var health: int = 5
var max_energy: float = 100.0
var energy: float = 100.0
var max_ultimate: float = 100.0
var ultimate_energy: float = 0.0
var last_sanctuary_id: int = 1
var spawn_pos: Vector3 = Vector3(4.0, 0.48, 0.0)
var activated_sanctuaries: Array[int] = [1]
var unlocked_abilities: Array[String] = []
var collected_memories: Array[String] = []
var discovered_secrets: Array[String] = []
var solved_puzzles: Array[String] = []
var collected_evidence: Array[String] = []
var chapter_1_completed: bool = false
var chapter_2_completed: bool = false
var boss_cursed_guardian_defeated: bool = false
var boss_silver_loom_defeated: bool = false

# Chapter 02 independent progression (preserves Chapter 01 save completely)
var ch2_last_sanctuary_id: int = 201
var ch2_spawn_pos: Vector3 = Vector3(6.0, 1.2, 0.0)
var ch2_activated_sanctuaries: Array[int] = [201]
var ch2_collected_memories: Array[String] = []
var ch2_discovered_secrets: Array[String] = []
var ch2_solved_puzzles: Array[String] = []
var ch2_completed_quests: Array[String] = []
var ch2_quest_progress: Dictionary = {}
var ch2_defeated_minibosses: Array[String] = []
var ch2_opening_seen: bool = false
var ch2_arachna_intro_seen: bool = false
var ch2_play_time_sec: float = 0.0
var knot_knowledge_learned: bool = false

var enemies_purified: int = 0
var unlocked_chapters: Array[int] = [1]
var story_clue_found: bool = false
var opening_seen: bool = false
var current_region_name: String = "The Awakening"
var ch1_current_region: String = "The Awakening"
var ch2_current_region: String = "The Silent Passage"
var play_time_sec: float = 0.0
var deaths: int = 0
var dodges: int = 0
var has_saved_game: bool = false
var is_in_gameplay: bool = false
var is_in_combat: bool = false
var memory_vision_active: bool = false
var quality_level: int = 2 # 0 = Balanced, 1 = High, 2 = Cinematic

# Accessibility, Audio & Mobile Control Settings
var reduced_motion: bool = false
var reduced_flash: bool = false
var mobile_btn_scale: float = 1.0
var mobile_btn_opacity: float = 0.85
var mobile_left_handed: bool = false
var mobile_haptics: bool = true
var mobile_btn_offset_y: float = 0.0
var master_volume: float = 1.0
var music_volume: float = 1.0
var sfx_volume: float = 1.0

var _last_emitted_energy: float = 100.0
var _unsub_auto_save: Callable


func get_quality_label() -> String:
	match quality_level:
		2:
			return "Cinematic"
		1:
			return "High"
		_:
			return "Balanced"


func cycle_quality() -> void:
	quality_level = (quality_level + 2) % 3 # Cinematic -> High -> Balanced -> Cinematic
	if PerfManager != null and PerfManager.has_method("notify_user_preset_changed"):
		PerfManager.notify_user_preset_changed()


func _ready() -> void:
	_check_existing_save()


func _process(delta: float) -> void:
	if is_in_gameplay and not get_tree().paused:
		if active_chapter == 2:
			ch2_play_time_sec += delta
		else:
			play_time_sec += delta


func _exit_tree() -> void:
	stop_auto_save()


func _finite_float(val: Variant, fallback: float) -> float:
	if val is int or val is float:
		var f := float(val)
		if not is_nan(f) and not is_inf(f):
			return f
	return fallback


func _check_existing_save() -> void:
	var rec: Dictionary = await PillowfortStorage.get_value(RECORDS_KEY, null)
	if rec.get("ok", false) and rec.get("data") is Dictionary:
		var rdata: Dictionary = rec["data"]
		if bool(rdata.get("chapter1Cleared", false)) or bool(rdata.get("chapter1Completed", false)):
			chapter_1_completed = true
		if bool(rdata.get("chapter2Cleared", false)) or bool(rdata.get("chapter2Completed", false)):
			chapter_2_completed = true
		if rdata.get("unlockedChapters") is Array:
			for ch in rdata["unlockedChapters"]:
				var ci := int(_finite_float(ch, 1.0))
				if ci >= 1 and ci not in unlocked_chapters:
					unlocked_chapters.append(ci)
		if rdata.get("collectedEvidence") is Array:
			for ev in rdata["collectedEvidence"]:
				var es := str(ev)
				if not es.is_empty() and es not in collected_evidence:
					collected_evidence.append(es)
	var res: Dictionary = await PillowfortStorage.get_value(SAVE_KEY, null)
	if res.get("ok", false) and res.get("data") is Dictionary:
		has_saved_game = true
		_apply_save_dict(res["data"])
	else:
		# Still ensure unlocked_chapters reflects lifetime records
		if chapter_1_completed and 2 not in unlocked_chapters:
			unlocked_chapters.append(2)
		if chapter_2_completed and 3 not in unlocked_chapters:
			unlocked_chapters.append(3)
	save_loaded.emit()


## Versioned save migration (v0/v1/v2/v3/v4/v5 -> v6) preserving all Chapter 01 & Chapter 02 data.
func migrate_save_data(raw_in: Dictionary) -> Dictionary:
	var data: Dictionary = DEFAULT_SAVE.duplicate(true)
	var ver := int(_finite_float(raw_in.get("schemaVersion", raw_in.get("version", 1)), 1.0))

	# Overlay all recognized raw keys onto defaults without losing legacy Chapter 01 progress
	for k in raw_in.keys():
		data[k] = raw_in[k]

	# v1/v2 -> v3: legacy Chapter 01 saves lacked puzzles, evidence, unlockedChapters, boss flag
	if ver < 3:
		if not (data.get("solvedPuzzles") is Array):
			data["solvedPuzzles"] = []
		if not (data.get("collectedEvidence") is Array):
			data["collectedEvidence"] = []
		if not (data.get("unlockedChapters") is Array):
			data["unlockedChapters"] = [1]
		if bool(data.get("chapter1Completed", false)) or bool(data.get("storyClueFound", false)):
			var ev_arr: Array = data["collectedEvidence"]
			if "evidence_01" not in ev_arr:
				ev_arr.append("evidence_01")
		if bool(data.get("chapter1Completed", false)):
			var uc_arr: Array = data["unlockedChapters"]
			if 2 not in uc_arr:
				uc_arr.append(2)

	# v3/v4 -> v5: initialize independent Chapter 02 fields while leaving Chapter 01 untouched
	if ver < 5:
		if not (data.get("ch2ActivatedSanctuaries") is Array) or (data["ch2ActivatedSanctuaries"] as Array).is_empty():
			data["ch2ActivatedSanctuaries"] = [201]
		if not (data.get("ch2SpawnPos") is Dictionary):
			data["ch2SpawnPos"] = {"x": 6.0, "y": 1.2, "z": 0.0}
		for arr_key in ["ch2CollectedMemories", "ch2DiscoveredSecrets", "ch2SolvedPuzzles", "ch2CompletedQuests", "ch2DefeatedMinibosses"]:
			if not (data.get(arr_key) is Array):
				data[arr_key] = []
		if not (data.get("ch2QuestProgress") is Dictionary):
			data["ch2QuestProgress"] = {}

	# v5 -> v6: add per-chapter region persistence, normalize unlocked chapters & ability aliases
	if ver < 6:
		var saved_ch := clampi(int(_finite_float(data.get("chapter"), 1.0)), 1, 2)
		var legacy_region := str(data.get("currentRegion", ""))
		if str(data.get("ch1CurrentRegion", "")).is_empty():
			data["ch1CurrentRegion"] = legacy_region if (saved_ch == 1 and not legacy_region.is_empty()) else "The Awakening"
		if str(data.get("ch2CurrentRegion", "")).is_empty():
			data["ch2CurrentRegion"] = legacy_region if (saved_ch == 2 and not legacy_region.is_empty()) else "The Silent Passage"
		if not (data.get("unlockedChapters") is Array):
			data["unlockedChapters"] = [1]
		var uc6: Array = data["unlockedChapters"]
		if 1 not in uc6:
			uc6.append(1)
		var has_ch2_data := (
			saved_ch == 2
			or bool(data.get("chapter1Completed", false))
			or bool(data.get("chapter2Completed", false))
			or float(_finite_float(data.get("ch2PlayTimeSec"), 0.0)) > 0.5
			or (data.get("ch2CollectedMemories") is Array and not (data["ch2CollectedMemories"] as Array).is_empty())
		)
		if has_ch2_data and 2 not in uc6:
			uc6.append(2)
		if bool(data.get("chapter2Completed", false)) and 3 not in uc6:
			uc6.append(3)

	data["schemaVersion"] = CURRENT_SCHEMA_VERSION
	data["_migrated"] = ver < CURRENT_SCHEMA_VERSION
	return data


func reset_new_game() -> void:
	active_chapter = 1
	max_health = int(DEFAULT_SAVE["maxHealth"])
	health = max_health
	max_energy = float(DEFAULT_SAVE["maxEnergy"])
	energy = max_energy
	max_ultimate = float(DEFAULT_SAVE["maxUltimate"])
	ultimate_energy = 0.0
	last_sanctuary_id = 1
	spawn_pos = Vector3(4.0, 0.48, 0.0)
	activated_sanctuaries = [1]
	unlocked_abilities = []
	collected_memories = []
	discovered_secrets = []
	solved_puzzles = []
	boss_cursed_guardian_defeated = false
	enemies_purified = 0
	story_clue_found = false
	opening_seen = false
	ch1_current_region = "The Awakening"
	current_region_name = ch1_current_region
	play_time_sec = 0.0
	deaths = 0
	dodges = 0
	has_saved_game = false
	is_in_combat = false
	PillowfortStorage.delete_key(SAVE_KEY)
	stats_changed.emit()
	ultimate_changed.emit(ultimate_energy, max_ultimate)


## Switch to or replay Chapter 01 WITHOUT losing Chapter 02 progress, unlocked chapters, or shared evidence.
func prepare_chapter_01_start(reset_ch1_progress: bool = false) -> void:
	active_chapter = 1
	if 1 not in unlocked_chapters:
		unlocked_chapters.append(1)
	if reset_ch1_progress:
		last_sanctuary_id = 1
		spawn_pos = Vector3(4.0, 0.48, 0.0)
		activated_sanctuaries = [1]
		boss_cursed_guardian_defeated = false
		opening_seen = false
		ch1_current_region = "The Awakening"
	memory_vision_active = false
	health = max_health
	energy = max_energy
	current_region_name = ch1_current_region if not ch1_current_region.is_empty() else "The Awakening"
	is_in_combat = false
	save_checkpoint()
	stats_changed.emit()
	ultimate_changed.emit(ultimate_energy, max_ultimate)


func prepare_chapter_02_start(reset_ch2_progress: bool = false) -> void:
	active_chapter = 2
	if 2 not in unlocked_chapters:
		unlocked_chapters.append(2)
	# Chapter 02 begins immediately after Lumi discovers Mother's Broken Necklace
	# and purifies the Cursed Guardian; preserve all Chapter 01 abilities & evidence.
	if "evidence_01" not in collected_evidence:
		collected_evidence.append("evidence_01")
	var ch1_base_abilities := [
		"double_jump", "glide", "light_burst",
		"spirit_orb", "light_blade", "divine_shield",
		"spirit_dash", "light_explosion", "mothers_embrace",
	]
	for ab in ch1_base_abilities:
		if ab not in unlocked_abilities:
			unlocked_abilities.append(ab)
	if reset_ch2_progress:
		ch2_last_sanctuary_id = 201
		ch2_spawn_pos = Vector3(6.0, 1.2, 0.0)
		ch2_activated_sanctuaries = [201]
		ch2_collected_memories = []
		ch2_discovered_secrets = []
		ch2_solved_puzzles = []
		ch2_completed_quests = []
		ch2_quest_progress = {}
		ch2_defeated_minibosses = []
		boss_silver_loom_defeated = false
		ch2_opening_seen = false
		ch2_arachna_intro_seen = false
		ch2_play_time_sec = 0.0
		knot_knowledge_learned = false
		ch2_current_region = "The Silent Passage"
		unlocked_abilities.erase("silver_grapple")
		unlocked_abilities.erase("spirit_thread")
		unlocked_abilities.erase("resonance_pulse")
		unlocked_abilities.erase("moonlit_phase")
		unlocked_abilities.erase("memory_vision")
		unlocked_abilities.erase("silver_reflection")
	memory_vision_active = false
	health = max_health
	energy = max_energy
	current_region_name = ch2_current_region if not ch2_current_region.is_empty() else "The Silent Passage"
	is_in_combat = false
	save_checkpoint()
	stats_changed.emit()
	ultimate_changed.emit(ultimate_energy, max_ultimate)


func load_save() -> void:
	var res: Dictionary = await PillowfortStorage.get_value(SAVE_KEY, null)
	if not res.get("ok", false) or not (res.get("data") is Dictionary):
		reset_new_game()
		return
	_apply_save_dict(res["data"])
	save_loaded.emit()


func _apply_save_dict(raw_in: Dictionary) -> void:
	var raw: Dictionary = migrate_save_data(raw_in)
	var was_migrated: bool = bool(raw.get("_migrated", false))

	max_health = maxi(3, int(_finite_float(raw.get("maxHealth"), 5.0)))
	var loaded_hp := int(_finite_float(raw.get("health"), float(max_health)))
	health = clampi(loaded_hp if loaded_hp > 0 else max_health, 1, max_health)
	max_energy = maxf(60.0, _finite_float(raw.get("maxEnergy"), 100.0))
	energy = clampf(_finite_float(raw.get("energy"), max_energy), 0.0, max_energy)
	max_ultimate = maxf(50.0, _finite_float(raw.get("maxUltimate"), 100.0))
	ultimate_energy = clampf(_finite_float(raw.get("ultimate"), 0.0), 0.0, max_ultimate)
	last_sanctuary_id = maxi(1, int(_finite_float(raw.get("lastSanctuaryId"), 1.0)))
	if raw.get("spawnPos") is Dictionary:
		var sp: Dictionary = raw["spawnPos"]
		spawn_pos = Vector3(
			_finite_float(sp.get("x"), 4.0),
			_finite_float(sp.get("y"), 2.0),
			0.0
		)
	else:
		spawn_pos = Vector3(4.0, 2.0, 0.0)

	activated_sanctuaries.clear()
	if raw.get("activatedSanctuaries") is Array:
		for item in raw["activatedSanctuaries"]:
			var sid := int(_finite_float(item, 1.0))
			if sid not in activated_sanctuaries:
				activated_sanctuaries.append(sid)
	if activated_sanctuaries.is_empty():
		activated_sanctuaries.append(1)

	unlocked_abilities.clear()
	if raw.get("unlockedAbilities") is Array:
		for ab in raw["unlockedAbilities"]:
			var s := str(ab)
			if not s.is_empty() and s not in unlocked_abilities:
				unlocked_abilities.append(s)

	collected_memories.clear()
	if raw.get("collectedMemories") is Array:
		for mem in raw["collectedMemories"]:
			var ms := str(mem)
			if not ms.is_empty() and ms not in collected_memories:
				collected_memories.append(ms)

	discovered_secrets.clear()
	if raw.get("discoveredSecrets") is Array:
		for sec in raw["discoveredSecrets"]:
			var ss := str(sec)
			if not ss.is_empty() and ss not in discovered_secrets:
				discovered_secrets.append(ss)

	solved_puzzles.clear()
	if raw.get("solvedPuzzles") is Array:
		for pz in raw["solvedPuzzles"]:
			var ps := str(pz)
			if not ps.is_empty() and ps not in solved_puzzles:
				solved_puzzles.append(ps)

	if raw.get("collectedEvidence") is Array:
		for ev in raw["collectedEvidence"]:
			var es := str(ev)
			if not es.is_empty() and es not in collected_evidence:
				collected_evidence.append(es)
	active_chapter = clampi(int(_finite_float(raw.get("chapter"), 1.0)), 1, 2)
	if bool(raw.get("chapter1Completed", false)):
		chapter_1_completed = true
	if bool(raw.get("chapter2Completed", false)):
		chapter_2_completed = true
	boss_cursed_guardian_defeated = bool(raw.get("bossCursedGuardianDefeated", false))
	boss_silver_loom_defeated = bool(raw.get("bossSilverLoomDefeated", false))
	ch1_current_region = str(raw.get("ch1CurrentRegion", "The Awakening"))
	if ch1_current_region.is_empty():
		ch1_current_region = "The Awakening"
	ch2_current_region = str(raw.get("ch2CurrentRegion", "The Silent Passage"))
	if ch2_current_region.is_empty():
		ch2_current_region = "The Silent Passage"
	current_region_name = ch2_current_region if active_chapter == 2 else ch1_current_region

	ch2_last_sanctuary_id = maxi(201, int(_finite_float(raw.get("ch2LastSanctuaryId"), 201.0)))
	if raw.get("ch2SpawnPos") is Dictionary:
		var sp2: Dictionary = raw["ch2SpawnPos"]
		ch2_spawn_pos = Vector3(_finite_float(sp2.get("x"), 6.0), _finite_float(sp2.get("y"), 1.2), 0.0)
	else:
		ch2_spawn_pos = Vector3(6.0, 1.2, 0.0)
	ch2_activated_sanctuaries.clear()
	if raw.get("ch2ActivatedSanctuaries") is Array:
		for item2 in raw["ch2ActivatedSanctuaries"]:
			var sid2 := int(_finite_float(item2, 201.0))
			if sid2 not in ch2_activated_sanctuaries:
				ch2_activated_sanctuaries.append(sid2)
	if ch2_activated_sanctuaries.is_empty():
		ch2_activated_sanctuaries.append(201)
	ch2_collected_memories.clear()
	if raw.get("ch2CollectedMemories") is Array:
		for m2 in raw["ch2CollectedMemories"]:
			var ms2 := str(m2)
			if not ms2.is_empty() and ms2 not in ch2_collected_memories:
				ch2_collected_memories.append(ms2)
	ch2_discovered_secrets.clear()
	if raw.get("ch2DiscoveredSecrets") is Array:
		for s2 in raw["ch2DiscoveredSecrets"]:
			var ss2 := str(s2)
			if not ss2.is_empty() and ss2 not in ch2_discovered_secrets:
				ch2_discovered_secrets.append(ss2)
	ch2_solved_puzzles.clear()
	if raw.get("ch2SolvedPuzzles") is Array:
		for p2 in raw["ch2SolvedPuzzles"]:
			var ps2 := str(p2)
			if not ps2.is_empty() and ps2 not in ch2_solved_puzzles:
				ch2_solved_puzzles.append(ps2)
	ch2_completed_quests.clear()
	if raw.get("ch2CompletedQuests") is Array:
		for q2 in raw["ch2CompletedQuests"]:
			var qs2 := str(q2)
			if not qs2.is_empty() and qs2 not in ch2_completed_quests:
				ch2_completed_quests.append(qs2)
	ch2_quest_progress = raw.get("ch2QuestProgress", {}).duplicate() if raw.get("ch2QuestProgress") is Dictionary else {}
	ch2_defeated_minibosses.clear()
	if raw.get("ch2DefeatedMinibosses") is Array:
		for mb in raw["ch2DefeatedMinibosses"]:
			var mbs := str(mb)
			if not mbs.is_empty() and mbs not in ch2_defeated_minibosses:
				ch2_defeated_minibosses.append(mbs)
	ch2_opening_seen = bool(raw.get("ch2OpeningSeen", false))
	ch2_arachna_intro_seen = bool(raw.get("ch2ArachnaIntroSeen", false))
	ch2_play_time_sec = maxf(0.0, _finite_float(raw.get("ch2PlayTimeSec"), 0.0))
	knot_knowledge_learned = bool(raw.get("knotKnowledgeLearned", false)) or ("ch2_mem_2" in ch2_collected_memories)

	enemies_purified = maxi(0, int(_finite_float(raw.get("enemiesPurified"), 0.0)))
	if raw.get("unlockedChapters") is Array:
		for ch in raw["unlockedChapters"]:
			var ci := int(_finite_float(ch, 1.0))
			if ci >= 1 and ci not in unlocked_chapters:
				unlocked_chapters.append(ci)
	if 1 not in unlocked_chapters:
		unlocked_chapters.append(1)
	if chapter_1_completed and 2 not in unlocked_chapters:
		unlocked_chapters.append(2)
	if chapter_2_completed and 3 not in unlocked_chapters:
		unlocked_chapters.append(3)

	story_clue_found = bool(raw.get("storyClueFound", false))
	opening_seen = bool(raw.get("openingSeen", true))

	reduced_motion = bool(raw.get("reducedMotion", false))
	reduced_flash = bool(raw.get("reducedFlash", false))
	mobile_btn_scale = clampf(_finite_float(raw.get("mobileBtnScale"), 1.0), 0.75, 1.35)
	mobile_btn_opacity = clampf(_finite_float(raw.get("mobileBtnOpacity"), 0.85), 0.35, 1.0)
	mobile_left_handed = bool(raw.get("mobileLeftHanded", false))
	mobile_haptics = bool(raw.get("mobileHaptics", true))
	mobile_btn_offset_y = clampf(_finite_float(raw.get("mobileBtnOffsetY"), 0.0), -80.0, 40.0)
	master_volume = clampf(_finite_float(raw.get("masterVolume"), 1.0), 0.0, 1.0)
	music_volume = clampf(_finite_float(raw.get("musicVolume"), 1.0), 0.0, 1.0)
	sfx_volume = clampf(_finite_float(raw.get("sfxVolume"), 1.0), 0.0, 1.0)
	if AudioManager != null:
		AudioManager.set_master_volume(master_volume)
		AudioManager.set_music_volume(music_volume)
		AudioManager.set_sfx_volume(sfx_volume)

	play_time_sec = maxf(0.0, _finite_float(raw.get("playTimeSec"), 0.0))
	deaths = maxi(0, int(_finite_float(raw.get("deaths"), 0.0)))
	dodges = maxi(0, int(_finite_float(raw.get("dodges"), 0.0)))
	has_saved_game = true
	if was_migrated:
		# Persist upgraded schema cleanly so migration runs once
		PillowfortStorage.set_value(SAVE_KEY, build_save_payload())
	stats_changed.emit()
	ultimate_changed.emit(ultimate_energy, max_ultimate)
	settings_changed.emit()


func build_save_payload() -> Dictionary:
	return {
		"schemaVersion": CURRENT_SCHEMA_VERSION,
		"chapter": active_chapter,
		"currentRegion": current_region_name,
		"ch1CurrentRegion": ch1_current_region,
		"ch2CurrentRegion": ch2_current_region,
		"maxHealth": max_health,
		"health": health,
		"maxEnergy": max_energy,
		"energy": snappedf(energy, 0.1),
		"maxUltimate": max_ultimate,
		"ultimate": snappedf(ultimate_energy, 0.1),
		"lastSanctuaryId": last_sanctuary_id,
		"spawnPos": {
			"x": snappedf(spawn_pos.x, 0.01),
			"y": snappedf(spawn_pos.y, 0.01),
			"z": 0.0,
		},
		"activatedSanctuaries": activated_sanctuaries.duplicate(),
		"unlockedAbilities": unlocked_abilities.duplicate(),
		"collectedMemories": collected_memories.duplicate(),
		"discoveredSecrets": discovered_secrets.duplicate(),
		"solvedPuzzles": solved_puzzles.duplicate(),
		"collectedEvidence": collected_evidence.duplicate(),
		"chapter1Completed": chapter_1_completed,
		"chapter2Completed": chapter_2_completed,
		"bossCursedGuardianDefeated": boss_cursed_guardian_defeated,
		"bossSilverLoomDefeated": boss_silver_loom_defeated,
		"ch2LastSanctuaryId": ch2_last_sanctuary_id,
		"ch2SpawnPos": {
			"x": snappedf(ch2_spawn_pos.x, 0.01),
			"y": snappedf(ch2_spawn_pos.y, 0.01),
			"z": 0.0,
		},
		"ch2ActivatedSanctuaries": ch2_activated_sanctuaries.duplicate(),
		"ch2CollectedMemories": ch2_collected_memories.duplicate(),
		"ch2DiscoveredSecrets": ch2_discovered_secrets.duplicate(),
		"ch2SolvedPuzzles": ch2_solved_puzzles.duplicate(),
		"ch2CompletedQuests": ch2_completed_quests.duplicate(),
		"ch2QuestProgress": ch2_quest_progress.duplicate(),
		"ch2DefeatedMinibosses": ch2_defeated_minibosses.duplicate(),
		"ch2OpeningSeen": ch2_opening_seen,
		"ch2ArachnaIntroSeen": ch2_arachna_intro_seen,
		"ch2PlayTimeSec": snappedf(ch2_play_time_sec, 0.1),
		"knotKnowledgeLearned": knot_knowledge_learned,
		"enemiesPurified": enemies_purified,
		"unlockedChapters": unlocked_chapters.duplicate(),
		"storyClueFound": story_clue_found,
		"openingSeen": opening_seen,
		"playTimeSec": snappedf(play_time_sec, 0.1),
		"deaths": deaths,
		"dodges": dodges,
		"reducedMotion": reduced_motion,
		"reducedFlash": reduced_flash,
		"mobileBtnScale": snappedf(mobile_btn_scale, 0.05),
		"mobileBtnOpacity": snappedf(mobile_btn_opacity, 0.05),
		"mobileLeftHanded": mobile_left_handed,
		"mobileHaptics": mobile_haptics,
		"mobileBtnOffsetY": snappedf(mobile_btn_offset_y, 1.0),
		"masterVolume": snappedf(master_volume, 0.05),
		"musicVolume": snappedf(music_volume, 0.05),
		"sfxVolume": snappedf(sfx_volume, 0.05),
	}


func get_chapter_1_completion_percent() -> int:
	var score := 0.0
	score += clampf(float(activated_sanctuaries.size()) / 12.0, 0.0, 1.0) * 20.0
	score += clampf(float(collected_memories.size()) / 3.0, 0.0, 1.0) * 20.0
	score += clampf(float(discovered_secrets.size()) / 8.0, 0.0, 1.0) * 15.0
	score += clampf(float(solved_puzzles.size()) / 6.0, 0.0, 1.0) * 15.0
	if has_evidence("evidence_01") or chapter_1_completed:
		score += 15.0
	if boss_cursed_guardian_defeated or chapter_1_completed:
		score += 15.0
	return clampi(int(round(score)), 0, 100)


func get_chapter_2_completion_percent() -> int:
	var score := 0.0
	score += clampf(float(ch2_activated_sanctuaries.size()) / 18.0, 0.0, 1.0) * 14.0
	score += clampf(float(ch2_collected_memories.size()) / 7.0, 0.0, 1.0) * 18.0
	score += clampf(float(ch2_discovered_secrets.size()) / 15.0, 0.0, 1.0) * 14.0
	score += clampf(float(ch2_solved_puzzles.size()) / 10.0, 0.0, 1.0) * 12.0
	var ch2_ab := 0
	if has_ability("spirit_thread") or has_ability("silver_grapple"):
		ch2_ab += 1
	if has_ability("memory_vision") or has_ability("resonance_pulse"):
		ch2_ab += 1
	if has_ability("silver_reflection") or has_ability("moonlit_phase"):
		ch2_ab += 1
	score += (float(ch2_ab) / 3.0) * 10.0
	score += clampf(float(ch2_defeated_minibosses.size()) / 3.0, 0.0, 1.0) * 10.0
	score += clampf(float(ch2_completed_quests.size()) / 3.0, 0.0, 1.0) * 6.0
	if has_evidence("evidence_02") or chapter_2_completed:
		score += 8.0
	if boss_silver_loom_defeated or chapter_2_completed:
		score += 8.0
	return clampi(int(round(score)), 0, 100)


func get_active_chapter_completion_percent() -> int:
	return get_chapter_2_completion_percent() if active_chapter == 2 else get_chapter_1_completion_percent()


func get_active_spawn_pos() -> Vector3:
	return ch2_spawn_pos if active_chapter == 2 else spawn_pos


func get_active_memories() -> Array[String]:
	return ch2_collected_memories if active_chapter == 2 else collected_memories


func get_active_secrets() -> Array[String]:
	return ch2_discovered_secrets if active_chapter == 2 else discovered_secrets


func get_active_sanctuaries() -> Array[int]:
	return ch2_activated_sanctuaries if active_chapter == 2 else activated_sanctuaries


func get_active_puzzles() -> Array[String]:
	return ch2_solved_puzzles if active_chapter == 2 else solved_puzzles


func add_ultimate(amount: float) -> void:
	if amount <= 0.0:
		return
	var next_val := clampf(ultimate_energy + amount, 0.0, max_ultimate)
	if not is_equal_approx(next_val, ultimate_energy):
		ultimate_energy = next_val
		ultimate_changed.emit(ultimate_energy, max_ultimate)
		stats_changed.emit()


func consume_ultimate() -> bool:
	if ultimate_energy < max_ultimate - 0.01:
		return false
	ultimate_energy = 0.0
	ultimate_changed.emit(ultimate_energy, max_ultimate)
	stats_changed.emit()
	return true


func is_ultimate_ready() -> bool:
	return ultimate_energy >= max_ultimate - 0.01


func set_in_combat(active: bool) -> void:
	if is_in_combat != active:
		is_in_combat = active
		combat_state_changed.emit(active)


func is_memory_vision_active() -> bool:
	return memory_vision_active


func set_memory_vision_active(active: bool) -> void:
	if memory_vision_active != active:
		memory_vision_active = active
		memory_vision_changed.emit(active)


func record_enemy_purified() -> void:
	enemies_purified += 1
	add_ultimate(12.0)


func mark_boss_defeated() -> void:
	if active_chapter == 2:
		if boss_silver_loom_defeated:
			return
		boss_silver_loom_defeated = true
		save_checkpoint()
		stats_changed.emit()
		boss_defeated.emit()
		return
	if boss_cursed_guardian_defeated:
		return
	boss_cursed_guardian_defeated = true
	save_checkpoint()
	stats_changed.emit()
	boss_defeated.emit()


func is_miniboss_defeated(miniboss_id: String) -> bool:
	return miniboss_id in ch2_defeated_minibosses


func mark_miniboss_defeated(miniboss_id: String) -> void:
	if miniboss_id not in ch2_defeated_minibosses:
		ch2_defeated_minibosses.append(miniboss_id)
		save_checkpoint()
		stats_changed.emit()
	boss_defeated.emit()


func update_side_quest(quest_id: String, title: String, step: int, goal: int, status_text: String) -> void:
	ch2_quest_progress[quest_id] = mini(step, goal)
	if step >= goal and quest_id not in ch2_completed_quests:
		ch2_completed_quests.append(quest_id)
	save_checkpoint()
	stats_changed.emit()
	side_quest_updated.emit(quest_id, title, status_text)


func is_side_quest_completed(quest_id: String) -> bool:
	return quest_id in ch2_completed_quests


func notify_settings_changed() -> void:
	settings_changed.emit()
	if has_saved_game or is_in_gameplay:
		save_checkpoint()


func save_checkpoint() -> void:
	has_saved_game = true
	PillowfortStorage.set_value(SAVE_KEY, build_save_payload())


func start_auto_save() -> void:
	stop_auto_save()
	is_in_gameplay = true
	_unsub_auto_save = PillowfortStorage.on_auto_save(func(_reason: String) -> Dictionary:
		if not is_in_gameplay:
			return {}
		return {SAVE_KEY: build_save_payload()}
	, {"intervalMs": 12000})


func stop_auto_save() -> void:
	is_in_gameplay = false
	if _unsub_auto_save.is_valid():
		_unsub_auto_save.call()
	_unsub_auto_save = Callable()


func has_ability(ability_id: String) -> bool:
	return ability_id in unlocked_abilities


func unlock_ability(ability_id: String, title: String, desc: String) -> void:
	if ability_id in unlocked_abilities:
		return
	unlocked_abilities.append(ability_id)
	save_checkpoint()
	stats_changed.emit()
	ability_unlocked.emit(ability_id, title, desc)


func is_puzzle_solved(puzzle_id: String) -> bool:
	return (puzzle_id in solved_puzzles) or (puzzle_id in ch2_solved_puzzles)


func mark_puzzle_solved(puzzle_id: String, title: String) -> void:
	var target_arr: Array[String] = ch2_solved_puzzles if (active_chapter == 2 or puzzle_id.begins_with("ch2_")) else solved_puzzles
	if puzzle_id in target_arr:
		return
	target_arr.append(puzzle_id)
	save_checkpoint()
	stats_changed.emit()
	puzzle_solved.emit(puzzle_id, title, target_arr.size())


func has_memory(memory_id: String) -> bool:
	return (memory_id in collected_memories) or (memory_id in ch2_collected_memories)


func collect_memory(memory_id: String, title: String, text: String) -> void:
	var target_arr: Array[String] = ch2_collected_memories if (active_chapter == 2 or memory_id.begins_with("ch2_")) else collected_memories
	if memory_id == "ch2_mem_2":
		knot_knowledge_learned = true
	if memory_id in target_arr:
		return
	target_arr.append(memory_id)
	save_checkpoint()
	stats_changed.emit()
	memory_collected.emit(title, text, target_arr.size())


func has_eternal_knot_knowledge() -> bool:
	return knot_knowledge_learned or ("ch2_mem_2" in ch2_collected_memories)


func learn_eternal_knot() -> void:
	if not knot_knowledge_learned:
		knot_knowledge_learned = true
		save_checkpoint()
		stats_changed.emit()


func has_secret(secret_id: String) -> bool:
	return (secret_id in discovered_secrets) or (secret_id in ch2_discovered_secrets)


func discover_secret(secret_id: String, secret_name: String, desc: String) -> void:
	var target_arr: Array[String] = ch2_discovered_secrets if (active_chapter == 2 or secret_id.begins_with("ch2_")) else discovered_secrets
	if secret_id in target_arr:
		return
	target_arr.append(secret_id)
	save_checkpoint()
	stats_changed.emit()
	secret_discovered.emit(secret_name, desc, target_arr.size())


func discover_story_clue(title: String, text: String) -> void:
	if story_clue_found:
		return
	story_clue_found = true
	save_checkpoint()
	stats_changed.emit()
	story_clue_unlocked.emit()
	lore_whisper.emit(title + ": " + text)


func activate_sanctuary(sanctuary_id: int, sanctuary_name: String, world_pos: Vector3) -> void:
	if active_chapter == 2 or sanctuary_id >= 200:
		if sanctuary_id not in ch2_activated_sanctuaries:
			ch2_activated_sanctuaries.append(sanctuary_id)
		ch2_last_sanctuary_id = sanctuary_id
		ch2_spawn_pos = Vector3(world_pos.x, world_pos.y + 1.2, 0.0)
	else:
		if sanctuary_id not in activated_sanctuaries:
			activated_sanctuaries.append(sanctuary_id)
		last_sanctuary_id = sanctuary_id
		spawn_pos = Vector3(world_pos.x, world_pos.y + 1.2, 0.0)
	health = max_health
	energy = max_energy
	save_checkpoint()
	stats_changed.emit()
	sanctuary_activated.emit(sanctuary_id, sanctuary_name)


func set_health(val: int) -> void:
	var clamped := clampi(val, 0, max_health)
	if clamped != health:
		health = clamped
		stats_changed.emit()


func set_energy(val: float) -> void:
	var clamped := clampf(val, 0.0, max_energy)
	energy = clamped
	var hit_bound := (clamped <= 0.0 and _last_emitted_energy > 0.0) or (clamped >= max_energy and _last_emitted_energy < max_energy)
	if hit_bound or absf(clamped - _last_emitted_energy) >= 0.25:
		_last_emitted_energy = clamped
		stats_changed.emit()


func consume_energy(amount: float, emit_feedback: bool = true) -> bool:
	if amount <= 0.0:
		return true
	if energy < amount:
		if emit_feedback:
			energy_depleted_feedback.emit()
		return false
	energy = clampf(energy - amount, 0.0, max_energy)
	_last_emitted_energy = energy
	stats_changed.emit()
	return true


func notify_region(region_name: String, subtitle: String) -> void:
	if region_name != current_region_name:
		current_region_name = region_name
		if active_chapter == 2:
			ch2_current_region = region_name
		else:
			ch1_current_region = region_name
		if is_in_gameplay:
			save_checkpoint()
		region_changed.emit(region_name, subtitle)


func has_evidence(evidence_id: String) -> bool:
	return evidence_id in collected_evidence


func save_evidence(evidence_id: String) -> void:
	if evidence_id not in collected_evidence:
		collected_evidence.append(evidence_id)
	save_checkpoint()
	stats_changed.emit()


func is_chapter_unlocked(chapter_num: int) -> bool:
	return chapter_num in unlocked_chapters


func unlock_chapter(chapter_num: int) -> void:
	if chapter_num >= 1 and chapter_num not in unlocked_chapters:
		unlocked_chapters.append(chapter_num)
	save_checkpoint()
	stats_changed.emit()


func record_chapter_complete() -> void:
	chapter_1_completed = true
	if "evidence_01" not in collected_evidence:
		collected_evidence.append("evidence_01")
	if 2 not in unlocked_chapters:
		unlocked_chapters.append(2)
	save_checkpoint()
	PillowfortStorage.set_value(RECORDS_KEY, {
		"chapter1Cleared": true,
		"chapter1Completed": true,
		"chapter2Cleared": chapter_2_completed,
		"chapter2Completed": chapter_2_completed,
		"unlockedChapters": unlocked_chapters.duplicate(),
		"collectedEvidence": collected_evidence.duplicate(),
		"evidence01": EVIDENCE_CATALOG["evidence_01"],
		"bestTimeSec": snappedf(play_time_sec, 0.1),
		"sanctuariesFound": activated_sanctuaries.size(),
		"memoriesFound": collected_memories.size(),
		"secretsFound": discovered_secrets.size(),
		"puzzlesSolved": solved_puzzles.size(),
		"dodges": dodges,
	})
	stats_changed.emit()
	chapter_completed.emit()


func record_chapter_2_complete() -> void:
	chapter_2_completed = true
	boss_silver_loom_defeated = true
	if "evidence_02" not in collected_evidence:
		collected_evidence.append("evidence_02")
	if 3 not in unlocked_chapters:
		unlocked_chapters.append(3)
	save_checkpoint()
	PillowfortStorage.set_value(RECORDS_KEY, {
		"chapter1Cleared": chapter_1_completed,
		"chapter1Completed": chapter_1_completed,
		"chapter2Cleared": true,
		"chapter2Completed": true,
		"unlockedChapters": unlocked_chapters.duplicate(),
		"collectedEvidence": collected_evidence.duplicate(),
		"evidence01": EVIDENCE_CATALOG["evidence_01"],
		"evidence02": EVIDENCE_CATALOG["evidence_02"],
		"bestTimeSec": snappedf(play_time_sec, 0.1),
		"ch2BestTimeSec": snappedf(ch2_play_time_sec, 0.1),
		"ch2SanctuariesFound": ch2_activated_sanctuaries.size(),
		"ch2MemoriesFound": ch2_collected_memories.size(),
		"ch2SecretsFound": ch2_discovered_secrets.size(),
		"ch2PuzzlesSolved": ch2_solved_puzzles.size(),
		"ch2QuestsCompleted": ch2_completed_quests.size(),
		"dodges": dodges,
	})
	stats_changed.emit()
	chapter_completed.emit()
