class_name LumiCombatController
extends Node
## Modular Spiritual Combat Controller attached to Lumi.
## Implements all 6 progressive combat abilities (Spirit Orb, 3-Hit Light Blade,
## Divine Shield + 0.2s Perfect Parry, Spirit Dash + Air Dash + Afterimages,
## Light Explosion + Environment Reactions, and Mother's Embrace 3s Ultimate),
## plus gentle 35-55ms hit-stop, 1.5s energy regeneration delay, and HUD cooldown queries.

signal combat_hit_feedback(world_pos: Vector3, heavy: bool, dir_x: float)
signal shield_parry_triggered(world_pos: Vector3)
signal silver_reflection_triggered(world_pos: Vector3)
signal ultimate_cinematic_started
signal ultimate_cinematic_finished

# Ability tuning constants (matching spec exactly)
const ORB_DAMAGE := 12.0
const ORB_INTERVAL := 0.45
const ORB_RANGE := 8.0

const BLADE_DMG := [15.0, 18.0, 25.0]
const BLADE_COMBO_WINDOW := 0.65
const BLADE_STEP_DUR := [0.28, 0.30, 0.42]

const SHIELD_MAX_DURATION := 3.0
const SHIELD_ENERGY_PER_SEC := 20.0
const SHIELD_COOLDOWN := 5.0
const SHIELD_PARRY_WINDOW := 0.20

## Section 11: Adjustable initial 0.22-second Silver Reflection window (tunable after playtesting).
@export var silver_reflection_window: float = 0.22

const DASH_DURATION := 0.25
const DASH_DISTANCE := 2.8
const DASH_INVULN := 0.18
const DASH_COOLDOWN := 1.5
const DASH_ENERGY_COST := 10.0

const EXPLOSION_DAMAGE := 40.0
const EXPLOSION_RADIUS := 4.5
const EXPLOSION_ENERGY_COST := 45.0
const EXPLOSION_COOLDOWN := 8.0
const EXPLOSION_CHARGE_DUR := 0.60

const ULTIMATE_DAMAGE := 100.0
const ULTIMATE_RADIUS := 14.5
const ULTIMATE_HEAL := 2
const ULTIMATE_DURATION := 3.0

const ENERGY_REGEN_DELAY := 1.5
const ENERGY_REGEN_BASE := 6.0

var _lumi: CharacterBody3D

# Cooldowns & timers
var orb_cd: float = 0.0
var blade_cd: float = 0.0
var blade_combo_step: int = 0
var blade_combo_timer: float = 0.0

var shield_active: bool = false
var shield_time: float = 0.0
var shield_cd: float = 0.0
var shield_parry_glow: float = 0.0
var shield_ripple_strength: float = 0.0
var shield_ripple_time: float = 0.0

var dash_active: bool = false
var dash_timer: float = 0.0
var dash_cd: float = 0.0
var dash_dir: float = 1.0
var air_dash_available: bool = true
var _dash_afterimage_timer: float = 0.0
var _dash_afterimage_idx: int = 0

var explosion_charging: bool = false
var explosion_charge_timer: float = 0.0
var explosion_cd: float = 0.0

var ultimate_active: bool = false
var ultimate_timer: float = 0.0

var energy_spend_delay: float = 0.0
var combat_pose_name: String = ""
var combat_pose_timer: float = 0.0
var combat_pose_dur: float = 0.25

var _hitstop_timer: float = 0.0
var _unavail_sfx_cd: float = 0.0
var _combat_engagement_timer: float = 0.0

# 3D Enchanted Glass Bubble for Divine Shield
var _shield_mesh: MeshInstance3D
var _shield_mat: ShaderMaterial
var _shield_hum_player: AudioStreamPlayer


func setup(lumi_node: CharacterBody3D) -> void:
	_lumi = lumi_node
	_build_shield_bubble()


func _build_shield_bubble() -> void:
	if _lumi == null:
		return
	_shield_mesh = MeshInstance3D.new()
	_shield_mesh.name = "DivineShieldBubble"
	var sp := SphereMesh.new()
	sp.radius = 0.98
	sp.height = 1.96
	sp.radial_segments = 28
	sp.rings = 16
	_shield_mesh.mesh = sp
	_shield_mesh.position = Vector3(0.0, 0.22, 0.0)
	_shield_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_mesh.layers = 2
	if ResourceLoader.exists("res://assets/shaders/divine_shield_bubble.gdshader"):
		_shield_mat = ShaderMaterial.new()
		_shield_mat.shader = load("res://assets/shaders/divine_shield_bubble.gdshader")
		_shield_mat.set_shader_parameter("shield_alpha", 0.0)
		_shield_mesh.material_override = _shield_mat
	_shield_mesh.visible = false
	_lumi.add_child(_shield_mesh)

	_shield_hum_player = AudioStreamPlayer.new()
	_shield_hum_player.bus = AudioManager.BUS_MAGICAL_ABILITIES
	_shield_hum_player.volume_db = -16.0
	if ResourceLoader.exists("res://assets/audio/sfx_shield_hum.wav"):
		var st: AudioStream = load("res://assets/audio/sfx_shield_hum.wav")
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_shield_hum_player.stream = st
	_lumi.add_child(_shield_hum_player)


func notify_energy_spent() -> void:
	energy_spend_delay = ENERGY_REGEN_DELAY


func can_regen_energy() -> bool:
	return energy_spend_delay <= 0.0 and not shield_active and not explosion_charging


func reset_on_floor() -> void:
	air_dash_available = true


func reset_on_respawn() -> void:
	_deactivate_shield(false)
	dash_active = false
	explosion_charging = false
	ultimate_active = false
	blade_combo_step = 0
	blade_combo_timer = 0.0
	combat_pose_name = ""
	air_dash_available = true


func is_action_locking_movement() -> bool:
	return ultimate_active or explosion_charging


func is_dash_invulnerable() -> bool:
	return dash_active and (DASH_DURATION - dash_timer) <= DASH_INVULN


func trigger_hitstop(duration_sec: float = 0.045) -> void:
	if GameState.reduced_motion:
		return
	_hitstop_timer = maxf(_hitstop_timer, clampf(duration_sec, 0.035, 0.055))
	Engine.time_scale = 0.12


func _emit_unavailable(ability_id: String, reason: String) -> void:
	if _unavail_sfx_cd <= 0.0:
		_unavail_sfx_cd = 0.45
		AudioManager.play_combat_sfx("ability_locked", AudioManager.BUS_MAGICAL_ABILITIES, -10.5, 1.0, 0.03)
		GameState.ability_unavailable_feedback.emit(ability_id, reason)


func step_combat(delta: float, on_floor: bool, facing: float) -> Dictionary:
	# Tick hit-stop in unscaled time
	if _hitstop_timer > 0.0:
		var real_dt := delta / maxf(Engine.time_scale, 0.05)
		_hitstop_timer -= real_dt
		if _hitstop_timer <= 0.0 and Engine.time_scale < 0.2:
			Engine.time_scale = 1.0

	if on_floor:
		air_dash_available = true

	# Tick cooldowns
	orb_cd = maxf(0.0, orb_cd - delta)
	blade_cd = maxf(0.0, blade_cd - delta)
	shield_cd = maxf(0.0, shield_cd - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	explosion_cd = maxf(0.0, explosion_cd - delta)
	energy_spend_delay = maxf(0.0, energy_spend_delay - delta)
	_unavail_sfx_cd = maxf(0.0, _unavail_sfx_cd - delta)

	if blade_combo_timer > 0.0:
		blade_combo_timer = maxf(0.0, blade_combo_timer - delta)
		if blade_combo_timer <= 0.0:
			blade_combo_step = 0

	if combat_pose_timer > 0.0:
		combat_pose_timer = maxf(0.0, combat_pose_timer - delta)
		if combat_pose_timer <= 0.0 and not explosion_charging and not ultimate_active:
			combat_pose_name = ""

	# Track combat engagement for HUD auto-show/hide
	var enemy_close := _check_combat_proximity()
	if enemy_close:
		_combat_engagement_timer = 5.0
	else:
		_combat_engagement_timer = maxf(0.0, _combat_engagement_timer - delta)
	GameState.set_in_combat(_combat_engagement_timer > 0.0 or ultimate_active or shield_active)

	# 1. Ultimate Cinematic Active (3s protected sequence)
	if ultimate_active:
		_step_ultimate(delta)
		_update_shield_visuals(delta)
		return {"override_velocity": true, "velocity": Vector3(0.0, sin(ultimate_timer * 3.0) * 0.35, 0.0)}

	# 2. Light Explosion Charging (0.6s)
	if explosion_charging:
		_step_explosion_charge(delta)
		_update_shield_visuals(delta)
		return {"override_velocity": true, "velocity": Vector3(_lumi.velocity.x * 0.82, _lumi.velocity.y * 0.45, 0.0)}

	# 3. Spirit Dash Active (0.25s, 2.8u)
	if dash_active:
		_step_dash(delta)
		_update_shield_visuals(delta)
		var dash_speed := DASH_DISTANCE / DASH_DURATION
		return {"override_velocity": true, "velocity": Vector3(dash_dir * dash_speed, 0.0, 0.0)}

	# --- Process Combat Ability Inputs ---

	# ABILITY SIX: Mother's Embrace (R)
	if Input.is_action_just_pressed("mothers_embrace"):
		if GameState.has_ability("mothers_embrace"):
			if GameState.is_ultimate_ready():
				_start_ultimate()
				return {"override_velocity": true, "velocity": Vector3.ZERO}
			else:
				_emit_unavailable("mothers_embrace", "نور مادر هنوز کامل نشده است")

	# ABILITY FOUR: Spirit Dash (Shift) — can cancel attacks cleanly
	if Input.is_action_just_pressed("spirit_dash"):
		if GameState.has_ability("spirit_dash"):
			var can_air := on_floor or air_dash_available
			if dash_cd > 0.0:
				_emit_unavailable("spirit_dash", "در حال بازیابی")
			elif not can_air:
				_emit_unavailable("spirit_dash", "پس از فرود دوباره ممکن است")
			elif not GameState.consume_energy(DASH_ENERGY_COST):
				_emit_unavailable("spirit_dash", "انرژی روحانی کافی نیست")
			else:
				notify_energy_spent()
				_start_dash(on_floor, facing)
				return {"override_velocity": true, "velocity": Vector3(dash_dir * (DASH_DISTANCE / DASH_DURATION), 0.0, 0.0)}

	# ABILITY THREE: Divine Shield (Hold L)
	if GameState.has_ability("divine_shield"):
		if Input.is_action_pressed("divine_shield"):
			if not shield_active and shield_cd <= 0.0 and GameState.energy > 4.0:
				_activate_shield()
			elif not shield_active and Input.is_action_just_pressed("divine_shield"):
				_emit_unavailable("divine_shield", "سپر در حال بازیابی است")
		elif shield_active:
			_deactivate_shield(true)
	if shield_active:
		_step_shield(delta)

	# ABILITY FIVE: Light Explosion (Q)
	if Input.is_action_just_pressed("light_explosion") and not shield_active:
		if GameState.has_ability("light_explosion"):
			if explosion_cd > 0.0:
				_emit_unavailable("light_explosion", "در حال بازیابی")
			elif not GameState.consume_energy(EXPLOSION_ENERGY_COST):
				_emit_unavailable("light_explosion", "انرژی روحانی کافی نیست")
			else:
				notify_energy_spent()
				_start_explosion_charge()
				return {"override_velocity": true, "velocity": Vector3.ZERO}

	# ABILITY TWO: Light Blade 3-Hit Combo (K)
	if Input.is_action_just_pressed("light_blade") and blade_cd <= 0.0 and not shield_active:
		if GameState.has_ability("light_blade"):
			_perform_light_blade(facing)

	# ABILITY ONE: Spirit Orb (J or LMB, continuous while held, 0 energy cost!)
	if Input.is_action_pressed("spirit_orb") and orb_cd <= 0.0 and blade_cd <= 0.05 and not shield_active:
		if GameState.has_ability("spirit_orb"):
			# Prevent firing when clicking pause button UI on desktop
			if not _is_mouse_over_ui():
				_perform_spirit_orb(facing)

	_update_shield_visuals(delta)
	return {"override_velocity": false}


func _is_mouse_over_ui() -> bool:
	if Input.is_key_pressed(KEY_J):
		return false
	var vp := _lumi.get_viewport()
	if vp == null:
		return false
	return vp.gui_get_hovered_control() != null


# --- ABILITY ONE: SPIRIT ORB ---

func _perform_spirit_orb(facing: float) -> void:
	orb_cd = ORB_INTERVAL
	combat_pose_name = "orb"
	combat_pose_dur = 0.24
	combat_pose_timer = 0.24
	_combat_engagement_timer = maxf(_combat_engagement_timer, 4.0)

	var spawn_pos := _lumi.global_position + Vector3(facing * 0.55, 0.36, 0.15)
	CombatVFX.spawn_spirit_orb(spawn_pos, facing, ORB_DAMAGE, ORB_RANGE)
	AudioManager.play_combat_sfx_3d("orb_charge", spawn_pos, AudioManager.BUS_PLAYER_ATTACKS, -11.0, 1.0, 0.04)
	AudioManager.play_combat_sfx_3d("orb_cast", spawn_pos, AudioManager.BUS_PLAYER_ATTACKS, -6.5, 1.0, 0.05)


# --- ABILITY TWO: LIGHT BLADE (3-HIT COMBO) ---

func _perform_light_blade(facing: float) -> void:
	blade_combo_step = (blade_combo_step % 3) + 1
	blade_combo_timer = BLADE_COMBO_WINDOW
	var dur: float = float(BLADE_STEP_DUR[blade_combo_step - 1])
	blade_cd = dur * 0.78
	combat_pose_name = "blade_%d" % blade_combo_step
	combat_pose_dur = dur
	combat_pose_timer = dur
	_combat_engagement_timer = maxf(_combat_engagement_timer, 4.5)

	# Gentle forward step momentum
	_lumi.velocity.x += facing * (2.2 if blade_combo_step < 3 else 3.2)

	var origin := _lumi.global_position + Vector3(0.0, 0.22, 0.0)
	CombatVFX.spawn_light_blade_slash(origin, facing, blade_combo_step)
	AudioManager.play_combat_sfx_3d("blade_%d" % blade_combo_step, origin, AudioManager.BUS_PLAYER_ATTACKS, -5.5, 1.0, 0.045)

	var dmg: float = float(BLADE_DMG[blade_combo_step - 1])
	var reach := 2.45 if blade_combo_step < 3 else 3.45
	var hit_any := _apply_area_damage(origin, facing, reach, blade_combo_step == 3, dmg, 4.5 + blade_combo_step * 1.4, "light_blade")
	if hit_any:
		AudioManager.play_combat_sfx_3d("blade_hit", origin + Vector3(facing * 1.2, 0.0, 0.0), AudioManager.BUS_PLAYER_ATTACKS, -5.0, 0.96 + blade_combo_step * 0.06, 0.04)
		trigger_hitstop(0.038 if blade_combo_step < 3 else 0.052)
		combat_hit_feedback.emit(origin + Vector3(facing * 1.2, 0.0, 0.0), blade_combo_step == 3, facing)
		GameState.add_ultimate(4.5 + blade_combo_step * 1.5)


# --- ABILITY THREE: DIVINE SHIELD ---

func _activate_shield() -> void:
	shield_active = true
	shield_time = 0.0
	shield_parry_glow = 0.65
	if _shield_mesh != null:
		_shield_mesh.visible = true
	AudioManager.play_combat_sfx_3d("shield_on", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -5.5, 1.0, 0.04)
	if _shield_hum_player != null and _shield_hum_player.stream != null and not AudioManager.muted:
		_shield_hum_player.play()


func _step_shield(delta: float) -> void:
	shield_time += delta
	notify_energy_spent()
	GameState.set_energy(GameState.energy - SHIELD_ENERGY_PER_SEC * delta)
	if shield_time >= SHIELD_MAX_DURATION or GameState.energy <= 1.0:
		_deactivate_shield(true)


func _deactivate_shield(start_cooldown: bool) -> void:
	if not shield_active:
		return
	shield_active = false
	if start_cooldown:
		shield_cd = SHIELD_COOLDOWN
	if _shield_hum_player != null and _shield_hum_player.playing:
		_shield_hum_player.stop()
	if _lumi != null:
		CombatVFX.spawn_shield_bubbles(_lumi.global_position + Vector3(0.0, 0.2, 0.0), 18)
		AudioManager.play_combat_sfx_3d("shield_break", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -7.5, 1.0, 0.05)


## Called by lumi.gd inside take_damage(). Returns true if damage was blocked/parried.
func intercept_incoming_damage(from_pos: Vector3) -> bool:
	if ultimate_active:
		return true
	if is_dash_invulnerable():
		# Perfect Spirit Dash dodge! Brief 0.25s slow-motion + cyan afterimages + ultimate charge
		if _lumi != null and _lumi.has_method("trigger_perfect_dash_dodge"):
			_lumi.call("trigger_perfect_dash_dodge")
		GameState.add_ultimate(16.0)
		return true
	if not shield_active:
		return false

	var impact_vec := (from_pos - _lumi.global_position).normalized()
	if impact_vec.length_squared() < 0.01:
		impact_vec = Vector3(1.0, 0.0, 0.0)
	shield_ripple_strength = 1.35
	shield_ripple_time = 0.0
	if _shield_mat != null:
		_shield_mat.set_shader_parameter("impact_dir", impact_vec)

	# Perfect Shield Parry within 0.2s of activation!
	if shield_time <= SHIELD_PARRY_WINDOW:
		shield_parry_glow = 1.0
		GameState.add_ultimate(18.0)
		GameState.set_energy(GameState.energy + 15.0)
		CombatVFX.spawn_parry_pulse(_lumi.global_position + Vector3(0.0, 0.25, 0.0))
		AudioManager.play_combat_sfx_3d("shield_parry", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -4.0, 1.0, 0.04)
		_apply_area_damage(_lumi.global_position, 1.0, 4.2, true, 20.0, 8.5, "shield_parry")
		trigger_hitstop(0.05)
		shield_parry_triggered.emit(_lumi.global_position)
	else:
		AudioManager.play_combat_sfx_3d("shield_ripple", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -6.0, 1.0, 0.05)
	return true


func play_memory_vision_pose(duration: float = 0.42) -> void:
	combat_pose_name = "memory_vision_cast"
	combat_pose_dur = duration
	combat_pose_timer = duration


## Section 11: Silver Reflection — checks whether Lumi's Divine Shield is within the 0.22s perfect reflection window.
func is_silver_reflection_window_open() -> bool:
	return GameState.has_ability("silver_reflection") and shield_active and shield_time <= silver_reflection_window


func try_silver_reflection(proj_pos: Vector3, _proj_vel: Vector3) -> bool:
	if not is_silver_reflection_window_open():
		return false
	var impact_vec := (proj_pos - _lumi.global_position).normalized()
	if impact_vec.length_squared() < 0.01:
		impact_vec = Vector3(_lumi.facing, 0.0, 0.0)
	shield_ripple_strength = 1.5
	shield_ripple_time = 0.0
	shield_parry_glow = 1.0
	if _shield_mat != null:
		_shield_mat.set_shader_parameter("impact_dir", impact_vec)
		_shield_mat.set_shader_parameter("parry_glow", 1.0)
	GameState.add_ultimate(20.0)
	GameState.set_energy(GameState.energy + 15.0)
	CombatVFX.spawn_silver_reflection_burst(proj_pos)
	AudioManager.play_combat_sfx_3d("silver_reflection", proj_pos, AudioManager.BUS_MAGICAL_ABILITIES, -2.5, 1.0, 0.03)
	silver_reflection_triggered.emit(proj_pos)
	return true


func _update_shield_visuals(delta: float) -> void:
	if _shield_mesh == null or _shield_mat == null:
		return
	var cur_a := float(_shield_mat.get_shader_parameter("shield_alpha"))
	var target_a := 1.0 if shield_active else 0.0
	cur_a = move_toward(cur_a, target_a, delta * (7.5 if shield_active else 5.5))
	_shield_mat.set_shader_parameter("shield_alpha", cur_a)
	_shield_mesh.visible = cur_a > 0.01

	shield_parry_glow = move_toward(shield_parry_glow, 0.0, delta * 2.4)
	_shield_mat.set_shader_parameter("parry_glow", shield_parry_glow)
	if shield_ripple_strength > 0.01:
		shield_ripple_time += delta
		shield_ripple_strength = move_toward(shield_ripple_strength, 0.0, delta * 2.2)
		_shield_mat.set_shader_parameter("ripple_strength", shield_ripple_strength)
		_shield_mat.set_shader_parameter("ripple_time", shield_ripple_time)


# --- ABILITY FOUR: SPIRIT DASH ---

func _start_dash(on_floor: bool, facing: float) -> void:
	dash_active = true
	dash_timer = DASH_DURATION
	dash_cd = DASH_COOLDOWN
	if not on_floor:
		air_dash_available = false
	var input_x := Input.get_axis("move_left", "move_right")
	dash_dir = signf(input_x) if absf(input_x) > 0.15 else facing
	_lumi.facing = dash_dir
	_dash_afterimage_timer = 0.0
	_dash_afterimage_idx = 0
	combat_pose_name = "dash"
	combat_pose_dur = DASH_DURATION
	combat_pose_timer = DASH_DURATION
	AudioManager.play_combat_sfx_3d("dash_whoosh", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -5.5, 1.0, 0.05)
	AudioManager.play_combat_sfx_3d("dash_shimmer", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -9.0, 1.0, 0.05)
	CombatVFX.spawn_dash_afterimage(_lumi.global_position, dash_dir, 0)


func _step_dash(delta: float) -> void:
	dash_timer -= delta
	_dash_afterimage_timer -= delta
	if _dash_afterimage_timer <= 0.0 and _dash_afterimage_idx < 4:
		_dash_afterimage_idx += 1
		_dash_afterimage_timer = DASH_DURATION / 4.2
		CombatVFX.spawn_dash_afterimage(_lumi.global_position, dash_dir, _dash_afterimage_idx)
	if dash_timer <= 0.0:
		dash_active = false
		_lumi.velocity.x = dash_dir * 3.2


# --- ABILITY FIVE: LIGHT EXPLOSION ---

func _start_explosion_charge() -> void:
	explosion_charging = true
	explosion_charge_timer = EXPLOSION_CHARGE_DUR
	explosion_cd = EXPLOSION_COOLDOWN
	combat_pose_name = "explosion_charge"
	combat_pose_dur = EXPLOSION_CHARGE_DUR
	combat_pose_timer = EXPLOSION_CHARGE_DUR
	AudioManager.play_combat_sfx_3d("explosion_charge", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -5.5, 1.0, 0.04)


func _step_explosion_charge(delta: float) -> void:
	explosion_charge_timer -= delta
	# Gather golden particles inward toward Lumi's heart
	if randf() < 0.45:
		var ang := randf() * TAU
		var rad := randf_range(1.4, 2.6)
		var ppos := _lumi.global_position + Vector3(cos(ang) * rad, sin(ang) * rad + 0.25, 0.22)
		var to_heart := (_lumi.global_position + Vector3(0.0, 0.25, 0.22) - ppos).normalized()
		CombatVFX.spawn_soft_sprite({
			"tex": "petal",
			"pos": ppos,
			"vel": to_heart * randf_range(3.2, 5.4),
			"start_scale": Vector3.ONE * 0.22,
			"end_scale": Vector3.ONE * 0.06,
			"life": 0.28,
			"opacity": 0.85,
		})
	if explosion_charge_timer <= 0.0:
		explosion_charging = false
		_release_light_explosion()


func _release_light_explosion() -> void:
	var center := _lumi.global_position + Vector3(0.0, 0.2, 0.0)
	combat_pose_name = "explosion_release"
	combat_pose_dur = 0.36
	combat_pose_timer = 0.36
	CombatVFX.spawn_light_explosion_wave(center, EXPLOSION_RADIUS)
	AudioManager.play_combat_sfx_3d("explosion_release", center, AudioManager.BUS_MAGICAL_ABILITIES, -4.0, 1.0, 0.04)
	AudioManager.duck_ambience(-5.0, 1.2)

	# Damage & smooth knockback to all enemies/boss within 4.5u
	var hit_any := _apply_area_damage(center, 1.0, EXPLOSION_RADIUS, true, EXPLOSION_DAMAGE, 9.5, "light_explosion")
	if hit_any:
		trigger_hitstop(0.05)
		GameState.add_ultimate(10.0)
	combat_hit_feedback.emit(center, true, 0.0)

	# Environmental reactions: open nearby flowers, bend grass/vines, ripple water
	if _lumi.has_method("_notify_light_burst_targets"):
		_lumi.call("_notify_light_burst_targets", false)
	if ForestWind != null and ForestWind.has_method("trigger_gust_impulse"):
		ForestWind.call("trigger_gust_impulse", 1.8)
	for v in _lumi.get_tree().get_nodes_in_group("swing_vines"):
		if v is Node3D and is_instance_valid(v):
			var d := (v as Node3D).global_position.distance_to(center)
			if d <= EXPLOSION_RADIUS + 3.0 and v.has_method("apply_external_impulse"):
				v.call("apply_external_impulse", signf((v as Node3D).global_position.x - center.x) * 3.5)


# --- ABILITY SIX: MOTHER'S EMBRACE ULTIMATE ---

func _start_ultimate() -> void:
	if not GameState.consume_ultimate():
		return
	ultimate_active = true
	ultimate_timer = 0.0
	combat_pose_name = "ultimate"
	combat_pose_dur = ULTIMATE_DURATION
	combat_pose_timer = ULTIMATE_DURATION

	var center := _lumi.global_position
	CombatVFX.spawn_mother_embrace_silhouette(center)
	AudioManager.duck_ambience(-10.0, 3.2)
	AudioManager.play_combat_sfx("ultimate_swell", AudioManager.BUS_MAGICAL_ABILITIES, -4.5, 1.0, 0.01)
	AudioManager.play_combat_sfx("vo_mother_embrace", AudioManager.BUS_DIALOGUE, -2.5, 1.0, 0.0)
	ultimate_cinematic_started.emit()


func _step_ultimate(delta: float) -> void:
	var prev_t := ultimate_timer
	ultimate_timer += delta

	# Release the grand white & rose-gold wave at 1.45s (as Mother embraces Lumi & unfolds wings)
	if prev_t < 1.45 and ultimate_timer >= 1.45:
		var center := _lumi.global_position
		CombatVFX.spawn_mother_embrace_wave(center)
		AudioManager.play_combat_sfx("ultimate_wave", AudioManager.BUS_MAGICAL_ABILITIES, -3.5, 1.0, 0.02)
		_apply_area_damage(center, 1.0, ULTIMATE_RADIUS, true, ULTIMATE_DAMAGE, 13.5, "mothers_embrace")
		GameState.set_health(GameState.health + ULTIMATE_HEAL)
		combat_hit_feedback.emit(center, true, 0.0)

	if ultimate_timer >= ULTIMATE_DURATION:
		ultimate_active = false
		combat_pose_name = ""
		ultimate_cinematic_finished.emit()


# --- SHARED AREA DAMAGE & PROXIMITY ---

func _apply_area_damage(
	origin: Vector3,
	facing: float,
	radius: float,
	full_circle: bool,
	damage: float,
	kb_force: float,
	source_id: String
) -> bool:
	var hit_any := false
	var targets: Array[Node] = []
	targets.append_array(_lumi.get_tree().get_nodes_in_group("enemies"))
	targets.append_array(_lumi.get_tree().get_nodes_in_group("boss_targets"))

	for node in targets:
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var n3 := node as Node3D
		if "is_purifying" in n3 and bool(n3.get("is_purifying")):
			continue
		var tpos := n3.global_position + Vector3(0.0, 0.6, 0.0)
		if n3.has_method("get_hit_center"):
			tpos = n3.call("get_hit_center")
		var diff := tpos - origin
		diff.z = 0.0
		if not full_circle and diff.x * facing < -0.55:
			continue
		var extra_rad := 0.85
		if n3.has_method("get_hit_radius"):
			extra_rad = float(n3.call("get_hit_radius"))
		if diff.length() <= radius + extra_rad:
			hit_any = true
			var kdir := signf(diff.x) if absf(diff.x) > 0.05 else facing
			var kb := Vector3(kdir * kb_force, 2.2, 0.0)
			if n3.has_method("take_combat_damage"):
				n3.call("take_combat_damage", damage, tpos, kb, source_id)
			elif n3.has_method("repel_from"):
				n3.call("repel_from", origin)
			CombatVFX.spawn_flower_impact_burst(tpos, 0.85)

	# Section 06: Magical attacks ripple interactive silk threads & shatter corrupted threads into silver particles
	for st in _lumi.get_tree().get_nodes_in_group("interactive_silver_threads"):
		if st is Node3D and is_instance_valid(st):
			var st3 := st as Node3D
			var sdiff := st3.global_position - origin
			sdiff.z = 0.0
			if sdiff.length() <= radius + 3.2 and st3.has_method("on_magic_impulse"):
				st3.call("on_magic_impulse", origin, clampf(damage / 20.0, 0.75, 2.2))
	return hit_any


func _check_combat_proximity() -> bool:
	if _lumi == null or not _lumi.is_inside_tree():
		return false
	for grp in ["enemies", "boss_targets"]:
		for node in _lumi.get_tree().get_nodes_in_group(grp):
			if node is Node3D and is_instance_valid(node):
				if "is_purifying" in node and bool(node.get("is_purifying")):
					continue
				if _lumi.global_position.distance_to((node as Node3D).global_position) <= 16.0:
					return true
	return false


func get_hud_cooldowns() -> Dictionary:
	return {
		"spirit_orb": {"unlocked": GameState.has_ability("spirit_orb"), "cd": orb_cd, "max_cd": ORB_INTERVAL},
		"light_blade": {"unlocked": GameState.has_ability("light_blade"), "cd": blade_cd, "max_cd": 0.35, "combo": blade_combo_step},
		"divine_shield": {
			"unlocked": GameState.has_ability("divine_shield"),
			"cd": shield_cd,
			"max_cd": SHIELD_COOLDOWN,
			"active": shield_active,
			"silver_reflection": GameState.has_ability("silver_reflection"),
		},
		"spirit_dash": {"unlocked": GameState.has_ability("spirit_dash"), "cd": dash_cd, "max_cd": DASH_COOLDOWN},
		"light_explosion": {"unlocked": GameState.has_ability("light_explosion"), "cd": explosion_cd, "max_cd": EXPLOSION_COOLDOWN},
		"mothers_embrace": {"unlocked": GameState.has_ability("mothers_embrace"), "cd": 0.0, "max_cd": 1.0, "ready": GameState.is_ultimate_ready()},
	}
