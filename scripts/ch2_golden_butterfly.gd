class_name Ch2GoldenButterfly
extends Node3D
## Persistent mysterious Golden Butterfly companion in Chapter 02 ("The Garden of Silver Threads").
## - Guides Lumi from the ancient root passage into the sunless silver-thread forest
## - Flutters ahead along the path, pauses near suspended memory droplets, silver threads,
##   and imprisoned spirits, and reacts warmly when Lumi approaches or rests
## - Deepens the wordless emotional bond without ever revealing its true identity.

const TEX_BUTTERFLY := "res://assets/textures/vfx/golden_butterfly.png"

const WARM_REACTIONS_FA := [
	"پروانه‌ی طلایی آرام گردِ گردنبندِ شکسته‌ی لومی می‌چرخد و سپس دوباره پیش می‌رود...",
	"درخشش گرمِ پروانه‌ی طلایی، لرزشِ تارهای نقره‌ای را برای لحظه‌ای آرام می‌کند.",
	"پروانه‌ی طلایی لحظه‌ای کنار شانه‌ی لومی درنگ می‌کند؛ گویی بی‌واژه می‌گوید: «تنها نیستی.»",
	"بال‌های طلاییِ پروانه در تاریکیِ بی‌آفتابِ باغ همچون جرقه‌ای آشنا می‌درخشند.",
]

var _lumi: Node3D = null
var _wing_left: MeshInstance3D
var _wing_right: MeshInstance3D
var _core_glow: MeshInstance3D
var _light: OmniLight3D
var _sparkles: GPUParticles3D

var _time: float = 0.0
var _cinematic_mode: bool = false
var _cinematic_target: Vector3 = Vector3.ZERO
var _facing: float = 1.0
var _warm_cooldown: float = 14.0
var _warm_index: int = 0
var _near_lumi_timer: float = 0.0
var _poi_target: Node3D = null
var _poi_scan_timer: float = 0.0
var _burst_flutter: float = 0.0


func _ready() -> void:
	add_to_group("golden_butterfly_guide")
	_build_visuals()


func setup(lumi_node: Node3D) -> void:
	_lumi = lumi_node
	if _lumi != null and is_instance_valid(_lumi):
		global_position = _lumi.global_position + Vector3(2.2, 1.8, 0.3)


func set_cinematic_guide(active: bool, target_pos: Vector3 = Vector3.ZERO) -> void:
	_cinematic_mode = active
	_cinematic_target = target_pos
	if active:
		_burst_flutter = 1.0


func trigger_warm_pulse() -> void:
	_burst_flutter = 1.0


func _build_visuals() -> void:
	var tex: Texture2D = load(TEX_BUTTERFLY) if ResourceLoader.exists(TEX_BUTTERFLY) else null

	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(1.0, 0.93, 0.62, 0.96)
	wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wing_mat.emission_enabled = true
	wing_mat.emission = Color(1.0, 0.85, 0.38)
	wing_mat.emission_energy_multiplier = 2.6
	wing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex != null:
		wing_mat.albedo_texture = tex
		wing_mat.emission_texture = tex

	# Articulated dual-quad butterfly wings so flapping feels organic in 3D space
	var q_left := QuadMesh.new()
	q_left.size = Vector2(0.46, 0.56)
	_wing_left = MeshInstance3D.new()
	_wing_left.mesh = q_left
	_wing_left.material_override = wing_mat
	_wing_left.position = Vector3(-0.18, 0.0, 0.0)
	_wing_left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wing_left)

	var q_right := QuadMesh.new()
	q_right.size = Vector2(0.46, 0.56)
	_wing_right = MeshInstance3D.new()
	_wing_right.mesh = q_right
	_wing_right.material_override = wing_mat
	_wing_right.position = Vector3(0.18, 0.0, 0.0)
	_wing_right.scale = Vector3(-1.0, 1.0, 1.0)
	_wing_right.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wing_right)

	# Warm golden aura halo core
	_core_glow = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	_core_glow.mesh = sm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.95, 0.72, 0.72)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.88, 0.45)
	cmat.emission_energy_multiplier = 3.2
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_glow.material_override = cmat
	_core_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core_glow)

	# Gentle warm golden lantern light + soft multilayered golden halo
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.88, 0.50)
	_light.light_energy = 1.15
	_light.omni_range = 6.5
	_light.light_cull_mask = 1
	add_child(_light)

	var b_halo := GoldenHalo3D.new()
	b_halo.name = "ButterflyGoldenHalo"
	b_halo.position = Vector3(0.0, 0.0, -0.10)
	add_child(b_halo)
	b_halo.setup({
		"base_radius": 0.92,
		"base_intensity": 0.78,
		"enable_env_light": false,
		"pulse_speed": 1.65,
		"accent_tint": Color(1.0, 0.90, 0.54),
		"accent_mix": 0.25,
	})

	# Soft golden sparkle trail (lightweight for WebGL2)
	_sparkles = GPUParticles3D.new()
	_sparkles.amount = 14
	_sparkles.lifetime = 1.25
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = Vector3(0.0, 0.35, 0.0)
	pm.spread = 48.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.65
	pm.gravity = Vector3(0.0, -0.15, 0.0)
	pm.scale_min = 0.03
	pm.scale_max = 0.075
	pm.color = Color(1.0, 0.90, 0.52, 0.78)
	_sparkles.process_material = pm
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.35
	pmesh.height = 0.7
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.92, 0.60, 0.82)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.88, 0.48)
	pmat.emission_energy_multiplier = 2.4
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmesh.material = pmat
	_sparkles.draw_pass_1 = pmesh
	add_child(_sparkles)


func _process(delta: float) -> void:
	_time += delta
	if _burst_flutter > 0.0:
		_burst_flutter = maxf(0.0, _burst_flutter - delta * 1.4)
	if _warm_cooldown > 0.0:
		_warm_cooldown = maxf(0.0, _warm_cooldown - delta)

	# Wing flapping animation (gentle sinusoidal + excited flutter)
	var flap_freq := 11.5 + _burst_flutter * 7.5
	var flap_angle := sin(_time * flap_freq) * (0.68 + _burst_flutter * 0.22)
	if _wing_left != null:
		_wing_left.rotation.y = flap_angle
	if _wing_right != null:
		_wing_right.rotation.y = -flap_angle
	if _light != null:
		_light.light_energy = 1.05 + sin(_time * 3.2) * 0.18 + _burst_flutter * 0.65

	if _cinematic_mode:
		var hover := Vector3(sin(_time * 2.1) * 0.45, sin(_time * 3.0) * 0.32, cos(_time * 1.6) * 0.25)
		global_position = global_position.lerp(_cinematic_target + hover, clampf(delta * 2.8, 0.0, 1.0))
		return

	if _lumi == null or not is_instance_valid(_lumi):
		return

	var lpos := _lumi.global_position
	# Teleport gently if Lumi respawned at a distant sanctuary
	if global_position.distance_to(lpos) > 36.0:
		global_position = lpos + Vector3(2.8, 2.0, 0.3)
		_poi_target = null

	# Determine Lumi's movement direction
	if _lumi is CharacterBody3D:
		var vx: float = (_lumi as CharacterBody3D).velocity.x
		if absf(vx) > 0.5:
			_facing = 1.0 if vx > 0.0 else -1.0

	# Periodically look for nearby unvisited memory droplets or imprisoned spirits to pause beside
	_poi_scan_timer -= delta
	if _poi_scan_timer <= 0.0:
		_poi_scan_timer = 0.65
		_poi_target = _find_nearby_story_poi(lpos)

	var desired_pos: Vector3
	var dist_to_lumi := global_position.distance_to(lpos + Vector3(0.0, 1.2, 0.0))

	if _poi_target != null and is_instance_valid(_poi_target) and _poi_target.is_inside_tree():
		# Pause gracefully beside the memory droplet / imprisoned spirit and beckon Lumi
		var ppos := _poi_target.global_position
		desired_pos = ppos + Vector3(sin(_time * 1.9) * 0.75, 1.45 + sin(_time * 2.8) * 0.28, 0.4)
		if dist_to_lumi < 3.2:
			_burst_flutter = maxf(_burst_flutter, 0.5)
	else:
		# Check if Lumi is standing still / resting -> flutter warmly closer to her
		var lumi_speed := 0.0
		if _lumi is CharacterBody3D:
			lumi_speed = (_lumi as CharacterBody3D).velocity.length()
		if lumi_speed < 0.35:
			_near_lumi_timer += delta
			var orbit_angle := _time * 1.35
			desired_pos = lpos + Vector3(cos(orbit_angle) * 1.45, 1.65 + sin(_time * 2.6) * 0.28, 0.45 + sin(orbit_angle) * 0.35)
			if _near_lumi_timer > 4.2 and _warm_cooldown <= 0.0:
				_near_lumi_timer = 0.0
				_warm_cooldown = 38.0
				_burst_flutter = 1.0
				AudioManager.play_sfx("flower_chime", -11.0, 1.36)
				if not GameState.is_in_combat:
					var line: String = WARM_REACTIONS_FA[_warm_index % WARM_REACTIONS_FA.size()]
					_warm_index += 1
					GameState.lore_whisper.emit(line)
		else:
			_near_lumi_timer = 0.0
			# Lead Lumi ahead along the garden path
			var lead_x := _facing * 3.8 + sin(_time * 1.7) * 0.65
			var lead_y := 2.05 + sin(_time * 2.5) * 0.45
			desired_pos = lpos + Vector3(lead_x, lead_y, 0.35 + cos(_time * 1.3) * 0.25)

	var follow_speed := 2.6 if _poi_target != null else 3.2
	global_position = global_position.lerp(desired_pos, clampf(delta * follow_speed, 0.0, 1.0))


func _find_nearby_story_poi(lpos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := 14.5
	for grp in ["ch2_memory_droplets", "ch2_imprisoned_spirits"]:
		var nodes := get_tree().get_nodes_in_group(grp)
		for n in nodes:
			if not (n is Node3D) or not is_instance_valid(n) or not n.is_inside_tree():
				continue
			var n3 := n as Node3D
			if not n3.visible:
				continue
			if n3.has_method("is_already_experienced") and bool(n3.call("is_already_experienced")):
				continue
			var d := lpos.distance_to(n3.global_position)
			if d < best_d:
				best_d = d
				best = n3
	return best
