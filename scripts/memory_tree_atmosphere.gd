extends Node3D
## Region 07 ("The Memory Tree") atmosphere & lighting controller.
## Blends warm golden-amber sunlight and deep emerald-cyan canopy shadows,
## drifting golden memory motes, and falling golden leaves.

@export var region_min_x: float = 1105.0
@export var region_max_x: float = 1280.0
@export var fade_margin: float = 20.0

# Baseline Chapter 01 palette
const BASE_BG := Color(0.015, 0.085, 0.11, 1.0)
const BASE_AMBIENT := Color(0.09, 0.30, 0.33, 1.0)
const BASE_AMBIENT_ENERGY := 0.40
const BASE_FOG := Color(0.055, 0.23, 0.26, 1.0)
const BASE_FOG_DENSITY := 0.64
const BASE_SUN_COLOR := Color(1.0, 0.89, 0.60, 1.0)
const BASE_SUN_ENERGY := 1.22

# Region 07 Memory Tree palette (golden twilight sanctuary + emerald/cyan depth)
const TREE_BG := Color(0.045, 0.072, 0.088, 1.0)
const TREE_AMBIENT := Color(0.28, 0.34, 0.26, 1.0)
const TREE_AMBIENT_ENERGY := 0.48
const TREE_FOG := Color(0.14, 0.24, 0.22, 1.0)
const TREE_FOG_DENSITY := 0.60
const TREE_SUN_COLOR := Color(1.0, 0.87, 0.56, 1.0)
const TREE_SUN_ENERGY := 1.05

var _lumi: Node3D
var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _depth_manager: Node3D
var _mote_emitter: GPUParticles3D
var _leaf_emitter: GPUParticles3D
var _cinematic_leaf_burst: GPUParticles3D
var _current_weight: float = 0.0
var _was_active: bool = false
var _shower_boost: float = 0.0


func _ready() -> void:
	add_to_group("memory_tree_atmosphere")
	_build_particles()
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


func _build_particles() -> void:
	# 1. Floating warm golden & cyan memory motes drifting through the boughs
	_mote_emitter = GPUParticles3D.new()
	_mote_emitter.name = "MemoryTreeMotes"
	_mote_emitter.amount = 36
	_mote_emitter.lifetime = 6.8
	_mote_emitter.preprocess = 1.5
	_mote_emitter.emitting = false
	_mote_emitter.visibility_aabb = AABB(Vector3(-32, -20, -14), Vector3(64, 40, 28))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24.0, 14.0, 6.0)
	pm.direction = Vector3(0.08, 0.35, 0.0)
	pm.spread = 80.0
	pm.initial_velocity_min = 0.14
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0.0, 0.06, 0.0)
	pm.tangential_accel_min = -0.35
	pm.tangential_accel_max = 0.35
	pm.scale_min = 0.14
	pm.scale_max = 0.32
	pm.color = Color(1.0, 0.90, 0.54, 0.78)
	_mote_emitter.process_material = pm

	var sm := QuadMesh.new()
	sm.size = Vector2(0.45, 0.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.94, 0.70, 0.76)
	mat.albedo_texture = load("res://assets/textures/vfx/soft_mote_radial.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	_mote_emitter.draw_pass_1 = sm
	add_child(_mote_emitter)

	# 2. Gentle falling golden leaves fluttering down through the canopy (textured hero leaf, never rectangular)
	_leaf_emitter = GPUParticles3D.new()
	_leaf_emitter.name = "FallingGoldenLeaves"
	_leaf_emitter.amount = 28
	_leaf_emitter.lifetime = 8.2
	_leaf_emitter.preprocess = 2.0
	_leaf_emitter.emitting = false
	_leaf_emitter.visibility_aabb = AABB(Vector3(-34, -24, -12), Vector3(68, 48, 24))

	var lpm := ParticleProcessMaterial.new()
	lpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	lpm.emission_box_extents = Vector3(26.0, 4.0, 5.5)
	lpm.direction = Vector3(-0.35, -1.0, 0.0)
	lpm.spread = 32.0
	lpm.initial_velocity_min = 0.65
	lpm.initial_velocity_max = 1.45
	lpm.gravity = Vector3(0.22, -0.42, 0.0)
	lpm.angular_velocity_min = -2.2
	lpm.angular_velocity_max = 2.2
	lpm.tangential_accel_min = -0.65
	lpm.tangential_accel_max = 0.65
	lpm.scale_min = 0.22
	lpm.scale_max = 0.40
	lpm.color = Color(1.0, 0.84, 0.36, 0.92)
	_leaf_emitter.process_material = lpm

	var leaf_mesh := QuadMesh.new()
	leaf_mesh.size = Vector2(0.52, 0.58)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.86, 0.40, 0.92)
	lmat.albedo_texture = load("res://assets/textures/leaf_single_hero.png")
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	lmat.alpha_scissor_threshold = 0.42
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.78, 0.28)
	lmat.emission_energy_multiplier = 0.85
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf_mesh.material = lmat
	_leaf_emitter.draw_pass_1 = leaf_mesh
	add_child(_leaf_emitter)

	# 3. Cinematic golden leaf cascade burst when the Central Chamber opens
	_cinematic_leaf_burst = GPUParticles3D.new()
	_cinematic_leaf_burst.name = "CinematicLeafShower"
	_cinematic_leaf_burst.amount = 140
	_cinematic_leaf_burst.lifetime = 6.5
	_cinematic_leaf_burst.one_shot = true
	_cinematic_leaf_burst.explosiveness = 0.22
	_cinematic_leaf_burst.emitting = false
	_cinematic_leaf_burst.visibility_aabb = AABB(Vector3(-40, -30, -14), Vector3(80, 60, 28))

	var cpm := ParticleProcessMaterial.new()
	cpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	cpm.emission_box_extents = Vector3(28.0, 6.0, 6.0)
	cpm.direction = Vector3(0.0, -1.0, 0.0)
	cpm.spread = 48.0
	cpm.initial_velocity_min = 1.2
	cpm.initial_velocity_max = 2.8
	cpm.gravity = Vector3(0.30, -0.65, 0.0)
	cpm.angular_velocity_min = -3.4
	cpm.angular_velocity_max = 3.4
	cpm.tangential_accel_min = -1.1
	cpm.tangential_accel_max = 1.1
	cpm.scale_min = 0.20
	cpm.scale_max = 0.42
	cpm.color = Color(1.0, 0.88, 0.44, 0.96)
	_cinematic_leaf_burst.process_material = cpm
	_cinematic_leaf_burst.draw_pass_1 = leaf_mesh
	add_child(_cinematic_leaf_burst)


func trigger_golden_leaf_shower(center_pos: Vector3) -> void:
	_shower_boost = 1.0
	if _cinematic_leaf_burst != null:
		_cinematic_leaf_burst.global_position = Vector3(center_pos.x, center_pos.y + 18.0, 0.6)
		_cinematic_leaf_burst.restart()
		_cinematic_leaf_burst.emitting = true


func _process(delta: float) -> void:
	if _shower_boost > 0.0:
		_shower_boost = maxf(0.0, _shower_boost - delta * 0.14)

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

	if _mote_emitter != null:
		_mote_emitter.emitting = active
		if active:
			_mote_emitter.global_position = Vector3(anchor_x, anchor_y + 3.0, 0.4)
	if _leaf_emitter != null:
		_leaf_emitter.emitting = active
		if active:
			_leaf_emitter.global_position = Vector3(anchor_x, anchor_y + 13.5, 0.8)


func _apply_atmosphere(w: float) -> void:
	var golden_boost := _shower_boost * 0.22
	var base_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "default")
	var reg_cfg: Dictionary = EnvironmentConfig.get_lighting_config(1, "memory_tree")
	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		env.background_color = (base_cfg["bg_color"] as Color).lerp(reg_cfg["bg_color"], w)
		env.ambient_light_color = (base_cfg["ambient_color"] as Color).lerp(reg_cfg["ambient_color"], w)
		env.ambient_light_energy = lerpf(float(base_cfg["ambient_energy"]), float(reg_cfg["ambient_energy"]) + golden_boost, w)
		env.fog_light_color = (base_cfg["fog_color"] as Color).lerp(reg_cfg["fog_color"], w)
		env.fog_density = lerpf(float(base_cfg["fog_density"]), float(reg_cfg["fog_density"]), w)

	if _sun_light != null:
		_sun_light.light_color = (base_cfg["sun_color"] as Color).lerp(reg_cfg["sun_color"], w)
		_sun_light.light_energy = lerpf(float(base_cfg["sun_energy"]), float(reg_cfg["sun_energy"]) + golden_boost, w)

	if _depth_manager != null and _depth_manager.has_method("set_memory_tree_weight"):
		_depth_manager.call("set_memory_tree_weight", w)
