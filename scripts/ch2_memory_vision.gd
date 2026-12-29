class_name Ch2MemoryVision
extends RefCounted
## Section 10 (Memory Vision) & Section 11 (Silver Reflection) interactive world elements for Chapter 02:
## - Invisible Memory Platforms (solid & glowing only while Memory Vision is active, with gentle grace fade)
## - Hidden Messages (Persian poetic clues revealed during Memory Vision)
## - Trapped Memory Echoes (collectible trapped memories revealed in Memory Vision)
## - Ghostly Footprints (luminous spectral trail leading to secret platforms & doors)
## - Secret Memory Doors (ancient concealed doorways unlocked during Memory Vision)
## - Forgotten Architectural Structures (ghostly arches & astrolabe colonnades)
## - Faint Silhouettes of Past Events (ethereal spectral memories of Arachna & past spirits)
## - Memory Energy Lanterns (ensures required Memory Vision puzzles remain solvable if energy depletes)
## - Silver Reflection Crystal Mechanisms & Mirror Projectile Emitters (Section 11)


static func create_invisible_platform(pos: Vector3, width: float = 4.6) -> StaticBody3D:
	var p := Ch2InvisibleMemoryPlatform.new()
	p.position = pos
	p.platform_width = width
	return p


static func create_hidden_message(pos: Vector3, title_fa: String, message_fa: String) -> Area3D:
	var m := Ch2HiddenMemoryMessage.new()
	m.position = pos
	m.title_fa = title_fa
	m.message_fa = message_fa
	return m


static func create_trapped_memory_echo(pos: Vector3, echo_id: String, whisper_fa: String) -> Area3D:
	var e := Ch2TrappedMemoryEcho.new()
	e.position = pos
	e.echo_id = echo_id
	e.whisper_fa = whisper_fa
	return e


static func create_ghostly_footprints(start_pos: Vector3, step_offsets: Array[Vector3]) -> Node3D:
	var fp := Ch2GhostlyFootprints.new()
	fp.position = start_pos
	fp.step_offsets = step_offsets
	return fp


static func create_secret_door(pos: Vector3, door_id: String, secret_name_fa: String, secret_desc_fa: String, reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null) -> Area3D:
	var d := Ch2SecretMemoryDoor.new()
	d.position = pos
	d.door_id = door_id
	d.secret_name_fa = secret_name_fa
	d.secret_desc_fa = secret_desc_fa
	d.reward_bridge = reward_bridge
	return d


static func create_forgotten_structure(pos: Vector3, arch_width: float = 5.4, arch_height: float = 6.2) -> Node3D:
	var s := Ch2ForgottenStructure.new()
	s.position = pos
	s.arch_width = arch_width
	s.arch_height = arch_height
	return s


static func create_past_event_silhouette(pos: Vector3, caption_fa: String = "", dual_figures: bool = true) -> Node3D:
	var s := Ch2PastEventSilhouette.new()
	s.position = pos
	s.caption_fa = caption_fa
	s.dual_figures = dual_figures
	return s


static func create_energy_lantern(pos: Vector3) -> Area3D:
	var l := Ch2MemoryEnergyLantern.new()
	l.position = pos
	return l


static func create_reflection_crystal(pos: Vector3, crystal_id: String, whisper_fa: String, reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null) -> Area3D:
	var c := Ch2ReflectionCrystal.new()
	c.position = pos
	c.crystal_id = crystal_id
	c.whisper_fa = whisper_fa
	c.reward_bridge = reward_bridge
	return c


static func create_mirror_emitter(pos: Vector3, aim_dir: Vector3 = Vector3(-1.0, 0.0, 0.0), fire_interval: float = 2.8) -> Node3D:
	var e := Ch2MirrorProjectileEmitter.new()
	e.position = pos
	e.aim_dir = aim_dir
	e.fire_interval = fire_interval
	return e


# ==============================================================================
# 1. INVISIBLE MEMORY PLATFORM (solid & glowing while Memory Vision is active)
# ==============================================================================
class Ch2InvisibleMemoryPlatform extends StaticBody3D:
	var platform_width: float = 4.6

	var _col: CollisionShape3D
	var _deck: MeshInstance3D
	var _rim: MeshInstance3D
	var _deck_mat: StandardMaterial3D
	var _rim_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _reveal: float = 0.0
	var _grace_timer: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(platform_width, 0.42, 2.3)
		_col.shape = box
		_col.disabled = true
		add_child(_col)

		_deck = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(platform_width, 0.24, 2.05)
		_deck.mesh = bm
		_deck_mat = StandardMaterial3D.new()
		_deck_mat.albedo_color = Color(0.88, 0.94, 1.0, 0.0)
		_deck_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_deck_mat.emission_enabled = true
		_deck_mat.emission = Color(0.95, 0.88, 0.62)
		_deck_mat.emission_energy_multiplier = 1.65
		_deck_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_deck.material_override = _deck_mat
		_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_deck)

		_rim = MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(platform_width + 0.14, 0.08, 2.18)
		_rim.mesh = rm
		_rim.position = Vector3(0.0, 0.12, 0.0)
		_rim_mat = StandardMaterial3D.new()
		_rim_mat.albedo_color = Color(1.0, 0.91, 0.58, 0.0)
		_rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rim_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_rim_mat.emission_enabled = true
		_rim_mat.emission = Color(1.0, 0.89, 0.54)
		_rim_mat.emission_energy_multiplier = 2.4
		_rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_rim.material_override = _rim_mat
		_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_rim)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.90, 0.62)
		_light.light_energy = 0.0
		_light.omni_range = 6.2
		_light.light_cull_mask = 1
		add_child(_light)

	func _process(delta: float) -> void:
		_time += delta
		var mv_active := GameState.is_memory_vision_active()
		if mv_active:
			_grace_timer = 1.15
		elif _grace_timer > 0.0:
			_grace_timer = maxf(0.0, _grace_timer - delta)

		var target := 1.0 if mv_active else (0.55 if _grace_timer > 0.0 else 0.0)
		_reveal = move_toward(_reveal, target, delta * (3.2 if target > _reveal else 1.8))

		var solid := _reveal > 0.22
		if _col != null:
			_col.disabled = not solid

		var shimmer := 0.88 + 0.12 * sin(_time * 3.8 + position.x)
		if not mv_active and _grace_timer > 0.0:
			shimmer *= 0.55 + 0.45 * absf(sin(_time * 14.0))

		if _deck_mat != null:
			# Very faint 4% spectral hint when hidden so observant explorers sense a secret
			_deck_mat.albedo_color.a = maxf(0.035, _reveal * 0.58 * shimmer)
		if _rim_mat != null:
			_rim_mat.albedo_color.a = maxf(0.06, _reveal * 0.86 * shimmer)
		if _light != null:
			_light.light_energy = _reveal * 0.92 * shimmer


# ==============================================================================
# 2. HIDDEN MESSAGE (Persian poetic clues revealed in Memory Vision)
# ==============================================================================
class Ch2HiddenMemoryMessage extends Area3D:
	var title_fa: String = "نجوای فراموش‌شده"
	var message_fa: String = ""

	var _glyph: MeshInstance3D
	var _glyph_mat: StandardMaterial3D
	var _ring: MeshInstance3D
	var _ring_mat: StandardMaterial3D
	var _label: Label3D
	var _reveal: float = 0.0
	var _whispered: bool = false
	var _player_inside: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.6
		cs.shape = sp
		add_child(cs)
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = true
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = false
		)

		_glyph = MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.45, 0.72, 0.14)
		_glyph.mesh = pr
		_glyph_mat = StandardMaterial3D.new()
		_glyph_mat.albedo_color = Color(1.0, 0.93, 0.68, 0.0)
		_glyph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glyph_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_glyph_mat.emission_enabled = true
		_glyph_mat.emission = Color(1.0, 0.88, 0.54)
		_glyph_mat.emission_energy_multiplier = 2.2
		_glyph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glyph.material_override = _glyph_mat
		_glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_glyph)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.56
		tm.outer_radius = 0.63
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.albedo_color = Color(0.86, 0.93, 1.0, 0.0)
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ring_mat.emission_enabled = true
		_ring_mat.emission = Color(0.82, 0.91, 1.0)
		_ring_mat.emission_energy_multiplier = 1.9
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = _ring_mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)

		_label = Label3D.new()
		_label.text = title_fa
		_label.position = Vector3(0.0, 1.15, 0.15)
		_label.font_size = 28
		_label.pixel_size = 0.009
		_label.modulate = Color(1.0, 0.95, 0.78, 0.0)
		_label.outline_modulate = Color(0.04, 0.06, 0.12, 0.0)
		_label.outline_size = 6
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)

	func _process(delta: float) -> void:
		_time += delta
		var target := 1.0 if GameState.is_memory_vision_active() else 0.0
		_reveal = move_toward(_reveal, target, delta * 2.6)
		if _glyph != null:
			_glyph.visible = _reveal > 0.02
			_glyph.rotation.y += delta * 1.1
			_glyph.position.y = sin(_time * 2.4) * 0.14
			_glyph_mat.albedo_color.a = _reveal * 0.88
		if _ring != null:
			_ring.visible = _reveal > 0.02
			_ring.rotation.z -= delta * 0.85
			_ring_mat.albedo_color.a = _reveal * 0.72
		if _label != null:
			_label.visible = _reveal > 0.05
			_label.modulate.a = _reveal * 0.95
			_label.outline_modulate.a = _reveal * 0.75

		if _player_inside and _reveal > 0.55 and not _whispered and not message_fa.is_empty():
			_whispered = true
			AudioManager.play_sfx("flower_chime", -6.0, 1.32)
			GameState.lore_whisper.emit(title_fa + ": " + message_fa)


# ==============================================================================
# 3. TRAPPED MEMORY ECHO (collectible trapped memories revealed in Memory Vision)
# ==============================================================================
class Ch2TrappedMemoryEcho extends Area3D:
	var echo_id: String = ""
	var whisper_fa: String = ""

	var _collected: bool = false
	var _orb: MeshInstance3D
	var _orb_mat: StandardMaterial3D
	var _shell: MeshInstance3D
	var _shell_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _reveal: float = 0.0
	var _player_inside: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		if not echo_id.is_empty() and GameState.has_secret(echo_id):
			_collected = true
			visible = false
			return
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.95
		cs.shape = sp
		add_child(cs)
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = true
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = false
		)

		_orb = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.34
		sm.height = 0.68
		_orb.mesh = sm
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.albedo_color = Color(1.0, 0.94, 0.72, 0.0)
		_orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_orb_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_orb_mat.emission_enabled = true
		_orb_mat.emission = Color(1.0, 0.88, 0.52)
		_orb_mat.emission_energy_multiplier = 2.6
		_orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_orb.material_override = _orb_mat
		_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_orb)

		_shell = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.52
		tm.outer_radius = 0.58
		_shell.mesh = tm
		_shell_mat = StandardMaterial3D.new()
		_shell_mat.albedo_color = Color(0.86, 0.93, 1.0, 0.0)
		_shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shell_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_shell_mat.emission_enabled = true
		_shell_mat.emission = Color(0.84, 0.92, 1.0)
		_shell_mat.emission_energy_multiplier = 2.0
		_shell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shell.material_override = _shell_mat
		_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_shell)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.91, 0.62)
		_light.light_energy = 0.0
		_light.omni_range = 6.5
		_light.light_cull_mask = 1
		add_child(_light)

	func _process(delta: float) -> void:
		if _collected:
			return
		_time += delta
		var target := 1.0 if GameState.is_memory_vision_active() else 0.0
		_reveal = move_toward(_reveal, target, delta * 2.8)
		if _orb != null:
			_orb.visible = _reveal > 0.02
			_orb.position.y = sin(_time * 2.8) * 0.16
			_orb_mat.albedo_color.a = _reveal * 0.92
		if _shell != null:
			_shell.visible = _reveal > 0.02
			_shell.rotation.y += delta * 1.4
			_shell.rotation.x = sin(_time * 1.8) * 0.55
			_shell_mat.albedo_color.a = _reveal * 0.78
		if _light != null:
			_light.light_energy = _reveal * 1.35

		if _player_inside and _reveal > 0.45:
			_collect()

	func _collect() -> void:
		_collected = true
		visible = false
		GameState.set_energy(GameState.max_energy)
		GameState.add_ultimate(22.0)
		CombatVFX.spawn_flower_impact_burst(global_position, 1.35, Color(1.0, 0.94, 0.74, 1.0))
		CombatVFX.spawn_purification_butterfly(global_position, true, 16.0)
		AudioManager.play_sfx("unlock", -4.0, 1.22)
		if not echo_id.is_empty():
			GameState.discover_secret(echo_id, "خاطره‌ی اسیر", whisper_fa)
		elif not whisper_fa.is_empty():
			GameState.lore_whisper.emit(whisper_fa)


# ==============================================================================
# 4. GHOSTLY FOOTPRINTS (spectral trail guiding Lumi to secrets & platforms)
# ==============================================================================
class Ch2GhostlyFootprints extends Node3D:
	var step_offsets: Array[Vector3] = []

	var _steps: Array[MeshInstance3D] = []
	var _mats: Array[StandardMaterial3D] = []
	var _reveal: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.06
		sm.radial_segments = 8
		sm.rings = 4
		for i in range(step_offsets.size()):
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.position = step_offsets[i]
			mi.scale = Vector3(1.55, 0.45, 0.85)
			mi.rotation_degrees = Vector3(0.0, 0.0, 8.0 if (i % 2 == 0) else -8.0)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.92, 0.96, 1.0, 0.0)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.90, 0.58) if (i % 2 == 0) else Color(0.84, 0.93, 1.0)
			mat.emission_energy_multiplier = 2.2
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			add_child(mi)
			_steps.append(mi)
			_mats.append(mat)

	func _process(delta: float) -> void:
		_time += delta
		var target := 1.0 if GameState.is_memory_vision_active() else 0.0
		_reveal = move_toward(_reveal, target, delta * 2.5)
		var vis := _reveal > 0.02
		for i in range(_steps.size()):
			var mi := _steps[i]
			mi.visible = vis
			if vis:
				# Sequential wave shimmer along the ghostly trail
				var wave := 0.45 + 0.55 * pow(maxf(0.0, sin(_time * 3.2 - float(i) * 0.58)), 2.0)
				_mats[i].albedo_color.a = _reveal * wave * 0.88


# ==============================================================================
# 5. SECRET MEMORY DOOR (hidden doorway unlocked during Memory Vision)
# ==============================================================================
class Ch2SecretMemoryDoor extends Area3D:
	var door_id: String = ""
	var secret_name_fa: String = "دروازه‌ی فراموش‌شده"
	var secret_desc_fa: String = "دروازه‌ای کهن که تنها در دیدِ خاطره آشکار می‌شود."
	var reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null

	var _opened: bool = false
	var _frame_meshes: Array[MeshInstance3D] = []
	var _door_mat: StandardMaterial3D
	var _portal_mesh: MeshInstance3D
	var _portal_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _reveal: float = 0.0
	var _player_inside: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		_opened = not door_id.is_empty() and GameState.has_secret(door_id)

		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.2, 4.4, 2.8)
		cs.shape = box
		cs.position = Vector3(0.0, 2.1, 0.0)
		add_child(cs)
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = true
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = false
		)

		_door_mat = StandardMaterial3D.new()
		_door_mat.albedo_color = Color(1.0, 0.92, 0.66, 0.0)
		_door_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_door_mat.emission_enabled = true
		_door_mat.emission = Color(1.0, 0.88, 0.54)
		_door_mat.emission_energy_multiplier = 2.0
		_door_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Archway pillars + lintel
		for sx in [-1.25, 1.25]:
			var pil := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.16
			cy.bottom_radius = 0.20
			cy.height = 3.8
			pil.mesh = cy
			pil.position = Vector3(sx, 1.9, -0.35)
			pil.material_override = _door_mat
			pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(pil)
			_frame_meshes.append(pil)

		var arch := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.12
		tm.outer_radius = 1.34
		arch.mesh = tm
		arch.position = Vector3(0.0, 3.6, -0.35)
		arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		arch.material_override = _door_mat
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(arch)
		_frame_meshes.append(arch)

		_portal_mesh = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2.2, 3.6)
		_portal_mesh.mesh = qm
		_portal_mesh.position = Vector3(0.0, 1.95, -0.38)
		_portal_mat = StandardMaterial3D.new()
		_portal_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.0)
		_portal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_portal_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_portal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_portal_mat.emission_enabled = true
		_portal_mat.emission = Color(0.92, 0.95, 1.0)
		_portal_mat.emission_energy_multiplier = 1.8
		_portal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_portal_mesh.material_override = _portal_mat
		_portal_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_portal_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.91, 0.62)
		_light.light_energy = 0.0
		_light.omni_range = 8.0
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 2.2, 0.2)
		add_child(_light)

		if _opened and reward_bridge != null and is_instance_valid(reward_bridge):
			reward_bridge.reveal_permanently()

	func _process(delta: float) -> void:
		_time += delta
		var target := 1.0 if (_opened or GameState.is_memory_vision_active()) else 0.0
		_reveal = move_toward(_reveal, target, delta * 2.4)
		var vis := _reveal > 0.02
		for m in _frame_meshes:
			m.visible = vis
		if _portal_mesh != null:
			_portal_mesh.visible = vis
		if vis:
			var pulse := 0.85 + 0.15 * sin(_time * 2.6)
			_door_mat.albedo_color.a = _reveal * 0.86 * pulse
			_portal_mat.albedo_color.a = _reveal * (0.58 if _opened else 0.34) * pulse
			_light.light_energy = _reveal * (1.6 if _opened else 1.1) * pulse
		else:
			_light.light_energy = 0.0

		if not _opened and _player_inside and _reveal > 0.5:
			_unlock_door()

	func _unlock_door() -> void:
		_opened = true
		AudioManager.play_sfx("unlock", -3.0, 1.08)
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 2.0, 0.0), 4.2)
		GameState.set_energy(GameState.max_energy)
		if reward_bridge != null and is_instance_valid(reward_bridge):
			reward_bridge.reveal_permanently()
		if not door_id.is_empty():
			GameState.discover_secret(door_id, secret_name_fa, secret_desc_fa)
		else:
			GameState.lore_whisper.emit(secret_name_fa + ": " + secret_desc_fa)


# ==============================================================================
# 6. FORGOTTEN ARCHITECTURAL STRUCTURE (spectral golden-silver arches & ruins)
# ==============================================================================
class Ch2ForgottenStructure extends Node3D:
	var arch_width: float = 5.4
	var arch_height: float = 6.2

	var _mat: StandardMaterial3D
	var _meshes: Array[MeshInstance3D] = []
	var _reveal: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.92, 0.94, 1.0, 0.0)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.emission_enabled = true
		_mat.emission = Color(1.0, 0.90, 0.58)
		_mat.emission_energy_multiplier = 1.65
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var half_w := arch_width * 0.5
		for sx in [-half_w, half_w]:
			var col := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.22
			cy.bottom_radius = 0.28
			cy.height = arch_height
			col.mesh = cy
			col.position = Vector3(sx, arch_height * 0.5, 0.0)
			col.material_override = _mat
			col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			col.visible = false
			add_child(col)
			_meshes.append(col)

		var span := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(arch_width + 0.9, 0.36, 0.52)
		span.mesh = bm
		span.position = Vector3(0.0, arch_height, 0.0)
		span.material_override = _mat
		span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		span.visible = false
		add_child(span)
		_meshes.append(span)

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = half_w * 0.55
		tm.outer_radius = half_w * 0.62
		ring.mesh = tm
		ring.position = Vector3(0.0, arch_height + 1.15, 0.0)
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ring.material_override = _mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		add_child(ring)
		_meshes.append(ring)

	func _process(delta: float) -> void:
		_time += delta
		var target := 1.0 if GameState.is_memory_vision_active() else 0.0
		_reveal = move_toward(_reveal, target, delta * 2.2)
		var vis := _reveal > 0.02
		for m in _meshes:
			m.visible = vis
		if vis:
			var shimmer := 0.85 + 0.15 * sin(_time * 2.1 + position.x * 0.2)
			_mat.albedo_color.a = _reveal * 0.42 * shimmer


# ==============================================================================
# 7. FAINT SILHOUETTES OF PAST EVENTS (spectral echoes of Arachna & spirits)
# ==============================================================================
class Ch2PastEventSilhouette extends Node3D:
	var caption_fa: String = ""
	var dual_figures: bool = true

	var _mat: StandardMaterial3D
	var _root: Node3D
	var _label: Label3D
	var _reveal: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		_root = Node3D.new()
		add_child(_root)

		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.95, 0.93, 0.86, 0.0)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.emission_enabled = true
		_mat.emission = Color(1.0, 0.91, 0.66)
		_mat.emission_energy_multiplier = 1.5
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_add_figure(Vector3(0.0, 0.0, 0.0), 1.0)
		if dual_figures:
			_add_figure(Vector3(0.85, 0.0, 0.12), 0.58)

		if not caption_fa.is_empty():
			_label = Label3D.new()
			_label.text = caption_fa
			_label.position = Vector3(0.35, 2.55, 0.2)
			_label.font_size = 24
			_label.pixel_size = 0.0085
			_label.modulate = Color(1.0, 0.96, 0.84, 0.0)
			_label.outline_modulate = Color(0.04, 0.06, 0.12, 0.0)
			_label.outline_size = 5
			_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			add_child(_label)

	func _add_figure(off: Vector3, sc: float) -> void:
		var robe := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.18 * sc
		cy.bottom_radius = 0.44 * sc
		cy.height = 1.55 * sc
		robe.mesh = cy
		robe.position = off + Vector3(0.0, 0.82 * sc, 0.0)
		robe.material_override = _mat
		robe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(robe)

		var head := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.24 * sc
		sp.height = 0.48 * sc
		head.mesh = sp
		head.position = off + Vector3(0.0, 1.82 * sc, 0.0)
		head.material_override = _mat
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(head)

	func _process(delta: float) -> void:
		_time += delta
		var target := 1.0 if GameState.is_memory_vision_active() else 0.0
		_reveal = move_toward(_reveal, target, delta * 2.0)
		var vis := _reveal > 0.02
		_root.visible = vis
		if _label != null:
			_label.visible = vis
		if vis:
			var sway := sin(_time * 1.4 + position.x * 0.1) * 0.08
			_root.position.y = absf(sway)
			_root.rotation.z = sway * 0.4
			_mat.albedo_color.a = _reveal * (0.34 + 0.08 * sin(_time * 2.8))
			if _label != null:
				_label.modulate.a = _reveal * 0.82
				_label.outline_modulate.a = _reveal * 0.65


# ==============================================================================
# 8. MEMORY ENERGY LANTERN (ensures puzzles remain solvable if energy depletes)
# ==============================================================================
class Ch2MemoryEnergyLantern extends Area3D:
	var _orb: MeshInstance3D
	var _light: OmniLight3D
	var _player_inside: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_energy_lanterns")
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 4.5
		cs.shape = sp
		add_child(cs)
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = true
				if GameState.energy < 35.0:
					GameState.set_energy(maxf(GameState.energy + 30.0, 40.0))
					AudioManager.play_sfx("flower_chime", -9.0, 1.38)
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_inside = false
		)

		var stem := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.06
		cy.bottom_radius = 0.09
		cy.height = 1.45
		stem.mesh = cy
		stem.position = Vector3(0.0, 0.72, -0.35)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.62, 0.70, 0.82)
		stem.material_override = smat
		stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stem)

		_orb = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.52
		_orb.mesh = sm
		_orb.position = Vector3(0.0, 1.55, -0.35)
		var omat := StandardMaterial3D.new()
		omat.albedo_color = Color(0.82, 0.96, 1.0, 0.92)
		omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		omat.emission_enabled = true
		omat.emission = Color(0.70, 0.94, 1.0)
		omat.emission_energy_multiplier = 2.4
		omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_orb.material_override = omat
		_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_orb)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.74, 0.95, 1.0)
		_light.light_energy = 1.05
		_light.omni_range = 7.0
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 1.55, 0.1)
		add_child(_light)

	func _process(delta: float) -> void:
		_time += delta
		if _orb != null:
			_orb.position.y = 1.55 + sin(_time * 2.6) * 0.08
		if _player_inside:
			GameState.set_energy(GameState.energy + 28.0 * delta)


# ==============================================================================
# 9. SECTION 11: SILVER REFLECTION CRYSTAL MECHANISM
# ==============================================================================
class Ch2ReflectionCrystal extends Area3D:
	var crystal_id: String = ""
	var whisper_fa: String = ""
	var reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null

	var is_activated: bool = false
	var _mesh: MeshInstance3D
	var _ring: MeshInstance3D
	var _mat: StandardMaterial3D
	var _light: OmniLight3D
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("reflection_crystals")
		add_to_group("resonance_crystals")
		is_activated = not crystal_id.is_empty() and GameState.is_puzzle_solved(crystal_id)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.8
		cs.shape = sp
		add_child(cs)

		_mesh = MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.95, 1.85, 0.95)
		_mesh.mesh = pr
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.80, 0.88, 0.98)
		_mat.emission_enabled = true
		_mat.emission = Color(0.74, 0.86, 1.0)
		_mat.emission_energy_multiplier = 1.25
		_mesh.material_override = _mat
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mesh)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.95
		tm.outer_radius = 1.06
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ring.material_override = _mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.84, 0.94, 1.0)
		_light.light_energy = 1.1
		_light.omni_range = 8.0
		_light.light_cull_mask = 1
		add_child(_light)

		if is_activated:
			_apply_lit_visuals()
			if reward_bridge != null and is_instance_valid(reward_bridge):
				reward_bridge.reveal_permanently()

	func is_reflection_target_available() -> bool:
		return not is_activated and is_visible_in_tree()

	func on_silver_reflection_hit() -> void:
		if is_activated:
			return
		is_activated = true
		_apply_lit_visuals()
		AudioManager.play_sfx("silver_reflection", -2.5, 1.14)
		AudioManager.play_sfx("unlock", -3.0, 1.08)
		CombatVFX.spawn_silver_reflection_burst(global_position)
		if reward_bridge != null and is_instance_valid(reward_bridge):
			reward_bridge.reveal_permanently()
		if not crystal_id.is_empty():
			GameState.mark_puzzle_solved(crystal_id, "بازتاب بلور نقره‌ای")
		if not whisper_fa.is_empty():
			GameState.lore_whisper.emit(whisper_fa)

	func _apply_lit_visuals() -> void:
		if _mat != null:
			_mat.albedo_color = Color(1.0, 0.98, 0.94)
			_mat.emission = Color(0.95, 0.97, 1.0)
			_mat.emission_energy_multiplier = 3.4
		if _light != null:
			_light.light_color = Color(0.96, 0.98, 1.0)
			_light.light_energy = 2.4

	func _process(delta: float) -> void:
		_time += delta
		if _mesh != null:
			_mesh.rotation.y += delta * (2.2 if is_activated else 0.65)
			_mesh.position.y = sin(_time * 2.2) * 0.16
		if _ring != null:
			_ring.rotation.z += delta * (1.8 if is_activated else 0.5)


# ==============================================================================
# 10. SECTION 11: ANCIENT MIRROR PROJECTILE EMITTER (reliable reflection puzzle source)
# ==============================================================================
class Ch2MirrorProjectileEmitter extends Node3D:
	var aim_dir: Vector3 = Vector3(-1.0, 0.0, 0.0)
	var fire_interval: float = 2.8

	var _timer: float = 1.4
	var _core: MeshInstance3D
	var _mat: StandardMaterial3D
	var _time: float = 0.0

	func _ready() -> void:
		_core = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.42
		sp.height = 0.84
		_core.mesh = sp
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.24, 0.20, 0.38)
		_mat.emission_enabled = true
		_mat.emission = Color(0.76, 0.58, 1.0)
		_mat.emission_energy_multiplier = 2.2
		_core.material_override = _mat
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_core)

	func _process(delta: float) -> void:
		_time += delta
		if _core != null:
			_core.position.y = sin(_time * 2.4) * 0.14
		var players := get_tree().get_nodes_in_group("player")
		if players.is_empty() or not (players[0] is Node3D):
			return
		var p := players[0] as Node3D
		if p.global_position.distance_to(global_position) > 20.0:
			return
		_timer -= delta
		if _timer <= 0.0:
			_timer = fire_interval
			var dir := (p.global_position + Vector3(0.0, 0.35, 0.0) - global_position)
			dir.z = 0.0
			if dir.length_squared() < 0.1:
				dir = aim_dir
			else:
				dir = dir.normalized()
			CombatVFX.spawn_dark_projectile(global_position, dir * 6.8, 1, 0.55, 3.6, 0.0, 0.0, self)
			AudioManager.play_combat_sfx_3d("enemy_dark_cast", global_position, AudioManager.BUS_ENEMY_ATTACKS, -9.0, 1.15, 0.03)
