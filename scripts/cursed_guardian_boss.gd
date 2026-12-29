class_name CursedGuardianBoss
extends Node3D
## FIRST BOSS — THE CURSED GUARDIAN («نگهبان نفرین‌شده جنگل»)
## 1800 HP, 4.6x Lumi's height (~5.6u tall), 3 distinct phases:
##   Phase 1 (100%–70%): Awakening — sweeping arms, shockwaves, falling branches, emerging roots, dark projectiles, exposed crystal windows.
##   Phase 2 (70%–35%):  Corruption — purple cracks, summoned shadows, dark waves, poisonous ground, falling crystals, simultaneous roots.
##   Phase 3 (35%–0%):   The Final Light — exposed crystal, dark expanding rings, sweeping roots, shadow projectiles, collapsing platforms.
##   Ending (0 HP):      Exhausted -> Lumi touches crystal -> golden purification -> butterflies -> Persian dialogue -> passage opens.

signal intro_requested(boss_node: Node3D)
signal phase_changed(new_phase: int)
signal purification_ending_requested(boss_node: Node3D)
signal arena_collapse_platforms_requested
signal arena_poison_ground_requested(x_center: float, width: float, duration: float)

const BOSS_NAME_FA := "نگهبان نفرین‌شده جنگل"
const MAX_HP := 1800.0

enum BossState {
	DORMANT,
	INTRO,
	IDLE_RECOVER,
	SWEEP_ARM,
	GROUND_SHOCKWAVE,
	EMERGING_ROOTS,
	FALLING_BRANCHES,
	DARK_VOLLEY,
	POISON_MIASMA,
	SUMMON_SHADOWS,
	FINAL_RING_BARRAGE,
	EXHAUSTED,
	PURIFIED,
}

var hp: float = MAX_HP
var phase: int = 1
var state: BossState = BossState.DORMANT
var is_purifying: bool = false
var crystal_exposed: bool = false

var _time: float = 0.0
var _state_time: float = 0.0
var _attack_step: int = 0
var _attack_cooldown: float = 1.6
var _target_x: float = 0.0
var _telegraph_x: float = 0.0
var _hit_flash: float = 0.0
var _purify_t: float = 0.0
var _summon_count: int = 0
var _player_ref: Node3D = null

# Articulated multi-part rig references
var _rig_root: Node3D
var _body_pivot: Node3D
var _head_pivot: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _crystal_node: MeshInstance3D
var _crystal_mat: StandardMaterial3D
var _crystal_light: OmniLight3D
var _eye_l_mat: StandardMaterial3D
var _eye_r_mat: StandardMaterial3D
var _bark_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _tendrils: Array[Node3D] = []
var _floating_stones: Array[Node3D] = []
var _telegraph_markers: Array[MeshInstance3D] = []
var _root_spikes: Array[Node3D] = []


func _ready() -> void:
	add_to_group("boss_targets")
	add_to_group("cursed_guardian_boss")
	_build_guardian_rig()
	_build_telegraph_and_root_pools()
	if GameState.boss_cursed_guardian_defeated:
		state = BossState.PURIFIED
		is_purifying = true
		visible = false


func _build_guardian_rig() -> void:
	_rig_root = Node3D.new()
	_rig_root.name = "GuardianRig"
	add_child(_rig_root)

	# Dark ancient organic wood material
	_bark_mat = StandardMaterial3D.new()
	_bark_mat.albedo_color = Color(0.08, 0.07, 0.12)
	_bark_mat.roughness = 0.88
	_bark_mat.emission_enabled = true
	_bark_mat.emission = Color(0.16, 0.08, 0.24)
	_bark_mat.emission_energy_multiplier = 0.25

	# Glowing purple corruption cracks material (intensifies in Phase 2 & 3, turns gold on purification)
	_crack_mat = StandardMaterial3D.new()
	_crack_mat.albedo_color = Color(0.42, 0.18, 0.62)
	_crack_mat.emission_enabled = true
	_crack_mat.emission = Color(0.56, 0.22, 0.85)
	_crack_mat.emission_energy_multiplier = 0.4
	_crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = Color(0.08, 0.24, 0.20)
	moss_mat.roughness = 0.92

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.18, 0.18, 0.24)
	stone_mat.roughness = 0.84

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	_body_pivot.position = Vector3(0.0, 2.5, 0.0)
	_rig_root.add_child(_body_pivot)

	# Enormous twisted ancient trunk torso (~5.6u total height = ~4.6x Lumi)
	var trunk := MeshInstance3D.new()
	var t_cyl := CylinderMesh.new()
	t_cyl.bottom_radius = 1.65
	t_cyl.top_radius = 1.25
	t_cyl.height = 4.6
	t_cyl.radial_segments = 14
	trunk.mesh = t_cyl
	trunk.material_override = _bark_mat
	trunk.position = Vector3(0.0, 0.0, 0.0)
	_body_pivot.add_child(trunk)

	# Twisted gnarled root skirt anchoring body
	for i in range(6):
		var ang := (float(i) / 6.0) * TAU
		var r_mi := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.bottom_radius = 0.48
		rc.top_radius = 0.26
		rc.height = 2.6
		rc.radial_segments = 8
		r_mi.mesh = rc
		r_mi.material_override = _bark_mat
		r_mi.position = Vector3(cos(ang) * 1.35, -1.65, sin(ang) * 0.95)
		r_mi.rotation = Vector3(sin(ang) * 0.35, 0.0, -cos(ang) * 0.38)
		_body_pivot.add_child(r_mi)

	# Glowing corruption crack veins along trunk
	for i in range(5):
		var c_mi := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.bottom_radius = 0.06
		cc.top_radius = 0.04
		cc.height = 3.2
		cc.radial_segments = 6
		c_mi.mesh = cc
		c_mi.material_override = _crack_mat
		var a := -0.9 + float(i) * 0.45
		c_mi.position = Vector3(sin(a) * 1.32, 0.1, cos(a) * 1.15)
		c_mi.rotation.z = sin(a) * 0.25
		_body_pivot.add_child(c_mi)

	# Hanging moss drapes on shoulders
	for sx in [-1.25, 1.25]:
		var m_mi := MeshInstance3D.new()
		var m_sp := SphereMesh.new()
		m_sp.radius = 0.72
		m_sp.height = 1.1
		m_mi.mesh = m_sp
		m_mi.material_override = moss_mat
		m_mi.position = Vector3(sx, 1.85, 0.25)
		_body_pivot.add_child(m_mi)

	# Corrupted Crystal inside chest (target weak point!)
	_crystal_node = MeshInstance3D.new()
	var oct := PrismMesh.new()
	oct.size = Vector3(0.92, 1.45, 0.92)
	_crystal_node.mesh = oct
	_crystal_node.position = Vector3(0.0, 0.55, 1.22)
	_crystal_mat = StandardMaterial3D.new()
	_crystal_mat.albedo_color = Color(0.74, 0.30, 0.95)
	_crystal_mat.emission_enabled = true
	_crystal_mat.emission = Color(0.68, 0.24, 0.96)
	_crystal_mat.emission_energy_multiplier = 2.4
	_crystal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_crystal_node.material_override = _crystal_mat
	_body_pivot.add_child(_crystal_node)

	_crystal_light = OmniLight3D.new()
	_crystal_light.light_color = Color(0.68, 0.26, 0.95)
	_crystal_light.light_energy = 1.8
	_crystal_light.omni_range = 10.0
	_crystal_light.position = Vector3(0.0, 0.55, 1.85)
	_body_pivot.add_child(_crystal_light)

	# Ancient horned head with two enormous luminous violet eyes
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 2.45, 0.2)
	_body_pivot.add_child(_head_pivot)

	var skull := MeshInstance3D.new()
	var sk_sp := SphereMesh.new()
	sk_sp.radius = 1.05
	sk_sp.height = 1.85
	skull.mesh = sk_sp
	skull.material_override = _bark_mat
	_head_pivot.add_child(skull)

	# Crown of twisted branches
	for b_ang in [-0.75, -0.35, 0.35, 0.75]:
		var br := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.bottom_radius = 0.22
		bc.top_radius = 0.06
		bc.height = 1.85
		br.mesh = bc
		br.material_override = _bark_mat
		br.position = Vector3(sin(b_ang) * 0.95, 1.15, -0.1)
		br.rotation.z = -b_ang * 0.85
		_head_pivot.add_child(br)

	_eye_l_mat = StandardMaterial3D.new()
	_eye_l_mat.albedo_color = Color(0.84, 0.45, 1.0)
	_eye_l_mat.emission_enabled = true
	_eye_l_mat.emission = Color(0.76, 0.32, 1.0)
	_eye_l_mat.emission_energy_multiplier = 4.2
	_eye_l_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_r_mat = _eye_l_mat

	for ex in [-0.38, 0.38]:
		var eye := MeshInstance3D.new()
		var esp := SphereMesh.new()
		esp.radius = 0.18
		esp.height = 0.28
		eye.mesh = esp
		eye.material_override = _eye_l_mat
		eye.position = Vector3(ex, 0.18, 0.92)
		_head_pivot.add_child(eye)

	# Enormous articulated root-arms (Left & Right)
	_arm_l = _build_arm(-1.0)
	_body_pivot.add_child(_arm_l)
	_arm_r = _build_arm(1.0)
	_body_pivot.add_child(_arm_r)

	# Orbiting broken ancient stone fragments
	for i in range(4):
		var st := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.55, 0.42, 0.48)
		st.mesh = box
		st.material_override = stone_mat
		st.position = Vector3(cos(i * 1.57) * 2.5, 0.8 + i * 0.4, -0.5)
		_body_pivot.add_child(st)
		_floating_stones.append(st)

	# Flowing shadow tendrils
	for i in range(4):
		var t_mi := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.bottom_radius = 0.08
		tc.top_radius = 0.22
		tc.height = 2.4
		t_mi.mesh = tc
		t_mi.material_override = _bark_mat
		t_mi.position = Vector3(-1.5 + float(i) * 1.0, -0.4, -0.9)
		_body_pivot.add_child(t_mi)
		_tendrils.append(t_mi)


func _build_arm(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(side * 1.65, 1.35, 0.15)
	var upper := MeshInstance3D.new()
	var uc := CylinderMesh.new()
	uc.bottom_radius = 0.34
	uc.top_radius = 0.44
	uc.height = 2.8
	upper.mesh = uc
	upper.material_override = _bark_mat
	upper.position = Vector3(side * 0.55, -1.25, 0.0)
	upper.rotation.z = side * 0.26
	pivot.add_child(upper)

	var claw := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.bottom_radius = 0.16
	cc.top_radius = 0.34
	cc.height = 2.4
	claw.mesh = cc
	claw.material_override = _bark_mat
	claw.position = Vector3(side * 1.15, -3.1, 0.25)
	claw.rotation.z = -side * 0.15
	pivot.add_child(claw)
	return pivot


func _build_telegraph_and_root_pools() -> void:
	# Soft purple ground illumination markers & emerging root spikes
	for i in range(4):
		var mark := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.6, 0.55)
		mark.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.68, 0.28, 0.92, 0.65)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.72, 0.26, 0.98)
		m.emission_energy_multiplier = 2.6
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mark.material_override = m
		mark.visible = false
		add_child(mark)
		_telegraph_markers.append(mark)

		var spike := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.bottom_radius = 0.42
		sc.top_radius = 0.12
		sc.height = 4.2
		spike.mesh = sc
		spike.material_override = _bark_mat
		spike.visible = false
		add_child(spike)
		_root_spikes.append(spike)


func start_encounter() -> void:
	if state != BossState.DORMANT or GameState.boss_cursed_guardian_defeated:
		return
	state = BossState.INTRO
	_state_time = 0.0
	hp = MAX_HP
	phase = 1
	visible = true
	intro_requested.emit(self)


func finish_intro_and_begin_fight() -> void:
	state = BossState.IDLE_RECOVER
	_state_time = 0.0
	_attack_cooldown = 1.35
	GameState.boss_encounter_started.emit(BOSS_NAME_FA, MAX_HP)
	GameState.boss_health_changed.emit(hp, MAX_HP, phase)


func reset_for_retry() -> void:
	if GameState.boss_cursed_guardian_defeated:
		return
	hp = MAX_HP
	phase = 1
	is_purifying = false
	crystal_exposed = false
	state = BossState.DORMANT
	_hide_all_hazards()
	GameState.boss_health_changed.emit(hp, MAX_HP, phase)


func get_hit_center() -> Vector3:
	return global_position + Vector3(0.0, 2.8, 0.0)


func get_hit_radius() -> float:
	return 2.35


func take_combat_damage(amount: float, hit_pos: Vector3, _knockback: Vector3, _source: String) -> void:
	if state in [BossState.DORMANT, BossState.INTRO, BossState.EXHAUSTED, BossState.PURIFIED]:
		return
	var mult := 1.35 if (crystal_exposed or phase == 3) else 0.85
	var dmg := amount * mult
	hp = maxf(0.0, hp - dmg)
	_hit_flash = 1.0
	CombatVFX.spawn_flower_impact_burst(hit_pos, 0.95)
	AudioManager.play_combat_sfx_3d("blade_hit", hit_pos, AudioManager.BUS_BOSS_COMBAT, -6.5, 0.85, 0.05)

	# Check phase transitions: 70% -> Phase 2, 35% -> Phase 3
	var hp_ratio := hp / MAX_HP
	if phase == 1 and hp_ratio <= 0.70:
		phase = 2
		phase_changed.emit(2)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.95, 0.03)
		CombatVFX.spawn_dark_ink_burst(get_hit_center(), 2.2)
	elif phase == 2 and hp_ratio <= 0.35:
		phase = 3
		crystal_exposed = true
		phase_changed.emit(3)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -2.5, 0.84, 0.03)
		CombatVFX.spawn_dark_ink_burst(get_hit_center(), 2.6)

	GameState.boss_health_changed.emit(hp, MAX_HP, phase)

	if hp <= 0.0:
		_enter_exhausted_state()


func _enter_exhausted_state() -> void:
	state = BossState.EXHAUSTED
	is_purifying = true
	crystal_exposed = true
	_hide_all_hazards()
	AudioManager.play_combat_sfx_3d("boss_purify", global_position, AudioManager.BUS_BOSS_COMBAT, -4.0, 1.0, 0.02)
	purification_ending_requested.emit(self)


func apply_purification_visual(progress: float) -> void:
	_purify_t = clampf(progress, 0.0, 1.0)
	var gold := Color(1.0, 0.90, 0.56)
	if _crystal_mat != null:
		_crystal_mat.albedo_color = Color(0.74, 0.30, 0.95).lerp(gold, _purify_t)
		_crystal_mat.emission = Color(0.68, 0.24, 0.96).lerp(gold, _purify_t)
		_crystal_mat.emission_energy_multiplier = lerpf(2.4, 4.5, _purify_t)
	if _eye_l_mat != null:
		_eye_l_mat.albedo_color = Color(0.84, 0.45, 1.0).lerp(gold, _purify_t)
		_eye_l_mat.emission = Color(0.76, 0.32, 1.0).lerp(gold, _purify_t)
	if _crack_mat != null:
		_crack_mat.emission = Color(0.56, 0.22, 0.85).lerp(gold, _purify_t)
		_crack_mat.emission_energy_multiplier = lerpf(2.8, 3.6, _purify_t)
	if _crystal_light != null:
		_crystal_light.light_color = Color(0.68, 0.26, 0.95).lerp(gold, _purify_t)
		_crystal_light.light_energy = lerpf(1.8, 3.2, _purify_t)
	if _purify_t >= 0.98:
		state = BossState.PURIFIED


func _hide_all_hazards() -> void:
	for m in _telegraph_markers:
		m.visible = false
	for s in _root_spikes:
		s.visible = false


func _physics_process(delta: float) -> void:
	_time += delta
	_hit_flash = move_toward(_hit_flash, 0.0, delta * 3.8)
	_player_ref = _get_player()

	if state == BossState.DORMANT or state == BossState.INTRO:
		_animate_guardian(delta)
		return
	if state == BossState.EXHAUSTED or state == BossState.PURIFIED:
		_animate_guardian(delta)
		return

	_state_time += delta
	match state:
		BossState.IDLE_RECOVER:
			crystal_exposed = (phase == 3) or (_state_time < 1.35)
			_attack_cooldown -= delta
			if _attack_cooldown <= 0.0:
				_choose_next_attack()
		BossState.SWEEP_ARM:
			_step_sweep_arm(delta)
		BossState.GROUND_SHOCKWAVE:
			_step_ground_shockwave(delta)
		BossState.EMERGING_ROOTS:
			_step_emerging_roots(delta)
		BossState.FALLING_BRANCHES:
			_step_falling_branches(delta)
		BossState.DARK_VOLLEY:
			_step_dark_volley(delta)
		BossState.POISON_MIASMA:
			_step_poison_miasma(delta)
		BossState.SUMMON_SHADOWS:
			_step_summon_shadows(delta)
		BossState.FINAL_RING_BARRAGE:
			_step_final_ring_barrage(delta)

	_animate_guardian(delta)


func _choose_next_attack() -> void:
	crystal_exposed = (phase == 3)
	_state_time = 0.0
	_attack_step = 0
	_hide_all_hazards()
	if _player_ref != null:
		_target_x = _player_ref.global_position.x
	else:
		_target_x = global_position.x - 6.0

	var pool: Array[BossState] = []
	if phase == 1:
		pool = [BossState.SWEEP_ARM, BossState.GROUND_SHOCKWAVE, BossState.EMERGING_ROOTS, BossState.FALLING_BRANCHES, BossState.DARK_VOLLEY]
	elif phase == 2:
		pool = [BossState.SWEEP_ARM, BossState.EMERGING_ROOTS, BossState.DARK_VOLLEY, BossState.POISON_MIASMA, BossState.FALLING_BRANCHES, BossState.SUMMON_SHADOWS]
	else:
		pool = [BossState.FINAL_RING_BARRAGE, BossState.EMERGING_ROOTS, BossState.SWEEP_ARM, BossState.DARK_VOLLEY, BossState.FALLING_BRANCHES]
	state = pool[randi() % pool.size()]


func _end_attack() -> void:
	_hide_all_hazards()
	state = BossState.IDLE_RECOVER
	_state_time = 0.0
	crystal_exposed = true
	_attack_cooldown = 1.65 if phase == 1 else (1.25 if phase == 2 else 1.05)


# --- ATTACK PATTERNS (with clear anticipation & fair dodge windows) ---

func _step_sweep_arm(_delta: float) -> void:
	if _attack_step == 0:
		if _state_time >= 0.78:
			_attack_step = 1
			AudioManager.play_combat_sfx_3d("boss_slam", global_position, AudioManager.BUS_BOSS_COMBAT, -4.0, 0.92, 0.04)
			var dir_x := -1.0 if (_target_x < global_position.x) else 1.0
			CombatVFX.spawn_dark_projectile(global_position + Vector3(dir_x * 2.4, 1.2, 0.12), Vector3(dir_x * 9.5, 0.0, 0.0), 1, 0.95, 1.5, 0.0, 0.25, self)
	elif _state_time >= 1.45:
		_end_attack()


func _step_ground_shockwave(_delta: float) -> void:
	if _attack_step == 0:
		_telegraph_markers[0].visible = true
		_telegraph_markers[0].global_position = Vector3(global_position.x - 4.0, global_position.y + 0.18, 0.25)
		_telegraph_markers[1].visible = true
		_telegraph_markers[1].global_position = Vector3(global_position.x + 4.0, global_position.y + 0.18, 0.25)
		if _state_time >= 0.85:
			_attack_step = 1
			_hide_all_hazards()
			AudioManager.play_combat_sfx_3d("boss_slam", global_position, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.85, 0.04)
			for sdir in [-1.0, 1.0]:
				CombatVFX.spawn_dark_projectile(Vector3(global_position.x + sdir * 1.8, global_position.y + 0.55, 0.12), Vector3(sdir * 8.2, 0.0, 0.0), 1, 0.78, 2.2, 0.0, 0.1, self)
	elif _state_time >= 1.55:
		_end_attack()


func _step_emerging_roots(_delta: float) -> void:
	var count := 2 if phase == 1 else (3 if phase == 2 else 4)
	if _attack_step == 0:
		for i in range(count):
			var rx := clampf(_target_x + (float(i) - float(count - 1) * 0.5) * 4.2, global_position.x - 14.0, global_position.x + 14.0)
			_telegraph_markers[i].visible = true
			_telegraph_markers[i].global_position = Vector3(rx, global_position.y + 0.16, 0.28)
		if _state_time >= 0.92:
			_attack_step = 1
			AudioManager.play_combat_sfx_3d("boss_wave", global_position, AudioManager.BUS_BOSS_COMBAT, -4.5, 0.9, 0.05)
			for i in range(count):
				_telegraph_markers[i].visible = false
				_root_spikes[i].visible = true
				_root_spikes[i].global_position = Vector3(_telegraph_markers[i].global_position.x, global_position.y + 1.8, 0.0)
				CombatVFX.spawn_dark_ink_burst(_root_spikes[i].global_position, 1.2)
				if _player_ref != null and absf(_player_ref.global_position.x - _root_spikes[i].global_position.x) < 1.15 and _player_ref.global_position.y < global_position.y + 3.6:
					if _player_ref.has_method("take_damage"):
						_player_ref.call("take_damage", 1, _root_spikes[i].global_position)
	elif _state_time >= 1.85:
		_end_attack()


func _step_falling_branches(_delta: float) -> void:
	if _attack_step == 0 and _state_time >= 0.65:
		_attack_step = 1
		var count := 3 if phase == 1 else 4
		AudioManager.play_combat_sfx_3d("branch_creak", global_position, AudioManager.BUS_BOSS_COMBAT, -5.0, 0.85, 0.05)
		for i in range(count):
			var fx := clampf(_target_x + (float(i) - float(count - 1) * 0.5) * 3.8, global_position.x - 13.0, global_position.x + 13.0)
			CombatVFX.spawn_dark_projectile(Vector3(fx, global_position.y + 10.5 + float(i) * 1.1, 0.12), Vector3(0.0, -7.8, 0.0), 1, 0.68, 2.0, 0.0, 0.35, self)
	elif _state_time >= 1.75:
		_end_attack()


func _step_dark_volley(_delta: float) -> void:
	if _attack_step == 0 and _state_time >= 0.72:
		_attack_step = 1
		var origin := get_hit_center()
		var to_p := ((_player_ref.global_position + Vector3(0.0, 0.4, 0.0)) - origin) if _player_ref != null else Vector3.LEFT
		to_p.z = 0.0
		to_p = to_p.normalized()
		var fan := [-0.30, 0.0, 0.30] if phase == 1 else [-0.42, -0.15, 0.15, 0.42]
		for ang in fan:
			var d := Vector3(to_p.x * cos(ang) - to_p.y * sin(ang), to_p.x * sin(ang) + to_p.y * cos(ang), 0.0)
			CombatVFX.spawn_dark_projectile(origin, d * (6.2 + float(phase) * 0.65), 1, 0.62, 3.5, 0.35, 0.5, self)
		AudioManager.play_combat_sfx_3d("boss_wave", origin, AudioManager.BUS_BOSS_COMBAT, -4.5, 1.0, 0.05)
	elif _state_time >= 1.55:
		_end_attack()


func _step_poison_miasma(_delta: float) -> void:
	if _attack_step == 0 and _state_time >= 0.75:
		_attack_step = 1
		arena_poison_ground_requested.emit(_target_x, 7.5, 5.5)
		AudioManager.play_combat_sfx_3d("enemy_dark_cast", global_position, AudioManager.BUS_BOSS_COMBAT, -4.5, 0.72, 0.04)
	elif _state_time >= 1.5:
		_end_attack()


func _step_summon_shadows(_delta: float) -> void:
	if _attack_step == 0 and _state_time >= 0.85:
		_attack_step = 1
		if _summon_count < 2 and ResourceLoader.exists("res://scenes/enemy_hollow.tscn") and get_parent() != null:
			var ps: PackedScene = load("res://scenes/enemy_hollow.tscn")
			if ps != null:
				var h := ps.instantiate() as Node3D
				h.global_position = Vector3(global_position.x + (-4.5 if randf() > 0.5 else 4.5), global_position.y + 0.4, 0.0)
				get_parent().add_child(h)
				_summon_count += 1
				CombatVFX.spawn_dark_ink_burst(h.global_position, 1.4)
				h.tree_exited.connect(func() -> void:
					_summon_count = maxi(0, _summon_count - 1)
				)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -5.5, 1.08, 0.04)
	elif _state_time >= 1.6:
		_end_attack()


func _step_final_ring_barrage(_delta: float) -> void:
	if _attack_step == 0 and _state_time >= 0.82:
		_attack_step = 1
		arena_collapse_platforms_requested.emit()
		var origin := get_hit_center()
		for i in range(6):
			var ang := (float(i) / 6.0) * TAU + _time * 0.5
			var d := Vector3(cos(ang), sin(ang) * 0.65, 0.0).normalized()
			CombatVFX.spawn_dark_projectile(origin, d * 6.8, 1, 0.66, 3.2, 0.0, 0.35, self)
		AudioManager.play_combat_sfx_3d("boss_wave", origin, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.85, 0.04)
	elif _state_time >= 1.85:
		_end_attack()


func _animate_guardian(delta: float) -> void:
	if _body_pivot == null:
		return
	var breath := sin(_time * (1.5 if state != BossState.EXHAUSTED else 0.7))
	var slump_y := -0.75 if state in [BossState.EXHAUSTED, BossState.PURIFIED] else 0.0
	_body_pivot.position.y = lerpf(_body_pivot.position.y, 2.5 + breath * 0.14 + slump_y, minf(1.0, delta * 3.5))

	if _head_pivot != null:
		var look_yaw := 0.0
		if _player_ref != null and is_instance_valid(_player_ref):
			look_yaw = clampf((_player_ref.global_position.x - global_position.x) * 0.04, -0.45, 0.45)
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, look_yaw, minf(1.0, delta * 3.5))
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.38 if state == BossState.EXHAUSTED else breath * 0.05, minf(1.0, delta * 3.0))

	if _arm_l != null and _arm_r != null:
		var arm_raise := 0.85 if state == BossState.SWEEP_ARM and _attack_step == 0 else (-0.45 if state == BossState.SWEEP_ARM else 0.0)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, 0.15 + breath * 0.08 + arm_raise, minf(1.0, delta * 5.0))
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, -0.15 - breath * 0.08 - arm_raise, minf(1.0, delta * 5.0))

	if _crystal_node != null:
		_crystal_node.rotation.y += delta * (2.4 if crystal_exposed else 0.8)
		var c_scale := (1.22 if crystal_exposed else 0.92) + sin(_time * 4.5) * 0.06
		_crystal_node.scale = Vector3.ONE * c_scale

	if _crack_mat != null and state != BossState.EXHAUSTED and state != BossState.PURIFIED:
		var target_crack := 0.45 if phase == 1 else (2.2 if phase == 2 else 3.4)
		_crack_mat.emission_energy_multiplier = lerpf(_crack_mat.emission_energy_multiplier, target_crack + _hit_flash * 1.5, minf(1.0, delta * 6.0))

	if _bark_mat != null:
		_bark_mat.emission_energy_multiplier = lerpf(_bark_mat.emission_energy_multiplier, 0.25 + _hit_flash * 1.6, minf(1.0, delta * 10.0))

	for i in range(_floating_stones.size()):
		var st: Node3D = _floating_stones[i]
		var a := _time * (0.65 + float(phase) * 0.2) + float(i) * 1.57
		st.position = Vector3(cos(a) * 2.6, 0.8 + sin(a * 1.6) * 0.55, sin(a) * 1.2 - 0.3)
		st.rotation.y += delta * 0.8

	for i in range(_tendrils.size()):
		var td: Node3D = _tendrils[i]
		td.rotation.z = sin(_time * 1.8 + float(i) * 1.1) * 0.22


func _get_player() -> Node3D:
	var nodes := get_tree().get_nodes_in_group("player")
	if not nodes.is_empty() and nodes[0] is Node3D:
		return nodes[0] as Node3D
	return null
