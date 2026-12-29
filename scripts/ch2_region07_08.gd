class_name Ch2Region0708
extends RefCounted
## Sections 18 & 19 dedicated setpieces & interactive mechanics for Chapter 02:
## - Region 07 ("The Forest of Lost Voices" — «جنگل صداهای گمشده»):
##   * Thousands of suspended silver voice threads (batched MultiMeshInstance3D)
##   * Positional 3D audio + visual accessibility navigation puzzle following Lumi's father's voice
##     (warm champagne-gold harmonic ripples & thread vibrations alongside spatialized voice cues)
##   * Branching routes (upper silk bridges, mid-level root paths, lower misty hollows) & hidden memory chambers
##   * Mysterious tall silhouette of an adult man standing far behind the background trees (face concealed)
## - Region 08 ("The Silver Observatory" — «رصدخانه‌ی نقره‌ای»):
##   * Ancient astronomical observatory built around a giant luminous silver tree
##   * Rotating celestial rings, glass astronomical lenses, floating star maps, moon phase mechanisms,
##     reflective crystal mirrors, moving constellations, and large open-dome night sky windows
##   * Constellation Reflection Puzzle (Silver Reflection + Spirit Orb + lens/mirror alignment)
##   * Illuminates the Crescent Crossed by Three Vertical Lines constellation (Mother's necklace symbol)
##     and triggers the Persian dialogue «این نشونه...» / «روی گردنبند مامان هم بود.»


# ==============================================================================
# REGION 07 FACTORY HELPERS
# ==============================================================================

static func create_lost_voices_thread_canopy(start_x: float, end_x: float, base_y: float) -> Node3D:
	## Thousands-feel dense canopy of suspended silver voice threads + floating voice-mote beads
	## rendered in two lightweight MultiMeshInstance3D draw calls for locked 60 FPS in WebGL2.
	var root := Node3D.new()
	root.name = "LostVoicesThreadCanopy"

	var span := end_x - start_x
	var thread_count := 420
	var mm_threads := MultiMeshInstance3D.new()
	var mmt := MultiMesh.new()
	mmt.transform_format = MultiMesh.TRANSFORM_3D
	mmt.instance_count = thread_count
	var cy := CylinderMesh.new()
	cy.top_radius = 0.012
	cy.bottom_radius = 0.006
	cy.height = 1.0
	cy.radial_segments = 4
	cy.rings = 1
	mmt.mesh = cy

	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.84, 0.90, 1.0, 0.42)
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	tmat.emission_enabled = true
	tmat.emission = Color(0.76, 0.86, 1.0)
	tmat.emission_energy_multiplier = 1.35
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm_threads.material_override = tmat
	mm_threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm_threads.multimesh = mmt

	var rng := RandomNumberGenerator.new()
	rng.seed = 18077
	for i in range(thread_count):
		var tx := start_x + rng.randf_range(2.0, span - 2.0)
		var ty := base_y + rng.randf_range(3.5, 16.5)
		var tz := rng.randf_range(-10.5, -0.9)
		var h := rng.randf_range(6.5, 18.0)
		var tilt := rng.randf_range(-0.14, 0.14)
		var b := Basis(Vector3(0.0, 0.0, 1.0), tilt).scaled(Vector3(1.0, h, 1.0))
		mmt.set_instance_transform(i, Transform3D(b, Vector3(tx, ty, tz)))
	root.add_child(mm_threads)

	# Luminous voice-memory beads suspended along the silver threads
	var bead_count := 160
	var mm_beads := MultiMeshInstance3D.new()
	var mmb := MultiMesh.new()
	mmb.transform_format = MultiMesh.TRANSFORM_3D
	mmb.instance_count = bead_count
	var sp := SphereMesh.new()
	sp.radius = 0.09
	sp.height = 0.18
	sp.radial_segments = 6
	sp.rings = 4
	mmb.mesh = sp

	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.92, 0.94, 1.0, 0.72)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bmat.emission_enabled = true
	bmat.emission = Color(0.84, 0.88, 1.0)
	bmat.emission_energy_multiplier = 2.0
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm_beads.material_override = bmat
	mm_beads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm_beads.multimesh = mmb

	for i in range(bead_count):
		var bx := start_x + rng.randf_range(4.0, span - 4.0)
		var by := base_y + rng.randf_range(1.2, 16.0)
		var bz := rng.randf_range(-8.5, -1.0)
		var sc := rng.randf_range(0.65, 1.55)
		mmb.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), Vector3(bx, by, bz)))
	root.add_child(mm_beads)

	return root


static func create_voice_navigation_puzzle(puzzle_id: String, stages_cfg: Array, final_bridge: Ch2Mechanics.Ch2ThreadBridge = null) -> Ch2VoiceNavigationPuzzle:
	var p := Ch2VoiceNavigationPuzzle.new()
	p.name = "VoiceNavigationPuzzle"
	p.puzzle_id = puzzle_id
	p.stages_cfg = stages_cfg
	p.final_bridge = final_bridge
	return p


static func create_mysterious_man_silhouette(pos: Vector3) -> Ch2MysteriousManSilhouette:
	var m := Ch2MysteriousManSilhouette.new()
	m.name = "MysteriousManSilhouette"
	m.position = pos
	return m


# ==============================================================================
# REGION 08 FACTORY HELPERS
# ==============================================================================

static func create_silver_observatory_backdrop(start_x: float, end_x: float, floor_y: float, tree_x: float = 1712.0) -> Ch2ObservatoryBackdrop:
	var b := Ch2ObservatoryBackdrop.new()
	b.name = "SilverObservatoryBackdrop"
	b.start_x = start_x
	b.end_x = end_x
	b.floor_y = floor_y
	b.tree_x = tree_x
	return b


static func create_constellation_reflection_puzzle(
	puzzle_id: String,
	emitter_pos: Vector3,
	lens_positions: Array[Vector3],
	constellation_pos: Vector3,
	reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null,
	secret_bridge: Ch2Mechanics.Ch2ThreadBridge = null
) -> Ch2ObservatoryConstellationPuzzle:
	var p := Ch2ObservatoryConstellationPuzzle.new()
	p.name = "ObservatoryConstellationPuzzle"
	p.puzzle_id = puzzle_id
	p.emitter_pos = emitter_pos
	p.lens_positions = lens_positions
	p.constellation_pos = constellation_pos
	p.reward_bridge = reward_bridge
	p.secret_bridge = secret_bridge
	return p


# ==============================================================================
# REGION 07 CLASSES — POSITIONAL AUDIO + VISUAL ACCESSIBILITY PUZZLE
# ==============================================================================

class Ch2VoiceThreadNode extends Area3D:
	signal chosen(stage_idx: int, is_father: bool, node_ref: Node3D)

	var stage_index: int = 0
	var is_father_voice: bool = false
	var voice_stream_key: String = "vo_ch2_distant_whisper_1"
	var whisper_subtitle_fa: String = ""
	var is_resolved: bool = false

	var _audio_3d: AudioStreamPlayer3D
	var _core: MeshInstance3D
	var _core_mat: StandardMaterial3D
	var _ripples: Array[MeshInstance3D] = []
	var _ripple_mats: Array[StandardMaterial3D] = []
	var _strands: Array[MeshInstance3D] = []
	var _light: OmniLight3D
	var _label: Label3D
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _time: float = 0.0
	var _voice_cd: float = 1.2

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 0.9, 0.0)

	func is_thread_target_available() -> bool:
		return not is_resolved and is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		_trigger_choose()

	func on_light_burst_hit() -> void:
		_trigger_choose()

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		_trigger_choose()

	func _ready() -> void:
		add_to_group("resonance_crystals")
		add_to_group("spirit_thread_targets")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.35
		cs.shape = sp
		add_child(cs)

		# Warm champagne-gold accent for father's voice (subtle visual cue!), cool violet-silver for decoys
		var base_col := Color(1.0, 0.90, 0.62) if is_father_voice else Color(0.76, 0.84, 1.0)
		var emit_col := Color(1.0, 0.86, 0.48) if is_father_voice else Color(0.68, 0.78, 1.0)

		# Hanging resonant voice threads rising into the silver forest canopy
		var strand_mat := StandardMaterial3D.new()
		strand_mat.albedo_color = Color(base_col.r, base_col.g, base_col.b, 0.72)
		strand_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		strand_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		strand_mat.emission_enabled = true
		strand_mat.emission = emit_col
		strand_mat.emission_energy_multiplier = 1.85 if is_father_voice else 1.25
		strand_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for si in range(5):
			var st := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.014
			cy.bottom_radius = 0.010
			cy.height = 8.5 + float(si % 2) * 1.6
			cy.radial_segments = 5
			st.mesh = cy
			st.position = Vector3((float(si) - 2.0) * 0.22, 4.6, -0.15 - float(si % 2) * 0.14)
			st.material_override = strand_mat
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(st)
			_strands.append(st)

		# Central suspended voice-memory crystal bead
		_core = MeshInstance3D.new()
		var csm := SphereMesh.new()
		csm.radius = 0.32
		csm.height = 0.72
		_core.mesh = csm
		_core.position = Vector3(0.0, 1.15, 0.0)
		_core_mat = StandardMaterial3D.new()
		_core_mat.albedo_color = Color(base_col.r, base_col.g, base_col.b, 0.92)
		_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_core_mat.emission_enabled = true
		_core_mat.emission = emit_col
		_core_mat.emission_energy_multiplier = 2.3 if is_father_voice else 1.5
		_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_core.material_override = _core_mat
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_core)

		# Visual Accessibility Harmonic Ripples (expanding concentric rings — warm champagne-gold for father!)
		var ripple_count := 3 if is_father_voice else 2
		for ri in range(ripple_count):
			var rm := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.56
			tm.outer_radius = 0.63
			tm.rings = 20
			rm.mesh = tm
			rm.position = Vector3(0.0, 1.15, 0.02)
			rm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(base_col.r, base_col.g, base_col.b, 0.0)
			rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			rmat.emission_enabled = true
			rmat.emission = emit_col
			rmat.emission_energy_multiplier = 2.2 if is_father_voice else 1.4
			rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rm.material_override = rmat
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(rm)
			_ripples.append(rm)
			_ripple_mats.append(rmat)

		_light = OmniLight3D.new()
		_light.light_color = emit_col
		_light.light_energy = 1.15 if is_father_voice else 0.70
		_light.omni_range = 7.5 if is_father_voice else 5.5
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 1.2, 0.3)
		add_child(_light)

		# Subtle visual accessibility whisper label (appears smoothly when Lumi is close)
		_label = Label3D.new()
		_label.text = "♪ نوای آشنای پدر" if is_father_voice else "«نجوای دوردست»"
		_label.position = Vector3(0.0, 2.25, 0.15)
		_label.font_size = 24
		_label.pixel_size = 0.0085
		_label.modulate = Color(1.0, 0.94, 0.72, 0.0) if is_father_voice else Color(0.82, 0.88, 1.0, 0.0)
		_label.outline_modulate = Color(0.04, 0.05, 0.12, 0.0)
		_label.outline_size = 5
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)

		# True 3D Positional Audio Player for spatialized voice guidance
		_audio_3d = AudioStreamPlayer3D.new()
		_audio_3d.bus = AudioManager.BUS_DIALOGUE
		_audio_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		_audio_3d.unit_size = 6.5
		_audio_3d.max_distance = 32.0
		_audio_3d.panning_strength = 1.55
		_audio_3d.max_db = -1.5 if is_father_voice else -6.5
		_audio_3d.autoplay = false
		var audio_path := "res://assets/audio/" + voice_stream_key + ".ogg"
		if ResourceLoader.exists(audio_path):
			_audio_3d.stream = load(audio_path)
		add_child(_audio_3d)
		_voice_cd = randf_range(0.6, 2.2)

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if not is_resolved and b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			b.call("set_custom_interact_prompt", "لمس «تعامل» برای دنبال کردن این صدا" if touch else "کلید [E] برای گوش سپردن و دنبال کردن این رشته")

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func _trigger_choose() -> void:
		if is_resolved:
			return
		chosen.emit(stage_index, is_father_voice, self)

	func mark_resolved(success: bool) -> void:
		is_resolved = true
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
			_player_ref.call("set_custom_interact_prompt", "")
		if _core_mat != null:
			_core_mat.emission_energy_multiplier = 3.2 if success else 0.45
		if _light != null:
			_light.light_energy = 1.8 if success else 0.25

	func _process(delta: float) -> void:
		_time += delta
		if _player_near and not is_resolved and Input.is_action_just_pressed("interact"):
			_trigger_choose()

		if _core != null:
			_core.position.y = 1.15 + sin(_time * (3.0 if is_father_voice else 2.0)) * 0.14

		var dist := 99.0
		if ForestWind.lumi_active:
			dist = Vector2(ForestWind.lumi_pos.x - global_position.x, ForestWind.lumi_pos.y - global_position.y).length()

		# Periodic 3D positional voice playback when Lumi is within hearing radius
		if not is_resolved and dist < 26.0 and not AudioManager.muted:
			_voice_cd -= delta
			if _voice_cd <= 0.0:
				_voice_cd = (6.4 if is_father_voice else 8.2) + randf_range(0.0, 1.5)
				if _audio_3d != null and _audio_3d.stream != null and not _audio_3d.playing:
					_audio_3d.pitch_scale = 1.0 if is_father_voice else randf_range(0.94, 1.06)
					_audio_3d.play()

		# Visual Accessibility: warm champagne-gold harmonic ripples & gently vibrating threads
		var near_vis := clampf(1.0 - (dist - 4.0) / 18.0, 0.0, 1.0)
		if is_resolved:
			near_vis *= 0.35
		for ri in range(_ripples.size()):
			var phase := fposmod(_time * (0.72 if is_father_voice else 0.44) + float(ri) / float(_ripples.size()), 1.0)
			var sc := lerpf(0.65, 2.75 if is_father_voice else 1.85, phase)
			_ripples[ri].scale = Vector3(sc, sc, 1.0)
			var env := sin(phase * PI) * near_vis * (0.85 if is_father_voice else 0.34)
			_ripple_mats[ri].albedo_color.a = env

		# Subtle luminous thread vibration along the father's voice strands
		if is_father_voice and near_vis > 0.05:
			for si in range(_strands.size()):
				var vib := sin(_time * 14.0 + float(si) * 1.1) * 0.045 * near_vis
				_strands[si].position.x = (float(si) - 2.0) * 0.22 + vib

		if _label != null:
			var label_a := clampf(1.0 - (dist - 3.5) / 8.5, 0.0, 1.0) * (0.95 if not is_resolved else 0.35)
			_label.visible = label_a > 0.03
			_label.modulate.a = label_a
			_label.outline_modulate.a = label_a * 0.78


class Ch2VoiceNavigationPuzzle extends Node3D:
	## 3-stage branching navigation puzzle in Region 07 where Lumi follows her father's voice
	## using positional 3D audio and/or champagne-gold harmonic visual ripples.
	var puzzle_id: String = "ch2_puzzle_6"
	var stages_cfg: Array = []
	var final_bridge: Ch2Mechanics.Ch2ThreadBridge = null

	var _stage_nodes: Array = []
	var _stage_bridges: Array[Ch2Mechanics.Ch2ThreadBridge] = []
	var _stage_done: Array[bool] = []
	var _solved: bool = false

	func _ready() -> void:
		_solved = GameState.is_puzzle_solved(puzzle_id)
		for si in range(stages_cfg.size()):
			var scfg: Dictionary = stages_cfg[si]
			var br: Ch2Mechanics.Ch2ThreadBridge = scfg.get("bridge", null)
			_stage_bridges.append(br)
			_stage_done.append(_solved)
			var nodes_for_stage: Array[Ch2VoiceThreadNode] = []
			var options: Array = scfg.get("options", [])
			for opt in options:
				var od: Dictionary = opt
				var vn := Ch2VoiceThreadNode.new()
				vn.stage_index = si
				vn.is_father_voice = bool(od.get("is_father", false))
				vn.voice_stream_key = str(od.get("stream", "vo_ch2_distant_whisper_1"))
				vn.whisper_subtitle_fa = str(od.get("whisper", ""))
				vn.position = od.get("pos", Vector3.ZERO)
				add_child(vn)
				vn.chosen.connect(_on_voice_chosen)
				if _solved:
					vn.mark_resolved(vn.is_father_voice)
				nodes_for_stage.append(vn)
			_stage_nodes.append(nodes_for_stage)
			if _solved and br != null and is_instance_valid(br):
				br.reveal_permanently()

		if _solved and final_bridge != null and is_instance_valid(final_bridge):
			final_bridge.reveal_permanently()

	func _on_voice_chosen(stage_idx: int, is_father: bool, node_ref: Node3D) -> void:
		if stage_idx < 0 or stage_idx >= _stage_done.size() or _stage_done[stage_idx]:
			return
		var wpos := node_ref.global_position + Vector3(0.0, 1.15, 0.0)
		if is_father:
			_stage_done[stage_idx] = true
			for n in _stage_nodes[stage_idx]:
				(n as Ch2VoiceThreadNode).mark_resolved((n as Ch2VoiceThreadNode).is_father_voice)
			AudioManager.play_sfx("unlock", -3.0, 1.12 + float(stage_idx) * 0.08)
			CombatVFX.spawn_flower_impact_burst(wpos, 1.45, Color(1.0, 0.92, 0.62, 1.0))
			CombatVFX.spawn_purification_butterfly(wpos, true, 14.0)
			if _stage_bridges[stage_idx] != null and is_instance_valid(_stage_bridges[stage_idx]):
				_stage_bridges[stage_idx].reveal_permanently()

			var sub := (node_ref as Ch2VoiceThreadNode).whisper_subtitle_fa
			if not sub.is_empty():
				GameState.lore_whisper.emit(sub)

			# Check if all stages are solved
			var all_done := true
			for d in _stage_done:
				if not d:
					all_done = false
					break
			if all_done and not _solved:
				_solved = true
				if final_bridge != null and is_instance_valid(final_bridge):
					final_bridge.reveal_permanently()
				GameState.mark_puzzle_solved(puzzle_id, "ردپای صدای پدر")
				GameState.lore_whisper.emit("تارهای نقره‌ای با نوای گرم پدر هم‌آوا شدند؛ پلِ ابریشمی به سوی رصدخانه‌ی نقره‌ای گشوده شد.")
		else:
			AudioManager.play_sfx("flower_chime", -7.5, 0.72)
			CombatVFX.spawn_flower_impact_burst(wpos, 0.85, Color(0.68, 0.76, 1.0, 1.0))
			var sub := (node_ref as Ch2VoiceThreadNode).whisper_subtitle_fa
			if sub.is_empty():
				sub = "این نجوا از گذشته‌ای دیگر است... به دنبال رشته‌ای با طنین گرم‌تر و حلقه‌های طلایی بگرد."
			GameState.lore_whisper.emit(sub)


class Ch2MysteriousManSilhouette extends Node3D:
	## Tall, enigmatic silhouette of an adult man standing far behind the background trees,
	## watching from the silver mist with his face completely concealed.
	var _body: Node3D
	var _cloak_mat: StandardMaterial3D
	var _rim_mat: StandardMaterial3D
	var _time: float = 0.0
	var _linger_time: float = 0.0
	var _fade: float = 1.0

	func _ready() -> void:
		_body = Node3D.new()
		add_child(_body)

		_cloak_mat = StandardMaterial3D.new()
		_cloak_mat.albedo_color = Color(0.025, 0.030, 0.058, 0.94)
		_cloak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cloak_mat.roughness = 0.92
		_cloak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Subtle cool moonlight rim behind him so the silhouette reads clearly against the forest mist
		_rim_mat = StandardMaterial3D.new()
		_rim_mat.albedo_color = Color(0.70, 0.80, 0.96, 0.24)
		_rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rim_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_rim_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_rim_mat.emission_enabled = true
		_rim_mat.emission = Color(0.66, 0.78, 0.98)
		_rim_mat.emission_energy_multiplier = 1.25
		_rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Backlit silver mist halo behind the figure
		var aura := MeshInstance3D.new()
		var aqm := QuadMesh.new()
		aqm.size = Vector2(3.6, 5.4)
		aura.mesh = aqm
		aura.position = Vector3(0.0, 2.1, -0.45)
		aura.material_override = _rim_mat
		aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(aura)

		# Long dark coat / cloak torso
		var cloak := MeshInstance3D.new()
		var ccy := CylinderMesh.new()
		ccy.top_radius = 0.36
		ccy.bottom_radius = 0.68
		ccy.height = 2.45
		ccy.radial_segments = 10
		cloak.mesh = ccy
		cloak.position = Vector3(0.0, 1.25, 0.0)
		cloak.material_override = _cloak_mat
		cloak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(cloak)

		# Broad shoulders & raised cloak collar
		var shoulders := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(1.18, 0.42, 0.46)
		shoulders.mesh = sbm
		shoulders.position = Vector3(0.0, 2.42, 0.0)
		shoulders.material_override = _cloak_mat
		shoulders.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(shoulders)

		# Deep shadowed hood / silhouette head (face completely concealed — zero eyes or facial features)
		var head := MeshInstance3D.new()
		var hsp := SphereMesh.new()
		hsp.radius = 0.34
		hsp.height = 0.76
		head.mesh = hsp
		head.position = Vector3(0.0, 2.94, 0.0)
		head.material_override = _cloak_mat
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(head)

		var hood_brim := MeshInstance3D.new()
		var hcy := CylinderMesh.new()
		hcy.top_radius = 0.24
		hcy.bottom_radius = 0.42
		hcy.height = 0.48
		hood_brim.mesh = hcy
		hood_brim.position = Vector3(0.0, 3.06, 0.08)
		hood_brim.rotation_degrees = Vector3(14.0, 0.0, 0.0)
		hood_brim.material_override = _cloak_mat
		hood_brim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(hood_brim)

	func _process(delta: float) -> void:
		_time += delta
		if _body != null:
			_body.position.y = sin(_time * 0.9) * 0.05
		if ForestWind.lumi_active:
			var dx := absf(ForestWind.lumi_pos.x - global_position.x)
			if dx < 14.0:
				_linger_time += delta
				if _linger_time > 5.5:
					_fade = maxf(0.28, _fade - delta * 0.22)
					_body.position.z = lerpf(_body.position.z, -2.4, delta * 0.35)
			else:
				_linger_time = maxf(0.0, _linger_time - delta * 0.5)
				_fade = minf(1.0, _fade + delta * 0.35)
				_body.position.z = lerpf(_body.position.z, 0.0, delta * 0.4)
		if _cloak_mat != null:
			_cloak_mat.albedo_color.a = 0.94 * _fade
		if _rim_mat != null:
			_rim_mat.albedo_color.a = (0.20 + 0.06 * sin(_time * 1.4)) * _fade


# ==============================================================================
# REGION 08 CLASSES — THE SILVER OBSERVATORY & CONSTELLATION REFLECTION PUZZLE
# ==============================================================================

class Ch2ObservatoryBackdrop extends Node3D:
	## Ancient astronomical observatory built around a giant luminous silver tree:
	## - Large arched openings revealing a deep starry night sky
	## - Rotating celestial rings around the silver tree
	## - Floating star maps & moon phase mechanisms
	## - Gently moving constellations across the open night sky
	var start_x: float = 1590.0
	var end_x: float = 1830.0
	var floor_y: float = 7.0
	var tree_x: float = 1712.0

	var _celestial_rings: Array[Node3D] = []
	var _star_maps: Array[Node3D] = []
	var _moon_discs: Array[Node3D] = []
	var _moving_constellations: Array[Node3D] = []
	var _time: float = 0.0

	func _ready() -> void:
		var silver_stone := StandardMaterial3D.new()
		silver_stone.albedo_color = Color(0.56, 0.62, 0.76)
		silver_stone.roughness = 0.88
		silver_stone.metallic = 0.0
		silver_stone.metallic_specular = 0.08
		silver_stone.emission_enabled = true
		silver_stone.emission = Color(0.18, 0.24, 0.40)
		silver_stone.emission_energy_multiplier = 0.28

		var brass_silver := StandardMaterial3D.new()
		brass_silver.albedo_color = Color(0.86, 0.84, 0.74)
		brass_silver.metallic = 0.72
		brass_silver.roughness = 0.24
		brass_silver.emission_enabled = true
		brass_silver.emission = Color(0.78, 0.84, 0.96)
		brass_silver.emission_energy_multiplier = 0.65

		var star_line_mat := StandardMaterial3D.new()
		star_line_mat.albedo_color = Color(0.84, 0.92, 1.0, 0.56)
		star_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		star_line_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		star_line_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		star_line_mat.emission_enabled = true
		star_line_mat.emission = Color(0.80, 0.90, 1.0)
		star_line_mat.emission_energy_multiplier = 1.9
		star_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# 1. Deep Star-Filled Night Sky Backdrop visible through the Observatory's Large Dome Openings
		var span := end_x - start_x
		var mid_x := (start_x + end_x) * 0.5
		var sky_backdrop := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(span + 20.0, 38.0, 0.5)
		sky_backdrop.mesh = sbm
		sky_backdrop.position = Vector3(mid_x, floor_y + 15.0, -14.5)
		var skymat := StandardMaterial3D.new()
		skymat.albedo_color = Color(0.018, 0.022, 0.068)
		skymat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sky_backdrop.material_override = skymat
		sky_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sky_backdrop)

		# Starfield (260 twinkling stars in 1 MultiMesh draw call)
		var star_mm := MultiMeshInstance3D.new()
		var smm := MultiMesh.new()
		smm.transform_format = MultiMesh.TRANSFORM_3D
		smm.instance_count = 260
		var ssp := SphereMesh.new()
		ssp.radius = 0.10
		ssp.height = 0.20
		ssp.radial_segments = 5
		ssp.rings = 3
		smm.mesh = ssp
		var rng := RandomNumberGenerator.new()
		rng.seed = 19088
		for i in range(260):
			var sx := start_x + rng.randf_range(-4.0, span + 4.0)
			var sy := floor_y + rng.randf_range(4.0, 31.0)
			var sz := rng.randf_range(-13.8, -11.6)
			var sc := rng.randf_range(0.55, 1.75)
			smm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), Vector3(sx, sy, sz)))
		star_mm.multimesh = smm
		star_mm.material_override = star_line_mat
		star_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(star_mm)

		# 2. Giant Silver Tree at the Heart of the Observatory
		var giant_tree := Ch2AncientWhiteTree.new()
		giant_tree.name = "GiantObservatorySilverTree"
		giant_tree.position = Vector3(tree_x, floor_y - 3.5, -5.6)
		giant_tree.tree_height = 28.5
		giant_tree.trunk_radius = 2.05
		giant_tree.lean_dir = 1.0
		giant_tree.tree_seed = 1988
		giant_tree.is_hero_tree = true
		add_child(giant_tree)

		# 3. Grand Observatory Pillars & Large Arched Sky Openings
		var x := start_x + 14.0
		var pidx := 0
		while x < end_x - 10.0:
			var col := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.58
			cy.bottom_radius = 0.78
			cy.height = 24.0
			cy.radial_segments = 10
			col.mesh = cy
			col.position = Vector3(x, floor_y + 9.5, -5.2)
			col.material_override = silver_stone
			col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			col.visibility_range_end = 115.0
			add_child(col)

			# Huge open dome arch rib revealing the night sky between pillars
			var arch := MeshInstance3D.new()
			var atm := TorusMesh.new()
			atm.inner_radius = 8.4
			atm.outer_radius = 8.95
			atm.rings = 24
			arch.mesh = atm
			arch.position = Vector3(x + 11.0, floor_y + 17.5, -5.2)
			arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			arch.material_override = silver_stone
			arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arch.visibility_range_end = 115.0
			add_child(arch)

			x += 22.0
			pidx += 1

		# 4. Rotating Celestial Rings encircling the Giant Silver Tree & Observatory Dome
		var ring_configs := [
			[Vector3(tree_x, floor_y + 11.8, -5.6), 9.6, 0.24, Vector3(24.0, 0.0, 12.0)],
			[Vector3(tree_x, floor_y + 11.8, -5.6), 12.2, 0.20, Vector3(-18.0, 22.0, -14.0)],
			[Vector3(tree_x, floor_y + 12.4, -5.6), 15.0, 0.26, Vector3(12.0, -15.0, 8.0)],
			[Vector3(start_x + 56.0, floor_y + 12.0, -6.2), 6.2, 0.18, Vector3(18.0, 12.0, 0.0)],
			[Vector3(end_x - 52.0, floor_y + 12.5, -6.2), 6.6, 0.18, Vector3(-16.0, -10.0, 0.0)],
		]
		for rc in ring_configs:
			var r_pivot := Node3D.new()
			r_pivot.position = rc[0]
			r_pivot.rotation_degrees = rc[3]
			var rmi := MeshInstance3D.new()
			var rtm := TorusMesh.new()
			var rad: float = float(rc[1])
			var thick: float = float(rc[2])
			rtm.inner_radius = rad - thick
			rtm.outer_radius = rad
			rtm.rings = 32
			rmi.mesh = rtm
			rmi.material_override = brass_silver
			rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			r_pivot.add_child(rmi)
			add_child(r_pivot)
			_celestial_rings.append(r_pivot)

		# 5. Floating Star Maps hovering gently throughout the observatory
		var map_positions := [
			Vector3(1622.0, floor_y + 6.2, -2.6),
			Vector3(1660.0, floor_y + 8.4, -3.0),
			Vector3(1700.0, floor_y + 9.2, -3.2),
			Vector3(1748.0, floor_y + 8.0, -2.8),
			Vector3(1792.0, floor_y + 6.8, -2.6),
		]
		for mp in map_positions:
			var sm_node := _build_floating_star_map(mp, star_line_mat)
			add_child(sm_node)
			_star_maps.append(sm_node)

		# 6. Moon Phase Mechanisms (sculpted 5-phase lunar dial bar in the observatory gallery)
		var moon_center := Vector3(1676.0, floor_y + 13.4, -4.6)
		for mi in range(5):
			var disc_root := Node3D.new()
			disc_root.position = moon_center + Vector3((float(mi) - 2.0) * 3.4, sin(float(mi) * 0.8) * 0.6, 0.0)
			var disc := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.72
			sp.height = 1.44
			disc.mesh = sp
			disc.scale = Vector3(1.0, 1.0, 0.18)
			var mmat := StandardMaterial3D.new()
			var lum := 0.25 + 0.75 * absf(float(mi - 2) / 2.0 - 1.0)
			mmat.albedo_color = Color(0.88 * lum, 0.92 * lum, 1.0 * lum)
			mmat.emission_enabled = true
			mmat.emission = Color(0.84, 0.92, 1.0)
			mmat.emission_energy_multiplier = 0.4 + lum * 1.8
			mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			disc.material_override = mmat
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			disc_root.add_child(disc)
			var frame := MeshInstance3D.new()
			var ftm := TorusMesh.new()
			ftm.inner_radius = 0.84
			ftm.outer_radius = 0.92
			frame.mesh = ftm
			frame.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			frame.material_override = brass_silver
			frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			disc_root.add_child(frame)
			add_child(disc_root)
			_moon_discs.append(disc_root)

		# 7. Beautiful Moving Constellations drifting slowly across the open night sky
		var const_centers := [
			Vector3(1632.0, floor_y + 18.5, -10.4),
			Vector3(1678.0, floor_y + 21.0, -10.8),
			Vector3(1764.0, floor_y + 19.6, -10.4),
			Vector3(1804.0, floor_y + 17.8, -10.6),
		]
		for ci in range(const_centers.size()):
			var cn := _build_moving_constellation(const_centers[ci], ci, star_line_mat)
			add_child(cn)
			_moving_constellations.append(cn)

	func _build_floating_star_map(pos: Vector3, mat: Material) -> Node3D:
		var root := Node3D.new()
		root.position = pos
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.45
		tm.outer_radius = 1.54
		ring.mesh = tm
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ring.material_override = mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)

		var inner := MeshInstance3D.new()
		var itm := TorusMesh.new()
		itm.inner_radius = 0.78
		itm.outer_radius = 0.84
		inner.mesh = itm
		inner.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		inner.material_override = mat
		inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inner)

		for si in range(6):
			var ang := float(si) * TAU / 6.0
			var star := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.08
			sp.height = 0.16
			star.mesh = sp
			star.position = Vector3(cos(ang) * 1.12, sin(ang) * 1.12, 0.0)
			star.material_override = mat
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(star)
		return root

	func _build_moving_constellation(pos: Vector3, variant: int, mat: Material) -> Node3D:
		var root := Node3D.new()
		root.position = pos
		var pts: Array[Vector3] = []
		if variant % 2 == 0:
			pts = [Vector3(-2.6, 0.6, 0), Vector3(-0.8, 1.8, 0), Vector3(1.1, 0.9, 0), Vector3(2.8, 2.0, 0), Vector3(1.6, -0.9, 0)]
		else:
			pts = [Vector3(-2.4, -0.8, 0), Vector3(-0.9, 1.2, 0), Vector3(0.8, 1.6, 0), Vector3(2.4, 0.2, 0), Vector3(0.4, -1.2, 0)]
		for i in range(pts.size()):
			var star := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.14
			sp.height = 0.28
			star.mesh = sp
			star.position = pts[i]
			star.material_override = mat
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(star)
			if i > 0:
				var seg := _make_beam_segment(pts[i - 1], pts[i], 0.025, mat)
				root.add_child(seg)
		return root

	func _make_beam_segment(a: Vector3, b: Vector3, rad: float, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var diff := b - a
		var len_v := maxf(0.05, diff.length())
		var cy := CylinderMesh.new()
		cy.top_radius = rad
		cy.bottom_radius = rad
		cy.height = len_v
		cy.radial_segments = 5
		mi.mesh = cy
		mi.position = (a + b) * 0.5
		mi.rotation = Vector3(0.0, 0.0, atan2(diff.y, diff.x) - PI * 0.5)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return mi

	func _process(delta: float) -> void:
		_time += delta
		for i in range(_celestial_rings.size()):
			var spd := 0.14 + float(i % 3) * 0.07
			var dir := 1.0 if i % 2 == 0 else -1.0
			_celestial_rings[i].rotation.y += delta * spd * dir
			_celestial_rings[i].rotation.z += delta * spd * 0.35 * dir
		for i in range(_star_maps.size()):
			_star_maps[i].rotation.z += delta * (0.28 if i % 2 == 0 else -0.24)
			_star_maps[i].position.y += sin(_time * 1.4 + float(i)) * delta * 0.12
		for i in range(_moon_discs.size()):
			_moon_discs[i].rotation.y = sin(_time * 0.6 + float(i) * 0.9) * 0.45
		for i in range(_moving_constellations.size()):
			_moving_constellations[i].position.x += sin(_time * 0.22 + float(i) * 1.7) * delta * 0.35
			_moving_constellations[i].position.y += cos(_time * 0.18 + float(i) * 1.3) * delta * 0.22


class Ch2ObservatoryLensNode extends Area3D:
	## Interactive Astronomical Glass Lens / Reflective Crystal Mirror for the Region 08
	## Constellation Reflection Puzzle. Can be aligned via [E], Spirit Orb, Light Burst,
	## Resonance Pulse, or Silver Reflection!
	signal lens_changed(lens_index: int)

	var lens_index: int = 0
	var is_mirror: bool = false
	var target_state: int = 1
	var current_state: int = 0
	var is_energized: bool = false

	var _gimbal: Node3D
	var _glass_mat: StandardMaterial3D
	var _frame_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _time: float = 0.0

	func is_aligned() -> bool:
		return current_state == target_state

	func is_reflection_target_available() -> bool:
		return (not is_aligned() or not is_energized) and is_visible_in_tree()

	func on_silver_reflection_hit() -> void:
		align_and_energize()

	func on_light_burst_hit() -> void:
		cycle_alignment()

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		cycle_alignment()

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 1.3, 0.0)

	func is_thread_target_available() -> bool:
		return not is_aligned() and is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		cycle_alignment()

	func _ready() -> void:
		add_to_group("reflection_crystals")
		add_to_group("resonance_crystals")
		add_to_group("spirit_thread_targets")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.35
		cs.shape = sp
		add_child(cs)

		# Brass-and-silver astronomical pedestal
		var ped := MeshInstance3D.new()
		var pcy := CylinderMesh.new()
		pcy.top_radius = 0.22
		pcy.bottom_radius = 0.36
		pcy.height = 1.25
		ped.mesh = pcy
		ped.position = Vector3(0.0, 0.62, 0.0)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.56, 0.60, 0.72)
		pmat.metallic = 0.45
		pmat.roughness = 0.35
		ped.material_override = pmat
		ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ped)

		_gimbal = Node3D.new()
		_gimbal.position = Vector3(0.0, 1.65, 0.0)
		add_child(_gimbal)

		_frame_mat = StandardMaterial3D.new()
		_frame_mat.albedo_color = Color(0.84, 0.86, 0.94)
		_frame_mat.metallic = 0.7
		_frame_mat.roughness = 0.22
		_frame_mat.emission_enabled = true
		_frame_mat.emission = Color(0.72, 0.86, 1.0)
		_frame_mat.emission_energy_multiplier = 0.8

		var outer_ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.76
		tm.outer_radius = 0.88
		outer_ring.mesh = tm
		outer_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		outer_ring.material_override = _frame_mat
		outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gimbal.add_child(outer_ring)

		# Glass Astronomical Lens OR Reflective Crystal Mirror core
		var glass := MeshInstance3D.new()
		if is_mirror:
			var pr := PrismMesh.new()
			pr.size = Vector3(1.18, 1.38, 0.24)
			glass.mesh = pr
		else:
			var gsp := SphereMesh.new()
			gsp.radius = 0.74
			gsp.height = 1.48
			glass.mesh = gsp
			glass.scale = Vector3(1.0, 1.0, 0.22)
		_glass_mat = StandardMaterial3D.new()
		_glass_mat.albedo_color = Color(0.74, 0.92, 1.0, 0.62)
		_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_mat.emission_enabled = true
		_glass_mat.emission = Color(0.68, 0.88, 1.0)
		_glass_mat.emission_energy_multiplier = 1.4
		_glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glass.material_override = _glass_mat
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gimbal.add_child(glass)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.76, 0.92, 1.0)
		_light.light_energy = 0.95
		_light.omni_range = 7.5
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 1.65, 0.4)
		add_child(_light)

		_refresh_visuals()

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if not is_aligned() and b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			var label_kind := "آینه‌ی بلوری" if is_mirror else "عدسی نجومی"
			b.call("set_custom_interact_prompt", "لمس «تعامل» برای تنظیم %s" % label_kind if touch else "کلید [E] یا گوی روح (J) برای تنظیم %s" % label_kind)

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func align_and_energize() -> void:
		current_state = target_state
		is_energized = true
		_refresh_visuals()
		AudioManager.play_sfx("silver_reflection", -3.0, 1.12 + float(lens_index) * 0.08)
		CombatVFX.spawn_silver_reflection_burst(global_position + Vector3(0.0, 1.65, 0.0))
		lens_changed.emit(lens_index)

	func cycle_alignment() -> void:
		if is_aligned():
			is_energized = true
		else:
			current_state = (current_state + 1) % 3
			if is_aligned():
				is_energized = true
		_refresh_visuals()
		AudioManager.play_sfx("flower_chime", -4.0, 1.0 + float(current_state) * 0.14)
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 1.65, 0.0), 1.1, Color(0.88, 0.96, 1.0, 1.0))
		if is_aligned() and _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
			_player_ref.call("set_custom_interact_prompt", "")
		lens_changed.emit(lens_index)

	func force_solved() -> void:
		current_state = target_state
		is_energized = true
		_refresh_visuals()

	func _refresh_visuals() -> void:
		var aligned := is_aligned()
		if _glass_mat != null:
			_glass_mat.albedo_color = Color(1.0, 0.95, 0.74, 0.84) if aligned else Color(0.74, 0.90, 1.0, 0.56)
			_glass_mat.emission = Color(1.0, 0.90, 0.58) if aligned else Color(0.68, 0.88, 1.0)
			_glass_mat.emission_energy_multiplier = 2.8 if aligned else 1.25
		if _frame_mat != null:
			_frame_mat.emission = Color(1.0, 0.92, 0.64) if aligned else Color(0.72, 0.86, 1.0)
			_frame_mat.emission_energy_multiplier = 1.9 if aligned else 0.75
		if _light != null:
			_light.light_color = Color(1.0, 0.92, 0.66) if aligned else Color(0.76, 0.92, 1.0)
			_light.light_energy = 1.85 if aligned else 0.9

	func _process(delta: float) -> void:
		_time += delta
		if _player_near and Input.is_action_just_pressed("interact"):
			cycle_alignment()
		if _gimbal != null:
			var target_deg := -32.0 if current_state == 0 else (0.0 if current_state == 1 else 32.0)
			_gimbal.rotation_degrees.z = lerpf(_gimbal.rotation_degrees.z, target_deg, minf(1.0, delta * 7.0))
			_gimbal.position.y = 1.65 + sin(_time * 2.2 + float(lens_index)) * 0.08


class Ch2CrescentThreeLinesConstellation extends Node3D:
	## Iconic Mother's Necklace Constellation in the open Silver Observatory sky:
	## A radiant Crescent Moon crossed by three vertical lines!
	var _mats: Array[StandardMaterial3D] = []
	var _glow_amount: float = 0.14
	var _target_glow: float = 0.14
	var _light: OmniLight3D
	var _time: float = 0.0

	func _ready() -> void:
		var line_mat := StandardMaterial3D.new()
		line_mat.albedo_color = Color(0.92, 0.95, 1.0, 0.18)
		line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		line_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		line_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		line_mat.emission_enabled = true
		line_mat.emission = Color(1.0, 0.93, 0.72)
		line_mat.emission_energy_multiplier = 0.6
		line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats.append(line_mat)

		# Crescent Moon arc (11 glowing stars connected in an open crescent facing right)
		var crescent_pts: Array[Vector3] = []
		var arc_steps := 10
		var rad := 3.6
		for i in range(arc_steps + 1):
			var t := float(i) / float(arc_steps)
			var ang := lerpf(PI * 0.28, PI * 1.72, t)
			crescent_pts.append(Vector3(cos(ang) * rad, sin(ang) * rad, 0.0))

		for i in range(crescent_pts.size()):
			_add_star(crescent_pts[i], 0.22 if (i == 0 or i == arc_steps or i == 5) else 0.16, line_mat)
			if i > 0:
				_add_segment(crescent_pts[i - 1], crescent_pts[i], 0.07, line_mat)

		# Three Vertical Lines crossing the Crescent (Mother's Necklace crest!)
		var line_xs := [-1.45, 0.0, 1.45]
		var line_hs := [3.9, 4.85, 3.9]
		for li in range(3):
			var lx: float = float(line_xs[li])
			var lh: float = float(line_hs[li])
			var p_top := Vector3(lx, lh, 0.05)
			var p_mid := Vector3(lx, 0.0, 0.05)
			var p_bot := Vector3(lx, -lh, 0.05)
			_add_star(p_top, 0.22, line_mat)
			_add_star(p_mid, 0.18, line_mat)
			_add_star(p_bot, 0.22, line_mat)
			_add_segment(p_bot, p_top, 0.075, line_mat)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.94, 0.74)
		_light.light_energy = 0.2
		_light.omni_range = 24.0
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 0.0, 3.5)
		add_child(_light)

	func _add_star(pos: Vector3, r: float, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = r
		sp.height = r * 2.0
		sp.radial_segments = 8
		sp.rings = 5
		mi.mesh = sp
		mi.position = pos
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	func _add_segment(a: Vector3, b: Vector3, rad: float, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var diff := b - a
		var cy := CylinderMesh.new()
		cy.top_radius = rad
		cy.bottom_radius = rad
		cy.height = maxf(0.05, diff.length())
		cy.radial_segments = 6
		mi.mesh = cy
		mi.position = (a + b) * 0.5
		mi.rotation = Vector3(0.0, 0.0, atan2(diff.y, diff.x) - PI * 0.5)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	func set_illuminated(active: bool) -> void:
		_target_glow = 1.0 if active else 0.14

	func _process(delta: float) -> void:
		_time += delta
		_glow_amount = move_toward(_glow_amount, _target_glow, delta * 0.85)
		var pulse := 0.90 + 0.10 * sin(_time * 2.4)
		for m in _mats:
			m.albedo_color.a = clampf(_glow_amount * 0.96 * pulse, 0.12, 1.0)
			m.emission_energy_multiplier = lerpf(0.55, 3.6, _glow_amount) * pulse
		if _light != null:
			_light.light_energy = lerpf(0.15, 2.2, _glow_amount) * pulse


class Ch2ObservatoryConstellationPuzzle extends Node3D:
	signal constellation_aligned(constellation_node: Node3D)

	var puzzle_id: String = "ch2_puzzle_7"
	var emitter_pos: Vector3 = Vector3.ZERO
	var lens_positions: Array[Vector3] = []
	var constellation_pos: Vector3 = Vector3.ZERO
	var reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null
	var secret_bridge: Ch2Mechanics.Ch2ThreadBridge = null

	var _lenses: Array[Ch2ObservatoryLensNode] = []
	var _beams: Array[MeshInstance3D] = []
	var _constellation: Ch2CrescentThreeLinesConstellation
	var _solved: bool = false

	func _ready() -> void:
		_solved = GameState.is_puzzle_solved(puzzle_id)

		# Astral Mirror Emitter sending magical energy orbs that Lumi can reflect via Silver Reflection!
		var emitter := Ch2MemoryVision.create_mirror_emitter(emitter_pos, Vector3(-1.0, -0.08, 0.0), 2.9)
		add_child(emitter)

		# Create the 3 astronomical lenses & reflective crystal mirrors
		for i in range(lens_positions.size()):
			var ln := Ch2ObservatoryLensNode.new()
			ln.lens_index = i
			ln.is_mirror = (i == 1)
			ln.current_state = 1 if _solved else (0 if i % 2 == 0 else 2)
			ln.target_state = 1
			ln.position = lens_positions[i]
			add_child(ln)
			ln.lens_changed.connect(_on_lens_changed)
			_lenses.append(ln)

		# Create the Crescent Crossed by Three Vertical Lines constellation in the open dome sky
		_constellation = Ch2CrescentThreeLinesConstellation.new()
		_constellation.position = constellation_pos
		add_child(_constellation)

		# Create glowing astral beam segments connecting Emitter -> Lens 1 -> Mirror 2 -> Lens 3 -> Constellation
		var beam_mat := StandardMaterial3D.new()
		beam_mat.albedo_color = Color(1.0, 0.94, 0.74, 0.85)
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		beam_mat.emission_enabled = true
		beam_mat.emission = Color(1.0, 0.90, 0.60)
		beam_mat.emission_energy_multiplier = 3.0
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var chain_pts: Array[Vector3] = [emitter_pos]
		for lp in lens_positions:
			chain_pts.append(lp + Vector3(0.0, 1.65, 0.0))
		chain_pts.append(constellation_pos)

		for bi in range(chain_pts.size() - 1):
			var bm := _make_beam(chain_pts[bi], chain_pts[bi + 1], beam_mat)
			bm.visible = _solved
			add_child(bm)
			_beams.append(bm)

		if _solved:
			for ln in _lenses:
				ln.force_solved()
			_constellation.set_illuminated(true)
			if reward_bridge != null and is_instance_valid(reward_bridge):
				reward_bridge.reveal_permanently()
			if secret_bridge != null and is_instance_valid(secret_bridge):
				secret_bridge.reveal_permanently()

	func _make_beam(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var diff := b - a
		var cy := CylinderMesh.new()
		cy.top_radius = 0.09
		cy.bottom_radius = 0.09
		cy.height = maxf(0.1, diff.length())
		cy.radial_segments = 6
		mi.mesh = cy
		mi.position = (a + b) * 0.5
		mi.rotation = Vector3(0.0, 0.0, atan2(diff.y, diff.x) - PI * 0.5)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return mi

	func _on_lens_changed(_idx: int) -> void:
		if _solved:
			return
		var aligned_count := 0
		for i in range(_lenses.size()):
			if _lenses[i].is_aligned():
				aligned_count += 1
				if i < _beams.size():
					_beams[i].visible = true
			else:
				if i < _beams.size():
					_beams[i].visible = false

		if aligned_count >= _lenses.size():
			_solved = true
			for b in _beams:
				b.visible = true
			_constellation.set_illuminated(true)
			AudioManager.play_sfx("unlock", -1.5, 1.04)
			AudioManager.play_sfx("silver_reflection", -2.5, 1.18)
			CombatVFX.spawn_light_explosion_wave(constellation_pos, 6.5)
			if reward_bridge != null and is_instance_valid(reward_bridge):
				reward_bridge.reveal_permanently()
			if secret_bridge != null and is_instance_valid(secret_bridge):
				secret_bridge.reveal_permanently()
			GameState.mark_puzzle_solved(puzzle_id, "تراز صورتِ فلکی رصدخانه‌ی نقره‌ای")
			constellation_aligned.emit(_constellation)
		else:
			GameState.lore_whisper.emit("عدسی‌های نجومی تراز شده: %d از %d" % [aligned_count, _lenses.size()])
