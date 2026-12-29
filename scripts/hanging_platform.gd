extends AnimatableBody3D
## Hanging mossy island platform with damped pendulum physics,
## weight-reactive vertical spring, ambient forest wind sway,
## and organic suspension vine tethers.

const FLOWER_PATH := "res://assets/models/glowing_flower.glb"
const VINES_PATH := "res://assets/models/hanging_vines.glb"
const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const INTERACTIVE_FLOWER_SCRIPT_PATH := "res://scripts/interactive_flower.gd"

@export var pendulum_length: float = 5.4
@export var gravity_strength: float = 16.5
@export var angular_damping: float = 1.65
@export var max_swing_angle: float = 0.30
@export var weight_dip_max: float = 0.24
@export var weight_stiffness: float = 48.0
@export var weight_damping: float = 7.4
@export var tint: Color = Color(0.64, 0.88, 0.78)
@export var enable_organic_dressing: bool = true

static var _cached_bark_tex: Texture2D = null
static var _cached_wet_shader: Shader = null
static var _cached_flower: PackedScene = null
static var _cached_vines: PackedScene = null
static var _cached_flower_script: Script = null

var _origin: Vector3 = Vector3.ZERO
var _prev_pos: Vector3 = Vector3.ZERO
var _current_vel: Vector3 = Vector3.ZERO

# Damped pendulum state
var _angle: float = 0.0
var _angular_vel: float = 0.0
var _player_torque: float = 0.0
var _wind_phase_delay: float = 0.0

# Vertical weight spring-damper state
var _weight_offset: float = 0.0
var _weight_vel: float = 0.0
var _standing_weight_target: float = 0.0

var _tether_left: MeshInstance3D
var _tether_right: MeshInstance3D
var _draped_vines: Array[Dictionary] = []


func _ready() -> void:
	sync_to_physics = true
	add_to_group("reactive_platform")
	_origin = global_position
	_prev_pos = global_position

	_ensure_shared_resources()

	var seed_val := int(absf(_origin.x * 37.0 + _origin.y * 91.0 + _origin.z * 13.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 23
	_wind_phase_delay = rng.randf_range(0.0, 3.0)

	var local_tint := Color(
		clampf(tint.r + rng.randf_range(-0.07, 0.07), 0.35, 0.95),
		clampf(tint.g + rng.randf_range(-0.07, 0.07), 0.55, 1.0),
		clampf(tint.b + rng.randf_range(-0.07, 0.10), 0.50, 1.0)
	)
	var wet_roughness := rng.randf_range(0.36, 0.52)
	var wetness_val := rng.randf_range(0.54, 0.78)

	var is_ch2 := GameState.active_chapter == 2
	if _cached_bark_tex != null:
		_apply_to_children(self, _cached_bark_tex, local_tint, wet_roughness, wetness_val)

	OrganicPlatformBuilder.dress_platform(self, 1.24, 0.96, is_ch2, seed_val, 0.92)
	_build_suspension_tethers()

	if enable_organic_dressing:
		_add_organic_dressings(rng)


func _ensure_shared_resources() -> void:
	if _cached_bark_tex == null and ResourceLoader.exists("res://assets/textures/mossy_bark.png"):
		_cached_bark_tex = load("res://assets/textures/mossy_bark.png")
	if _cached_wet_shader == null and ResourceLoader.exists(WET_MOSS_SHADER_PATH):
		_cached_wet_shader = load(WET_MOSS_SHADER_PATH)
	if _cached_flower == null and ResourceLoader.exists(FLOWER_PATH):
		_cached_flower = load(FLOWER_PATH)
	if _cached_vines == null and ResourceLoader.exists(VINES_PATH):
		_cached_vines = load(VINES_PATH)
	if _cached_flower_script == null and ResourceLoader.exists(INTERACTIVE_FLOWER_SCRIPT_PATH):
		_cached_flower_script = load(INTERACTIVE_FLOWER_SCRIPT_PATH)


func _build_suspension_tethers() -> void:
	var is_ch2 := GameState.active_chapter == 2
	var tether_mat: Material = BarkMaterialHelper.create_root_material({
		"is_hero_tree": false,
		"silver_bark_mix": 1.0 if is_ch2 else 0.0,
		"albedo_tint": Color(0.58, 0.64, 0.80) if is_ch2 else Color(0.28, 0.36, 0.24),
		"moss_amount": 0.58,
		"wetness": 0.48,
		"base_roughness": 0.86,
	})
	if tether_mat == null:
		var fb := StandardMaterial3D.new()
		fb.albedo_color = Color(0.32, 0.38, 0.52) if is_ch2 else Color(0.16, 0.28, 0.18)
		fb.roughness = 0.86
		tether_mat = fb

	var tether_h := maxf(pendulum_length + 13.5, 18.0)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.042
	cm.bottom_radius = 0.072
	cm.height = tether_h
	cm.radial_segments = 6

	for side in [-1.0, 1.0]:
		var tether := MeshInstance3D.new()
		tether.name = "SuspensionVine_%s" % ("L" if side < 0.0 else "R")
		tether.mesh = cm
		tether.material_override = tether_mat
		tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tether.position = Vector3(side * 0.88, tether_h * 0.5 - 0.35, -0.22)
		tether.scale = Vector3(1.0 / maxf(absf(scale.x), 0.5), 1.0, 1.0)
		add_child(tether)
		if side < 0.0:
			_tether_left = tether
		else:
			_tether_right = tether


func _add_organic_dressings(rng: RandomNumberGenerator) -> void:
	var dress_root := Node3D.new()
	dress_root.name = "OrganicDressing"
	add_child(dress_root)

	if _cached_flower != null:
		var fl := _cached_flower.instantiate() as Node3D
		if fl != null:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			fl.position = Vector3(side * rng.randf_range(0.45, 0.90), 0.0, rng.randf_range(-0.55, -0.20))
			fl.rotation.y = rng.randf_range(0.0, TAU)
			var sc := rng.randf_range(0.55, 0.88)
			fl.scale = Vector3(sc / maxf(absf(scale.x), 0.5), sc, sc)
			if _cached_flower_script != null:
				fl.set_script(_cached_flower_script)
			dress_root.add_child(fl)

	if _cached_vines != null:
		var hv := _cached_vines.instantiate() as Node3D
		if hv != null:
			hv.position = Vector3(rng.randf_range(-0.35, 0.35), -0.55, rng.randf_range(-0.28, 0.28))
			hv.rotation.y = rng.randf_range(-0.4, 0.4)
			var vs := rng.randf_range(0.48, 0.78)
			hv.scale = Vector3(vs / maxf(absf(scale.x), 0.5), vs, vs)
			dress_root.add_child(hv)
			_draped_vines.append({
				"node": hv,
				"phase_delay": rng.randf_range(0.4, 2.4),
				"stiffness": rng.randf_range(0.7, 1.05),
				"bend": rng.randf_range(0.08, 0.14),
			})


func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - _origin.x) > 46.0:
		return

	# Ambient forest breeze gives a gentle living pendulum sway
	var wind := ForestWind.sample_wind_1d(_origin, _wind_phase_delay, 0.85, 0.9)
	var wind_torque := wind * 0.22

	# Damped physical pendulum equation
	var omega_sq := gravity_strength / maxf(pendulum_length, 1.5)
	var angular_acc := -omega_sq * sin(_angle) - angular_damping * _angular_vel + wind_torque + _player_torque
	_angular_vel += angular_acc * delta
	_angular_vel = clampf(_angular_vel, -1.65, 1.65)
	_angle = clampf(_angle + _angular_vel * delta, -max_swing_angle, max_swing_angle)
	_player_torque = move_toward(_player_torque, 0.0, delta * 5.0)

	# Vertical weight spring-damper
	var target_dip := -clampf(_standing_weight_target, 0.0, weight_dip_max)
	var acc_y := (target_dip - _weight_offset) * weight_stiffness - _weight_vel * weight_damping
	_weight_vel += acc_y * delta
	_weight_offset = clampf(_weight_offset + _weight_vel * delta, -weight_dip_max * 1.45, weight_dip_max * 0.45)
	_standing_weight_target = move_toward(_standing_weight_target, 0.0, delta * 2.2)

	# Pendulum arc position relative to rest origin (anchor is pendulum_length directly above _origin)
	var dx := sin(_angle) * pendulum_length
	var dy := (1.0 - cos(_angle)) * pendulum_length + _weight_offset
	var next_pos := Vector3(_origin.x + dx, _origin.y + dy, _origin.z)

	if delta > 0.0001:
		_current_vel = (next_pos - _prev_pos) / delta
	_prev_pos = next_pos

	global_position = next_pos
	# Subtle damped tilt along the pendulum arc (kept gentle so Lumi never slides off unexpectedly)
	rotation.z = clampf(_angle * 0.40, -0.14, 0.14)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - _origin.x) > 40.0:
		return
	if not _draped_vines.is_empty():
		for v in _draped_vines:
			var vn: Node3D = v["node"]
			if is_instance_valid(vn):
				var w := ForestWind.sample_wind_1d(
					vn.global_position,
					float(v["phase_delay"]),
					float(v["stiffness"]),
					1.0
				)
				vn.rotation.z = w * float(v["bend"]) - _angular_vel * 0.18


func on_player_landed(impact_speed: float, world_pos: Vector3, player_vel: Vector3) -> void:
	# Vertical bounce impulse from Lumi's landing weight
	_weight_vel -= clampf(impact_speed * 0.25, 0.45, 2.8)
	# Horizontal momentum transfer + off-center impact torque into the pendulum
	var local_x := clampf((world_pos.x - global_position.x) / maxf(1.2 * absf(scale.x), 0.5), -1.0, 1.0)
	var horiz_kick := clampf(player_vel.x / maxf(pendulum_length, 2.0) * 0.42, -0.55, 0.55)
	var offcenter_kick := local_x * clampf(impact_speed * 0.032, 0.04, 0.30)
	_angular_vel = clampf(_angular_vel + horiz_kick + offcenter_kick, -1.55, 1.55)


func on_player_standing(world_pos: Vector3, _player_vel: Vector3, player_accel_x: float, _delta: float) -> void:
	_standing_weight_target = weight_dip_max * 0.65
	var local_x := clampf((world_pos.x - global_position.x) / maxf(1.2 * absf(scale.x), 0.5), -1.0, 1.0)
	# Standing off-center + foot push reaction gently excites the pendulum
	_player_torque = clampf(local_x * 0.55 - player_accel_x * 0.028, -0.95, 0.95)


func get_platform_velocity() -> Vector3:
	return _current_vel


func _apply_to_children(node: Node, _tex: Texture2D, local_tint: Color, _wet_roughness: float, _wetness_val: float) -> void:
	var is_ch2 := GameState.active_chapter == 2
	var plat_mat := OrganicPlatformBuilder.get_platform_bark_material(is_ch2, local_tint, false)
	for child in node.get_children():
		if child.name == "NaturalPlatformVisual":
			continue
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.get_active_material(0)
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				if bm.emission_enabled and bm.emission_energy_multiplier > 0.35:
					continue
				if plat_mat != null:
					mi.material_override = plat_mat
		_apply_to_children(child, _tex, local_tint, _wet_roughness, _wetness_val)
