class_name Chapter02WorldBuilder
extends Node3D
## Constructs all 12 interconnected regions of Chapter 02 ("The Garden of Silver Threads")
## spanning ~2,740 world units (155+ screen-widths), 196+ organic traversal surfaces,
## 28+ platforming challenges, 10 environmental puzzles, 15 hidden areas, 18 Lotus Sanctuaries,
## 30+ enemy encounters across 6 new species, 3 unique mini-bosses, 3 ability shrines,
## 3 side quest spirits, 7 emotional memories, and the Region 12 4-phase boss sanctuary.
##
## Each region is built under its own Region_XX Node3D so the controller can cull distant regions
## smoothly for locked 60 FPS in WebGL2.

var _scn_moss: PackedScene = preload("res://scenes/moss_platform.tscn")
var _scn_island: PackedScene = preload("res://scenes/hanging_island.tscn")
var _scn_trunk: PackedScene = preload("res://scenes/ancient_trunk.tscn")
var _scn_curved_tree: PackedScene = preload("res://scenes/curved_ancient_tree.tscn")
var _scn_sanctuary: PackedScene = preload("res://scenes/sanctuary.tscn")
var _scn_vine: PackedScene = preload("res://scenes/swing_vine.tscn")
var _scn_updraft: PackedScene = preload("res://scenes/updraft.tscn")
var _scn_cover: PackedScene = preload("res://scenes/cover_patch.tscn")
var _scn_shrine: PackedScene = preload("res://scenes/ability_shrine.tscn")
var _scn_memory: PackedScene = preload("res://scenes/memory_fragment.tscn")
var _scn_hidden: PackedScene = preload("res://scenes/hidden_area.tscn")
var _scn_water_pool: PackedScene = preload("res://scenes/water_pool.tscn")
var _scn_waterfall: PackedScene = preload("res://scenes/waterfall.tscn")
var _scn_arch: PackedScene = preload("res://scenes/stone_arch.tscn")
var _scn_ruin: PackedScene = preload("res://scenes/ancient_ruin.tscn")
var _scn_mushroom: PackedScene = preload("res://scenes/bouncing_mushroom.tscn")
var _scn_collapsing: PackedScene = preload("res://scenes/collapsing_branch.tscn")
var _scn_moving: PackedScene = preload("res://scenes/moving_platform.tscn")
var _scn_crystal: PackedScene = preload("res://scenes/magic_crystal.tscn")
var _scn_god_ray: PackedScene = preload("res://scenes/god_ray.tscn")

signal region_loaded(region_idx: int, root: Node3D)
signal region_unloaded(region_idx: int)

const TOTAL_REGIONS := 12

var region_roots: Array[Node3D] = []
var major_boss: SilverLoomBoss = null
var mother_echo_droplet: Ch2Region0102.Ch2MotherEchoDroplet = null
var lake_reflection_spot: Ch2Region0506.Ch2LakeReflectionSpot = null
var observatory_constellation_puzzle: Ch2Region0708.Ch2ObservatoryConstellationPuzzle = null
var fallen_knight_boss: Ch2Region0910.Ch2KnightOfBlackThreadsBoss = null
var silver_flower_crown_shrine: Ch2Region1112.Ch2SilverFlowerCrownShrine = null
var palace_of_silver_threads: Ch2Region1112.Ch2PalaceOfSilverThreads = null
var _root_passage_left: Node3D = null
var _root_passage_right: Node3D = null
var _root_passage_glow: OmniLight3D = null
var _current_build_idx: int = -1
var total_surfaces: int = 0
var total_enemies: int = 0
var total_sanctuaries: int = 0
var total_secrets: int = 0
var total_memories: int = 0
var total_puzzles: int = 0


func init_streaming() -> void:
	for i in range(region_roots.size()):
		if region_roots[i] != null and is_instance_valid(region_roots[i]):
			region_roots[i].queue_free()
	region_roots.clear()
	region_roots.resize(TOTAL_REGIONS)
	for i in range(TOTAL_REGIONS):
		region_roots[i] = null
	total_surfaces = 0
	total_enemies = 0
	total_sanctuaries = 0
	total_secrets = 0
	total_memories = 0
	total_puzzles = 0


func stream_around_region(active_idx: int, neighbor_radius: int = 1) -> void:
	if region_roots.size() != TOTAL_REGIONS:
		init_streaming()
	var center := clampi(active_idx, 0, TOTAL_REGIONS - 1)
	# 1. Unload distant regions first to reclaim memory, lights, particles, and physics bodies
	for i in range(TOTAL_REGIONS):
		if absi(i - center) > neighbor_radius and region_roots[i] != null:
			unload_region(i)
	# 2. Load current region and its immediate neighbors only (max 2-3 regions in memory)
	for i in range(maxi(0, center - neighbor_radius), mini(TOTAL_REGIONS - 1, center + neighbor_radius) + 1):
		if region_roots[i] == null or not is_instance_valid(region_roots[i]):
			load_region(i)


func load_region(region_idx: int) -> Node3D:
	if region_idx < 0 or region_idx >= TOTAL_REGIONS:
		return null
	if region_roots.size() != TOTAL_REGIONS:
		init_streaming()
	if region_roots[region_idx] != null and is_instance_valid(region_roots[region_idx]):
		return region_roots[region_idx]

	_current_build_idx = region_idx
	match region_idx:
		0: _build_region_01_silent_passage()
		1: _build_region_02_dewlight_gardens()
		2: _build_region_03_hanging_canopy()
		3: _build_region_04_abandoned_nursery()
		4: _build_region_05_mirror_lake()
		5: _build_region_06_flooded_cathedral()
		6: _build_region_07_forest_of_lost_voices()
		7: _build_region_08_silver_observatory()
		8: _build_region_09_black_silk_labyrinth()
		9: _build_region_10_fallen_knight()
		10: _build_region_11_queens_memories()
		11: _build_region_12_palace_of_silver_threads()
	_current_build_idx = -1

	var root := region_roots[region_idx]
	if root != null and is_instance_valid(root):
		_add_region_extras(region_idx, root)
		_ground_region_environment(root)
		region_loaded.emit(region_idx, root)
	return root


func _ground_region_environment(root: Node3D) -> void:
	## World-space terrain height detection pass applied to every streamed Chapter 02 region.
	## Aligns trees, ruins, and shrines to detected local terrain height so no environmental
	## prop floats or overlaps awkwardly, while leaving gameplay platforms & collisions untouched.
	var spans := TerrainGroundingHelper.collect_terrain_spans(root)
	if spans.is_empty():
		return
	var rg: Dictionary = EnvironmentConfig.ROOT_GROUNDING
	var sup_sink: float = float(rg["supported_tree_sink_y"])
	var unsup_sink: float = float(rg["unsupported_tree_sink_y"])
	var valley_sink: float = float(rg["valley_fallback_sink_y"])
	var ruin_sink: float = float(rg["ruin_sink_y"])
	for child in root.get_children():
		if child is Ch2AncientWhiteTree:
			var tr := child as Ch2AncientWhiteTree
			if tr.is_root_arch:
				continue
			var sample := TerrainGroundingHelper.sample_terrain_height(tr.position.x, tr.position.y, spans)
			var ground_y: float = float(sample["y"])
			var min_vy: float = float(sample["min_valley_y"])
			# Embed buttress root flare naturally just beneath terrain surface
			var target_y := ground_y - sup_sink if bool(sample["supported"]) else minf(ground_y - unsup_sink, min_vy - valley_sink)
			tr.position.y = target_y
		elif child is Node3D and (child.name == "BrokenMarbleRuin" or child.name == "ForgottenShrine"):
			var prop := child as Node3D
			var sample := TerrainGroundingHelper.sample_terrain_height(prop.position.x, prop.position.y, spans)
			var ground_y: float = float(sample["y"])
			prop.position.y = ground_y - ruin_sink


func unload_region(region_idx: int) -> void:
	if region_idx < 0 or region_idx >= region_roots.size():
		return
	var root := region_roots[region_idx]
	region_roots[region_idx] = null
	match region_idx:
		0:
			mother_echo_droplet = null
			_root_passage_left = null
			_root_passage_right = null
			_root_passage_glow = null
		4:
			lake_reflection_spot = null
		7:
			observatory_constellation_puzzle = null
		9:
			fallen_knight_boss = null
		10:
			silver_flower_crown_shrine = null
		11:
			major_boss = null
			palace_of_silver_threads = null
	if root != null and is_instance_valid(root):
		if root.get_parent() == self:
			remove_child(root)
		root.queue_free()
	region_unloaded.emit(region_idx)


func get_loaded_region_count() -> int:
	var c := 0
	for r in region_roots:
		if r != null and is_instance_valid(r):
			c += 1
	return c


func get_loaded_region_indices() -> Array[int]:
	var out: Array[int] = []
	for i in range(region_roots.size()):
		if region_roots[i] != null and is_instance_valid(region_roots[i]):
			out.append(i)
	return out


func build_all_regions() -> void:
	init_streaming()
	for i in range(TOTAL_REGIONS):
		load_region(i)


func open_ancient_root_passage() -> void:
	if not is_inside_tree():
		return
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _root_passage_left != null and is_instance_valid(_root_passage_left):
		tw.tween_property(_root_passage_left, "position:y", _root_passage_left.position.y + 1.1, 2.2)
		tw.tween_property(_root_passage_left, "rotation_degrees:z", 22.0, 2.2)
	if _root_passage_right != null and is_instance_valid(_root_passage_right):
		tw.tween_property(_root_passage_right, "position:y", _root_passage_right.position.y + 1.1, 2.2)
		tw.tween_property(_root_passage_right, "rotation_degrees:z", -22.0, 2.2)
	if _root_passage_glow != null and is_instance_valid(_root_passage_glow):
		tw.tween_property(_root_passage_glow, "light_energy", 2.4, 1.8)


func _add_region_extras(ridx: int, root: Node3D) -> void:
	# Per-region suspended memory droplet & elevated scenic canopy ledges (streamed with each region)
	var droplets := [
		[0, Vector3(32, 3.0, 0), "drop_01", "قطره‌ی خاطره: «قرن‌هاست آفتاب به این باغ نتابیده؛ اما هنوز صدای خنده‌اش در گوشم زنده است...»"],
		[1, Vector3(260, 7.6, 0), "drop_02", "قطره‌ی خاطره: «اگر آخرین نامش را از یاد ببرم، آیا واقعاً برای همیشه رفته است؟»"],
		[2, Vector3(486, 6.8, 0), "drop_03", "قطره‌ی خاطره: «در آینه‌ی آب نگاه می‌کنم؛ چهره‌اش هر روز کمی محوتر می‌شود و قلبم می‌لرزد...»"],
		[3, Vector3(734, 10.6, 0), "drop_04", "قطره‌ی خاطره: «آراخنا تارها را از سرِ کینه نبافت؛ او تنها می‌خواست یادِ فرزندش را از فراموشی نجات دهد.»"],
		[4, Vector3(968, 7.8, 0), "drop_05", "قطره‌ی خاطره: «دریاچه‌ی آینه چیزهایی را نشان می‌دهد که در دنیای بالا دیگر وجود ندارند...»"],
		[5, Vector3(1194, 9.6, 0), "drop_06", "قطره‌ی خاطره: «زیرِ محرابِ مرمرینِ این کلیسای غرق‌شده، آخرین یادگارِ نور در سکوت آرمیده است...»"],
		[6, Vector3(1416, 10.2, 0), "drop_07", "قطره‌ی خاطره: «در این جنگل، هزاران تارِ نقره‌ای هنوز صدای کسانی را نگه داشته‌اند که از یاد رفته‌اند...»"],
		[7, Vector3(1660, 11.2, 0), "drop_08", "قطره‌ی خاطره: «ستارگان رصدخانه‌ی نقره‌ای را می‌شمردیم و قول دادیم هیچ‌گاه آن نشانِ هلال ماه را فراموش نکنیم.»"],
		[8, Vector3(1896, 11.2, 0), "drop_09", "قطره‌ی خاطره: «روزگاری آراخنا در همین دشت برای فرزندش لالایی می‌خواند؛ پیش از آن‌که تاریکی همه‌چیز را ببلعد.»"],
		[9, Vector3(2116, 16.4, 0), "drop_10", "قطره‌ی خاطره: «هرچه محکم‌تر خاطره‌ای را در بند بکشی، آرامشِ آن روح دورتر می‌شود...»"],
		[10, Vector3(2364, 12.6, 0), "drop_11", "قطره‌ی خاطره: «دوست داشتن یعنی به یاد آوردن با مهربانی، نه حبس کردن در تارهای اندوه.»"],
		[11, Vector3(2570, 14.0, 0), "drop_12", "قطره‌ی خاطره: «ملکه‌ی باغ در دلِ تارها منتظر است؛ شاید نورِ کوچک تو بتواند اندوهِ کهنش را آرام کند.»"],
	]
	for item in droplets:
		if int(item[0]) == ridx:
			root.add_child(Ch2Mechanics.create_memory_droplet(item[1], str(item[2]), str(item[3]), 7.8))

	var extra_ledges := [
		[0, Vector3(48, 6.2, 0)], [0, Vector3(160, 7.6, 0)],
		[1, Vector3(322, 11.4, 0)], [2, Vector3(492, 9.8, 0)],
		[2, Vector3(580, 10.6, 0)], [3, Vector3(718, 12.2, 0)],
		[3, Vector3(814, 13.8, 0)], [4, Vector3(968, 11.2, 0)],
		[5, Vector3(1192, 8.6, 0)], [5, Vector3(1296, 9.8, 0)],
		[6, Vector3(1378, 11.4, 0)], [7, Vector3(1660, 13.8, 0)],
		[8, Vector3(1884, 13.2, 0)], [9, Vector3(2132, 22.8, 0)],
		[10, Vector3(2390, 15.0, 0)], [11, Vector3(2644, 19.6, 0)],
	]
	for item in extra_ledges:
		if int(item[0]) == ridx:
			_add_plat(root, item[1], Vector3(1.25, 1.0, 1.0), true)


func _make_region(reg_name: String) -> Node3D:
	var r := Node3D.new()
	r.name = reg_name
	add_child(r)
	if _current_build_idx >= 0 and _current_build_idx < region_roots.size():
		region_roots[_current_build_idx] = r
	else:
		region_roots.append(r)
	return r


func _add_plat(parent: Node3D, pos: Vector3, sc: Vector3 = Vector3(1.0, 1.0, 1.0), use_island: bool = false) -> Node3D:
	var inst := (_scn_island if use_island else _scn_moss).instantiate() as Node3D
	inst.position = pos
	inst.scale = sc
	parent.add_child(inst)
	Ch2EnvironmentProps.apply_nocturnal_platform_skin(inst)
	# Dress select Chapter 02 ledges naturally at outer edges rather than every platform
	var h_seed := int(absf(pos.x * 13.0 + pos.y * 29.0))
	if h_seed % 5 == 0:
		parent.add_child(Ch2EnvironmentProps.create_lavender_flower_cluster(pos + Vector3(0.86 * sc.x, 0.04, -0.44), h_seed))
	elif h_seed % 5 == 2:
		parent.add_child(Ch2EnvironmentProps.create_luminous_blue_mushroom_cluster(pos + Vector3(-0.84 * sc.x, 0.02, -0.40), h_seed))
	if h_seed % 7 == 0:
		parent.add_child(Ch2EnvironmentProps.create_dew_drop_cluster(pos + Vector3(0.0, -0.78, 0.15), h_seed))
	total_surfaces += 1
	return inst


func _add_moving(parent: Node3D, pos: Vector3, offset: Vector3, speed: float = 1.1) -> Node3D:
	var inst := _scn_moving.instantiate() as Node3D
	inst.position = pos
	inst.set("move_offset", offset)
	inst.set("move_speed", speed)
	parent.add_child(inst)
	Ch2EnvironmentProps.apply_nocturnal_platform_skin(inst)
	total_surfaces += 1
	return inst


func _add_collapsing(parent: Node3D, pos: Vector3) -> Node3D:
	var inst := _scn_collapsing.instantiate() as Node3D
	inst.position = pos
	parent.add_child(inst)
	Ch2EnvironmentProps.apply_nocturnal_platform_skin(inst)
	total_surfaces += 1
	return inst


func _add_mushroom(parent: Node3D, pos: Vector3, boost: float = 12.2) -> Node3D:
	var inst := _scn_mushroom.instantiate() as Node3D
	inst.position = pos
	inst.set("bounce_velocity", boost)
	inst.set("cap_tint", Color(0.32, 0.78, 0.98)) # Luminous nocturnal blue / glass cyan #83DCEB
	parent.add_child(inst)
	total_surfaces += 1
	return inst


func _add_vine(parent: Node3D, pos: Vector3) -> Node3D:
	var inst := _scn_vine.instantiate() as Node3D
	inst.position = pos
	parent.add_child(inst)
	return inst


func _add_updraft(parent: Node3D, pos: Vector3, sc: Vector3 = Vector3(1.0, 1.4, 1.0)) -> Node3D:
	var inst := _scn_updraft.instantiate() as Node3D
	inst.position = pos
	inst.scale = sc
	parent.add_child(inst)
	return inst


func _add_sanctuary(parent: Node3D, sid: int, sname_fa: String, pos: Vector3) -> Node3D:
	var inst := _scn_sanctuary.instantiate() as Node3D
	inst.position = pos
	inst.set("sanctuary_id", sid)
	inst.set("sanctuary_name", sname_fa)
	parent.add_child(inst)
	total_sanctuaries += 1
	return inst


func _add_memory(parent: Node3D, mid: String, title_fa: String, text_fa: String, pos: Vector3, lines_fa: PackedStringArray, img_path: String = "res://assets/textures/memory_ch02_silver_loom.png") -> Node3D:
	var inst := _scn_memory.instantiate() as Node3D
	inst.position = pos
	inst.set("memory_id", mid)
	inst.set("memory_title", title_fa)
	inst.set("memory_text", text_fa)
	inst.set("vignette_lines", lines_fa)
	inst.set("vignette_image_path", img_path)
	parent.add_child(inst)
	total_memories += 1
	return inst


func _add_hidden(parent: Node3D, sid: String, sname_fa: String, desc_fa: String, pos: Vector3) -> Node3D:
	var inst := _scn_hidden.instantiate() as Node3D
	inst.position = pos
	inst.set("secret_id", sid)
	inst.set("secret_name", sname_fa)
	inst.set("secret_desc", desc_fa)
	parent.add_child(inst)
	total_secrets += 1
	return inst


func _add_shrine(parent: Node3D, ab_id: String, title_fa: String, desc_fa: String, pos: Vector3) -> Node3D:
	var inst := _scn_shrine.instantiate() as Node3D
	inst.position = pos
	inst.set("ability_id", ab_id)
	inst.set("ability_title", title_fa)
	inst.set("ability_desc", desc_fa)
	parent.add_child(inst)
	return inst


func _add_enemy(parent: Node3D, sp: String, pos: Vector3, patrol: float = 5.0) -> Ch2SilverEnemy:
	var en := Ch2SilverEnemy.new()
	en.species = sp
	en.patrol_range = patrol
	en.position = pos
	parent.add_child(en)
	total_enemies += 1
	return en


func _add_miniboss(parent: Node3D, mb_id: String, pos: Vector3) -> Ch2MiniBoss:
	var mb := Ch2MiniBoss.new()
	mb.miniboss_id = mb_id
	mb.position = pos
	parent.add_child(mb)
	return mb


func _add_puzzle(parent: Node3D, pid: String, title_fa: String, node_positions: Array[Vector3], ordered: bool, bridge_pos: Vector3, accent: Color = Color(0.76, 0.92, 1.0)) -> Ch2Mechanics.Ch2PuzzleController:
	var br := Ch2Mechanics.create_thread_bridge(bridge_pos, 9.5, false, 0.0)
	parent.add_child(br)
	total_surfaces += 1
	var ctrl := Ch2Mechanics.Ch2PuzzleController.new()
	ctrl.name = "Puzzle_" + pid
	ctrl.reward_bridge = br
	parent.add_child(ctrl)
	ctrl.setup_puzzle(pid, title_fa, node_positions, ordered, accent)
	total_puzzles += 1
	return ctrl


func _add_quest_spirit(parent: Node3D, qid: String, title_fa: String, intro_fa: String, done_fa: String, req_puzzle: String, pos: Vector3) -> void:
	var sp := Ch2Mechanics.Ch2SideQuestSpirit.new()
	sp.quest_id = qid
	sp.quest_title_fa = title_fa
	sp.intro_line_fa = intro_fa
	sp.complete_line_fa = done_fa
	sp.required_puzzle_id = req_puzzle
	sp.position = pos
	parent.add_child(sp)


func _spawn_white_tree(parent: Node3D, pos: Vector3, height: float, rad: float, lean: float, seed_val: int, is_hero: bool = false, is_arch: bool = false) -> Ch2AncientWhiteTree:
	var tr := Ch2AncientWhiteTree.new()
	tr.position = pos
	tr.tree_height = height
	tr.trunk_radius = rad
	tr.lean_dir = lean
	tr.tree_seed = seed_val
	tr.is_hero_tree = is_hero
	tr.is_root_arch = is_arch
	parent.add_child(tr)
	return tr


func _add_scenery(parent: Node3D, base_x: float, base_y: float, span: float, theme: String) -> void:
	# Visual Update 05 + 09/10 — Centralized tree placement & environmental density from EnvironmentConfig
	var tp: Dictionary = EnvironmentConfig.TREE_PLACEMENT
	var ed: Dictionary = EnvironmentConfig.ENVIRONMENTAL_DENSITY
	var step: float = float(tp["ch2_scenery_step_x"])
	var x: float = base_x + (float(tp["ch2_start_offset_first_region"]) if base_x < 1.0 else float(tp["ch2_start_offset_other_region"]))
	var z_base: float = float(tp["ch2_z_base"])
	var z_step: float = float(tp["ch2_z_band_step"])
	var h_base: float = float(tp["ch2_height_base"])
	var h_step: float = float(tp["ch2_height_step"])
	var r_base: float = float(tp["ch2_radius_base"])
	var r_step: float = float(tp["ch2_radius_step"])
	var ruin_mod: int = int(ed["ch2_ruin_mod"])
	var statue_mod: int = int(ed["ch2_statue_mod"])
	var ray_mod: int = int(ed["ch2_god_ray_mod"])
	var curtain_mod: int = int(ed["ch2_silk_curtain_mod"])
	var cocoon_mod: int = int(ed["ch2_lantern_cocoon_mod"])
	var thread_mod: int = int(ed["ch2_ambient_thread_mod"])
	var idx := 0
	while x < base_x + span - 14.0:
		var seed_v := int(absf(x * 17.0 + base_y * 31.0)) + idx * 43 + 19
		var lean := 1.0 if (idx % 2 == 0) else -1.0
		var z_depth := z_base - float(idx % 3) * z_step
		var t_height := h_base + float(idx % 4) * h_step
		var t_rad := r_base + float(idx % 3) * r_step
		_spawn_white_tree(parent, Vector3(x, base_y - 2.4, z_depth), t_height, t_rad, lean, seed_v, idx % 2 == 0, false)

		if idx % ruin_mod == 1:
			parent.add_child(Ch2EnvironmentProps.create_broken_marble_ruin(Vector3(x + 12.0, base_y - 0.6, -3.4), seed_v))
		elif idx % statue_mod == 2:
			parent.add_child(Ch2EnvironmentProps.create_forgotten_statue(Vector3(x + 13.5, base_y - 0.5, -3.1), seed_v))

		if idx % ray_mod == 0:
			var ray := _scn_god_ray.instantiate() as Node3D
			ray.position = Vector3(x + 7.0, base_y + 11.5, -3.4)
			parent.add_child(ray)
			Ch2EnvironmentProps.apply_nocturnal_god_ray(ray)
		elif idx % ray_mod == 2:
			parent.add_child(Ch2EnvironmentProps.create_volumetric_moonbeam(
				Vector3(x + 15.0, base_y + 8.8, -3.8),
				12.0, 22.0, -19.0 - float(idx % 3) * 3.0, seed_v
			))

		if idx % curtain_mod == 0:
			parent.add_child(Ch2EnvironmentProps.create_hanging_silk_curtain(Vector3(x + 8.0, base_y + 11.5, -2.8), 3.0, 8.2, seed_v))
		if idx % cocoon_mod == 2:
			parent.add_child(Ch2EnvironmentProps.create_hanging_lantern_cocoon(Vector3(x + 16.0, base_y + 9.8, -2.0), 3.8 + float(idx % 3) * 0.8, seed_v))

		if idx % 6 == 1:
			parent.add_child(Ch2EnvironmentProps.create_spiderweb_bridge_decor(Vector3(x + 18.0, base_y + 2.8, -2.6), 10.5))
		if idx % 6 == 3:
			parent.add_child(Ch2Mechanics.create_ethereal_light_thread(Vector3(x + 12.0, base_y + 6.4, -1.6), 6.8, 4.0))
		if idx % 4 == 2:
			# Breakable corrupted silk web (gameplay interactive — preserved!)
			parent.add_child(Ch2Mechanics.create_corrupted_thread(Vector3(x + 20.0, base_y + 1.0, -0.4), 5.0, 2.5))

		if (theme == "water" or idx % 5 == 0):
			var wf := _scn_waterfall.instantiate() as Node3D
			wf.position = Vector3(x + 9.0, base_y + 4.2, -5.4)
			parent.add_child(wf)
			Ch2EnvironmentProps.apply_nocturnal_waterfall(wf)
			parent.add_child(Ch2EnvironmentProps.create_dark_reflective_lake(Vector3(x + 9.0, base_y - 1.6, -3.6), Vector2(18.0, 5.5)))

		if (theme == "crystal" or theme == "silver") and idx % 2 == 0:
			var cr := _scn_crystal.instantiate() as Node3D
			cr.position = Vector3(x + 18.0, base_y + 0.4, -2.6)
			parent.add_child(cr)

		# Sparse ambient silver thread (reduced by 75% so air around Lumi stays clean)
		if idx % thread_mod == 0:
			parent.add_child(Ch2Mechanics.create_ambient_silver_thread(Vector3(x + 5.0, base_y + 8.4, -2.6), 11.0))
		x += step
		idx += 1


# ==============================================================================
# REGION 01 (x: 0..220) — THE SILENT PASSAGE («گذرگاه خاموش»)
# Section 12: Warm golden entrance -> cold silver moonlight, tiny silver threads
# stretched between ancient roots, Golden Butterfly guide, hanging water droplet
# with faint girl laughter & mother's voice («مامان؟» / «تو اینجایی؟») shattering
# into glowing particles, and distant shadowy movement without immediate combat.
# ==============================================================================
func _build_region_01_silent_passage() -> void:
	var r := _make_region("Region_01_SilentPassage")
	_add_scenery(r, 0.0, 0.0, 220.0, "silver")

	# Curated volumetric light shafts shifting smoothly from warm gold into cold silver moonlight
	r.add_child(Ch2Region0102.create_warm_golden_sunbeam(Vector3(12.0, 9.0, -4.0), 13.5, 22.0, -23.0, 1.0, 100))
	r.add_child(Ch2Region0102.create_warm_golden_sunbeam(Vector3(62.0, 9.2, -4.4), 13.5, 23.0, -26.0, 0.42, 108))
	r.add_child(Ch2Region0102.create_warm_golden_sunbeam(Vector3(138.0, 9.6, -4.6), 14.0, 24.0, -27.0, 0.0, 116))

	r.add_child(Ch2EnvironmentProps.create_dark_reflective_lake(Vector3(18.0, -1.35, -3.2), Vector2(28.0, 6.2)))
	r.add_child(Ch2EnvironmentProps.create_forgotten_statue(Vector3(26.5, -0.25, -4.0), 101))
	r.add_child(Ch2EnvironmentProps.create_hanging_lantern_cocoon(Vector3(13.2, 8.8, -1.8), 3.2, 102))
	# Interactive catenary silk bridge spanning between first ledges (bends under Lumi's weight — preserved!)
	var intro_bridge := Ch2Mechanics.create_thread_bridge(Vector3(16.0, 0.35, 0.0), 7.4, true, 0.0)
	r.add_child(intro_bridge)
	total_surfaces += 1

	# Ancient Root Passage concealed behind enormous silver-white tree roots (dominant entrance focal point)
	var passage_root := Node3D.new()
	passage_root.name = "AncientRootPassage"
	passage_root.position = Vector3(2.2, 0.0, -1.8)
	r.add_child(passage_root)

	_root_passage_left = _spawn_white_tree(passage_root, Vector3(-3.2, -1.2, -0.6), 11.8, 1.05, 1.0, 701, true, true)
	_root_passage_left.rotation_degrees = Vector3(0.0, 0.0, 3.0)

	_root_passage_right = _spawn_white_tree(passage_root, Vector3(3.4, -1.2, -0.9), 11.2, 0.96, -1.0, 702, true, true)
	_root_passage_right.rotation_degrees = Vector3(0.0, 0.0, -3.0)

	_root_passage_glow = OmniLight3D.new()
	_root_passage_glow.light_color = Color(1.0, 0.886, 0.604) # Warm golden forest light contrasting with silver
	_root_passage_glow.light_energy = 1.45
	_root_passage_glow.omni_range = 13.0
	_root_passage_glow.light_cull_mask = 1
	_root_passage_glow.position = Vector3(0.0, 2.6, 0.8)
	passage_root.add_child(_root_passage_glow)

	# Curated silver-thread root pairs spaced generously through the passage (50% fewer extra trees)
	var thread_spots := [
		Vector3(52.0, 1.4, -0.8),
		Vector3(148.0, 3.1, -0.8),
	]
	for ti in range(thread_spots.size()):
		var tp: Vector3 = thread_spots[ti]
		_spawn_white_tree(r, tp + Vector3(-4.4, -1.4, -2.2), 9.8, 0.78, 1.0, 730 + ti * 2, false, true)
		_spawn_white_tree(r, tp + Vector3(4.4, -1.4, -2.8), 10.6, 0.84, -1.0, 731 + ti * 2, false, true)
		r.add_child(Ch2Region0102.create_root_silver_threads(tp, 5.8, 4.4, 120 + ti))

	# Emotional centerpiece: Glowing hanging water droplet containing faint little girl laughter.
	# Touching it triggers mother's gentle voice, «مامان؟» / «تو اینجایی؟», and glowing particle shatter!
	mother_echo_droplet = Ch2Region0102.create_mother_echo_droplet(Vector3(64.0, 3.55, 0.0), 8.5)
	r.add_child(mother_echo_droplet)

	# Suspicious shadowy movement in the distant background mist (pure atmosphere, no immediate combat)
	r.add_child(Ch2Region0102.create_distant_shadow_watcher(Vector3(96.0, 2.4, -8.4), 9.5, 1))
	r.add_child(Ch2Region0102.create_distant_shadow_watcher(Vector3(138.0, 2.2, -9.2), 10.5, 2))
	r.add_child(Ch2Region0102.create_distant_shadow_watcher(Vector3(176.0, 2.8, -8.8), 9.0, 3))
	r.add_child(Ch2Region0102.create_distant_shadow_watcher(Vector3(204.0, 2.5, -9.8), 8.5, 4))

	var strip := [
		Vector3(8, 0, 0), Vector3(24, 0.5, 0), Vector3(40, 1.4, 0), Vector3(56, 2.2, 0),
		Vector3(64, 2.2, 0), Vector3(76, 1.6, 0), Vector3(92, 2.6, 0), Vector3(108, 3.8, 0),
		Vector3(124, 4.4, 0), Vector3(140, 3.2, 0), Vector3(156, 2.5, 0), Vector3(172, 3.5, 0),
		Vector3(188, 4.2, 0), Vector3(204, 3.6, 0), Vector3(216, 3.0, 0),
	]
	for p in strip:
		_add_plat(r, p, Vector3(1.65, 1.0, 1.0))
	# Upper hidden balcony & cover
	_add_plat(r, Vector3(98, 9.2, 0), Vector3(1.4, 1.0, 1.0), true)
	_add_plat(r, Vector3(116, 10.6, 0), Vector3(1.4, 1.0, 1.0), true)
	var cov := _scn_cover.instantiate() as Node3D
	cov.position = Vector3(144, 3.7, 0.2)
	r.add_child(cov)

	_add_sanctuary(r, 201, "محراب گذرگاه خاموش", Vector3(10.0, 0.35, 0))
	_add_hidden(r, "ch2_secret_1", "تاقچه‌ی شبنم ماه", "پناهگاهی خاموش میان تارهای نقره‌ای آغازین.", Vector3(116, 11.4, 0))


# ==============================================================================
# REGION 02 (x: 220..440) — THE DEWLIGHT GARDENS («باغ‌های نورِ شبنم»)
# Section 13: Enormous transparent dew droplets, luminous flowers, elastic silk
# platforms, moving flower platforms, hidden paths behind silver waterfalls,
# small trapped forest spirits, first Silk Crawler enemies, 3-droplet moonlight
# refraction puzzle opening a giant flower gate, and hidden Memory Fragment 01.
# ==============================================================================
func _build_region_02_dewlight_gardens() -> void:
	var r := _make_region("Region_02_DewlightGardens")
	_add_scenery(r, 220.0, 2.0, 220.0, "water")

	# Main garden terraces (with intentional elastic-silk & moving-flower platform gaps!)
	var pts := [
		Vector3(230, 3.0, 0), Vector3(246, 4.0, 0), Vector3(268, 5.4, 0),
		Vector3(292, 6.2, 0), Vector3(310, 6.4, 0), Vector3(332, 6.4, 0),
		Vector3(362, 6.8, 0), Vector3(378, 7.2, 0), Vector3(398, 7.2, 0),
		Vector3(424, 5.8, 0),
	]
	for p in pts:
		_add_plat(r, p, Vector3(1.6, 1.0, 1.0))

	# Enormous transparent dew droplets & extra lush luminous flowers filling the garden
	var giant_drops := [
		[Vector3(238, 8.8, -1.6), 1.15, 6.5],
		[Vector3(256, 10.6, -2.4), 1.45, 7.2],
		[Vector3(286, 12.2, -2.2), 1.35, 6.8],
		[Vector3(318, 13.4, -2.5), 1.60, 7.0],
		[Vector3(346, 15.2, -2.8), 1.55, 6.5],
		[Vector3(384, 13.8, -2.1), 1.40, 7.2],
		[Vector3(414, 11.4, -1.9), 1.25, 6.8],
	]
	for gi in range(giant_drops.size()):
		var gd: Array = giant_drops[gi]
		r.add_child(Ch2Region0102.create_giant_dew_droplet(gd[0], float(gd[1]), float(gd[2]), 200 + gi))
		r.add_child(Ch2EnvironmentProps.create_lavender_flower_cluster(Vector3((gd[0] as Vector3).x, 4.8 + float(gi % 3) * 0.8, -1.1), 300 + gi))

	# Elastic silk platforms (damped spring bounce/flex)
	r.add_child(Ch2Region0102.create_elastic_silk_platform(Vector3(257, 4.8, 0), 4.8, 13.8))
	r.add_child(Ch2Region0102.create_elastic_silk_platform(Vector3(301, 6.6, 0), 4.6, 14.4))
	r.add_child(Ch2Region0102.create_elastic_silk_platform(Vector3(340, 7.2, 0), 4.8, 14.6))
	r.add_child(Ch2Region0102.create_elastic_silk_platform(Vector3(386, 7.5, 0), 4.4, 13.6))
	total_surfaces += 4

	# Moving luminous flower platforms
	r.add_child(Ch2Region0102.create_moving_flower_platform(Vector3(275, 7.4, 0), Vector3(7.5, 1.4, 0), 0.88, Color(0.76, 0.66, 0.96)))
	r.add_child(Ch2Region0102.create_moving_flower_platform(Vector3(318, 9.2, 0), Vector3(6.2, 2.2, 0), 0.82, Color(0.56, 0.88, 0.98)))
	r.add_child(Ch2Region0102.create_moving_flower_platform(Vector3(346, 10.6, 0), Vector3(5.4, 1.2, 0), 0.90, Color(0.84, 0.72, 0.98)))
	r.add_child(Ch2Region0102.create_moving_flower_platform(Vector3(407, 7.0, 0), Vector3(7.2, -0.8, 0), 0.85, Color(0.64, 0.92, 0.98)))
	total_surfaces += 4

	# Elevated garden perches & secret waterfall alcoves
	_add_plat(r, Vector3(282, 5.4, -0.1), Vector3(1.5, 1.0, 1.0), true) # Hidden alcove behind Silver Waterfall #1
	_add_plat(r, Vector3(308, 11.6, 0), Vector3(1.4, 1.0, 1.0), true)   # High elastic-silk perch (Trapped Spirit #2)
	_add_plat(r, Vector3(350, 10.8, 0), Vector3(1.35, 1.0, 1.0), true)  # Mid-puzzle perch for Droplet #2
	_add_plat(r, Vector3(386, 11.0, 0), Vector3(1.4, 1.0, 1.0), true)   # High perch (Trapped Spirit #3)
	_add_plat(r, Vector3(396, 7.4, -0.2), Vector3(1.6, 1.0, 1.0), true) # Hidden alcove behind Silver Waterfall #2 (Memory Fragment 01!)

	# Hidden paths behind shimmering Silver Waterfalls
	r.add_child(Ch2Region0102.create_silver_waterfall_curtain(Vector3(282, 8.8, 0), 5.6, 9.2))
	r.add_child(Ch2Region0102.create_silver_waterfall_curtain(Vector3(396, 10.8, 0), 5.8, 9.6))

	# Small trapped forest spirits Lumi can free (via E, Light Burst, Light Blade, or Spirit Thread)
	r.add_child(Ch2Region0102.create_trapped_forest_spirit(
		Vector3(282.5, 6.5, -0.1),
		"dew_spirit_1",
		"روحِ جنگل آزاد شد: «پشت این آبشارِ نقره‌ای در تارها گیر افتاده بودم... نورِ تو باغ را دوباره زنده کرد!»"
	))
	r.add_child(Ch2Region0102.create_trapped_forest_spirit(
		Vector3(308.0, 12.8, 0.0),
		"dew_spirit_2",
		"روحِ جنگل آزاد شد: «چه مهربان! این گل‌های شبنم به یادِ تو خواهند درخشید.»"
	))
	r.add_child(Ch2Region0102.create_trapped_forest_spirit(
		Vector3(386.0, 12.2, 0.0),
		"dew_spirit_3",
		"روحِ جنگل آزاد شد: «پشتِ آبشارِ نقره‌ایِ پیشِ رو، خاطره‌ای گرم از کلبه‌ای کوچک پنهان شده است...»"
	))

	# Environmental Puzzle: Redirect moonlight through 3 hanging dew droplets to open the Giant Flower Gate!
	r.add_child(Ch2Region0102.create_moonlight_droplet_puzzle(
		Vector3(334.0, 16.0, 0.0),
		[
			Vector3(334.0, 8.8, 0.0),
			Vector3(350.0, 12.6, 0.0),
			Vector3(362.0, 9.2, 0.0),
		],
		Vector3(374.0, 7.2, 0.0)
	))
	total_puzzles += 1

	# Optional high anchors for backtracking once Spirit Thread is unlocked in Region 03
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(296, 10.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(322, 11.4, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(368, 12.4, 0)))

	# Memory Fragment 01 hidden behind Silver Waterfall #2:
	# Lumi and her mother making flower crowns beside their little cottage (Persian Gandom font)
	_add_memory(
		r,
		"ch2_mem_1",
		"خاطره‌ی ۰۱: تاج‌های گل کنار کلبه",
		"لومی و مادرش کنار کلبه‌ی کوچکشان نشسته بودند و با شکوفه‌های وحشی و اسطوخودوس تاج گل می‌بافتند.",
		Vector3(396.0, 8.2, -0.2),
		PackedStringArray([
			"«کنار کلبه‌ی کوچکمان روی چمنِ آفتاب‌خورده نشسته بودیم و با شکوفه‌های وحشی تاج گل می‌بافتیم...»",
			"«مادرم تاج گل را روی موهای سفیدم گذاشت، لبخند زد و گفت: هر گل، یادگاری از مهربانیِ توست، لومی...»",
		]),
		"res://assets/textures/memory_ch02_flower_crowns.png"
	)

	_add_sanctuary(r, 202, "محراب باغ‌های شبنم", Vector3(246, 4.6, 0))
	_add_sanctuary(r, 203, "محراب دروازه‌ی گل", Vector3(380, 7.8, 0))
	_add_hidden(r, "ch2_secret_2", "پناهگاه پشت آبشار نقره‌ای", "مسیر پنهانی در پسِ پرده‌ی آبشارِ نقره‌ای.", Vector3(282, 6.2, -0.1))
	_add_hidden(r, "ch2_secret_3", "خلوتگاه تاج‌های گل", "گوشه‌ای پنهان پشت آبشار نقره‌ای که خاطره‌ای گرم در آن می‌درخشد.", Vector3(396, 8.2, -0.2))

	# First Silk Crawler enemies introduced in Region 02
	_add_enemy(r, "silk_crawler", Vector3(292, 7.0, 0), 4.8)
	_add_enemy(r, "silk_crawler", Vector3(332, 7.2, 0), 4.6)
	_add_enemy(r, "silk_crawler", Vector3(422, 6.6, 0), 5.0)


# ==============================================================================
# REGION 03 (x: 440..660) — THE HANGING CANOPY («تاجِ آویزان»)
# Section 14: Massive vertical forest environment with dozens of interconnected
# branches, flexing silk bridges, suspended platforms, Spirit Thread unlock shrine,
# progressive traversal (short intro swings -> long momentum swings -> moving
# anchor points -> multiple consecutive swings -> falling/collapsing platforms ->
# secret upper routes), and Abandoned Treehouse with Memory Fragment 02 (Father's
# Eternal Knot).
# ==============================================================================
func _build_region_03_hanging_canopy() -> void:
	var r := _make_region("Region_03_HangingCanopy")
	_add_scenery(r, 440.0, 5.0, 220.0, "silver")

	# Towering organic silver-white canopy trees framing the vertical forest (~35% fewer for spacious depth)
	for ti in range(4):
		var tx := 456.0 + float(ti) * 54.0
		_spawn_white_tree(r, Vector3(tx, -2.5, -6.0 - float(ti % 3) * 1.6), 24.5 + float(ti % 3) * 3.8, 1.18 + float(ti % 2) * 0.28, 1.0 if ti % 2 == 0 else -1.0, 1400 + ti, true, false)

	# --- 1. Threshold & Spirit Thread Ability Shrine (x: 444..468) ---
	_add_plat(r, Vector3(446, 5.2, 0), Vector3(1.7, 1.0, 1.0))
	_add_plat(r, Vector3(460, 5.4, 0), Vector3(1.8, 1.0, 1.0))
	_add_sanctuary(r, 204, "محراب آستانه‌ی تاجِ آویزان", Vector3(450, 6.0, 0))

	# Unlock Spirit Thread (F / contextual mobile button) at Region 03 threshold if not yet unlocked
	_add_shrine(
		r,
		"spirit_thread",
		"رشته‌ی روح",
		"کلید F (یا دکمه‌ی رشته) را نزدیک نقاط طلایی بزن تا تاب بخوری، خودت را به شاخه‌های بالا بکشی و از شکاف‌های عمیق بگذری.",
		Vector3(461, 6.4, 0)
	)

	# --- 2. Short Introductory Swings (x: 468..500) with forgiving lower silk bridge ---
	var intro_silk := Ch2Mechanics.create_thread_bridge(Vector3(474, 5.4, 0), 8.2, true, 0.0)
	r.add_child(intro_silk)
	total_surfaces += 1
	_add_plat(r, Vector3(484, 6.2, 0), Vector3(1.5, 1.0, 1.0))
	_add_plat(r, Vector3(498, 7.6, 0), Vector3(1.5, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(473, 10.2, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(490, 11.4, 0)))
	# Lower safety branch beneath intro swings
	_add_plat(r, Vector3(474, 3.6, 0), Vector3(1.9, 1.0, 1.0))
	_add_mushroom(r, Vector3(474, 4.1, 0), 12.0)

	# --- 3. Long Momentum-Based Swings (x: 500..540) ---
	_add_plat(r, Vector3(518, 8.8, 0), Vector3(1.4, 1.0, 1.0), true)
	_add_plat(r, Vector3(536, 10.0, 0), Vector3(1.6, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(508, 13.6, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(527, 14.8, 0)))
	# Flexing silk bridge connecting mid canopy branches
	var mid_silk_1 := Ch2Mechanics.create_thread_bridge(Vector3(516, 6.2, 0), 9.4, true, 0.0)
	r.add_child(mid_silk_1)
	total_surfaces += 1
	_add_plat(r, Vector3(506, 5.8, 0), Vector3(1.3, 1.0, 1.0))
	_add_plat(r, Vector3(528, 6.4, 0), Vector3(1.3, 1.0, 1.0))
	_add_updraft(r, Vector3(528, 8.8, 0), Vector3(1.1, 1.8, 1.0))

	# --- 4. Moving Anchor Points (x: 540..578) ---
	_add_plat(r, Vector3(556, 10.6, 0), Vector3(1.4, 1.0, 1.0), true)
	_add_plat(r, Vector3(576, 11.6, 0), Vector3(1.5, 1.0, 1.0), true)
	r.add_child(Ch2Region0304.create_moving_grapple_anchor(Vector3(543, 15.2, 0), Vector3(6.8, 0.8, 0.0), 1.05, 0.0))
	r.add_child(Ch2Region0304.create_moving_grapple_anchor(Vector3(563, 15.8, 0), Vector3(5.6, 2.0, 0.0), 0.95, 1.8))
	# Lower interconnected branch route + flexing silk bridge
	_add_plat(r, Vector3(548, 7.2, 0), Vector3(1.4, 1.0, 1.0))
	var mid_silk_2 := Ch2Mechanics.create_thread_bridge(Vector3(562, 7.6, 0), 8.6, true, 0.0)
	r.add_child(mid_silk_2)
	total_surfaces += 1
	_add_plat(r, Vector3(574, 7.8, 0), Vector3(1.4, 1.0, 1.0))

	# --- 5. Multiple Consecutive Swings (x: 578..618) ---
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(585, 16.0, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(597, 16.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(609, 16.2, 0)))
	_add_plat(r, Vector3(618, 11.4, 0), Vector3(1.6, 1.0, 1.0), true)
	# Mid-level suspended branch islands beneath the chain
	_add_plat(r, Vector3(592, 9.2, 0), Vector3(1.25, 1.0, 1.0), true)
	_add_plat(r, Vector3(606, 8.8, 0), Vector3(1.25, 1.0, 1.0), true)
	_add_sanctuary(r, 205, "محراب بلندای شاخسار", Vector3(618, 12.1, 0))

	# --- 6. Falling / Collapsing Platforms + Recovery Swings (x: 620..658) ---
	_add_collapsing(r, Vector3(626, 10.6, 0))
	_add_collapsing(r, Vector3(634, 9.8, 0))
	_add_collapsing(r, Vector3(642, 8.6, 0))
	_add_collapsing(r, Vector3(649, 7.4, 0))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(630, 14.8, 0)))
	r.add_child(Ch2Region0304.create_moving_grapple_anchor(Vector3(639, 13.6, 0), Vector3(4.5, 1.2, 0.0), 1.12, 0.9))
	var exit_silk := Ch2Mechanics.create_thread_bridge(Vector3(638, 6.2, 0), 9.0, true, 0.0)
	r.add_child(exit_silk)
	total_surfaces += 1
	_add_plat(r, Vector3(655, 6.4, 0), Vector3(1.7, 1.0, 1.0))

	# --- 7. Secret Upper Canopy Routes -> Abandoned Treehouse (y: 17..23) ---
	# Reachable by reeling upward (W) from the moving anchor at x=563 or chaining up from x=585!
	_add_plat(r, Vector3(546, 18.2, 0), Vector3(1.3, 1.0, 1.0), true)
	_add_plat(r, Vector3(564, 19.6, 0), Vector3(1.35, 1.0, 1.0), true)
	var upper_silk := Ch2Mechanics.create_thread_bridge(Vector3(578, 20.2, 0), 8.2, true, 0.0)
	r.add_child(upper_silk)
	total_surfaces += 1
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(555, 22.4, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(588, 23.4, 0)))
	_add_plat(r, Vector3(598, 21.0, 0), Vector3(2.2, 1.0, 1.1), true) # Treehouse canopy bough
	_add_plat(r, Vector3(616, 19.4, 0), Vector3(1.35, 1.0, 1.0), true) # Secret upper exit descent

	# Abandoned Treehouse housing Memory Fragment 02 (Father's Eternal Knot)
	r.add_child(Ch2Region0304.create_abandoned_treehouse(Vector3(598, 21.35, 0)))
	_add_hidden(r, "ch2_secret_4", "کلبه‌ی درختیِ متروک", "کلبه‌ای چوبی و آرام در بلندترین شاخسارِ تاجِ آویزان.", Vector3(598, 22.0, 0))
	_add_memory(
		r,
		"ch2_mem_2",
		"خاطره‌ی ۰۲: گره‌ی ناگسستنی پدر",
		"پدر لومی به او می‌آموزد چگونه گره‌ای بزند که هیچ باد و هیچ فراموشی هرگز آن را باز نکند.",
		Vector3(598, 22.1, 0),
		PackedStringArray([
			"«در کلبه‌ی چوبیِ میان شاخه‌ها، پدرم دست‌های کوچکم را در دستانش گرفت و رشته‌ای طلایی به من داد...»",
			"«لبخند زد و گفت: این گره را به خاطر بسپار، لومی؛ گره‌ای که از سرِ مهر بسته شود، هرگز باز نخواهد شد.»",
		]),
		"res://assets/textures/memory_ch02_eternal_knot.png"
	)

	# Extra Spirit Thread interactive elements (trapped spirit + distant mechanism + silk connector)
	r.add_child(Ch2Mechanics.create_trapped_spirit(
		Vector3(546, 19.6, 0),
		"trapped_r3_canopy",
		"روحِ آزادشده: «در شاخسارِ بلند گرفتار شده بودم... از پل ابریشمی بالا برو تا کلبه‌ی متروک را بیابی!»"
	))
	var secret_shortcut := Ch2Mechanics.create_thread_bridge(Vector3(624, 17.6, 0), 7.6, false, 0.0)
	r.add_child(secret_shortcut)
	total_surfaces += 1
	r.add_child(Ch2Mechanics.create_distant_mechanism(
		Vector3(615, 20.6, 0),
		secret_shortcut,
		"چرخ‌ریسک بلندای تاج به گردش درآمد و پلِ ابریشمی میان شاخه‌ها گسترده شد."
	))

	# Puzzle 2: Canopy Starlight Bells
	_add_puzzle(r, "ch2_puzzle_2", "نغمه‌ی شاخسارِ آویزان", [
		Vector3(518, 10.0, 0), Vector3(576, 12.8, 0), Vector3(618, 12.8, 0),
	], false, Vector3(648, 9.2, 0), Color(0.62, 0.96, 1.0))

	# Canopy creatures
	_add_enemy(r, "mist_stalker", Vector3(506, 8.0, 0), 5.0)
	_add_enemy(r, "silk_mite", Vector3(562, 8.6, 0), 4.5)
	_add_enemy(r, "mist_stalker", Vector3(606, 11.4, 0), 5.0)


# ==============================================================================
# REGION 04 (x: 660..880) — THE ABANDONED NURSERY («مهدِ متروک»)
# Section 15: Deeply emotional abandoned settlement built inside enormous hollow
# trees. Features wooden cradles, tiny abandoned shoes, broken toys, hanging
# miniature lanterns, dust-covered books, interactive Old Music Boxes, tiny
# glowing footprints, 3 Forgotten Children purified gently (never attacked)
# unlocking a Hidden Sanctuary at the Nursery Hearth, and MINI-BOSS 01:
# THE SILENT WEAVER («بافنده‌ی خاموش») releasing Memory Fragment 03.
# ==============================================================================
func _build_region_04_abandoned_nursery() -> void:
	var r := _make_region("Region_04_AbandonedNursery")
	_add_scenery(r, 660.0, 5.5, 220.0, "silver")

	# Four enormous hollow ancient trees forming the Abandoned Nursery settlement
	r.add_child(Ch2Region0304.create_hollow_tree_chamber(Vector3(692, 6.2, 0), 22.0, 14.5, 1))
	r.add_child(Ch2Region0304.create_hollow_tree_chamber(Vector3(736, 7.2, 0), 24.0, 15.5, 2))
	r.add_child(Ch2Region0304.create_hollow_tree_chamber(Vector3(776, 7.4, 0), 22.0, 15.0, 3))
	r.add_child(Ch2Region0304.create_hollow_tree_chamber(Vector3(840, 7.8, 0), 34.0, 18.5, 4)) # Silent Weaver Atrium

	# Continuous hollowed-tree settlement walkways & elevated nursery lofts
	var floor_pts := [
		Vector3(670, 6.4, 0), Vector3(688, 6.8, 0), Vector3(706, 7.2, 0), Vector3(724, 7.8, 0),
		Vector3(742, 8.0, 0), Vector3(756, 8.0, 0), Vector3(774, 8.0, 0), Vector3(792, 8.2, 0),
		Vector3(812, 8.2, 0), Vector3(830, 8.2, 0), Vector3(846, 8.2, 0), Vector3(862, 8.2, 0),
		Vector3(874, 7.6, 0),
	]
	for p in floor_pts:
		_add_plat(r, p, Vector3(1.85, 1.0, 1.0))

	# Upper hollow-tree nursery lofts (for Child #2, Child #3, and Silent Weaver Anchor Crystals!)
	_add_plat(r, Vector3(726, 13.0, 0), Vector3(1.5, 1.0, 1.0), true)
	_add_plat(r, Vector3(778, 13.8, 0), Vector3(1.5, 1.0, 1.0), true)
	var loft_silk := Ch2Mechanics.create_thread_bridge(Vector3(752, 13.4, 0), 9.6, true, 0.0)
	r.add_child(loft_silk)
	total_surfaces += 1
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(714, 12.2, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(766, 13.0, 0)))

	# Environmental Storytelling Props throughout the Hollow Tree Settlement:
	# Empty wooden cradles, small abandoned shoes, broken childhood toys, dust-covered books,
	# hanging miniature lanterns, and tiny glowing footprints
	var cradle_spots := [
		Vector3(686, 7.3, -0.9), Vector3(728, 8.3, -1.0), Vector3(772, 8.5, -0.95), Vector3(726, 13.5, -0.7),
	]
	for ci in range(cradle_spots.size()):
		r.add_child(Ch2Region0304.create_wooden_cradle(cradle_spots[ci], 40 + ci))
		r.add_child(Ch2Region0304.create_abandoned_shoes(cradle_spots[ci] + Vector3(1.05, 0.0, 0.45), 50 + ci))
		r.add_child(Ch2Region0304.create_broken_toy(cradle_spots[ci] + Vector3(-1.15, 0.0, 0.35), ci))
		r.add_child(Ch2Region0304.create_dust_books(cradle_spots[ci] + Vector3(0.4, 0.0, -0.55), 60 + ci))

	# Tiny glowing child footprints leading through the settlement toward each Forgotten Child & Hearth
	r.add_child(Ch2Region0304.create_glowing_footprints(Vector3(674, 6.95, 0.35), [
		Vector3(0.0, 0.0, 0.0), Vector3(2.2, 0.12, 0.0), Vector3(4.6, 0.25, 0.0),
		Vector3(7.2, 0.38, 0.0), Vector3(10.0, 0.42, 0.0), Vector3(13.0, 0.44, 0.0),
	]))
	r.add_child(Ch2Region0304.create_glowing_footprints(Vector3(732, 8.55, 0.35), [
		Vector3(0.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0), Vector3(6.2, 0.0, 0.0),
		Vector3(9.6, 0.0, 0.0), Vector3(13.2, 0.0, 0.0), Vector3(17.0, 0.0, 0.0),
	]))

	# Interactive / Ambient Old Music Boxes (playing lullabies calms nearby Forgotten Children!)
	r.add_child(Ch2Region0304.create_old_music_box(
		Vector3(696, 7.35, -0.35),
		"nursery_mb_1",
		"جعبه‌موسیقیِ قدیمی لالاییِ آشنایی می‌نوازد؛ صدای خنده‌ای محو در تنه‌ی درخت می‌پیچد...",
		"nursery_child_1"
	))
	r.add_child(Ch2Region0304.create_old_music_box(
		Vector3(722, 13.55, -0.35),
		"nursery_mb_2",
		"نوای آرامِ جعبه‌موسیقی سایه‌ی ترس را از دلِ کودکِ کوچک می‌زداید...",
		"nursery_child_2"
	))
	r.add_child(Ch2Region0304.create_old_music_box(
		Vector3(774, 14.35, -0.35),
		"nursery_mb_3",
		"آخرین لالایی در بلندای درختِ توخالی طنین می‌اندازد و راهِ بازگشت به اجاقِ گرم را روشن می‌کند.",
		"nursery_child_3"
	))

	# Optional Rescue Quest: Three Separated Forgotten Children (purified via Light Burst, gentle E, or Music Box)
	var hearth_pos := Vector3(752, 8.5, 0)
	r.add_child(Ch2Region0304.create_nursery_hearth(hearth_pos))

	r.add_child(Ch2Region0304.create_forgotten_child(
		Vector3(700, 7.45, 0.0),
		"nursery_child_1",
		"کودکِ نخست",
		"کودکِ فراموش‌شده لبخند می‌زند: «تاریکی ترسناک بود... نورِ گرم تو شبیه لالاییِ مامان است! به سوی اجاق می‌روم.»",
		hearth_pos
	))
	r.add_child(Ch2Region0304.create_forgotten_child(
		Vector3(728, 13.65, 0.0),
		"nursery_child_2",
		"کودکِ دوم",
		"کودکِ فراموش‌شده آرام می‌گیرد: «کفش‌هایم را گم کرده بودم... ممنون که با مهربانی پیدایم کردی!»",
		hearth_pos
	))
	r.add_child(Ch2Region0304.create_forgotten_child(
		Vector3(780, 14.45, 0.0),
		"nursery_child_3",
		"کودکِ سوم",
		"کودکِ فراموش‌شده با شادی می‌درخشد: «حالا دوباره هر سه کنار هم هستیم! اجاقِ مهد روشن می‌شود!»",
		hearth_pos
	))

	# Preserve Resonance Pulse Shrine cleanly on an alcove so Regions 05–12 puzzles stay 100% solvable
	_add_shrine(
		r,
		"resonance_pulse",
		"پالس هم‌آوایی",
		"کلید V (یا دکمه هم‌آوایی) را بزن تا پل‌های نقره‌ای پنهان آشکار شوند، زنگوله‌ها بنوازند و زره دشمنان بشکند.",
		Vector3(708, 8.1, 0)
	)

	# Puzzle 3: Nursery Lantern Harmony (unlocks bonus silk bridge to upper loft)
	_add_puzzle(r, "ch2_puzzle_3", "هم‌آوایی فانوس‌های مهد", [
		Vector3(740, 9.2, 0), Vector3(752, 14.6, 0), Vector3(786, 9.4, 0),
	], false, Vector3(798, 12.2, 0), Color(1.0, 0.90, 0.58))

	_add_sanctuary(r, 206, "محراب ورودی مهدِ متروک", Vector3(684, 7.4, 0))
	_add_sanctuary(r, 207, "محراب آستانه‌ی بافنده", Vector3(804, 8.8, 0))
	_add_hidden(r, "ch2_secret_5", "طاقچه‌ی گهواره‌های خاموش", "گوشه‌ای آرام در بلندای درختِ توخالی مهد.", Vector3(726, 14.2, 0))
	_add_hidden(r, "ch2_secret_6", "خلوتگاه جعبه‌موسیقی", "پناهگاهی پر از کتاب‌های خاک‌گرفته و نور فانوس.", Vector3(778, 14.6, 0))

	# --- MINI-BOSS 01: THE SILENT WEAVER («بافنده‌ی خاموش») Arena (x: 814..868) ---
	# Elevated platforms + Spirit Thread grapple anchors (F) to reach the 3 Corrupted Anchor Crystals
	_add_plat(r, Vector3(822, 13.2, 0), Vector3(1.35, 1.0, 1.0), true)
	_add_plat(r, Vector3(840, 15.2, 0), Vector3(1.45, 1.0, 1.0), true)
	_add_plat(r, Vector3(858, 13.2, 0), Vector3(1.35, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(824, 12.0, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(840, 13.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(856, 12.0, 0)))

	r.add_child(Ch2Region0304.create_silent_weaver_boss(
		Vector3(840, 18.6, -1.2),
		[
			Vector3(822, 13.9, 0.0),
			Vector3(840, 15.9, 0.0),
			Vector3(858, 13.9, 0.0),
		],
		Vector3(840, 9.2, 0.0)
	))
	# Full-height story seal preventing skipping past The Silent Weaver into Region 05
	r.add_child(Ch2Mechanics.create_story_seal_barrier(
		Vector3(870.0, 8.0, 0.0),
		"miniboss",
		"silent_weaver",
		"بافنده‌ی خاموش هنوز این گذرگاه را در تارهای خود بسته است؛ سه بلورِ لنگر را بشکن تا راه گشوده شود."
	))
	total_memories += 1 # Memory Fragment 03 released upon purifying The Silent Weaver!



# ==============================================================================
# REGION 05 (x: 880..1120) — THE MIRROR LAKE («دریاچه‌ی آینه»)
# Section 16: Breathtaking dark mirror lake reflecting a gigantic silver moon
# and reflected-only structures absent from the physical sky above. Unlocks
# Memory Vision (V / mobile toggle), introduces invisible bridges, reflected
# platforms, reversed environmental mechanisms, hidden spiritual footprints,
# moving moonlight reflections, Mirror Spirits (imitating Lumi's recent
# movement history with a short delay), and a peaceful interactive moment
# where Lumi sits beside the lake and touches her reflection — whose reflection
# briefly continues moving after Lumi becomes still (without explanation).
# ==============================================================================
func _build_region_05_mirror_lake() -> void:
	var r := _make_region("Region_05_MirrorLake")
	_add_scenery(r, 880.0, 5.4, 240.0, "water")

	const LAKE_Y := 5.0
	# Perfect dark mirror lake spanning the entire region + gigantic silver moon & reflection
	r.add_child(Ch2Region0506.create_mirror_lake_surface(Vector3(1000.0, LAKE_Y, -1.5), 248.0, 24.0))
	r.add_child(Ch2Region0506.create_gigantic_silver_moon(Vector3(1000.0, 20.8, -18.5), LAKE_Y, 7.6))

	# Reflected-only structures visible ONLY beneath the mirror lake surface (absent above!)
	r.add_child(Ch2Region0506.create_reflected_only_structure(Vector3(922.0, LAKE_Y - 0.1, -2.6), 0))
	r.add_child(Ch2Region0506.create_reflected_only_structure(Vector3(960.0, LAKE_Y - 0.1, -2.8), 1))
	r.add_child(Ch2Region0506.create_reflected_only_structure(Vector3(1000.0, LAKE_Y - 0.1, -3.2), 0))
	r.add_child(Ch2Region0506.create_reflected_only_structure(Vector3(1042.0, LAKE_Y - 0.1, -2.6), 2))
	r.add_child(Ch2Region0506.create_reflected_only_structure(Vector3(1082.0, LAKE_Y - 0.1, -2.8), 1))

	# --- 1. West Shore & Memory Vision Ability Shrine (x: 884..918) ---
	_add_plat(r, Vector3(890, 6.2, 0), Vector3(1.8, 1.0, 1.0))
	_add_plat(r, Vector3(906, 5.6, 0), Vector3(1.9, 1.0, 1.0))
	_add_sanctuary(r, 208, "محراب ساحل دریاچه‌ی آینه", Vector3(894, 6.8, 0))

	_add_shrine(
		r,
		"memory_vision",
		"دیدِ خاطره",
		"کلید V (یا دکمه‌ی خاطره) را بزن تا پل‌های نامرئی، سکوهای بازتاب‌یافته، ردپاهای روحانی و نقاط ضعف دشمنان آشکار شوند. دوباره V بزن تا خاموش شود.",
		Vector3(906, 6.2, 0)
	)
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(914, 5.6, 0)))

	# --- 2. Puzzle A: Invisible Bridge, Reflected Platforms & Hidden Spiritual Footprints (x: 918..966) ---
	r.add_child(Ch2MemoryVision.create_ghostly_footprints(Vector3(914, 5.85, 0.25), [
		Vector3(0.0, 0.0, 0.0), Vector3(3.2, 0.25, 0.0), Vector3(7.0, 0.65, 0.0),
		Vector3(11.5, 1.0, 0.0), Vector3(16.5, 1.5, 0.0), Vector3(22.0, 2.0, 0.0),
		Vector3(28.0, 2.5, 0.0), Vector3(34.0, 2.9, 0.0),
	]))
	# Invisible memory bridge across the first stretch of dark mirror water
	r.add_child(Ch2MemoryVision.create_invisible_platform(Vector3(924, 6.2, 0), 5.6))
	# Reflected platforms (always visible upside-down in lake; solidify above water in Memory Vision)
	r.add_child(Ch2Region0506.create_reflected_platform(Vector3(934, 7.2, 0), LAKE_Y, 4.8))
	r.add_child(Ch2Region0506.create_reflected_platform(Vector3(946, 8.0, 0), LAKE_Y, 4.8))
	r.add_child(Ch2Region0506.create_reflected_platform(Vector3(958, 7.2, 0), LAKE_Y, 4.8))
	total_surfaces += 4
	# Hidden message & trapped memory echo over the mirror bridge
	r.add_child(Ch2MemoryVision.create_hidden_message(
		Vector3(946, 9.3, 0),
		"رازِ دریاچه‌ی آینه",
		"«در زیرِ این آبِ آرام، پل‌هایی از خاطره هنوز پابرجایند؛ با دیدِ خاطره بر بازتاب‌ها قدم بگذار.»"
	))
	r.add_child(Ch2MemoryVision.create_trapped_memory_echo(
		Vector3(934, 8.5, 0),
		"ch2_mv_echo_r5",
		"خاطره‌ی اسیر آزاد شد: «در سکوتِ دریاچه‌ی آینه، هر روحی پیش از عبور به تصویرِ خویش می‌نگریست...»"
	))

	# --- 3. Puzzle B: Mirror Spirit #1 + Reversed Environmental Mechanism + Seal Pad (x: 966..992) ---
	_add_plat(r, Vector3(968, 6.2, 0), Vector3(1.8, 1.0, 1.0))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(966, 6.2, 0)))

	# Reversed Environmental Mechanism: toggling dial shifts Platform A up & Platform B down inversely
	r.add_child(Ch2Region0506.create_reversed_mirror_mechanism(
		Vector3(971, 6.7, 0),
		Vector3(979, 6.4, 0),
		Vector3(988, 8.8, 0),
		2.8,
		"mirror_mech_1"
	))
	total_surfaces += 2

	# Mirror Spirit #1 imitating Lumi's recent movement history with 0.95s delay
	r.add_child(Ch2Region0506.create_mirror_spirit(Vector3(976, 7.4, 0), 0.95, 11.5))
	total_enemies += 1

	# Optional movement-history Mirror Seal Pad: luring Mirror Spirit #1 onto the pad weaves a high shortcut bridge!
	var seal_br := Ch2Mechanics.create_thread_bridge(Vector3(972, 11.2, 0), 7.6, false, 0.0)
	r.add_child(seal_br)
	total_surfaces += 1
	r.add_child(Ch2Region0506.create_mirror_seal_pad(Vector3(973, 6.7, 0), "ch2_mirror_seal_1", seal_br))
	_add_plat(r, Vector3(972, 13.4, 0), Vector3(1.5, 1.0, 1.0), true)
	_add_hidden(r, "ch2_secret_7", "تاقچه‌ی انعکاس ماه", "پناهگاهی در بلندای دریاچه که با هدایت روحِ آینه‌ای پدیدار می‌شود.", Vector3(972, 14.2, 0))

	# --- 4. Peaceful Centerpiece: Lakeside Reflection Pier beneath the Gigantic Moon (x: 992..1014) ---
	_add_plat(r, Vector3(998, 5.4, 0), Vector3(2.2, 1.0, 1.0))
	lake_reflection_spot = Ch2Region0506.create_lake_reflection_spot(Vector3(998, 5.9, 0), LAKE_Y)
	r.add_child(lake_reflection_spot)
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1004, 5.5, 0)))

	# --- 5. Puzzle C: Moving Moonlight Reflections & Mirror Spirit #2 (x: 1014..1078) ---
	r.add_child(Ch2Region0506.create_moving_moonlight_reflection(Vector3(1016, 6.4, 0), Vector3(7.6, 0.0, 0.0), 0.72, LAKE_Y, 4.5))
	r.add_child(Ch2Region0506.create_moving_moonlight_reflection(Vector3(1034, 7.2, 0), Vector3(6.8, 1.1, 0.0), 0.78, LAKE_Y, 4.4))
	r.add_child(Ch2Region0506.create_moving_moonlight_reflection(Vector3(1062, 6.8, 0), Vector3(7.2, 0.0, 0.0), 0.74, LAKE_Y, 4.5))
	total_surfaces += 3

	_add_plat(r, Vector3(1050, 6.2, 0), Vector3(1.9, 1.0, 1.0))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1047, 6.2, 0)))
	r.add_child(Ch2Region0506.create_mirror_spirit(Vector3(1054, 7.4, 0), 1.05, 11.0))
	total_enemies += 1

	# Second Reversed Environmental Mechanism + Secret Upper Moonlit Spire
	r.add_child(Ch2Region0506.create_reversed_mirror_mechanism(
		Vector3(1053, 6.7, 0),
		Vector3(1042, 9.6, 0),
		Vector3(1060, 12.2, 0),
		2.6,
		"mirror_mech_2"
	))
	total_surfaces += 2
	_add_plat(r, Vector3(1050, 12.8, 0), Vector3(1.6, 1.0, 1.0), true)
	var secret_r5_br := Ch2Mechanics.create_thread_bridge(Vector3(1070, 12.2, 0), 7.4, false, 0.0)
	r.add_child(secret_r5_br)
	total_surfaces += 1
	r.add_child(Ch2MemoryVision.create_secret_door(
		Vector3(1050, 13.4, -0.2),
		"ch2_mv_door_r5",
		"دروازه‌ی خاموشِ آینه",
		"دروازه‌ای کهن بر فراز دریاچه در دیدِ خاطره گشوده شد.",
		secret_r5_br
	))
	_add_hidden(r, "ch2_secret_8", "مناره‌ی بازتاب مهتاب", "بلندترین جزیره‌ی معلق بر فراز دریاچه‌ی آینه.", Vector3(1050, 13.8, 0))
	r.add_child(Ch2MemoryVision.create_past_event_silhouette(
		Vector3(1002, 5.6, -1.2),
		"«در آینه‌ی آب، خاطراتی زنده می‌مانند که جهانِ بالا از یاد برده است...»",
		true
	))

	# --- 6. East Shore & Transition to Flooded Cathedral (x: 1078..1120) ---
	_add_plat(r, Vector3(1082, 6.4, 0), Vector3(1.85, 1.0, 1.0))
	_add_plat(r, Vector3(1098, 6.4, 0), Vector3(1.85, 1.0, 1.0))
	_add_plat(r, Vector3(1114, 6.2, 0), Vector3(1.75, 1.0, 1.0))
	r.add_child(Ch2Region0506.create_mirror_spirit(Vector3(1090, 7.4, 0), 0.85, 10.0))
	total_enemies += 1

	# Puzzle 4: Mirror Lake Resonance Chimes + Side Quest 2 preserved cleanly
	_add_puzzle(r, "ch2_puzzle_4", "هم‌آوایی آینه‌های دریاچه", [
		Vector3(968, 7.6, 0), Vector3(1050, 14.0, 0), Vector3(1082, 7.8, 0),
	], false, Vector3(1106, 6.8, 0), Color(0.84, 0.94, 1.0))
	_add_quest_spirit(r, "q_lost_spools", "روحِ اسیرِ دریاچه‌ی آینه",
		"«خاطره‌ام میان سه زنگوله‌ی آینه‌ایِ دریاچه پراکنده شده است... آن‌ها را روشن کن پیش از آن‌که در آب محو شوم.»",
		"«آزاد شدم! اکنون تصویرم در آب دوباره آرام گرفت؛ سپاس از تو ای نورِ کوچک.»",
		"ch2_puzzle_4", Vector3(1084, 7.0, 0))

	_add_sanctuary(r, 209, "محراب کرانه‌ی مهتاب", Vector3(1102, 7.0, 0))


# ==============================================================================
# REGION 06 (x: 1120..1350) — THE FLOODED CATHEDRAL («کلیسای غرق‌شده»)
# Section 17: Enormous abandoned cathedral partially submerged beneath silver
# water with broken windows, luminous marble, overgrown roots, and hanging silk
# curtains. Features a 3-floodgate multi-stage water-level puzzle that opens
# new routes, reveals hidden rooms, and activates floating platforms; MINI-BOSS
# 02: THE MIRROR WARDEN («نگهبان آینه») with delayed reflection attacks &
# Memory Vision physical-vs-duplicate distinction; defeating it unlocks the
# lower cathedral where Memory Fragment 04 is hidden beneath the altar.
# ==============================================================================
func _build_region_06_flooded_cathedral() -> void:
	var r := _make_region("Region_06_FloodedCathedral")
	_add_scenery(r, 1120.0, 3.0, 230.0, "water")

	# Enormous abandoned gothic cathedral architecture (luminous marble, broken windows, overgrown roots, silk curtains)
	r.add_child(Ch2Region0506.create_flooded_cathedral_backdrop(1120.0, 1350.0, 2.0))

	# Dynamic Silver Water-Level System controlled by 3 independent Floodgates
	var water_sys := Ch2Region0506.create_cathedral_water_system(1235.0, 234.0, 2.6)
	r.add_child(water_sys)

	# --- 1. West Nave Entry & Floodgate 1 (x: 1126..1188) ---
	_add_plat(r, Vector3(1132, 5.4, 0), Vector3(1.8, 1.0, 1.0))
	_add_plat(r, Vector3(1148, 4.4, 0), Vector3(1.8, 1.0, 1.0))
	_add_plat(r, Vector3(1162, 4.2, 0), Vector3(1.7, 1.0, 1.0))
	_add_sanctuary(r, 210, "محراب شبستان غرق‌شده", Vector3(1144, 5.0, 0))

	# Floodgate 1: Raises silver water (+2.4u -> y=5.0) lifting Floating Raft #1 up to West Gallery!
	r.add_child(Ch2Region0506.create_floodgate(
		Vector3(1160, 4.7, 0), 1, "دروازه‌ی سیلاب ۱ (افزایش آب)", 2.4, water_sys
	))
	# Floating Marble Raft #1 riding live silver water
	r.add_child(Ch2Region0506.create_floating_platform(Vector3(1177, 2.8, 0), 5.0, water_sys, 1.2, 8.2))
	total_surfaces += 1

	# --- 2. West Gallery, Moonlit Phase Shrine & Floodgate 2 (x: 1188..1250) ---
	_add_plat(r, Vector3(1194, 7.6, 0), Vector3(1.8, 1.0, 1.0), true)
	_add_plat(r, Vector3(1208, 7.8, 0), Vector3(1.6, 1.0, 1.0), true)
	# Also lower nave floor walkway so players can cross even when water is low!
	_add_plat(r, Vector3(1196, 3.6, 0), Vector3(1.8, 1.0, 1.0))
	_add_plat(r, Vector3(1224, 3.8, 0), Vector3(1.8, 1.0, 1.0))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1184, 9.6, 0)))

	# Preserve Moonlit Phase Ability Shrine (G) cleanly on West Gallery so Regions 07–12 stay 100% solvable
	_add_shrine(
		r,
		"moonlit_phase",
		"گذر مهتابی",
		"کلید G (یا دکمه مهتاب) را بزن تا برای لحظه‌ای از میان دیواره‌های تار نقره‌ای و خطرها عبور کنی.",
		Vector3(1194, 8.2, 0)
	)

	# Floodgate 2: Raises water further (+2.2u -> y=7.2 with Gate 1) so Floating Raft #2 reaches High Clerestory Secret Room!
	r.add_child(Ch2Region0506.create_floodgate(
		Vector3(1208, 8.3, 0), 2, "دروازه‌ی سیلاب ۲ (تالار بالا)", 2.2, water_sys
	))
	# Floating Marble Raft #2 & High Clerestory Hidden Room
	r.add_child(Ch2Region0506.create_floating_platform(Vector3(1221, 2.8, 0), 4.8, water_sys, 1.0, 8.4))
	total_surfaces += 1
	_add_plat(r, Vector3(1224, 11.2, 0), Vector3(1.7, 1.0, 1.0), true)
	_add_plat(r, Vector3(1244, 11.2, 0), Vector3(1.5, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_silver_barrier(Vector3(1235, 11.4, 0), 5.6))
	_add_hidden(r, "ch2_secret_9", "اتاق پنهان پنجره‌ی شکسته", "تالاری مرتفع که با بالا آوردن آب و سکوهای شناور به دست می‌آید.", Vector3(1224, 12.0, 0))
	_add_hidden(r, "ch2_secret_10", "خلوتگاه پرده‌های ابریشمین", "پشت دیواره‌ی نقره‌ای در بلندای شبستان کلیسا.", Vector3(1244, 12.0, 0))

	# Floating Marble Raft #3 bridging toward East Transept & Floodgate 3
	r.add_child(Ch2Region0506.create_floating_platform(Vector3(1240, 2.8, 0), 4.8, water_sys, 0.8, 8.2))
	total_surfaces += 1

	# --- 3. East Transept & Floodgate 3 — Drainage Sluice (x: 1248..1268) ---
	_add_plat(r, Vector3(1254, 4.4, 0), Vector3(1.9, 1.0, 1.0))
	# Floodgate 3: Drains the silver water (-3.8u -> down to y=-1.2 when Gates 1 & 2 are closed!)
	r.add_child(Ch2Region0506.create_floodgate(
		Vector3(1254, 4.9, 0), 3, "دروازه‌ی سیلاب ۳ (تخلیه‌ی سرداب)", -3.8, water_sys
	))

	# Puzzle 5: Cathedral Floodgate Resonance
	_add_puzzle(r, "ch2_puzzle_5", "هم‌آوایی تالار کلیسای غرق‌شده", [
		Vector3(1194, 9.2, 0), Vector3(1224, 12.4, 0), Vector3(1254, 6.2, 0),
	], false, Vector3(1332, 5.4, 0), Color(0.84, 0.94, 1.0))

	# --- 4. Sanctuary Nave & MINI-BOSS 02: THE MIRROR WARDEN (x: 1268..1336) ---
	_add_plat(r, Vector3(1272, 4.2, 0), Vector3(1.8, 1.0, 1.0))
	# Gap at x = 1283 sealed by Lower Cathedral Seal (opens when Mirror Warden is purified!)
	var lower_seal := Ch2Region0506.create_lower_cathedral_seal(Vector3(1284, 4.2, 0), water_sys)
	r.add_child(lower_seal)
	total_surfaces += 1
	_add_plat(r, Vector3(1298, 4.2, 0), Vector3(2.4, 1.0, 1.0)) # Marble Altar Floor
	_add_plat(r, Vector3(1316, 4.4, 0), Vector3(1.9, 1.0, 1.0))
	_add_plat(r, Vector3(1336, 5.2, 0), Vector3(1.8, 1.0, 1.0))

	# Tactical marble balconies & Memory Energy Lanterns for the Mirror Warden boss fight
	_add_plat(r, Vector3(1276, 8.8, 0), Vector3(1.4, 1.0, 1.0), true)
	_add_plat(r, Vector3(1318, 8.8, 0), Vector3(1.4, 1.0, 1.0), true)
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1272, 4.4, 0)))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1318, 4.6, 0)))

	# MINI-BOSS 02: THE MIRROR WARDEN («نگهبان آینه»)
	r.add_child(Ch2Region0506.create_mirror_warden_boss(Vector3(1298, 4.6, 0), lower_seal))
	# Full-height story seal preventing skipping past The Mirror Warden into Region 07
	r.add_child(Ch2Mechanics.create_story_seal_barrier(
		Vector3(1332.0, 5.0, 0.0),
		"miniboss",
		"mirror_warden",
		"نگهبان آینه هنوز دروازه‌ی کلیسای غرق‌شده را مهر کرده است؛ پیکر واقعی او را با دیدِ خاطره آشکار و رها کن."
	))

	# --- 5. Lower Cathedral Crypt beneath the Altar & Memory Fragment 04 (x: 1272..1318, y = -0.6) ---
	_add_plat(r, Vector3(1280, -0.6, 0), Vector3(2.0, 1.0, 1.0))
	_add_plat(r, Vector3(1298, -0.6, 0), Vector3(2.2, 1.0, 1.0))
	_add_plat(r, Vector3(1314, -0.6, 0), Vector3(1.8, 1.0, 1.0))
	# Floating platform + gentle updraft inside the lower cathedral so Lumi can descend & climb back effortlessly!
	r.add_child(Ch2Region0506.create_floating_platform(Vector3(1284, 1.2, 0), 4.0, water_sys, -0.2, 4.0))
	total_surfaces += 1
	_add_updraft(r, Vector3(1278, 1.6, 0), Vector3(1.1, 1.6, 1.0))

	# Memory Fragment 04 hidden beneath the Cathedral Altar!
	_add_memory(
		r,
		"ch2_mem_4",
		"خاطره‌ی ۰۴: محرابِ غرق‌شده در نقره",
		"در سردابِ زیر محراب کلیسا، بازتابی خاموش از روزگاری پیش از سیلِ تاریکی در سکوت می‌درخشد.",
		Vector3(1298, 0.35, 0),
		PackedStringArray([
			"«در زیرِ محرابِ مرمرین، آبِ نقره‌ای هنوز یادِ نیایش‌های کهن را در سینه نگه داشته است...»",
			"«آن‌که از بازتابِ اندوه نترسد، راهِ حقیقت را در ژرفای تاریکی خواهد یافت.»",
		]),
		"res://assets/textures/memory_ch02_flooded_cathedral.png"
	)

	_add_sanctuary(r, 211, "محراب محرابِ مرمرین", Vector3(1328, 5.4, 0))
	_add_enemy(r, "mist_stalker", Vector3(1196, 5.2, 0), 5.0)
	_add_enemy(r, "thorn_sentinel", Vector3(1224, 4.6, 0), 4.5)


# ==============================================================================
# REGION 07 (x: 1350..1590) — THE FOREST OF LOST VOICES («جنگل صداهای گمشده»)
# Section 18: Dense nocturnal silver-white forest with thousands of suspended
# silver threads carrying distant fragmented conversations from Lumi's past.
# Features a 3-stage positional audio + champagne-gold harmonic visual accessibility
# navigation puzzle following Lumi's father's voice, branching routes (upper silk
# bridges, mid-level root paths, lower misty hollows), hidden memory chambers,
# Thread Hunters & Hollow Moths, and a mysterious tall silhouette of an adult man
# standing far behind the trees with his face completely concealed.
# ==============================================================================
func _build_region_07_forest_of_lost_voices() -> void:
	var r := _make_region("Region_07_ForestOfLostVoices")
	_add_scenery(r, 1350.0, 5.2, 240.0, "silver")

	# Dense canopy of thousands-feel suspended silver voice threads + floating voice beads
	r.add_child(Ch2Region0708.create_lost_voices_thread_canopy(1350.0, 1590.0, 5.0))

	# Curated towering background silver-white trees framing the misty forest depth (~35% fewer)
	for ti in range(4):
		var tx := 1370.0 + float(ti) * 56.0
		_spawn_white_tree(r, Vector3(tx, 1.8, -6.8 - float(ti % 3) * 1.6), 20.5 + float(ti % 3) * 2.8, 1.08 + float(ti % 2) * 0.24, 1.0 if ti % 2 == 0 else -1.0, 1800 + ti, ti % 2 == 0, false)

	# Mysterious tall silhouette of an adult man standing far behind the background trees (face completely concealed)
	r.add_child(Ch2Region0708.create_mysterious_man_silhouette(Vector3(1476.0, 7.8, -11.8)))

	# --- 1. Forest Threshold & Mid-Level Root Path (x: 1354..1590, y: 6.2..9.2) ---
	var mid_pts := [
		Vector3(1362, 5.8, 0), Vector3(1382, 6.6, 0), Vector3(1402, 7.6, 0),
		Vector3(1426, 8.2, 0), Vector3(1450, 8.4, 0), Vector3(1474, 8.2, 0),
		Vector3(1498, 8.6, 0), Vector3(1522, 8.4, 0), Vector3(1548, 8.0, 0),
		Vector3(1572, 7.8, 0), Vector3(1586, 7.8, 0),
	]
	for p in mid_pts:
		_add_plat(r, p, Vector3(1.65, 1.0, 1.0))

	# --- 2. Branching Upper Silk Bridges Route (y: 13.4..16.2) ---
	_add_plat(r, Vector3(1396, 13.4, 0), Vector3(1.45, 1.0, 1.0), true)
	var upper_silk_1 := Ch2Mechanics.create_thread_bridge(Vector3(1414, 14.0, 0), 9.0, true, 0.0)
	r.add_child(upper_silk_1)
	total_surfaces += 1
	_add_plat(r, Vector3(1432, 14.6, 0), Vector3(1.5, 1.0, 1.0), true)
	var upper_silk_2 := Ch2Mechanics.create_thread_bridge(Vector3(1454, 15.2, 0), 9.6, true, 0.0)
	r.add_child(upper_silk_2)
	total_surfaces += 1
	_add_plat(r, Vector3(1476, 15.4, 0), Vector3(1.6, 1.0, 1.0), true)
	var upper_silk_3 := Ch2Mechanics.create_thread_bridge(Vector3(1500, 14.8, 0), 9.4, true, 0.0)
	r.add_child(upper_silk_3)
	total_surfaces += 1
	_add_plat(r, Vector3(1522, 14.4, 0), Vector3(1.55, 1.0, 1.0), true)
	_add_plat(r, Vector3(1552, 13.2, 0), Vector3(1.45, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1390, 11.4, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1464, 13.2, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1536, 12.6, 0)))

	# --- 3. Branching Lower Misty Hollows Route (y: 2.8..4.6) ---
	_add_plat(r, Vector3(1412, 3.6, 0), Vector3(1.7, 1.0, 1.0))
	_add_plat(r, Vector3(1436, 3.2, 0), Vector3(1.8, 1.0, 1.0))
	_add_plat(r, Vector3(1462, 3.0, 0), Vector3(1.85, 1.0, 1.0))
	_add_plat(r, Vector3(1488, 3.4, 0), Vector3(1.8, 1.0, 1.0))
	_add_plat(r, Vector3(1514, 3.8, 0), Vector3(1.75, 1.0, 1.0))
	_add_plat(r, Vector3(1538, 4.4, 0), Vector3(1.65, 1.0, 1.0))
	_add_mushroom(r, Vector3(1414, 4.1, 0), 12.6)
	_add_updraft(r, Vector3(1488, 6.0, 0), Vector3(1.2, 1.9, 1.0))
	_add_mushroom(r, Vector3(1538, 4.9, 0), 12.8)
	r.add_child(Ch2Mechanics.create_silver_barrier(Vector3(1450, 3.4, 0), 5.2))

	# --- 4. Positional Audio + Visual Accessibility Puzzle: Follow Father's Voice (3 Stages) ---
	var stage_br_1 := Ch2Mechanics.create_thread_bridge(Vector3(1440, 11.2, 0), 8.2, false, 0.0)
	var stage_br_2 := Ch2Mechanics.create_thread_bridge(Vector3(1508, 11.4, 0), 8.2, false, 0.0)
	var final_voice_bridge := Ch2Mechanics.create_thread_bridge(Vector3(1560, 8.2, 0), 9.4, false, 0.0)
	r.add_child(stage_br_1)
	r.add_child(stage_br_2)
	r.add_child(final_voice_bridge)
	total_surfaces += 3

	r.add_child(Ch2Region0708.create_voice_navigation_puzzle("ch2_puzzle_6", [
		{
			"bridge": stage_br_1,
			"options": [
				{
					"pos": Vector3(1402, 8.2, 0),
					"is_father": false,
					"stream": "vo_ch2_distant_whisper_1",
					"whisper": "نجوایی غریبه از تارهای سرد: «یادت هست زیر درخت نقره‌ای... قبل از اینکه تاریکی بیاد...»",
				},
				{
					"pos": Vector3(1432, 15.2, 0),
					"is_father": true,
					"stream": "vo_ch2_father_voice_1",
					"whisper": "صدای گرم پدر در رشته‌های طلایی می‌درخشد: «لومی... دخترم... از این راه بیا، صدای من رو دنبال کن.»",
				},
			],
		},
		{
			"bridge": stage_br_2,
			"options": [
				{
					"pos": Vector3(1476, 16.0, 0),
					"is_father": false,
					"stream": "vo_ch2_distant_whisper_2",
					"whisper": "نجوایی دور و محو: «هر رشته یک خاطره‌ست... گوش بده تا راه رو گم نکنی...»",
				},
				{
					"pos": Vector3(1462, 3.6, 0),
					"is_father": true,
					"stream": "vo_ch2_father_voice_2",
					"whisper": "صدای آرام پدر از گودالِ مه‌آلود برمی‌خیزد: «نترس عزیزم... نور هنوز اینجاست، من کنارت هستم.»",
				},
			],
		},
		{
			"bridge": null,
			"options": [
				{
					"pos": Vector3(1514, 4.4, 0),
					"is_father": false,
					"stream": "vo_ch2_distant_whisper_1",
					"whisper": "این پژواکِ گذشته‌ای دیگر است... به دنبال حلقه‌های طلاییِ نوای پدر در شاخه‌های بالا بگرد.",
				},
				{
					"pos": Vector3(1522, 15.0, 0),
					"is_father": true,
					"stream": "vo_ch2_father_voice_1",
					"whisper": "نوای پدر تارهای مه را می‌شکافد: «آفرین دخترم... رصدخانه‌ی نقره‌ای درست پیشِ روی توست.»",
				},
			],
		},
	], final_voice_bridge))
	total_puzzles += 1

	# --- 5. Hidden Memory Chambers (Upper Silk Alcove & Lower Misty Hollow Chamber) ---
	_add_hidden(r, "ch2_secret_11", "تالار پنهان نجواها", "گوشه‌ای آرام در گودالِ مه‌آلودِ جنگل صداهای گمشده که خاطراتی از گذشته در آن زمزمه می‌کنند.", Vector3(1436, 4.0, 0))
	r.add_child(Ch2MemoryVision.create_trapped_memory_echo(
		Vector3(1436, 4.4, 0),
		"ch2_mv_echo_r7",
		"خاطره‌ی اسیر آزاد شد: «پدرم شب‌ها در جنگل برای من از ستاره‌ها و رصدخانه‌ی نقره‌ای قصه می‌گفت...»"
	))
	r.add_child(Ch2MemoryVision.create_hidden_message(
		Vector3(1476, 16.4, 0),
		"تارهای صدای گمشده",
		"«در پشتِ درختانِ مه‌آلود، سایه‌ای خاموش ایستاده است؛ چهره‌اش در مه پنهان است، اما حضورش آشناست...»"
	))

	# Sanctuaries & Region 07 Enemies (Thread Hunters & Hollow Moths!)
	_add_sanctuary(r, 212, "محراب جنگل صداهای گمشده", Vector3(1382, 7.2, 0))
	_add_sanctuary(r, 213, "محراب آستانه‌ی رصدخانه", Vector3(1572, 8.4, 0))
	_add_enemy(r, "thread_hunter", Vector3(1426, 9.0, 0), 5.6)
	_add_enemy(r, "hollow_moth", Vector3(1454, 12.2, 0), 5.4)
	_add_enemy(r, "thread_hunter", Vector3(1498, 9.4, 0), 5.8)
	_add_enemy(r, "hollow_moth", Vector3(1522, 11.4, 0), 5.2)
	_add_enemy(r, "thread_hunter", Vector3(1488, 4.2, 0), 5.2)


# ==============================================================================
# REGION 08 (x: 1590..1830) — THE SILVER OBSERVATORY («رصدخانه‌ی نقره‌ای»)
# Section 19: Ancient astronomical observatory constructed around a giant silver
# tree, featuring rotating celestial rings, glass astronomical lenses, floating
# star maps, moon phase mechanisms, reflective crystal mirrors, moving
# constellations, and large arched openings revealing the star-filled night sky.
# Unlocks Silver Reflection (0.22s parry upgrade to Divine Shield L), presents
# the Constellation Reflection Puzzle aligning the Crescent Crossed by Three
# Vertical Lines (Mother's necklace symbol) with Persian dialogue, and hides
# Memory Fragment 05 inside a secret upper observatory chamber.
# ==============================================================================
func _build_region_08_silver_observatory() -> void:
	var r := _make_region("Region_08_SilverObservatory")
	_add_scenery(r, 1590.0, 7.0, 240.0, "crystal")

	# Grand Silver Observatory Architecture built around the Giant Silver Tree (x = 1712)
	r.add_child(Ch2Region0708.create_silver_observatory_backdrop(1590.0, 1830.0, 7.0, 1712.0))

	# --- 1. Observatory Entry Gallery & Silver Reflection Ability Shrine (x: 1596..1658) ---
	var pts := [
		Vector3(1602, 7.8, 0), Vector3(1624, 8.2, 0), Vector3(1646, 8.6, 0),
		Vector3(1668, 9.2, 0), Vector3(1692, 9.4, 0), Vector3(1716, 9.4, 0),
		Vector3(1740, 9.2, 0), Vector3(1766, 9.0, 0), Vector3(1794, 8.6, 0),
		Vector3(1820, 8.2, 0),
	]
	for p in pts:
		_add_plat(r, p, Vector3(1.65, 1.0, 1.0))

	_add_sanctuary(r, 214, "محراب رصدخانه‌ی نقره‌ای", Vector3(1608, 8.4, 0))

	# Unlock Silver Reflection (0.22s perfect-parry upgrade to Divine Shield L / mobile Shield)
	_add_shrine(
		r,
		"silver_reflection",
		"بازتاب نقره‌ای",
		"ارتقای سپر الهی (L): فعال‌سازی به‌موقع سپر در بازه‌ی ۰.۲۲ ثانیه، پرتابه‌های جادویی را به سوی عدسی‌های نجومی، بلورها و دشمنان بازمی‌گرداند.",
		Vector3(1624, 8.8, 0)
	)

	# --- 2. Multi-Tier Observatory Galleries for Lenses, Mirrors & Secret Chamber ---
	_add_plat(r, Vector3(1666, 10.6, 0), Vector3(1.5, 1.0, 1.0), true)  # Lens 1 Terrace
	_add_plat(r, Vector3(1692, 13.8, 0), Vector3(1.55, 1.0, 1.0), true) # Crystal Mirror 2 Loft
	_add_plat(r, Vector3(1720, 11.4, 0), Vector3(1.55, 1.0, 1.0), true) # Lens 3 Focusing Terrace
	_add_moving(r, Vector3(1678, 11.6, 0), Vector3(0.0, 2.8, 0.0), 0.78)
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1656, 13.6, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1706, 15.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1736, 15.4, 0)))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1644, 8.8, 0)))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1716, 9.6, 0)))

	# --- 3. Constellation Reflection Puzzle (Align 3 Astronomical Lenses / Crystal Mirrors) ---
	var exit_obs_bridge := Ch2Mechanics.create_thread_bridge(Vector3(1780, 9.4, 0), 8.6, false, 0.0)
	var secret_vault_bridge := Ch2Mechanics.create_thread_bridge(Vector3(1734, 15.8, 0), 8.2, false, 0.0)
	r.add_child(exit_obs_bridge)
	r.add_child(secret_vault_bridge)
	total_surfaces += 2

	observatory_constellation_puzzle = Ch2Region0708.create_constellation_reflection_puzzle(
		"ch2_puzzle_7",
		Vector3(1648, 10.8, 0),
		[
			Vector3(1666, 11.0, 0),
			Vector3(1692, 14.2, 0),
			Vector3(1720, 11.8, 0),
		],
		Vector3(1712, 20.4, -7.2),
		exit_obs_bridge,
		secret_vault_bridge
	)
	r.add_child(observatory_constellation_puzzle)
	# Full-height story seal preventing skipping past the Silver Observatory Constellation Puzzle into Region 09
	r.add_child(Ch2Mechanics.create_story_seal_barrier(
		Vector3(1776.0, 9.0, 0.0),
		"puzzle",
		"ch2_puzzle_7",
		"صورتِ فلکیِ رصدخانه‌ی نقره‌ای هنوز تراز نشده است؛ سه عدسی و آینه‌ی بلوری را هم‌راستا کن."
	))
	total_puzzles += 1

	# --- 4. Secret Upper Observatory Star-Vault Housing Memory Fragment 05 (x: 1748..1766, y: 17.0) ---
	r.add_child(Ch2MemoryVision.create_invisible_platform(Vector3(1714, 16.4, 0), 4.6))
	r.add_child(Ch2MemoryVision.create_ghostly_footprints(Vector3(1698, 14.2, 0.25), [
		Vector3(0.0, 0.0, 0.0), Vector3(4.0, 0.8, 0.0), Vector3(9.0, 1.6, 0.0),
		Vector3(14.5, 2.2, 0.0), Vector3(20.0, 2.5, 0.0),
	]))
	_add_plat(r, Vector3(1752, 16.8, 0), Vector3(1.9, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_silver_barrier(Vector3(1743, 17.0, 0), 5.6))

	_add_hidden(r, "ch2_secret_12", "تالار پنهان ستاره‌نگار", "اتاقی مخفی در بلندای شاخه‌های درخت نقره‌ای رصدخانه.", Vector3(1752, 17.6, 0))
	_add_memory(
		r,
		"ch2_mem_5",
		"خاطره‌ی ۰۵: نشانِ ستارگان بر گردنبند مادر",
		"در اتاق پنهانِ رصدخانه‌ی نقره‌ای، نقشه‌ای از همان هلال ماه و سه خط عمودی در نور ستارگان می‌درخشد.",
		Vector3(1754, 17.8, 0),
		PackedStringArray([
			"«زیرِ گنبدِ بازِ رصدخانه، مادرم انگشتش را به سوی آسمان پرستاره گرفت و هلالِ ماه و سه خطِ نورانی را نشانم داد...»",
			"«گفت: هر وقت راه را گم کردی، به آسمان نگاه کن لومی؛ این نشان همیشه تو را به خانه بازمی‌گرداند.»",
		]),
		"res://assets/textures/memory_ch02_silver_observatory.png"
	)

	# Observatory Guardians (Hollow Moths & Thread Hunter + Pale Wisp for Silver Reflection practice!)
	_add_enemy(r, "hollow_moth", Vector3(1668, 12.8, 0), 5.0)
	_add_enemy(r, "pale_wisp", Vector3(1740, 12.2, 0), 5.2)
	_add_enemy(r, "thread_hunter", Vector3(1794, 9.4, 0), 5.2)


# ==============================================================================
# REGION 09 (x: 1830..2050) — THE BLACK SILK LABYRINTH («هزارتوی ابریشم سیاه»)
# Section 20: Extensive interconnected labyrinth of corrupted dark silk and
# twisted white trees with 3 recognizable landmarks (Silver Brazier, Weaver's
# Loom Pillar, Moonlit Arch), combining Spirit Thread swinging, Memory Vision,
# Silver Reflection, double jumping, gliding, combat, and spiritual illumination.
# Introduces Widow Sentinels, 3 optional one-way shortcuts opened only from the
# opposite side, and 2 hidden sanctuary locations.
# ==============================================================================
func _build_region_09_black_silk_labyrinth() -> void:
	var r := _make_region("Region_09_BlackSilkLabyrinth")
	_add_scenery(r, 1830.0, 7.5, 220.0, "silver")

	# Extensive corrupted dark silk canopy & twisted white tree ribs
	r.add_child(Ch2Region0910.create_labyrinth_canopy(1830.0, 2050.0, 7.5))
	for ti in range(3):
		var tx := 1852.0 + float(ti) * 64.0
		_spawn_white_tree(r, Vector3(tx, 1.5, -6.2 - float(ti % 3) * 1.6), 21.5 + float(ti % 3) * 2.8, 1.10 + float(ti % 2) * 0.26, 1.0 if ti % 2 == 0 else -1.0, 2000 + ti, ti % 2 == 0, false)

	# --- 1. Mid Main Corridor Route (x: 1836..2048, y: 8.0..9.8) ---
	var mid_pts := [
		Vector3(1844, 8.0, 0), Vector3(1864, 8.4, 0), Vector3(1882, 8.8, 0),
		Vector3(1906, 8.8, 0), Vector3(1924, 8.8, 0), Vector3(1940, 8.8, 0),
		Vector3(1962, 9.0, 0), Vector3(1988, 9.4, 0), Vector3(2014, 9.6, 0),
		Vector3(2038, 9.8, 0),
	]
	for p in mid_pts:
		_add_plat(r, p, Vector3(1.65, 1.0, 1.0))

	# 3 Recognizable Orientation Landmarks (preventing player confusion in the labyrinth!)
	r.add_child(Ch2Region0910.create_labyrinth_landmark(
		Vector3(1878, 9.2, 0), "brazier", "آتشدانِ نقره‌ای (نشانه‌ی غرب)",
		"آتشدانِ نقره‌ای غرب: مسیر بالا به تاجِ ابریشمی و مسیر پایین به سرداب ریشه‌ها می‌رسد."
	))
	r.add_child(Ch2Region0910.create_labyrinth_landmark(
		Vector3(1940, 9.2, 0), "loom_pillar", "ستونِ دستگاهِ بافنده (چهارراه مرکزی)",
		"ستونِ دستگاهِ بافنده در مرکز هزارتو؛ از اینجا هر سه مسیر بالا، میانی و زیرین به هم می‌رسند."
	))
	r.add_child(Ch2Region0910.create_labyrinth_landmark(
		Vector3(2014, 10.0, 0), "moonlit_arch", "طاقِ مهتابی (خروجی شرق)",
		"طاقِ مهتابی دروازه‌ی خروج هزارتو به سوی میدانِ نبردِ شوالیه‌ی سقوط‌کرده است."
	))
	# Secondary ignitable Silver Brazier in the eastern Widow Sentinel hall
	r.add_child(Ch2Region0910.create_labyrinth_landmark(
		Vector3(1962, 9.4, 0), "brazier", "آتشدانِ تالار نگهبانان", ""
	))

	# --- 2. Upper Dark-Silk Canopy Route (Spirit Thread F + Glide + Memory Vision V, y: 14.8..18.6) ---
	_add_plat(r, Vector3(1874, 14.8, 0), Vector3(1.4, 1.0, 1.0), true)
	_add_plat(r, Vector3(1910, 16.4, 0), Vector3(1.45, 1.0, 1.0), true)
	r.add_child(Ch2MemoryVision.create_invisible_platform(Vector3(1934, 16.8, 0), 5.2))
	total_surfaces += 1
	_add_plat(r, Vector3(1956, 17.2, 0), Vector3(1.5, 1.0, 1.0), true)
	_add_plat(r, Vector3(1978, 18.6, 0), Vector3(1.65, 1.0, 1.0), true) # Hidden Canopy Sanctuary #2!
	_add_plat(r, Vector3(2004, 15.8, 0), Vector3(1.4, 1.0, 1.0), true)
	_add_moving(r, Vector3(1892, 15.2, 0), Vector3(0.0, 2.4, 0.0), 0.85)
	_add_updraft(r, Vector3(1862, 11.4, 0), Vector3(1.15, 2.0, 1.0))
	_add_updraft(r, Vector3(1994, 12.6, 0), Vector3(1.15, 1.9, 1.0))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1864, 13.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1898, 17.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1926, 18.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1968, 20.0, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(1996, 18.4, 0)))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1910, 16.8, 0)))

	# --- 3. Lower Shadow-Root Crypt Route (Illumination + Memory Vision + Hidden Sanctuary #1, y: 2.6..4.4) ---
	_add_plat(r, Vector3(1884, 3.8, 0), Vector3(1.65, 1.0, 1.0))
	r.add_child(Ch2MemoryVision.create_invisible_platform(Vector3(1902, 3.4, 0), 5.0))
	total_surfaces += 1
	_add_plat(r, Vector3(1918, 3.2, 0), Vector3(1.9, 1.0, 1.0)) # Hidden Crypt Sanctuary #1!
	_add_plat(r, Vector3(1944, 3.4, 0), Vector3(1.75, 1.0, 1.0))
	_add_plat(r, Vector3(1970, 4.0, 0), Vector3(1.75, 1.0, 1.0))
	_add_updraft(r, Vector3(1972, 6.2, 0), Vector3(1.2, 2.1, 1.0))
	_add_mushroom(r, Vector3(1884, 4.3, 0), 13.0)
	r.add_child(Ch2MemoryVision.create_ghostly_footprints(Vector3(1888, 4.1, 0.25), [
		Vector3(0.0, 0.0, 0.0), Vector3(4.5, -0.3, 0.0), Vector3(9.5, -0.5, 0.0),
		Vector3(15.0, -0.6, 0.0), Vector3(21.0, -0.6, 0.0),
	]))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(1944, 3.8, 0)))

	# --- 4. Three Optional One-Way Shortcuts (only openable from the opposite side!) ---
	# Shortcut 1: Lower Crypt Silk Gate (locked from west; opened from east crypt side at x > 1906)
	r.add_child(Ch2Region0910.create_one_way_silk_shortcut(
		Vector3(1906, 3.4, 0), "ch2_labyrinth_sc_1", 1, "gate", null,
		"میان‌بُر سرداب ریشه‌های سیاه از سوی شرق گشوده شد! اکنون راهی مستقیم به محراب پنهان داری."
	))
	# Shortcut 2: Central Loom Pillar Bridge Knot (opened from east side; unfurls silk bridge to Upper Canopy)
	var sc_bridge := Ch2Mechanics.create_thread_bridge(Vector3(1936, 13.0, 0), 8.8, false, 0.0)
	r.add_child(sc_bridge)
	total_surfaces += 1
	r.add_child(Ch2Region0910.create_one_way_silk_shortcut(
		Vector3(1950, 9.2, 0), "ch2_labyrinth_sc_2", 1, "bridge", sc_bridge,
		"گرهِ ابریشم سیاه بریده شد و پلِ میان‌بُر میان ستون بافنده و تاج هزارتو گسترده گشت!"
	))
	# Shortcut 3: Moonlit Arch Bypass Gate (opened from Moonlit Arch east side at x > 1998)
	r.add_child(Ch2Region0910.create_one_way_silk_shortcut(
		Vector3(1998, 9.6, 0), "ch2_labyrinth_sc_3", 1, "gate", null,
		"دروازه‌ی میان‌بُر طاقِ مهتابی از سوی شرق باز شد!"
	))

	# Puzzle 8: Black Silk Labyrinth Resonance Harmony (unlocks bonus exit silk bridge)
	_add_puzzle(r, "ch2_puzzle_8", "هم‌آوایی نشانه‌های هزارتو", [
		Vector3(1878, 10.6, 0), Vector3(1940, 10.6, 0), Vector3(1978, 19.6, 0),
	], false, Vector3(2030, 10.2, 0), Color(0.82, 0.96, 1.0))

	# Side Quest 3 preserved cleanly inside the Labyrinth
	_add_quest_spirit(r, "q_pale_blossoms", "روحِ اسیرِ هزارتوی ابریشم سیاه",
		"«در میان تارهای سیاه این هزارتو راه را گم کرده‌ام... سه نشانه‌ی نورانی را هم‌آوا کن تا راه رهایی‌ام گشوده شود.»",
		"«تارهای سیاه گشوده شدند و نورِ راه دوباره پدیدار گشت! سپاس از تو ای نورِ کوچک.»",
		"ch2_puzzle_8", Vector3(1866, 9.0, 0))

	# Main Sanctuary + 2 Hidden Sanctuary Locations
	_add_sanctuary(r, 215, "محراب آتشدانِ نقره‌ای", Vector3(1882, 9.4, 0))
	_add_sanctuary(r, 220, "محراب پنهانِ ریشه‌های سیاه", Vector3(1918, 3.8, 0))
	_add_sanctuary(r, 221, "محراب پنهانِ تاجِ هزارتو", Vector3(1978, 19.2, 0))
	_add_hidden(r, "ch2_secret_13", "محراب پنهانِ هزارتو", "پناهگاهی خاموش و درخشان در بلندای تاجِ ابریشم سیاه.", Vector3(1978, 19.4, 0))
	_add_hidden(r, "ch2_secret_labyrinth_crypt", "سرداب ریشه‌های سیاه", "محرابی پنهان در ژرفای هزارتو که با دیدِ خاطره و میان‌بُر آشکار می‌شود.", Vector3(1918, 4.0, 0))

	# Widow Sentinels (black silk armor weakened by Silver Reflection & spiritual illumination!) + labyrinth hunters
	_add_enemy(r, "widow_sentinel", Vector3(1906, 9.6, 0), 5.2)
	_add_enemy(r, "widow_sentinel", Vector3(1962, 9.8, 0), 5.4)
	_add_enemy(r, "widow_sentinel", Vector3(1956, 18.0, 0), 4.6)
	_add_enemy(r, "thread_hunter", Vector3(1944, 4.2, 0), 5.0)
	_add_enemy(r, "hollow_moth", Vector3(1990, 12.6, 0), 5.0)


# ==============================================================================
# REGION 10 (x: 2050..2300) — THE FALLEN KNIGHT («شوالیه‌ی سقوط‌کرده»)
# Section 21: Forgotten battlefield suspended between enormous silk-covered
# white trees, scattered with broken swords and ancient white armor.
# Houses MINI-BOSS 03: THE KNIGHT OF BLACK THREADS («شوالیه‌ی تارهای سیاه»)
# controlled by 3 corrupted anchor points (Spirit Thread, Silver Reflection,
# Memory Vision). Upon purification, kneels, speaks Persian dialogue, gives
# Lumi the Broken Silver Seal, and unlocks Memory Fragment 06!
# ==============================================================================
func _build_region_10_fallen_knight() -> void:
	var r := _make_region("Region_10_FallenKnight")
	_add_scenery(r, 2050.0, 10.0, 250.0, "crystal")

	# Forgotten suspended battlefield backdrop between enormous silk-covered trees
	r.add_child(Ch2Region0910.create_battlefield_backdrop(2050.0, 2300.0, 10.0))

	# --- 1. Suspended Battlefield Approach (x: 2056..2166) ---
	var approach_pts := [
		Vector3(2062, 10.2, 0), Vector3(2084, 11.2, 0), Vector3(2108, 12.2, 0),
		Vector3(2132, 12.6, 0), Vector3(2156, 13.0, 0),
	]
	for i in range(approach_pts.size()):
		var p: Vector3 = approach_pts[i]
		_add_plat(r, p, Vector3(1.75, 1.0, 1.0))
		r.add_child(Ch2Region0910.create_battlefield_relic_cluster(p + Vector3(0.0, 0.55, -0.35), i + 1))

	_add_collapsing(r, Vector3(2073, 10.8, 0))
	_add_collapsing(r, Vector3(2096, 11.8, 0))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(2074, 15.2, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(2098, 16.4, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(2122, 17.6, 0)))
	_add_plat(r, Vector3(2118, 18.6, 0), Vector3(1.5, 1.0, 1.0), true) # High Banner Perch Secret
	_add_updraft(r, Vector3(2142, 14.8, 0), Vector3(1.1, 1.8, 1.0))

	# Puzzle 9: Fallen Banner Resonance
	_add_puzzle(r, "ch2_puzzle_9", "هم‌آوایی پرچم‌های میدان نبرد", [
		Vector3(2084, 12.4, 0), Vector3(2118, 19.6, 0), Vector3(2132, 13.8, 0),
	], false, Vector3(2144, 16.2, 0), Color(0.84, 0.92, 1.0))

	_add_sanctuary(r, 216, "محراب میدانِ نبردِ فراموش‌شده", Vector3(2156, 13.6, 0))
	_add_hidden(r, "ch2_secret_14", "یادگارِ سپرهای شکسته", "تاقچه‌ای بلند میان درختان ابریشم‌پوش با زره و شمشیرهای سفید کهن.", Vector3(2118, 19.4, 0))
	_add_enemy(r, "widow_sentinel", Vector3(2108, 13.0, 0), 4.8)
	_add_enemy(r, "thread_hunter", Vector3(2132, 13.4, 0), 4.8)

	# --- 2. MINI-BOSS 03 Arena: THE KNIGHT OF BLACK THREADS (x: 2174..2266, y = 13.0) ---
	for ax in [2182.0, 2200.0, 2218.0, 2236.0, 2254.0]:
		_add_plat(r, Vector3(ax, 13.0, 0), Vector3(2.05, 1.0, 1.12))
	# Scattered broken swords & ancient white armor framing the boss arena
	r.add_child(Ch2Region0910.create_battlefield_relic_cluster(Vector3(2178, 13.55, -0.5), 11))
	r.add_child(Ch2Region0910.create_battlefield_relic_cluster(Vector3(2208, 13.55, -0.6), 12))
	r.add_child(Ch2Region0910.create_battlefield_relic_cluster(Vector3(2230, 13.55, -0.6), 13))
	r.add_child(Ch2Region0910.create_battlefield_relic_cluster(Vector3(2258, 13.55, -0.5), 14))

	# Elevated tactical side ledges, Spirit Thread anchors & Memory Energy Lanterns for the 3 anchor points
	_add_plat(r, Vector3(2190, 17.6, 0), Vector3(1.45, 1.0, 1.0), true)
	_add_plat(r, Vector3(2246, 17.6, 0), Vector3(1.45, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(2192, 16.6, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(2218, 17.8, 0)))
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(2244, 16.6, 0)))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(2180, 13.4, 0)))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(2254, 13.4, 0)))

	# Exit Silk Bridge (revealed permanently when The Knight of Black Threads is purified) -> Region 11
	var knight_exit_bridge := Ch2Mechanics.create_thread_bridge(Vector3(2276, 12.4, 0), 10.0, false, 0.0)
	r.add_child(knight_exit_bridge)
	total_surfaces += 1
	_add_plat(r, Vector3(2294, 11.8, 0), Vector3(1.75, 1.0, 1.0))

	# Spawn MINI-BOSS 03: THE KNIGHT OF BLACK THREADS («شوالیه‌ی تارهای سیاه»)
	fallen_knight_boss = Ch2Region0910.create_knight_of_black_threads_boss(
		Vector3(2220, 13.6, 0.0),
		[
			{"kind": "thread", "pos": Vector3(2190, 18.6, 0.0)},
			{"kind": "reflection", "pos": Vector3(2246, 18.6, 0.0)},
			{"kind": "memory", "pos": Vector3(2218, 19.6, 0.0)},
		],
		knight_exit_bridge
	)
	r.add_child(fallen_knight_boss)
	# Full-height story seal preventing skipping past The Knight of Black Threads into Region 11
	r.add_child(Ch2Mechanics.create_story_seal_barrier(
		Vector3(2270.0, 13.0, 0.0),
		"miniboss",
		"knight_of_black_threads",
		"شوالیه‌ی تارهای سیاه هنوز در بند است؛ سه لنگرِ سیاه را نابود کن تا پلِ ابریشمی به سوی «خاطراتِ ملکه» گشوده شود."
	))
	total_memories += 1 # Memory Fragment 06 unlocked upon purifying The Knight of Black Threads!


# ==============================================================================
# REGION 11 (x: 2300..2530) — THE QUEEN'S MEMORIES («خاطراتِ ملکه»)
# Section 22: Peaceful, deeply melancholic transition area before the final
# confrontation. Reveals Arachna's tragic history through 5 environmental memory
# tableaux, features the abandoned miniature crown made from silver flowers
# (unlocking Memory Fragment 07 and Lumi's whisper «شاید اونم فقط دلش برای یکی تنگ شده...»),
# and ends with a serene Final Resting Sanctuary restoring health & energy and
# saving all progress before the boss encounter.
# ==============================================================================
func _build_region_11_queens_memories() -> void:
	var r := _make_region("Region_11_QueensMemories")
	_add_scenery(r, 2300.0, 10.0, 230.0, "water")

	# Gentle moonlit stepping terraces with no hostile enemies — pure peaceful melancholy
	var pts := [
		Vector3(2312, 11.4, 0), Vector3(2332, 11.0, 0), Vector3(2352, 10.6, 0),
		Vector3(2372, 10.4, 0), Vector3(2396, 10.4, 0), Vector3(2418, 10.6, 0),
		Vector3(2438, 10.8, 0), Vector3(2462, 11.0, 0), Vector3(2486, 11.2, 0),
		Vector3(2514, 11.6, 0),
	]
	for p in pts:
		_add_plat(r, p, Vector3(1.8, 1.0, 1.0))

	# Quiet reflective moonlit water basins along the melancholic valley
	for wx in [2362.0, 2418.0, 2472.0]:
		var wp := _scn_water_pool.instantiate() as Node3D
		wp.position = Vector3(wx, 9.85, 0.0)
		wp.scale = Vector3(2.2, 1.0, 1.25)
		r.add_child(wp)
		Ch2EnvironmentProps.apply_nocturnal_water_pool(wp)

	# Elevated quiet contemplation perch (Secret 15 & Puzzle 10)
	_add_plat(r, Vector3(2434, 16.2, 0), Vector3(1.5, 1.0, 1.0), true)
	r.add_child(Ch2Mechanics.create_grapple_anchor(Vector3(2406, 15.0, 0)))

	# --- 5 Environmental Memory Tableaux revealing Arachna's Tragic History ---
	# 1. Once protected the wandering souls of the forest
	r.add_child(Ch2Region1112.create_queens_memory_tableau(
		Vector3(2328, 11.3, 0.0),
		"qm_01_protector",
		"حافظِ ارواحِ سرگردان",
		PackedStringArray([
			"خاطره‌ی ملکه (۱): «روزگاری آراخنا نگهبانِ مهربانِ ارواحِ سرگردان این جنگل بود...»",
			"خاطره‌ی ملکه (۱): «او با تارهای نقره‌ایِ گرم، سرپناهی آرام برای گمشده‌های شب می‌بافت.»",
		]),
		"protector"
	))
	# 2. Lived peacefully with her little daughter
	r.add_child(Ch2Region1112.create_queens_memory_tableau(
		Vector3(2364, 10.7, 0.0),
		"qm_02_daughter",
		"آرامشِ مادر و دختر کوچک",
		PackedStringArray([
			"خاطره‌ی ملکه (۲): «او در این باغ در صلح و آرامش با دخترِ کوچکش زندگی می‌کرد...»",
			"خاطره‌ی ملکه (۲): «خنده‌ی کودک میان شکوفه‌های نقره‌ای می‌پیچید و باغ را روشن می‌کرد.»",
		]),
		"mother_daughter"
	))
	# 3. After losing her child
	r.add_child(Ch2Region1112.create_queens_memory_tableau(
		Vector3(2398, 10.7, 0.0),
		"qm_03_loss",
		"سوگِ از دست دادنِ فرزند",
		PackedStringArray([
			"خاطره‌ی ملکه (۳): «شبی سرد، دختر کوچکش خاموش شد و در مهتابِ جنگل ناپدید گشت...»",
			"خاطره‌ی ملکه (۳): «از او تنها تاج کوچکی از گل‌های نقره‌ای و سکوتی بی‌پایان باقی ماند.»",
		]),
		"loss"
	))
	# 4. Began collecting memories from other spirits to remember her daughter's voice
	r.add_child(Ch2Region1112.create_queens_memory_tableau(
		Vector3(2434, 11.1, 0.0),
		"qm_04_voices",
		"گردآوریِ صداها در قطره‌های نور",
		PackedStringArray([
			"خاطره‌ی ملکه (۴): «آراخنا برای آن‌که صدای دخترش را فراموش نکند، شروع به جمع کردن خاطرات دیگر ارواح کرد...»",
			"خاطره‌ی ملکه (۴): «در هر قطره‌ی معلق، به دنبال پژواکی از خنده‌ی فرزندش می‌گشت.»",
		]),
		"collecting_voices"
	))
	# 5. Over centuries, her grief became obsession, imprisoning every passing soul
	r.add_child(Ch2Region1112.create_queens_memory_tableau(
		Vector3(2466, 11.3, 0.0),
		"qm_05_obsession",
		"اندوهی که به وسواس بدل شد",
		PackedStringArray([
			"خاطره‌ی ملکه (۵): «در گذرِ قرن‌ها، اندوهش به وسواسی تاریک و بی‌رحم بدل شد...»",
			"خاطره‌ی ملکه (۵): «سرانجام، هر روحِ رهگذری را درون پیله‌های ابریشم حبس کرد تا هیچ خاطره‌ای نگریزد.»",
		]),
		"obsession"
	))

	# Abandoned Miniature Crown made from Silver Flowers -> Unlocks Memory Fragment 07!
	silver_flower_crown_shrine = Ch2Region1112.create_silver_flower_crown_shrine(Vector3(2486, 11.5, 0.0))
	r.add_child(silver_flower_crown_shrine)
	total_memories += 1

	# Puzzle 10: Mirror-Pool Alignment (reveals gentle shortcut silk bridge to Region 12)
	_add_puzzle(r, "ch2_puzzle_10", "تراز برکه‌های خاطرات ملکه", [
		Vector3(2364, 11.6, 0), Vector3(2434, 17.4, 0), Vector3(2466, 12.4, 0),
	], false, Vector3(2528, 11.8, 0), Color(0.84, 0.94, 1.0))

	_add_hidden(r, "ch2_secret_15", "خلوتگاه آینه‌ی مه", "واپسین خلوتگاه آرام پیش از کاخِ تارهای نقره‌ای.", Vector3(2434, 17.0, 0))

	# Final Resting Sanctuary before the Boss Encounter (fully restores health & energy & saves all progress)
	r.add_child(Ch2Region1112.create_final_resting_canopy(Vector3(2514, 11.6, 0.0)))
	_add_sanctuary(r, 217, "محرابِ آرامشِ واپسین", Vector3(2514, 12.2, 0.0))


# ==============================================================================
# REGION 12 (x: 2530..2745) — THE PALACE OF SILVER THREADS («کاخِ تارهای نقره‌ای»)
# Section 23: Spectacular palace suspended above an endless moonlit abyss,
# constructed from enormous silk threads, ancient white roots, crystal structures,
# reflective water surfaces, and swarms of imprisoned memories inside transparent
# suspended cocoons. At the center sits Arachna, Queen of Silver Threads.
# ==============================================================================
func _build_region_12_palace_of_silver_threads() -> void:
	var r := _make_region("Region_12_PalaceOfSilverThreads")

	# Spectacular suspended moonlit palace architecture & swarms of imprisoned memory cocoons
	palace_of_silver_threads = Ch2Region1112.create_palace_of_silver_threads(2530.0, 2745.0, 11.6)
	r.add_child(palace_of_silver_threads)

	# Approach walkway over the endless moonlit abyss + Palace Threshold Sanctuary 218
	_add_plat(r, Vector3(2544, 11.6, 0), Vector3(1.85, 1.0, 1.05))
	var approach_silk := Ch2Mechanics.create_thread_bridge(Vector3(2558, 11.75, 0), 9.6, true, 0.0)
	r.add_child(approach_silk)
	total_surfaces += 1
	_add_plat(r, Vector3(2574, 11.6, 0), Vector3(1.85, 1.0, 1.05))
	_add_sanctuary(r, 218, "محرابِ آستانه‌ی کاخِ تارهای نقره‌ای", Vector3(2574, 12.2, 0))

	# Grand Central Palace Throne Arena Floor (x = 2594..2696, suspended above reflective water & moonlit abyss)
	# Core sturdy ledges + elastic silk bridges (which sag naturally under Arachna's IK feet & Lumi!)
	_add_plat(r, Vector3(2600.0, 11.6, 0), Vector3(2.25, 1.0, 1.18))
	var silk_fl_1 := Ch2Mechanics.create_thread_bridge(Vector3(2622.0, 11.75, 0), 14.0, true, 0.0)
	r.add_child(silk_fl_1)
	total_surfaces += 1
	_add_plat(r, Vector3(2644.0, 11.6, 0), Vector3(2.4, 1.0, 1.18))
	var silk_fl_2 := Ch2Mechanics.create_thread_bridge(Vector3(2666.0, 11.75, 0), 14.0, true, 0.0)
	r.add_child(silk_fl_2)
	total_surfaces += 1
	_add_plat(r, Vector3(2688.0, 11.6, 0), Vector3(2.25, 1.0, 1.18))

	# Climbable Crystal-Silk Arena Walls & Arched Ceiling Beam (for Arachna's Phase 2 Wall/Ceiling IK!)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.76, 0.84, 0.96, 0.72)
	wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wall_mat.metallic = 0.35
	wall_mat.roughness = 0.22
	wall_mat.emission_enabled = true
	wall_mat.emission = Color(0.48, 0.56, 0.88)
	wall_mat.emission_energy_multiplier = 0.85

	for wx in [2591.5, 2696.5]:
		var is_left: bool = wx < 2644.0
		var wall_h: float = 11.0 if is_left else 15.6
		var wall_cy: float = 22.0 if is_left else 19.6
		var wall := StaticBody3D.new()
		wall.name = "PalaceArenaWall"
		wall.position = Vector3(wx, wall_cy, 0.0)
		var wcs := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(1.6, wall_h, 3.2)
		wcs.shape = wbox
		wall.add_child(wcs)
		var wmi := MeshInstance3D.new()
		var wbm := BoxMesh.new()
		wbm.size = Vector3(1.4, wall_h, 2.2)
		wmi.mesh = wbm
		wmi.material_override = wall_mat
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.add_child(wmi)
		r.add_child(wall)

	var ceil_beam := StaticBody3D.new()
	ceil_beam.name = "PalaceArenaCeiling"
	ceil_beam.position = Vector3(2644.0, 27.1, 0.0)
	var ccs := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(106.0, 1.4, 3.2)
	ccs.shape = cbox
	ceil_beam.add_child(ccs)
	var cmi := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(106.0, 0.9, 2.4)
	cmi.mesh = cbm
	cmi.material_override = wall_mat
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ceil_beam.add_child(cmi)
	r.add_child(ceil_beam)

	# Managed Collapsible / Temporary Disappearing Suspended Platforms (Phases 2 & 4)
	var managed_plats: Array[Node3D] = []
	var plat_specs := [
		[Vector3(2614.0, 16.4, 0.0), 6.0, true],
		[Vector3(2644.0, 17.6, 0.0), 6.2, true],
		[Vector3(2674.0, 16.4, 0.0), 6.0, true],
		[Vector3(2626.0, 21.0, 0.0), 5.2, true],
		[Vector3(2662.0, 21.0, 0.0), 5.2, true],
	]
	for ps in plat_specs:
		var cp := Ch2ArachnaMechanics.ArachnaCollapsiblePlatform.new()
		cp.position = ps[0]
		cp.plat_width = float(ps[1])
		cp.is_suspended = bool(ps[2])
		r.add_child(cp)
		managed_plats.append(cp)
		total_surfaces += 1

	# Spirit Thread Grapple Anchors across mid & high elevations to pursue Arachna on walls & ceiling
	for ap in [
		Vector3(2606.0, 15.8, 0.0),
		Vector3(2628.0, 19.4, 0.0),
		Vector3(2644.0, 22.4, 0.0),
		Vector3(2660.0, 19.4, 0.0),
		Vector3(2682.0, 15.8, 0.0),
	]:
		r.add_child(Ch2Mechanics.create_grapple_anchor(ap))

	# Safe Memory Energy Lanterns on both wings for reliable Memory Vision / Reflection energy recovery
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(2602, 12.0, 0)))
	r.add_child(Ch2MemoryVision.create_energy_lantern(Vector3(2686, 12.0, 0)))

	# Major 4-Phase Final Boss: Arachna («آراخنا؛ ملکه عنکبوت‌های سایه‌ای»)
	major_boss = SilverLoomBoss.new()
	major_boss.name = "SilverLoomBoss"
	major_boss.position = Vector3(2656, 12.2, 0)
	r.add_child(major_boss)
	major_boss.register_arena_platforms(managed_plats)
