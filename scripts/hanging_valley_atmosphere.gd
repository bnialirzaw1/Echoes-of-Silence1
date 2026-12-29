extends Node3D
## Region 05 ("The Hanging Root Valley") atmosphere & lighting controller.
## Reconstructs the suspended-platform reference mood: dark green atmospheric fog,
## volumetric yellow-green sunlight, luminous cyan side-wall illumination, and
## drifting chartreuse-gold & cyan pollen motes across the vertical chambers.

@export var region_min_x: float = 740.0
@export var region_max_x: float = 925.0
@export var fade_margin: float = 20.0

# Baseline Chapter 01 palette
const BASE_BG := Color(0.015, 0.085, 0.11, 1.0)
const BASE_AMBIENT := Color(0.09, 0.30, 0.33, 1.0)
const BASE_AMBIENT_ENERGY := 0.40
const BASE_FOG := Color(0.055, 0.23, 0.26, 1.0)
const BASE_FOG_DENSITY := 0.64
const BASE_SUN_COLOR := Color(1.0, 0.89, 0.60, 1.0)
const BASE_SUN_ENERGY := 1.22

# Region 05 Hanging Root Valley palette (dark green fog + volumetric yellow-green sunlight)
const VALLEY_BG := Color(0.018, 0.095, 0.082, 1.0)         # Deep mossy emerald-cyan cavern
const VALLEY_AMBIENT := Color(0.085, 0.30, 0.24, 1.0)      # Dark forest green ambient
const VALLEY_AMBIENT_ENERGY := 0.38
const VALLEY_FOG := Color(0.036, 0.175, 0.135, 1.0)        # Dark green atmospheric fog
const VALLEY_FOG_DENSITY := 0.80
const VALLEY_SUN_COLOR := Color(0.84, 0.96, 0.46, 1.0)     # Volumetric yellow-green sunlight
const VALLEY_SUN_ENERGY := 0.98

var _lumi: Node3D
var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _depth_manager: Node3D
var _pollen_emitter: GPUParticles3D
var _current_weight: float = 0.0
var _was_active: bool = false


func _ready() -> void:
	_build_valley_particles()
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


func _build_valley_particles() -> void:
	_pollen_emitter = GPUParticles3D.new()
	_pollen_emitter.name = "ValleySunPollen"
	_pollen_emitter.amount = 42
	_pollen_emitter.lifetime = 6.5
	_pollen_emitter.preprocess = 1.5
	_pollen_emitter.emitting = false
	_pollen_emitter.visibility_aabb = AABB(Vector3(-28, -18, -12), Vector3(56, 36, 24))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20.0, 12.0, 5.0)
	pm.direction = Vector3(-0.22, -0.35, 0.0)
	pm.spread = 58.0
	pm.initial_velocity_min = 0.16
	pm.initial_velocity_max = 0.62
	pm.gravity = Vector3(0.05, 0.06, 0.0)
	pm.tangential_accel_min = -0.38
	pm.tangential_accel_max = 0.38
	pm.scale_min = 0.16
	pm.scale_max = 0.36
	pm.color = Color(0.76, 0.98, 0.56, 0.70)
	_pollen_emitter.process_material = pm

	var sm := QuadMesh.new()
	sm.size = Vector2(0.45, 0.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 1.0, 0.62, 0.70)
	mat.albedo_texture = load("res://assets/textures/vfx/soft_mote_radial.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	_pollen_emitter.draw_pass_1 = sm
	add_child(_pollen_emitter)


func _process(delta: float) -> void:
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

	if _pollen_emitter != null:
		var active := _current_weight > 0.06
		_pollen_emitter.emitting = active
		if active:
			_pollen_emitter.global_position = Vector3(
				clampf(lx, region_min_x, region_max_x),
				_lumi.global_position.y + 2.0,
				0.3
			)


func _apply_atmosphere(w: float) -> void:
	var base_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "default")
	var reg_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "hanging_valley")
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

	if _depth_manager != null and _depth_manager.has_method("set_hanging_valley_weight"):
		_depth_manager.call("set_hanging_valley_weight", w)
