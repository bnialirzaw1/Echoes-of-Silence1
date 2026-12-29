class_name Ch2SilverEnemy
extends ShadowEnemyBase
## Chapter 02 — Six New Silver/Shadow-Corrupted Garden Enemy Species:
##   1. silk_mite      («کنه ابریشمی»)         — Agile skittering crawler with telegraphed arc leap
##   2. loom_weaver    («بافنده تاریک»)        — Spindly weaver shooting silver-violet thread darts
##   3. mist_stalker   («شکارچی مه»)           — Phase-drifting predator shimmering in silver mist
##   4. bell_mimic     («تقلیدگر زنگوله»)      — Hanging chime spirit with radial sonic shockwave
##   5. thorn_sentinel («نگهبان خار نقره‌ای»)  — Armored sentinel stunned/cracked by Resonance Pulse
##   6. pale_wisp      («شبح رنگ‌پریده»)       — Floating lantern-wisp launching slow homing orbs
##   7. thread_hunter  («شکارچی تار»)          — Agile shadow stalker leaping swiftly between silk strands
##   8. hollow_moth    («بیدِ توخالی»)         — Drifting nocturnal moth with dusty violet-silver wing trails
##   9. widow_sentinel («نگهبانِ بیوه‌سیاه»)   — Black-silk armored sentinel weakened by Silver Reflection & spiritual illumination
##
## Inherits full 9-state AI, individualized personality, spring physics, and butterfly purification.

@export_enum("silk_mite", "silk_crawler", "loom_weaver", "mist_stalker", "bell_mimic", "thorn_sentinel", "pale_wisp", "thread_hunter", "hollow_moth", "widow_sentinel")
var species: String = "silk_mite"

var _body_root: Node3D
var _core_mat: StandardMaterial3D
var _accent_mat: StandardMaterial3D
var _telegraph_ring: MeshInstance3D
var _telegraph_mat: StandardMaterial3D
var _eye_light: OmniLight3D
var _limbs: Array[Node3D] = []

var _move_speed: float = 2.6
var _chase_speed: float = 3.8
var _strike_range: float = 2.4
var _is_flying: bool = false
var _is_armored: bool = false
var _stun_timer: float = 0.0
var _phase_alpha: float = 1.0
var _attack_fired: bool = false
var _lunge_vec: Vector3 = Vector3.ZERO
var _spider_step_timer: float = 0.85


func _ready() -> void:
	add_to_group("enemies")
	_configure_species()
	_init_individuality(_species_personalities())
	_build_silhouette()
	_build_floating_hp_bar(1.65 if species == "thorn_sentinel" else 1.35)


func _configure_species() -> void:
	match species:
		"silk_mite":
			max_hp = 34.0
			damage_resistance = 0.0
			_move_speed = 3.0
			_chase_speed = 4.6
			_strike_range = 2.6
			_is_flying = false
			detect_radius = 8.2
		"silk_crawler":
			max_hp = 38.0
			damage_resistance = 0.0
			_move_speed = 2.9
			_chase_speed = 4.4
			_strike_range = 2.8
			_is_flying = false
			detect_radius = 8.6
		"loom_weaver":
			max_hp = 48.0
			damage_resistance = 0.05
			_move_speed = 2.1
			_chase_speed = 2.9
			_strike_range = 6.8
			_is_flying = false
			detect_radius = 9.5
		"mist_stalker":
			max_hp = 52.0
			damage_resistance = 0.0
			_move_speed = 2.8
			_chase_speed = 4.5
			_strike_range = 3.8
			_is_flying = true
			detect_radius = 9.8
		"bell_mimic":
			max_hp = 44.0
			damage_resistance = 0.10
			_move_speed = 1.2
			_chase_speed = 1.8
			_strike_range = 4.4
			_is_flying = true
			detect_radius = 8.4
		"thorn_sentinel":
			max_hp = 72.0
			damage_resistance = 0.45
			_is_armored = true
			_move_speed = 1.75
			_chase_speed = 2.7
			_strike_range = 2.8
			_is_flying = false
			detect_radius = 8.8
		"pale_wisp":
			max_hp = 38.0
			damage_resistance = 0.0
			_move_speed = 2.2
			_chase_speed = 3.1
			_strike_range = 7.2
			_is_flying = true
			detect_radius = 10.2
		"thread_hunter":
			max_hp = 46.0
			damage_resistance = 0.0
			_move_speed = 3.4
			_chase_speed = 5.4
			_strike_range = 4.2
			_is_flying = false
			detect_radius = 10.2
		"hollow_moth":
			max_hp = 40.0
			damage_resistance = 0.0
			_move_speed = 2.0
			_chase_speed = 3.0
			_strike_range = 6.6
			_is_flying = true
			detect_radius = 9.6
		"widow_sentinel":
			max_hp = 92.0
			damage_resistance = 0.78
			_is_armored = true
			_move_speed = 1.9
			_chase_speed = 3.0
			_strike_range = 7.4
			_is_flying = false
			detect_radius = 10.6
	hp = max_hp


func _species_personalities() -> Array[Personality]:
	match species:
		"silk_mite", "mist_stalker", "thread_hunter":
			return [Personality.STALKER, Personality.AGGRESSIVE]
		"bell_mimic", "pale_wisp", "hollow_moth":
			return [Personality.CURIOUS, Personality.TIMID]
		_:
			return [Personality.STALKER, Personality.CURIOUS, Personality.AGGRESSIVE]


static var _shared_sphere: SphereMesh = null
static var _shared_cyl: CylinderMesh = null
static var _shared_box: BoxMesh = null
static var _shared_prism: PrismMesh = null
static var _shared_torus: TorusMesh = null


static func _ensure_shared_meshes() -> void:
	if _shared_sphere == null:
		_shared_sphere = SphereMesh.new()
		_shared_sphere.radial_segments = 10
		_shared_sphere.rings = 6
	if _shared_cyl == null:
		_shared_cyl = CylinderMesh.new()
		_shared_cyl.radial_segments = 8
	if _shared_box == null:
		_shared_box = BoxMesh.new()
	if _shared_prism == null:
		_shared_prism = PrismMesh.new()
	if _shared_torus == null:
		_shared_torus = TorusMesh.new()
		_shared_torus.rings = 10
		_shared_torus.ring_segments = 8


func _build_silhouette() -> void:
	_ensure_shared_meshes()
	_body_root = Node3D.new()
	_body_root.name = "SpeciesBody"
	add_child(_body_root)

	_core_mat = StandardMaterial3D.new()
	_core_mat.roughness = 0.62
	_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_accent_mat = StandardMaterial3D.new()
	_accent_mat.emission_enabled = true
	_accent_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	match species:
		"silk_mite":
			_core_mat.albedo_color = Color(0.11, 0.13, 0.20, 1.0)
			_accent_mat.albedo_color = Color(0.78, 0.90, 1.0)
			_accent_mat.emission = Color(0.68, 0.86, 1.0)
			_accent_mat.emission_energy_multiplier = 2.6
			_add_part(_shared_sphere, Vector3(0.75, 0.50, 0.65), Vector3(0.0, 0.38, 0.0), _core_mat)
			_add_part(_shared_sphere, Vector3(0.45, 0.34, 0.44), Vector3(0.42, 0.44, 0.0), _core_mat)
			for i in range(4):
				var lx := -0.35 + float(i) * 0.24
				var leg := _add_part(_shared_cyl, Vector3(0.07, 0.46, 0.07), Vector3(lx, 0.22, 0.28), _accent_mat)
				_limbs.append(leg)
		"silk_crawler":
			_core_mat.albedo_color = Color(0.09, 0.10, 0.19, 1.0)
			_accent_mat.albedo_color = Color(0.84, 0.78, 1.0)
			_accent_mat.emission = Color(0.76, 0.68, 1.0)
			_accent_mat.emission_energy_multiplier = 2.8
			# Bulbous silver-violet abdomen + angular thorax + 6 articulated arachnid legs
			_add_part(_shared_sphere, Vector3(0.82, 0.62, 0.72), Vector3(-0.34, 0.48, 0.0), _core_mat)
			_add_part(_shared_sphere, Vector3(0.54, 0.42, 0.52), Vector3(0.32, 0.44, 0.0), _core_mat)
			_add_part(_shared_sphere, Vector3(0.30, 0.24, 0.28), Vector3(-0.46, 0.68, 0.0), _accent_mat)
			for i in range(6):
				var lx := -0.45 + float(i) * 0.19
				var lz := 0.34 if i % 2 == 0 else -0.34
				var leg := _add_part(_shared_cyl, Vector3(0.06, 0.58, 0.06), Vector3(lx, 0.26, lz), _accent_mat)
				leg.rotation.z = -0.35 if i < 3 else 0.35
				_limbs.append(leg)
		"loom_weaver":
			_core_mat.albedo_color = Color(0.10, 0.09, 0.18, 1.0)
			_accent_mat.albedo_color = Color(0.84, 0.72, 1.0)
			_accent_mat.emission = Color(0.74, 0.56, 1.0)
			_accent_mat.emission_energy_multiplier = 2.8
			_add_part(_shared_cyl, Vector3(0.32, 1.45, 0.32), Vector3(0.0, 0.95, 0.0), _core_mat)
			_add_part(_shared_prism, Vector3(0.68, 0.72, 0.58), Vector3(0.0, 1.72, 0.0), _accent_mat)
			for side in [-1.0, 1.0]:
				var arm := _add_part(_shared_cyl, Vector3(0.08, 1.15, 0.08), Vector3(side * 0.42, 1.25, 0.0), _core_mat)
				arm.rotation.z = side * 0.45
				_limbs.append(arm)
		"mist_stalker":
			_core_mat.albedo_color = Color(0.14, 0.18, 0.28, 0.86)
			_accent_mat.albedo_color = Color(0.64, 0.94, 1.0)
			_accent_mat.emission = Color(0.54, 0.88, 1.0)
			_accent_mat.emission_energy_multiplier = 3.0
			_add_part(_shared_sphere, Vector3(0.65, 1.15, 0.58), Vector3(0.0, 0.85, 0.0), _core_mat)
			for side in [-1.0, 1.0]:
				var fin := _add_part(_shared_prism, Vector3(0.65, 0.85, 0.14), Vector3(side * 0.52, 0.95, 0.0), _accent_mat)
				fin.rotation.z = side * 0.55
				_limbs.append(fin)
		"bell_mimic":
			_core_mat.albedo_color = Color(0.18, 0.20, 0.26, 1.0)
			_accent_mat.albedo_color = Color(1.0, 0.88, 0.56)
			_accent_mat.emission = Color(1.0, 0.84, 0.46)
			_accent_mat.emission_energy_multiplier = 2.6
			_add_part(_shared_cyl, Vector3(0.62, 1.05, 0.62), Vector3(0.0, 0.95, 0.0), _core_mat)
			var clapper := _add_part(_shared_sphere, Vector3(0.28, 0.34, 0.28), Vector3(0.0, 0.32, 0.0), _accent_mat)
			_limbs.append(clapper)
		"thorn_sentinel":
			_core_mat.albedo_color = Color(0.14, 0.16, 0.22, 1.0)
			_accent_mat.albedo_color = Color(0.86, 0.92, 0.98)
			_accent_mat.emission = Color(0.72, 0.84, 0.98)
			_accent_mat.emission_energy_multiplier = 2.4
			_add_part(_shared_box, Vector3(0.95, 1.48, 0.78), Vector3(0.0, 0.92, 0.0), _core_mat)
			_add_part(_shared_torus, Vector3(0.75, 0.75, 0.75), Vector3(0.0, 1.10, 0.0), _accent_mat)
			for side in [-1.0, 1.0]:
				var sh := _add_part(_shared_prism, Vector3(0.55, 0.95, 0.45), Vector3(side * 0.62, 1.38, 0.0), _accent_mat)
				sh.rotation.z = -side * 0.35
				_limbs.append(sh)
		"pale_wisp":
			_core_mat.albedo_color = Color(0.20, 0.26, 0.36, 0.88)
			_accent_mat.albedo_color = Color(0.92, 0.96, 1.0)
			_accent_mat.emission = Color(0.82, 0.92, 1.0)
			_accent_mat.emission_energy_multiplier = 3.2
			_add_part(SphereMesh.new(), Vector3(0.56, 0.72, 0.56), Vector3(0.0, 0.85, 0.0), _accent_mat)
			var halo := _add_part(TorusMesh.new(), Vector3(0.68, 0.68, 0.68), Vector3(0.0, 0.85, 0.0), _core_mat)
			_limbs.append(halo)
		"thread_hunter":
			# Agile shadow stalker that leaps between silk strands: lithe crouched obsidian form + pale-violet silk blades
			_core_mat.albedo_color = Color(0.08, 0.09, 0.16, 0.96)
			_accent_mat.albedo_color = Color(0.92, 0.84, 1.0)
			_accent_mat.emission = Color(0.86, 0.74, 1.0)
			_accent_mat.emission_energy_multiplier = 3.0
			_add_part(SphereMesh.new(), Vector3(0.58, 0.92, 0.48), Vector3(0.0, 0.78, 0.0), _core_mat)
			_add_part(PrismMesh.new(), Vector3(0.52, 0.68, 0.42), Vector3(0.18, 1.24, 0.0), _core_mat)
			# Long curved silk-leaping claws & trailing ribbon
			for side in [-1.0, 1.0]:
				var claw := _add_part(CylinderMesh.new(), Vector3(0.07, 1.05, 0.07), Vector3(side * 0.34, 0.64, 0.16 * side), _accent_mat)
				claw.rotation.z = side * 0.48
				_limbs.append(claw)
				var hind := _add_part(CylinderMesh.new(), Vector3(0.09, 0.76, 0.09), Vector3(-0.26, 0.36, side * 0.22), _core_mat)
				hind.rotation.z = -0.35
				_limbs.append(hind)
		"hollow_moth":
			# Drifting nocturnal moth with wide flapping dusty violet-silver wings
			_core_mat.albedo_color = Color(0.14, 0.12, 0.24, 0.90)
			_accent_mat.albedo_color = Color(0.82, 0.76, 0.98)
			_accent_mat.emission = Color(0.74, 0.64, 0.98)
			_accent_mat.emission_energy_multiplier = 2.6
			_add_part(CylinderMesh.new(), Vector3(0.24, 0.82, 0.24), Vector3(0.0, 0.86, 0.0), _core_mat)
			_add_part(SphereMesh.new(), Vector3(0.34, 0.34, 0.34), Vector3(0.0, 1.24, 0.08), _core_mat)
			var wing_mat := StandardMaterial3D.new()
			wing_mat.albedo_color = Color(0.74, 0.66, 0.94, 0.74)
			wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wing_mat.emission_enabled = true
			wing_mat.emission = Color(0.68, 0.58, 0.92)
			wing_mat.emission_energy_multiplier = 1.65
			wing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for side in [-1.0, 1.0]:
				var upper_w := _add_part(PrismMesh.new(), Vector3(1.18, 0.76, 0.08), Vector3(side * 0.68, 1.02, -0.06), wing_mat)
				upper_w.rotation.z = -side * 0.62
				_limbs.append(upper_w)
				var lower_w := _add_part(PrismMesh.new(), Vector3(0.78, 0.58, 0.07), Vector3(side * 0.52, 0.68, -0.08), _accent_mat)
				lower_w.rotation.z = -side * 1.05
				_limbs.append(lower_w)
		"widow_sentinel":
			# Tall black-silk armored sentinel with obsidian carapace, crimson-violet silk rings & arachnid spears
			_core_mat.albedo_color = Color(0.06, 0.04, 0.11, 0.98)
			_accent_mat.albedo_color = Color(0.86, 0.36, 0.96)
			_accent_mat.emission = Color(0.76, 0.24, 0.92)
			_accent_mat.emission_energy_multiplier = 2.8
			_add_part(CylinderMesh.new(), Vector3(0.72, 1.78, 0.64), Vector3(0.0, 1.05, 0.0), _core_mat)
			_add_part(PrismMesh.new(), Vector3(0.84, 0.88, 0.68), Vector3(0.0, 2.08, 0.0), _core_mat)
			var armor_ring := _add_part(TorusMesh.new(), Vector3(0.95, 0.95, 0.95), Vector3(0.0, 1.28, 0.0), _accent_mat)
			armor_ring.rotation_degrees = Vector3(72.0, 0.0, 0.0)
			_limbs.append(armor_ring)
			for side in [-1.0, 1.0]:
				var pauldron := _add_part(PrismMesh.new(), Vector3(0.58, 0.95, 0.42), Vector3(side * 0.68, 1.58, 0.0), _core_mat)
				pauldron.rotation.z = -side * 0.42
				_limbs.append(pauldron)
				var lance := _add_part(CylinderMesh.new(), Vector3(0.07, 1.55, 0.07), Vector3(side * 0.82, 1.15, 0.12), _accent_mat)
				lance.rotation.z = side * 0.25
				_limbs.append(lance)

	# Glowing eyes
	for ex in [-0.14, 0.14]:
		var eye_y := 0.98
		if species == "silk_mite" or species == "silk_crawler":
			eye_y = 0.48
		elif species == "thread_hunter" or species == "hollow_moth":
			eye_y = 1.24
		elif species == "widow_sentinel":
			eye_y = 1.88
		_add_part(SphereMesh.new(), Vector3(0.11, 0.11, 0.11), Vector3(ex, eye_y, 0.34), _accent_mat)

	# Readable telegraph ring
	_telegraph_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.74
	_telegraph_ring.mesh = tm
	_telegraph_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_telegraph_ring.position = Vector3(0.0, 0.75, 0.0)
	_telegraph_mat = StandardMaterial3D.new()
	_telegraph_mat.albedo_color = Color(0.85, 0.34, 0.52, 0.0)
	_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_mat.emission_enabled = true
	_telegraph_mat.emission = Color(0.96, 0.42, 0.62)
	_telegraph_mat.emission_energy_multiplier = 3.0
	_telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_ring.material_override = _telegraph_mat
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = _accent_mat.emission
	_eye_light.light_energy = 0.55
	_eye_light.omni_range = 4.5
	_eye_light.light_cull_mask = 1
	_eye_light.position = Vector3(0.0, 0.9, 0.5)
	add_child(_eye_light)


func _add_part(mesh_res: Mesh, sc: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.scale = sc
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body_root.add_child(mi)
	return mi


func on_resonance_pulse_hit(from_pos: Vector3) -> void:
	if is_purifying:
		return
	_stun_timer = 3.2
	if _is_armored:
		_weaken_armor("نورِ روحانی زرهِ ابریشم سیاه را سست کرد!")
	AudioManager.play_combat_sfx_3d("enemy_dark_hit", global_position, AudioManager.BUS_ENEMY_ATTACKS, -5.0, 1.24, 0.04)
	var kb := Vector3(signf(global_position.x - from_pos.x) * 3.0, 0.0, 0.0)
	take_combat_damage(18.0, global_position, kb, "resonance_pulse")


func on_light_burst_hit(from_pos: Vector3 = Vector3.ZERO) -> void:
	if is_purifying:
		return
	if species == "widow_sentinel":
		on_spiritual_illumination(from_pos)


func on_spiritual_illumination(from_pos: Vector3 = Vector3.ZERO) -> void:
	if is_purifying:
		return
	_stun_timer = maxf(_stun_timer, 2.6)
	if _is_armored:
		_weaken_armor("روشنایی روحانی زرهِ ابریشم سیاهِ نگهبانِ بیوه‌سیاه را درهم شکست!")
	var kb := Vector3(signf(global_position.x - from_pos.x) * 2.5, 0.0, 0.0)
	take_combat_damage(20.0, global_position, kb, "light_burst")


func on_silver_reflection_hit(amount: float, hit_pos: Vector3, knockback: Vector3) -> void:
	if is_purifying:
		return
	_stun_timer = maxf(_stun_timer, 3.2)
	if _is_armored:
		_weaken_armor("بازتاب نقره‌ای زرهِ ابریشم سیاهِ نگهبانِ بیوه‌سیاه را متلاشی کرد!")
	take_combat_damage(maxf(amount, 48.0), hit_pos, knockback, "silver_reflection")


func _weaken_armor(whisper_fa: String) -> void:
	_is_armored = false
	damage_resistance = 0.0
	weak_point_exposed = true
	if _core_mat != null and species == "widow_sentinel":
		_core_mat.albedo_color = Color(0.24, 0.22, 0.34, 0.78)
	if _accent_mat != null:
		_accent_mat.emission = Color(1.0, 0.90, 0.56)
	CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 1.25, 0.0), 1.45, Color(1.0, 0.92, 0.62, 1.0))
	if species == "widow_sentinel" and not whisper_fa.is_empty():
		GameState.lore_whisper.emit(whisper_fa)


func repel_from(from_pos: Vector3) -> void:
	if is_purifying:
		return
	var away := signf(global_position.x - from_pos.x)
	if absf(away) < 0.1:
		away = 1.0
	_vel.x = away * 5.2
	_enter_state_immediate(AIState.RETREAT, 1.35)


func _on_state_entered(new_state: AIState) -> void:
	if new_state == AIState.ATTACK:
		_attack_phase = 0
		_attack_phase_timer = 0.52
		_attack_fired = false
		_telegraph_amount = 0.0
		AudioManager.play_combat_sfx_3d("enemy_dark_cast", global_position, AudioManager.BUS_ENEMY_ATTACKS, -7.5, 1.05, 0.04)


func _process(delta: float) -> void:
	if _step_purification(delta, 1, 14.0):
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(global_position.x - cam.global_position.x) > 42.0:
		if _body_root != null and _body_root.visible:
			_body_root.visible = false
		if _eye_light != null and _eye_light.visible:
			_eye_light.visible = false
		return
	if _body_root != null and not _body_root.visible:
		_body_root.visible = true
	if _eye_light != null and not _eye_light.visible:
		_eye_light.visible = true

	_tick_reaction_and_timers(delta)
	_sample_player_perception(delta)
	_update_floating_hp_bar(delta)

	# Positional 3D spider movement sound for arachnid species (Section 29)
	if species in ["silk_mite", "silk_crawler", "loom_weaver", "widow_sentinel"] and absf(_vel.x) > 0.65:
		_spider_step_timer -= delta
		if _spider_step_timer <= 0.0:
			_spider_step_timer = randf_range(0.65, 1.35)
			if ForestWind.lumi_active and global_position.distance_to(ForestWind.lumi_pos) < 18.0:
				var skey := "ch2_spider_skitter" if species in ["silk_mite", "silk_crawler"] else "ch2_spider_step"
				AudioManager.play_combat_sfx_3d(skey, global_position, AudioManager.BUS_ENEMY_ATTACKS, -16.5, randf_range(0.88, 1.18), 0.06)

	if _stun_timer > 0.0:
		_stun_timer -= delta
		_vel *= exp(-6.0 * delta)
		global_position += _vel * delta
		global_position.z = _origin.z
		_animate_species(delta)
		return

	var has_target := _player_ref != null and not _player_hidden and _player_dist < detect_radius
	var desired_vx := 0.0
	var desired_vy := 0.0

	match _state:
		AIState.IDLE:
			if has_target:
				_request_state(AIState.CHASE, 0.7)
			elif _state_time >= _state_duration:
				_wander_target = _origin + Vector3(randf_range(-patrol_range, patrol_range), randf_range(-1.0, 1.2) if _is_flying else 0.0, 0.0)
				_enter_state_immediate(AIState.WANDER)
		AIState.WANDER:
			var dx := _wander_target.x - global_position.x
			if absf(dx) > 0.35:
				desired_vx = signf(dx) * _move_speed * trait_speed_mult
				_dir = signf(dx)
			if _is_flying:
				desired_vy = (_wander_target.y - global_position.y) * 1.4
			if has_target:
				_request_state(AIState.CHASE, 0.65)
			elif absf(dx) <= 0.45 or _state_time >= _state_duration:
				_enter_state_immediate(AIState.IDLE)
		AIState.CHASE, AIState.FOLLOW, AIState.INVESTIGATE:
			if not has_target and _player_dist > detect_radius * 1.35:
				_request_state(AIState.IDLE, 0.9)
			elif _player_ref != null:
				var dx := _player_ref.global_position.x - global_position.x
				_dir = signf(dx) if absf(dx) > 0.1 else _dir
				if _player_dist <= _strike_range and _attack_cooldown <= 0.0:
					_enter_state_immediate(AIState.ATTACK)
				else:
					desired_vx = _dir * _chase_speed * trait_speed_mult
					if _is_flying:
						desired_vy = clampf((_player_ref.global_position.y + 1.2 - global_position.y) * 1.6, -2.5, 2.5)
		AIState.ATTACK:
			_step_species_attack(delta)
		AIState.RETREAT:
			var away := signf(global_position.x - _origin.x)
			desired_vx = -away * _move_speed
			if _state_time >= _state_duration:
				_enter_state_immediate(AIState.RECOVER)
		AIState.RECOVER:
			if _state_time >= _state_duration:
				_enter_state_immediate(AIState.IDLE)
		_:
			_enter_state_immediate(AIState.IDLE)

	if _state != AIState.ATTACK:
		_vel.x = lerpf(_vel.x, desired_vx, minf(1.0, delta * 5.2))
		_vel.y = lerpf(_vel.y, desired_vy, minf(1.0, delta * 4.5)) if _is_flying else 0.0
		_telegraph_amount = maxf(0.0, _telegraph_amount - delta * 3.5)

	global_position.x = clampf(global_position.x + _vel.x * delta, _origin.x - patrol_range * 1.8, _origin.x + patrol_range * 1.8)
	if _is_flying:
		global_position.y = clampf(global_position.y + _vel.y * delta, _origin.y - 2.6, _origin.y + 3.4)
	global_position.z = _origin.z

	_animate_species(delta)


func _step_species_attack(delta: float) -> void:
	_attack_phase_timer -= delta
	if _attack_phase == 0:
		_telegraph_amount = clampf(1.0 - _attack_phase_timer / 0.52, 0.0, 1.0)
		_vel *= exp(-8.0 * delta)
		if _attack_phase_timer <= 0.0:
			_attack_phase = 1
			_attack_phase_timer = 0.42
			_execute_species_strike()
	else:
		_telegraph_amount = maxf(0.0, _telegraph_amount - delta * 3.0)
		if species == "silk_mite" or species == "silk_crawler" or species == "mist_stalker" or species == "thread_hunter":
			_vel = _lunge_vec
			if species == "thread_hunter":
				# Parabolic silk-strand leap arc + violet-silver silk dash trail
				_lunge_vec.y -= 10.5 * delta
				if randf() < 0.45:
					CombatVFX.spawn_soft_sprite({
						"tex": "petal",
						"pos": global_position + Vector3(0.0, 0.75, 0.0),
						"vel": Vector3(-signf(_lunge_vec.x) * 0.6, 0.35, 0.0),
						"start_scale": Vector3.ONE * 0.24,
						"end_scale": Vector3.ONE * 0.05,
						"life": 0.32,
						"opacity": 0.62,
						"tint": Color(0.90, 0.84, 1.0, 1.0),
						"edge": Color(0.68, 0.56, 0.96, 1.0),
					})
			if _player_ref != null and global_position.distance_to(_player_ref.global_position) < 1.38 and not _attack_fired:
				_attack_fired = true
				if _player_ref.has_method("take_damage"):
					_player_ref.call("take_damage", 1, global_position)
		if _attack_phase_timer <= 0.0:
			_attack_cooldown = 1.45 if species == "thread_hunter" else 1.65
			_enter_state_immediate(AIState.RECOVER, 0.75 if species == "thread_hunter" else 0.85)


func _execute_species_strike() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	var to_p := (_player_ref.global_position + Vector3(0.0, 0.4, 0.0) - global_position).normalized()
	match species:
		"silk_mite", "silk_crawler", "mist_stalker":
			_lunge_vec = Vector3(signf(to_p.x) * 8.2, 0.8 if _is_flying else 0.0, 0.0)
		"thread_hunter":
			_lunge_vec = Vector3(signf(to_p.x) * 10.4, 3.2, 0.0)
			AudioManager.play_combat_sfx_3d("thread_silk_stretch", global_position, AudioManager.BUS_ENEMY_ATTACKS, -7.0, 1.24, 0.04)
		"loom_weaver", "pale_wisp":
			var spd := 7.2 if species == "loom_weaver" else 5.0
			CombatVFX.spawn_dark_projectile(global_position + Vector3(0.0, 0.9, 0.0), Vector3(to_p.x, to_p.y * 0.5, 0.0).normalized() * spd, 1, 0.55, 2.8, 0.0, 0.0, self)
		"hollow_moth":
			# Releases a gently swaying dusty violet-silver spore orb (can be reflected with Silver Reflection!)
			CombatVFX.spawn_dark_projectile(global_position + Vector3(0.0, 0.9, 0.0), Vector3(to_p.x, to_p.y * 0.45, 0.0).normalized() * 5.4, 1, 0.52, 3.2, 0.35, 1.15, self)
		"bell_mimic":
			AudioManager.play_sfx("flower_chime", -2.5, 0.65)
			if global_position.distance_to(_player_ref.global_position) <= 4.2 and _player_ref.has_method("take_damage"):
				_player_ref.call("take_damage", 1, global_position)
		"thorn_sentinel":
			if global_position.distance_to(_player_ref.global_position) <= 2.9 and _player_ref.has_method("take_damage"):
				_player_ref.call("take_damage", 1, global_position)
		"widow_sentinel":
			# Fires a telegraphed dark silk-lance projectile (reflectable with Silver Reflection L!)
			# and sweeps nearby targets if Lumi is in close range.
			CombatVFX.spawn_dark_projectile(
				global_position + Vector3(0.0, 1.35, 0.0),
				Vector3(to_p.x, to_p.y * 0.35, 0.0).normalized() * 7.8,
				1, 0.56, 3.2, 0.0, 0.0, self
			)
			if global_position.distance_to(_player_ref.global_position) <= 2.6 and _player_ref.has_method("take_damage"):
				_player_ref.call("take_damage", 1, global_position)


func _animate_species(delta: float) -> void:
	if _body_root == null:
		return
	var bob := sin(_time * 2.8 + trait_breathe_phase) * (0.24 if _is_flying else 0.05)
	_body_root.position.y = bob
	_body_root.scale.x = lerpf(_body_root.scale.x, _dir, minf(1.0, delta * 9.0))
	if species == "mist_stalker" and _core_mat != null:
		_phase_alpha = 0.35 + 0.55 * (0.5 + 0.5 * sin(_time * 2.2))
		_core_mat.albedo_color.a = 0.92 if _state == AIState.ATTACK else _phase_alpha
	if species == "hollow_moth":
		# Wide rhythmic flapping wings + dusty violet-silver wing trail particles
		for i in range(_limbs.size()):
			var lb := _limbs[i]
			if is_instance_valid(lb):
				var side := -1.0 if i < 2 else 1.0
				lb.rotation.y = sin(_time * 7.8 + trait_breathe_phase) * 0.58 * side
		if randf() < delta * 6.5:
			CombatVFX.spawn_soft_sprite({
				"tex": "petal",
				"pos": global_position + Vector3(randf_range(-0.45, 0.45), 0.85 + randf_range(-0.2, 0.2), -0.05),
				"vel": Vector3(randf_range(-0.35, 0.35), randf_range(-0.3, 0.2), 0.0),
				"start_scale": Vector3.ONE * randf_range(0.16, 0.26),
				"end_scale": Vector3.ONE * 0.03,
				"life": randf_range(0.55, 0.95),
				"opacity": 0.48,
				"tint": Color(0.84, 0.78, 1.0, 1.0),
				"edge": Color(0.56, 0.44, 0.84, 1.0),
			})
	else:
		for i in range(_limbs.size()):
			var lb := _limbs[i]
			if is_instance_valid(lb):
				lb.rotation.x = sin(_time * (7.2 if species == "thread_hunter" else 5.0) + float(i) * 1.4) * 0.28
	if _telegraph_ring != null:
		_telegraph_ring.visible = _telegraph_amount > 0.04
		if _telegraph_ring.visible:
			_telegraph_ring.scale = Vector3.ONE * lerpf(0.65, 1.35, _telegraph_amount)
			_telegraph_mat.albedo_color.a = _telegraph_amount * 0.85
	if _stun_timer > 0.0 and _accent_mat != null:
		_accent_mat.emission = Color(1.0, 0.92, 0.58)
	elif _accent_mat != null and species == "thorn_sentinel" and _is_armored:
		_accent_mat.emission = Color(0.72, 0.84, 0.98)
	elif species == "widow_sentinel" and _is_armored and GameState.is_memory_vision_active() and _player_dist < 10.5:
		_weaken_armor("دیدِ خاطره زرهِ ابریشم سیاهِ نگهبانِ بیوه‌سیاه را شکافت!")
