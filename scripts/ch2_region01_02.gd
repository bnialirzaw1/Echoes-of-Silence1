class_name Ch2Region0102
extends RefCounted
## Sections 12 & 13 dedicated setpieces & interactive mechanics for Chapter 02:
## - Region 01 ("The Silent Passage"):
##   * Delicate tiny silver threads stretched between ancient roots
##   * Ch2MotherEchoDroplet: hanging water droplet with faint little girl laughter,
##     mother's gentle voice trigger, Persian dialogue, and 180-particle glowing shatter
##   * Ch2DistantShadowWatcher: eerie shadowy movement in the distant background mist (no combat)
## - Region 02 ("The Dewlight Gardens"):
##   * Giant transparent refractive dew droplets & oversized luminous flowers
##   * Ch2ElasticSilkPlatform: damped spring elastic silk trampoline/flex platforms
##   * Ch2MovingFlowerPlatform: luminous floating flower platforms (AnimatableBody3D)
##   * Ch2SilverWaterfallCurtain: translucent silver waterfall parting to reveal hidden paths
##   * Ch2TrappedForestSpirit: small trapped forest spirits freeable via E / Light Burst / Blade / Thread
##   * Ch2MoonlightDropletPuzzle & Ch2GiantFlowerGate: 3-droplet moonlight refraction puzzle
##     opening a giant blooming flower gate.


static func create_root_silver_threads(pos: Vector3, width: float = 5.5, height: float = 4.2, seed_val: int = 1) -> Node3D:
	var root := Node3D.new()
	root.name = "RootSilverThreads"
	root.position = pos
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 1201
	var silk_mat := Ch2EnvironmentProps.get_silk_strand_material()
	var dew_mat := Ch2EnvironmentProps.get_dew_material()

	# Stretch 9 delicate tiny silver threads diagonally & horizontally between ancient roots
	for i in range(9):
		var y0 := rng.randf_range(0.3, height)
		var y1 := clampf(y0 + rng.randf_range(-1.3, 1.3), 0.25, height)
		var z0 := rng.randf_range(-0.6, 0.4)
		var z1 := rng.randf_range(-0.6, 0.4)
		var p0 := Vector3(-width * 0.5, y0, z0)
		var p1 := Vector3(width * 0.5, y1, z1)
		Ch2EnvironmentProps._add_silk_segment(root, p0, p1, rng.randf_range(0.006, 0.011), silk_mat)
		if i % 3 == 0:
			var t := rng.randf_range(0.25, 0.75)
			var dp := p0.lerp(p1, t)
			var drop := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.042
			sp.height = 0.10
			sp.radial_segments = 6
			sp.rings = 4
			drop.mesh = sp
			drop.position = dp - Vector3(0.0, 0.04, 0.0)
			if dew_mat != null:
				drop.material_override = dew_mat
			drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			drop.visibility_range_end = 56.0
			root.add_child(drop)
	return root


static func create_giant_dew_droplet(pos: Vector3, radius: float = 1.15, thread_height: float = 8.0, seed_val: int = 1) -> Node3D:
	var root := Node3D.new()
	root.name = "GiantDewDroplet"
	root.position = pos
	var dew_mat := Ch2EnvironmentProps.get_dew_material()
	var silk_mat := Ch2EnvironmentProps.get_silk_strand_material()

	if thread_height > 0.2:
		Ch2EnvironmentProps._add_silk_segment(
			root,
			Vector3(0.0, radius * 1.15, 0.0),
			Vector3(0.0, radius * 1.15 + thread_height, 0.0),
			0.022,
			silk_mat
		)

	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.25
	sm.radial_segments = 16
	sm.rings = 10
	body.mesh = sm
	if dew_mat != null:
		body.material_override = dew_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.visibility_range_end = 88.0
	root.add_child(body)

	var tip := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03 * radius
	cm.bottom_radius = 0.72 * radius
	cm.height = 1.05 * radius
	cm.radial_segments = 12
	tip.mesh = cm
	tip.position = Vector3(0.0, radius * 1.12, 0.0)
	if dew_mat != null:
		tip.material_override = dew_mat
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.visibility_range_end = 88.0
	root.add_child(tip)

	# Soft inner refracted moon-cyan core glint
	var inner := MeshInstance3D.new()
	var isp := SphereMesh.new()
	isp.radius = radius * 0.34
	isp.height = radius * 0.68
	inner.mesh = isp
	inner.position = Vector3(-radius * 0.18, radius * 0.15, radius * 0.12)
	var imat := StandardMaterial3D.new()
	imat.albedo_color = Color(0.84, 0.96, 1.0, 0.36)
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	imat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	imat.emission_enabled = true
	imat.emission = Color(0.68, 0.94, 1.0) if (seed_val % 2 == 0) else Color(0.82, 0.74, 1.0)
	imat.emission_energy_multiplier = 1.65
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner.material_override = imat
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inner)
	return root


static func create_warm_golden_sunbeam(pos: Vector3, width: float = 12.0, height: float = 22.0, angle_deg: float = -22.0, warmth: float = 1.0, seed_val: int = 1) -> MeshInstance3D:
	## Volumetric light shaft blending from Chapter 01 warm golden forest sunlight (warmth=1.0)
	## into Chapter 02 cold silver moonlight (warmth=0.0) along The Silent Passage.
	var mi := Ch2EnvironmentProps.create_volumetric_moonbeam(pos, width, height, angle_deg, seed_val)
	mi.name = "PassageTransitionBeam"
	if mi.material_override is ShaderMaterial:
		var sm := mi.material_override as ShaderMaterial
		var w := clampf(warmth, 0.0, 1.0)
		sm.set_shader_parameter("pearl_core_color", Color(0.92, 0.96, 1.0).lerp(Color(1.0, 0.95, 0.80), w))
		sm.set_shader_parameter("ray_color", Color(0.76, 0.87, 1.0).lerp(Color(1.0, 0.85, 0.50), w))
		sm.set_shader_parameter("mid_gold_color", Color(0.64, 0.70, 0.95).lerp(Color(0.96, 0.76, 0.38), w))
		sm.set_shader_parameter("honey_color", Color(0.45, 0.78, 0.92).lerp(Color(0.88, 0.64, 0.28), w))
		sm.set_shader_parameter("scatter_tint", Color(0.13, 0.19, 0.40).lerp(Color(0.28, 0.22, 0.10), w))
		sm.set_shader_parameter("mist_scatter_tint", Color(0.58, 0.90, 0.98).lerp(Color(1.0, 0.88, 0.56), w))
		sm.set_shader_parameter("intensity", lerpf(0.24, 0.32, w))
	return mi


static func create_mother_echo_droplet(pos: Vector3, thread_height: float = 8.2) -> Ch2MotherEchoDroplet:
	var d := Ch2MotherEchoDroplet.new()
	d.position = pos
	d.thread_height = thread_height
	return d


static func create_distant_shadow_watcher(pos: Vector3, patrol_span: float = 9.0, seed_val: int = 1) -> Ch2DistantShadowWatcher:
	var w := Ch2DistantShadowWatcher.new()
	w.position = pos
	w.patrol_span = patrol_span
	w.watcher_seed = seed_val
	return w


static func create_elastic_silk_platform(pos: Vector3, width: float = 4.6, bounce_vel: float = 13.8) -> Ch2ElasticSilkPlatform:
	var p := Ch2ElasticSilkPlatform.new()
	p.position = pos
	p.platform_width = width
	p.bounce_velocity = bounce_vel
	return p


static func create_moving_flower_platform(pos: Vector3, offset: Vector3, speed: float = 0.85, petal_tint: Color = Color(0.74, 0.65, 0.95)) -> Ch2MovingFlowerPlatform:
	var p := Ch2MovingFlowerPlatform.new()
	p.position = pos
	p.move_offset = offset
	p.move_speed = speed
	p.petal_tint = petal_tint
	return p


static func create_silver_waterfall_curtain(pos: Vector3, width: float = 5.4, height: float = 10.5) -> Ch2SilverWaterfallCurtain:
	var wf := Ch2SilverWaterfallCurtain.new()
	wf.position = pos
	wf.curtain_width = width
	wf.curtain_height = height
	return wf


static func create_trapped_forest_spirit(pos: Vector3, spirit_id: String, rescue_whisper_fa: String) -> Ch2TrappedForestSpirit:
	var sp := Ch2TrappedForestSpirit.new()
	sp.position = pos
	sp.spirit_id = spirit_id
	sp.rescue_whisper_fa = rescue_whisper_fa
	return sp


static func create_moonlight_droplet_puzzle(emitter_pos: Vector3, drop_positions: Array[Vector3], gate_pos: Vector3) -> Ch2MoonlightDropletPuzzle:
	var pz := Ch2MoonlightDropletPuzzle.new()
	pz.emitter_pos = emitter_pos
	pz.drop_positions = drop_positions
	pz.gate_pos = gate_pos
	return pz


# ==============================================================================
# REGION 01: HANGING WATER DROPLET WITH FAINT LAUGHTER & MOTHER'S VOICE
# ==============================================================================
class Ch2MotherEchoDroplet extends Area3D:
	signal mother_droplet_touched(droplet_node: Node3D)

	const SHATTER_COUNT: int = 180

	var thread_height: float = 8.2

	var _triggered: bool = false
	var _shattered: bool = false
	var _time: float = 0.0
	var _laugh_timer: float = 1.6
	var _drop_pivot: Node3D
	var _thread_mi: MeshInstance3D
	var _ripple_ring: MeshInstance3D
	var _ripple_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _halo: GoldenHalo3D

	var _shatter_mmi: MultiMeshInstance3D = null
	var _shatter_mm: MultiMesh = null
	var _shatter_timer: float = 0.0
	var _shatter_dur: float = 3.2
	var _p_origin: PackedVector3Array = PackedVector3Array()
	var _p_vel: PackedVector3Array = PackedVector3Array()
	var _p_phase: PackedFloat32Array = PackedFloat32Array()
	var _p_size: PackedFloat32Array = PackedFloat32Array()

	func is_already_experienced() -> bool:
		return _triggered

	func _ready() -> void:
		add_to_group("ch2_memory_droplets")
		add_to_group("ch2_mother_echo_droplet")
		body_entered.connect(_on_body_entered)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.05
		cs.shape = sp
		add_child(cs)

		# Delicate silver silk thread descending from ancient roots
		_thread_mi = MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.014
		cy.bottom_radius = 0.009
		cy.height = thread_height
		cy.radial_segments = 6
		_thread_mi.mesh = cy
		_thread_mi.position = Vector3(0.0, thread_height * 0.5 + 0.55, 0.0)
		_thread_mi.material_override = Ch2EnvironmentProps.get_silk_strand_material()
		_thread_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_thread_mi)

		_drop_pivot = Node3D.new()
		add_child(_drop_pivot)

		var drop_mat: ShaderMaterial = null
		var base_dew := Ch2EnvironmentProps.get_dew_material()
		if base_dew != null:
			drop_mat = base_dew.duplicate() as ShaderMaterial
			drop_mat.set_shader_parameter("body_tint", Color(1.0, 0.96, 0.88))
			drop_mat.set_shader_parameter("transmission_color", Color(0.86, 0.94, 1.0))
			drop_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.92, 0.68))
			drop_mat.set_shader_parameter("core_glow_energy", 1.35)
			drop_mat.set_shader_parameter("iridescence_strength", 0.95)
			drop_mat.set_shader_parameter("gold_fresnel_mix", 0.62)

		var body_mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.42
		sm.height = 0.96
		sm.radial_segments = 16
		sm.rings = 10
		body_mi.mesh = sm
		body_mi.material_override = drop_mat
		body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drop_pivot.add_child(body_mi)

		var tip_mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.018
		cm.bottom_radius = 0.30
		cm.height = 0.46
		cm.radial_segments = 12
		tip_mi.mesh = cm
		tip_mi.position = Vector3(0.0, 0.48, 0.0)
		tip_mi.material_override = drop_mat
		tip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drop_pivot.add_child(tip_mi)

		# Faint acoustic laughter ripple ring expanding gently from the droplet
		_ripple_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.56
		tm.outer_radius = 0.61
		_ripple_ring.mesh = tm
		_ripple_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ripple_mat = StandardMaterial3D.new()
		_ripple_mat.albedo_color = Color(1.0, 0.94, 0.78, 0.55)
		_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ripple_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ripple_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_ripple_mat.emission_enabled = true
		_ripple_mat.emission = Color(1.0, 0.90, 0.65)
		_ripple_mat.emission_energy_multiplier = 2.0
		_ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ripple_ring.material_override = _ripple_mat
		_ripple_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drop_pivot.add_child(_ripple_ring)

		_halo = GoldenHalo3D.new()
		_halo.position = Vector3(0.0, 0.0, -0.10)
		_drop_pivot.add_child(_halo)
		_halo.setup({
			"base_radius": 1.38,
			"base_intensity": 0.96,
			"enable_env_light": false,
			"pulse_speed": 1.25,
			"accent_tint": Color(1.0, 0.93, 0.74),
			"accent_mix": 0.45,
		})

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.93, 0.76)
		_light.light_energy = 1.35
		_light.omni_range = 8.5
		_light.light_cull_mask = 1
		add_child(_light)

	func _on_body_entered(b: Node3D) -> void:
		if _triggered or not b.is_in_group("player"):
			return
		_triggered = true
		mother_droplet_touched.emit(self)

	func shatter_into_particles() -> void:
		if _shattered:
			return
		_shattered = true
		if _drop_pivot != null:
			_drop_pivot.visible = false
		if _thread_mi != null:
			_thread_mi.visible = false
		AudioManager.play_sfx("flower_chime", -3.0, 1.32)
		AudioManager.play_sfx("droplet_2", -4.0, 1.18)
		_spawn_shatter_particles()

	func _spawn_shatter_particles() -> void:
		var sp := SphereMesh.new()
		sp.radius = 0.055
		sp.height = 0.11
		sp.radial_segments = 6
		sp.rings = 4
		var pmat := StandardMaterial3D.new()
		pmat.vertex_color_use_as_albedo = true
		pmat.albedo_color = Color(1.0, 0.96, 0.86, 0.95)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pmat.emission_enabled = true
		pmat.emission = Color(1.0, 0.92, 0.74)
		pmat.emission_energy_multiplier = 2.4
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp.material = pmat

		_shatter_mm = MultiMesh.new()
		_shatter_mm.transform_format = MultiMesh.TRANSFORM_3D
		_shatter_mm.use_colors = true
		_shatter_mm.mesh = sp
		_shatter_mm.instance_count = SHATTER_COUNT

		_shatter_mmi = MultiMeshInstance3D.new()
		_shatter_mmi.name = "MotherDropletShatterParticles"
		_shatter_mmi.multimesh = _shatter_mm
		_shatter_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shatter_mmi.extra_cull_margin = 14.0
		add_child(_shatter_mmi)

		_p_origin.resize(SHATTER_COUNT)
		_p_vel.resize(SHATTER_COUNT)
		_p_phase.resize(SHATTER_COUNT)
		_p_size.resize(SHATTER_COUNT)
		var rng := RandomNumberGenerator.new()
		rng.seed = 202612
		for i in range(SHATTER_COUNT):
			var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.6, 1.25), rng.randf_range(-0.55, 0.55)).normalized()
			_p_origin[i] = dir * rng.randf_range(0.05, 0.42)
			_p_vel[i] = dir * rng.randf_range(1.4, 4.4) + Vector3(0.0, rng.randf_range(0.6, 1.8), 0.0)
			_p_phase[i] = rng.randf_range(0.0, TAU)
			_p_size[i] = rng.randf_range(0.5, 1.45)
		_shatter_timer = 0.001

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		if not _shattered:
			if _drop_pivot != null:
				_drop_pivot.position.y = sin(_time * 2.0) * 0.14
				_drop_pivot.rotation.z = sin(_time * 1.3) * 0.07
			if _ripple_ring != null and _ripple_mat != null:
				var rp := fposmod(_time * 0.48, 1.0)
				_ripple_ring.scale = Vector3.ONE * lerpf(0.75, 2.35, rp)
				_ripple_mat.albedo_color.a = (1.0 - rp) * (1.0 - rp) * 0.58
			# Emit faint distant little girl's laughter when Lumi approaches before touching
			if not _triggered and ForestWind.lumi_active:
				var d := ForestWind.lumi_pos.distance_to(global_position)
				if d < 18.0:
					_laugh_timer -= dt
					if _laugh_timer <= 0.0:
						_laugh_timer = 6.2
						AudioManager.play_sfx_3d("vo_ch2_girl_laughter", global_position, -9.5, 1.04)
		else:
			if _light != null:
				_light.light_energy = move_toward(_light.light_energy, 0.0, dt * 0.85)
			if _shatter_timer > 0.0 and _shatter_mm != null:
				_shatter_timer += dt
				var p := clampf(_shatter_timer / _shatter_dur, 0.0, 1.0)
				var t_ease := 1.0 - pow(1.0 - p, 2.3)
				var wind := ForestWind.get_wind_vector()
				for i in range(SHATTER_COUNT):
					var ph := _p_phase[i]
					var drift := Vector3(
						cos(ph + _time * 1.9) * 0.35 * t_ease,
						sin(ph * 1.4 + _time * 1.5) * 0.25 * t_ease + p * 0.95,
						sin(ph + _time * 1.7) * 0.18 * t_ease
					)
					var pos := _p_origin[i] + _p_vel[i] * t_ease + wind * (p * 0.7) + drift
					var fade := smoothstep(0.0, 0.06, p) * (1.0 - smoothstep(0.42, 1.0, p))
					var tw := 0.72 + 0.28 * sin(_time * 11.0 + ph * 2.5)
					var sc := _p_size[i] * lerpf(1.15, 0.22, p) * maxf(0.01, fade)
					_shatter_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
					var col := Color(1.0, 0.94, 0.74, fade * tw * 0.95) if (i % 3 != 0) else Color(0.76, 0.95, 1.0, fade * tw * 0.90)
					_shatter_mm.set_instance_color(i, col)
				if p >= 1.0:
					_shatter_timer = 0.0
					if _shatter_mmi != null and is_instance_valid(_shatter_mmi):
						_shatter_mmi.queue_free()
						_shatter_mmi = null
					_shatter_mm = null


# ==============================================================================
# REGION 01: SUSPICIOUS SHADOWY MOVEMENT IN THE DISTANT MIST (NO COMBAT)
# ==============================================================================
class Ch2DistantShadowWatcher extends Node3D:
	var patrol_span: float = 9.0
	var watcher_seed: int = 1

	var _body: Node3D
	var _shadow_mat: StandardMaterial3D
	var _eye_mat: StandardMaterial3D
	var _legs: Array[MeshInstance3D] = []
	var _state: int = 0 # 0: lurking, 1: gliding across mist, 2: pausing & watching, 3: vanishing
	var _state_t: float = 0.0
	var _origin_x: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		_origin_x = position.x
		_body = Node3D.new()
		add_child(_body)

		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.albedo_color = Color(0.03, 0.035, 0.085, 0.72)
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.roughness = 0.95
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_eye_mat = StandardMaterial3D.new()
		_eye_mat.albedo_color = Color(0.84, 0.80, 1.0, 0.85)
		_eye_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_eye_mat.emission_enabled = true
		_eye_mat.emission = Color(0.78, 0.72, 1.0)
		_eye_mat.emission_energy_multiplier = 2.2
		_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Tall hunched spider-weaver silhouette
		var torso := MeshInstance3D.new()
		var tsm := SphereMesh.new()
		tsm.radius = 0.72
		tsm.height = 1.95
		torso.mesh = tsm
		torso.position = Vector3(0.0, 2.2, 0.0)
		torso.material_override = _shadow_mat
		torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(torso)

		var head := MeshInstance3D.new()
		var hsm := SphereMesh.new()
		hsm.radius = 0.42
		hsm.height = 0.88
		head.mesh = hsm
		head.position = Vector3(0.28, 3.25, 0.15)
		head.material_override = _shadow_mat
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(head)

		# 4 spindly arachnid-like shadowy legs
		for i in range(4):
			var side := -1.0 if i < 2 else 1.0
			var leg := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.06
			cy.bottom_radius = 0.02
			cy.height = 2.85
			leg.mesh = cy
			leg.position = Vector3(side * (0.65 + float(i % 2) * 0.48), 1.45, -0.15 + float(i % 2) * 0.3)
			leg.rotation.z = side * (0.28 + float(i % 2) * 0.18)
			leg.material_override = _shadow_mat
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body.add_child(leg)
			_legs.append(leg)

		# Faint pale silver-violet eyes peering through the mist
		for ex in [-0.14, 0.12]:
			var eye := MeshInstance3D.new()
			var esm := SphereMesh.new()
			esm.radius = 0.065
			esm.height = 0.13
			eye.mesh = esm
			eye.position = Vector3(0.32 + ex, 3.30, 0.50)
			eye.material_override = _eye_mat
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_body.add_child(eye)

		_set_alpha(0.0)

	func _set_alpha(a: float) -> void:
		if _shadow_mat != null:
			_shadow_mat.albedo_color.a = a * 0.72
		if _eye_mat != null:
			_eye_mat.albedo_color.a = a * 0.88
		visible = a > 0.01

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		if _state == 0:
			if ForestWind.lumi_active and absf(ForestWind.lumi_pos.x - _origin_x) < 23.0:
				_state = 1
				_state_t = 0.0
			return
		_state_t += dt
		for i in range(_legs.size()):
			if is_instance_valid(_legs[i]):
				_legs[i].rotation.x = sin(_time * 6.5 + float(i) * 1.4) * (0.22 if _state == 1 or _state == 3 else 0.04)

		if _state == 1:
			var p := clampf(_state_t / 2.2, 0.0, 1.0)
			var ease_p := smoothstep(0.0, 1.0, p)
			position.x = _origin_x + ease_p * patrol_span * 0.65
			_body.position.y = sin(_time * 5.2) * 0.12
			_set_alpha(smoothstep(0.0, 0.35, p))
			if p >= 1.0:
				_state = 2
				_state_t = 0.0
		elif _state == 2:
			# Pause eerily in the distant mist watching Lumi
			_body.position.y = sin(_time * 2.0) * 0.05
			_set_alpha(0.85 + 0.15 * sin(_time * 4.5))
			if _state_t >= 2.1:
				_state = 3
				_state_t = 0.0
		elif _state == 3:
			var p := clampf(_state_t / 1.35, 0.0, 1.0)
			position.x = _origin_x + (0.65 + p * 0.65) * patrol_span
			_set_alpha(1.0 - p)
			if p >= 1.0:
				visible = false
				set_process(false)


# ==============================================================================
# REGION 02: ELASTIC SILK PLATFORM (DAMPED SPRING BOUNCE / FLEX)
# ==============================================================================
class Ch2ElasticSilkPlatform extends StaticBody3D:
	var platform_width: float = 4.6
	var bounce_velocity: float = 13.8

	const SEGS: int = 8

	var _silk_mat: ShaderMaterial
	var _seg_meshes: Array[MeshInstance3D] = []
	var _spring_y: float = 0.0
	var _spring_vel: float = 0.0
	var _cooldown: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("interactive_silver_threads")
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(platform_width, 0.34, 2.2)
		cs.shape = box
		add_child(cs)

		# Trigger area right on top of the elastic silk surface
		var area := Area3D.new()
		var acs := CollisionShape3D.new()
		var abox := BoxShape3D.new()
		abox.size = Vector3(platform_width * 0.94, 0.55, 2.2)
		acs.shape = abox
		acs.position = Vector3(0.0, 0.28, 0.0)
		area.add_child(acs)
		area.body_entered.connect(_on_bounce_entered)
		add_child(area)

		var base_mat := Ch2EnvironmentProps.get_silk_strand_material()
		if base_mat is ShaderMaterial:
			_silk_mat = (base_mat as ShaderMaterial).duplicate() as ShaderMaterial
			_silk_mat.set_shader_parameter("base_alpha", 0.86)
			_silk_mat.set_shader_parameter("iridescence_strength", 0.95)
			_silk_mat.set_shader_parameter("gold_aura_tint", Color(0.66, 0.95, 1.0))

		# Two silver-bark anchor posts on left and right
		var post_mat := StandardMaterial3D.new()
		post_mat.albedo_color = Color(0.68, 0.74, 0.88)
		post_mat.metallic = 0.0
		post_mat.roughness = 0.90
		post_mat.metallic_specular = 0.06
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.14
			cy.bottom_radius = 0.22
			cy.height = 1.15
			post.mesh = cy
			post.position = Vector3(side * (platform_width * 0.5 + 0.10), -0.35, 0.0)
			post.material_override = post_mat
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(post)

		# Elastic segmented silk web mesh
		var seg_w := platform_width / float(SEGS)
		for i in range(SEGS):
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(seg_w * 1.08, 0.12, 1.75)
			mi.mesh = bm
			mi.material_override = _silk_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_seg_meshes.append(mi)

		var lt := OmniLight3D.new()
		lt.light_color = Color(0.68, 0.94, 1.0)
		lt.light_energy = 0.72
		lt.omni_range = 5.5
		lt.light_cull_mask = 1
		lt.position = Vector3(0.0, 0.35, 0.4)
		add_child(lt)

		_update_web_flex()

	func _on_bounce_entered(b: Node3D) -> void:
		if _cooldown > 0.0 or not b.is_in_group("player") or not (b is CharacterBody3D):
			return
		var cb := b as CharacterBody3D
		if cb.velocity.y <= 2.2:
			_cooldown = 0.24
			var boost := bounce_velocity * (1.16 if Input.is_action_pressed("jump") else 1.0)
			cb.velocity.y = boost
			_spring_vel = -10.5
			AudioManager.play_sfx("thread_silk_stretch", -4.5, 1.14)
			AudioManager.play_sfx("mushroom_bounce", -8.0, 1.24)

	func _update_web_flex() -> void:
		for i in range(SEGS):
			var t0 := float(i) / float(SEGS)
			var t1 := float(i + 1) / float(SEGS)
			var tm := (t0 + t1) * 0.5
			var y0 := sin(t0 * PI) * _spring_y
			var y1 := sin(t1 * PI) * _spring_y
			var ym := (y0 + y1) * 0.5
			var x0 := (t0 - 0.5) * platform_width
			var x1 := (t1 - 0.5) * platform_width
			if i < _seg_meshes.size() and is_instance_valid(_seg_meshes[i]):
				_seg_meshes[i].position = Vector3((tm - 0.5) * platform_width, ym, 0.0)
				_seg_meshes[i].rotation.z = atan2(y1 - y0, maxf(x1 - x0, 0.01))

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		if _cooldown > 0.0:
			_cooldown = maxf(0.0, _cooldown - dt)
		var acc := -62.0 * _spring_y - 6.4 * _spring_vel
		_spring_vel += acc * dt
		_spring_y = clampf(_spring_y + _spring_vel * dt, -0.85, 0.45)
		if _silk_mat != null:
			_silk_mat.set_shader_parameter("pluck_amp", clampf(absf(_spring_y) * 1.4, 0.0, 0.9))
			_silk_mat.set_shader_parameter("pluck_phase", _time * 14.0)
		_update_web_flex()


# ==============================================================================
# REGION 02: MOVING LUMINOUS FLOWER PLATFORM
# ==============================================================================
class Ch2MovingFlowerPlatform extends AnimatableBody3D:
	var move_offset: Vector3 = Vector3(5.0, 1.5, 0.0)
	var move_speed: float = 0.85
	var petal_tint: Color = Color(0.74, 0.65, 0.95)

	var _origin: Vector3 = Vector3.ZERO
	var _time: float = 0.0
	var _blossom_root: Node3D

	func _ready() -> void:
		sync_to_physics = true
		_origin = position

		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.8, 0.45, 2.2)
		cs.shape = box
		add_child(cs)

		_blossom_root = Node3D.new()
		add_child(_blossom_root)

		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = petal_tint
		pmat.emission_enabled = true
		pmat.emission = petal_tint
		pmat.emission_energy_multiplier = 1.25
		pmat.roughness = 0.30
		pmat.cull_mode = BaseMaterial3D.CULL_DISABLED

		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(1.0, 0.94, 0.72)
		cmat.emission_enabled = true
		cmat.emission = Color(0.64, 0.94, 1.0)
		cmat.emission_energy_multiplier = 1.85

		# Golden-cyan cushioned center disc
		var disc := MeshInstance3D.new()
		var dcy := CylinderMesh.new()
		dcy.top_radius = 1.05
		dcy.bottom_radius = 0.75
		dcy.height = 0.32
		dcy.radial_segments = 14
		disc.mesh = dcy
		disc.material_override = cmat
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_blossom_root.add_child(disc)

		# 6 wide sculpted luminous flower petals forming the platform rim
		for i in range(6):
			var ang := (float(i) / 6.0) * TAU
			var pet := MeshInstance3D.new()
			var psp := SphereMesh.new()
			psp.radius = 0.78
			psp.height = 1.75
			psp.radial_segments = 10
			psp.rings = 6
			pet.mesh = psp
			pet.scale = Vector3(0.95, 0.22, 0.72)
			pet.position = Vector3(cos(ang) * 1.18, -0.02, sin(ang) * 0.92)
			pet.rotation = Vector3(sin(ang) * 0.14, -ang, -cos(ang) * 0.14)
			pet.material_override = pmat
			pet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_blossom_root.add_child(pet)

		var lt := OmniLight3D.new()
		lt.light_color = petal_tint
		lt.light_energy = 0.85
		lt.omni_range = 6.2
		lt.light_cull_mask = 1
		lt.position = Vector3(0.0, 0.55, 0.4)
		add_child(lt)

	func _physics_process(delta: float) -> void:
		_time += delta * move_speed
		var s := 0.5 + 0.5 * sin(_time)
		position = _origin + move_offset * s
		if _blossom_root != null:
			_blossom_root.rotation.y = sin(_time * 0.5) * 0.18


# ==============================================================================
# REGION 02: SILVER WATERFALL CURTAIN (HIDES SECRET PATHS & ALCOVES)
# ==============================================================================
class Ch2SilverWaterfallCurtain extends Area3D:
	var curtain_width: float = 5.4
	var curtain_height: float = 10.5

	var _mat: StandardMaterial3D
	var _alpha: float = 0.76
	var _player_near: bool = false
	var _time: float = 0.0
	var _strands: Array[MeshInstance3D] = []

	func _ready() -> void:
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = true
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = false
		)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(curtain_width + 2.4, curtain_height, 5.2)
		cs.shape = box
		add_child(cs)

		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.76, 0.90, 1.0, 0.76)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.emission_enabled = true
		_mat.emission = Color(0.68, 0.86, 1.0)
		_mat.emission_energy_multiplier = 1.25
		_mat.roughness = 0.15
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		# Shimmering silver curtain veil in front of the alcove (z = +0.75)
		var main_veil := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(curtain_width, curtain_height)
		main_veil.mesh = qm
		main_veil.position = Vector3(0.0, 0.0, 0.78)
		main_veil.material_override = _mat
		main_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(main_veil)

		# Cascading silver water ribbons
		for i in range(6):
			var frac := (float(i) / 5.0) - 0.5
			var st := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.16
			cy.bottom_radius = 0.24
			cy.height = curtain_height
			cy.radial_segments = 6
			st.mesh = cy
			st.position = Vector3(frac * (curtain_width * 0.82), 0.0, 0.84)
			st.material_override = _mat
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(st)
			_strands.append(st)

	func _process(delta: float) -> void:
		_time += delta
		var target_a := 0.16 if _player_near else 0.76
		_alpha = move_toward(_alpha, target_a, delta * 1.9)
		if _mat != null:
			_mat.albedo_color.a = _alpha
			_mat.emission_energy_multiplier = 0.85 + 0.35 * sin(_time * 3.6)
		for i in range(_strands.size()):
			if is_instance_valid(_strands[i]):
				_strands[i].scale.x = 0.85 + 0.25 * sin(_time * 4.5 + float(i) * 1.1)


# ==============================================================================
# REGION 02: SMALL TRAPPED FOREST SPIRIT (FREEABLE VIA E / LIGHT BURST / BLADE / THREAD)
# ==============================================================================
class Ch2TrappedForestSpirit extends Area3D:
	var spirit_id: String = ""
	var rescue_whisper_fa: String = ""

	var _rescued: bool = false
	var _player_near: bool = false
	var _rise_t: float = 0.0
	var _time: float = 0.0
	var _body_pivot: Node3D
	var _orb_mat: StandardMaterial3D
	var _rings: Array[MeshInstance3D] = []
	var _light: OmniLight3D

	func is_already_experienced() -> bool:
		return _rescued

	func get_thread_target_kind() -> String:
		return "trapped_spirit"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return not _rescued and is_visible_in_tree()

	func on_spirit_thread_rescue(_hand_pos: Vector3) -> void:
		free_spirit()

	func on_light_burst_hit() -> void:
		free_spirit()

	func on_resonance_pulse_hit() -> void:
		free_spirit()

	func on_magic_impulse(_hit_pos: Vector3, _strength: float = 1.0) -> void:
		free_spirit()

	func _ready() -> void:
		add_to_group("ch2_imprisoned_spirits")
		add_to_group("spirit_thread_targets")
		add_to_group("interactive_silver_threads")
		add_to_group("resonance_crystals")

		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = true
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = false
		)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.35
		cs.shape = sp
		add_child(cs)

		_body_pivot = Node3D.new()
		add_child(_body_pivot)

		# Adorable small forest spirit sprite-orb with tiny glowing ears/ears-tufts
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.62
		orb.mesh = sm
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.albedo_color = Color(0.84, 0.96, 1.0, 0.94)
		_orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_orb_mat.emission_enabled = true
		_orb_mat.emission = Color(0.64, 0.94, 1.0)
		_orb_mat.emission_energy_multiplier = 2.2
		orb.material_override = _orb_mat
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_pivot.add_child(orb)

		# Delicate silver-silk cocoon bands trapping the little spirit
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.88, 0.93, 1.0, 0.78)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.emission_enabled = true
		rmat.emission = Color(0.82, 0.88, 1.0)
		rmat.emission_energy_multiplier = 1.65
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for i in range(2):
			var rm := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.44 + float(i) * 0.12
			tm.outer_radius = 0.49 + float(i) * 0.12
			rm.mesh = tm
			rm.rotation_degrees = Vector3(44.0 * (1.0 if i == 0 else -1.0), 25.0 * float(i), 14.0)
			rm.material_override = rmat
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(rm)
			_rings.append(rm)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.68, 0.94, 1.0)
		_light.light_energy = 1.0
		_light.omni_range = 6.0
		_light.light_cull_mask = 1
		add_child(_light)

	func free_spirit() -> void:
		if _rescued:
			return
		_rescued = true
		for r in _rings:
			if is_instance_valid(r):
				r.visible = false
		if _orb_mat != null:
			_orb_mat.emission = Color(1.0, 0.92, 0.60)
			_orb_mat.emission_energy_multiplier = 3.2
		if _light != null:
			_light.light_color = Color(1.0, 0.92, 0.62)
			_light.light_energy = 2.1
		GameState.set_health(mini(GameState.max_health, GameState.health + 1))
		GameState.set_energy(minf(GameState.max_energy, GameState.energy + GameState.max_energy * 0.4))
		AudioManager.play_sfx("flower_chime", -3.5, 1.32)
		AudioManager.play_sfx("unlock", -6.0, 1.20)
		if not rescue_whisper_fa.is_empty():
			GameState.lore_whisper.emit(rescue_whisper_fa)

	func _process(delta: float) -> void:
		_time += delta
		if not _rescued:
			if _body_pivot != null:
				_body_pivot.position.y = sin(_time * 2.8) * 0.14
			for i in range(_rings.size()):
				if is_instance_valid(_rings[i]):
					_rings[i].rotation.y += delta * (1.1 if i == 0 else -1.3)
			if _player_near and Input.is_action_just_pressed("interact"):
				free_spirit()
		elif _rise_t < 1.0:
			_rise_t = minf(1.0, _rise_t + delta * 0.52)
			if _body_pivot != null:
				_body_pivot.position.x = sin(_rise_t * TAU * 1.5) * 0.85 * (1.0 - _rise_t * 0.4)
				_body_pivot.position.y += delta * 2.8
				_body_pivot.scale = Vector3.ONE * lerpf(1.15, 0.05, _rise_t)
			if _light != null:
				_light.light_energy = lerpf(2.1, 0.0, _rise_t)
			if _rise_t >= 1.0:
				visible = false


# ==============================================================================
# REGION 02: 3-DROPLET MOONLIGHT REDIRECTION PUZZLE + GIANT FLOWER GATE
# ==============================================================================
class Ch2RefractionDroplet extends Area3D:
	signal rotated(idx: int)

	var droplet_index: int = 0
	var state_idx: int = 0
	var target_state_idx: int = 1
	var aim_angles_deg: PackedFloat32Array = PackedFloat32Array([0.0, 90.0, 180.0, 270.0])

	var _pivot: Node3D
	var _ring: MeshInstance3D
	var _ring_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _player_near: bool = false
	var _energized: bool = false
	var _time: float = 0.0

	func is_aligned() -> bool:
		return state_idx == target_state_idx

	func get_aim_direction() -> Vector3:
		var ang := deg_to_rad(aim_angles_deg[state_idx % aim_angles_deg.size()])
		return Vector3(cos(ang), sin(ang), 0.0).normalized()

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return not is_aligned() and is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		rotate_step()

	func on_light_burst_hit() -> void:
		rotate_step()

	func on_resonance_pulse_hit() -> void:
		rotate_step()

	func on_magic_impulse(_hit_pos: Vector3, _strength: float = 1.0) -> void:
		rotate_step()

	func _ready() -> void:
		add_to_group("resonance_crystals")
		add_to_group("interactive_silver_threads")
		add_to_group("spirit_thread_targets")

		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = true
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = false
		)

		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.4
		cs.shape = sp
		add_child(cs)

		# Suspension silver thread
		Ch2EnvironmentProps._add_silk_segment(self, Vector3(0.0, 0.85, 0.0), Vector3(0.0, 7.8, 0.0), 0.018, Ch2EnvironmentProps.get_silk_strand_material())

		_pivot = Node3D.new()
		add_child(_pivot)

		# Giant refractive glass droplet body
		var body := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.66
		sm.height = 1.48
		sm.radial_segments = 16
		sm.rings = 10
		body.mesh = sm
		body.material_override = Ch2EnvironmentProps.get_dew_material()
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pivot.add_child(body)

		# Rotating crystal prism pointer arrow showing exact moonlight redirection angle
		var ptr := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.32, 0.72, 0.24)
		ptr.mesh = pm
		ptr.position = Vector3(0.92, 0.0, 0.0)
		ptr.rotation_degrees = Vector3(0.0, 0.0, -90.0)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.92, 0.98, 1.0)
		pmat.emission_enabled = true
		pmat.emission = Color(0.68, 0.94, 1.0)
		pmat.emission_energy_multiplier = 2.4
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ptr.material_override = pmat
		ptr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pivot.add_child(ptr)

		# Halo ring that glows champagne gold when energized & aligned
		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.88
		tm.outer_radius = 0.96
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.albedo_color = Color(0.76, 0.92, 1.0, 0.65)
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mat.emission_enabled = true
		_ring_mat.emission = Color(0.66, 0.90, 1.0)
		_ring_mat.emission_energy_multiplier = 1.4
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = _ring_mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.70, 0.92, 1.0)
		_light.light_energy = 0.9
		_light.omni_range = 6.5
		_light.light_cull_mask = 1
		add_child(_light)

		_apply_rotation_immediate()

	func _apply_rotation_immediate() -> void:
		if _pivot != null:
			_pivot.rotation.z = deg_to_rad(aim_angles_deg[state_idx % aim_angles_deg.size()])

	func set_energized(val: bool) -> void:
		_energized = val
		var gold := val and is_aligned()
		if _ring_mat != null:
			_ring_mat.emission = Color(1.0, 0.92, 0.58) if gold else (Color(0.72, 0.95, 1.0) if val else Color(0.45, 0.62, 0.82))
			_ring_mat.emission_energy_multiplier = 2.8 if gold else (1.9 if val else 0.8)
		if _light != null:
			_light.light_color = Color(1.0, 0.92, 0.64) if gold else Color(0.70, 0.92, 1.0)
			_light.light_energy = 1.85 if gold else (1.2 if val else 0.65)

	func rotate_step() -> void:
		state_idx = (state_idx + 1) % aim_angles_deg.size()
		AudioManager.play_sfx("droplet_1", -4.5, 0.94 + float(state_idx) * 0.12)
		if is_aligned():
			AudioManager.play_sfx("flower_chime", -5.0, 1.15 + float(droplet_index) * 0.14)
		rotated.emit(droplet_index)

	func _process(delta: float) -> void:
		_time += delta
		if _pivot != null:
			var target_z := deg_to_rad(aim_angles_deg[state_idx % aim_angles_deg.size()])
			_pivot.rotation.z = lerp_angle(_pivot.rotation.z, target_z, minf(1.0, delta * 9.5))
		if _ring != null:
			_ring.scale = Vector3.ONE * (1.0 + sin(_time * 3.0 + float(droplet_index)) * 0.06)
		if _player_near and Input.is_action_just_pressed("interact"):
			rotate_step()


class Ch2GiantFlowerGate extends StaticBody3D:
	var _is_open: bool = false
	var _open_t: float = 0.0
	var _col: CollisionShape3D
	var _petals: Array[Node3D] = []
	var _core_mat: StandardMaterial3D
	var _light: OmniLight3D

	func _ready() -> void:
		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.8, 36.0, 4.0)
		_col.shape = box
		_col.position = Vector3(0.0, 14.0, 0.0)
		add_child(_col)

		# Ancient twisted stone-root archway framing the giant flower gate
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.76, 0.66, 0.96)
		pmat.emission_enabled = true
		pmat.emission = Color(0.68, 0.56, 0.96)
		pmat.emission_energy_multiplier = 1.2
		pmat.roughness = 0.28
		pmat.cull_mode = BaseMaterial3D.CULL_DISABLED

		# Center luminous crystal stamen heart (receives the moonlight beam)
		var core := MeshInstance3D.new()
		var csm := SphereMesh.new()
		csm.radius = 0.65
		csm.height = 1.30
		core.mesh = csm
		core.position = Vector3(0.0, 3.2, 0.0)
		_core_mat = StandardMaterial3D.new()
		_core_mat.albedo_color = Color(0.84, 0.94, 1.0)
		_core_mat.emission_enabled = true
		_core_mat.emission = Color(0.64, 0.90, 1.0)
		_core_mat.emission_energy_multiplier = 1.5
		core.material_override = _core_mat
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(core)

		# 6 giant luminous petals folded closed in front of the path; bloom radially open!
		for i in range(6):
			var piv := Node3D.new()
			piv.position = Vector3(0.0, 3.2, 0.0)
			piv.rotation.x = (float(i) / 6.0) * TAU
			add_child(piv)

			var pet := MeshInstance3D.new()
			var psp := SphereMesh.new()
			psp.radius = 1.15
			psp.height = 4.4
			psp.radial_segments = 10
			psp.rings = 6
			pet.mesh = psp
			pet.scale = Vector3(0.32, 1.0, 0.88)
			pet.position = Vector3(0.0, 1.75, 0.0)
			pet.material_override = pmat
			pet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(pet)
			_petals.append(piv)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.74, 0.84, 1.0)
		_light.light_energy = 1.1
		_light.omni_range = 9.0
		_light.light_cull_mask = 1
		_light.position = Vector3(-0.6, 3.2, 0.6)
		add_child(_light)

	func open_gate(immediate: bool = false) -> void:
		if _is_open:
			return
		_is_open = true
		if _col != null:
			_col.set_deferred("disabled", true)
		if _core_mat != null:
			_core_mat.emission = Color(1.0, 0.93, 0.64)
			_core_mat.emission_energy_multiplier = 3.2
		if _light != null:
			_light.light_color = Color(1.0, 0.92, 0.65)
			_light.light_energy = 2.4
		if immediate:
			_open_t = 1.0
			_apply_bloom()

	func _apply_bloom() -> void:
		var e := smoothstep(0.0, 1.0, _open_t)
		for i in range(_petals.size()):
			var piv := _petals[i]
			if is_instance_valid(piv):
				var base_a := (float(i) / 6.0) * TAU
				piv.rotation.x = base_a
				# Unfurl petals outward along Z and retract softly into a luminous arch
				piv.position = Vector3(0.0, 3.2 + sin(base_a) * e * 2.8, -e * 2.4)
				piv.scale = Vector3(1.0, lerpf(1.0, 0.65, e), 1.0)

	func _process(delta: float) -> void:
		if _is_open and _open_t < 1.0:
			_open_t = minf(1.0, _open_t + delta * 0.65)
			_apply_bloom()


class Ch2MoonlightDropletPuzzle extends Node3D:
	var emitter_pos: Vector3 = Vector3.ZERO
	var drop_positions: Array[Vector3] = []
	var gate_pos: Vector3 = Vector3.ZERO

	var _droplets: Array[Ch2RefractionDroplet] = []
	var _beams: Array[MeshInstance3D] = []
	var _beam_mat: StandardMaterial3D
	var _gate: Ch2GiantFlowerGate
	var _solved: bool = false

	func _ready() -> void:
		_solved = GameState.is_puzzle_solved("ch2_dewlight_gate")

		_beam_mat = StandardMaterial3D.new()
		_beam_mat.albedo_color = Color(0.84, 0.96, 1.0, 0.72)
		_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_beam_mat.emission_enabled = true
		_beam_mat.emission = Color(0.76, 0.94, 1.0)
		_beam_mat.emission_energy_multiplier = 2.6
		_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Overhead Moonlight Crystal Emitter
		var em_mi := MeshInstance3D.new()
		var em_sp := SphereMesh.new()
		em_sp.radius = 0.45
		em_sp.height = 0.90
		em_mi.mesh = em_sp
		em_mi.position = emitter_pos
		em_mi.material_override = _beam_mat
		em_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(em_mi)

		# Giant Flower Gate
		_gate = Ch2GiantFlowerGate.new()
		_gate.position = gate_pos
		add_child(_gate)

		# Build 3 hanging refraction droplets with exact aim angles toward next target
		var targets: Array[Vector3] = []
		if drop_positions.size() >= 3:
			targets = [drop_positions[1], drop_positions[2], gate_pos + Vector3(0.0, 3.2, 0.0)]

		for i in range(mini(3, drop_positions.size())):
			var d := Ch2RefractionDroplet.new()
			d.droplet_index = i
			d.position = drop_positions[i]
			var to_t := targets[i] - drop_positions[i]
			var correct_deg := rad_to_deg(atan2(to_t.y, to_t.x))
			d.aim_angles_deg = PackedFloat32Array([
				correct_deg - 72.0,
				correct_deg,
				correct_deg + 68.0,
				correct_deg + 145.0,
			])
			d.target_state_idx = 1
			d.state_idx = 1 if _solved else (0 if i % 2 == 0 else 2)
			d.rotated.connect(_on_droplet_rotated)
			add_child(d)
			_droplets.append(d)

		# 4 beam segments: Emitter->D0, D0->D1, D1->D2, D2->Gate
		for i in range(4):
			var bm := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.14
			cy.bottom_radius = 0.14
			cy.height = 1.0
			cy.radial_segments = 8
			bm.mesh = cy
			bm.material_override = _beam_mat
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bm)
			_beams.append(bm)

		if _solved:
			_gate.open_gate(true)
		_refresh_beams()

	func _set_beam(idx: int, p0: Vector3, p1: Vector3, active: bool) -> void:
		if idx >= _beams.size():
			return
		var bm := _beams[idx]
		bm.visible = active
		if not active:
			return
		var diff := p1 - p0
		var length := maxf(0.1, diff.length())
		var mid := (p0 + p1) * 0.5
		var up := diff.normalized()
		var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
		var right := up.cross(ref).normalized()
		var fwd := right.cross(up).normalized()
		bm.transform = Transform3D(Basis(right, up * length, fwd), mid)

	func _on_droplet_rotated(_idx: int) -> void:
		_refresh_beams()

	func _refresh_beams() -> void:
		if _droplets.size() < 3:
			return
		var d0 := _droplets[0]
		var d1 := _droplets[1]
		var d2 := _droplets[2]
		var gate_heart := gate_pos + Vector3(0.0, 3.2, 0.0)

		# Beam 0: Overhead moonlight emitter -> Droplet 0 (always active)
		_set_beam(0, emitter_pos, d0.position, true)
		d0.set_energized(true)

		var d0_ok := d0.is_aligned()
		if d0_ok:
			_set_beam(1, d0.position, d1.position, true)
		else:
			_set_beam(1, d0.position, d0.position + d0.get_aim_direction() * 7.5, true)

		d1.set_energized(d0_ok)
		var d1_ok := d0_ok and d1.is_aligned()
		if d0_ok:
			if d1_ok:
				_set_beam(2, d1.position, d2.position, true)
			else:
				_set_beam(2, d1.position, d1.position + d1.get_aim_direction() * 7.5, true)
		else:
			_set_beam(2, d1.position, d2.position, false)

		d2.set_energized(d1_ok)
		var d2_ok := d1_ok and d2.is_aligned()
		if d1_ok:
			if d2_ok:
				_set_beam(3, d2.position, gate_heart, true)
			else:
				_set_beam(3, d2.position, d2.position + d2.get_aim_direction() * 7.5, true)
		else:
			_set_beam(3, d2.position, gate_heart, false)

		if d2_ok and not _solved:
			_solved = true
			if _beam_mat != null:
				_beam_mat.emission = Color(1.0, 0.93, 0.66)
			_gate.open_gate(false)
			AudioManager.play_sfx("unlock", -2.0, 1.08)
			GameState.mark_puzzle_solved("ch2_dewlight_gate", "دروازه‌ی گلِ شبنم")
			GameState.lore_whisper.emit("نورِ مهتاب از میان سه قطره‌ی شبنم گذشت و دروازه‌ی گلِ عظیم شکوفا شد.")
