class_name SpiritThreadController
extends Node3D
## Section 09: New Ability — Spirit Thread (Unlocked in Region 03).
## Lumi creates a golden spiritual thread between her hand and a valid magical anchor,
## lightweight object, distant mechanism, trapped spirit, or separated magical silk pin.
##
## Features:
## - Maximum starting range: 8.0 world units
## - Believable elastic rope physics: tension, inertia, gravity, elasticity, smooth momentum transfer
## - Natural catenary curve and transverse oscillation
## - Line-of-sight obstacle validation (blocks solid walls & locked Ch2SilverBarrier obstacles)
## - Visuals: fine golden ribbon, translucent magical silk sheath, soft luminous particles,
##   tiny floating crystal fragments, and gentle glowing anchor target reticle
## - 3D positional audio: delicate glass resonance, gentle stretching silk, soft magical wind,
##   and warm crystalline release sound.

const MAX_RANGE: float = 8.0
const MIN_RANGE: float = 0.95
const SILK_CARRY_MAX_RANGE: float = 11.5

const ROPE_STIFFNESS: float = 44.0
const ROPE_DAMPING: float = 6.2
const SWING_GRAVITY: float = 20.0
const SWING_PUMP_ACCEL: float = 15.5
const REEL_SPEED: float = 6.4

const RIBBON_SEGMENTS: int = 16
const MOTE_COUNT: int = 26
const CRYSTAL_COUNT: int = 10

var _lumi: CharacterBody3D = null
var _active: bool = false
var _mode: String = "" # "anchor", "pull_object", "mechanism", "trapped_spirit", "silk_carry"
var _target: Node3D = null
var _hover_target: Node3D = null
var _cooldown: float = 0.0
var _active_timer: float = 0.0
var _rest_length: float = 4.0
var _tension: float = 0.0
var _pluck_amp: float = 0.0
var _pluck_vel: float = 0.0
var _time: float = 0.0
var _stretch_sfx_cd: float = 0.0
var _wind_sfx_cd: float = 0.0

# Visual components
var _core_ribbon_mi: MeshInstance3D
var _core_ribbon_mesh: ImmediateMesh
var _silk_ribbon_mi: MeshInstance3D
var _silk_ribbon_mesh: ImmediateMesh
var _mote_mmi: MultiMeshInstance3D
var _mote_mm: MultiMesh
var _crystal_mmi: MultiMeshInstance3D
var _crystal_mm: MultiMesh
var _reticle_root: Node3D
var _reticle_ring: MeshInstance3D
var _reticle_glow: OmniLight3D
var _anchor_light: OmniLight3D


func setup(lumi_node: CharacterBody3D) -> void:
	_lumi = lumi_node
	_build_visuals()


func is_unlocked() -> bool:
	return GameState.has_ability("spirit_thread") or GameState.has_ability("silver_grapple")


func is_active() -> bool:
	return _active


func is_swinging() -> bool:
	return _active and _mode == "anchor"


func has_valid_target() -> bool:
	return _hover_target != null and is_instance_valid(_hover_target)


func get_cooldown() -> float:
	return _cooldown


func get_max_cooldown() -> float:
	return 0.55


func get_hand_world_pos() -> Vector3:
	if _lumi == null or not is_instance_valid(_lumi):
		return Vector3.ZERO
	var f: float = float(_lumi.get("facing")) if _lumi.get("facing") != null else 1.0
	return _lumi.global_position + Vector3(f * 0.28, 0.30, 0.08)


func _build_visuals() -> void:
	# 1. Primary fine golden ribbon (ImmediateMesh dynamic catenary + wave oscillation)
	_core_ribbon_mesh = ImmediateMesh.new()
	_core_ribbon_mi = MeshInstance3D.new()
	_core_ribbon_mi.name = "SpiritThreadCoreRibbon"
	_core_ribbon_mi.mesh = _core_ribbon_mesh
	_core_ribbon_mi.top_level = true
	_core_ribbon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_ribbon_mi.extra_cull_margin = 24.0
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.94, 0.72, 0.94)
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.87, 0.48)
	core_mat.emission_energy_multiplier = 2.4
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_ribbon_mi.material_override = core_mat
	_core_ribbon_mi.visible = false
	add_child(_core_ribbon_mi)

	# 2. Translucent magical silk outer veil ribbon (soft feathered gossamer sheath)
	_silk_ribbon_mesh = ImmediateMesh.new()
	_silk_ribbon_mi = MeshInstance3D.new()
	_silk_ribbon_mi.name = "SpiritThreadSilkVeil"
	_silk_ribbon_mi.mesh = _silk_ribbon_mesh
	_silk_ribbon_mi.top_level = true
	_silk_ribbon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_silk_ribbon_mi.extra_cull_margin = 24.0
	var silk_mat := StandardMaterial3D.new()
	silk_mat.albedo_color = Color(1.0, 0.89, 0.56, 0.34)
	silk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	silk_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	silk_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	silk_mat.emission_enabled = true
	silk_mat.emission = Color(1.0, 0.84, 0.44)
	silk_mat.emission_energy_multiplier = 1.65
	silk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_silk_ribbon_mi.material_override = silk_mat
	_silk_ribbon_mi.visible = false
	add_child(_silk_ribbon_mi)

	# 3. Soft luminous golden particles drifting along the thread
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.045
	mote_mesh.height = 0.09
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 4
	var mote_mat := StandardMaterial3D.new()
	mote_mat.vertex_color_use_as_albedo = true
	mote_mat.albedo_color = Color(1.0, 0.96, 0.80, 0.86)
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mote_mat.emission_enabled = true
	mote_mat.emission = Color(1.0, 0.88, 0.52)
	mote_mat.emission_energy_multiplier = 1.9
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mesh.material = mote_mat

	_mote_mm = MultiMesh.new()
	_mote_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mote_mm.use_colors = true
	_mote_mm.mesh = mote_mesh
	_mote_mm.instance_count = MOTE_COUNT
	_mote_mmi = MultiMeshInstance3D.new()
	_mote_mmi.name = "SpiritThreadLuminousParticles"
	_mote_mmi.multimesh = _mote_mm
	_mote_mmi.top_level = true
	_mote_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mote_mmi.extra_cull_margin = 24.0
	_mote_mmi.visible = false
	add_child(_mote_mmi)

	# 4. Tiny floating crystal fragments along thread & anchor
	var cry_mesh := PrismMesh.new()
	cry_mesh.size = Vector3(0.065, 0.13, 0.065)
	var cry_mat := StandardMaterial3D.new()
	cry_mat.vertex_color_use_as_albedo = true
	cry_mat.albedo_color = Color(1.0, 0.97, 0.88, 0.90)
	cry_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cry_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cry_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cry_mat.emission_enabled = true
	cry_mat.emission = Color(1.0, 0.92, 0.68)
	cry_mat.emission_energy_multiplier = 2.1
	cry_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cry_mesh.material = cry_mat

	_crystal_mm = MultiMesh.new()
	_crystal_mm.transform_format = MultiMesh.TRANSFORM_3D
	_crystal_mm.use_colors = true
	_crystal_mm.mesh = cry_mesh
	_crystal_mm.instance_count = CRYSTAL_COUNT
	_crystal_mmi = MultiMeshInstance3D.new()
	_crystal_mmi.name = "SpiritThreadCrystalFragments"
	_crystal_mmi.multimesh = _crystal_mm
	_crystal_mmi.top_level = true
	_crystal_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crystal_mmi.extra_cull_margin = 24.0
	_crystal_mmi.visible = false
	add_child(_crystal_mmi)

	# 5. Gentle glowing anchor target reticle (shown on valid in-range anchor <= 8u)
	_reticle_root = Node3D.new()
	_reticle_root.name = "SpiritThreadTargetReticle"
	_reticle_root.top_level = true
	_reticle_root.visible = false
	add_child(_reticle_root)

	_reticle_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.56
	tm.outer_radius = 0.65
	tm.rings = 24
	tm.ring_segments = 10
	_reticle_ring.mesh = tm
	_reticle_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.92, 0.62, 0.68)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.86, 0.48)
	rmat.emission_energy_multiplier = 2.0
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_reticle_ring.material_override = rmat
	_reticle_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reticle_root.add_child(_reticle_ring)

	_reticle_glow = OmniLight3D.new()
	_reticle_glow.light_color = Color(1.0, 0.90, 0.58)
	_reticle_glow.light_energy = 0.95
	_reticle_glow.omni_range = 4.6
	_reticle_glow.light_cull_mask = 1
	_reticle_root.add_child(_reticle_glow)

	_anchor_light = OmniLight3D.new()
	_anchor_light.light_color = Color(1.0, 0.88, 0.52)
	_anchor_light.light_energy = 1.4
	_anchor_light.omni_range = 6.2
	_anchor_light.light_cull_mask = 1
	_anchor_light.top_level = true
	_anchor_light.visible = false
	add_child(_anchor_light)


func _has_clear_line_of_sight(from_pos: Vector3, to_pos: Vector3, target_node: Node3D) -> bool:
	if _lumi == null or not is_inside_tree():
		return false
	var world := get_world_3d()
	if world == null:
		return true
	var space := world.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from_pos, to_pos, 1 | 128)
	var exclude: Array[RID] = [_lumi.get_rid()]
	if target_node is CollisionObject3D:
		exclude.append((target_node as CollisionObject3D).get_rid())
	for child in target_node.get_children():
		if child is CollisionObject3D:
			exclude.append((child as CollisionObject3D).get_rid())
	query.exclude = exclude
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return true
	var hit_pos: Vector3 = hit.get("position", to_pos)
	# Allow hit only if it is essentially at the target itself (within 0.45 units)
	return hit_pos.distance_to(to_pos) <= 0.45


func _get_target_anchor_pos(node: Node3D) -> Vector3:
	if node.has_method("get_thread_anchor_position"):
		return node.call("get_thread_anchor_position")
	return node.global_position


func _get_target_kind(node: Node3D) -> String:
	if node.has_method("get_thread_target_kind"):
		return str(node.call("get_thread_target_kind"))
	return "anchor"


func find_best_target(exclude_node: Node3D = null) -> Node3D:
	if _lumi == null or not is_inside_tree() or not is_unlocked():
		return null
	var hand_pos := get_hand_world_pos()
	var f: float = float(_lumi.get("facing")) if _lumi.get("facing") != null else 1.0
	var candidates: Array[Node] = []
	candidates.append_array(get_tree().get_nodes_in_group("spirit_thread_targets"))
	for g in get_tree().get_nodes_in_group("silver_grapple_anchors"):
		if g not in candidates:
			candidates.append(g)

	var best: Node3D = null
	var best_score: float = 9999.0
	for n in candidates:
		if not (n is Node3D) or not is_instance_valid(n) or n == exclude_node:
			continue
		var t3 := n as Node3D
		if not t3.is_visible_in_tree():
			continue
		if t3.has_method("is_thread_target_available") and not bool(t3.call("is_thread_target_available")):
			continue
		var tpos := _get_target_anchor_pos(t3)
		var diff := Vector2(tpos.x - hand_pos.x, tpos.y - hand_pos.y)
		var dist := diff.length()
		if dist < MIN_RANGE or dist > MAX_RANGE:
			continue
		# Prevent attaching through solid walls or locked story obstacles (layer 1 | 128)
		if not _has_clear_line_of_sight(hand_pos, tpos, t3):
			continue
		var dir_bonus := 0.72 if (diff.x * f >= -0.8) else 1.24
		var kind := _get_target_kind(t3)
		var kind_bonus := 0.85 if (kind == "trapped_spirit" or kind == "silk_pin") else 1.0
		var score := dist * dir_bonus * kind_bonus
		if score < best_score:
			best_score = score
			best = t3
	return best


func step_physics(delta: float, input_x: float, input_y: float) -> bool:
	## Returns true when Spirit Thread is actively controlling Lumi's swing physics.
	var dt := minf(delta, 0.05)
	_time += dt
	_cooldown = maxf(0.0, _cooldown - dt)
	_stretch_sfx_cd = maxf(0.0, _stretch_sfx_cd - dt)
	_wind_sfx_cd = maxf(0.0, _wind_sfx_cd - dt)

	# Damped transverse pluck wave for organic silk oscillation
	var pluck_acc := -48.0 * _pluck_amp - 6.8 * _pluck_vel
	_pluck_vel += pluck_acc * dt
	_pluck_amp = clampf(_pluck_amp + _pluck_vel * dt, -1.0, 1.0)

	# Update contextual target reticle when unlocked
	if is_unlocked():
		_hover_target = find_best_target(_target if _mode == "silk_carry" else null)
	else:
		_hover_target = null
	_update_reticle(dt)

	# Handle F / contextual mobile button press
	if Input.is_action_just_pressed("silver_grapple"):
		if _active:
			if _mode == "silk_carry" and _hover_target != null and _get_target_kind(_hover_target) == "silk_pin":
				_try_complete_silk_connection(_hover_target)
			else:
				release_thread(true)
		elif is_unlocked():
			if _cooldown <= 0.0:
				_try_attach()
			else:
				GameState.ability_unavailable_feedback.emit("spirit_thread", "رشته‌ی روح در حال بازیابی")

	if not _active:
		_set_thread_visuals_visible(false)
		return false

	if _target == null or not is_instance_valid(_target):
		release_thread(false)
		return false

	_active_timer += dt
	var hand_pos := get_hand_world_pos()
	var anchor_pos := _get_target_anchor_pos(_target)

	match _mode:
		"anchor":
			return _step_anchor_swing(dt, input_x, input_y, hand_pos, anchor_pos)
		"pull_object":
			_step_pull_object(dt, hand_pos, anchor_pos)
			return false
		"mechanism":
			_step_mechanism_tug(dt, hand_pos, anchor_pos)
			return false
		"trapped_spirit":
			_step_rescue_spirit(dt, hand_pos, anchor_pos)
			return false
		"silk_carry":
			_step_silk_carry(dt, hand_pos, anchor_pos)
			return false
		_:
			release_thread(false)
			return false


func _try_attach() -> void:
	var best := find_best_target()
	if best == null:
		GameState.ability_unavailable_feedback.emit("spirit_thread", "نقطه‌ی اتصال معتبری در برد ۸ متری نیست")
		return
	if not GameState.consume_energy(6.0):
		return

	_target = best
	_mode = _get_target_kind(best)
	_active = true
	_active_timer = 0.0
	_cooldown = 0.35
	_pluck_vel = 5.4
	_tension = 0.45

	var hand_pos := get_hand_world_pos()
	var anchor_pos := _get_target_anchor_pos(best)
	var dist := Vector2(anchor_pos.x - hand_pos.x, anchor_pos.y - hand_pos.y).length()

	if _mode == "silk_pin":
		_mode = "silk_carry"
		_rest_length = clampf(dist, 1.5, SILK_CARRY_MAX_RANGE)
	elif _mode == "anchor":
		_rest_length = clampf(dist, 1.8, MAX_RANGE)
		# Give a subtle upward impulse if Lumi attaches while grounded so she lifts into a graceful swing
		if _lumi.is_on_floor():
			_lumi.velocity.y = maxf(_lumi.velocity.y, 4.2)
		# Smoothly redirect downward airborne momentum into tangential swing velocity
		var rel := Vector3(hand_pos.x - anchor_pos.x, hand_pos.y - anchor_pos.y, 0.0)
		if rel.length() > 0.25:
			var rad := rel.normalized()
			var outward := _lumi.velocity.dot(rad)
			if outward > 0.0:
				# Convert outward fall energy into tangential swing speed (energy-conserving redirection!)
				var tang := Vector3(-rad.y, rad.x, 0.0)
				var f: float = float(_lumi.get("facing")) if _lumi.get("facing") != null else 1.0
				if tang.x * f < 0.0:
					tang = -tang
				_lumi.velocity -= rad * outward * 0.85
				_lumi.velocity += tang * (outward * 0.48)
		_lumi.set("_is_gliding", false)
		_lumi.set("_double_jump_available", true)
		AudioManager.set_wing_glide_active(false)

	if best.has_method("on_grapple_latched"):
		best.call("on_grapple_latched")
	if best.has_method("on_spirit_thread_attached"):
		best.call("on_spirit_thread_attached", hand_pos)

	# 3D positional audio: delicate glass resonance at anchor + gentle stretching silk at midpoint
	AudioManager.play_combat_sfx_3d("thread_glass_resonance", anchor_pos, AudioManager.BUS_MAGICAL_ABILITIES, -3.5, 1.02, 0.05)
	AudioManager.play_combat_sfx_3d("thread_silk_stretch", (hand_pos + anchor_pos) * 0.5, AudioManager.BUS_MAGICAL_ABILITIES, -6.5, 1.0, 0.04)


func _step_anchor_swing(dt: float, input_x: float, input_y: float, hand_pos: Vector3, anchor_pos: Vector3) -> bool:
	# Release on Jump press
	if Input.is_action_just_pressed("jump"):
		release_thread(true)
		return false

	# Check line of sight isn't severed by a locked story barrier
	if not _has_clear_line_of_sight(hand_pos, anchor_pos, _target):
		release_thread(false)
		return false

	# Apply gravity
	_lumi.velocity.y -= SWING_GRAVITY * dt

	var rel := Vector3(hand_pos.x - anchor_pos.x, hand_pos.y - anchor_pos.y, 0.0)
	var dist := rel.length()
	if dist < 0.1:
		release_thread(true)
		return false
	var radial := rel / dist

	# Reel up toward elevated branches when holding Up/W (input_y < -0.2)
	var reeling_up := input_y < -0.25 or Input.is_action_pressed("move_up")
	var extending := input_y > 0.35 or Input.is_action_pressed("move_down")
	if reeling_up:
		_rest_length = maxf(1.25, _rest_length - REEL_SPEED * dt)
		_lumi.velocity -= radial * (REEL_SPEED * 1.45) * dt
		if _stretch_sfx_cd <= 0.0:
			_stretch_sfx_cd = 0.42
			AudioManager.play_combat_sfx_3d("thread_silk_stretch", (hand_pos + anchor_pos) * 0.5, AudioManager.BUS_MAGICAL_ABILITIES, -7.5, 1.12, 0.05)
		if dist <= 1.45:
			# Reached elevated branch — smooth upward mantle boost!
			release_thread(true)
			return false
	elif extending:
		_rest_length = minf(MAX_RANGE, _rest_length + 3.8 * dt)

	# Pendulum tangential swing pumping via Left / Right input
	var tangent := Vector3(-radial.y, radial.x, 0.0)
	if tangent.x < 0.0:
		tangent = -tangent
	if absf(input_x) > 0.08:
		_lumi.velocity += tangent * (input_x * SWING_PUMP_ACCEL * dt)
		_lumi.set("facing", 1.0 if input_x > 0.0 else -1.0)
	elif absf(_lumi.velocity.x) > 0.4:
		_lumi.set("facing", 1.0 if _lumi.velocity.x > 0.0 else -1.0)

	# Elastic silk rope tension (Hooke's law + velocity damping when taut)
	if dist >= _rest_length:
		var stretch := dist - _rest_length
		var v_rad := _lumi.velocity.dot(radial)
		var tension_acc := stretch * ROPE_STIFFNESS + maxf(0.0, v_rad) * ROPE_DAMPING
		_lumi.velocity -= radial * tension_acc * dt
		# Soft elastic ceiling so silk feels springy yet never snaps endlessly
		if stretch > 0.45 and v_rad > 0.0:
			_lumi.velocity -= radial * (v_rad * 0.62)
		_tension = clampf(stretch * 1.8 + maxf(0.0, v_rad) * 0.08, 0.15, 1.0)
		if stretch > 0.28 and _stretch_sfx_cd <= 0.0:
			_stretch_sfx_cd = 0.55
			AudioManager.play_combat_sfx_3d("thread_silk_stretch", (hand_pos + anchor_pos) * 0.5, AudioManager.BUS_MAGICAL_ABILITIES, -8.5, 0.96 + _tension * 0.22, 0.04)
	else:
		_tension = lerpf(_tension, 0.05, minf(1.0, dt * 6.0))

	# Gentle aerodynamic damping & clamp max swing velocity
	_lumi.velocity *= (1.0 - 0.18 * dt)
	if _lumi.velocity.length() > 14.5:
		_lumi.velocity = _lumi.velocity.normalized() * 14.5

	# Soft magical wind 3D audio during brisk airborne swings
	var speed := _lumi.velocity.length()
	if speed > 6.2 and _wind_sfx_cd <= 0.0:
		_wind_sfx_cd = 0.72
		AudioManager.play_combat_sfx_3d("thread_magic_wind", _lumi.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -8.0, clampf(0.88 + speed * 0.025, 0.85, 1.28), 0.05)

	_lumi.move_and_slide()
	_lumi.global_position.z = 0.0

	# Update visual ribbon & particles
	_update_thread_visuals(get_hand_world_pos(), anchor_pos)
	return true


func _step_pull_object(dt: float, hand_pos: Vector3, anchor_pos: Vector3) -> void:
	_tension = 0.82
	if _target.has_method("apply_spirit_thread_pull"):
		_target.call("apply_spirit_thread_pull", hand_pos, dt)
	if _stretch_sfx_cd <= 0.0:
		_stretch_sfx_cd = 0.48
		AudioManager.play_combat_sfx_3d("thread_silk_stretch", (hand_pos + anchor_pos) * 0.5, AudioManager.BUS_MAGICAL_ABILITIES, -6.8, 1.06, 0.05)
	_update_thread_visuals(hand_pos, anchor_pos)
	var dist := Vector2(anchor_pos.x - hand_pos.x, anchor_pos.y - hand_pos.y).length()
	if dist < 1.35 or dist > MAX_RANGE + 1.5 or _active_timer > 1.35:
		release_thread(false)


func _step_mechanism_tug(_dt: float, hand_pos: Vector3, anchor_pos: Vector3) -> void:
	_tension = clampf(_active_timer / 0.30, 0.2, 1.0)
	_update_thread_visuals(hand_pos, anchor_pos)
	if _active_timer >= 0.34:
		if _target.has_method("on_spirit_thread_activate"):
			_target.call("on_spirit_thread_activate", hand_pos)
		elif _target.has_method("trigger_activate"):
			_target.call("trigger_activate")
		release_thread(false)


func _step_rescue_spirit(_dt: float, hand_pos: Vector3, anchor_pos: Vector3) -> void:
	_tension = clampf(_active_timer / 0.42, 0.3, 1.0)
	_update_thread_visuals(hand_pos, anchor_pos)
	if _active_timer >= 0.46:
		if _target.has_method("on_spirit_thread_rescue"):
			_target.call("on_spirit_thread_rescue", hand_pos)
		release_thread(false)


func _step_silk_carry(_dt: float, hand_pos: Vector3, anchor_pos: Vector3) -> void:
	var dist := Vector2(anchor_pos.x - hand_pos.x, anchor_pos.y - hand_pos.y).length()
	_tension = clampf(dist / SILK_CARRY_MAX_RANGE, 0.15, 0.95)
	_update_thread_visuals(hand_pos, anchor_pos)
	# Auto-connect when Lumi brings the golden thread close to the matching partner silk pin!
	if _target.has_method("get_partner_pin"):
		var partner: Node3D = _target.call("get_partner_pin")
		if partner != null and is_instance_valid(partner):
			var pdist := Vector2(partner.global_position.x - hand_pos.x, partner.global_position.y - hand_pos.y).length()
			if pdist <= 3.2:
				_try_complete_silk_connection(partner)
				return
	if dist > SILK_CARRY_MAX_RANGE:
		release_thread(false)


func _try_complete_silk_connection(partner_pin: Node3D) -> void:
	if _target != null and is_instance_valid(_target) and _target.has_method("connect_to_pin"):
		var connected: bool = bool(_target.call("connect_to_pin", partner_pin))
		if connected:
			AudioManager.play_combat_sfx_3d("thread_crystal_release", partner_pin.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -2.5, 1.15, 0.03)
			release_thread(false)
			return
	release_thread(false)


func release_thread(with_momentum_boost: bool) -> void:
	if not _active:
		return
	var release_pos := _lumi.global_position if _lumi != null else Vector3.ZERO
	if _target != null and is_instance_valid(_target):
		release_pos = _get_target_anchor_pos(_target)
		if _target.has_method("on_spirit_thread_released"):
			_target.call("on_spirit_thread_released")

	var was_anchor := (_mode == "anchor")
	_active = false
	_mode = ""
	_target = null
	_cooldown = 0.45
	_set_thread_visuals_visible(false)

	# Smooth momentum transfer + gentle upward arc when releasing from an anchor swing
	if was_anchor and with_momentum_boost and _lumi != null:
		var f: float = float(_lumi.get("facing")) if _lumi.get("facing") != null else 1.0
		_lumi.velocity.y = clampf(maxf(_lumi.velocity.y + 2.4, 7.6), -4.0, 11.8)
		_lumi.velocity.x = clampf(_lumi.velocity.x * 1.08 + f * 1.35, -11.5, 11.5)
		_lumi.set("_double_jump_available", true)

	# Warm crystalline release sound (3D positional)
	AudioManager.play_combat_sfx_3d("thread_crystal_release", release_pos, AudioManager.BUS_MAGICAL_ABILITIES, -3.5, 1.04, 0.04)


func _set_thread_visuals_visible(vis: bool) -> void:
	if _core_ribbon_mi != null:
		_core_ribbon_mi.visible = vis
	if _silk_ribbon_mi != null:
		_silk_ribbon_mi.visible = vis
	if _mote_mmi != null:
		_mote_mmi.visible = vis
	if _crystal_mmi != null:
		_crystal_mmi.visible = vis
	if _anchor_light != null:
		_anchor_light.visible = vis


func _update_reticle(dt: float) -> void:
	if _reticle_root == null:
		return
	if _hover_target != null and is_instance_valid(_hover_target) and (not _active or _mode == "silk_carry"):
		_reticle_root.visible = true
		_reticle_root.global_position = _get_target_anchor_pos(_hover_target)
		if _reticle_ring != null:
			_reticle_ring.rotation.y += dt * 1.8
			var sc := 0.94 + 0.12 * sin(_time * 4.2)
			_reticle_ring.scale = Vector3.ONE * sc
		if _reticle_glow != null:
			_reticle_glow.light_energy = 0.85 + 0.25 * sin(_time * 4.2)
	else:
		_reticle_root.visible = false


func _eval_thread_point(p0: Vector3, p1: Vector3, t: float, sag_amt: float, osc_amp: float) -> Vector3:
	var base := p0.lerp(p1, t)
	var dir := p1 - p0
	var perp := Vector3(-dir.y, dir.x, 0.0)
	if perp.length_squared() > 0.0001:
		perp = perp.normalized()
	else:
		perp = Vector3(0.0, 1.0, 0.0)
	var env := sin(t * PI)
	# Natural catenary droop when slack + harmonic silk oscillation
	var sag := -4.0 * t * (1.0 - t) * sag_amt
	var wave := sin(t * PI * 3.0 - _time * 16.0) * osc_amp * env
	var micro := sin(t * PI * 5.0 + _time * 24.0) * 0.018 * env
	return base + Vector3(0.0, sag, 0.0) + perp * (wave + micro)


func _update_thread_visuals(p0: Vector3, p1: Vector3) -> void:
	_set_thread_visuals_visible(true)
	var dist := p0.distance_to(p1)
	var slack_sag := clampf((1.0 - _tension) * 0.55 * clampf(dist / 6.0, 0.2, 1.2), 0.03, 0.72)
	var osc_amp := 0.04 + absf(_pluck_amp) * 0.18

	_build_ribbon_mesh(_core_ribbon_mesh, p0, p1, 0.026, slack_sag, osc_amp, 0.0)
	_build_ribbon_mesh(_silk_ribbon_mesh, p0, p1, 0.088, slack_sag * 1.12, osc_amp * 1.25, 0.9)

	# Update luminous particles flowing along the golden thread
	for i in range(MOTE_COUNT):
		var frac := fposmod(float(i) / float(MOTE_COUNT) + _time * 0.42, 1.0)
		var pt := _eval_thread_point(p0, p1, frac, slack_sag, osc_amp)
		var ph := float(i) * 1.73
		var jitter := Vector3(cos(_time * 3.4 + ph) * 0.11, sin(_time * 2.9 + ph) * 0.11, sin(_time * 2.2 + ph) * 0.08)
		var sc := (0.65 + 0.55 * sin(_time * 6.0 + ph)) * sin(frac * PI)
		_mote_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.08, sc)), pt + jitter))
		_mote_mm.set_instance_color(i, Color(1.0, 0.94, 0.70, clampf(0.35 + 0.55 * sin(frac * PI), 0.0, 0.90)))

	# Update tiny floating crystal fragments along the thread and orbiting the anchor
	for i in range(CRYSTAL_COUNT):
		var pos: Vector3
		var ph := float(i) * 2.19
		if i < 6:
			var frac := clampf(float(i + 1) / 7.0 + sin(_time * 1.6 + ph) * 0.04, 0.08, 0.92)
			pos = _eval_thread_point(p0, p1, frac, slack_sag, osc_amp) + Vector3(cos(_time * 2.4 + ph) * 0.16, sin(_time * 2.8 + ph) * 0.16, 0.06)
		else:
			var ang := _time * 2.1 + float(i) * (TAU / 4.0)
			pos = p1 + Vector3(cos(ang) * 0.48, sin(ang) * 0.48, sin(ang * 1.5) * 0.18)
		var rot := Basis.from_euler(Vector3(_time * 1.9 + ph, _time * 2.6 + ph, _time * 1.4))
		var sc := 0.72 + 0.28 * sin(_time * 5.0 + ph)
		_crystal_mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3.ONE * sc), pos))
		_crystal_mm.set_instance_color(i, Color(1.0, 0.96, 0.84, 0.85))

	if _anchor_light != null:
		_anchor_light.global_position = p1 + Vector3(0.0, 0.0, 0.35)
		_anchor_light.light_energy = 1.2 + _tension * 0.9 + sin(_time * 8.0) * 0.15


func _build_ribbon_mesh(mesh: ImmediateMesh, p0: Vector3, p1: Vector3, half_width: float, sag_amt: float, osc_amp: float, phase_shift: float) -> void:
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var dir := p1 - p0
	var side := Vector3(-dir.y, dir.x, 0.0)
	if side.length_squared() > 0.0001:
		side = side.normalized()
	else:
		side = Vector3(0.0, 1.0, 0.0)

	for i in range(RIBBON_SEGMENTS + 1):
		var t := float(i) / float(RIBBON_SEGMENTS)
		var center := _eval_thread_point(p0, p1, t, sag_amt, osc_amp)
		if phase_shift > 0.0:
			center += side * sin(t * PI * 4.0 + _time * 12.0 + phase_shift) * 0.032 * sin(t * PI)
		var taper := 0.65 + 0.35 * sin(t * PI)
		var w := half_width * taper
		mesh.surface_set_uv(Vector2(0.0, t))
		mesh.surface_add_vertex(center - side * w)
		mesh.surface_set_uv(Vector2(1.0, t))
		mesh.surface_add_vertex(center + side * w)
	mesh.surface_end()
