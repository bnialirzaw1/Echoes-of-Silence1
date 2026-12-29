extends Area3D
## Parting Turquoise Waterfall Curtain for Hidden Passages (Region 02).
## Covers a secret alcove behind a waterfall and smoothly parts & turns
## translucent as Lumi steps behind the cascade, revealing what lies within.

const WATERFALL_SHADER_PATH := "res://assets/shaders/waterfall.gdshader"
const MIST_SHADER_PATH := "res://assets/shaders/forest_mist.gdshader"

@export var curtain_size: Vector2 = Vector2(5.2, 8.8)
@export var reveal_zone_size: Vector3 = Vector3(6.8, 5.6, 4.0)
@export var deep_tint: Color = Color(0.08, 0.62, 0.76, 1.0)
@export var foam_tint: Color = Color(0.68, 0.98, 1.0, 1.0)
@export var flow_speed: float = 1.55

var _player_inside: bool = false
var _part_progress: float = 0.0
var _left_sheet: MeshInstance3D
var _right_sheet: MeshInstance3D
var _mist_quad: MeshInstance3D
var _left_mat: ShaderMaterial
var _right_mat: ShaderMaterial
var _mist_mat: ShaderMaterial
var _glow_light: OmniLight3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_curtain()


func _build_curtain() -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = reveal_zone_size
	cs.shape = box
	cs.position = Vector3(0.0, 0.2, 0.0)
	add_child(cs)

	var wf_sh: Shader = load(WATERFALL_SHADER_PATH) if ResourceLoader.exists(WATERFALL_SHADER_PATH) else null
	var half_w := curtain_size.x * 0.56

	# Split into left & right overlapping luminous water curtains that smoothly part around Lumi
	for side_idx in range(2):
		var sheet := MeshInstance3D.new()
		sheet.name = "CurtainLeft" if side_idx == 0 else "CurtainRight"
		var qm := QuadMesh.new()
		qm.size = Vector2(half_w, curtain_size.y)
		sheet.mesh = qm
		sheet.position = Vector3((-half_w * 0.40) if side_idx == 0 else (half_w * 0.40), 0.5, 0.62)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		if wf_sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = wf_sh
			sm.render_priority = 4
			sm.set_shader_parameter("speed", flow_speed + float(side_idx) * 0.12)
			sm.set_shader_parameter("deep_tint", deep_tint)
			sm.set_shader_parameter("foam_tint", foam_tint)
			sheet.material_override = sm
			if side_idx == 0:
				_left_mat = sm
			else:
				_right_mat = sm

		add_child(sheet)
		if side_idx == 0:
			_left_sheet = sheet
		else:
			_right_sheet = sheet

	# Shimmering mist veil at base of the waterfall curtain
	var mist_sh: Shader = load(MIST_SHADER_PATH) if ResourceLoader.exists(MIST_SHADER_PATH) else null
	if mist_sh != null:
		_mist_quad = MeshInstance3D.new()
		_mist_quad.name = "CurtainMist"
		var mq := QuadMesh.new()
		mq.size = Vector2(curtain_size.x * 1.25, 3.2)
		_mist_quad.mesh = mq
		_mist_quad.position = Vector3(0.0, -curtain_size.y * 0.34, 0.72)
		_mist_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mist_mat = ShaderMaterial.new()
		_mist_mat.shader = mist_sh
		_mist_mat.render_priority = 5
		_mist_mat.set_shader_parameter("mist_color", Color(0.38, 0.94, 0.98, 1.0))
		_mist_mat.set_shader_parameter("drift_speed", 0.36)
		_mist_mat.set_shader_parameter("density", 0.32)
		_mist_quad.material_override = _mist_mat
		add_child(_mist_quad)

	# Subtle warm-turquoise invitation glow hinting at the secret alcove behind the falls
	_glow_light = OmniLight3D.new()
	_glow_light.light_color = Color(0.45, 0.96, 0.96)
	_glow_light.light_energy = 0.85
	_glow_light.omni_range = 7.5
	_glow_light.light_cull_mask = 1
	_glow_light.position = Vector3(0.0, 0.4, 0.2)
	add_child(_glow_light)


func _process(delta: float) -> void:
	var target := 1.0 if _player_inside else 0.0
	if is_equal_approx(_part_progress, target):
		return
	_part_progress = move_toward(_part_progress, target, delta * 2.2)
	var ease_t := _part_progress * _part_progress * (3.0 - 2.0 * _part_progress)
	var half_w := curtain_size.x * 0.56
	var part_dist := curtain_size.x * 0.46 * ease_t

	if _left_sheet != null:
		_left_sheet.position.x = -half_w * 0.40 - part_dist
		_left_sheet.scale.x = lerpf(1.0, 0.42, ease_t)
	if _right_sheet != null:
		_right_sheet.position.x = half_w * 0.40 + part_dist
		_right_sheet.scale.x = lerpf(1.0, 0.42, ease_t)
	if _mist_mat != null:
		_mist_mat.set_shader_parameter("density", lerpf(0.32, 0.08, ease_t))
	if _glow_light != null:
		_glow_light.light_energy = lerpf(0.85, 1.45, ease_t)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = true


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
