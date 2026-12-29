extends Node
## Shared coherent forest wind field, procedural noise, traveling canopy wind waves,
## pendulum secondary-motion integrator, and live Lumi environmental telemetry (Section 04 & 12).
## Drives tree branches, foliage, ferns, grass, hanging moss strands, vines, mist,
## dappled moving canopy shadows, and living forest particles with zero synchronized loops.

var sim_time: float = 0.0
var wind_direction: Vector2 = Vector2(0.96, 0.14)
var wind_strength: float = 0.65
var gust_envelope: float = 0.35
var wave_speed: float = 2.15
var spatial_freq: float = 0.14

# Occasional gentle traveling wind waves sweeping naturally through the forest canopy
var gust_wave_strength: float = 0.12
var gust_wave_phase: float = 0.0
var gust_wave_speed: float = 0.52
var gust_spatial_freq: float = 0.068
var _gust_timer: float = 2.4
var _gust_cooldown: float = 5.2
var _gust_duration: float = 4.6
var _gust_peak: float = 0.85
var _gust_active: bool = false
var _rng := RandomNumberGenerator.new()

# Live Lumi state updated by Chapter01Controller / LivingForestSimulation
var lumi_pos: Vector3 = Vector3(-999.0, 0.0, 0.0)
var lumi_vel: Vector3 = Vector3.ZERO
var lumi_light_intensity: float = 0.45
var lumi_active: bool = false

# Section 06: Layer 5 Environmental Golden Halo Light Response telemetry
var gold_halo_pos: Vector4 = Vector4(0.0, -999.0, 0.0, 12.0)
var gold_halo_energy: float = 0.0
var _target_gold_pos: Vector4 = Vector4(0.0, -999.0, 0.0, 12.0)
var _target_gold_energy: float = 0.0
var _halo_scan_accum: float = 0.0


func _ready() -> void:
	_rng.seed = 4042026
	_push_global_shader_params()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	sim_time += dt

	# Non-periodic coherent procedural noise envelope for natural forest breathing
	var n_slow := fbm1d(sim_time * 0.16 + 3.1)
	var n_med := value_noise1d(sim_time * 0.58 + 11.7)
	var n_micro := value_noise1d(sim_time * 1.85 + 27.3)

	# Occasional gentle traveling wind waves (irregular intervals so motion never loops)
	_update_gust_wave(dt)

	gust_envelope = clampf(n_slow * 0.52 + n_med * 0.32 + n_micro * 0.16 + gust_wave_strength * 0.36, 0.12, 1.18)
	wind_strength = 0.32 + gust_envelope * 0.78

	# Gentle non-periodic directional undulation (predominantly left-to-right forest breeze)
	var dir_x := 0.86 + (value_noise1d(sim_time * 0.21 + 5.4) - 0.5) * 0.32
	var dir_y := 0.08 + (value_noise1d(sim_time * 0.39 + 19.2) - 0.5) * 0.28 + gust_wave_strength * 0.08
	wind_direction = Vector2(dir_x, dir_y).normalized()

	gust_wave_phase += dt * (gust_wave_speed + gust_wave_strength * 0.38)
	_update_nearest_golden_halo(dt)
	_push_global_shader_params()


func _update_nearest_golden_halo(dt: float) -> void:
	_halo_scan_accum += dt
	if _halo_scan_accum >= 0.08:
		_halo_scan_accum = 0.0
		var ref_pos := lumi_pos
		if not lumi_active:
			var vp := get_viewport()
			var cam := vp.get_camera_3d() if vp != null else null
			if cam != null:
				ref_pos = Vector3(cam.global_position.x, cam.global_position.y, 0.0)
			else:
				ref_pos = Vector3.ZERO

		var best_score := 0.0
		var best_pos := Vector4(0.0, -999.0, 0.0, 12.0)
		var best_energy := 0.0
		var halos := get_tree().get_nodes_in_group("golden_halos")
		for h in halos:
			if not (h is Node3D) or not is_instance_valid(h):
				continue
			var n3 := h as Node3D
			if not n3.is_inside_tree() or not n3.is_visible_in_tree():
				continue
			var h_energy := 1.0
			var h_rad := 12.0
			if n3.has_method("get_effective_env_energy"):
				h_energy = float(n3.call("get_effective_env_energy"))
			if n3.has_method("get_effective_env_radius"):
				h_rad = float(n3.call("get_effective_env_radius"))
			if h_energy <= 0.02:
				continue
			var wp := n3.global_position
			var dist := wp.distance_to(ref_pos)
			var influence := h_energy / (1.0 + (dist * dist) / maxf(h_rad * h_rad * 0.55, 4.0))
			if influence > best_score:
				best_score = influence
				best_pos = Vector4(wp.x, wp.y, wp.z, h_rad)
				best_energy = clampf(h_energy, 0.0, 1.5)
		_target_gold_pos = best_pos
		_target_gold_energy = best_energy

	var blend := minf(1.0, dt * 6.5)
	if gold_halo_energy < 0.01 and _target_gold_energy > 0.01:
		gold_halo_pos = _target_gold_pos
	else:
		gold_halo_pos = gold_halo_pos.lerp(_target_gold_pos, blend)
	gold_halo_energy = lerpf(gold_halo_energy, _target_gold_energy, blend)


func _update_gust_wave(dt: float) -> void:
	_gust_timer += dt
	if _gust_active:
		var t := clampf(_gust_timer / maxf(_gust_duration, 0.1), 0.0, 1.0)
		# Smooth raised bell envelope: gentle rise, natural swell, lingering fade
		var bell := sin(t * PI)
		bell = bell * bell * (0.65 + 0.35 * sin(t * PI))
		gust_wave_strength = lerpf(0.08, _gust_peak, bell)
		if t >= 1.0:
			_gust_active = false
			_gust_timer = 0.0
			_gust_cooldown = _rng.randf_range(4.5, 9.5)
	else:
		gust_wave_strength = move_toward(gust_wave_strength, 0.08 + value_noise1d(sim_time * 0.31) * 0.08, dt * 0.25)
		if _gust_timer >= _gust_cooldown:
			_gust_active = true
			_gust_timer = 0.0
			_gust_duration = _rng.randf_range(3.8, 6.4)
			_gust_peak = _rng.randf_range(0.68, 1.05)


func _push_global_shader_params() -> void:
	RenderingServer.global_shader_parameter_set("fw_sim_time", sim_time)
	RenderingServer.global_shader_parameter_set("fw_wind_dir", wind_direction)
	RenderingServer.global_shader_parameter_set("fw_wind_strength", wind_strength)
	RenderingServer.global_shader_parameter_set("fw_gust_strength", gust_wave_strength)
	RenderingServer.global_shader_parameter_set("fw_gust_phase", gust_wave_phase)
	RenderingServer.global_shader_parameter_set("fw_gold_halo_pos", gold_halo_pos)
	RenderingServer.global_shader_parameter_set("fw_gold_halo_energy", gold_halo_energy)


## Coherent 1D value noise in [0, 1]
func hash11(p: float) -> float:
	var s := sin(p * 127.1 + 311.7) * 43758.5453123
	return s - floorf(s)


func value_noise1d(x: float) -> float:
	var i := floorf(x)
	var f := x - i
	var u := f * f * (3.0 - 2.0 * f)
	return lerpf(hash11(i), hash11(i + 1.0), u)


func fbm1d(x: float) -> float:
	return value_noise1d(x) * 0.62 + value_noise1d(x * 2.13 + 13.7) * 0.28 + value_noise1d(x * 4.31 + 29.1) * 0.10


## Coherent 2D value noise in [0, 1]
func hash21(px: float, py: float) -> float:
	var s := sin(px * 127.1 + py * 311.7) * 43758.5453123
	return s - floorf(s)


func value_noise2d(px: float, py: float) -> float:
	var ix := floorf(px)
	var iy := floorf(py)
	var fx := px - ix
	var fy := py - iy
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uy := fy * fy * (3.0 - 2.0 * fy)
	var a := hash21(ix, iy)
	var b := hash21(ix + 1.0, iy)
	var c := hash21(ix, iy + 1.0)
	var d := hash21(ix + 1.0, iy + 1.0)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)


func sample_gust_wave(world_pos: Vector3) -> float:
	var wave_arg := gust_wave_phase - world_pos.x * gust_spatial_freq - world_pos.z * 0.025
	var crest := 0.5 + 0.5 * sin(wave_arg)
	return crest * crest * crest * gust_wave_strength


func sample_wind_1d(world_pos: Vector3, phase_delay: float = 0.0, stiffness: float = 1.0, bend_strength: float = 1.0) -> float:
	var nx := world_pos.x * spatial_freq + phase_delay * 0.73 - sim_time * 0.52
	var ny := world_pos.y * 0.085 + world_pos.z * 0.19 + phase_delay * 0.31
	var coherent_base := (value_noise2d(nx, ny) - 0.5) * 2.0
	var coherent_detail := (value_noise2d(nx * 2.35 + 7.1, ny * 2.1 - sim_time * 0.35) - 0.5) * 0.72
	var gust_push := sample_gust_wave(world_pos) * 1.15
	var steady_push := 0.28 * wind_strength + gust_push * 0.45
	var combined := steady_push + (coherent_base * 0.68 + coherent_detail * 0.32) * (wind_strength + gust_push * 0.65)
	return combined * (bend_strength / maxf(stiffness, 0.15))


func sample_wind(world_pos: Vector3, phase_delay: float = 0.0, stiffness: float = 1.0, bend_strength: float = 1.0) -> Vector3:
	var mag := sample_wind_1d(world_pos, phase_delay, stiffness, bend_strength)
	var lift_noise := (value_noise2d(world_pos.x * 0.11 - sim_time * 0.42 + phase_delay, world_pos.z * 0.25 + 4.3) - 0.5) * 2.0
	var lift := lift_noise * 0.24 * wind_strength * (bend_strength / maxf(stiffness, 0.15))
	var z_noise := (value_noise2d(world_pos.x * 0.09 - sim_time * 0.33, phase_delay + 9.2) - 0.5) * 2.0
	return Vector3(
		wind_direction.x * mag,
		wind_direction.y * mag + lift,
		z_noise * 0.22 * mag
	)


## Damped gravity + wind pendulum integrator for hanging vines & tendrils.
## Returns Vector2(new_angle, new_angular_velocity).
func step_pendulum_sway(
	angle: float,
	ang_vel: float,
	world_pos: Vector3,
	delta: float,
	phase_delay: float = 0.0,
	stiffness: float = 1.0,
	length_factor: float = 1.0,
	bend_scale: float = 0.10
) -> Vector2:
	var dt := minf(delta, 0.05)
	var wind_force := sample_wind_1d(world_pos, phase_delay, stiffness, 1.0)
	var target_eq := clampf(wind_force * bend_scale, -0.45, 0.45)
	# Gravity restoring frequency inversely proportional to hanging length
	var omega_sq := clampf(5.2 / maxf(length_factor, 0.45), 1.8, 12.0)
	var damping := 2.15 + 0.55 * stiffness
	var acc := -omega_sq * sin(angle - target_eq) - damping * ang_vel
	ang_vel += acc * dt
	angle = clampf(angle + ang_vel * dt, -0.52, 0.52)
	return Vector2(angle, ang_vel)


func get_wind_vector() -> Vector3:
	return Vector3(wind_direction.x * wind_strength, wind_direction.y * wind_strength, 0.0)


func get_gust_factor() -> float:
	return gust_envelope


func update_lumi_state(pos: Vector3, vel: Vector3, light_intensity: float) -> void:
	lumi_pos = pos
	lumi_vel = vel
	lumi_light_intensity = light_intensity
	lumi_active = true


func clear_lumi_state() -> void:
	lumi_active = false
	lumi_pos = Vector3(-999.0, 0.0, 0.0)
	lumi_vel = Vector3.ZERO
	lumi_light_intensity = 0.0
