class_name Ch2Mechanics
extends RefCounted
## Chapter 02 ("The Garden of Silver Threads") interactive world mechanics builders:
## - Silver Thread Grapple Anchors
## - Hidden Silver-Thread Bridges (revealed by Resonance Pulse or puzzles)
## - Silver-Thread Barriers (phased through by Moonlit Phase, collision layer 8)
## - Disappearing Thread Platforms (Weaver's Spire)
## - Wind Gust Zones (Bridge of Echoing Steps)
## - 10 Unique Environmental Puzzles (nodes + controllers)
## - 3 Optional Persian Side Quest Spirits


static func create_grapple_anchor(pos: Vector3) -> Node3D:
	var n := Ch2GrappleAnchor.new()
	n.position = pos
	return n


static func create_thread_bridge(pos: Vector3, width: float = 7.5, start_revealed: bool = false, stay_duration: float = 14.0) -> StaticBody3D:
	var b := Ch2ThreadBridge.new()
	b.position = pos
	b.bridge_width = width
	b.start_revealed = start_revealed
	b.stay_duration = stay_duration
	return b


static func create_silver_barrier(pos: Vector3, height: float = 6.0) -> StaticBody3D:
	var bar := Ch2SilverBarrier.new()
	bar.position = pos
	bar.barrier_height = height
	return bar


static func create_disappearing_platform(pos: Vector3, width: float = 4.2, cycle_period: float = 4.6, phase_offset: float = 0.0) -> StaticBody3D:
	var dp := Ch2DisappearingPlatform.new()
	dp.position = pos
	dp.platform_width = width
	dp.cycle_period = cycle_period
	dp.phase_offset = phase_offset
	return dp


static func create_wind_gust(pos: Vector3, zone_size: Vector3, push_vec: Vector3) -> Area3D:
	var wg := Ch2WindGustZone.new()
	wg.position = pos
	wg.zone_size = zone_size
	wg.push_velocity = push_vec
	return wg


static func create_memory_droplet(pos: Vector3, droplet_id: String, whisper_fa: String, thread_height: float = 7.5) -> Area3D:
	var dr := Ch2MemoryDroplet.new()
	dr.position = pos
	dr.droplet_id = droplet_id
	dr.whisper_fa = whisper_fa
	dr.thread_height = thread_height
	return dr


static func create_ambient_silver_thread(pos: Vector3, height: float = 11.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.015
	cy.bottom_radius = 0.008
	cy.height = height
	cy.radial_segments = 6
	cy.rings = 6
	mi.mesh = cy
	mi.material_override = Ch2EnvironmentProps.get_silk_strand_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 78.0
	mi.position = pos
	return mi


static func create_ethereal_light_thread(pos: Vector3, span_width: float = 6.5, drop_height: float = 4.2) -> Node3D:
	var et := Ch2EtherealLightThread.new()
	et.position = pos
	et.span_width = span_width
	et.drop_height = drop_height
	return et


static func create_corrupted_thread(pos: Vector3, height: float = 5.2, width: float = 2.6) -> Node3D:
	var ct := Ch2CorruptedThread.new()
	ct.position = pos
	ct.thread_height = height
	ct.thread_width = width
	return ct


static func create_spirit_pull_object(pos: Vector3, pad_offset_x: float, reward_bridge: Ch2ThreadBridge = null) -> Node3D:
	var obj := Ch2SpiritPullObject.new()
	obj.position = pos
	obj.target_pad_offset_x = pad_offset_x
	obj.reward_bridge = reward_bridge
	return obj


static func create_distant_mechanism(pos: Vector3, reward_bridge: Ch2ThreadBridge = null, whisper_fa: String = "") -> Node3D:
	var mech := Ch2DistantMechanism.new()
	mech.position = pos
	mech.reward_bridge = reward_bridge
	mech.whisper_fa = whisper_fa
	return mech


static func create_trapped_spirit(pos: Vector3, spirit_id: String, rescue_whisper_fa: String) -> Node3D:
	var sp := Ch2TrappedSpirit.new()
	sp.position = pos
	sp.spirit_id = spirit_id
	sp.rescue_whisper_fa = rescue_whisper_fa
	return sp


static func create_silk_connector_pair(pos_a: Vector3, pos_b: Vector3, pair_id: String = "") -> Node3D:
	var pair := Ch2SilkConnectorPair.new()
	pair.pin_a_pos = pos_a
	pair.pin_b_pos = pos_b
	pair.pair_id = pair_id
	return pair


static func create_story_seal_barrier(pos: Vector3, cond_kind: String, cond_id: String, hint_fa: String, height: float = 36.0) -> StaticBody3D:
	var seal := Ch2StorySealBarrier.new()
	seal.position = pos
	seal.condition_kind = cond_kind
	seal.condition_id = cond_id
	seal.locked_hint_fa = hint_fa
	seal.barrier_height = height
	return seal


class Ch2GrappleAnchor extends Node3D:
	var _ring: MeshInstance3D
	var _core: MeshInstance3D
	var _ring_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _time: float = 0.0
	var _latch_flash: float = 0.0

	func get_thread_target_kind() -> String:
		return "anchor"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return is_visible_in_tree()

	func _ready() -> void:
		add_to_group("silver_grapple_anchors")
		add_to_group("spirit_thread_targets")
		_core = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.24
		sp.height = 0.48
		_core.mesh = sp
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(1.0, 0.96, 0.84)
		cmat.emission_enabled = true
		cmat.emission = Color(1.0, 0.90, 0.62)
		cmat.emission_energy_multiplier = 2.4
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_core.material_override = cmat
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_core)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.44
		tm.outer_radius = 0.54
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.albedo_color = Color(1.0, 0.92, 0.68, 0.78)
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_ring_mat.emission_enabled = true
		_ring_mat.emission = Color(0.95, 0.88, 0.66)
		_ring_mat.emission_energy_multiplier = 1.9
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = _ring_mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.91, 0.66)
		_light.light_energy = 0.78
		_light.omni_range = 5.6
		_light.light_cull_mask = 1
		add_child(_light)

	func on_grapple_latched() -> void:
		_latch_flash = 1.0

	func _process(delta: float) -> void:
		_time += delta
		if _latch_flash > 0.0:
			_latch_flash = maxf(0.0, _latch_flash - delta * 2.5)
		var pulse := 1.0 + sin(_time * 3.4) * 0.12 + _latch_flash * 0.45
		if _ring != null:
			_ring.scale = Vector3.ONE * pulse
			_ring.rotation.y += delta * 1.4
		if _light != null:
			_light.light_energy = 0.78 + _latch_flash * 1.4


class Ch2ThreadBridge extends StaticBody3D:
	## Section 06: Interactive catenary silk bridge with glass-silk shader, sliding water droplets,
	## light-dependent shimmer, and damped spring physics reacting to Lumi's weight, wind,
	## enemy movement, magical attacks, and falling water droplets.
	var bridge_width: float = 7.5
	var start_revealed: bool = false
	var stay_duration: float = 14.0
	var permanent: bool = false

	const SEGMENTS: int = 12
	const REST_SAG: float = 0.28

	var _revealed: bool = false
	var _timer: float = 0.0
	var _col: CollisionShape3D
	var _silk_mat: ShaderMaterial
	var _time: float = 0.0

	# Damped spring physics state for elastic bridge deflection
	var _spring_sag: float = 0.0
	var _spring_vel: float = 0.0
	var _load_t: float = 0.5
	var _pluck_amp: float = 0.0
	var _pluck_vel: float = 0.0
	var _droplet_timer: float = 1.4

	# Dynamic catenary visual nodes
	var _deck_nodes: Array[MeshInstance3D] = []
	var _rail_nodes: Array[Dictionary] = []
	var _sliding_drops: Array[Dictionary] = []

	func _ready() -> void:
		add_to_group("silver_thread_bridges")
		add_to_group("interactive_silver_threads")
		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(bridge_width, 0.36, 2.2)
		_col.shape = box
		add_child(_col)

		var base_mat := Ch2EnvironmentProps.get_silk_strand_material()
		if base_mat is ShaderMaterial:
			_silk_mat = (base_mat as ShaderMaterial).duplicate() as ShaderMaterial
			_silk_mat.set_shader_parameter("base_alpha", 0.76)
			_silk_mat.set_shader_parameter("iridescence_strength", 0.85)
			_silk_mat.set_shader_parameter("dispersion_strength", 0.52)
			_silk_mat.set_shader_parameter("droplet_density", 4.2)
			_silk_mat.set_shader_parameter("wind_sway_amp", 0.024)
			_silk_mat.set_shader_parameter("anchor_mode", 0.0)

		# Multi-segment catenary silk deck ribbons (deforms smoothly under Lumi's weight!)
		var seg_w := bridge_width / float(SEGMENTS)
		for i in range(SEGMENTS):
			var dm := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(seg_w * 1.06, 0.08, 1.65)
			dm.mesh = bm
			dm.material_override = _silk_mat
			dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dm.visibility_range_end = 82.0
			add_child(dm)
			_deck_nodes.append(dm)

			# Upper catenary handrails (front & back) + vertical weave strands
			for rail_z in [-0.72, 0.72]:
				var rm := MeshInstance3D.new()
				var cy := CylinderMesh.new()
				cy.top_radius = 0.018
				cy.bottom_radius = 0.018
				cy.height = seg_w * 1.08
				cy.radial_segments = 5
				rm.mesh = cy
				rm.material_override = _silk_mat
				rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				rm.visibility_range_end = 78.0
				add_child(rm)
				_rail_nodes.append({"node": rm, "idx": i, "z": rail_z, "kind": "rail"})

				if i > 0:
					var vm := MeshInstance3D.new()
					var vcy := CylinderMesh.new()
					vcy.top_radius = 0.010
					vcy.bottom_radius = 0.010
					vcy.height = 0.68
					vcy.radial_segments = 5
					vm.mesh = vcy
					vm.material_override = _silk_mat
					vm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					vm.visibility_range_end = 72.0
					add_child(vm)
					_rail_nodes.append({"node": vm, "idx": i, "z": rail_z, "kind": "vert"})

		# Tiny 3D refractive water droplets gliding along the silk bridge cables
		var dew_mat := Ch2EnvironmentProps.get_dew_material()
		for d_idx in range(3):
			var drop := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.052
			sp.height = 0.125
			sp.radial_segments = 6
			sp.rings = 4
			drop.mesh = sp
			if dew_mat != null:
				drop.material_override = dew_mat
			drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			drop.visibility_range_end = 56.0
			add_child(drop)
			_sliding_drops.append({
				"node": drop,
				"t": float(d_idx) * 0.34,
				"z": 0.74 if d_idx % 2 == 0 else -0.74,
				"spd": 0.12 + float(d_idx) * 0.045,
			})

		_update_catenary_geometry()
		_set_revealed(start_revealed)

	func on_resonance_pulse_hit() -> void:
		_set_revealed(true)
		_timer = stay_duration
		_pluck_vel += 4.2
		_spring_vel += 0.9
		AudioManager.play_sfx("flower_chime", -6.0, 1.25)

	func on_light_burst_hit() -> void:
		_pluck_vel += 3.6
		_spring_vel += 0.65

	func on_magic_impulse(hit_pos: Vector3, strength: float = 1.0) -> void:
		var local_x := clampf((hit_pos.x - global_position.x) / maxf(bridge_width, 0.5) + 0.5, 0.1, 0.9)
		_load_t = lerpf(_load_t, local_x, 0.55)
		_spring_vel += clampf(strength * 1.45, 0.35, 3.2)
		_pluck_vel += clampf(strength * 3.8, 1.0, 6.5)

	func on_landing_impulse(world_pos: Vector3, heavy: bool = false) -> void:
		if not _revealed:
			return
		var local_x := clampf((world_pos.x - global_position.x) / maxf(bridge_width, 0.5) + 0.5, 0.08, 0.92)
		_load_t = local_x
		_spring_vel += (3.8 if heavy else 2.2)
		_pluck_vel += (3.5 if heavy else 1.8)

	func reveal_permanently() -> void:
		permanent = true
		_set_revealed(true)

	func _set_revealed(state: bool) -> void:
		_revealed = state
		if _col != null:
			_col.disabled = not state
		if _silk_mat != null:
			_silk_mat.set_shader_parameter("base_alpha", 0.78 if state else 0.18)
			_silk_mat.set_shader_parameter("light_reveal_mode", 0.0 if state else 0.85)
			_silk_mat.set_shader_parameter("external_reveal", 1.0 if state else 0.0)

	func _eval_sag_at(t: float) -> float:
		var base_cat := 4.0 * t * (1.0 - t) * REST_SAG
		var dist_to_load := absf(t - _load_t)
		var local_bell := exp(-dist_to_load * dist_to_load * 11.0) * sin(t * PI)
		var dynamic_sag := _spring_sag * (0.45 * sin(t * PI) + 0.55 * local_bell)
		var pluck_wave := sin(t * PI * 2.0 + _time * 12.0) * _pluck_amp * 0.08 * sin(t * PI)
		return -(base_cat + dynamic_sag + pluck_wave)

	func _update_catenary_geometry() -> void:
		var seg_w := bridge_width / float(SEGMENTS)
		for i in range(SEGMENTS):
			var t0 := float(i) / float(SEGMENTS)
			var t1 := float(i + 1) / float(SEGMENTS)
			var tm := (t0 + t1) * 0.5
			var x0 := (t0 - 0.5) * bridge_width
			var x1 := (t1 - 0.5) * bridge_width
			var y0 := _eval_sag_at(t0)
			var y1 := _eval_sag_at(t1)
			var ym := (y0 + y1) * 0.5
			var slope := atan2(y1 - y0, maxf(x1 - x0, 0.01))
			if i < _deck_nodes.size() and is_instance_valid(_deck_nodes[i]):
				_deck_nodes[i].position = Vector3((tm - 0.5) * bridge_width, ym, 0.0)
				_deck_nodes[i].rotation.z = slope

		for r in _rail_nodes:
			var rn: MeshInstance3D = r["node"]
			if not is_instance_valid(rn):
				continue
			var idx: int = int(r["idx"])
			var rz: float = float(r["z"])
			var t0 := float(idx) / float(SEGMENTS)
			var t1 := float(idx + 1) / float(SEGMENTS)
			var x0 := (t0 - 0.5) * bridge_width
			var x1 := (t1 - 0.5) * bridge_width
			var y0 := _eval_sag_at(t0)
			var y1 := _eval_sag_at(t1)
			if str(r["kind"]) == "rail":
				var mid_x := (x0 + x1) * 0.5
				var mid_y := (y0 + y1) * 0.5 + 0.68
				var slope := atan2(y1 - y0, maxf(x1 - x0, 0.01))
				rn.position = Vector3(mid_x, mid_y, rz)
				rn.rotation = Vector3(0.0, 0.0, slope + PI * 0.5)
			else:
				rn.position = Vector3(x0, y0 + 0.34, rz)

		for d in _sliding_drops:
			var dn: MeshInstance3D = d["node"]
			if is_instance_valid(dn):
				var dt_p: float = float(d["t"])
				var dx := (dt_p - 0.5) * bridge_width
				var dy := _eval_sag_at(dt_p) + 0.64
				dn.position = Vector3(dx, dy, float(d["z"]))

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		if _revealed and not permanent and stay_duration > 0.0:
			_timer -= dt
			if _timer < 2.5 and _silk_mat != null:
				_silk_mat.set_shader_parameter("base_alpha", 0.42 + 0.38 * absf(sin(_time * 8.0)))
			if _timer <= 0.0:
				_set_revealed(false)

		var cam := get_viewport().get_camera_3d()
		if cam != null and absf(cam.global_position.x - global_position.x) > 48.0:
			return

		# 1. Character weight (Lumi standing/walking on silk bridge bends it beneath her!)
		var target_sag := 0.0
		var half_w := bridge_width * 0.52
		if _revealed and ForestWind.lumi_active:
			var dx_l := ForestWind.lumi_pos.x - global_position.x
			var dy_l := ForestWind.lumi_pos.y - global_position.y
			if absf(dx_l) <= half_w and dy_l >= -0.45 and dy_l <= 1.25:
				var lt := clampf(dx_l / maxf(bridge_width, 0.5) + 0.5, 0.08, 0.92)
				_load_t = lerpf(_load_t, lt, minf(1.0, dt * 8.0))
				target_sag = maxf(target_sag, 0.52 * sin(lt * PI))
				# Walking footsteps gently excite micro-oscillations
				if absf(ForestWind.lumi_vel.x) > 0.6:
					_pluck_vel += sin(_time * 9.0) * 0.35 * dt * 6.0

		# 2. Enemy weight / movement over or near bridge
		if _revealed:
			var enemies := get_tree().get_nodes_in_group("enemies")
			for en in enemies:
				if en is Node3D and is_instance_valid(en):
					var ep := (en as Node3D).global_position
					if absf(ep.x - global_position.x) <= half_w and absf(ep.y - global_position.y) < 1.8:
						var et := clampf((ep.x - global_position.x) / maxf(bridge_width, 0.5) + 0.5, 0.1, 0.9)
						_load_t = lerpf(_load_t, et, minf(1.0, dt * 4.0))
						target_sag = maxf(target_sag, 0.36 * sin(et * PI))

		# 3. Wind force & periodic falling water droplet micro-plucks
		var wind_sway := ForestWind.sample_wind_1d(global_position, position.x * 0.13, 0.9, 1.0)
		target_sag += clampf(wind_sway * 0.045, -0.06, 0.10)

		_droplet_timer -= dt
		if _droplet_timer <= 0.0:
			_droplet_timer = randf_range(1.6, 3.8)
			_spring_vel += randf_range(0.18, 0.38)
			_pluck_vel += randf_range(0.45, 0.95)

		# 4. Damped spring physics integration (smooth bend & elastic recovery to resting catenary)
		var stiffness := 24.0
		var damping := 5.6
		var spring_acc := (target_sag - _spring_sag) * stiffness - _spring_vel * damping
		_spring_vel += spring_acc * dt
		_spring_sag = clampf(_spring_sag + _spring_vel * dt, -0.25, 0.95)

		var pluck_acc := -38.0 * _pluck_amp - 6.8 * _pluck_vel
		_pluck_vel += pluck_acc * dt
		_pluck_amp = clampf(_pluck_amp + _pluck_vel * dt, -1.0, 1.0)

		if _silk_mat != null:
			_silk_mat.set_shader_parameter("pluck_amp", clampf(absf(_pluck_amp) * 0.35 + absf(_spring_vel) * 0.08, 0.0, 0.85))
			_silk_mat.set_shader_parameter("pluck_phase", _time * 9.5)

		# 5. Slide tiny 3D water droplets along the bridge cables
		for d in _sliding_drops:
			d["t"] = fposmod(float(d["t"]) + dt * float(d["spd"]), 1.0)

		_update_catenary_geometry()


class Ch2SilverBarrier extends StaticBody3D:
	var barrier_height: float = 6.0
	var _mat: ShaderMaterial
	var _time: float = 0.0
	var _pluck_amp: float = 0.0
	var _pluck_vel: float = 0.0

	func _ready() -> void:
		add_to_group("silver_barriers")
		add_to_group("interactive_silver_threads")
		# Layer 8 (bit 128) so Moonlit Phase cleanly passes through
		collision_layer = 128
		collision_mask = 0

		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.55, barrier_height, 3.0)
		cs.shape = box
		cs.position = Vector3(0.0, barrier_height * 0.5, 0.0)
		add_child(cs)

		var base_mat := Ch2EnvironmentProps.get_silk_strand_material()
		if base_mat is ShaderMaterial:
			_mat = (base_mat as ShaderMaterial).duplicate() as ShaderMaterial
			_mat.set_shader_parameter("base_alpha", 0.56)
			_mat.set_shader_parameter("iridescence_strength", 0.88)
			_mat.set_shader_parameter("droplet_density", 5.0)
			_mat.set_shader_parameter("wind_sway_amp", 0.03)

		var plane := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, barrier_height, 2.2)
		plane.mesh = bm
		plane.position = Vector3(0.0, barrier_height * 0.5, 0.0)
		plane.material_override = _mat
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plane)

		# Decorative vertical glass-silk silver threads
		for i in range(6):
			var th := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.024
			cy.bottom_radius = 0.024
			cy.height = barrier_height
			cy.radial_segments = 6
			cy.rings = 6
			th.mesh = cy
			th.position = Vector3(0.0, barrier_height * 0.5, -0.95 + float(i) * 0.38)
			th.material_override = _mat
			th.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(th)

	func on_magic_impulse(_hit_pos: Vector3, strength: float = 1.0) -> void:
		_pluck_vel += clampf(strength * 4.0, 1.0, 7.0)

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		var acc := -36.0 * _pluck_amp - 6.0 * _pluck_vel
		_pluck_vel += acc * dt
		_pluck_amp = clampf(_pluck_amp + _pluck_vel * dt, -1.0, 1.0)
		if _mat != null:
			_mat.set_shader_parameter("pluck_amp", absf(_pluck_amp) * 0.45)
			_mat.set_shader_parameter("pluck_phase", _time * 11.0)


class Ch2DisappearingPlatform extends StaticBody3D:
	var platform_width: float = 4.2
	var cycle_period: float = 4.6
	var phase_offset: float = 0.0

	var _col: CollisionShape3D
	var _mat: ShaderMaterial
	var _time: float = 0.0

	func _ready() -> void:
		_time = phase_offset
		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(platform_width, 0.45, 2.2)
		_col.shape = box
		add_child(_col)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(platform_width, 0.24, 2.0)
		mi.mesh = bm
		var base_mat := Ch2EnvironmentProps.get_silk_strand_material()
		if base_mat is ShaderMaterial:
			_mat = (base_mat as ShaderMaterial).duplicate() as ShaderMaterial
			_mat.set_shader_parameter("base_alpha", 0.84)
			_mat.set_shader_parameter("iridescence_strength", 0.86)
			_mat.set_shader_parameter("wind_sway_amp", 0.015)
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	func _process(delta: float) -> void:
		_time += delta
		var t := fposmod(_time, cycle_period) / maxf(cycle_period, 0.5)
		# Solid 0.0..0.62, warning flicker 0.50..0.62, vanished 0.62..1.0
		var solid := t < 0.62
		if _col != null:
			_col.disabled = not solid
		if _mat != null:
			if not solid:
				_mat.set_shader_parameter("base_alpha", 0.09)
				_mat.set_shader_parameter("fresnel_strength", 0.45)
			elif t > 0.48:
				_mat.set_shader_parameter("base_alpha", 0.36 + 0.44 * absf(sin(_time * 16.0)))
				_mat.set_shader_parameter("fresnel_strength", 1.85)
			else:
				_mat.set_shader_parameter("base_alpha", 0.82)
				_mat.set_shader_parameter("fresnel_strength", 1.35)


class Ch2WindGustZone extends Area3D:
	var zone_size: Vector3 = Vector3(12.0, 8.0, 4.0)
	var push_velocity: Vector3 = Vector3(3.2, 2.0, 0.0)
	var _player_inside: CharacterBody3D = null

	func _ready() -> void:
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player") and b is CharacterBody3D:
				_player_inside = b as CharacterBody3D
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b == _player_inside:
				_player_inside = null
		)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = zone_size
		cs.shape = box
		add_child(cs)

		var pts := GPUParticles3D.new()
		pts.amount = 18
		pts.lifetime = 1.4
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = zone_size * 0.45
		pm.direction = push_velocity.normalized()
		pm.spread = 12.0
		pm.initial_velocity_min = 3.5
		pm.initial_velocity_max = 6.2
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.04
		pm.scale_max = 0.09
		pm.color = Color(0.84, 0.95, 1.0, 0.52)
		pts.process_material = pm
		var sm := SphereMesh.new()
		sm.radius = 0.4
		sm.height = 0.8
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.88, 0.96, 1.0, 0.48)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = smat
		pts.draw_pass_1 = sm
		add_child(pts)

	func _physics_process(delta: float) -> void:
		if _player_inside != null and is_instance_valid(_player_inside):
			if not _player_inside.is_on_floor():
				_player_inside.velocity.x += push_velocity.x * delta * 2.2
				_player_inside.velocity.y += push_velocity.y * delta * 2.4


class Ch2PuzzleNode extends Area3D:
	signal activated(node_index: int)

	var node_index: int = 0
	var pitch_scale: float = 1.0
	var accent_color: Color = Color(0.76, 0.92, 1.0)
	var is_lit: bool = false

	var _mesh: MeshInstance3D
	var _mat: StandardMaterial3D
	var _light: OmniLight3D
	var _player_near: bool = false
	var _time: float = 0.0

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return not is_lit and is_visible_in_tree()

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		trigger_activate()

	func _ready() -> void:
		add_to_group("ch2_resonance_targets")
		add_to_group("resonance_crystals")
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
		sp.radius = 1.85
		cs.shape = sp
		add_child(cs)

		_mesh = MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.72, 1.25, 0.72)
		_mesh.mesh = pr
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = accent_color.darkened(0.35)
		_mat.emission_enabled = true
		_mat.emission = accent_color
		_mat.emission_energy_multiplier = 0.75
		_mesh.material_override = _mat
		add_child(_mesh)

		_light = OmniLight3D.new()
		_light.light_color = accent_color
		_light.light_energy = 0.65
		_light.omni_range = 6.5
		_light.light_cull_mask = 1
		add_child(_light)

	func _process(delta: float) -> void:
		_time += delta
		if _mesh != null:
			_mesh.rotation.y += delta * (1.8 if is_lit else 0.55)
			_mesh.position.y = sin(_time * 2.4 + float(node_index)) * 0.16
		if _player_near and Input.is_action_just_pressed("interact"):
			trigger_activate()

	func on_light_burst_hit() -> void:
		trigger_activate()

	func on_resonance_pulse_hit() -> void:
		trigger_activate()

	func trigger_activate() -> void:
		if is_lit:
			return
		set_lit(true)
		AudioManager.play_sfx("flower_chime", -3.0, pitch_scale)
		activated.emit(node_index)

	func set_lit(val: bool) -> void:
		is_lit = val
		if _mat != null:
			_mat.albedo_color = Color(1.0, 0.96, 0.82) if val else accent_color.darkened(0.35)
			_mat.emission = Color(1.0, 0.92, 0.68) if val else accent_color
			_mat.emission_energy_multiplier = 2.8 if val else 0.75
		if _light != null:
			_light.light_energy = 1.9 if val else 0.65


class Ch2PuzzleController extends Node3D:
	var puzzle_id: String = ""
	var puzzle_title_fa: String = ""
	var require_order: bool = false
	var reward_bridge: Ch2ThreadBridge = null
	var reward_gate: Node3D = null

	var _nodes: Array[Ch2PuzzleNode] = []
	var _next_order: int = 0
	var _solved: bool = false

	func setup_puzzle(pid: String, title_fa: String, positions: Array[Vector3], ordered: bool = false, accent: Color = Color(0.76, 0.92, 1.0)) -> void:
		puzzle_id = pid
		puzzle_title_fa = title_fa
		require_order = ordered
		_solved = GameState.is_puzzle_solved(puzzle_id)
		for i in range(positions.size()):
			var pn := Ch2PuzzleNode.new()
			pn.node_index = i
			pn.pitch_scale = 0.88 + float(i) * 0.14
			pn.accent_color = accent
			pn.position = positions[i]
			add_child(pn)
			pn.activated.connect(_on_node_activated)
			if _solved:
				pn.set_lit(true)
			_nodes.append(pn)
		if _solved:
			_apply_reward()

	func _on_node_activated(idx: int) -> void:
		if _solved:
			return
		if require_order:
			if idx != _next_order:
				_next_order = 0
				for n in _nodes:
					n.set_lit(false)
				AudioManager.play_sfx("ability_locked", -6.0, 0.85)
				return
			_next_order += 1
			if _next_order >= _nodes.size():
				_solve()
		else:
			for n in _nodes:
				if not n.is_lit:
					return
			_solve()

	func _solve() -> void:
		_solved = true
		AudioManager.play_sfx("unlock", -2.0, 1.06)
		_apply_reward()
		GameState.mark_puzzle_solved(puzzle_id, puzzle_title_fa)

	func _apply_reward() -> void:
		if reward_bridge != null and is_instance_valid(reward_bridge):
			reward_bridge.reveal_permanently()
		if reward_gate != null and is_instance_valid(reward_gate):
			reward_gate.queue_free()


class Ch2SideQuestSpirit extends Area3D:
	var quest_id: String = ""
	var quest_title_fa: String = ""
	var intro_line_fa: String = ""
	var complete_line_fa: String = ""
	var required_puzzle_id: String = ""

	var _player_near: bool = false
	var _talked: bool = false
	var _orb: MeshInstance3D
	var _cocoon_rings: Array[MeshInstance3D] = []
	var _time: float = 0.0

	func is_already_experienced() -> bool:
		return GameState.is_side_quest_completed(quest_id)

	func _ready() -> void:
		add_to_group("ch2_imprisoned_spirits")
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = true
				_on_approach()
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = false
		)
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 2.6
		cs.shape = sp
		add_child(cs)

		_orb = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.42
		sm.height = 0.92
		_orb.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.90, 0.96, 1.0, 0.92)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.84, 0.94, 1.0)
		mat.emission_energy_multiplier = 2.2
		_orb.material_override = mat
		_orb.position = Vector3(0.0, 1.15, 0.0)
		add_child(_orb)

		# Delicate silver-thread cocoon rings binding the imprisoned spirit until freed
		var ring_mat := StandardMaterial3D.new()
		ring_mat.albedo_color = Color(0.82, 0.92, 1.0, 0.72)
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.emission_enabled = true
		ring_mat.emission = Color(0.76, 0.88, 1.0)
		ring_mat.emission_energy_multiplier = 1.8
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for i in range(2):
			var rm := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.62 + float(i) * 0.14
			tm.outer_radius = 0.68 + float(i) * 0.14
			rm.mesh = tm
			rm.position = Vector3(0.0, 1.15, 0.0)
			rm.rotation_degrees = Vector3(42.0 * (1.0 if i == 0 else -1.0), 25.0 * float(i), 18.0)
			rm.material_override = ring_mat
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rm.visible = not GameState.is_side_quest_completed(quest_id)
			add_child(rm)
			_cocoon_rings.append(rm)

		var lt := OmniLight3D.new()
		lt.light_color = Color(0.84, 0.94, 1.0)
		lt.light_energy = 1.1
		lt.omni_range = 7.0
		lt.light_cull_mask = 1
		lt.position = Vector3(0.0, 1.2, 0.5)
		add_child(lt)

	func _process(delta: float) -> void:
		_time += delta
		if _orb != null:
			_orb.position.y = 1.15 + sin(_time * 2.2) * 0.22
		var freed := GameState.is_side_quest_completed(quest_id)
		for i in range(_cocoon_rings.size()):
			var r := _cocoon_rings[i]
			if is_instance_valid(r):
				r.visible = not freed
				if not freed:
					r.rotation.y += delta * (0.9 if i == 0 else -1.1)
		if _player_near and Input.is_action_just_pressed("interact"):
			_on_approach()

	func _on_approach() -> void:
		if GameState.is_side_quest_completed(quest_id):
			return
		var done := required_puzzle_id.is_empty() or GameState.is_puzzle_solved(required_puzzle_id)
		if done and _talked:
			GameState.update_side_quest(quest_id, quest_title_fa, 1, 1, complete_line_fa)
			GameState.add_ultimate(25.0)
			GameState.set_health(GameState.max_health)
			AudioManager.play_sfx("unlock", -3.0, 1.14)
		elif not _talked:
			_talked = true
			if done:
				GameState.update_side_quest(quest_id, quest_title_fa, 1, 1, complete_line_fa)
				AudioManager.play_sfx("unlock", -3.0, 1.14)
			else:
				GameState.update_side_quest(quest_id, quest_title_fa, 0, 1, intro_line_fa)
				AudioManager.play_sfx("flower_chime", -5.0, 1.08)


class Ch2MemoryDroplet extends Area3D:
	## A luminous water droplet suspended from a glowing glass-silk silver thread.
	## Holds a fragmented memory whisper of someone who once lived; turns warm champagne gold when experienced.
	var droplet_id: String = ""
	var whisper_fa: String = ""
	var thread_height: float = 7.5

	var _experienced: bool = false
	var _cooldown: float = 0.0
	var _player_near: bool = false
	var _time: float = 0.0
	var _drop_pivot: Node3D
	var _drop_mat: ShaderMaterial
	var _light: OmniLight3D
	var _champagne_halo: GoldenHalo3D = null

	func is_already_experienced() -> bool:
		return _experienced

	func _ready() -> void:
		add_to_group("ch2_memory_droplets")
		body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("player"):
				_player_near = true
				_trigger_whisper()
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

		# Delicate glass-silk silver thread descending from canopy
		var thread_mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.015
		cy.bottom_radius = 0.010
		cy.height = thread_height
		cy.radial_segments = 6
		cy.rings = 6
		thread_mi.mesh = cy
		thread_mi.position = Vector3(0.0, thread_height * 0.5 + 0.35, 0.0)
		thread_mi.material_override = Ch2EnvironmentProps.get_silk_strand_material()
		thread_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(thread_mi)

		# Suspended crystalline refractive water droplet
		_drop_pivot = Node3D.new()
		add_child(_drop_pivot)

		var base_dew := Ch2EnvironmentProps.get_dew_material()
		if base_dew != null:
			_drop_mat = base_dew.duplicate() as ShaderMaterial
			_drop_mat.set_shader_parameter("core_glow_energy", 0.95)
			_drop_mat.set_shader_parameter("iridescence_strength", 0.85)

		var body_mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.54
		body_mi.mesh = sm
		body_mi.material_override = _drop_mat
		body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drop_pivot.add_child(body_mi)

		var tip_mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.015
		cm.bottom_radius = 0.18
		cm.height = 0.28
		cm.radial_segments = 10
		tip_mi.mesh = cm
		tip_mi.position = Vector3(0.0, 0.30, 0.0)
		tip_mi.material_override = _drop_mat
		tip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drop_pivot.add_child(tip_mi)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.72, 0.92, 1.0)
		_light.light_energy = 0.85
		_light.omni_range = 5.2
		_light.light_cull_mask = 1
		add_child(_light)

	func _process(delta: float) -> void:
		_time += delta
		if _cooldown > 0.0:
			_cooldown = maxf(0.0, _cooldown - delta)
		if _drop_pivot != null:
			_drop_pivot.position.y = sin(_time * 2.1 + position.x * 0.2) * 0.12
			_drop_pivot.rotation.z = sin(_time * 1.4 + position.x * 0.1) * 0.08
		if _player_near and Input.is_action_just_pressed("interact") and _cooldown <= 0.0:
			_trigger_whisper()

	func _trigger_whisper() -> void:
		if _cooldown > 0.0 or whisper_fa.is_empty():
			return
		_experienced = true
		_cooldown = 16.0
		AudioManager.play_sfx("flower_chime", -6.5, 1.24)
		# Section 07: Give collected/experienced memories a warm champagne glow (#FFF2BF / #F7E2A8)
		if _drop_mat != null:
			_drop_mat.set_shader_parameter("body_tint", Color(1.0, 0.96, 0.84))
			_drop_mat.set_shader_parameter("transmission_color", Color(1.0, 0.92, 0.72))
			_drop_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.95, 0.78))
			_drop_mat.set_shader_parameter("core_glow_energy", 1.35)
			_drop_mat.set_shader_parameter("gold_fresnel_mix", 0.75)
		if _light != null:
			_light.light_color = Color(1.0, 0.94, 0.74) # Warm champagne glow
			_light.light_energy = 1.45
			_light.omni_range = 7.5
		if _champagne_halo == null and _drop_pivot != null:
			_champagne_halo = GoldenHalo3D.new()
			_champagne_halo.name = "ChampagneMemoryHalo"
			_champagne_halo.position = Vector3(0.0, 0.0, -0.08)
			_drop_pivot.add_child(_champagne_halo)
			_champagne_halo.setup({
				"base_radius": 1.15,
				"base_intensity": 0.92,
				"enable_env_light": false,
				"pulse_speed": 1.1,
				"accent_tint": Color(1.0, 0.95, 0.78),
				"accent_mix": 0.35,
			})
		GameState.lore_whisper.emit(whisper_fa)


class Ch2EtherealLightThread extends Node3D:
	## Section 06: Hidden/ethereal spiderweb & silver thread tapestry that stays nearly invisible
	## until Lumi approaches with her spiritual illumination or triggers Light Burst.
	var span_width: float = 6.5
	var drop_height: float = 4.2

	var _mat: ShaderMaterial
	var _external_reveal: float = 0.0
	var _pluck_amp: float = 0.0
	var _pluck_vel: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("ethereal_silver_threads")
		add_to_group("interactive_silver_threads")
		var base_eth := Ch2EnvironmentProps.get_ethereal_silk_material()
		if base_eth != null:
			_mat = base_eth.duplicate() as ShaderMaterial
		_build_ethereal_web()

	func _build_ethereal_web() -> void:
		var segs := 8
		var sag := 0.55
		# Catenary upper & lower arcs + delicate radial spiderweb filigree
		for arc_y: float in [0.0, -drop_height * 0.45]:
			for i in range(segs):
				var t0 := float(i) / float(segs)
				var t1 := float(i + 1) / float(segs)
				var x0 := (t0 - 0.5) * span_width
				var x1 := (t1 - 0.5) * span_width
				var y0: float = arc_y - 4.0 * t0 * (1.0 - t0) * sag
				var y1: float = arc_y - 4.0 * t1 * (1.0 - t1) * sag
				Ch2EnvironmentProps._add_silk_segment(self, Vector3(x0, y0, 0.0), Vector3(x1, y1, 0.0), 0.015, _mat)
				if arc_y == 0.0 and i > 0:
					var h_drop := drop_height * (0.55 + 0.45 * sin(t0 * PI))
					Ch2EnvironmentProps._add_silk_segment(self, Vector3(x0, y0, 0.0), Vector3(x0, y0 - h_drop, 0.0), 0.010, _mat)

	func on_light_burst_hit() -> void:
		_external_reveal = 1.0
		_pluck_vel += 3.8

	func on_resonance_pulse_hit() -> void:
		_external_reveal = 1.0
		_pluck_vel += 4.2

	func on_magic_impulse(_hit_pos: Vector3, strength: float = 1.0) -> void:
		_external_reveal = maxf(_external_reveal, 0.85)
		_pluck_vel += clampf(strength * 3.4, 0.8, 5.5)

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		if _external_reveal > 0.0:
			_external_reveal = maxf(0.0, _external_reveal - dt * 0.18)
		var acc := -32.0 * _pluck_amp - 5.4 * _pluck_vel
		_pluck_vel += acc * dt
		_pluck_amp = clampf(_pluck_amp + _pluck_vel * dt, -1.0, 1.0)
		if _mat != null:
			_mat.set_shader_parameter("external_reveal", _external_reveal)
			_mat.set_shader_parameter("pluck_amp", absf(_pluck_amp) * 0.42)
			_mat.set_shader_parameter("pluck_phase", _time * 10.0)


class Ch2CorruptedThread extends Node3D:
	## Section 06: Interactive corrupted silk web/snare with damped spring tension.
	## When struck by Lumi's magical attacks (Light Burst, Light Blade, Spirit Orb, Resonance Pulse,
	## Light Explosion), it snaps and dissolves into 240 soft glowing silver particles!
	const DISSOLVE_COUNT: int = 240

	var thread_height: float = 5.2
	var thread_width: float = 2.6

	var _broken: bool = false
	var _web_root: Node3D
	var _mat: ShaderMaterial
	var _pluck_amp: float = 0.0
	var _pluck_vel: float = 0.0
	var _time: float = 0.0

	# Dissolution particle burst state (240 soft silver particles in a single MultiMesh draw call)
	var _dissolve_mmi: MultiMeshInstance3D = null
	var _dissolve_mm: MultiMesh = null
	var _dissolve_timer: float = 0.0
	var _dissolve_dur: float = 2.4
	var _p_origin: PackedVector3Array = PackedVector3Array()
	var _p_vel: PackedVector3Array = PackedVector3Array()
	var _p_phase: PackedFloat32Array = PackedFloat32Array()
	var _p_size: PackedFloat32Array = PackedFloat32Array()

	func _ready() -> void:
		add_to_group("corrupted_silver_threads")
		add_to_group("interactive_silver_threads")
		var base_c := Ch2EnvironmentProps.get_corrupted_silk_material()
		if base_c != null:
			_mat = base_c.duplicate() as ShaderMaterial
		_web_root = Node3D.new()
		_web_root.name = "CorruptedSilkMesh"
		add_child(_web_root)
		_build_corrupted_strands()

	func _build_corrupted_strands() -> void:
		# Criss-crossing tense corrupted silk strands spanning the frame
		var strands := 7
		for i in range(strands):
			var frac := (float(i) / float(strands - 1)) - 0.5
			var top_p := Vector3(frac * thread_width, thread_height, sin(float(i) * 1.4) * 0.22)
			var bot_p := Vector3(-frac * thread_width * 0.72, 0.0, cos(float(i) * 1.1) * 0.22)
			Ch2EnvironmentProps._add_silk_segment(_web_root, top_p, bot_p, 0.020, _mat)
		for row: float in [0.28, 0.54, 0.78]:
			var y: float = thread_height * row
			Ch2EnvironmentProps._add_silk_segment(_web_root, Vector3(-thread_width * 0.52, y, 0.0), Vector3(thread_width * 0.52, y - 0.22, 0.0), 0.015, _mat)

	func on_light_burst_hit() -> void:
		break_corrupted_thread(global_position)

	func on_resonance_pulse_hit() -> void:
		break_corrupted_thread(global_position)

	func on_magic_impulse(hit_pos: Vector3, strength: float = 1.0) -> void:
		if _broken:
			return
		if strength >= 0.65:
			break_corrupted_thread(hit_pos)
		else:
			_pluck_vel += 5.2

	func break_corrupted_thread(impact_pos: Vector3) -> void:
		if _broken:
			return
		_broken = true
		if _web_root != null:
			_web_root.visible = false
		AudioManager.play_sfx("flower_chime", -4.5, 1.38)
		CombatVFX.spawn_silk_fragment_burst(global_position, impact_pos, thread_width, thread_height)
		set_process(false)

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		if not _broken:
			var acc := -42.0 * _pluck_amp - 6.2 * _pluck_vel
			_pluck_vel += acc * dt
			_pluck_amp = clampf(_pluck_amp + _pluck_vel * dt, -1.0, 1.0)
			if _mat != null:
				_mat.set_shader_parameter("pluck_amp", absf(_pluck_amp) * 0.45)
				_mat.set_shader_parameter("pluck_phase", _time * 13.0)


class Ch2SpiritPullObject extends Node3D:
	## Section 09: Lightweight luminous silk-lantern object that Lumi pulls along a ledge
	## using Spirit Thread onto a glowing rune pad to reveal a bridge or hidden path.
	var target_pad_offset_x: float = -4.5
	var reward_bridge: Ch2ThreadBridge = null

	var _vel_x: float = 0.0
	var _settled_on_pad: bool = false
	var _pad_x: float = 0.0
	var _min_x: float = 0.0
	var _max_x: float = 0.0
	var _body_mi: MeshInstance3D
	var _pad_mi: MeshInstance3D
	var _pad_mat: StandardMaterial3D
	var _light: OmniLight3D
	var _time: float = 0.0

	func get_thread_target_kind() -> String:
		return "pull_object"

	func get_thread_anchor_position() -> Vector3:
		return global_position + Vector3(0.0, 0.55, 0.0)

	func is_thread_target_available() -> bool:
		return not _settled_on_pad and is_visible_in_tree()

	func _ready() -> void:
		add_to_group("spirit_thread_targets")
		_pad_x = position.x + target_pad_offset_x
		_min_x = minf(position.x, _pad_x) - 0.8
		_max_x = maxf(position.x, _pad_x) + 0.8

		# Lightweight glowing silk-stone lantern
		_body_mi = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.76, 0.76, 0.76)
		_body_mi.mesh = bm
		_body_mi.position = Vector3(0.0, 0.45, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.90, 0.74)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.86, 0.50)
		mat.emission_energy_multiplier = 1.35
		_body_mi.material_override = mat
		_body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_body_mi)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.88, 0.54)
		_light.light_energy = 0.95
		_light.omni_range = 5.5
		_light.light_cull_mask = 1
		_light.position = Vector3(0.0, 0.65, 0.25)
		add_child(_light)

		# Rune target pad (positioned in parent coordinates via top_level after ready)
		_pad_mi = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.62
		cm.bottom_radius = 0.68
		cm.height = 0.08
		_pad_mi.mesh = cm
		_pad_mat = StandardMaterial3D.new()
		_pad_mat.albedo_color = Color(0.78, 0.86, 1.0, 0.80)
		_pad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pad_mat.emission_enabled = true
		_pad_mat.emission = Color(0.74, 0.88, 1.0)
		_pad_mat.emission_energy_multiplier = 1.4
		_pad_mi.material_override = _pad_mat
		_pad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_pad_mi)
		_pad_mi.position = Vector3(target_pad_offset_x, 0.05, 0.0)

	func apply_spirit_thread_pull(hand_pos: Vector3, dt: float) -> void:
		if _settled_on_pad:
			return
		var dx := hand_pos.x - global_position.x
		var pull_dir := signf(dx)
		_vel_x += pull_dir * 14.5 * dt

	func _process(delta: float) -> void:
		var dt := minf(delta, 0.05)
		_time += dt
		if not _settled_on_pad:
			_vel_x = move_toward(_vel_x, 0.0, 7.5 * dt)
			var prev_x := position.x
			position.x = clampf(position.x + _vel_x * dt, _min_x, _max_x)
			if _pad_mi != null:
				_pad_mi.position.x -= (position.x - prev_x)
			if absf(position.x - _pad_x) <= 0.55:
				_settled_on_pad = true
				position.x = _pad_x
				if _pad_mi != null:
					_pad_mi.position.x = 0.0
				if _pad_mat != null:
					_pad_mat.emission = Color(1.0, 0.90, 0.54)
					_pad_mat.emission_energy_multiplier = 2.6
				if _light != null:
					_light.light_energy = 1.85
				if reward_bridge != null and is_instance_valid(reward_bridge):
					reward_bridge.reveal_permanently()
				AudioManager.play_combat_sfx_3d("thread_crystal_release", global_position, AudioManager.BUS_MAGICAL_ABILITIES, -2.5, 1.12, 0.03)
				GameState.lore_whisper.emit("فانوس ابریشمین بر جایگاه نور نشست و مسیر نقره‌ای آشکار شد.")
		if _body_mi != null:
			_body_mi.position.y = 0.45 + sin(_time * 2.6) * 0.05


class Ch2DistantMechanism extends Node3D:
	## Section 09: Distant hanging bell-lever / silk spool activated from up to 8u via Spirit Thread.
	var reward_bridge: Ch2ThreadBridge = null
	var whisper_fa: String = ""

	var _activated: bool = false
	var _spool_mi: MeshInstance3D
	var _mat: StandardMaterial3D
	var _light: OmniLight3D
	var _spin_vel: float = 0.0
	var _time: float = 0.0

	func get_thread_target_kind() -> String:
		return "mechanism"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return not _activated and is_visible_in_tree()

	func _ready() -> void:
		add_to_group("spirit_thread_targets")
		_spool_mi = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.30
		tm.outer_radius = 0.52
		_spool_mi.mesh = tm
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.84, 0.90, 1.0)
		_mat.emission_enabled = true
		_mat.emission = Color(0.76, 0.88, 1.0)
		_mat.emission_energy_multiplier = 1.6
		_spool_mi.material_override = _mat
		_spool_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_spool_mi)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.80, 0.90, 1.0)
		_light.light_energy = 0.95
		_light.omni_range = 6.0
		_light.light_cull_mask = 1
		add_child(_light)

	func on_spirit_thread_activate(_hand_pos: Vector3) -> void:
		if _activated:
			return
		_activated = true
		_spin_vel = 9.0
		if _mat != null:
			_mat.albedo_color = Color(1.0, 0.95, 0.78)
			_mat.emission = Color(1.0, 0.88, 0.52)
			_mat.emission_energy_multiplier = 2.6
		if _light != null:
			_light.light_color = Color(1.0, 0.90, 0.56)
			_light.light_energy = 1.9
		if reward_bridge != null and is_instance_valid(reward_bridge):
			reward_bridge.reveal_permanently()
		AudioManager.play_combat_sfx_3d("thread_crystal_release", global_position, AudioManager.BUS_MAGICAL_ABILITIES, -2.5, 1.08, 0.03)
		if not whisper_fa.is_empty():
			GameState.lore_whisper.emit(whisper_fa)

	func _process(delta: float) -> void:
		_time += delta
		if _spool_mi != null:
			_spin_vel = move_toward(_spin_vel, 1.2 if _activated else 0.45, delta * 3.0)
			_spool_mi.rotation.z += _spin_vel * delta
			_spool_mi.position.y = sin(_time * 2.2) * 0.10


class Ch2TrappedSpirit extends Node3D:
	## Section 09: Trapped spirit cocooned in silver silk; rescued from afar with Spirit Thread.
	var spirit_id: String = ""
	var rescue_whisper_fa: String = ""

	var _rescued: bool = false
	var _rise_t: float = 0.0
	var _orb: MeshInstance3D
	var _orb_mat: StandardMaterial3D
	var _rings: Array[MeshInstance3D] = []
	var _light: OmniLight3D
	var _time: float = 0.0

	func get_thread_target_kind() -> String:
		return "trapped_spirit"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return not _rescued and is_visible_in_tree()

	func _ready() -> void:
		add_to_group("spirit_thread_targets")
		add_to_group("ch2_imprisoned_spirits")
		_orb = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.34
		sp.height = 0.76
		_orb.mesh = sp
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.albedo_color = Color(0.90, 0.95, 1.0, 0.90)
		_orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_orb_mat.emission_enabled = true
		_orb_mat.emission = Color(0.84, 0.92, 1.0)
		_orb_mat.emission_energy_multiplier = 2.0
		_orb.material_override = _orb_mat
		_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_orb)

		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.86, 0.92, 1.0, 0.72)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.emission_enabled = true
		rmat.emission = Color(0.82, 0.90, 1.0)
		rmat.emission_energy_multiplier = 1.6
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for i in range(2):
			var rm := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.52 + float(i) * 0.14
			tm.outer_radius = 0.57 + float(i) * 0.14
			rm.mesh = tm
			rm.rotation_degrees = Vector3(38.0 * (1.0 if i == 0 else -1.0), 22.0 * float(i), 12.0)
			rm.material_override = rmat
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(rm)
			_rings.append(rm)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.84, 0.92, 1.0)
		_light.light_energy = 1.05
		_light.omni_range = 6.2
		_light.light_cull_mask = 1
		add_child(_light)

	func on_spirit_thread_rescue(_hand_pos: Vector3) -> void:
		if _rescued:
			return
		_rescued = true
		for r in _rings:
			if is_instance_valid(r):
				r.visible = false
		if _orb_mat != null:
			_orb_mat.emission = Color(1.0, 0.90, 0.56)
			_orb_mat.emission_energy_multiplier = 3.0
		if _light != null:
			_light.light_color = Color(1.0, 0.90, 0.58)
			_light.light_energy = 2.0
		GameState.set_energy(GameState.max_energy)
		GameState.add_ultimate(18.0)
		AudioManager.play_combat_sfx_3d("thread_crystal_release", global_position, AudioManager.BUS_MAGICAL_ABILITIES, -2.0, 1.18, 0.03)
		if not rescue_whisper_fa.is_empty():
			GameState.lore_whisper.emit(rescue_whisper_fa)

	func _process(delta: float) -> void:
		_time += delta
		if not _rescued:
			if _orb != null:
				_orb.position.y = sin(_time * 2.5) * 0.14
			for i in range(_rings.size()):
				if is_instance_valid(_rings[i]):
					_rings[i].rotation.y += delta * (1.1 if i == 0 else -1.3)
		elif _rise_t < 1.0:
			_rise_t = minf(1.0, _rise_t + delta * 0.55)
			if _orb != null:
				_orb.position.y += delta * 2.6
				_orb.scale = Vector3.ONE * lerpf(1.0, 0.05, _rise_t)
			if _light != null:
				_light.light_energy = lerpf(2.0, 0.0, _rise_t)
			if _rise_t >= 1.0:
				visible = false


class Ch2SilkConnectorPin extends Node3D:
	var owner_pair: Ch2SilkConnectorPair = null
	var is_connected_silk: bool = false
	var _mi: MeshInstance3D
	var _mat: StandardMaterial3D
	var _time: float = 0.0

	func get_thread_target_kind() -> String:
		return "silk_pin"

	func get_thread_anchor_position() -> Vector3:
		return global_position

	func is_thread_target_available() -> bool:
		return not is_connected_silk and is_visible_in_tree()

	func get_partner_pin() -> Node3D:
		if owner_pair != null:
			return owner_pair.get_other_pin(self)
		return null

	func connect_to_pin(other: Node3D) -> bool:
		if owner_pair != null and other == owner_pair.get_other_pin(self):
			return owner_pair.complete_connection()
		return false

	func _ready() -> void:
		add_to_group("spirit_thread_targets")
		_mi = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.24
		sp.height = 0.48
		_mi.mesh = sp
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(1.0, 0.94, 0.74)
		_mat.emission_enabled = true
		_mat.emission = Color(1.0, 0.88, 0.54)
		_mat.emission_energy_multiplier = 2.2
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mi.material_override = _mat
		_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mi)

	func mark_connected() -> void:
		is_connected_silk = true
		if _mat != null:
			_mat.emission = Color(0.92, 0.96, 1.0)
			_mat.emission_energy_multiplier = 2.8

	func _process(delta: float) -> void:
		_time += delta
		if _mi != null:
			var sc := 1.0 + sin(_time * 3.6) * 0.14
			_mi.scale = Vector3.ONE * sc


class Ch2SilkConnectorPair extends Node3D:
	## Section 09: Two separated pieces of magical silk across a gap; when Lumi connects them
	## with Spirit Thread, a permanent shimmering golden-silver silk bridge weaves between them!
	var pin_a_pos: Vector3 = Vector3.ZERO
	var pin_b_pos: Vector3 = Vector3(8.0, 0.0, 0.0)
	var pair_id: String = ""

	var _pin_a: Ch2SilkConnectorPin
	var _pin_b: Ch2SilkConnectorPin
	var _bridge: Ch2ThreadBridge
	var _connected: bool = false

	func _ready() -> void:
		_pin_a = Ch2SilkConnectorPin.new()
		_pin_a.name = "SilkPinA"
		_pin_a.position = pin_a_pos
		_pin_a.owner_pair = self
		add_child(_pin_a)

		_pin_b = Ch2SilkConnectorPin.new()
		_pin_b.name = "SilkPinB"
		_pin_b.position = pin_b_pos
		_pin_b.owner_pair = self
		add_child(_pin_b)

		var mid := (pin_a_pos + pin_b_pos) * 0.5
		var span := maxf(3.5, absf(pin_b_pos.x - pin_a_pos.x))
		_bridge = Ch2Mechanics.create_thread_bridge(mid + Vector3(0.0, -0.45, 0.0), span, false, 0.0)
		add_child(_bridge)

	func get_other_pin(pin: Ch2SilkConnectorPin) -> Node3D:
		return _pin_b if pin == _pin_a else _pin_a

	func complete_connection() -> bool:
		if _connected:
			return false
		_connected = true
		if _pin_a != null:
			_pin_a.mark_connected()
		if _pin_b != null:
			_pin_b.mark_connected()
		if _bridge != null and is_instance_valid(_bridge):
			_bridge.reveal_permanently()
		GameState.lore_whisper.emit("تارهای جداافتاده‌ی ابریشم جادویی با رشته‌ی روح به هم پیوستند!")
		return true


class Ch2StorySealBarrier extends StaticBody3D:
	## Full-height translucent silver-violet story seal preventing traversal abilities
	## (Double Jump, Glide, Spirit Thread, Moonlit Phase) from accidentally skipping
	## mandatory mini-bosses or story gates. Opens permanently once condition is met.
	var condition_kind: String = "miniboss" # "miniboss" or "puzzle"
	var condition_id: String = ""
	var locked_hint_fa: String = ""
	var barrier_height: float = 36.0

	var _is_open: bool = false
	var _col: CollisionShape3D
	var _veil: MeshInstance3D
	var _mat: StandardMaterial3D
	var _hint_cd: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		collision_layer = 1 # Solid world geometry (cannot be bypassed by Moonlit Phase)
		collision_mask = 1
		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.4, barrier_height, 4.0)
		_col.shape = box
		_col.position = Vector3(0.0, barrier_height * 0.35, 0.0)
		add_child(_col)

		_veil = MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(0.28, 12.0, 2.2)
		_veil.mesh = qm
		_veil.position = Vector3(0.0, 5.5, 0.0)
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.56, 0.42, 0.88, 0.34)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat.emission_enabled = true
		_mat.emission = Color(0.62, 0.48, 0.96)
		_mat.emission_energy_multiplier = 1.45
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_veil.material_override = _mat
		_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_veil)

		var area := Area3D.new()
		var acs := CollisionShape3D.new()
		var abox := BoxShape3D.new()
		abox.size = Vector3(3.4, barrier_height, 4.4)
		acs.shape = abox
		acs.position = Vector3(0.0, barrier_height * 0.35, 0.0)
		area.add_child(acs)
		area.body_entered.connect(_on_body_entered)
		add_child(area)

		if _is_condition_met():
			_open_seal(true)

	func _is_condition_met() -> bool:
		if condition_kind == "miniboss":
			return GameState.is_miniboss_defeated(condition_id)
		elif condition_kind == "puzzle":
			return GameState.is_puzzle_solved(condition_id)
		return false

	func _open_seal(immediate: bool = false) -> void:
		if _is_open:
			return
		_is_open = true
		if _col != null:
			_col.disabled = true
		if immediate:
			visible = false
			set_process(false)
		else:
			CombatVFX.spawn_silver_reflection_burst(global_position + Vector3(0.0, 3.0, 0.0))
			AudioManager.play_sfx("unlock", -4.0, 1.12)
			visible = false
			set_process(false)

	func _on_body_entered(b: Node3D) -> void:
		if _is_open or not b.is_in_group("player"):
			return
		if _is_condition_met():
			_open_seal(false)
			return
		if _hint_cd <= 0.0 and not locked_hint_fa.is_empty():
			_hint_cd = 4.5
			AudioManager.play_sfx("ability_locked", -7.0, 0.92)
			GameState.lore_whisper.emit(locked_hint_fa)

	func _process(delta: float) -> void:
		if _is_open:
			return
		_time += delta
		if _hint_cd > 0.0:
			_hint_cd = maxf(0.0, _hint_cd - delta)
		if _is_condition_met():
			_open_seal(false)
			return
		if _mat != null:
			_mat.albedo_color.a = 0.26 + 0.14 * sin(_time * 2.6)
			_mat.emission_energy_multiplier = 1.25 + 0.35 * sin(_time * 2.6)



