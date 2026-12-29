class_name OrganicHudWidget
extends Control
## Minimal organic bottom-center fantasy HUD for Echoes of Silence (Section 25).
## Renders:
## - Translucent frosted-glass organic backdrop (sparingly)
## - Delicate golden ornamental border with fine filigree arcs and finials
## - Circular spiritual energy indicator with smooth luminous cyan arc
## - Five small luminous life petals that dim gracefully on loss and glow when full
## - Tiny memory counter with golden droplet emblem and Persian numerals

var _time: float = 0.0
var _max_health: int = 5
var _health: int = 5
var _petal_glow: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])

var _energy_ratio: float = 1.0
var _display_energy_ratio: float = 1.0
var _recharging: bool = false
var _depleted_pulse: float = 0.0

var _memories_collected: int = 0
var _memories_total: int = 3
var _memory_flash: float = 0.0

var _ultimate_ratio: float = 0.0
var _display_ult_ratio: float = 0.0
var _cooldowns: Dictionary = {}
var _combat_alpha: float = 0.0

var _font_persian: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(362, 82)
	_font_persian = UIThemeHelper.get_sahel_bold()


func set_stats(health: int, max_health: int, energy: float, max_energy: float, mem_count: int, mem_total: int = 3) -> void:
	_max_health = clampi(max_health, 1, 5)
	_health = clampi(health, 0, _max_health)
	_energy_ratio = clampf(energy / maxf(max_energy, 1.0), 0.0, 1.0)
	_ultimate_ratio = clampf(GameState.ultimate_energy / maxf(GameState.max_ultimate, 1.0), 0.0, 1.0)
	if mem_count > _memories_collected:
		_memory_flash = 1.0
	_memories_collected = mem_count
	_memories_total = maxi(1, mem_total)


func set_combat_cooldowns(cd_map: Dictionary) -> void:
	_cooldowns = cd_map


func set_recharging(active: bool) -> void:
	_recharging = active


func trigger_depleted_pulse() -> void:
	_depleted_pulse = 1.0


func _process(delta: float) -> void:
	_time += delta
	_display_energy_ratio = lerpf(_display_energy_ratio, _energy_ratio, clampf(delta * 10.0, 0.0, 1.0))
	_display_ult_ratio = lerpf(_display_ult_ratio, _ultimate_ratio, clampf(delta * 8.0, 0.0, 1.0))
	var want_combat := 1.0 if (GameState.is_in_combat or GameState.is_ultimate_ready()) else 0.0
	_combat_alpha = move_toward(_combat_alpha, want_combat, delta * 2.5)
	if _depleted_pulse > 0.0:
		_depleted_pulse = maxf(0.0, _depleted_pulse - delta * 1.9)
	if _memory_flash > 0.0:
		_memory_flash = maxf(0.0, _memory_flash - delta * 1.4)
	for i in range(5):
		var target := 1.0 if i < _health else 0.0
		_petal_glow[i] = move_toward(_petal_glow[i], target, delta * 3.4)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return

	var cy := h * 0.54
	var left_x := 22.0
	var right_x := w - 22.0
	var mid_x := w * 0.5

	# 1. Sparingly translucent frosted-glass organic capsule
	var glass_pts := _build_organic_hull(w, h, cy)
	draw_colored_polygon(glass_pts, Color(0.015, 0.07, 0.10, 0.44))
	# Subtle upper sheen line for frosted glass feel
	draw_line(
		Vector2(left_x + 26.0, cy - 17.5),
		Vector2(right_x - 26.0, cy - 17.5),
		Color(0.75, 0.96, 0.96, 0.11),
		1.0,
		true
	)

	# 2. Delicate golden ornamental border + corner filigree finials
	var gold_main := Color(0.93, 0.81, 0.50, 0.66)
	var gold_soft := Color(0.93, 0.81, 0.50, 0.30)
	var closed_pts := glass_pts.duplicate()
	closed_pts.append(glass_pts[0])
	draw_polyline(closed_pts, gold_main, 1.35, true)

	# Subtle inner golden hairline
	var inner_pts := _build_organic_hull(w - 6.0, h - 5.0, cy, Vector2(3.0, 2.5))
	inner_pts.append(inner_pts[0])
	draw_polyline(inner_pts, gold_soft, 0.9, true)

	# Delicate ornamental diamond finials at left & right tips
	_draw_gold_diamond(Vector2(left_x - 7.0, cy), 4.0, Color(0.97, 0.88, 0.58, 0.86))
	_draw_gold_diamond(Vector2(right_x + 7.0, cy), 4.0, Color(0.97, 0.88, 0.58, 0.86))
	# Tiny top-center filigree crest
	_draw_gold_diamond(Vector2(mid_x, cy - 22.0), 3.2, Color(0.98, 0.89, 0.62, 0.78))
	draw_arc(Vector2(mid_x, cy - 18.0), 16.0, PI * 1.18, PI * 1.82, 16, gold_soft, 1.0, true)

	# 3. Circular Spiritual Energy Indicator (left side of the organic dock)
	var energy_center := Vector2(56.0, cy)
	_draw_circular_energy(energy_center, 18.5)

	# Delicate vertical golden divider dot
	_draw_gold_diamond(Vector2(86.0, cy), 2.3, Color(0.93, 0.81, 0.50, 0.52))

	# 4. Five Small Luminous Life Petals (center)
	var petal_start_x := 106.0
	var petal_spacing := 26.0
	for i in range(_max_health):
		var arch_y := -sin(float(i) / maxf(1.0, float(_max_health - 1)) * PI) * 3.5
		var p_center := Vector2(petal_start_x + float(i) * petal_spacing, cy + 1.5 + arch_y)
		var tilt := (float(i) - 2.0) * 0.08
		_draw_life_petal(p_center, _petal_glow[i], tilt, i)

	# Delicate vertical golden divider dot before memory counter
	_draw_gold_diamond(Vector2(236.0, cy), 2.3, Color(0.93, 0.81, 0.50, 0.52))

	# 5. Tiny Memory Counter + Golden Ultimate Charge Ring (right side of organic dock)
	_draw_memory_counter(Vector2(266.0, cy))
	if GameState.has_ability("mothers_embrace") or _display_ult_ratio > 0.01:
		_draw_ultimate_ring(Vector2(320.0, cy), 14.5)

	# 6. Subtle ability cooldown pips above the dock during active combat or Chapter 02 exploration
	var show_pips := _combat_alpha > 0.02 or (GameState.active_chapter == 2 and (GameState.has_ability("silver_grapple") or GameState.has_ability("spirit_thread") or GameState.has_ability("resonance_pulse") or GameState.has_ability("memory_vision") or GameState.has_ability("moonlit_phase")))
	if show_pips and not _cooldowns.is_empty():
		var pip_alpha := maxf(_combat_alpha, 0.78 if GameState.active_chapter == 2 else 0.0)
		var keys := ["spirit_orb", "light_blade", "divine_shield", "spirit_dash", "light_explosion", "mothers_embrace", "silver_grapple", "resonance_pulse", "memory_vision", "moonlit_phase"]
		var labels := ["J", "K", "L", "⇧", "Q", "R", "F", "V", "V", "G"]
		var active_indices: Array[int] = []
		for idx in range(keys.size()):
			var info: Dictionary = _cooldowns.get(keys[idx], {})
			if bool(info.get("unlocked", false)):
				active_indices.append(idx)
		var count := active_indices.size()
		var spacing := 28.0
		var start_x := mid_x - (float(maxi(count - 1, 0)) * spacing * 0.5)
		for pos_i in range(count):
			var idx := active_indices[pos_i]
			var key_id: String = keys[idx]
			var info: Dictionary = _cooldowns.get(key_id, {})
			var cx := start_x + float(pos_i) * spacing
			var pip_c := Vector2(cx, 11.0)
			var cd_v := float(info.get("cd", 0.0))
			var max_c := maxf(0.01, float(info.get("max_cd", 1.0)))
			var is_mv_active := (key_id == "memory_vision") and bool(info.get("active", false))
			var ready_f := (clampf(float(info.get("remaining", 0.0)) / maxf(0.1, float(info.get("duration", 8.0))), 0.0, 1.0)) if is_mv_active else (1.0 - clampf(cd_v / max_c, 0.0, 1.0))
			var is_ch2_ab := idx >= 6
			var is_silver_shield := (key_id == "divine_shield") and bool(info.get("silver_reflection", false))
			draw_circle(pip_c, 9.5, Color(0.015, 0.06, 0.09, 0.56 * pip_alpha))
			if is_mv_active:
				draw_circle(pip_c, 11.5, Color(1.0, 0.90, 0.56, 0.25 * pip_alpha))
			var ready_col := Color(1.0, 0.92, 0.58, 0.98 * pip_alpha) if is_mv_active else (Color(0.92, 0.96, 1.0, 0.96 * pip_alpha) if (is_ch2_ab or is_silver_shield) else Color(0.98, 0.88, 0.56, 0.90 * pip_alpha))
			var arc_col := ready_col if (ready_f >= 0.99 or is_mv_active) else Color(0.48, 0.92, 0.98, 0.78 * pip_alpha)
			draw_arc(pip_c, 8.8, -PI * 0.5, -PI * 0.5 + TAU * ready_f, 18, arc_col, 1.8, true)
			if _font_persian != null:
				draw_string(_font_persian, pip_c + Vector2(-4.0, 4.0), labels[idx], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.98, 0.95, 0.86, 0.90 * pip_alpha))


func _draw_ultimate_ring(center: Vector2, radius: float) -> void:
	draw_circle(center, radius + 1.0, Color(0.04, 0.06, 0.09, 0.62))
	draw_arc(center, radius + 1.2, 0.0, TAU, 28, Color(0.95, 0.82, 0.52, 0.55), 1.0, true)
	var r := clampf(_display_ult_ratio, 0.0, 1.0)
	if r > 0.005:
		var pulse := 0.85 + 0.15 * sin(_time * (5.5 if r >= 0.99 else 2.2))
		var col := Color(1.0, 0.86, 0.54, 0.95 * pulse) if r < 0.99 else Color(1.0, 0.92, 0.76, 1.0)
		draw_arc(center, radius - 2.2, -PI * 0.5, -PI * 0.5 + TAU * r, 28, col, 2.8, true)
		if r >= 0.99:
			draw_circle(center, radius * 0.65, Color(1.0, 0.88, 0.68, 0.25 * pulse))
	_draw_gold_diamond(center, 3.8, Color(1.0, 0.92, 0.68, 0.45 + r * 0.55))


func _build_organic_hull(w: float, _h: float, cy: float, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var left_x := 22.0 + offset.x
	var right_x := w - 22.0 + offset.x
	var half_h := 20.5 - offset.y * 0.5
	var segments := 14
	# Top graceful arch (left to right)
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var x := lerpf(left_x, right_x, t)
		var arch := sin(t * PI) * 4.0
		var taper := sin(t * PI)
		var y := cy - (half_h * (0.68 + 0.32 * taper) + arch)
		pts.append(Vector2(x, y))
	# Right pointed organic tip
	pts.append(Vector2(right_x + 8.0, cy))
	# Bottom graceful arch (right to left)
	for i in range(segments + 1):
		var t := 1.0 - float(i) / float(segments)
		var x := lerpf(left_x, right_x, t)
		var arch := sin(t * PI) * 2.5
		var taper := sin(t * PI)
		var y := cy + (half_h * (0.66 + 0.34 * taper) + arch)
		pts.append(Vector2(x, y))
	# Left pointed organic tip
	pts.append(Vector2(left_x - 8.0, cy))
	return pts


func _draw_gold_diamond(center: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.72, 0.0),
		center + Vector2(0.0, r),
		center + Vector2(-r * 0.72, 0.0),
	])
	draw_colored_polygon(pts, col)


func _draw_circular_energy(center: Vector2, radius: float) -> void:
	# Soft radial backdrop
	draw_circle(center, radius + 1.0, Color(0.02, 0.11, 0.15, 0.65))
	# Outer delicate gold ring
	draw_arc(center, radius + 1.8, 0.0, TAU, 36, Color(0.93, 0.81, 0.50, 0.58), 1.1, true)
	# Inner depleted track
	draw_arc(center, radius - 3.0, 0.0, TAU, 32, Color(0.18, 0.42, 0.48, 0.34), 3.4, true)

	# Luminous cyan spiritual energy arc
	var ratio := clampf(_display_energy_ratio, 0.0, 1.0)
	if ratio > 0.005:
		var start_ang := -PI * 0.5
		var end_ang := start_ang + TAU * ratio
		var pulse := 0.88 + sin(_time * (5.2 if _recharging else 2.4)) * 0.12
		var arc_col := Color(0.45, 0.95, 1.0, 0.94 * pulse)
		if _depleted_pulse > 0.05:
			arc_col = arc_col.lerp(Color(1.0, 0.62, 0.52, 0.96), _depleted_pulse * 0.7)
		# Soft outer glow stroke
		draw_arc(center, radius - 3.0, start_ang, end_ang, 36, Color(arc_col.r, arc_col.g, arc_col.b, 0.28), 6.4, true)
		# Crisp luminous core stroke
		draw_arc(center, radius - 3.0, start_ang, end_ang, 36, arc_col, 3.2, true)
		# Bright leading spark at arc tip
		var tip := center + Vector2(cos(end_ang), sin(end_ang)) * (radius - 3.0)
		draw_circle(tip, 2.8, Color(0.92, 1.0, 1.0, 0.95))

	# Center luminous spirit star
	var core_r := 3.6 + (sin(_time * 3.8) * 0.7 if _recharging else sin(_time * 2.0) * 0.35)
	var core_alpha := 0.35 + ratio * 0.65
	draw_circle(center, core_r * 1.9, Color(0.46, 0.94, 1.0, 0.18 * core_alpha))
	_draw_gold_diamond(center, core_r * 1.25, Color(0.86, 0.99, 1.0, 0.92 * core_alpha))


func _draw_life_petal(center: Vector2, glow: float, tilt: float, index: int) -> void:
	var breath := 1.0 + sin(_time * 2.3 + float(index) * 0.65) * 0.045 * glow
	var scale_f := lerpf(0.82, 1.06, glow) * breath
	var h_len := 10.5 * scale_f
	var w_len := 5.6 * scale_f

	# Teardrop / lotus petal silhouette
	var local_pts := PackedVector2Array([
		Vector2(0.0, -h_len),
		Vector2(w_len * 0.72, -h_len * 0.35),
		Vector2(w_len, h_len * 0.18),
		Vector2(w_len * 0.58, h_len * 0.72),
		Vector2(0.0, h_len * 0.92),
		Vector2(-w_len * 0.58, h_len * 0.72),
		Vector2(-w_len, h_len * 0.18),
		Vector2(-w_len * 0.72, -h_len * 0.35),
	])

	var pts := PackedVector2Array()
	var c := cos(tilt)
	var s := sin(tilt)
	for p in local_pts:
		pts.append(center + Vector2(p.x * c - p.y * s, p.x * s + p.y * c))

	# Soft luminous halo behind lit petals
	if glow > 0.05:
		draw_circle(center, 11.5 * scale_f, Color(0.55, 0.98, 0.84, 0.15 * glow))

	# Petal body fill
	var dim_fill := Color(0.06, 0.16, 0.17, 0.42)
	var lit_fill := Color(0.68, 0.99, 0.84, 0.94)
	var fill_col := dim_fill.lerp(lit_fill, glow)
	draw_colored_polygon(pts, fill_col)

	# Inner bright pearlescent vein when alive
	if glow > 0.15:
		var inner_top := center + Vector2(-(-h_len * 0.45) * s, (-h_len * 0.45) * c)
		var inner_bot := center + Vector2(-(h_len * 0.48) * s, (h_len * 0.48) * c)
		draw_line(inner_top, inner_bot, Color(0.98, 1.0, 0.94, 0.78 * glow), 1.5, true)

	# Delicate golden-ivory petal outline
	var border_col := Color(0.52, 0.66, 0.62, 0.38).lerp(Color(0.98, 0.92, 0.68, 0.92), glow)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, border_col, 1.15, true)


func _draw_memory_counter(center: Vector2) -> void:
	# Small glowing golden memory droplet icon
	var icon_pos := center + Vector2(18.0, 0.0)
	var pulse := 1.0 + _memory_flash * 0.35 + sin(_time * 2.1) * 0.05
	if _memories_collected > 0 or _memory_flash > 0.05:
		draw_circle(icon_pos, 9.5 * pulse, Color(1.0, 0.88, 0.52, 0.18 + _memory_flash * 0.25))
	var drop := PackedVector2Array([
		icon_pos + Vector2(0.0, -7.2 * pulse),
		icon_pos + Vector2(4.6 * pulse, 1.2 * pulse),
		icon_pos + Vector2(0.0, 6.2 * pulse),
		icon_pos + Vector2(-4.6 * pulse, 1.2 * pulse),
	])
	var drop_col := Color(0.98, 0.87, 0.54, 0.94) if _memories_collected > 0 else Color(0.75, 0.70, 0.54, 0.58)
	draw_colored_polygon(drop, drop_col)

	# Tiny Persian numeral readout (e.g. ۰/۳)
	if _font_persian != null:
		var count_str := UIThemeHelper.to_persian_digits("%d/%d" % [_memories_collected, _memories_total])
		var text_pos := center + Vector2(-24.0, 5.5)
		draw_string(
			_font_persian,
			text_pos,
			count_str,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			14,
			Color(0.98, 0.93, 0.76, 0.94)
		)
