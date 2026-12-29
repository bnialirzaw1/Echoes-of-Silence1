extends Area3D
## Natural forest fern & glowing mushroom cover patch allowing Lumi to hide from enemies.
## Continuously animates individual fern leaves with coherent wind delays and
## parts/rustles gently when Lumi moves through the ferns (Section 12).

var _fern_parts: Array[Dictionary] = []
var _lumi_inside: Node3D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var ferns_vis := get_node_or_null("FernsVisual")
	if ferns_vis != null:
		_collect_fern_parts(ferns_vis, 0)


func _collect_fern_parts(node: Node, idx_seed: int) -> void:
	var idx := idx_seed
	for child in node.get_children():
		if child is Node3D:
			var n3 := child as Node3D
			var is_leaf := child is MeshInstance3D or child.get_child_count() == 0
			if is_leaf:
				idx += 1
				_fern_parts.append({
					"node": n3,
					"base_rot": n3.rotation,
					"phase_delay": fposmod(global_position.x * 0.27 + float(idx) * 0.68, TAU),
					"stiffness": 0.62 + fposmod(float(idx) * 0.19, 0.36),
					"bend": 1.15 + fposmod(float(idx) * 0.23, 0.55),
					"side_bias": -1.0 if (idx % 2 == 0) else 1.0,
				})
		_collect_fern_parts(child, idx + 3)


func _process(delta: float) -> void:
	if _fern_parts.is_empty():
		return
	var wp := global_position
	var lumi_push := 0.0
	var lumi_dir := 0.0
	if _lumi_inside != null and is_instance_valid(_lumi_inside):
		lumi_push = 1.0
		if _lumi_inside is CharacterBody3D:
			lumi_dir = clampf((_lumi_inside as CharacterBody3D).velocity.x * 0.12, -0.5, 0.5)
	elif ForestWind.lumi_active:
		var dist := wp.distance_to(ForestWind.lumi_pos)
		if dist < 2.6:
			lumi_push = clampf(1.0 - dist / 2.6, 0.0, 1.0)
			lumi_dir = clampf(ForestWind.lumi_vel.x * 0.12, -0.5, 0.5)

	for entry in _fern_parts:
		var n3: Node3D = entry["node"]
		if not is_instance_valid(n3):
			continue
		var base_rot: Vector3 = entry["base_rot"]
		var delay: float = float(entry["phase_delay"])
		var stiff: float = float(entry["stiffness"])
		var bend: float = float(entry["bend"])
		var side_bias: float = float(entry["side_bias"])

		var w := ForestWind.sample_wind_1d(wp, delay, stiff, bend)
		var target_z := base_rot.z - w * 0.16 + (side_bias * 0.22 + lumi_dir * 0.28) * lumi_push
		var target_x := base_rot.x + sin(ForestWind.sim_time * 1.45 + delay) * 0.055 * bend + lumi_push * 0.10
		n3.rotation.z = lerpf(n3.rotation.z, target_z, minf(1.0, delta * 7.5))
		n3.rotation.x = lerpf(n3.rotation.x, target_x, minf(1.0, delta * 7.5))


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_lumi_inside = body
		if body.has_method("register_cover"):
			body.register_cover(true)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		if _lumi_inside == body:
			_lumi_inside = null
		if body.has_method("register_cover"):
			body.register_cover(false)
