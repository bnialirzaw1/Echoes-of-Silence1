class_name Ch2Region1112
extends RefCounted
## Sections 22 & 23 dedicated environmental memories, relics, and palace architecture for Chapter 02:
## - Region 11 ("The Queen's Memories" — «خاطراتِ ملکه»):
##   * Peaceful, deeply melancholic transition area before the final confrontation
##   * 5 interactive environmental memory tableaux revealing Arachna's tragic history:
##     (1) Protecting wandering forest souls -> (2) Living peacefully with her little daughter ->
##     (3) Losing her child -> (4) Collecting memories to remember her daughter's voice ->
##     (5) Grief turning into obsession, imprisoning every passing soul
##   * Abandoned miniature crown made from silver flowers unlocking Memory Fragment 07
##     and triggering Lumi's quiet Persian whisper: «شاید اونم فقط دلش برای یکی تنگ شده...»
##   * Serene Final Resting Sanctuary canopy before Region 12
## - Region 12 ("The Palace of Silver Threads" — «کاخِ تارهای نقره‌ای»):
##   * Spectacular palace suspended above an endless moonlit abyss
##   * Enormous silk threads, ancient white roots, crystal structures, reflective water surfaces
##   * Swarms of imprisoned memories floating inside transparent suspended cocoons
##   * Tremble-reactive architecture synchronized with Arachna's awakening cinematic


# ==============================================================================
# REGION 11 FACTORY HELPERS — THE QUEEN'S MEMORIES
# ==============================================================================

static func create_queens_memory_tableau(
	pos: Vector3,
	tableau_id: String,
	title_fa: String,
	whisper_lines: PackedStringArray,
	kind: String = "protector"
) -> Ch2QueenMemoryTableau:
	var tb := Ch2QueenMemoryTableau.new()
	tb.name = "QueenMemory_" + tableau_id
	tb.position = pos
	tb.tableau_id = tableau_id
	tb.title_fa = title_fa
	tb.whisper_lines = whisper_lines
	tb.kind = kind
	return tb


static func create_silver_flower_crown_shrine(pos: Vector3) -> Ch2SilverFlowerCrownShrine:
	var sh := Ch2SilverFlowerCrownShrine.new()
	sh.name = "SilverFlowerCrownShrine"
	sh.position = pos
	return sh


static func create_final_resting_canopy(pos: Vector3) -> Node3D:
	## Serene silver-and-gold resting canopy framing the final sanctuary before Arachna's Palace.
	var root := Node3D.new()
	root.name = "FinalRestingSanctuaryCanopy"
	root.position = pos

	var marble_mat := StandardMaterial3D.new()
	marble_mat.albedo_color = Color(0.84, 0.87, 0.94)
	marble_mat.roughness = 0.88
	marble_mat.metallic = 0.0
	marble_mat.metallic_specular = 0.08
	marble_mat.emission_enabled = true
	marble_mat.emission = Color(0.45, 0.56, 0.78)
	marble_mat.emission_energy_multiplier = 0.28

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.90, 0.62)
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.84, 0.48)
	gold_mat.emission_energy_multiplier = 1.9
	gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Twin slender silver-marble sanctuary columns
	for side in [-1.0, 1.0]:
		var col := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.24
		cy.bottom_radius = 0.34
		cy.height = 6.2
		cy.radial_segments = 10
		col.mesh = cy
		col.position = Vector3(side * 3.4, 3.1, -1.2)
		col.material_override = marble_mat
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(col)

		# Hanging warm golden lantern orb beside each column
		var orb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.28
		sp.height = 0.56
		orb.mesh = sp
		orb.position = Vector3(side * 2.75, 4.6, -0.95)
		orb.material_override = gold_mat
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(orb)

	# Delicate crescent arch crowning the resting sanctuary
	var arch := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.25
	tm.outer_radius = 3.48
	tm.rings = 32
	arch.mesh = tm
	arch.position = Vector3(0.0, 5.8, -1.2)
	arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arch.material_override = marble_mat
	arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(arch)

	var crest := MeshInstance3D.new()
	var ctm := TorusMesh.new()
	ctm.inner_radius = 0.82
	ctm.outer_radius = 0.94
	crest.mesh = ctm
	crest.position = Vector3(0.0, 6.9, -1.1)
	crest.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	crest.material_override = gold_mat
	crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(crest)

	return root


# ==============================================================================
# REGION 12 FACTORY HELPERS — THE PALACE OF SILVER THREADS
# ==============================================================================

static func create_palace_of_silver_threads(start_x: float, end_x: float, floor_y: float) -> Ch2PalaceOfSilverThreads:
	var palace := Ch2PalaceOfSilverThreads.new()
	palace.name = "PalaceOfSilverThreads"
	palace.start_x = start_x
	palace.end_x = end_x
	palace.floor_y = floor_y
	return palace


static func create_familiar_golden_fragment(pos: Vector3) -> Ch2FamiliarGoldenFragment:
	var frag := Ch2FamiliarGoldenFragment.new()
	frag.name = "FamiliarGoldenMemoryFragment"
	frag.position = pos
	return frag


# ==============================================================================
# REGION 11 CLASSES — ENVIRONMENTAL MEMORIES & MINIATURE SILVER FLOWER CROWN
# ==============================================================================

class Ch2QueenMemoryTableau extends Area3D:
	## Peaceful, melancholic environmental memory sculpture revealing one chapter
	## of Arachna's tragic past. Gently whispers in Persian RTL when approached
	## and lets Lumi linger or press [E] to read all memory lines.
	var tableau_id: String = "mem_1"
	var title_fa: String = ""
	var whisper_lines: PackedStringArray = PackedStringArray()
	var kind: String = "protector" # "protector", "mother_daughter", "loss", "collecting_voices", "obsession"

	var _visual_root: Node3D
	var _light: OmniLight3D
	var _label: Label3D
	var _wisp_nodes: Array[Node3D] = []
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _auto_whispered: bool = false
	var _line_idx: int = 0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("resonance_crystals")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 4.6
		cs.shape = sp
		cs.position = Vector3(0.0, 1.8, 0.0)
		add_child(cs)

		_visual_root = Node3D.new()
		_visual_root.position = Vector3(0.0, 0.0, -1.35)
		add_child(_visual_root)

		var silver_mat := StandardMaterial3D.new()
		silver_mat.albedo_color = Color(0.84, 0.90, 1.0, 0.72)
		silver_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		silver_mat.emission_enabled = true
		silver_mat.emission = Color(0.72, 0.84, 1.0)
		silver_mat.emission_energy_multiplier = 1.65
		silver_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var warm_mat := StandardMaterial3D.new()
		warm_mat.albedo_color = Color(1.0, 0.92, 0.72, 0.84)
		warm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		warm_mat.emission_enabled = true
		warm_mat.emission = Color(1.0, 0.86, 0.56)
		warm_mat.emission_energy_multiplier = 2.15
		warm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var violet_mat := StandardMaterial3D.new()
		violet_mat.albedo_color = Color(0.42, 0.24, 0.68, 0.72)
		violet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		violet_mat.emission_enabled = true
		violet_mat.emission = Color(0.58, 0.34, 0.88)
		violet_mat.emission_energy_multiplier = 1.75
		violet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Subtle circular moonlit memory dais beneath each diorama
		var dais := MeshInstance3D.new()
		var dcy := CylinderMesh.new()
		dcy.top_radius = 2.2
		dcy.bottom_radius = 2.6
		dcy.height = 0.24
		dcy.radial_segments = 18
		dais.mesh = dcy
		dais.position = Vector3(0.0, 0.12, 0.0)
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color(0.20, 0.24, 0.36, 0.78)
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.emission_enabled = true
		dmat.emission = Color(0.36, 0.48, 0.72)
		dmat.emission_energy_multiplier = 0.45
		dais.material_override = dmat
		dais.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(dais)

		match kind:
			"protector":
				# Tall gentle protector silhouette with sheltering silk arc over 3 forest souls
				_add_silhouette(Vector3(0.0, 1.9, 0.0), 0.56, 3.4, silver_mat)
				var arc := MeshInstance3D.new()
				var atm := TorusMesh.new()
				atm.inner_radius = 2.1
				atm.outer_radius = 2.26
				arc.mesh = atm
				arc.position = Vector3(0.0, 2.2, -0.2)
				arc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				arc.material_override = silver_mat
				arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_visual_root.add_child(arc)
				for i in range(3):
					_add_wisp(Vector3(-1.2 + float(i) * 1.2, 1.15 + float(i % 2) * 0.5, 0.35), 0.22, warm_mat)
			"mother_daughter":
				# Peaceful mother & tiny daughter silhouettes beside glowing silver blossoms
				_add_silhouette(Vector3(-0.65, 1.75, 0.0), 0.52, 3.1, silver_mat)
				_add_silhouette(Vector3(0.55, 0.95, 0.18), 0.30, 1.55, warm_mat)
				for i in range(4):
					var ang := float(i) * TAU * 0.25 + 0.4
					_add_wisp(Vector3(cos(ang) * 1.35, 0.55 + float(i % 2) * 0.25, sin(ang) * 0.45), 0.18, warm_mat)
			"loss":
				# Empty miniature flower wreath resting on dark glass while a single golden soul ascends
				var wreath := MeshInstance3D.new()
				var wtm := TorusMesh.new()
				wtm.inner_radius = 0.62
				wtm.outer_radius = 0.78
				wreath.mesh = wtm
				wreath.position = Vector3(0.0, 0.35, 0.1)
				wreath.material_override = silver_mat
				wreath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_visual_root.add_child(wreath)
				_add_silhouette(Vector3(-0.95, 1.45, -0.1), 0.48, 2.5, silver_mat)
				_add_wisp(Vector3(0.25, 3.4, 0.15), 0.26, warm_mat)
				_add_wisp(Vector3(0.05, 4.4, 0.10), 0.16, warm_mat)
			"collecting_voices":
				# Weeping silhouette encircled by suspended translucent memory droplets on fine silver threads
				_add_silhouette(Vector3(0.0, 1.85, -0.1), 0.54, 3.3, silver_mat)
				for i in range(6):
					var ox := -2.0 + float(i) * 0.8
					var oy := 2.2 + sin(float(i) * 1.4) * 0.85
					var thread := MeshInstance3D.new()
					var tcy := CylinderMesh.new()
					tcy.top_radius = 0.012
					tcy.bottom_radius = 0.012
					tcy.height = 5.5
					thread.mesh = tcy
					thread.position = Vector3(ox, oy + 2.6, 0.25)
					thread.material_override = silver_mat
					thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					_visual_root.add_child(thread)
					_add_wisp(Vector3(ox, oy, 0.25), 0.20, silver_mat if i % 2 == 0 else violet_mat)
			"obsession":
				# Darkening violet-silver cocoons imprisoning wandering spirits around a lonely queen figure
				_add_silhouette(Vector3(0.0, 2.0, -0.15), 0.62, 3.6, violet_mat)
				for i in range(4):
					var cx := -1.8 + float(i) * 1.2
					var cy_p := 2.1 + float(i % 2) * 0.9
					var coc := MeshInstance3D.new()
					var csp := SphereMesh.new()
					csp.radius = 0.34
					csp.height = 0.92
					coc.mesh = csp
					coc.position = Vector3(cx, cy_p, 0.2)
					coc.material_override = violet_mat
					coc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					_visual_root.add_child(coc)
					_add_wisp(Vector3(cx, cy_p, 0.2), 0.14, warm_mat)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.86, 0.82, 1.0) if kind == "obsession" else Color(0.82, 0.92, 1.0)
		_light.light_energy = 1.05
		_light.omni_range = 10.5
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 2.5, 0.4)
		add_child(_light)

		_label = Label3D.new()
		_label.text = title_fa
		_label.position = Vector3(0.0, 4.75, 0.0)
		_label.font_size = 26
		_label.pixel_size = 0.009
		_label.modulate = Color(0.96, 0.94, 1.0, 0.0)
		_label.outline_modulate = Color(0.04, 0.05, 0.12, 0.0)
		_label.outline_size = 5
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)

	func _add_silhouette(pos: Vector3, rad: float, h: float, mat: Material) -> void:
		var body := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = rad * 0.38
		cy.bottom_radius = rad
		cy.height = h
		cy.radial_segments = 12
		body.mesh = cy
		body.position = pos
		body.material_override = mat
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(body)

		var head := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = rad * 0.46
		sp.height = rad * 0.92
		head.mesh = sp
		head.position = pos + Vector3(0.0, h * 0.5 + rad * 0.38, 0.0)
		head.material_override = mat
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(head)

	func _add_wisp(pos: Vector3, rad: float, mat: Material) -> void:
		var w := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = rad
		sp.height = rad * 2.0
		w.mesh = sp
		w.position = pos
		w.material_override = mat
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(w)
		_wisp_nodes.append(w)

	func _emit_next_whisper() -> void:
		if whisper_lines.is_empty():
			return
		var line := whisper_lines[_line_idx % whisper_lines.size()]
		_line_idx = (_line_idx + 1) % whisper_lines.size()
		AudioManager.play_sfx("flower_chime", -7.5, 0.88 + float(_line_idx) * 0.06)
		GameState.lore_whisper.emit(line)
		if _light != null:
			_light.light_energy = 1.85

	func on_light_burst_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		_emit_next_whisper()

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if not _auto_whispered:
			_auto_whispered = true
			_emit_next_whisper()
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			b.call("set_custom_interact_prompt", "لمس «تعامل» برای شنیدن ادامه‌ی خاطره‌ی ملکه" if touch else "کلید [E] برای شنیدن ادامه‌ی خاطره‌ی ملکه")

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func _process(delta: float) -> void:
		_time += delta
		for i in range(_wisp_nodes.size()):
			var w := _wisp_nodes[i]
			if is_instance_valid(w):
				w.position.y += sin(_time * 1.8 + float(i) * 1.3) * delta * 0.22
		if _light != null:
			_light.light_energy = lerpf(_light.light_energy, 1.05 + sin(_time * 1.6) * 0.14, minf(1.0, delta * 2.5))
		if _player_near and Input.is_action_just_pressed("interact"):
			_emit_next_whisper()
		if _label != null and ForestWind.lumi_active:
			var dist := Vector2(ForestWind.lumi_pos.x - global_position.x, ForestWind.lumi_pos.y - global_position.y).length()
			var a := clampf(1.0 - (dist - 5.2) / 7.5, 0.0, 1.0)
			_label.visible = a > 0.03
			_label.modulate.a = a * 0.94
			_label.outline_modulate.a = a * 0.78


class Ch2SilverFlowerCrownShrine extends Area3D:
	## Abandoned miniature crown woven from silver flowers in Region 11.
	## Discovering it unlocks Memory Fragment 07 and triggers Lumi's quiet Persian whisper:
	## «شاید اونم فقط دلش برای یکی تنگ شده...»
	signal crown_discovered(shrine_node: Node3D)

	var is_discovered: bool = false
	var _crown_root: Node3D
	var _light: OmniLight3D
	var _label: Label3D
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("resonance_crystals")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
		is_discovered = GameState.has_memory("ch2_mem_7")

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.9
		cs.shape = sp
		cs.position = Vector3(0.0, 1.2, 0.0)
		add_child(cs)

		# Weathered mossy marble pedestal
		var ped_mat := StandardMaterial3D.new()
		ped_mat.albedo_color = Color(0.68, 0.72, 0.80)
		ped_mat.metallic = 0.0
		ped_mat.roughness = 0.88
		ped_mat.metallic_specular = 0.08
		ped_mat.emission_enabled = true
		ped_mat.emission = Color(0.24, 0.30, 0.44)
		ped_mat.emission_energy_multiplier = 0.20

		var ped := MeshInstance3D.new()
		var pcy := CylinderMesh.new()
		pcy.top_radius = 0.78
		pcy.bottom_radius = 0.96
		pcy.height = 1.25
		pcy.radial_segments = 12
		ped.mesh = pcy
		ped.position = Vector3(0.0, 0.62, -0.35)
		ped.material_override = ped_mat
		ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ped)

		# Delicate miniature crown woven from luminous silver flowers
		_crown_root = Node3D.new()
		_crown_root.position = Vector3(0.0, 1.52, -0.35)
		add_child(_crown_root)

		var silver_vine_mat := StandardMaterial3D.new()
		silver_vine_mat.albedo_color = Color(0.90, 0.94, 1.0)
		silver_vine_mat.metallic = 0.78
		silver_vine_mat.roughness = 0.22
		silver_vine_mat.emission_enabled = true
		silver_vine_mat.emission = Color(0.78, 0.88, 1.0)
		silver_vine_mat.emission_energy_multiplier = 1.6

		var petal_mat := StandardMaterial3D.new()
		petal_mat.albedo_color = Color(0.92, 0.88, 1.0)
		petal_mat.emission_enabled = true
		petal_mat.emission = Color(0.86, 0.82, 1.0)
		petal_mat.emission_energy_multiplier = 2.4
		petal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var wreath := MeshInstance3D.new()
		var wtm := TorusMesh.new()
		wtm.inner_radius = 0.34
		wtm.outer_radius = 0.41
		wtm.rings = 24
		wreath.mesh = wtm
		wreath.material_override = silver_vine_mat
		wreath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crown_root.add_child(wreath)

		for fi in range(7):
			var ang := (float(fi) / 7.0) * TAU
			var fl := MeshInstance3D.new()
			var fsp := SphereMesh.new()
			fsp.radius = 0.11
			fsp.height = 0.16
			fl.mesh = fsp
			fl.position = Vector3(cos(ang) * 0.38, 0.08 + sin(float(fi) * 1.7) * 0.03, sin(ang) * 0.38)
			fl.scale = Vector3(1.2, 0.72, 1.2)
			fl.material_override = petal_mat
			fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_crown_root.add_child(fl)

		var dew_core := MeshInstance3D.new()
		var dsp := SphereMesh.new()
		dsp.radius = 0.08
		dsp.height = 0.16
		dew_core.mesh = dsp
		dew_core.position = Vector3(0.0, 0.14, 0.0)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(1.0, 0.92, 0.65)
		gmat.emission_enabled = true
		gmat.emission = Color(1.0, 0.88, 0.52)
		gmat.emission_energy_multiplier = 3.0
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dew_core.material_override = gmat
		dew_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crown_root.add_child(dew_core)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.88, 0.92, 1.0)
		_light.light_energy = 1.45
		_light.omni_range = 9.5
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 1.9, 0.25)
		add_child(_light)

		_label = Label3D.new()
		_label.text = "تاج کوچک گل‌های نقره‌ای"
		_label.position = Vector3(0.0, 2.75, 0.0)
		_label.font_size = 24
		_label.pixel_size = 0.0085
		_label.modulate = Color(1.0, 0.96, 0.88, 0.0)
		_label.outline_modulate = Color(0.04, 0.05, 0.12, 0.0)
		_label.outline_size = 5
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)

	func _trigger_discover() -> void:
		if is_discovered:
			AudioManager.play_sfx("flower_chime", -7.0, 1.06)
			GameState.lore_whisper.emit("«شاید اونم فقط دلش برای یکی تنگ شده...»")
			return
		is_discovered = true
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
			_player_ref.call("set_custom_interact_prompt", "")
		AudioManager.play_sfx("sanctuary", -4.5, 1.12)
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 1.5, 0.0), 5.0)
		crown_discovered.emit(self)

	func on_light_burst_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		_trigger_discover()

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			var verb := "لمس «تعامل»" if touch else "کلید [E]"
			b.call("set_custom_interact_prompt", "%s برای برداشتن تاج کوچک گل‌های نقره‌ای" % verb)

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func _process(delta: float) -> void:
		_time += delta
		if _crown_root != null:
			_crown_root.position.y = 1.52 + sin(_time * 1.9) * 0.12
			_crown_root.rotation.y += delta * 0.55
		if _player_near and Input.is_action_just_pressed("interact"):
			_trigger_discover()
		if _label != null and ForestWind.lumi_active:
			var dist := Vector2(ForestWind.lumi_pos.x - global_position.x, ForestWind.lumi_pos.y - global_position.y).length()
			var a := clampf(1.0 - (dist - 4.5) / 6.5, 0.0, 1.0)
			_label.visible = a > 0.03
			_label.modulate.a = a * 0.94
			_label.outline_modulate.a = a * 0.78


# ==============================================================================
# REGION 12 CLASS — THE PALACE OF SILVER THREADS
# ==============================================================================

class Ch2PalaceOfSilverThreads extends Node3D:
	## Spectacular moonlit palace suspended above an endless abyss, constructed from
	## enormous silk threads, ancient white roots, crystal structures, reflective water,
	## and swarms of imprisoned memories floating inside transparent suspended cocoons.
	var start_x: float = 2530.0
	var end_x: float = 2745.0
	var floor_y: float = 11.6

	var _hero_cocoons: Array[Node3D] = []
	var _hero_base_pos: Array[Vector3] = []
	var _crystal_chandeliers: Array[Node3D] = []
	var _throne_light: OmniLight3D = null
	var _silk_mat: StandardMaterial3D = null
	var _arch_mat: StandardMaterial3D = null
	var _cocoon_shell_mat: StandardMaterial3D = null
	var _cocoon_core_mat: StandardMaterial3D = null
	var _purification_progress: float = 0.0
	var _purification_target: float = 0.0
	var _purification_mm_inst: MultiMeshInstance3D = null
	var _purification_mm: MultiMesh = null
	var _purification_particles: Array[Dictionary] = []
	var _white_butterflies: Array[Dictionary] = []
	var _sunbeam_root: Node3D = null
	var _sunbeam_mats: Array[StandardMaterial3D] = []
	var _sunbeam_light: OmniLight3D = null
	var _tremble_intensity: float = 0.0
	var _target_tremble: float = 0.0
	var _collapse_intensity: float = 0.0
	var _target_collapse: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		_build_moonlit_abyss_backdrop()
		_build_enormous_silk_architecture()
		_build_ancient_white_root_buttresses()
		_build_crystal_structures()
		_build_reflective_palace_waters()
		_build_imprisoned_memory_cocoons()
		_build_purification_release_vfx()

	func set_palace_tremble(intensity: float) -> void:
		_target_tremble = clampf(intensity, 0.0, 1.0)

	func set_collapse_intensity(intensity: float) -> void:
		_target_collapse = clampf(intensity, 0.0, 1.0)
		if intensity > 0.05:
			_target_tremble = maxf(_target_tremble, intensity * 0.95)
		else:
			_target_tremble = 0.0

	func set_purification_release(progress: float) -> void:
		## Section 26: Releases trapped memories as shimmering silver & golden particles,
		## summons white butterflies from the darkness, turns corrupted silk transparent,
		## and lets a faint warm sunbeam enter the garden for the first time in centuries.
		_purification_target = clampf(progress, 0.0, 1.0)

	func _build_moonlit_abyss_backdrop() -> void:
		var center_x := (start_x + end_x) * 0.5 + 16.0
		# Colossal pale silver moon suspended behind Arachna's throne above the endless abyss
		var moon := MeshInstance3D.new()
		var msp := SphereMesh.new()
		msp.radius = 22.0
		msp.height = 44.0
		msp.radial_segments = 24
		msp.rings = 14
		moon.mesh = msp
		moon.scale = Vector3(1.0, 1.0, 0.14)
		moon.position = Vector3(center_x, floor_y + 18.0, -34.0)
		var mmat := StandardMaterial3D.new()
		mmat.albedo_color = Color(0.90, 0.95, 1.0)
		mmat.emission_enabled = true
		mmat.emission = Color(0.76, 0.88, 1.0)
		mmat.emission_energy_multiplier = 1.65
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		moon.material_override = mmat
		moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(moon)

		# Soft concentric lunar halo ring
		var halo := MeshInstance3D.new()
		var htm := TorusMesh.new()
		htm.inner_radius = 25.0
		htm.outer_radius = 29.5
		htm.rings = 40
		halo.mesh = htm
		halo.position = Vector3(center_x, floor_y + 18.0, -33.0)
		halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.66, 0.78, 1.0, 0.24)
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		hmat.emission_enabled = true
		hmat.emission = Color(0.62, 0.72, 1.0)
		hmat.emission_energy_multiplier = 1.25
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo.material_override = hmat
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(halo)

		# Deep violet-indigo moonlit abyss plane far below
		var abyss := MeshInstance3D.new()
		var aqm := QuadMesh.new()
		aqm.size = Vector2(280.0, 44.0)
		abyss.mesh = aqm
		abyss.position = Vector3(center_x, floor_y - 17.5, -16.0)
		var amat := StandardMaterial3D.new()
		amat.albedo_color = Color(0.03, 0.025, 0.08, 0.92)
		amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amat.emission_enabled = true
		amat.emission = Color(0.10, 0.07, 0.22)
		amat.emission_energy_multiplier = 0.55
		amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		abyss.material_override = amat
		abyss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(abyss)

		_throne_light = OmniLight3D.new()
		_throne_light.light_color = Color(0.66, 0.50, 1.0)
		_throne_light.light_energy = 1.55
		_throne_light.omni_range = 28.0
		_throne_light.light_cull_mask = 1
		_throne_light.position = Vector3(2656.0, floor_y + 8.5, -3.5)
		add_child(_throne_light)

	func _build_enormous_silk_architecture() -> void:
		var span := end_x - start_x
		var strand_count := 220
		var mm_node := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = strand_count

		var cy := CylinderMesh.new()
		cy.top_radius = 0.038
		cy.bottom_radius = 0.022
		cy.height = 1.0
		cy.radial_segments = 5
		cy.rings = 1
		mm.mesh = cy

		var silk_mat := StandardMaterial3D.new()
		silk_mat.albedo_color = Color(0.84, 0.88, 1.0, 0.62)
		silk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		silk_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		silk_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		silk_mat.emission_enabled = true
		silk_mat.emission = Color(0.72, 0.78, 1.0)
		silk_mat.emission_energy_multiplier = 1.35
		silk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_silk_mat = silk_mat
		mm_node.material_override = silk_mat
		mm_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var rng := RandomNumberGenerator.new()
		rng.seed = 23120
		for i in range(strand_count):
			var tx := start_x + rng.randf_range(0.0, span)
			var ty := floor_y + rng.randf_range(-10.0, 24.0)
			var tz := rng.randf_range(-17.0, -1.6)
			var h := rng.randf_range(12.0, 34.0)
			var tilt := rng.randf_range(-0.58, 0.58)
			if i % 4 == 0:
				# Sweeping horizontal catenary suspension cables across the palace dome
				tilt = rng.randf_range(1.22, 1.92)
				h = rng.randf_range(18.0, 38.0)
			var b := Basis(Vector3(0.0, 0.0, 1.0), tilt).scaled(Vector3(1.0, h, 1.0))
			mm.set_instance_transform(i, Transform3D(b, Vector3(tx, ty, tz)))
		mm_node.multimesh = mm
		add_child(mm_node)

		# Monumental vaulted silver-silk palace arches framing the central throne hall
		var arch_mat := StandardMaterial3D.new()
		arch_mat.albedo_color = Color(0.86, 0.90, 1.0, 0.72)
		arch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		arch_mat.emission_enabled = true
		arch_mat.emission = Color(0.68, 0.76, 1.0)
		arch_mat.emission_energy_multiplier = 1.25
		_arch_mat = arch_mat
		for ax in [2562.0, 2608.0, 2656.0, 2704.0]:
			var arch := MeshInstance3D.new()
			var atm := TorusMesh.new()
			atm.inner_radius = 13.5 if is_equal_approx(ax, 2656.0) else 10.2
			atm.outer_radius = 14.0 if is_equal_approx(ax, 2656.0) else 10.6
			atm.rings = 40
			arch.mesh = atm
			arch.position = Vector3(ax, floor_y + 5.8, -5.8)
			arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			arch.material_override = arch_mat
			arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(arch)

	func _build_ancient_white_root_buttresses() -> void:
		# Colossal ancient white roots cradling the suspended palace above the moonlit abyss
		var root_xs := [2544.0, 2576.0, 2606.0, 2636.0, 2656.0, 2676.0, 2706.0]
		for i in range(root_xs.size()):
			var tr := Ch2AncientWhiteTree.new()
			tr.position = Vector3(root_xs[i], floor_y - 14.0, -5.2 - float(i % 2) * 2.4)
			tr.tree_height = 30.0 + float(i % 3) * 4.5
			tr.trunk_radius = 1.45 + float(i % 2) * 0.42
			tr.lean_dir = 1.0 if i % 2 == 0 else -1.0
			tr.tree_seed = 23200 + i * 29
			tr.is_hero_tree = true
			add_child(tr)

	func _build_crystal_structures() -> void:
		var cry_mat := StandardMaterial3D.new()
		cry_mat.albedo_color = Color(0.76, 0.88, 1.0, 0.78)
		cry_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cry_mat.metallic = 0.25
		cry_mat.roughness = 0.14
		cry_mat.emission_enabled = true
		cry_mat.emission = Color(0.56, 0.70, 1.0)
		cry_mat.emission_energy_multiplier = 1.45

		var violet_cry := StandardMaterial3D.new()
		violet_cry.albedo_color = Color(0.70, 0.52, 0.98, 0.80)
		violet_cry.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		violet_cry.roughness = 0.16
		violet_cry.emission_enabled = true
		violet_cry.emission = Color(0.58, 0.36, 0.95)
		violet_cry.emission_energy_multiplier = 1.65

		# Towering palace crystal spires rising along the approach & flanking the throne
		var spire_specs := [
			[Vector3(2550.0, floor_y + 2.8, -3.2), 6.2, 0.65, -8.0, false],
			[Vector3(2582.0, floor_y + 3.6, -3.6), 7.8, 0.78, 7.0, true],
			[Vector3(2614.0, floor_y + 4.4, -4.0), 9.4, 0.86, -6.0, false],
			[Vector3(2640.0, floor_y + 5.2, -4.4), 10.6, 0.92, -10.0, true],
			[Vector3(2672.0, floor_y + 5.2, -4.4), 10.6, 0.92, 10.0, true],
			[Vector3(2698.0, floor_y + 4.2, -3.8), 8.8, 0.82, 6.0, false],
		]
		for spec in spire_specs:
			var spire := MeshInstance3D.new()
			var pm := PrismMesh.new()
			var w: float = float(spec[2]) * 2.0
			var h: float = float(spec[1])
			pm.size = Vector3(w, h, w)
			spire.mesh = pm
			spire.position = spec[0]
			spire.rotation_degrees = Vector3(0.0, 22.0, float(spec[3]))
			spire.material_override = violet_cry if bool(spec[4]) else cry_mat
			spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(spire)

		# Suspended crystal chandeliers hanging over the throne hall (sway when palace trembles!)
		for cx in [2618.0, 2656.0, 2694.0]:
			var ch := Node3D.new()
			ch.position = Vector3(cx, floor_y + 13.8, -2.6)
			add_child(ch)
			var main_c := MeshInstance3D.new()
			var cpm := PrismMesh.new()
			cpm.size = Vector3(1.5, 3.6, 1.5)
			main_c.mesh = cpm
			main_c.rotation_degrees = Vector3(180.0, 15.0, 0.0)
			main_c.material_override = cry_mat
			main_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.add_child(main_c)
			_crystal_chandeliers.append(ch)

	func _build_reflective_palace_waters() -> void:
		# Expansive moonlit reflective water surfaces beneath the palace approach & central throne hall
		add_child(Ch2EnvironmentProps.create_dark_reflective_lake(Vector3(2564.0, floor_y - 0.55, -2.2), Vector2(46.0, 7.2)))
		add_child(Ch2EnvironmentProps.create_dark_reflective_lake(Vector3(2644.0, floor_y - 0.42, -1.8), Vector2(104.0, 9.5)))

	func _build_imprisoned_memory_cocoons() -> void:
		# 160 transparent suspended memory cocoons + inner glowing soul cores batched via MultiMeshInstance3D
		var count := 160
		var mm_shell := MultiMeshInstance3D.new()
		var mms := MultiMesh.new()
		mms.transform_format = MultiMesh.TRANSFORM_3D
		mms.instance_count = count
		var sp_shell := SphereMesh.new()
		sp_shell.radius = 0.42
		sp_shell.height = 1.18
		sp_shell.radial_segments = 10
		sp_shell.rings = 6
		mms.mesh = sp_shell

		var shell_mat := StandardMaterial3D.new()
		shell_mat.albedo_color = Color(0.84, 0.90, 1.0, 0.32)
		shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shell_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		shell_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		shell_mat.emission_enabled = true
		shell_mat.emission = Color(0.68, 0.78, 1.0)
		shell_mat.emission_energy_multiplier = 1.15
		shell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cocoon_shell_mat = shell_mat
		mm_shell.material_override = shell_mat
		mm_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var mm_core := MultiMeshInstance3D.new()
		var mmc := MultiMesh.new()
		mmc.transform_format = MultiMesh.TRANSFORM_3D
		mmc.instance_count = count
		var sp_core := SphereMesh.new()
		sp_core.radius = 0.16
		sp_core.height = 0.32
		sp_core.radial_segments = 8
		sp_core.rings = 5
		mmc.mesh = sp_core

		var core_mat := StandardMaterial3D.new()
		core_mat.albedo_color = Color(1.0, 0.94, 0.78, 0.90)
		core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		core_mat.emission_enabled = true
		core_mat.emission = Color(0.92, 0.88, 1.0)
		core_mat.emission_energy_multiplier = 2.6
		core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cocoon_core_mat = core_mat
		mm_core.material_override = core_mat
		mm_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var rng := RandomNumberGenerator.new()
		rng.seed = 23456
		for i in range(count):
			var cx := rng.randf_range(start_x + 4.0, end_x - 4.0)
			var cy := floor_y + rng.randf_range(3.5, 22.0)
			var cz := rng.randf_range(-19.5, -2.4)
			var sc := rng.randf_range(0.65, 1.55)
			var tf := Transform3D(Basis().scaled(Vector3.ONE * sc), Vector3(cx, cy, cz))
			mms.set_instance_transform(i, tf)
			mmc.set_instance_transform(i, tf)
		mm_shell.multimesh = mms
		mm_core.multimesh = mmc
		add_child(mm_shell)
		add_child(mm_core)

		# 12 hero foreground suspended cocoons that visibly sway and tremble when Arachna awakens
		var hero_xs := [2558.0, 2576.0, 2594.0, 2608.0, 2622.0, 2636.0, 2648.0, 2664.0, 2678.0, 2692.0, 2706.0, 2718.0]
		for hi in range(hero_xs.size()):
			var h_node := Node3D.new()
			var hpos := Vector3(hero_xs[hi], floor_y + 5.8 + float(hi % 3) * 2.1, -1.75 - float(hi % 2) * 0.75)
			h_node.position = hpos
			add_child(h_node)

			var hs := MeshInstance3D.new()
			hs.mesh = sp_shell
			hs.scale = Vector3.ONE * (1.15 + float(hi % 3) * 0.16)
			hs.material_override = shell_mat
			hs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h_node.add_child(hs)

			var hc := MeshInstance3D.new()
			hc.mesh = sp_core
			hc.material_override = core_mat
			hc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h_node.add_child(hc)

			_hero_cocoons.append(h_node)
			_hero_base_pos.append(hpos)

	func _build_purification_release_vfx() -> void:
		## Section 26: Pre-builds WebGL2-efficient silver & golden released memory particles,
		## white butterflies emerging from darkness, and the faint warm sunbeam entering the garden.
		var p_count := 260
		_purification_mm = MultiMesh.new()
		_purification_mm.transform_format = MultiMesh.TRANSFORM_3D
		_purification_mm.use_colors = true
		_purification_mm.instance_count = p_count

		var sp := SphereMesh.new()
		sp.radius = 0.5
		sp.height = 1.0
		sp.radial_segments = 6
		sp.rings = 4
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		pmat.vertex_color_use_as_albedo = true
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp.material = pmat
		_purification_mm.mesh = sp

		_purification_mm_inst = MultiMeshInstance3D.new()
		_purification_mm_inst.name = "PurificationReleasedMemories"
		_purification_mm_inst.multimesh = _purification_mm
		_purification_mm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_purification_mm_inst.visible = false
		add_child(_purification_mm_inst)

		var rng := RandomNumberGenerator.new()
		rng.seed = 26260
		_purification_particles.clear()
		for i in range(p_count):
			var px := rng.randf_range(start_x + 36.0, end_x - 24.0)
			var py := floor_y + rng.randf_range(0.8, 19.5)
			var pz := rng.randf_range(-11.0, 2.2)
			_purification_particles.append({
				"base": Vector3(px, py, pz),
				"speed_y": rng.randf_range(0.75, 2.35),
				"sway_amp": rng.randf_range(0.35, 1.45),
				"sway_freq": rng.randf_range(0.6, 1.65),
				"phase": rng.randf_range(0.0, TAU),
				"size": rng.randf_range(0.07, 0.22),
				"is_gold": (i % 2 == 0),
			})

		# 18 luminous pearl-white butterflies emerging from the darkness
		var bf_tex: Texture2D = load("res://assets/textures/vfx/golden_butterfly.png") if ResourceLoader.exists("res://assets/textures/vfx/golden_butterfly.png") else null
		var wb_mat := StandardMaterial3D.new()
		wb_mat.albedo_color = Color(0.98, 0.99, 1.0, 0.94)
		wb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wb_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		wb_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		wb_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		wb_mat.emission_enabled = true
		wb_mat.emission = Color(0.94, 0.97, 1.0)
		wb_mat.emission_energy_multiplier = 2.4
		wb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if bf_tex != null:
			wb_mat.albedo_texture = bf_tex
			wb_mat.emission_texture = bf_tex

		_white_butterflies.clear()
		for bi in range(18):
			var b_root := Node3D.new()
			b_root.visible = false
			add_child(b_root)

			var ql := QuadMesh.new()
			ql.size = Vector2(0.42, 0.50)
			var wl := MeshInstance3D.new()
			wl.mesh = ql
			wl.position = Vector3(-0.16, 0.0, 0.0)
			wl.material_override = wb_mat
			wl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b_root.add_child(wl)

			var wr := MeshInstance3D.new()
			wr.mesh = ql
			wr.position = Vector3(0.16, 0.0, 0.0)
			wr.scale = Vector3(-1.0, 1.0, 1.0)
			wr.material_override = wb_mat
			wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b_root.add_child(wr)

			_white_butterflies.append({
				"root": b_root,
				"wl": wl,
				"wr": wr,
				"base": Vector3(2644.0 + rng.randf_range(-28.0, 28.0), floor_y + rng.randf_range(0.8, 7.5), rng.randf_range(-4.5, 1.8)),
				"speed_y": rng.randf_range(0.65, 1.45),
				"drift_x": rng.randf_range(-1.2, 1.2),
				"phase": rng.randf_range(0.0, TAU),
				"flap_freq": rng.randf_range(9.5, 14.0),
			})

		# Faint warm sunbeam entering the garden for the first time in centuries
		_sunbeam_root = Node3D.new()
		_sunbeam_root.name = "FirstWarmSunbeam"
		_sunbeam_root.position = Vector3(2644.0, floor_y + 13.5, -1.5)
		_sunbeam_root.rotation_degrees = Vector3(0.0, 0.0, -14.0)
		_sunbeam_root.visible = false
		add_child(_sunbeam_root)

		_sunbeam_mats.clear()
		var beam_specs := [
			[Vector3(0.0, 0.0, 0.0), 4.8, 9.5, 32.0, 0.20],
			[Vector3(-3.2, 0.4, -1.0), 2.4, 5.2, 30.0, 0.14],
			[Vector3(3.4, -0.3, -1.2), 2.2, 4.8, 30.0, 0.13],
		]
		for spec in beam_specs:
			var bm := MeshInstance3D.new()
			var bcy := CylinderMesh.new()
			bcy.top_radius = float(spec[1])
			bcy.bottom_radius = float(spec[2])
			bcy.height = float(spec[3])
			bcy.radial_segments = 16
			bm.mesh = bcy
			bm.position = spec[0]
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(1.0, 0.92, 0.70, 0.0)
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			smat.cull_mode = BaseMaterial3D.CULL_DISABLED
			smat.emission_enabled = true
			smat.emission = Color(1.0, 0.90, 0.64)
			smat.emission_energy_multiplier = 1.65
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.material_override = smat
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_sunbeam_root.add_child(bm)
			_sunbeam_mats.append(smat)

		_sunbeam_light = OmniLight3D.new()
		_sunbeam_light.light_color = Color(1.0, 0.90, 0.66)
		_sunbeam_light.light_energy = 0.0
		_sunbeam_light.omni_range = 30.0
		_sunbeam_light.light_cull_mask = 1
		_sunbeam_light.position = Vector3(2644.0, floor_y + 9.5, 2.0)
		add_child(_sunbeam_light)

	func _process(delta: float) -> void:
		_time += delta
		_tremble_intensity = lerpf(_tremble_intensity, _target_tremble, minf(1.0, delta * 3.5))
		_collapse_intensity = lerpf(_collapse_intensity, _target_collapse, minf(1.0, delta * 2.4))
		_purification_progress = lerpf(_purification_progress, _purification_target, minf(1.0, delta * 1.4))
		var shake_amp := _tremble_intensity * (0.04 if GameState.reduced_motion else 0.18)

		for i in range(_hero_cocoons.size()):
			var c := _hero_cocoons[i]
			if is_instance_valid(c):
				var base_p: Vector3 = _hero_base_pos[i]
				var bob := sin(_time * 1.35 + float(i) * 0.9) * 0.24
				var jx := sin(_time * 28.0 + float(i) * 2.1) * shake_amp
				var jy := cos(_time * 24.0 + float(i) * 1.7) * shake_amp * 0.7
				c.position = base_p + Vector3(jx, bob + jy + _purification_progress * 2.2, 0.0)
				c.rotation.z = sin(_time * 1.1 + float(i) * 0.7) * 0.06 + sin(_time * 19.0 + float(i)) * _tremble_intensity * 0.14

		for ci in range(_crystal_chandeliers.size()):
			var ch := _crystal_chandeliers[ci]
			if is_instance_valid(ch):
				ch.rotation.z = sin(_time * 0.9 + float(ci) * 1.4) * 0.04 + sin(_time * 15.0 + float(ci)) * (_tremble_intensity * 0.10 + _collapse_intensity * 0.14)

		if _throne_light != null:
			var base_col := Color(0.66, 0.50, 1.0).lerp(Color(0.92, 0.28, 0.96), _collapse_intensity)
			_throne_light.light_color = base_col.lerp(Color(1.0, 0.92, 0.72), _purification_progress)
			_throne_light.light_energy = 1.55 + sin(_time * (1.8 + _collapse_intensity * 4.5)) * (0.18 + _collapse_intensity * 0.55) + _tremble_intensity * 1.4 + _purification_progress * 0.95

		# Section 26: Animate corrupted silk becoming transparent, released memories, white butterflies & warm sunbeam
		if _purification_progress > 0.005:
			var p := _purification_progress
			if _silk_mat != null:
				_silk_mat.albedo_color = Color(0.84, 0.88, 1.0).lerp(Color(1.0, 0.96, 0.86), p)
				_silk_mat.albedo_color.a = lerpf(0.62, 0.10, p)
				_silk_mat.emission = Color(0.72, 0.78, 1.0).lerp(Color(1.0, 0.92, 0.72), p)
			if _arch_mat != null:
				_arch_mat.albedo_color.a = lerpf(0.72, 0.16, p)
				_arch_mat.emission = Color(0.68, 0.76, 1.0).lerp(Color(1.0, 0.94, 0.78), p)
			if _cocoon_shell_mat != null:
				_cocoon_shell_mat.albedo_color.a = lerpf(0.32, 0.03, p)
			if _cocoon_core_mat != null:
				_cocoon_core_mat.albedo_color.a = lerpf(0.90, 0.12, p)

			if _purification_mm_inst != null and _purification_mm != null:
				_purification_mm_inst.visible = true
				for pi in range(_purification_particles.size()):
					var d: Dictionary = _purification_particles[pi]
					var bpos: Vector3 = d["base"]
					var rise_y := fposmod(_time * float(d["speed_y"]) + float(d["phase"]) * 2.5, 22.0)
					var sx := sin(_time * float(d["sway_freq"]) + float(d["phase"])) * float(d["sway_amp"])
					var pos := Vector3(bpos.x + sx, floor_y + 0.5 + rise_y, bpos.z)
					var tw := 0.55 + 0.45 * sin(_time * 4.5 + float(d["phase"]))
					var sc: float = float(d["size"]) * (0.65 + 0.55 * tw) * smoothstep(0.0, 0.25, p)
					_purification_mm.set_instance_transform(pi, Transform3D(Basis().scaled(Vector3.ONE * sc), pos))
					var edge_a := sin(clampf(rise_y / 22.0, 0.0, 1.0) * PI)
					if bool(d["is_gold"]):
						_purification_mm.set_instance_color(pi, Color(1.0, 0.92, 0.62, clampf(edge_a * p * 0.92, 0.0, 0.95)))
					else:
						_purification_mm.set_instance_color(pi, Color(0.90, 0.95, 1.0, clampf(edge_a * p * 0.92, 0.0, 0.95)))

			for bi in range(_white_butterflies.size()):
				var bd: Dictionary = _white_butterflies[bi]
				var broot: Node3D = bd["root"]
				var wl: MeshInstance3D = bd["wl"]
				var wr: MeshInstance3D = bd["wr"]
				if is_instance_valid(broot):
					broot.visible = p > 0.08
					var bp: Vector3 = bd["base"]
					var rise := fposmod(_time * float(bd["speed_y"]) + float(bd["phase"]) * 2.0, 16.0)
					var bx := bp.x + sin(_time * 1.4 + float(bd["phase"])) * 2.4 + float(bd["drift_x"]) * (rise * 0.25)
					broot.position = Vector3(bx, floor_y + 0.8 + rise, bp.z)
					var flap := sin(_time * float(bd["flap_freq"]) + float(bd["phase"])) * 0.72
					if is_instance_valid(wl):
						wl.rotation.y = flap
					if is_instance_valid(wr):
						wr.rotation.y = -flap

			if _sunbeam_root != null:
				var sun_f := smoothstep(0.28, 1.0, p)
				_sunbeam_root.visible = sun_f > 0.01
				var max_alphas := [0.20, 0.14, 0.13]
				for si in range(mini(_sunbeam_mats.size(), max_alphas.size())):
					var shimmer := 0.88 + 0.12 * sin(_time * 1.3 + float(si) * 1.1)
					_sunbeam_mats[si].albedo_color.a = float(max_alphas[si]) * sun_f * shimmer
				if _sunbeam_light != null:
					_sunbeam_light.light_energy = 2.15 * sun_f


# ==============================================================================
# SECTION 27 CLASS — FAMILIAR GOLDEN MEMORY FRAGMENT (EVIDENCE 02 TRIGGER)
# ==============================================================================

class Ch2FamiliarGoldenFragment extends Area3D:
	## A familiar, warmly glowing golden memory fragment that descends among the
	## released memories after Arachna's purification. Touching or interacting with
	## it transitions Lumi into the childhood cottage memory (Evidence 02).
	signal fragment_touched(fragment_node: Node3D)

	var is_touched: bool = false
	var _visual_root: Node3D
	var _shard_mesh: MeshInstance3D
	var _ring_a: MeshInstance3D
	var _ring_b: MeshInstance3D
	var _light: OmniLight3D
	var _label: Label3D
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _descent_t: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("familiar_golden_fragment")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 4.2
		cs.shape = sp
		add_child(cs)

		_visual_root = Node3D.new()
		_visual_root.position = Vector3(0.0, 5.8, 0.0)
		add_child(_visual_root)

		var gold_mat := StandardMaterial3D.new()
		gold_mat.albedo_color = Color(1.0, 0.90, 0.56)
		gold_mat.metallic = 0.72
		gold_mat.roughness = 0.18
		gold_mat.emission_enabled = true
		gold_mat.emission = Color(1.0, 0.84, 0.42)
		gold_mat.emission_energy_multiplier = 2.8
		gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var ring_mat := StandardMaterial3D.new()
		ring_mat.albedo_color = Color(1.0, 0.94, 0.72, 0.86)
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		ring_mat.emission_enabled = true
		ring_mat.emission = Color(1.0, 0.88, 0.52)
		ring_mat.emission_energy_multiplier = 2.6
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_shard_mesh = MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.46, 0.88, 0.28)
		_shard_mesh.mesh = pr
		_shard_mesh.material_override = gold_mat
		_shard_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(_shard_mesh)

		var core_orb := MeshInstance3D.new()
		var csp := SphereMesh.new()
		csp.radius = 0.22
		csp.height = 0.44
		core_orb.mesh = csp
		core_orb.material_override = gold_mat
		core_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(core_orb)

		_ring_a = MeshInstance3D.new()
		var tma := TorusMesh.new()
		tma.inner_radius = 0.56
		tma.outer_radius = 0.63
		tma.rings = 24
		_ring_a.mesh = tma
		_ring_a.material_override = ring_mat
		_ring_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(_ring_a)

		_ring_b = MeshInstance3D.new()
		var tmb := TorusMesh.new()
		tmb.inner_radius = 0.78
		tmb.outer_radius = 0.84
		tmb.rings = 24
		_ring_b.mesh = tmb
		_ring_b.rotation_degrees = Vector3(68.0, 24.0, 0.0)
		_ring_b.material_override = ring_mat
		_ring_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(_ring_b)

		var halo := GoldenHalo3D.new()
		halo.name = "FamiliarFragmentGoldenHalo"
		_visual_root.add_child(halo)
		halo.setup({
			"base_radius": 1.55,
			"base_intensity": 1.12,
			"enable_env_light": false,
			"pulse_speed": 1.35,
			"accent_tint": Color(1.0, 0.86, 0.46),
			"accent_mix": 0.35,
		})

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.88, 0.52)
		_light.light_energy = 1.65
		_light.omni_range = 10.5
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 0.25, 0.45)
		_visual_root.add_child(_light)

		_label = Label3D.new()
		_label.text = "قطعه‌ی طلایی آشنا"
		_label.position = Vector3(0.0, 1.45, 0.0)
		_label.font_size = 26
		_label.pixel_size = 0.0088
		_label.modulate = Color(1.0, 0.94, 0.74, 0.0)
		_label.outline_modulate = Color(0.05, 0.04, 0.10, 0.0)
		_label.outline_size = 5
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_visual_root.add_child(_label)

	func consume_with_burst() -> void:
		is_touched = true
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
			_player_ref.call("set_custom_interact_prompt", "")
		CombatVFX.spawn_light_explosion_wave(global_position, 5.2)
		visible = false
		queue_free()

	func _trigger_touch() -> void:
		if is_touched:
			return
		is_touched = true
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
			_player_ref.call("set_custom_interact_prompt", "")
		fragment_touched.emit(self)

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player") or is_touched:
			return
		_player_near = true
		_player_ref = b
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			var verb := "لمس «تعامل»" if touch else "کلید [E]"
			b.call("set_custom_interact_prompt", "%s یا نزدیک شدن برای لمس خاطره‌ی طلایی آشنا" % verb)

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func _process(delta: float) -> void:
		if is_touched:
			return
		_time += delta
		_descent_t = minf(1.0, _descent_t + delta * 0.42)
		var ease_d := _descent_t * _descent_t * (3.0 - 2.0 * _descent_t)
		if _visual_root != null:
			_visual_root.position.y = lerpf(5.8, 0.0, ease_d) + sin(_time * 2.2) * 0.16
		if _shard_mesh != null:
			_shard_mesh.rotation.y += delta * 1.15
		if _ring_a != null:
			_ring_a.rotation.y -= delta * 0.9
			_ring_a.rotation.x = sin(_time * 1.4) * 0.45
		if _ring_b != null:
			_ring_b.rotation.z += delta * 0.72
		if _light != null:
			_light.light_energy = 1.65 + sin(_time * 2.6) * 0.28
		if _label != null:
			var a := clampf((ease_d - 0.55) / 0.45, 0.0, 1.0)
			_label.visible = a > 0.02
			_label.modulate.a = a * 0.95
			_label.outline_modulate.a = a * 0.78

		if _descent_t >= 0.85 and _player_near and _player_ref != null and is_instance_valid(_player_ref):
			var dist := Vector2(_player_ref.global_position.x - global_position.x, (_player_ref.global_position.y + 0.6) - global_position.y).length()
			if dist <= 1.85 or Input.is_action_just_pressed("interact"):
				_trigger_touch()

