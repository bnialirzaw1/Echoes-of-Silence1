class_name Ch2MiniBoss
extends ShadowEnemyBase
## Chapter 02 — Three Unique Mini-Boss Encounters:
##   1. tangled_matron   («مادرِ کلاف‌های درهم»)       — Region 05: Tangled Atrium (620 HP)
##   2. astrolabe_warden («نگهبان اسطرلاب غرق‌شده»)     — Region 07: Sunken Observatory (760 HP)
##   3. spire_phantom    («شبح برج بافنده»)             — Region 10: The Weaver's Spire (880 HP)

signal miniboss_purified(miniboss_id: String)

@export_enum("tangled_matron", "astrolabe_warden", "spire_phantom")
var miniboss_id: String = "tangled_matron"

var _boss_name_fa: String = "مادرِ کلاف‌های درهم"
var _activated: bool = false
var _phase: int = 1
var _atk_timer: float = 1.6
var _atk_idx: int = 0
var _armor_active: bool = false
var _stun_timer: float = 0.0
var _body_root: Node3D
var _ring_node: Node3D
var _core_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _boss_light: OmniLight3D


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss_targets")
	match miniboss_id:
		"tangled_matron":
			_boss_name_fa = "مادرِ کلاف‌های درهم"
			max_hp = 620.0
		"astrolabe_warden":
			_boss_name_fa = "نگهبان اسطرلاب غرق‌شده"
			max_hp = 760.0
			_armor_active = true
			damage_resistance = 0.35
		"spire_phantom":
			_boss_name_fa = "شبح برج بافنده"
			max_hp = 880.0
	hp = max_hp
	detect_radius = 14.0
	patrol_range = 8.5
	_init_individuality([Personality.AGGRESSIVE])
	_build_miniboss_rig()

	if GameState.is_miniboss_defeated(miniboss_id):
		is_purifying = true
		visible = false
		set_process(false)


func _build_miniboss_rig() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)

	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = Color(0.09, 0.11, 0.19)
	_core_mat.roughness = 0.55

	_glow_mat = StandardMaterial3D.new()
	_glow_mat.emission_enabled = true
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	match miniboss_id:
		"tangled_matron":
			_glow_mat.albedo_color = Color(0.84, 0.68, 1.0)
			_glow_mat.emission = Color(0.76, 0.54, 1.0)
		"astrolabe_warden":
			_glow_mat.albedo_color = Color(1.0, 0.88, 0.56)
			_glow_mat.emission = Color(0.98, 0.82, 0.44)
		"spire_phantom":
			_glow_mat.albedo_color = Color(0.72, 0.94, 1.0)
			_glow_mat.emission = Color(0.62, 0.90, 1.0)
	_glow_mat.emission_energy_multiplier = 2.8

	# Tall imposing organic silhouette (~3.2u tall)
	var torso := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = 0.95
	cyl.top_radius = 0.62
	cyl.height = 2.6
	torso.mesh = cyl
	torso.position = Vector3(0.0, 1.4, 0.0)
	torso.material_override = _core_mat
	_body_root.add_child(torso)

	var crest := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(1.1, 1.35, 0.95)
	crest.mesh = pr
	crest.position = Vector3(0.0, 2.85, 0.0)
	crest.material_override = _glow_mat
	_body_root.add_child(crest)

	_ring_node = Node3D.new()
	_ring_node.position = Vector3(0.0, 1.75, 0.0)
	_body_root.add_child(_ring_node)
	for i in range(2):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.15 + float(i) * 0.45
		tm.outer_radius = 1.27 + float(i) * 0.45
		ring.mesh = tm
		ring.rotation_degrees = Vector3(65.0 if i == 0 else -50.0, float(i) * 45.0, 0.0)
		ring.material_override = _glow_mat
		_ring_node.add_child(ring)

	_boss_light = OmniLight3D.new()
	_boss_light.light_color = _glow_mat.emission
	_boss_light.light_energy = 1.4
	_boss_light.omni_range = 10.0
	_boss_light.light_cull_mask = 1
	_boss_light.position = Vector3(0.0, 1.8, 0.8)
	add_child(_boss_light)


func get_hit_center() -> Vector3:
	return global_position + Vector3(0.0, 1.55, 0.0)


func get_hit_radius() -> float:
	return 1.65


func on_resonance_pulse_hit(from_pos: Vector3) -> void:
	if is_purifying:
		return
	_stun_timer = 2.6
	if _armor_active:
		_armor_active = false
		damage_resistance = 0.0
		weak_point_exposed = true
	take_combat_damage(42.0, global_position, Vector3(signf(global_position.x - from_pos.x) * 2.0, 0.0, 0.0), "resonance_pulse")


func on_silver_reflection_hit(amount: float, hit_pos: Vector3, knockback: Vector3) -> void:
	if is_purifying:
		return
	_stun_timer = maxf(_stun_timer, 1.8)
	if _armor_active:
		_armor_active = false
		damage_resistance = 0.0
		weak_point_exposed = true
	take_combat_damage(maxf(amount, 110.0), hit_pos, knockback, "silver_reflection")


func take_combat_damage(amount: float, _hit_pos: Vector3, knockback: Vector3, source: String) -> void:
	if is_purifying:
		return
	if not _activated:
		_activate_encounter()
	var mv_bonus := 1.45 if GameState.is_memory_vision_active() else 1.0
	var eff := amount * (1.25 if source == "silver_reflection" else (1.0 - damage_resistance)) * mv_bonus
	hp = maxf(0.0, hp - eff)
	if hp <= max_hp * 0.5 and _phase == 1:
		_phase = 2
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -5.0, 1.12, 0.02)
	GameState.boss_health_changed.emit(hp, max_hp, _phase)
	AudioManager.play_combat_sfx_3d("enemy_dark_hit", global_position, AudioManager.BUS_ENEMY_ATTACKS, -5.5, 0.92, 0.04)
	if hp <= 0.0:
		_defeat_miniboss()
		return
	_vel.x = knockback.x * 0.35


func _activate_encounter() -> void:
	_activated = true
	GameState.boss_encounter_started.emit(_boss_name_fa, max_hp)
	AudioManager.set_danger_level(0.65)
	AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -4.5, 1.05, 0.02)


func _defeat_miniboss() -> void:
	is_purifying = true
	AudioManager.set_danger_level(0.0)
	AudioManager.play_combat_sfx_3d("boss_purify", global_position, AudioManager.BUS_BOSS_COMBAT, -3.0, 1.06, 0.02)
	CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 1.5, 0.0), 5.5)
	for i in range(8):
		CombatVFX.spawn_purification_butterfly(global_position + Vector3(randf_range(-1.6, 1.6), randf_range(0.6, 2.8), 0.0), i == 0, 1.0)
	GameState.record_enemy_purified()
	GameState.mark_miniboss_defeated(miniboss_id)
	miniboss_purified.emit(miniboss_id)
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	if is_purifying:
		return
	_time += delta
	if _player_ref == null or not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player_ref = players[0] as Node3D
	if _player_ref == null:
		return

	var dist := global_position.distance_to(_player_ref.global_position)
	if not _activated and dist < 11.5:
		_activate_encounter()

	if _ring_node != null:
		_ring_node.rotation.y += delta * (2.6 if _phase == 2 else 1.3)
		_ring_node.rotation.z += delta * 0.7
	if _body_root != null:
		_body_root.position.y = sin(_time * 2.2) * 0.28
	_update_memory_weak_point(delta)

	if not _activated:
		return
	if _stun_timer > 0.0:
		_stun_timer -= delta
		return

	# Gently hover/orbit around origin near player
	var dx := _player_ref.global_position.x - global_position.x
	var target_x := clampf(global_position.x + signf(dx) * (2.8 if _phase == 2 else 1.8) * delta, _origin.x - patrol_range, _origin.x + patrol_range)
	global_position.x = target_x

	_atk_timer -= delta
	if _atk_timer <= 0.0:
		_atk_idx = (_atk_idx + 1) % 3
		_atk_timer = 1.65 if _phase == 2 else 2.35
		_fire_miniboss_attack()


func _fire_miniboss_attack() -> void:
	if _player_ref == null:
		return
	var origin_p := global_position + Vector3(0.0, 1.7, 0.0)
	var to_p := (_player_ref.global_position + Vector3(0.0, 0.5, 0.0) - origin_p).normalized()
	AudioManager.play_combat_sfx_3d("boss_wave", origin_p, AudioManager.BUS_BOSS_COMBAT, -5.5, 1.08, 0.03)
	var count := 3 if _phase == 2 else 2
	for i in range(count):
		var spread := (float(i) - float(count - 1) * 0.5) * 0.28
		var dir := Vector3(to_p.x * cos(spread) - to_p.y * sin(spread), to_p.x * sin(spread) + to_p.y * cos(spread), 0.0).normalized()
		CombatVFX.spawn_dark_projectile(origin_p, dir * (7.8 if _phase == 2 else 6.4), 1, 0.58, 3.2, 0.0, 0.0, self)
