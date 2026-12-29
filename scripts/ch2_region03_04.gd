class_name Ch2Region0304
extends RefCounted
## Sections 14 & 15 dedicated setpieces & interactive mechanics for Chapter 02:
## - Region 03 ("The Hanging Canopy" — «تاجِ آویزان»):
##   * Ch2MovingGrappleAnchor: moving golden-silver Spirit Thread anchor points
##   * Ch2AbandonedTreehouse: secret upper-canopy abandoned wooden treehouse housing Memory Fragment 02
##   * Interconnected canopy branch accents & vertical silver-white canopy boughs
## - Region 04 ("The Abandoned Nursery" — «مهدِ متروک»):
##   * Enormous hollow tree settlement architecture
##   * Emotional storytelling props: wooden cradles, tiny abandoned shoes, broken childhood toys,
##     hanging miniature lanterns, dust-covered books, interactive Old Music Boxes, tiny glowing footprints
##   * Ch2ForgottenChild: frightened corrupted child spirits purified gently (Light Burst / E / Music Box) — never attacked
##   * Ch2NurseryHearth: reunites all 3 Forgotten Children to unlock the Hidden Sanctuary
##   * Ch2SilentWeaverBoss & Ch2WeaverAnchorCrystal: MINI-BOSS 01 ("The Silent Weaver" — «بافنده‌ی خاموش»)
##     with sweeping silk traps, elevated Spirit Thread anchor crystals, peaceful purification, and Memory Fragment 03 release.


static func create_moving_grapple_anchor(pos: Vector3, offset: Vector3, speed: float = 1.0, phase: float = 0.0) -> Ch2MovingGrappleAnchor:
	var a := Ch2MovingGrappleAnchor.new()
	a.position = pos
	a.move_offset = offset
	a.move_speed = speed
	a.phase_offset = phase
	return a


static func create_abandoned_treehouse(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "AbandonedTreehouse"
	root.position = pos

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.32, 0.24, 0.20)
	wood_mat.metallic = 0.0
	wood_mat.roughness = 0.90
	wood_mat.metallic_specular = 0.06

	var dark_wood := StandardMaterial3D.new()
	dark_wood.albedo_color = Color(0.20, 0.16, 0.16)
	dark_wood.metallic = 0.0
	dark_wood.roughness = 0.90
	dark_wood.metallic_specular = 0.06

	var warm_win := StandardMaterial3D.new()
	warm_win.albedo_color = Color(1.0, 0.90, 0.62, 0.92)
	warm_win.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	warm_win.emission_enabled = true
	warm_win.emission = Color(1.0, 0.84, 0.46)
	warm_win.emission_energy_multiplier = 2.2
	warm_win.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Elevated timber deck & support stilts
	var deck := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(6.8, 0.34, 3.6)
	deck.mesh = dbm
	deck.position = Vector3(0.0, 0.0, -0.45)
	deck.material_override = wood_mat
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(deck)

	for sx in [-2.6, 2.6]:
		var stilt := MeshInstance3D.new()
		var scy := CylinderMesh.new()
		scy.top_radius = 0.16
		scy.bottom_radius = 0.22
		scy.height = 3.2
		stilt.mesh = scy
		stilt.position = Vector3(sx, -1.6, -1.2)
		stilt.rotation.z = -0.18 if sx < 0.0 else 0.18
		stilt.material_override = dark_wood
		stilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(stilt)

	# Back cabin wall + side walls (open front so Lumi & Memory 02 are warmly visible)
	var back_wall := MeshInstance3D.new()
	var bwm := BoxMesh.new()
	bwm.size = Vector3(5.6, 3.4, 0.28)
	back_wall.mesh = bwm
	back_wall.position = Vector3(0.0, 1.85, -1.95)
	back_wall.material_override = wood_mat
	back_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(back_wall)

	for wx in [-2.75, 2.75]:
		var side_w := MeshInstance3D.new()
		var swm := BoxMesh.new()
		swm.size = Vector3(0.24, 3.2, 2.4)
		side_w.mesh = swm
		side_w.position = Vector3(wx, 1.75, -0.85)
		side_w.material_override = dark_wood
		side_w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(side_w)

	# Slanted pitched wooden roof panels
	for side in [-1.0, 1.0]:
		var roof := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = Vector3(3.8, 0.22, 3.4)
		roof.mesh = rbm
		roof.position = Vector3(side * 1.65, 4.15, -0.75)
		roof.rotation.z = -side * 0.42
		roof.material_override = dark_wood
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(roof)

	# Round warm glowing window in the back wall
	var win := MeshInstance3D.new()
	var wcy := CylinderMesh.new()
	wcy.top_radius = 0.62
	wcy.bottom_radius = 0.62
	wcy.height = 0.34
	wcy.radial_segments = 16
	win.mesh = wcy
	win.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	win.position = Vector3(-1.15, 2.05, -1.90)
	win.material_override = warm_win
	win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(win)

	# Hanging golden-silver eternal knot ribbon inside the treehouse
	var knot_ring := MeshInstance3D.new()
	var ktm := TorusMesh.new()
	ktm.inner_radius = 0.24
	ktm.outer_radius = 0.31
	knot_ring.mesh = ktm
	knot_ring.position = Vector3(1.25, 2.15, -1.45)
	knot_ring.rotation_degrees = Vector3(85.0, 18.0, 0.0)
	knot_ring.material_override = warm_win
	knot_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(knot_ring)

	var warm_lt := OmniLight3D.new()
	warm_lt.light_color = Color(1.0, 0.87, 0.54)
	warm_lt.light_energy = 1.65
	warm_lt.omni_range = 11.5
	warm_lt.light_cull_mask = 1
	warm_lt.position = Vector3(0.0, 2.35, -0.4)
	root.add_child(warm_lt)

	# Decorative hanging miniature lantern on the porch beam
	root.add_child(create_miniature_lantern(Vector3(-2.6, 3.35, 0.35), 0.95, 301))
	root.add_child(create_miniature_lantern(Vector3(2.6, 3.35, 0.35), 1.15, 302))
	return root


static func create_hollow_tree_chamber(pos: Vector3, width: float = 18.0, height: float = 14.5, seed_val: int = 1) -> Node3D:
	## Enormous hollowed ancient silver-white tree interior for Region 04 ("The Abandoned Nursery").
	var root := Node3D.new()
	root.name = "HollowNurseryTree"
	root.position = pos

	var bark_mat := BarkMaterialHelper.create_bark_material({
		"is_hero_tree": true,
		"silver_bark_mix": 0.92,
		"albedo_tint": Color(0.68, 0.72, 0.86),
		"moss_albedo": Color(0.22, 0.24, 0.42),
		"moss_highlight": Color(0.76, 0.80, 0.94),
		"triplanar_scale": 0.28,
		"normal_strength": 0.30,
		"moss_amount": 0.48,
		"wetness": 0.08,
		"base_roughness": 0.92,
		"gold_rim_strength": 0.14,
	})

	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = Color(0.18, 0.15, 0.22)
	inner_mat.metallic = 0.0
	inner_mat.roughness = 0.92
	inner_mat.metallic_specular = 0.05

	# Curved hollow back-shell wall
	var back := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(width * 0.92, height, 1.1)
	back.mesh = bbm
	back.position = Vector3(0.0, height * 0.46, -3.6)
	back.material_override = inner_mat
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.visibility_range_end = 96.0
	root.add_child(back)

	# Massive left & right curved hollow trunk ribs framing the nursery chamber
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pcy := CylinderMesh.new()
		pcy.top_radius = 1.45
		pcy.bottom_radius = 2.05
		pcy.height = height * 1.15
		pcy.radial_segments = 12
		pillar.mesh = pcy
		pillar.position = Vector3(side * (width * 0.48), height * 0.48, -2.1)
		pillar.rotation.z = -side * 0.08
		pillar.material_override = bark_mat
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pillar.visibility_range_end = 96.0
		root.add_child(pillar)

		# Overarching upper branch rib forming the hollow tree ceiling
		var arch := MeshInstance3D.new()
		var acy := CylinderMesh.new()
		acy.top_radius = 0.72
		acy.bottom_radius = 1.15
		acy.height = width * 0.62
		acy.radial_segments = 10
		arch.mesh = acy
		arch.position = Vector3(side * (width * 0.24), height * 0.92, -2.3)
		arch.rotation.z = side * 1.18
		arch.material_override = bark_mat
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arch.visibility_range_end = 96.0
		root.add_child(arch)

	# Warm amber memory glow inside the hollow tree
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.82, 0.56)
	lt.light_energy = 1.05
	lt.omni_range = width * 0.85
	lt.light_cull_mask = 1
	lt.position = Vector3(0.0, height * 0.36, -1.2)
	root.add_child(lt)

	# Hanging miniature lanterns suspended from the hollow tree ceiling
	var l_count := 3
	for i in range(l_count):
		var frac := (float(i) / float(l_count - 1)) - 0.5
		var lx := frac * width * 0.62
		var cord := 2.4 + float((i + seed_val) % 3) * 0.9
		root.add_child(create_miniature_lantern(Vector3(lx, height * 0.86, -1.05 + float(i % 2) * 0.4), cord, seed_val * 17 + i))

	return root


static func create_wooden_cradle(pos: Vector3, seed_val: int = 1) -> Node3D:
	## Empty carved wooden nursery cradle gently rocking in the breeze.
	var root := _Ch2GentleRocker.new()
	root.name = "EmptyWoodenCradle"
	root.position = pos
	root.rock_phase = float(seed_val) * 1.37

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.31, 0.24)
	wood.metallic = 0.0
	wood.roughness = 0.90
	wood.metallic_specular = 0.06

	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.84, 0.86, 0.94, 0.85)
	cloth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloth.roughness = 0.72

	# Bassinet basket
	var base := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(1.38, 0.42, 0.76)
	base.mesh = bbm
	base.position = Vector3(0.0, 0.46, 0.0)
	base.material_override = wood
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(base)

	# Headboard & footboard
	for sx in [-0.66, 0.66]:
		var board := MeshInstance3D.new()
		var hbm := BoxMesh.new()
		hbm.size = Vector3(0.10, 0.72 if sx < 0.0 else 0.56, 0.80)
		board.mesh = hbm
		board.position = Vector3(sx, 0.58 if sx < 0.0 else 0.50, 0.0)
		board.material_override = wood
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(board)

		# Curved rocker rail
		var rocker := MeshInstance3D.new()
		var rtm := TorusMesh.new()
		rtm.inner_radius = 0.34
		rtm.outer_radius = 0.40
		rocker.mesh = rtm
		rocker.position = Vector3(sx * 0.78, 0.38, 0.0)
		rocker.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		rocker.scale = Vector3(1.0, 0.45, 1.0)
		rocker.material_override = wood
		rocker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rocker)

	# Soft folded empty blanket inside
	var blanket := MeshInstance3D.new()
	var blm := BoxMesh.new()
	blm.size = Vector3(1.12, 0.14, 0.62)
	blanket.mesh = blm
	blanket.position = Vector3(-0.06, 0.64, 0.0)
	blanket.material_override = cloth
	blanket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(blanket)

	return root


static func create_abandoned_shoes(pos: Vector3, seed_val: int = 1) -> Node3D:
	## Pair of tiny abandoned childhood shoes resting quietly on the nursery floor.
	var root := Node3D.new()
	root.name = "AbandonedShoes"
	root.position = pos

	var shoe_mat := StandardMaterial3D.new()
	shoe_mat.albedo_color = Color(0.54, 0.40, 0.34) if seed_val % 2 == 0 else Color(0.46, 0.50, 0.66)
	shoe_mat.roughness = 0.76

	for i in range(2):
		var sh := Node3D.new()
		sh.position = Vector3((float(i) - 0.5) * 0.28, 0.06, float(i) * 0.08 - 0.04)
		sh.rotation.y = 0.24 if i == 0 else -0.36
		var body := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.10
		sm.height = 0.24
		body.mesh = sm
		body.scale = Vector3(1.35, 0.62, 0.75)
		body.material_override = shoe_mat
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sh.add_child(body)
		root.add_child(sh)
	return root


static func create_broken_toy(pos: Vector3, kind: int = 0) -> Node3D:
	## Broken childhood toys: wooden rocking horse (0), wooden spinning top (1), stitched toy blocks (2).
	var root := Node3D.new()
	root.name = "BrokenChildhoodToy"
	root.position = pos

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.56, 0.42, 0.30)
	wood.roughness = 0.78

	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.76, 0.54, 0.62) if kind == 0 else Color(0.56, 0.78, 0.86)
	paint.roughness = 0.64

	if kind % 3 == 0:
		# Tipped-over small wooden horse
		var torso := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(0.54, 0.24, 0.18)
		torso.mesh = tbm
		torso.position = Vector3(0.0, 0.26, 0.0)
		torso.rotation_degrees = Vector3(0.0, 14.0, -24.0)
		torso.material_override = wood
		torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(torso)

		var head := MeshInstance3D.new()
		var hbm := BoxMesh.new()
		hbm.size = Vector3(0.22, 0.26, 0.16)
		head.mesh = hbm
		head.position = Vector3(0.28, 0.38, 0.02)
		head.rotation_degrees = Vector3(0.0, 14.0, -40.0)
		head.material_override = paint
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(head)
	elif kind % 3 == 1:
		# Fallen wooden spinning top
		var cone := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.20
		cy.bottom_radius = 0.02
		cy.height = 0.36
		cone.mesh = cy
		cone.position = Vector3(0.0, 0.16, 0.0)
		cone.rotation_degrees = Vector3(0.0, 0.0, 68.0)
		cone.material_override = paint
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cone)
	else:
		# Scattered wooden alphabet blocks
		for i in range(3):
			var blk := MeshInstance3D.new()
			var bbm := BoxMesh.new()
			bbm.size = Vector3(0.22, 0.22, 0.22)
			blk.mesh = bbm
			blk.position = Vector3(float(i - 1) * 0.24, 0.11 + (0.20 if i == 2 else 0.0), float(i % 2) * 0.12)
			blk.rotation.y = float(i) * 0.55
			blk.material_override = paint if i == 1 else wood
			blk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(blk)
	return root


static func create_miniature_lantern(pos: Vector3, cord_len: float = 2.4, seed_val: int = 1) -> Node3D:
	## Hanging miniature warm amber nursery lantern swaying softly from above.
	var root := _Ch2GentleRocker.new()
	root.name = "HangingMiniatureLantern"
	root.position = pos
	root.rock_phase = float(seed_val) * 1.91
	root.rock_amp = 0.055

	var cord := MeshInstance3D.new()
	var ccy := CylinderMesh.new()
	ccy.top_radius = 0.010
	ccy.bottom_radius = 0.010
	ccy.height = cord_len
	cord.mesh = ccy
	cord.position = Vector3(0.0, -cord_len * 0.5, 0.0)
	cord.material_override = Ch2EnvironmentProps.get_silk_strand_material()
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cord)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.24, 0.22, 0.28)
	cap_mat.metallic = 0.45
	cap_mat.roughness = 0.52

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(1.0, 0.90, 0.64, 0.92)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(1.0, 0.82, 0.44)
	glass_mat.emission_energy_multiplier = 2.6
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var globe := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.16
	sp.height = 0.36
	sp.radial_segments = 10
	sp.rings = 6
	globe.mesh = sp
	globe.position = Vector3(0.0, -cord_len - 0.16, 0.0)
	globe.material_override = glass_mat
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(globe)

	var cap := MeshInstance3D.new()
	var cap_cy := CylinderMesh.new()
	cap_cy.top_radius = 0.06
	cap_cy.bottom_radius = 0.19
	cap_cy.height = 0.12
	cap.mesh = cap_cy
	cap.position = Vector3(0.0, -cord_len + 0.02, 0.0)
	cap.material_override = cap_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cap)

	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.84, 0.48)
	lt.light_energy = 0.85
	lt.omni_range = 6.2
	lt.light_cull_mask = 1
	lt.position = Vector3(0.0, -cord_len - 0.16, 0.25)
	root.add_child(lt)
	return root


static func create_dust_books(pos: Vector3, seed_val: int = 1) -> Node3D:
	## Small stack of dust-covered storybook volumes.
	var root := Node3D.new()
	root.name = "DustCoveredBooks"
	root.position = pos
	var colors := [Color(0.36, 0.32, 0.48), Color(0.46, 0.34, 0.32), Color(0.28, 0.40, 0.44)]
	for i in range(3):
		var bk := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.44 - float(i) * 0.04, 0.09, 0.32 - float(i) * 0.02)
		bk.mesh = bm
		bk.position = Vector3(0.0, 0.05 + float(i) * 0.095, 0.0)
		bk.rotation.y = float(i + seed_val) * 0.35
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[(i + seed_val) % colors.size()]
		mat.roughness = 0.90
		bk.material_override = mat
		bk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bk)
	return root


static func create_glowing_footprints(start_pos: Vector3, offsets: Array[Vector3]) -> Node3D:
	## Tiny glowing child footprints softly leading Lumi through the Abandoned Nursery.
	var root := Node3D.new()
	root.name = "TinyGlowingFootprints"
	root.position = start_pos

	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.84, 0.96, 1.0, 0.72)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fmat.emission_enabled = true
	fmat.emission = Color(0.72, 0.94, 1.0)
	fmat.emission_energy_multiplier = 2.0
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(offsets.size()):
		var fp := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.09
		sp.height = 0.22
		sp.radial_segments = 8
		sp.rings = 4
		fp.mesh = sp
		fp.scale = Vector3(1.25, 0.14, 0.65)
		fp.position = offsets[i] + Vector3(0.0, 0.03, (0.12 if i % 2 == 0 else -0.12))
		fp.material_override = fmat
		fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fp.visibility_range_end = 56.0
		root.add_child(fp)
	return root


static func create_old_music_box(pos: Vector3, box_id: String, whisper_fa: String, calm_child_id: String = "") -> Ch2OldMusicBox:
	var mb := Ch2OldMusicBox.new()
	mb.position = pos
	mb.box_id = box_id
	mb.whisper_fa = whisper_fa
	mb.calm_child_id = calm_child_id
	return mb


static func create_forgotten_child(pos: Vector3, child_id: String, child_name_fa: String, whisper_fa: String, hearth_pos: Vector3) -> Ch2ForgottenChild:
	var fc := Ch2ForgottenChild.new()
	fc.position = pos
	fc.child_id = child_id
	fc.child_name_fa = child_name_fa
	fc.whisper_fa = whisper_fa
	fc.hearth_target_pos = hearth_pos
	return fc


static func create_nursery_hearth(pos: Vector3) -> Ch2NurseryHearth:
	var h := Ch2NurseryHearth.new()
	h.position = pos
	return h


static func create_silent_weaver_boss(pos: Vector3, crystal_positions: Array[Vector3], memory_drop_pos: Vector3) -> Ch2SilentWeaverBoss:
	var b := Ch2SilentWeaverBoss.new()
	b.position = pos
	b.crystal_positions = crystal_positions
	b.memory_drop_pos = memory_drop_pos
	return b


# ==============================================================================
# HELPER: GENTLE ROCKER (CRADLES & HANGING MINIATURE LANTERNS)
# ==============================================================================
class _Ch2GentleRocker extends Node3D:
	var rock_phase: float = 0.0
	var rock_amp: float = 0.045
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		rotation.z = sin(_t * 1.45 + rock_phase) * rock_amp


# ==============================================================================
# REGION 03: MOVING SPIRIT THREAD ANCHOR POINT
# ==============================================================================
class Ch2MovingGrappleAnchor extends Node3D:
	var move_offset: Vector3 = Vector3(5.0, 0.0, 0.0)
	var move_speed: float = 1.0
	var phase_offset: float = 0.0

	var _origin: Vector3 = Vector3.ZERO
	var _ring: MeshInstance3D
	var _core: MeshInstance3D
	var _light: OmniLight3D
	var _time: float = 0.0
	var _latch_flash: float = 0.0

	func get_thread_target_kind() -> String:
		return "anchor"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return is_visible_in_tree()

	func on_grapple_latched() -> void:
		_latch_flash = 1.0

	func _ready() -> void:
		_origin = position
		add_to_group("silver_grapple_anchors")
		add_to_group("spirit_thread_targets")

		_core = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.26
		sp.height = 0.52
		_core.mesh = sp
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.88, 0.98, 1.0)
		cmat.emission_enabled = true
		cmat.emission = Color(0.76, 0.96, 1.0)
		cmat.emission_energy_multiplier = 2.6
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_core.material_override = cmat
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_core)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.46
		tm.outer_radius = 0.58
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.92, 0.64, 0.84)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.88, 0.56)
		rmat.emission_energy_multiplier = 2.1
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = rmat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.88, 0.96, 1.0)
		_light.light_energy = 0.92
		_light.omni_range = 6.2
		_light.light_cull_mask = 1
		add_child(_light)

	func _process(delta: float) -> void:
		_time += delta
		var s := 0.5 + 0.5 * sin(_time * move_speed + phase_offset)
		position = _origin + move_offset * s
		if _latch_flash > 0.0:
			_latch_flash = maxf(0.0, _latch_flash - delta * 2.5)
		var pulse := 1.0 + sin(_time * 3.8) * 0.14 + _latch_flash * 0.45
		if _ring != null:
			_ring.scale = Vector3.ONE * pulse
			_ring.rotation.y += delta * 2.1
		if _light != null:
			_light.light_energy = 0.92 + _latch_flash * 1.45


# ==============================================================================
# REGION 04: INTERACTIVE / AMBIENT OLD MUSIC BOX
# ==============================================================================
class Ch2OldMusicBox extends Area3D:
	var box_id: String = "music_box_1"
	var whisper_fa: String = ""
	var calm_child_id: String = ""

	var _playing_timer: float = 0.0
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _key_node: Node3D
	var _light: OmniLight3D
	var _note_ring: MeshInstance3D
	var _note_mat: StandardMaterial3D
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("resonance_crystals")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.4
		cs.shape = sp
		add_child(cs)

		var box_mat := StandardMaterial3D.new()
		box_mat.albedo_color = Color(0.38, 0.25, 0.20)
		box_mat.roughness = 0.72

		var brass_mat := StandardMaterial3D.new()
		brass_mat.albedo_color = Color(0.96, 0.84, 0.50)
		brass_mat.metallic = 0.55
		brass_mat.roughness = 0.30
		brass_mat.emission_enabled = true
		brass_mat.emission = Color(1.0, 0.86, 0.46)
		brass_mat.emission_energy_multiplier = 1.2

		var base := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(0.68, 0.40, 0.52)
		base.mesh = bbm
		base.position = Vector3(0.0, 0.20, 0.0)
		base.material_override = box_mat
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(base)

		var lid := MeshInstance3D.new()
		var lbm := BoxMesh.new()
		lbm.size = Vector3(0.68, 0.08, 0.52)
		lid.mesh = lbm
		lid.position = Vector3(0.0, 0.52, -0.24)
		lid.rotation_degrees = Vector3(-68.0, 0.0, 0.0)
		lid.material_override = box_mat
		lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lid)

		_key_node = Node3D.new()
		_key_node.position = Vector3(0.0, 0.54, 0.0)
		add_child(_key_node)
		var dancer := MeshInstance3D.new()
		var dsp := SphereMesh.new()
		dsp.radius = 0.11
		dsp.height = 0.32
		dancer.mesh = dsp
		dancer.material_override = brass_mat
		dancer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_key_node.add_child(dancer)

		_note_ring = MeshInstance3D.new()
		var ntm := TorusMesh.new()
		ntm.inner_radius = 0.45
		ntm.outer_radius = 0.50
		_note_ring.mesh = ntm
		_note_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_note_ring.position = Vector3(0.0, 0.58, 0.0)
		_note_mat = StandardMaterial3D.new()
		_note_mat.albedo_color = Color(1.0, 0.90, 0.62, 0.0)
		_note_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_note_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_note_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_note_mat.emission_enabled = true
		_note_mat.emission = Color(1.0, 0.88, 0.56)
		_note_mat.emission_energy_multiplier = 2.0
		_note_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_note_ring.material_override = _note_mat
		_note_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_note_ring)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.88, 0.54)
		_light.light_energy = 0.55
		_light.omni_range = 5.5
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 0.65, 0.25)
		add_child(_light)

	func _on_body_entered(b: Node3D) -> void:
		if not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			b.call("set_custom_interact_prompt", "لمس «تعامل» برای نواختن جعبه‌موسیقی قدیمی" if touch else "کلید [E] برای نواختن جعبه‌موسیقی قدیمی")
		if _playing_timer <= 0.0:
			play_lullaby(false)

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func on_light_burst_hit() -> void:
		play_lullaby(true)

	func play_lullaby(emit_whisper: bool = true) -> void:
		_playing_timer = 4.2
		AudioManager.play_sfx_3d("music_box_lullaby", global_position, -4.5, randf_range(0.96, 1.04), 26.0, 6.0)
		if emit_whisper and not whisper_fa.is_empty():
			GameState.lore_whisper.emit(whisper_fa)
		# Environmental puzzle link: playing the lullaby calms & purifies nearby Forgotten Children!
		for ch in get_tree().get_nodes_in_group("forgotten_children"):
			if ch is Node3D and is_instance_valid(ch):
				var cid: String = str(ch.get("child_id")) if ch.get("child_id") != null else ""
				var dist := (ch as Node3D).global_position.distance_to(global_position)
				if (not calm_child_id.is_empty() and cid == calm_child_id) or dist <= 11.5:
					if ch.has_method("purify_gently"):
						ch.call("purify_gently", "music_box")

	func _process(delta: float) -> void:
		_time += delta
		if _player_near and Input.is_action_just_pressed("interact"):
			play_lullaby(true)
		if _playing_timer > 0.0:
			_playing_timer = maxf(0.0, _playing_timer - delta)
			if _key_node != null:
				_key_node.rotation.y += delta * 2.4
			if _light != null:
				_light.light_energy = 1.35 + sin(_time * 4.5) * 0.25
			if _note_ring != null and _note_mat != null:
				var rp := fposmod(_time * 0.72, 1.0)
				_note_ring.scale = Vector3.ONE * lerpf(0.7, 2.4, rp)
				_note_mat.albedo_color.a = (1.0 - rp) * 0.55
		else:
			if _light != null:
				_light.light_energy = 0.55 + sin(_time * 2.0) * 0.10
			if _note_mat != null:
				_note_mat.albedo_color.a = 0.0


# ==============================================================================
# REGION 04: FORGOTTEN CHILDREN (FRIGHTENED CORRUPTED SPIRITS — GENTLE PURIFICATION)
# ==============================================================================
class Ch2ForgottenChild extends Area3D:
	var child_id: String = "nursery_child_1"
	var child_name_fa: String = "کودکِ فراموش‌شده"
	var whisper_fa: String = ""
	var hearth_target_pos: Vector3 = Vector3.ZERO

	var is_purified: bool = false
	var _player_near: bool = false
	var _player_ref: Node3D = null
	var _time: float = 0.0
	var _depart_t: float = 0.0
	var _body_root: Node3D
	var _cloak_mat: StandardMaterial3D
	var _eye_mat: StandardMaterial3D
	var _mist_mesh: MeshInstance3D
	var _light: OmniLight3D

	func _ready() -> void:
		# Explicitly NOT in "enemies" group so combat never requires or rewards attacking them!
		add_to_group("forgotten_children")
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.6
		cs.shape = sp
		add_child(cs)

		_body_root = Node3D.new()
		add_child(_body_root)

		_cloak_mat = StandardMaterial3D.new()
		_cloak_mat.albedo_color = Color(0.24, 0.20, 0.38, 0.88)
		_cloak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cloak_mat.emission_enabled = true
		_cloak_mat.emission = Color(0.42, 0.34, 0.68)
		_cloak_mat.emission_energy_multiplier = 0.85

		_eye_mat = StandardMaterial3D.new()
		_eye_mat.albedo_color = Color(0.92, 0.96, 1.0)
		_eye_mat.emission_enabled = true
		_eye_mat.emission = Color(0.84, 0.95, 1.0)
		_eye_mat.emission_energy_multiplier = 2.4
		_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Small curled child-spirit silhouette
		var gown := MeshInstance3D.new()
		var gcy := CylinderMesh.new()
		gcy.top_radius = 0.14
		gcy.bottom_radius = 0.30
		gcy.height = 0.64
		gown.mesh = gcy
		gown.position = Vector3(0.0, 0.36, 0.0)
		gown.material_override = _cloak_mat
		gown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(gown)

		var head := MeshInstance3D.new()
		var hsp := SphereMesh.new()
		hsp.radius = 0.20
		hsp.height = 0.40
		head.mesh = hsp
		head.position = Vector3(0.0, 0.82, 0.0)
		head.material_override = _cloak_mat
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(head)

		for ex in [-0.065, 0.065]:
			var eye := MeshInstance3D.new()
			var esp := SphereMesh.new()
			esp.radius = 0.032
			esp.height = 0.064
			eye.mesh = esp
			eye.position = Vector3(ex, 0.84, 0.17)
			eye.material_override = _eye_mat
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body_root.add_child(eye)

		# Frightened shadow-corruption mist shell surrounding the child
		_mist_mesh = MeshInstance3D.new()
		var msp := SphereMesh.new()
		msp.radius = 0.68
		msp.height = 1.36
		_mist_mesh.mesh = msp
		_mist_mesh.position = Vector3(0.0, 0.56, 0.0)
		var mmat := StandardMaterial3D.new()
		mmat.albedo_color = Color(0.18, 0.12, 0.30, 0.44)
		mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mist_mesh.material_override = mmat
		_mist_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(_mist_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.62, 0.54, 0.96)
		_light.light_energy = 0.88
		_light.omni_range = 6.0
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 0.72, 0.35)
		add_child(_light)

		if bool(GameState.ch2_quest_progress.get(child_id, false)):
			is_purified = true
			visible = false
			set_process(false)

	func _on_body_entered(b: Node3D) -> void:
		if is_purified or not b.is_in_group("player"):
			return
		_player_near = true
		_player_ref = b
		if b.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			b.call("set_custom_interact_prompt", "لمس «تعامل» یا «نور روحانی» برای آرام کردن کودکِ فراموش‌شده" if touch else "کلید [E] یا نور روحانی برای آرام کردن کودکِ فراموش‌شده")

	func _on_body_exited(b: Node3D) -> void:
		if b == _player_ref:
			_player_near = false
			if b.has_method("set_custom_interact_prompt"):
				b.call("set_custom_interact_prompt", "")
			_player_ref = null

	func on_light_burst_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		purify_gently("light_burst")

	func purify_gently(_method: String = "interact") -> void:
		if is_purified:
			return
		is_purified = true
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
			_player_ref.call("set_custom_interact_prompt", "")
		if _mist_mesh != null:
			_mist_mesh.visible = false
		if _cloak_mat != null:
			_cloak_mat.albedo_color = Color(1.0, 0.96, 0.84, 0.96)
			_cloak_mat.emission = Color(1.0, 0.90, 0.62)
			_cloak_mat.emission_energy_multiplier = 2.4
		if _light != null:
			_light.light_color = Color(1.0, 0.92, 0.66)
			_light.light_energy = 1.85

		AudioManager.play_sfx("flower_chime", -3.0, 1.28)
		AudioManager.play_sfx("sanctuary", -7.0, 1.18)
		CombatVFX.spawn_purification_butterfly(global_position + Vector3(0.0, 0.9, 0.0), true, 1.0)
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 0.7, 0.0), 1.1)

		# Record child rescued in GameState & update the 3-child rescue quest
		GameState.ch2_quest_progress[child_id] = true
		var rescued := 0
		for cid in ["nursery_child_1", "nursery_child_2", "nursery_child_3"]:
			if bool(GameState.ch2_quest_progress.get(cid, false)):
				rescued += 1

		var status_fa := ""
		if rescued >= 3:
			status_fa = "هر سه کودکِ فراموش‌شده به اجاقِ گرمِ مهد بازگشتند! محراب پنهان گشوده شد."
		else:
			status_fa = UIThemeHelper.to_persian_digits("کودکانِ آرام‌شده: %d از ۳ — آنان را در اجاقِ مهد به هم برسان." % rescued)
		GameState.update_side_quest("q_forgotten_children", "ارواحِ کودکانِ فراموش‌شده", rescued, 3, status_fa)
		if not whisper_fa.is_empty():
			GameState.lore_whisper.emit(whisper_fa)

		# Notify Nursery Hearth to update its reunited lantern flames
		for h in get_tree().get_nodes_in_group("nursery_hearths"):
			if h != null and is_instance_valid(h) and h.has_method("refresh_reunion_state"):
				h.call("refresh_reunion_state")

		_depart_t = 0.001

	func _process(delta: float) -> void:
		_time += delta
		if not is_purified:
			if _player_near and Input.is_action_just_pressed("interact"):
				purify_gently("interact")
				return
			# Gentle frightened shiver until calmed by Lumi
			if _body_root != null:
				_body_root.position.x = sin(_time * 18.0) * 0.025
				_body_root.position.y = sin(_time * 2.4) * 0.06
		elif _depart_t > 0.0:
			_depart_t += delta
			var p := clampf(_depart_t / 1.9, 0.0, 1.0)
			if _body_root != null:
				_body_root.position.y = p * 2.8 + sin(_time * 6.0) * 0.14
				_body_root.scale = Vector3.ONE * (1.0 - p * 0.65)
			if _light != null:
				_light.light_energy = lerpf(1.85, 0.0, p)
			if p >= 1.0:
				visible = false
				set_process(false)


# ==============================================================================
# REGION 04: NURSERY HEARTH (REUNITING ALL 3 CHILDREN UNLOCKS HIDDEN SANCTUARY)
# ==============================================================================
class Ch2NurseryHearth extends Node3D:
	var _scn_sanctuary: PackedScene = preload("res://scenes/sanctuary.tscn")
	var _child_orbs: Array[Node3D] = []
	var _hidden_sanctuary: Node3D = null
	var _hearth_light: OmniLight3D
	var _unlocked: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("nursery_hearths")

		var stone_mat := StandardMaterial3D.new()
		stone_mat.albedo_color = Color(0.40, 0.42, 0.54)
		stone_mat.roughness = 0.72

		var ring := MeshInstance3D.new()
		var rcy := CylinderMesh.new()
		rcy.top_radius = 1.65
		rcy.bottom_radius = 1.95
		rcy.height = 0.42
		rcy.radial_segments = 14
		ring.mesh = rcy
		ring.position = Vector3(0.0, 0.21, 0.0)
		ring.material_override = stone_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)

		# Three child spirit reunion lanterns orbiting softly above the hearth
		for i in range(3):
			var orb := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.20
			sp.height = 0.44
			orb.mesh = sp
			var omat := StandardMaterial3D.new()
			omat.albedo_color = Color(1.0, 0.94, 0.74, 0.92)
			omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			omat.emission_enabled = true
			omat.emission = Color(1.0, 0.88, 0.54)
			omat.emission_energy_multiplier = 2.4
			omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			orb.material_override = omat
			orb.position = Vector3((float(i) - 1.0) * 0.95, 1.45, -0.25)
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			orb.visible = false
			add_child(orb)
			_child_orbs.append(orb)

		_hearth_light = OmniLight3D.new()
		_hearth_light.light_color = Color(1.0, 0.86, 0.54)
		_hearth_light.light_energy = 0.65
		_hearth_light.omni_range = 10.5
		_hearth_light.light_cull_mask = 1
		_hearth_light.position = Vector3(0.0, 1.6, 0.5)
		add_child(_hearth_light)

		refresh_reunion_state()

	func refresh_reunion_state() -> void:
		var count := 0
		var ids := ["nursery_child_1", "nursery_child_2", "nursery_child_3"]
		for i in range(ids.size()):
			var rescued := bool(GameState.ch2_quest_progress.get(ids[i], false))
			if i < _child_orbs.size() and is_instance_valid(_child_orbs[i]):
				_child_orbs[i].visible = rescued
			if rescued:
				count += 1
		if _hearth_light != null:
			_hearth_light.light_energy = 0.65 + float(count) * 0.48
		if count >= 3 and not _unlocked:
			_unlock_hidden_sanctuary()

	func _unlock_hidden_sanctuary() -> void:
		_unlocked = true
		if _hidden_sanctuary == null:
			_hidden_sanctuary = _scn_sanctuary.instantiate() as Node3D
			_hidden_sanctuary.position = Vector3(0.0, 0.44, 0.0)
			_hidden_sanctuary.set("sanctuary_id", 219)
			_hidden_sanctuary.set("sanctuary_name", "محراب پنهان مهدِ متروک")
			add_child(_hidden_sanctuary)
		if not GameState.has_secret("ch2_secret_nursery_sanctuary"):
			GameState.discover_secret(
				"ch2_secret_nursery_sanctuary",
				"محراب پنهان مهدِ متروک",
				"با گرد هم آمدن سه کودکِ فراموش‌شده، اجاقِ خاموشِ مهد دوباره روشن شد و محرابی پنهان پدیدار گشت."
			)
			# Gentle spiritual blessing reward: restore full health & energy + subtle max energy boost
			GameState.max_energy = maxf(GameState.max_energy, 115.0)
			GameState.set_health(GameState.max_health)
			GameState.set_energy(GameState.max_energy)
			GameState.save_checkpoint()
			AudioManager.play_sfx("unlock", -2.0, 1.08)
			CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 1.2, 0.0), 6.2)

	func _process(delta: float) -> void:
		_time += delta
		for i in range(_child_orbs.size()):
			var orb := _child_orbs[i]
			if is_instance_valid(orb) and orb.visible:
				orb.position.y = 1.45 + sin(_time * 2.2 + float(i) * 1.9) * 0.18


# ==============================================================================
# REGION 04: MINI-BOSS 01 — THE SILENT WEAVER («بافنده‌ی خاموش»)
# Elevated Corrupted Anchor Crystals + Sweeping Silk Traps + Memory 03 Release
# ==============================================================================
class Ch2WeaverAnchorCrystal extends Node3D:
	signal crystal_destroyed(crystal_node: Node3D)

	var crystal_hp: float = 45.0
	var is_destroyed: bool = false

	var _mesh: MeshInstance3D
	var _mat: StandardMaterial3D
	var _light: OmniLight3D
	var _time: float = 0.0
	var _hit_flash: float = 0.0

	func get_hit_center() -> Vector3:
		return global_position + Vector3(0.0, 0.55, 0.0)

	func get_hit_radius() -> float:
		return 1.25

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 0.55, 0.0)

	func is_thread_target_available() -> bool:
		return not is_destroyed and is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		# Pulling a corrupted anchor crystal with Spirit Thread shatters it cleanly!
		take_combat_damage(crystal_hp + 5.0, global_position, Vector3.ZERO, "spirit_thread")

	func on_light_burst_hit() -> void:
		take_combat_damage(26.0, global_position, Vector3.ZERO, "light_burst")

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		take_combat_damage(30.0, global_position, Vector3.ZERO, "resonance_pulse")

	func _ready() -> void:
		add_to_group("enemies")
		add_to_group("boss_targets")
		add_to_group("silent_weaver_crystals")
		add_to_group("spirit_thread_targets")

		_mesh = MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.86, 1.48, 0.86)
		_mesh.mesh = pr
		_mesh.position = Vector3(0.0, 0.55, 0.0)
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.56, 0.24, 0.78)
		_mat.emission_enabled = true
		_mat.emission = Color(0.74, 0.36, 0.98)
		_mat.emission_energy_multiplier = 2.4
		_mesh.material_override = _mat
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.76, 0.40, 1.0)
		_light.light_energy = 1.25
		_light.omni_range = 6.8
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 0.65, 0.45)
		add_child(_light)

	func take_combat_damage(amount: float, _hit_pos: Vector3, _knockback: Vector3, _source: String) -> void:
		if is_destroyed:
			return
		crystal_hp -= amount
		_hit_flash = 1.0
		AudioManager.play_combat_sfx_3d("enemy_dark_hit", global_position, AudioManager.BUS_BOSS_COMBAT, -5.0, 1.18, 0.05)
		if crystal_hp <= 0.0:
			_shatter()

	func _shatter() -> void:
		is_destroyed = true
		remove_from_group("enemies")
		remove_from_group("boss_targets")
		remove_from_group("spirit_thread_targets")
		CombatVFX.spawn_light_explosion_wave(global_position + Vector3(0.0, 0.55, 0.0), 4.2)
		CombatVFX.spawn_purification_butterfly(global_position + Vector3(0.0, 0.75, 0.0), true, 0.8)
		AudioManager.play_combat_sfx_3d("thread_crystal_release", global_position, AudioManager.BUS_BOSS_COMBAT, -2.5, 0.92, 0.03)
		visible = false
		crystal_destroyed.emit(self)

	func _process(delta: float) -> void:
		if is_destroyed:
			return
		_time += delta
		_hit_flash = maxf(0.0, _hit_flash - delta * 3.8)
		if _mesh != null:
			_mesh.rotation.y += delta * 1.4
			_mesh.position.y = 0.55 + sin(_time * 2.8) * 0.14
		if _mat != null:
			_mat.emission_energy_multiplier = 2.4 + _hit_flash * 2.5 + sin(_time * 4.0) * 0.35


class Ch2SilentWeaverBoss extends Node3D:
	## MINI-BOSS 01: THE SILENT WEAVER («بافنده‌ی خاموش»)
	## Hovering shadow entity controlling giant silver-violet threads from above.
	## Player avoids sweeping silk traps, uses Spirit Thread (F) to reach elevated platforms,
	## and destroys the 3 corrupted anchor crystals. Upon purification, dissolves peacefully
	## into silver/gold particles & butterflies and releases Memory Fragment 03.
	signal weaver_purified

	const BOSS_ID := "silent_weaver"
	const BOSS_NAME_FA := "بافنده‌ی خاموش"
	const MAX_HP := 300.0

	var crystal_positions: Array[Vector3] = []
	var memory_drop_pos: Vector3 = Vector3.ZERO

	var _scn_memory: PackedScene = preload("res://scenes/memory_fragment.tscn")
	var _activated: bool = false
	var _purified: bool = false
	var _hp: float = MAX_HP
	var _phase: int = 1
	var _time: float = 0.0
	var _sweep_timer: float = 2.6
	var _sweep_active: bool = false
	var _sweep_t: float = 0.0
	var _sweep_dir: float = 1.0
	var _sweep_y: float = 9.4
	var _stagger_timer: float = 0.0

	var _player_ref: Node3D = null
	var _body_root: Node3D
	var _sweep_beam: MeshInstance3D
	var _sweep_mat: StandardMaterial3D
	var _crystals: Array[Ch2WeaverAnchorCrystal] = []
	var _tether_meshes: Array[MeshInstance3D] = []
	var _boss_light: OmniLight3D
	var _memory_spawned: bool = false

	func _ready() -> void:
		_build_weaver_rig()
		_spawn_anchor_crystals()
		if GameState.is_miniboss_defeated(BOSS_ID):
			_purified = true
			visible = false
			for c in _crystals:
				if is_instance_valid(c):
					c.is_destroyed = true
					c.visible = false
			_spawn_memory_fragment_03()
			set_process(false)

	func _build_weaver_rig() -> void:
		_body_root = Node3D.new()
		add_child(_body_root)

		var shadow_mat := StandardMaterial3D.new()
		shadow_mat.albedo_color = Color(0.05, 0.05, 0.12, 0.92)
		shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow_mat.roughness = 0.72

		var silver_eye := StandardMaterial3D.new()
		silver_eye.albedo_color = Color(0.92, 0.90, 1.0)
		silver_eye.emission_enabled = true
		silver_eye.emission = Color(0.84, 0.72, 1.0)
		silver_eye.emission_energy_multiplier = 3.0
		silver_eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Draped shadow cloak & weaver crown hovering above the nursery arena
		var cloak := MeshInstance3D.new()
		var ccy := CylinderMesh.new()
		ccy.top_radius = 0.65
		ccy.bottom_radius = 1.65
		ccy.height = 3.4
		cloak.mesh = ccy
		cloak.material_override = shadow_mat
		cloak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(cloak)

		var hood := MeshInstance3D.new()
		var hsp := SphereMesh.new()
		hsp.radius = 0.85
		hsp.height = 1.75
		hood.mesh = hsp
		hood.position = Vector3(0.0, 1.65, 0.0)
		hood.material_override = shadow_mat
		hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(hood)

		# Three quiet glowing eyes peering down from the shadow hood
		for ex in [-0.28, 0.0, 0.28]:
			var eye := MeshInstance3D.new()
			var esp := SphereMesh.new()
			esp.radius = 0.085
			esp.height = 0.17
			eye.mesh = esp
			eye.position = Vector3(ex, 1.68 + (0.10 if ex == 0.0 else 0.0), 0.76)
			eye.material_override = silver_eye
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body_root.add_child(eye)

		# Long spindly puppeteer weaver arms holding giant silk threads
		for side in [-1.0, 1.0]:
			var arm := MeshInstance3D.new()
			var acy := CylinderMesh.new()
			acy.top_radius = 0.12
			acy.bottom_radius = 0.05
			acy.height = 4.2
			arm.mesh = acy
			arm.position = Vector3(side * 2.1, 0.4, 0.0)
			arm.rotation.z = side * 0.92
			arm.material_override = shadow_mat
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body_root.add_child(arm)

		# Sweeping Silk Trap beam (telegraphs softly, then sweeps across arena)
		_sweep_beam = MeshInstance3D.new()
		_sweep_beam.top_level = true
		var sbm := BoxMesh.new()
		sbm.size = Vector3(26.0, 0.26, 1.4)
		_sweep_beam.mesh = sbm
		_sweep_mat = StandardMaterial3D.new()
		_sweep_mat.albedo_color = Color(0.86, 0.68, 1.0, 0.0)
		_sweep_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sweep_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_sweep_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_sweep_mat.emission_enabled = true
		_sweep_mat.emission = Color(0.78, 0.52, 1.0)
		_sweep_mat.emission_energy_multiplier = 2.6
		_sweep_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sweep_beam.material_override = _sweep_mat
		_sweep_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sweep_beam.visible = false
		add_child(_sweep_beam)

		_boss_light = OmniLight3D.new()
		_boss_light.light_color = Color(0.76, 0.58, 1.0)
		_boss_light.light_energy = 1.6
		_boss_light.omni_range = 14.0
		_boss_light.light_cull_mask = 1
		_boss_light.position = Vector3(0.0, 0.8, 1.0)
		add_child(_boss_light)

	func _spawn_anchor_crystals() -> void:
		var silk_mat := Ch2EnvironmentProps.get_corrupted_silk_material()
		for i in range(crystal_positions.size()):
			var cpos := crystal_positions[i]
			var cr := Ch2WeaverAnchorCrystal.new()
			cr.name = "CorruptedAnchorCrystal_%d" % (i + 1)
			cr.position = cpos - position
			add_child(cr)
			cr.crystal_destroyed.connect(_on_crystal_destroyed)
			_crystals.append(cr)

			# Giant silk tether connecting The Silent Weaver down to each anchor crystal
			var tether := Ch2EnvironmentProps._add_silk_segment(self, Vector3(0.0, 0.2, 0.0), cr.position + Vector3(0.0, 0.8, 0.0), 0.045, silk_mat)
			_tether_meshes.append(tether)

	func _on_crystal_destroyed(crystal_node: Node3D) -> void:
		if _purified:
			return
		if not _activated:
			_activate_boss()
		var idx := _crystals.find(crystal_node)
		if idx >= 0 and idx < _tether_meshes.size() and is_instance_valid(_tether_meshes[idx]):
			_tether_meshes[idx].visible = false

		var remaining := 0
		for c in _crystals:
			if is_instance_valid(c) and not c.is_destroyed:
				remaining += 1

		_hp = float(remaining) * 100.0
		_phase = clampi(4 - remaining, 1, 3)
		_stagger_timer = 1.6
		_sweep_active = false
		if _sweep_beam != null:
			_sweep_beam.visible = false

		GameState.boss_health_changed.emit(_hp, MAX_HP, _phase)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -4.5, 1.08 + float(_phase) * 0.06, 0.02)

		if remaining <= 0:
			_purify_weaver()
		else:
			GameState.lore_whisper.emit(UIThemeHelper.to_persian_digits("بلور لنگرِ فاسد درهم شکست! %d بلور دیگر برای آرام کردن «بافنده‌ی خاموش» باقی مانده است." % remaining))

	func _activate_boss() -> void:
		_activated = true
		GameState.boss_encounter_started.emit(BOSS_NAME_FA, MAX_HP)
		AudioManager.set_danger_level(0.68)
		AudioManager.play_combat_sfx_3d("boss_roar", global_position, AudioManager.BUS_BOSS_COMBAT, -4.5, 0.96, 0.02)
		GameState.lore_whisper.emit("«بافنده‌ی خاموش» از بلندا تارهایش را می‌تند! از تله‌های ابریشمی بگریز و با رشته‌ی روح (F) سه بلور لنگرِ فاسد را درهم بشکن.")

	func _purify_weaver() -> void:
		_purified = true
		_sweep_active = false
		if _sweep_beam != null:
			_sweep_beam.visible = false
		AudioManager.set_danger_level(0.0)
		AudioManager.play_combat_sfx_3d("boss_purify", global_position, AudioManager.BUS_BOSS_COMBAT, -2.5, 1.06, 0.02)

		# Peaceful dissolution into silver & golden particles + purification butterflies (zero gore)
		CombatVFX.spawn_light_explosion_wave(global_position, 7.2)
		for i in range(12):
			CombatVFX.spawn_purification_butterfly(
				global_position + Vector3(randf_range(-2.6, 2.6), randf_range(-1.4, 2.2), 0.0),
				i < 3,
				1.0
			)
		GameState.record_enemy_purified()
		GameState.mark_miniboss_defeated(BOSS_ID)
		GameState.lore_whisper.emit("«بافنده‌ی خاموش» در بارانی از نور نقره‌ای و پروانه‌های طلایی آرام گرفت و خاطره‌ی ۰۳ را رها کرد...")
		_spawn_memory_fragment_03()
		weaver_purified.emit()
		visible = false
		set_process(false)

	func _spawn_memory_fragment_03() -> void:
		if _memory_spawned or get_parent() == null:
			return
		_memory_spawned = true
		var mem := _scn_memory.instantiate() as Node3D
		mem.position = memory_drop_pos
		mem.set("memory_id", "ch2_mem_3")
		mem.set("memory_title", "خاطره‌ی ۰۳: لالایی مهدِ متروک")
		mem.set("memory_text", "در دل درختان توخالی مهد، لالاییِ مادران و خنده‌ی کودکان هنوز در نور فانوس‌های کوچک زنده است.")
		mem.set("vignette_lines", PackedStringArray([
			"«در دلِ این درختان کهن، روزی گهواره‌ها با آوازِ آرامِ لالایی تکان می‌خوردند...»",
			"«بافنده‌ی خاموش تنها سایه‌ای از ترسِ فراموش‌شدن بود؛ اکنون نورِ تو آرامش را به این مهد بازگرداند.»",
		]))
		mem.set("vignette_image_path", "res://assets/textures/memory_ch02_nursery_lullaby.png")
		get_parent().add_child(mem)

	func _process(delta: float) -> void:
		if _purified:
			return
		_time += delta
		if _player_ref == null or not is_instance_valid(_player_ref):
			var players := get_tree().get_nodes_in_group("player")
			if players.size() > 0:
				_player_ref = players[0] as Node3D
		if _player_ref == null:
			return

		if _body_root != null:
			_body_root.position.y = sin(_time * 1.8) * 0.38
			_body_root.rotation.z = sin(_time * 1.1) * 0.06

		var dist_x := absf(_player_ref.global_position.x - global_position.x)
		if not _activated and dist_x < 17.0:
			_activate_boss()
		if not _activated:
			return

		if _stagger_timer > 0.0:
			_stagger_timer -= delta
			return

		if not _sweep_active:
			_sweep_timer -= delta
			if _sweep_timer <= 0.0:
				_sweep_active = true
				_sweep_t = 0.0
				_sweep_dir = 1.0 if (_phase % 2 == 1) else -1.0
				_sweep_y = clampf(_player_ref.global_position.y + 0.5, 8.6, 13.8)
				if _sweep_beam != null:
					_sweep_beam.visible = true
				AudioManager.play_combat_sfx_3d("boss_wave", global_position, AudioManager.BUS_BOSS_COMBAT, -5.5, 1.05, 0.04)
		else:
			_sweep_t += delta
			var telegraph_dur := 0.85
			var strike_dur := 0.65
			var sweep_pos := Vector3(global_position.x, _sweep_y, 0.0)
			if _sweep_t < telegraph_dur:
				# Soft warning shimmer before the sweeping silk trap snaps across
				var tp := _sweep_t / telegraph_dur
				if _sweep_beam != null and _sweep_mat != null:
					_sweep_beam.global_position = sweep_pos
					_sweep_beam.scale = Vector3(1.0, 0.45 + tp * 0.45, 1.0)
					_sweep_mat.albedo_color = Color(0.86, 0.72, 1.0, 0.22 + 0.25 * absf(sin(_time * 18.0)))
			elif _sweep_t < telegraph_dur + strike_dur:
				# Active sweeping silk trap
				var sp := (_sweep_t - telegraph_dur) / strike_dur
				var cur_y := _sweep_y + sin(sp * PI) * 1.35 * _sweep_dir
				if _sweep_beam != null and _sweep_mat != null:
					_sweep_beam.global_position = Vector3(global_position.x, cur_y, 0.0)
					_sweep_beam.scale = Vector3(1.0, 1.45, 1.0)
					_sweep_mat.albedo_color = Color(0.95, 0.82, 1.0, 0.90)
				# Check hit against player (avoidable by jumping, dashing, or Spirit Threading upward)
				if absf(_player_ref.global_position.x - global_position.x) < 12.5 and absf(_player_ref.global_position.y + 0.4 - cur_y) < 0.72:
					if _player_ref.has_method("take_damage"):
						_player_ref.call("take_damage", 1, Vector3(global_position.x, cur_y, 0.0))
			else:
				_sweep_active = false
				_sweep_timer = 2.1 if _phase >= 2 else 2.85
				if _sweep_beam != null:
					_sweep_beam.visible = false
