extends Node3D
## Suspended or floor-mounted translucent crystal formation using the glass-like
## optical refraction & iridescent Fresnel shader (glass_droplet_crystal.gdshader).

const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var hanging: bool = false
@export var crystal_tint: Color = Color(0.76, 0.64, 1.0)
@export var transmission_tint: Color = Color(0.32, 0.92, 0.96)
@export var cluster_scale: float = 1.0
@export var shard_count: int = 5
@export var emit_light: bool = false
@export var light_energy: float = 1.15
@export var light_range: float = 10.5

static var _cached_glass_shader: Shader = null

var _visual_root: Node3D
var _light: OmniLight3D
var _time: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	if _cached_glass_shader == null and ResourceLoader.exists(GLASS_SHADER_PATH):
		_cached_glass_shader = load(GLASS_SHADER_PATH)
	_phase = fmod(absf(global_position.x * 0.37 + global_position.y * 0.53), TAU)
	_build_cluster()


func _build_cluster() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "CrystalCluster"
	if hanging:
		_visual_root.rotation.z = PI
	add_child(_visual_root)

	var mat := ShaderMaterial.new()
	if _cached_glass_shader != null:
		mat.shader = _cached_glass_shader
		mat.set_shader_parameter("body_tint", crystal_tint)
		mat.set_shader_parameter("transmission_color", transmission_tint)
		mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.58))
		mat.set_shader_parameter("refraction_strength", 0.036)
		mat.set_shader_parameter("fresnel_power", 2.3)
		mat.set_shader_parameter("fresnel_strength", 1.15)
		mat.set_shader_parameter("iridescence_strength", 0.72)
		mat.set_shader_parameter("core_glow_energy", 0.88)
		mat.set_shader_parameter("base_alpha", 0.82)
		mat.set_shader_parameter("roughness_val", 0.04)
		mat.set_shader_parameter("pulse_speed", 1.15)
		mat.set_shader_parameter("gold_fresnel_mix", 0.48)
		mat.set_shader_parameter("sunbeam_sparkle_strength", 0.42)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 53.0 + global_position.y * 29.0 + global_position.z * 17.0)) + 91

	var count := clampi(shard_count, 3, 7)
	for i in range(count):
		var is_main := (i == 0)
		var h := (rng.randf_range(2.6, 3.6) if is_main else rng.randf_range(1.1, 2.3)) * cluster_scale
		var r := (rng.randf_range(0.32, 0.46) if is_main else rng.randf_range(0.16, 0.30)) * cluster_scale

		var shard_pivot := Node3D.new()
		if not is_main:
			var ang := (float(i - 1) / float(maxi(count - 1, 1))) * TAU + rng.randf_range(-0.35, 0.35)
			var spread := rng.randf_range(0.22, 0.55) * cluster_scale
			shard_pivot.position = Vector3(cos(ang) * spread, rng.randf_range(-0.12, 0.06), sin(ang) * spread * 0.65)
			shard_pivot.rotation_degrees = Vector3(
				rng.randf_range(-20.0, 20.0),
				rng.randf_range(0.0, 360.0),
				rng.randf_range(-28.0, 28.0)
			)
		else:
			shard_pivot.rotation_degrees = Vector3(
				rng.randf_range(-6.0, 6.0),
				rng.randf_range(0.0, 360.0),
				rng.randf_range(-8.0, 8.0)
			)
		_visual_root.add_child(shard_pivot)

		# Hexagonal crystal shaft
		var shaft := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = r * 0.72
		cyl.bottom_radius = r
		cyl.height = h * 0.74
		cyl.radial_segments = 6
		shaft.mesh = cyl
		shaft.position = Vector3(0.0, h * 0.37, 0.0)
		shaft.material_override = mat
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard_pivot.add_child(shaft)

		# Pointed crystal tip
		var tip := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.015 * cluster_scale
		cone.bottom_radius = r * 0.72
		cone.height = h * 0.30
		cone.radial_segments = 6
		tip.mesh = cone
		tip.position = Vector3(0.0, h * 0.74 + h * 0.15, 0.0)
		tip.material_override = mat
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard_pivot.add_child(tip)

	if emit_light:
		_light = OmniLight3D.new()
		_light.light_color = crystal_tint.lerp(transmission_tint, 0.38)
		_light.light_energy = light_energy
		_light.omni_range = light_range
		_light.omni_attenuation = 1.45
		_light.light_cull_mask = 1
		var ly := -1.4 * cluster_scale if hanging else 1.4 * cluster_scale
		_light.position = Vector3(0.0, ly, 0.6)
		add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if _visual_root != null and hanging:
		# Delicate crystalline micro-sway for suspended formations
		_visual_root.rotation.z = PI + sin(_time * 0.75 + _phase) * 0.018
	if _light != null:
		_light.light_energy = light_energy * (0.88 + 0.12 * sin(_time * 1.4 + _phase))
