class_name OrganicPlatformBuilder
extends RefCounted
## Visual Update 06 — Natural Organic Platforms Builder (Chapter 01 & Chapter 02).
## Transforms platforms into rounded, moss-capped ancient root/wood/soil formations
## inspired by the green forest reference image while keeping all CollisionShape3D
## bounds, moving platform physics, and jump distances 100% unchanged.
##
## Uses cached, shared procedural meshes & strictly matte BarkMaterialHelper materials
## (METALLIC = 0.0, ROUGHNESS = 0.90..0.98) for locked 60 FPS in WebGL2.

static var _moss_cap_variants: Array[ArrayMesh] = []
static var _soil_belly_variants: Array[ArrayMesh] = []
static var _ch1_moss_mat: ShaderMaterial = null
static var _ch2_moss_mat: ShaderMaterial = null
static var _ch1_soil_mat: ShaderMaterial = null
static var _ch2_soil_mat: ShaderMaterial = null
static var _ch1_contact_mat: StandardMaterial3D = null
static var _ch2_contact_mat: StandardMaterial3D = null
static var _contact_tex: ImageTexture = null
static var _contact_plane: PlaneMesh = null


static var _plat_bark_cache: Dictionary = {}


static func get_platform_bark_material(is_ch2: bool, tint: Color = Color(0.84, 0.80, 0.72), is_slippery: bool = false) -> ShaderMaterial:
	# Quantize subtle tint into 3 natural buckets per chapter so hundreds of platforms share ShaderMaterials
	var bucket := int(round(clampf((tint.r + tint.g + tint.b) * 0.333, 0.4, 0.95) * 4.0)) % 3
	var key := "%d_%d_%d" % [1 if is_ch2 else 0, 1 if is_slippery else 0, bucket]
	if _plat_bark_cache.has(key):
		return _plat_bark_cache[key] as ShaderMaterial
	var cfg: Dictionary = EnvironmentConfig.get_platform_config(is_ch2)
	var bark_tint: Color = cfg["bark_albedo_tint"]
	var bucket_shift := (float(bucket) - 1.0) * 0.045
	var quant_tint := Color(
		clampf(0.84 + bucket_shift, 0.65, 0.98),
		clampf(0.82 + bucket_shift, 0.65, 0.98),
		clampf(0.76 + bucket_shift, 0.60, 0.98)
	)
	var mat := BarkMaterialHelper.create_bark_material({
		"is_hero_tree": false,
		"silver_bark_mix": float(cfg["silver_bark_mix"]),
		"albedo_tint": bark_tint.lerp(quant_tint, 0.22 if is_ch2 else 0.34),
		"moss_albedo": cfg["moss_albedo"],
		"moss_highlight": cfg["moss_highlight"],
		"soil_albedo": cfg["soil_albedo"],
		"soil_amount": 0.62 if is_ch2 else 0.64,
		"triplanar_scale": 0.32,
		"normal_strength": 0.22,
		"detail_normal_strength": 0.08,
		"ao_strength": 0.54 if is_ch2 else 0.52,
		"moss_amount": 0.72 if is_ch2 else 0.74,
		"wetness": 0.18 if (is_slippery and not is_ch2) else 0.06,
		"base_roughness": 0.88 if (is_slippery and not is_ch2) else float(cfg["bark_roughness"]),
		"caustic_strength": 0.06 if is_ch2 else 0.07,
		"cyan_bounce_strength": 0.14 if is_ch2 else 0.12,
		"gold_rim_strength": 0.16,
		"underside_cavity_ao": 0.34 if is_ch2 else 0.32,
		"humidity_moss_boost": 0.55 if is_ch2 else 0.56,
	})
	if mat != null:
		_plat_bark_cache[key] = mat
	return mat


static func get_moss_cap_material(is_ch2: bool) -> ShaderMaterial:
	_ensure_shared()
	return _ch2_moss_mat if is_ch2 else _ch1_moss_mat


static func get_soil_foundation_material(is_ch2: bool) -> ShaderMaterial:
	_ensure_shared()
	return _ch2_soil_mat if is_ch2 else _ch1_soil_mat


static func dress_platform(
	plat: Node3D,
	half_w: float,
	half_d: float,
	is_ch2: bool,
	seed_val: int,
	thickness: float = 0.68
) -> void:
	## Attaches purely-visual rounded organic moss cap, natural matte wood/soil
	## under-foundation, and soft contact shadows to any platform without touching
	## its CollisionShape3D, transform, or physics.
	if plat == null or not is_instance_valid(plat):
		return
	_ensure_shared()

	var root := plat.get_node_or_null("NaturalPlatformVisual") as Node3D
	if root != null:
		# Already built — just update materials if chapter reskinning occurred
		_update_materials(root, is_ch2)
		return

	root = Node3D.new()
	root.name = "NaturalPlatformVisual"
	plat.add_child(root)

	var v_idx := posmod(seed_val, _moss_cap_variants.size())
	var flip_x := -1.0 if ((seed_val / 3) % 2 == 1) else 1.0

	# 1. Thick rounded organic moss cap draping smoothly over platform edges
	var cap := MeshInstance3D.new()
	cap.name = "RoundedMossCap"
	cap.mesh = _moss_cap_variants[v_idx]
	cap.scale = Vector3(half_w * flip_x, clampf(thickness * 0.42, 0.22, 0.36), half_d)
	cap.position = Vector3(0.0, 0.015, 0.0)
	cap.material_override = _ch2_moss_mat if is_ch2 else _ch1_moss_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.visibility_range_end = 92.0
	cap.visibility_range_end_margin = 6.0
	root.add_child(cap)

	# 2. Rounded matte wooden & natural soil under-foundation
	var belly := MeshInstance3D.new()
	belly.name = "NaturalSoilFoundation"
	belly.mesh = _soil_belly_variants[v_idx]
	belly.scale = Vector3(half_w * 0.96 * flip_x, clampf(thickness, 0.46, 0.92), half_d * 0.94)
	belly.position = Vector3(0.0, -0.06, 0.0)
	belly.material_override = _ch2_soil_mat if is_ch2 else _ch1_soil_mat
	belly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	belly.visibility_range_end = 92.0
	belly.visibility_range_end_margin = 6.0
	root.add_child(belly)

	# 3. Soft feathered contact shadow along the mossy top seam (grounds foliage & props softly)
	var csh := MeshInstance3D.new()
	csh.name = "SoftContactShadow"
	csh.mesh = _contact_plane
	csh.scale = Vector3(half_w * 1.68, 1.0, half_d * 1.42)
	csh.position = Vector3(0.0, 0.035, 0.0)
	csh.material_override = _ch2_contact_mat if is_ch2 else _ch1_contact_mat
	csh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	csh.visibility_range_end = 68.0
	csh.visibility_range_end_margin = 5.0
	root.add_child(csh)


static func reskin_nocturnal(plat: Node3D) -> void:
	if plat == null or not is_instance_valid(plat):
		return
	_ensure_shared()
	var root := plat.get_node_or_null("NaturalPlatformVisual") as Node3D
	if root != null:
		_update_materials(root, true)


static func _update_materials(root: Node3D, is_ch2: bool) -> void:
	var cap := root.get_node_or_null("RoundedMossCap") as MeshInstance3D
	if cap != null:
		cap.material_override = _ch2_moss_mat if is_ch2 else _ch1_moss_mat
	var belly := root.get_node_or_null("NaturalSoilFoundation") as MeshInstance3D
	if belly != null:
		belly.material_override = _ch2_soil_mat if is_ch2 else _ch1_soil_mat
	var csh := root.get_node_or_null("SoftContactShadow") as MeshInstance3D
	if csh != null:
		csh.material_override = _ch2_contact_mat if is_ch2 else _ch1_contact_mat


static func _ensure_shared() -> void:
	if _moss_cap_variants.is_empty():
		for v in range(3):
			_moss_cap_variants.append(_build_rounded_moss_cap_mesh(v * 37 + 11))
			_soil_belly_variants.append(_build_organic_soil_belly_mesh(v * 53 + 29))

	var p1: Dictionary = EnvironmentConfig.get_platform_config(false)
	var p2: Dictionary = EnvironmentConfig.get_platform_config(true)

	if _ch1_moss_mat == null:
		_ch1_moss_mat = BarkMaterialHelper.create_root_material({
			"albedo_tint": p1["moss_cap_albedo_tint"],
			"moss_albedo": p1["moss_albedo"],
			"moss_highlight": p1["moss_highlight"],
			"soil_albedo": p1["soil_albedo"],
			"soil_amount": 0.12,
			"triplanar_scale": 0.36,
			"normal_strength": 0.12,
			"detail_normal_strength": 0.04,
			"moss_amount": 0.98,
			"humidity_moss_boost": 0.95,
			"wetness": 0.04,
			"base_roughness": float(p1["moss_roughness"]),
			"ao_strength": 0.45,
			"underside_cavity_ao": 0.28,
			"gold_rim_strength": 0.18,
			"cyan_bounce_strength": 0.10,
		})
	if _ch2_moss_mat == null:
		_ch2_moss_mat = BarkMaterialHelper.create_root_material({
			"silver_bark_mix": 1.0,
			"albedo_tint": p2["moss_cap_albedo_tint"],
			"moss_albedo": p2["moss_albedo"],
			"moss_highlight": p2["moss_highlight"],
			"soil_albedo": p2["soil_albedo"],
			"soil_amount": 0.14,
			"triplanar_scale": 0.36,
			"normal_strength": 0.12,
			"detail_normal_strength": 0.04,
			"moss_amount": 0.98,
			"humidity_moss_boost": 0.95,
			"wetness": 0.04,
			"base_roughness": float(p2["moss_roughness"]),
			"ao_strength": 0.46,
			"underside_cavity_ao": 0.28,
			"gold_rim_strength": 0.16,
			"cyan_bounce_strength": 0.14,
		})

	if _ch1_soil_mat == null:
		_ch1_soil_mat = BarkMaterialHelper.create_root_material({
			"albedo_tint": p1["soil_albedo_tint"],
			"moss_albedo": p1["moss_albedo"],
			"moss_highlight": p1["moss_highlight"],
			"soil_albedo": p1["soil_albedo"],
			"soil_amount": 0.76,
			"triplanar_scale": 0.34,
			"normal_strength": 0.22,
			"detail_normal_strength": 0.08,
			"moss_amount": 0.42,
			"humidity_moss_boost": 0.36,
			"wetness": 0.06,
			"base_roughness": float(p1["soil_roughness"]),
			"ao_strength": 0.52,
			"underside_cavity_ao": 0.34,
			"gold_rim_strength": 0.12,
			"cyan_bounce_strength": 0.12,
		})
	if _ch2_soil_mat == null:
		_ch2_soil_mat = BarkMaterialHelper.create_root_material({
			"silver_bark_mix": 1.0,
			"albedo_tint": p2["soil_albedo_tint"],
			"moss_albedo": p2["moss_albedo"],
			"moss_highlight": p2["moss_highlight"],
			"soil_albedo": p2["soil_albedo"],
			"soil_amount": 0.72,
			"triplanar_scale": 0.34,
			"normal_strength": 0.22,
			"detail_normal_strength": 0.08,
			"moss_amount": 0.44,
			"humidity_moss_boost": 0.36,
			"wetness": 0.06,
			"base_roughness": float(p2["soil_roughness"]),
			"ao_strength": 0.52,
			"underside_cavity_ao": 0.34,
			"gold_rim_strength": 0.14,
			"cyan_bounce_strength": 0.14,
		})

	if _contact_tex == null:
		var sz := 64
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var half := float(sz - 1) * 0.5
		for y in range(sz):
			for x in range(sz):
				var dx := (float(x) - half) / half
				var dy := (float(y) - half) / half
				# Soft rounded-pill radial falloff for natural contact shadow
				var d := sqrt(dx * dx * 0.78 + dy * dy * 1.12)
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = a * a * (3.0 - 2.0 * a)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		_contact_tex = ImageTexture.create_from_image(img)

	if _contact_plane == null:
		_contact_plane = PlaneMesh.new()
		_contact_plane.size = Vector2(1.0, 1.0)

	if _ch1_contact_mat == null:
		_ch1_contact_mat = StandardMaterial3D.new()
		_ch1_contact_mat.albedo_texture = _contact_tex
		_ch1_contact_mat.albedo_color = p1["contact_shadow_color"]
		_ch1_contact_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ch1_contact_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ch1_contact_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_ch1_contact_mat.render_priority = -3

	if _ch2_contact_mat == null:
		_ch2_contact_mat = StandardMaterial3D.new()
		_ch2_contact_mat.albedo_texture = _contact_tex
		_ch2_contact_mat.albedo_color = p2["contact_shadow_color"]
		_ch2_contact_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ch2_contact_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ch2_contact_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_ch2_contact_mat.render_priority = -3


static func _build_rounded_moss_cap_mesh(seed_val: int) -> ArrayMesh:
	## Smooth, pillowy, organically rounded moss cushion cap spanning [-1..1] in X/Z
	## with scalloped overhanging edges draping down to y = -0.85 (scaled by thickness).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var phase_a := float(seed_val) * 0.73
	var phase_b := float(seed_val) * 1.37
	var rings := 5
	var segs := 20

	# Concentric superellipse rings from center crown (r=0) -> rounded shoulder -> draped moss skirt
	var ring_verts: Array = []
	for r_idx in range(rings + 1):
		var rt := float(r_idx) / float(rings)
		var ring: Array[Vector3] = []
		for s_idx in range(segs):
			var ang := (float(s_idx) / float(segs)) * TAU
			var ca := cos(ang)
			var sa := sin(ang)
			# Superellipse rounded rectangle silhouette (organic pillowy corners, never boxy!)
			var sx := signf(ca) * pow(absf(ca), 0.62)
			var sz := signf(sa) * pow(absf(sa), 0.68)

			var scallop := 1.0 + 0.055 * sin(ang * 5.0 + phase_a) + 0.035 * cos(ang * 8.0 + phase_b)
			var rad: float
			var y_h: float
			if rt <= 0.62:
				# Gentle domed velvety moss top
				var top_t := rt / 0.62
				rad = top_t * 0.96 * scallop
				var mound := 0.22 * (1.0 - top_t * top_t)
				var ripple := 0.045 * sin(sx * 3.8 + phase_a) * cos(sz * 2.6 + phase_b) * (1.0 - top_t * 0.35)
				y_h = 0.04 + mound + ripple
			elif rt <= 0.84:
				# Smooth rounded shoulder curling softly over platform edge
				var sh_t := (rt - 0.62) / 0.22
				rad = lerpf(0.96, 1.055, sin(sh_t * PI * 0.5)) * scallop
				var overhang_wave := 0.08 * sin(ang * 6.0 + phase_b)
				y_h = lerpf(0.04, -0.34, sh_t * sh_t) + overhang_wave * sh_t
			else:
				# Soft tucked moss skirt curving slightly inward onto the wooden/soil foundation
				var sk_t := (rt - 0.84) / 0.16
				rad = lerpf(1.055, 0.94, sk_t) * scallop
				var drape := 0.18 * (0.5 + 0.5 * sin(ang * 7.0 + phase_a)) + 0.10 * sin(ang * 11.0 + phase_b)
				y_h = lerpf(-0.34, -0.78 - drape, sk_t)

			ring.append(Vector3(sx * rad, y_h, sz * rad))
		ring_verts.append(ring)

	for r_idx in range(rings):
		var r0: Array = ring_verts[r_idx]
		var r1: Array = ring_verts[r_idx + 1]
		var v0 := float(r_idx) / float(rings)
		var v1 := float(r_idx + 1) / float(rings)
		for s_idx in range(segs):
			var sn := (s_idx + 1) % segs
			var u0 := float(s_idx) / float(segs)
			var u1 := float(s_idx + 1) / float(segs)
			var p00: Vector3 = r0[s_idx]
			var p10: Vector3 = r0[sn]
			var p01: Vector3 = r1[s_idx]
			var p11: Vector3 = r1[sn]

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

	st.generate_normals()
	return st.commit()


static func _build_organic_soil_belly_mesh(seed_val: int) -> ArrayMesh:
	## Rounded earthy soil & ancient wooden under-foundation curving organically beneath
	## the moss cap so every platform reads as solid natural roots, matte wood & terrain.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var phase_a := float(seed_val) * 0.91
	var phase_b := float(seed_val) * 1.63
	var rings := 5
	var segs := 18

	var profile_r := [0.96, 1.00, 0.88, 0.64, 0.34, 0.04]
	var profile_y := [0.0, -0.22, -0.50, -0.78, -0.98, -1.08]

	var ring_verts: Array = []
	for r_idx in range(rings + 1):
		var pr: float = float(profile_r[r_idx])
		var py: float = float(profile_y[r_idx])
		var ring: Array[Vector3] = []
		for s_idx in range(segs):
			var ang := (float(s_idx) / float(segs)) * TAU
			var ca := cos(ang)
			var sa := sin(ang)
			var sx := signf(ca) * pow(absf(ca), 0.66)
			var sz := signf(sa) * pow(absf(sa), 0.72)
			var gnarl := 1.0 + 0.07 * sin(ang * 4.0 + phase_a + float(r_idx) * 0.55) + 0.04 * cos(ang * 7.0 + phase_b)
			var y_wobble := 0.06 * sin(ang * 3.0 + phase_b) * (float(r_idx) / float(rings))
			ring.append(Vector3(sx * pr * gnarl, py + y_wobble, sz * pr * gnarl))
		ring_verts.append(ring)

	for r_idx in range(rings):
		var r0: Array = ring_verts[r_idx]
		var r1: Array = ring_verts[r_idx + 1]
		var v0 := float(r_idx) / float(rings)
		var v1 := float(r_idx + 1) / float(rings)
		for s_idx in range(segs):
			var sn := (s_idx + 1) % segs
			var u0 := float(s_idx) / float(segs)
			var u1 := float(s_idx + 1) / float(segs)
			var p00: Vector3 = r0[s_idx]
			var p10: Vector3 = r0[sn]
			var p01: Vector3 = r1[s_idx]
			var p11: Vector3 = r1[sn]

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

	st.generate_normals()
	return st.commit()
