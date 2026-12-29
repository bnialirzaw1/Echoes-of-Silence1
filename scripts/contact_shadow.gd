extends MeshInstance3D
## Soft ground-projected contact shadow for Lumi and shadow enemies (Section 11).
## Casts a lightweight downward ray to ground characters with rich deep emerald-black
## ambient contact occlusion that softens and widens naturally with height.

@export var base_radius: float = 0.62
@export var max_opacity: float = 0.52
@export var max_height: float = 4.2
@export var ray_origin_offset_y: float = 0.25

static var _shadow_tex: ImageTexture = null
var _mat: StandardMaterial3D
var _scale_multiplier: float = 1.0
var _opacity_multiplier: float = 1.0
var _darkness_tint: float = 0.0


func set_darkness_shadow(intensity: float) -> void:
	var d := clampf(intensity, 0.0, 1.0)
	_darkness_tint = d
	_scale_multiplier = lerpf(1.0, 1.78, d)
	_opacity_multiplier = lerpf(1.0, 1.65, d)


func _ready() -> void:
	_ensure_shadow_texture()
	var pm := PlaneMesh.new()
	pm.size = Vector2(base_radius * 2.0, base_radius * 1.55)
	mesh = pm

	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = _shadow_tex
	_mat.albedo_color = Color(0.008, 0.048, 0.055, max_opacity)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat.render_priority = -4
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


static func _ensure_shadow_texture() -> void:
	if _shadow_tex != null:
		return
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			a *= a # Soft Gaussian-like core with feathered outer edge
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_shadow_tex = ImageTexture.create_from_image(img)


func _physics_process(_delta: float) -> void:
	var parent_n := get_parent() as Node3D
	if parent_n == null or not is_instance_valid(parent_n) or not parent_n.is_inside_tree():
		visible = false
		return

	var space := get_world_3d().direct_space_state
	if space == null:
		return

	var origin := parent_n.global_position + Vector3(0.0, ray_origin_offset_y, 0.0)
	var target := origin + Vector3(0.0, -(max_height + ray_origin_offset_y), 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	if parent_n is CollisionObject3D:
		query.exclude = [(parent_n as CollisionObject3D).get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		visible = false
		return

	var hit_pos: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit.get("normal", Vector3.UP)
	var dist := maxf(0.0, origin.y - ray_origin_offset_y - hit_pos.y)
	var t := clampf(dist / maxf(max_height, 0.1), 0.0, 1.0)
	visible = true
	global_position = Vector3(parent_n.global_position.x, hit_pos.y + 0.025, parent_n.global_position.z)
	var sc := lerpf(1.0, 1.55, t) * _scale_multiplier
	if hit_normal.length_squared() > 0.01 and hit_normal.y > 0.35:
		var up := hit_normal.normalized()
		var right := Vector3.FORWARD.cross(up).normalized()
		if right.length_squared() < 0.01:
			right = Vector3.RIGHT
		var fwd := up.cross(right).normalized()
		basis = Basis(right, up, fwd).scaled(Vector3(sc, 1.0, sc))
	else:
		basis = Basis.from_scale(Vector3(sc, 1.0, sc))
	if _mat != null:
		var base_col := Color(0.008, 0.048, 0.055).lerp(Color(0.045, 0.012, 0.085), _darkness_tint)
		var eff_alpha := clampf(max_opacity * _opacity_multiplier * (1.0 - t) * (1.0 - t * 0.45), 0.0, 0.88)
		_mat.albedo_color = Color(base_col.r, base_col.g, base_col.b, eff_alpha)
