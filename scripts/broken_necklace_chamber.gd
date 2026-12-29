extends Node3D
## Region 08 — The Broken Necklace: Quiet Heart Chamber of the Ancient Tree.
## Houses the buried golden piece of Lumi's mother's necklace (engraved with a
## crescent crossed by three vertical lines), soft golden light shafts, gentle
## floating memory motes, and an ancient subterranean passage that opens beneath
## the tree when the necklace glows during the Chapter 01 ending sequence.

const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const BARK_TEX_PATH := "res://assets/textures/mossy_bark.png"
const NECKLACE_TEX_PATH := "res://assets/textures/broken_necklace_closeup.png"

@export var auto_trigger_radius: float = 3.2

var _triggered: bool = false
var _player_in_zone: bool = false
var _player_ref: Node3D = null
var _time: float = 0.0

var _necklace_root: Node3D
var _necklace_sprite: Sprite3D
var _necklace_gold_mat: StandardMaterial3D
var _necklace_glow_halo: MeshInstance3D
var _necklace_halo_mat: StandardMaterial3D
var _necklace_light: OmniLight3D
var _necklace_sparkles: GPUParticles3D
var _chamber_motes: GPUParticles3D
var _chamber_ambient_light: OmniLight3D
var _light_shaft_mat: StandardMaterial3D

# Ancient passage beneath the tree
var _passage_slab_left: Node3D
var _passage_slab_right: Node3D
var _passage_glow_mesh: MeshInstance3D
var _passage_glow_mat: StandardMaterial3D
var _passage_light: OmniLight3D
var _passage_mist: GPUParticles3D
var _passage_opening: bool = false
var _passage_open_t: float = 0.0

var _glow_boost: float = 0.0
var _glow_target: float = 0.0
var _necklace_picked: bool = false


func _ready() -> void:
	add_to_group("broken_necklace_chamber")
	_build_tree_heart_alcove()
	_build_buried_necklace()
	_build_ancient_passage()
	_build_chamber_atmosphere()
	_build_trigger_area()


func get_necklace_world_position() -> Vector3:
	if _necklace_root != null and _necklace_root.is_inside_tree():
		return _necklace_root.global_position
	return global_position + Vector3(2.2, 0.16, 0.0)


func get_approach_stop_position() -> Vector3:
	var npos := get_necklace_world_position()
	return Vector3(npos.x - 1.15, global_position.y + 0.48, 0.0)


func set_necklace_picked_up(picked: bool) -> void:
	_necklace_picked = picked
	if _necklace_root != null:
		_necklace_root.visible = not picked
	if _necklace_sparkles != null:
		_necklace_sparkles.emitting = not picked


func trigger_necklace_glow(intensity: float = 1.0) -> void:
	_glow_target = clampf(intensity, 0.0, 2.5)
	if _necklace_sparkles != null:
		_necklace_sparkles.emitting = true


func open_ancient_passage() -> void:
	_passage_opening = true
	if _passage_mist != null:
		_passage_mist.emitting = true


func reset_trigger_for_replay() -> void:
	_triggered = false


func _make_bark_material() -> Material:
	var bp: Dictionary = EnvironmentConfig.get_bark_palette(1, "memory_tree")
	var sm := BarkMaterialHelper.create_root_material({
		"is_hero_tree": true,
		"albedo_tint": bp["albedo_tint"],
		"moss_albedo": bp["moss_albedo"],
		"moss_highlight": bp["moss_highlight"],
		"triplanar_scale": 0.24,
		"normal_strength": 0.24,
		"moss_amount": 0.52,
		"wetness": 0.08,
		"base_roughness": float(EnvironmentConfig.ORGANIC_MATERIALS["base_roughness_bark"]),
		"gold_rim_strength": 0.16,
		"underside_cavity_ao": 0.44,
		"humidity_moss_boost": 0.38,
	})
	if sm != null:
		return sm
	var std := StandardMaterial3D.new()
	std.albedo_color = EnvironmentConfig.CH1_DARK_EMERALD
	std.metallic = 0.0
	std.roughness = 0.92
	std.metallic_specular = 0.06
	return std


func _build_tree_heart_alcove() -> void:
	var bark_mat := _make_bark_material()
	var alcove := Node3D.new()
	alcove.name = "AncientTreeHeartAlcove"
	add_child(alcove)

	# Quiet wooden cathedral ribs curving overhead inside the ancient tree's heart
	var pillars := [
		{"pos": Vector3(-7.8, 5.2, -3.2), "rb": 1.4, "rt": 0.95, "h": 11.5, "rz": -0.14},
		{"pos": Vector3(-3.8, 5.8, -4.4), "rb": 1.2, "rt": 0.85, "h": 12.6, "rz": -0.06},
		{"pos": Vector3(3.8, 5.8, -4.4), "rb": 1.2, "rt": 0.85, "h": 12.6, "rz": 0.06},
		{"pos": Vector3(8.2, 5.2, -3.0), "rb": 1.5, "rt": 1.0, "h": 11.8, "rz": 0.16},
	]
	for p in pillars:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.bottom_radius = float(p["rb"])
		cm.top_radius = float(p["rt"])
		cm.height = float(p["h"])
		cm.radial_segments = 12
		mi.mesh = cm
		mi.material_override = bark_mat
		mi.position = p["pos"]
		mi.rotation.z = float(p["rz"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		alcove.add_child(mi)

	# Sweeping arched crown overhead framing the quiet sanctuary
	var arch := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 6.2
	tm.outer_radius = 7.8
	tm.rings = 24
	tm.ring_segments = 10
	arch.mesh = tm
	arch.material_override = bark_mat
	arch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arch.position = Vector3(0.4, 7.6, -3.4)
	arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	alcove.add_child(arch)

	# Quiet glowing approach lanterns lining the mossy entry path (-10 to -2)
	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = EnvironmentConfig.CH1_SOFT_SUNLIGHT
	lantern_mat.emission_enabled = true
	lantern_mat.emission = EnvironmentConfig.CH1_WARM_CHAMPAGNE
	lantern_mat.emission_energy_multiplier = 1.85
	lantern_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for lx in [-9.5, -5.8, -2.4, 6.4]:
		var stem := MeshInstance3D.new()
		var scm := CylinderMesh.new()
		scm.top_radius = 0.05
		scm.bottom_radius = 0.08
		scm.height = 1.15
		stem.mesh = scm
		stem.material_override = bark_mat
		stem.position = Vector3(lx, 0.56, -1.25)
		alcove.add_child(stem)

		var bud := MeshInstance3D.new()
		var bsp := SphereMesh.new()
		bsp.radius = 0.16
		bsp.height = 0.32
		bsp.radial_segments = 10
		bsp.rings = 6
		bud.mesh = bsp
		bud.material_override = lantern_mat
		bud.position = Vector3(lx, 1.18, -1.25)
		alcove.add_child(bud)

	# Soft mossy earthen mound cradling the buried golden necklace
	var mound := MeshInstance3D.new()
	var msp := SphereMesh.new()
	msp.radius = 1.35
	msp.height = 0.72
	msp.radial_segments = 16
	msp.rings = 8
	mound.mesh = msp
	mound.material_override = OrganicPlatformBuilder.get_moss_cap_material(false)
	mound.position = Vector3(2.2, 0.05, -0.05)
	mound.scale = Vector3(1.15, 0.42, 0.85)
	alcove.add_child(mound)

	# Sculpted interconnected ancient roots cradling the chamber floor & necklace mound
	if ResourceLoader.exists("res://scenes/root_system.tscn"):
		var rps: PackedScene = load("res://scenes/root_system.tscn")
		if rps != null:
			var r_inst := rps.instantiate() as Node3D
			if r_inst != null:
				r_inst.name = "ChamberCradlingRoots"
				r_inst.position = Vector3(1.8, -0.04, -1.15)
				r_inst.scale = Vector3(1.15, 0.85, 0.95)
				r_inst.set("root_archetype", "terrain_sprawl")
				r_inst.set("is_hero_root", true)
				r_inst.set("humidity", 0.72)
				r_inst.set("enable_hanging_vegetation", false)
				alcove.add_child(r_inst)


func _build_buried_necklace() -> void:
	_necklace_root = Node3D.new()
	_necklace_root.name = "BuriedGoldenNecklace"
	_necklace_root.position = Vector3(2.2, 0.22, 0.05)
	add_child(_necklace_root)

	# 3D golden base medallion partially buried at a gentle resting tilt
	_necklace_gold_mat = StandardMaterial3D.new()
	_necklace_gold_mat.albedo_color = Color(0.98, 0.82, 0.36)
	_necklace_gold_mat.metallic = 0.88
	_necklace_gold_mat.roughness = 0.24
	_necklace_gold_mat.emission_enabled = true
	_necklace_gold_mat.emission = Color(1.0, 0.84, 0.36)
	_necklace_gold_mat.emission_energy_multiplier = 0.75

	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.24
	cm.height = 0.05
	cm.radial_segments = 16
	disc.mesh = cm
	disc.material_override = _necklace_gold_mat
	disc.rotation_degrees = Vector3(68.0, 0.0, -18.0)
	disc.scale = Vector3(0.68, 1.0, 1.0) # Fractured half-medallion silhouette
	_necklace_root.add_child(disc)

	# High-detail raster sprite showing the broken golden piece & engraved crescent + 3 vertical lines
	if ResourceLoader.exists(NECKLACE_TEX_PATH):
		_necklace_sprite = Sprite3D.new()
		_necklace_sprite.texture = load(NECKLACE_TEX_PATH)
		_necklace_sprite.pixel_size = 0.00068
		_necklace_sprite.position = Vector3(0.0, 0.14, 0.06)
		_necklace_sprite.rotation_degrees = Vector3(0.0, 0.0, -10.0)
		_necklace_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		_necklace_sprite.shaded = false
		_necklace_sprite.modulate = Color(1.0, 0.96, 0.84, 0.98)
		_necklace_root.add_child(_necklace_sprite)

	# Soft warm golden halo pulsing gently above the buried necklace (kept invisible, replaced by 5-layer GoldenHalo3D)
	_necklace_glow_halo = MeshInstance3D.new()
	var hsp := SphereMesh.new()
	hsp.radius = 0.52
	hsp.height = 1.04
	hsp.radial_segments = 14
	hsp.rings = 8
	_necklace_glow_halo.mesh = hsp
	_necklace_halo_mat = StandardMaterial3D.new()
	_necklace_halo_mat.albedo_color = Color(1.0, 0.90, 0.52, 0.0)
	_necklace_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_necklace_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_necklace_halo_mat.emission_enabled = true
	_necklace_halo_mat.emission = Color(1.0, 0.86, 0.44)
	_necklace_halo_mat.emission_energy_multiplier = 1.2
	_necklace_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_necklace_glow_halo.material_override = _necklace_halo_mat
	_necklace_glow_halo.visible = false
	_necklace_glow_halo.position = Vector3(0.0, 0.18, 0.02)
	_necklace_root.add_child(_necklace_glow_halo)

	# Section 06: 5-layer Multilayered Golden Halo around the buried golden necklace
	var neck_halo := GoldenHalo3D.new()
	neck_halo.name = "NecklaceGoldenHalo"
	neck_halo.position = Vector3(0.0, 0.24, 0.06)
	_necklace_root.add_child(neck_halo)
	neck_halo.setup({
		"base_radius": 1.35,
		"base_intensity": 1.05,
		"enable_env_light": true,
		"env_light_energy": 1.35,
		"env_light_range": 10.5,
		"env_light_attenuation": 1.55,
		"env_light_offset": Vector3(0.0, 0.45, 0.72),
		"pulse_speed": 1.10,
	})

	# Gentle warm golden OmniLight illuminating the relic (layer 1 so Lumi's face isn't blown out)
	_necklace_light = OmniLight3D.new()
	_necklace_light.light_color = Color(1.0, 0.88, 0.48)
	_necklace_light.light_energy = 0.65
	_necklace_light.omni_range = 6.5
	_necklace_light.omni_attenuation = 1.4
	_necklace_light.light_cull_mask = 1
	_necklace_light.position = Vector3(0.0, 0.65, 0.75)
	_necklace_root.add_child(_necklace_light)

	# Rising tiny golden glints from the buried necklace
	_necklace_sparkles = GPUParticles3D.new()
	_necklace_sparkles.amount = 24
	_necklace_sparkles.lifetime = 2.4
	_necklace_sparkles.position = Vector3(2.2, 0.35, 0.05)
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	spm.emission_sphere_radius = 0.42
	spm.direction = Vector3(0.0, 1.0, 0.0)
	spm.spread = 28.0
	spm.initial_velocity_min = 0.18
	spm.initial_velocity_max = 0.58
	spm.gravity = Vector3(0.0, 0.12, 0.0)
	spm.scale_min = 0.025
	spm.scale_max = 0.068
	spm.color = Color(1.0, 0.92, 0.56, 0.92)
	_necklace_sparkles.process_material = spm
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.4
	pmesh.height = 0.8
	pmesh.radial_segments = 6
	pmesh.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.96, 0.76, 0.92)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.88, 0.46)
	pmat.emission_energy_multiplier = 2.6
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmesh.material = pmat
	_necklace_sparkles.draw_pass_1 = pmesh
	add_child(_necklace_sparkles)


func _build_ancient_passage() -> void:
	var passage := Node3D.new()
	passage.name = "AncientPassageBeneathTree"
	passage.position = Vector3(3.8, -0.05, -0.35)
	add_child(passage)

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.18, 0.26, 0.25)
	stone_mat.metallic = 0.0
	stone_mat.roughness = 0.88
	stone_mat.metallic_specular = 0.08

	# Carved stone rim framing the ancient passage entrance
	var rim_l := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(0.55, 0.45, 2.6)
	rim_l.mesh = rbox
	rim_l.material_override = stone_mat
	rim_l.position = Vector3(-2.3, 0.12, 0.0)
	passage.add_child(rim_l)

	var rim_r := MeshInstance3D.new()
	rim_r.mesh = rbox
	rim_r.material_override = stone_mat
	rim_r.position = Vector3(2.3, 0.12, 0.0)
	passage.add_child(rim_r)

	# Parting carved ancient root-and-stone floor slabs
	_passage_slab_left = Node3D.new()
	_passage_slab_left.position = Vector3(-1.02, 0.06, 0.0)
	passage.add_child(_passage_slab_left)

	_passage_slab_right = Node3D.new()
	_passage_slab_right.position = Vector3(1.02, 0.06, 0.0)
	passage.add_child(_passage_slab_right)

	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(2.02, 0.26, 2.2)
	var sl_mi := MeshInstance3D.new()
	sl_mi.mesh = slab_mesh
	sl_mi.material_override = stone_mat
	_passage_slab_left.add_child(sl_mi)

	var sr_mi := MeshInstance3D.new()
	sr_mi.mesh = slab_mesh
	sr_mi.material_override = stone_mat
	_passage_slab_right.add_child(sr_mi)

	# Luminous subterranean passage glow beneath the parting slabs
	_passage_glow_mesh = MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(4.2, 3.6)
	_passage_glow_mesh.mesh = pq
	_passage_glow_mesh.position = Vector3(0.0, 1.45, -0.45)
	_passage_glow_mat = StandardMaterial3D.new()
	_passage_glow_mat.albedo_color = Color(0.45, 0.96, 0.92, 0.0)
	_passage_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_passage_glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_passage_glow_mat.emission_enabled = true
	_passage_glow_mat.emission = Color(0.55, 0.98, 0.88)
	_passage_glow_mat.emission_energy_multiplier = 2.2
	_passage_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_passage_glow_mesh.material_override = _passage_glow_mat
	_passage_glow_mesh.visible = false
	passage.add_child(_passage_glow_mesh)

	_passage_light = OmniLight3D.new()
	_passage_light.light_color = Color(0.48, 0.96, 0.90)
	_passage_light.light_energy = 0.0
	_passage_light.omni_range = 12.0
	_passage_light.omni_attenuation = 1.3
	_passage_light.light_cull_mask = 1
	_passage_light.position = Vector3(0.0, 1.2, 0.8)
	passage.add_child(_passage_light)

	# Ethereal turquoise-gold mist rising from the opened ancient passage
	_passage_mist = GPUParticles3D.new()
	_passage_mist.amount = 42
	_passage_mist.lifetime = 3.0
	_passage_mist.emitting = false
	_passage_mist.position = Vector3(0.0, 0.15, -0.15)
	var mpm := ParticleProcessMaterial.new()
	mpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mpm.emission_box_extents = Vector3(1.8, 0.25, 0.8)
	mpm.direction = Vector3(0.0, 1.0, 0.0)
	mpm.spread = 22.0
	mpm.initial_velocity_min = 0.85
	mpm.initial_velocity_max = 2.1
	mpm.gravity = Vector3(0.0, 0.25, 0.0)
	mpm.scale_min = 0.06
	mpm.scale_max = 0.16
	mpm.color = Color(0.60, 0.98, 0.92, 0.85)
	_passage_mist.process_material = mpm
	var msp := SphereMesh.new()
	msp.radius = 0.35
	msp.height = 0.70
	msp.radial_segments = 6
	msp.rings = 4
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(0.68, 1.0, 0.94, 0.85)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.emission_enabled = true
	mmat.emission = Color(0.50, 0.96, 0.90)
	mmat.emission_energy_multiplier = 2.2
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	msp.material = mmat
	_passage_mist.draw_pass_1 = msp
	passage.add_child(_passage_mist)


func _build_chamber_atmosphere() -> void:
	# Soft volumetric golden sunbeam shining down onto the buried necklace
	var shaft := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(4.8, 16.0)
	shaft.mesh = qm
	shaft.position = Vector3(1.2, 7.2, -1.6)
	shaft.rotation_degrees = Vector3(0.0, 0.0, -14.0)
	_light_shaft_mat = StandardMaterial3D.new()
	_light_shaft_mat.albedo_color = Color(1.0, 0.92, 0.62, 0.13)
	_light_shaft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_light_shaft_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_light_shaft_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_light_shaft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shaft.material_override = _light_shaft_mat
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)

	_chamber_ambient_light = OmniLight3D.new()
	_chamber_ambient_light.light_color = Color(1.0, 0.92, 0.68)
	_chamber_ambient_light.light_energy = 1.05
	_chamber_ambient_light.omni_range = 16.0
	_chamber_ambient_light.omni_attenuation = 1.35
	_chamber_ambient_light.light_cull_mask = 1
	_chamber_ambient_light.position = Vector3(0.5, 5.2, 2.2)
	add_child(_chamber_ambient_light)

	# Reverent drifting golden dust motes
	_chamber_motes = GPUParticles3D.new()
	_chamber_motes.amount = 48
	_chamber_motes.lifetime = 6.5
	_chamber_motes.preprocess = 2.0
	_chamber_motes.position = Vector3(0.5, 4.0, -0.8)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(8.5, 4.5, 2.5)
	pm.direction = Vector3(0.0, 0.25, 0.0)
	pm.spread = 80.0
	pm.initial_velocity_min = 0.06
	pm.initial_velocity_max = 0.22
	pm.gravity = Vector3(0.0, 0.02, 0.0)
	pm.scale_min = 0.028
	pm.scale_max = 0.072
	pm.color = Color(1.0, 0.94, 0.68, 0.78)
	_chamber_motes.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.32
	sm.height = 0.64
	sm.radial_segments = 6
	sm.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.95, 0.74, 0.80)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.88, 0.50)
	smat.emission_energy_multiplier = 2.0
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_chamber_motes.draw_pass_1 = sm
	add_child(_chamber_motes)


func _build_trigger_area() -> void:
	var area := Area3D.new()
	area.name = "NecklaceDiscoveryArea"
	area.position = Vector3(1.5, 1.5, 0.0)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10.5, 5.5, 4.0)
	cs.shape = box
	area.add_child(cs)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	add_child(area)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_in_zone = true
		_player_ref = body
		if not _triggered and body.has_method("set_custom_interact_prompt"):
			var touch := DisplayServer.is_touchscreen_available()
			body.call("set_custom_interact_prompt", "Tap Grab or Approach the Golden Gleam" if touch else "Press [E] or Approach the Golden Gleam")


func _on_body_exited(body: Node3D) -> void:
	if body == _player_ref:
		_player_in_zone = false
		if body.has_method("set_custom_interact_prompt"):
			body.call("set_custom_interact_prompt", "")
		_player_ref = null


func _trigger_ending() -> void:
	if _triggered:
		return
	_triggered = true
	if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_method("set_custom_interact_prompt"):
		_player_ref.call("set_custom_interact_prompt", "")
	GameState.broken_necklace_cinematic_requested.emit(self)


func _process(delta: float) -> void:
	_time += delta
	_glow_boost = lerpf(_glow_boost, _glow_target, minf(1.0, delta * 1.8))

	# Gentle shimmer on the buried golden necklace
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	if _necklace_halo_mat != null:
		_necklace_halo_mat.albedo_color.a = clampf(0.22 + 0.12 * pulse + _glow_boost * 0.25, 0.0, 0.85)
		_necklace_halo_mat.emission_energy_multiplier = 1.55 + 0.45 * pulse + _glow_boost * 2.2
	if _necklace_light != null:
		_necklace_light.light_energy = 1.1 + 0.25 * pulse + _glow_boost * 1.8
	if _necklace_gold_mat != null:
		_necklace_gold_mat.emission_energy_multiplier = 0.72 + 0.24 * pulse + _glow_boost * 2.0
	if _light_shaft_mat != null:
		_light_shaft_mat.albedo_color.a = clampf(0.12 + 0.03 * sin(_time * 1.1) + _glow_boost * 0.10, 0.0, 0.42)
	if _chamber_ambient_light != null:
		_chamber_ambient_light.light_energy = 1.05 + _glow_boost * 0.75

	# Smoothly part the ancient passage slabs beneath the tree
	if _passage_opening and _passage_open_t < 1.0:
		_passage_open_t = minf(1.0, _passage_open_t + delta * 0.38)
		var ease_t := _passage_open_t * _passage_open_t * (3.0 - 2.0 * _passage_open_t)
		if _passage_slab_left != null:
			_passage_slab_left.position.x = lerpf(-1.02, -3.15, ease_t)
			_passage_slab_left.position.y = lerpf(0.06, -0.08, ease_t)
		if _passage_slab_right != null:
			_passage_slab_right.position.x = lerpf(1.02, 3.15, ease_t)
			_passage_slab_right.position.y = lerpf(0.06, -0.08, ease_t)
		if _passage_glow_mesh != null:
			_passage_glow_mesh.visible = ease_t > 0.05
		if _passage_glow_mat != null:
			_passage_glow_mat.albedo_color.a = ease_t * 0.68
		if _passage_light != null:
			_passage_light.light_energy = ease_t * 2.25

	# Check player proximity or explicit interact inside the quiet chamber
	if not _triggered and _player_in_zone and _player_ref != null and is_instance_valid(_player_ref):
		var dist := absf(_player_ref.global_position.x - get_necklace_world_position().x)
		if dist <= auto_trigger_radius or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("move_up"):
			_trigger_ending()
