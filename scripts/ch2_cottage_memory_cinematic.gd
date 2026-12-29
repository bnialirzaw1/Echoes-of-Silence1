class_name Ch2CottageMemoryCinematic
extends CanvasLayer
## Section 27: Full-screen cinematic memory sequence from the night Lumi's parents died.
## Renders:
## - Interior of Lumi's childhood cottage with warm flickering fireplace light & heavy rain outside
## - Arian beside the wooden table facing an unidentified man whose face is completely hidden in shadow
## - Exact Persian RTL dialogue in Gandom font
## - Dramatic wooden table strike -> slow camera focus onto the silver ring (crescent + 3 vertical lines)
## - Three loud echoing knocks -> sudden crystalline memory shatter returning to the Silver Palace

const COTTAGE_IMG_PATH := "res://assets/textures/memory_ch02_cottage_night.png"
const RING_IMG_PATH := "res://assets/textures/evidence_02_strangers_ring.png"

var _root: Control
var _bg_black: ColorRect
var _cottage_tex: TextureRect
var _ring_tex: TextureRect
var _fx_overlay: _CottageAtmosphereFX
var _top_bar: ColorRect
var _bottom_bar: Control
var _caption_lbl: Label
var _dialogue_panel: PanelContainer
var _speaker_lbl: Label
var _dialogue_lbl: Label

var _is_touch: bool = false
var _active: bool = false
var _time: float = 0.0
var _phase: String = "idle" # "cottage", "ring", "shatter"
var _phase_t: float = 0.0
var _shake_intensity: float = 0.0
var _ring_blend: float = 0.0
var _ring_zoom_t: float = 0.0
var _dialogue_target_alpha: float = 0.0
var _root_target_alpha: float = 0.0


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_touch = DisplayServer.is_touchscreen_available()
	_build_ui()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "CottageMemoryRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	_root.modulate.a = 0.0
	add_child(_root)

	_bg_black = ColorRect.new()
	_bg_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_black.color = Color(0.012, 0.010, 0.018, 1.0)
	_bg_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bg_black)

	# 1. Childhood cottage scene plate
	_cottage_tex = TextureRect.new()
	_cottage_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cottage_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cottage_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cottage_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(COTTAGE_IMG_PATH):
		_cottage_tex.texture = load(COTTAGE_IMG_PATH)
	_root.add_child(_cottage_tex)

	# 2. Stranger's silver ring close-up plate (crossfades & zooms slowly after table strike)
	_ring_tex = TextureRect.new()
	_ring_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_ring_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring_tex.visible = false
	_ring_tex.modulate.a = 0.0
	if ResourceLoader.exists(RING_IMG_PATH):
		_ring_tex.texture = load(RING_IMG_PATH)
	_root.add_child(_ring_tex)

	# 3. Dynamic fireplace flicker, falling storm rain streaks, silver glint & shatter fracture lines
	_fx_overlay = _CottageAtmosphereFX.new()
	_fx_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fx_overlay)

	# 4. Cinematic letterbox bars
	_top_bar = ColorRect.new()
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.custom_minimum_size = Vector2(0, 56)
	_top_bar.offset_bottom = 56
	_top_bar.color = Color(0.008, 0.008, 0.014, 0.92)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_bar)

	_bottom_bar = UIThemeHelper.make_localized_gradient_rect(
		Vector2(0.5, 0.0),
		Vector2(0.5, 1.0),
		PackedColorArray([
			Color(0.008, 0.008, 0.014, 0.0),
			Color(0.008, 0.008, 0.014, 0.80),
			Color(0.006, 0.006, 0.012, 0.96),
		]),
		PackedFloat32Array([0.0, 0.35, 1.0])
	)
	_bottom_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.offset_top = -124
	_root.add_child(_bottom_bar)

	var cap_center := CenterContainer.new()
	cap_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cap_center.offset_top = 34
	cap_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_child(cap_center)

	_caption_lbl = Label.new()
	UIThemeHelper.style_gandom_story_label(_caption_lbl, 23 if _is_touch else 20, HORIZONTAL_ALIGNMENT_CENTER, 1.9)
	_caption_lbl.custom_minimum_size = Vector2(780, 0)
	cap_center.add_child(_caption_lbl)

	# 5. Persian RTL Dialogue Panel (Gandom font)
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue_panel.offset_bottom = -94
	_dialogue_panel.custom_minimum_size = Vector2(740, 0)
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_panel.visible = false
	_dialogue_panel.modulate.a = 0.0
	_dialogue_panel.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.045, 0.028, 0.022, 0.88), Color(0.95, 0.78, 0.48, 0.64), 18, 34, 18, 1)
	)
	_root.add_child(_dialogue_panel)

	var dvb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(dvb)
	dvb.alignment = BoxContainer.ALIGNMENT_CENTER
	dvb.add_theme_constant_override("separation", 6)
	dvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_panel.add_child(dvb)

	_speaker_lbl = Label.new()
	UIThemeHelper.apply_rtl(_speaker_lbl)
	_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker_lbl.add_theme_font_override("font", UIThemeHelper.get_sahel_bold())
	_speaker_lbl.add_theme_font_size_override("font_size", 18 if _is_touch else 15)
	_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.54))
	dvb.add_child(_speaker_lbl)

	_dialogue_lbl = Label.new()
	UIThemeHelper.style_gandom_story_label(_dialogue_lbl, 30 if _is_touch else 26, HORIZONTAL_ALIGNMENT_CENTER, 1.95, false)
	_dialogue_lbl.custom_minimum_size = Vector2(660, 46)
	dvb.add_child(_dialogue_lbl)


func open_cottage_scene() -> void:
	_active = true
	_phase = "cottage"
	_phase_t = 0.0
	_ring_blend = 0.0
	_ring_zoom_t = 0.0
	_shake_intensity = 0.0
	_dialogue_target_alpha = 0.0
	_root_target_alpha = 1.0

	_root.visible = true
	_root.modulate.a = 0.0
	_cottage_tex.visible = true
	_cottage_tex.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_ring_tex.visible = false
	_ring_tex.modulate.a = 0.0
	_dialogue_panel.visible = false
	_dialogue_panel.modulate.a = 0.0
	_caption_lbl.text = ""
	if _fx_overlay != null:
		_fx_overlay.reset_state()


func show_dialogue(speaker_fa: String, line_fa: String, is_stranger: bool = false) -> void:
	if _dialogue_panel == null:
		return
	_speaker_lbl.text = speaker_fa
	_speaker_lbl.visible = not speaker_fa.is_empty()
	if is_stranger:
		_dialogue_panel.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_frosted_panel(Color(0.025, 0.028, 0.048, 0.90), Color(0.72, 0.78, 0.92, 0.58), 18, 34, 18, 1)
		)
		_speaker_lbl.add_theme_color_override("font_color", Color(0.80, 0.86, 0.98))
	else:
		_dialogue_panel.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_frosted_panel(Color(0.055, 0.032, 0.020, 0.88), Color(0.96, 0.80, 0.50, 0.68), 18, 34, 18, 1)
		)
		_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.56))
	_dialogue_panel.visible = true
	_dialogue_target_alpha = 1.0
	UIThemeHelper.reveal_persian_text(_dialogue_lbl, line_fa, 0.82)


func hide_dialogue() -> void:
	_dialogue_target_alpha = 0.0


func set_caption(text_fa: String) -> void:
	if _caption_lbl == null:
		return
	if text_fa.is_empty():
		_caption_lbl.text = ""
	else:
		UIThemeHelper.reveal_persian_text(_caption_lbl, text_fa, 0.65)


func transition_to_ring_focus() -> void:
	_phase = "ring"
	_phase_t = 0.0
	_ring_zoom_t = 0.0
	_shake_intensity = 1.0
	_ring_tex.visible = true
	if _fx_overlay != null:
		_fx_overlay.set_ring_focus_mode(true)
		_fx_overlay.trigger_warm_flash(0.32)


func trigger_knock_tremor(knock_index: int) -> void:
	_shake_intensity = 0.55 + float(knock_index) * 0.16
	if _fx_overlay != null:
		_fx_overlay.trigger_knock_pulse(0.36 + float(knock_index) * 0.12)


func trigger_memory_shatter() -> void:
	_phase = "shatter"
	_phase_t = 0.0
	_shake_intensity = 1.25
	_dialogue_target_alpha = 0.0
	_caption_lbl.text = ""
	if _fx_overlay != null:
		_fx_overlay.trigger_shatter()


func close_immediately() -> void:
	_active = false
	_phase = "idle"
	_root_target_alpha = 0.0
	_dialogue_target_alpha = 0.0
	if _root != null:
		_root.visible = false
		_root.modulate.a = 0.0
	if _dialogue_panel != null:
		_dialogue_panel.visible = false
		_dialogue_panel.modulate.a = 0.0


func _process(delta: float) -> void:
	if not _active and (_root == null or not _root.visible):
		return
	_time += delta
	_phase_t += delta

	# Smooth fade of root overlay
	if _root != null and not is_equal_approx(_root.modulate.a, _root_target_alpha):
		_root.modulate.a = move_toward(_root.modulate.a, _root_target_alpha, delta * 1.4)
		if _root.modulate.a <= 0.004 and _root_target_alpha <= 0.0:
			_root.visible = false

	# Smooth fade of dialogue panel
	if _dialogue_panel != null and not is_equal_approx(_dialogue_panel.modulate.a, _dialogue_target_alpha):
		_dialogue_panel.modulate.a = move_toward(_dialogue_panel.modulate.a, _dialogue_target_alpha, delta * 2.6)
		_dialogue_panel.visible = _dialogue_panel.modulate.a > 0.01

	# Camera shake decay
	_shake_intensity = maxf(0.0, _shake_intensity - delta * 2.8)
	var shake_mult := 0.25 if GameState.reduced_motion else 1.0
	var shake_px := Vector2(
		sin(_time * 58.0) * _shake_intensity * 13.0 * shake_mult,
		cos(_time * 47.0) * _shake_intensity * 9.5 * shake_mult
	)

	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)

	# Animate Ken Burns camera framing on cottage plate
	if _cottage_tex != null and _cottage_tex.visible:
		_cottage_tex.pivot_offset = vp * 0.5
		var c_zoom := 1.03 + minf(_time * 0.0045, 0.065) * (0.25 if GameState.reduced_motion else 1.0)
		_cottage_tex.scale = Vector2(c_zoom, c_zoom)
		_cottage_tex.position = Vector2(sin(_time * 0.22) * 6.0 * shake_mult, 0.0) + shake_px

	# Crossfade & slowly zoom onto the stranger's silver ring
	if _phase == "ring" or _phase == "shatter":
		_ring_blend = move_toward(_ring_blend, 1.0, delta * 1.45)
		_ring_zoom_t = minf(1.0, _ring_zoom_t + delta * 0.22)
		var smooth_z := _ring_zoom_t * _ring_zoom_t * (3.0 - 2.0 * _ring_zoom_t)
		if _ring_tex != null:
			_ring_tex.visible = _ring_blend > 0.01
			_ring_tex.modulate.a = _ring_blend
			# Focus slightly left-of-center where the engraved silver ring sits on the hand
			_ring_tex.pivot_offset = Vector2(vp.x * 0.485, vp.y * 0.56)
			var r_zoom := lerpf(1.02, 1.42 if not GameState.reduced_motion else 1.16, smooth_z)
			_ring_tex.scale = Vector2(r_zoom, r_zoom)
			_ring_tex.position = shake_px

	if _fx_overlay != null:
		_fx_overlay.step_fx(delta)


class _CottageAtmosphereFX extends Control:
	## Lightweight procedural atmospheric layer: warm flickering fireplace light,
	## heavy storm rain streaks, silver ring glint, knock dark pulses, and shatter fractures.
	var _t: float = 0.0
	var _ring_mode: bool = false
	var _warm_flash: float = 0.0
	var _knock_pulse: float = 0.0
	var _shatter_active: bool = false
	var _shatter_t: float = 0.0
	var _rain_seeds: Array[Vector4] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 27027
		for i in range(68):
			_rain_seeds.append(Vector4(
				rng.randf(),
				rng.randf(),
				rng.randf_range(0.65, 1.35),
				rng.randf_range(26.0, 62.0)
			))

	func reset_state() -> void:
		_t = 0.0
		_ring_mode = false
		_warm_flash = 0.0
		_knock_pulse = 0.0
		_shatter_active = false
		_shatter_t = 0.0
		queue_redraw()

	func set_ring_focus_mode(active: bool) -> void:
		_ring_mode = active

	func trigger_warm_flash(alpha: float) -> void:
		_warm_flash = maxf(_warm_flash, alpha * (0.35 if GameState.reduced_flash else 1.0))

	func trigger_knock_pulse(alpha: float) -> void:
		_knock_pulse = maxf(_knock_pulse, alpha)

	func trigger_shatter() -> void:
		_shatter_active = true
		_shatter_t = 0.0

	func step_fx(delta: float) -> void:
		_t += delta
		_warm_flash = maxf(0.0, _warm_flash - delta * 1.4)
		_knock_pulse = maxf(0.0, _knock_pulse - delta * 2.1)
		if _shatter_active:
			_shatter_t += delta
		queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return

		# 1. Warm flickering fireplace glow (left in cottage scene, right in ring close-up)
		var flicker := 0.72 + 0.16 * sin(_t * 6.8) + 0.12 * sin(_t * 11.3 + 0.9)
		var fire_origin := Vector2(sz.x * (0.86 if _ring_mode else 0.12), sz.y * 0.62)
		for ri in range(3):
			var rad := sz.x * (0.20 + float(ri) * 0.14)
			var a := (0.11 - float(ri) * 0.03) * flicker
			draw_circle(fire_origin, rad, Color(1.0, 0.56, 0.18, a))

		# 2. Heavy storm rain streaks drifting diagonally across window regions
		var rain_alpha := 0.15 if _ring_mode else 0.20
		for rs in _rain_seeds:
			var rx := fposmod(rs.x + _t * 0.08 * rs.z, 1.0) * sz.x
			var ry := fposmod(rs.y + _t * 0.92 * rs.z, 1.0) * sz.y
			var rlen := rs.w
			var p1 := Vector2(rx, ry)
			var p2 := p1 + Vector2(-rlen * 0.24, rlen)
			draw_line(p1, p2, Color(0.72, 0.84, 0.98, rain_alpha * (0.65 + 0.35 * rs.z)), 1.25, true)

		# 3. Subtle silver glint over the engraved crescent-and-three-lines ring
		if _ring_mode and not _shatter_active:
			var glint := pow(maxf(0.0, sin(_t * 2.4)), 4.0)
			if glint > 0.04:
				var gpos := Vector2(sz.x * 0.485, sz.y * 0.555)
				var gsz := 26.0 * glint
				var gcol := Color(0.95, 0.98, 1.0, 0.68 * glint)
				draw_line(gpos + Vector2(-gsz, 0.0), gpos + Vector2(gsz, 0.0), gcol, 2.0, true)
				draw_line(gpos + Vector2(0.0, -gsz), gpos + Vector2(0.0, gsz), gcol, 2.0, true)
				draw_circle(gpos, 7.0 * glint, Color(1.0, 0.98, 0.92, 0.48 * glint))

		# 4. Warm table-strike flash
		if _warm_flash > 0.005:
			draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.86, 0.64, _warm_flash), true)

		# 5. Dark ominous knock border pulse
		if _knock_pulse > 0.005:
			draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.015, 0.04, _knock_pulse * 0.55), true)

		# 6. Sudden crystalline memory shatter fracture lines & blinding flash
		if _shatter_active:
			var center := sz * 0.5
			var crack_grow := clampf(_shatter_t * 6.5, 0.0, 1.0)
			var fade_out := clampf(1.0 - maxf(0.0, _shatter_t - 0.16) * 2.2, 0.0, 1.0)
			var rays := 16
			for i in range(rays):
				var ang := (float(i) / float(rays)) * TAU + sin(float(i) * 2.7) * 0.14
				var max_r := sz.length() * 0.62 * crack_grow
				var mid_r := max_r * 0.46
				var p_mid := center + Vector2(cos(ang + 0.07), sin(ang + 0.07)) * mid_r
				var p_end := center + Vector2(cos(ang), sin(ang)) * max_r
				var ccol := Color(0.98, 0.96, 1.0, 0.92 * fade_out)
				draw_line(center, p_mid, ccol, 2.8, true)
				draw_line(p_mid, p_end, ccol, 1.8, true)
			# Concentric fracture rings
			for ring_i in range(3):
				var r_rad := (95.0 + float(ring_i) * 145.0) * crack_grow
				draw_arc(center, r_rad, 0.0, TAU, 24, Color(0.92, 0.95, 1.0, 0.72 * fade_out), 1.8, true)
			var flash_a := clampf(1.0 - _shatter_t * 1.9, 0.0, 0.92) * (0.45 if GameState.reduced_flash else 1.0)
			draw_rect(Rect2(Vector2.ZERO, sz), Color(0.98, 0.96, 0.92, flash_a), true)
