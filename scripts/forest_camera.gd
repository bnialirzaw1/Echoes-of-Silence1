extends Camera3D
## Section 26: Professional Cinematic Camera System.
##
## Features:
## - Critically-damped spring physics for position, look-ahead, and orthographic zoom
##   (no instant snapping, no harsh camera shaking, no unnecessary motion blur)
## - Predictive horizontal tracking weighted by Lumi's facing & velocity
## - Asymmetric vertical dead zones to prevent jitter on small hops while smoothly
##   tracking climbs, ascents, and long falls
## - Dynamic framing & slow cinematic zoom:
##   * Gradually zooms toward Lumi's face during emotional moments (sitting, crying,
##     holding necklace, sanctuary rest, memories, awakening, broken necklace discovery)
##   * Zooms out slightly during dangerous jumping sequences (vines, glides, chasms,
##     moving/swinging/collapsing/rotating platforms, thorns) to reveal upcoming platforms
## - Smooth region framing transitions & non-blocking environmental reveal sequences
## - Subtle soft vertical cushion on heavy landings (never harsh shake)
## - Depth-aware focus transitions synced with CinematicBokehSystem

const CAMERA_Z: float = 22.0
@export_group("World Bounds")
@export var world_min_x: float = 4.0
@export var world_max_x: float = 1455.0
@export var world_min_y: float = -28.0
@export var world_max_y: float = 96.0

const REGION_PROFILES := {
	"The Awakening": {
		"ortho_offset": 0.0,
		"y_offset": 2.05,
		"look_ahead_mult": 1.0,
		"dof_boost": 0.0,
	},
	"The Turquoise Waterfalls": {
		"ortho_offset": 0.85,
		"y_offset": 2.35,
		"look_ahead_mult": 1.08,
		"dof_boost": 0.04,
	},
	"The Glowing Gardens": {
		"ortho_offset": 0.35,
		"y_offset": 2.20,
		"look_ahead_mult": 1.0,
		"dof_boost": 0.08,
	},
	"The Shadow Forest": {
		"ortho_offset": -0.60,
		"y_offset": 1.90,
		"look_ahead_mult": 0.92,
		"dof_boost": 0.14,
	},
	"The Hanging Root Valley": {
		"ortho_offset": 1.30,
		"y_offset": 2.10,
		"look_ahead_mult": 1.18,
		"dof_boost": -0.05,
	},
	"The Crystal Reflection Cave": {
		"ortho_offset": -0.35,
		"y_offset": 2.00,
		"look_ahead_mult": 0.96,
		"dof_boost": 0.10,
	},
	"The Memory Tree": {
		"ortho_offset": 1.10,
		"y_offset": 2.55,
		"look_ahead_mult": 1.05,
		"dof_boost": 0.05,
	},
	"The Broken Necklace": {
		"ortho_offset": -1.55,
		"y_offset": 1.55,
		"look_ahead_mult": 0.65,
		"dof_boost": 0.22,
	},
	# Chapter 02 — The Garden of Silver Threads
	"The Silent Passage": {
		"ortho_offset": -0.15, "y_offset": 2.05, "look_ahead_mult": 0.98, "dof_boost": 0.09,
	},
	"The Dewlight Gardens": {
		"ortho_offset": 0.85, "y_offset": 2.35, "look_ahead_mult": 1.08, "dof_boost": 0.06,
	},
	"Silver Threshold": {
		"ortho_offset": 0.20, "y_offset": 2.15, "look_ahead_mult": 1.02, "dof_boost": 0.05,
	},
	"Loom of Forgotten Vines": {
		"ortho_offset": 1.05, "y_offset": 2.30, "look_ahead_mult": 1.12, "dof_boost": 0.02,
	},
	"Mirror-Dew Terraces": {
		"ortho_offset": 0.65, "y_offset": 2.25, "look_ahead_mult": 1.05, "dof_boost": 0.08,
	},
	"Whispering Bell-Grove": {
		"ortho_offset": 0.45, "y_offset": 2.20, "look_ahead_mult": 1.00, "dof_boost": 0.10,
	},
	"The Mirror Lake": {
		"ortho_offset": 1.35, "y_offset": 2.15, "look_ahead_mult": 1.05, "dof_boost": 0.08,
	},
	"The Flooded Cathedral": {
		"ortho_offset": 1.45, "y_offset": 2.55, "look_ahead_mult": 1.04, "dof_boost": 0.10,
	},
	"The Tangled Atrium": {
		"ortho_offset": 1.25, "y_offset": 2.40, "look_ahead_mult": 1.08, "dof_boost": 0.04,
	},
	"Moonlit Silk Caverns": {
		"ortho_offset": -0.35, "y_offset": 2.00, "look_ahead_mult": 0.96, "dof_boost": 0.14,
	},
	"The Forest of Lost Voices": {
		"ortho_offset": 0.65, "y_offset": 2.25, "look_ahead_mult": 1.04, "dof_boost": 0.14,
	},
	"The Silver Observatory": {
		"ortho_offset": 1.75, "y_offset": 2.75, "look_ahead_mult": 1.06, "dof_boost": 0.06,
	},
	"Sunken Observatory": {
		"ortho_offset": 1.15, "y_offset": 2.45, "look_ahead_mult": 1.06, "dof_boost": 0.08,
	},
	"Bridge of Echoing Steps": {
		"ortho_offset": 1.55, "y_offset": 2.15, "look_ahead_mult": 1.20, "dof_boost": -0.04,
	},
	"Sanctuary of Pale Blossoms": {
		"ortho_offset": -0.45, "y_offset": 1.95, "look_ahead_mult": 0.88, "dof_boost": 0.16,
	},
	"The Black Silk Labyrinth": {
		"ortho_offset": 0.55, "y_offset": 2.20, "look_ahead_mult": 1.06, "dof_boost": 0.12,
	},
	"The Weaver's Spire": {
		"ortho_offset": 1.20, "y_offset": 2.55, "look_ahead_mult": 1.04, "dof_boost": 0.02,
	},
	"The Fallen Knight": {
		"ortho_offset": 1.75, "y_offset": 2.65, "look_ahead_mult": 0.96, "dof_boost": 0.08,
	},
	"Veil of Quiet Tears": {
		"ortho_offset": -0.75, "y_offset": 1.85, "look_ahead_mult": 0.82, "dof_boost": 0.20,
	},
	"The Queen's Memories": {
		"ortho_offset": -0.85, "y_offset": 1.85, "look_ahead_mult": 0.80, "dof_boost": 0.22,
	},
	"Heart of the Silver Loom": {
		"ortho_offset": 1.85, "y_offset": 2.80, "look_ahead_mult": 0.85, "dof_boost": 0.06,
	},
	"The Palace of Silver Threads": {
		"ortho_offset": 2.15, "y_offset": 2.95, "look_ahead_mult": 0.84, "dof_boost": 0.06,
	},
}

@export_group("Framing & Zoom")
@export var target_path: NodePath
@export var base_ortho_size: float = 13.5
@export var rest_ortho_size: float = 9.2
@export var emotional_ortho_size: float = 6.9
@export var dodge_ortho_size: float = 11.2
@export var danger_zoom_out_delta: float = 2.45
@export var max_gameplay_ortho_size: float = 18.0

@export_group("Spring Damping")
@export var pos_smooth_time_x: float = 0.34
@export var pos_smooth_time_y: float = 0.42
@export var zoom_smooth_time: float = 0.92
@export var look_ahead_x: float = 2.85
@export var look_ahead_smooth_time: float = 0.54

@export_group("Vertical Dead Zone")
@export var vertical_deadzone_up: float = 1.65
@export var vertical_deadzone_down: float = 1.15

var _target: Node3D
var _depth_manager: Node3D
var _bokeh_system: Node3D

# Critically-damped spring state (velocity preserved across all transitions)
var _vel_x: float = 0.0
var _vel_y: float = 0.0
var _vel_size: float = 0.0

# Predictive look-ahead & vertical dead-zone state
var _look_ahead_cur: float = 0.0
var _look_ahead_vel: float = 0.0
var _vertical_anchor_y: float = 0.0
var _vertical_fall_look: float = 0.0
var _grounded_settle_timer: float = 0.0

# Subtle landing cushion spring (soft vertical dip, zero harsh shake)
var _landing_offset_y: float = 0.0
var _landing_vel_y: float = 0.0

# Soft emotional recoil spring (gentle vertical dip on damage, no random shaking)
var _recoil_offset_y: float = 0.0
var _recoil_vel_y: float = 0.0

# Dynamic framing & zoom weights
var _is_resting: bool = false
var _dodge_zoom_timer: float = 0.0
var _manual_emotional_focus: float = 0.0
var _emotional_weight: float = 0.0
var _danger_weight: float = 0.0
var _danger_probe_timer: float = 0.0
var _over_chasm_cached: bool = false

# Smooth region framing transition state
var _active_region_name: String = "The Awakening"
var _region_ortho_offset: float = 0.0
var _region_y_offset: float = 2.05
var _region_look_mult: float = 1.0
var _region_dof_boost: float = 0.0
var _target_region_ortho_offset: float = 0.0
var _target_region_y_offset: float = 2.05
var _target_region_look_mult: float = 1.0
var _target_region_dof_boost: float = 0.0

# Non-blocking environmental reveal sequence state
var _reveal_active: bool = false
var _reveal_focus_pos: Vector3 = Vector3.ZERO
var _reveal_ortho_size: float = 15.8
var _reveal_duration: float = 4.2
var _reveal_elapsed: float = 0.0
var _reveal_max_blend: float = 0.48
var _reveal_weight: float = 0.0

# Cinematic override state (uses the same smooth springs — never snaps unless explicitly requested)
var _cinematic_active: bool = false
var _cinematic_target_pos: Vector3 = Vector3.ZERO
var _cinematic_target_size: float = 13.5
var _cinematic_smooth_time: float = 0.65

# Depth-aware focus sync state
var _focus_depth_boost: float = 0.0


func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = base_ortho_size
	h_offset = 0.0
	v_offset = 0.0
	if not target_path.is_empty():
		_target = get_node_or_null(target_path)
	_depth_manager = get_node_or_null("../ParallaxLayers")
	_bokeh_system = get_node_or_null("../CinematicBokeh")
	if _target != null:
		var tpos := _target.global_position
		_vertical_anchor_y = tpos.y
		_look_ahead_cur = 1.4
		global_position = Vector3(
			clampf(tpos.x + _look_ahead_cur, world_min_x, world_max_x),
			clampf(tpos.y + _region_y_offset, world_min_y, world_max_y),
			CAMERA_Z
		)
	_sync_depth_and_bokeh(0.0, false, false, 0.0)


func start_cinematic_override(start_pos: Vector3, start_size: float, snap_immediately: bool = false) -> void:
	_cinematic_active = true
	_reveal_active = false
	_reveal_weight = 0.0
	_cinematic_target_pos = Vector3(start_pos.x, start_pos.y, CAMERA_Z)
	_cinematic_target_size = maxf(2.5, start_size)
	_cinematic_smooth_time = 0.72
	if snap_immediately:
		global_position = _cinematic_target_pos
		size = _cinematic_target_size
		_vel_x = 0.0
		_vel_y = 0.0
		_vel_size = 0.0


func set_cinematic_target(target_pos: Vector3, target_size: float, lerp_speed: float = 2.0) -> void:
	_cinematic_target_pos = Vector3(target_pos.x, target_pos.y, CAMERA_Z)
	_cinematic_target_size = maxf(2.5, target_size)
	# Convert legacy lerp_speed into critically-damped smooth_time (lower speed = slower, grander glide)
	_cinematic_smooth_time = clampf(1.35 / maxf(lerp_speed, 0.18), 0.35, 3.2)


func end_cinematic_override() -> void:
	_cinematic_active = false
	if _target != null and is_instance_valid(_target):
		_vertical_anchor_y = _target.global_position.y
	# Preserve _vel_x, _vel_y, _vel_size for a silky, snap-free handoff back to gameplay


func set_resting(resting: bool) -> void:
	_is_resting = resting


func set_emotional_focus(weight: float) -> void:
	_manual_emotional_focus = clampf(weight, 0.0, 1.0)


func set_region_profile(region_name: String) -> void:
	if region_name == _active_region_name:
		return
	_active_region_name = region_name
	var profile: Dictionary = REGION_PROFILES.get(region_name, REGION_PROFILES["The Awakening"])
	_target_region_ortho_offset = float(profile.get("ortho_offset", 0.0))
	_target_region_y_offset = float(profile.get("y_offset", 2.05))
	_target_region_look_mult = float(profile.get("look_ahead_mult", 1.0))
	_target_region_dof_boost = float(profile.get("dof_boost", 0.0))


func trigger_environmental_reveal(focus_world_pos: Vector3, reveal_ortho_size: float = 15.8, duration: float = 4.2, blend_weight: float = 0.46) -> void:
	if _cinematic_active:
		return
	_reveal_active = true
	_reveal_focus_pos = Vector3(focus_world_pos.x, focus_world_pos.y, CAMERA_Z)
	_reveal_ortho_size = clampf(reveal_ortho_size, 11.5, 19.5)
	_reveal_duration = maxf(1.8, duration)
	_reveal_elapsed = 0.0
	_reveal_max_blend = clampf(blend_weight, 0.15, 0.65)


func trigger_landing_impact(intensity: float = 0.5) -> void:
	# Subtle, soft vertical cushion dip on landings — never harsh screen shake
	var clamped := clampf(intensity, 0.0, 1.0)
	if clamped < 0.16:
		return
	var impulse := lerpf(0.28, 1.35, clamped)
	_landing_vel_y = maxf(_landing_vel_y - impulse, -2.1)


func trigger_dodge_pulse() -> void:
	# Smooth ethereal focus & slow zoom-in pulse (zero random camera shaking)
	_dodge_zoom_timer = 0.55


func trigger_hurt_shake() -> void:
	# Replaces harsh shake with a very gentle, soft vertical dip cushion
	_recoil_vel_y = maxf(_recoil_vel_y - 0.85, -1.25)


func trigger_combat_impulse(dir_x: float, strength: float = 0.25) -> void:
	if GameState.reduced_motion:
		return
	_look_ahead_vel += clampf(dir_x, -1.0, 1.0) * clampf(strength, 0.0, 0.9) * 1.4


func trigger_heavy_zoom(duration: float = 0.48) -> void:
	if GameState.reduced_motion:
		return
	_dodge_zoom_timer = maxf(_dodge_zoom_timer, clampf(duration, 0.15, 1.2))


func _spring_damper(current: float, target: float, vel: float, smooth_time: float, dt: float) -> Vector2:
	# Unconditionally stable critically-damped spring solver (zero overshoot, frame-rate independent)
	var st := maxf(smooth_time, 0.001)
	var omega := 2.0 / st
	var x := omega * dt
	var exp_factor := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := current - target
	var temp := (vel + omega * change) * dt
	var new_vel := (vel - omega * temp) * exp_factor
	var new_val := target + (change + temp) * exp_factor
	return Vector2(new_val, new_vel)


func _process(delta: float) -> void:
	var unscaled_dt := clampf(delta / maxf(Engine.time_scale, 0.05), 0.0, 0.06)

	# Keep camera offsets strictly zero (no jitter / shake)
	h_offset = 0.0
	v_offset = 0.0

	# Smoothly step subtle landing cushion & soft recoil springs
	var land_res := _spring_damper(_landing_offset_y, 0.0, _landing_vel_y, 0.20, unscaled_dt)
	_landing_offset_y = clampf(land_res.x, -0.26, 0.08)
	_landing_vel_y = land_res.y

	var rec_res := _spring_damper(_recoil_offset_y, 0.0, _recoil_vel_y, 0.24, unscaled_dt)
	_recoil_offset_y = clampf(rec_res.x, -0.18, 0.06)
	_recoil_vel_y = rec_res.y

	if _cinematic_active:
		var cx := _spring_damper(global_position.x, _cinematic_target_pos.x, _vel_x, _cinematic_smooth_time, unscaled_dt)
		var cy := _spring_damper(global_position.y, _cinematic_target_pos.y, _vel_y, _cinematic_smooth_time, unscaled_dt)
		var cs := _spring_damper(size, _cinematic_target_size, _vel_size, _cinematic_smooth_time * 1.12, unscaled_dt)
		global_position = Vector3(cx.x, cy.x, CAMERA_Z)
		_vel_x = cx.y
		_vel_y = cy.y
		size = cs.x
		_vel_size = cs.y

		var cin_focus := clampf((13.5 - size) / 7.5, 0.0, 1.0) * 0.45 + 0.12
		_focus_depth_boost = lerpf(_focus_depth_boost, cin_focus, minf(1.0, unscaled_dt * 2.4))
		_sync_depth_and_bokeh(unscaled_dt, true, false, _focus_depth_boost)
		return

	if _target == null or not is_instance_valid(_target):
		return

	# Smooth region profile interpolation for seamless area transitions
	var reg_blend := minf(1.0, unscaled_dt * 1.15)
	_region_ortho_offset = lerpf(_region_ortho_offset, _target_region_ortho_offset, reg_blend)
	_region_y_offset = lerpf(_region_y_offset, _target_region_y_offset, reg_blend)
	_region_look_mult = lerpf(_region_look_mult, _target_region_look_mult, reg_blend)
	_region_dof_boost = lerpf(_region_dof_boost, _target_region_dof_boost, reg_blend)

	# Gather Lumi's live gameplay & emotional state
	var cam_state: Dictionary = {}
	if _target.has_method("get_camera_state"):
		cam_state = _target.call("get_camera_state")

	var target_pos: Vector3 = _target.get_global_transform_interpolated().origin
	var facing_x := float(cam_state.get("facing", _target.get("facing") if "facing" in _target else 1.0))
	var lumi_vel: Vector3 = cam_state.get("velocity", Vector3.ZERO)
	var on_floor: bool = bool(cam_state.get("on_floor", true))
	var is_gliding: bool = bool(cam_state.get("is_gliding", false))
	var is_wall_sliding: bool = bool(cam_state.get("is_wall_sliding", false))
	var on_vine: bool = bool(cam_state.get("on_vine", false))
	var on_dynamic_platform: bool = bool(cam_state.get("on_dynamic_platform", false))
	var updraft_strength: float = float(cam_state.get("updraft_strength", 0.0))
	var emotional_pose: float = float(cam_state.get("emotional_intensity", 0.0))
	var face_world_pos: Vector3 = cam_state.get("face_world_pos", target_pos + Vector3(0.0, 0.56, 0.0))
	var is_respawning: bool = bool(cam_state.get("is_respawning", false))

	# 1. Emotional close-up weight (gradual zoom toward Lumi's face during resting/sitting/crying/necklace)
	var target_emotional := maxf(_manual_emotional_focus, emotional_pose)
	if _is_resting:
		target_emotional = maxf(target_emotional, 0.62)
	if absf(lumi_vel.x) > 0.45 or not on_floor or on_vine:
		target_emotional = 0.0
	var emo_rate := 0.85 if target_emotional > _emotional_weight else 3.4
	_emotional_weight = lerpf(_emotional_weight, target_emotional, minf(1.0, unscaled_dt * emo_rate))

	# 2. Dangerous jumping sequence evaluation (zoom out slightly to reveal upcoming platforms)
	var raw_danger := _evaluate_platforming_danger(
		target_pos,
		lumi_vel,
		on_floor,
		is_gliding,
		is_wall_sliding,
		on_vine,
		on_dynamic_platform,
		updraft_strength,
		unscaled_dt
	)
	if _emotional_weight > 0.25 or _is_resting or is_respawning:
		raw_danger = 0.0
	# Slow smooth rise, slightly slower calm return so zoom never oscillates between hops
	var danger_rate := 1.45 if raw_danger > _danger_weight else 0.72
	_danger_weight = lerpf(_danger_weight, raw_danger, minf(1.0, unscaled_dt * danger_rate))

	# 3. Non-blocking environmental reveal sequence envelope
	if _reveal_active:
		_reveal_elapsed += unscaled_dt
		var frac := clampf(_reveal_elapsed / _reveal_duration, 0.0, 1.0)
		var fade_in := smoothstep(0.0, 0.24, frac)
		var fade_out := 1.0 - smoothstep(0.68, 1.0, frac)
		# Gently taper reveal if Lumi walks far past the vista
		var dist_to_vista := absf(target_pos.x - _reveal_focus_pos.x)
		var prox := 1.0 - smoothstep(14.0, 32.0, dist_to_vista)
		_reveal_weight = fade_in * fade_out * _reveal_max_blend * prox * (1.0 - _emotional_weight)
		if frac >= 1.0:
			_reveal_active = false
			_reveal_weight = 0.0
	else:
		_reveal_weight = lerpf(_reveal_weight, 0.0, minf(1.0, unscaled_dt * 2.5))

	# 4. Predictive horizontal tracking (smoothly spring-damped facing + velocity lead)
	var speed_ratio := clampf(lumi_vel.x / 4.5, -1.0, 1.0)
	var danger_lead_boost := 1.0 + _danger_weight * 0.24
	var desired_look_x := (facing_x * 0.48 + speed_ratio * 0.72) * look_ahead_x * _region_look_mult * danger_lead_boost
	desired_look_x *= (1.0 - _emotional_weight)
	var look_st := look_ahead_smooth_time * (1.35 if signf(desired_look_x) != signf(_look_ahead_cur) else 1.0)
	var look_res := _spring_damper(_look_ahead_cur, desired_look_x, _look_ahead_vel, look_st, unscaled_dt)
	_look_ahead_cur = look_res.x
	_look_ahead_vel = look_res.y

	# 5. Vertical dead zone (prevents jitter on small hops, smoothly tracks climbs & falls)
	var dy := target_pos.y - _vertical_anchor_y
	if dy > vertical_deadzone_up:
		_vertical_anchor_y = target_pos.y - vertical_deadzone_up
	elif dy < -vertical_deadzone_down:
		_vertical_anchor_y = target_pos.y + vertical_deadzone_down
	elif on_floor and absf(lumi_vel.y) < 0.35:
		# Gently settle anchor onto new floor elevation when grounded so slopes stay framed naturally
		_grounded_settle_timer += unscaled_dt
		if _grounded_settle_timer > 0.22:
			_vertical_anchor_y = lerpf(_vertical_anchor_y, target_pos.y, minf(1.0, unscaled_dt * 3.2))
	else:
		_grounded_settle_timer = 0.0

	# Soft downward anticipation during fast falls so landing platforms stay visible
	var target_fall_look := 0.0
	if not on_floor and lumi_vel.y < -6.2:
		target_fall_look = -clampf((-lumi_vel.y - 6.2) / 9.0, 0.0, 1.0) * 1.65
	_vertical_fall_look = lerpf(_vertical_fall_look, target_fall_look, minf(1.0, unscaled_dt * 3.0))

	# 6. Compose dynamic gameplay vs emotional face framing vs environmental reveal
	var gameplay_x := target_pos.x + _look_ahead_cur
	var gameplay_y := _vertical_anchor_y + _region_y_offset + _vertical_fall_look

	# Blend smoothly toward Lumi's face during emotional moments
	var face_target_x := face_world_pos.x + facing_x * 0.14
	var face_target_y := face_world_pos.y + 0.14
	var desired_x := lerpf(gameplay_x, face_target_x, _emotional_weight)
	var desired_y := lerpf(gameplay_y, face_target_y, _emotional_weight)

	# Blend softly toward environmental reveal landmark while keeping Lumi readable in frame
	if _reveal_weight > 0.005:
		desired_x = lerpf(desired_x, _reveal_focus_pos.x, _reveal_weight)
		desired_y = lerpf(desired_y, _reveal_focus_pos.y, _reveal_weight * 0.75)

	# Apply subtle vertical cushion offsets (landing impact + gentle emotional recoil)
	desired_y += _landing_offset_y + _recoil_offset_y

	# Keep softly within active chapter world bounds
	desired_x = clampf(desired_x, world_min_x, world_max_x)
	desired_y = clampf(desired_y, world_min_y, world_max_y)

	# 7. Critically-damped spring integration for camera position
	var st_x := pos_smooth_time_x * lerpf(1.0, 1.85, _emotional_weight) * (1.28 if _reveal_weight > 0.05 else 1.0)
	var st_y := pos_smooth_time_y * lerpf(1.0, 1.85, _emotional_weight) * (1.28 if _reveal_weight > 0.05 else 1.0)
	var res_x := _spring_damper(global_position.x, desired_x, _vel_x, st_x, unscaled_dt)
	var res_y := _spring_damper(global_position.y, desired_y, _vel_y, st_y, unscaled_dt)
	global_position = Vector3(res_x.x, res_y.x, CAMERA_Z)
	_vel_x = res_x.y
	_vel_y = res_y.y

	# 8. Slow cinematic zoom (critically-damped spring)
	if _dodge_zoom_timer > 0.0:
		_dodge_zoom_timer = maxf(0.0, _dodge_zoom_timer - unscaled_dt)

	var gameplay_size := clampf(
		base_ortho_size + _region_ortho_offset + _danger_weight * danger_zoom_out_delta,
		11.2,
		max_gameplay_ortho_size
	)
	var target_size := gameplay_size
	if _reveal_weight > 0.005:
		target_size = lerpf(target_size, _reveal_ortho_size, _reveal_weight)
	if _emotional_weight > 0.005:
		var emo_goal := lerpf(rest_ortho_size, emotional_ortho_size, clampf((_emotional_weight - 0.55) / 0.45, 0.0, 1.0))
		target_size = lerpf(target_size, emo_goal, _emotional_weight)
	if _dodge_zoom_timer > 0.0:
		target_size = minf(target_size, dodge_ortho_size)

	var zoom_st := zoom_smooth_time
	if _dodge_zoom_timer > 0.0:
		zoom_st = 0.28
	elif _emotional_weight > 0.1:
		zoom_st = 1.35
	elif _reveal_weight > 0.05:
		zoom_st = 1.25
	var res_size := _spring_damper(size, target_size, _vel_size, zoom_st, unscaled_dt)
	size = clampf(res_size.x, 3.6, 23.0)
	_vel_size = res_size.y

	# 9. Depth-aware focus transitions synced with zoom, emotional state, and region
	var target_focus_boost := _region_dof_boost + _emotional_weight * 0.42 - _danger_weight * 0.14
	if _dodge_zoom_timer > 0.0:
		target_focus_boost = maxf(target_focus_boost, 0.28)
	_focus_depth_boost = lerpf(_focus_depth_boost, target_focus_boost, minf(1.0, unscaled_dt * 2.6))

	_sync_depth_and_bokeh(unscaled_dt, _is_resting or _emotional_weight > 0.45, _dodge_zoom_timer > 0.0, _focus_depth_boost)


func _evaluate_platforming_danger(
	lumi_pos: Vector3,
	lumi_vel: Vector3,
	on_floor: bool,
	is_gliding: bool,
	is_wall_sliding: bool,
	on_vine: bool,
	on_dynamic_platform: bool,
	updraft_strength: float,
	dt: float
) -> float:
	var score := 0.0

	if on_vine:
		score = maxf(score, 0.90)
	if is_gliding:
		score = maxf(score, 0.72)
	if is_wall_sliding:
		score = maxf(score, 0.58)
	if on_dynamic_platform:
		score = maxf(score, 0.68)
	if updraft_strength > 0.25:
		score = maxf(score, 0.62)

	# Throttled downward ground-clearance probe to detect open chasm jumps cleanly
	_danger_probe_timer -= dt
	if _danger_probe_timer <= 0.0:
		_danger_probe_timer = 0.14
		_over_chasm_cached = false
		if not on_floor:
			var w3d := get_world_3d()
			if w3d != null and w3d.direct_space_state != null:
				var probe_from := Vector3(lumi_pos.x, lumi_pos.y - 0.55, 0.0)
				var probe_to := Vector3(lumi_pos.x, lumi_pos.y - 6.2, 0.0)
				var q := PhysicsRayQueryParameters3D.create(probe_from, probe_to)
				if _target is CollisionObject3D:
					q.exclude = [(_target as CollisionObject3D).get_rid()]
				var hit: Dictionary = w3d.direct_space_state.intersect_ray(q)
				_over_chasm_cached = hit.is_empty()

	if _over_chasm_cached and not on_floor:
		score = maxf(score, 0.80)
	elif not on_floor and (absf(lumi_vel.x) > 3.2 and lumi_vel.y < -3.5):
		score = maxf(score, 0.48)

	# Known high-altitude chasm & thorn corridors across Chapter 01
	var lx := lumi_pos.x
	if lx >= 748.0 and lx <= 918.0:
		# Region 05 Hanging Root Valley chasms & swinging/collapsing/rotating gauntlets
		score = maxf(score, 0.52)
	elif lx >= 210.0 and lx <= 338.0 and lumi_pos.y > 7.5:
		# Region 02 elevated waterfall crossings
		score = maxf(score, 0.38)

	return clampf(score, 0.0, 1.0)


func _sync_depth_and_bokeh(dt: float, is_focus_intimate: bool, is_dodging: bool, focus_boost: float) -> void:
	if _depth_manager != null and _depth_manager.has_method("update_parallax"):
		_depth_manager.call("update_parallax", global_position, size, dt)
	if _bokeh_system != null and _bokeh_system.has_method("update_bokeh"):
		_bokeh_system.call("update_bokeh", global_position, size, dt, is_focus_intimate, is_dodging, focus_boost, 0.0)
