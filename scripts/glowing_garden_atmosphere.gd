extends Node3D
## Region 03 ("The Glowing Gardens") atmospheric flora & magical floating seeds enhancer.
## Populates transparent luminous glass flowers along garden ledges and drives a swirling
## cloud of glowing magical seeds that drift lazily through the turquoise mushroom canopy.

const FLOWER_MODEL_PATH := "res://assets/models/glowing_flower.glb"
const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"
const INTERACTIVE_FLOWER_SCRIPT := "res://scripts/interactive_flower.gd"

@export var region_min_x: float = 365.0
@export var region_max_x: float = 555.0

var _seed_emitter: GPUParticles3D
var _lumi: Node3D


func _ready() -> void:
	_build_floating_seeds()
	call_deferred("_populate_transparent_flowers")


func _build_floating_seeds() -> void:
	_seed_emitter = GPUParticles3D.new()
	_seed_emitter.name = "MagicalFloatingSeeds"
	_seed_emitter.amount = int(EnvironmentConfig.PARTICLE_DENSITY["region_seed_amount"])
	_seed_emitter.lifetime = 7.5
	_seed_emitter.preprocess = 2.0
	_seed_emitter.visibility_aabb = AABB(Vector3(-28, -16, -12), Vector3(56, 32, 24))

	var seed_col := EnvironmentConfig.CH1_SOFT_TURQUOISE.lerp(EnvironmentConfig.CH1_WARM_CHAMPAGNE, 0.35)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(19.0, 9.5, 4.5)
	pm.direction = Vector3(0.22, 0.85, 0.0)
	pm.spread = 48.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.85
	pm.gravity = Vector3(0.14, 0.18, 0.0)
	pm.tangential_accel_min = -0.65
	pm.tangential_accel_max = 0.65
	pm.damping_min = 0.15
	pm.damping_max = 0.45
	pm.scale_min = 0.18
	pm.scale_max = 0.38
	pm.color = Color(seed_col.r, seed_col.g, seed_col.b, 0.72)
	_seed_emitter.process_material = pm

	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.45, 0.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(seed_col.r, seed_col.g, seed_col.b, 0.72)
	mat.albedo_texture = load("res://assets/textures/vfx/soft_mote_radial.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	_seed_emitter.draw_pass_1 = mesh
	add_child(_seed_emitter)


func _populate_transparent_flowers() -> void:
	if not is_inside_tree():
		return
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var world_geo := scene_root.get_node_or_null("WorldGeometry")
	if world_geo == null or not ResourceLoader.exists(FLOWER_MODEL_PATH):
		return

	var flower_scene: PackedScene = load(FLOWER_MODEL_PATH)
	var glass_sh: Shader = load(GLASS_SHADER_PATH) if ResourceLoader.exists(GLASS_SHADER_PATH) else null
	var fl_script: Script = load(INTERACTIVE_FLOWER_SCRIPT) if ResourceLoader.exists(INTERACTIVE_FLOWER_SCRIPT) else null
	if flower_scene == null:
		return

	var palette: Array[Color] = [
		Color(0.36, 0.96, 1.0),
		Color(0.40, 1.0, 0.80),
		Color(0.78, 0.96, 1.0),
		Color(0.92, 0.96, 0.62),
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 3032026

	var mats: Array[Material] = []
	for col in palette:
		if glass_sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = glass_sh
			sm.set_shader_parameter("body_tint", col.lerp(Color.WHITE, 0.25))
			sm.set_shader_parameter("transmission_color", col)
			sm.set_shader_parameter("refraction_strength", 0.024)
			sm.set_shader_parameter("fresnel_strength", 1.05)
			sm.set_shader_parameter("iridescence_strength", 0.72)
			sm.set_shader_parameter("core_glow_energy", 0.95)
			sm.set_shader_parameter("base_alpha", 0.68)
			mats.append(sm)
		else:
			var bm := StandardMaterial3D.new()
			bm.albedo_color = Color(col.r, col.g, col.b, 0.72)
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.emission_enabled = true
			bm.emission = col
			bm.emission_energy_multiplier = 1.15
			mats.append(bm)

	var container := Node3D.new()
	container.name = "TransparentGardenFlowers"
	add_child(container)

	for child in world_geo.get_children():
		if not (child is Node3D):
			continue
		var n3 := child as Node3D
		if not n3.name.begins_with("MossPlat"):
			continue
		var wx := n3.global_position.x
		if wx < region_min_x or wx > region_max_x:
			continue
		var half_w := 1.65 * absf(n3.scale.x)
		var count := rng.randi_range(2, 4)
		for i in range(count):
			var fl := flower_scene.instantiate() as Node3D
			if fl == null:
				continue
			var ox := rng.randf_range(-half_w * 0.82, half_w * 0.82)
			var oz := rng.randf_range(-0.85, -0.25) if (i % 2 == 0) else rng.randf_range(0.35, 0.75)
			fl.position = Vector3(wx + ox, n3.global_position.y + 0.02, oz)
			fl.rotation.y = rng.randf_range(0.0, TAU)
			var sc := rng.randf_range(0.85, 1.45)
			fl.scale = Vector3.ONE * sc
			var chosen_mat: Material = mats[rng.randi() % mats.size()]
			_apply_mat_recursive(fl, chosen_mat)
			if fl_script != null:
				fl.set_script(fl_script)
			container.add_child(fl)


func _apply_mat_recursive(node: Node, mat: Material) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = mat
		_apply_mat_recursive(child, mat)


func _process(_delta: float) -> void:
	if _seed_emitter == null:
		return
	if _lumi == null or not is_instance_valid(_lumi):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node3D:
			_lumi = players[0] as Node3D
	if _lumi == null:
		return

	var lx := _lumi.global_position.x
	var in_garden := lx >= (region_min_x - 16.0) and lx <= (region_max_x + 16.0)
	_seed_emitter.emitting = in_garden
	if in_garden:
		_seed_emitter.global_position = Vector3(
			clampf(lx, region_min_x, region_max_x),
			_lumi.global_position.y + 1.8,
			0.4
		)
