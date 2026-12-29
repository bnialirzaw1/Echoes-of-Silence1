extends Node3D
## Interactive small forest flower (Section 12).
## Continuously sways in the coherent forest wind with delicate stiffness/delay,
## and opens/blooms with heightened bioluminescent glow as Lumi's spiritual light approaches.

const GLASS_SHADER_PATH := "res://assets/shaders/glass_droplet_crystal.gdshader"

@export var bloom_radius: float = 5.4
@export var wind_stiffness: float = 0.74
@export var wind_bend: float = 1.25

static var _cached_glass_shader: Shader = null

var _base_scale: Vector3 = Vector3.ONE
var _base_rot: Vector3 = Vector3.ZERO
var _base_pos: Vector3 = Vector3.ZERO
var _phase_delay: float = 0.0
var _bloom_amount: float = 0.14
var _bloom_mats: Array[Dictionary] = []
var _initialized: bool = false


func _ready() -> void:
	if _cached_glass_shader == null and ResourceLoader.exists(GLASS_SHADER_PATH):
		_cached_glass_shader = load(GLASS_SHADER_PATH)
	_base_scale = scale
	_base_rot = rotation
	_base_pos = position
	_phase_delay = fposmod(global_position.x * 0.43 + global_position.y * 0.29 + global_position.z * 0.71, TAU)
	_collect_emissive_materials(self)
	_initialized = true


func _collect_emissive_materials(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.get_active_material(0)
			if _cached_glass_shader != null and mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				var base_col: Color = bm.emission if bm.emission_enabled else bm.albedo_color
				if base_col.r + base_col.g + base_col.b < 0.25:
					base_col = Color(0.36, 0.90, 1.0)
				var base_energy := bm.emission_energy_multiplier if bm.emission_enabled else 0.48
				var sm := ShaderMaterial.new()
				sm.shader = _cached_glass_shader
				sm.set_shader_parameter("body_tint", base_col.lerp(Color(0.95, 0.98, 1.0), 0.28))
				sm.set_shader_parameter("transmission_color", base_col)
				sm.set_shader_parameter("sun_glint_color", Color(1.0, 0.90, 0.56))
				sm.set_shader_parameter("refraction_strength", 0.020)
				sm.set_shader_parameter("fresnel_power", 2.3)
				sm.set_shader_parameter("fresnel_strength", 1.05)
				sm.set_shader_parameter("iridescence_strength", 0.52)
				sm.set_shader_parameter("core_glow_energy", maxf(base_energy, 0.45))
				sm.set_shader_parameter("base_alpha", 0.76)
				sm.set_shader_parameter("roughness_val", 0.08)
				sm.set_shader_parameter("gold_fresnel_mix", 0.50)
				sm.set_shader_parameter("sunbeam_sparkle_strength", 0.48)
				sm.set_shader_parameter("normal_ripple_strength", 0.03)
				mi.material_override = sm
				_bloom_mats.append({
					"mat": sm,
					"is_shader": true,
					"base_energy": maxf(base_energy, 0.45),
				})
			elif mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				var dup := bm.duplicate() as BaseMaterial3D
				if dup != null:
					var base_energy := dup.emission_energy_multiplier if dup.emission_enabled else 0.0
					if not dup.emission_enabled and base_energy <= 0.05:
						dup.emission_enabled = true
						dup.emission = Color(0.32, 0.88, 1.0)
						dup.emission_energy_multiplier = 0.25
					mi.material_override = dup
					_bloom_mats.append({
						"mat": dup,
						"is_shader": false,
						"base_energy": maxf(base_energy, 0.45),
					})
		_collect_emissive_materials(child)


func _process(delta: float) -> void:
	if not _initialized:
		return

	var wp := global_position
	var wind_x := ForestWind.sample_wind_1d(wp, _phase_delay, wind_stiffness, wind_bend)

	# Compute spiritual light proximity from Lumi
	var target_bloom := 0.12 + 0.06 * sin(ForestWind.sim_time * 1.3 + _phase_delay)
	if ForestWind.lumi_active:
		var dist := wp.distance_to(ForestWind.lumi_pos)
		var eff_radius := bloom_radius * (0.78 + ForestWind.lumi_light_intensity * 0.65)
		if dist < eff_radius:
			var prox := clampf(1.0 - dist / maxf(eff_radius, 0.5), 0.0, 1.0)
			target_bloom = maxf(target_bloom, smoothstep(0.0, 1.0, prox))

	var interp_spd := 3.8 if target_bloom > _bloom_amount else 1.45
	_bloom_amount = lerpf(_bloom_amount, target_bloom, minf(1.0, delta * interp_spd))

	# Unfurl blossom outward and lift slightly when blooming, while swaying with wind
	var open_xz := 0.84 + _bloom_amount * 0.44
	var open_y := 0.86 + _bloom_amount * 0.26
	scale = Vector3(
		_base_scale.x * open_xz,
		_base_scale.y * open_y,
		_base_scale.z * open_xz
	)
	position.y = _base_pos.y + _bloom_amount * 0.045
	rotation.z = _base_rot.z - wind_x * 0.14
	rotation.x = _base_rot.x + sin(ForestWind.sim_time * 1.15 + _phase_delay) * 0.045
	rotation.y = _base_rot.y + _bloom_amount * 0.35

	# Brighten bioluminescent glow & golden Fresnel sheen smoothly as petals open to Lumi's light
	var glow_boost := 0.55 + _bloom_amount * 1.65
	for entry in _bloom_mats:
		var base_e: float = float(entry["base_energy"])
		if bool(entry.get("is_shader", false)):
			var sm: ShaderMaterial = entry["mat"]
			sm.set_shader_parameter("core_glow_energy", base_e * glow_boost)
			sm.set_shader_parameter("fresnel_strength", 0.95 + _bloom_amount * 0.45)
		else:
			var m: BaseMaterial3D = entry["mat"]
			m.emission_energy_multiplier = base_e * glow_boost
