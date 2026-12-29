extends Node3D
## Region 06 ("The Crystal Reflection Cave") atmosphere & lighting controller.
## Blends pale violet lighting, turquoise water reflections, floating crystal dust,
## shimmering caustic reflection drift lights, and 12-layer parallax cave mood.

@export var region_min_x: float = 925.0
@export var region_max_x: float = 1105.0
@export var fade_margin: float = 20.0

# Baseline Chapter 01 palette
const BASE_BG := Color(0.015, 0.085, 0.11, 1.0)
const BASE_AMBIENT := Color(0.09, 0.30, 0.33, 1.0)
const BASE_AMBIENT_ENERGY := 0.40
const BASE_FOG := Color(0.055, 0.23, 0.26, 1.0)
const BASE_FOG_DENSITY := 0.64
const BASE_SUN_COLOR := Color(1.0, 0.89, 0.60, 1.0)
const BASE_SUN_ENERGY := 1.22

# Region 06 Crystal Reflection Cave palette (pale violet lighting + turquoise reflections)
const CAVE_BG := Color(0.045, 0.032, 0.098, 1.0)
const CAVE_AMBIENT := Color(0.28, 0.22, 0.44, 1.0)
const CAVE_AMBIENT_ENERGY := 0.46
const CAVE_FOG := Color(0.085, 0.095, 0.21, 1.0)
const CAVE_FOG_DENSITY := 0.74
const CAVE_SUN_COLOR := Color(0.78, 0.72, 1.0, 1.0)
const CAVE_SUN_ENERGY := 0.88

var _lumi: Node3D
var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _depth_manager: Node3D
var _dust_emitter: GPUParticles3D
var _shimmer_emitter: GPUParticles3D
var _reflection_lights: Array[Dictionary] = []
var _current_weight: float = 0.0
var _was_active: bool = false
var _time: float = 0.0


func _ready() -> void:
	_build_crystal_particles()
	_build_moving_reflections()
	call_deferred("_bind_scene_refs")


func _bind_scene_refs() -> void:
	if not is_inside_tree():
		return
	var root := get_tree().current_scene
	if root == null:
		return
	_world_env = root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_sun_light = root.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	_depth_manager = root.get_node_or_null("ParallaxLayers") as Node3D


func _build_crystal_particles() -> void:
	var soft_tex: Texture2D = load("res://assets/textures/vfx/soft_mote_radial.png")
	# 1. Floating pale-violet & pearl-white crystal dust motes
	_dust_emitter = GPUParticles3D.new()
	_dust_emitter.name = "FloatingCrystalDust"
	_dust_emitter.amount = 36
	_dust_emitter.lifetime = 7.2
	_dust_emitter.preprocess = 1.6
	_dust_emitter.emitting = false
	_dust_emitter.visibility_aabb = AABB(Vector3(-28, -18, -12), Vector3(56, 36, 24))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20.0, 12.0, 5.5)
	pm.direction = Vector3(0.10, 0.22, 0.0)
	pm.spread = 75.0
	pm.initial_velocity_min = 0.12
	pm.initial_velocity_max = 0.45
	pm.gravity = Vector3(0.0, 0.04, 0.0)
	pm.tangential_accel_min = -0.25
	pm.tangential_accel_max = 0.25
	pm.scale_min = 0.14
	pm.scale_max = 0.30
	pm.color = Color(0.84, 0.78, 1.0, 0.72)
	_dust_emitter.process_material = pm

	var sm := QuadMesh.new()
	sm.size = Vector2(0.45, 0.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.90, 0.86, 1.0, 0.72)
	mat.albedo_texture = soft_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	_dust_emitter.draw_pass_1 = sm
	add_child(_dust_emitter)

	# 2. Rising turquoise reflection shimmer motes
	_shimmer_emitter = GPUParticles3D.new()
	_shimmer_emitter.name = "TurquoiseReflectionMotes"
	_shimmer_emitter.amount = 24
	_shimmer_emitter.lifetime = 5.6
	_shimmer_emitter.preprocess = 1.2
	_shimmer_emitter.emitting = false
	_shimmer_emitter.visibility_aabb = AABB(Vector3(-24, -14, -10), Vector3(48, 28, 20))

	var pm2 := ParticleProcessMaterial.new()
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm2.emission_box_extents = Vector3(18.0, 6.0, 4.0)
	pm2.direction = Vector3(0.0, 1.0, 0.0)
	pm2.spread = 35.0
	pm2.initial_velocity_min = 0.16
	pm2.initial_velocity_max = 0.52
	pm2.gravity = Vector3(0.0, 0.08, 0.0)
	pm2.scale_min = 0.14
	pm2.scale_max = 0.32
	pm2.color = Color(0.46, 0.94, 0.96, 0.68)
	_shimmer_emitter.process_material = pm2

	var sm2 := QuadMesh.new()
	sm2.size = Vector2(0.45, 0.45)
	var mat2 := StandardMaterial3D.new()
	mat2.albedo_color = Color(0.46, 0.94, 0.96, 0.68)
	mat2.albedo_texture = soft_tex
	mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat2.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat2.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm2.material = mat2
	_shimmer_emitter.draw_pass_1 = sm2
	add_child(_shimmer_emitter)


func _build_moving_reflections() -> void:
	# Slowly moving turquoise & pale-violet reflection lights that follow the player
	# inside the cave, casting living water-caustic reflections across crystal surfaces.
	var configs := [
		{"color": Color(0.32, 0.92, 0.96), "base_energy": 1.15, "range": 14.0, "off": Vector3(-4.5, -2.5, 2.2), "amp": Vector2(2.4, 1.3), "spd": 0.55, "phase": 0.0},
		{"color": Color(0.76, 0.62, 1.0), "base_energy": 1.25, "range": 16.0, "off": Vector3(3.8, 3.6, 2.5), "amp": Vector2(2.8, 1.5), "spd": 0.42, "phase": 2.1},
		{"color": Color(0.42, 0.96, 0.92), "base_energy": 0.95, "range": 12.0, "off": Vector3(0.5, -3.2, -1.8), "amp": Vector2(3.2, 0.9), "spd": 0.68, "phase": 4.2},
	]
	for i in range(configs.size()):
		var cfg: Dictionary = configs[i]
		var lt := OmniLight3D.new()
		lt.name = "CaveReflectionLight_%d" % i
		lt.light_color = cfg["color"]
		lt.light_energy = 0.0
		lt.omni_range = float(cfg["range"])
		lt.omni_attenuation = 1.4
		lt.light_cull_mask = 1
		add_child(lt)
		_reflection_lights.append({
			"node": lt,
			"base_energy": float(cfg["base_energy"]),
			"off": cfg["off"],
			"amp": cfg["amp"],
			"spd": float(cfg["spd"]),
			"phase": float(cfg["phase"]),
		})


func _process(delta: float) -> void:
	_time += delta
	if _lumi == null or not is_instance_valid(_lumi):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node3D:
			_lumi = players[0] as Node3D
	if _lumi == null:
		return

	var lx := _lumi.global_position.x
	var enter_t := smoothstep(region_min_x - fade_margin, region_min_x + fade_margin * 0.75, lx)
	var exit_t := 1.0 - smoothstep(region_max_x - fade_margin * 0.75, region_max_x + fade_margin, lx)
	var target_w := clampf(enter_t * exit_t, 0.0, 1.0)

	_current_weight = lerpf(_current_weight, target_w, minf(1.0, delta * 2.8))
	if _current_weight > 0.002 or _was_active:
		_apply_atmosphere(_current_weight)
		_was_active = _current_weight > 0.002

	var active := _current_weight > 0.05
	var anchor_x := clampf(lx, region_min_x, region_max_x)
	var anchor_y := _lumi.global_position.y

	if _dust_emitter != null:
		_dust_emitter.emitting = active
		if active:
			_dust_emitter.global_position = Vector3(anchor_x, anchor_y + 1.8, 0.4)
	if _shimmer_emitter != null:
		_shimmer_emitter.emitting = active
		if active:
			_shimmer_emitter.global_position = Vector3(anchor_x, anchor_y - 2.2, 0.2)

	# Slowly drift the reflection caustic lights when inside the cave
	for entry in _reflection_lights:
		var lt: OmniLight3D = entry["node"]
		if not is_instance_valid(lt):
			continue
		if _current_weight <= 0.01:
			lt.light_energy = 0.0
			continue
		var spd: float = float(entry["spd"])
		var ph: float = float(entry["phase"])
		var off: Vector3 = entry["off"]
		var amp: Vector2 = entry["amp"]
		var pulse := 0.82 + 0.18 * sin(_time * (spd * 2.1) + ph)
		lt.light_energy = float(entry["base_energy"]) * _current_weight * pulse
		lt.global_position = Vector3(
			anchor_x + off.x + sin(_time * spd + ph) * amp.x,
			anchor_y + off.y + cos(_time * spd * 0.82 + ph) * amp.y,
			off.z
		)


func _apply_atmosphere(w: float) -> void:
	var base_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "default")
	var reg_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "crystal_cave")
	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		env.background_color = (base_cfg["bg_color"] as Color).lerp(reg_cfg["bg_color"], w)
		env.ambient_light_color = (base_cfg["ambient_color"] as Color).lerp(reg_cfg["ambient_color"], w)
		env.ambient_light_energy = lerpf(float(base_cfg["ambient_energy"]), float(reg_cfg["ambient_energy"]), w)
		env.fog_light_color = (base_cfg["fog_color"] as Color).lerp(reg_cfg["fog_color"], w)
		env.fog_density = lerpf(float(base_cfg["fog_density"]), float(reg_cfg["fog_density"]), w)

	if _sun_light != null:
		_sun_light.light_color = (base_cfg["sun_color"] as Color).lerp(reg_cfg["sun_color"], w)
		_sun_light.light_energy = lerpf(float(base_cfg["sun_energy"]), float(reg_cfg["sun_energy"]), w)

	if _depth_manager != null and _depth_manager.has_method("set_crystal_cave_weight"):
		_depth_manager.call("set_crystal_cave_weight", w)
