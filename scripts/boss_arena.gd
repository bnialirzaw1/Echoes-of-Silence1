extends Node3D
## Circular Forest Sanctuary Boss Arena (Section 17).
## Features elevated natural mossy platforms (temporarily collapsible in Phase 3),
## golden sacred flowers (safe zones in Phase 2), reflective shallow water,
## volumetric moonlight, and a sealed ancient root passage leading to Region 08
## that opens permanently when The Cursed Guardian is purified.

var boss: CursedGuardianBoss
var _exit_barrier: StaticBody3D
var _exit_barrier_visual: Node3D
var _trigger_area: Area3D
var _moonlight: OmniLight3D
var _poison_mesh: MeshInstance3D
var _poison_timer: float = 0.0
var _poison_x: float = 0.0
var _poison_half_w: float = 3.5
var _elevated_platforms: Array[Dictionary] = []
var _sacred_flowers: Array[Node3D] = []
var _encounter_started: bool = false


func _ready() -> void:
	add_to_group("boss_arena")
	_build_arena_environment()
	_build_boss_and_trigger()
	if GameState.boss_cursed_guardian_defeated:
		open_exit_passage()


func _build_arena_environment() -> void:
	# Elevated natural mossy platforms for vertical jumping & aerial dodging
	var plat_specs := [
		Vector3(-9.5, 3.6, 0.0),
		Vector3(0.0, 6.2, 0.0),
		Vector3(9.5, 3.6, 0.0),
	]
	var plat_mat: Material = OrganicPlatformBuilder.get_platform_bark_material(false, EnvironmentConfig.CH1_NATURAL_MOSS, false)
	if plat_mat == null:
		var fb := StandardMaterial3D.new()
		fb.albedo_color = EnvironmentConfig.CH1_DARK_EMERALD
		fb.metallic = 0.0
		fb.roughness = 0.92
		plat_mat = fb

	for idx in range(plat_specs.size()):
		var sb := StaticBody3D.new()
		sb.name = "ArenaPlat_%d" % idx
		sb.position = plat_specs[idx]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(5.2, 0.65, 2.4)
		cs.shape = box
		sb.add_child(cs)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(5.0, 0.56, 2.2)
		mi.mesh = bm
		mi.material_override = plat_mat
		mi.visible = false # Replaced visually by OrganicPlatformBuilder rounded moss/soil formation
		sb.add_child(mi)
		add_child(sb)
		OrganicPlatformBuilder.dress_platform(sb, 2.6, 1.2, false, idx * 41 + 17, 0.68)
		TerrainGroundingHelper.build_suspended_platform_root_support(sb, 2.3, false, idx * 59 + 11)
		_elevated_platforms.append({"body": sb, "col": cs, "mesh": mi, "collapse_timer": 0.0})

	# Volumetric moonlight & arena atmosphere light harmonized with Chapter 01 palette
	_moonlight = OmniLight3D.new()
	_moonlight.light_color = EnvironmentConfig.CH1_SOFT_TURQUOISE.lerp(EnvironmentConfig.CH1_SOFT_SUNLIGHT, 0.25)
	_moonlight.light_energy = 1.65
	_moonlight.omni_range = 28.0
	_moonlight.position = Vector3(0.0, 12.0, 3.5)
	_moonlight.light_cull_mask = 1
	add_child(_moonlight)

	# Temporary poisonous ground hazard visual (Phase 2)
	_poison_mesh = MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(7.5, 0.55)
	_poison_mesh.mesh = pq
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.45, 0.14, 0.56, 0.72)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.emission_enabled = true
	pm.emission = Color(0.55, 0.16, 0.68)
	pm.emission_energy_multiplier = 2.2
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_poison_mesh.material_override = pm
	_poison_mesh.position = Vector3(0.0, 0.25, 0.35)
	_poison_mesh.visible = false
	add_child(_poison_mesh)

	# Two Sacred Flowers (reuse ShadowLightFlower scene so Lumi can activate safe zones in Phase 2!)
	if ResourceLoader.exists("res://scenes/shadow_light_flower.tscn"):
		var fl_ps: PackedScene = load("res://scenes/shadow_light_flower.tscn")
		if fl_ps != null:
			for fx in [-10.5, 10.5]:
				var fl := fl_ps.instantiate() as Node3D
				fl.position = Vector3(fx, 0.1, 0.0)
				add_child(fl)
				_sacred_flowers.append(fl)

	# Sealed Ancient Root Passage blocking Region 08 until Cursed Guardian is purified
	_exit_barrier = StaticBody3D.new()
	_exit_barrier.name = "BossExitBarrier"
	_exit_barrier.position = Vector3(17.5, 4.5, 0.0)
	var bcs := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(1.8, 12.0, 4.0)
	bcs.shape = bbox
	_exit_barrier.add_child(bcs)

	_exit_barrier_visual = Node3D.new()
	var bp: Dictionary = EnvironmentConfig.get_bark_palette(1, "shadow_forest")
	var bmat: Material = BarkMaterialHelper.create_root_material({
		"albedo_tint": bp["albedo_tint_std"],
		"moss_albedo": bp["moss_albedo"],
		"moss_highlight": bp["moss_highlight"],
		"base_roughness": float(EnvironmentConfig.ORGANIC_MATERIALS["base_roughness_root"]),
		"moss_amount": 0.60,
	})
	if bmat == null:
		var bfb := StandardMaterial3D.new()
		bfb.albedo_color = EnvironmentConfig.CH1_DARK_EMERALD
		bfb.metallic = 0.0
		bfb.roughness = 0.94
		bmat = bfb
	for i in range(3):
		var rmi := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.bottom_radius = 0.45
		rc.top_radius = 0.32
		rc.height = 10.5
		rmi.mesh = rc
		rmi.material_override = bmat
		rmi.position = Vector3(0.0, 0.0, -0.6 + float(i) * 0.6)
		rmi.rotation.z = -0.12 + float(i) * 0.12
		_exit_barrier_visual.add_child(rmi)
	_exit_barrier.add_child(_exit_barrier_visual)
	add_child(_exit_barrier)


func _build_boss_and_trigger() -> void:
	boss = CursedGuardianBoss.new()
	boss.name = "CursedGuardianBoss"
	boss.position = Vector3(4.5, 0.0, 0.0)
	add_child(boss)
	boss.phase_changed.connect(_on_boss_phase_changed)
	boss.arena_collapse_platforms_requested.connect(_on_collapse_platforms)
	boss.arena_poison_ground_requested.connect(_on_poison_ground)

	_trigger_area = Area3D.new()
	_trigger_area.name = "BossIntroTrigger"
	_trigger_area.position = Vector3(-5.0, 3.0, 0.0)
	var tcs := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(14.0, 10.0, 4.0)
	tcs.shape = tbox
	_trigger_area.add_child(tcs)
	_trigger_area.body_entered.connect(_on_trigger_entered)
	add_child(_trigger_area)


func _on_trigger_entered(body: Node3D) -> void:
	if _encounter_started or GameState.boss_cursed_guardian_defeated:
		return
	if body.is_in_group("player") and boss != null:
		_encounter_started = true
		boss.start_encounter()


func _on_boss_phase_changed(new_phase: int) -> void:
	if _moonlight == null:
		return
	if new_phase == 2:
		_moonlight.light_color = Color(0.58, 0.36, 0.88)
		_moonlight.light_energy = 1.9
	elif new_phase == 3:
		_moonlight.light_color = Color(0.76, 0.34, 0.68)
		_moonlight.light_energy = 2.2


func _on_collapse_platforms() -> void:
	# Temporarily collapse side platforms in Phase 3 for 3.2s, then restore cleanly
	for idx in [0, 2]:
		var p: Dictionary = _elevated_platforms[idx]
		p["collapse_timer"] = 3.2
		(p["col"] as CollisionShape3D).set_deferred("disabled", true)
		var body_node := p["body"] as Node3D
		var vis_node := body_node.get_node_or_null("NaturalPlatformVisual") as Node3D
		if vis_node != null:
			vis_node.visible = false
		var sup_node := body_node.get_node_or_null("NaturalRootSupports") as Node3D
		if sup_node != null:
			sup_node.visible = false
		CombatVFX.spawn_dark_ink_burst(body_node.global_position, 1.3)


func _on_poison_ground(x_center: float, width: float, duration: float) -> void:
	_poison_x = x_center
	_poison_half_w = width * 0.5
	_poison_timer = duration
	if _poison_mesh != null:
		_poison_mesh.global_position = Vector3(x_center, global_position.y + 0.28, 0.35)
		_poison_mesh.visible = true


func open_exit_passage() -> void:
	if _exit_barrier != null and is_instance_valid(_exit_barrier):
		_exit_barrier.queue_free()
		_exit_barrier = null
	if _moonlight != null:
		_moonlight.light_color = EnvironmentConfig.CH1_WARM_CHAMPAGNE
		_moonlight.light_energy = 2.1
	# Bloom sacred flowers & restore golden forest light
	for fl in _sacred_flowers:
		if is_instance_valid(fl) and fl.has_method("on_light_burst_hit"):
			fl.call("on_light_burst_hit")


func _process(delta: float) -> void:
	# Restore temporarily collapsed platforms
	for p in _elevated_platforms:
		var ct: float = float(p["collapse_timer"])
		if ct > 0.0:
			ct -= delta
			p["collapse_timer"] = ct
			if ct <= 0.0:
				(p["col"] as CollisionShape3D).disabled = false
				var body_node := p["body"] as Node3D
				var vis_node := body_node.get_node_or_null("NaturalPlatformVisual") as Node3D
				if vis_node != null:
					vis_node.visible = true
				var sup_node := body_node.get_node_or_null("NaturalRootSupports") as Node3D
				if sup_node != null:
					sup_node.visible = true

	# Temporary poisonous ground check (Phase 2)
	if _poison_timer > 0.0:
		_poison_timer -= delta
		if _poison_timer <= 0.0 and _poison_mesh != null:
			_poison_mesh.visible = false
		else:
			var players := get_tree().get_nodes_in_group("player")
			if not players.is_empty() and players[0] is Node3D:
				var pl := players[0] as Node3D
				if absf(pl.global_position.x - _poison_x) < _poison_half_w and pl.global_position.y < global_position.y + 1.1:
					# Sacred flower safe zones protect Lumi from poisonous ground
					var in_safe := false
					for fl in _sacred_flowers:
						if is_instance_valid(fl) and fl.get("is_lit") == true and pl.global_position.distance_to(fl.global_position) < 5.5:
							in_safe = true
							break
					if not in_safe and pl.has_method("take_damage"):
						pl.call("take_damage", 1, Vector3(_poison_x, global_position.y, 0.0))
