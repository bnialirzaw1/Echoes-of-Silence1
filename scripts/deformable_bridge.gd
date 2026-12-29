extends Node3D
## Deformable mossy root-and-plank forest bridge.
## Uses coupled spring-damper catenary physics across articulated AnimatableBody3D
## segments so the bridge deforms naturally under Lumi's weight and footsteps.

const PLANK_SCRIPT := preload("res://scripts/bridge_plank.gd")
const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"

@export var span_length: float = 3.8
@export var end_y_offset: float = 0.0
@export var segment_count: int = 8
@export var bridge_width: float = 1.65
@export var rest_sag: float = 0.12
@export var max_deform: float = 0.34
@export var stiffness: float = 68.0
@export var damping: float = 9.2
@export var neighbor_coupling: float = 42.0

var _segments: Array[AnimatableBody3D] = []
var _rest_y: PackedFloat32Array = PackedFloat32Array()
var _seg_x: PackedFloat32Array = PackedFloat32Array()
var _disp: PackedFloat32Array = PackedFloat32Array()
var _vel: PackedFloat32Array = PackedFloat32Array()
var _load: PackedFloat32Array = PackedFloat32Array()
var _rope_links_front: Array[MeshInstance3D] = []
var _rope_links_back: Array[MeshInstance3D] = []


func _ready() -> void:
	_build_bridge()


func _build_bridge() -> void:
	var n := maxi(4, segment_count)
	_segments.clear()
	_rest_y.resize(n)
	_seg_x.resize(n)
	_disp.resize(n)
	_vel.resize(n)
	_load.resize(n)
	_rope_links_front.clear()
	_rope_links_back.clear()

	var plank_len := span_length / float(n)
	var plank_mat := _create_plank_material()
	var rope_mat := _create_rope_material()

	# Shared plank mesh & collider (slight horizontal overlap prevents any foot snagging)
	var plank_mesh := BoxMesh.new()
	plank_mesh.size = Vector3(plank_len * 0.96, 0.16, bridge_width)
	var plank_shape := BoxShape3D.new()
	plank_shape.size = Vector3(plank_len * 1.12, 0.22, bridge_width + 0.15)

	var rope_mesh := CylinderMesh.new()
	rope_mesh.top_radius = 0.036
	rope_mesh.bottom_radius = 0.036
	rope_mesh.height = plank_len * 1.06
	rope_mesh.radial_segments = 6

	for i in range(n):
		var u := (float(i) + 0.5) / float(n) # 0..1 along span
		var local_x := (u - 0.5) * span_length
		var catenary := -sin(u * PI) * rest_sag
		var local_y := lerpf(0.0, end_y_offset, u) + catenary

		_seg_x[i] = local_x
		_rest_y[i] = local_y
		_disp[i] = 0.0
		_vel[i] = 0.0
		_load[i] = 0.0

		var seg := AnimatableBody3D.new()
		seg.name = "Plank_%d" % i
		seg.set_script(PLANK_SCRIPT)
		seg.set("bridge_owner", self)
		seg.set("segment_index", i)
		seg.position = Vector3(local_x, local_y - 0.11, 0.0)

		var cs := CollisionShape3D.new()
		cs.shape = plank_shape
		seg.add_child(cs)

		var mi := MeshInstance3D.new()
		mi.mesh = plank_mesh
		mi.material_override = plank_mat
		mi.position = Vector3(0.0, 0.02, 0.0)
		seg.add_child(mi)

		add_child(seg)
		_segments.append(seg)

		# Glowing vine side cables that bend smoothly with the planks
		for side_z in [-bridge_width * 0.46, bridge_width * 0.46]:
			var link := MeshInstance3D.new()
			link.mesh = rope_mesh
			link.material_override = rope_mat
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			link.rotation.z = PI * 0.5
			link.position = Vector3(local_x, local_y + 0.04, side_z)
			add_child(link)
			if side_z > 0.0:
				_rope_links_front.append(link)
			else:
				_rope_links_back.append(link)

	# Anchor root posts at left and right ends
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.08
	post_mesh.bottom_radius = 0.11
	post_mesh.height = 0.95
	post_mesh.radial_segments = 8
	for end_idx in range(2):
		var ex := -span_length * 0.5 if end_idx == 0 else span_length * 0.5
		var ey := 0.0 if end_idx == 0 else end_y_offset
		for side_z in [-bridge_width * 0.46, bridge_width * 0.46]:
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = plank_mat
			post.position = Vector3(ex, ey + 0.22, side_z)
			add_child(post)


func _create_plank_material() -> Material:
	var tex: Texture2D = load("res://assets/textures/mossy_bark.png") if ResourceLoader.exists("res://assets/textures/mossy_bark.png") else null
	var sh: Shader = load(WET_MOSS_SHADER_PATH) if ResourceLoader.exists(WET_MOSS_SHADER_PATH) else null
	if tex != null and sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("bark_texture", tex)
		sm.set_shader_parameter("albedo_tint", Color(0.54, 0.78, 0.62))
		sm.set_shader_parameter("triplanar_scale", 0.55)
		sm.set_shader_parameter("base_roughness", 0.90)
		sm.set_shader_parameter("wetness", 0.06)
		sm.set_shader_parameter("normal_strength", 0.28)
		sm.set_shader_parameter("detail_normal_strength", 0.12)
		sm.set_shader_parameter("caustic_strength", 0.06)
		sm.set_shader_parameter("cyan_bounce_strength", 0.10)
		sm.set_shader_parameter("gold_rim_strength", 0.10)
		return sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.42, 0.30)
	mat.metallic = 0.0
	mat.roughness = 0.90
	mat.metallic_specular = 0.06
	return mat


func _create_rope_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.64, 0.48)
	mat.emission_enabled = true
	mat.emission = Color(0.28, 0.78, 0.68)
	mat.emission_energy_multiplier = 0.62
	mat.metallic = 0.0
	mat.roughness = 0.88
	mat.metallic_specular = 0.06
	return mat


func apply_landing_pressure(world_x: float, impact_speed: float) -> void:
	var n := _segments.size()
	if n == 0:
		return
	var local_x := world_x - global_position.x
	var impulse := clampf(impact_speed * 0.34, 0.55, 3.2)
	var spread := maxf(span_length * 0.24, 0.85)
	for i in range(n):
		var u := (float(i) + 0.5) / float(n)
		var end_pin := sin(u * PI)
		var dist := absf(_seg_x[i] - local_x)
		var w := exp(-(dist * dist) / (2.0 * spread * spread)) * end_pin
		_vel[i] -= impulse * w


func apply_standing_pressure(world_x: float) -> void:
	var n := _segments.size()
	if n == 0:
		return
	var local_x := world_x - global_position.x
	var spread := maxf(span_length * 0.22, 0.78)
	for i in range(n):
		var u := (float(i) + 0.5) / float(n)
		var end_pin := sin(u * PI)
		var dist := absf(_seg_x[i] - local_x)
		var w := exp(-(dist * dist) / (2.0 * spread * spread)) * end_pin
		_load[i] = maxf(_load[i], max_deform * 0.72 * w)


func _physics_process(delta: float) -> void:
	var n := _segments.size()
	if n == 0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - global_position.x) > 42.0:
		return

	var wind := ForestWind.sample_wind_1d(global_position, 0.4, 0.9, 0.8) * 0.018

	# Coupled elastic beam / catenary spring-damper integration
	for i in range(n):
		var u := (float(i) + 0.5) / float(n)
		var end_pin := sin(u * PI)
		var target := -_load[i] + wind * end_pin
		var left_d := _disp[i - 1] if i > 0 else 0.0
		var right_d := _disp[i + 1] if i < n - 1 else 0.0
		var laplacian := (left_d + right_d) * 0.5 - _disp[i]

		var acc := (target - _disp[i]) * stiffness + laplacian * neighbor_coupling - _vel[i] * damping
		_vel[i] += acc * delta
		_disp[i] = clampf(_disp[i] + _vel[i] * delta, -max_deform * 1.35, max_deform * 0.35)
		_load[i] = move_toward(_load[i], 0.0, delta * 3.0)

	# Apply updated transforms & smooth neighbor-derived slope angles to each plank
	var plank_len := span_length / float(n)
	for i in range(n):
		var y_here := _rest_y[i] + _disp[i]
		var y_prev := (_rest_y[i - 1] + _disp[i - 1]) if i > 0 else 0.0
		var y_next := (_rest_y[i + 1] + _disp[i + 1]) if i < n - 1 else end_y_offset
		var dx := plank_len * (2.0 if (i > 0 and i < n - 1) else 1.5)
		var tilt := clampf(atan2(y_next - y_prev, maxf(dx, 0.2)), -0.35, 0.35)

		var target_world := global_position + Vector3(_seg_x[i], y_here - 0.11, 0.0)
		var seg := _segments[i]
		if seg.has_method("update_segment_transform"):
			seg.call("update_segment_transform", target_world, tilt, delta)

		if i < _rope_links_front.size():
			_rope_links_front[i].position.y = y_here + 0.04
			_rope_links_front[i].rotation.z = PI * 0.5 + tilt
		if i < _rope_links_back.size():
			_rope_links_back[i].position.y = y_here + 0.04
			_rope_links_back[i].rotation.z = PI * 0.5 + tilt
