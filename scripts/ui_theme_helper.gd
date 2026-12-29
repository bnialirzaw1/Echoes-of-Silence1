class_name UIThemeHelper
extends RefCounted
## Premium Three-Font Persian Typography System & Dreamlike Glass/Gold UI Helper.
##
## Font Hierarchy (offline bundled under res://assets/fonts/):
##   1. Marhey (Medium / SemiBold) — Cinematic titles, chapter headings, story headings, discoveries
##   2. Sahel  (Regular / Bold)    — Main menu, buttons, settings, pause, notifications, tutorials, HUD
##   3. Gandom (Regular)           — Lumi's dialogue, memories, narrative descriptions, journal, subtitles
##
## Official repositories:
##   - Marhey: https://github.com/google/fonts/tree/main/ofl/marhey
##   - Sahel:  https://github.com/rastikerdar/sahel-font
##   - Gandom: https://github.com/rastikerdar/gandom-font

# 1. Marhey — Cinematic Titles palette
const COLOR_MARHEY_GOLD := Color("#FFE6AC")
const COLOR_MARHEY_HIGHLIGHT := Color("#FFF4D6")
const COLOR_MARHEY_GLOW := Color(1.0, 0.88, 0.56, 0.36)

# 2. Sahel — Menus & User Interface palette
const COLOR_SAHEL_DEFAULT := Color("#F7F1E5")
const COLOR_SAHEL_SELECTED := Color("#FFD98A")
const COLOR_SAHEL_PRESSED := Color("#FFF4D6")
const COLOR_SAHEL_DISABLED := Color(0.68, 0.72, 0.70, 0.42)

# 3. Gandom — Emotional Storytelling palette
const COLOR_GANDOM_PEARL := Color("#FFF8E9")
const COLOR_GANDOM_WHISPER := Color(0.84, 0.97, 0.98, 0.96)
const COLOR_GANDOM_WARM_GLOW := Color(1.0, 0.91, 0.68, 0.24)

# Shared atmospheric accents
const COLOR_GOLD := Color(0.95, 0.85, 0.58, 0.88)
const COLOR_GOLD_SOFT := Color(0.94, 0.83, 0.54, 0.44)
const COLOR_GOLD_BRIGHT := Color("#FFE6AC")
const COLOR_IVORY := Color("#F7F1E5")
const COLOR_CYAN_SOFT := Color(0.72, 0.95, 0.94, 0.92)
const COLOR_GLASS_BG := Color(0.016, 0.068, 0.092, 0.62)
const COLOR_GLASS_DARK := Color(0.010, 0.048, 0.068, 0.82)
const COLOR_OUTLINE := Color(0.008, 0.036, 0.052, 0.78)
const COLOR_SHADOW := Color(0.006, 0.024, 0.038, 0.76)

# Chapter 02 ("The Garden of Silver Threads") — Silver & Lavender Menu Theme with Delicate Golden Highlights
const COLOR_CH2_SILVER := Color("#E4EBF8")
const COLOR_CH2_LAVENDER := Color("#C9B8F2")
const COLOR_CH2_LAVENDER_SOFT := Color(0.80, 0.74, 0.96, 0.92)
const COLOR_CH2_GLASS_BG := Color(0.058, 0.052, 0.125, 0.86)
const COLOR_CH2_GLASS_PANEL := Color(0.048, 0.044, 0.106, 0.74)
const COLOR_CH2_GLASS_DARK := Color(0.034, 0.030, 0.078, 0.90)
const COLOR_CH2_BORDER_SILVER := Color(0.78, 0.76, 0.94, 0.56)
const COLOR_CH2_GOLD_HIGHLIGHT := Color("#F7DFA0")
const COLOR_CH2_GOLD_BORDER := Color(0.95, 0.85, 0.58, 0.68)
const COLOR_CH2_OUTLINE := Color(0.035, 0.028, 0.082, 0.82)

const PERSIAN_DIGITS := ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]

# Candidate paths for official bundled font files
const MARHEY_MEDIUM_CANDIDATES := [
	"res://assets/fonts/Marhey-Medium.ttf",
	"res://assets/fonts/Marhey[wght].ttf",
	"res://assets/fonts/Marhey-Regular.ttf",
]
const MARHEY_SEMIBOLD_CANDIDATES := [
	"res://assets/fonts/Marhey-SemiBold.ttf",
	"res://assets/fonts/Marhey[wght].ttf",
	"res://assets/fonts/Marhey-Bold.ttf",
]
const SAHEL_REGULAR_CANDIDATES := [
	"res://assets/fonts/Sahel-FD.ttf",
	"res://assets/fonts/Sahel.ttf",
	"res://assets/fonts/Sahel-Regular.ttf",
]
const SAHEL_BOLD_CANDIDATES := [
	"res://assets/fonts/Sahel-Bold-FD.ttf",
	"res://assets/fonts/Sahel-Bold.ttf",
]
const GANDOM_CANDIDATES := [
	"res://assets/fonts/Gandom.ttf",
	"res://assets/fonts/Gandom-FD.ttf",
]

static var _preloaded: bool = false
static var _missing_fonts: PackedStringArray = PackedStringArray()
static var _loaded_font_paths: Dictionary = {}

static var _cache_marhey_med: FontVariation = null
static var _cache_marhey_semi: FontVariation = null
static var _cache_sahel_reg: FontVariation = null
static var _cache_sahel_bold: FontVariation = null
static var _cache_gandom: FontVariation = null
static var _cache_display_bold: FontVariation = null
static var _cache_display_reg: FontVariation = null


static func preload_fonts() -> void:
	if _preloaded:
		return
	_preloaded = true
	_missing_fonts = PackedStringArray()
	_loaded_font_paths.clear()

	# Preload all three Persian font families + English display logo fonts
	get_marhey_medium()
	get_marhey_semibold()
	get_sahel_regular()
	get_sahel_bold()
	get_gandom()
	get_display_bold()
	get_display_regular()

	if not _missing_fonts.is_empty():
		print(
			"[Typography] Missing official Persian font file(s) under res://assets/fonts/: %s. "
			% ", ".join(_missing_fonts)
			+ "Place the official TTF files (Marhey-Medium.ttf, Marhey-SemiBold.ttf, Sahel.ttf, Sahel-Bold.ttf, Gandom.ttf) "
			+ "in res://assets/fonts/ and run pf-godot-import."
		)


static func get_missing_fonts() -> PackedStringArray:
	if not _preloaded:
		preload_fonts()
	return _missing_fonts


static func get_loaded_font_report() -> Dictionary:
	if not _preloaded:
		preload_fonts()
	return _loaded_font_paths.duplicate()


static func _find_existing_font(candidates: Array, required_name: String, fallback_path: String) -> String:
	for path in candidates:
		if ResourceLoader.exists(str(path)):
			_loaded_font_paths[required_name] = str(path)
			return str(path)
	if not _missing_fonts.has(required_name):
		_missing_fonts.append(required_name)
	_loaded_font_paths[required_name] = "MISSING (%s)" % required_name
	return fallback_path


static func get_marhey_medium() -> FontVariation:
	if _cache_marhey_med != null:
		return _cache_marhey_med
	var path := _find_existing_font(MARHEY_MEDIUM_CANDIDATES, "Marhey-Medium.ttf", "res://assets/fonts/DejaVuSans-Bold.ttf")
	var weight_val := 500 if path.contains("[wght]") else 0
	_cache_marhey_med = _build_font_variation(path, weight_val)
	return _cache_marhey_med


static func get_marhey_semibold() -> FontVariation:
	if _cache_marhey_semi != null:
		return _cache_marhey_semi
	var path := _find_existing_font(MARHEY_SEMIBOLD_CANDIDATES, "Marhey-SemiBold.ttf", "res://assets/fonts/DejaVuSans-Bold.ttf")
	var weight_val := 600 if path.contains("[wght]") else 0
	_cache_marhey_semi = _build_font_variation(path, weight_val)
	return _cache_marhey_semi


static func get_sahel_regular() -> FontVariation:
	if _cache_sahel_reg != null:
		return _cache_sahel_reg
	var path := _find_existing_font(SAHEL_REGULAR_CANDIDATES, "Sahel.ttf", "res://assets/fonts/DejaVuSans.ttf")
	_cache_sahel_reg = _build_font_variation(path, 0)
	return _cache_sahel_reg


static func get_sahel_bold() -> FontVariation:
	if _cache_sahel_bold != null:
		return _cache_sahel_bold
	var path := _find_existing_font(SAHEL_BOLD_CANDIDATES, "Sahel-Bold.ttf", "res://assets/fonts/DejaVuSans-Bold.ttf")
	_cache_sahel_bold = _build_font_variation(path, 0)
	return _cache_sahel_bold


static func get_gandom() -> FontVariation:
	if _cache_gandom != null:
		return _cache_gandom
	var path := _find_existing_font(GANDOM_CANDIDATES, "Gandom.ttf", "res://assets/fonts/DejaVuSans.ttf")
	_cache_gandom = _build_font_variation(path, 0)
	return _cache_gandom


# Backwards-compatible aliases mapped to Sahel
static func get_persian_regular() -> FontVariation:
	return get_sahel_regular()


static func get_persian_bold() -> FontVariation:
	return get_sahel_bold()


# Preserved English display logo font (Spectral)
static func get_display_bold() -> FontVariation:
	if _cache_display_bold != null:
		return _cache_display_bold
	var path := "res://assets/fonts/Spectral-Bold.ttf"
	if not ResourceLoader.exists(path):
		path = "res://assets/fonts/DejaVuSans-Bold.ttf"
	_cache_display_bold = _build_font_variation(path, 0)
	return _cache_display_bold


static func get_display_regular() -> FontVariation:
	if _cache_display_reg != null:
		return _cache_display_reg
	var path := "res://assets/fonts/Spectral-Regular.ttf"
	if not ResourceLoader.exists(path):
		path = "res://assets/fonts/DejaVuSans.ttf"
	_cache_display_reg = _build_font_variation(path, 0)
	return _cache_display_reg


static func _build_font_variation(base_path: String, variable_weight: int = 0) -> FontVariation:
	var fv := FontVariation.new()
	if ResourceLoader.exists(base_path):
		var base_res: Resource = load(base_path)
		if base_res is Font:
			fv.base_font = base_res as Font
	# Never separate connected Persian letters (letter-spacing: normal)
	fv.spacing_glyph = 0
	if variable_weight > 0:
		fv.variation_opentype = {"wght": variable_weight}
	# Chain symbol & monochrome emoji fallbacks (for ✦, ◇, ⏸, •, etc.)
	var fallbacks: Array[Font] = []
	if ResourceLoader.exists("res://assets/fonts/NotoSansSymbols2-Regular.ttf"):
		fallbacks.append(load("res://assets/fonts/NotoSansSymbols2-Regular.ttf"))
	if ResourceLoader.exists("res://assets/fonts/NotoEmoji-Regular.ttf"):
		fallbacks.append(load("res://assets/fonts/NotoEmoji-Regular.ttf"))
	fv.fallbacks = fallbacks
	return fv


static func to_persian_digits(text: String) -> String:
	var out := text
	for i in range(10):
		out = out.replace(str(i), PERSIAN_DIGITS[i])
	return out


static func get_persian_quality_label(level: int) -> String:
	match level:
		2:
			return "سینمایی"
		1:
			return "بالا"
		_:
			return "متعادل"


static func apply_rtl(ctrl: Control) -> void:
	if ctrl is Label:
		var lbl := ctrl as Label
		lbl.layout_direction = Control.LAYOUT_DIRECTION_LTR
		lbl.text_direction = Control.TEXT_DIRECTION_RTL
		lbl.language = "fa"
		lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	elif ctrl is Button:
		var btn := ctrl as Button
		btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
		btn.text_direction = Control.TEXT_DIRECTION_RTL
		btn.language = "fa"
	elif ctrl is RichTextLabel:
		var rtl := ctrl as RichTextLabel
		rtl.layout_direction = Control.LAYOUT_DIRECTION_RTL
		rtl.text_direction = Control.TEXT_DIRECTION_RTL
		rtl.language = "fa"
		rtl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	else:
		ctrl.layout_direction = Control.LAYOUT_DIRECTION_RTL


## Style a Label with Marhey (Cinematic Titles): champagne-gold #FFE6AC, soft golden glow & subtle dark shadow.
static func style_marhey_title(
	lbl: Label,
	font_size: int = 38,
	semibold: bool = true,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	apply_rtl(lbl)
	lbl.horizontal_alignment = align
	lbl.add_theme_font_override("font", get_marhey_semibold() if semibold else get_marhey_medium())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", COLOR_MARHEY_GOLD)
	var is_large := font_size >= 28
	lbl.add_theme_constant_override("outline_size", 2 if is_large else 1)
	lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.09, 0.02, 0.52))
	lbl.add_theme_color_override("font_shadow_color", Color(0.008, 0.026, 0.038, 0.72 if is_large else 0.68))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 3 if is_large else 2)
	lbl.add_theme_constant_override("shadow_outline_size", 5 if is_large else 3)


## Build a dual-layer Marhey title container with a soft luminous golden outer glow behind crisp #FFE6AC text.
static func make_luminous_marhey_title(
	text: String,
	font_size: int = 44,
	semibold: bool = true,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT
) -> Dictionary:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var glow_lbl := Label.new()
	apply_rtl(glow_lbl)
	glow_lbl.text = text
	glow_lbl.horizontal_alignment = align
	glow_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow_lbl.add_theme_font_override("font", get_marhey_semibold() if semibold else get_marhey_medium())
	glow_lbl.add_theme_font_size_override("font_size", font_size)
	glow_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 0.20))
	glow_lbl.add_theme_constant_override("outline_size", 10)
	glow_lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.86, 0.50, 0.16))
	glow_lbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.85, 0.48, 0.24))
	glow_lbl.add_theme_constant_override("shadow_offset_x", 0)
	glow_lbl.add_theme_constant_override("shadow_offset_y", 0)
	glow_lbl.add_theme_constant_override("shadow_outline_size", 14)
	holder.add_child(glow_lbl)

	var main_lbl := Label.new()
	main_lbl.text = text
	style_marhey_title(main_lbl, font_size, semibold, align)
	main_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(main_lbl)

	holder.custom_minimum_size = Vector2(0, float(font_size) * 1.48)
	return {"holder": holder, "main": main_lbl, "glow": glow_lbl}


## Style a Label with Gandom (Emotional Storytelling): pearl-white #FFF8E9, 1.8-2.1 line spacing, warm clarity.
static func style_gandom_story_label(
	lbl: Label,
	font_size: int = 20,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT,
	line_height_mult: float = 1.92,
	is_whisper: bool = false
) -> void:
	apply_rtl(lbl)
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", get_gandom())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", COLOR_GANDOM_WHISPER if is_whisper else COLOR_GANDOM_PEARL)
	# Godot Label line_spacing adds extra pixels between lines; ~0.92 * font_size => ~1.92x line height
	var extra_px := maxi(10, int(round(float(font_size) * (clampf(line_height_mult, 1.8, 2.1) - 1.0))))
	lbl.add_theme_constant_override("line_spacing", extra_px)
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.06, 0.62))
	lbl.add_theme_color_override("font_shadow_color", Color(0.008, 0.026, 0.040, 0.72))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.add_theme_constant_override("shadow_outline_size", 4)


## Smooth gradual reveal of Persian storytelling text while preserving 100% of letter connections.
static func reveal_persian_text(lbl: Label, full_text: String, duration: float = 0.75) -> Tween:
	if lbl == null or not is_instance_valid(lbl):
		return null
	lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	lbl.text = full_text
	if not lbl.is_inside_tree() or full_text.is_empty():
		lbl.visible_ratio = 1.0
		lbl.modulate.a = 1.0
		return null
	lbl.visible_ratio = 0.0
	lbl.modulate.a = 0.0
	var tw := lbl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tw.tween_property(lbl, "visible_ratio", 1.0, clampf(duration, 0.25, 1.8)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 1.0, minf(duration * 0.65, 0.48)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tw


## Localized dark gradient backdrop so typography stays legible over bright bokeh & moving forest light.
static func make_localized_gradient_rect(
	from_pt: Vector2,
	to_pt: Vector2,
	colors: PackedColorArray,
	offsets: PackedFloat32Array
) -> TextureRect:
	var grad := Gradient.new()
	grad.colors = colors
	grad.offsets = offsets
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = from_pt
	gtex.fill_to = to_pt
	gtex.width = 512
	gtex.height = 256
	var tr := TextureRect.new()
	tr.texture = gtex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func make_frosted_panel(
	bg: Color = COLOR_GLASS_BG,
	border: Color = COLOR_GOLD_SOFT,
	radius: int = 16,
	pad_h: int = 24,
	pad_v: int = 16,
	border_width: int = 1
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.0, 0.02, 0.04, 0.34)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_minimal_menu_style(hover: bool = false, pressed: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if pressed:
		sb.bg_color = Color(1.0, 0.85, 0.54, 0.14)
		sb.border_color = Color(1.0, 0.89, 0.62, 0.88)
		sb.border_width_right = 3
	elif hover:
		sb.bg_color = Color(1.0, 0.85, 0.54, 0.09)
		sb.border_color = Color(1.0, 0.85, 0.54, 0.78)
		sb.border_width_right = 2
	else:
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb.border_color = Color(1.0, 0.85, 0.54, 0.0)
		sb.border_width_right = 2
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Style a Sahel menu button with #F7F1E5 default, #FFD98A selection, 250ms smooth transitions,
## gentle 1.04 scale animation, subtle translucent highlight, and soft dark shadow.
static func style_delicate_menu_button(
	btn: Button,
	font_size: int = 22,
	is_touch: bool = false,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT,
	use_bold: bool = false
) -> void:
	apply_rtl(btn)
	btn.alignment = align
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", get_sahel_bold() if use_bold else get_sahel_regular())
	btn.add_theme_font_size_override("font_size", max(font_size, 26) if is_touch else font_size)
	btn.custom_minimum_size = Vector2(248.0 if is_touch else 216.0, 64.0 if is_touch else 42.0)
	btn.add_theme_stylebox_override("normal", make_minimal_menu_style(false, false))
	btn.add_theme_stylebox_override("hover", make_minimal_menu_style(true, false))
	btn.add_theme_stylebox_override("pressed", make_minimal_menu_style(false, true))
	btn.add_theme_stylebox_override("disabled", make_minimal_menu_style(false, false))
	btn.add_theme_color_override("font_color", COLOR_SAHEL_DEFAULT)
	btn.add_theme_color_override("font_hover_color", COLOR_SAHEL_SELECTED)
	btn.add_theme_color_override("font_pressed_color", COLOR_SAHEL_PRESSED)
	btn.add_theme_color_override("font_disabled_color", COLOR_SAHEL_DISABLED)
	# Subtle dark shadow for readability (no heavy outline)
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_color_override("font_outline_color", Color(0.008, 0.032, 0.048, 0.56))
	attach_sahel_hover_fx(btn, align)


## Attach smooth 250ms 1.04 scale + soft golden illumination hover transitions to a Sahel button.
static func attach_sahel_hover_fx(btn: Button, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT, particles: UIGoldParticles = null) -> void:
	if btn == null:
		return
	btn.set_meta("_sahel_align", align)
	if particles != null:
		btn.set_meta("_sahel_particles", particles)
	if btn.has_meta("_sahel_fx_bound"):
		return
	btn.set_meta("_sahel_fx_bound", true)

	var animate_btn := func(selected: bool) -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree() or btn.disabled:
			return
		var b_align: int = int(btn.get_meta("_sahel_align", HORIZONTAL_ALIGNMENT_RIGHT))
		if b_align == HORIZONTAL_ALIGNMENT_RIGHT:
			btn.pivot_offset = Vector2(btn.size.x, btn.size.y * 0.5)
		else:
			btn.pivot_offset = btn.size * 0.5
		if btn.has_meta("_sahel_tween"):
			var old_tw: Variant = btn.get_meta("_sahel_tween")
			if old_tw is Tween and (old_tw as Tween).is_valid():
				(old_tw as Tween).kill()
		var tw := btn.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		var target_scale := Vector2(1.04, 1.04) if selected else Vector2.ONE
		var target_mod := Color(1.08, 1.04, 0.94, 1.0) if selected else Color.WHITE
		tw.tween_property(btn, "scale", target_scale, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "modulate", target_mod, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		btn.set_meta("_sahel_tween", tw)
		var p_node: Variant = btn.get_meta("_sahel_particles", null)
		if p_node is UIGoldParticles and is_instance_valid(p_node):
			if selected:
				(p_node as UIGoldParticles).set_focus_control(btn)
			else:
				(p_node as UIGoldParticles).clear_focus()

	btn.mouse_entered.connect(func() -> void: animate_btn.call(true))
	btn.mouse_exited.connect(func() -> void: animate_btn.call(false))
	btn.focus_entered.connect(func() -> void: animate_btn.call(true))
	btn.focus_exited.connect(func() -> void: animate_btn.call(false))


static func style_frosted_action_button(
	btn: Button,
	primary: bool = false,
	is_touch: bool = false
) -> void:
	apply_rtl(btn)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", get_sahel_bold() if primary else get_sahel_regular())
	btn.add_theme_font_size_override("font_size", 24 if is_touch else 17)
	btn.custom_minimum_size = Vector2(180.0 if is_touch else 148.0, 68.0 if is_touch else 40.0)
	var bg_n := Color(0.08, 0.22, 0.25, 0.72) if primary else Color(0.025, 0.10, 0.13, 0.56)
	var bg_h := Color(0.14, 0.32, 0.35, 0.84) if primary else Color(0.06, 0.18, 0.22, 0.74)
	var bd_n := Color(0.96, 0.85, 0.56, 0.76) if primary else Color(0.92, 0.82, 0.54, 0.38)
	btn.add_theme_stylebox_override("normal", make_frosted_panel(bg_n, bd_n, 16, 20, 8, 1))
	btn.add_theme_stylebox_override("hover", make_frosted_panel(bg_h, COLOR_SAHEL_SELECTED, 16, 20, 8, 1))
	btn.add_theme_stylebox_override("pressed", make_frosted_panel(Color(0.05, 0.16, 0.19, 0.88), COLOR_MARHEY_GOLD, 16, 20, 8, 1))
	btn.add_theme_color_override("font_color", COLOR_SAHEL_SELECTED if primary else COLOR_SAHEL_DEFAULT)
	btn.add_theme_color_override("font_hover_color", COLOR_MARHEY_HIGHLIGHT)
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_color_override("font_outline_color", Color(0.008, 0.032, 0.048, 0.62))
	attach_sahel_hover_fx(btn, HORIZONTAL_ALIGNMENT_CENTER)


## Chapter-aware panel StyleBox: emerald/gold for Chapter 01, silver & lavender with delicate golden highlights for Chapter 02.
static func make_chapter_panel(
	is_ch2: bool,
	radius: int = 18,
	pad_h: int = 24,
	pad_v: int = 18,
	dark_variant: bool = false,
	gold_accent: bool = true
) -> StyleBoxFlat:
	if is_ch2:
		var bg := COLOR_CH2_GLASS_DARK if dark_variant else COLOR_CH2_GLASS_BG
		var bd := COLOR_CH2_GOLD_BORDER if gold_accent else COLOR_CH2_BORDER_SILVER
		var sb := make_frosted_panel(bg, bd, radius, pad_h, pad_v, 1)
		sb.shadow_color = Color(0.03, 0.02, 0.08, 0.44)
		return sb
	var bg1 := COLOR_GLASS_DARK if dark_variant else Color(0.018, 0.078, 0.108, 0.88)
	var bd1 := Color(0.96, 0.86, 0.58, 0.64) if gold_accent else COLOR_GOLD_SOFT
	return make_frosted_panel(bg1, bd1, radius, pad_h, pad_v, 1)


static func make_chapter_menu_style(hover: bool = false, pressed: bool = false, is_ch2: bool = false) -> StyleBoxFlat:
	if not is_ch2:
		return make_minimal_menu_style(hover, pressed)
	var sb := StyleBoxFlat.new()
	if pressed:
		sb.bg_color = Color(0.76, 0.70, 0.96, 0.22)
		sb.border_color = COLOR_CH2_GOLD_HIGHLIGHT
		sb.border_width_right = 3
	elif hover:
		sb.bg_color = Color(0.78, 0.74, 0.96, 0.13)
		sb.border_color = Color(0.96, 0.86, 0.58, 0.86)
		sb.border_width_right = 2
	else:
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb.border_color = Color(0.84, 0.78, 0.98, 0.0)
		sb.border_width_right = 2
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func style_chapter_menu_button(
	btn: Button,
	font_size: int = 22,
	is_touch: bool = false,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT,
	use_bold: bool = false,
	is_ch2: bool = false
) -> void:
	if not is_ch2:
		style_delicate_menu_button(btn, font_size, is_touch, align, use_bold)
		return
	apply_rtl(btn)
	btn.alignment = align
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", get_sahel_bold() if use_bold else get_sahel_regular())
	btn.add_theme_font_size_override("font_size", max(font_size, 26) if is_touch else font_size)
	btn.custom_minimum_size = Vector2(248.0 if is_touch else 216.0, 64.0 if is_touch else 42.0)
	btn.add_theme_stylebox_override("normal", make_chapter_menu_style(false, false, true))
	btn.add_theme_stylebox_override("hover", make_chapter_menu_style(true, false, true))
	btn.add_theme_stylebox_override("pressed", make_chapter_menu_style(false, true, true))
	btn.add_theme_stylebox_override("disabled", make_chapter_menu_style(false, false, true))
	btn.add_theme_color_override("font_color", COLOR_CH2_SILVER)
	btn.add_theme_color_override("font_hover_color", COLOR_CH2_GOLD_HIGHLIGHT)
	btn.add_theme_color_override("font_pressed_color", COLOR_MARHEY_HIGHLIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.68, 0.66, 0.78, 0.42))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_color_override("font_outline_color", COLOR_CH2_OUTLINE)
	attach_sahel_hover_fx(btn, align)


static func style_chapter_action_button(
	btn: Button,
	primary: bool = false,
	is_touch: bool = false,
	is_ch2: bool = false
) -> void:
	if not is_ch2:
		style_frosted_action_button(btn, primary, is_touch)
		return
	apply_rtl(btn)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", get_sahel_bold() if primary else get_sahel_regular())
	btn.add_theme_font_size_override("font_size", 24 if is_touch else 17)
	btn.custom_minimum_size = Vector2(180.0 if is_touch else 148.0, 68.0 if is_touch else 40.0)
	var bg_n := Color(0.16, 0.13, 0.30, 0.80) if primary else Color(0.08, 0.07, 0.18, 0.66)
	var bg_h := Color(0.24, 0.20, 0.42, 0.88) if primary else Color(0.14, 0.12, 0.28, 0.80)
	var bd_n := COLOR_CH2_GOLD_BORDER if primary else COLOR_CH2_BORDER_SILVER
	btn.add_theme_stylebox_override("normal", make_frosted_panel(bg_n, bd_n, 16, 20, 8, 1))
	btn.add_theme_stylebox_override("hover", make_frosted_panel(bg_h, COLOR_CH2_GOLD_HIGHLIGHT, 16, 20, 8, 1))
	btn.add_theme_stylebox_override("pressed", make_frosted_panel(Color(0.12, 0.10, 0.24, 0.92), COLOR_MARHEY_GOLD, 16, 20, 8, 1))
	btn.add_theme_stylebox_override("disabled", make_frosted_panel(Color(0.06, 0.06, 0.12, 0.40), Color(0.55, 0.54, 0.68, 0.25), 16, 20, 8, 1))
	btn.add_theme_color_override("font_color", COLOR_CH2_GOLD_HIGHLIGHT if primary else COLOR_CH2_SILVER)
	btn.add_theme_color_override("font_hover_color", COLOR_MARHEY_HIGHLIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.66, 0.64, 0.76, 0.44))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_color_override("font_outline_color", COLOR_CH2_OUTLINE)
	attach_sahel_hover_fx(btn, HORIZONTAL_ALIGNMENT_CENTER)

