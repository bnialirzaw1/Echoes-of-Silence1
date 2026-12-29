class_name OrganicAncientTreeBuilder
extends RefCounted
## Unified Procedural Organic Ancient Tree Geometry Builder (Visual Update 02).
## Shared across every region of Chapter 01 (Emerald Forest) and Chapter 02 (Moonlit Silver Forest).
## Produces naturally grown ancient trees with:
## - Thick irregular curving trunks via cubic Hermite / Catmull-Rom splines (no cylinders)
## - Smooth analytic vertex normals across every ring and UV seam (zero faceting)
## - Large interconnected muscular buttress roots + mossy foundation collar extending deeply underground
## - Asymmetric overarching boughs with wide smoothly flared natural branch junctions
## - Gradually tapered living branches & curved fine twigs (no sharp triangles, no abruptly cut snags)
## - Rich rounded foliage anchor clouds for soft painterly canopy silhouettes.


static func build_tree(opts: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opts.get("seed", 101))

	var rg: Dictionary = EnvironmentConfig.ROOT_GROUNDING
	var tg: Dictionary = EnvironmentConfig.TREE_GEOMETRY
	var tree_height: float = float(opts.get("height", 11.5))
	var trunk_radius: float = float(opts.get("trunk_radius", 0.92))
	var lean_dir: float = float(opts.get("lean_dir", 1.0))
	var embed_depth: float = maxf(float(opts.get("embed_depth", rg["default_embed_depth"])), float(rg["min_embed_depth"]))
	var is_hero: bool = bool(opts.get("is_hero", false))
	var is_root_arch: bool = bool(opts.get("is_root_arch", false))
	var is_hollow: bool = bool(opts.get("is_hollow", false))
	var crown_spread: float = float(opts.get("crown_spread", 1.15))

	# Distinct organic silhouette archetypes per seed so no two nearby trees repeat!
	# 0 = Sweeping Overarching Ancient, 1 = Wide Gnarled Sentinel, 2 = S-Curve Leaning Elder, 3 = Twin-Forked Patriarch
	var silhouette_style: int = int(opts.get("silhouette_style", rng.randi_range(0, 3)))
	if is_root_arch:
		silhouette_style = 0
	elif is_hollow:
		silhouette_style = 1

	var st_trunk := SurfaceTool.new()
	st_trunk.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_branches := SurfaceTool.new()
	st_branches.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_moss := SurfaceTool.new()
	st_moss.begin(Mesh.PRIMITIVE_TRIANGLES)

	var leaf_anchors: Array[Dictionary] = []
	var hero_leaf_anchors: Array[Dictionary] = []
	var silk_anchors: Array[Vector3] = []

	# =========================================================================
	# 1. THICK IRREGULAR CURVING TRUNK (deep subterranean anchor -> living crown)
	# =========================================================================
	var trunk_sides: int = int(tg["trunk_sides_hero"]) if is_hero else int(tg["trunk_sides_std"])
	var above_segs: int = int(tg["above_segs_hero"]) if is_hero else int(tg["above_segs_std"])
	var sub_segs: int = int(tg["sub_segs"])

	var eff_rad := trunk_radius * (1.26 if is_hollow else 1.0)
	var lean_amt := lean_dir * tree_height * rng.randf_range(0.14, 0.28) * (1.42 if is_root_arch else 1.0)
	if silhouette_style == 2:
		lean_amt *= 1.18
	var mid_bow := -lean_dir * tree_height * rng.randf_range(0.06, 0.14) if silhouette_style == 2 else lean_dir * tree_height * rng.randf_range(0.04, 0.11)
	var curve_z := rng.randf_range(-0.75, 0.75)
	var gnarl_phase := rng.randf_range(0.0, TAU)
	var gnarl_freq := rng.randf_range(1.4, 2.3)
	var burl_t := rng.randf_range(0.28, 0.62)
	var burl_amp := rng.randf_range(0.07, 0.15)
	var burl_ang := rng.randf_range(0.0, TAU)
	var sub_drift_x := -lean_dir * rng.randf_range(0.28, 0.72)

	var full_pts: Array[Vector3] = []
	var full_rads: Array[float] = []
	var trunk_pts: Array[Vector3] = []
	var trunk_rads: Array[float] = []

	# Subterranean trunk continuation (preserves Update 01 grounding — zero horizontal cuts)
	var sub_ys := [-embed_depth, -embed_depth * 0.62, -embed_depth * 0.28, -1.15]
	for si in range(sub_segs):
		var st_t := float(si) / float(sub_segs)
		var y_sub: float = float(sub_ys[si])
		var sx_sub := sub_drift_x * pow(1.0 - st_t, 1.8)
		var sz_sub := sin((1.0 - st_t) * PI + gnarl_phase) * 0.24
		full_pts.append(Vector3(sx_sub, y_sub, sz_sub))
		var sub_flare := lerpf(1.28, 1.56, pow(st_t, 0.80))
		full_rads.append(eff_rad * sub_flare)

	# Above-ground thick irregular trunk spline (0 .. tree_height * 0.78; top forks naturally into primary leaders)
	var trunk_top_h := tree_height * (0.76 if silhouette_style == 3 else 0.84)
	var base_flare_str: float = float(tg["base_flare_strength"])
	var upper_taper_min: float = float(tg["upper_taper_min"])
	for i in range(above_segs + 1):
		var t := float(i) / float(above_segs)
		var y := t * trunk_top_h
		# Smooth S-curve + natural organic sway
		var s_curve := sin(t * PI) * mid_bow + pow(t, 1.38) * lean_amt
		var gnarl_x := sin(t * PI * gnarl_freq + gnarl_phase) * eff_rad * 0.34 * sin(t * PI)
		var gnarl_z := curve_z * pow(t, 1.25) + cos(t * PI * 1.45 + gnarl_phase) * eff_rad * 0.24 * t
		var pt := Vector3(s_curve + gnarl_x, y, gnarl_z)
		trunk_pts.append(pt)
		full_pts.append(pt)

		# Muscular organic root flare at base -> subtle natural taper -> smooth crown neck
		var base_flare := 1.0 + pow(maxf(0.0, 1.0 - t * 2.65), 2.15) * base_flare_str
		var mid_swell := 1.0 + exp(-pow((t - burl_t) / 0.14, 2.0)) * burl_amp
		var upper_taper := lerpf(1.0, upper_taper_min, pow(t, 0.86))
		if silhouette_style == 3 and t > 0.65:
			# Twin-forked patriarch thickens slightly right before splitting
			upper_taper *= 1.0 + sin(((t - 0.65) / 0.35) * PI) * 0.14
		var r := maxf(eff_rad * base_flare * mid_swell * upper_taper, 0.16)
		trunk_rads.append(r)
		full_rads.append(r)

	# Fluted root ribs near base smoothly relaxing into organic bark swells higher up
	var trunk_flutes: Array[float] = []
	for si in range(sub_segs):
		trunk_flutes.append(0.13)
	var base_flute: float = float(tg["base_flute_amp"])
	var upper_flute: float = float(tg["upper_flute_amp"])
	for i in range(above_segs + 1):
		var t := float(i) / float(above_segs)
		var f_amp := lerpf(base_flute, upper_flute, clampf(t * 1.45, 0.0, 1.0))
		trunk_flutes.append(f_amp)

	_append_smooth_organic_tube(
		st_trunk,
		full_pts,
		full_rads,
		trunk_flutes,
		trunk_sides,
		gnarl_phase,
		burl_ang,
		Color(0.0, 0.0, 0.0, 1.0),
		false
	)

	# =========================================================================
	# 2. LARGE INTERCONNECTED BUTTRESS ROOTS & MOSS-COVERED FOUNDATION MOUND
	# =========================================================================
	var root_count := rng.randi_range(int(rg["buttress_roots_hero_min"]), int(rg["buttress_roots_hero_max"])) if is_hero else rng.randi_range(int(rg["buttress_roots_std_min"]), int(rg["buttress_roots_std_max"]))
	for ri in range(root_count):
		var base_ang := (float(ri) / float(root_count)) * TAU + rng.randf_range(-0.26, 0.26)
		var r_dir := Vector3(cos(base_ang), 0.0, sin(base_ang) * 0.60).normalized()
		# Emphasize lateral roots along the camera X plane for rich silhouettes
		var lateral_boost := 1.0 + absf(r_dir.x) * 0.38
		var r_spread := eff_rad * rng.randf_range(2.5, 3.9) * lateral_boost
		var r_depth := embed_depth * rng.randf_range(0.45, 0.80)
		var arch_h := rng.randf_range(0.22, 0.52) * clampf(eff_rad / 0.85, 0.72, 1.42)
		var start_h := eff_rad * rng.randf_range(0.95, 1.45)

		var r_pts: Array[Vector3] = []
		var r_rads: Array[float] = []
		var r_flutes: Array[float] = []
		var r_segs := 10
		var wiggle_phase := rng.randf_range(0.0, TAU)
		for k in range(r_segs + 1):
			var kt := float(k) / float(r_segs)
			# Start deeply embedded inside the trunk core so junction is 100% seamless
			var horiz := eff_rad * 0.14 + r_spread * pow(kt, 0.78)
			var arch := sin(minf(kt * 1.55, 1.0) * PI) * arch_h * (1.0 - kt * 0.68)
			var y_r := lerpf(start_h, -r_depth, pow(kt, 1.42)) + arch
			var side_perp := Vector3(-r_dir.z, 0.0, r_dir.x)
			var wiggle := side_perp * (sin(kt * PI * 1.6 + wiggle_phase) * eff_rad * 0.30 * kt)
			r_pts.append(r_dir * horiz + Vector3(0.0, y_r, 0.0) + wiggle)
			# Wide muscular collar at trunk waist -> gradual organic taper into earth
			var collar := 1.0 + pow(maxf(0.0, 1.0 - kt * 3.0), 2.0) * 0.36
			r_rads.append(maxf(eff_rad * 0.52 * collar * lerpf(1.0, 0.24, pow(kt, 0.76)), 0.13))
			r_flutes.append(lerpf(0.10, 0.05, kt))

		_append_smooth_organic_tube(st_trunk, r_pts, r_rads, r_flutes, 8, float(ri) * 1.5 + gnarl_phase, burl_ang, Color(0.0, 0.0, 0.0, 1.0), false)

		# Secondary interconnected root fork branching off the main buttress root across the soil!
		if ri % 2 == 0 or is_hero:
			var fork_idx := 4
			var f_orig: Vector3 = r_pts[fork_idx]
			var f_rad: float = r_rads[fork_idx] * 0.74
			var f_ang := base_ang + (0.46 if ri % 2 == 0 else -0.46) + rng.randf_range(-0.14, 0.14)
			var f_dir := Vector3(cos(f_ang), 0.0, sin(f_ang) * 0.58).normalized()
			var f_len := r_spread * rng.randf_range(0.55, 0.82)
			var f_pts: Array[Vector3] = []
			var f_rads: Array[float] = []
			var f_flutes: Array[float] = []
			for fk in range(6):
				var fkt := float(fk) / 5.0
				var fp := f_orig + f_dir * (f_len * fkt) + Vector3(0.0, sin(fkt * PI) * 0.20 - pow(fkt, 1.35) * (r_depth * 0.52), 0.0)
				f_pts.append(fp)
				f_rads.append(maxf(f_rad * lerpf(1.08, 0.20, pow(fkt, 0.80)), 0.09))
				f_flutes.append(0.06)
			_append_smooth_organic_tube(st_trunk, f_pts, f_rads, f_flutes, 6, float(ri) * 2.3, burl_ang, Color(0.0, 0.0, 0.0, 1.0), false)

	# Sculpted low organic moss-covered foundation cushion hugging the root flare seamlessly
	_append_moss_foundation_mound(st_moss, eff_rad, gnarl_phase, rng)

	# =========================================================================
	# 3. ASYMMETRIC LIVING CROWN LEADERS & SWEEPING OVERARCHING BOUGHS
	#    (Smooth natural branch junctions, gradual tapering, zero cut stubs!)
	# =========================================================================
	var apex_pos: Vector3 = trunk_pts[above_segs]
	var apex_dir: Vector3 = (trunk_pts[above_segs] - trunk_pts[above_segs - 1]).normalized()
	var apex_rad: float = trunk_rads[above_segs]

	# 3A. Natural crown continuation: trunk smoothly forks into 2 asymmetric leader boughs
	var leader_count := 2
	for li in range(leader_count):
		var l_side := lean_dir if li == 0 else -lean_dir
		var l_dom := 1.16 if li == 0 else rng.randf_range(0.76, 1.00)
		var l_target_dir := Vector3(
			l_side * rng.randf_range(0.45, 0.88) * crown_spread,
			rng.randf_range(0.58, 0.94),
			rng.randf_range(-0.32, 0.34)
		).normalized()
		var l_len := tree_height * rng.randf_range(0.32, 0.46) * l_dom
		var l_rad := apex_rad * (0.86 if li == 0 else rng.randf_range(0.66, 0.78))
		var l_start := apex_pos - apex_dir * (apex_rad * 0.65)
		_grow_organic_bough(
			st_branches,
			rng,
			l_start,
			apex_dir,
			l_target_dir,
			l_len,
			l_rad,
			0,
			2 if (is_hero and li == 0) else 1,
			crown_spread,
			leaf_anchors,
			hero_leaf_anchors,
			silk_anchors,
			is_hero
		)

	# 3B. Sweeping asymmetric lateral boughs along upper/mid trunk (~50% fewer unnecessary branches for calm, clear silhouettes)
	var bough_count := 2 if is_root_arch else (3 if is_hero else 2)
	for bi in range(bough_count):
		var frac := float(bi) / float(maxi(bough_count - 1, 1))
		var attach_t := lerpf(0.50, 0.90, frac) + rng.randf_range(-0.04, 0.04)
		attach_t = clampf(attach_t, 0.46, 0.93)
		var idx_f := attach_t * float(above_segs)
		var i0 := clampi(int(floor(idx_f)), 0, above_segs - 1)
		var local_f := idx_f - float(i0)
		var attach_pos: Vector3 = trunk_pts[i0].lerp(trunk_pts[i0 + 1], local_f)
		var parent_dir: Vector3 = (trunk_pts[i0 + 1] - trunk_pts[i0]).normalized()
		var parent_r: float = lerpf(trunk_rads[i0], trunk_rads[i0 + 1], local_f)

		# Deliberately asymmetric left/right dominance (never mirrored!)
		var side := -1.0 if ((bi + silhouette_style) % 2 == 0) else 1.0
		if bi == 0:
			# Lowest sweeping overarching bough reaches strongly across the vista like the reference
			side = lean_dir
		var dominance := rng.randf_range(0.80, 1.24)
		if bi == 0:
			dominance = rng.randf_range(1.10, 1.32)

		var elev := lerpf(0.24, 0.68, frac) + rng.randf_range(-0.08, 0.12)
		var target_dir := Vector3(
			side * rng.randf_range(0.84, 1.20) * crown_spread,
			elev,
			rng.randf_range(-0.38, 0.36)
		).normalized()

		var b_len := tree_height * rng.randf_range(0.30, 0.46) * dominance * lerpf(1.08, 0.72, frac)
		var b_rad := parent_r * rng.randf_range(0.50, 0.64)
		# Recess deeply into trunk axis for a seamless flared organic branch junction
		var collar_start := attach_pos - target_dir * (parent_r * 0.55) - parent_dir * (parent_r * 0.25)

		_grow_organic_bough(
			st_branches,
			rng,
			collar_start,
			parent_dir,
			target_dir,
			b_len,
			b_rad,
			0,
			2 if (is_hero and bi == 0) else 1,
			crown_spread,
			leaf_anchors,
			hero_leaf_anchors,
			silk_anchors,
			is_hero
		)

	return {
		"trunk_mesh": st_trunk.commit(),
		"branch_mesh": st_branches.commit(),
		"moss_mound_mesh": st_moss.commit(),
		"trunk_pts": trunk_pts,
		"trunk_rads": trunk_rads,
		"leaf_anchors": leaf_anchors,
		"hero_leaf_anchors": hero_leaf_anchors,
		"silk_anchors": silk_anchors,
		"crown_origin": apex_pos,
		"silhouette_style": silhouette_style,
	}


static func _grow_organic_bough(
	st: SurfaceTool,
	rng: RandomNumberGenerator,
	start_pos: Vector3,
	parent_dir: Vector3,
	target_dir: Vector3,
	length: float,
	base_radius: float,
	depth: int,
	max_depth: int,
	crown_spread: float,
	leaf_anchors: Array[Dictionary],
	hero_leaf_anchors: Array[Dictionary],
	silk_anchors: Array[Vector3],
	is_hero: bool
) -> void:
	var segs := 8 if depth == 0 else (6 if depth == 1 else 4)
	var sides := 8 if depth == 0 else (6 if depth == 1 else 5)
	var b_seed := rng.randf()

	# Smooth organic curve: emerge closer to parent_dir at the collar, then sweep gracefully
	# into target_dir with natural gravity arc and gentle upward phototropic tip lift!
	var pts: Array[Vector3] = []
	var rads: Array[float] = []
	var flutes: Array[float] = []
	var cols: Array[Color] = []

	var cur_pos := start_pos
	# Initial direction blends parent tangent & target so junctions look naturally grown, never sharp!
	var emerge_dir := parent_dir.lerp(target_dir, 0.52).normalized()
	var cur_dir := emerge_dir
	var step_len := length / float(segs)
	var gnarl_phase := rng.randf_range(0.0, TAU)
	var side_axis := target_dir.cross(Vector3.UP)
	if side_axis.length_squared() < 0.01:
		side_axis = Vector3.FORWARD
	else:
		side_axis = side_axis.normalized()

	var horiz_factor := 1.0 - absf(target_dir.y)
	var sag_amp := (0.28 + 0.42 * horiz_factor) * (1.0 if depth == 0 else 0.72)
	var lift_amp := 0.34 + 0.16 * float(depth)

	var base_thick := 0.0 if depth == 0 else (0.22 if depth == 1 else 0.48)
	var tip_thick := 0.28 if depth == 0 else (0.56 if depth == 1 else 0.86)
	var base_thin := 0.0 if depth == 0 else (0.08 if depth == 1 else 0.38)
	var tip_thin := 0.12 if depth == 0 else (0.48 if depth == 1 else 0.92)

	var tip_radius := maxf(base_radius * rng.randf_range(0.14, 0.22), 0.024)

	for s in range(segs + 1):
		var t := float(s) / float(segs)
		pts.append(cur_pos)

		# Wide smoothly eased branch collar at junction (t = 0..0.28), then graceful gradual taper
		var r := lerpf(base_radius, tip_radius, pow(t, 0.82))
		if t < 0.28:
			var ct := 1.0 - (t / 0.28)
			var smooth_ct := ct * ct * (3.0 - 2.0 * ct)
			r *= 1.0 + smooth_ct * (0.42 if depth == 0 else 0.32)
		rads.append(maxf(r, 0.020))
		flutes.append(lerpf(0.11, 0.04, t) if depth == 0 else 0.05)

		var wind_curve := t * t
		cols.append(Color(
			lerpf(base_thick, tip_thick, wind_curve),
			lerpf(base_thin, tip_thin, wind_curve),
			b_seed,
			1.0
		))

		if s < segs:
			# Smoothly steer from emerge_dir -> target_dir -> graceful sweeping gravity arc -> phototropic upward curl
			var steer_t := clampf((t + 0.10) * 1.38, 0.0, 1.0)
			var desired := emerge_dir.lerp(target_dir, steer_t * steer_t * (3.0 - 2.0 * steer_t))
			var sag := Vector3(0.0, -sin(t * PI) * sag_amp * 0.62 + pow(t, 1.75) * lift_amp * 0.58, 0.0)
			var wave := side_axis * (sin(t * PI * 1.5 + gnarl_phase) * 0.16 * (1.0 - t * 0.25))
			cur_dir = (cur_dir.lerp(desired, 0.44) + (sag + wave) * (1.55 / float(segs))).normalized()
			cur_pos = cur_pos + cur_dir * step_len

	_append_smooth_organic_tube_colored(st, pts, rads, flutes, cols, sides, gnarl_phase, b_seed * TAU, true)

	# Record sparse hanging silk anchors along sweeping primary boughs (for Chapter 02)
	if depth == 0 and segs >= 5 and rng.randf() < 0.45:
		silk_anchors.append(pts[int(segs * 0.62)])

	# Spawn graceful asymmetric child branches (~50% fewer secondary twigs for uncluttered silhouettes)
	if depth < max_depth:
		var child_count := 2 if depth == 0 else 1
		for c in range(child_count):
			var attach_t := lerpf(0.42, 0.80, float(c) / float(maxi(child_count - 1, 1))) + rng.randf_range(-0.06, 0.06)
			attach_t = clampf(attach_t, 0.34, 0.85)
			var sf := attach_t * float(segs)
			var si := mini(int(sf), segs - 1)
			var lt := sf - float(si)
			var c_pos: Vector3 = pts[si].lerp(pts[si + 1], lt)
			var p_dir: Vector3 = (pts[si + 1] - pts[si]).normalized()
			var p_rad: float = lerpf(rads[si], rads[si + 1], lt)

			# Natural alternating fork angles (never rigid triangles!)
			var c_sign := -1.0 if ((c + depth) % 2 == 0) else 1.0
			var yaw := c_sign * rng.randf_range(0.38, 0.78)
			var pitch := rng.randf_range(-0.12, 0.38)
			var roll := c_sign * rng.randf_range(0.14, 0.38)
			var c_target := (Basis.from_euler(Vector3(pitch, yaw, roll)) * p_dir + Vector3(0.0, 0.24, 0.0)).normalized()
			var c_rad := maxf(p_rad * rng.randf_range(0.56, 0.72), 0.032)
			var c_len := length * rng.randf_range(0.46, 0.66)
			var c_start := c_pos - c_target * (p_rad * 0.45)

			_grow_organic_bough(
				st,
				rng,
				c_start,
				p_dir,
				c_target,
				c_len,
				c_rad,
				depth + 1,
				max_depth,
				crown_spread,
				leaf_anchors,
				hero_leaf_anchors,
				silk_anchors,
				is_hero
			)

	# Rounded organic foliage anchor clouds along outer limbs (~40% fewer overlapping mid-branch clusters)
	var tip_p: Vector3 = pts[segs]
	var tip_d: Vector3 = (pts[segs] - pts[segs - 1]).normalized()
	var mid_idx := maxi(1, int(float(segs) * 0.66))
	var mid_p: Vector3 = pts[mid_idx]
	var mid_d: Vector3 = (pts[mid_idx] - pts[mid_idx - 1]).normalized()

	var sun_val := clampf(0.48 + float(depth) * 0.20 + clampf(tip_d.y * 0.25, -0.1, 0.25), 0.22, 1.0)
	var base_scale := lerpf(1.65, 1.10, float(depth) / 2.0) * clampf(length / 4.2, 0.78, 1.48)

	leaf_anchors.append({
		"pos": tip_p,
		"dir": tip_d,
		"sun": sun_val,
		"scale": base_scale * rng.randf_range(0.95, 1.24),
		"depth": depth,
		"is_tip": true,
	})
	if depth == 0 and segs >= 6:
		leaf_anchors.append({
			"pos": mid_p + Vector3(0.0, 0.22, 0.0),
			"dir": mid_d,
			"sun": clampf(sun_val * 0.80, 0.18, 0.96),
			"scale": base_scale * rng.randf_range(0.86, 1.12),
			"depth": depth,
			"is_tip": false,
		})
	if is_hero and depth >= 1:
		hero_leaf_anchors.append({
			"pos": tip_p,
			"dir": tip_d,
			"sun": clampf(sun_val * 1.08, 0.30, 1.0),
		})


static func _append_moss_foundation_mound(
	st: SurfaceTool,
	eff_rad: float,
	phase: float,
	rng: RandomNumberGenerator
) -> void:
	## Sculpted low rounded mossy earth & root cushion hugging the tree's base so every trunk
	## emerges organically from a lush moss-covered foundation (never a sharp seam or bulbous collar).
	var rings_n := 7
	var sides := 14
	var mound_r := eff_rad * rng.randf_range(2.15, 2.65)
	var mound_h := eff_rad * rng.randf_range(0.28, 0.44)
	var grid: Array[Array] = []

	for ri in range(rings_n + 1):
		var t := float(ri) / float(rings_n)
		# Gentle sweeping root-collar apron tapering smoothly from inside the lower trunk down into the soil
		var rad := lerpf(eff_rad * 0.65, mound_r, pow(t, 0.78))
		var y := lerpf(mound_h, -eff_rad * 1.25, pow(t, 1.25)) + sin(t * PI) * eff_rad * 0.10
		var ring: Array[Vector3] = []
		for s in range(sides):
			var ang := (float(s) / float(sides)) * TAU
			var lobe := 1.0 + 0.12 * sin(ang * 3.0 + phase) + 0.07 * cos(ang * 5.0 - phase * 1.3)
			var rx := cos(ang) * rad * lobe
			var rz := sin(ang) * rad * lobe * 0.68
			var ry := y + 0.05 * eff_rad * sin(ang * 4.0 + phase + t * 1.8) * (1.0 - t * 0.4)
			ring.append(Vector3(rx, ry, rz))
		grid.append(ring)

	# Compute smooth analytic normals for the moss mound
	var norms: Array[Array] = []
	for ri in range(rings_n + 1):
		var nring: Array[Vector3] = []
		var r_prev := maxi(ri - 1, 0)
		var r_next := mini(ri + 1, rings_n)
		for s in range(sides):
			var sp := (s - 1 + sides) % sides
			var sn := (s + 1) % sides
			var dp_s: Vector3 = grid[ri][sn] - grid[ri][sp]
			var dp_r: Vector3 = grid[r_next][s] - grid[r_prev][s]
			var n := dp_r.cross(dp_s)
			if n.length_squared() < 0.00001:
				n = Vector3.UP
			else:
				n = n.normalized()
			if n.y < -0.25 and ri < rings_n:
				n = -n
			nring.append(n)
		norms.append(nring)

	for ri in range(rings_n):
		var v0 := float(ri) / float(rings_n)
		var v1 := float(ri + 1) / float(rings_n)
		for s in range(sides):
			var sn := (s + 1) % sides
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)

			var p00: Vector3 = grid[ri][s]
			var p10: Vector3 = grid[ri][sn]
			var p01: Vector3 = grid[ri + 1][s]
			var p11: Vector3 = grid[ri + 1][sn]

			var n00: Vector3 = norms[ri][s]
			var n10: Vector3 = norms[ri][sn]
			var n01: Vector3 = norms[ri + 1][s]
			var n11: Vector3 = norms[ri + 1][sn]

			var col := Color(0.0, 0.0, 0.0, 1.0)
			st.set_color(col)
			st.set_normal(n00)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(col)
			st.set_normal(n10)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_color(col)
			st.set_normal(n11)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_color(col)
			st.set_normal(n00)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(col)
			st.set_normal(n11)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_color(col)
			st.set_normal(n01)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)


static func _append_smooth_organic_tube(
	st: SurfaceTool,
	pts: Array[Vector3],
	rads: Array[float],
	flutes: Array[float],
	sides: int,
	flute_phase: float,
	burl_ang: float,
	vcol: Color,
	rounded_tip: bool
) -> void:
	var cols: Array[Color] = []
	cols.resize(pts.size())
	for i in range(pts.size()):
		cols[i] = vcol
	_append_smooth_organic_tube_colored(st, pts, rads, flutes, cols, sides, flute_phase, burl_ang, rounded_tip)


static func _append_smooth_organic_tube_colored(
	st: SurfaceTool,
	pts: Array[Vector3],
	rads: Array[float],
	flutes: Array[float],
	cols: Array[Color],
	sides: int,
	flute_phase: float,
	burl_ang: float,
	rounded_tip: bool
) -> void:
	var ring_count := pts.size()
	if ring_count < 2:
		return

	# Build twist-minimized parallel-transport frames along the spline so bark never pinches
	var rings: Array[Array] = []
	var tangents: Array[Vector3] = []
	var prev_right := Vector3.RIGHT

	for i in range(ring_count):
		var p: Vector3 = pts[i]
		var tangent: Vector3
		if i == 0:
			tangent = (pts[1] - pts[0]).normalized()
		elif i == ring_count - 1:
			tangent = (pts[i] - pts[i - 1]).normalized()
		else:
			tangent = (pts[i + 1] - pts[i - 1]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.UP
		tangents.append(tangent)

		var right: Vector3
		if i == 0:
			var ref := Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
			right = tangent.cross(ref).normalized()
		else:
			# Parallel transport previous right vector perpendicular to new tangent
			right = (prev_right - tangent * prev_right.dot(tangent))
			if right.length_squared() < 0.0001:
				var ref2 := Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
				right = tangent.cross(ref2).normalized()
			else:
				right = right.normalized()
		prev_right = right
		var bitan := right.cross(tangent).normalized()

		var r: float = rads[i]
		var f_amp: float = flutes[i] if i < flutes.size() else 0.08
		var t_along := float(i) / float(maxi(ring_count - 1, 1))
		var ring: Array[Vector3] = []
		for s in range(sides):
			var ang := (float(s) / float(sides)) * TAU
			# Gentle organic multi-harmonic bark fluting & subtle asymmetry (rounded, never spiky)
			var twist := t_along * 1.45
			var flute := 1.0 \
				+ f_amp * sin(ang * 3.0 + flute_phase + twist) \
				+ f_amp * 0.42 * cos(ang * 5.0 - flute_phase * 0.7 + twist * 0.6) \
				+ f_amp * 0.28 * sin(ang * 2.0 + burl_ang)
			var offset := (right * cos(ang) + bitan * sin(ang)) * (r * flute)
			ring.append(p + offset)
		rings.append(ring)

	# Compute exact smooth analytic vertex normals across every ring and UV seam!
	var normals: Array[Array] = []
	for i in range(ring_count):
		var nring: Array[Vector3] = []
		var ip := maxi(i - 1, 0)
		var inx := mini(i + 1, ring_count - 1)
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
			# Ensure normal always points outward from the spline centerline
			if n.dot(rings[i][s] - center) < 0.0:
				n = -n
			nring.append(n)
		normals.append(nring)

	# Emit smooth-shaded quads (guaranteed zero flat facets and zero UV-seam creases)
	for i in range(ring_count - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var n0: Array = normals[i]
		var n1: Array = normals[i + 1]
		var c0: Color = cols[i]
		var c1: Color = cols[i + 1]
		var v0 := float(i) / float(ring_count - 1)
		var v1 := float(i + 1) / float(ring_count - 1)
		for s in range(sides):
			var sn := (s + 1) % sides
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)

			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[sn]
			var p01: Vector3 = r1[s]
			var p11: Vector3 = r1[sn]

			var vn00: Vector3 = n0[s]
			var vn10: Vector3 = n0[sn]
			var vn01: Vector3 = n1[s]
			var vn11: Vector3 = n1[sn]

			st.set_color(c0)
			st.set_normal(vn00)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(c0)
			st.set_normal(vn10)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_color(c1)
			st.set_normal(vn11)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_color(c0)
			st.set_normal(vn00)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(c1)
			st.set_normal(vn11)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_color(c1)
			st.set_normal(vn01)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

	# Smooth rounded living tip dome (never a flat or jagged sawed-off cap)
	if rounded_tip:
		var last_idx := ring_count - 1
		var last_ring: Array = rings[last_idx]
		var last_norms: Array = normals[last_idx]
		var last_col: Color = cols[last_idx]
		var tip_dir: Vector3 = tangents[last_idx]
		var tip_center: Vector3 = pts[last_idx] + tip_dir * (rads[last_idx] * 0.95)
		for s in range(sides):
			var sn := (s + 1) % sides
			st.set_color(last_col)
			st.set_normal(last_norms[s])
			st.set_uv(Vector2(float(s) / float(sides), 1.0))
			st.add_vertex(last_ring[s])
			st.set_color(last_col)
			st.set_normal(last_norms[sn])
			st.set_uv(Vector2(float(s + 1) / float(sides), 1.0))
			st.add_vertex(last_ring[sn])
			st.set_color(last_col)
			st.set_normal(tip_dir)
			st.set_uv(Vector2(0.5, 1.0))
			st.add_vertex(tip_center)
