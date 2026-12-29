extends Node3D
## Region 04 ("The Shadow Forest") atmosphere & palette transition controller.
## Smoothly shifts WorldEnvironment, DirectionalLight3D, and ParallaxLayers into
## darker emerald and deep navy tones (#10182B, #090812, #171328) as Lumi enters
## Region 04, and drifts deep-indigo shadow spores & faint emerald fireflies.

@export var region_min_x: float = 555.0
@export var region_max_x: float = 740.0
@export var fade_margin: float = 24.0

# Baseline Chapter 01 palette
const BASE_BG := Color(0.015, 0.085, 0.11, 1.0)
const BASE_AMBIENT := Color(0.09, 0.30, 0.33, 1.0)
const BASE_AMBIENT_ENERGY := 0.40
const BASE_FOG := Color(0.055, 0.23, 0.26, 1.0)
const BASE_FOG_DENSITY := 0.64
const BASE_SUN_COLOR := Color(1.0, 0.89, 0.60, 1.0)
const BASE_SUN_ENERGY := 1.22

# Region 04 Shadow Forest palette (#090812, #10182B, #171328 + dark emerald)
const SHADOW_BG := Color(0.035, 0.031, 0.071, 1.0)        # #090812
const SHADOW_AMBIENT := Color(0.055, 0.118, 0.168, 1.0)   # Dark emerald + #10182B navy
const SHADOW_AMBIENT_ENERGY := 0.29
const SHADOW_FOG := Color(0.063, 0.094, 0.169, 1.0)       # #10182B
const SHADOW_FOG_DENSITY := 0.84
const SHADOW_SUN_COLOR := Color(0.48, 0.68, 0.84, 1.0)    # Moonlit indigo-emerald
const SHADOW_SUN_ENERGY := 0.56

var _lumi: Node3D
var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _depth_manager: Node3D
var _spore_emitter: GPUParticles3D
var _current_weight: float = 0.0
var _was_active: bool = false


func _ready() -> void:
	_build_shadow_spores()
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


func _build_shadow_spores() -> void:
	_spore_emitter = GPUParticles3D.new()
	_spore_emitter.name = "ShadowForestSpores"
	_spore_emitter.amount = 42
	_spore_emitter.lifetime = 6.8
	_spore_emitter.preprocess = 1.5
	_spore_emitter.emitting = false
	_spore_emitter.visibility_aabb = AABB(Vector3(-28, -16, -12), Vector3(56, 32, 24))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20.0, 10.0, 5.0)
	pm.direction = Vector3(-0.18, 0.45, 0.0)
	pm.spread = 65.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(-0.08, 0.06, 0.0)
	pm.tangential_accel_min = -0.45
	pm.tangential_accel_max = 0.45
	pm.scale_min = 0.16
	pm.scale_max = 0.34
	pm.color = Color(0.38, 0.66, 0.78, 0.66)
	_spore_emitter.process_material = pm

	var sm := QuadMesh.new()
	sm.size = Vector2(0.45, 0.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.72, 0.88, 0.66)
	mat.albedo_texture = load("res://assets/textures/vfx/soft_mote_radial.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	_spore_emitter.draw_pass_1 = sm
	add_child(_spore_emitter)


func _process(delta: float) -> void:
	if _lumi == null or not is_instance_valid(_lumi):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node3D:
			_lumi = players[0] as Node3D
	if _lumi == null:
		return

	var lx := _lumi.global_position.x
	var enter_t := smoothstep(region_min_x - fade_margin, region_min_x + fade_margin * 0.8, lx)
	var exit_t := 1.0 - smoothstep(region_max_x - fade_margin * 0.8, region_max_x + fade_margin, lx)
	var target_w := clampf(enter_t * exit_t, 0.0, 1.0)

	_current_weight = lerpf(_current_weight, target_w, minf(1.0, delta * 2.6))
	if _current_weight > 0.002 or _was_active:
		_apply_atmosphere(_current_weight)
		_was_active = _current_weight > 0.002

	if _spore_emitter != null:
		var active := _current_weight > 0.06
		_spore_emitter.emitting = active
		if active:
			_spore_emitter.global_position = Vector3(
				clampf(lx, region_min_x, region_max_x),
				_lumi.global_position.y + 1.6,
				0.2
			)


func _apply_atmosphere(w: float) -> void:
	var base_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "default")
	var reg_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "shadow_forest")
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

	if _depth_manager != null and _depth_manager.has_method("set_shadow_forest_weight"):
		_depth_manager.call("set_shadow_forest_weight", w)
