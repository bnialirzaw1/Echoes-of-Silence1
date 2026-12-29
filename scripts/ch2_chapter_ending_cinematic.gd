class_name Ch2ChapterEndingCinematic
extends CanvasLayer
## Section 28: Chapter 02 Ending Cinematic ("The Crystal Mountains at Dawn")
## - Reveals enormous mountains covered in luminous crystals far beyond the Silver Palace
##   with the first rays of dawn appearing behind them.
## - Displays Lumi's quiet Persian line in Gandom font (RTL): «بابا... دارم میام پیدات کنم.»
## - Slowly pulls the camera backward as released memories rise into the sky like thousands
##   of floating stars.
## - Fades gradually to black and displays in Marhey font (#FFE6AC champagne-gold, RTL):
##     «پایان فصل دوم»
##   Then displays:
##     «فصل سوم؛ غار قلب‌های بلورین»
## - Presents clean completion summary & Return to Main Menu / Continue Exploring actions.

signal return_to_title_requested
signal continue_exploring_requested

const VISTA_IMG_PATH := "res://assets/textures/ch02_crystal_mountains_dawn.png"

var _root: Control
var _vista_tex: TextureRect
var _star_fx: _DawnMemoryStarsFX
var _top_bar: ColorRect
var _bottom_bar: Control
var _caption_lbl: Label
var _dialogue_panel: PanelContainer
var _speaker_lbl: Label
var _dialogue_lbl: Label
var _black_fade: ColorRect
var _end_titles_center: CenterContainer
var _marhey_title_1: Label
var _marhey_glow_1: Label
var _marhey_title_2: Label
var _marhey_glow_2: Label
var _actions_box: VBoxContainer
var _stats_lbl: Label

var _is_touch: bool = false
var _active: bool = false
var _time: float = 0.0
var _root_target_alpha: float = 0.0
var _dialogue_target_alpha: float = 0.0
var _black_target_alpha: float = 0.0
var _black_fade_rate: float = 0.35
var _title1_target_alpha: float = 0.0
var _title2_target_alpha: float = 0.0
var _actions_target_alpha: float = 0.0
var _pullback_active: bool = false
var _pullback_t: float = 0.0
var _dawn_progress: float = 0.0
var _dawn_target: float = 0.0


func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_touch = DisplayServer.is_touchscreen_available()
	_build_ui()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Ch2ChapterEndingRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	_root.modulate.a = 0.0
	add_child(_root)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.018, 0.042, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	# 1. Enormous luminous crystal mountains & first rays of dawn vista
	_vista_tex = TextureRect.new()
	_vista_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vista_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_vista_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(VISTA_IMG_PATH):
		_vista_tex.texture = load(VISTA_IMG_PATH)
	_root.add_child(_vista_tex)

	# 2. Animated dawn rays, warm golden necklace glow, and thousands-feel rising memory stars
	_star_fx = _DawnMemoryStarsFX.new()
	_star_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_star_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_star_fx)

	# 3. Letterbox bars & poetic caption
	_top_bar = ColorRect.new()
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.custom_minimum_size = Vector2(0, 56)
	_top_bar.offset_bottom = 56
	_top_bar.color = Color(0.008, 0.010, 0.022, 0.88)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_bar)

	_bottom_bar = UIThemeHelper.make_localized_gradient_rect(
		Vector2(0.5, 0.0),
		Vector2(0.5, 1.0),
		PackedColorArray([
			Color(0.008, 0.010, 0.022, 0.0),
			Color(0.008, 0.010, 0.022, 0.78),
			Color(0.006, 0.008, 0.018, 0.94),
		]),
		PackedFloat32Array([0.0, 0.35, 1.0])
	)
	_bottom_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.offset_top = -120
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

	# 4. Persian RTL Dialogue Panel (Gandom font) for Lumi's quiet vow
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue_panel.offset_bottom = -94
	_dialogue_panel.custom_minimum_size = Vector2(700, 0)
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_panel.visible = false
	_dialogue_panel.modulate.a = 0.0
	_dialogue_panel.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.022, 0.028, 0.056, 0.86), Color(1.0, 0.90, 0.67, 0.66), 20, 36, 18, 1)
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
	_speaker_lbl.add_theme_color_override("font_color", Color("#FFE6AC"))
	dvb.add_child(_speaker_lbl)

	_dialogue_lbl = Label.new()
	UIThemeHelper.style_gandom_story_label(_dialogue_lbl, 31 if _is_touch else 27, HORIZONTAL_ALIGNMENT_CENTER, 1.95, false)
	_dialogue_lbl.custom_minimum_size = Vector2(640, 48)
	dvb.add_child(_dialogue_lbl)

	# 5. Gradual fade-to-black curtain
	_black_fade = ColorRect.new()
	_black_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_black_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black_fade)

	# 6. Marhey champagne-gold (#FFE6AC) RTL sequential ending titles & actions
	_end_titles_center = CenterContainer.new()
	_end_titles_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_titles_center.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(_end_titles_center)

	var tvb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(tvb)
	tvb.alignment = BoxContainer.ALIGNMENT_CENTER
	tvb.add_theme_constant_override("separation", 22)
	_end_titles_center.add_child(tvb)

	var t1_dict := UIThemeHelper.make_luminous_marhey_title(
		"«پایان فصل دوم»",
		54 if _is_touch else 50,
		true,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var t1_holder := t1_dict["holder"] as Control
	t1_holder.custom_minimum_size = Vector2(680, 86)
	t1_holder.modulate.a = 0.0
	t1_holder.visible = false
	t1_holder.name = "MarheyTitle1Holder"
	_marhey_title_1 = t1_dict["main"] as Label
	_marhey_glow_1 = t1_dict["glow"] as Label
	tvb.add_child(t1_holder)

	var t2_dict := UIThemeHelper.make_luminous_marhey_title(
		"«فصل سوم؛ غار قلب‌های بلورین»",
		40 if _is_touch else 36,
		true,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var t2_holder := t2_dict["holder"] as Control
	t2_holder.custom_minimum_size = Vector2(760, 74)
	t2_holder.modulate.a = 0.0
	t2_holder.visible = false
	t2_holder.name = "MarheyTitle2Holder"
	_marhey_title_2 = t2_dict["main"] as Label
	_marhey_glow_2 = t2_dict["glow"] as Label
	tvb.add_child(t2_holder)

	_actions_box = VBoxContainer.new()
	UIThemeHelper.apply_rtl(_actions_box)
	_actions_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions_box.add_theme_constant_override("separation", 14)
	_actions_box.visible = false
	_actions_box.modulate.a = 0.0
	tvb.add_child(_actions_box)

	var badge := Label.new()
	UIThemeHelper.apply_rtl(badge)
	badge.text = "✦  سرنخ دوم ذخیره شد: انگشتر مرد ناشناس   •   فصل سوم در منوی اصلی گشوده شد  ✦"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", UIThemeHelper.get_sahel_bold())
	badge.add_theme_font_size_override("font_size", 20 if _is_touch else 16)
	badge.add_theme_color_override("font_color", UIThemeHelper.COLOR_CYAN_SOFT)
	_actions_box.add_child(badge)

	_stats_lbl = Label.new()
	UIThemeHelper.apply_rtl(_stats_lbl)
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_override("font", UIThemeHelper.get_sahel_regular())
	_stats_lbl.add_theme_font_size_override("font_size", 18 if _is_touch else 15)
	_stats_lbl.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_DEFAULT)
	_actions_box.add_child(_stats_lbl)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	_actions_box.add_child(sp)

	var btn_row := HBoxContainer.new()
	UIThemeHelper.apply_rtl(btn_row)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	_actions_box.add_child(btn_row)

	var title_btn := Button.new()
	title_btn.text = "بازگشت به منوی اصلی"
	UIThemeHelper.style_frosted_action_button(title_btn, true, _is_touch)
	title_btn.pressed.connect(func() -> void:
		close_immediately()
		return_to_title_requested.emit()
	)
	btn_row.add_child(title_btn)

	var cont_btn := Button.new()
	cont_btn.text = "ادامه جستجو در باغ"
	UIThemeHelper.style_frosted_action_button(cont_btn, false, _is_touch)
	cont_btn.pressed.connect(func() -> void:
		close_immediately()
		continue_exploring_requested.emit()
	)
	btn_row.add_child(cont_btn)


func open_dawn_vista() -> void:
	_active = true
	_time = 0.0
	_pullback_active = false
	_pullback_t = 0.0
	_dawn_progress = 0.0
	_dawn_target = 1.0
	_root_target_alpha = 1.0
	_dialogue_target_alpha = 0.0
	_black_target_alpha = 0.0
	_title1_target_alpha = 0.0
	_title2_target_alpha = 0.0
	_actions_target_alpha = 0.0

	_root.visible = true
	_root.modulate.a = 0.0
	_black_fade.color.a = 0.0
	_dialogue_panel.visible = false
	_dialogue_panel.modulate.a = 0.0
	_caption_lbl.text = ""
	var h1 := _end_titles_center.get_node_or_null("VBoxContainer/MarheyTitle1Holder") as Control
	var h2 := _end_titles_center.get_node_or_null("VBoxContainer/MarheyTitle2Holder") as Control
	if h1 != null:
		h1.visible = false
		h1.modulate.a = 0.0
	if h2 != null:
		h2.visible = false
		h2.modulate.a = 0.0
	_actions_box.visible = false
	_actions_box.modulate.a = 0.0
	if _star_fx != null:
		_star_fx.reset_state()


func set_caption(text_fa: String) -> void:
	if _caption_lbl == null:
		return
	if text_fa.is_empty():
		_caption_lbl.text = ""
	else:
		UIThemeHelper.reveal_persian_text(_caption_lbl, text_fa, 0.72)


func show_lumi_line(line_fa: String) -> void:
	_speaker_lbl.text = "لومی"
	_dialogue_panel.visible = true
	_dialogue_target_alpha = 1.0
	UIThemeHelper.reveal_persian_text(_dialogue_lbl, line_fa, 0.90)


func hide_dialogue() -> void:
	_dialogue_target_alpha = 0.0


func begin_camera_pullback_and_rising_stars() -> void:
	_pullback_active = true
	_pullback_t = 0.0
	if _star_fx != null:
		_star_fx.begin_star_ascent()


func fade_gradually_to_black(duration: float = 3.2) -> void:
	_black_target_alpha = 1.0
	_black_fade_rate = 1.0 / maxf(duration, 0.25)
	_dialogue_target_alpha = 0.0
	_caption_lbl.text = ""


func show_end_of_chapter_2_title() -> void:
	_title1_target_alpha = 1.0


func show_chapter_3_teaser_title() -> void:
	_title2_target_alpha = 1.0


func reveal_final_actions() -> void:
	var mins := int(GameState.ch2_play_time_sec) / 60
	var secs := int(GameState.ch2_play_time_sec) % 60
	_stats_lbl.text = UIThemeHelper.to_persian_digits(
		"محراب‌ها: %d از ۱۸   •   خاطرات: %d از ۷   •   ناحیه‌های پنهان: %d از ۱۵   •   معماها: %d از ۱۰   •   زمان: %02d:%02d" % [
			GameState.ch2_activated_sanctuaries.size(),
			GameState.ch2_collected_memories.size(),
			GameState.ch2_discovered_secrets.size(),
			GameState.ch2_solved_puzzles.size(),
			mins,
			secs,
		]
	)
	_actions_box.visible = true
	_actions_target_alpha = 1.0


func close_immediately() -> void:
	_active = false
	_root_target_alpha = 0.0
	if _root != null:
		_root.visible = false
		_root.modulate.a = 0.0


func _process(delta: float) -> void:
	if not _active and (_root == null or not _root.visible):
		return
	_time += delta
	_dawn_progress = move_toward(_dawn_progress, _dawn_target, delta * 0.28)

	if _root != null and not is_equal_approx(_root.modulate.a, _root_target_alpha):
		_root.modulate.a = move_toward(_root.modulate.a, _root_target_alpha, delta * 0.72)
		if _root.modulate.a <= 0.004 and _root_target_alpha <= 0.0:
			_root.visible = false

	if _dialogue_panel != null and not is_equal_approx(_dialogue_panel.modulate.a, _dialogue_target_alpha):
		_dialogue_panel.modulate.a = move_toward(_dialogue_panel.modulate.a, _dialogue_target_alpha, delta * 2.2)
		_dialogue_panel.visible = _dialogue_panel.modulate.a > 0.01

	if _black_fade != null and not is_equal_approx(_black_fade.color.a, _black_target_alpha):
		_black_fade.color.a = move_toward(_black_fade.color.a, _black_target_alpha, delta * _black_fade_rate)

	# Slow cinematic camera pull-back (starts closer on the crystal peaks & pulls gradually wide)
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)
	if _vista_tex != null:
		_vista_tex.pivot_offset = Vector2(vp.x * 0.56, vp.y * 0.44)
		if _pullback_active:
			_pullback_t = minf(1.0, _pullback_t + delta * 0.14)
		var smooth_p := _pullback_t * _pullback_t * (3.0 - 2.0 * _pullback_t)
		var start_zoom := 1.18 if not GameState.reduced_motion else 1.06
		var end_zoom := 1.00
		var cur_zoom := lerpf(start_zoom, end_zoom, smooth_p)
		_vista_tex.scale = Vector2(cur_zoom, cur_zoom)
		_vista_tex.position = Vector2(0.0, lerpf(16.0, -8.0, smooth_p) * (0.25 if GameState.reduced_motion else 1.0))

	if _star_fx != null:
		_star_fx.step_fx(delta, _dawn_progress)

	# Animate Marhey champagne-gold (#FFE6AC) titles
	var tvb := _end_titles_center.get_child(0) if _end_titles_center.get_child_count() > 0 else null
	if tvb != null:
		var h1 := tvb.get_node_or_null("MarheyTitle1Holder") as Control
		var h2 := tvb.get_node_or_null("MarheyTitle2Holder") as Control
		if h1 != null and not is_equal_approx(h1.modulate.a, _title1_target_alpha):
			h1.modulate.a = move_toward(h1.modulate.a, _title1_target_alpha, delta * 0.58)
			h1.visible = h1.modulate.a > 0.008
		if h2 != null and not is_equal_approx(h2.modulate.a, _title2_target_alpha):
			h2.modulate.a = move_toward(h2.modulate.a, _title2_target_alpha, delta * 0.52)
			h2.visible = h2.modulate.a > 0.008

	var shimmer := 0.5 + 0.5 * sin(_time * 1.75)
	var gold_col := Color("#FFE6AC").lerp(Color("#FFF4D6"), shimmer * 0.55)
	if _marhey_title_1 != null:
		_marhey_title_1.add_theme_color_override("font_color", gold_col)
		if _marhey_glow_1 != null:
			_marhey_glow_1.modulate.a = 0.72 + 0.28 * shimmer
	if _marhey_title_2 != null:
		_marhey_title_2.add_theme_color_override("font_color", gold_col)
		if _marhey_glow_2 != null:
			_marhey_glow_2.modulate.a = 0.70 + 0.30 * shimmer

	if _actions_box != null and not is_equal_approx(_actions_box.modulate.a, _actions_target_alpha):
		_actions_box.modulate.a = move_toward(_actions_box.modulate.a, _actions_target_alpha, delta * 0.85)
		_actions_box.visible = _actions_box.modulate.a > 0.01


class _DawnMemoryStarsFX extends Control:
	## Draws first rays of dawn behind the crystal mountains and hundreds of released
	## memories ascending into the sky like thousands of floating stars.
	var _t: float = 0.0
	var _dawn_p: float = 0.0
	var _ascent_active: bool = false
	var _ascent_t: float = 0.0
	var _stars: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 28028
		for i in range(180):
			_stars.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"vy": rng.randf_range(0.025, 0.095),
				"sway": rng.randf_range(4.0, 22.0),
				"freq": rng.randf_range(0.5, 1.8),
				"phase": rng.randf_range(0.0, TAU),
				"rad": rng.randf_range(1.1, 3.6),
				"is_gold": (i % 3 != 0),
			})

	func reset_state() -> void:
		_t = 0.0
		_dawn_p = 0.0
		_ascent_active = false
		_ascent_t = 0.0
		queue_redraw()

	func begin_star_ascent() -> void:
		_ascent_active = true
		_ascent_t = 0.0

	func step_fx(delta: float, dawn_progress: float) -> void:
		_t += delta
		_dawn_p = dawn_progress
		if _ascent_active:
			_ascent_t += delta
		queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return

		# 1. Warm champagne-gold & rose first rays of dawn radiating behind the crystal mountains
		var sun_origin := Vector2(sz.x * 0.67, sz.y * 0.36)
		var dawn_a := clampf(_dawn_p, 0.0, 1.0)
		for ri in range(4):
			var rad := sz.x * (0.14 + float(ri) * 0.13)
			var a := (0.15 - float(ri) * 0.032) * dawn_a * (0.90 + 0.10 * sin(_t * 1.1 + float(ri)))
			draw_circle(sun_origin, rad, Color(1.0, 0.87, 0.62, a))

		# 2. Released memories rising into the sky like thousands of floating stars
		var star_intensity := 0.28 if not _ascent_active else clampf(0.28 + _ascent_t * 0.32, 0.28, 1.0)
		var rise_speed_mult := 0.30 if not _ascent_active else lerpf(0.30, 1.85, clampf(_ascent_t * 0.28, 0.0, 1.0))
		for s in _stars:
			var sy_norm := fposmod(float(s["y"]) - _t * float(s["vy"]) * rise_speed_mult, 1.08)
			var px := float(s["x"]) * sz.x + sin(_t * float(s["freq"]) + float(s["phase"])) * float(s["sway"])
			var py := sy_norm * sz.y
			var tw := 0.55 + 0.45 * sin(_t * 3.4 + float(s["phase"]))
			var edge_a := sin(clampf(sy_norm, 0.0, 1.0) * PI)
			var a := clampf(edge_a * tw * star_intensity, 0.0, 0.96)
			if a < 0.02:
				continue
			var r: float = float(s["rad"]) * (0.82 + 0.35 * tw)
			var col := Color(1.0, 0.92, 0.68, a) if bool(s["is_gold"]) else Color(0.82, 0.94, 1.0, a)
			# Soft halo + luminous star core
			draw_circle(Vector2(px, py), r * 2.5, Color(col.r, col.g, col.b, a * 0.24))
			draw_circle(Vector2(px, py), r, col)
			if r > 2.4:
				var gl := r * 2.4 * tw
				draw_line(Vector2(px - gl, py), Vector2(px + gl, py), Color(col.r, col.g, col.b, a * 0.55), 1.0, true)
				draw_line(Vector2(px, py - gl), Vector2(px, py + gl), Color(col.r, col.g, col.b, a * 0.55), 1.0, true)
