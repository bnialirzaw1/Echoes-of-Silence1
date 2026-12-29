class_name Ch2ArachnaMechanics
extends RefCounted
## Section 24: Modular Arena & Attack Entities for Final Boss — Arachna («آراخنا؛ ملکه عنکبوت‌های سایه‌ای»).
## Provides readable, fairly telegraphed, WebGL2-performant entities across all 4 phases:
## - Phase 1: Illuminated Silk Anchors, Sweeping Silk Blades, Falling Cocoons, Elastic Thread Traps, Ground-Piercing Spikes
## - Phase 2: Vertical Silk Lances, Collapsible Arena Sections
## - Phase 3: Spectral Duplicates (distinguishable via Memory Vision)
## - Phase 4: Expanding Dark Energy Waves, Falling Crystal Fragments, Temporary Disappearing Platforms


# ==============================================================================
# PHASE 1: ILLUMINATED SILK ANCHOR (Destroy to expose Arachna's weak point)
# ==============================================================================
class ArachnaSilkAnchor extends Node3D:
	signal anchor_destroyed(anchor: Node3D)

	var max_hp: float = 42.0
	var hp: float = 42.0
	var is_purifying: bool = false
	var boss_ref: Node3D = null

	var _core: MeshInstance3D
	var _ring: MeshInstance3D
	var _tether: MeshInstance3D
	var _core_mat: StandardMaterial3D
	var _tether_mat: StandardMaterial3D
	var _hp_bar_fill: MeshInstance3D
	var _time: float = 0.0
	var _hit_flash: float = 0.0

	func _ready() -> void:
		add_to_group("boss_targets")
		add_to_group("resonance_crystals")
		add_to_group("arachna_anchors")

		_core_mat = StandardMaterial3D.new()
		_core_mat.albedo_color = Color(0.94, 0.90, 1.0)
		_core_mat.emission_enabled = true
		_core_mat.emission = Color(0.86, 0.72, 1.0)
		_core_mat.emission_energy_multiplier = 2.8
		_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_core = MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.95, 1.55, 0.95)
		_core.mesh = pm
		_core.material_override = _core_mat
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_core)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.85
		tm.outer_radius = 0.98
		tm.rings = 24
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.92, 0.65, 0.88)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.88, 0.56)
		rmat.emission_energy_multiplier = 2.4
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = rmat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)

		# Mini floating HP indicator above anchor
		var bar_bg := MeshInstance3D.new()
		var bgm := BoxMesh.new()
		bgm.size = Vector3(1.4, 0.12, 0.05)
		bar_bg.mesh = bgm
		bar_bg.position = Vector3(0.0, 1.25, 0.1)
		var bg_mat := StandardMaterial3D.new()
		bg_mat.albedo_color = Color(0.06, 0.05, 0.12, 0.85)
		bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bar_bg.material_override = bg_mat
		add_child(bar_bg)

		_hp_bar_fill = MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(1.32, 0.08, 0.06)
		_hp_bar_fill.mesh = fm
		_hp_bar_fill.position = Vector3(0.0, 1.25, 0.12)
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(1.0, 0.90, 0.58)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.85, 0.45)
		fmat.emission_energy_multiplier = 2.2
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hp_bar_fill.material_override = fmat
		add_child(_hp_bar_fill)

		# Glowing silver silk tether connecting anchor to Arachna
		_tether_mat = StandardMaterial3D.new()
		_tether_mat.albedo_color = Color(0.90, 0.92, 1.0, 0.72)
		_tether_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tether_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_tether_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_tether_mat.emission_enabled = true
		_tether_mat.emission = Color(0.78, 0.72, 1.0)
		_tether_mat.emission_energy_multiplier = 2.2
		_tether_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_tether = MeshInstance3D.new()
		var tcy := CylinderMesh.new()
		tcy.top_radius = 0.045
		tcy.bottom_radius = 0.045
		tcy.height = 1.0
		tcy.radial_segments = 6
		_tether.mesh = tcy
		_tether.material_override = _tether_mat
		_tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_tether)

	func get_hit_center() -> Vector3:
		return global_position

	func get_hit_radius() -> float:
		return 1.25

	func on_light_burst_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		take_combat_damage(26.0, global_position, Vector3.ZERO, "light_burst")

	func on_resonance_pulse_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		take_combat_damage(32.0, global_position, Vector3.ZERO, "resonance_pulse")

	func on_silver_reflection_hit(amount: float, hit_pos: Vector3, _kb: Vector3) -> void:
		take_combat_damage(maxf(amount, 45.0), hit_pos, Vector3.ZERO, "silver_reflection")

	func take_combat_damage(amount: float, _hit_pos: Vector3, _kb: Vector3, _source: String) -> void:
		if is_purifying:
			return
		hp = maxf(0.0, hp - amount)
		_hit_flash = 1.0
		AudioManager.play_sfx("crystal_chime", -5.5, 1.15 + (1.0 - hp / max_hp) * 0.28)
		CombatVFX.spawn_flower_impact_burst(global_position, 0.85, Color(0.92, 0.90, 1.0, 1.0))
		if hp <= 0.0:
			is_purifying = true
			AudioManager.play_sfx("unlock", -3.5, 1.22)
			CombatVFX.spawn_light_explosion_wave(global_position, 3.8)
			CombatVFX.spawn_purification_butterfly(global_position, true, 12.0)
			anchor_destroyed.emit(self)
			queue_free()

	func _process(delta: float) -> void:
		_time += delta
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.5)
		if _core != null:
			_core.rotation.y += delta * 2.0
			_core.position.y = sin(_time * 3.1) * 0.14
			_core_mat.emission = Color(0.86, 0.72, 1.0).lerp(Color(1.0, 0.96, 0.80), _hit_flash)
		if _ring != null:
			_ring.rotation.z -= delta * 1.8
			var sc := 1.0 + sin(_time * 4.2) * 0.08 + _hit_flash * 0.25
			_ring.scale = Vector3.ONE * sc
		if _hp_bar_fill != null:
			var r := clampf(hp / maxf(max_hp, 1.0), 0.001, 1.0)
			_hp_bar_fill.scale.x = r
			_hp_bar_fill.position.x = -(1.0 - r) * 0.66
		if _tether != null and boss_ref != null and is_instance_valid(boss_ref):
			var target_w := boss_ref.global_position + Vector3(0.0, 3.6, 0.0)
			if boss_ref.has_method("get_hit_center"):
				target_w = boss_ref.call("get_hit_center")
			var diff := target_w - global_position
			var dist := diff.length()
			if dist > 0.15:
				_tether.visible = true
				_tether.global_position = global_position + diff * 0.5
				var up_dir := diff / dist
				var right_dir := up_dir.cross(Vector3(0.0, 0.0, 1.0))
				if right_dir.length_squared() < 0.001:
					right_dir = Vector3.RIGHT
				else:
					right_dir = right_dir.normalized()
				var fwd_dir := right_dir.cross(up_dir).normalized()
				_tether.global_basis = Basis(right_dir, up_dir, fwd_dir)
				_tether.scale = Vector3(1.0 + _hit_flash * 0.8, dist, 1.0)
			else:
				_tether.visible = false


# ==============================================================================
# PHASE 1 & 4: SWEEPING SILK ATTACK (Telegraphed horizontal ribbon slash)
# ==============================================================================
class ArachnaSweepingSilk extends Node3D:
	var start_x: float = 2660.0
	var end_x: float = 2600.0
	var sweep_y: float = 12.8
	var warn_duration: float = 0.78
	var sweep_duration: float = 0.82
	var damage: int = 1

	var _age: float = 0.0
	var _hit_player: bool = false
	var _warn_mesh: MeshInstance3D
	var _warn_mat: StandardMaterial3D
	var _blade_mesh: MeshInstance3D
	var _blade_mat: StandardMaterial3D

	func _ready() -> void:
		var span := absf(end_x - start_x)
		var mid_x := (start_x + end_x) * 0.5

		_warn_mat = StandardMaterial3D.new()
		_warn_mat.albedo_color = Color(0.95, 0.76, 1.0, 0.36)
		_warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warn_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_warn_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_warn_mat.emission_enabled = true
		_warn_mat.emission = Color(0.92, 0.64, 1.0)
		_warn_mat.emission_energy_multiplier = 2.0
		_warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_warn_mesh = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(maxf(span, 2.0), 0.24, 0.3)
		_warn_mesh.mesh = bm
		_warn_mesh.position = Vector3(mid_x, sweep_y, 0.2)
		_warn_mesh.material_override = _warn_mat
		_warn_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_warn_mesh)

		_blade_mat = StandardMaterial3D.new()
		_blade_mat.albedo_color = Color(0.94, 0.90, 1.0, 0.92)
		_blade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blade_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_blade_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_blade_mat.emission_enabled = true
		_blade_mat.emission = Color(0.84, 0.56, 1.0)
		_blade_mat.emission_energy_multiplier = 3.2
		_blade_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_blade_mesh = MeshInstance3D.new()
		var slm := BoxMesh.new()
		slm.size = Vector3(4.6, 0.85, 0.45)
		_blade_mesh.mesh = slm
		_blade_mesh.position = Vector3(start_x, sweep_y, 0.22)
		_blade_mesh.material_override = _blade_mat
		_blade_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_blade_mesh.visible = false
		add_child(_blade_mesh)

	func _process(delta: float) -> void:
		_age += delta
		if _age < warn_duration:
			var pulse := 0.5 + 0.5 * sin(_age * 24.0)
			_warn_mat.albedo_color.a = 0.22 + pulse * 0.34
			return
		var st := (_age - warn_duration) / maxf(sweep_duration, 0.1)
		if st >= 1.0:
			queue_free()
			return
		_warn_mesh.visible = false
		_blade_mesh.visible = true
		var cur_x := lerpf(start_x, end_x, smoothstep(0.0, 1.0, st))
		_blade_mesh.position = Vector3(cur_x, sweep_y, 0.22)
		_blade_mat.albedo_color.a = (1.0 - smoothstep(0.78, 1.0, st)) * 0.92

		if not _hit_player:
			var players := get_tree().get_nodes_in_group("player")
			if players.size() > 0 and players[0] is Node3D:
				var p := players[0] as Node3D
				var ppos := p.global_position + Vector3(0.0, 0.4, 0.0)
				if absf(ppos.x - cur_x) <= 2.35 and absf(ppos.y - sweep_y) <= 0.72:
					_hit_player = true
					if p.has_method("take_damage"):
						p.call("take_damage", damage, Vector3(cur_x, sweep_y, 0.0))


# ==============================================================================
# PHASE 1: FALLING COCOON PROJECTILE (Overhead warning -> falling cocoon -> burst)
# ==============================================================================
class ArachnaFallingCocoon extends Node3D:
	var drop_x: float = 2640.0
	var start_y: float = 23.5
	var floor_y: float = 12.1
	var warn_duration: float = 0.80
	var boss_ref: Node3D = null

	var _age: float = 0.0
	var _vel_y: float = 0.0
	var _falling: bool = false
	var _cocoon: MeshInstance3D
	var _reticle: MeshInstance3D
	var _reticle_mat: StandardMaterial3D

	func _ready() -> void:
		_reticle_mat = StandardMaterial3D.new()
		_reticle_mat.albedo_color = Color(0.95, 0.76, 1.0, 0.55)
		_reticle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_reticle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_reticle_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_reticle_mat.emission_enabled = true
		_reticle_mat.emission = Color(0.88, 0.56, 1.0)
		_reticle_mat.emission_energy_multiplier = 2.4
		_reticle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_reticle = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.85
		tm.outer_radius = 1.05
		_reticle.mesh = tm
		_reticle.position = Vector3(drop_x, floor_y + 0.12, 0.15)
		_reticle.material_override = _reticle_mat
		_reticle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_reticle)

		_cocoon = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.56
		sp.height = 1.38
		_cocoon.mesh = sp
		_cocoon.position = Vector3(drop_x, start_y, 0.12)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.82, 0.76, 0.96, 0.90)
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.emission_enabled = true
		cmat.emission = Color(0.68, 0.42, 0.98)
		cmat.emission_energy_multiplier = 2.2
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cocoon.material_override = cmat
		_cocoon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cocoon)

	func _process(delta: float) -> void:
		_age += delta
		if not _falling:
			var sc := 0.85 + 0.22 * sin(_age * 20.0)
			_reticle.scale = Vector3(sc, 1.0, sc)
			_cocoon.position.y = start_y + sin(_age * 16.0) * 0.12
			if _age >= warn_duration:
				_falling = true
				_vel_y = -4.5
			return

		_vel_y = maxf(_vel_y - 22.0 * delta, -17.5)
		_cocoon.position.y += _vel_y * delta
		_cocoon.rotation.z += delta * 2.8

		# Check direct hit on player while falling
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node3D:
			var p := players[0] as Node3D
			var ppos := p.global_position + Vector3(0.0, 0.35, 0.0)
			if Vector2(ppos.x - _cocoon.position.x, ppos.y - _cocoon.position.y).length() <= 0.95:
				if p.has_method("take_damage"):
					p.call("take_damage", 1, _cocoon.position)
				_shatter()
				return

		if _cocoon.position.y <= floor_y + 0.45:
			_shatter()

	func _shatter() -> void:
		var impact_pos := Vector3(drop_x, floor_y + 0.55, 0.12)
		AudioManager.play_combat_sfx_3d("enemy_dark_hit", impact_pos, AudioManager.BUS_BOSS_COMBAT, -7.5, 1.12, 0.04)
		CombatVFX.spawn_dark_ink_burst(impact_pos, 1.05)
		# Small, easily jumpable left/right silk splash projectiles
		CombatVFX.spawn_dark_projectile(impact_pos, Vector3(-6.2, 1.4, 0.0), 1, 0.42, 1.6, 0.0, 0.0, boss_ref)
		CombatVFX.spawn_dark_projectile(impact_pos, Vector3(6.2, 1.4, 0.0), 1, 0.42, 1.6, 0.0, 0.0, boss_ref)
		queue_free()


# ==============================================================================
# PHASE 1: ELASTIC THREAD TRAP (Slowing silk snare, breakable by Light Burst/Blade)
# ==============================================================================
class ArachnaElasticTrap extends Node3D:
	var life_duration: float = 9.0
	var is_purifying: bool = false

	var _age: float = 0.0
	var _snare_cooldown: float = 0.0
	var _web_mesh: MeshInstance3D
	var _web_mat: StandardMaterial3D

	func _ready() -> void:
		add_to_group("resonance_crystals")
		add_to_group("boss_targets")
		_web_mat = StandardMaterial3D.new()
		_web_mat.albedo_color = Color(0.88, 0.84, 1.0, 0.72)
		_web_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_web_mat.emission_enabled = true
		_web_mat.emission = Color(0.72, 0.56, 1.0)
		_web_mat.emission_energy_multiplier = 1.9
		_web_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_web_mesh = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.45
		tm.outer_radius = 1.35
		tm.rings = 20
		_web_mesh.mesh = tm
		_web_mesh.scale = Vector3(1.15, 0.25, 1.0)
		_web_mesh.material_override = _web_mat
		_web_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_web_mesh)

		for i in range(4):
			var strand := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.028
			cy.bottom_radius = 0.028
			cy.height = 2.6
			strand.mesh = cy
			strand.rotation_degrees = Vector3(0.0, float(i) * 45.0, 90.0)
			strand.position.y = 0.12
			strand.material_override = _web_mat
			add_child(strand)

	func get_hit_center() -> Vector3:
		return global_position + Vector3(0.0, 0.35, 0.0)

	func get_hit_radius() -> float:
		return 1.2

	func on_light_burst_hit(_from_pos: Vector3 = Vector3.ZERO) -> void:
		_break_trap()

	func take_combat_damage(_amt: float, _pos: Vector3, _kb: Vector3, _src: String) -> void:
		_break_trap()

	func _break_trap() -> void:
		if is_purifying:
			return
		is_purifying = true
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 0.4, 0.0), 0.7)
		AudioManager.play_sfx("flower_chime", -8.0, 1.32)
		queue_free()

	func _process(delta: float) -> void:
		_age += delta
		if _snare_cooldown > 0.0:
			_snare_cooldown -= delta
		if _age >= life_duration:
			queue_free()
			return
		var fade := 1.0 - smoothstep(life_duration - 1.2, life_duration, _age)
		_web_mat.albedo_color.a = fade * 0.72
		_web_mesh.rotation.y += delta * 0.8

		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is CharacterBody3D:
			var p := players[0] as CharacterBody3D
			var dist := Vector2(p.global_position.x - global_position.x, p.global_position.y - global_position.y).length()
			if dist <= 1.45:
				# Elastic silk tug: dampens horizontal speed gently unless Lumi jumps or dashes out
				if absf(p.velocity.y) < 3.5:
					p.velocity.x *= (1.0 - clampf(delta * 7.5, 0.0, 0.65))
					var pull := clampf(global_position.x - p.global_position.x, -1.0, 1.0)
					p.velocity.x += pull * 4.5 * delta
				if _snare_cooldown <= 0.0:
					_snare_cooldown = 1.6
					AudioManager.play_sfx("flower_chime", -10.5, 0.72)


# ==============================================================================
# PHASE 1: GROUND PIERCING ATTACK (Glowing sigil -> crystal-silk spike eruption)
# ==============================================================================
class ArachnaGroundSpike extends Node3D:
	var warn_duration: float = 0.86
	var active_duration: float = 0.55
	var spike_height: float = 4.6

	var _age: float = 0.0
	var _hit_player: bool = false
	var _sigil: MeshInstance3D
	var _sigil_mat: StandardMaterial3D
	var _spike: MeshInstance3D

	func _ready() -> void:
		_sigil_mat = StandardMaterial3D.new()
		_sigil_mat.albedo_color = Color(0.95, 0.68, 1.0, 0.65)
		_sigil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sigil_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_sigil_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_sigil_mat.emission_enabled = true
		_sigil_mat.emission = Color(0.88, 0.42, 1.0)
		_sigil_mat.emission_energy_multiplier = 2.6
		_sigil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_sigil = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.55
		tm.outer_radius = 0.92
		_sigil.mesh = tm
		_sigil.position.y = 0.14
		_sigil.material_override = _sigil_mat
		add_child(_sigil)

		_spike = MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.92, spike_height, 0.92)
		_spike.mesh = pm
		_spike.position.y = -spike_height * 0.5
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.86, 0.88, 1.0)
		smat.metallic = 0.55
		smat.roughness = 0.18
		smat.emission_enabled = true
		smat.emission = Color(0.72, 0.44, 1.0)
		smat.emission_energy_multiplier = 2.2
		_spike.material_override = smat
		_spike.visible = false
		add_child(_spike)

	func _process(delta: float) -> void:
		_age += delta
		if _age < warn_duration:
			var p := 0.75 + 0.35 * sin(_age * 24.0)
			_sigil.scale = Vector3(p, 1.0, p)
			return

		var t := _age - warn_duration
		if t < active_duration:
			if not _spike.visible:
				_spike.visible = true
				AudioManager.play_combat_sfx_3d("boss_slam", global_position, AudioManager.BUS_BOSS_COMBAT, -7.0, 1.35, 0.04)
			var rise := clampf(t / 0.14, 0.0, 1.0)
			var retract := 1.0 - smoothstep(active_duration - 0.18, active_duration, t)
			var h_frac := minf(rise, retract)
			_spike.position.y = lerpf(-spike_height * 0.45, spike_height * 0.45, h_frac)
			if not _hit_player and h_frac > 0.4:
				var players := get_tree().get_nodes_in_group("player")
				if players.size() > 0 and players[0] is Node3D:
					var pl := players[0] as Node3D
					var ppos := pl.global_position + Vector3(0.0, 0.4, 0.0)
					if absf(ppos.x - global_position.x) <= 0.82 and ppos.y >= global_position.y - 0.2 and ppos.y <= global_position.y + spike_height * h_frac:
						_hit_player = true
						if pl.has_method("take_damage"):
							pl.call("take_damage", 1, global_position + Vector3(0.0, 1.5, 0.0))
		else:
			queue_free()


# ==============================================================================
# PHASE 2: VERTICAL SILK LANCE (Ceiling/wall vertical beam with clear warning)
# ==============================================================================
class ArachnaVerticalLance extends Node3D:
	var warn_duration: float = 0.92
	var active_duration: float = 0.52
	var beam_height: float = 15.5

	var _age: float = 0.0
	var _hit_player: bool = false
	var _warn_line: MeshInstance3D
	var _warn_mat: StandardMaterial3D
	var _beam: MeshInstance3D

	func _ready() -> void:
		_warn_mat = StandardMaterial3D.new()
		_warn_mat.albedo_color = Color(0.92, 0.78, 1.0, 0.35)
		_warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warn_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_warn_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_warn_mat.emission_enabled = true
		_warn_mat.emission = Color(0.86, 0.62, 1.0)
		_warn_mat.emission_energy_multiplier = 2.0
		_warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_warn_line = MeshInstance3D.new()
		var wcy := CylinderMesh.new()
		wcy.top_radius = 0.14
		wcy.bottom_radius = 0.14
		wcy.height = beam_height
		_warn_line.mesh = wcy
		_warn_line.position.y = -beam_height * 0.5
		_warn_line.material_override = _warn_mat
		add_child(_warn_line)

		_beam = MeshInstance3D.new()
		var bcy := CylinderMesh.new()
		bcy.top_radius = 0.62
		bcy.bottom_radius = 0.78
		bcy.height = beam_height
		_beam.mesh = bcy
		_beam.position.y = -beam_height * 0.5
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.95, 0.92, 1.0, 0.92)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		bmat.emission_enabled = true
		bmat.emission = Color(0.76, 0.44, 1.0)
		bmat.emission_energy_multiplier = 3.4
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beam.material_override = bmat
		_beam.visible = false
		add_child(_beam)

	func _process(delta: float) -> void:
		_age += delta
		if _age < warn_duration:
			_warn_mat.albedo_color.a = 0.22 + 0.35 * (0.5 + 0.5 * sin(_age * 26.0))
			return
		var t := _age - warn_duration
		if t < active_duration:
			if not _beam.visible:
				_beam.visible = true
				_warn_line.visible = false
				AudioManager.play_combat_sfx_3d("boss_wave", global_position, AudioManager.BUS_BOSS_COMBAT, -6.5, 1.24, 0.04)
			var env := sin(clampf(t / active_duration, 0.0, 1.0) * PI)
			_beam.scale = Vector3(0.5 + env * 0.65, 1.0, 0.5 + env * 0.65)
			if not _hit_player and env > 0.35:
				var players := get_tree().get_nodes_in_group("player")
				if players.size() > 0 and players[0] is Node3D:
					var pl := players[0] as Node3D
					var ppos := pl.global_position + Vector3(0.0, 0.4, 0.0)
					if absf(ppos.x - global_position.x) <= 0.85 and ppos.y <= global_position.y and ppos.y >= global_position.y - beam_height:
						_hit_player = true
						if pl.has_method("take_damage"):
							pl.call("take_damage", 1, Vector3(global_position.x, ppos.y, 0.0))
		else:
			queue_free()


# ==============================================================================
# PHASE 2 & 4: COLLAPSIBLE / TEMPORARY DISAPPEARING ARENA PLATFORM
# ==============================================================================
class ArachnaCollapsiblePlatform extends StaticBody3D:
	var plat_width: float = 5.4
	var is_suspended: bool = false

	var _col: CollisionShape3D
	var _mesh: MeshInstance3D
	var _mat: StandardMaterial3D
	var _base_pos: Vector3 = Vector3.ZERO
	var _collapse_state: int = 0 # 0=solid, 1=warning, 2=gone
	var _state_timer: float = 0.0
	var _gone_duration: float = 5.0
	var _cycle_enabled: bool = false
	var _cycle_period: float = 6.2
	var _cycle_time: float = 0.0

	func _ready() -> void:
		add_to_group("arachna_arena_platforms")
		_base_pos = position

		_col = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(plat_width, 0.62, 2.4)
		_col.shape = box
		add_child(_col)

		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.76, 0.82, 0.94, 0.96) if is_suspended else Color(0.66, 0.72, 0.86, 1.0)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.metallic = 0.35
		_mat.roughness = 0.34
		_mat.emission_enabled = true
		_mat.emission = Color(0.42, 0.52, 0.82)
		_mat.emission_energy_multiplier = 0.55

		_mesh = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(plat_width, 0.56, 2.2)
		_mesh.mesh = bm
		_mesh.material_override = _mat
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mesh)

	func trigger_collapse(warn_dur: float = 1.45, gone_dur: float = 5.2) -> void:
		if _collapse_state != 0:
			return
		_collapse_state = 1
		_state_timer = warn_dur
		_gone_duration = gone_dur

	func set_phase4_cycle(enabled: bool, period: float = 6.4, phase_offset: float = 0.0) -> void:
		_cycle_enabled = enabled
		_cycle_period = maxf(3.5, period)
		_cycle_time = phase_offset
		if not enabled:
			restore_solid()

	func restore_solid() -> void:
		_collapse_state = 0
		_cycle_enabled = false
		position = _base_pos
		if _col != null:
			_col.disabled = false
		if _mesh != null:
			_mesh.visible = true
		if _mat != null:
			_mat.albedo_color.a = 0.96 if is_suspended else 1.0
			_mat.emission = Color(0.42, 0.52, 0.82)
			_mat.emission_energy_multiplier = 0.55

	func _process(delta: float) -> void:
		if _cycle_enabled:
			_cycle_time = fmod(_cycle_time + delta, _cycle_period)
			var frac := _cycle_time / _cycle_period
			if frac < 0.56:
				# Solid
				_col.disabled = false
				_mesh.visible = true
				position = _base_pos
				_mat.albedo_color.a = 0.95
				_mat.emission = Color(0.46, 0.58, 0.88)
				_mat.emission_energy_multiplier = 0.65
			elif frac < 0.74:
				# Shimmer warning before vanishing
				_col.disabled = false
				_mesh.visible = true
				var p := 0.5 + 0.5 * sin(_cycle_time * 32.0)
				position = _base_pos + Vector3(sin(_cycle_time * 40.0) * 0.08, 0.0, 0.0)
				_mat.albedo_color.a = 0.45 + p * 0.45
				_mat.emission = Color(1.0, 0.62, 0.92)
				_mat.emission_energy_multiplier = 1.6 + p * 1.2
			else:
				# Temporarily disappeared
				_col.disabled = true
				_mesh.visible = false
				position = _base_pos
			return

		if _collapse_state == 1:
			_state_timer -= delta
			var j := 0.03 if GameState.reduced_motion else 0.12
			position = _base_pos + Vector3(sin(_state_timer * 42.0) * j, cos(_state_timer * 36.0) * j * 0.5, 0.0)
			_mat.emission = Color(1.0, 0.52, 0.86)
			_mat.emission_energy_multiplier = 1.9
			if _state_timer <= 0.0:
				_collapse_state = 2
				_state_timer = _gone_duration
				_col.disabled = true
				_mesh.visible = false
				position = _base_pos
				AudioManager.play_combat_sfx_3d("boss_slam", global_position, AudioManager.BUS_BOSS_COMBAT, -8.0, 0.85, 0.04)
				CombatVFX.spawn_dark_ink_burst(global_position, 1.1)
		elif _collapse_state == 2:
			_state_timer -= delta
			if _state_timer <= 0.0:
				restore_solid()


# ==============================================================================
# PHASE 3: SPECTRAL DUPLICATE (Revealed as hollow reflection by Memory Vision)
# ==============================================================================
class ArachnaSpectralDuplicate extends Node3D:
	signal duplicate_shattered(dup: Node3D)

	var is_purifying: bool = false
	var orbit_center: Vector3 = Vector3.ZERO
	var orbit_offset: Vector3 = Vector3.ZERO
	var phase_seed: float = 0.0

	var _body_mat: StandardMaterial3D
	var _crown_mat: StandardMaterial3D
	var _label: Label3D
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("boss_targets")
		add_to_group("arachna_duplicates")

		_body_mat = StandardMaterial3D.new()
		_body_mat.albedo_color = Color(0.80, 0.84, 0.96, 0.86)
		_body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_body_mat.metallic = 0.55
		_body_mat.roughness = 0.26
		_body_mat.emission_enabled = true
		_body_mat.emission = Color(0.46, 0.42, 0.84)
		_body_mat.emission_energy_multiplier = 1.15

		_crown_mat = StandardMaterial3D.new()
		_crown_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.92)
		_crown_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_crown_mat.emission_enabled = true
		_crown_mat.emission = Color(0.82, 0.90, 1.0)
		_crown_mat.emission_energy_multiplier = 2.4
		_crown_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Regal silhouette mirroring Arachna's form (abdomen, gown, head, broken crown, 4 spider legs)
		var gown := MeshInstance3D.new()
		var gcy := CylinderMesh.new()
		gcy.bottom_radius = 1.45
		gcy.top_radius = 0.65
		gcy.height = 3.8
		gown.mesh = gcy
		gown.position = Vector3(0.0, 2.8, 0.0)
		gown.material_override = _body_mat
		add_child(gown)

		var head := MeshInstance3D.new()
		var hsp := SphereMesh.new()
		hsp.radius = 0.62
		hsp.height = 1.32
		head.mesh = hsp
		head.position = Vector3(0.0, 5.1, 0.25)
		head.material_override = _body_mat
		add_child(head)

		for side in [-1.0, 1.0]:
			var horn := MeshInstance3D.new()
			var hpm := PrismMesh.new()
			hpm.size = Vector3(0.38, 1.35, 0.22)
			horn.mesh = hpm
			horn.position = Vector3(side * 0.72, 6.0, 0.25)
			horn.rotation_degrees = Vector3(0.0, 0.0, side * -32.0)
			horn.material_override = _crown_mat
			add_child(horn)

			for li in range(2):
				var leg := MeshInstance3D.new()
				var lcy := CylinderMesh.new()
				lcy.top_radius = 0.06
				lcy.bottom_radius = 0.14
				lcy.height = 4.2
				leg.mesh = lcy
				leg.position = Vector3(side * (1.8 + float(li) * 0.8), 2.1, -0.3)
				leg.rotation_degrees = Vector3(0.0, 0.0, side * (22.0 + float(li) * 14.0))
				leg.material_override = _body_mat
				add_child(leg)

		_label = Label3D.new()
		_label.text = "سرابِ آینه"
		_label.position = Vector3(0.0, 7.1, 0.0)
		_label.font_size = 24
		_label.pixel_size = 0.009
		_label.modulate = Color(0.68, 0.86, 1.0, 0.0)
		_label.outline_modulate = Color(0.04, 0.06, 0.14, 0.0)
		_label.outline_size = 4
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)

	func get_hit_center() -> Vector3:
		return global_position + Vector3(0.0, 3.2, 0.0)

	func get_hit_radius() -> float:
		return 2.1

	func take_combat_damage(_amt: float, _pos: Vector3, _kb: Vector3, _src: String) -> void:
		shatter_illusion()

	func on_silver_reflection_hit(_amt: float, _pos: Vector3, _kb: Vector3) -> void:
		shatter_illusion()

	func shatter_illusion() -> void:
		if is_purifying:
			return
		is_purifying = true
		AudioManager.play_sfx("crystal_chime", -6.5, 1.38)
		CombatVFX.spawn_flower_impact_burst(global_position + Vector3(0.0, 3.0, 0.0), 1.15, Color(0.66, 0.84, 1.0, 1.0))
		duplicate_shattered.emit(self)
		queue_free()

	func _process(delta: float) -> void:
		_time += delta
		position = orbit_center + orbit_offset + Vector3(sin(_time * 1.4 + phase_seed) * 0.55, cos(_time * 1.8 + phase_seed) * 0.28, 0.0)
		var mv := GameState.is_memory_vision_active()
		var target_a := 0.22 if mv else 0.84
		_body_mat.albedo_color.a = lerpf(_body_mat.albedo_color.a, target_a, minf(1.0, delta * 7.0))
		_crown_mat.albedo_color.a = lerpf(_crown_mat.albedo_color.a, 0.25 if mv else 0.90, minf(1.0, delta * 7.0))
		_body_mat.emission = Color(0.40, 0.72, 1.0) if mv else Color(0.46, 0.42, 0.84)
		if _label != null:
			var la := 0.88 if mv else 0.0
			_label.modulate.a = lerpf(_label.modulate.a, la, minf(1.0, delta * 6.5))
			_label.outline_modulate.a = _label.modulate.a * 0.75


# ==============================================================================
# PHASE 4: EXPANDING DARK ENERGY WAVE (Jumpable ground-hugging violet shockwave)
# ==============================================================================
class ArachnaDarkWave extends Node3D:
	var warn_duration: float = 0.74
	var max_radius: float = 34.0
	var expand_speed: float = 16.5

	var _age: float = 0.0
	var _radius: float = 1.2
	var _hit_player: bool = false
	var _ring_l: MeshInstance3D
	var _ring_r: MeshInstance3D
	var _mat: StandardMaterial3D

	func _ready() -> void:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.76, 0.34, 1.0, 0.86)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat.emission_enabled = true
		_mat.emission = Color(0.68, 0.24, 1.0)
		_mat.emission_energy_multiplier = 3.2
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var bm := BoxMesh.new()
		bm.size = Vector3(1.1, 1.35, 1.2)
		_ring_l = MeshInstance3D.new()
		_ring_l.mesh = bm
		_ring_l.position = Vector3(-1.0, 0.72, 0.18)
		_ring_l.material_override = _mat
		add_child(_ring_l)

		_ring_r = MeshInstance3D.new()
		_ring_r.mesh = bm
		_ring_r.position = Vector3(1.0, 0.72, 0.18)
		_ring_r.material_override = _mat
		add_child(_ring_r)

	func _process(delta: float) -> void:
		_age += delta
		if _age < warn_duration:
			var p := 0.5 + 0.5 * sin(_age * 28.0)
			_mat.albedo_color.a = 0.28 + p * 0.42
			_ring_l.scale = Vector3(0.65, 0.45 + p * 0.25, 1.0)
			_ring_r.scale = Vector3(0.65, 0.45 + p * 0.25, 1.0)
			return

		_radius += expand_speed * delta
		if _radius >= max_radius:
			queue_free()
			return
		var fade := 1.0 - smoothstep(max_radius * 0.72, max_radius, _radius)
		_mat.albedo_color.a = fade * 0.90
		_ring_l.scale = Vector3(1.0, 1.0, 1.0)
		_ring_r.scale = Vector3(1.0, 1.0, 1.0)
		_ring_l.position.x = -_radius
		_ring_r.position.x = _radius

		if not _hit_player:
			var players := get_tree().get_nodes_in_group("player")
			if players.size() > 0 and players[0] is Node3D:
				var pl := players[0] as Node3D
				var ppos := pl.global_position
				var dy := ppos.y - global_position.y
				if dy >= -0.35 and dy <= 1.28:
					var dl := absf(ppos.x - (global_position.x - _radius))
					var dr := absf(ppos.x - (global_position.x + _radius))
					if dl <= 0.95 or dr <= 0.95:
						_hit_player = true
						if pl.has_method("take_damage"):
							pl.call("take_damage", 1, global_position + Vector3(_radius if dr < dl else -_radius, 0.7, 0.0))


# ==============================================================================
# PHASE 4: FALLING CRYSTAL FRAGMENT (Palace collapse debris with clear drop line)
# ==============================================================================
class ArachnaFallingCrystal extends Node3D:
	var drop_x: float = 2640.0
	var start_y: float = 26.5
	var floor_y: float = 11.9
	var warn_duration: float = 0.88

	var _age: float = 0.0
	var _vel_y: float = -3.0
	var _falling: bool = false
	var _warn: MeshInstance3D
	var _warn_mat: StandardMaterial3D
	var _shard: MeshInstance3D

	func _ready() -> void:
		_warn_mat = StandardMaterial3D.new()
		_warn_mat.albedo_color = Color(0.82, 0.92, 1.0, 0.36)
		_warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warn_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_warn_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_warn_mat.emission_enabled = true
		_warn_mat.emission = Color(0.76, 0.88, 1.0)
		_warn_mat.emission_energy_multiplier = 2.0
		_warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		_warn = MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.09
		cy.bottom_radius = 0.24
		cy.height = start_y - floor_y
		_warn.mesh = cy
		_warn.position = Vector3(drop_x, (start_y + floor_y) * 0.5, 0.14)
		_warn.material_override = _warn_mat
		add_child(_warn)

		_shard = MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.95, 2.35, 0.95)
		_shard.mesh = pm
		_shard.position = Vector3(drop_x, start_y, 0.14)
		_shard.rotation_degrees = Vector3(180.0, 20.0, 0.0)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.84, 0.92, 1.0, 0.94)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.metallic = 0.35
		smat.roughness = 0.14
		smat.emission_enabled = true
		smat.emission = Color(0.68, 0.54, 1.0)
		smat.emission_energy_multiplier = 2.4
		_shard.material_override = smat
		add_child(_shard)

	func _process(delta: float) -> void:
		_age += delta
		if not _falling:
			_warn_mat.albedo_color.a = 0.22 + 0.36 * (0.5 + 0.5 * sin(_age * 24.0))
			_shard.position.x = drop_x + sin(_age * 35.0) * 0.06
			if _age >= warn_duration:
				_falling = true
				_warn.visible = false
				_vel_y = -6.0
			return

		_vel_y = maxf(_vel_y - 26.0 * delta, -21.0)
		_shard.position.y += _vel_y * delta
		_shard.rotation.y += delta * 4.0

		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node3D:
			var pl := players[0] as Node3D
			var ppos := pl.global_position + Vector3(0.0, 0.4, 0.0)
			if absf(ppos.x - _shard.position.x) <= 0.85 and absf(ppos.y - _shard.position.y) <= 1.25:
				if pl.has_method("take_damage"):
					pl.call("take_damage", 1, _shard.position)
				_shatter()
				return

		if _shard.position.y <= floor_y + 0.5:
			_shatter()

	func _shatter() -> void:
		var ip := Vector3(drop_x, floor_y + 0.5, 0.14)
		AudioManager.play_sfx("crystal_chime", -7.5, randf_range(0.82, 1.12))
		CombatVFX.spawn_flower_impact_burst(ip, 0.85, Color(0.82, 0.88, 1.0, 1.0))
		queue_free()
