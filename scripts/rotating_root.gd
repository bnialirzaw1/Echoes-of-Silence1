extends Node3D
## Rotating Ancient Root Wheel (Region 05 — The Hanging Root Valley).
## A massive gnarled mossy root hub turning steadily with radial root arms that
## carry level-keeping mossy platform carriages (AnimatableBody3D) so Lumi can
## ride smoothly upward, across, and leap between rotating root wheels.

const WET_MOSS_SHADER_PATH := "res://assets/shaders/wet_moss_root.gdshader"
const VINES_PATH := "res://assets/models/hanging_vines.glb"
const FLOWER_PATH := "res://assets/models/glowing_flower.glb"

@export var radius: float = 3.2
@export var angular_speed: float = 0.55
@export var platform_count: int = 4
@export var platform_width: float = 2.25
@export var start_angle: float = 0.0
@export var glow_color: Color = Color(0.24, 0.94, 0.92)

var _angle: float = 0.0
var _hub_pivot: Node3D
var _carriages: Array[Dictionary] = []
var _hub_light: OmniLight3D


func _ready() -> void:
	_angle = start_angle
	_build_root_wheel()
	_update_carriage_positions(0.0)


func _build_root_wheel() -> void:
	var bark_mat := _create_bark_material()

	# Rotating organic root hub & twisted spokes
	_hub_pivot = Node3D.new()
	_hub_pivot.name = "RootHubPivot"
	add_child(_hub_pivot)

	# Central ancient root core
	var core := MeshInstance3D.new()
	core.name = "RootCore"
	var core_mesh := CylinderMesh.new()
	core_mesh.top_radius = 0.62
	core_mesh.bottom_radius = 0.72
	core_mesh.height = 1.15
	core_mesh.radial_segments = 10
	core.mesh = core_mesh
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core.material_override = bark_mat
	_hub_pivot.add_child(core)

	# Glowing cyan-emerald sap rune ring on the hub
	var rune_ring := MeshInstance3D.new()
	rune_ring.name = "SapRuneRing"
	var tmesh := TorusMesh.new()
	tmesh.inner_radius = 0.36
	tmesh.outer_radius = 0.50
	tmesh.rings = 18
	tmesh.ring_segments = 8
	rune_ring.mesh = tmesh
	rune_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rune_ring.position = Vector3(0.0, 0.0, 0.58)
	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = glow_color
	rune_mat.emission_enabled = true
	rune_mat.emission = glow_color
	rune_mat.emission_energy_multiplier = 2.1
	rune_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rune_ring.material_override = rune_mat
	_hub_pivot.add_child(rune_ring)

	# Inner woven root ring for rich silhouette
	var outer_ring := MeshInstance3D.new()
	outer_ring.name = "RootRing"
	var ormesh := TorusMesh.new()
	ormesh.inner_radius = radius * 0.56
	ormesh.outer_radius = radius * 0.66
	ormesh.rings = 22
	ormesh.ring_segments = 8
	outer_ring.mesh = ormesh
	outer_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer_ring.position = Vector3(0.0, 0.0, -0.32)
	outer_ring.material_override = bark_mat
	_hub_pivot.add_child(outer_ring)

	# Radial gnarled root spokes
	var spoke_mesh := CylinderMesh.new()
	spoke_mesh.top_radius = 0.14
	spoke_mesh.bottom_radius = 0.24
	spoke_mesh.height = radius
	spoke_mesh.radial_segments = 7

	var count := maxi(2, platform_count)
	for i in range(count):
		var a := float(i) * TAU / float(count)
		var spoke := MeshInstance3D.new()
		spoke.name = "RootSpoke_%d" % i
		spoke.mesh = spoke_mesh
		spoke.material_override = bark_mat
		spoke.position = Vector3(cos(a) * radius * 0.5, sin(a) * radius * 0.5, -0.26)
		spoke.rotation.z = a - PI * 0.5
		_hub_pivot.add_child(spoke)

	# Level-keeping mossy platform carriages (AnimatableBody3D with sync_to_physics)
	var plat_mesh := BoxMesh.new()
	plat_mesh.size = Vector3(platform_width, 0.46, 1.55)
	var moss_cap_mesh := BoxMesh.new()
	moss_cap_mesh.size = Vector3(platform_width * 0.96, 0.14, 1.48)
	var moss_cap_mat := StandardMaterial3D.new()
	moss_cap_mat.albedo_color = Color(0.24, 0.58, 0.36)
	moss_cap_mat.emission_enabled = true
	moss_cap_mat.emission = Color(0.20, 0.72, 0.56)
	moss_cap_mat.emission_energy_multiplier = 0.24
	moss_cap_mat.metallic = 0.0
	moss_cap_mat.roughness = 0.98
	moss_cap_mat.metallic_specular = 0.04

	var vine_ps: PackedScene = load(VINES_PATH) if ResourceLoader.exists(VINES_PATH) else null
	var flower_ps: PackedScene = load(FLOWER_PATH) if ResourceLoader.exists(FLOWER_PATH) else null

	for i in range(count):
		var body := AnimatableBody3D.new()
		body.name = "RootCarriage_%d" % i
		body.sync_to_physics = true

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(platform_width, 0.48, 1.6)
		col.shape = shape
		col.position = Vector3(0.0, -0.24, 0.0)
		body.add_child(col)

		var base_mi := MeshInstance3D.new()
		base_mi.mesh = plat_mesh
		base_mi.material_override = bark_mat
		base_mi.position = Vector3(0.0, -0.25, 0.0)
		body.add_child(base_mi)

		var cap_mi := MeshInstance3D.new()
		cap_mi.mesh = moss_cap_mesh
		cap_mi.material_override = moss_cap_mat
		cap_mi.position = Vector3(0.0, -0.02, 0.0)
		body.add_child(cap_mi)

		if vine_ps != null:
			var v := vine_ps.instantiate() as Node3D
			if v != null:
				v.position = Vector3(0.0, -0.42, -0.20)
				v.scale = Vector3(0.45, 0.52, 0.45)
				body.add_child(v)

		if flower_ps != null and (i % 2 == 0):
			var fl := flower_ps.instantiate() as Node3D
			if fl != null:
				fl.position = Vector3(platform_width * 0.34 * (1.0 if i == 0 else -1.0), 0.04, -0.35)
				fl.scale = Vector3(0.60, 0.60, 0.60)
				body.add_child(fl)

		add_child(body)
		_carriages.append({
			"body": body,
			"angle_offset": float(i) * TAU / float(count),
		})

	_hub_light = OmniLight3D.new()
	_hub_light.light_color = glow_color
	_hub_light.light_energy = 0.85
	_hub_light.omni_range = radius * 2.8
	_hub_light.light_cull_mask = 1
	_hub_light.position = Vector3(0.0, 0.0, 1.4)
	add_child(_hub_light)


func _create_bark_material() -> Material:
	var sm := BarkMaterialHelper.create_root_material({
		"is_hero_tree": false,
		"albedo_tint": Color(0.68, 0.78, 0.64),
		"triplanar_scale": 0.38,
		"normal_strength": 0.28,
		"moss_amount": 0.62,
		"wetness": 0.08,
		"base_roughness": 0.92,
		"caustic_strength": 0.06,
		"cyan_bounce_strength": 0.10,
		"gold_rim_strength": 0.12,
		"underside_cavity_ao": 0.52,
		"humidity_moss_boost": 0.45,
	})
	if sm != null:
		return sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.38, 0.28)
	mat.metallic = 0.0
	mat.roughness = 0.92
	mat.metallic_specular = 0.06
	return mat


func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - global_position.x) > 52.0:
		return
	_angle = fmod(_angle + angular_speed * delta, TAU)
	_update_carriage_positions(delta)


func _update_carriage_positions(_delta: float) -> void:
	if _hub_pivot != null:
		_hub_pivot.rotation.z = _angle
	for c in _carriages:
		var body: AnimatableBody3D = c["body"]
		if not is_instance_valid(body):
			continue
		var a: float = _angle + float(c["angle_offset"])
		var target_local := Vector3(cos(a) * radius, sin(a) * radius, 0.0)
		body.position = target_local
		body.rotation = Vector3.ZERO
