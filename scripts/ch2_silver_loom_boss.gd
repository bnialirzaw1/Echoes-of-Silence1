class_name SilverLoomBoss
extends Node3D
## SECTION 24: FINAL BOSS — ARACHNA («آراخنا؛ ملکه عنکبوت‌های سایه‌ای»)
## Located in Region 12: The Palace of Silver Threads («کاخِ تارهای نقره‌ای»).
## Challenging, fair, 4-phase cinematic boss fight (~7–10 minutes for a first-time player):
## - Procedural 8-leg alternating-gait stepping & 2-bone analytical Inverse Kinematics (IK)
##   interacting naturally with terrain, silk bridges, walls, and ceiling surfaces.
## - Smooth body weight distribution & secondary spring motion on silk veils & broken crown.
## - Phase 1 (100%–75%): The Silver Weaver — Silk Anchors (destroy to expose weak point),
##   sweeping silk, falling cocoons, elastic thread traps, ground piercing, short-distance steps.
## - Phase 2 (75%–50%): The Broken Crown — Climbs onto walls & ceiling, vertical silk lances,
##   multiple silk projectiles, small summoned shadow enemies, collapsing arena sections.
## - Phase 3 (50%–25%): The Mirror of Grief — 3 spectral duplicates, Memory Vision detection,
##   Silver Reflection projectile parries, alternating puzzle/combat beats, daughter whispers.
## - Phase 4 (25%–0%): A Mother's Despair — Armor shatters, dark energy spreads, palace collapses,
##   rapid silk attacks, expanding dark waves, disappearing platforms, falling crystal fragments,
##   combined patterns, and short safe recovery windows.

signal intro_requested(boss_node: Node3D)
signal phase_changed(new_phase: int)
signal darkness_foreshadow_requested(boss_node: Node3D)
signal purification_ending_requested(boss_node: Node3D)
signal palace_collapse_changed(intensity: float)

const BOSS_NAME_FA := "آراخنا؛ ملکه عنکبوت‌های سایه‌ای"
const MAX_HP := 3200.0

# Arena bounds in Region 12 (Palace of Silver Threads)
const ARENA_MIN_X := 2596.0
const ARENA_MAX_X := 2692.0
const ARENA_CENTER_X := 2644.0
const ARENA_FLOOR_Y := 12.1
const ARENA_CEILING_Y := 26.2

enum State {
	DORMANT,
	INTRO,
	ACTIVE,
	EXHAUSTED,
	PURIFIED,
}

enum SurfaceMode {
	FLOOR,
	WALL_LEFT,
	WALL_RIGHT,
	CEILING,
}

var hp: float = MAX_HP
var phase: int = 1
var state: State = State.DORMANT
var is_purifying: bool = false
var armor_active: bool = true
var weak_point_exposed: bool = false
var surface_mode: SurfaceMode = SurfaceMode.FLOOR

var _time: float = 0.0
var _atk_timer: float = 2.0
var _atk_step: int = 0
var _stun_timer: float = 0.0
var _recovery_timer: float = 0.0
var _whisper_timer: float = 9.0
var _whisper_idx: int = 0
var _crystal_rain_timer: float = 3.2
var _origin: Vector3 = Vector3.ZERO
var _target_body_pos: Vector3 = Vector3.ZERO
var _body_vel: Vector3 = Vector3.ZERO
var _prev_body_pos: Vector3 = Vector3.ZERO
var _player_ref: Node3D = null

# Section 25 & 26 narrative/cinematic state
var _darkness_foreshadow_triggered: bool = false
var _phase4_elapsed: float = 0.0
var _cinematic_paused: bool = false
var _collapsed_pose: bool = false
var _purification_dissolve: float = 0.0

# Phase-specific dynamic entities (tracked for clean reset on retry / victory)
var _encounter_root: Node3D
var _active_anchors: Array[Node3D] = []
var _active_duplicates: Array[Node3D] = []
var _summoned_enemies: Array[Node3D] = []
var _arena_platforms: Array[Node3D] = []
var _anchor_respawn_timer: float = 0.0
var _mirror_puzzle_active: bool = false
var _mirror_respawn_timer: float = 0.0
var _perch_timer: float = 0.0
var _perch_idx: int = 0
var _armor_shattered: bool = false

# Articulated Arachna Spider-Queen Rig
var _rig_root: Node3D
var _torso_root: Node3D
var _leg_container: Node3D
var _crown_root: Node3D
var _crown_shards: Array[Node3D] = []
var _crown_shard_bases: Array[Vector3] = []
var _silk_veils: Array[MeshInstance3D] = []
var _armor_plates: Array[MeshInstance3D] = []
var _loom_rings: Array[Node3D] = []
var _heart_mesh: MeshInstance3D
var _heart_mat: StandardMaterial3D
var _armor_mat: StandardMaterial3D
var _violet_mat: StandardMaterial3D
var _silk_mat: StandardMaterial3D
var _crown_mat: StandardMaterial3D
var _heart_light: OmniLight3D
var _real_queen_label: Label3D
var _weak_point_halo: MeshInstance3D

# Section 26: Arachna's original gentle spiritual form (revealed when her dark shell dissolves)
var _spiritual_form_root: Node3D = null
var _spiritual_mat: StandardMaterial3D = null
var _spiritual_veil_mat: StandardMaterial3D = null
var _spiritual_halo_mat: StandardMaterial3D = null
var _daughter_reunion_wisp: MeshInstance3D = null
var _daughter_wisp_mat: StandardMaterial3D = null

# Procedural 8-Leg 2-Bone Analytical IK State
const LEG_COUNT := 8
const FEMUR_LEN := 3.55
const TIBIA_LEN := 4.35
var _leg_hips: Array[Node3D] = []
var _leg_femurs: Array[MeshInstance3D] = []
var _leg_knees: Array[MeshInstance3D] = []
var _leg_tibias: Array[MeshInstance3D] = []
var _leg_foot_world: Array[Vector3] = []
var _leg_step_start: Array[Vector3] = []
var _leg_step_target: Array[Vector3] = []
var _leg_step_t: Array[float] = []
var _leg_stepping: Array[bool] = []
var _leg_sides: Array[float] = []
var _leg_indices: Array[int] = []
var _ik_initialized: bool = false

# Secondary spring motion state
var _veil_sway_lag: Vector2 = Vector2.ZERO
var _crown_lag: Vector3 = Vector3.ZERO
var _body_weight_y: float = 0.0
var _body_tilt_z: float = 0.0

# Seated -> Rising cinematic state (0.0 = regally seated on throne, 1.0 = towering battle stance)
var _rise_progress: float = 0.0
var _target_rise: float = 0.0

const DAUGHTER_WHISPERS_FA := [
	"آراخنا (نجوای آرام): «سِلِنا... دخترکم، کجایی؟»",
	"آراخنا (نجوای لرزان): «سِلِنا... چرا صدایت دیگر در تارها نمی‌پیچد؟»",
	"آراخنا (در اندوه): «سِلِنا... نرو، تاریکی این باغ بی‌تو خیلی سرد است...»",
	"آراخنا (با اشک): «سِلِنا... هنوز تاجِ گل‌های نقره‌ای‌ات را نگه داشته‌ام...»",
]


func _ready() -> void:
	add_to_group("boss_targets")
	add_to_group("silver_loom_boss")
	_origin = global_position
	_target_body_pos = _origin
	_prev_body_pos = _origin

	_encounter_root = Node3D.new()
	_encounter_root.name = "ArachnaEncounterEntities"
	add_child(_encounter_root)

	_build_arachna_queen_rig()
	_build_procedural_ik_legs()

	if GameState.boss_silver_loom_defeated:
		state = State.PURIFIED
		is_purifying = true
		_rise_progress = 0.25
		_target_rise = 0.25
		apply_purification_visual(1.0)
	else:
		_rise_progress = 0.0
		_target_rise = 0.0


func register_arena_platforms(platforms: Array[Node3D]) -> void:
	_arena_platforms = platforms


func _build_arachna_queen_rig() -> void:
	_rig_root = Node3D.new()
	_rig_root.name = "ArachnaQueenRig"
	add_child(_rig_root)

	# 1. Elegant Silver Armor material (polished moonlit silver-pearl carapace)
	_armor_mat = StandardMaterial3D.new()
	_armor_mat.albedo_color = Color(0.84, 0.88, 0.96)
	_armor_mat.metallic = 0.78
	_armor_mat.roughness = 0.24
	_armor_mat.emission_enabled = true
	_armor_mat.emission = Color(0.36, 0.44, 0.64)
	_armor_mat.emission_energy_multiplier = 0.42

	# 2. Dark Violet Energy material (deep amethyst pulsing core & arcane veins)
	_violet_mat = StandardMaterial3D.new()
	_violet_mat.albedo_color = Color(0.36, 0.14, 0.68)
	_violet_mat.emission_enabled = true
	_violet_mat.emission = Color(0.58, 0.22, 0.96)
	_violet_mat.emission_energy_multiplier = 2.65
	_violet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# 3. Flowing Translucent Silk material
	_silk_mat = StandardMaterial3D.new()
	_silk_mat.albedo_color = Color(0.86, 0.90, 1.0, 0.46)
	_silk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_silk_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_silk_mat.emission_enabled = true
	_silk_mat.emission = Color(0.66, 0.72, 1.0)
	_silk_mat.emission_energy_multiplier = 1.15

	# 4. Broken Moonlight Crown material
	_crown_mat = StandardMaterial3D.new()
	_crown_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.96)
	_crown_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_crown_mat.emission_enabled = true
	_crown_mat.emission = Color(0.86, 0.94, 1.0)
	_crown_mat.emission_energy_multiplier = 2.9
	_crown_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# 5. Luminous Heart Weak-Point material
	_heart_mat = StandardMaterial3D.new()
	_heart_mat.albedo_color = Color(0.76, 0.56, 1.0)
	_heart_mat.emission_enabled = true
	_heart_mat.emission = Color(0.68, 0.44, 1.0)
	_heart_mat.emission_energy_multiplier = 3.2
	_heart_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Torso root (rotates to align with wall/ceiling surfaces and carries body weight distribution)
	_torso_root = Node3D.new()
	_torso_root.name = "TorsoRoot"
	_rig_root.add_child(_torso_root)

	# Dark violet inner core abdomen (exposed dramatically in Phase 4 when silver armor shatters!)
	var inner_abdomen := MeshInstance3D.new()
	var iasp := SphereMesh.new()
	iasp.radius = 2.05
	iasp.height = 3.9
	inner_abdomen.mesh = iasp
	inner_abdomen.scale = Vector3(1.12, 0.88, 1.02)
	inner_abdomen.position = Vector3(0.0, 2.3, -1.65)
	inner_abdomen.material_override = _violet_mat
	_torso_root.add_child(inner_abdomen)

	# Massive armored silver spider abdomen shell (shatters in Phase 4)
	var abdomen := MeshInstance3D.new()
	var asp := SphereMesh.new()
	asp.radius = 2.35
	asp.height = 4.4
	asp.radial_segments = 18
	asp.rings = 10
	abdomen.mesh = asp
	abdomen.scale = Vector3(1.18, 0.92, 1.08)
	abdomen.position = Vector3(0.0, 2.3, -1.65)
	abdomen.material_override = _armor_mat
	_torso_root.add_child(abdomen)
	_armor_plates.append(abdomen)

	# Pulsing dark-violet energy veins banding the abdomen
	for vi in range(3):
		var band := MeshInstance3D.new()
		var btm := TorusMesh.new()
		btm.inner_radius = 1.95 - float(vi) * 0.25
		btm.outer_radius = 2.12 - float(vi) * 0.25
		band.mesh = btm
		band.position = Vector3(0.0, 1.65 + float(vi) * 0.72, -1.62)
		band.rotation_degrees = Vector3(12.0, 0.0, 0.0)
		band.material_override = _violet_mat
		_torso_root.add_child(band)

	# Regal armored upper torso & gown silhouette
	var gown := MeshInstance3D.new()
	var gcy := CylinderMesh.new()
	gcy.bottom_radius = 1.65
	gcy.top_radius = 0.72
	gcy.height = 4.2
	gcy.radial_segments = 16
	gown.mesh = gcy
	gown.position = Vector3(0.0, 3.2, 0.15)
	gown.material_override = _armor_mat
	_torso_root.add_child(gown)

	# Sculpted silver pauldrons (shatter in Phase 4)
	for side in [-1.0, 1.0]:
		var pauldron := MeshInstance3D.new()
		var psp := SphereMesh.new()
		psp.radius = 0.76
		psp.height = 0.96
		pauldron.mesh = psp
		pauldron.scale = Vector3(1.25, 0.78, 0.95)
		pauldron.position = Vector3(side * 1.18, 4.75, 0.22)
		pauldron.rotation_degrees = Vector3(0.0, 0.0, side * -22.0)
		pauldron.material_override = _armor_mat
		_torso_root.add_child(pauldron)
		_armor_plates.append(pauldron)

	# Veiled noble head + 6 luminous grieving eyes
	var head := MeshInstance3D.new()
	var hsp := SphereMesh.new()
	hsp.radius = 0.68
	hsp.height = 1.48
	head.mesh = hsp
	head.position = Vector3(0.0, 5.75, 0.35)
	head.material_override = _armor_mat
	_torso_root.add_child(head)

	var eye_specs := [
		Vector3(-0.34, 5.78, 0.96), Vector3(-0.16, 5.90, 1.02),
		Vector3(0.16, 5.90, 1.02), Vector3(0.34, 5.78, 0.96),
		Vector3(-0.24, 5.62, 0.98), Vector3(0.24, 5.62, 0.98),
	]
	for ei in range(eye_specs.size()):
		var eye := MeshInstance3D.new()
		var esp := SphereMesh.new()
		esp.radius = 0.095 if ei < 4 else 0.068
		esp.height = esp.radius * 2.0
		eye.mesh = esp
		eye.position = eye_specs[ei]
		eye.material_override = _crown_mat
		_torso_root.add_child(eye)

	# Crown resembling Broken Moonlight (fractured silver crescent + 5 floating lunar shards)
	_crown_root = Node3D.new()
	_crown_root.position = Vector3(0.0, 6.65, 0.35)
	_torso_root.add_child(_crown_root)

	for side in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var hpm := PrismMesh.new()
		hpm.size = Vector3(0.42, 1.55, 0.24)
		horn.mesh = hpm
		horn.position = Vector3(side * 0.78, 0.36, 0.0)
		horn.rotation_degrees = Vector3(0.0, 0.0, side * -32.0)
		horn.material_override = _crown_mat
		_crown_root.add_child(horn)

	var shard_offsets := [
		Vector3(-0.92, 1.05, 0.08), Vector3(-0.44, 1.32, 0.14),
		Vector3(0.0, 1.58, 0.18),
		Vector3(0.44, 1.32, 0.14), Vector3(0.92, 1.05, 0.08),
	]
	for si in range(shard_offsets.size()):
		var sh := MeshInstance3D.new()
		var spm := PrismMesh.new()
		var sc := 0.34 if si == 2 else 0.24
		spm.size = Vector3(sc, sc * 2.1, sc * 0.6)
		sh.mesh = spm
		sh.position = shard_offsets[si]
		sh.rotation_degrees = Vector3(0.0, float(si) * 28.0, (float(si) - 2.0) * -14.0)
		sh.material_override = _crown_mat
		_crown_root.add_child(sh)
		_crown_shards.append(sh)
		_crown_shard_bases.append(shard_offsets[si])

	# Flowing Translucent Silk Veils streaming gracefully from her shoulders and waist
	for side in [-1.0, 1.0]:
		for vi in range(3):
			var veil := MeshInstance3D.new()
			var vqm := QuadMesh.new()
			vqm.size = Vector2(1.45 + float(vi) * 0.32, 4.6 + float(vi) * 0.85)
			veil.mesh = vqm
			veil.position = Vector3(side * (1.25 + float(vi) * 0.65), 2.75 - float(vi) * 0.2, -0.35 - float(vi) * 0.35)
			veil.rotation_degrees = Vector3(0.0, side * 14.0, side * (8.0 + float(vi) * 7.0))
			veil.material_override = _silk_mat
			veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_torso_root.add_child(veil)
			_silk_veils.append(veil)

	# Luminous Heart Weak-Point + exposed golden-violet halo
	_heart_mesh = MeshInstance3D.new()
	var hp_m := PrismMesh.new()
	hp_m.size = Vector3(1.18, 1.72, 1.18)
	_heart_mesh.mesh = hp_m
	_heart_mesh.position = Vector3(0.0, 3.6, 1.15)
	_heart_mesh.material_override = _heart_mat
	_torso_root.add_child(_heart_mesh)

	_weak_point_halo = MeshInstance3D.new()
	var wtm := TorusMesh.new()
	wtm.inner_radius = 1.45
	wtm.outer_radius = 1.65
	_weak_point_halo.mesh = wtm
	_weak_point_halo.position = Vector3(0.0, 3.6, 1.15)
	_weak_point_halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var wh_mat := StandardMaterial3D.new()
	wh_mat.albedo_color = Color(1.0, 0.92, 0.62, 0.85)
	wh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wh_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wh_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wh_mat.emission_enabled = true
	wh_mat.emission = Color(1.0, 0.88, 0.48)
	wh_mat.emission_energy_multiplier = 3.0
	wh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_weak_point_halo.material_override = wh_mat
	_weak_point_halo.visible = false
	_torso_root.add_child(_weak_point_halo)

	_heart_light = OmniLight3D.new()
	_heart_light.light_color = Color(0.72, 0.56, 1.0)
	_heart_light.light_energy = 2.4
	_heart_light.omni_range = 16.0
	_heart_light.light_cull_mask = 1
	_heart_light.position = Vector3(0.0, 3.8, 1.8)
	_torso_root.add_child(_heart_light)

	# Three colossal rotating silver-and-violet astrolabe rings behind Arachna
	for i in range(3):
		var ring_holder := Node3D.new()
		ring_holder.position = Vector3(0.0, 3.8, -1.2)
		_torso_root.add_child(ring_holder)
		var rm := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 3.0 + float(i) * 1.15
		tm.outer_radius = 3.18 + float(i) * 1.15
		tm.rings = 36
		rm.mesh = tm
		rm.rotation_degrees = Vector3(90.0 + float(i) * 20.0, float(i) * 35.0, 0.0)
		rm.material_override = _violet_mat if i == 1 else _crown_mat
		ring_holder.add_child(rm)
		_loom_rings.append(ring_holder)

	# Memory Vision label revealing the real queen in Phase 3
	_real_queen_label = Label3D.new()
	_real_queen_label.text = "قلبِ واقعیِ آراخنا"
	_real_queen_label.position = Vector3(0.0, 8.2, 0.2)
	_real_queen_label.font_size = 28
	_real_queen_label.pixel_size = 0.0095
	_real_queen_label.modulate = Color(1.0, 0.92, 0.64, 0.0)
	_real_queen_label.outline_modulate = Color(0.06, 0.04, 0.14, 0.0)
	_real_queen_label.outline_size = 5
	_real_queen_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_torso_root.add_child(_real_queen_label)

	# Section 26: Arachna's Original Gentle Spiritual Form (hidden until her dark outer shell dissolves)
	_build_original_spiritual_form()


func _build_original_spiritual_form() -> void:
	_spiritual_form_root = Node3D.new()
	_spiritual_form_root.name = "ArachnaOriginalSpiritualForm"
	_spiritual_form_root.visible = false
	_rig_root.add_child(_spiritual_form_root)

	_spiritual_mat = StandardMaterial3D.new()
	_spiritual_mat.albedo_color = Color(0.95, 0.97, 1.0, 0.0)
	_spiritual_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spiritual_mat.emission_enabled = true
	_spiritual_mat.emission = Color(0.88, 0.94, 1.0)
	_spiritual_mat.emission_energy_multiplier = 1.9
	_spiritual_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_spiritual_veil_mat = StandardMaterial3D.new()
	_spiritual_veil_mat.albedo_color = Color(0.96, 0.95, 1.0, 0.0)
	_spiritual_veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spiritual_veil_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spiritual_veil_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_spiritual_veil_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_spiritual_veil_mat.emission_enabled = true
	_spiritual_veil_mat.emission = Color(0.92, 0.96, 1.0)
	_spiritual_veil_mat.emission_energy_multiplier = 1.4
	_spiritual_veil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Graceful kneeling/seated maternal spiritual gown
	var gown := MeshInstance3D.new()
	var gcy := CylinderMesh.new()
	gcy.bottom_radius = 1.32
	gcy.top_radius = 0.42
	gcy.height = 3.1
	gcy.radial_segments = 18
	gown.mesh = gcy
	gown.position = Vector3(0.0, 1.55, 0.0)
	gown.material_override = _spiritual_mat
	gown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spiritual_form_root.add_child(gown)

	# Gentle head & softly bowed posture
	var head := MeshInstance3D.new()
	var hsp := SphereMesh.new()
	hsp.radius = 0.52
	hsp.height = 1.08
	head.mesh = hsp
	head.position = Vector3(0.0, 3.55, 0.14)
	head.material_override = _spiritual_mat
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spiritual_form_root.add_child(head)

	# Flowing luminous moonlit veil & shoulder ribbons
	for side in [-1.0, 1.0]:
		var veil := MeshInstance3D.new()
		var vqm := QuadMesh.new()
		vqm.size = Vector2(1.4, 3.2)
		veil.mesh = vqm
		veil.position = Vector3(side * 0.78, 2.25, -0.28)
		veil.rotation_degrees = Vector3(0.0, side * 12.0, side * 14.0)
		veil.material_override = _spiritual_veil_mat
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spiritual_form_root.add_child(veil)

	# Soft radiant silver halo behind her head
	_spiritual_halo_mat = StandardMaterial3D.new()
	_spiritual_halo_mat.albedo_color = Color(0.96, 0.98, 1.0, 0.0)
	_spiritual_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spiritual_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spiritual_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_spiritual_halo_mat.emission_enabled = true
	_spiritual_halo_mat.emission = Color(0.94, 0.96, 1.0)
	_spiritual_halo_mat.emission_energy_multiplier = 2.6
	_spiritual_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var halo := MeshInstance3D.new()
	var htm := TorusMesh.new()
	htm.inner_radius = 1.05
	htm.outer_radius = 1.18
	htm.rings = 32
	halo.mesh = htm
	halo.position = Vector3(0.0, 3.65, -0.35)
	halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	halo.material_override = _spiritual_halo_mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spiritual_form_root.add_child(halo)

	# Subtle warm silver-golden wisp that rises beside Arachna as she dissolves (emotional reunion hint)
	_daughter_wisp_mat = StandardMaterial3D.new()
	_daughter_wisp_mat.albedo_color = Color(1.0, 0.95, 0.80, 0.0)
	_daughter_wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_daughter_wisp_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_daughter_wisp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_daughter_wisp_mat.emission_enabled = true
	_daughter_wisp_mat.emission = Color(1.0, 0.92, 0.72)
	_daughter_wisp_mat.emission_energy_multiplier = 3.2
	_daughter_wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_daughter_reunion_wisp = MeshInstance3D.new()
	var wsp := SphereMesh.new()
	wsp.radius = 0.26
	wsp.height = 0.56
	_daughter_reunion_wisp.mesh = wsp
	_daughter_reunion_wisp.position = Vector3(1.15, 2.1, 0.35)
	_daughter_reunion_wisp.material_override = _daughter_wisp_mat
	_daughter_reunion_wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_daughter_reunion_wisp.visible = false
	_spiritual_form_root.add_child(_daughter_reunion_wisp)


func _build_procedural_ik_legs() -> void:
	## Creates 8 world-space articulated 2-bone IK legs (hip -> femur -> violet knee orb -> tibia claw)
	var leg_container := Node3D.new()
	leg_container.name = "ProceduralIKLegs"
	leg_container.top_level = true
	add_child(leg_container)
	_leg_container = leg_container

	for side in [-1.0, 1.0]:
		for li in range(4):
			var hip := Node3D.new()
			hip.position = Vector3(side * 1.32, 2.25 + float(li) * 0.52, -0.45 - float(li) * 0.16)
			_torso_root.add_child(hip)
			_leg_hips.append(hip)

			var femur := MeshInstance3D.new()
			var fcy := CylinderMesh.new()
			fcy.top_radius = 0.11
			fcy.bottom_radius = 0.18
			fcy.height = 1.0
			fcy.radial_segments = 8
			femur.mesh = fcy
			femur.material_override = _armor_mat
			femur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leg_container.add_child(femur)
			_leg_femurs.append(femur)

			var knee := MeshInstance3D.new()
			var jsp := SphereMesh.new()
			jsp.radius = 0.19
			jsp.height = 0.38
			knee.mesh = jsp
			knee.material_override = _violet_mat
			knee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leg_container.add_child(knee)
			_leg_knees.append(knee)

			var tibia := MeshInstance3D.new()
			var tcy := CylinderMesh.new()
			tcy.top_radius = 0.038
			tcy.bottom_radius = 0.13
			tcy.height = 1.0
			tcy.radial_segments = 8
			tibia.mesh = tcy
			tibia.material_override = _armor_mat
			tibia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leg_container.add_child(tibia)
			_leg_tibias.append(tibia)

			_leg_sides.append(side)
			_leg_indices.append(li)
			_leg_foot_world.append(Vector3.ZERO)
			_leg_step_start.append(Vector3.ZERO)
			_leg_step_target.append(Vector3.ZERO)
			_leg_step_t.append(1.0)
			_leg_stepping.append(false)


func _compute_ideal_foot_target(leg_i: int) -> Dictionary:
	## Computes the ideal world-space foot target for leg `leg_i` based on Arachna's
	## current surface mode (FLOOR, WALL_LEFT, WALL_RIGHT, CEILING), raycasting against
	## terrain, silk bridges, walls, and ceiling beams.
	var side := _leg_sides[leg_i]
	var idx := _leg_indices[leg_i]
	var reach_x := side * (2.6 + float(idx) * 0.78)
	var reach_z := -0.35 + (float(idx) - 1.5) * 0.24
	var vel_lead := Vector3(clampf(_body_vel.x * 0.26, -1.4, 1.4), clampf(_body_vel.y * 0.22, -1.2, 1.2), 0.0)

	var ray_from := global_position
	var ray_to := global_position
	var fallback_pos := global_position
	var surf_normal := Vector3.UP

	match surface_mode:
		SurfaceMode.FLOOR:
			surf_normal = Vector3.UP
			var tx := clampf(global_position.x + reach_x + vel_lead.x, ARENA_MIN_X - 1.5, ARENA_MAX_X + 1.5)
			ray_from = Vector3(tx, global_position.y + 3.2, reach_z)
			ray_to = Vector3(tx, ARENA_FLOOR_Y - 2.5, reach_z)
			fallback_pos = Vector3(tx, ARENA_FLOOR_Y - 0.1, reach_z)
		SurfaceMode.CEILING:
			surf_normal = Vector3.DOWN
			var tx := clampf(global_position.x + reach_x + vel_lead.x, ARENA_MIN_X, ARENA_MAX_X)
			ray_from = Vector3(tx, global_position.y - 2.2, reach_z)
			ray_to = Vector3(tx, ARENA_CEILING_Y + 2.4, reach_z)
			fallback_pos = Vector3(tx, ARENA_CEILING_Y + 0.35, reach_z)
		SurfaceMode.WALL_LEFT:
			surf_normal = Vector3.RIGHT
			var ty := clampf(global_position.y + reach_x * 0.78 + vel_lead.y, ARENA_FLOOR_Y + 1.5, ARENA_CEILING_Y - 1.5)
			ray_from = Vector3(global_position.x + 2.4, ty, reach_z)
			ray_to = Vector3(ARENA_MIN_X - 5.5, ty, reach_z)
			fallback_pos = Vector3(ARENA_MIN_X - 2.8, ty, reach_z)
		SurfaceMode.WALL_RIGHT:
			surf_normal = Vector3.LEFT
			var ty := clampf(global_position.y + reach_x * 0.78 + vel_lead.y, ARENA_FLOOR_Y + 1.5, ARENA_CEILING_Y - 1.5)
			ray_from = Vector3(global_position.x - 2.4, ty, reach_z)
			ray_to = Vector3(ARENA_MAX_X + 5.5, ty, reach_z)
			fallback_pos = Vector3(ARENA_MAX_X + 2.8, ty, reach_z)

	var hit_pos := fallback_pos
	var hit_collider: Object = null
	var world := get_world_3d()
	if world != null and world.direct_space_state != null:
		var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		var hit: Dictionary = world.direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit["position"]
			var hn: Vector3 = hit["normal"]
			if hp.distance_to(global_position) <= (FEMUR_LEN + TIBIA_LEN + 2.2):
				hit_pos = Vector3(hp.x, hp.y, reach_z)
				if hn.length_squared() > 0.1:
					surf_normal = hn.normalized()
				hit_collider = hit.get("collider", null)

	return {"pos": hit_pos, "normal": surf_normal, "collider": hit_collider}


func _update_procedural_ik_legs(delta: float) -> void:
	if _leg_hips.size() < LEG_COUNT:
		return

	if not _ik_initialized:
		_ik_initialized = true
		for i in range(LEG_COUNT):
			var info: Dictionary = _compute_ideal_foot_target(i)
			var p: Vector3 = info["pos"]
			_leg_foot_world[i] = p
			_leg_step_start[i] = p
			_leg_step_target[i] = p
			_leg_step_t[i] = 1.0
			_leg_stepping[i] = false

	# Count currently airborne legs per gait parity so stepping stays physically grounded
	var active_steps := 0
	for i in range(LEG_COUNT):
		if _leg_stepping[i]:
			active_steps += 1

	var step_speed := 4.4 + float(phase - 1) * 0.75
	var step_threshold := 1.45 if surface_mode == SurfaceMode.FLOOR else 1.85
	var avg_foot_offset_y := 0.0
	var left_y := 0.0
	var right_y := 0.0

	for i in range(LEG_COUNT):
		var info: Dictionary = _compute_ideal_foot_target(i)
		var ideal_pos: Vector3 = info["pos"]
		var surf_n: Vector3 = info["normal"]
		var collider: Variant = info["collider"]

		if _leg_stepping[i]:
			_leg_step_t[i] = minf(1.0, _leg_step_t[i] + delta * step_speed)
			var t := _leg_step_t[i]
			var smooth_t := t * t * (3.0 - 2.0 * t)
			var lift := sin(t * PI) * (0.92 + _rise_progress * 0.45)
			_leg_foot_world[i] = _leg_step_start[i].lerp(_leg_step_target[i], smooth_t) + surf_n * lift
			if t >= 1.0:
				_leg_stepping[i] = false
				_leg_foot_world[i] = _leg_step_target[i]
				# Positional 3D spider movement sound on Arachna's IK footfalls (Section 29)
				if state == State.ACTIVE and not _cinematic_paused and (i % 2 == 0):
					AudioManager.play_combat_sfx_3d("ch2_spider_step", _leg_foot_world[i], AudioManager.BUS_BOSS_COMBAT, -14.5, 0.78 + float(phase - 1) * 0.05, 0.08)
				# Interact naturally with silk bridges when Arachna's spider foot plants on one!
				if collider != null and collider is Node3D and (collider as Node3D).has_method("on_landing_impulse"):
					(collider as Node3D).call("on_landing_impulse", _leg_foot_world[i], false)
		else:
			var dist := _leg_foot_world[i].distance_to(ideal_pos)
			# Also re-anchor immediately if foot stretches past max leg reach
			var hip_w := _leg_hips[i].global_position
			var overstretched := hip_w.distance_to(_leg_foot_world[i]) > (FEMUR_LEN + TIBIA_LEN - 0.35)
			if overstretched or (dist > step_threshold and active_steps < 3):
				_leg_stepping[i] = true
				_leg_step_start[i] = _leg_foot_world[i]
				_leg_step_target[i] = ideal_pos
				_leg_step_t[i] = 0.0
				active_steps += 1

		# Solve 2-Bone Analytical Inverse Kinematics from hip -> knee -> foot
		var hip_pos := _leg_hips[i].global_position
		var foot_pos := _leg_foot_world[i]
		var side := _leg_sides[i]
		var pole_hint := Vector3(side * 0.65, 1.0, 0.15)
		match surface_mode:
			SurfaceMode.CEILING:
				pole_hint = Vector3(side * 0.65, -1.0, 0.15)
			SurfaceMode.WALL_LEFT:
				pole_hint = Vector3(1.0, side * 0.45, 0.18)
			SurfaceMode.WALL_RIGHT:
				pole_hint = Vector3(-1.0, side * 0.45, 0.18)

		var knee_pos := _solve_two_bone_ik(hip_pos, foot_pos, FEMUR_LEN, TIBIA_LEN, pole_hint)
		_place_limb_segment(_leg_femurs[i], hip_pos, knee_pos)
		_leg_knees[i].global_position = knee_pos
		_place_limb_segment(_leg_tibias[i], knee_pos, foot_pos)

		avg_foot_offset_y += (foot_pos.y - global_position.y)
		if side < 0.0:
			left_y += foot_pos.y
		else:
			right_y += foot_pos.y

	# Smooth body weight distribution driven by planted foot heights & stepping rhythm
	var target_weight_y := clampf((avg_foot_offset_y / float(LEG_COUNT)) * 0.18, -0.45, 0.45)
	_body_weight_y = lerpf(_body_weight_y, target_weight_y, minf(1.0, delta * 5.5))
	var tilt_target := clampf(((right_y - left_y) * 0.25) * 0.06, -0.14, 0.14)
	_body_tilt_z = lerpf(_body_tilt_z, tilt_target, minf(1.0, delta * 5.0))


func _solve_two_bone_ik(hip: Vector3, foot: Vector3, l1: float, l2: float, pole_hint: Vector3) -> Vector3:
	var to_foot := foot - hip
	var d := to_foot.length()
	var max_reach := l1 + l2 - 0.08
	var min_reach := absf(l1 - l2) + 0.18
	if d < 0.001:
		return hip + pole_hint.normalized() * l1
	var dir := to_foot / d
	d = clampf(d, min_reach, max_reach)

	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))

	# Orthogonalize pole vector relative to hip->foot axis
	var pole := pole_hint - dir * pole_hint.dot(dir)
	if pole.length_squared() < 0.0001:
		pole = Vector3.UP - dir * Vector3.UP.dot(dir)
	if pole.length_squared() < 0.0001:
		pole = Vector3.FORWARD
	pole = pole.normalized()

	return hip + dir * (l1 * cos_a) + pole * (l1 * sin_a)


func _place_limb_segment(seg: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	if seg == null or not is_instance_valid(seg):
		return
	var diff := b - a
	var dist := diff.length()
	if dist < 0.05:
		return
	seg.global_position = (a + b) * 0.5
	var up_dir := diff / dist
	var ref_z := Vector3(0.0, 0.0, 1.0)
	if absf(up_dir.dot(ref_z)) > 0.96:
		ref_z = Vector3(1.0, 0.0, 0.0)
	var right_dir := up_dir.cross(ref_z).normalized()
	var fwd_dir := right_dir.cross(up_dir).normalized()
	seg.global_basis = Basis(right_dir, up_dir, fwd_dir)
	seg.scale = Vector3(1.0, dist, 1.0)


# ==============================================================================
# LIFECYCLE, INTRO, RESET & DAMAGE HANDLING
# ==============================================================================

func rise_for_battle() -> void:
	_target_rise = 1.0
	if _heart_light != null:
		_heart_light.light_energy = 3.4


func trigger_intro() -> void:
	if state != State.DORMANT:
		return
	state = State.INTRO
	intro_requested.emit(self)


func finish_intro_and_begin_fight() -> void:
	if state == State.PURIFIED:
		return
	_target_rise = 1.0
	state = State.ACTIVE
	phase = 1
	hp = MAX_HP
	surface_mode = SurfaceMode.FLOOR
	_atk_timer = 1.6
	_atk_step = 0
	_stun_timer = 0.0
	_recovery_timer = 0.0
	armor_active = true
	weak_point_exposed = false
	_spawn_phase1_silk_anchors()
	GameState.boss_encounter_started.emit(BOSS_NAME_FA, MAX_HP)
	GameState.boss_health_changed.emit(hp, MAX_HP, phase)
	GameState.lore_whisper.emit("فاز اول — بافنده‌ی نقره‌ای: لنگرهای ابریشمیِ درخشان را نابود کن تا قلبِ آراخنا آشکار شود!")


func reset_encounter() -> void:
	## Cleanly resets Arachna & all active hazards/duplicates/summons when Lumi respawns at the checkpoint.
	if state == State.PURIFIED or GameState.boss_silver_loom_defeated:
		return
	_clear_encounter_entities()
	for p in _arena_platforms:
		if is_instance_valid(p) and p.has_method("restore_solid"):
			p.call("restore_solid")
	palace_collapse_changed.emit(0.0)
	state = State.DORMANT
	hp = MAX_HP
	phase = 1
	armor_active = true
	weak_point_exposed = false
	_armor_shattered = false
	_darkness_foreshadow_triggered = false
	_phase4_elapsed = 0.0
	_cinematic_paused = false
	_collapsed_pose = false
	_purification_dissolve = 0.0
	surface_mode = SurfaceMode.FLOOR
	_rise_progress = 0.0
	_target_rise = 0.0
	_stun_timer = 0.0
	_recovery_timer = 0.0
	_mirror_puzzle_active = false
	global_position = _origin
	_target_body_pos = _origin
	_prev_body_pos = _origin
	_ik_initialized = false
	if _torso_root != null:
		_torso_root.visible = true
		_torso_root.scale = Vector3.ONE
	if _leg_container != null:
		_leg_container.visible = true
	if _spiritual_form_root != null:
		_spiritual_form_root.visible = false
		_spiritual_form_root.position = Vector3.ZERO
	if _daughter_reunion_wisp != null:
		_daughter_reunion_wisp.visible = false
	for ap in _armor_plates:
		if is_instance_valid(ap):
			ap.visible = true
	if _crown_root != null:
		_crown_root.rotation_degrees = Vector3.ZERO
	if _heart_mat != null:
		_heart_mat.emission = Color(0.68, 0.44, 1.0)
		_heart_mat.emission_energy_multiplier = 3.2
	if _violet_mat != null:
		_violet_mat.emission_energy_multiplier = 2.65
	if _weak_point_halo != null:
		_weak_point_halo.visible = false
	GameState.boss_defeated.emit()


func set_cinematic_paused(paused: bool) -> void:
	_cinematic_paused = paused
	if paused:
		_clear_encounter_entities()


func on_dark_pulse_tremor() -> void:
	## Section 25: Arachna reels briefly when Lumi releases her uncontrolled dark-violet energy pulse.
	_stun_timer = maxf(_stun_timer, 1.85)
	_atk_timer = maxf(_atk_timer, 1.65)
	CombatVFX.spawn_dark_ink_burst(get_hit_center(), 1.45)


func begin_collapse_pose() -> void:
	## Section 26: Arachna collapses gently among the broken silver threads.
	_collapsed_pose = true
	surface_mode = SurfaceMode.FLOOR
	_target_body_pos = Vector3(ARENA_CENTER_X, ARENA_FLOOR_Y, 0.0)
	_target_rise = -0.35
	for ring in _loom_rings:
		if is_instance_valid(ring):
			ring.visible = false


func dissolve_dark_shell_to_spiritual_form(frac: float) -> void:
	## Section 26: Her dark outer shell dissolves into violet mist, revealing her original gentle spiritual form.
	var f := clampf(frac, 0.0, 1.0)
	if _torso_root != null:
		var shell_scale := lerpf(1.0, 0.42, smoothstep(0.0, 0.88, f))
		_torso_root.scale = Vector3.ONE * shell_scale
		_torso_root.visible = f < 0.88
	if _leg_container != null:
		_leg_container.visible = f < 0.72
	if _spiritual_form_root != null:
		_spiritual_form_root.visible = f > 0.14
		var sf := smoothstep(0.14, 0.92, f)
		if _spiritual_mat != null:
			_spiritual_mat.albedo_color.a = sf * 0.88
		if _spiritual_veil_mat != null:
			_spiritual_veil_mat.albedo_color.a = sf * 0.56
		if _spiritual_halo_mat != null:
			_spiritual_halo_mat.albedo_color.a = sf * 0.78
	if _heart_light != null:
		_heart_light.light_color = Color(0.72, 0.56, 1.0).lerp(Color(0.94, 0.96, 1.0), f)
		_heart_light.light_energy = lerpf(2.4, 3.4, f)


func spawn_silver_tears() -> void:
	## Section 26: Arachna begins crying shimmering silver tears that drift gently into light.
	var parent_world := get_parent()
	if parent_world == null or not is_instance_valid(parent_world):
		return
	var eye_origin := global_position + Vector3(0.0, 3.45, 0.52)
	for side in [-1.0, 1.0]:
		for ti in range(4):
			var tear := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.085
			sp.height = 0.20
			tear.mesh = sp
			var tmat := StandardMaterial3D.new()
			tmat.albedo_color = Color(0.94, 0.97, 1.0, 0.96)
			tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			tmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			tmat.emission_enabled = true
			tmat.emission = Color(0.88, 0.95, 1.0)
			tmat.emission_energy_multiplier = 3.2
			tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tear.material_override = tmat
			tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent_world.add_child(tear)
			var start_p := eye_origin + Vector3(side * 0.22 + randf_range(-0.04, 0.04), -float(ti) * 0.08, 0.04)
			tear.global_position = start_p
			var delay := float(ti) * 0.28 + (0.12 if side > 0.0 else 0.0)
			var tw := create_tween()
			tw.tween_interval(delay)
			tw.tween_property(tear, "global_position", start_p + Vector3(side * 0.16, -0.95, 0.08), 0.72).set_trans(Tween.TRANS_SINE)
			tw.tween_property(tear, "global_position", start_p + Vector3(side * 0.45, 1.85, 0.12), 1.45).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(tmat, "albedo_color:a", 0.0, 1.45)
			tw.tween_callback(func() -> void:
				if is_instance_valid(tear):
					tear.queue_free()
			)


func dissolve_into_silver_light(frac: float) -> void:
	## Section 26: Arachna peacefully dissolves into silver light, with a subtle warm wisp
	## drifting beside her ascending light (subtle emotional reunion with her daughter).
	var f := clampf(frac, 0.0, 1.0)
	_purification_dissolve = f
	if _spiritual_form_root != null:
		_spiritual_form_root.visible = f < 0.98
		_spiritual_form_root.position.y = smoothstep(0.0, 1.0, f) * 2.6
		var fade := 1.0 - smoothstep(0.32, 0.98, f)
		if _spiritual_mat != null:
			_spiritual_mat.albedo_color.a = fade * 0.88
			_spiritual_mat.emission = Color(0.88, 0.94, 1.0).lerp(Color(1.0, 0.97, 0.88), f)
			_spiritual_mat.emission_energy_multiplier = lerpf(1.9, 4.2, sin(f * PI))
		if _spiritual_veil_mat != null:
			_spiritual_veil_mat.albedo_color.a = fade * 0.56
		if _spiritual_halo_mat != null:
			_spiritual_halo_mat.albedo_color.a = fade * 0.78
	if _daughter_reunion_wisp != null and _daughter_wisp_mat != null:
		var wisp_env := sin(clampf((f - 0.10) / 0.85, 0.0, 1.0) * PI)
		_daughter_reunion_wisp.visible = wisp_env > 0.02
		_daughter_reunion_wisp.position = Vector3(lerpf(1.25, 0.32, f), 2.0 + f * 1.4, 0.35)
		_daughter_wisp_mat.albedo_color.a = wisp_env * 0.92
	if _heart_light != null:
		_heart_light.light_color = Color(0.96, 0.98, 1.0).lerp(Color(1.0, 0.92, 0.70), f)
		_heart_light.light_energy = lerpf(3.4, 0.25, f)
	if f >= 0.98:
		state = State.PURIFIED


func _clear_encounter_entities() -> void:
	if _encounter_root != null:
		for ch in _encounter_root.get_children():
			if is_instance_valid(ch):
				ch.queue_free()
	_active_anchors.clear()
	_active_duplicates.clear()
	for en in _summoned_enemies:
		if is_instance_valid(en):
			en.queue_free()
	_summoned_enemies.clear()


func get_hit_center() -> Vector3:
	if _torso_root != null:
		return _torso_root.to_global(Vector3(0.0, 3.6, 0.0))
	return global_position + Vector3(0.0, 3.6, 0.0)


func get_hit_radius() -> float:
	return 2.75


func on_resonance_pulse_hit(from_pos: Vector3) -> void:
	if state != State.ACTIVE or is_purifying:
		return
	if phase == 3 and _mirror_puzzle_active and GameState.is_memory_vision_active():
		_break_phase3_mirror_illusion()
	_stun_timer = maxf(_stun_timer, 2.2)
	take_combat_damage(85.0, from_pos, Vector3.ZERO, "resonance_pulse")


func on_silver_reflection_hit(amount: float, hit_pos: Vector3, _knockback: Vector3) -> void:
	if state != State.ACTIVE or is_purifying:
		return
	if phase == 3 and _mirror_puzzle_active:
		_break_phase3_mirror_illusion()
	_stun_timer = maxf(_stun_timer, 2.4)
	weak_point_exposed = true
	take_combat_damage(maxf(amount, 175.0), hit_pos, Vector3.ZERO, "silver_reflection")


func take_combat_damage(amount: float, _hit_pos: Vector3, _knockback: Vector3, source: String) -> void:
	if state != State.ACTIVE or is_purifying:
		return

	# Phase 3: striking real Arachna while Memory Vision is active breaks her mirror illusion!
	if phase == 3 and _mirror_puzzle_active and (GameState.is_memory_vision_active() or source == "silver_reflection"):
		_break_phase3_mirror_illusion()

	var mult := 1.0
	if source == "silver_reflection":
		mult = 1.55
	elif phase == 1 and not _active_anchors.is_empty():
		mult = 0.38 # Destroy illuminated silk anchors to expose weak point!
	elif weak_point_exposed or _stun_timer > 0.0 or _recovery_timer > 0.0:
		mult = 1.55
	elif phase == 4:
		mult = 1.35 # Armor shattered!
	elif armor_active:
		mult = 0.65

	if GameState.is_memory_vision_active() and phase == 3:
		mult *= 1.28

	hp = maxf(0.0, hp - amount * mult)
	var ratio := hp / MAX_HP
	var next_phase := 1
	if ratio <= 0.25:
		next_phase = 4
	elif ratio <= 0.50:
		next_phase = 3
	elif ratio <= 0.75:
		next_phase = 2

	if next_phase != phase:
		phase = next_phase
		_on_phase_transition(phase)

	GameState.boss_health_changed.emit(hp, MAX_HP, phase)
	AudioManager.play_combat_sfx_3d("enemy_dark_hit", get_hit_center(), AudioManager.BUS_BOSS_COMBAT, -5.0, 0.88 + float(phase) * 0.05, 0.03)

	if hp <= 0.0:
		state = State.EXHAUSTED
		is_purifying = true
		surface_mode = SurfaceMode.FLOOR
		_target_body_pos = Vector3(ARENA_CENTER_X, ARENA_FLOOR_Y, 0.0)
		_target_rise = 0.25
		_clear_encounter_entities()
		for p in _arena_platforms:
			if is_instance_valid(p) and p.has_method("restore_solid"):
				p.call("restore_solid")
		palace_collapse_changed.emit(0.0)
		purification_ending_requested.emit(self)


func _on_phase_transition(new_phase: int) -> void:
	phase_changed.emit(new_phase)
	_clear_encounter_entities()
	_stun_timer = 0.0
	_recovery_timer = 1.35
	_atk_timer = 1.85
	_atk_step = 0
	weak_point_exposed = false

	AudioManager.play_combat_sfx_3d("boss_roar", get_hit_center(), AudioManager.BUS_BOSS_COMBAT, -2.5, 0.94 + float(new_phase) * 0.05, 0.02)
	CombatVFX.spawn_light_explosion_wave(get_hit_center(), 8.8)

	# Restore platforms cleanly between phases
	for p in _arena_platforms:
		if is_instance_valid(p) and p.has_method("restore_solid"):
			p.call("restore_solid")

	if new_phase == 2:
		# PHASE TWO — THE BROKEN CROWN (75% -> 50%)
		armor_active = true
		if _crown_root != null:
			_crown_root.rotation_degrees = Vector3(0.0, 0.0, -16.0)
		_heart_mat.emission = Color(0.68, 0.44, 1.0)
		_perch_idx = 0
		_perch_timer = 0.2
		_move_to_phase2_perch(0)
		GameState.lore_whisper.emit("فاز دوم — تاجِ شکسته: آراخنا بر دیوارها و سقف می‌خزد! با رشته‌ی روح [F] او را دنبال کن.")
	elif new_phase == 3:
		# PHASE THREE — THE MIRROR OF GRIEF (50% -> 25%)
		armor_active = false
		surface_mode = SurfaceMode.FLOOR
		_target_body_pos = Vector3(ARENA_CENTER_X, ARENA_FLOOR_Y, 0.0)
		_heart_mat.emission = Color(0.95, 0.42, 0.72)
		_whisper_timer = 4.5
		_spawn_phase3_spectral_duplicates()
		GameState.lore_whisper.emit("فاز سوم — آینه‌ی اندوه: با دیدِ خاطره [V] ملکه‌ی واقعی را بیاب و پرتابه‌هایش را با بازتاب نقره‌ای [L] برگردان!")
	elif new_phase == 4:
		# PHASE FOUR — A MOTHER'S DESPAIR (25% -> 0%)
		armor_active = false
		weak_point_exposed = true
		_armor_shattered = true
		surface_mode = SurfaceMode.FLOOR
		_target_body_pos = Vector3(ARENA_CENTER_X, ARENA_FLOOR_Y, 0.0)
		for ap in _armor_plates:
			if is_instance_valid(ap):
				ap.visible = false
				CombatVFX.spawn_flower_impact_burst(ap.global_position, 1.2, Color(0.90, 0.94, 1.0, 1.0))
		_violet_mat.emission = Color(0.76, 0.24, 1.0)
		_violet_mat.emission_energy_multiplier = 3.8
		_heart_mat.emission = Color(1.0, 0.88, 0.52)
		_heart_mat.emission_energy_multiplier = 4.4
		palace_collapse_changed.emit(1.0)
		# Activate staggered temporary disappearing platform cycles on suspended/outer platforms
		for pi in range(_arena_platforms.size()):
			var plat := _arena_platforms[pi]
			if is_instance_valid(plat) and plat.has_method("set_phase4_cycle"):
				# Keep center refuge solid; alternate outer & suspended platforms cleanly
				if pi != 1:
					plat.call("set_phase4_cycle", true, 6.8, float(pi) * 1.9)
		_crystal_rain_timer = 2.4
		GameState.lore_whisper.emit("فاز چهارم — نومیدیِ یک مادر: زرهِ نقره‌ای فرو می‌ریزد و کاخ به لرزه درمی‌آید! از تمام توانایی‌هایت بهره ببر!")


func apply_purification_visual(frac: float) -> void:
	var f := clampf(frac, 0.0, 1.0)
	if _armor_mat != null:
		_armor_mat.albedo_color = Color(0.84, 0.88, 0.96).lerp(Color(0.98, 0.98, 1.0), f)
		_armor_mat.emission = Color(0.36, 0.44, 0.64).lerp(Color(1.0, 0.92, 0.68), f)
	if _violet_mat != null:
		_violet_mat.emission = Color(0.58, 0.22, 0.96).lerp(Color(1.0, 0.90, 0.62), f)
	if _crown_mat != null:
		_crown_mat.emission = Color(0.86, 0.94, 1.0).lerp(Color(1.0, 0.94, 0.70), f)
	if _heart_mat != null:
		_heart_mat.emission = Color(0.68, 0.44, 1.0).lerp(Color(1.0, 0.95, 0.74), f)
	if _heart_light != null:
		_heart_light.light_color = Color(0.72, 0.56, 1.0).lerp(Color(1.0, 0.92, 0.66), f)
		_heart_light.light_energy = lerpf(2.4, 3.8, f)


# ==============================================================================
# MAIN UPDATE LOOP — KINEMATICS, SECONDARY MOTION & 4-PHASE AI
# ==============================================================================

func _process(delta: float) -> void:
	_time += delta
	_rise_progress = lerpf(_rise_progress, _target_rise, minf(1.0, delta * 1.45))

	# Smooth movement toward target body perch/position + velocity tracking for IK & secondary motion
	var move_spd := 3.4 if surface_mode == SurfaceMode.FLOOR else 6.2
	global_position = global_position.lerp(_target_body_pos, minf(1.0, delta * move_spd))
	if delta > 0.0001:
		_body_vel = _body_vel.lerp((global_position - _prev_body_pos) / delta, minf(1.0, delta * 8.0))
	_prev_body_pos = global_position

	# Align torso orientation smoothly with current surface (floor, left wall, right wall, ceiling)
	var target_rot_z := 0.0
	match surface_mode:
		SurfaceMode.CEILING:
			target_rot_z = PI
		SurfaceMode.WALL_LEFT:
			target_rot_z = -PI * 0.5
		SurfaceMode.WALL_RIGHT:
			target_rot_z = PI * 0.5

	if _torso_root != null:
		var breath := sin(_time * (1.5 + float(phase) * 0.25)) * (0.14 + _rise_progress * 0.14)
		var stun_droop := -0.75 if (_stun_timer > 0.0 or _recovery_timer > 0.0) else 0.0
		_torso_root.position.y = lerpf(-0.95, 0.85, _rise_progress) + breath + _body_weight_y + stun_droop
		_torso_root.rotation.z = lerp_angle(_torso_root.rotation.z, target_rot_z + _body_tilt_z + sin(_time * 0.9) * 0.025, minf(1.0, delta * 5.2))

	# Update procedural 8-leg IK & foot stepping on terrain, silk bridges, walls, and ceiling
	_update_procedural_ik_legs(delta)

	# Secondary spring motion on broken moonlight crown shards & translucent silk veils
	_crown_lag = _crown_lag.lerp(Vector3(-_body_vel.x * 0.05, -_body_vel.y * 0.04, 0.0), minf(1.0, delta * 6.0))
	for si in range(_crown_shards.size()):
		var sh := _crown_shards[si]
		if is_instance_valid(sh):
			var base_p: Vector3 = _crown_shard_bases[si]
			var crack_spread := 1.25 if phase >= 2 else 1.0
			sh.position = base_p * crack_spread + _crown_lag + Vector3(0.0, sin(_time * 2.3 + float(si) * 1.1) * 0.11, 0.0)
			sh.rotation.y += delta * (0.45 + float(si) * 0.14)

	_veil_sway_lag = _veil_sway_lag.lerp(Vector2(clampf(-_body_vel.x * 2.2, -16.0, 16.0), clampf(-_body_vel.y * 1.4, -10.0, 10.0)), minf(1.0, delta * 5.0))
	for vi in range(_silk_veils.size()):
		var v := _silk_veils[vi]
		if is_instance_valid(v):
			var side := -1.0 if vi < 3 else 1.0
			v.rotation_degrees.z = side * (8.0 + float(vi % 3) * 7.0) + sin(_time * 1.9 + float(vi) * 0.85) * 6.5 + _veil_sway_lag.x

	for i in range(_loom_rings.size()):
		var speed := (0.55 + float(i) * 0.38) * (0.45 + _rise_progress * 0.75) * (1.0 + float(phase - 1) * 0.32)
		_loom_rings[i].rotation.z += delta * speed * (1.0 if i % 2 == 0 else -1.0)

	if _heart_mesh != null:
		_heart_mesh.rotation.y += delta * (2.6 if weak_point_exposed else 1.4)
		_heart_mesh.position.y = 3.6 + sin(_time * 2.6) * 0.24
	if _weak_point_halo != null:
		var show_halo := state == State.ACTIVE and (weak_point_exposed or _stun_timer > 0.0 or _recovery_timer > 0.0 or (phase == 3 and GameState.is_memory_vision_active()))
		_weak_point_halo.visible = show_halo
		if show_halo:
			var sc := 1.0 + sin(_time * 7.5) * 0.12
			_weak_point_halo.scale = Vector3.ONE * sc
			_weak_point_halo.rotation.z += delta * 2.2

	if _real_queen_label != null:
		var show_lbl := state == State.ACTIVE and phase == 3 and _mirror_puzzle_active and GameState.is_memory_vision_active()
		var target_la := 0.96 if show_lbl else 0.0
		_real_queen_label.modulate.a = lerpf(_real_queen_label.modulate.a, target_la, minf(1.0, delta * 7.0))
		_real_queen_label.outline_modulate.a = _real_queen_label.modulate.a * 0.8

	if _player_ref == null or not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player_ref = players[0] as Node3D

	if state == State.DORMANT and _player_ref != null:
		var dist := global_position.distance_to(_player_ref.global_position)
		if dist < 24.5 or _player_ref.global_position.x >= _origin.x - 28.0:
			trigger_intro()
		return

	if state != State.ACTIVE or _player_ref == null or _cinematic_paused:
		return

	# Staggered / Safe Recovery Windows
	if _stun_timer > 0.0:
		_stun_timer -= delta
		if _stun_timer <= 0.0 and phase == 1:
			weak_point_exposed = false
			_anchor_respawn_timer = 2.5
		return

	if _recovery_timer > 0.0:
		_recovery_timer -= delta
		return

	# Clean dead references from tracking arrays
	_prune_tracked_arrays()

	match phase:
		1:
			_step_phase_1(delta)
		2:
			_step_phase_2(delta)
		3:
			_step_phase_3(delta)
		4:
			_step_phase_4(delta)


func _prune_tracked_arrays() -> void:
	for arr: Array in [_active_anchors, _active_duplicates, _summoned_enemies]:
		var i: int = arr.size() - 1
		while i >= 0:
			if not is_instance_valid(arr[i]):
				arr.remove_at(i)
			i -= 1


# ==============================================================================
# PHASE ONE — THE SILVER WEAVER (100%–75% HP)
# ==============================================================================

func _spawn_phase1_silk_anchors() -> void:
	_clear_encounter_entities()
	var anchor_positions := [
		Vector3(2614.0, 14.0, 0.0),
		Vector3(2644.0, 16.2, 0.0),
		Vector3(2676.0, 14.0, 0.0),
	]
	for pos in anchor_positions:
		var anc := Ch2ArachnaMechanics.ArachnaSilkAnchor.new()
		anc.position = pos - global_position
		anc.boss_ref = self
		anc.anchor_destroyed.connect(_on_phase1_anchor_destroyed)
		_encounter_root.add_child(anc)
		anc.global_position = pos
		_active_anchors.append(anc)


func _on_phase1_anchor_destroyed(anc: Node3D) -> void:
	_active_anchors.erase(anc)
	_prune_tracked_arrays()
	if _active_anchors.is_empty() and phase == 1 and state == State.ACTIVE:
		weak_point_exposed = true
		_stun_timer = 5.4
		AudioManager.play_sfx("boss_roar", -3.0, 1.15)
		CombatVFX.spawn_light_explosion_wave(get_hit_center(), 6.8)
		GameState.lore_whisper.emit("لنگرهای ابریشمی گسسته شدند! اکنون قلبِ آراخنا آشکار است!")


func _step_phase_1(delta: float) -> void:
	# Short-distance graceful procedural movement along the palace floor
	surface_mode = SurfaceMode.FLOOR
	var px := clampf(_player_ref.global_position.x, ARENA_MIN_X + 8.0, ARENA_MAX_X - 8.0)
	var desired_x := clampf(ARENA_CENTER_X + sin(_time * 0.58) * 14.0, ARENA_MIN_X + 12.0, ARENA_MAX_X - 12.0)
	if absf(desired_x - px) < 7.5:
		desired_x = clampf(px + (10.5 if px < ARENA_CENTER_X else -10.5), ARENA_MIN_X + 10.0, ARENA_MAX_X - 10.0)
	_target_body_pos = Vector3(desired_x, ARENA_FLOOR_Y, 0.0)

	if _active_anchors.is_empty() and _anchor_respawn_timer > 0.0:
		_anchor_respawn_timer -= delta
		if _anchor_respawn_timer <= 0.0:
			_spawn_phase1_silk_anchors()

	_atk_timer -= delta
	if _atk_timer <= 0.0:
		_atk_step = (_atk_step + 1) % 4
		_atk_timer = 2.65
		match _atk_step:
			0:
				_attack_sweeping_silk(1.0)
			1:
				_attack_falling_cocoons(3)
			2:
				_attack_elastic_thread_traps()
			3:
				_attack_ground_piercing_spikes(3)


# ==============================================================================
# PHASE TWO — THE BROKEN CROWN (75%–50% HP)
# ==============================================================================

func _move_to_phase2_perch(idx: int) -> void:
	var m := idx % 3
	if m == 0:
		surface_mode = SurfaceMode.WALL_RIGHT
		_target_body_pos = Vector3(ARENA_MAX_X - 3.6, 18.8, 0.0)
	elif m == 1:
		surface_mode = SurfaceMode.CEILING
		_target_body_pos = Vector3(ARENA_CENTER_X + randf_range(-10.0, 10.0), ARENA_CEILING_Y - 2.6, 0.0)
	else:
		surface_mode = SurfaceMode.WALL_LEFT
		_target_body_pos = Vector3(ARENA_MIN_X + 3.6, 18.8, 0.0)


func _step_phase_2(delta: float) -> void:
	_perch_timer -= delta
	if _perch_timer <= 0.0:
		_perch_idx += 1
		_perch_timer = 7.8
		_move_to_phase2_perch(_perch_idx)

	_atk_timer -= delta
	if _atk_timer <= 0.0:
		_atk_step = (_atk_step + 1) % 4
		_atk_timer = 2.45
		match _atk_step:
			0:
				_attack_vertical_lances(4)
			1:
				_attack_silk_projectile_fan(4, 7.6)
			2:
				_attack_collapse_arena_section()
				_attack_silk_projectile_fan(3, 7.2)
			3:
				_attack_summon_shadow_spiders()


# ==============================================================================
# PHASE THREE — THE MIRROR OF GRIEF (50%–25% HP)
# ==============================================================================

func _spawn_phase3_spectral_duplicates() -> void:
	_clear_encounter_entities()
	_mirror_puzzle_active = true
	weak_point_exposed = false

	var slots := [
		Vector3(2606.0, ARENA_FLOOR_Y, 0.0),
		Vector3(2632.0, ARENA_FLOOR_Y + 3.8, 0.0),
		Vector3(2658.0, ARENA_FLOOR_Y + 3.8, 0.0),
		Vector3(2682.0, ARENA_FLOOR_Y, 0.0),
	]
	slots.shuffle()
	# Real Arachna takes slot 0; 3 spectral duplicates take slots 1..3
	_target_body_pos = slots[0]
	surface_mode = SurfaceMode.FLOOR

	for i in range(1, 4):
		var dup := Ch2ArachnaMechanics.ArachnaSpectralDuplicate.new()
		dup.orbit_center = slots[i] - global_position
		dup.orbit_offset = Vector3.ZERO
		dup.phase_seed = float(i) * 1.9
		_encounter_root.add_child(dup)
		dup.global_position = slots[i]
		dup.orbit_center = slots[i] - global_position
		_active_duplicates.append(dup)


func _break_phase3_mirror_illusion() -> void:
	if not _mirror_puzzle_active:
		return
	_mirror_puzzle_active = false
	weak_point_exposed = true
	_stun_timer = 4.8
	_mirror_respawn_timer = 4.2
	for d in _active_duplicates:
		if is_instance_valid(d) and d.has_method("shatter_illusion"):
			d.call("shatter_illusion")
	_active_duplicates.clear()
	AudioManager.play_sfx("unlock", -3.0, 1.18)
	CombatVFX.spawn_light_explosion_wave(get_hit_center(), 7.5)
	GameState.lore_whisper.emit("آینه‌ی اندوه شکست! اکنون می‌توانی به آراخنای واقعی حمله کنی!")


func _step_phase_3(delta: float) -> void:
	surface_mode = SurfaceMode.FLOOR

	# Occasional emotional Persian whispers of her lost daughter's name
	_whisper_timer -= delta
	if _whisper_timer <= 0.0:
		_whisper_timer = randf_range(9.5, 13.0)
		var line: String = DAUGHTER_WHISPERS_FA[_whisper_idx % DAUGHTER_WHISPERS_FA.size()]
		_whisper_idx += 1
		AudioManager.play_sfx("flower_chime", -9.5, 0.72)
		GameState.lore_whisper.emit(line)

	if not _mirror_puzzle_active:
		_mirror_respawn_timer -= delta
		if _mirror_respawn_timer <= 0.0:
			_spawn_phase3_spectral_duplicates()

	_atk_timer -= delta
	if _atk_timer <= 0.0:
		_atk_step = (_atk_step + 1) % 3
		_atk_timer = 2.35
		if _atk_step == 0 or _atk_step == 2:
			# Fires clear reflectable arcane orb from real queen (ideal for Silver Reflection [L]!)
			_attack_reflectable_grief_orb()
		else:
			_attack_sweeping_silk(1.1)


# ==============================================================================
# PHASE FOUR — A MOTHER'S DESPAIR (25%–0% HP)
# ==============================================================================

func _step_phase_4(delta: float) -> void:
	surface_mode = SurfaceMode.FLOOR
	_phase4_elapsed += delta
	if not _darkness_foreshadow_triggered and (hp / MAX_HP <= 0.18 or _phase4_elapsed >= 3.2):
		_darkness_foreshadow_triggered = true
		darkness_foreshadow_requested.emit(self)
		return
	var desired_x := clampf(ARENA_CENTER_X + sin(_time * 0.92) * 18.0, ARENA_MIN_X + 10.0, ARENA_MAX_X - 10.0)
	_target_body_pos = Vector3(desired_x, ARENA_FLOOR_Y, 0.0)

	# Periodic falling crystal fragments from the collapsing palace dome
	_crystal_rain_timer -= delta
	if _crystal_rain_timer <= 0.0:
		_crystal_rain_timer = 3.6
		_attack_falling_crystal_fragments(3)

	_atk_timer -= delta
	if _atk_timer <= 0.0:
		_atk_step = (_atk_step + 1) % 4
		match _atk_step:
			0:
				# Rapid silk sweep + reflectable orb combo
				_attack_sweeping_silk(1.32)
				_attack_reflectable_grief_orb()
				_atk_timer = 2.05
			1:
				# Expanding dark energy wave
				_attack_expanding_dark_wave()
				_atk_timer = 2.15
			2:
				# Combined pattern: expanding dark wave + falling crystal shards
				_attack_expanding_dark_wave()
				_attack_falling_crystal_fragments(2)
				_atk_timer = 2.2
			3:
				# Guaranteed short safe recovery window so the player can punish & breathe!
				_recovery_timer = 2.0
				_atk_timer = 1.6
				CombatVFX.spawn_purification_butterfly(get_hit_center(), true, 14.0)


# ==============================================================================
# ATTACK IMPLEMENTATIONS (All telegraphed & fairly counterable)
# ==============================================================================

func _attack_sweeping_silk(speed_mult: float) -> void:
	if _player_ref == null:
		return
	var s := Ch2ArachnaMechanics.ArachnaSweepingSilk.new()
	var from_right := global_position.x >= _player_ref.global_position.x
	s.start_x = clampf(global_position.x, ARENA_MIN_X + 4.0, ARENA_MAX_X - 4.0)
	s.end_x = ARENA_MIN_X + 4.0 if from_right else ARENA_MAX_X - 4.0
	s.sweep_y = ARENA_FLOOR_Y + 0.85
	s.warn_duration = 0.78 / clampf(speed_mult, 0.85, 1.25)
	s.sweep_duration = 0.86 / clampf(speed_mult, 0.85, 1.35)
	_encounter_root.add_child(s)
	s.global_position = Vector3.ZERO
	AudioManager.play_combat_sfx_3d("boss_wave", get_hit_center(), AudioManager.BUS_BOSS_COMBAT, -4.5, 1.04 * speed_mult, 0.03)


func _attack_falling_cocoons(count: int) -> void:
	if _player_ref == null:
		return
	var px := _player_ref.global_position.x
	for i in range(count):
		var c := Ch2ArachnaMechanics.ArachnaFallingCocoon.new()
		var offset := (float(i) - float(count - 1) * 0.5) * 6.8
		c.drop_x = clampf(px + offset, ARENA_MIN_X + 4.0, ARENA_MAX_X - 4.0)
		c.start_y = 23.8
		c.floor_y = ARENA_FLOOR_Y
		c.warn_duration = 0.82 + float(i) * 0.14
		c.boss_ref = self
		_encounter_root.add_child(c)
		c.global_position = Vector3.ZERO
	AudioManager.play_sfx("flower_chime", -7.5, 0.76)


func _attack_elastic_thread_traps() -> void:
	if _player_ref == null:
		return
	var px := _player_ref.global_position.x
	for side in [-1.0, 1.0]:
		var trap := Ch2ArachnaMechanics.ArachnaElasticTrap.new()
		_encounter_root.add_child(trap)
		var tx := clampf(px + side * 4.6, ARENA_MIN_X + 6.0, ARENA_MAX_X - 6.0)
		trap.global_position = Vector3(tx, ARENA_FLOOR_Y - 0.12, 0.0)
	AudioManager.play_sfx("flower_chime", -7.0, 0.88)


func _attack_ground_piercing_spikes(count: int) -> void:
	if _player_ref == null:
		return
	var px := _player_ref.global_position.x
	for i in range(count):
		var sp := Ch2ArachnaMechanics.ArachnaGroundSpike.new()
		sp.warn_duration = 0.86 + float(i) * 0.22
		_encounter_root.add_child(sp)
		var sx := clampf(px + (float(i) - 1.0) * 4.2, ARENA_MIN_X + 5.0, ARENA_MAX_X - 5.0)
		sp.global_position = Vector3(sx, ARENA_FLOOR_Y - 0.1, 0.0)


func _attack_vertical_lances(count: int) -> void:
	if _player_ref == null:
		return
	var px := _player_ref.global_position.x
	for i in range(count):
		var vl := Ch2ArachnaMechanics.ArachnaVerticalLance.new()
		vl.warn_duration = 0.92 + float(i) * 0.15
		_encounter_root.add_child(vl)
		var vx := clampf(px + (float(i) - float(count - 1) * 0.5) * 6.5, ARENA_MIN_X + 4.0, ARENA_MAX_X - 4.0)
		vl.global_position = Vector3(vx, ARENA_CEILING_Y, 0.12)


func _attack_silk_projectile_fan(count: int, speed: float) -> void:
	if _player_ref == null:
		return
	var origin_p := get_hit_center()
	var to_p := (_player_ref.global_position + Vector3(0.0, 0.45, 0.0) - origin_p).normalized()
	AudioManager.play_combat_sfx_3d("boss_wave", origin_p, AudioManager.BUS_BOSS_COMBAT, -4.0, 1.08, 0.03)
	for i in range(count):
		var spread := (float(i) - float(count - 1) * 0.5) * 0.26
		var dir := Vector3(to_p.x * cos(spread) - to_p.y * sin(spread), to_p.x * sin(spread) + to_p.y * cos(spread), 0.0).normalized()
		CombatVFX.spawn_dark_projectile(origin_p, dir * speed, 1, 0.56, 3.8, 0.0, 0.0, self)


func _attack_collapse_arena_section() -> void:
	if _arena_platforms.is_empty():
		return
	var idx := randi() % _arena_platforms.size()
	var plat := _arena_platforms[idx]
	if is_instance_valid(plat) and plat.has_method("trigger_collapse"):
		plat.call("trigger_collapse", 1.45, 5.0)
		AudioManager.play_sfx("boss_slam", -6.0, 0.82)


func _attack_summon_shadow_spiders() -> void:
	_prune_tracked_arrays()
	if _summoned_enemies.size() >= 2:
		return
	var to_spawn := 2 - _summoned_enemies.size()
	for i in range(to_spawn):
		var en := Ch2SilverEnemy.new()
		en.species = "silk_mite" if i % 2 == 0 else "silk_crawler"
		en.patrol_radius = 6.5
		get_parent().add_child(en)
		var sx := clampf(ARENA_CENTER_X + (-10.0 if i == 0 else 10.0), ARENA_MIN_X + 8.0, ARENA_MAX_X - 8.0)
		en.global_position = Vector3(sx, ARENA_FLOOR_Y + 0.6, 0.0)
		en.max_hp = 26.0
		en.hp = 26.0
		CombatVFX.spawn_dark_ink_burst(en.global_position, 0.85)
		_summoned_enemies.append(en)


func _attack_reflectable_grief_orb() -> void:
	if _player_ref == null:
		return
	var origin_p := get_hit_center()
	var to_p := (_player_ref.global_position + Vector3(0.0, 0.45, 0.0) - origin_p).normalized()
	AudioManager.play_combat_sfx_3d("boss_wave", origin_p, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.94, 0.02)
	CombatVFX.spawn_dark_projectile(origin_p, to_p * 8.4, 1, 0.72, 4.4, 0.15, 0.0, self)


func _attack_expanding_dark_wave() -> void:
	var w := Ch2ArachnaMechanics.ArachnaDarkWave.new()
	_encounter_root.add_child(w)
	w.global_position = Vector3(global_position.x, ARENA_FLOOR_Y - 0.1, 0.0)
	AudioManager.play_combat_sfx_3d("boss_slam", w.global_position, AudioManager.BUS_BOSS_COMBAT, -3.5, 0.82, 0.03)


func _attack_falling_crystal_fragments(count: int) -> void:
	if _player_ref == null:
		return
	var px := _player_ref.global_position.x
	for i in range(count):
		var cr := Ch2ArachnaMechanics.ArachnaFallingCrystal.new()
		var offset := (float(i) - float(count - 1) * 0.5) * 7.5 + randf_range(-1.4, 1.4)
		cr.drop_x = clampf(px + offset, ARENA_MIN_X + 4.0, ARENA_MAX_X - 4.0)
		cr.start_y = ARENA_CEILING_Y + 0.4
		cr.floor_y = ARENA_FLOOR_Y
		cr.warn_duration = 0.88 + float(i) * 0.16
		_encounter_root.add_child(cr)
		cr.global_position = Vector3.ZERO
