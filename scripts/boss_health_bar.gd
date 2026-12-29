class_name BossHealthBar
extends Control
## Elegant organic Boss Health Bar with golden branches, dark translucent glass backdrop,
## phase dividers (70% & 35%), and Marhey Persian title («نگهبان نفرین‌شده جنگل»).

var _boss_name: String = "نگهبان نفرین‌شده جنگل"
var _hp: float = 1800.0
var _max_hp: float = 1800.0
var _display_ratio: float = 1.0
var _trail_ratio: float = 1.0
var _phase: int = 1
var _max_phases: int = 3
var _target_alpha: float = 0.0
var _time: float = 0.0
var _font_marhey: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(560, 74)
	visible = false
	modulate.a = 0.0
	_font_marhey = UIThemeHelper.get_marhey_semibold()


func show_boss(boss_name_fa: String, max_hp_val: float, max_phases: int = 3) -> void:
	_boss_name = boss_name_fa
	_max_hp = maxf(1.0, max_hp_val)
	_hp = _max_hp
	_display_ratio = 1.0
	_trail_ratio = 1.0
	_phase = 1
	_max_phases = clampi(max_phases, 1, 4)
	if max_hp_val >= 2200.0 and max_phases == 3:
		_max_phases = 4
	visible = true
	_target_alpha = 1.0


func update_boss(hp_val: float, max_hp_val: float, phase_num: int) -> void:
	_hp = clampf(hp_val, 0.0, maxf(1.0, max_hp_val))
	_max_hp = maxf(1.0, max_hp_val)
	_phase = phase_num
	if _hp <= 0.0:
		_target_alpha = 0.0


func hide_boss() -> void:
	_target_alpha = 0.0


func _process(delta: float) -> void:
	_time += delta
	if not is_equal_approx(modulate.a, _target_alpha):
		modulate.a = move_toward(modulate.a, _target_alpha, delta * 1.8)
		visible = modulate.a > 0.01
	if not visible:
		return
	var target_r := clampf(_hp / maxf(_max_hp, 1.0), 0.0, 1.0)
	_display_ratio = lerpf(_display_ratio, target_r, minf(1.0, delta * 10.0))
	_trail_ratio = lerpf(_trail_ratio, target_r, minf(1.0, delta * 2.4))
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 40.0 or h < 20.0:
		return

	# Boss Name in Marhey gold above the bar
	if _font_marhey != null:
		var fsz := 23
		var tsz := _font_marhey.get_string_size(_boss_name, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var tx := (w - tsz.x) * 0.5
		draw_string(_font_marhey, Vector2(tx, 25.0), _boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1.0, 0.90, 0.67, 0.96))

	var bar_x := 36.0
	var bar_w := w - 72.0
	var bar_y := 40.0
	var bar_h := 14.0

	# Dark translucent frosted glass track
	draw_rect(Rect2(bar_x - 3.0, bar_y - 3.0, bar_w + 6.0, bar_h + 6.0), Color(0.015, 0.04, 0.06, 0.78), true)

	# Trailing damage highlight
	if _trail_ratio > 0.002:
		draw_rect(Rect2(bar_x, bar_y, bar_w * _trail_ratio, bar_h), Color(0.95, 0.72, 0.45, 0.45), true)

	# Active health bar fill (graceful phase progression)
	if _display_ratio > 0.002:
		var bar_col := Color(0.56, 0.28, 0.76, 0.95)
		if _max_phases == 4:
			match _phase:
				1:
					bar_col = Color(0.62, 0.76, 0.92, 0.96) # Moonlit silver-blue
				2:
					bar_col = Color(0.56, 0.42, 0.84, 0.96) # Resonant silver-violet
				3:
					bar_col = Color(0.84, 0.40, 0.64, 0.96) # Fractured rose-silver
				_:
					bar_col = Color(0.98, 0.84, 0.48, 0.98) # Unraveling champagne gold
		else:
			bar_col = Color(0.56, 0.28, 0.76, 0.95) if _phase == 1 else (Color(0.76, 0.26, 0.54, 0.96) if _phase == 2 else Color(0.96, 0.68, 0.42, 0.98))
		draw_rect(Rect2(bar_x, bar_y, bar_w * _display_ratio, bar_h), bar_col, true)
		# Soft upper highlight sheen
		draw_rect(Rect2(bar_x, bar_y, bar_w * _display_ratio, bar_h * 0.36), Color(1.0, 0.96, 0.88, 0.28), true)

	# Organic golden branch border & delicate finials
	var gold := Color(0.95, 0.84, 0.54, 0.88)
	draw_rect(Rect2(bar_x - 2.0, bar_y - 2.0, bar_w + 4.0, bar_h + 4.0), gold, false, 1.5)
	# Phase divider ticks
	var ticks: Array[float] = [0.35, 0.70]
	if _max_phases == 4:
		ticks = [0.25, 0.50, 0.75]
	elif _max_phases == 2:
		ticks = [0.50]
	for frac: float in ticks:
		var px: float = bar_x + bar_w * frac
		draw_line(Vector2(px, bar_y - 3.0), Vector2(px, bar_y + bar_h + 3.0), Color(1.0, 0.92, 0.66, 0.75), 1.4, true)
	# Decorative golden organic branch tips on left & right
	draw_polyline(PackedVector2Array([Vector2(bar_x - 2.0, bar_y + bar_h * 0.5), Vector2(bar_x - 16.0, bar_y + bar_h * 0.5 - 5.0), Vector2(bar_x - 24.0, bar_y + bar_h * 0.5)]), gold, 1.6, true)
	draw_polyline(PackedVector2Array([Vector2(bar_x + bar_w + 2.0, bar_y + bar_h * 0.5), Vector2(bar_x + bar_w + 16.0, bar_y + bar_h * 0.5 - 5.0), Vector2(bar_x + bar_w + 24.0, bar_y + bar_h * 0.5)]), gold, 1.6, true)
