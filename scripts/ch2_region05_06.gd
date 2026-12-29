class_name Ch2Region0506
extends RefCounted
## Sections 16 & 17 dedicated setpieces & interactive mechanics for Chapter 02:
## - Region 05 ("The Mirror Lake" — «دریاچه‌ی آینه»):
##   * Perfect dark mirror lake surface reflecting a gigantic silver moon & reflected-only structures
##   * Ch2ReflectedPlatform: visible upside-down in the lake reflection; solidifies above water in Memory Vision
##   * Ch2ReversedMirrorMechanism: ancient mirror dial moving linked platforms/gates in opposite directions
##   * Ch2MovingMoonlightReflection: gliding moonlight beams & reflections forming moving stepping bridges
##   * Ch2MirrorSpirit: enemy imitating Lumi's recent movement history with a short delay
##   * Ch2MirrorSealPad: optional puzzle pad activated by luring a Mirror Spirit via movement history
##   * Ch2LakeReflectionSpot: peaceful interactive lakeside moment where Lumi touches her reflection,
##     and her reflection briefly continues moving after Lumi becomes still (with no explanation)
## - Region 06 ("The Flooded Cathedral" — «کلیسای غرق‌شده»):
##   * Enormous abandoned gothic cathedral backdrop (broken windows, luminous marble, overgrown roots, hanging silk curtains)
##   * Ch2CathedralWaterSystem & Ch2CathedralFloodgate: 3 independently controlled floodgates raising/lowering silver water
##   * Ch2FloatingCathedralPlatform: buoyant marble rafts riding the live water surface
##   * Ch2LowerCathedralSeal: glowing floor seal beneath the altar unlocked by defeating The Mirror Warden
##   * Ch2MirrorWardenBoss & Ch2WardenDuplicate: MINI-BOSS 02 ("The Mirror Warden" — «نگهبان آینه»)
##     emerging from water with delayed reflection attacks & physical-vs-duplicate Memory Vision mechanic.


# ==============================================================================
# REGION 05 FACTORY HELPERS
# ==============================================================================

static func create_mirror_lake_surface(center: Vector3, width: float = 248.0, depth: float = 24.0) -> Node3D:
	var root := Node3D.new()
	root.name = "MirrorLakeSurface"
	root.position = center

	# Deep dark mirror base beneath surface for infinite obsidian depth
	var abyss := MeshInstance3D.new()
	var apm := PlaneMesh.new()
	apm.size = Vector2(width, depth)
	abyss.mesh = apm
	abyss.position = Vector3(0.0, -4.8, 0.0)
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(0.015, 0.018, 0.048, 1.0)
	amat.roughness = 0.95
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	abyss.material_override = amat
	abyss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(abyss)

	# Translucent glass-mirror surface plane (so reflected structures beneath shine clearly through!)
	var surf := MeshInstance3D.new()
	var spm := PlaneMesh.new()
	spm.size = Vector2(width, depth)
	surf.mesh = spm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.07, 0.11, 0.22, 0.56)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.roughness = 0.04
	smat.metallic = 0.72
	smat.emission_enabled = true
	smat.emission = Color(0.18, 0.26, 0.44)
	smat.emission_energy_multiplier = 0.35
	surf.material_override = smat
	surf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(surf)

	# Crisp luminous silver-glass horizon sheen line along the front shoreline
	var edge := MeshInstance3D.new()
	var ebm := BoxMesh.new()
	ebm.size = Vector3(width, 0.04, 0.28)
	edge.mesh = ebm
	edge.position = Vector3(0.0, 0.02, 0.9)
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(0.86, 0.93, 1.0, 0.62)
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emat.emission_enabled = true
	emat.emission = Color(0.82, 0.92, 1.0)
	emat.emission_energy_multiplier = 1.6
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.material_override = emat
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(edge)

	return root


static func create_gigantic_silver_moon(pos: Vector3, water_y: float = 5.0, radius: float = 7.6) -> Node3D:
	## Gigantic luminous silver moon hanging above the Mirror Lake + its perfect mirrored reflection below!
	var root := _Ch2MoonShimmer.new()
	root.name = "GiganticSilverMoon"
	root.position = pos

	var moon_mat := StandardMaterial3D.new()
	moon_mat.albedo_color = Color(0.95, 0.97, 1.0)
	moon_mat.emission_enabled = true
	moon_mat.emission = Color(0.90, 0.95, 1.0)
	moon_mat.emission_energy_multiplier = 2.15
	moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(0.76, 0.88, 1.0, 0.22)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo_mat.emission_enabled = true
	halo_mat.emission = Color(0.72, 0.86, 1.0)
	halo_mat.emission_energy_multiplier = 1.4
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Sky Moon Disc
	var disc := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 28
	sm.rings = 14
	disc.mesh = sm
	disc.scale = Vector3(1.0, 1.0, 0.16)
	disc.material_override = moon_mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)

	# Outer atmospheric silver corona
	var halo := MeshInstance3D.new()
	var htm := TorusMesh.new()
	htm.inner_radius = radius * 0.98
	htm.outer_radius = radius * 1.38
	htm.rings = 28
	halo.mesh = htm
	halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	halo.material_override = halo_mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	root.halo_mesh = halo

	# Subtle crescent/crater shadows on the silver moon face
	var crater_mat := StandardMaterial3D.new()
	crater_mat.albedo_color = Color(0.76, 0.82, 0.94, 0.42)
	crater_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crater_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var craters := [
		[Vector3(-2.4, 2.2, 1.25), 1.6],
		[Vector3(2.8, -1.4, 1.25), 2.1],
		[Vector3(-0.6, -3.0, 1.25), 1.25],
	]
	for c in craters:
		var cm := MeshInstance3D.new()
		var csp := SphereMesh.new()
		csp.radius = float(c[1])
		csp.height = float(c[1]) * 2.0
		cm.mesh = csp
		cm.position = c[0]
		cm.scale = Vector3(1.0, 1.0, 0.12)
		cm.material_override = crater_mat
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cm)

	# Mirrored Moon Reflection beneath the lake surface (symmetrical across water_y!)
	var dy := pos.y - water_y
	var refl_y := -2.0 * dy
	var refl_disc := MeshInstance3D.new()
	refl_disc.mesh = sm
	refl_disc.position = Vector3(0.0, refl_y, 0.0)
	refl_disc.scale = Vector3(1.02, 0.96, 0.16)
	var refl_mat := StandardMaterial3D.new()
	refl_mat.albedo_color = Color(0.84, 0.92, 1.0, 0.62)
	refl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	refl_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	refl_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	refl_mat.emission_enabled = true
	refl_mat.emission = Color(0.76, 0.88, 1.0)
	refl_mat.emission_energy_multiplier = 1.65
	refl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	refl_disc.material_override = refl_mat
	refl_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(refl_disc)
	root.refl_mesh = refl_disc

	# Shimmering vertical moonbeam reflection path on the lake surface
	var path := MeshInstance3D.new()
	var pqm := QuadMesh.new()
	pqm.size = Vector2(radius * 2.2, 12.0)
	path.mesh = pqm
	path.position = Vector3(0.0, -dy + 0.06, 12.5)
	path.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.86, 0.94, 1.0, 0.24)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	pmat.emission_enabled = true
	pmat.emission = Color(0.82, 0.92, 1.0)
	pmat.emission_energy_multiplier = 1.5
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	path.material_override = pmat
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(path)

	return root


static func create_reflected_only_structure(pos: Vector3, kind: int = 0) -> Node3D:
	## Spectral upside-down structures visible ONLY in the Mirror Lake reflection beneath water_y,
	## absent from the physical sky above — evoking a hidden sunken mirror world.
	var root := Node3D.new()
	root.name = "ReflectedOnlyStructure"
	root.position = pos

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.84, 1.0, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.emission_enabled = true
	mat.emission = Color(0.66, 0.82, 1.0) if (kind % 2 == 0) else Color(0.80, 0.72, 1.0)
	mat.emission_energy_multiplier = 1.35
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	if kind % 3 == 0:
		# Inverted Gothic Arch & Spire
		for sx in [-2.6, 2.6]:
			var col := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.28
			cy.bottom_radius = 0.20
			cy.height = 6.4
			col.mesh = cy
			col.position = Vector3(sx, -3.2, 0.0)
			col.material_override = mat
			col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(col)
		var arch := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 2.2
		tm.outer_radius = 2.55
		arch.mesh = tm
		arch.position = Vector3(0.0, -5.8, 0.0)
		arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		arch.material_override = mat
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(arch)
		var spire := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(2.2, 3.8, 1.2)
		spire.mesh = pr
		spire.position = Vector3(0.0, -8.8, 0.0)
		spire.rotation_degrees = Vector3(0.0, 0.0, 180.0)
		spire.material_override = mat
		spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(spire)
	elif kind % 3 == 1:
		# Inverted Floating Pavilion & Hanging Lanterns
		var deck := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(7.6, 0.35, 2.4)
		deck.mesh = bm
		deck.position = Vector3(0.0, -2.4, 0.0)
		deck.material_override = mat
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(deck)
		for lx in [-3.0, 0.0, 3.0]:
			var orb := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.34
			sp.height = 0.68
			orb.mesh = sp
			orb.position = Vector3(lx, -4.6, 0.0)
			orb.material_override = mat
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(orb)
	else:
		# Inverted Colonnade Bridge & Crescent Crest
		var span := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(9.4, 0.42, 2.0)
		span.mesh = sbm
		span.position = Vector3(0.0, -3.6, 0.0)
		span.material_override = mat
		span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(span)
		var ring := MeshInstance3D.new()
		var rtm := TorusMesh.new()
		rtm.inner_radius = 1.4
		rtm.outer_radius = 1.62
		ring.mesh = rtm
		ring.position = Vector3(0.0, -6.2, 0.0)
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ring.material_override = mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)

	return root


static func create_reflected_platform(pos: Vector3, water_y: float = 5.0, width: float = 4.8) -> Ch2ReflectedPlatform:
	var p := Ch2ReflectedPlatform.new()
	p.position = pos
	p.water_y = water_y
	p.platform_width = width
	return p


static func create_reversed_mirror_mechanism(dial_pos: Vector3, plat_a_pos: Vector3, plat_b_pos: Vector3, shift_y: float = 3.2, mech_id: String = "mirror_mech_1") -> Ch2ReversedMirrorMechanism:
	var m := Ch2ReversedMirrorMechanism.new()
	m.position = dial_pos
	m.plat_a_offset = plat_a_pos - dial_pos
	m.plat_b_offset = plat_b_pos - dial_pos
	m.shift_y = shift_y
	m.mech_id = mech_id
	return m


static func create_moving_moonlight_reflection(pos: Vector3, offset: Vector3, speed: float = 0.78, water_y: float = 5.0, width: float = 4.4) -> Ch2MovingMoonlightReflection:
	var m := Ch2MovingMoonlightReflection.new()
	m.position = pos
	m.move_offset = offset
	m.move_speed = speed
	m.water_y = water_y
	m.platform_width = width
	return m


static func create_mirror_spirit(pos: Vector3, delay_sec: float = 0.95, patrol_r: float = 11.0) -> Ch2MirrorSpirit:
	var s := Ch2MirrorSpirit.new()
	s.position = pos
	s.imitation_delay = delay_sec
	s.patrol_range = patrol_r
	return s


static func create_mirror_seal_pad(pos: Vector3, pad_id: String, reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null) -> Ch2MirrorSealPad:
	var p := Ch2MirrorSealPad.new()
	p.position = pos
	p.pad_id = pad_id
	p.reward_bridge = reward_bridge
	return p


static func create_lake_reflection_spot(pos: Vector3, water_y: float = 5.0) -> Ch2LakeReflectionSpot:
	var s := Ch2LakeReflectionSpot.new()
	s.position = pos
	s.water_y = water_y
	return s


# ==============================================================================
# REGION 06 FACTORY HELPERS
# ==============================================================================

static func create_flooded_cathedral_backdrop(start_x: float, end_x: float, floor_y: float) -> Node3D:
	## Enormous abandoned cathedral partially submerged beneath silver water:
	## luminous marble columns, broken gothic windows, overgrown ancient roots, and hanging silk curtains.
	var root := Node3D.new()
	root.name = "FloodedCathedralBackdrop"

	var marble := StandardMaterial3D.new()
	marble.albedo_color = Color(0.68, 0.74, 0.86)
	marble.roughness = 0.88
	marble.metallic = 0.0
	marble.metallic_specular = 0.08
	marble.emission_enabled = true
	marble.emission = Color(0.24, 0.30, 0.46)
	marble.emission_energy_multiplier = 0.32

	var dark_marble := StandardMaterial3D.new()
	dark_marble.albedo_color = Color(0.18, 0.21, 0.32)
	dark_marble.metallic = 0.0
	dark_marble.roughness = 0.88
	dark_marble.metallic_specular = 0.08

	var glass_shard := StandardMaterial3D.new()
	glass_shard.albedo_color = Color(0.72, 0.88, 1.0, 0.52)
	glass_shard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_shard.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glass_shard.emission_enabled = true
	glass_shard.emission = Color(0.66, 0.86, 1.0)
	glass_shard.emission_energy_multiplier = 1.65
	glass_shard.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var root_mat := BarkMaterialHelper.create_root_material({
		"silver_bark_mix": 0.94,
		"albedo_tint": Color(0.74, 0.78, 0.90),
		"moss_albedo": Color(0.20, 0.26, 0.46),
		"moss_amount": 0.48,
	})

	# Back nave wall & vaulted upper ribs
	var span := end_x - start_x
	var mid_x := (start_x + end_x) * 0.5
	var back_wall := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(span, 24.0, 1.2)
	back_wall.mesh = bbm
	back_wall.position = Vector3(mid_x, floor_y + 9.0, -7.8)
	back_wall.material_override = dark_marble
	back_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back_wall.visibility_range_end = 115.0
	root.add_child(back_wall)

	var x := start_x + 12.0
	var idx := 0
	while x < end_x - 8.0:
		# Tall luminous marble gothic pillar
		var col := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.68
		cy.bottom_radius = 0.86
		cy.height = 22.0
		cy.radial_segments = 12
		col.mesh = cy
		col.position = Vector3(x, floor_y + 8.5, -4.4)
		col.material_override = marble
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		col.visibility_range_end = 105.0
		root.add_child(col)

		# Pointed gothic ceiling rib arch
		var arch := MeshInstance3D.new()
		var atm := TorusMesh.new()
		atm.inner_radius = 5.4
		atm.outer_radius = 5.95
		arch.mesh = atm
		arch.position = Vector3(x + 9.5, floor_y + 15.2, -4.4)
		arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		arch.material_override = marble
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arch.visibility_range_end = 105.0
		root.add_child(arch)

		# Elegant broken gothic lancet window between pillars with shattered glowing stained glass
		var win_x := x + 9.5
		var win_frame := MeshInstance3D.new()
		var wbm := BoxMesh.new()
		wbm.size = Vector3(4.6, 11.5, 0.35)
		win_frame.mesh = wbm
		win_frame.position = Vector3(win_x, floor_y + 10.6, -6.9)
		win_frame.material_override = glass_shard
		win_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		win_frame.visibility_range_end = 100.0
		root.add_child(win_frame)

		# Rose window medallion above lancet
		var rose := MeshInstance3D.new()
		var rtm := TorusMesh.new()
		rtm.inner_radius = 1.65
		rtm.outer_radius = 2.05
		rose.mesh = rtm
		rose.position = Vector3(win_x, floor_y + 17.5, -6.7)
		rose.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rose.material_override = marble
		rose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rose.visibility_range_end = 100.0
		root.add_child(rose)

		# Volumetric silver moonbeam streaming diagonally through the broken gothic window
		if idx % 2 == 0:
			root.add_child(Ch2EnvironmentProps.create_volumetric_moonbeam(
				Vector3(win_x + 2.4, floor_y + 10.2, -3.6),
				9.5, 22.0, -24.0, 600 + idx
			))

		# Hanging billowing silk curtains draped from the cathedral vaults
		root.add_child(Ch2EnvironmentProps.create_hanging_silk_curtain(
			Vector3(x + 3.2, floor_y + 17.4, -2.8), 3.6, 11.2, 650 + idx
		))

		# Overgrown ancient silver-white roots creeping across marble columns
		var root_vine := MeshInstance3D.new()
		var rcy := CylinderMesh.new()
		rcy.top_radius = 0.16
		rcy.bottom_radius = 0.42
		rcy.height = 14.5
		rcy.radial_segments = 8
		root_vine.mesh = rcy
		root_vine.position = Vector3(x + (0.6 if idx % 2 == 0 else -0.6), floor_y + 5.6, -3.6)
		root_vine.rotation_degrees = Vector3(8.0, 0.0, 14.0 if idx % 2 == 0 else -14.0)
		root_vine.material_override = root_mat
		root_vine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_vine.visibility_range_end = 95.0
		root.add_child(root_vine)

		x += 19.0
		idx += 1

	# Grand Luminous Marble Cathedral Altar at x = 1298, y = 4.6
	var altar := Node3D.new()
	altar.name = "CathedralMarbleAltar"
	altar.position = Vector3(1298.0, 4.6, -2.0)
	root.add_child(altar)

	var dais := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(9.0, 0.9, 3.8)
	dais.mesh = dbm
	dais.position = Vector3(0.0, 0.45, 0.0)
	dais.material_override = marble
	dais.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	altar.add_child(dais)

	var table := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(4.6, 1.6, 2.2)
	table.mesh = tbm
	table.position = Vector3(0.0, 1.7, 0.0)
	table.material_override = marble
	table.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	altar.add_child(table)

	var altar_lt := OmniLight3D.new()
	altar_lt.light_color = Color(0.84, 0.94, 1.0)
	altar_lt.light_energy = 1.45
	altar_lt.omni_range = 14.0
	altar_lt.light_cull_mask = 1
	altar_lt.position = Vector3(0.0, 3.2, 1.2)
	altar.add_child(altar_lt)

	return root


static func create_cathedral_water_system(center_x: float, span_width: float, base_water_y: float = 2.6) -> Ch2CathedralWaterSystem:
	var ws := Ch2CathedralWaterSystem.new()
	ws.position = Vector3(center_x, base_water_y, 0.0)
	ws.span_width = span_width
	ws.base_water_y = base_water_y
	return ws


static func create_floodgate(pos: Vector3, gate_index: int, gate_name_fa: String, delta_y: float, water_sys: Ch2CathedralWaterSystem) -> Ch2CathedralFloodgate:
	var fg := Ch2CathedralFloodgate.new()
	fg.position = pos
	fg.gate_index = gate_index
	fg.gate_name_fa = gate_name_fa
	fg.water_delta_y = delta_y
	fg.water_system = water_sys
	return fg


static func create_floating_platform(pos: Vector3, width: float, water_sys: Ch2CathedralWaterSystem, min_y: float = -0.8, max_y: float = 9.5) -> Ch2FloatingCathedralPlatform:
	var fp := Ch2FloatingCathedralPlatform.new()
	fp.position = pos
	fp.platform_width = width
	fp.water_system = water_sys
	fp.min_y = min_y
	fp.max_y = max_y
	return fp


static func create_lower_cathedral_seal(pos: Vector3, water_sys: Ch2CathedralWaterSystem) -> Ch2LowerCathedralSeal:
	var s := Ch2LowerCathedralSeal.new()
	s.position = pos
	s.water_system = water_sys
	return s


static func create_mirror_warden_boss(pos: Vector3, seal_node: Ch2LowerCathedralSeal = null) -> Ch2MirrorWardenBoss:
	var b := Ch2MirrorWardenBoss.new()
	b.position = pos
	b.lower_cathedral_seal = seal_node
	return b


# ==============================================================================
# REGION 05 CLASSES
# ==============================================================================

class _Ch2MoonShimmer extends Node3D:
	var halo_mesh: MeshInstance3D = null
	var refl_mesh: MeshInstance3D = null
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if halo_mesh != null:
			var sc := 1.0 + sin(_t * 0.9) * 0.03
			halo_mesh.scale = Vector3(sc, sc, 1.0)
		if refl_mesh != null:
			refl_mesh.scale.x = 1.02 + sin(_t * 1.4) * 0.035


class Ch2ReflectedPlatform extends StaticBody3D:
	## Visible upside-down beneath the mirror lake surface even when hidden above!
	## Activating Memory Vision (V) materializes its solid golden-silver physical twin above the water.
	var water_y: float = 5.0
	var platform_width: float = 4.8

	var _col: CollisionShape3D
	var _upper_mesh: MeshInstance3D
	var _upper_mat: StandardMaterial3D
	var _refl_mesh: MeshInstance3D
	var _refl_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _reveal: float = 0.0
	var _grace_timer: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("memory_vision_elements")
		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(platform_width, 0.42, 2.3)
		_col.shape = box
		_col.disabled = true
		add_child(_col)

		var bm := BoxMesh.new()
		bm.size = Vector3(platform_width, 0.28, 2.1)

		# Physical upper platform (appears when Memory Vision is active)
		_upper_mesh = MeshInstance3D.new()
		_upper_mesh.mesh = bm
		_upper_mat = StandardMaterial3D.new()
		_upper_mat.albedo_color = Color(0.92, 0.95, 1.0, 0.0)
		_upper_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_upper_mat.emission_enabled = true
		_upper_mat.emission = Color(1.0, 0.91, 0.62)
		_upper_mat.emission_energy_multiplier = 1.9
		_upper_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_upper_mesh.material_override = _upper_mat
		_upper_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_upper_mesh)

		# Always-visible mirror reflection beneath the lake surface!
		var dy := position.y - water_y
		_refl_mesh = MeshInstance3D.new()
		_refl_mesh.mesh = bm
		_refl_mesh.position = Vector3(0.0, -2.0 * dy, 0.0)
		_refl_mat = StandardMaterial3D.new()
		_refl_mat.albedo_color = Color(0.76, 0.88, 1.0, 0.54)
		_refl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_refl_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_refl_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_refl_mat.emission_enabled = true
		_refl_mat.emission = Color(0.70, 0.86, 1.0)
		_refl_mat.emission_energy_multiplier = 1.55
		_refl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_refl_mesh.material_override = _refl_mat
		_refl_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_refl_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.90, 0.62)
		_light.light_energy = 0.0
		_light.omni_range = 6.2
		_light.light_cull_mask = 1
		add_child(_light)

	func _process(delta: float) -> void:
		_time += delta
		var mv := GameState.is_memory_vision_active()
		if mv:
			_grace_timer = 1.25
		elif _grace_timer > 0.0:
			_grace_timer = maxf(0.0, _grace_timer - delta)
		var target := 1.0 if mv else (0.55 if _grace_timer > 0.0 else 0.0)
		_reveal = move_toward(_reveal, target, delta * (3.2 if target > _reveal else 1.7))
		if _col != null:
			_col.disabled = _reveal <= 0.22
		var shimmer := 0.88 + 0.12 * sin(_time * 3.5 + position.x)
		if _upper_mat != null:
			_upper_mat.albedo_color.a = maxf(0.03, _reveal * 0.72 * shimmer)
		if _refl_mat != null:
			_refl_mat.albedo_color.a = (0.48 + _reveal * 0.34) * shimmer
		if _light != null:
			_light.light_energy = _reveal * 1.05 * shimmer


class Ch2ReversedMirrorMechanism extends Area3D:
	## Reversed environmental mechanism: toggling the mirror dial moves Platform A up
	## while moving Platform B down (inverse mirror counterweight).
	var plat_a_offset: Vector3 = Vector3(5.0, 0.0, 0.0)
	var plat_b_offset: Vector3 = Vector3(11.0, 3.0, 0.0)
	var shift_y: float = 3.2
	var mech_id: String = "mirror_mech_1"

	var _toggled: bool = false
	var _blend: float = 0.0
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _dial_ring: MeshInstance3D
	var _plat_a: AnimatableBody3D
	var _plat_b: AnimatableBody3D
	var _dial_mat: StandardMaterial3D
	var _time: float = 0.0

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 0.8, 0.0)

	func is_thread_target_available() -> bool:
		return is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		toggle_mechanism()

	func on_light_burst_hit() -> void:
		toggle_mechanism()

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		toggle_mechanism()

	func _ready() -> void:
		add_to_group("resonance_crystals")
		add_to_group("spirit_thread_targets")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.4
		cs.shape = sp
		add_child(cs)

		# Carved silver mirror dial pedestal
		var ped := MeshInstance3D.new()
		var pcy := CylinderMesh.new()
		pcy.top_radius = 0.24
		pcy.bottom_radius = 0.34
		pcy.height = 1.2
		ped.mesh = pcy
		ped.position = Vector3(0.0, 0.6, -0.3)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.54, 0.60, 0.74)
		pmat.roughness = 0.45
		ped.material_override = pmat
		ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ped)

		_dial_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.42
		tm.outer_radius = 0.54
		_dial_ring.mesh = tm
		_dial_ring.position = Vector3(0.0, 1.35, -0.3)
		_dial_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_dial_mat = StandardMaterial3D.new()
		_dial_mat.albedo_color = Color(0.76, 0.92, 1.0)
		_dial_mat.emission_enabled = true
		_dial_mat.emission = Color(0.68, 0.88, 1.0)
		_dial_mat.emission_energy_multiplier = 2.2
		_dial_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dial_ring.material_override = _dial_mat
		_dial_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_dial_ring)

		_plat_a = _make_counterweight_platform(plat_a_offset, Color(0.72, 0.88, 1.0))
		_plat_b = _make_counterweight_platform(plat_b_offset, Color(1.0, 0.90, 0.62))
		add_child(_plat_a)
		add_child(_plat_b)

	func _make_counterweight_platform(off: Vector3, glow_col: Color) -> AnimatableBody3D:
		var ab := AnimatableBody3D.new()
		ab.position = off
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(4.6, 0.46, 2.3)
		cs.shape = bx
		ab.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.6, 0.42, 2.2)
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.46, 0.54, 0.70)
		mat.roughness = 0.35
		mat.emission_enabled = true
		mat.emission = glow_col
		mat.emission_energy_multiplier = 0.65
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ab.add_child(mi)
		return ab

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			b.call("set_custom_interact_prompt", "لمس «تعامل» برای چرخاندن سازوکار آینه‌ای" if touch else "کلید [E] برای چرخاندن سازوکار آینه‌ای (وارونه)")

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func toggle_mechanism() -> void:
		_toggled = not _toggled
		AudioManager.play_sfx("unlock", -5.0, 1.18 if _toggled else 0.92)
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 1.35, 0.0), 1.1, Color(0.84, 0.94, 1.0, 1.0))
		GameState.lore_whisper.emit(
			"سازوکار آینه‌ای چرخید: سکوی نخست بالا رفت و سکوی آینه‌ای در جهتِ وارونه فرود آمد." if _toggled
			else "سازوکار آینه‌ای به جای اول بازگشت."
		)

	func _process(delta: float) -> void:
		_time += delta
		if _player_near and Input.is_action_just_pressed("interact"):
			toggle_mechanism()
		var target := 1.0 if _toggled else 0.0
		_blend = move_toward(_blend, target, delta * 1.4)
		var s := smoothstep(0.0, 1.0, _blend)
		if _plat_a != null:
			_plat_a.position = plat_a_offset + Vector3(0.0, s * shift_y, 0.0)
		if _plat_b != null:
			_plat_b.position = plat_b_offset + Vector3(0.0, -s * shift_y, 0.0)
		if _dial_ring != null:
			_dial_ring.rotation.y = s * PI
		if _dial_mat != null:
			_dial_mat.emission = Color(1.0, 0.90, 0.60) if _toggled else Color(0.68, 0.88, 1.0)


class Ch2MovingMoonlightReflection extends AnimatableBody3D:
	## Moving pool/beam of moonlight gliding across the Mirror Lake with its synchronized reflection.
	## Always faintly visible as moonlight; solid & bright as a stepping bridge (strongest in Memory Vision!).
	var move_offset: Vector3 = Vector3(7.5, 0.0, 0.0)
	var move_speed: float = 0.78
	var water_y: float = 5.0
	var platform_width: float = 4.4

	var _origin: Vector3 = Vector3.ZERO
	var _time: float = 0.0
	var _deck_mat: StandardMaterial3D
	var _beam_mat: StandardMaterial3D
	var _col: CollisionShape3D

	func _ready() -> void:
		_origin = position
		add_to_group("memory_vision_elements")

		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(platform_width, 0.36, 2.2)
		_col.shape = box
		add_child(_col)

		var deck := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(platform_width, 0.22, 2.0)
		deck.mesh = bm
		_deck_mat = StandardMaterial3D.new()
		_deck_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.74)
		_deck_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_deck_mat.emission_enabled = true
		_deck_mat.emission = Color(0.80, 0.93, 1.0)
		_deck_mat.emission_energy_multiplier = 1.9
		_deck_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		deck.material_override = _deck_mat
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(deck)

		# Vertical moonlight shaft descending onto the platform & reflected beneath water
		var beam := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(platform_width * 0.82, 12.0)
		beam.mesh = qm
		beam.position = Vector3(0.0, 4.2, -0.45)
		_beam_mat = StandardMaterial3D.new()
		_beam_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.18)
		_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_beam_mat.emission_enabled = true
		_beam_mat.emission = Color(0.78, 0.92, 1.0)
		_beam_mat.emission_energy_multiplier = 1.2
		_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam.material_override = _beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)

		# Mirrored moonlight reflection beneath the lake
		var dy := position.y - water_y
		var refl := MeshInstance3D.new()
		refl.mesh = bm
		refl.position = Vector3(0.0, -2.0 * dy, 0.0)
		refl.material_override = _beam_mat
		refl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(refl)

	func _process(delta: float) -> void:
		_time += delta
		var s := 0.5 + 0.5 * sin(_time * move_speed)
		position = _origin + move_offset * s
		var mv := GameState.is_memory_vision_active()
		if _deck_mat != null:
			_deck_mat.emission = Color(1.0, 0.91, 0.62) if mv else Color(0.80, 0.93, 1.0)
			_deck_mat.albedo_color.a = 0.88 if mv else 0.68


class Ch2MirrorSpirit extends ShadowEnemyBase:
	## Region 05 Enemy: Mirror Spirit («روحِ آینه‌ای»).
	## Imitates Lumi's recent movements with a short delay (0.85s–1.15s) so players can
	## manipulate its position using their own movement history!
	var imitation_delay: float = 0.95

	var _history: Array[Dictionary] = []
	var _sample_accum: float = 0.0
	var _body_root: Node3D
	var _core_mat: StandardMaterial3D
	var _aura_mat: StandardMaterial3D
	var _ring_mesh: MeshInstance3D
	var _contact_cd: float = 0.0
	var _stun_timer: float = 0.0
	var _imitate_active: bool = false

	func _ready() -> void:
		add_to_group("enemies")
		add_to_group("mirror_spirits")
		max_hp = 52.0
		hp = max_hp
		detect_radius = 16.0
		_init_individuality([Personality.STALKER])
		_build_mirror_spirit_rig()
		_build_floating_hp_bar(1.55)

	func _build_mirror_spirit_rig() -> void:
		_body_root = Node3D.new()
		add_child(_body_root)

		_core_mat = StandardMaterial3D.new()
		_core_mat.albedo_color = Color(0.14, 0.18, 0.34, 0.86)
		_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_core_mat.roughness = 0.12
		_core_mat.metallic = 0.65

		_aura_mat = StandardMaterial3D.new()
		_aura_mat.albedo_color = Color(0.84, 0.92, 1.0, 0.92)
		_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_aura_mat.emission_enabled = true
		_aura_mat.emission = Color(0.76, 0.86, 1.0)
		_aura_mat.emission_energy_multiplier = 2.6
		_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Graceful mirrored-Lumi silhouette: floating silver-indigo cloak & head
		var cloak := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.18
		cy.bottom_radius = 0.44
		cy.height = 1.05
		cloak.mesh = cy
		cloak.position = Vector3(0.0, 0.56, 0.0)
		cloak.material_override = _core_mat
		cloak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(cloak)

		var head := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.28
		sp.height = 0.56
		head.mesh = sp
		head.position = Vector3(0.0, 1.24, 0.0)
		head.material_override = _core_mat
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(head)

		# Glowing silver mirror eyes
		for ex in [-0.10, 0.10]:
			var eye := MeshInstance3D.new()
			var esp := SphereMesh.new()
			esp.radius = 0.055
			esp.height = 0.11
			eye.mesh = esp
			eye.position = Vector3(ex, 1.26, 0.25)
			eye.material_override = _aura_mat
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body_root.add_child(eye)

		# Orbiting mirror-frame halo showing delayed mimicry
		_ring_mesh = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.62
		tm.outer_radius = 0.70
		_ring_mesh.mesh = tm
		_ring_mesh.position = Vector3(0.0, 0.88, 0.0)
		_ring_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ring_mesh.material_override = _aura_mat
		_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(_ring_mesh)

		var lt := OmniLight3D.new()
		lt.light_color = Color(0.78, 0.90, 1.0)
		lt.light_energy = 0.72
		lt.omni_range = 5.5
		lt.light_cull_mask = 1
		lt.position = Vector3(0.0, 1.0, 0.4)
		add_child(lt)

	func on_resonance_pulse_hit(from_pos: Vector3) -> void:
		if is_purifying:
			return
		_stun_timer = 2.6
		take_combat_damage(18.0, global_position, Vector3(signf(global_position.x - from_pos.x) * 3.0, 0.0, 0.0), "resonance_pulse")

	func repel_from(from_pos: Vector3) -> void:
		if is_purifying:
			return
		_stun_timer = 1.4
		_vel.x = signf(global_position.x - from_pos.x) * 5.0

	func _process(delta: float) -> void:
		if _step_purification(delta, 1, 16.0):
			return
		_tick_reaction_and_timers(delta)
		_sample_player_perception(delta)
		_update_floating_hp_bar(delta)
		if _contact_cd > 0.0:
			_contact_cd -= delta

		if _stun_timer > 0.0:
			_stun_timer -= delta
			_vel *= exp(-6.0 * delta)
			global_position += _vel * delta
			global_position.z = _origin.z
			return

		# Record Lumi's movement history continuously while she is within range
		if _player_ref != null and not _player_hidden and _player_dist < detect_radius:
			_imitate_active = true
			_sample_accum += delta
			if _sample_accum >= 0.04:
				_sample_accum = 0.0
				_history.append({
					"t": _time,
					"pos": _player_ref.global_position,
				})
				# Keep ~2.5 seconds of history
				while _history.size() > 70:
					_history.remove_at(0)

			# Find the historical sample from `imitation_delay` seconds ago!
			var target_time := _time - imitation_delay
			var target_pos := _origin
			var found := false
			for i in range(_history.size() - 1, -1, -1):
				var item: Dictionary = _history[i]
				if float(item["t"]) <= target_time:
					target_pos = item["pos"] as Vector3
					found = true
					break
			if found:
				var clamped_x := clampf(target_pos.x, _origin.x - patrol_range, _origin.x + patrol_range)
				var clamped_y := clampf(target_pos.y, _origin.y - 2.2, _origin.y + 4.8)
				var desired := Vector3(clamped_x, clamped_y, _origin.z)
				global_position = global_position.lerp(desired, minf(1.0, delta * 6.5))
		else:
			_imitate_active = false
			var idle_target := _origin + Vector3(sin(_time * 1.1) * 1.4, sin(_time * 2.0) * 0.25, 0.0)
			global_position = global_position.lerp(idle_target, minf(1.0, delta * 2.0))

		# Contact damage if Lumi collides directly with the Mirror Spirit
		if _player_ref != null and _contact_cd <= 0.0 and global_position.distance_to(_player_ref.global_position) < 1.12:
			_contact_cd = 1.25
			if _player_ref.has_method("take_damage"):
				_player_ref.call("take_damage", 1, global_position)

		if _body_root != null:
			_body_root.position.y = sin(_time * 3.2) * 0.14
		if _ring_mesh != null:
			_ring_mesh.rotation.y += delta * (2.6 if _imitate_active else 1.1)
			var mv := GameState.is_memory_vision_active()
			if _aura_mat != null:
				_aura_mat.emission = Color(1.0, 0.88, 0.56) if mv else Color(0.76, 0.86, 1.0)


class Ch2MirrorSealPad extends Node3D:
	## Optional movement-history puzzle pad: luring a Mirror Spirit onto this pad activates
	## a luminous seal and weaves a permanent golden-silver shortcut bridge!
	var pad_id: String = "mirror_pad_1"
	var reward_bridge: Ch2Mechanics.Ch2ThreadBridge = null

	var _activated: bool = false
	var _ring_mat: StandardMaterial3D
	var _ring: MeshInstance3D
	var _time: float = 0.0

	func _ready() -> void:
		_activated = GameState.is_puzzle_solved(pad_id)
		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.95
		tm.outer_radius = 1.18
		_ring.mesh = tm
		_ring.position = Vector3(0.0, 0.10, 0.0)
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.albedo_color = Color(0.78, 0.92, 1.0, 0.78)
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mat.emission_enabled = true
		_ring_mat.emission = Color(1.0, 0.90, 0.56) if _activated else Color(0.68, 0.86, 1.0)
		_ring_mat.emission_energy_multiplier = 2.4
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = _ring_mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)

		if _activated and reward_bridge != null and is_instance_valid(reward_bridge):
			reward_bridge.reveal_permanently()

	func _process(delta: float) -> void:
		_time += delta
		if _ring != null:
			_ring.rotation.y += delta * (1.8 if _activated else 0.7)
		if _activated:
			return
		for sp in get_tree().get_nodes_in_group("mirror_spirits"):
			if sp is Node3D and is_instance_valid(sp):
				var d := (sp as Node3D).global_position.distance_to(global_position)
				if d <= 2.1:
					_trigger_seal()
					break

	func _trigger_seal() -> void:
		_activated = true
		if _ring_mat != null:
			_ring_mat.emission = Color(1.0, 0.90, 0.56)
		AudioManager.play_sfx("unlock", -3.0, 1.15)
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 0.6, 0.0), 4.8)
		if reward_bridge != null and is_instance_valid(reward_bridge):
			reward_bridge.reveal_permanently()
		GameState.mark_puzzle_solved(pad_id, "مهرِ روحِ آینه‌ای")
		GameState.lore_whisper.emit("روحِ آینه‌ای بر مهرِ نقره‌ای نشست و پلِ پنهانِ فراز دریاچه پدیدار گشت!")


class Ch2LakeReflectionSpot extends Area3D:
	## Peaceful interactive moment beside the Mirror Lake:
	## Lumi sits beside the water and touches her reflection; her reflection briefly
	## continues moving after Lumi becomes still (with zero explanation).
	signal reflection_moment_requested(spot_node: Node3D)

	var water_y: float = 5.0
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _is_playing: bool = false
	var _refl_root: Node3D
	var _refl_head: Node3D
	var _refl_arm: Node3D
	var _refl_mat: StandardMaterial3D
	var _ripple_ring: MeshInstance3D
	var _ripple_mat: StandardMaterial3D
	var _ripple_t: float = 0.0
	var _anim_phase: int = 0 # 0=idle, 1=mirroring touch, 2=moving independently after Lumi is still
	var _anim_t: float = 0.0

	func _ready() -> void:
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.8
		cs.shape = sp
		add_child(cs)

		# Soft glowing lakeside pier marker
		var lantern := Ch2Region0304.create_miniature_lantern(Vector3(-1.8, 2.2, -0.5), 1.6, 515)
		add_child(lantern)

		# Upside-down luminous reflection of Lumi beneath the mirror water surface
		var dy := position.y - water_y
		_refl_root = Node3D.new()
		_refl_root.position = Vector3(0.6, -2.0 * dy - 0.15, 0.1)
		_refl_root.scale = Vector3(1.0, -1.0, 1.0) # Upside-down reflection!
		_refl_root.visible = false
		add_child(_refl_root)

		_refl_mat = StandardMaterial3D.new()
		_refl_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.68)
		_refl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_refl_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_refl_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_refl_mat.emission_enabled = true
		_refl_mat.emission = Color(0.86, 0.94, 1.0)
		_refl_mat.emission_energy_multiplier = 1.8
		_refl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var dress := MeshInstance3D.new()
		var dcy := CylinderMesh.new()
		dcy.top_radius = 0.16
		dcy.bottom_radius = 0.36
		dcy.height = 0.68
		dress.mesh = dcy
		dress.position = Vector3(0.0, 0.34, 0.0)
		dress.material_override = _refl_mat
		dress.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_refl_root.add_child(dress)

		_refl_head = Node3D.new()
		_refl_head.position = Vector3(0.0, 0.84, 0.0)
		_refl_root.add_child(_refl_head)
		var hmesh := MeshInstance3D.new()
		var hsp := SphereMesh.new()
		hsp.radius = 0.24
		hsp.height = 0.48
		hmesh.mesh = hsp
		hmesh.material_override = _refl_mat
		hmesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_refl_head.add_child(hmesh)

		_refl_arm = Node3D.new()
		_refl_arm.position = Vector3(0.24, 0.56, 0.0)
		_refl_root.add_child(_refl_arm)
		var amesh := MeshInstance3D.new()
		var acy := CylinderMesh.new()
		acy.top_radius = 0.05
		acy.bottom_radius = 0.04
		acy.height = 0.42
		amesh.mesh = acy
		amesh.position = Vector3(0.14, 0.14, 0.0)
		amesh.rotation.z = -0.65
		amesh.material_override = _refl_mat
		amesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_refl_arm.add_child(amesh)

		# Concentric water touch ripple ring right on the water surface
		_ripple_ring = MeshInstance3D.new()
		var rtm := TorusMesh.new()
		rtm.inner_radius = 0.35
		rtm.outer_radius = 0.42
		_ripple_ring.mesh = rtm
		_ripple_ring.position = Vector3(0.6, -dy + 0.04, 0.1)
		_ripple_mat = StandardMaterial3D.new()
		_ripple_mat.albedo_color = Color(0.88, 0.96, 1.0, 0.0)
		_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ripple_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ripple_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_ripple_mat.emission_enabled = true
		_ripple_mat.emission = Color(0.84, 0.95, 1.0)
		_ripple_mat.emission_energy_multiplier = 2.0
		_ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ripple_ring.material_override = _ripple_mat
		_ripple_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ripple_ring.visible = false
		add_child(_ripple_ring)

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if not _is_playing and b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			b.call("set_custom_interact_prompt", "لمس «تعامل» برای نشستن کنار دریاچه و لمس بازتاب" if touch else "کلید [E] برای نشستن کنار دریاچه و لمس بازتاب")

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func set_reflection_phase(phase: int) -> void:
		_anim_phase = phase
		_anim_t = 0.0
		_is_playing = phase > 0
		if _refl_root != null:
			_refl_root.visible = phase > 0
		if phase == 1:
			_ripple_t = 0.01
			if _ripple_ring != null:
				_ripple_ring.visible = true

	func _process(delta: float) -> void:
		if _player_near and not _is_playing and Input.is_action_just_pressed("interact"):
			if _player_ref != null and _player_ref.has_method("set_custom_interact_prompt"):
				_player_ref.call("set_custom_interact_prompt", "")
			reflection_moment_requested.emit(self)

		if _ripple_t > 0.0 and _ripple_ring != null and _ripple_mat != null:
			_ripple_t += delta * 0.55
			if _ripple_t >= 1.0:
				_ripple_t = 0.0
				_ripple_ring.visible = false
			else:
				_ripple_ring.scale = Vector3.ONE * lerpf(0.6, 4.8, _ripple_t)
				_ripple_mat.albedo_color.a = (1.0 - _ripple_t) * 0.72

		if _anim_phase > 0 and _refl_root != null:
			_anim_t += delta
			if _anim_phase == 1:
				# Gently reaching up to meet Lumi's fingertip on the mirror surface
				var reach := sin(clampf(_anim_t * 1.4, 0.0, PI * 0.5))
				_refl_arm.rotation.z = reach * 0.55
				_refl_head.rotation.z = reach * 0.10
			elif _anim_phase == 2:
				# Lumi is now completely still — yet her reflection continues moving on its own:
				# slowly tilting its head and raising its hand in a quiet, unexplained wave...
				var wave := sin(_anim_t * 3.1) * 0.42
				var fade := 1.0 - smoothstep(1.9, 2.7, _anim_t)
				_refl_arm.rotation.z = (0.68 + wave) * fade
				_refl_head.rotation.z = (-0.22 + sin(_anim_t * 1.8) * 0.14) * fade
				_refl_root.position.x = 0.6 + sin(_anim_t * 1.6) * 0.09 * fade


# ==============================================================================
# REGION 06 CLASSES — FLOODED CATHEDRAL WATER-LEVEL PUZZLE & MINI-BOSS 02
# ==============================================================================

class Ch2CathedralWaterSystem extends Node3D:
	## Manages the silver water level across Region 06 based on 3 independent floodgates.
	var span_width: float = 232.0
	var base_water_y: float = 2.6

	var current_water_y: float = 2.6
	var target_water_y: float = 2.6
	var _gate_deltas: Dictionary = {} # gate_index -> float
	var _water_plane: MeshInstance3D
	var _edge_bar: MeshInstance3D

	func _ready() -> void:
		current_water_y = base_water_y
		target_water_y = base_water_y

		_water_plane = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(span_width, 20.0)
		_water_plane.mesh = pm
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.14, 0.22, 0.38, 0.58)
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.roughness = 0.08
		wmat.metallic = 0.52
		wmat.emission_enabled = true
		wmat.emission = Color(0.32, 0.46, 0.68)
		wmat.emission_energy_multiplier = 0.48
		_water_plane.material_override = wmat
		_water_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_water_plane)

		_edge_bar = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(span_width, 0.08, 0.35)
		_edge_bar.mesh = bm
		_edge_bar.position = Vector3(0.0, 0.04, 1.1)
		var emat := StandardMaterial3D.new()
		emat.albedo_color = Color(0.84, 0.94, 1.0, 0.72)
		emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		emat.emission_enabled = true
		emat.emission = Color(0.78, 0.92, 1.0)
		emat.emission_energy_multiplier = 1.65
		emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_edge_bar.material_override = emat
		_edge_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_edge_bar)

	func set_gate_state(gate_index: int, is_open: bool, delta_y: float) -> void:
		_gate_deltas[gate_index] = delta_y if is_open else 0.0
		var total_d := 0.0
		for k in _gate_deltas.keys():
			total_d += float(_gate_deltas[k])
		target_water_y = clampf(base_water_y + total_d, -1.4, 8.6)

	func _process(delta: float) -> void:
		current_water_y = move_toward(current_water_y, target_water_y, delta * 1.95)
		position.y = current_water_y


class Ch2CathedralFloodgate extends Area3D:
	## One of 3 independently controlled ancient cathedral floodgates.
	var gate_index: int = 1
	var gate_name_fa: String = "دروازه‌ی سیلاب ۱"
	var water_delta_y: float = 2.4
	var water_system: Ch2CathedralWaterSystem = null

	var is_open: bool = false
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _wheel: MeshInstance3D
	var _rune_mat: StandardMaterial3D
	var _spill_mesh: MeshInstance3D
	var _time: float = 0.0

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 1.1, 0.0)

	func is_thread_target_available() -> bool:
		return is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		toggle_gate()

	func on_light_burst_hit() -> void:
		toggle_gate()

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		toggle_gate()

	func _ready() -> void:
		add_to_group("resonance_crystals")
		add_to_group("spirit_thread_targets")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.5
		cs.shape = sp
		add_child(cs)

		var frame_mat := StandardMaterial3D.new()
		frame_mat.albedo_color = Color(0.56, 0.62, 0.76)
		frame_mat.roughness = 0.42

		var stand := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(1.2, 1.8, 0.55)
		stand.mesh = sbm
		stand.position = Vector3(0.0, 0.9, -0.35)
		stand.material_override = frame_mat
		stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)

		_wheel = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.48
		tm.outer_radius = 0.62
		_wheel.mesh = tm
		_wheel.position = Vector3(0.0, 1.25, -0.05)
		_wheel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_rune_mat = StandardMaterial3D.new()
		_rune_mat.albedo_color = Color(0.76, 0.90, 1.0)
		_rune_mat.emission_enabled = true
		_rune_mat.emission = Color(0.56, 0.76, 0.96)
		_rune_mat.emission_energy_multiplier = 2.0
		_rune_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_wheel.material_override = _rune_mat
		_wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_wheel)

		# Cascading silver water stream visible when this floodgate is open
		_spill_mesh = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.4, 5.2)
		_spill_mesh.mesh = qm
		_spill_mesh.position = Vector3(0.0, -1.8, -0.55)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.78, 0.94, 1.0, 0.48)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		smat.emission_enabled = true
		smat.emission = Color(0.70, 0.92, 1.0)
		smat.emission_energy_multiplier = 1.6
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spill_mesh.material_override = smat
		_spill_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spill_mesh.visible = false
		add_child(_spill_mesh)

		var lbl := Label3D.new()
		lbl.text = gate_name_fa
		lbl.position = Vector3(0.0, 2.25, 0.0)
		lbl.font_size = 24
		lbl.pixel_size = 0.0085
		lbl.modulate = Color(0.92, 0.96, 1.0, 0.9)
		lbl.outline_modulate = Color(0.04, 0.06, 0.14, 0.8)
		lbl.outline_size = 5
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(lbl)

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			var verb := "بستن" if is_open else "گشودن"
			b.call("set_custom_interact_prompt", ("لمس «تعامل» برای %s %s" % [verb, gate_name_fa]) if touch else ("کلید [E] برای %s %s" % [verb, gate_name_fa]))

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func toggle_gate() -> void:
		is_open = not is_open
		if water_system != null and is_instance_valid(water_system):
			water_system.set_gate_state(gate_index, is_open, water_delta_y)
		if _spill_mesh != null:
			_spill_mesh.visible = is_open
		if _rune_mat != null:
			_rune_mat.emission = Color(1.0, 0.90, 0.56) if is_open else Color(0.56, 0.76, 0.96)
		AudioManager.play_sfx("unlock", -4.0, 1.12 if is_open else 0.88)
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 1.25, 0.0), 1.2, Color(0.76, 0.94, 1.0, 1.0))
		var action_fa := ""
		if water_delta_y > 0.0:
			action_fa = "سطح آبِ نقره‌ای بالا می‌آید و سکوهای شناور اوج می‌گیرند!" if is_open else "جریان آبِ دروازه بسته شد و سطح آب فروکش می‌کند."
		else:
			action_fa = "دریچه‌ی تخلیه گشوده شد! آبِ نقره‌ای فروکش می‌کند و سردابِ زیر محراب نمایان می‌شود." if is_open else "دریچه‌ی تخلیه بسته شد و آبِ نقره‌ای دوباره بالا می‌آید."
		GameState.lore_whisper.emit("%s: %s" % [gate_name_fa, action_fa])

	func _process(delta: float) -> void:
		_time += delta
		if _player_near and Input.is_action_just_pressed("interact"):
			toggle_gate()
		if _wheel != null:
			_wheel.rotation.z += delta * (1.8 if is_open else 0.25)


class Ch2FloatingCathedralPlatform extends AnimatableBody3D:
	## Buoyant luminous marble raft riding the live silver water level of Region 06.
	var platform_width: float = 4.6
	var water_system: Ch2CathedralWaterSystem = null
	var min_y: float = -0.8
	var max_y: float = 9.5

	var _time: float = 0.0

	func _ready() -> void:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(platform_width, 0.44, 2.4)
		cs.shape = bx
		add_child(cs)

		var deck := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(platform_width, 0.36, 2.2)
		deck.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.74, 0.80, 0.92)
		mat.roughness = 0.34
		mat.emission_enabled = true
		mat.emission = Color(0.42, 0.62, 0.84)
		mat.emission_energy_multiplier = 0.55
		deck.material_override = mat
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(deck)

		# Glowing silver-cyan buoyancy trim underneath
		var trim := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(platform_width + 0.16, 0.10, 2.34)
		trim.mesh = tbm
		trim.position = Vector3(0.0, -0.14, 0.0)
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.74, 0.94, 1.0, 0.82)
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.emission_enabled = true
		tmat.emission = Color(0.66, 0.90, 1.0)
		tmat.emission_energy_multiplier = 1.9
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		trim.material_override = tmat
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trim)

	func _process(delta: float) -> void:
		_time += delta
		var wy := water_system.current_water_y if (water_system != null and is_instance_valid(water_system)) else position.y
		var target_y := clampf(wy + 0.18 + sin(_time * 2.1 + position.x * 0.4) * 0.12, min_y, max_y)
		position.y = lerpf(position.y, target_y, minf(1.0, delta * 5.0))


class Ch2LowerCathedralSeal extends StaticBody3D:
	## Glowing marble seal guarding the descent beneath the Cathedral Altar.
	## Opens automatically when Mini-Boss 02 (The Mirror Warden) is defeated!
	var water_system: Ch2CathedralWaterSystem = null

	var is_unlocked: bool = false
	var _col: CollisionShape3D
	var _mesh: MeshInstance3D
	var _mat: StandardMaterial3D
	var _light: OmniLight3D

	func _ready() -> void:
		is_unlocked = GameState.is_miniboss_defeated("mirror_warden")
		_col = CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(6.2, 0.55, 2.8)
		_col.shape = bx
		_col.disabled = is_unlocked
		add_child(_col)

		_mesh = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(6.0, 0.34, 2.4)
		_mesh.mesh = bm
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.76, 0.88, 1.0, 0.84)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.emission_enabled = true
		_mat.emission = Color(0.68, 0.86, 1.0)
		_mat.emission_energy_multiplier = 2.0
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mesh.material_override = _mat
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh.visible = not is_unlocked
		add_child(_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.82, 0.94, 1.0)
		_light.light_energy = 1.2 if not is_unlocked else 0.0
		_light.omni_range = 8.0
		_light.light_cull_mask = 1
		add_child(_light)

	func unlock_lower_cathedral() -> void:
		if is_unlocked:
			return
		is_unlocked = true
		if _col != null:
			_col.disabled = true
		if _mesh != null:
			_mesh.visible = false
		if _light != null:
			_light.light_energy = 0.0
		CombatVFX.spawn_light_explosion_wave(global_position, 5.5)
		AudioManager.play_sfx("unlock", -2.0, 1.05)


class Ch2WardenDuplicate extends Node3D:
	## Reflected mirror duplicate spawned by The Mirror Warden.
	## Looks identical to the real Warden in normal vision; turns pale translucent cyan-glass
	## in Memory Vision (V) so players can distinguish the physical guardian!
	var owner_boss: Ch2MirrorWardenBoss = null
	var _body_root: Node3D
	var _core_mat: StandardMaterial3D
	var _glow_mat: StandardMaterial3D
	var _time: float = 0.0
	var _shattered_timer: float = 0.0

	func get_hit_center() -> Vector3:
		return global_position + Vector3(0.0, 1.65, 0.0)

	func get_hit_radius() -> float:
		return 1.55

	func _ready() -> void:
		add_to_group("enemies")
		add_to_group("boss_targets")
		_body_root = Node3D.new()
		add_child(_body_root)

		_core_mat = StandardMaterial3D.new()
		_core_mat.albedo_color = Color(0.14, 0.22, 0.36, 0.90)
		_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_core_mat.roughness = 0.16
		_core_mat.metallic = 0.55

		_glow_mat = StandardMaterial3D.new()
		_glow_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.90)
		_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow_mat.emission_enabled = true
		_glow_mat.emission = Color(0.76, 0.90, 1.0)
		_glow_mat.emission_energy_multiplier = 2.6
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var robe := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.60
		cy.bottom_radius = 1.08
		cy.height = 2.75
		robe.mesh = cy
		robe.position = Vector3(0.0, 1.4, 0.0)
		robe.material_override = _core_mat
		robe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(robe)

		var crown := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(1.15, 1.35, 0.95)
		crown.mesh = pr
		crown.position = Vector3(0.0, 2.95, 0.0)
		crown.material_override = _glow_mat
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(crown)

	func take_combat_damage(_amount: float, _hit_pos: Vector3, _knockback: Vector3, _source: String) -> void:
		if _shattered_timer > 0.0 or not visible:
			return
		# Attacking a mirror duplicate shatters it harmlessly and hints Memory Vision!
		_shattered_timer = 4.2
		visible = false
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 1.5, 0.0), 1.5, Color(0.72, 0.94, 1.0, 1.0))
		AudioManager.play_sfx("flower_chime", -4.0, 1.48)
		GameState.lore_whisper.emit("این تنها بازتابی در آب است! با دیدِ خاطره (V) نگهبانِ واقعی را از بازتاب‌ها تشخیص بده.")

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		take_combat_damage(1.0, global_position, Vector3.ZERO, "resonance_pulse")

	func _process(delta: float) -> void:
		_time += delta
		if _shattered_timer > 0.0:
			_shattered_timer -= delta
			if _shattered_timer <= 0.0 and owner_boss != null and is_instance_valid(owner_boss) and not owner_boss.is_purifying:
				visible = true
		if not visible:
			return
		if _body_root != null:
			_body_root.position.y = sin(_time * 2.3 + position.x) * 0.24
		var mv := GameState.is_memory_vision_active()
		if _core_mat != null and _glow_mat != null:
			# In Memory Vision, duplicates fade into unmistakable translucent glass-cyan decoys!
			_core_mat.albedo_color.a = 0.24 if mv else 0.90
			_glow_mat.albedo_color.a = 0.32 if mv else 0.90
			_glow_mat.emission_energy_multiplier = 1.1 if mv else 2.6


class Ch2MirrorWardenBoss extends ShadowEnemyBase:
	## MINI-BOSS 02: THE MIRROR WARDEN («نگهبان آینه»)
	## Large spectral guardian emerging from the silver water of the Flooded Cathedral.
	## - Creates delayed reflection attacks (fires mirror wave, then 0.85s later a reflected wave!)
	## - Splits into 1 true physical guardian + 2 reflected duplicates; Memory Vision (V) reveals
	##   the true physical guardian in radiant warm gold while duplicates fade to translucent glass.
	## - Defeating/purifying the guardian unlocks the Lower Cathedral (and Memory Fragment 04).
	signal warden_purified

	const BOSS_ID := "mirror_warden"
	const BOSS_NAME_FA := "نگهبان آینه"

	var lower_cathedral_seal: Ch2LowerCathedralSeal = null

	var _activated: bool = false
	var _phase: int = 1
	var _atk_timer: float = 2.0
	var _swap_timer: float = 6.5
	var _stun_timer: float = 0.0
	var _pending_reflections: Array[Dictionary] = []

	var _body_root: Node3D
	var _ring_node: Node3D
	var _core_mat: StandardMaterial3D
	var _glow_mat: StandardMaterial3D
	var _mv_true_halo: MeshInstance3D
	var _mv_halo_mat: StandardMaterial3D
	var _boss_light: OmniLight3D
	var _duplicates: Array[Ch2WardenDuplicate] = []
	var _arena_slots: Array[float] = [-11.0, 0.0, 11.0]

	func _ready() -> void:
		add_to_group("enemies")
		add_to_group("boss_targets")
		max_hp = 540.0
		hp = max_hp
		detect_radius = 18.0
		patrol_range = 12.0
		_init_individuality([Personality.AGGRESSIVE])
		_build_warden_rig()

		if GameState.is_miniboss_defeated(BOSS_ID):
			is_purifying = true
			visible = false
			if lower_cathedral_seal != null and is_instance_valid(lower_cathedral_seal):
				lower_cathedral_seal.unlock_lower_cathedral()
			set_process(false)
			return

		# Spawn 2 reflected duplicates on sibling slots in the sanctuary nave
		for di in range(2):
			var dup := Ch2WardenDuplicate.new()
			dup.name = "MirrorWardenDuplicate_%d" % (di + 1)
			dup.owner_boss = self
			dup.position = Vector3(_origin.x + (_arena_slots[0] if di == 0 else _arena_slots[2]), _origin.y, _origin.z)
			dup.visible = false
			get_parent().call_deferred("add_child", dup)
			_duplicates.append(dup)

	func _build_warden_rig() -> void:
		_body_root = Node3D.new()
		add_child(_body_root)

		_core_mat = StandardMaterial3D.new()
		_core_mat.albedo_color = Color(0.14, 0.22, 0.36, 0.94)
		_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_core_mat.roughness = 0.16
		_core_mat.metallic = 0.55

		_glow_mat = StandardMaterial3D.new()
		_glow_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.94)
		_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow_mat.emission_enabled = true
		_glow_mat.emission = Color(0.76, 0.90, 1.0)
		_glow_mat.emission_energy_multiplier = 2.7
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var robe := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.62
		cy.bottom_radius = 1.12
		cy.height = 2.85
		robe.mesh = cy
		robe.position = Vector3(0.0, 1.42, 0.0)
		robe.material_override = _core_mat
		robe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(robe)

		var crown := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(1.18, 1.40, 0.95)
		crown.mesh = pr
		crown.position = Vector3(0.0, 3.0, 0.0)
		crown.material_override = _glow_mat
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(crown)

		_ring_node = Node3D.new()
		_ring_node.position = Vector3(0.0, 1.75, 0.0)
		_body_root.add_child(_ring_node)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.25
		tm.outer_radius = 1.38
		ring.mesh = tm
		ring.rotation_degrees = Vector3(70.0, 0.0, 0.0)
		ring.material_override = _glow_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ring_node.add_child(ring)

		# Golden True-Body Halo revealed exclusively during Memory Vision (V)!
		_mv_true_halo = MeshInstance3D.new()
		var htm := TorusMesh.new()
		htm.inner_radius = 1.55
		htm.outer_radius = 1.78
		_mv_true_halo.mesh = htm
		_mv_true_halo.position = Vector3(0.0, 1.85, 0.0)
		_mv_true_halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_mv_halo_mat = StandardMaterial3D.new()
		_mv_halo_mat.albedo_color = Color(1.0, 0.90, 0.52, 0.0)
		_mv_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mv_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mv_halo_mat.emission_enabled = true
		_mv_halo_mat.emission = Color(1.0, 0.88, 0.44)
		_mv_halo_mat.emission_energy_multiplier = 3.2
		_mv_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mv_true_halo.material_override = _mv_halo_mat
		_mv_true_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mv_true_halo.visible = false
		_body_root.add_child(_mv_true_halo)

		_boss_light = OmniLight3D.new()
		_boss_light.light_color = Color(0.76, 0.92, 1.0)
		_boss_light.light_energy = 1.55
		_boss_light.omni_range = 12.0
		_boss_light.light_cull_mask = 1
		_boss_light.position = Vector3(0.0, 1.8, 0.8)
		add_child(_boss_light)

	func get_hit_center() -> Vector3:
		return global_position + Vector3(0.0, 1.65, 0.0)

	func get_hit_radius() -> float:
		return 1.75

	func on_resonance_pulse_hit(from_pos: Vector3) -> void:
		if is_purifying:
			return
		_stun_timer = 2.0
		take_combat_damage(45.0, global_position, Vector3(signf(global_position.x - from_pos.x) * 2.0, 0.0, 0.0), "resonance_pulse")

	func on_silver_reflection_hit(amount: float, hit_pos: Vector3, knockback: Vector3) -> void:
		if is_purifying:
			return
		_stun_timer = 2.2
		take_combat_damage(maxf(amount, 110.0), hit_pos, knockback, "silver_reflection")

	func take_combat_damage(amount: float, _hit_pos: Vector3, _knockback: Vector3, _source: String) -> void:
		if is_purifying:
			return
		if not _activated:
			_activate_encounter()
		var mv_bonus := 1.45 if GameState.is_memory_vision_active() else 1.0
		hp = maxf(0.0, hp - amount * mv_bonus)
		if hp <= max_hp * 0.5 and _phase == 1:
			_phase = 2
			AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -4.5, 1.12, 0.02)
			GameState.lore_whisper.emit("«نگهبان آینه» آبِ کلیسا را به تلاطم درمی‌آورد! موج‌های بازتابی سریع‌تر می‌شوند.")
			_shuffle_mirror_positions()
		GameState.boss_health_changed.emit(hp, max_hp, _phase)
		AudioManager.play_combat_sfx_3d("enemy_dark_hit", global_position, AudioManager.BUS_ENEMY_ATTACKS, -5.0, 0.94, 0.04)
		if hp <= 0.0:
			_purify_warden()

	func _activate_encounter() -> void:
		_activated = true
		GameState.boss_encounter_started.emit(BOSS_NAME_FA, max_hp)
		AudioManager.set_danger_level(0.70)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -4.0, 0.98, 0.02)
		GameState.lore_whisper.emit("«نگهبان آینه» از دلِ آبِ نقره‌ای برمی‌خیزد! با دیدِ خاطره (V) پیکرِ واقعی او را از بازتاب‌هایش تشخیص بده.")
		for d in _duplicates:
			if is_instance_valid(d):
				d.visible = true

	func _shuffle_mirror_positions() -> void:
		var slots := _arena_slots.duplicate()
		slots.shuffle()
		global_position.x = _origin.x + float(slots[0])
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 1.4, 0.0), 1.4, Color(0.78, 0.94, 1.0, 1.0))
		for i in range(_duplicates.size()):
			if is_instance_valid(_duplicates[i]):
				_duplicates[i].global_position.x = _origin.x + float(slots[i + 1])
				_duplicates[i].visible = true
				CombatVFX.spawn_flower_impact_burst(_duplicates[i].global_position + Vector3(0.0, 1.4, 0.0), 1.2, Color(0.74, 0.92, 1.0, 1.0))

	func _purify_warden() -> void:
		is_purifying = true
		_pending_reflections.clear()
		for d in _duplicates:
			if is_instance_valid(d):
				d.visible = false
				d.queue_free()
		_duplicates.clear()
		AudioManager.set_danger_level(0.0)
		AudioManager.play_combat_sfx_3d("boss_purify", global_position, AudioManager.BUS_BOSS_COMBAT, -2.5, 1.06, 0.02)
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 1.6, 0.0), 7.0)
		for i in range(12):
			CombatVFX.spawn_purification_butterfly(global_position + Vector3(randf_range(-2.2, 2.2), randf_range(0.8, 3.0), 0.0), i < 3, 1.0)
		GameState.record_enemy_purified()
		GameState.mark_miniboss_defeated(BOSS_ID)
		if lower_cathedral_seal != null and is_instance_valid(lower_cathedral_seal):
			lower_cathedral_seal.unlock_lower_cathedral()
		GameState.lore_whisper.emit("«نگهبان آینه» آرام گرفت! مهرِ سردابِ زیرین کلیسا گشوده شد؛ با گشودن دروازه‌ی سیلاب ۳ می‌توانی به زیرِ محراب بروی.")
		warden_purified.emit()
		visible = false
		set_process(false)

	func _fire_delayed_reflection_attack() -> void:
		if _player_ref == null or not is_instance_valid(_player_ref):
			return
		var orig := global_position + Vector3(0.0, 1.8, 0.0)
		var to_p := (_player_ref.global_position + Vector3(0.0, 0.5, 0.0) - orig).normalized()
		AudioManager.play_combat_sfx_3d("boss_wave", orig, AudioManager.BUS_BOSS_COMBAT, -5.0, 1.06, 0.03)
		var spd := 7.6 if _phase == 2 else 6.2
		CombatVFX.spawn_dark_projectile(orig, to_p * spd, 1, 0.58, 3.4, 0.0, 0.0, self)

		# Queue delayed reflection echo (fires 0.85s later from a mirrored duplicate!)
		var echo_origin := orig
		for d in _duplicates:
			if is_instance_valid(d) and d.visible:
				echo_origin = d.global_position + Vector3(0.0, 1.8, 0.0)
				break
		_pending_reflections.append({
			"delay": 0.85 if _phase == 1 else 0.68,
			"origin": echo_origin,
			"speed": spd * 1.06,
		})

	func _process(delta: float) -> void:
		if is_purifying:
			return
		_time += delta
		if _player_ref == null or not is_instance_valid(_player_ref):
			var players := get_tree().get_nodes_in_group("player")
			if players.size() > 0:
				_player_ref = players[0] as Node3D
		if _player_ref == null:
			return

		var dist := global_position.distance_to(_player_ref.global_position)
		if not _activated and absf(_player_ref.global_position.x - _origin.x) < 16.5 and dist < 20.0:
			_activate_encounter()

		if _body_root != null:
			_body_root.position.y = sin(_time * 2.3) * 0.26
		if _ring_node != null:
			_ring_node.rotation.y += delta * (2.4 if _phase == 2 else 1.2)

		# Memory Vision visual distinction: true physical Warden blazes warm golden!
		var mv := GameState.is_memory_vision_active()
		if _mv_true_halo != null and _mv_halo_mat != null:
			_mv_true_halo.visible = mv
			if mv:
				_mv_true_halo.rotation.z += delta * 1.8
				_mv_halo_mat.albedo_color.a = 0.86 + 0.14 * sin(_time * 6.0)
		if _glow_mat != null:
			_glow_mat.emission = Color(1.0, 0.88, 0.46) if mv else Color(0.76, 0.90, 1.0)
		if _boss_light != null:
			_boss_light.light_color = Color(1.0, 0.90, 0.56) if mv else Color(0.76, 0.92, 1.0)

		_update_memory_weak_point(delta)

		if not _activated:
			return

		# Process delayed reflection attacks
		for i in range(_pending_reflections.size() - 1, -1, -1):
			var item: Dictionary = _pending_reflections[i]
			item["delay"] = float(item["delay"]) - delta
			if float(item["delay"]) <= 0.0:
				var e_orig: Vector3 = item["origin"]
				var e_dir := (_player_ref.global_position + Vector3(0.0, 0.5, 0.0) - e_orig).normalized()
				CombatVFX.spawn_flower_impact_burst(e_orig, 0.95, Color(0.76, 0.94, 1.0, 1.0))
				CombatVFX.spawn_dark_projectile(e_orig, e_dir * float(item["speed"]), 1, 0.54, 3.2, 0.0, 0.0, self)
				_pending_reflections.remove_at(i)

		if _stun_timer > 0.0:
			_stun_timer -= delta
			return

		_swap_timer -= delta
		if _swap_timer <= 0.0:
			_swap_timer = 5.4 if _phase == 2 else 7.4
			_shuffle_mirror_positions()

		_atk_timer -= delta
		if _atk_timer <= 0.0:
			_atk_timer = 2.05 if _phase == 2 else 2.75
			_fire_delayed_reflection_attack()
