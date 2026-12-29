class_name TerrainGroundingHelper
extends RefCounted
## Shared world-space terrain height detection and natural grounding foundation builder
## used across Chapter 01 and Chapter 02 (and all streamed regions) to eliminate floating
## trees, horizontally cut trunk bases, ungrounded ruins, and visually unsupported platforms.

static var _ch1_support_mat: Material = null
static var _ch2_support_mat: Material = null
static var _cliff_mat_ch1: StandardMaterial3D = null
static var _cliff_mat_ch2: StandardMaterial3D = null


static func _ensure_support_materials() -> void:
	var p1: Dictionary = EnvironmentConfig.get_bark_palette(1)
	var p2: Dictionary = EnvironmentConfig.get_bark_palette(2)
	if _ch1_support_mat == null:
		var sm := BarkMaterialHelper.create_root_material({
			"is_hero_tree": false,
			"albedo_tint": p1["albedo_tint_std"],
			"moss_albedo": p1["moss_albedo"],
			"moss_highlight": p1["moss_highlight"],
			"triplanar_scale": 0.34,
			"normal_strength": 0.26,
			"moss_amount": 0.62,
			"wetness": 0.08,
			"base_roughness": float(EnvironmentConfig.ORGANIC_MATERIALS["base_roughness_bark"]),
			"ao_strength": 0.68,
			"underside_cavity_ao": 0.48,
			"gold_rim_strength": 0.12,
			"cyan_bounce_strength": 0.08,
		})
		if sm != null:
			_ch1_support_mat = sm
		else:
			var fb := StandardMaterial3D.new()
			fb.albedo_color = p1["cliff_albedo"]
			fb.metallic = 0.0
			fb.roughness = 0.92
			fb.metallic_specular = 0.06
			_ch1_support_mat = fb
	if _ch2_support_mat == null:
		var sm2 := BarkMaterialHelper.create_root_material({
			"is_hero_tree": false,
			"silver_bark_mix": 1.0,
			"albedo_tint": p2["albedo_tint_std"],
			"moss_albedo": p2["moss_albedo"],
			"moss_highlight": p2["moss_highlight"],
			"triplanar_scale": 0.34,
			"normal_strength": 0.26,
			"moss_amount": 0.58,
			"wetness": 0.08,
			"base_roughness": float(EnvironmentConfig.ORGANIC_MATERIALS["base_roughness_bark"]),
			"ao_strength": 0.68,
			"underside_cavity_ao": 0.48,
			"gold_rim_strength": 0.14,
			"cyan_bounce_strength": 0.10,
		})
		if sm2 != null:
			_ch2_support_mat = sm2
		else:
			var fb2 := StandardMaterial3D.new()
			fb2.albedo_color = p2["cliff_albedo"]
			fb2.metallic = 0.0
			fb2.roughness = 0.92
			fb2.metallic_specular = 0.06
			_ch2_support_mat = fb2
	if _cliff_mat_ch1 == null:
		_cliff_mat_ch1 = StandardMaterial3D.new()
		_cliff_mat_ch1.albedo_color = p1["cliff_albedo"]
		_cliff_mat_ch1.metallic = 0.0
		_cliff_mat_ch1.roughness = 0.90
		_cliff_mat_ch1.metallic_specular = 0.06
	if _cliff_mat_ch2 == null:
		_cliff_mat_ch2 = StandardMaterial3D.new()
		_cliff_mat_ch2.albedo_color = p2["cliff_albedo"]
		_cliff_mat_ch2.metallic = 0.0
		_cliff_mat_ch2.roughness = 0.90
		_cliff_mat_ch2.metallic_specular = 0.06


static func collect_terrain_spans(root: Node) -> Array[Dictionary]:
	## Scans static walkable terrain platforms under `root` (excluding hanging/moving
	## platforms and vertical wall-jump trunks) and returns sorted `{x, y, half_w}` spans.
	var spans: Array[Dictionary] = []
	_collect_spans_recursive(root, spans)
	spans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["x"]) < float(b["x"])
	)
	return spans


static func _collect_spans_recursive(node: Node, out: Array[Dictionary]) -> void:
	for child in node.get_children():
		if child is StaticBody3D:
			var sb := child as StaticBody3D
			var n_low := sb.name.to_lower()
			var is_walkable := (
				n_low.begins_with("mossplat")
				or n_low.begins_with("waterpool")
				or n_low.begins_with("threadbridge")
				or n_low.begins_with("mossplatform")
				or n_low.contains("arena")
				or n_low.contains("floor")
			)
			if is_walkable and not n_low.contains("trunk") and not n_low.contains("gate"):
				var half_w := 2.0 * absf(sb.scale.x)
				var col := sb.get_node_or_null("CollisionShape3D") as CollisionShape3D
				if col != null and col.shape is BoxShape3D:
					half_w = (col.shape as BoxShape3D).size.x * 0.5 * absf(sb.scale.x)
				var pos := sb.global_position if sb.is_inside_tree() else sb.position
				out.append({
					"x": pos.x,
					"y": pos.y,
					"half_w": maxf(half_w, 1.5),
				})
		_collect_spans_recursive(child, out)


static func sample_terrain_height(x: float, fallback_y: float, terrain_spans: Array[Dictionary]) -> Dictionary:
	## Detects the world-space terrain height at `x` from sorted platform spans in O(log N).
	## Returns:
	##   "y": detected ground surface Y
	##   "supported": true if `x` sits directly on/beside a terrain span
	##   "min_valley_y": lowest nearby terrain Y within 38m (used to size subterranean embed)
	var n := terrain_spans.size()
	if n == 0:
		return {"y": fallback_y, "supported": false, "min_valley_y": fallback_y}

	# Binary search for first span with sx >= x - 46.0 (covers max half_w + 38m valley window)
	var lo := 0
	var hi := n
	var min_scan_x := x - 46.0
	while lo < hi:
		var mid := (lo + hi) >> 1
		if float(terrain_spans[mid]["x"]) < min_scan_x:
			lo = mid + 1
		else:
			hi = mid

	var best_direct_y := -1e9
	var has_direct := false
	var left_span: Dictionary = {}
	var right_span: Dictionary = {}
	var min_valley_y := fallback_y
	var found_valley := false

	var idx := maxi(0, lo - 1)
	var max_scan_x := x + 46.0
	while idx < n:
		var sp: Dictionary = terrain_spans[idx]
		var sx: float = float(sp["x"])
		if sx > max_scan_x and not right_span.is_empty():
			break
		var sy: float = float(sp["y"])
		var hw: float = float(sp["half_w"])
		var dx := absf(x - sx)
		if dx <= 38.0:
			if not found_valley or sy < min_valley_y:
				min_valley_y = sy
				found_valley = true
		if dx <= hw + 2.2:
			if not has_direct or sy < best_direct_y:
				best_direct_y = sy
				has_direct = true
		if sx <= x:
			if left_span.is_empty() or sx > float(left_span["x"]):
				left_span = sp
		if sx >= x:
			if right_span.is_empty() or sx < float(right_span["x"]):
				right_span = sp
		idx += 1

	if has_direct:
		return {"y": best_direct_y, "supported": true, "min_valley_y": minf(min_valley_y, best_direct_y)}

	if not left_span.is_empty() and not right_span.is_empty():
		var lx: float = float(left_span["x"])
		var rx: float = float(right_span["x"])
		var ly: float = float(left_span["y"])
		var ry: float = float(right_span["y"])
		if rx - lx > 0.01 and (rx - lx) < 42.0:
			var t := clampf((x - lx) / (rx - lx), 0.0, 1.0)
			var interp_y := lerpf(ly, ry, t)
			return {"y": interp_y, "supported": false, "min_valley_y": minf(min_valley_y, interp_y)}

	if not left_span.is_empty() and absf(x - float(left_span["x"])) < 28.0:
		var ly2: float = float(left_span["y"])
		return {"y": ly2, "supported": false, "min_valley_y": minf(min_valley_y, ly2)}
	if not right_span.is_empty() and absf(x - float(right_span["x"])) < 28.0:
		var ry2: float = float(right_span["y"])
		return {"y": ry2, "supported": false, "min_valley_y": minf(min_valley_y, ry2)}

	return {"y": fallback_y, "supported": false, "min_valley_y": min_valley_y}


static func build_grounded_trunk_extension(
	parent: Node3D,
	start_y: float,
	embed_depth: float,
	top_radius: float,
	seed_val: int,
	bark_mat: Material = null,
	is_nocturnal: bool = false
) -> MeshInstance3D:
	## Builds a single-mesh organic subterranean trunk-root column + plunging buttress roots
	## + mossy earth collar starting at `start_y` (overlapping inside the tree base) and
	## extending deeply down to `start_y - embed_depth` so NO tree ever ends in a horizontal cut.
	_ensure_support_materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 419

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var depth := maxf(embed_depth, 8.0)
	var segs := 6
	var sides := 8
	var trunk_pts: Array[Vector3] = []
	var trunk_rads: Array[float] = []
	var drift_x := rng.randf_range(-0.35, 0.35)
	var drift_z := rng.randf_range(-0.22, 0.22)
	var phase := rng.randf_range(0.0, TAU)

	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var y := lerpf(start_y, start_y - depth, t)
		var sx := drift_x * sin(t * PI * 0.85)
		var sz := drift_z * sin(t * PI * 0.75)
		trunk_pts.append(Vector3(sx, y, sz))
		# Flare outward near the soil/buttress zone (t = 0.15..0.35), then anchor deeply downward
		var flare := 1.0 + sin(minf(t * 2.4, 1.0) * PI) * 0.42
		var r := top_radius * flare * lerpf(1.0, 1.18, t)
		trunk_rads.append(maxf(r, 0.25))

	_append_fluted_tube(st, trunk_pts, trunk_rads, sides, 0.22, phase)

	# 4-5 thick plunging root buttresses curving outward from the trunk collar and diving deep
	var root_count := rng.randi_range(4, 5)
	for ri in range(root_count):
		var ang := (float(ri) / float(root_count)) * TAU + rng.randf_range(-0.28, 0.28)
		var spread := top_radius * rng.randf_range(2.2, 3.4)
		var r_dir := Vector3(cos(ang), 0.0, sin(ang) * 0.58).normalized()
		var r_depth := depth * rng.randf_range(0.55, 0.92)
		var r_pts: Array[Vector3] = []
		var r_rads: Array[float] = []
		for k in range(6):
			var kt := float(k) / 5.0
			# Arch outward first, then plunge steeply downward into soil/rock/mist
			var horiz := top_radius * 0.42 + spread * sin(kt * PI * 0.58)
			var y_r := start_y + 0.65 * (1.0 - kt) - pow(kt, 1.35) * r_depth
			var p := r_dir * horiz + Vector3(0.0, y_r, 0.0)
			r_pts.append(p)
			r_rads.append(top_radius * lerpf(0.46, 0.14, pow(kt, 0.78)))
		_append_fluted_tube(st, r_pts, r_rads, 6, 0.16, float(ri) * 1.45 + phase)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "GroundedRootFoundation"
	mi.mesh = st.commit()
	mi.material_override = bark_mat if bark_mat != null else (_ch2_support_mat if is_nocturnal else _ch1_support_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 96.0
	mi.visibility_range_end_margin = 8.0
	parent.add_child(mi)
	return mi


static func build_grounded_ruin_pedestal(
	parent: Node3D,
	width: float,
	depth_z: float,
	embed_depth: float,
	seed_val: int,
	is_nocturnal: bool = false
) -> MeshInstance3D:
	## Builds a sculpted organic mossy rock/earth cliff foundation beneath background arches
	## or ruins so they sit firmly grounded instead of floating in mid-air.
	_ensure_support_materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 863

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var h := maxf(embed_depth, 8.0)
	var segs := 5
	var sides := 8
	var pts: Array[Vector3] = []
	var rads: Array[float] = []
	var base_r := maxf(width * 0.52, 1.4)
	var phase := rng.randf_range(0.0, TAU)

	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var y := lerpf(0.18, -h, t)
		pts.append(Vector3(sin(t * PI + phase) * 0.25, y, 0.0))
		var r := base_r * lerpf(1.0, 1.32, pow(t, 0.75))
		rads.append(r)

	_append_fluted_tube_scaled_z(st, pts, rads, sides, 0.18, phase, clampf(depth_z / maxf(width, 0.5), 0.35, 0.85))
	st.generate_normals()

	var mi := MeshInstance3D.new()
	mi.name = "GroundedCliffFoundation"
	mi.mesh = st.commit()
	mi.material_override = _ch2_support_mat if is_nocturnal else _ch1_support_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	mi.visibility_range_end_margin = 8.0
	parent.add_child(mi)
	return mi


static func build_suspended_platform_root_support(
	parent: Node3D,
	half_w: float,
	is_nocturnal: bool,
	seed_val: int
) -> MeshInstance3D:
	## Adds purely-visual organic underside root tendrils & gnarled bough supports beneath
	## intentionally suspended platforms so they read as naturally grown/moored forest structures
	## without altering any collision shapes or gameplay positions.
	_ensure_support_materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 613

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var inv_sx := 1.0 / maxf(absf(parent.scale.x), 0.45)
	var tendril_count := rng.randi_range(3, 5)
	for i in range(tendril_count):
		var frac := (float(i) / float(maxi(tendril_count - 1, 1))) - 0.5
		var ox := frac * half_w * 1.45 + rng.randf_range(-0.22, 0.22)
		var oz := rng.randf_range(-0.42, 0.32)
		var t_len := rng.randf_range(2.6, 5.4)
		var sway_x := rng.randf_range(-0.55, 0.55) * inv_sx
		var top_r := rng.randf_range(0.14, 0.26) * inv_sx
		var pts: Array[Vector3] = []
		var rads: Array[float] = []
		for k in range(5):
			var kt := float(k) / 4.0
			var px := ox + sway_x * sin(kt * PI * 0.9) + frac * kt * 0.35 * inv_sx
			var py := -0.45 - kt * t_len
			var pz := oz + sin(kt * PI + float(i)) * 0.16
			pts.append(Vector3(px, py, pz))
			rads.append(lerpf(top_r, 0.025 * inv_sx, pow(kt, 0.85)))
		_append_fluted_tube(st, pts, rads, 5, 0.14, float(i) * 1.7)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "NaturalRootSupports"
	mi.mesh = st.commit()
	mi.material_override = _ch2_support_mat if is_nocturnal else _ch1_support_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 74.0
	mi.visibility_range_end_margin = 6.0
	parent.add_child(mi)
	return mi


static func _append_fluted_tube(
	st: SurfaceTool,
	pts: Array[Vector3],
	rads: Array[float],
	sides: int,
	flute_amp: float,
	flute_phase: float
) -> void:
	_append_fluted_tube_scaled_z(st, pts, rads, sides, flute_amp, flute_phase, 1.0)


static func _append_fluted_tube_scaled_z(
	st: SurfaceTool,
	pts: Array[Vector3],
	rads: Array[float],
	sides: int,
	flute_amp: float,
	flute_phase: float,
	z_scale: float
) -> void:
	var rings: Array = []
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var tangent: Vector3
		if i == 0:
			tangent = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tangent = (pts[i] - pts[i - 1]).normalized()
		else:
			tangent = (pts[i + 1] - pts[i - 1]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.DOWN
		var ref := Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var side_x := tangent.cross(ref).normalized()
		var side_z := side_x.cross(tangent).normalized()
		var ring: Array[Vector3] = []
		var r: float = rads[i]
		var t_along := float(i) / float(maxi(pts.size() - 1, 1))
		for s in range(sides):
			var ang := (float(s) / float(sides)) * TAU
			var flute := 1.0 + flute_amp * sin(ang * 3.0 + flute_phase + t_along * 2.0)
			var ox := side_x * (cos(ang) * r * flute)
			var oz := side_z * (sin(ang) * r * flute * z_scale)
			ring.append(p + ox + oz)
		rings.append(ring)

	var normals: Array = []
	for i in range(rings.size()):
		var nring: Array[Vector3] = []
		var ip := maxi(i - 1, 0)
		var inx := mini(i + 1, rings.size() - 1)
		var center: Vector3 = pts[i]
		for s in range(sides):
			var sp := (s - 1 + sides) % sides
			var sn := (s + 1) % sides
			var dp_s: Vector3 = rings[i][sn] - rings[i][sp]
			var dp_i: Vector3 = rings[inx][s] - rings[ip][s]
			var n := dp_s.cross(dp_i)
			if n.length_squared() < 0.00001:
				n = (rings[i][s] - center).normalized()
			else:
				n = n.normalized()
			if n.dot(rings[i][s] - center) < 0.0:
				n = -n
			nring.append(n)
		normals.append(nring)

	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var n0: Array = normals[i]
		var n1: Array = normals[i + 1]
		var v0 := float(i) / float(rings.size() - 1)
		var v1 := float(i + 1) / float(rings.size() - 1)
		for s in range(sides):
			var sn := (s + 1) % sides
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)
			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[sn]
			var p01: Vector3 = r1[s]
			var p11: Vector3 = r1[sn]

			st.set_color(Color(0.0, 0.0, 0.0, 1.0))
			st.set_normal(n0[s])
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(Color(0.0, 0.0, 0.0, 1.0))
			st.set_normal(n0[sn])
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_color(Color(0.0, 0.0, 0.0, 1.0))
			st.set_normal(n1[sn])
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_color(Color(0.0, 0.0, 0.0, 1.0))
			st.set_normal(n0[s])
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(Color(0.0, 0.0, 0.0, 1.0))
			st.set_normal(n1[sn])
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_color(Color(0.0, 0.0, 0.0, 1.0))
			st.set_normal(n1[s])
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)
