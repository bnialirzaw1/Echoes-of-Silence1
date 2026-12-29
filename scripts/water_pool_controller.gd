extends Node3D
## Drives interactive shallow water reflections, Lumi silhouette reflection,
## expanding ripples when Lumi lands or steps near water, and quality scaling.

@export var pool_radius_x: float = 3.5
@export var pool_radius_z: float = 1.8
@export var enable_ambient_drips: bool = true

var _mat: ShaderMaterial
var _lumi: Node3D
var _ripples: Array[Vector4] = [
	Vector4(0.0, 0.0, 99.0, 0.0),
	Vector4(0.0, 0.0, 99.0, 0.0),
	Vector4(0.0, 0.0, 99.0, 0.0),
	Vector4(0.0, 0.0, 99.0, 0.0),
]
var _next_slot: int = 0
var _ambient_timer: float = 1.2
var _last_quality: int = -1


func _ready() -> void:
	_find_and_clone_material()
	_ambient_timer = randf_range(0.6, 2.4)
	call_deferred("_bind_lumi")


func _find_and_clone_material() -> void:
	var mi: MeshInstance3D = null
	var self_node: Node = self
	if self_node is MeshInstance3D:
		mi = self_node as MeshInstance3D
	else:
		mi = get_node_or_null("PoolMesh") as MeshInstance3D
		if mi == null:
			for c in get_children():
				if c is MeshInstance3D:
					mi = c as MeshInstance3D
					break
	if mi == null:
		return
	var base_mat: Material = mi.get_active_material(0)
	if base_mat is ShaderMaterial:
		_mat = (base_mat as ShaderMaterial).duplicate() as ShaderMaterial
		mi.material_override = _mat


func _bind_lumi() -> void:
	if not is_inside_tree():
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0] is Node3D:
		_lumi = players[0] as Node3D
		if _lumi.has_signal("landed") and not _lumi.is_connected("landed", _on_lumi_landed):
			_lumi.connect("landed", _on_lumi_landed)
		if _lumi.has_signal("stepped") and not _lumi.is_connected("stepped", _on_lumi_stepped):
			_lumi.connect("stepped", _on_lumi_stepped)


func trigger_ripple(world_pos: Vector3, strength: float = 1.0) -> void:
	_ripples[_next_slot] = Vector4(world_pos.x, world_pos.z, 0.0, clampf(strength, 0.25, 1.5))
	_next_slot = (_next_slot + 1) % 4


func _on_lumi_landed(world_pos: Vector3, heavy: bool) -> void:
	if not is_inside_tree():
		return
	var wp := global_position
	var rx := pool_radius_x * absf(scale.x) + 2.2
	if absf(world_pos.x - wp.x) <= rx and absf(world_pos.y - wp.y) <= 4.5:
		var clamped_x := clampf(world_pos.x, wp.x - pool_radius_x * absf(scale.x) * 0.85, wp.x + pool_radius_x * absf(scale.x) * 0.85)
		trigger_ripple(Vector3(clamped_x, wp.y, wp.z), 1.35 if heavy else 0.95)


func _on_lumi_stepped(world_pos: Vector3) -> void:
	if not is_inside_tree():
		return
	var wp := global_position
	var rx := pool_radius_x * absf(scale.x) + 0.8
	if absf(world_pos.x - wp.x) <= rx and absf(world_pos.y - wp.y) <= 1.8:
		trigger_ripple(Vector3(world_pos.x, wp.y, wp.z), 0.58)


func _process(delta: float) -> void:
	if _mat == null:
		return

	var tier := GameState.quality_level
	if tier != _last_quality:
		_last_quality = tier
		_mat.set_shader_parameter("enable_ssr", 1.0 if tier >= 1 else 0.0)

	# Age active ripples
	for i in range(4):
		var r: Vector4 = _ripples[i]
		if r.z < 6.0 and r.w > 0.001:
			r.z += delta
			_ripples[i] = r

	# Subtle ambient canopy droplet ripples on larger stream pools
	if enable_ambient_drips and tier >= 1:
		_ambient_timer -= delta
		if _ambient_timer <= 0.0:
			_ambient_timer = randf_range(1.6, 3.8)
			var rx := pool_radius_x * absf(scale.x) * 0.65
			var rz := pool_radius_z * absf(scale.z) * 0.55
			var drop_pos := global_position + Vector3(randf_range(-rx, rx), 0.0, randf_range(-rz, rz))
			trigger_ripple(drop_pos, randf_range(0.35, 0.55))

	_mat.set_shader_parameter("ripple_0", _ripples[0])
	_mat.set_shader_parameter("ripple_1", _ripples[1])
	_mat.set_shader_parameter("ripple_2", _ripples[2])
	_mat.set_shader_parameter("ripple_3", _ripples[3])

	if _lumi != null and is_instance_valid(_lumi):
		_mat.set_shader_parameter("lumi_world_pos", _lumi.global_position)
		_mat.set_shader_parameter("lumi_glow_strength", 1.15 if tier >= 1 else 0.85)
