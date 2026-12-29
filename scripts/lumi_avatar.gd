extends Node3D
## Reusable articulated 3D visual rig and emotional animation system for Lumi.
## Features:
## - Smooth state blending across 22 movement, emotional, and idle states
## - Independent per-strand 2D spring-damper physics on snow-white hair and moonlit silk dress
## - Natural body lean on acceleration, deceleration, and direction changes
## - Squash & stretch on jump anticipation, jumps, and soft/heavy landings
## - Uneven terrain / slope foot adaptation
## - Irregular natural blinking (with occasional double-blinks) & looking toward nearby sounds/events
## - Randomized non-robotic idles, 6–10s sit-down holding her broken golden necklace looking toward the forest
## - Glowing tear falling from her eye and transforming into a floating spiritual particle
## - Luminous dissolve & reassemble animations for death/respawn

enum AnimState {
	IDLE,
	WALK,
	RUN,
	JUMP_ANTICIPATION,
	JUMP,
	DOUBLE_JUMP,
	FALL,
	FLOAT_GLIDE,
	LAND_SOFT,
	LAND_HEAVY,
	LOSE_BALANCE,
	LOOK_DARKNESS,
	HUG_NECKLACE,
	CRY_QUIET,
	SIT_HUG_KNEES,
	SLEEP,
	RECOVER_DAMAGE,
	DISAPPEAR_LIGHT,
	REASSEMBLE_RESPAWN,
}

enum IdleFlavor {
	BREATHE,
	CURIOUS_TILT,
	LOOK_AROUND,
	HUG_NECKLACE,
	LOOK_DARKNESS,
	GENTLE_SWAY,
}

enum WingPhase {
	HIDDEN,
	ACTIVE,
	DISSOLVING,
}

# Cached articulated rig pivots & meshes
var _model_root: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _dress_pivot: Node3D
var _arm_left: Node3D
var _arm_right: Node3D
var _leg_left: Node3D
var _leg_right: Node3D
var _foot_left: Node3D
var _foot_right: Node3D
var _wing_left: Node3D
var _wing_right: Node3D
var _eye_left: Node3D
var _eye_right: Node3D
var _eyebrow_left: Node3D
var _eyebrow_right: Node3D
var _mouth_smile: Node3D
var _mouth_open: Node3D
var _mouth_worry: Node3D
var _heart_mesh: MeshInstance3D
var _necklace_mesh: MeshInstance3D

var _hair_strands: Array[Node3D] = []
var _strand_base_rot: Array[Vector3] = []
var _strand_sway_x: PackedFloat32Array = PackedFloat32Array()
var _strand_vel_x: PackedFloat32Array = PackedFloat32Array()
var _strand_sway_z: PackedFloat32Array = PackedFloat32Array()
var _strand_vel_z: PackedFloat32Array = PackedFloat32Array()
var _strand_stiffness: PackedFloat32Array = PackedFloat32Array()
var _strand_damping: PackedFloat32Array = PackedFloat32Array()

# Cached rest transforms for relative offsets (feet, legs, eyes)
var _leg_left_base_y: float = 0.0
var _leg_right_base_y: float = 0.0
var _foot_left_base_rot: Vector3 = Vector3.ZERO
var _foot_right_base_rot: Vector3 = Vector3.ZERO
var _eye_left_base_pos: Vector3 = Vector3.ZERO
var _eye_right_base_pos: Vector3 = Vector3.ZERO

# Shaders & materials
var _skin_mats: Array[ShaderMaterial] = []
var _dress_mats: Array[ShaderMaterial] = []
var _wing_mat: ShaderMaterial
var _dress_outer_mat: ShaderMaterial
var _dress_inner_mat: ShaderMaterial
var _heart_mat: StandardMaterial3D
var _necklace_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _catch_mat: StandardMaterial3D
var _hem_particles: GPUParticles3D
var _wing_trail_left: GPUParticles3D
var _wing_trail_right: GPUParticles3D
var _wing_dust_left: GPUParticles3D
var _wing_dust_right: GPUParticles3D
var _tear_mat: StandardMaterial3D
var _tear_mesh: SphereMesh

# Section 09: Permanent Golden Spiritual Aura system
var _aura_halo_inner: MeshInstance3D
var _aura_halo_inner_mat: ShaderMaterial
var _aura_halo_outer: MeshInstance3D
var _aura_halo_outer_mat: ShaderMaterial
var _aura_spirit_particles: GPUParticles3D
var _dark_ash_particles: GPUParticles3D
var _aura_dust_inst: MultiMeshInstance3D
var _aura_dust_mm: MultiMesh
var _aura_dust_data: Array[Dictionary] = []
var _aura_move_trail: GPUParticles3D
var _aura_jump_trail: GPUParticles3D
var _aura_breath: float = 1.0
var _aura_jump_trail_timer: float = 0.0
var _aura_burst_pulse: float = 0.0
var _darkness_intensity: float = 0.0
var _dark_frozen_pose: bool = false
var _fearful_hands_pose: bool = false
const AURA_DUST_COUNT: int = 18

# Core animation state
var current_state: int = AnimState.IDLE
var _state_time: float = 0.0
var _time: float = 0.0
var _gait_phase: float = 0.0
var _awakening_phase: String = ""
var _awakening_phase_time: float = 0.0

# Randomized idle & emotional progression
var _idle_flavor: int = IdleFlavor.BREATHE
var _idle_flavor_timer: float = 2.8
var _sit_emotion_timer: float = 4.5
var _sit_crying_timer: float = 0.0
var _sit_tear_cooldown: float = 3.2
var _active_tears: Array[Dictionary] = []

# Natural blinking state
var _blink_timer: float = 2.4
var _blink_phase: float = 0.0 # 0 = open, >0 = blinking
var _blink_duration: float = 0.16
var _pending_double_blink: bool = false

# Spring-damper secondary motion state (dress, squash-stretch, lean, wings)
var _dress_pitch: float = 0.0
var _dress_pitch_vel: float = 0.0
var _dress_roll: float = 0.0
var _dress_roll_vel: float = 0.0
var _dress_expand: float = 0.0
var _dress_expand_vel: float = 0.0

var _squash_y: float = 1.0
var _squash_y_vel: float = 0.0
var _squash_xz: float = 1.0
var _squash_xz_vel: float = 0.0

var _lean_z: float = 0.0
var _lean_z_vel: float = 0.0
var _lean_x: float = 0.0
var _lean_x_vel: float = 0.0

# Ethereal glass wing lifecycle & air-resistance spring state
var _wing_phase: int = WingPhase.HIDDEN
var _wing_unfold: float = 0.0
var _wing_unfold_vel: float = 0.0
var _wing_dissolve: float = 1.0
var _wing_from_double_jump: bool = false
var _wing_glide_grace: float = 0.0
var _wing_air_drag: float = 0.0
var _wing_air_drag_vel: float = 0.0
var _wing_flap_phase: float = 0.0
var _wing_shimmer_pulse: float = 0.0
var _cinematic_wings_timer: float = 0.0
var _double_jump_spin: float = 0.0
var _dissolve_val: float = 0.0
var _prev_vel: Vector3 = Vector3.ZERO
var _smooth_accel_x: float = 0.0
var _smooth_accel_y: float = 0.0

# Smoothly blended pose channels
var _cur_root_y: float = 0.0
var _cur_torso_rot: Vector3 = Vector3.ZERO
var _cur_head_rot: Vector3 = Vector3.ZERO
var _cur_arm_l_rot: Vector3 = Vector3.ZERO
var _cur_arm_r_rot: Vector3 = Vector3.ZERO
var _cur_leg_l_rot: Vector3 = Vector3.ZERO
var _cur_leg_r_rot: Vector3 = Vector3.ZERO
var _cur_eye_sy: float = 1.0
var _cur_brow_l: float = -0.22
var _cur_brow_r: float = 0.22
var _cur_eye_gaze_x: float = 0.0
var _cur_eye_gaze_y: float = 0.0
var _cur_foot_l_y: float = 0.0
var _cur_foot_r_y: float = 0.0
var _cur_slope_pitch: float = 0.0


func _ready() -> void:
	_build_avatar()


func _exit_tree() -> void:
	for entry in _active_tears:
		var node: Node3D = entry.get("node", null)
		if is_instance_valid(node):
			node.queue_free()
	_active_tears.clear()


func _build_avatar() -> void:
	if not ResourceLoader.exists("res://assets/models/lumi.glb"):
		push_error("LumiAvatar: missing res://assets/models/lumi.glb")
		return

	var glb_scene: PackedScene = load("res://assets/models/lumi.glb")
	if glb_scene == null:
		return
	_model_root = glb_scene.instantiate() as Node3D
	add_child(_model_root)

	# Cache articulated pivot references
	_torso_pivot = _find_node("TorsoPivot")
	_head_pivot = _find_node("HeadPivot")
	_dress_pivot = _find_node("DressPivot")
	_arm_left = _find_node("ArmLeftPivot")
	_arm_right = _find_node("ArmRightPivot")
	_leg_left = _find_node("LegLeftPivot")
	_leg_right = _find_node("LegRightPivot")
	_foot_left = _find_node("FootLeftMesh")
	_foot_right = _find_node("FootRightMesh")
	_wing_left = _find_node("WingLeftPivot")
	_wing_right = _find_node("WingRightPivot")
	_eye_left = _find_node("EyeLeftPivot")
	_eye_right = _find_node("EyeRightPivot")
	_eyebrow_left = _find_node("EyebrowLeft")
	_eyebrow_right = _find_node("EyebrowRight")
	_mouth_smile = _find_node("MouthSmile")
	_mouth_open = _find_node("MouthOpen")
	_mouth_worry = _find_node("MouthWorry")
	_heart_mesh = _find_node("HeartMesh") as MeshInstance3D
	_necklace_mesh = _find_node("NecklaceMesh") as MeshInstance3D

	if _leg_left != null:
		_leg_left_base_y = _leg_left.position.y
	if _leg_right != null:
		_leg_right_base_y = _leg_right.position.y
	if _foot_left != null:
		_foot_left_base_rot = _foot_left.rotation
	if _foot_right != null:
		_foot_right_base_rot = _foot_right.rotation
	if _eye_left != null:
		_eye_left_base_pos = _eye_left.position
	if _eye_right != null:
		_eye_right_base_pos = _eye_right.position

	_hair_strands.clear()
	_strand_base_rot.clear()
	_strand_sway_x.clear()
	_strand_vel_x.clear()
	_strand_sway_z.clear()
	_strand_vel_z.clear()
	_strand_stiffness.clear()
	_strand_damping.clear()
	for i in range(8):
		var sp := _find_node("HairStrand_%d" % i)
		if sp != null:
			_hair_strands.append(sp)
			_strand_base_rot.append(sp.rotation)
			_strand_sway_x.append(0.0)
			_strand_vel_x.append(0.0)
			_strand_sway_z.append(0.0)
			_strand_vel_z.append(0.0)
			# Varied stiffness & damping per strand so hair flows organically without lockstep loops
			_strand_stiffness.append(25.0 + float(i % 4) * 3.8 + float(i) * 0.65)
			_strand_damping.append(3.9 + float((i + 1) % 3) * 0.65)

	_apply_materials()
	_set_layers_recursive(_model_root, 2)
	_build_hem_dissolve_particles()
	_build_wing_particles()
	_build_golden_spiritual_aura()
	_prepare_tear_resources()

	# Wings are temporary and completely hidden until double jump or glide
	if _wing_left != null:
		_wing_left.visible = false
	if _wing_right != null:
		_wing_right.visible = false

	if _mouth_open != null:
		_mouth_open.visible = false
	if _mouth_worry != null:
		_mouth_worry.visible = false


func _find_node(target_name: String) -> Node3D:
	if _model_root == null:
		return null
	return _model_root.find_child(target_name, true, false) as Node3D


func _apply_materials() -> void:
	_skin_mats.clear()
	_dress_mats.clear()

	var skin_shader: Shader = load("res://assets/shaders/lumi_skin.gdshader")
	var dress_shader: Shader = load("res://assets/shaders/lumi_dress.gdshader")
	var wing_shader: Shader = load("res://assets/shaders/iridescent_wing.gdshader")

	# 1. Face / Head (tight golden silhouette rim so eyes, cheeks & expressions stay crisp pearl-white)
	var mat_face := ShaderMaterial.new()
	mat_face.shader = skin_shader
	mat_face.set_shader_parameter("base_color", Color(0.95, 0.97, 0.99))
	mat_face.set_shader_parameter("cyan_subsurface", Color(0.42, 0.90, 0.98))
	mat_face.set_shader_parameter("rim_color", Color(0.98, 1.0, 1.0))
	mat_face.set_shader_parameter("pearl_lift", 0.25)
	mat_face.set_shader_parameter("cyan_glow_strength", 0.12)
	mat_face.set_shader_parameter("rim_strength", 0.36)
	mat_face.set_shader_parameter("rim_power", 2.8)
	mat_face.set_shader_parameter("gold_rim_color", Color(1.00, 0.91, 0.62))
	mat_face.set_shader_parameter("gold_rim_strength", 0.44)
	mat_face.set_shader_parameter("gold_rim_power", 4.1)
	mat_face.set_shader_parameter("glass_spec_strength", 0.16)
	mat_face.set_shader_parameter("alpha_val", 0.99)
	mat_face.set_shader_parameter("roughness_val", 0.42)
	_skin_mats.append(mat_face)

	# 2. Translucent pearl-white torso
	var mat_torso := ShaderMaterial.new()
	mat_torso.shader = skin_shader
	mat_torso.set_shader_parameter("base_color", Color(0.92, 0.96, 0.99))
	mat_torso.set_shader_parameter("cyan_subsurface", Color(0.42, 0.92, 1.0))
	mat_torso.set_shader_parameter("rim_color", Color(0.98, 1.0, 1.0))
	mat_torso.set_shader_parameter("pearl_lift", 0.20)
	mat_torso.set_shader_parameter("cyan_glow_strength", 0.22)
	mat_torso.set_shader_parameter("rim_strength", 0.42)
	mat_torso.set_shader_parameter("rim_power", 2.5)
	mat_torso.set_shader_parameter("gold_rim_color", Color(1.00, 0.90, 0.58))
	mat_torso.set_shader_parameter("gold_rim_strength", 0.62)
	mat_torso.set_shader_parameter("gold_rim_power", 3.2)
	mat_torso.set_shader_parameter("glass_spec_strength", 0.30)
	mat_torso.set_shader_parameter("alpha_val", 0.62)
	mat_torso.set_shader_parameter("roughness_val", 0.34)
	_skin_mats.append(mat_torso)

	# 3. Limbs, hands, tiny bare feet
	var mat_limbs := ShaderMaterial.new()
	mat_limbs.shader = skin_shader
	mat_limbs.set_shader_parameter("base_color", Color(0.94, 0.97, 0.99))
	mat_limbs.set_shader_parameter("cyan_subsurface", Color(0.42, 0.90, 0.98))
	mat_limbs.set_shader_parameter("rim_color", Color(0.98, 1.0, 1.0))
	mat_limbs.set_shader_parameter("pearl_lift", 0.22)
	mat_limbs.set_shader_parameter("cyan_glow_strength", 0.18)
	mat_limbs.set_shader_parameter("rim_strength", 0.40)
	mat_limbs.set_shader_parameter("rim_power", 2.6)
	mat_limbs.set_shader_parameter("gold_rim_color", Color(1.00, 0.91, 0.60))
	mat_limbs.set_shader_parameter("gold_rim_strength", 0.56)
	mat_limbs.set_shader_parameter("gold_rim_power", 3.4)
	mat_limbs.set_shader_parameter("glass_spec_strength", 0.24)
	mat_limbs.set_shader_parameter("alpha_val", 0.88)
	mat_limbs.set_shader_parameter("roughness_val", 0.36)
	_skin_mats.append(mat_limbs)

	# 4. Short silky snow-white hair (catches thin warm champagne-gold rim along strands)
	var mat_hair := ShaderMaterial.new()
	mat_hair.shader = skin_shader
	mat_hair.set_shader_parameter("base_color", Color(0.97, 0.98, 1.0))
	mat_hair.set_shader_parameter("cyan_subsurface", Color(0.50, 0.90, 0.98))
	mat_hair.set_shader_parameter("rim_color", Color(1.0, 1.0, 1.0))
	mat_hair.set_shader_parameter("pearl_lift", 0.30)
	mat_hair.set_shader_parameter("cyan_glow_strength", 0.10)
	mat_hair.set_shader_parameter("rim_strength", 0.44)
	mat_hair.set_shader_parameter("rim_power", 2.3)
	mat_hair.set_shader_parameter("gold_rim_color", Color(1.00, 0.92, 0.64))
	mat_hair.set_shader_parameter("gold_rim_strength", 0.72)
	mat_hair.set_shader_parameter("gold_rim_power", 3.0)
	mat_hair.set_shader_parameter("glass_spec_strength", 0.28)
	mat_hair.set_shader_parameter("alpha_val", 0.98)
	mat_hair.set_shader_parameter("roughness_val", 0.26)
	_skin_mats.append(mat_hair)

	# 5. Large glossy obsidian-black eyes
	var mat_eye := StandardMaterial3D.new()
	mat_eye.albedo_color = Color(0.010, 0.014, 0.024)
	mat_eye.roughness = 0.03
	mat_eye.metallic = 0.08
	mat_eye.clearcoat_enabled = true
	mat_eye.clearcoat = 1.0
	mat_eye.clearcoat_roughness = 0.03
	_eye_mat = mat_eye

	# 6. Eye catchlights
	var mat_catch := StandardMaterial3D.new()
	mat_catch.albedo_color = Color(0.99, 1.0, 1.0)
	mat_catch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_catch_mat = mat_catch

	# 7. Soft white eyelashes
	var mat_lash := StandardMaterial3D.new()
	mat_lash.albedo_color = Color(0.97, 0.99, 1.0)
	mat_lash.roughness = 0.32
	mat_lash.emission_enabled = true
	mat_lash.emission = Color(0.86, 0.96, 1.0)
	mat_lash.emission_energy_multiplier = 0.28

	# 8. Delicate eyebrows
	var mat_brow := StandardMaterial3D.new()
	mat_brow.albedo_color = Color(0.60, 0.70, 0.78)
	mat_brow.roughness = 0.5

	# 9. Pale pink cheeks
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.52, 0.66, 0.68))
	grad.set_color(1, Color(1.0, 0.52, 0.66, 0.0))
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill = GradientTexture2D.FILL_RADIAL
	grad_tex.fill_from = Vector2(0.5, 0.5)
	grad_tex.fill_to = Vector2(0.5, 0.0)
	grad_tex.width = 64
	grad_tex.height = 64

	var mat_cheek := StandardMaterial3D.new()
	mat_cheek.albedo_texture = grad_tex
	mat_cheek.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_cheek.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat_cheek.roughness = 0.7
	mat_cheek.render_priority = 2

	# 10. Expressive mouth
	var mat_mouth := StandardMaterial3D.new()
	mat_mouth.albedo_color = Color(0.54, 0.28, 0.38)
	mat_mouth.roughness = 0.42

	# 11. Broken golden necklace (glows softly when hugged)
	_necklace_mat = StandardMaterial3D.new()
	_necklace_mat.albedo_color = Color(0.98, 0.80, 0.32)
	_necklace_mat.metallic = 0.86
	_necklace_mat.roughness = 0.22
	_necklace_mat.emission_enabled = true
	_necklace_mat.emission = Color(0.96, 0.74, 0.24)
	_necklace_mat.emission_energy_multiplier = 0.28

	# 12. Tiny glowing heart inside chest
	_heart_mat = StandardMaterial3D.new()
	_heart_mat.albedo_color = Color(0.85, 0.98, 1.0)
	_heart_mat.emission_enabled = true
	_heart_mat.emission = Color(0.45, 0.96, 1.0)
	_heart_mat.emission_energy_multiplier = 2.0
	_heart_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_heart_mat.no_depth_test = true
	_heart_mat.render_priority = 3

	var mat_heart_halo := StandardMaterial3D.new()
	mat_heart_halo.albedo_color = Color(0.50, 0.95, 1.0, 0.28)
	mat_heart_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_heart_halo.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat_heart_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_heart_halo.no_depth_test = true
	mat_heart_halo.render_priority = 2

	# 13. Flowing white moonlit silk spirit dress with warm champagne-gold silhouette rim
	_dress_outer_mat = ShaderMaterial.new()
	_dress_outer_mat.shader = dress_shader
	_dress_outer_mat.set_shader_parameter("silk_color", Color(0.95, 0.98, 1.0))
	_dress_outer_mat.set_shader_parameter("base_alpha", 0.68)
	_dress_outer_mat.set_shader_parameter("dissolve_start", 0.56)
	_dress_outer_mat.set_shader_parameter("rim_strength", 0.44)
	_dress_outer_mat.set_shader_parameter("gold_rim_strength", 0.62)
	_dress_outer_mat.set_shader_parameter("sway_amount", 0.036)
	_dress_mats.append(_dress_outer_mat)

	_dress_inner_mat = ShaderMaterial.new()
	_dress_inner_mat.shader = dress_shader
	_dress_inner_mat.set_shader_parameter("silk_color", Color(0.88, 0.96, 1.0))
	_dress_inner_mat.set_shader_parameter("base_alpha", 0.50)
	_dress_inner_mat.set_shader_parameter("dissolve_start", 0.48)
	_dress_inner_mat.set_shader_parameter("rim_strength", 0.34)
	_dress_inner_mat.set_shader_parameter("gold_rim_strength", 0.48)
	_dress_inner_mat.set_shader_parameter("sway_amount", 0.025)
	_dress_mats.append(_dress_inner_mat)

	var mat_ruffle := ShaderMaterial.new()
	mat_ruffle.shader = dress_shader
	mat_ruffle.set_shader_parameter("silk_color", Color(0.95, 0.98, 1.0))
	mat_ruffle.set_shader_parameter("base_alpha", 0.70)
	mat_ruffle.set_shader_parameter("dissolve_start", 0.72)
	mat_ruffle.set_shader_parameter("rim_strength", 0.40)
	mat_ruffle.set_shader_parameter("gold_rim_strength", 0.54)
	mat_ruffle.set_shader_parameter("sway_amount", 0.016)
	_dress_mats.append(mat_ruffle)

	# 14. Ethereal translucent glass wings (hidden until double jump or glide)
	_wing_mat = ShaderMaterial.new()
	_wing_mat.shader = wing_shader
	_wing_mat.set_shader_parameter("unfold_amount", 0.0)
	_wing_mat.set_shader_parameter("shimmer_boost", 0.9)
	_wing_mat.set_shader_parameter("base_alpha", 0.22)
	_wing_mat.set_shader_parameter("wing_dissolve", 1.0)
	_wing_mat.set_shader_parameter("dissolve_progress", 0.0)
	_wing_mat.set_shader_parameter("air_drag", 0.0)
	_wing_mat.set_shader_parameter("airflow_x", 0.0)
	_wing_mat.set_shader_parameter("flutter_amp", 0.03)
	_wing_mat.set_shader_parameter("flutter_freq", 6.5)

	# Assign materials by mesh name
	_assign_mat("HeadMesh", mat_face)
	_assign_mat("TorsoMesh", mat_torso)
	for limb_name in ["ArmLeftMesh", "ArmRightMesh", "HandLeftMesh", "HandRightMesh", "LegLeftMesh", "LegRightMesh", "FootLeftMesh", "FootRightMesh"]:
		_assign_mat(limb_name, mat_limbs)
	_assign_mat("HairCrownMesh", mat_hair)
	_assign_mat("HairBangsMesh", mat_hair)
	for i in range(8):
		_assign_mat("HairStrandMesh_%d" % i, mat_hair)

	_assign_mat("EyeLeftMesh", mat_eye)
	_assign_mat("EyeRightMesh", mat_eye)
	for catch_name in ["EyeCatchMainLeft", "EyeCatchSubLeft", "EyeCatchMainRight", "EyeCatchSubRight"]:
		_assign_mat(catch_name, mat_catch)
	_assign_mat("EyelashLeft", mat_lash)
	_assign_mat("EyelashRight", mat_lash)
	_assign_mat("EyebrowLeft", mat_brow)
	_assign_mat("EyebrowRight", mat_brow)
	_assign_mat("CheekLeft", mat_cheek)
	_assign_mat("CheekRight", mat_cheek)
	_assign_mat("MouthSmile", mat_mouth)
	_assign_mat("MouthOpen", mat_mouth)
	_assign_mat("MouthWorry", mat_mouth)
	_assign_mat("NecklaceMesh", _necklace_mat)
	_assign_mat("HeartMesh", _heart_mat)
	_assign_mat("HeartGlowMesh", mat_heart_halo)
	_assign_mat("DressOuter", _dress_outer_mat)
	_assign_mat("DressInner", _dress_inner_mat)
	_assign_mat("DressRuffle", mat_ruffle)
	_assign_mat("WingLeftMesh", _wing_mat)
	_assign_mat("WingRightMesh", _wing_mat)


func _assign_mat(mesh_name: String, mat: Material) -> void:
	var mi := _find_node(mesh_name) as MeshInstance3D
	if mi != null:
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _set_layers_recursive(node: Node, mask: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = mask
	for child in node.get_children():
		_set_layers_recursive(child, mask)


func _build_hem_dissolve_particles() -> void:
	_hem_particles = GPUParticles3D.new()
	_hem_particles.name = "HemDissolveParticles"
	_hem_particles.amount = 26
	_hem_particles.lifetime = 0.95
	_hem_particles.position = Vector3(0.0, 0.20, 0.0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	pm.emission_ring_radius = 0.30
	pm.emission_ring_inner_radius = 0.14
	pm.emission_ring_height = 0.14
	pm.direction = Vector3(0.0, -0.5, 0.0)
	pm.spread = 50.0
	pm.initial_velocity_min = 0.12
	pm.initial_velocity_max = 0.42
	pm.gravity = Vector3(0.0, 0.25, 0.0)
	pm.scale_min = 0.014
	pm.scale_max = 0.036
	pm.color = Color(1.0, 0.96, 0.84, 0.78)
	_hem_particles.process_material = pm

	var pt_mesh := SphereMesh.new()
	pt_mesh.radius = 0.5
	pt_mesh.height = 1.0
	pt_mesh.radial_segments = 6
	pt_mesh.rings = 4
	var pt_mat := StandardMaterial3D.new()
	pt_mat.albedo_color = Color(1.0, 0.98, 0.90, 0.82)
	pt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pt_mat.emission_enabled = true
	pt_mat.emission = Color(1.0, 0.90, 0.62)
	pt_mat.emission_energy_multiplier = 1.35
	pt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pt_mesh.material = pt_mat
	_hem_particles.draw_pass_1 = pt_mesh
	_hem_particles.layers = 2
	add_child(_hem_particles)


func _build_wing_particles() -> void:
	# Shared fading luminous particle mesh (uses vertex_color_use_as_albedo for smooth color_ramp alpha fade)
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.5
	mote_mesh.height = 1.0
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 4
	var mote_mat := StandardMaterial3D.new()
	mote_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	mote_mat.vertex_color_use_as_albedo = true
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mesh.material = mote_mat

	# Color ramp for wingtip trails: pearl-white -> champagne-gold -> pale iridescent aqua -> transparent
	var trail_grad := Gradient.new()
	trail_grad.set_color(0, Color(1.00, 0.98, 0.91, 0.90))
	trail_grad.add_point(0.40, Color(1.00, 0.92, 0.68, 0.62))
	trail_grad.add_point(0.76, Color(0.84, 0.94, 0.98, 0.26))
	trail_grad.set_color(trail_grad.get_point_count() - 1, Color(1.00, 0.84, 0.45, 0.0))
	var trail_ramp := GradientTexture1D.new()
	trail_ramp.gradient = trail_grad

	var trail_scale_curve := Curve.new()
	trail_scale_curve.add_point(Vector2(0.0, 0.65))
	trail_scale_curve.add_point(Vector2(0.22, 1.0))
	trail_scale_curve.add_point(Vector2(1.0, 0.05))
	var trail_scale_tex := CurveTexture.new()
	trail_scale_tex.curve = trail_scale_curve

	# Color ramp for landing luminous dust dissolve: pearl-white -> champagne -> warm gold -> transparent
	var dust_grad := Gradient.new()
	dust_grad.set_color(0, Color(1.00, 0.99, 0.92, 0.94))
	dust_grad.add_point(0.38, Color(1.00, 0.92, 0.66, 0.70))
	dust_grad.add_point(0.75, Color(1.00, 0.82, 0.44, 0.30))
	dust_grad.set_color(dust_grad.get_point_count() - 1, Color(0.95, 0.72, 0.32, 0.0))
	var dust_ramp := GradientTexture1D.new()
	dust_ramp.gradient = dust_grad

	var dust_scale_curve := Curve.new()
	dust_scale_curve.add_point(Vector2(0.0, 0.45))
	dust_scale_curve.add_point(Vector2(0.28, 1.0))
	dust_scale_curve.add_point(Vector2(1.0, 0.0))
	var dust_scale_tex := CurveTexture.new()
	dust_scale_tex.curve = dust_scale_curve

	# Wingtip fading trail emitters (parented to LumiAvatar so trails finish fading even after wings hide)
	for side in ["Left", "Right"]:
		var trail := GPUParticles3D.new()
		trail.name = "WingTrail%s" % side
		trail.amount = 30
		trail.lifetime = 0.86
		trail.local_coords = false
		trail.emitting = false
		trail.layers = 2
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.06
		pm.direction = Vector3(0.0, 0.25, -0.4)
		pm.spread = 34.0
		pm.initial_velocity_min = 0.14
		pm.initial_velocity_max = 0.48
		pm.gravity = Vector3(0.0, 0.22, 0.0)
		pm.damping_min = 0.7
		pm.damping_max = 1.4
		pm.scale_min = 0.024
		pm.scale_max = 0.058
		pm.scale_curve = trail_scale_tex
		pm.color_ramp = trail_ramp
		trail.process_material = pm
		trail.draw_pass_1 = mote_mesh
		add_child(trail)
		if side == "Left":
			_wing_trail_left = trail
		else:
			_wing_trail_right = trail

		var dust := GPUParticles3D.new()
		dust.name = "WingDust%s" % side
		dust.amount = 34
		dust.lifetime = 1.15
		dust.local_coords = false
		dust.emitting = false
		dust.layers = 2
		var dpm := ParticleProcessMaterial.new()
		dpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		dpm.emission_box_extents = Vector3(0.28, 0.24, 0.07)
		dpm.direction = Vector3(0.0, 1.0, 0.0)
		dpm.spread = 60.0
		dpm.initial_velocity_min = 0.20
		dpm.initial_velocity_max = 0.72
		dpm.gravity = Vector3(0.0, 0.55, 0.0)
		dpm.damping_min = 0.5
		dpm.damping_max = 1.2
		dpm.scale_min = 0.020
		dpm.scale_max = 0.052
		dpm.scale_curve = dust_scale_tex
		dpm.color_ramp = dust_ramp
		dust.process_material = dpm
		dust.draw_pass_1 = mote_mesh
		add_child(dust)
		if side == "Left":
			_wing_dust_left = dust
		else:
			_wing_dust_right = dust


func _build_golden_spiritual_aura() -> void:
	# 1. Two-layer soft champagne-colored bloom / aura halo positioned strictly behind Lumi's silhouette
	# so her pearl-white face, glossy obsidian eyes, and expressions stay crisp and never washed out.
	var halo_sh: Shader = load("res://assets/shaders/golden_halo.gdshader") if ResourceLoader.exists("res://assets/shaders/golden_halo.gdshader") else null
	if halo_sh != null:
		var q_inner := QuadMesh.new()
		q_inner.size = Vector2(2.0, 2.0)
		_aura_halo_inner_mat = ShaderMaterial.new()
		_aura_halo_inner_mat.shader = halo_sh
		_aura_halo_inner_mat.render_priority = 1
		_aura_halo_inner_mat.set_shader_parameter("layer_index", 1)
		_aura_halo_inner_mat.set_shader_parameter("intensity", 0.24)
		_aura_halo_inner_mat.set_shader_parameter("falloff_power", 1.15)
		_aura_halo_inner_mat.set_shader_parameter("pulse_speed", 1.15)
		_aura_halo_inner_mat.set_shader_parameter("pulse_amount", 0.06)
		q_inner.material = _aura_halo_inner_mat

		_aura_halo_inner = MeshInstance3D.new()
		_aura_halo_inner.name = "AuraChampagneInner"
		_aura_halo_inner.mesh = q_inner
		_aura_halo_inner.scale = Vector3(1.05, 1.05, 1.05)
		_aura_halo_inner.position = Vector3(0.0, 0.58, -0.26)
		_aura_halo_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura_halo_inner.extra_cull_margin = 4.0
		_aura_halo_inner.layers = 2
		add_child(_aura_halo_inner)

		var q_outer := QuadMesh.new()
		q_outer.size = Vector2(2.0, 2.0)
		_aura_halo_outer_mat = ShaderMaterial.new()
		_aura_halo_outer_mat.shader = halo_sh
		_aura_halo_outer_mat.render_priority = 0
		_aura_halo_outer_mat.set_shader_parameter("layer_index", 2)
		_aura_halo_outer_mat.set_shader_parameter("intensity", 0.16)
		_aura_halo_outer_mat.set_shader_parameter("falloff_power", 1.02)
		_aura_halo_outer_mat.set_shader_parameter("pulse_speed", 0.85)
		_aura_halo_outer_mat.set_shader_parameter("pulse_amount", 0.08)
		q_outer.material = _aura_halo_outer_mat

		_aura_halo_outer = MeshInstance3D.new()
		_aura_halo_outer.name = "AuraChampagneOuter"
		_aura_halo_outer.mesh = q_outer
		_aura_halo_outer.scale = Vector3(1.95, 1.95, 1.95)
		_aura_halo_outer.position = Vector3(0.0, 0.58, -0.34)
		_aura_halo_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura_halo_outer.extra_cull_margin = 6.0
		_aura_halo_outer.layers = 2
		add_child(_aura_halo_outer)

	# Shared additive champagne-gold luminous mote mesh
	var gold_mote_mesh := SphereMesh.new()
	gold_mote_mesh.radius = 0.5
	gold_mote_mesh.height = 1.0
	gold_mote_mesh.radial_segments = 6
	gold_mote_mesh.rings = 4
	var gold_mote_mat := StandardMaterial3D.new()
	gold_mote_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	gold_mote_mat.vertex_color_use_as_albedo = true
	gold_mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold_mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gold_mote_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gold_mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold_mote_mesh.material = gold_mote_mat

	# Champagne-gold gradient ramp: pearl-white -> champagne -> warm honey-gold -> transparent
	var gold_grad := Gradient.new()
	gold_grad.set_color(0, Color(1.00, 0.98, 0.88, 0.0))
	gold_grad.add_point(0.16, Color(1.00, 0.96, 0.80, 0.88))
	gold_grad.add_point(0.55, Color(1.00, 0.87, 0.50, 0.64))
	gold_grad.add_point(0.84, Color(0.98, 0.74, 0.34, 0.24))
	gold_grad.set_color(gold_grad.get_point_count() - 1, Color(0.92, 0.62, 0.22, 0.0))
	var gold_ramp := GradientTexture1D.new()
	gold_ramp.gradient = gold_grad

	var soft_scale_curve := Curve.new()
	soft_scale_curve.add_point(Vector2(0.0, 0.35))
	soft_scale_curve.add_point(Vector2(0.28, 1.0))
	soft_scale_curve.add_point(Vector2(1.0, 0.05))
	var soft_scale_tex := CurveTexture.new()
	soft_scale_tex.curve = soft_scale_curve

	# 2. Delicate golden spiritual particles permanently rising & drifting around Lumi's silhouette
	_aura_spirit_particles = GPUParticles3D.new()
	_aura_spirit_particles.name = "AuraGoldenSpiritParticles"
	_aura_spirit_particles.amount = 26
	_aura_spirit_particles.lifetime = 1.65
	_aura_spirit_particles.local_coords = false
	_aura_spirit_particles.position = Vector3(0.0, 0.52, 0.0)
	_aura_spirit_particles.layers = 2
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	spm.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	spm.emission_ring_radius = 0.44
	spm.emission_ring_inner_radius = 0.18
	spm.emission_ring_height = 0.88
	spm.direction = Vector3(0.0, 1.0, 0.0)
	spm.spread = 48.0
	spm.initial_velocity_min = 0.10
	spm.initial_velocity_max = 0.34
	spm.gravity = Vector3(0.0, 0.18, 0.0)
	spm.damping_min = 0.35
	spm.damping_max = 0.85
	spm.scale_min = 0.016
	spm.scale_max = 0.044
	spm.scale_curve = soft_scale_tex
	spm.color_ramp = gold_ramp
	_aura_spirit_particles.process_material = spm
	_aura_spirit_particles.draw_pass_1 = gold_mote_mesh
	add_child(_aura_spirit_particles)

	# Section 25: Dark floating ash particles (inactive except during the ~2s darkness foreshadowing)
	_dark_ash_particles = GPUParticles3D.new()
	_dark_ash_particles.name = "DarkAshForeshadowParticles"
	_dark_ash_particles.amount = 34
	_dark_ash_particles.lifetime = 1.55
	_dark_ash_particles.local_coords = false
	_dark_ash_particles.emitting = false
	_dark_ash_particles.position = Vector3(0.0, 0.52, 0.0)
	_dark_ash_particles.layers = 2
	var apm := ParticleProcessMaterial.new()
	apm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	apm.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	apm.emission_ring_radius = 0.52
	apm.emission_ring_inner_radius = 0.14
	apm.emission_ring_height = 0.96
	apm.direction = Vector3(0.0, 1.0, 0.0)
	apm.spread = 58.0
	apm.initial_velocity_min = 0.18
	apm.initial_velocity_max = 0.62
	apm.gravity = Vector3(0.0, 0.24, 0.0)
	apm.damping_min = 0.45
	apm.damping_max = 1.0
	apm.scale_min = 0.022
	apm.scale_max = 0.056
	apm.scale_curve = soft_scale_tex
	var ash_grad := Gradient.new()
	ash_grad.set_color(0, Color(0.14, 0.06, 0.22, 0.0))
	ash_grad.add_point(0.18, Color(0.10, 0.05, 0.16, 0.92))
	ash_grad.add_point(0.62, Color(0.22, 0.10, 0.34, 0.78))
	ash_grad.set_color(ash_grad.get_point_count() - 1, Color(0.05, 0.03, 0.08, 0.0))
	var ash_ramp := GradientTexture1D.new()
	ash_ramp.gradient = ash_grad
	apm.color_ramp = ash_ramp
	_dark_ash_particles.process_material = apm
	var ash_mesh := SphereMesh.new()
	ash_mesh.radius = 0.5
	ash_mesh.height = 0.85
	ash_mesh.radial_segments = 5
	ash_mesh.rings = 3
	var ash_mat := StandardMaterial3D.new()
	ash_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	ash_mat.vertex_color_use_as_albedo = true
	ash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ash_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ash_mesh.material = ash_mat
	_dark_ash_particles.draw_pass_1 = ash_mesh
	add_child(_dark_ash_particles)

	# 3. Floating fragments of luminous dust & tiny glass-like crystal shards orbiting Lumi (1 MultiMesh draw call)
	_aura_dust_mm = MultiMesh.new()
	_aura_dust_mm.transform_format = MultiMesh.TRANSFORM_3D
	_aura_dust_mm.use_colors = true
	_aura_dust_mm.instance_count = AURA_DUST_COUNT

	# Faceted tiny diamond/crystal mesh so glass-like fragments catch light gracefully
	var shard_mesh := SphereMesh.new()
	shard_mesh.radius = 0.5
	shard_mesh.height = 1.45
	shard_mesh.radial_segments = 4
	shard_mesh.rings = 2
	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	shard_mat.vertex_color_use_as_albedo = true
	shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shard_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	shard_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_mesh.material = shard_mat
	_aura_dust_mm.mesh = shard_mesh

	_aura_dust_inst = MultiMeshInstance3D.new()
	_aura_dust_inst.name = "AuraLuminousDustFragments"
	_aura_dust_inst.multimesh = _aura_dust_mm
	_aura_dust_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura_dust_inst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_aura_dust_inst.layers = 2
	add_child(_aura_dust_inst)

	_aura_dust_data.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9092026
	for i in range(AURA_DUST_COUNT):
		var is_glass_shard := (i % 3 == 0)
		_aura_dust_data.append({
			"angle": rng.randf_range(0.0, TAU),
			"orbit_speed": rng.randf_range(0.32, 0.78) * (1.0 if (i % 2 == 0) else -1.0),
			"radius": rng.randf_range(0.38, 0.86),
			"base_y": rng.randf_range(0.14, 1.12),
			"bob_amp": rng.randf_range(0.06, 0.18),
			"bob_speed": rng.randf_range(0.75, 1.55),
			"phase": rng.randf_range(0.0, TAU),
			"twinkle_speed": rng.randf_range(2.2, 4.8),
			"size": rng.randf_range(0.018, 0.038) if is_glass_shard else rng.randf_range(0.014, 0.032),
			"is_glass": is_glass_shard,
		})

	# 4. Slowly fading golden trail during movement
	_aura_move_trail = GPUParticles3D.new()
	_aura_move_trail.name = "AuraGoldenMoveTrail"
	_aura_move_trail.amount = 34
	_aura_move_trail.lifetime = 1.05
	_aura_move_trail.local_coords = false
	_aura_move_trail.emitting = false
	_aura_move_trail.position = Vector3(0.0, 0.48, 0.0)
	_aura_move_trail.layers = 2
	var mpm := ParticleProcessMaterial.new()
	mpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mpm.emission_sphere_radius = 0.24
	mpm.direction = Vector3(0.0, 0.35, 0.0)
	mpm.spread = 42.0
	mpm.initial_velocity_min = 0.08
	mpm.initial_velocity_max = 0.28
	mpm.gravity = Vector3(0.0, 0.14, 0.0)
	mpm.damping_min = 0.8
	mpm.damping_max = 1.6
	mpm.scale_min = 0.022
	mpm.scale_max = 0.052
	mpm.scale_curve = soft_scale_tex
	mpm.color_ramp = gold_ramp
	_aura_move_trail.process_material = mpm
	_aura_move_trail.draw_pass_1 = gold_mote_mesh
	add_child(_aura_move_trail)

	# 5. Short graceful golden particle trail emitted when Lumi jumps
	var jump_grad := Gradient.new()
	jump_grad.set_color(0, Color(1.00, 0.99, 0.90, 0.96))
	jump_grad.add_point(0.32, Color(1.00, 0.92, 0.64, 0.80))
	jump_grad.add_point(0.72, Color(1.00, 0.78, 0.36, 0.35))
	jump_grad.set_color(jump_grad.get_point_count() - 1, Color(0.95, 0.64, 0.22, 0.0))
	var jump_ramp := GradientTexture1D.new()
	jump_ramp.gradient = jump_grad

	_aura_jump_trail = GPUParticles3D.new()
	_aura_jump_trail.name = "AuraGoldenJumpTrail"
	_aura_jump_trail.amount = 32
	_aura_jump_trail.lifetime = 0.62
	_aura_jump_trail.local_coords = false
	_aura_jump_trail.emitting = false
	_aura_jump_trail.position = Vector3(0.0, 0.36, 0.0)
	_aura_jump_trail.layers = 2
	var jpm := ParticleProcessMaterial.new()
	jpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	jpm.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	jpm.emission_ring_radius = 0.28
	jpm.emission_ring_inner_radius = 0.08
	jpm.emission_ring_height = 0.22
	jpm.direction = Vector3(0.0, -0.75, 0.0)
	jpm.spread = 38.0
	jpm.initial_velocity_min = 0.25
	jpm.initial_velocity_max = 0.85
	jpm.gravity = Vector3(0.0, 0.35, 0.0)
	jpm.damping_min = 1.1
	jpm.damping_max = 2.0
	jpm.scale_min = 0.024
	jpm.scale_max = 0.058
	jpm.scale_curve = soft_scale_tex
	jpm.color_ramp = jump_ramp
	_aura_jump_trail.process_material = jpm
	_aura_jump_trail.draw_pass_1 = gold_mote_mesh
	add_child(_aura_jump_trail)


func _activate_wings(from_double_jump: bool) -> void:
	if _wing_phase == WingPhase.HIDDEN:
		_wing_unfold = 0.04
		_wing_unfold_vel = 2.8 if from_double_jump else 2.2
		_wing_dissolve = 0.0
	elif _wing_phase == WingPhase.DISSOLVING:
		_wing_unfold = maxf(_wing_unfold, 0.35)
		_wing_unfold_vel = maxf(_wing_unfold_vel, 1.8)
	_wing_phase = WingPhase.ACTIVE
	if from_double_jump:
		_wing_from_double_jump = true
		_wing_shimmer_pulse = 1.25
	else:
		_wing_shimmer_pulse = maxf(_wing_shimmer_pulse, 0.65)
	_wing_glide_grace = 0.28


func _begin_wing_dissolve() -> void:
	if _wing_phase != WingPhase.ACTIVE:
		return
	_wing_phase = WingPhase.DISSOLVING
	_wing_from_double_jump = false
	_wing_dissolve = maxf(_wing_dissolve, 0.02)


func _prepare_tear_resources() -> void:
	_tear_mesh = SphereMesh.new()
	_tear_mesh.radius = 0.024
	_tear_mesh.height = 0.056
	_tear_mesh.radial_segments = 8
	_tear_mesh.rings = 6

	_tear_mat = StandardMaterial3D.new()
	_tear_mat.albedo_color = Color(0.82, 0.98, 1.0, 0.95)
	_tear_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tear_mat.emission_enabled = true
	_tear_mat.emission = Color(0.55, 0.96, 1.0)
	_tear_mat.emission_energy_multiplier = 2.4
	_tear_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func set_wing_burst() -> void:
	if _wing_phase == WingPhase.ACTIVE:
		_wing_shimmer_pulse = 1.35
	_aura_burst_pulse = maxf(_aura_burst_pulse, 1.15)
	_double_jump_spin = 1.0
	_trigger_squash_impulse(1.14, 0.90)


func trigger_spiritual_power_pulse() -> void:
	_aura_burst_pulse = maxf(_aura_burst_pulse, 1.35)


func get_aura_breath() -> float:
	return _aura_breath


func set_darkness_foreshadow(intensity: float) -> void:
	_darkness_intensity = clampf(intensity, 0.0, 1.0)
	if _darkness_intensity > 0.01:
		_aura_burst_pulse = maxf(_aura_burst_pulse, 0.55 * _darkness_intensity)


func set_dark_frozen_pose(active: bool) -> void:
	_dark_frozen_pose = active
	if active:
		_fearful_hands_pose = false


func set_fearful_hands_pose(active: bool) -> void:
	_fearful_hands_pose = active
	if active:
		_dark_frozen_pose = false


func trigger_cinematic_wings(duration: float = 2.8) -> void:
	_cinematic_wings_timer = maxf(_cinematic_wings_timer, duration)
	_activate_wings(true)
	_wing_shimmer_pulse = 1.45
	_aura_burst_pulse = maxf(_aura_burst_pulse, 0.75)
	_trigger_squash_impulse(1.12, 0.92)


func trigger_jump_anticipation() -> void:
	_trigger_squash_impulse(0.85, 1.12)


func trigger_jump_launch(is_double: bool = false) -> void:
	_aura_jump_trail_timer = maxf(_aura_jump_trail_timer, 0.48 if is_double else 0.36)
	_aura_burst_pulse = maxf(_aura_burst_pulse, 0.52 if is_double else 0.32)
	if is_double:
		_activate_wings(true)
		_double_jump_spin = 1.0
		_trigger_squash_impulse(1.16, 0.89)
	else:
		_trigger_squash_impulse(1.13, 0.91)


func trigger_landing(heavy: bool, intensity: float = -1.0) -> void:
	if _wing_phase == WingPhase.ACTIVE:
		_begin_wing_dissolve()
	var t := clampf(intensity, 0.15, 1.0) if intensity >= 0.0 else (1.0 if heavy else 0.45)
	if heavy:
		_trigger_squash_impulse(lerpf(0.82, 0.74, t), lerpf(1.15, 1.23, t))
		_dress_expand_vel += lerpf(2.8, 4.4, t)
		for i in range(_strand_vel_x.size()):
			_strand_vel_x[i] += randf_range(2.6, 4.8) * t
	else:
		_trigger_squash_impulse(lerpf(0.95, 0.87, t), lerpf(1.04, 1.11, t))
		_dress_expand_vel += lerpf(0.8, 2.0, t)


func trigger_damage_recoil() -> void:
	_trigger_squash_impulse(0.92, 1.07)
	_lean_z_vel -= 2.35
	for i in range(_strand_vel_x.size()):
		_strand_vel_x[i] -= randf_range(1.6, 3.0)
	spawn_glowing_tear()


func spawn_glowing_tear() -> void:
	if not is_inside_tree() or _head_pivot == null:
		return
	var eye_node: Node3D = _eye_left if (randf() < 0.5 or _eye_right == null) else _eye_right
	var start_local := Vector3(0.0, 0.92, 0.14)
	if eye_node != null and eye_node.is_inside_tree():
		start_local = to_local(eye_node.global_position) + Vector3(0.0, -0.05, 0.04)

	var tear_mi := MeshInstance3D.new()
	tear_mi.mesh = _tear_mesh
	var inst_mat: StandardMaterial3D = _tear_mat.duplicate() as StandardMaterial3D
	tear_mi.material_override = inst_mat
	tear_mi.layers = 2
	tear_mi.position = start_local
	tear_mi.scale = Vector3(0.35, 0.45, 0.35)
	add_child(tear_mi)

	_active_tears.append({
		"node": tear_mi,
		"mat": inst_mat,
		"age": 0.0,
		"phase": 0, # 0 = swell on cheek, 1 = fall, 2 = float as spiritual particle
		"vel": Vector3(randf_range(-0.08, 0.08), -0.04, 0.04),
		"drift_phase": randf() * TAU,
	})


func _trigger_squash_impulse(target_y: float, target_xz: float) -> void:
	_squash_y = target_y
	_squash_xz = target_xz
	_squash_y_vel = 0.0
	_squash_xz_vel = 0.0


func set_awakening_phase(phase: String) -> void:
	_awakening_phase = phase
	_awakening_phase_time = 0.0
	if phase == "sleep":
		current_state = AnimState.SLEEP
		_cur_eye_sy = 0.08
		_cur_root_y = -0.24
		_cur_torso_rot = Vector3(0.26, 0.0, 0.06)
		_cur_head_rot = Vector3(0.32, -0.06, 0.18)
		_cur_arm_l_rot = Vector3(-0.62, 0.38, 0.26)
		_cur_arm_r_rot = Vector3(-0.60, -0.38, -0.26)
		_cur_leg_l_rot = Vector3(-1.08, 0.0, 0.14)
		_cur_leg_r_rot = Vector3(-1.02, 0.0, -0.14)
		rotation.y = 0.30
	elif phase == "open_eyes":
		current_state = AnimState.SIT_HUG_KNEES
	elif phase == "touch_necklace":
		current_state = AnimState.HUG_NECKLACE
	elif phase == "stand_up":
		current_state = AnimState.IDLE


## Backwards-compatible wrapper used by title_screen.gd
func update_animation(
	delta: float,
	vel: Vector3,
	facing: float,
	on_floor: bool,
	is_gliding: bool,
	is_resting: bool,
	is_hurt: bool,
	updraft_strength: float
) -> void:
	var ctx: Dictionary = {
		"velocity": vel,
		"facing": facing,
		"on_floor": on_floor,
		"is_gliding": is_gliding,
		"is_resting": is_resting,
		"is_hurt": is_hurt,
		"hurt_timer": 0.8 if is_hurt else 0.0,
		"updraft_strength": updraft_strength,
		"idle_time": 0.0,
		"sit_threshold": 8.0,
		"jump_anticipation": 0.0,
		"double_jump_timer": 0.0,
		"land_timer": 0.0,
		"land_heavy": false,
		"balance_edge_dir": 0.0,
		"near_darkness": false,
		"respawn_phase": 0,
		"respawn_progress": 0.0,
		"look_offset": Vector3.ZERO,
		"look_interest": 0.0,
		"foot_left_offset": 0.0,
		"foot_right_offset": 0.0,
		"slope_angle": 0.0,
		"is_crouching": false,
		"low_health": false,
	}
	update_animation_state(delta, ctx)


func update_animation_state(delta: float, ctx: Dictionary) -> void:
	var dt := clampf(delta, 0.0001, 0.05)
	_time += dt
	_state_time += dt
	if _model_root == null:
		return

	var vel: Vector3 = ctx.get("velocity", Vector3.ZERO)
	var facing: float = float(ctx.get("facing", 1.0))
	var on_floor: bool = bool(ctx.get("on_floor", true))
	var is_gliding: bool = bool(ctx.get("is_gliding", false))
	var is_resting: bool = bool(ctx.get("is_resting", false))
	var is_hurt: bool = bool(ctx.get("is_hurt", false))
	var hurt_timer: float = float(ctx.get("hurt_timer", 0.0))
	var updraft_strength: float = float(ctx.get("updraft_strength", 0.0))
	var idle_time: float = float(ctx.get("idle_time", 0.0))
	var sit_threshold: float = float(ctx.get("sit_threshold", 8.0))
	var jump_anticipation: float = float(ctx.get("jump_anticipation", 0.0))
	var double_jump_timer: float = float(ctx.get("double_jump_timer", 0.0))
	var land_timer: float = float(ctx.get("land_timer", 0.0))
	var land_heavy: bool = bool(ctx.get("land_heavy", false))
	var balance_edge_dir: float = float(ctx.get("balance_edge_dir", 0.0))
	var near_darkness: bool = bool(ctx.get("near_darkness", false))
	var respawn_phase: int = int(ctx.get("respawn_phase", 0)) # 0=none, 1=disappear, 2=reassemble
	var respawn_progress: float = float(ctx.get("respawn_progress", 0.0))
	var look_offset: Vector3 = ctx.get("look_offset", Vector3.ZERO)
	var look_interest: float = float(ctx.get("look_interest", 0.0))
	var foot_l_off: float = float(ctx.get("foot_left_offset", 0.0))
	var foot_r_off: float = float(ctx.get("foot_right_offset", 0.0))
	var slope_angle: float = float(ctx.get("slope_angle", 0.0))
	var is_crouching: bool = bool(ctx.get("is_crouching", false))
	var low_health: bool = bool(ctx.get("low_health", false))
	var on_vine: bool = bool(ctx.get("on_vine", false))
	var is_wall_sliding: bool = bool(ctx.get("is_wall_sliding", false))

	# Smoothed acceleration for natural body lean & hair/dress inertia
	var raw_ax := clampf((vel.x - _prev_vel.x) / dt, -55.0, 55.0)
	var raw_ay := clampf((vel.y - _prev_vel.y) / dt, -55.0, 55.0)
	_smooth_accel_x = lerpf(_smooth_accel_x, raw_ax, minf(1.0, dt * 12.0))
	_smooth_accel_y = lerpf(_smooth_accel_y, raw_ay, minf(1.0, dt * 10.0))
	_prev_vel = vel

	var speed_x := absf(vel.x)

	# 1. Resolve active animation state
	var next_state := _resolve_state(
		speed_x, vel.y, on_floor, is_gliding, is_resting, is_hurt, hurt_timer,
		updraft_strength, idle_time, sit_threshold, jump_anticipation,
		double_jump_timer, land_timer, land_heavy, balance_edge_dir,
		near_darkness, respawn_phase, is_crouching, low_health, dt
	)
	if next_state != current_state:
		current_state = next_state
		_state_time = 0.0

	# 2. Update randomized idle flavor & emotional sit/cry/tear progression
	_update_idle_and_emotion_timers(dt, on_floor, speed_x, idle_time, sit_threshold, is_resting, near_darkness, low_health)

	# 3. Advance walk/run gait cycle smoothly proportional to speed (2.0 u/s walk -> 4.5 u/s run)
	if on_floor and speed_x > 0.15:
		var freq := lerpf(5.8, 12.2, clampf((speed_x - 0.35) / 4.15, 0.0, 1.0))
		_gait_phase += dt * freq
	else:
		_gait_phase += dt * 1.6

	# 4. Gentle multi-frequency organic breathing
	var breath_rate := 1.15 if current_state == AnimState.SLEEP else (
		1.55 if (current_state == AnimState.SIT_HUG_KNEES or current_state == AnimState.HUG_NECKLACE) else (
		3.1 if (current_state == AnimState.RUN or current_state == AnimState.RECOVER_DAMAGE) else 2.05
	))
	var breath_wave := sin(_time * breath_rate) * 0.72 + sin(_time * breath_rate * 0.47 + 1.1) * 0.28
	var breath_amp := 0.026 if current_state == AnimState.SLEEP else 0.018

	# 5. Compute target pose channels for current state
	var t_yaw := 0.78 * facing
	var t_root_y := sin(_time * 2.8) * 0.025 + breath_wave * 0.014
	var t_torso := Vector3.ZERO
	var t_head := Vector3(0.0, -0.20 * facing, 0.0)
	var t_arm_l := Vector3.ZERO
	var t_arm_r := Vector3.ZERO
	var t_leg_l := Vector3.ZERO
	var t_leg_r := Vector3.ZERO
	var t_eye_open := 1.0
	var t_brow_l := -0.22
	var t_brow_r := 0.22
	var mouth_mode := 0 # 0=smile, 1=open, 2=worry
	var necklace_glow := 0.28
	var blend_speed := 8.5

	match current_state:
		AnimState.DISAPPEAR_LIGHT:
			blend_speed = 5.5
			t_yaw = 0.25 * facing
			t_root_y = 0.22 + respawn_progress * 0.55
			t_torso = Vector3(-0.18, 0.0, sin(_time * 4.0) * 0.06)
			t_head = Vector3(-0.28, 0.0, 0.06)
			t_arm_l = Vector3(-0.35, 0.0, -0.75)
			t_arm_r = Vector3(-0.35, 0.0, 0.75)
			t_leg_l = Vector3(0.18, 0.0, -0.05)
			t_leg_r = Vector3(0.12, 0.0, 0.05)
			t_eye_open = 0.25
			mouth_mode = 1
			_dissolve_val = clampf(respawn_progress, 0.0, 1.0)

		AnimState.REASSEMBLE_RESPAWN:
			blend_speed = 6.5
			t_yaw = 0.45 * facing
			t_root_y = (1.0 - respawn_progress) * 0.42
			t_torso = Vector3(0.08 * (1.0 - respawn_progress), 0.0, 0.0)
			t_head = Vector3(0.10 * (1.0 - respawn_progress), -0.15 * facing, 0.0)
			t_arm_l = Vector3(-0.15, 0.0, -0.35 * (1.0 - respawn_progress))
			t_arm_r = Vector3(-0.15, 0.0, 0.35 * (1.0 - respawn_progress))
			t_eye_open = clampf((respawn_progress - 0.35) * 1.6, 0.14, 1.0)
			necklace_glow = 0.65
			_dissolve_val = clampf(1.0 - respawn_progress, 0.0, 1.0)

		AnimState.RECOVER_DAMAGE:
			blend_speed = 13.0
			var recoil := clampf((hurt_timer - 0.55) / 0.60, 0.0, 1.0)
			var shudder := sin(_time * 24.0) * 0.05 * recoil
			t_root_y = -0.05 * (1.0 - recoil)
			t_torso = Vector3(-0.22 * recoil + 0.14 * (1.0 - recoil), 0.0, -0.16 * facing * recoil + shudder)
			t_head = Vector3(-0.22 * recoil + 0.18 * (1.0 - recoil), -0.10 * facing, 0.12 * recoil)
			# Arms guard chest / clutch necklace during recovery
			t_arm_l = Vector3(-0.52, 0.28, 0.24)
			t_arm_r = Vector3(-0.56, -0.28, -0.24)
			t_leg_l = Vector3(0.18, 0.0, 0.0)
			t_leg_r = Vector3(-0.12, 0.0, 0.0)
			t_eye_open = 0.35 if recoil > 0.4 else 0.82
			t_brow_l = -0.02
			t_brow_r = 0.02
			mouth_mode = 2
			necklace_glow = 0.55

		AnimState.JUMP_ANTICIPATION:
			blend_speed = 18.0
			t_root_y = -0.11
			t_torso = Vector3(0.20, 0.0, 0.0)
			t_head = Vector3(-0.08, -0.18 * facing, 0.0)
			t_arm_l = Vector3(0.32, 0.0, -0.22)
			t_arm_r = Vector3(0.32, 0.0, 0.22)
			t_leg_l = Vector3(0.28, 0.0, 0.0)
			t_leg_r = Vector3(0.24, 0.0, 0.0)

		AnimState.DOUBLE_JUMP:
			blend_speed = 14.0
			_double_jump_spin = maxf(0.0, _double_jump_spin - dt * 2.6)
			t_root_y = 0.04
			t_torso = Vector3(-0.10, _double_jump_spin * 0.45 * facing, -vel.x * 0.018 * facing)
			t_head = Vector3(-0.14, -0.16 * facing, 0.05)
			t_arm_l = Vector3(-0.32, 0.0, -0.62)
			t_arm_r = Vector3(-0.32, 0.0, 0.62)
			t_leg_l = Vector3(0.36, 0.0, -0.06)
			t_leg_r = Vector3(0.18, 0.0, 0.06)
			t_eye_open = 1.08
			t_brow_l = -0.34
			t_brow_r = 0.34
			mouth_mode = 1

		AnimState.JUMP:
			blend_speed = 12.5
			t_root_y = 0.02
			t_torso = Vector3(-0.06, 0.0, clampf(-vel.x * 0.02 * facing, -0.16, 0.16))
			t_head = Vector3(-0.12, -0.18 * facing, 0.0)
			t_arm_l = Vector3(-0.24, 0.0, -0.42)
			t_arm_r = Vector3(-0.24, 0.0, 0.42)
			t_leg_l = Vector3(0.30, 0.0, 0.0)
			t_leg_r = Vector3(0.12, 0.0, 0.0)
			t_eye_open = 1.06
			t_brow_l = -0.30
			t_brow_r = 0.30
			mouth_mode = 1

		AnimState.FLOAT_GLIDE:
			blend_speed = 7.5
			var float_wave := sin(_time * 4.2) * 0.05
			t_root_y = float_wave
			t_torso = Vector3(0.16, 0.0, clampf(-vel.x * 0.022 * facing, -0.22, 0.22))
			t_head = Vector3(-0.06, -0.22 * facing, sin(_time * 2.4) * 0.05)
			t_arm_l = Vector3(-0.12, 0.0, -0.58 - float_wave)
			t_arm_r = Vector3(-0.12, 0.0, 0.58 + float_wave)
			t_leg_l = Vector3(0.24 + sin(_time * 3.6) * 0.08, 0.0, 0.0)
			t_leg_r = Vector3(0.14 - sin(_time * 3.6) * 0.08, 0.0, 0.0)
			t_brow_l = -0.30
			t_brow_r = 0.30
			mouth_mode = 1

		AnimState.FALL:
			blend_speed = 9.5
			var fall_t := clampf(-vel.y / 14.0, 0.0, 1.0)
			t_torso = Vector3(-0.04 + fall_t * 0.08, 0.0, clampf(-vel.x * 0.018 * facing, -0.18, 0.18))
			t_head = Vector3(0.10 * fall_t, -0.18 * facing, sin(_time * 3.5) * 0.04)
			t_arm_l = Vector3(-0.20, 0.0, -0.45 - fall_t * 0.24)
			t_arm_r = Vector3(-0.20, 0.0, 0.45 + fall_t * 0.24)
			t_leg_l = Vector3(0.18 + sin(_time * 5.2) * 0.10, 0.0, -0.05)
			t_leg_r = Vector3(0.06 - sin(_time * 5.2) * 0.10, 0.0, 0.05)
			t_brow_l = -0.14
			t_brow_r = 0.14
			mouth_mode = 1 if fall_t > 0.6 else 0

		AnimState.LAND_HEAVY:
			blend_speed = 16.0
			t_root_y = -0.14
			t_torso = Vector3(0.26, 0.0, 0.0)
			t_head = Vector3(0.16, -0.15 * facing, 0.04)
			t_arm_l = Vector3(0.22, 0.0, -0.48)
			t_arm_r = Vector3(0.22, 0.0, 0.48)
			t_leg_l = Vector3(0.32, 0.0, 0.0)
			t_leg_r = Vector3(0.26, 0.0, 0.0)
			t_eye_open = 0.65
			t_brow_l = -0.06
			t_brow_r = 0.06
			mouth_mode = 2

		AnimState.LAND_SOFT:
			blend_speed = 14.0
			t_root_y = -0.06
			t_torso = Vector3(0.10, 0.0, 0.0)
			t_head = Vector3(0.05, -0.18 * facing, 0.0)
			t_arm_l = Vector3(0.08, 0.0, -0.18)
			t_arm_r = Vector3(0.08, 0.0, 0.18)
			t_leg_l = Vector3(0.14, 0.0, 0.0)
			t_leg_r = Vector3(0.10, 0.0, 0.0)

		AnimState.RUN:
			blend_speed = 11.5
			var run_ratio := clampf((speed_x - 2.6) / 2.0, 0.0, 1.0)
			var stride := sin(_gait_phase)
			var bounce := absf(cos(_gait_phase)) * (0.048 + 0.025 * run_ratio)
			t_root_y = bounce
			t_torso = Vector3(0.14 + 0.09 * run_ratio, stride * 0.09, 0.0)
			t_head = Vector3(-0.04, -0.18 * facing - stride * 0.04, -stride * 0.04)
			t_arm_l = Vector3(stride * (0.48 + 0.20 * run_ratio), 0.0, -0.14 - 0.08 * run_ratio)
			t_arm_r = Vector3(-stride * (0.48 + 0.20 * run_ratio), 0.0, 0.14 + 0.08 * run_ratio)
			t_leg_l = Vector3(-stride * (0.52 + 0.18 * run_ratio), 0.0, 0.0)
			t_leg_r = Vector3(stride * (0.52 + 0.18 * run_ratio), 0.0, 0.0)
			t_brow_l = -0.28
			t_brow_r = 0.28

		AnimState.WALK:
			blend_speed = 9.5
			var walk_ratio := clampf(speed_x / 2.2, 0.2, 1.0)
			var stride := sin(_gait_phase)
			var step_bob := absf(cos(_gait_phase)) * 0.026 * walk_ratio
			t_root_y = step_bob
			t_torso = Vector3(0.06 * walk_ratio, stride * 0.05, sin(_gait_phase) * 0.025)
			t_head = Vector3(0.02, -0.20 * facing, sin(_gait_phase * 0.5) * 0.03)
			t_arm_l = Vector3(stride * 0.26 * walk_ratio, 0.0, -0.06)
			t_arm_r = Vector3(-stride * 0.26 * walk_ratio, 0.0, 0.06)
			t_leg_l = Vector3(-stride * 0.30 * walk_ratio, 0.0, 0.0)
			t_leg_r = Vector3(stride * 0.30 * walk_ratio, 0.0, 0.0)

		AnimState.LOSE_BALANCE:
			blend_speed = 11.0
			var teeter := sin(_time * 6.8)
			var windmill := sin(_time * 10.5)
			t_root_y = 0.01 + absf(teeter) * 0.02
			t_torso = Vector3(0.12 + teeter * 0.08, 0.0, balance_edge_dir * (0.14 + teeter * 0.12))
			t_head = Vector3(0.24, -0.10 * facing, -balance_edge_dir * 0.12)
			t_arm_l = Vector3(windmill * 0.35, 0.0, -0.78 + teeter * 0.20)
			t_arm_r = Vector3(-windmill * 0.35, 0.0, 0.78 + teeter * 0.20)
			t_leg_l = Vector3(0.12, 0.0, -0.08)
			t_leg_r = Vector3(-0.18 if balance_edge_dir > 0.0 else 0.14, 0.0, 0.08)
			t_eye_open = 1.08
			t_brow_l = -0.04
			t_brow_r = 0.04
			mouth_mode = 1

		AnimState.LOOK_DARKNESS:
			blend_speed = 5.5
			var scan := sin(_time * 1.35) * 0.22
			t_yaw = 0.92 * facing
			t_root_y = -0.02 + breath_wave * 0.012
			t_torso = Vector3(0.14, 0.0, 0.0)
			t_head = Vector3(0.06, -0.06 * facing + scan, 0.07 * sin(_time * 0.9))
			# One hand gently raised near her necklace/heart for comfort
			t_arm_l = Vector3(-0.46, 0.26, 0.18)
			t_arm_r = Vector3(0.06, 0.0, 0.10)
			t_eye_open = 0.84
			t_brow_l = -0.08
			t_brow_r = 0.08
			necklace_glow = 0.48

		AnimState.HUG_NECKLACE:
			blend_speed = 5.0
			t_yaw = 0.45 * facing
			t_root_y = -0.02 + breath_wave * 0.015
			t_torso = Vector3(0.08 + breath_wave * 0.02, 0.0, sin(_time * 1.1) * 0.03)
			t_head = Vector3(0.16, -0.14 * facing, 0.10)
			# Both hands drawn tenderly over her broken golden necklace
			t_arm_l = Vector3(-0.62, 0.42, 0.30)
			t_arm_r = Vector3(-0.62, -0.42, -0.30)
			t_eye_open = 0.72
			t_brow_l = -0.08
			t_brow_r = 0.08
			necklace_glow = 0.85 + 0.25 * sin(_time * 3.2)

		AnimState.CRY_QUIET:
			blend_speed = 4.5
			var sob := sin(_time * 6.5) * 0.018 * (0.5 + 0.5 * sin(_time * 1.6))
			var seated := (idle_time >= sit_threshold or is_resting)
			t_yaw = (0.35 if seated else 0.50) * facing
			t_root_y = (-0.20 if seated else -0.04) + breath_wave * 0.016 + sob
			t_torso = Vector3((0.20 if seated else 0.14) + sob * 1.8, 0.0, sin(_time * 1.4) * 0.03)
			t_head = Vector3(0.24 + sob * 2.0, -0.12 * facing, 0.08)
			t_arm_l = Vector3(-0.68, 0.42, 0.30)
			t_arm_r = Vector3(-0.58, -0.36, -0.26)
			if seated:
				t_leg_l = Vector3(-1.02, 0.0, 0.12)
				t_leg_r = Vector3(-0.96, 0.0, -0.12)
			t_eye_open = 0.42
			t_brow_l = 0.04
			t_brow_r = -0.04
			mouth_mode = 2
			necklace_glow = 0.95 + 0.30 * sin(_time * 3.8)

		AnimState.SIT_HUG_KNEES:
			blend_speed = 3.8
			# Slowly sits down, hugs her knees/holds her necklace, and looks toward the forest
			var forest_gaze := sin(_time * 0.55) * 0.28 + 0.32 * facing
			t_yaw = 0.38 * facing
			t_root_y = -0.21 + breath_wave * 0.014
			t_torso = Vector3(0.16 + breath_wave * 0.025, 0.0, sin(_time * 0.7) * 0.025)
			t_head = Vector3(0.08 + sin(_time * 0.45) * 0.04, forest_gaze, 0.08 * sin(_time * 0.6 + 0.5))
			# Left hand holds her broken golden necklace; right arm wraps tenderly around her knees
			t_arm_l = Vector3(-0.64, 0.40, 0.28)
			t_arm_r = Vector3(-0.56, -0.34, -0.22)
			t_leg_l = Vector3(-1.05, 0.0, 0.14)
			t_leg_r = Vector3(-0.98, 0.0, -0.14)
			t_eye_open = 0.88
			t_brow_l = -0.14
			t_brow_r = 0.14
			necklace_glow = 0.72 + 0.20 * sin(_time * 2.4)

		AnimState.SLEEP:
			blend_speed = 2.6
			t_yaw = 0.34 * facing
			t_root_y = -0.23 + breath_wave * 0.022
			t_torso = Vector3(0.24 + breath_wave * 0.035, 0.0, 0.06)
			t_head = Vector3(0.30 + breath_wave * 0.04, -0.08 * facing, 0.18)
			t_arm_l = Vector3(-0.60, 0.38, 0.26)
			t_arm_r = Vector3(-0.58, -0.38, -0.26)
			t_leg_l = Vector3(-1.08, 0.0, 0.14)
			t_leg_r = Vector3(-1.02, 0.0, -0.14)
			t_eye_open = 0.12
			t_brow_l = -0.18
			t_brow_r = 0.18
			necklace_glow = 0.45

		_: # AnimState.IDLE with randomized organic flavors
			blend_speed = 6.0
			t_root_y = sin(_time * 2.4) * 0.028 + breath_wave * 0.015
			t_torso = Vector3(breath_wave * 0.02, 0.0, sin(_time * 1.15) * 0.025)
			t_arm_l = Vector3(sin(_time * 1.8) * 0.05, 0.0, -0.05 - breath_wave * 0.03)
			t_arm_r = Vector3(-sin(_time * 1.8) * 0.05, 0.0, 0.05 + breath_wave * 0.03)
			match _idle_flavor:
				IdleFlavor.CURIOUS_TILT:
					t_head = Vector3(-0.04, -0.18 * facing, 0.18 * facing)
					t_brow_l = -0.32
					t_brow_r = 0.14
				IdleFlavor.LOOK_AROUND:
					t_head = Vector3(-0.05 + sin(_time * 0.9) * 0.05, -0.15 * facing + sin(_time * 1.1) * 0.34, 0.05)
				IdleFlavor.HUG_NECKLACE:
					t_head = Vector3(0.12, -0.16 * facing, 0.09)
					t_arm_l = Vector3(-0.58, 0.38, 0.26)
					t_arm_r = Vector3(-0.54, -0.34, -0.22)
					necklace_glow = 0.78
				IdleFlavor.LOOK_DARKNESS:
					t_torso.x += 0.09
					t_head = Vector3(0.05, 0.12 * facing + sin(_time * 1.3) * 0.18, 0.06)
					t_arm_l = Vector3(-0.40, 0.22, 0.16)
					t_eye_open = 0.88
				IdleFlavor.GENTLE_SWAY:
					var sway := sin(_time * 1.55)
					t_torso.z += sway * 0.065
					t_head = Vector3(0.0, -0.22 * facing, -sway * 0.08)
					t_arm_l.z -= absf(sway) * 0.06
					t_arm_r.z += absf(sway) * 0.06
				_:
					t_head = Vector3(breath_wave * 0.02, -0.20 * facing, sin(_time * 1.4) * 0.04)

	# 5b. Awakening Opening Sequence pose choreography (overrides idle/sit cleanly)
	if not _awakening_phase.is_empty():
		_awakening_phase_time += dt
		match _awakening_phase:
			"sleep":
				blend_speed = 2.8
				t_yaw = 0.30
				t_root_y = -0.24 + breath_wave * 0.022
				t_torso = Vector3(0.26 + breath_wave * 0.032, 0.0, 0.06)
				t_head = Vector3(0.32 + breath_wave * 0.036, -0.06, 0.18)
				t_arm_l = Vector3(-0.62, 0.38, 0.26)
				t_arm_r = Vector3(-0.60, -0.38, -0.26)
				t_leg_l = Vector3(-1.08, 0.0, 0.14)
				t_leg_r = Vector3(-1.02, 0.0, -0.14)
				t_eye_open = 0.08
				t_brow_l = -0.18
				t_brow_r = 0.18
				mouth_mode = 0
				necklace_glow = 0.42
			"open_eyes":
				blend_speed = 2.4
				var ot := clampf(_awakening_phase_time / 1.9, 0.0, 1.0)
				# Smooth slow opening with a gentle natural flutter around halfway
				var flutter := 1.0 - 0.35 * exp(-pow((ot - 0.48) / 0.10, 2.0))
				t_yaw = lerpf(0.30, 0.38, ot)
				t_root_y = -0.22 + breath_wave * 0.018
				t_torso = Vector3(lerpf(0.24, 0.14, ot) + breath_wave * 0.025, 0.0, lerpf(0.06, 0.02, ot))
				t_head = Vector3(lerpf(0.30, 0.04, ot), lerpf(-0.06, 0.22, ot), lerpf(0.16, 0.04, ot))
				t_arm_l = Vector3(-0.62, 0.38, 0.26)
				t_arm_r = Vector3(-0.58, -0.36, -0.24)
				t_leg_l = Vector3(-1.06, 0.0, 0.14)
				t_leg_r = Vector3(-1.00, 0.0, -0.14)
				t_eye_open = lerpf(0.08, 0.96, pow(ot, 0.85)) * flutter
				t_brow_l = lerpf(-0.18, -0.24, ot)
				t_brow_r = lerpf(0.18, 0.24, ot)
				mouth_mode = 0
				necklace_glow = lerpf(0.45, 0.72, ot)
			"touch_necklace":
				blend_speed = 3.2
				t_yaw = 0.36
				t_root_y = -0.21 + breath_wave * 0.015
				t_torso = Vector3(0.16 + breath_wave * 0.022, 0.0, sin(_time * 1.1) * 0.025)
				t_head = Vector3(0.20, -0.08, 0.10)
				# Both hands rise tenderly to hold her broken golden necklace
				t_arm_l = Vector3(-0.68, 0.44, 0.32)
				t_arm_r = Vector3(-0.64, -0.42, -0.30)
				t_leg_l = Vector3(-1.04, 0.0, 0.14)
				t_leg_r = Vector3(-0.98, 0.0, -0.14)
				t_eye_open = 0.76
				t_brow_l = -0.04
				t_brow_r = 0.04
				mouth_mode = 2
				necklace_glow = 1.18 + 0.28 * sin(_time * 3.6)
			"stand_up":
				blend_speed = 2.8
				t_yaw = 0.72
				t_root_y = sin(_time * 2.2) * 0.024 + breath_wave * 0.014
				t_torso = Vector3(breath_wave * 0.02, 0.0, 0.0)
				t_head = Vector3(-0.04, -0.16, 0.02)
				t_arm_l = Vector3(0.02, 0.0, -0.06)
				t_arm_r = Vector3(-0.02, 0.0, 0.06)
				t_leg_l = Vector3.ZERO
				t_leg_r = Vector3.ZERO
				t_eye_open = 1.0
				t_brow_l = -0.22
				t_brow_r = 0.22
				mouth_mode = 0
				necklace_glow = 0.52
			"ending_approach":
				blend_speed = 5.5
				var stride := sin(_time * 4.4)
				var step_bob := absf(cos(_time * 4.4)) * 0.022
				t_yaw = 0.78 * facing
				t_root_y = step_bob + breath_wave * 0.012
				t_torso = Vector3(0.08, stride * 0.04, sin(_time * 4.4) * 0.018)
				t_head = Vector3(0.14, -0.16 * facing, 0.04)
				t_arm_l = Vector3(stride * 0.20, 0.0, -0.06)
				t_arm_r = Vector3(-stride * 0.20, 0.0, 0.06)
				t_leg_l = Vector3(-stride * 0.24, 0.0, 0.0)
				t_leg_r = Vector3(stride * 0.24, 0.0, 0.0)
				t_eye_open = 0.96
				t_brow_l = -0.12
				t_brow_r = 0.12
				mouth_mode = 0
				necklace_glow = 0.42
			"ending_tears":
				blend_speed = 3.2
				var tremble := sin(_time * 5.2) * 0.010
				t_yaw = 0.26 * facing
				t_root_y = -0.04 + breath_wave * 0.018 + tremble
				t_torso = Vector3(0.12 + breath_wave * 0.025, 0.0, sin(_time * 1.1) * 0.02)
				t_head = Vector3(0.16 + tremble, -0.10 * facing, 0.08)
				t_arm_l = Vector3(-0.36, 0.22, 0.14)
				t_arm_r = Vector3(-0.32, -0.20, -0.12)
				t_leg_l = Vector3.ZERO
				t_leg_r = Vector3.ZERO
				t_eye_open = 0.86
				t_brow_l = 0.06
				t_brow_r = -0.06
				mouth_mode = 2
				necklace_glow = 0.65
			"ending_hold_necklace":
				blend_speed = 3.4
				var sob_breath := sin(_time * 4.2) * 0.012
				t_yaw = 0.24 * facing
				t_root_y = -0.03 + breath_wave * 0.016 + sob_breath
				t_torso = Vector3(0.12 + breath_wave * 0.024, 0.0, sin(_time * 1.0) * 0.025)
				t_head = Vector3(0.18, -0.08 * facing, 0.10)
				# Both hands press mother's broken golden necklace tenderly against her chest
				t_arm_l = Vector3(-0.72, 0.48, 0.34)
				t_arm_r = Vector3(-0.70, -0.46, -0.32)
				t_leg_l = Vector3.ZERO
				t_leg_r = Vector3.ZERO
				t_eye_open = 0.74
				t_brow_l = 0.05
				t_brow_r = -0.05
				mouth_mode = 2
				necklace_glow = 1.25 + 0.30 * sin(_time * 3.0)
			"ending_necklace_glow":
				blend_speed = 3.2
				t_yaw = 0.28 * facing
				t_root_y = 0.02 + breath_wave * 0.016
				t_torso = Vector3(0.04 + breath_wave * 0.02, 0.0, 0.0)
				t_head = Vector3(-0.04, -0.10 * facing, 0.04)
				t_arm_l = Vector3(-0.68, 0.46, 0.32)
				t_arm_r = Vector3(-0.66, -0.44, -0.30)
				t_leg_l = Vector3.ZERO
				t_leg_r = Vector3.ZERO
				t_eye_open = 1.04
				t_brow_l = -0.26
				t_brow_r = 0.26
				mouth_mode = 1
				necklace_glow = 2.85 + 0.55 * sin(_time * 4.2)
			"ending_look_back":
				blend_speed = 2.6
				t_yaw = -0.68
				t_root_y = sin(_time * 2.0) * 0.020 + breath_wave * 0.014
				t_torso = Vector3(0.04 + breath_wave * 0.02, -0.14, 0.0)
				t_head = Vector3(-0.02, -0.26, 0.05)
				t_arm_l = Vector3(-0.56, 0.36, 0.24)
				t_arm_r = Vector3(0.04, 0.0, 0.08)
				t_leg_l = Vector3.ZERO
				t_leg_r = Vector3.ZERO
				t_eye_open = 0.94
				t_brow_l = -0.16
				t_brow_r = 0.16
				mouth_mode = 0
				necklace_glow = 1.75 + 0.35 * sin(_time * 3.0)

	# 6. Looking toward nearby sounds / events (additive smooth head & eye turn)
	var eye_gaze_target_x := 0.0
	var eye_gaze_target_y := 0.0
	if look_interest > 0.05 and current_state != AnimState.SLEEP and current_state != AnimState.DISAPPEAR_LIGHT:
		var look_yaw := clampf(atan2(look_offset.x, maxf(1.2, absf(look_offset.x) * 0.5 + 2.0)) * 0.55, -0.45, 0.45)
		var look_pitch := clampf(-look_offset.y * 0.06, -0.24, 0.24)
		t_head.y = lerpf(t_head.y, look_yaw * facing, look_interest * 0.72)
		t_head.x = lerpf(t_head.x, look_pitch, look_interest * 0.65)
		t_head.z += clampf(look_offset.x * 0.02, -0.10, 0.10) * look_interest
		eye_gaze_target_x = clampf(look_offset.x * 0.004 * facing, -0.016, 0.016) * look_interest
		eye_gaze_target_y = clampf(look_offset.y * 0.003, -0.010, 0.010) * look_interest

	# 7. Natural body lean from acceleration, deceleration, and direction change (spring-damped)
	var target_lean_z := clampf((-vel.x * 0.016 - _smooth_accel_x * 0.0045) * facing, -0.26, 0.26)
	var target_lean_x := clampf((absf(vel.x) * 0.012 + maxf(0.0, _smooth_accel_x * facing) * 0.0032), -0.16, 0.22)
	if not on_floor:
		target_lean_x *= 0.55
	var lz_f := (target_lean_z - _lean_z) * 42.0 - _lean_z_vel * 8.5
	_lean_z_vel += lz_f * dt
	_lean_z += _lean_z_vel * dt
	var lx_f := (target_lean_x - _lean_x) * 38.0 - _lean_x_vel * 8.0
	_lean_x_vel += lx_f * dt
	_lean_x += _lean_x_vel * dt

	if current_state in [AnimState.WALK, AnimState.RUN, AnimState.IDLE, AnimState.JUMP, AnimState.FALL, AnimState.FLOAT_GLIDE]:
		t_torso.z += _lean_z
		t_torso.x += _lean_x

	# 8. Squash & stretch spring recovery
	var sy_f := (1.0 - _squash_y) * 115.0 - _squash_y_vel * 12.5
	_squash_y_vel += sy_f * dt
	_squash_y += _squash_y_vel * dt
	var sxz_f := (1.0 - _squash_xz) * 115.0 - _squash_xz_vel * 12.5
	_squash_xz_vel += sxz_f * dt
	_squash_xz += _squash_xz_vel * dt

	# 9. Smooth exponential blending of all pose channels
	var k := 1.0 - exp(-blend_speed * dt)
	rotation.y = lerp_angle(rotation.y, t_yaw, 1.0 - exp(-11.0 * dt))
	_cur_root_y = lerpf(_cur_root_y, t_root_y, k)
	# 9b. Spiritual Combat Pose Blending (graceful, flowing anticipation/follow-through)
	var combat_action: String = str(ctx.get("combat_action", ""))
	var combat_t: float = float(ctx.get("combat_progress", 0.0))
	var ult_ready: bool = bool(ctx.get("ultimate_ready", false))
	var is_dashing_v: bool = bool(ctx.get("is_dashing", false))

	if combat_action == "orb":
		var raise := sin(clampf(combat_t, 0.0, 1.0) * PI)
		t_arm_r = Vector3(-1.35 * raise, 0.0, -0.35 * raise)
		t_torso.y += 0.22 * raise
	elif combat_action == "blade_1":
		var sw := sin(clampf(combat_t, 0.0, 1.0) * PI)
		t_arm_r = Vector3(-1.15 * sw, 0.0, lerpf(-0.95, 1.25, combat_t))
		t_arm_l = Vector3(-0.35 * sw, 0.0, -0.45 * sw)
		t_torso.y += lerpf(-0.42, 0.58, combat_t)
	elif combat_action == "blade_2":
		var sw2 := sin(clampf(combat_t, 0.0, 1.0) * PI)
		t_arm_r = Vector3(lerpf(0.75, -1.85, combat_t), 0.0, 0.45 * sw2)
		t_torso.x -= 0.16 * sw2
		t_torso.y += lerpf(0.35, -0.45, combat_t)
	elif combat_action == "blade_3":
		# Spinning attack — hair & dress naturally follow rotation via spring physics
		var spin := combat_t * TAU
		t_torso.y += spin
		t_arm_r = Vector3(-1.25, 0.0, 0.85)
		t_arm_l = Vector3(-1.05, 0.0, -0.85)
	elif combat_action == "explosion_charge":
		# Lumi closes eyes and brings both hands to her glowing heart
		t_eye_open = 0.08
		t_arm_l = Vector3(-0.95, 0.35, 0.55)
		t_arm_r = Vector3(-0.95, -0.35, -0.55)
		t_head.x = 0.14
	elif combat_action == "explosion_release":
		var rel := sin(clampf(combat_t, 0.0, 1.0) * PI)
		t_arm_l = Vector3(-1.35 * rel, 0.0, -1.05 * rel)
		t_arm_r = Vector3(-1.35 * rel, 0.0, 1.05 * rel)
		t_torso.x -= 0.18 * rel
	elif combat_action == "ultimate":
		# Mother's Embrace: serene closed eyes, gentle levitation & arms open to receive light
		t_eye_open = 0.06
		t_arm_l = Vector3(-0.85, 0.2, -0.65)
		t_arm_r = Vector3(-0.85, -0.2, 0.65)
		t_head.x = -0.10
		necklace_glow = maxf(necklace_glow, 4.8)
	elif combat_action == "memory_vision_cast":
		# Section 10: Lumi briefly closes her eyes and releases a soft golden-silver wave
		t_eye_open = 0.05
		t_arm_l = Vector3(-0.78, 0.26, 0.42)
		t_arm_r = Vector3(-0.78, -0.26, -0.42)
		t_head.x = 0.09
		necklace_glow = maxf(necklace_glow, 3.6)

	if ult_ready:
		necklace_glow = maxf(necklace_glow, 3.2 + sin(_time * 4.5) * 0.85)

	# Section 25: Brief frozen anger pose & fearful looking-at-hands pose
	if _dark_frozen_pose:
		var tremor := sin(_time * 32.0) * 0.025 * _darkness_intensity
		t_torso = Vector3(0.06, 0.0, tremor)
		t_head = Vector3(0.08, -0.06 * facing, tremor * 0.8)
		t_arm_l = Vector3(-0.22, 0.14, -0.34)
		t_arm_r = Vector3(-0.22, -0.14, 0.34)
		t_brow_l = -0.52
		t_brow_r = 0.52
		t_eye_open = 1.06
		mouth_mode = 2
	elif _fearful_hands_pose:
		# Lumi lifts both small hands before her chest and looks down at them with fear
		var shiv := sin(_time * 16.0) * 0.018
		t_torso = Vector3(0.10, 0.0, shiv)
		t_head = Vector3(0.32, -0.08 * facing, 0.06)
		t_arm_l = Vector3(-0.92, 0.36, 0.24)
		t_arm_r = Vector3(-0.92, -0.36, -0.24)
		t_brow_l = 0.32
		t_brow_r = -0.32
		t_eye_open = 1.08
		mouth_mode = 2
		eye_gaze_target_y = -0.025

	_cur_torso_rot = _cur_torso_rot.lerp(t_torso, k)
	_cur_head_rot = _cur_head_rot.lerp(t_head, k)
	_cur_arm_l_rot = _cur_arm_l_rot.lerp(t_arm_l, k)
	_cur_arm_r_rot = _cur_arm_r_rot.lerp(t_arm_r, k)
	_cur_leg_l_rot = _cur_leg_l_rot.lerp(t_leg_l, k)
	_cur_leg_r_rot = _cur_leg_r_rot.lerp(t_leg_r, k)
	_cur_brow_l = lerpf(_cur_brow_l, t_brow_l, k)
	_cur_brow_r = lerpf(_cur_brow_r, t_brow_r, k)
	_cur_eye_gaze_x = lerpf(_cur_eye_gaze_x, eye_gaze_target_x, 1.0 - exp(-10.0 * dt))
	_cur_eye_gaze_y = lerpf(_cur_eye_gaze_y, eye_gaze_target_y, 1.0 - exp(-10.0 * dt))

	# Apply root transform (position + squash/stretch + breathing volume)
	_model_root.position.y = _cur_root_y
	_model_root.scale = Vector3(
		clampf(_squash_xz * (1.0 + breath_wave * breath_amp * 0.45), 0.72, 1.32),
		clampf(_squash_y * (1.0 + breath_wave * breath_amp), 0.68, 1.32),
		clampf(_squash_xz * (1.0 + breath_wave * breath_amp * 0.45), 0.72, 1.32)
	)
	if is_dashing_v:
		_model_root.scale.x *= 1.14
		_model_root.scale.y *= 0.90

	if _torso_pivot != null:
		_torso_pivot.rotation = _cur_torso_rot
	if _head_pivot != null:
		_head_pivot.rotation = _cur_head_rot
	if _arm_left != null:
		_arm_left.rotation = _cur_arm_l_rot
	if _arm_right != null:
		_arm_right.rotation = _cur_arm_r_rot

	# 10. Uneven terrain / slope foot adaptation
	var adapt_active := on_floor and current_state in [AnimState.IDLE, AnimState.WALK, AnimState.RUN, AnimState.LAND_SOFT, AnimState.LAND_HEAVY, AnimState.LOSE_BALANCE, AnimState.LOOK_DARKNESS, AnimState.HUG_NECKLACE]
	var target_fl_y := clampf(foot_l_off, -0.12, 0.12) if adapt_active else 0.0
	var target_fr_y := clampf(foot_r_off, -0.12, 0.12) if adapt_active else 0.0
	var target_slope := clampf(slope_angle, -0.45, 0.45) if adapt_active else 0.0
	_cur_foot_l_y = lerpf(_cur_foot_l_y, target_fl_y, 1.0 - exp(-14.0 * dt))
	_cur_foot_r_y = lerpf(_cur_foot_r_y, target_fr_y, 1.0 - exp(-14.0 * dt))
	_cur_slope_pitch = lerpf(_cur_slope_pitch, target_slope, 1.0 - exp(-12.0 * dt))

	if _leg_left != null:
		_leg_left.rotation = _cur_leg_l_rot
		_leg_left.position.y = _leg_left_base_y + _cur_foot_l_y
	if _leg_right != null:
		_leg_right.rotation = _cur_leg_r_rot
		_leg_right.position.y = _leg_right_base_y + _cur_foot_r_y
	if _foot_left != null:
		_foot_left.rotation = _foot_left_base_rot + Vector3(_cur_slope_pitch * facing, 0.0, 0.0)
	if _foot_right != null:
		_foot_right.rotation = _foot_right_base_rot + Vector3(_cur_slope_pitch * facing, 0.0, 0.0)

	# 11. Independent Spring-Damper Secondary Motion on Hair Strands
	_update_hair_springs(dt, vel, facing, on_floor, is_gliding, updraft_strength)

	# 12. Independent Spring-Damper Secondary Motion + Falling Expansion on Moonlit Silk Dress
	_update_dress_springs(dt, vel, facing, on_floor, is_gliding, updraft_strength)

	# 13. Ethereal Glass Wings (hidden unless double jumping or gliding; dissolve into luminous dust on landing)
	_update_ethereal_wings(dt, vel, facing, on_floor, is_gliding, double_jump_timer, updraft_strength, on_vine, is_wall_sliding)

	# 14. Heartbeat & Broken Golden Necklace Glow
	if _heart_mesh != null and _heart_mat != null:
		var hr := 2.4 if current_state == AnimState.SLEEP else (5.8 if (current_state == AnimState.RUN or current_state == AnimState.RECOVER_DAMAGE) else 4.0)
		var pulse := 0.5 + 0.5 * sin(_time * hr)
		var beat := pow(pulse, 2.4)
		_heart_mesh.scale = Vector3.ONE * (0.93 + 0.15 * beat)
		_heart_mat.emission = Color(0.45, 0.96, 1.0).lerp(Color(0.68, 0.16, 0.44), _darkness_intensity)
		_heart_mat.emission_energy_multiplier = (1.10 if current_state == AnimState.SLEEP else 1.45) + 0.65 * beat + _darkness_intensity * 0.9
	if _necklace_mat != null:
		_necklace_mat.emission_energy_multiplier = lerpf(_necklace_mat.emission_energy_multiplier, necklace_glow, 1.0 - exp(-6.0 * dt))

	# 15. Natural Irregular Blinking + Eye Gaze + Eyebrows + Mouth
	_update_face(dt, t_eye_open, mouth_mode)

	# 16. Light Dissolve Shader Sync, Golden Spiritual Aura Breathing & Soft Invulnerability Shimmer
	if respawn_phase == 0:
		_dissolve_val = move_toward(_dissolve_val, 0.0, dt * 3.5)
	var invuln_shimmer := 0.0
	if hurt_timer > 0.0 and respawn_phase == 0:
		var shimmer_fade := clampf(hurt_timer / 1.45, 0.0, 1.0)
		invuln_shimmer = (0.5 + 0.5 * sin(_time * 16.0)) * shimmer_fade

	_update_golden_spiritual_aura(dt, vel, on_floor, is_gliding, respawn_phase, invuln_shimmer)

	# Hide non-shader face/heart meshes cleanly once body is fully dissolved into particles
	var details_visible := _dissolve_val < 0.86
	if _eye_left != null:
		_eye_left.visible = details_visible
	if _eye_right != null:
		_eye_right.visible = details_visible
	if _eyebrow_left != null:
		_eyebrow_left.visible = details_visible
	if _eyebrow_right != null:
		_eyebrow_right.visible = details_visible
	if _heart_mesh != null:
		_heart_mesh.visible = details_visible
	if _necklace_mesh != null:
		_necklace_mesh.visible = details_visible
	if not details_visible:
		if _mouth_smile != null:
			_mouth_smile.visible = false
		if _mouth_open != null:
			_mouth_open.visible = false
		if _mouth_worry != null:
			_mouth_worry.visible = false

	# 17. Update Glowing Tears -> Floating Spiritual Particles
	_update_active_tears(dt)


func _update_golden_spiritual_aura(
	dt: float,
	vel: Vector3,
	on_floor: bool,
	is_gliding: bool,
	respawn_phase: int,
	invuln_shimmer: float
) -> void:
	# Organic non-periodic breathing combining dual harmonics + coherent ForestWind noise
	var breath_wave := sin(_time * 1.42) * 0.56 + sin(_time * 2.34 + 1.15) * 0.28
	var breath_noise := (ForestWind.value_noise1d(_time * 0.72 + 4.3) - 0.5) * 0.36
	_aura_burst_pulse = maxf(0.0, _aura_burst_pulse - dt * 2.2)
	_aura_breath = clampf(1.0 + (breath_wave + breath_noise) * 0.16 + _aura_burst_pulse * 0.32, 0.78, 1.65)

	var active_fade := clampf(1.0 - _dissolve_val * 1.15, 0.0, 1.0)
	var glide_boost := 0.16 if is_gliding else 0.0
	var dk := _darkness_intensity
	var dark_violet := Color(0.369, 0.176, 0.549) # #5E2D8C
	var deep_violet := Color(0.176, 0.071, 0.302) # #2D124D

	# Sync dissolve, organic golden rim breathing, and Section 25 dark-violet foreshadowing
	var base_skin_rims := [0.36, 0.42, 0.40, 0.44]
	var base_skin_cyan := [0.12, 0.22, 0.18, 0.10]
	var base_skin_gold := [0.44, 0.62, 0.56, 0.72]
	var base_skin_gold_cols := [
		Color(1.00, 0.91, 0.62),
		Color(1.00, 0.90, 0.58),
		Color(1.00, 0.91, 0.60),
		Color(1.00, 0.92, 0.64),
	]
	for idx in range(_skin_mats.size()):
		var sm: ShaderMaterial = _skin_mats[idx]
		var r_base: float = base_skin_rims[idx] if idx < base_skin_rims.size() else 0.42
		var c_base: float = base_skin_cyan[idx] if idx < base_skin_cyan.size() else 0.16
		var g_base: float = base_skin_gold[idx] if idx < base_skin_gold.size() else 0.56
		var g_col: Color = base_skin_gold_cols[idx] if idx < base_skin_gold_cols.size() else Color(1.0, 0.91, 0.60)
		sm.set_shader_parameter("dissolve_progress", _dissolve_val)
		sm.set_shader_parameter("rim_strength", r_base + invuln_shimmer * 0.65)
		sm.set_shader_parameter("cyan_glow_strength", c_base + invuln_shimmer * 0.38)
		sm.set_shader_parameter("gold_rim_strength", g_base + glide_boost + _aura_burst_pulse * 0.28 + dk * 0.45)
		sm.set_shader_parameter("gold_rim_color", g_col.lerp(dark_violet, dk))
		sm.set_shader_parameter("cyan_subsurface", Color(0.45, 0.90, 0.98).lerp(deep_violet, dk))
		sm.set_shader_parameter("aura_breath", _aura_breath)

	var base_dress_rims := [0.44, 0.34, 0.40]
	var base_dress_gold := [0.62, 0.48, 0.54]
	for idx in range(_dress_mats.size()):
		var dm: ShaderMaterial = _dress_mats[idx]
		var dr_base: float = base_dress_rims[idx] if idx < base_dress_rims.size() else 0.40
		var dg_base: float = base_dress_gold[idx] if idx < base_dress_gold.size() else 0.54
		dm.set_shader_parameter("dissolve_progress", _dissolve_val)
		dm.set_shader_parameter("rim_strength", dr_base + invuln_shimmer * 0.60)
		dm.set_shader_parameter("gold_rim_strength", dg_base + glide_boost + _aura_burst_pulse * 0.30 + dk * 0.35)
		dm.set_shader_parameter("gold_rim_color", Color(1.000, 0.900, 0.560).lerp(dark_violet, dk))
		dm.set_shader_parameter("darkness_hem", dk)
		dm.set_shader_parameter("aura_breath", _aura_breath)

	# Section 25: Faint crimson reflection in Lumi's glossy obsidian eyes
	if _eye_mat != null:
		if dk > 0.02:
			_eye_mat.emission_enabled = true
			_eye_mat.emission = Color(0.76, 0.08, 0.14)
			_eye_mat.emission_energy_multiplier = 0.68 * dk
		else:
			_eye_mat.emission_enabled = false
			_eye_mat.emission_energy_multiplier = 0.0
	if _catch_mat != null:
		_catch_mat.albedo_color = Color(0.99, 1.0, 1.0).lerp(Color(1.0, 0.36, 0.42), dk * 0.82)

	# Position champagne bloom halo strictly behind Lumi's silhouette in world -Z
	# (inverse-rotated by -rotation.y so it stays behind her regardless of facing direction)
	var center_y := 0.58 + _cur_root_y * 0.65
	var back_inner := Vector3(0.0, 0.0, -0.26).rotated(Vector3.UP, -rotation.y)
	var back_outer := Vector3(0.0, 0.0, -0.34).rotated(Vector3.UP, -rotation.y)
	var halo_scale_pulse := 1.0 + (_aura_breath - 1.0) * 0.28 + _aura_burst_pulse * 0.22 + dk * 0.22
	if _aura_halo_inner != null and _aura_halo_inner_mat != null:
		_aura_halo_inner.position = Vector3(back_inner.x, center_y, back_inner.z)
		_aura_halo_inner.scale = Vector3.ONE * (1.18 * halo_scale_pulse)
		_aura_halo_inner_mat.set_shader_parameter("intensity", (0.14 + glide_boost * 0.16 + _aura_burst_pulse * 0.12 + dk * 0.18) * _aura_breath * active_fade)
		_aura_halo_inner_mat.set_shader_parameter("accent_tint", dark_violet if dk > 0.01 else Color(1.0, 0.86, 0.50))
		_aura_halo_inner_mat.set_shader_parameter("accent_mix", dk)
		_aura_halo_inner.visible = active_fade > 0.02
	if _aura_halo_outer != null and _aura_halo_outer_mat != null:
		_aura_halo_outer.position = Vector3(back_outer.x, center_y, back_outer.z)
		_aura_halo_outer.scale = Vector3.ONE * (2.65 * halo_scale_pulse)
		_aura_halo_outer_mat.set_shader_parameter("intensity", (0.21 + glide_boost * 0.16 + _aura_burst_pulse * 0.13 + dk * 0.18) * _aura_breath * active_fade)
		_aura_halo_outer_mat.set_shader_parameter("accent_tint", deep_violet if dk > 0.01 else Color(1.0, 0.84, 0.44))
		_aura_halo_outer_mat.set_shader_parameter("accent_mix", dk)
		_aura_halo_outer.visible = active_fade > 0.02

	# Delicate golden spiritual particles permanently surrounding Lumi (swap to dark floating ash during Section 25)
	if _aura_spirit_particles != null:
		_aura_spirit_particles.emitting = (respawn_phase == 0 and active_fade > 0.2 and dk < 0.15)
	if _hem_particles != null:
		_hem_particles.emitting = (respawn_phase == 0 and active_fade > 0.2 and dk < 0.15)
	if _dark_ash_particles != null:
		_dark_ash_particles.emitting = (respawn_phase == 0 and active_fade > 0.2 and dk >= 0.15)

	# Orbiting floating luminous dust fragments & subtle glass-like crystal shards
	if _aura_dust_mm != null and _aura_dust_inst != null:
		_aura_dust_inst.visible = active_fade > 0.04
		if _aura_dust_inst.visible:
			var speed_drag := Vector3(-vel.x * 0.035, -vel.y * 0.025, 0.0).rotated(Vector3.UP, -rotation.y)
			var burst_expand := 1.0 + _aura_burst_pulse * 0.36
			for i in range(mini(AURA_DUST_COUNT, _aura_dust_data.size())):
				var d: Dictionary = _aura_dust_data[i]
				var ang: float = float(d["angle"]) + _time * float(d["orbit_speed"])
				var rad: float = float(d["radius"]) * burst_expand * (0.94 + 0.06 * _aura_breath)
				var py: float = float(d["base_y"]) + _cur_root_y * 0.5 + sin(_time * float(d["bob_speed"]) + float(d["phase"])) * float(d["bob_amp"])
				var px: float = cos(ang) * rad
				var pz: float = sin(ang) * rad * 0.65
				var pos := Vector3(px, py, pz) + speed_drag * (0.55 + float(i % 4) * 0.15)
				var twinkle := 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * float(d["twinkle_speed"]) + float(d["phase"])))
				var sz: float = float(d["size"]) * (0.72 + 0.42 * twinkle) * active_fade
				var is_glass: bool = bool(d["is_glass"])
				var spin := _time * (2.6 if is_glass else 1.1) + float(d["phase"])
				var basis := Basis.from_euler(Vector3(spin * 0.7, spin, spin * 0.4)).scaled(
					Vector3(sz * (0.65 if is_glass else 1.0), sz * (1.35 if is_glass else 1.0), sz * (0.65 if is_glass else 1.0))
				)
				_aura_dust_mm.set_instance_transform(i, Transform3D(basis, pos))
				if is_glass:
					var gc := Color(1.00, 0.985, 0.90).lerp(Color(0.38, 0.16, 0.56), dk)
					_aura_dust_mm.set_instance_color(i, Color(gc.r, gc.g, gc.b, clampf((0.42 + 0.54 * twinkle) * active_fade, 0.0, 0.96)))
				else:
					var dc := Color(1.00, 0.90, 0.56).lerp(Color(0.18, 0.07, 0.30), dk)
					_aura_dust_mm.set_instance_color(i, Color(dc.r, dc.g, dc.b, clampf((0.36 + 0.56 * twinkle) * active_fade, 0.0, 0.92)))

	# Slowly fading golden trail during movement
	if _aura_move_trail != null:
		var moving_enough := vel.length() > 0.55 and respawn_phase == 0 and active_fade > 0.2 and dk < 0.15
		_aura_move_trail.emitting = moving_enough

	# Short graceful golden particle trail on jump
	if _aura_jump_trail_timer > 0.0:
		_aura_jump_trail_timer = maxf(0.0, _aura_jump_trail_timer - dt)
		if on_floor and vel.y <= 0.1:
			_aura_jump_trail_timer = 0.0
	if _aura_jump_trail != null:
		_aura_jump_trail.emitting = (_aura_jump_trail_timer > 0.0 and respawn_phase == 0 and dk < 0.15)


func _resolve_state(
	speed_x: float,
	vel_y: float,
	on_floor: bool,
	is_gliding: bool,
	is_resting: bool,
	is_hurt: bool,
	hurt_timer: float,
	updraft_strength: float,
	idle_time: float,
	sit_threshold: float,
	jump_anticipation: float,
	double_jump_timer: float,
	land_timer: float,
	land_heavy: bool,
	balance_edge_dir: float,
	near_darkness: bool,
	respawn_phase: int,
	is_crouching: bool,
	low_health: bool,
	_dt: float
) -> int:
	if respawn_phase == 1:
		return AnimState.DISAPPEAR_LIGHT
	if respawn_phase == 2:
		return AnimState.REASSEMBLE_RESPAWN
	if is_hurt or hurt_timer > 0.35:
		return AnimState.RECOVER_DAMAGE
	if not on_floor:
		if is_gliding or updraft_strength > 0.45:
			return AnimState.FLOAT_GLIDE
		if double_jump_timer > 0.0:
			return AnimState.DOUBLE_JUMP
		if vel_y > 0.8:
			return AnimState.JUMP
		return AnimState.FALL

	# On floor states
	if jump_anticipation > 0.0 or is_crouching:
		return AnimState.JUMP_ANTICIPATION
	if land_timer > 0.0:
		return AnimState.LAND_HEAVY if land_heavy else AnimState.LAND_SOFT
	if speed_x >= 2.85:
		return AnimState.RUN
	if speed_x >= 0.20:
		return AnimState.WALK
	if absf(balance_edge_dir) > 0.5:
		return AnimState.LOSE_BALANCE

	# Resting or extended idle (6–10 seconds) -> Sit holding necklace, occasional quiet crying, then Sleep
	if is_resting or idle_time >= sit_threshold:
		var seated_dur := idle_time - sit_threshold if not is_resting else idle_time
		if seated_dur >= 16.0 or (is_resting and seated_dur >= 11.0):
			return AnimState.SLEEP
		if _sit_crying_timer > 0.0:
			return AnimState.CRY_QUIET
		return AnimState.SIT_HUG_KNEES

	if low_health and idle_time > 2.2 and _sit_crying_timer > 0.0:
		return AnimState.CRY_QUIET
	if near_darkness and idle_time > 1.2 and _idle_flavor == IdleFlavor.LOOK_DARKNESS:
		return AnimState.LOOK_DARKNESS
	if _idle_flavor == IdleFlavor.HUG_NECKLACE and idle_time > 1.5:
		return AnimState.HUG_NECKLACE
	return AnimState.IDLE


func _update_idle_and_emotion_timers(
	dt: float,
	on_floor: bool,
	speed_x: float,
	idle_time: float,
	sit_threshold: float,
	is_resting: bool,
	near_darkness: bool,
	low_health: bool
) -> void:
	if not on_floor or speed_x > 0.25:
		_sit_crying_timer = 0.0
		_sit_tear_cooldown = randf_range(2.6, 5.2)
		return

	# Randomized standing idle micro-behaviors (avoids robotic loops)
	_idle_flavor_timer -= dt
	if _idle_flavor_timer <= 0.0:
		_idle_flavor_timer = randf_range(2.2, 4.1)
		var pool: Array[int] = [
			IdleFlavor.BREATHE,
			IdleFlavor.CURIOUS_TILT,
			IdleFlavor.LOOK_AROUND,
			IdleFlavor.HUG_NECKLACE,
			IdleFlavor.GENTLE_SWAY,
		]
		if near_darkness:
			pool.append(IdleFlavor.LOOK_DARKNESS)
			pool.append(IdleFlavor.LOOK_DARKNESS)
		var pick: int = pool[randi() % pool.size()]
		if pick == _idle_flavor:
			pick = pool[(randi() + 1) % pool.size()]
		_idle_flavor = pick

	# Quiet crying & glowing tear cadence when sitting / resting / low health
	var seated := is_resting or idle_time >= sit_threshold
	if seated or (low_health and idle_time > 2.0):
		if _sit_crying_timer > 0.0:
			_sit_crying_timer = maxf(0.0, _sit_crying_timer - dt)
		else:
			_sit_emotion_timer -= dt
			if _sit_emotion_timer <= 0.0:
				_sit_emotion_timer = randf_range(5.5, 9.5)
				if current_state != AnimState.SLEEP:
					_sit_crying_timer = randf_range(2.4, 3.8)

		if current_state == AnimState.SIT_HUG_KNEES or current_state == AnimState.CRY_QUIET:
			_sit_tear_cooldown -= dt
			if _sit_tear_cooldown <= 0.0:
				spawn_glowing_tear()
				_sit_tear_cooldown = randf_range(3.8, 7.2)


func _update_hair_springs(
	dt: float,
	vel: Vector3,
	facing: float,
	on_floor: bool,
	is_gliding: bool,
	updraft_strength: float
) -> void:
	# Ambient forest breeze with multi-octave gusts (gently enhanced during Awakening close-up)
	var awakening_wind := 1.0 if not _awakening_phase.is_empty() else 0.0
	var gust := sin(_time * 1.15) * (0.08 + awakening_wind * 0.09) + sin(_time * 2.85 + 0.7) * (0.045 + awakening_wind * 0.04) + awakening_wind * 0.12
	var updraft_lift := clampf(updraft_strength * 0.18, 0.0, 0.45)

	# Velocity drag + acceleration inertia (when Lumi stops running, -accel_x throws hair forward briefly!)
	var vel_drag := clampf(absf(vel.x) * 0.062, 0.0, 0.56)
	var inertia_x := clampf(-_smooth_accel_x * facing * 0.016, -0.45, 0.45)
	var fall_lift := clampf(-vel.y * 0.042, -0.32, 0.58) if not on_floor else 0.0
	var gravity_droop := 0.06 if on_floor else -0.04
	var flutter_amp := 0.15 if (is_gliding or updraft_strength > 0.2) else (0.085 if awakening_wind > 0.5 else 0.055)

	for i in range(_hair_strands.size()):
		var sp: Node3D = _hair_strands[i]
		var base_r: Vector3 = _strand_base_rot[i]
		var k_stiff: float = _strand_stiffness[i]
		var c_damp: float = _strand_damping[i]
		var phase := _time * (4.1 + float(i % 3) * 0.55) + float(i) * 1.17

		var target_x := clampf(
			vel_drag + inertia_x + fall_lift + updraft_lift + gravity_droop + gust + sin(phase) * flutter_amp,
			-0.68,
			0.88
		)
		var target_z := clampf(
			cos(phase * 0.82) * (flutter_amp * 0.85) + gust * 0.75 + clampf(-vel.x * 0.018, -0.22, 0.22),
			-0.42,
			0.42
		)

		var fx := (target_x - _strand_sway_x[i]) * k_stiff - _strand_vel_x[i] * c_damp
		_strand_vel_x[i] += fx * dt
		_strand_sway_x[i] += _strand_vel_x[i] * dt

		var fz := (target_z - _strand_sway_z[i]) * (k_stiff * 0.88) - _strand_vel_z[i] * (c_damp * 0.92)
		_strand_vel_z[i] += fz * dt
		_strand_sway_z[i] += _strand_vel_z[i] * dt

		sp.rotation.x = base_r.x + _strand_sway_x[i]
		sp.rotation.z = base_r.z + _strand_sway_z[i]


func _update_dress_springs(
	dt: float,
	vel: Vector3,
	facing: float,
	on_floor: bool,
	is_gliding: bool,
	updraft_strength: float
) -> void:
	var gust := sin(_time * 1.3 + 0.4) * 0.06 + sin(_time * 3.1) * 0.03
	var target_pitch := clampf(
		absf(vel.x) * 0.038 + clampf(-_smooth_accel_x * facing * 0.008, -0.22, 0.22) + (0.18 if is_gliding else 0.0) + gust,
		-0.25,
		0.48
	)
	var target_roll := clampf(-vel.x * 0.014 * facing + sin(_time * 2.1) * 0.035, -0.24, 0.24)

	# Dress gently expands during falling, gliding, and updrafts
	var target_expand := 0.0
	if is_gliding or updraft_strength > 0.2:
		target_expand = 0.88
	elif not on_floor and vel.y < -0.5:
		target_expand = clampf(-vel.y / 9.5, 0.15, 0.95)
	elif current_state == AnimState.SIT_HUG_KNEES or current_state == AnimState.SLEEP:
		target_expand = 0.28

	var fp := (target_pitch - _dress_pitch) * 26.0 - _dress_pitch_vel * 4.8
	_dress_pitch_vel += fp * dt
	_dress_pitch += _dress_pitch_vel * dt

	var fr := (target_roll - _dress_roll) * 24.0 - _dress_roll_vel * 4.6
	_dress_roll_vel += fr * dt
	_dress_roll += _dress_roll_vel * dt

	var fe := (target_expand - _dress_expand) * 22.0 - _dress_expand_vel * 4.4
	_dress_expand_vel += fe * dt
	_dress_expand = clampf(_dress_expand + _dress_expand_vel * dt, 0.0, 1.15)

	if _dress_pivot != null:
		_dress_pivot.rotation.x = _dress_pitch
		_dress_pivot.rotation.z = _dress_roll
		var radial_scale := 1.0 + _dress_expand * 0.22
		_dress_pivot.scale = Vector3(radial_scale, 1.0 - _dress_expand * 0.05, radial_scale)

	var wind := 5.4 if (is_gliding or updraft_strength > 0.2) else (2.3 + absf(vel.x) * 0.28)
	var sway_amt := 0.062 if (is_gliding or _dress_expand > 0.35) else (0.034 + absf(vel.x) * 0.0028)
	var wind_dir := clampf(-vel.x * 0.11 * facing - _smooth_accel_x * 0.012 * facing, -1.2, 1.2)
	for dm in _dress_mats:
		dm.set_shader_parameter("wind_speed", wind)
		dm.set_shader_parameter("sway_amount", sway_amt)
		dm.set_shader_parameter("fall_expand", clampf(_dress_expand, 0.0, 1.0))
		dm.set_shader_parameter("wind_dir_x", wind_dir)


func _update_ethereal_wings(
	dt: float,
	vel: Vector3,
	facing: float,
	on_floor: bool,
	is_gliding: bool,
	double_jump_timer: float,
	updraft_strength: float,
	on_vine: bool,
	is_wall_sliding: bool
) -> void:
	if _wing_left == null or _wing_right == null:
		return

	if _cinematic_wings_timer > 0.0:
		_cinematic_wings_timer = maxf(0.0, _cinematic_wings_timer - dt)

	# 1. Conditional appearance: wings unfold during double jumps, gliding, or cinematic blossom unlock
	var wings_requested := (_cinematic_wings_timer > 0.0) or ((not on_floor) and (not on_vine) and (not is_wall_sliding) and (is_gliding or double_jump_timer > 0.0))
	if wings_requested:
		if _wing_phase != WingPhase.ACTIVE:
			_activate_wings(double_jump_timer > 0.0)
		else:
			if is_gliding:
				_wing_glide_grace = 0.26
			if double_jump_timer > 0.0:
				_wing_from_double_jump = true
	else:
		if _wing_phase == WingPhase.ACTIVE:
			if on_floor or on_vine or is_wall_sliding:
				_begin_wing_dissolve()
			elif not _wing_from_double_jump:
				_wing_glide_grace -= dt
				if _wing_glide_grace <= 0.0:
					_begin_wing_dissolve()

	# 2. Advance unfold spring or luminous-dust dissolve progression
	if _wing_phase == WingPhase.ACTIVE:
		var uf := (1.0 - _wing_unfold) * 72.0 - _wing_unfold_vel * 11.5
		_wing_unfold_vel += uf * dt
		_wing_unfold = clampf(_wing_unfold + _wing_unfold_vel * dt, 0.0, 1.06)
		_wing_dissolve = move_toward(_wing_dissolve, 0.0, dt * 5.0)
	elif _wing_phase == WingPhase.DISSOLVING:
		_wing_dissolve = move_toward(_wing_dissolve, 1.0, dt * 1.18)
		_wing_unfold = move_toward(_wing_unfold, 0.82, dt * 0.42)
		if _wing_dissolve >= 1.0:
			_wing_phase = WingPhase.HIDDEN
			_wing_unfold = 0.0
			_wing_unfold_vel = 0.0

	# 3. Completely hidden when grounded/idle/normal jumping
	if _wing_phase == WingPhase.HIDDEN:
		_wing_left.visible = false
		_wing_right.visible = false
		if _wing_trail_left != null:
			_wing_trail_left.emitting = false
		if _wing_trail_right != null:
			_wing_trail_right.emitting = false
		if _wing_dust_left != null:
			_wing_dust_left.emitting = false
		if _wing_dust_right != null:
			_wing_dust_right.emitting = false
		return

	_wing_left.visible = true
	_wing_right.visible = true

	# 4. Dynamic air resistance & vertical velocity response (spring-damped)
	var target_air_drag := 0.08
	if not on_floor:
		if is_gliding:
			target_air_drag = 0.68 + clampf(updraft_strength * 0.35, 0.0, 0.52)
		elif vel.y > 0.5:
			# Upward double-jump thrust bends tips slightly back/down against the air
			target_air_drag = clampf(-vel.y * 0.065, -0.68, 0.0)
		else:
			# Falling air rush lifts the gossamer membrane upward
			target_air_drag = clampf(-vel.y * 0.085, 0.0, 0.92) + clampf(updraft_strength * 0.28, 0.0, 0.45)

	var ad_f := (target_air_drag - _wing_air_drag) * 34.0 - _wing_air_drag_vel * 6.5
	_wing_air_drag_vel += ad_f * dt
	_wing_air_drag = clampf(_wing_air_drag + _wing_air_drag_vel * dt, -1.0, 1.2)

	# Gentle organic wingbeat & membrane oscillation
	var flap_freq := 10.5 if double_jump_timer > 0.0 else (6.2 if is_gliding else (4.2 if not on_floor else 2.2))
	_wing_flap_phase += dt * flap_freq
	var unfold_c := clampf(_wing_unfold, 0.0, 1.0)
	var flap_amp := (0.26 if double_jump_timer > 0.0 else (0.16 if is_gliding else (0.09 if not on_floor else 0.025))) * unfold_c
	var flap := sin(_wing_flap_phase) * flap_amp

	# Delicate, well-proportioned scale (never oversized) & graceful unfolding rotation
	var ws := lerpf(0.24, 0.96, unfold_c) * (1.0 + maxf(0.0, _wing_unfold - 1.0) * 0.35)
	var speed_sweep := clampf(absf(vel.x) * 0.025, 0.0, 0.22)
	var dihedral := clampf(_wing_air_drag * 0.22, -0.18, 0.28)

	_wing_left.scale = Vector3(ws, ws * lerpf(0.55, 1.0, unfold_c), ws)
	_wing_right.scale = Vector3(ws, ws * lerpf(0.55, 1.0, unfold_c), ws)
	_wing_left.rotation = Vector3(-0.08 + dihedral * 0.35, lerpf(1.15, 0.16, unfold_c) + speed_sweep - flap, -dihedral)
	_wing_right.rotation = Vector3(-0.08 + dihedral * 0.35, lerpf(-1.15, -0.16, unfold_c) - speed_sweep + flap, dihedral)

	# 5. Update ethereal glass shader uniforms
	_wing_shimmer_pulse = maxf(0.0, _wing_shimmer_pulse - dt * 1.9)
	if _wing_mat != null:
		var shimmer := (1.35 if is_gliding else 0.95) + _wing_shimmer_pulse + clampf(updraft_strength * 0.45, 0.0, 0.65)
		var flutter_amp := 0.055 if double_jump_timer > 0.0 else (0.042 if is_gliding else (0.028 + clampf(absf(vel.y) * 0.003, 0.0, 0.035)))
		var flutter_freq := 11.5 if double_jump_timer > 0.0 else (7.8 if is_gliding else 6.2)
		_wing_mat.set_shader_parameter("unfold_amount", unfold_c)
		_wing_mat.set_shader_parameter("shimmer_boost", shimmer)
		_wing_mat.set_shader_parameter("base_alpha", lerpf(0.14, 0.24, unfold_c))
		_wing_mat.set_shader_parameter("wing_dissolve", _wing_dissolve)
		_wing_mat.set_shader_parameter("dissolve_progress", _dissolve_val)
		_wing_mat.set_shader_parameter("air_drag", _wing_air_drag)
		_wing_mat.set_shader_parameter("airflow_x", clampf(vel.x * 0.14 * facing, -1.2, 1.2))
		_wing_mat.set_shader_parameter("flutter_amp", flutter_amp)
		_wing_mat.set_shader_parameter("flutter_freq", flutter_freq)

	# 6. Sync wingtip fading trails & luminous landing dissolve dust
	if is_inside_tree() and _wing_left.is_inside_tree() and _wing_right.is_inside_tree():
		if _wing_trail_left != null:
			_wing_trail_left.position = to_local(_wing_left.to_global(Vector3(-0.56, 0.30, -0.12)))
		if _wing_trail_right != null:
			_wing_trail_right.position = to_local(_wing_right.to_global(Vector3(0.56, 0.30, -0.12)))
		if _wing_dust_left != null:
			_wing_dust_left.position = to_local(_wing_left.to_global(Vector3(-0.30, 0.06, -0.06)))
		if _wing_dust_right != null:
			_wing_dust_right.position = to_local(_wing_right.to_global(Vector3(0.30, 0.06, -0.06)))

	var emit_trails := (_wing_phase == WingPhase.ACTIVE) and (unfold_c > 0.35)
	var emit_dust := (_wing_phase == WingPhase.DISSOLVING and _wing_dissolve < 0.86) or (_wing_shimmer_pulse > 0.78)
	if _wing_trail_left != null:
		_wing_trail_left.emitting = emit_trails
	if _wing_trail_right != null:
		_wing_trail_right.emitting = emit_trails
	if _wing_dust_left != null:
		_wing_dust_left.emitting = emit_dust
	if _wing_dust_right != null:
		_wing_dust_right.emitting = emit_dust


func _update_face(dt: float, target_eye_open: float, mouth_mode: int) -> void:
	# Irregular natural blinking with occasional double-blinks (suppressed during Awakening sleep/opening)
	if current_state != AnimState.SLEEP and _awakening_phase != "sleep" and _awakening_phase != "open_eyes":
		_blink_timer -= dt
		if _blink_timer <= 0.0:
			_blink_phase = 1.0
			_blink_duration = randf_range(0.13, 0.19)
			if _pending_double_blink:
				_pending_double_blink = false
				_blink_timer = randf_range(2.2, 5.4)
			elif randf() < 0.18:
				_pending_double_blink = true
				_blink_timer = randf_range(0.20, 0.28)
			else:
				_blink_timer = randf_range(1.9, 5.2)

	var blink_factor := 1.0
	if _blink_phase > 0.0:
		_blink_phase = maxf(0.0, _blink_phase - dt / maxf(_blink_duration, 0.08))
		# Smooth asymmetric blink curve: snaps shut quickly, opens gently
		var b := sin(_blink_phase * PI)
		blink_factor = lerpf(1.0, 0.12, pow(b, 0.75))

	var final_eye_sy := clampf(target_eye_open * blink_factor, 0.08, 1.12)
	var eye_lerp := 9.0 if (_awakening_phase == "open_eyes" or _awakening_phase == "sleep") else 22.0
	_cur_eye_sy = lerpf(_cur_eye_sy, final_eye_sy, 1.0 - exp(-eye_lerp * dt))

	if _eye_left != null:
		_eye_left.scale.y = _cur_eye_sy
		_eye_left.position = _eye_left_base_pos + Vector3(_cur_eye_gaze_x, _cur_eye_gaze_y, 0.0)
	if _eye_right != null:
		_eye_right.scale.y = _cur_eye_sy
		_eye_right.position = _eye_right_base_pos + Vector3(_cur_eye_gaze_x, _cur_eye_gaze_y, 0.0)

	if _eyebrow_left != null:
		_eyebrow_left.rotation.z = _cur_brow_l
	if _eyebrow_right != null:
		_eyebrow_right.rotation.z = _cur_brow_r

	if _mouth_smile != null:
		_mouth_smile.visible = (mouth_mode == 0)
	if _mouth_open != null:
		_mouth_open.visible = (mouth_mode == 1)
	if _mouth_worry != null:
		_mouth_worry.visible = (mouth_mode == 2)


func _update_active_tears(dt: float) -> void:
	for i in range(_active_tears.size() - 1, -1, -1):
		var entry: Dictionary = _active_tears[i]
		var node: MeshInstance3D = entry.get("node", null) as MeshInstance3D
		var mat: StandardMaterial3D = entry.get("mat", null) as StandardMaterial3D
		if not is_instance_valid(node) or mat == null:
			_active_tears.remove_at(i)
			continue

		var age: float = float(entry.get("age", 0.0)) + dt
		var phase: int = int(entry.get("phase", 0))
		var vel: Vector3 = entry.get("vel", Vector3.ZERO)
		var drift_phase: float = float(entry.get("drift_phase", 0.0))

		if phase == 0:
			# Swell softly on her cheek before detaching
			var t := clampf(age / 0.28, 0.0, 1.0)
			node.scale = Vector3.ONE * lerpf(0.35, 1.0, t)
			node.position.y -= dt * 0.05
			if age >= 0.28:
				phase = 1
				age = 0.0
				vel = Vector3(randf_range(-0.06, 0.06), -0.18, 0.05)
		elif phase == 1:
			# Tear falls gently downward
			vel.y -= 1.65 * dt
			node.position += vel * dt
			node.scale = Vector3(0.85, 1.25, 0.85)
			if age >= 0.44:
				# Transform into a luminous floating spiritual particle!
				phase = 2
				age = 0.0
				vel = Vector3(randf_range(-0.18, 0.18), 0.36, randf_range(-0.08, 0.12))
				mat.albedo_color = Color(0.76, 1.0, 0.96, 0.95)
				mat.emission = Color(0.52, 0.98, 0.94)
				mat.emission_energy_multiplier = 3.2
		else:
			# Floating spiritual particle drifting upward into the forest air
			var t := clampf(age / 2.6, 0.0, 1.0)
			vel.x += sin(_time * 2.4 + drift_phase) * 0.22 * dt
			vel.y = lerpf(vel.y, 0.42, dt * 1.8)
			node.position += vel * dt
			var pulse := 1.0 + sin(_time * 8.0 + drift_phase) * 0.18
			var s := lerpf(1.25, 0.25, t) * pulse
			node.scale = Vector3(s, s, s)
			mat.albedo_color.a = clampf(1.0 - pow(t, 1.6), 0.0, 1.0)
			mat.emission_energy_multiplier = lerpf(3.2, 0.4, t)
			if age >= 2.6:
				node.queue_free()
				_active_tears.remove_at(i)
				continue

		entry["age"] = age
		entry["phase"] = phase
		entry["vel"] = vel
		_active_tears[i] = entry


func get_emotional_focus_intensity() -> float:
	# Returns 0.0..1.0 indicating how strongly Lumi is in an emotional or quiet reflective pose
	match current_state:
		AnimState.CRY_QUIET:
			return 1.0
		AnimState.HUG_NECKLACE:
			return 0.88
		AnimState.SIT_HUG_KNEES:
			return 0.78
		AnimState.SLEEP:
			return 0.82
		_:
			return 0.0


func get_face_world_position() -> Vector3:
	if _head_pivot != null and is_instance_valid(_head_pivot) and _head_pivot.is_inside_tree():
		return _head_pivot.global_position + Vector3(0.0, 0.06, 0.0)
	if current_state == AnimState.SIT_HUG_KNEES or current_state == AnimState.CRY_QUIET or current_state == AnimState.SLEEP:
		return global_position + Vector3(0.0, 0.38, 0.0)
	return global_position + Vector3(0.0, 0.56, 0.0)

