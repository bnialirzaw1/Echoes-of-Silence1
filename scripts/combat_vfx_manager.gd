extends Node
## Dedicated 2D-in-3D Magical Combat VFX System (Sections 01, 02, 11, 12, 24).
## Uses high-resolution hand-painted transparent sprites, soft feathered shaders,
## object pooling, capped dynamic lighting (max 3 simultaneous OmniLight3Ds),
## subtle per-attack randomization, and adaptive particle density.

const TEX_SPIRIT_ORB := "res://assets/textures/vfx/spirit_orb_glow.png"
const TEX_FLOWER_BURST := "res://assets/textures/vfx/flower_burst_ring.png"
const TEX_LIGHT_BLADE := "res://assets/textures/vfx/light_blade_crescent.png"
const TEX_LIGHT_PETAL := "res://assets/textures/vfx/light_petal_particle.png"
const TEX_DARK_INK := "res://assets/textures/vfx/dark_ink_orb.png"
const TEX_MOTHER_SILHOUETTE := "res://assets/textures/vfx/mother_silhouette.png"
const TEX_GOLDEN_BUTTERFLY := "res://assets/textures/vfx/golden_butterfly.png"

const SHADER_SOFT_MAGIC := "res://assets/shaders/vfx_soft_magic.gdshader"
const SHADER_DARK_INK := "res://assets/shaders/dark_ink_vfx.gdshader"

const MAX_POOLED_SPRITES := 72
const MAX_POOLED_LIGHTS := 3
const MAX_SPIRIT_ORBS := 10
const MAX_DARK_PROJECTILES := 16
const MAX_BUTTERFLIES := 24
const MAX_SILK_BURSTS := 2
const MAX_SILK_BURST_PARTICLES := 240
const VFX_CULL_DIST_X := 38.0

var _vfx_root: Node3D
var _tex_cache: Dictionary = {}
var _shader_soft: Shader
var _shader_dark: Shader
var _quad_mesh: QuadMesh

# Pooled effect lists
var _sprite_pool: Array[Dictionary] = []
var _light_pool: Array[Dictionary] = []
var _spirit_orbs: Array[Dictionary] = []
var _dark_projectiles: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _silk_bursts: Array[Dictionary] = []

var _time: float = 0.0
var _world_active: bool = false


func _ready() -> void:
	_preload_resources()


func _preload_resources() -> void:
	var paths := {
		"orb": TEX_SPIRIT_ORB,
		"flower": TEX_FLOWER_BURST,
		"blade": TEX_LIGHT_BLADE,
		"petal": TEX_LIGHT_PETAL,
		"dark_ink": TEX_DARK_INK,
		"mother": TEX_MOTHER_SILHOUETTE,
		"butterfly": TEX_GOLDEN_BUTTERFLY,
	}
	for k in paths.keys():
		var p: String = paths[k]
		if ResourceLoader.exists(p):
			_tex_cache[k] = load(p)

	if ResourceLoader.exists(SHADER_SOFT_MAGIC):
		_shader_soft = load(SHADER_SOFT_MAGIC)
	if ResourceLoader.exists(SHADER_DARK_INK):
		_shader_dark = load(SHADER_DARK_INK)

	_quad_mesh = QuadMesh.new()
	_quad_mesh.size = Vector2(1.0, 1.0)


func attach_to_world(world_parent: Node3D) -> void:
	cleanup_world()
	if world_parent == null or not is_instance_valid(world_parent):
		return
	_vfx_root = Node3D.new()
	_vfx_root.name = "CombatVFXPoolRoot"
	world_parent.add_child(_vfx_root)
	_build_pools()
	_world_active = true


func cleanup_world() -> void:
	_world_active = false
	_sprite_pool.clear()
	_light_pool.clear()
	_spirit_orbs.clear()
	_dark_projectiles.clear()
	_butterflies.clear()
	_silk_bursts.clear()
	if _vfx_root != null and is_instance_valid(_vfx_root):
		_vfx_root.queue_free()
	_vfx_root = null


func _density_mult() -> float:
	var m := 1.0
	if PerfManager != null and PerfManager.has_method("get_effective_quality_tier"):
		var tier: int = int(PerfManager.call("get_effective_quality_tier"))
		if tier == 0:
			m = 0.55
		elif tier == 1:
			m = 0.80
	if GameState.reduced_motion:
		m *= 0.65
	return m


func _build_pools() -> void:
	# 1. Pooled soft 2D-in-3D magical sprites
	for i in range(MAX_POOLED_SPRITES):
		var mi := MeshInstance3D.new()
		mi.mesh = _quad_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		mi.layers = 2
		var mat := ShaderMaterial.new()
		mat.shader = _shader_soft
		mi.material_override = mat
		_vfx_root.add_child(mi)
		_sprite_pool.append({
			"node": mi,
			"mat": mat,
			"active": false,
			"age": 0.0,
			"life": 0.5,
			"vel": Vector3.ZERO,
			"accel": Vector3.ZERO,
			"curve_amp": 0.0,
			"curve_freq": 4.0,
			"curve_phase": 0.0,
			"start_scale": Vector3.ONE,
			"end_scale": Vector3.ONE,
			"rot_speed": 0.0,
			"max_opacity": 1.0,
			"fade_in": 0.15,
			"fade_out": 0.65,
			"is_dark": false,
		})

	# 2. Capped simultaneous dynamic combat lights (max 3 for WebGL2 60 FPS)
	for i in range(MAX_POOLED_LIGHTS):
		var light := OmniLight3D.new()
		light.light_cull_mask = 1
		light.omni_attenuation = 1.5
		light.light_energy = 0.0
		light.visible = false
		_vfx_root.add_child(light)
		_light_pool.append({
			"node": light,
			"active": false,
			"age": 0.0,
			"life": 0.35,
			"peak_energy": 1.6,
		})

	# 3. Pooled Spirit Orbs (Lumi's Ability One)
	for i in range(MAX_SPIRIT_ORBS):
		var root := Node3D.new()
		root.visible = false
		var core := MeshInstance3D.new()
		core.mesh = _quad_mesh
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cmat := ShaderMaterial.new()
		cmat.shader = _shader_soft
		if _tex_cache.has("orb"):
			cmat.set_shader_parameter("vfx_texture", _tex_cache["orb"])
		cmat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.80, 1.0))
		cmat.set_shader_parameter("edge_color", Color(1.0, 0.80, 0.36, 1.0))
		cmat.set_shader_parameter("iridescence", 0.28)
		core.material_override = cmat
		root.add_child(core)
		_vfx_root.add_child(root)
		_spirit_orbs.append({
			"node": root,
			"core": core,
			"mat": cmat,
			"active": false,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"dir": Vector3.RIGHT,
			"age": 0.0,
			"max_dist": 8.0,
			"traveled": 0.0,
			"damage": 12.0,
			"target": null,
			"curve_sign": 1.0,
			"trail_timer": 0.0,
			"base_scale": 0.72,
		})

	# 4. Pooled Dark Enemy Projectiles (Wraith / Watcher / Boss)
	for i in range(MAX_DARK_PROJECTILES):
		var root := Node3D.new()
		root.visible = false
		var mi := MeshInstance3D.new()
		mi.mesh = _quad_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dmat := ShaderMaterial.new()
		dmat.shader = _shader_dark
		if _tex_cache.has("dark_ink"):
			dmat.set_shader_parameter("ink_texture", _tex_cache["dark_ink"])
		dmat.set_shader_parameter("opacity", 0.96)
		dmat.set_shader_parameter("rim_boost", 1.15)
		mi.material_override = dmat
		root.add_child(mi)
		_vfx_root.add_child(root)
		_dark_projectiles.append({
			"node": root,
			"mesh": mi,
			"mat": dmat,
			"active": false,
			"vel": Vector3.ZERO,
			"age": 0.0,
			"life": 3.4,
			"radius": 0.55,
			"damage": 1,
			"homing": 0.0,
			"wave_amp": 0.0,
			"wave_phase": 0.0,
			"trail_timer": 0.0,
			"source": null,
			"reflected": false,
			"reflect_target": null,
			"reflect_damage": 65.0,
		})

	# 5. Pooled Golden Purification Butterflies
	for i in range(MAX_BUTTERFLIES):
		var mi := MeshInstance3D.new()
		mi.mesh = _quad_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		var bmat := ShaderMaterial.new()
		bmat.shader = _shader_soft
		if _tex_cache.has("butterfly"):
			bmat.set_shader_parameter("vfx_texture", _tex_cache["butterfly"])
		bmat.set_shader_parameter("tint_color", Color(1.0, 0.95, 0.72, 1.0))
		bmat.set_shader_parameter("edge_color", Color(1.0, 0.80, 0.36, 1.0))
		bmat.set_shader_parameter("distortion_amp", 0.008)
		mi.material_override = bmat
		_vfx_root.add_child(mi)
		_butterflies.append({
			"node": mi,
			"mat": bmat,
			"active": false,
			"age": 0.0,
			"life": 3.2,
			"vel": Vector3.ZERO,
			"phase": 0.0,
			"seek_player": true,
			"energy_reward": 10.0,
			"base_scale": 0.52,
		})

	# 6. Pooled GPU-instanced Silk-Fragment Burst MultiMeshes (zero per-break allocations)
	var silk_sp := SphereMesh.new()
	silk_sp.radius = 0.055
	silk_sp.height = 0.11
	silk_sp.radial_segments = 6
	silk_sp.rings = 4
	var silk_pmat := StandardMaterial3D.new()
	silk_pmat.vertex_color_use_as_albedo = true
	silk_pmat.albedo_color = Color(0.92, 0.96, 1.0, 0.94)
	silk_pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk_pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	silk_pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	silk_pmat.emission_enabled = true
	silk_pmat.emission = Color(0.84, 0.92, 1.0)
	silk_pmat.emission_energy_multiplier = 2.1
	silk_pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silk_sp.material = silk_pmat

	for i in range(MAX_SILK_BURSTS):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = silk_sp
		mm.instance_count = MAX_SILK_BURST_PARTICLES
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "PooledSilkBurst_%d" % i
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.extra_cull_margin = 16.0
		mmi.visible = false
		_vfx_root.add_child(mmi)
		var orig_arr := PackedVector3Array()
		orig_arr.resize(MAX_SILK_BURST_PARTICLES)
		var vel_arr := PackedVector3Array()
		vel_arr.resize(MAX_SILK_BURST_PARTICLES)
		var ph_arr := PackedFloat32Array()
		ph_arr.resize(MAX_SILK_BURST_PARTICLES)
		var sz_arr := PackedFloat32Array()
		sz_arr.resize(MAX_SILK_BURST_PARTICLES)
		_silk_bursts.append({
			"node": mmi,
			"mm": mm,
			"active": false,
			"age": 0.0,
			"life": 2.4,
			"count": 0,
			"origin": orig_arr,
			"vel": vel_arr,
			"phase": ph_arr,
			"size": sz_arr,
		})


func _alloc_sprite() -> Dictionary:
	for s in _sprite_pool:
		if not bool(s["active"]):
			return s
	# Reuse oldest sprite if pool is full
	var oldest: Dictionary = _sprite_pool[0]
	var max_age := -1.0
	for s in _sprite_pool:
		if float(s["age"]) > max_age:
			max_age = float(s["age"])
			oldest = s
	return oldest


func spawn_soft_sprite(cfg: Dictionary) -> void:
	if not _world_active or _vfx_root == null or _sprite_pool.is_empty():
		return
	var s: Dictionary = _alloc_sprite()
	var node: MeshInstance3D = s["node"]
	var mat: ShaderMaterial = s["mat"]
	var is_dark: bool = bool(cfg.get("dark", false))
	if is_dark and _shader_dark != null:
		if mat.shader != _shader_dark:
			mat.shader = _shader_dark
		var tex_key: String = str(cfg.get("tex", "dark_ink"))
		if _tex_cache.has(tex_key):
			mat.set_shader_parameter("ink_texture", _tex_cache[tex_key])
		mat.set_shader_parameter("opacity", float(cfg.get("opacity", 0.9)))
		mat.set_shader_parameter("rim_boost", float(cfg.get("rim_boost", 1.1)))
		mat.set_shader_parameter("time_offset", randf() * 12.0)
	else:
		if mat.shader != _shader_soft:
			mat.shader = _shader_soft
		var tex_key: String = str(cfg.get("tex", "petal"))
		if _tex_cache.has(tex_key):
			mat.set_shader_parameter("vfx_texture", _tex_cache[tex_key])
		mat.set_shader_parameter("tint_color", cfg.get("tint", Color(1.0, 0.95, 0.78, 1.0)))
		mat.set_shader_parameter("edge_color", cfg.get("edge", Color(1.0, 0.80, 0.40, 1.0)))
		mat.set_shader_parameter("distortion_amp", float(cfg.get("distortion", 0.018)))
		mat.set_shader_parameter("iridescence", float(cfg.get("iridescence", 0.18)))
		mat.set_shader_parameter("radial_feather", float(cfg.get("feather", 0.88)))
		mat.set_shader_parameter("time_offset", randf() * 12.0)
		mat.set_shader_parameter("opacity", 0.01)

	node.global_position = cfg.get("pos", Vector3.ZERO)
	node.rotation = Vector3(0.0, 0.0, float(cfg.get("rot_z", randf_range(-PI, PI))))
	var sc0: Vector3 = cfg.get("start_scale", Vector3.ONE * 0.5)
	node.scale = sc0
	node.visible = true

	s["active"] = true
	s["is_dark"] = is_dark
	s["age"] = 0.0
	s["life"] = maxf(0.08, float(cfg.get("life", 0.55)))
	s["vel"] = cfg.get("vel", Vector3.ZERO)
	s["accel"] = cfg.get("accel", Vector3.ZERO)
	s["curve_amp"] = float(cfg.get("curve_amp", 0.0))
	s["curve_freq"] = float(cfg.get("curve_freq", 4.5))
	s["curve_phase"] = randf() * TAU
	s["start_scale"] = sc0
	s["end_scale"] = cfg.get("end_scale", sc0 * 1.4)
	s["rot_speed"] = float(cfg.get("rot_speed", 0.0))
	s["max_opacity"] = float(cfg.get("opacity", 0.92)) * (0.65 if GameState.reduced_flash else 1.0)
	s["fade_in"] = float(cfg.get("fade_in", 0.14))
	s["fade_out"] = float(cfg.get("fade_out", 0.55))


func spawn_flash_light(world_pos: Vector3, color: Color, energy: float = 1.6, light_range: float = 6.5, duration: float = 0.35) -> void:
	if not _world_active or _light_pool.is_empty():
		return
	var eff_energy := energy * (0.45 if GameState.reduced_flash else 1.0)
	var chosen: Dictionary = _light_pool[0]
	for item in _light_pool:
		if not bool(item["active"]):
			chosen = item
			break
	var l: OmniLight3D = chosen["node"]
	l.global_position = Vector3(world_pos.x, world_pos.y, 0.85)
	l.light_color = color
	l.omni_range = light_range
	l.light_energy = eff_energy
	l.visible = true
	chosen["active"] = true
	chosen["age"] = 0.0
	chosen["life"] = maxf(0.1, duration)
	chosen["peak_energy"] = eff_energy


# --- ABILITY ONE: SPIRIT ORB ---

func spawn_spirit_orb(origin: Vector3, facing_dir: float, damage: float = 12.0, max_range: float = 8.0) -> void:
	if not _world_active or _spirit_orbs.is_empty():
		return
	var chosen: Dictionary = {}
	for orb in _spirit_orbs:
		if not bool(orb["active"]):
			chosen = orb
			break
	if chosen.is_empty():
		chosen = _spirit_orbs[0]

	# Gentle aim assistance toward nearest valid enemy in facing direction
	var target_node := _find_aim_assist_target(origin, facing_dir, max_range + 2.2)
	var aim_dir := Vector3(facing_dir, randf_range(-0.04, 0.06), 0.0).normalized()
	if target_node != null:
		var tpos := target_node.global_position + Vector3(0.0, 0.65, 0.0)
		var to_t := tpos - origin
		to_t.z = 0.0
		if to_t.length_squared() > 0.05:
			aim_dir = to_t.normalized()

	var speed := randf_range(12.2, 13.4)
	var sc := randf_range(0.68, 0.82)
	var root: Node3D = chosen["node"]
	root.global_position = origin
	root.scale = Vector3.ONE * sc
	root.visible = true

	chosen["active"] = true
	chosen["pos"] = origin
	chosen["dir"] = aim_dir
	chosen["vel"] = aim_dir * speed
	chosen["age"] = 0.0
	chosen["traveled"] = 0.0
	chosen["max_dist"] = max_range
	chosen["damage"] = damage
	chosen["target"] = target_node
	chosen["curve_sign"] = 1.0 if randf() > 0.5 else -1.0
	chosen["trail_timer"] = 0.0
	chosen["base_scale"] = sc

	# Gathering release spark + soft golden light
	spawn_soft_sprite({
		"tex": "flower",
		"pos": origin,
		"start_scale": Vector3.ONE * 0.25,
		"end_scale": Vector3.ONE * randf_range(0.95, 1.18),
		"life": 0.24,
		"opacity": 0.72,
		"rot_speed": randf_range(-3.0, 3.0),
		"tint": Color(1.0, 0.98, 0.84, 1.0),
		"edge": Color(1.0, 0.84, 0.42, 1.0),
	})
	spawn_flash_light(origin, Color(1.0, 0.88, 0.52), 1.4, 5.5, 0.26)


func spawn_flower_impact_burst(pos: Vector3, scale_mult: float = 1.0, tint: Color = Color(1.0, 0.96, 0.78, 1.0)) -> void:
	if not _world_active:
		return
	var r := randf_range(0.92, 1.12) * scale_mult
	# Inner pearl-gold flower burst
	spawn_soft_sprite({
		"tex": "flower",
		"pos": pos + Vector3(0.0, 0.0, 0.22),
		"start_scale": Vector3.ONE * (0.28 * r),
		"end_scale": Vector3.ONE * (1.85 * r),
		"life": randf_range(0.36, 0.46),
		"opacity": 0.95,
		"rot_speed": randf_range(-1.8, 1.8),
		"tint": tint,
		"edge": Color(1.0, 0.80, 0.36, 1.0),
		"iridescence": 0.28,
	})
	# Secondary outer fading golden ring
	spawn_soft_sprite({
		"tex": "flower",
		"pos": pos + Vector3(0.0, 0.0, 0.16),
		"start_scale": Vector3.ONE * (0.42 * r),
		"end_scale": Vector3.ONE * (2.55 * r),
		"life": randf_range(0.50, 0.62),
		"opacity": 0.58,
		"rot_speed": randf_range(1.2, 2.4),
		"tint": Color(1.0, 0.90, 0.58, 1.0),
		"edge": Color(0.98, 0.76, 0.32, 1.0),
	})
	# Floating luminous petals with curved trajectories
	var count := maxi(2, int(round(6.0 * _density_mult() * minf(scale_mult, 1.8))))
	for i in range(count):
		var ang := (float(i) / float(count)) * TAU + randf_range(-0.35, 0.35)
		var spd := randf_range(1.4, 3.6) * scale_mult
		spawn_soft_sprite({
			"tex": "petal",
			"pos": pos + Vector3(0.0, 0.0, 0.25),
			"vel": Vector3(cos(ang) * spd, sin(ang) * spd + 0.65, 0.0),
			"accel": Vector3(0.0, -1.6, 0.0),
			"curve_amp": randf_range(0.4, 1.1),
			"start_scale": Vector3.ONE * randf_range(0.18, 0.32),
			"end_scale": Vector3.ONE * randf_range(0.08, 0.16),
			"life": randf_range(0.45, 0.78),
			"rot_speed": randf_range(-4.5, 4.5),
			"opacity": randf_range(0.70, 0.94),
			"tint": tint,
			"edge": Color(1.0, 0.84, 0.52, 1.0),
		})
	spawn_flash_light(pos, Color(1.0, 0.90, 0.54), 1.65 * minf(scale_mult, 1.5), 6.5 * scale_mult, 0.32)


# --- ABILITY TWO: LIGHT BLADE (3-HIT COMBO) ---

func spawn_light_blade_slash(origin: Vector3, facing_dir: float, combo_step: int) -> void:
	if not _world_active:
		return
	var flip_x := 1.0 if facing_dir >= 0.0 else -1.0
	var rand_sz := randf_range(0.92, 1.08)
	match combo_step:
		1:
			# Graceful horizontal crescent of light
			spawn_soft_sprite({
				"tex": "blade",
				"pos": origin + Vector3(flip_x * 1.15, 0.12, 0.32),
				"start_scale": Vector3(flip_x * 1.35 * rand_sz, 1.15 * rand_sz, 1.0),
				"end_scale": Vector3(flip_x * 2.35 * rand_sz, 1.55 * rand_sz, 1.0),
				"rot_z": randf_range(-0.18, 0.14) * flip_x,
				"rot_speed": -2.4 * flip_x,
				"life": 0.28,
				"opacity": 0.94,
				"tint": Color(1.0, 0.98, 0.88, 1.0),
				"edge": Color(1.0, 0.84, 0.46, 1.0),
				"iridescence": 0.28,
			})
		2:
			# Flowing upward curved slash
			spawn_soft_sprite({
				"tex": "blade",
				"pos": origin + Vector3(flip_x * 1.25, 0.45, 0.34),
				"start_scale": Vector3(flip_x * 1.45 * rand_sz, -1.35 * rand_sz, 1.0),
				"end_scale": Vector3(flip_x * 2.65 * rand_sz, -1.85 * rand_sz, 1.0),
				"rot_z": 0.58 * flip_x + randf_range(-0.1, 0.1),
				"rot_speed": 3.4 * flip_x,
				"life": 0.32,
				"opacity": 0.98,
				"tint": Color(1.0, 0.96, 0.82, 1.0),
				"edge": Color(1.0, 0.80, 0.38, 1.0),
				"iridescence": 0.35,
			})
		_:
			# Third hit: spinning circular wave of golden energy
			spawn_soft_sprite({
				"tex": "flower",
				"pos": origin + Vector3(0.0, 0.15, 0.30),
				"start_scale": Vector3.ONE * 0.75,
				"end_scale": Vector3.ONE * (4.1 * rand_sz),
				"rot_speed": 4.2 * flip_x,
				"life": 0.44,
				"opacity": 0.96,
				"tint": Color(1.0, 0.96, 0.80, 1.0),
				"edge": Color(1.0, 0.82, 0.38, 1.0),
				"iridescence": 0.38,
			})
			spawn_soft_sprite({
				"tex": "blade",
				"pos": origin + Vector3(flip_x * 0.5, 0.2, 0.36),
				"start_scale": Vector3(flip_x * 2.2, 2.2, 1.0),
				"end_scale": Vector3(flip_x * 3.6, 3.6, 1.0),
				"rot_speed": -6.5 * flip_x,
				"life": 0.36,
				"opacity": 0.88,
				"tint": Color(1.0, 0.98, 0.90, 1.0),
				"edge": Color(1.0, 0.84, 0.44, 1.0),
			})

	# Glowing flower petals & golden dust trailing the slash
	var pcount := maxi(3, int(round((5 + combo_step * 2) * _density_mult())))
	for i in range(pcount):
		var spread_a := randf_range(-0.9, 1.1) if combo_step < 3 else (float(i) / float(pcount)) * TAU
		var vx := (cos(spread_a) * flip_x if combo_step < 3 else cos(spread_a)) * randf_range(2.2, 4.8)
		var vy := sin(spread_a) * randf_range(1.6, 3.8) + 0.5
		spawn_soft_sprite({
			"tex": "petal",
			"pos": origin + Vector3(flip_x * randf_range(0.3, 1.5), randf_range(-0.1, 0.7), 0.35),
			"vel": Vector3(vx, vy, 0.0),
			"accel": Vector3(-vx * 1.4, -1.2, 0.0),
			"curve_amp": randf_range(0.35, 0.95),
			"start_scale": Vector3.ONE * randf_range(0.18, 0.34),
			"end_scale": Vector3.ONE * 0.08,
			"life": randf_range(0.38, 0.72),
			"rot_speed": randf_range(-5.0, 5.0),
			"opacity": randf_range(0.72, 0.95),
			"tint": Color(1.0, 0.96, 0.82, 1.0),
			"edge": Color(1.0, 0.82, 0.44, 1.0),
		})
	spawn_flash_light(origin + Vector3(flip_x * 0.9, 0.2, 0.0), Color(1.0, 0.92, 0.62), 1.4 + combo_step * 0.25, 6.2, 0.25)


# --- ABILITY THREE: DIVINE SHIELD DISSOLVE / PARRY ---

func spawn_shield_bubbles(center: Vector3, count_base: int = 16) -> void:
	if not _world_active:
		return
	var cnt := maxi(4, int(round(float(count_base) * _density_mult())))
	for i in range(cnt):
		var ang := randf() * TAU
		var rad := randf_range(0.35, 1.05)
		spawn_soft_sprite({
			"tex": "orb",
			"pos": center + Vector3(cos(ang) * rad, sin(ang) * rad, 0.28),
			"vel": Vector3(cos(ang) * randf_range(0.6, 2.0), randf_range(0.8, 2.6), 0.0),
			"curve_amp": randf_range(0.3, 0.8),
			"start_scale": Vector3.ONE * randf_range(0.12, 0.26),
			"end_scale": Vector3.ONE * 0.04,
			"life": randf_range(0.45, 0.88),
			"opacity": randf_range(0.55, 0.85),
			"tint": Color(0.76, 0.98, 1.0, 1.0),
			"edge": Color(1.0, 0.92, 0.66, 1.0),
			"iridescence": 0.55,
		})


func spawn_parry_pulse(center: Vector3) -> void:
	spawn_flower_impact_burst(center, 1.55, Color(0.86, 0.99, 1.0, 1.0))
	spawn_shield_bubbles(center, 12)


## Section 11: Silver Reflection burst — transparent silver ripple, delicate glass-like fragments, pearl-white illumination.
func spawn_silver_reflection_burst(center: Vector3) -> void:
	if not _world_active:
		return
	# 1. Expanding transparent silver-pearl ripples
	for i in range(2):
		spawn_soft_sprite({
			"tex": "flower",
			"pos": center + Vector3(0.0, 0.0, 0.28 + float(i) * 0.04),
			"start_scale": Vector3.ONE * (0.35 + float(i) * 0.22),
			"end_scale": Vector3.ONE * (3.6 + float(i) * 1.4),
			"life": 0.44 + float(i) * 0.14,
			"rot_speed": 1.6 if i == 0 else -1.3,
			"opacity": 0.92 - float(i) * 0.24,
			"tint": Color(0.96, 0.98, 1.0, 1.0),
			"edge": Color(0.76, 0.88, 1.0, 1.0),
			"iridescence": 0.62,
		})
	# 2. Delicate glass-like crystalline fragments bursting radially
	var shard_cnt := maxi(6, int(round(14.0 * _density_mult())))
	for i in range(shard_cnt):
		var ang := (float(i) / float(shard_cnt)) * TAU + randf_range(-0.22, 0.22)
		var spd := randf_range(2.6, 6.2)
		spawn_soft_sprite({
			"tex": "blade" if (i % 3 == 0) else "petal",
			"pos": center + Vector3(cos(ang) * 0.15, sin(ang) * 0.15, 0.30),
			"vel": Vector3(cos(ang) * spd, sin(ang) * spd + 0.85, 0.0),
			"accel": Vector3(-cos(ang) * 1.8, -2.6, 0.0),
			"curve_amp": randf_range(0.15, 0.45),
			"start_scale": Vector3(randf_range(0.14, 0.28), randf_range(0.24, 0.42), 1.0),
			"end_scale": Vector3.ONE * 0.04,
			"life": randf_range(0.45, 0.82),
			"rot_speed": randf_range(-8.5, 8.5),
			"opacity": randf_range(0.78, 0.96),
			"tint": Color(0.98, 0.99, 1.0, 1.0),
			"edge": Color(0.78, 0.92, 1.0, 1.0),
			"iridescence": 0.72,
		})
	# 3. Pearl-white illumination flash
	spawn_flash_light(center, Color(0.95, 0.98, 1.0), 2.35, 11.5, 0.42)


# --- ABILITY FOUR: SPIRIT DASH AFTERIMAGE ---

func spawn_dash_afterimage(pos: Vector3, facing_dir: float, index: int) -> void:
	if not _world_active:
		return
	var flip_x := 1.0 if facing_dir >= 0.0 else -1.0
	# Soft cyan/gold translucent silhouette & flowing light ribbon
	spawn_soft_sprite({
		"tex": "orb",
		"pos": pos + Vector3(0.0, 0.15, 0.14),
		"vel": Vector3(-flip_x * 0.8, 0.25, 0.0),
		"start_scale": Vector3(0.95, 1.45, 1.0),
		"end_scale": Vector3(0.45, 1.15, 1.0),
		"life": 0.34 - float(index) * 0.03,
		"opacity": 0.62,
		"tint": Color(0.68, 0.97, 1.0, 1.0),
		"edge": Color(1.0, 0.88, 0.56, 1.0),
		"iridescence": 0.45,
	})
	# Feather-like golden dust
	for i in range(maxi(1, int(round(2.0 * _density_mult())))):
		spawn_soft_sprite({
			"tex": "petal",
			"pos": pos + Vector3(randf_range(-0.25, 0.25), randf_range(-0.3, 0.5), 0.24),
			"vel": Vector3(-flip_x * randf_range(1.2, 2.8), randf_range(-0.2, 0.9), 0.0),
			"curve_amp": 0.5,
			"start_scale": Vector3.ONE * randf_range(0.16, 0.28),
			"end_scale": Vector3.ONE * 0.06,
			"life": randf_range(0.35, 0.60),
			"rot_speed": randf_range(-3.0, 3.0),
			"opacity": 0.78,
			"tint": Color(0.84, 0.99, 1.0, 1.0),
			"edge": Color(1.0, 0.86, 0.48, 1.0),
		})


# --- ABILITY FIVE: LIGHT EXPLOSION ---

func spawn_light_explosion_wave(center: Vector3, radius: float = 4.5) -> void:
	if not _world_active:
		return
	var sc := radius * 1.95
	# Concentric golden flower waves
	for ring_i in range(3):
		spawn_soft_sprite({
			"tex": "flower",
			"pos": center + Vector3(0.0, 0.15, 0.22 + float(ring_i) * 0.04),
			"start_scale": Vector3.ONE * (0.45 + float(ring_i) * 0.25),
			"end_scale": Vector3.ONE * (sc * (0.85 + float(ring_i) * 0.18)),
			"life": 0.58 + float(ring_i) * 0.14,
			"rot_speed": (1.4 if ring_i % 2 == 0 else -1.1),
			"opacity": 0.92 - float(ring_i) * 0.18,
			"tint": Color(1.0, 0.97, 0.82, 1.0),
			"edge": Color(1.0, 0.80, 0.36, 1.0),
			"iridescence": 0.32,
		})
	var cnt := maxi(8, int(round(18.0 * _density_mult())))
	for i in range(cnt):
		var ang := (float(i) / float(cnt)) * TAU + randf_range(-0.2, 0.2)
		var spd := randf_range(4.2, 8.8)
		spawn_soft_sprite({
			"tex": "petal" if i % 2 == 0 else "orb",
			"pos": center + Vector3(0.0, 0.15, 0.30),
			"vel": Vector3(cos(ang) * spd, sin(ang) * spd + 0.8, 0.0),
			"accel": Vector3(-cos(ang) * 3.5, -1.5, 0.0),
			"curve_amp": randf_range(0.4, 1.2),
			"start_scale": Vector3.ONE * randf_range(0.24, 0.44),
			"end_scale": Vector3.ONE * 0.08,
			"life": randf_range(0.65, 1.15),
			"rot_speed": randf_range(-4.0, 4.0),
			"opacity": randf_range(0.75, 0.96),
			"tint": Color(1.0, 0.95, 0.74, 1.0),
			"edge": Color(1.0, 0.78, 0.34, 1.0),
		})
	spawn_flash_light(center, Color(1.0, 0.90, 0.52), 2.4, 14.0, 0.65)


# --- ABILITY SIX: MOTHER'S EMBRACE ULTIMATE ---

func spawn_mother_embrace_silhouette(center: Vector3) -> void:
	if not _world_active:
		return
	# Translucent maternal silhouette unfolding luminous wings behind Lumi
	spawn_soft_sprite({
		"tex": "mother",
		"pos": center + Vector3(0.0, 1.45, -0.35),
		"vel": Vector3(0.0, 0.18, 0.0),
		"start_scale": Vector3(2.8, 3.6, 1.0),
		"end_scale": Vector3(4.2, 5.2, 1.0),
		"rot_z": 0.0,
		"rot_speed": 0.0,
		"life": 2.85,
		"fade_in": 0.22,
		"fade_out": 0.68,
		"opacity": 0.96,
		"tint": Color(1.0, 0.96, 0.94, 1.0),
		"edge": Color(1.0, 0.78, 0.84, 1.0),
		"iridescence": 0.36,
		"distortion": 0.008,
		"feather": 0.95,
	})
	# Rising golden & rose-gold petals from the ground
	var cnt := maxi(10, int(round(20.0 * _density_mult())))
	for i in range(cnt):
		spawn_soft_sprite({
			"tex": "petal",
			"pos": center + Vector3(randf_range(-4.2, 4.2), randf_range(-0.6, 0.4), randf_range(-0.3, 0.5)),
			"vel": Vector3(randf_range(-0.5, 0.5), randf_range(1.6, 3.4), 0.0),
			"curve_amp": randf_range(0.5, 1.3),
			"start_scale": Vector3.ONE * randf_range(0.22, 0.42),
			"end_scale": Vector3.ONE * 0.12,
			"life": randf_range(1.6, 2.6),
			"rot_speed": randf_range(-2.5, 2.5),
			"opacity": randf_range(0.70, 0.94),
			"tint": Color(1.0, 0.92, 0.88, 1.0),
			"edge": Color(1.0, 0.76, 0.78, 1.0),
		})
	spawn_flash_light(center + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.88, 0.84), 2.5, 16.0, 2.6)


func spawn_mother_embrace_wave(center: Vector3) -> void:
	if not _world_active:
		return
	for i in range(3):
		spawn_soft_sprite({
			"tex": "flower",
			"pos": center + Vector3(0.0, 0.6, 0.25 + float(i) * 0.05),
			"start_scale": Vector3.ONE * (1.2 + float(i) * 0.5),
			"end_scale": Vector3.ONE * (18.0 + float(i) * 4.0),
			"life": 1.15 + float(i) * 0.20,
			"rot_speed": 0.8 if i % 2 == 0 else -0.7,
			"opacity": 0.90 - float(i) * 0.20,
			"tint": Color(1.0, 0.97, 0.94, 1.0),
			"edge": Color(1.0, 0.76, 0.80, 1.0),
			"iridescence": 0.40,
		})
	# Dissolve into luminous golden butterflies
	for i in range(maxi(6, int(round(12.0 * _density_mult())))):
		spawn_purification_butterfly(center + Vector3(randf_range(-1.8, 1.8), randf_range(0.5, 2.8), 0.0), false, 0.0)


# --- DARK ENEMY PROJECTILES & INK VFX ---

func spawn_dark_projectile(
	origin: Vector3,
	vel: Vector3,
	damage: int = 1,
	radius: float = 0.55,
	life: float = 3.2,
	homing: float = 0.0,
	wave_amp: float = 0.0,
	source: Node3D = null
) -> void:
	if not _world_active or _dark_projectiles.is_empty():
		return
	var chosen: Dictionary = _dark_projectiles[0]
	for p in _dark_projectiles:
		if not bool(p["active"]):
			chosen = p
			break
	var root: Node3D = chosen["node"]
	root.global_position = origin
	root.scale = Vector3.ONE * (radius * 2.2)
	root.visible = true
	var mat: ShaderMaterial = chosen["mat"]
	if mat.shader != _shader_dark and _shader_dark != null:
		mat.shader = _shader_dark
		if _tex_cache.has("dark_ink"):
			mat.set_shader_parameter("ink_texture", _tex_cache["dark_ink"])
		mat.set_shader_parameter("opacity", 0.96)
		mat.set_shader_parameter("rim_boost", 1.15)
	mat.set_shader_parameter("time_offset", randf() * 12.0)

	chosen["active"] = true
	chosen["vel"] = vel
	chosen["age"] = 0.0
	chosen["life"] = life
	chosen["radius"] = radius
	chosen["damage"] = damage
	chosen["homing"] = homing
	chosen["wave_amp"] = wave_amp
	chosen["wave_phase"] = randf() * TAU
	chosen["trail_timer"] = 0.0
	chosen["source"] = source
	chosen["reflected"] = false
	chosen["reflect_target"] = null
	chosen["reflect_damage"] = 65.0


func spawn_dark_ink_burst(pos: Vector3, scale_mult: float = 1.0) -> void:
	if not _world_active:
		return
	var cnt := maxi(3, int(round(6.0 * _density_mult())))
	for i in range(cnt):
		var ang := (float(i) / float(cnt)) * TAU + randf_range(-0.3, 0.3)
		var spd := randf_range(1.2, 3.2) * scale_mult
		spawn_soft_sprite({
			"dark": true,
			"tex": "dark_ink",
			"pos": pos + Vector3(0.0, 0.0, 0.18),
			"vel": Vector3(cos(ang) * spd, sin(ang) * spd, 0.0),
			"curve_amp": 0.45,
			"start_scale": Vector3.ONE * (0.45 * scale_mult),
			"end_scale": Vector3.ONE * (1.15 * scale_mult),
			"life": randf_range(0.42, 0.68),
			"rot_speed": randf_range(-2.5, 2.5),
			"opacity": 0.85,
		})


# --- ENEMY PURIFICATION BUTTERFLIES ---

func spawn_purification_butterfly(origin: Vector3, seek_player: bool = true, energy_reward: float = 12.0) -> void:
	if not _world_active or _butterflies.is_empty():
		return
	var chosen: Dictionary = _butterflies[0]
	for b in _butterflies:
		if not bool(b["active"]):
			chosen = b
			break
	var mi: MeshInstance3D = chosen["node"]
	mi.global_position = origin + Vector3(0.0, 0.0, 0.25)
	var sc := randf_range(0.42, 0.64)
	mi.scale = Vector3.ONE * sc
	mi.visible = true
	chosen["active"] = true
	chosen["age"] = 0.0
	chosen["life"] = randf_range(2.6, 3.8)
	chosen["vel"] = Vector3(randf_range(-1.8, 1.8), randf_range(1.4, 2.8), 0.0)
	chosen["phase"] = randf() * TAU
	chosen["seek_player"] = seek_player
	chosen["energy_reward"] = energy_reward
	chosen["base_scale"] = sc


func spawn_silk_fragment_burst(world_pos: Vector3, impact_pos: Vector3, width: float = 2.6, height: float = 5.2) -> void:
	if not _world_active or _silk_bursts.is_empty():
		return
	var chosen: Dictionary = _silk_bursts[0]
	for sb in _silk_bursts:
		if not bool(sb["active"]):
			chosen = sb
			break
	var count := clampi(int(round(float(MAX_SILK_BURST_PARTICLES) * _density_mult())), 64, MAX_SILK_BURST_PARTICLES)
	var mmi: MultiMeshInstance3D = chosen["node"]
	var mm: MultiMesh = chosen["mm"]
	mmi.global_position = world_pos
	mmi.visible = true
	mm.visible_instance_count = count

	var orig_arr: PackedVector3Array = chosen["origin"]
	var vel_arr: PackedVector3Array = chosen["vel"]
	var ph_arr: PackedFloat32Array = chosen["phase"]
	var sz_arr: PackedFloat32Array = chosen["size"]
	var local_imp := impact_pos - world_pos
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(world_pos.x * 73.0 + world_pos.y * 41.0)) + 909
	for i in range(count):
		var ox := rng.randf_range(-width * 0.5, width * 0.5)
		var oy := rng.randf_range(0.1, height)
		var oz := rng.randf_range(-0.35, 0.35)
		var orig := Vector3(ox, oy, oz)
		orig_arr[i] = orig
		var out_dir := orig - local_imp
		if out_dir.length_squared() < 0.04:
			out_dir = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.2), rng.randf_range(-0.4, 0.4))
		out_dir = out_dir.normalized()
		vel_arr[i] = out_dir * rng.randf_range(1.1, 3.6) + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.6, 1.9), rng.randf_range(-0.3, 0.3))
		ph_arr[i] = rng.randf_range(0.0, TAU)
		sz_arr[i] = rng.randf_range(0.55, 1.45)

	chosen["origin"] = orig_arr
	chosen["vel"] = vel_arr
	chosen["phase"] = ph_arr
	chosen["size"] = sz_arr
	chosen["count"] = count
	chosen["age"] = 0.0
	chosen["life"] = 2.4
	chosen["active"] = true


# --- PER-FRAME POOLED SIMULATION ---

func _process(delta: float) -> void:
	if not _world_active or _vfx_root == null or not is_instance_valid(_vfx_root):
		return
	_time += delta
	_step_sprites(delta)
	_step_lights(delta)
	_step_spirit_orbs(delta)
	_step_dark_projectiles(delta)
	_step_butterflies(delta)
	_step_silk_bursts(delta)


func _step_silk_bursts(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var wind := ForestWind.get_wind_vector()
	var cam := get_viewport().get_camera_3d()
	for sb in _silk_bursts:
		if not bool(sb["active"]):
			continue
		var age: float = float(sb["age"]) + dt
		var life: float = float(sb["life"])
		sb["age"] = age
		var mmi: MultiMeshInstance3D = sb["node"]
		var mm: MultiMesh = sb["mm"]
		if age >= life:
			sb["active"] = false
			mmi.visible = false
			mm.visible_instance_count = 0
			continue
		if cam != null and absf(mmi.global_position.x - cam.global_position.x) > VFX_CULL_DIST_X:
			mmi.visible = false
			continue
		mmi.visible = true
		var p := clampf(age / life, 0.0, 1.0)
		var t_ease := 1.0 - pow(1.0 - p, 2.2)
		var fade := smoothstep(0.0, 0.08, p) * (1.0 - smoothstep(0.48, 1.0, p))
		var orig_arr: PackedVector3Array = sb["origin"]
		var vel_arr: PackedVector3Array = sb["vel"]
		var ph_arr: PackedFloat32Array = sb["phase"]
		var sz_arr: PackedFloat32Array = sb["size"]
		var count: int = int(sb["count"])
		for i in range(count):
			var ph := ph_arr[i]
			var swirl := Vector3(
				cos(ph + _time * 2.4) * 0.32 * t_ease,
				sin(ph * 1.3 + _time * 1.8) * 0.24 * t_ease,
				sin(ph + _time * 2.0) * 0.18 * t_ease
			)
			var pos := orig_arr[i] + vel_arr[i] * t_ease + wind * (p * 1.1) + swirl
			var twinkle := 0.72 + 0.28 * sin(_time * 12.0 + ph * 3.0)
			var sc := sz_arr[i] * lerpf(1.1, 0.25, p) * maxf(0.01, fade)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
			var col := Color(0.88, 0.94, 1.0, fade * twinkle * 0.92) if (i % 4 != 0) else Color(1.0, 0.93, 0.74, fade * twinkle * 0.88)
			mm.set_instance_color(i, col)


func _step_sprites(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for s in _sprite_pool:
		if not bool(s["active"]):
			continue
		var age: float = float(s["age"]) + delta
		var life: float = float(s["life"])
		var node: MeshInstance3D = s["node"]
		if age >= life:
			s["active"] = false
			node.visible = false
			continue
		s["age"] = age
		var t := clampf(age / life, 0.0, 1.0)
		var vel: Vector3 = s["vel"]
		var accel: Vector3 = s["accel"]
		vel += accel * delta
		s["vel"] = vel
		var curve_amp: float = float(s["curve_amp"])
		var perp := Vector3(-vel.y, vel.x, 0.0)
		if perp.length_squared() > 0.001:
			perp = perp.normalized()
		else:
			perp = Vector3(1.0, 0.0, 0.0)
		var sway := perp * (sin(age * float(s["curve_freq"]) + float(s["curve_phase"])) * curve_amp)
		node.global_position += (vel + sway) * delta
		if cam != null and absf(node.global_position.x - cam.global_position.x) > VFX_CULL_DIST_X:
			node.visible = false
			continue
		node.visible = true
		node.rotation.z += float(s["rot_speed"]) * delta
		var ease_t := 1.0 - pow(1.0 - t, 2.0)
		node.scale = (s["start_scale"] as Vector3).lerp(s["end_scale"] as Vector3, ease_t)

		var fi := float(s["fade_in"])
		var fo := float(s["fade_out"])
		var alpha_env := smoothstep(0.0, maxf(0.01, fi), t) * (1.0 - smoothstep(fo, 1.0, t))
		var mat: ShaderMaterial = s["mat"]
		mat.set_shader_parameter("opacity", alpha_env * float(s["max_opacity"]))


func _step_lights(delta: float) -> void:
	for item in _light_pool:
		if not bool(item["active"]):
			continue
		var age: float = float(item["age"]) + delta
		var life: float = float(item["life"])
		var l: OmniLight3D = item["node"]
		if age >= life:
			item["active"] = false
			l.visible = false
			l.light_energy = 0.0
			continue
		item["age"] = age
		var t := clampf(age / life, 0.0, 1.0)
		var env := sin(t * PI) if t < 0.25 else pow(1.0 - t, 1.6)
		l.light_energy = float(item["peak_energy"]) * clampf(env, 0.0, 1.0)


func _step_spirit_orbs(delta: float) -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var bosses := get_tree().get_nodes_in_group("boss_targets")
	var all_targets: Array[Node] = []
	all_targets.append_array(enemies)
	all_targets.append_array(bosses)

	for orb in _spirit_orbs:
		if not bool(orb["active"]):
			continue
		var root: Node3D = orb["node"]
		var vel: Vector3 = orb["vel"]
		var age: float = float(orb["age"]) + delta
		orb["age"] = age

		# Gentle curved homing toward target
		var target_ref: Variant = orb["target"]
		if target_ref != null and is_instance_valid(target_ref) and target_ref is Node3D:
			var tnode := target_ref as Node3D
			var is_dead := bool(tnode.get("is_purifying")) if "is_purifying" in tnode else false
			if not is_dead:
				var aim := (tnode.global_position + Vector3(0.0, 0.65, 0.0)) - root.global_position
				aim.z = 0.0
				if aim.length_squared() > 0.05:
					var desired := aim.normalized() * vel.length()
					vel = vel.lerp(desired, minf(1.0, delta * 5.2))

		# Subtle organic curved trajectory arc
		var curve_sign: float = float(orb["curve_sign"])
		var perp := Vector3(-vel.y, vel.x, 0.0).normalized()
		var curved_vel := vel + perp * (sin(age * 10.5) * 1.15 * curve_sign)
		var step := curved_vel * delta
		root.global_position += step
		root.global_position.z = 0.15
		orb["vel"] = vel
		orb["traveled"] = float(orb["traveled"]) + step.length()

		var core: MeshInstance3D = orb["core"]
		core.rotation.z += delta * 5.2
		var pulse := 1.0 + sin(age * 18.0) * 0.08
		root.scale = Vector3.ONE * (float(orb["base_scale"]) * pulse)

		# Smooth trailing golden particles
		var tt: float = float(orb["trail_timer"]) - delta
		if tt <= 0.0:
			orb["trail_timer"] = 0.045 / maxf(0.4, _density_mult())
			spawn_soft_sprite({
				"tex": "petal" if randf() > 0.5 else "orb",
				"pos": root.global_position + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), 0.0),
				"vel": -vel * 0.12 + Vector3(0.0, randf_range(0.15, 0.55), 0.0),
				"start_scale": Vector3.ONE * randf_range(0.14, 0.24),
				"end_scale": Vector3.ONE * 0.04,
				"life": randf_range(0.24, 0.38),
				"opacity": 0.72,
				"tint": Color(1.0, 0.96, 0.76, 1.0),
				"edge": Color(1.0, 0.82, 0.38, 1.0),
			})
		else:
			orb["trail_timer"] = tt

		# Hit check against enemies & boss
		var hit_something := false
		for node in all_targets:
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var n3 := node as Node3D
			if "is_purifying" in n3 and bool(n3.get("is_purifying")):
				continue
			var hit_center := n3.global_position + Vector3(0.0, 0.65, 0.0)
			if n3.has_method("get_hit_center"):
				hit_center = n3.call("get_hit_center")
			var hit_rad := 1.05
			if n3.has_method("get_hit_radius"):
				hit_rad = float(n3.call("get_hit_radius"))
			var d := Vector2(root.global_position.x - hit_center.x, root.global_position.y - hit_center.y).length()
			if d <= hit_rad:
				hit_something = true
				var kb := Vector3(signf(vel.x) * 3.8, 1.6, 0.0)
				if n3.has_method("take_combat_damage"):
					n3.call("take_combat_damage", float(orb["damage"]), root.global_position, kb, "spirit_orb")
				elif n3.has_method("repel_from"):
					n3.call("repel_from", root.global_position)
				GameState.add_ultimate(3.5)
				break

		# Also resonate puzzle flowers / crystals on Spirit Orb touch!
		if not hit_something:
			for grp in ["light_puzzle_flowers", "shadow_light_flowers", "resonance_crystals"]:
				for pnode in get_tree().get_nodes_in_group(grp):
					if pnode is Node3D and is_instance_valid(pnode):
						var pd := (pnode as Node3D).global_position.distance_to(root.global_position)
						if pd <= 1.15 and pnode.has_method("on_light_burst_hit"):
							pnode.call("on_light_burst_hit")
							hit_something = true
							break
				if hit_something:
					break

		if hit_something or float(orb["traveled"]) >= float(orb["max_dist"]) or age > 1.8:
			orb["active"] = false
			root.visible = false
			spawn_flower_impact_burst(root.global_position, 1.0 if hit_something else 0.72)
			AudioManager.play_combat_sfx_3d("orb_impact", root.global_position, "PlayerAttacks", -6.5 if hit_something else -11.0)


func _step_dark_projectiles(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	var player: Node3D = players[0] as Node3D if (not players.is_empty() and players[0] is Node3D) else null

	for p in _dark_projectiles:
		if not bool(p["active"]):
			continue
		var root: Node3D = p["node"]
		var age: float = float(p["age"]) + delta
		p["age"] = age
		var is_reflected: bool = bool(p.get("reflected", false))
		if age >= float(p["life"]):
			p["active"] = false
			root.visible = false
			if is_reflected:
				spawn_silver_reflection_burst(root.global_position)
			else:
				spawn_dark_ink_burst(root.global_position, 0.65)
			continue

		var vel: Vector3 = p["vel"]
		if is_reflected:
			# Gentle homing toward redirected enemy or crystal mechanism
			var rtarget: Variant = p.get("reflect_target", null)
			if rtarget != null and is_instance_valid(rtarget) and rtarget is Node3D:
				var rt3 := rtarget as Node3D
				var rt_dead := bool(rt3.get("is_purifying")) if "is_purifying" in rt3 else false
				if not rt_dead:
					var tpos := rt3.global_position
					if rt3.has_method("get_hit_center"):
						tpos = rt3.call("get_hit_center")
					elif rt3.is_in_group("enemies") or rt3.is_in_group("boss_targets"):
						tpos = rt3.global_position + Vector3(0.0, 0.6, 0.0)
					var to_rt := tpos - root.global_position
					to_rt.z = 0.0
					if to_rt.length_squared() > 0.05:
						vel = vel.lerp(to_rt.normalized() * vel.length(), minf(1.0, delta * 7.5))
						p["vel"] = vel
		else:
			var homing: float = float(p["homing"])
			if homing > 0.0 and player != null and is_instance_valid(player):
				var to_p := (player.global_position + Vector3(0.0, 0.35, 0.0)) - root.global_position
				to_p.z = 0.0
				if to_p.length_squared() > 0.2:
					vel = vel.lerp(to_p.normalized() * vel.length(), minf(1.0, delta * homing))
					p["vel"] = vel

		var perp := Vector3(-vel.y, vel.x, 0.0).normalized()
		var wave := Vector3.ZERO if is_reflected else perp * (sin(age * 6.0 + float(p["wave_phase"])) * float(p["wave_amp"]))
		root.global_position += (vel + wave) * delta
		root.global_position.z = 0.14 if is_reflected else 0.12
		(p["mesh"] as MeshInstance3D).rotation.z += delta * (7.5 if is_reflected else -3.2)

		# Trail particles (pearl-silver shards when reflected, dark ink otherwise)
		var tt: float = float(p["trail_timer"]) - delta
		if tt <= 0.0:
			p["trail_timer"] = (0.035 if is_reflected else 0.06) / maxf(0.4, _density_mult())
			if is_reflected:
				spawn_soft_sprite({
					"tex": "petal" if randf() > 0.45 else "orb",
					"pos": root.global_position,
					"vel": -vel * 0.12 + Vector3(0.0, randf_range(0.1, 0.45), 0.0),
					"start_scale": Vector3.ONE * randf_range(0.18, 0.32),
					"end_scale": Vector3.ONE * 0.04,
					"life": 0.32,
					"opacity": 0.88,
					"tint": Color(0.96, 0.99, 1.0, 1.0),
					"edge": Color(0.76, 0.90, 1.0, 1.0),
					"iridescence": 0.55,
				})
			else:
				spawn_soft_sprite({
					"dark": true,
					"tex": "dark_ink",
					"pos": root.global_position,
					"vel": -vel * 0.12 + Vector3(0.0, 0.25, 0.0),
					"start_scale": Vector3.ONE * (float(p["radius"]) * 1.1),
					"end_scale": Vector3.ONE * (float(p["radius"]) * 1.65),
					"life": 0.34,
					"opacity": 0.55,
				})
		else:
			p["trail_timer"] = tt

		if is_reflected:
			var hit_reflected := false
			# 1. Check interactive gameplay-plane crystal puzzle mechanisms
			for grp in ["reflection_crystals", "ch2_resonance_targets"]:
				for cnode in get_tree().get_nodes_in_group(grp):
					if not (cnode is Node3D) or not is_instance_valid(cnode):
						continue
					var c3 := cnode as Node3D
					if absf(c3.global_position.z) > 1.5:
						continue
					var cd := Vector2(root.global_position.x - c3.global_position.x, root.global_position.y - c3.global_position.y).length()
					if cd <= 1.75:
						if c3.has_method("on_silver_reflection_hit"):
							c3.call("on_silver_reflection_hit")
							hit_reflected = true
							break
						elif c3.has_method("on_resonance_pulse_hit"):
							c3.call("on_resonance_pulse_hit")
							hit_reflected = true
							break
						elif c3.has_method("on_light_burst_hit"):
							c3.call("on_light_burst_hit")
							hit_reflected = true
							break
				if hit_reflected:
					break

			# 2. Check enemies & bosses (pierces armor & damages protected weak points!)
			if not hit_reflected:
				var targets: Array[Node] = []
				targets.append_array(get_tree().get_nodes_in_group("enemies"))
				targets.append_array(get_tree().get_nodes_in_group("boss_targets"))
				for tnode in targets:
					if not (tnode is Node3D) or not is_instance_valid(tnode):
						continue
					var t3 := tnode as Node3D
					if "is_purifying" in t3 and bool(t3.get("is_purifying")):
						continue
					var hcenter := t3.global_position + Vector3(0.0, 0.65, 0.0)
					if t3.has_method("get_hit_center"):
						hcenter = t3.call("get_hit_center")
					var hrad := 1.15
					if t3.has_method("get_hit_radius"):
						hrad = float(t3.call("get_hit_radius")) + 0.25
					var td := Vector2(root.global_position.x - hcenter.x, root.global_position.y - hcenter.y).length()
					if td <= hrad:
						hit_reflected = true
						var kb := Vector3(signf(vel.x) * 7.5, 2.4, 0.0)
						var rdmg := float(p.get("reflect_damage", 65.0))
						if t3.has_method("on_silver_reflection_hit"):
							t3.call("on_silver_reflection_hit", rdmg, root.global_position, kb)
						elif t3.has_method("take_combat_damage"):
							t3.call("take_combat_damage", rdmg, root.global_position, kb, "silver_reflection")
						elif t3.has_method("repel_from"):
							t3.call("repel_from", root.global_position)
						break

			if hit_reflected:
				p["active"] = false
				root.visible = false
				spawn_silver_reflection_burst(root.global_position)
				AudioManager.play_combat_sfx_3d("silver_reflection", root.global_position, AudioManager.BUS_MAGICAL_ABILITIES, -4.0, 1.16, 0.03)
			continue

		# Player collision / Section 11 Silver Reflection interception check
		if player != null and is_instance_valid(player):
			var ppos := player.global_position + Vector3(0.0, 0.3, 0.0)
			var d := Vector2(root.global_position.x - ppos.x, root.global_position.y - ppos.y).length()
			var can_reflect := player.has_method("is_silver_reflection_window_open") and bool(player.call("is_silver_reflection_window_open"))
			var intercept_rad := float(p["radius"]) + (1.05 if can_reflect else 0.42)
			if d <= intercept_rad:
				if can_reflect and player.has_method("try_silver_reflection") and bool(player.call("try_silver_reflection", root.global_position, vel)):
					# Redirect magical projectile toward nearest crystal mechanism or enemy in facing direction!
					var p_facing := float(player.get("facing")) if "facing" in player else 1.0
					var rtarget := _find_reflection_target(root.global_position, p_facing, p.get("source", null))
					var new_dir := Vector3(p_facing, 0.08, 0.0).normalized()
					if rtarget != null and is_instance_valid(rtarget):
						var tpos := rtarget.global_position
						if rtarget.has_method("get_hit_center"):
							tpos = rtarget.call("get_hit_center")
						var to_t := tpos - root.global_position
						to_t.z = 0.0
						if to_t.length_squared() > 0.05:
							new_dir = to_t.normalized()
					var new_spd := clampf(vel.length() * 1.85, 15.5, 20.0)
					p["reflected"] = true
					p["reflect_target"] = rtarget
					p["vel"] = new_dir * new_spd
					p["age"] = 0.0
					p["life"] = 3.2
					p["homing"] = 0.0
					var mat: ShaderMaterial = p["mat"]
					if _shader_soft != null:
						mat.shader = _shader_soft
						if _tex_cache.has("orb"):
							mat.set_shader_parameter("vfx_texture", _tex_cache["orb"])
						mat.set_shader_parameter("tint_color", Color(0.98, 0.99, 1.0, 1.0))
						mat.set_shader_parameter("edge_color", Color(0.76, 0.90, 1.0, 1.0))
						mat.set_shader_parameter("iridescence", 0.65)
						mat.set_shader_parameter("opacity", 1.0)
					continue
				if d <= float(p["radius"]) + 0.42:
					p["active"] = false
					root.visible = false
					if player.has_method("take_damage"):
						player.call("take_damage", int(p["damage"]), root.global_position)
					spawn_dark_ink_burst(root.global_position, 0.95)
					AudioManager.play_combat_sfx_3d("enemy_dark_hit", root.global_position, "EnemyAttacks", -7.0)


func _find_reflection_target(origin: Vector3, facing_dir: float, orig_source: Variant) -> Node3D:
	var best: Node3D = null
	var best_score := 9999.0
	var max_range := 26.0

	# Priority 1: Unactivated gameplay-plane interactive crystal mechanisms
	for grp in ["reflection_crystals", "ch2_resonance_targets"]:
		for node in get_tree().get_nodes_in_group(grp):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var n3 := node as Node3D
			if not n3.is_visible_in_tree() or absf(n3.global_position.z) > 1.5:
				continue
			if n3.has_method("is_reflection_target_available") and not bool(n3.call("is_reflection_target_available")):
				continue
			if "is_lit" in n3 and bool(n3.get("is_lit")):
				continue
			var diff := n3.global_position - origin
			var dist := Vector2(diff.x, diff.y).length()
			if dist > max_range:
				continue
			var dir_bonus := 0.50 if (diff.x * facing_dir >= -0.8) else 1.35
			var grp_bonus := 0.72 if grp == "reflection_crystals" else 1.0
			var score := dist * dir_bonus * grp_bonus
			if score < best_score:
				best_score = score
				best = n3

	if best != null:
		return best

	# Priority 2: Living enemies or bosses (preferring facing direction or original shooter)
	var candidates: Array[Node] = []
	candidates.append_array(get_tree().get_nodes_in_group("enemies"))
	candidates.append_array(get_tree().get_nodes_in_group("boss_targets"))
	for node in candidates:
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var n3 := node as Node3D
		if "is_purifying" in n3 and bool(n3.get("is_purifying")):
			continue
		var tpos := n3.global_position + Vector3(0.0, 0.65, 0.0)
		if n3.has_method("get_hit_center"):
			tpos = n3.call("get_hit_center")
		var diff := tpos - origin
		var dist := Vector2(diff.x, diff.y).length()
		if dist > max_range:
			continue
		var dir_mult := 0.65 if (diff.x * facing_dir >= -0.5) else 1.25
		var src_bonus := 0.80 if (orig_source != null and node == orig_source) else 1.0
		var score := dist * dir_mult * src_bonus
		if score < best_score:
			best_score = score
			best = n3
	return best


func _step_butterflies(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	var player: Node3D = players[0] as Node3D if (not players.is_empty() and players[0] is Node3D) else null

	for b in _butterflies:
		if not bool(b["active"]):
			continue
		var mi: MeshInstance3D = b["node"]
		var age: float = float(b["age"]) + delta
		var life: float = float(b["life"])
		b["age"] = age
		if age >= life:
			b["active"] = false
			mi.visible = false
			continue

		var vel: Vector3 = b["vel"]
		var ph: float = float(b["phase"])
		if bool(b["seek_player"]) and player != null and is_instance_valid(player) and age > 0.45:
			var to_p := (player.global_position + Vector3(0.0, 0.45, 0.0)) - mi.global_position
			to_p.z = 0.0
			var d := to_p.length()
			if d < 0.72:
				b["active"] = false
				mi.visible = false
				var reward: float = float(b["energy_reward"])
				if reward > 0.0:
					GameState.set_energy(GameState.energy + reward)
					GameState.add_ultimate(6.0)
				spawn_soft_sprite({
					"tex": "flower",
					"pos": mi.global_position,
					"start_scale": Vector3.ONE * 0.25,
					"end_scale": Vector3.ONE * 0.95,
					"life": 0.30,
					"opacity": 0.75,
				})
				continue
			vel = vel.lerp(to_p.normalized() * 6.8, minf(1.0, delta * 4.2))
		else:
			vel.y = lerpf(vel.y, 1.35 + sin(_time * 2.5 + ph) * 0.65, minf(1.0, delta * 2.0))
			vel.x += sin(_time * 3.1 + ph) * 1.4 * delta
		b["vel"] = vel
		mi.global_position += vel * delta

		# Gentle wing flutter scaling
		var flap := 0.55 + 0.45 * absf(sin(age * 13.0 + ph))
		var bs: float = float(b["base_scale"])
		mi.scale = Vector3(bs * flap, bs, 1.0)
		mi.rotation.z = clampf(-vel.x * 0.08, -0.35, 0.35)
		var alpha := smoothstep(0.0, 0.15, age / life) * (1.0 - smoothstep(0.75, 1.0, age / life))
		(b["mat"] as ShaderMaterial).set_shader_parameter("opacity", alpha * 0.95)


func _find_aim_assist_target(origin: Vector3, facing_dir: float, max_range: float) -> Node3D:
	var best: Node3D = null
	var best_score := 9999.0
	var candidates: Array[Node] = []
	candidates.append_array(get_tree().get_nodes_in_group("enemies"))
	candidates.append_array(get_tree().get_nodes_in_group("boss_targets"))

	for node in candidates:
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		var n3 := node as Node3D
		if "is_purifying" in n3 and bool(n3.get("is_purifying")):
			continue
		var tpos := n3.global_position + Vector3(0.0, 0.65, 0.0)
		var dx := tpos.x - origin.x
		var dy := tpos.y - origin.y
		if dx * facing_dir < -0.5:
			continue
		var dist := Vector2(dx, dy).length()
		if dist > max_range:
			continue
		var score := dist + absf(dy) * 0.65
		if score < best_score:
			best_score = score
			best = n3
	return best
