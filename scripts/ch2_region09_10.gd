class_name Ch2Region0910
extends RefCounted
## Sections 20 & 21 dedicated setpieces, landmarks, shortcuts, and Mini-Boss 03 for Chapter 02:
## - Region 09 ("The Black Silk Labyrinth" — «هزارتوی ابریشم سیاه»):
##   * Extensive interconnected labyrinth of corrupted dark silk and twisted white trees
##   * 3 recognizable orientation landmarks (Silver Brazier, Weaver's Loom Pillar, Moonlit Arch)
##   * Interactive spiritual illumination braziers/lanterns that weaken nearby Widow Sentinels
##   * Optional one-way shortcuts that can only be opened from the opposite side
##   * Hidden sanctuary locations tucked in upper canopy & lower shadow-root crypt
## - Region 10 ("The Fallen Knight" — «شوالیه‌ی سقوط‌کرده»):
##   * Forgotten battlefield suspended between enormous silk-covered white trees
##   * Scattered broken swords and ancient white armor relics
##   * MINI-BOSS 03: THE KNIGHT OF BLACK THREADS («شوالیه‌ی تارهای سیاه»)
##     - Controlled by dozens of visible corrupted silk strings
##     - 5 telegraphed attack patterns: fast sword combos, defensive counters,
##       heavy ground slams, aerial strikes, and corrupted dashes
##     - 3 corrupted anchor points exposed via Spirit Thread (F), Silver Reflection (L),
##       and Memory Vision (V)
##     - Kneels upon purification, speaks Persian dialogue, grants Broken Silver Seal,
##       and unlocks Memory Fragment 06


# ==============================================================================
# REGION 09 FACTORY HELPERS
# ==============================================================================

static func create_labyrinth_canopy(start_x: float, end_x: float, base_y: float) -> Node3D:
	## Dense corrupted dark-silk canopy and twisted pale-white tree arches across Region 09.
	## Batched into lightweight MultiMeshInstance3D draw calls for locked 60 FPS in WebGL2.
	var root := Node3D.new()
	root.name = "BlackSilkLabyrinthCanopy"
	var span := end_x - start_x

	# 1. Corrupted dark-obsidian & indigo silk strands crisscrossing the labyrinth
	var strand_count := 320
	var mm_strands := MultiMeshInstance3D.new()
	var mms := MultiMesh.new()
	mms.transform_format = MultiMesh.TRANSFORM_3D
	mms.instance_count = strand_count
	var cy := CylinderMesh.new()
	cy.top_radius = 0.022
	cy.bottom_radius = 0.014
	cy.height = 1.0
	cy.radial_segments = 5
	cy.rings = 1
	mms.mesh = cy

	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.08, 0.05, 0.14, 0.78)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = Color(0.32, 0.16, 0.48)
	smat.emission_energy_multiplier = 0.95
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm_strands.material_override = smat
	mm_strands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm_strands.multimesh = mms

	var rng := RandomNumberGenerator.new()
	rng.seed = 20091
	for i in range(strand_count):
		var tx := start_x + rng.randf_range(2.0, span - 2.0)
		var ty := base_y + rng.randf_range(-2.5, 16.5)
		var tz := rng.randf_range(-10.2, -1.2)
		var h := rng.randf_range(6.0, 17.5)
		var tilt := rng.randf_range(-0.68, 0.68)
		var b := Basis(Vector3(0.0, 0.0, 1.0), tilt).scaled(Vector3(1.0, h, 1.0))
		mms.set_instance_transform(i, Transform3D(b, Vector3(tx, ty, tz)))
	root.add_child(mm_strands)

	# 2. Twisted pale-white gnarled root ribs framing the labyrinth corridors
	var rib_count := 48
	var mm_ribs := MultiMeshInstance3D.new()
	var mmr := MultiMesh.new()
	mmr.transform_format = MultiMesh.TRANSFORM_3D
	mmr.instance_count = rib_count
	var rcy := CylinderMesh.new()
	rcy.top_radius = 0.24
	rcy.bottom_radius = 0.48
	rcy.height = 1.0
	rcy.radial_segments = 7
	mmr.mesh = rcy

	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.76, 0.78, 0.86)
	rmat.roughness = 0.58
	rmat.emission_enabled = true
	rmat.emission = Color(0.24, 0.28, 0.44)
	rmat.emission_energy_multiplier = 0.35
	mm_ribs.material_override = rmat
	mm_ribs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm_ribs.multimesh = mmr

	for i in range(rib_count):
		var rx := start_x + 6.0 + (float(i) / float(rib_count)) * (span - 12.0)
		var ry := base_y + rng.randf_range(-2.0, 10.5)
		var rz := rng.randf_range(-7.5, -2.6)
		var rh := rng.randf_range(8.5, 16.0)
		var rtilt := rng.randf_range(-0.52, 0.52)
		var rb := Basis(Vector3(0.0, 0.0, 1.0), rtilt).scaled(Vector3(1.0, rh, 1.0))
		mmr.set_instance_transform(i, Transform3D(rb, Vector3(rx, ry, rz)))
	root.add_child(mm_ribs)

	return root


static func create_labyrinth_landmark(pos: Vector3, landmark_kind: String, title_fa: String, hint_fa: String) -> Ch2LabyrinthLandmark:
	var lm := Ch2LabyrinthLandmark.new()
	lm.name = "Landmark_" + landmark_kind
	lm.position = pos
	lm.landmark_kind = landmark_kind
	lm.title_fa = title_fa
	lm.hint_fa = hint_fa
	return lm


static func create_one_way_silk_shortcut(
	pos: Vector3,
	shortcut_id: String,
	unlock_from_side: int,
	shortcut_kind: String = "gate",
	linked_bridge: Ch2Mechanics.Ch2ThreadBridge = null,
	open_whisper_fa: String = ""
) -> Ch2OneWaySilkShortcut:
	var sc := Ch2OneWaySilkShortcut.new()
	sc.name = "Shortcut_" + shortcut_id
	sc.position = pos
	sc.shortcut_id = shortcut_id
	sc.unlock_from_side = unlock_from_side
	sc.shortcut_kind = shortcut_kind
	sc.linked_bridge = linked_bridge
	sc.open_whisper_fa = open_whisper_fa
	return sc


# ==============================================================================
# REGION 10 FACTORY HELPERS
# ==============================================================================

static func create_battlefield_backdrop(start_x: float, end_x: float, floor_y: float) -> Node3D:
	## Forgotten battlefield suspended between enormous silk-covered white trees,
	## with billowing silver-black silk banners and distant broken monoliths.
	var root := Node3D.new()
	root.name = "FallenKnightBattlefieldBackdrop"

	var banner_mat := StandardMaterial3D.new()
	banner_mat.albedo_color = Color(0.14, 0.13, 0.22, 0.88)
	banner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	banner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	banner_mat.emission_enabled = true
	banner_mat.emission = Color(0.46, 0.42, 0.68)
	banner_mat.emission_energy_multiplier = 0.55

	var silk_web_mat := StandardMaterial3D.new()
	silk_web_mat.albedo_color = Color(0.20, 0.16, 0.34, 0.62)
	silk_web_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk_web_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	silk_web_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	silk_web_mat.emission_enabled = true
	silk_web_mat.emission = Color(0.44, 0.32, 0.72)
	silk_web_mat.emission_energy_multiplier = 1.25
	silk_web_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Enormous silk-covered trees flanking the suspended battlefield
	var tree_xs := [2068.0, 2116.0, 2166.0, 2216.0, 2266.0, 2292.0]
	for i in range(tree_xs.size()):
		var tx: float = tree_xs[i]
		var tr := Ch2AncientWhiteTree.new()
		tr.position = Vector3(tx, floor_y - 6.0, -5.8 - float(i % 2) * 2.2)
		tr.tree_height = 28.0 + float(i % 3) * 3.5
		tr.trunk_radius = 1.55 + float(i % 2) * 0.35
		tr.lean_dir = 1.0 if i % 2 == 0 else -1.0
		tr.tree_seed = 2100 + i * 17
		tr.is_hero_tree = true
		root.add_child(tr)

		# Draped black-and-silver silk shrouds hanging between the colossal trees
		var shroud := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(18.0, 12.0)
		shroud.mesh = qm
		shroud.position = Vector3(tx + 12.0, floor_y + 13.0, -4.6)
		shroud.rotation_degrees = Vector3(0.0, 0.0, -6.0 if i % 2 == 0 else 6.0)
		shroud.material_override = silk_web_mat
		shroud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(shroud)

		# Tattered ancient battlefield standards
		var pole := MeshInstance3D.new()
		var pcy := CylinderMesh.new()
		pcy.top_radius = 0.06
		pcy.bottom_radius = 0.09
		pcy.height = 7.4
		pole.mesh = pcy
		pole.position = Vector3(tx + 5.5, floor_y + 3.4, -2.8)
		pole.rotation_degrees = Vector3(0.0, 0.0, -9.0 if i % 2 == 0 else 8.0)
		pole.material_override = banner_mat
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pole)

		var cloth := MeshInstance3D.new()
		var cqm := QuadMesh.new()
		cqm.size = Vector2(1.45, 3.8)
		cloth.mesh = cqm
		cloth.position = Vector3(tx + 6.2, floor_y + 4.8, -2.75)
		cloth.rotation_degrees = Vector3(0.0, 0.0, -5.0)
		cloth.material_override = banner_mat
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cloth)

	# High horizontal silk suspension cables anchoring the battlefield between trees
	var cable_count := 36
	var mm_cables := MultiMeshInstance3D.new()
	var mmc := MultiMesh.new()
	mmc.transform_format = MultiMesh.TRANSFORM_3D
	mmc.instance_count = cable_count
	var ccy := CylinderMesh.new()
	ccy.top_radius = 0.032
	ccy.bottom_radius = 0.024
	ccy.height = 1.0
	ccy.radial_segments = 5
	mmc.mesh = ccy
	var rng := RandomNumberGenerator.new()
	rng.seed = 21044
	for i in range(cable_count):
		var cx := rng.randf_range(start_x + 4.0, end_x - 4.0)
		var cy_pos := floor_y + rng.randf_range(4.0, 18.0)
		var cz := rng.randf_range(-8.0, -1.8)
		var len_c := rng.randf_range(12.0, 26.0)
		var ang := rng.randf_range(1.15, 1.98)
		var b := Basis(Vector3(0.0, 0.0, 1.0), ang).scaled(Vector3(1.0, len_c, 1.0))
		mmc.set_instance_transform(i, Transform3D(b, Vector3(cx, cy_pos, cz)))
	mm_cables.multimesh = mmc
	mm_cables.material_override = silk_web_mat
	mm_cables.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mm_cables)

	return root


static func create_battlefield_relic_cluster(pos: Vector3, seed_val: int = 1) -> Node3D:
	## Broken ancient swords and weathered white knight armor pieces scattered on the battlefield.
	var root := Node3D.new()
	root.name = "BattlefieldRelics_%d" % seed_val
	root.position = pos

	var rng := RandomNumberGenerator.new()
	rng.seed = 21900 + seed_val * 53

	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.76, 0.80, 0.90)
	steel_mat.metallic = 0.72
	steel_mat.roughness = 0.30
	steel_mat.emission_enabled = true
	steel_mat.emission = Color(0.45, 0.54, 0.76)
	steel_mat.emission_energy_multiplier = 0.35

	var white_armor_mat := StandardMaterial3D.new()
	white_armor_mat.albedo_color = Color(0.88, 0.90, 0.96)
	white_armor_mat.metallic = 0.38
	white_armor_mat.roughness = 0.34
	white_armor_mat.emission_enabled = true
	white_armor_mat.emission = Color(0.62, 0.70, 0.90)
	white_armor_mat.emission_energy_multiplier = 0.32

	# 2 broken greatswords thrust into the battlefield floor
	for si in range(2):
		var sword_root := Node3D.new()
		sword_root.position = Vector3(rng.randf_range(-1.6, 1.6), 0.0, rng.randf_range(-0.9, -0.35))
		sword_root.rotation_degrees = Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(-25.0, 25.0), rng.randf_range(-24.0, 24.0))
		root.add_child(sword_root)

		var blade := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		var bh := rng.randf_range(1.15, 1.95)
		bbm.size = Vector3(0.14, bh, 0.04)
		blade.mesh = bbm
		blade.position = Vector3(0.0, bh * 0.5, 0.0)
		blade.material_override = steel_mat
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sword_root.add_child(blade)

		var guard := MeshInstance3D.new()
		var gbm := BoxMesh.new()
		gbm.size = Vector3(0.68, 0.09, 0.11)
		guard.mesh = gbm
		guard.position = Vector3(0.0, bh, 0.0)
		guard.material_override = white_armor_mat
		guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sword_root.add_child(guard)

		var hilt := MeshInstance3D.new()
		var hcy := CylinderMesh.new()
		hcy.top_radius = 0.04
		hcy.bottom_radius = 0.04
		hcy.height = 0.42
		hilt.mesh = hcy
		hilt.position = Vector3(0.0, bh + 0.22, 0.0)
		hilt.material_override = steel_mat
		hilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sword_root.add_child(hilt)

	# Ancient cracked white knight helmet & curved pauldron resting beside the swords
	var helm := MeshInstance3D.new()
	var hsp := SphereMesh.new()
	hsp.radius = 0.30
	hsp.height = 0.64
	helm.mesh = hsp
	helm.position = Vector3(rng.randf_range(-1.2, 1.2), 0.24, rng.randf_range(-0.75, -0.25))
	helm.rotation_degrees = Vector3(22.0, rng.randf_range(-40.0, 40.0), 34.0)
	helm.material_override = white_armor_mat
	helm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(helm)

	var pauldron := MeshInstance3D.new()
	var psp := SphereMesh.new()
	psp.radius = 0.42
	psp.height = 0.48
	pauldron.mesh = psp
	pauldron.scale = Vector3(1.15, 0.62, 0.92)
	pauldron.position = Vector3(rng.randf_range(-1.5, 1.5), 0.18, rng.randf_range(-0.95, -0.35))
	pauldron.rotation_degrees = Vector3(12.0, rng.randf_range(-30.0, 30.0), -18.0)
	pauldron.material_override = white_armor_mat
	pauldron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pauldron)

	return root


static func create_knight_of_black_threads_boss(
	arena_center: Vector3,
	anchor_configs: Array,
	exit_bridge: Ch2Mechanics.Ch2ThreadBridge = null
) -> Ch2KnightOfBlackThreadsBoss:
	var boss := Ch2KnightOfBlackThreadsBoss.new()
	boss.name = "KnightOfBlackThreadsBoss"
	boss.position = arena_center
	boss.anchor_configs = anchor_configs
	boss.exit_bridge = exit_bridge
	return boss


# ==============================================================================
# REGION 09 CLASSES — ORIENTATION LANDMARKS & ONE-WAY SHORTCUTS
# ==============================================================================

class Ch2LabyrinthLandmark extends Area3D:
	## Recognizable visual landmark in The Black Silk Labyrinth:
	## - "brazier": Silver Brazier («آتشدانِ نقره‌ای») — ignitable for spiritual illumination
	##   (weakens nearby Widow Sentinels' black silk armor & restores spiritual energy)
	## - "loom_pillar": Weaver's Loom Pillar («ستونِ دستگاهِ بافنده») — central 3-way crossroads
	## - "moonlit_arch": Moonlit Arch («طاقِ مهتابی») — east exit vista toward Region 10
	var landmark_kind: String = "brazier"
	var title_fa: String = "آتشدانِ نقره‌ای"
	var hint_fa: String = ""
	var is_lit: bool = false
	var safe_radius: float = 9.5

	var _light: OmniLight3D
	var _flame_mesh: MeshInstance3D
	var _flame_mat: StandardMaterial3D
	var _spin_node: Node3D
	var _label: Label3D
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("resonance_crystals")
		add_to_group("shadow_light_flowers")
		add_to_group("spirit_thread_targets")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.8
		cs.shape = sp
		add_child(cs)

		var silver_mat := StandardMaterial3D.new()
		silver_mat.albedo_color = Color(0.74, 0.78, 0.88)
		silver_mat.metallic = 0.45
		silver_mat.roughness = 0.34
		silver_mat.emission_enabled = true
		silver_mat.emission = Color(0.32, 0.40, 0.58)
		silver_mat.emission_energy_multiplier = 0.42

		_flame_mat = StandardMaterial3D.new()
		_flame_mat.albedo_color = Color(1.0, 0.94, 0.74, 0.92)
		_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flame_mat.emission_enabled = true
		_flame_mat.emission = Color(1.0, 0.88, 0.52)
		_flame_mat.emission_energy_multiplier = 2.8
		_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		match landmark_kind:
			"brazier":
				var ped := MeshInstance3D.new()
				var pcy := CylinderMesh.new()
				pcy.top_radius = 0.55
				pcy.bottom_radius = 0.82
				pcy.height = 1.6
				ped.mesh = pcy
				ped.position = Vector3(0.0, 0.8, -0.45)
				ped.material_override = silver_mat
				ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(ped)

				var bowl := MeshInstance3D.new()
				var bcy := CylinderMesh.new()
				bcy.top_radius = 1.05
				bcy.bottom_radius = 0.52
				bcy.height = 0.55
				bowl.mesh = bcy
				bowl.position = Vector3(0.0, 1.75, -0.45)
				bowl.material_override = silver_mat
				bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(bowl)

				_flame_mesh = MeshInstance3D.new()
				var fsp := SphereMesh.new()
				fsp.radius = 0.52
				fsp.height = 1.25
				_flame_mesh.mesh = fsp
				_flame_mesh.position = Vector3(0.0, 2.38, -0.45)
				_flame_mesh.material_override = _flame_mat
				_flame_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_flame_mesh.visible = false
				add_child(_flame_mesh)
			"loom_pillar":
				is_lit = true
				var col := MeshInstance3D.new()
				var ccy := CylinderMesh.new()
				ccy.top_radius = 0.42
				ccy.bottom_radius = 0.85
				ccy.height = 9.2
				col.mesh = ccy
				col.position = Vector3(0.0, 4.4, -1.2)
				col.material_override = silver_mat
				col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(col)

				_spin_node = Node3D.new()
				_spin_node.position = Vector3(0.0, 5.2, -1.2)
				add_child(_spin_node)
				for ri in range(2):
					var ring := MeshInstance3D.new()
					var tm := TorusMesh.new()
					tm.inner_radius = 1.45 + float(ri) * 0.55
					tm.outer_radius = 1.60 + float(ri) * 0.55
					ring.mesh = tm
					ring.rotation_degrees = Vector3(62.0 if ri == 0 else -58.0, float(ri) * 50.0, 0.0)
					ring.material_override = _flame_mat
					ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					_spin_node.add_child(ring)
			"moonlit_arch":
				is_lit = true
				for side in [-1.0, 1.0]:
					var pil := MeshInstance3D.new()
					var pcy := CylinderMesh.new()
					pcy.top_radius = 0.44
					pcy.bottom_radius = 0.58
					pcy.height = 7.2
					pil.mesh = pcy
					pil.position = Vector3(side * 3.1, 3.6, -1.3)
					pil.material_override = silver_mat
					pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(pil)
				var arch := MeshInstance3D.new()
				var atm := TorusMesh.new()
				atm.inner_radius = 2.95
				atm.outer_radius = 3.35
				arch.mesh = atm
				arch.position = Vector3(0.0, 6.8, -1.3)
				arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				arch.material_override = silver_mat
				arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(arch)
				_flame_mesh = MeshInstance3D.new()
				var ctm := TorusMesh.new()
				ctm.inner_radius = 1.1
				ctm.outer_radius = 1.32
				_flame_mesh.mesh = ctm
				_flame_mesh.position = Vector3(0.0, 7.6, -1.15)
				_flame_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				_flame_mesh.material_override = _flame_mat
				_flame_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(_flame_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.90, 0.62) if landmark_kind == "brazier" else Color(0.82, 0.92, 1.0)
		_light.light_energy = 1.45 if is_lit else 0.42
		_light.omni_range = 12.5 if is_lit else 6.0
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 2.8, 0.4)
		add_child(_light)

		_label = Label3D.new()
		_label.text = title_fa
		_label.position = Vector3(0.0, 4.2 if landmark_kind == "brazier" else 6.4, 0.1)
		_label.font_size = 26
		_label.pixel_size = 0.009
		_label.modulate = Color(1.0, 0.95, 0.80, 0.0)
		_label.outline_modulate = Color(0.04, 0.05, 0.12, 0.0)
		_label.outline_size = 5
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 2.2, 0.0)

	func is_thread_target_available() -> bool:
		return landmark_kind == "brazier" and not is_lit and is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		ignite_brazier()

	func on_light_burst_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		ignite_brazier()

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		ignite_brazier()

	func ignite_brazier() -> void:
		if is_lit:
			return
		is_lit = true
		if _flame_mesh != null:
			_flame_mesh.visible = true
		if _light != null:
			_light.light_energy = 1.95
			_light.omni_range = 14.0
		AudioManager.play_sfx("sanctuary", -4.0, 1.15)
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 2.2, 0.0), 8.5)
		GameState.lore_whisper.emit("آتشدانِ نقره‌ای شعله‌ور شد! نورِ روحانی، زرهِ ابریشم سیاهِ نگهبانانِ نزدیک را سست می‌کند.")
		# Spiritual illumination immediately weakens any nearby Widow Sentinels!
		for en in get_tree().get_nodes_in_group("enemies"):
			if en is Node3D and is_instance_valid(en):
				if (en as Node3D).global_position.distance_to(global_position) <= 13.5:
					if en.has_method("on_spiritual_illumination"):
						en.call("on_spiritual_illumination", global_position)

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if landmark_kind == "brazier" and not is_lit and b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			b.call("set_custom_interact_prompt", "لمس «تعامل» یا «نور روحانی» برای روشن کردن آتشدانِ نقره‌ای" if touch else "کلید [E] یا نور روحانی برای روشن کردن آتشدانِ نقره‌ای")
		elif not hint_fa.is_empty():
			GameState.lore_whisper.emit(hint_fa)

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func _process(delta: float) -> void:
		_time += delta
		if _player_near and landmark_kind == "brazier" and not is_lit and Input.is_action_just_pressed("interact"):
			ignite_brazier()
		if _spin_node != null:
			_spin_node.rotation.y += delta * 0.85
		if _flame_mesh != null and _flame_mesh.visible:
			_flame_mesh.scale = Vector3.ONE * (1.0 + sin(_time * 4.5) * 0.08)
		if _label != null and ForestWind.lumi_active:
			var dist := Vector2(ForestWind.lumi_pos.x - global_position.x, ForestWind.lumi_pos.y - global_position.y).length()
			var a := clampf(1.0 - (dist - 5.5) / 9.5, 0.0, 1.0)
			_label.visible = a > 0.03
			_label.modulate.a = a * 0.94
			_label.outline_modulate.a = a * 0.78


class Ch2OneWaySilkShortcut extends Node3D:
	## Optional one-way shortcut in The Black Silk Labyrinth that can ONLY be opened
	## from the opposite side (either a breakable dark-silk knot gate or an unfurling bridge lever).
	var shortcut_id: String = "ch2_labyrinth_sc_1"
	var unlock_from_side: int = 1 # 1 = right side only, -1 = left side only, 2 = above only
	var shortcut_kind: String = "gate" # "gate" or "bridge"
	var linked_bridge: Ch2Mechanics.Ch2ThreadBridge = null
	var open_whisper_fa: String = ""

	var is_opened: bool = false
	var _barrier_body: StaticBody3D = null
	var _barrier_col: CollisionShape3D = null
	var _visual_mesh: MeshInstance3D = null
	var _knot_mesh: MeshInstance3D = null
	var _knot_mat: StandardMaterial3D = null
	var _light: OmniLight3D = null
	var _area: Area3D = null
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("spirit_thread_targets")
		add_to_group("resonance_crystals")
		is_opened = GameState.is_puzzle_solved(shortcut_id)

		if shortcut_kind == "gate":
			_barrier_body = StaticBody3D.new()
			_barrier_col = CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(1.1, 6.4, 2.8)
			_barrier_col.shape = bx
			_barrier_col.position = Vector3(0.0, 3.2, 0.0)
			_barrier_col.disabled = is_opened
			_barrier_body.add_child(_barrier_col)
			add_child(_barrier_body)

			_visual_mesh = MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.55, 6.2, 2.2)
			_visual_mesh.mesh = bm
			_visual_mesh.position = Vector3(0.0, 3.1, 0.0)
			var gmat := StandardMaterial3D.new()
			gmat.albedo_color = Color(0.10, 0.06, 0.18, 0.88)
			gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gmat.emission_enabled = true
			gmat.emission = Color(0.46, 0.22, 0.68)
			gmat.emission_energy_multiplier = 1.45
			_visual_mesh.material_override = gmat
			_visual_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_visual_mesh.visible = not is_opened
			add_child(_visual_mesh)

		# Glowing golden-violet silk-knot clasp positioned on the unlockable side
		var knot_offset := Vector3(0.75 * float(signi(unlock_from_side)) if absi(unlock_from_side) == 1 else 0.0, 2.2 if shortcut_kind == "gate" else 1.2, 0.25)
		_knot_mesh = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.36
		tm.outer_radius = 0.50
		_knot_mesh.mesh = tm
		_knot_mesh.position = knot_offset
		_knot_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_knot_mat = StandardMaterial3D.new()
		_knot_mat.albedo_color = Color(1.0, 0.90, 0.56)
		_knot_mat.emission_enabled = true
		_knot_mat.emission = Color(1.0, 0.86, 0.44)
		_knot_mat.emission_energy_multiplier = 2.4
		_knot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_knot_mesh.material_override = _knot_mat
		_knot_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_knot_mesh.visible = not is_opened
		add_child(_knot_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.88, 0.52)
		_light.light_energy = 1.0 if not is_opened else 0.0
		_light.omni_range = 6.5
		_light.light_cull_mask = 1
		_light.position = knot_offset + Vector3(0.0, 0.0, 0.4)
		add_child(_light)

		_area = Area3D.new()
		var acs := CollisionShape3D.new()
		var asp := SphereShape3D.new()
		asp.radius = 2.85
		acs.shape = asp
		acs.position = Vector3(0.0, 1.8, 0.0)
		_area.add_child(acs)
		_area.body_entered.connect(_on_body_entered)
		_area.body_exited.connect(_on_body_exited)
		add_child(_area)

		if is_opened and linked_bridge != null and is_instance_valid(linked_bridge):
			linked_bridge.reveal_permanently()

	func _is_player_on_valid_side(ppos: Vector3) -> bool:
		if unlock_from_side == 1:
			return ppos.x >= global_position.x + 0.15
		if unlock_from_side == -1:
			return ppos.x <= global_position.x - 0.15
		if unlock_from_side == 2:
			return ppos.y >= global_position.y - 0.2
		return true

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 1.8, 0.0)

	func is_thread_target_available() -> bool:
		if is_opened or not is_visible_in_tree():
			return false
		if ForestWind.lumi_active:
			return _is_player_on_valid_side(ForestWind.lumi_pos)
		return false

	func on_spirit_thread_activate(hand_pos: Vector3) -> void:
		_try_open(hand_pos)

	func on_light_burst_hit(from_pos: Vector3 = Vector3.ZERO) -> void:
		var check_pos := from_pos if from_pos != Vector3.ZERO else (ForestWind.lumi_pos if ForestWind.lumi_active else global_position)
		_try_open(check_pos)

	func on_resonance_pulse_hit(from_pos: Vector3 = Vector3.ZERO) -> void:
		var check_pos := from_pos if from_pos != Vector3.ZERO else (ForestWind.lumi_pos if ForestWind.lumi_active else global_position)
		_try_open(check_pos)

	func _try_open(actor_pos: Vector3) -> void:
		if is_opened:
			return
		if not _is_player_on_valid_side(actor_pos):
			AudioManager.play_sfx("flower_chime", -7.0, 0.62)
			GameState.lore_whisper.emit("این گرهِ ابریشمی قفل است و تنها از سوی دیگر هزارتو گشوده می‌شود.")
			return
		is_opened = true
		if _barrier_col != null:
			_barrier_col.disabled = true
		if _visual_mesh != null:
			_visual_mesh.visible = false
		if _knot_mesh != null:
			_knot_mesh.visible = false
		if _light != null:
			_light.light_energy = 0.0
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
			_player_ref.call("set_custom_interact_prompt", "")
		if linked_bridge != null and is_instance_valid(linked_bridge):
			linked_bridge.reveal_permanently()
		AudioManager.play_sfx("unlock", -2.5, 1.14)
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 2.0, 0.0), 5.2)
		CombatVFX.spawn_purification_butterfly(global_position + Vector3(0.0, 2.2, 0.0), true, 12.0)
		GameState.mark_puzzle_solved(shortcut_id, "میان‌بُر ابریشم سیاه")
		var msg := open_whisper_fa if not open_whisper_fa.is_empty() else "گرهِ ابریشم سیاه گشوده شد! میان‌بُری دائمی میان مسیرهای هزارتو باز شد."
		GameState.lore_whisper.emit(msg)

	func _on_body_entered(b: Node3D) -> void:
		if is_opened or not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			if _is_player_on_valid_side(b.global_position):
				b.call("set_custom_interact_prompt", "لمس «تعامل» برای گشودن میان‌بُر ابریشمی" if touch else "کلید [E] برای بریدن گره و گشودن میان‌بُر")
			else:
				b.call("set_custom_interact_prompt", "این میان‌بُر تنها از سوی دیگر گشوده می‌شود")

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func _process(delta: float) -> void:
		if is_opened:
			return
		_time += delta
		if _knot_mesh != null:
			_knot_mesh.rotation.y += delta * 1.6
		if _player_near and _player_ref != null and is_instance_valid(_player_ref):
			if Input.is_action_just_pressed("interact"):
				_try_open(_player_ref.global_position)


# ==============================================================================
# REGION 10 CLASSES — MINI-BOSS 03: THE KNIGHT OF BLACK THREADS
# ==============================================================================

class Ch2KnightAnchorPoint extends Node3D:
	## One of the 3 corrupted silk anchor points controlling The Knight of Black Threads.
	## Each anchor is exposed & destroyed through a distinct traversal/combat mechanic:
	## - "thread":     Spirit Thread (F) pull/swing up to the canopy spool
	## - "reflection": Silver Reflection (L) deflected projectile shatters its dark barrier
	## - "memory":     Memory Vision (V) unveils its golden weak-point core
	signal anchor_destroyed(anchor_index: int, anchor_node: Node3D)

	var anchor_index: int = 0
	var anchor_kind: String = "thread" # "thread", "reflection", "memory"
	var anchor_hp: float = 55.0
	var is_destroyed: bool = false
	var barrier_intact: bool = false

	var _core_mesh: MeshInstance3D
	var _core_mat: StandardMaterial3D
	var _shield_mesh: MeshInstance3D
	var _shield_mat: StandardMaterial3D
	var _ring_mesh: MeshInstance3D
	var _light: OmniLight3D
	var _label: Label3D
	var _time: float = 0.0
	var _hit_flash: float = 0.0

	func get_hit_center() -> Vector3:
		return global_position + Vector3(0.0, 0.55, 0.0)

	func get_hit_radius() -> float:
		return 1.45

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 0.55, 0.0)

	func is_thread_target_available() -> bool:
		if is_destroyed or not is_visible_in_tree():
			return false
		if anchor_kind == "memory" and not GameState.is_memory_vision_active():
			return false
		if anchor_kind == "reflection" and barrier_intact:
			return false
		return true

	func is_reflection_target_available() -> bool:
		return not is_destroyed and anchor_kind == "reflection" and is_visible_in_tree()

	func _ready() -> void:
		add_to_group("enemies")
		add_to_group("boss_targets")
		add_to_group("spirit_thread_targets")
		if anchor_kind == "reflection":
			barrier_intact = true
			add_to_group("reflection_crystals")

		_core_mesh = MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.92, 1.55, 0.92)
		_core_mesh.mesh = pr
		_core_mesh.position = Vector3(0.0, 0.55, 0.0)
		_core_mat = StandardMaterial3D.new()
		_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_core_mat.emission_enabled = true
		match anchor_kind:
			"thread":
				_core_mat.albedo_color = Color(1.0, 0.88, 0.52, 0.95)
				_core_mat.emission = Color(1.0, 0.84, 0.42)
			"reflection":
				_core_mat.albedo_color = Color(0.76, 0.92, 1.0, 0.95)
				_core_mat.emission = Color(0.68, 0.88, 1.0)
			"memory":
				_core_mat.albedo_color = Color(0.42, 0.20, 0.62, 0.25)
				_core_mat.emission = Color(0.66, 0.34, 0.94)
		_core_mat.emission_energy_multiplier = 2.4
		_core_mesh.material_override = _core_mat
		_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_core_mesh)

		_ring_mesh = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.72
		tm.outer_radius = 0.84
		_ring_mesh.mesh = tm
		_ring_mesh.position = Vector3(0.0, 0.55, 0.0)
		_ring_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ring_mesh.material_override = _core_mat
		_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring_mesh)

		if anchor_kind == "reflection":
			_shield_mesh = MeshInstance3D.new()
			var ssp := SphereMesh.new()
			ssp.radius = 1.18
			ssp.height = 2.36
			_shield_mesh.mesh = ssp
			_shield_mesh.position = Vector3(0.0, 0.55, 0.0)
			_shield_mat = StandardMaterial3D.new()
			_shield_mat.albedo_color = Color(0.14, 0.08, 0.28, 0.62)
			_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_shield_mat.emission_enabled = true
			_shield_mat.emission = Color(0.56, 0.28, 0.92)
			_shield_mat.emission_energy_multiplier = 1.65
			_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_shield_mesh.material_override = _shield_mat
			_shield_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_shield_mesh)

		_light = OmniLight3D.new()
		_light.light_color = _core_mat.emission
		_light.light_energy = 1.25
		_light.omni_range = 7.2
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 0.65, 0.45)
		add_child(_light)

		_label = Label3D.new()
		match anchor_kind:
			"thread":
				_label.text = "لنگر تار (رشته‌ی روح F)"
			"reflection":
				_label.text = "لنگر سپر (بازتاب نقره‌ای L)"
			"memory":
				_label.text = "لنگر نهان (دیدِ خاطره V)"
		_label.position = Vector3(0.0, 1.95, 0.1)
		_label.font_size = 22
		_label.pixel_size = 0.0082
		_label.modulate = Color(1.0, 0.94, 0.78, 0.92)
		_label.outline_modulate = Color(0.05, 0.04, 0.12, 0.85)
		_label.outline_size = 5
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		if is_destroyed:
			return
		if anchor_kind == "thread":
			take_combat_damage(anchor_hp + 10.0, global_position, Vector3.ZERO, "spirit_thread")
		elif anchor_kind == "memory" and GameState.is_memory_vision_active():
			take_combat_damage(anchor_hp + 10.0, global_position, Vector3.ZERO, "spirit_thread")
		elif anchor_kind == "reflection" and not barrier_intact:
			take_combat_damage(anchor_hp + 10.0, global_position, Vector3.ZERO, "spirit_thread")

	func on_silver_reflection_hit(_amount: float = 95.0, _hit_pos: Vector3 = Vector3.ZERO, _knockback: Vector3 = Vector3.ZERO) -> void:
		if is_destroyed:
			return
		if anchor_kind == "reflection":
			barrier_intact = false
			if _shield_mesh != null:
				_shield_mesh.visible = false
			CombatVFX.spawn_silver_reflection_burst(global_position + Vector3(0.0, 0.55, 0.0))
			_shatter()
			return
		take_combat_damage(anchor_hp + 5.0, global_position, Vector3.ZERO, "silver_reflection")

	func on_light_burst_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		if is_destroyed:
			return
		if anchor_kind == "reflection" and barrier_intact:
			barrier_intact = false
			if _shield_mesh != null:
				_shield_mesh.visible = false
			GameState.lore_whisper.emit("سپرِ تاریک لنگرِ دوم با نور روحانی ترک خورد! اکنون می‌توانی آن را درهم بشکنی.")
			take_combat_damage(24.0, global_position, Vector3.ZERO, "light_burst")
			return
		take_combat_damage(30.0, global_position, Vector3.ZERO, "light_burst")

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		on_light_burst_hit(_from_pos)

	func take_combat_damage(amount: float, _hit_pos: Vector3, _knockback: Vector3, source: String) -> void:
		if is_destroyed:
			return
		if anchor_kind == "memory" and not GameState.is_memory_vision_active():
			AudioManager.play_sfx("flower_chime", -7.5, 0.65)
			GameState.lore_whisper.emit("این لنگر در سایه پنهان است! با دیدِ خاطره (V) هسته‌ی طلایی آن را آشکار کن.")
			return
		if anchor_kind == "reflection" and barrier_intact and source != "silver_reflection":
			AudioManager.play_sfx("flower_chime", -7.0, 0.72)
			GameState.lore_whisper.emit("سپرِ ابریشم سیاه ضربه را دفع کرد! موج شمشیر شوالیه را با بازتاب نقره‌ای (L) به سوی لنگر برگردان.")
			return
		anchor_hp -= amount
		_hit_flash = 1.0
		AudioManager.play_combat_sfx_3d("enemy_dark_hit", global_position, AudioManager.BUS_BOSS_COMBAT, -4.5, 1.18, 0.04)
		if anchor_hp <= 0.0:
			_shatter()

	func _shatter() -> void:
		if is_destroyed:
			return
		is_destroyed = true
		remove_from_group("enemies")
		remove_from_group("boss_targets")
		remove_from_group("spirit_thread_targets")
		remove_from_group("reflection_crystals")
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 0.55, 0.0), 4.8)
		CombatVFX.spawn_purification_butterfly(global_position + Vector3(0.0, 0.75, 0.0), true, 14.0)
		AudioManager.play_combat_sfx_3d("thread_crystal_release", global_position, AudioManager.BUS_BOSS_COMBAT, -2.0, 0.94, 0.03)
		visible = false
		anchor_destroyed.emit(anchor_index, self)

	func _process(delta: float) -> void:
		if is_destroyed:
			return
		_time += delta
		_hit_flash = maxf(0.0, _hit_flash - delta * 3.6)
		if _core_mesh != null:
			_core_mesh.rotation.y += delta * 1.5
			_core_mesh.position.y = 0.55 + sin(_time * 2.8 + float(anchor_index)) * 0.14
		if _ring_mesh != null:
			_ring_mesh.rotation.z += delta * 1.4
		if anchor_kind == "memory" and _core_mat != null:
			var mv := GameState.is_memory_vision_active()
			_core_mat.albedo_color = Color(1.0, 0.90, 0.48, 0.96) if mv else Color(0.32, 0.16, 0.52, 0.24)
			_core_mat.emission = Color(1.0, 0.86, 0.42) if mv else Color(0.45, 0.22, 0.68)
			_core_mat.emission_energy_multiplier = (3.0 if mv else 0.75) + _hit_flash * 2.2
			if _light != null:
				_light.light_color = _core_mat.emission
				_light.light_energy = 1.65 if mv else 0.35
		elif _core_mat != null:
			_core_mat.emission_energy_multiplier = 2.4 + _hit_flash * 2.5 + sin(_time * 4.2) * 0.30


class Ch2KnightOfBlackThreadsBoss extends ShadowEnemyBase:
	## MINI-BOSS 03: THE KNIGHT OF BLACK THREADS («شوالیه‌ی تارهای سیاه»)
	## Tall armored spirit knight puppeted by dozens of corrupted black silk strings.
	## Attacks: fast sword combo, defensive counter, heavy ground slam, aerial strike, corrupted dash.
	## Must expose & destroy 3 corrupted anchor points (Spirit Thread, Silver Reflection, Memory Vision).
	## After purification: kneels respectfully and triggers Persian dialogue + Broken Silver Seal + Memory 06.
	signal purification_requested(knight_node: Node3D)

	const BOSS_ID := "knight_of_black_threads"
	const BOSS_NAME_FA := "شوالیه‌ی تارهای سیاه"

	var anchor_configs: Array = []
	var exit_bridge: Ch2Mechanics.Ch2ThreadBridge = null

	var _activated: bool = false
	var _is_kneeling: bool = false
	var _phase: int = 1
	var _anchors_remaining: int = 3
	var _anchors: Array[Ch2KnightAnchorPoint] = []
	var _puppet_strings: Array[MeshInstance3D] = []

	# Attack state machine
	var _atk_state: String = "idle" # "idle", "windup", "active", "recover", "counter_stance"
	var _atk_name: String = "fast_combo"
	var _atk_timer: float = 1.8
	var _atk_step: int = 0
	var _atk_idx: int = 0
	var _stun_timer: float = 0.0
	var _counter_triggered: bool = false
	var _dash_dir: float = -1.0
	var _dive_target_x: float = 0.0

	# Visual rig parts
	var _body_root: Node3D
	var _torso_pivot: Node3D
	var _sword_pivot: Node3D
	var _armor_mat: StandardMaterial3D
	var _obsidian_mat: StandardMaterial3D
	var _glow_mat: StandardMaterial3D
	var _telegraph_ring: MeshInstance3D
	var _telegraph_mat: StandardMaterial3D
	var _dive_beam: MeshInstance3D
	var _dive_beam_mat: StandardMaterial3D
	var _boss_light: OmniLight3D

	func _ready() -> void:
		add_to_group("enemies")
		add_to_group("boss_targets")
		max_hp = 780.0
		hp = max_hp
		damage_resistance = 0.65 # Protected by the 3 corrupted black-thread anchor points!
		detect_radius = 22.0
		patrol_range = 24.0
		_init_individuality([Personality.AGGRESSIVE])
		_build_knight_rig()

		if GameState.is_miniboss_defeated(BOSS_ID):
			is_purifying = true
			_anchors_remaining = 0
			set_kneeling_pose(true)
			_hide_all_puppet_strings()
			if exit_bridge != null and is_instance_valid(exit_bridge):
				exit_bridge.reveal_permanently()
			set_process(false)
			return

		_spawn_anchor_points()

	func _build_knight_rig() -> void:
		_body_root = Node3D.new()
		add_child(_body_root)

		_torso_pivot = Node3D.new()
		_body_root.add_child(_torso_pivot)

		_armor_mat = StandardMaterial3D.new()
		_armor_mat.albedo_color = Color(0.84, 0.86, 0.94)
		_armor_mat.metallic = 0.42
		_armor_mat.roughness = 0.30
		_armor_mat.emission_enabled = true
		_armor_mat.emission = Color(0.32, 0.36, 0.56)
		_armor_mat.emission_energy_multiplier = 0.35

		_obsidian_mat = StandardMaterial3D.new()
		_obsidian_mat.albedo_color = Color(0.08, 0.06, 0.14)
		_obsidian_mat.roughness = 0.48
		_obsidian_mat.emission_enabled = true
		_obsidian_mat.emission = Color(0.28, 0.14, 0.44)
		_obsidian_mat.emission_energy_multiplier = 0.45

		_glow_mat = StandardMaterial3D.new()
		_glow_mat.albedo_color = Color(0.86, 0.44, 1.0)
		_glow_mat.emission_enabled = true
		_glow_mat.emission = Color(0.82, 0.34, 0.98)
		_glow_mat.emission_energy_multiplier = 2.8
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Tall armored legs & greaves
		for side in [-0.32, 0.32]:
			var leg := MeshInstance3D.new()
			var lcy := CylinderMesh.new()
			lcy.top_radius = 0.19
			lcy.bottom_radius = 0.16
			lcy.height = 1.45
			leg.mesh = lcy
			leg.position = Vector3(side, 0.72, 0.0)
			leg.material_override = _armor_mat
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body_root.add_child(leg)

		# Broad armored breastplate & tattered obsidian war-cloak
		var torso := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(1.15, 1.48, 0.68)
		torso.mesh = tbm
		torso.position = Vector3(0.0, 2.05, 0.0)
		torso.material_override = _armor_mat
		torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torso_pivot.add_child(torso)

		var cloak := MeshInstance3D.new()
		var ccy := CylinderMesh.new()
		ccy.top_radius = 0.56
		ccy.bottom_radius = 1.12
		ccy.height = 2.55
		cloak.mesh = ccy
		cloak.position = Vector3(-0.22, 1.42, -0.32)
		cloak.material_override = _obsidian_mat
		cloak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torso_pivot.add_child(cloak)

		# Sculpted knight pauldrons
		for side in [-1.0, 1.0]:
			var pld := MeshInstance3D.new()
			var psp := SphereMesh.new()
			psp.radius = 0.44
			psp.height = 0.74
			pld.mesh = psp
			pld.position = Vector3(side * 0.78, 2.66, 0.0)
			pld.material_override = _armor_mat
			pld.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_torso_pivot.add_child(pld)

		# Tall crested knight helm + glowing visor slit
		var helm := MeshInstance3D.new()
		var hsp := SphereMesh.new()
		hsp.radius = 0.36
		hsp.height = 0.82
		helm.mesh = hsp
		helm.position = Vector3(0.0, 3.16, 0.0)
		helm.material_override = _armor_mat
		helm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torso_pivot.add_child(helm)

		var crest := MeshInstance3D.new()
		var cpr := PrismMesh.new()
		cpr.size = Vector3(0.24, 0.72, 0.68)
		crest.mesh = cpr
		crest.position = Vector3(0.0, 3.68, -0.04)
		crest.material_override = _obsidian_mat
		crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torso_pivot.add_child(crest)

		var visor := MeshInstance3D.new()
		var vbm := BoxMesh.new()
		vbm.size = Vector3(0.46, 0.10, 0.22)
		visor.mesh = vbm
		visor.position = Vector3(0.0, 3.16, 0.28)
		visor.material_override = _glow_mat
		visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torso_pivot.add_child(visor)

		# Greatsword arm pivot
		_sword_pivot = Node3D.new()
		_sword_pivot.position = Vector3(0.86, 2.25, 0.18)
		_torso_pivot.add_child(_sword_pivot)

		var blade := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(0.18, 2.85, 0.06)
		blade.mesh = bbm
		blade.position = Vector3(0.0, 1.35, 0.0)
		blade.material_override = _glow_mat
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sword_pivot.add_child(blade)

		var guard := MeshInstance3D.new()
		var gbm := BoxMesh.new()
		gbm.size = Vector3(0.82, 0.12, 0.14)
		guard.mesh = gbm
		guard.position = Vector3(0.0, -0.05, 0.0)
		guard.material_override = _armor_mat
		guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sword_pivot.add_child(guard)

		# 18 visible corrupted black-violet silk puppet strings rising from the Knight into the canopy
		var s_mat := StandardMaterial3D.new()
		s_mat.albedo_color = Color(0.14, 0.08, 0.24, 0.84)
		s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s_mat.emission_enabled = true
		s_mat.emission = Color(0.56, 0.24, 0.88)
		s_mat.emission_energy_multiplier = 1.55
		s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for si in range(18):
			var st := MeshInstance3D.new()
			var scy := CylinderMesh.new()
			scy.top_radius = 0.016
			scy.bottom_radius = 0.012
			scy.height = 14.0
			scy.radial_segments = 4
			st.mesh = scy
			var ox := (float(si % 6) - 2.5) * 0.42
			var tilt := (float(si % 6) - 2.5) * 0.09
			st.position = Vector3(ox, 9.2, -0.15 - float(si / 6) * 0.18)
			st.rotation.z = tilt
			st.material_override = s_mat
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body_root.add_child(st)
			_puppet_strings.append(st)

		# Telegraph ring for attacks & defensive counter
		_telegraph_ring = MeshInstance3D.new()
		var ttm := TorusMesh.new()
		ttm.inner_radius = 1.45
		ttm.outer_radius = 1.66
		_telegraph_ring.mesh = ttm
		_telegraph_ring.position = Vector3(0.0, 1.85, 0.1)
		_telegraph_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_telegraph_mat = StandardMaterial3D.new()
		_telegraph_mat.albedo_color = Color(0.96, 0.34, 0.56, 0.0)
		_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_telegraph_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_telegraph_mat.emission_enabled = true
		_telegraph_mat.emission = Color(0.96, 0.34, 0.56)
		_telegraph_mat.emission_energy_multiplier = 3.0
		_telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_telegraph_ring.material_override = _telegraph_mat
		_telegraph_ring.visible = false
		add_child(_telegraph_ring)

		# Vertical dive telegraph beam for Aerial Strike
		_dive_beam = MeshInstance3D.new()
		var dqm := QuadMesh.new()
		dqm.size = Vector2(2.2, 12.0)
		_dive_beam.mesh = dqm
		_dive_beam.position = Vector3(0.0, -4.2, 0.12)
		_dive_beam_mat = StandardMaterial3D.new()
		_dive_beam_mat.albedo_color = Color(0.94, 0.36, 0.66, 0.0)
		_dive_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dive_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_dive_beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_dive_beam_mat.emission_enabled = true
		_dive_beam_mat.emission = Color(0.94, 0.36, 0.66)
		_dive_beam_mat.emission_energy_multiplier = 2.4
		_dive_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dive_beam.material_override = _dive_beam_mat
		_dive_beam.visible = false
		add_child(_dive_beam)

		_boss_light = OmniLight3D.new()
		_boss_light.light_color = Color(0.76, 0.44, 1.0)
		_boss_light.light_energy = 1.45
		_boss_light.omni_range = 12.0
		_boss_light.light_cull_mask = 1
		_boss_light.position = Vector3(0.0, 2.2, 0.9)
		add_child(_boss_light)

	func _spawn_anchor_points() -> void:
		for i in range(anchor_configs.size()):
			var cfg: Dictionary = anchor_configs[i]
			var ap := Ch2KnightAnchorPoint.new()
			ap.name = "KnightAnchor_%d" % (i + 1)
			ap.anchor_index = i
			ap.anchor_kind = str(cfg.get("kind", "thread"))
			ap.position = cfg.get("pos", Vector3.ZERO)
			ap.visible = false
			ap.anchor_destroyed.connect(_on_anchor_destroyed)
			get_parent().call_deferred("add_child", ap)
			_anchors.append(ap)

	func _hide_all_puppet_strings() -> void:
		for st in _puppet_strings:
			if is_instance_valid(st):
				st.visible = false

	func set_kneeling_pose(kneel: bool) -> void:
		_is_kneeling = kneel
		if _body_root != null:
			_body_root.position.y = -0.68 if kneel else 0.0
		if _torso_pivot != null:
			_torso_pivot.rotation_degrees = Vector3(14.0, 0.0, 0.0) if kneel else Vector3.ZERO
		if _sword_pivot != null:
			# Plant greatsword upright into the ground in noble salute
			_sword_pivot.rotation_degrees = Vector3(0.0, 0.0, 172.0) if kneel else Vector3(0.0, 0.0, -24.0)
		if kneel:
			_hide_all_puppet_strings()
			if _telegraph_ring != null:
				_telegraph_ring.visible = false
			if _dive_beam != null:
				_dive_beam.visible = false
			if _glow_mat != null:
				_glow_mat.albedo_color = Color(1.0, 0.94, 0.74)
				_glow_mat.emission = Color(1.0, 0.88, 0.56)
				_glow_mat.emission_energy_multiplier = 2.0
			if _boss_light != null:
				_boss_light.light_color = Color(1.0, 0.92, 0.68)
				_boss_light.light_energy = 1.6

	func get_hit_center() -> Vector3:
		return global_position + Vector3(0.0, 2.0, 0.0)

	func get_hit_radius() -> float:
		return 1.85

	func _on_anchor_destroyed(idx: int, _anchor_node: Node3D) -> void:
		if is_purifying:
			return
		_anchors_remaining = maxi(0, _anchors_remaining - 1)
		# Sever 6 puppet strings per destroyed anchor!
		var start_s := idx * 6
		for si in range(start_s, mini(start_s + 6, _puppet_strings.size())):
			if is_instance_valid(_puppet_strings[si]):
				_puppet_strings[si].visible = false

		_stun_timer = 2.4
		_atk_state = "idle"
		_atk_timer = 1.6
		if _dive_beam != null:
			_dive_beam.visible = false
		global_position.y = _origin.y

		# Reduce black-thread armor with each severed anchor
		damage_resistance = float(_anchors_remaining) * 0.22
		if _anchors_remaining == 2:
			_phase = 2
			GameState.lore_whisper.emit("لنگر نخست گسست! یک‌سوم تارهای سیاهِ شوالیه پاره شد — دو لنگر دیگر باقی است.")
		elif _anchors_remaining == 1:
			_phase = 3
			GameState.lore_whisper.emit("لنگر دوم درهم شکست! شوالیه به لرزه افتاد — آخرین لنگر را با دیدِ خاطره (V) نابود کن.")
		else:
			weak_point_exposed = true
			GameState.lore_whisper.emit("همه‌ی تارهای سیاه گسستند! اکنون با آخرین ضربه‌ی نور، شوالیه را رها کن!")

		hp = maxf(0.0, hp - 155.0)
		GameState.boss_health_changed.emit(hp, max_hp, _phase)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -3.5, 1.08, 0.03)
		if hp <= 0.0 or (_anchors_remaining == 0 and hp <= 140.0):
			_trigger_purification()

	func on_resonance_pulse_hit(from_pos: Vector3) -> void:
		if is_purifying:
			return
		_stun_timer = maxf(_stun_timer, 1.4)
		take_combat_damage(38.0, global_position, Vector3(signf(global_position.x - from_pos.x) * 2.0, 0.0, 0.0), "resonance_pulse")

	func on_silver_reflection_hit(amount: float, hit_pos: Vector3, knockback: Vector3) -> void:
		if is_purifying:
			return
		_stun_timer = maxf(_stun_timer, 2.2)
		take_combat_damage(maxf(amount, 115.0), hit_pos, knockback, "silver_reflection")

	func take_combat_damage(amount: float, _hit_pos: Vector3, _knockback: Vector3, source: String) -> void:
		if is_purifying:
			return
		if not _activated:
			_activate_encounter()

		# Defensive Counter stance: striking him triggers an immediate counter-slash wave!
		if _atk_state == "counter_stance" and not _counter_triggered and source != "silver_reflection":
			_counter_triggered = true
			_fire_counter_wave()
			GameState.lore_whisper.emit("شوالیه ضربه را دفع کرد و موجِ ضدحمله فرستاد! با بازتاب نقره‌ای (L) آن را بازگردان.")
			return

		var mv_bonus := 1.35 if GameState.is_memory_vision_active() else 1.0
		var eff := amount * (1.25 if source == "silver_reflection" else (1.0 - damage_resistance)) * mv_bonus
		# Until all 3 anchors are destroyed, HP stops at 15% so player must sever the controlling threads!
		var min_hp := max_hp * 0.15 if _anchors_remaining > 0 else 0.0
		hp = maxf(min_hp, hp - eff)
		GameState.boss_health_changed.emit(hp, max_hp, _phase)
		AudioManager.play_combat_sfx_3d("enemy_dark_hit", global_position, AudioManager.BUS_BOSS_COMBAT, -5.0, 0.90, 0.04)
		if hp <= 0.0 and _anchors_remaining <= 0:
			_trigger_purification()

	func _activate_encounter() -> void:
		_activated = true
		GameState.boss_encounter_started.emit(BOSS_NAME_FA, max_hp)
		AudioManager.set_danger_level(0.76)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.92, 0.02)
		GameState.lore_whisper.emit("«شوالیه‌ی تارهای سیاه» در بند صدها رشته‌ی فاسد برمی‌خیزد! سه لنگرِ کنترل‌کننده‌ی او را پیدا و نابود کن.")
		for ap in _anchors:
			if is_instance_valid(ap) and not ap.is_destroyed:
				ap.visible = true

	func _trigger_purification() -> void:
		if is_purifying:
			return
		is_purifying = true
		hp = 0.0
		global_position.y = _origin.y
		for ap in _anchors:
			if is_instance_valid(ap):
				ap.visible = false
		AudioManager.set_danger_level(0.0)
		AudioManager.play_combat_sfx_3d("boss_purify", global_position, AudioManager.BUS_BOSS_COMBAT, -2.0, 1.04, 0.02)
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 2.0, 0.0), 8.2)
		for i in range(14):
			CombatVFX.spawn_purification_butterfly(global_position + Vector3(randf_range(-2.6, 2.6), randf_range(0.8, 3.8), 0.0), i < 3, 1.0)
		set_kneeling_pose(true)
		GameState.record_enemy_purified()
		GameState.mark_miniboss_defeated(BOSS_ID)
		if exit_bridge != null and is_instance_valid(exit_bridge):
			exit_bridge.reveal_permanently()
		remove_from_group("enemies")
		remove_from_group("boss_targets")
		purification_requested.emit(self)

	func _fire_counter_wave() -> void:
		if _player_ref == null or not is_instance_valid(_player_ref):
			return
		var orig := global_position + Vector3(_dir * 1.1, 1.8, 0.0)
		var to_p := (_player_ref.global_position + Vector3(0.0, 0.5, 0.0) - orig).normalized()
		AudioManager.play_combat_sfx_3d("boss_wave", orig, AudioManager.BUS_BOSS_COMBAT, -4.0, 1.16, 0.03)
		CombatVFX.spawn_dark_projectile(orig, to_p * 9.2, 1, 0.64, 3.5, 0.0, 0.0, self)

	func _choose_next_attack() -> void:
		var cycle := ["fast_combo", "defensive_counter", "heavy_ground", "aerial_strike", "corrupted_dash"]
		_atk_name = cycle[_atk_idx % cycle.size()]
		_atk_idx += 1
		_atk_step = 0
		_counter_triggered = false
		if _player_ref != null and is_instance_valid(_player_ref):
			_dir = signf(_player_ref.global_position.x - global_position.x)
			if absf(_dir) < 0.1:
				_dir = -1.0
		_dash_dir = _dir

		if _atk_name == "defensive_counter":
			_atk_state = "counter_stance"
			_atk_timer = 1.65
			AudioManager.play_combat_sfx_3d("enemy_dark_cast", global_position, AudioManager.BUS_BOSS_COMBAT, -6.0, 0.88, 0.03)
		else:
			_atk_state = "windup"
			_atk_timer = 0.62 if _phase >= 2 else 0.78
			AudioManager.play_combat_sfx_3d("enemy_dark_cast", global_position, AudioManager.BUS_BOSS_COMBAT, -5.5, 1.02, 0.03)

	func _step_attack_logic(delta: float) -> void:
		_atk_timer -= delta
		match _atk_state:
			"windup":
				_telegraph_amount = clampf(1.0 - _atk_timer / 0.72, 0.0, 1.0)
				if _sword_pivot != null:
					_sword_pivot.rotation_degrees.z = lerpf(_sword_pivot.rotation_degrees.z, -110.0 * _dir, minf(1.0, delta * 9.0))
				if _atk_name == "aerial_strike":
					global_position.y = lerpf(global_position.y, _origin.y + 7.2, minf(1.0, delta * 6.0))
					if _player_ref != null and is_instance_valid(_player_ref):
						_dive_target_x = clampf(_player_ref.global_position.x, _origin.x - 18.0, _origin.x + 18.0)
						global_position.x = lerpf(global_position.x, _dive_target_x, minf(1.0, delta * 5.2))
					if _dive_beam != null and _dive_beam_mat != null:
						_dive_beam.visible = true
						_dive_beam_mat.albedo_color.a = _telegraph_amount * 0.65
				if _atk_timer <= 0.0:
					_atk_state = "active"
					_atk_step = 0
					_atk_timer = 0.95 if _atk_name == "fast_combo" else 0.62
					if _dive_beam != null:
						_dive_beam.visible = false
					_execute_active_burst()
			"counter_stance":
				_telegraph_amount = 0.85
				if _sword_pivot != null:
					_sword_pivot.rotation_degrees.z = 12.0 * _dir
				if _atk_timer <= 0.0:
					if not _counter_triggered:
						_fire_counter_wave()
					_atk_state = "recover"
					_atk_timer = 0.85
			"active":
				_telegraph_amount = maxf(0.0, _telegraph_amount - delta * 3.5)
				match _atk_name:
					"fast_combo":
						var slash_phase := int((0.95 - _atk_timer) / 0.30)
						if slash_phase > _atk_step and slash_phase <= 2:
							_atk_step = slash_phase
							_execute_combo_slash(slash_phase)
						global_position.x = clampf(global_position.x + _dir * 6.5 * delta, _origin.x - 20.0, _origin.x + 20.0)
					"aerial_strike":
						global_position.y = move_toward(global_position.y, _origin.y, delta * 26.0)
						if global_position.y <= _origin.y + 0.08 and _atk_step == 0:
							_atk_step = 1
							_spawn_ground_shockwaves()
					"corrupted_dash":
						global_position.x = clampf(global_position.x + _dash_dir * 16.5 * delta, _origin.x - 20.0, _origin.x + 20.0)
						if _player_ref != null and global_position.distance_to(_player_ref.global_position) < 1.85 and _atk_step == 0:
							_atk_step = 1
							if _player_ref.has_method("take_damage"):
								_player_ref.call("take_damage", 1, global_position)
				if _atk_timer <= 0.0:
					global_position.y = _origin.y
					_atk_state = "recover"
					_atk_timer = 0.95 if _phase >= 2 else 1.25
			"recover":
				_telegraph_amount = 0.0
				if _sword_pivot != null:
					_sword_pivot.rotation_degrees.z = lerpf(_sword_pivot.rotation_degrees.z, -24.0 * _dir, minf(1.0, delta * 6.0))
				if _atk_timer <= 0.0:
					_atk_state = "idle"
					_atk_timer = 0.85 if _phase >= 2 else 1.25

	func _execute_active_burst() -> void:
		match _atk_name:
			"fast_combo":
				_execute_combo_slash(0)
			"heavy_ground":
				_spawn_ground_shockwaves()
			"corrupted_dash":
				AudioManager.play_combat_sfx_3d("thread_silk_stretch", global_position, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.88, 0.03)
				var orig := global_position + Vector3(0.0, 1.8, 0.0)
				CombatVFX.spawn_dark_projectile(orig, Vector3(_dash_dir * 8.4, 0.0, 0.0), 1, 0.58, 3.2, 0.0, 0.0, self)
			"aerial_strike":
				AudioManager.play_combat_sfx_3d("boss_wave", global_position, AudioManager.BUS_BOSS_COMBAT, -4.0, 0.92, 0.03)

	func _execute_combo_slash(step_idx: int) -> void:
		AudioManager.play_combat_sfx_3d("boss_wave", global_position, AudioManager.BUS_BOSS_COMBAT, -5.0, 1.12 + float(step_idx) * 0.08, 0.03)
		if _sword_pivot != null:
			_sword_pivot.rotation_degrees.z = (75.0 if step_idx % 2 == 0 else -85.0) * _dir
		var strike_pos := global_position + Vector3(_dir * 1.9, 1.4, 0.0)
		CombatVFX.spawn_dark_ink_burst(strike_pos, 1.05)
		if _player_ref != null and _player_ref.global_position.distance_to(strike_pos) < 2.25:
			if _player_ref.has_method("take_damage"):
				_player_ref.call("take_damage", 1, global_position)
		if step_idx == 2:
			# Final hit of the 3-hit combo releases a reflectable dark crescent wave!
			CombatVFX.spawn_dark_projectile(strike_pos, Vector3(_dir * 8.6, 0.0, 0.0), 1, 0.60, 3.2, 0.0, 0.0, self)

	func _spawn_ground_shockwaves() -> void:
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -4.0, 0.82, 0.03)
		CombatVFX.spawn_dark_ink_burst(global_position + Vector3(0.0, 0.5, 0.0), 1.65)
		var spd := 8.8 if _phase >= 2 else 7.4
		CombatVFX.spawn_dark_projectile(global_position + Vector3(1.2, 0.75, 0.0), Vector3(spd, 0.0, 0.0), 1, 0.62, 3.0, 0.0, 0.0, self)
		CombatVFX.spawn_dark_projectile(global_position + Vector3(-1.2, 0.75, 0.0), Vector3(-spd, 0.0, 0.0), 1, 0.62, 3.0, 0.0, 0.0, self)
		if _player_ref != null and global_position.distance_to(_player_ref.global_position) < 2.8:
			if _player_ref.has_method("take_damage"):
				_player_ref.call("take_damage", 1, global_position)

	func _process(delta: float) -> void:
		if is_purifying or _is_kneeling:
			return
		_time += delta
		if _player_ref == null or not is_instance_valid(_player_ref):
			var players := get_tree().get_nodes_in_group("player")
			if players.size() > 0:
				_player_ref = players[0] as Node3D
		if _player_ref == null:
			return

		var dist := global_position.distance_to(_player_ref.global_position)
		if not _activated and absf(_player_ref.global_position.x - _origin.x) < 20.0 and dist < 24.0:
			_activate_encounter()

		if _body_root != null:
			_body_root.scale.x = lerpf(_body_root.scale.x, _dir, minf(1.0, delta * 8.0))
			if _atk_state == "idle":
				_body_root.position.y = sin(_time * 2.2) * 0.08

		if _telegraph_ring != null and _telegraph_mat != null:
			_telegraph_ring.visible = _telegraph_amount > 0.05
			if _telegraph_ring.visible:
				_telegraph_ring.scale = Vector3.ONE * lerpf(0.75, 1.38, _telegraph_amount)
				var is_counter := _atk_state == "counter_stance"
				var col := Color(0.76, 0.88, 1.0) if is_counter else Color(0.96, 0.34, 0.56)
				_telegraph_mat.emission = col
				_telegraph_mat.albedo_color = Color(col.r, col.g, col.b, _telegraph_amount * 0.82)

		_update_memory_weak_point(delta)

		if not _activated:
			return
		if _stun_timer > 0.0:
			_stun_timer -= delta
			return

		if _atk_state == "idle":
			var dx := _player_ref.global_position.x - global_position.x
			if absf(dx) > 0.4:
				_dir = signf(dx)
			global_position.x = clampf(global_position.x + _dir * (3.6 if _phase >= 2 else 2.6) * delta, _origin.x - 19.0, _origin.x + 19.0)
			_atk_timer -= delta
			if _atk_timer <= 0.0:
				_choose_next_attack()
		else:
			_step_attack_logic(delta)
