extends CanvasLayer
## Minimal Cinematic HUD for Echoes of Silence (Section 25).
## - Small organic bottom-center HUD: five luminous life petals, circular spiritual energy
##   indicator, delicate golden ornamental border, and tiny memory counter.
## - Sparingly uses translucent frosted-glass effects; hides unnecessary chrome during exploration.
## - Temporary contextual hints & tutorial cues that fade in/out smoothly.
## - Animated Persian RTL Memory Journal & delicate Persian RTL Pause overlay.

signal resume_requested
signal restart_requested
signal title_requested
signal quality_toggled
signal continue_after_ending_requested
signal next_chapter_requested

var _font_bold: FontVariation
var _font_regular: FontVariation
var _font_marhey_semi: FontVariation
var _font_marhey_med: FontVariation
var _font_sahel_bold: FontVariation
var _font_sahel_reg: FontVariation
var _font_gandom: FontVariation
var _is_touch: bool = false
var _hud_time: float = 0.0
var _ending_title_glow: Label
var _pause_particles: UIGoldParticles

var _organic_hud: OrganicHudWidget
var _boss_health_bar: BossHealthBar
var _mobile_controls: MobileCombatControls
var _pause_corner_btn: Button
var _hidden_badge: PanelContainer
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _prompt_target_alpha: float = 0.0
var _toast_panel: PanelContainer
var _toast_title: Label
var _toast_sub: Label
var _toast_timer: float = 0.0
var _toast_target_alpha: float = 0.0
var _flash_rect: ColorRect
var _flash_alpha: float = 0.0
var _flash_color: Color = Color(0.55, 0.96, 1.0, 0.0)

var _pause_overlay: Control
var _complete_overlay: Control
var _complete_stats: Label
var _pause_audio_btn: Button
var _quality_btn: Button
var _reduced_motion_btn: Button
var _reduced_flash_btn: Button
var _mobile_left_btn: Button
var _memory_journal: Control
var _journal_paused_game: bool = false

var _cinema_root: Control
var _cinema_fade_rect: ColorRect
var _cinema_fade_alpha: float = 0.0
var _cinema_fade_target: float = 0.0
var _cinema_fade_rate: float = 1.0
var _cinema_top: ColorRect
var _cinema_bottom: Control
var _cinema_caption: Label
var _cinema_skip_lbl: Label
var _hud_root: MarginContainer
var _cue_panel: PanelContainer
var _cue_title: Label
var _cue_sub: Label
var _cue_target_alpha: float = 0.0

var _memory_overlay: ColorRect
var _memory_image: TextureRect
var _memory_title: Label
var _memory_caption: Label
var _memory_hint: Label
var _memory_target_alpha: float = 0.0

var _relic_overlay: Control
var _relic_image: TextureRect
var _relic_title: Label
var _relic_sub: Label
var _relic_target_alpha: float = 0.0

var _persian_panel: PanelContainer
var _persian_speaker: Label
var _persian_label: Label
var _persian_target_alpha: float = 0.0

var _ending_card_overlay: Control
var _ending_title_persian: Label
var _ending_sub_box: VBoxContainer
var _ending_stats_label: Label
var _ending_card_target_alpha: float = 0.0
var _ending_sub_target_alpha: float = 0.0

var _journal_scene: PackedScene = preload("res://scenes/memory_journal.tscn")


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIThemeHelper.preload_fonts()
	_is_touch = DisplayServer.is_touchscreen_available()
	_font_bold = UIThemeHelper.get_display_bold()
	_font_regular = UIThemeHelper.get_display_regular()
	_font_marhey_semi = UIThemeHelper.get_marhey_semibold()
	_font_marhey_med = UIThemeHelper.get_marhey_medium()
	_font_sahel_bold = UIThemeHelper.get_sahel_bold()
	_font_sahel_reg = UIThemeHelper.get_sahel_regular()
	_font_gandom = UIThemeHelper.get_gandom()

	_build_hud()
	_build_cinematic_overlay()
	_build_memory_overlay()
	_build_relic_closeup_overlay()
	_build_persian_dialogue_overlay()
	_build_ending_card_overlay()
	_build_pause_overlay()
	_build_complete_overlay()
	_build_memory_journal()

	GameState.stats_changed.connect(_refresh_stats)
	GameState.region_changed.connect(_on_region_changed)
	GameState.ability_unlocked.connect(_on_ability_unlocked)
	GameState.sanctuary_activated.connect(_on_sanctuary_activated)
	GameState.lore_whisper.connect(_on_lore_whisper)
	GameState.memory_collected.connect(_on_memory_collected)
	GameState.secret_discovered.connect(_on_secret_discovered)
	GameState.puzzle_solved.connect(_on_puzzle_solved)
	GameState.story_clue_unlocked.connect(_on_story_clue_unlocked)
	GameState.chapter_completed.connect(_on_chapter_completed)
	if GameState.has_signal("energy_depleted_feedback"):
		GameState.energy_depleted_feedback.connect(_on_energy_depleted)
	if GameState.has_signal("boss_encounter_started"):
		GameState.boss_encounter_started.connect(_on_boss_encounter_started)
	if GameState.has_signal("boss_health_changed"):
		GameState.boss_health_changed.connect(_on_boss_health_changed)
	if GameState.has_signal("boss_defeated"):
		GameState.boss_defeated.connect(_on_boss_defeated)
	if GameState.has_signal("ability_unavailable_feedback"):
		GameState.ability_unavailable_feedback.connect(_on_ability_unavailable)
	if GameState.has_signal("side_quest_updated"):
		GameState.side_quest_updated.connect(_on_side_quest_updated)
	if PerfManager != null and PerfManager.has_signal("webgl_context_state_changed"):
		PerfManager.webgl_context_state_changed.connect(_on_webgl_context_state_changed)
	_refresh_stats()


func _on_webgl_context_state_changed(lost: bool) -> void:
	if not lost and is_inside_tree():
		show_toast("بازیابی گرافیک", "ارتباط گرافیکی بازی با موفقیت بازیابی شد.", 3.2)


func _build_hud() -> void:
	# Screen-space subtle vignette flash for dodge/damage
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(0.5, 0.95, 1.0, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

	var root := MarginContainer.new()
	_hud_root = root
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 22)
	root.add_theme_constant_override("margin_right", 22)
	root.add_theme_constant_override("margin_top", 18)
	root.add_theme_constant_override("margin_bottom", 14)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var layout := Control.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(layout)

	# Discreet, tiny circular golden pause glyph in the top-right corner (no rectangular HUD bar)
	_pause_corner_btn = Button.new()
	_pause_corner_btn.text = "⏸"
	_pause_corner_btn.focus_mode = Control.FOCUS_NONE
	_pause_corner_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pause_corner_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause_corner_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var btn_sz := 82.0 if _is_touch else 38.0
	_pause_corner_btn.custom_minimum_size = Vector2(btn_sz, btn_sz)
	_pause_corner_btn.add_theme_font_override("font", _font_bold)
	_pause_corner_btn.add_theme_font_size_override("font_size", 26 if _is_touch else 15)
	var is_ch2 := GameState.active_chapter == 2
	var circle_bg_n := Color(0.058, 0.052, 0.125, 0.50) if is_ch2 else Color(0.015, 0.07, 0.10, 0.36)
	var circle_bd_n := Color(0.84, 0.78, 0.96, 0.48) if is_ch2 else Color(0.93, 0.81, 0.50, 0.36)
	var circle_bg_h := Color(0.14, 0.12, 0.28, 0.76) if is_ch2 else Color(0.04, 0.14, 0.18, 0.68)
	var circle_bd_h := UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT if is_ch2 else Color(0.98, 0.89, 0.58, 0.82)
	var circle_n := UIThemeHelper.make_frosted_panel(circle_bg_n, circle_bd_n, int(btn_sz * 0.5), 0, 0, 1)
	var circle_h := UIThemeHelper.make_frosted_panel(circle_bg_h, circle_bd_h, int(btn_sz * 0.5), 0, 0, 1)
	_pause_corner_btn.add_theme_stylebox_override("normal", circle_n)
	_pause_corner_btn.add_theme_stylebox_override("hover", circle_h)
	_pause_corner_btn.add_theme_stylebox_override("pressed", circle_h)
	_pause_corner_btn.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_SILVER if is_ch2 else Color(0.95, 0.90, 0.72, 0.72))
	_pause_corner_btn.add_theme_color_override("font_hover_color", UIThemeHelper.COLOR_GOLD_BRIGHT)
	_pause_corner_btn.pressed.connect(func() -> void:
		toggle_pause()
	)
	layout.add_child(_pause_corner_btn)

	# Top-center poetic whisper toast (fades in/out smoothly; hidden during normal exploration)
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.offset_top = 26
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(
			Color(0.056, 0.050, 0.125, 0.64) if is_ch2 else Color(0.015, 0.075, 0.10, 0.54),
			UIThemeHelper.COLOR_CH2_GOLD_BORDER if is_ch2 else Color(0.93, 0.81, 0.50, 0.48),
			18, 26, 10, 1
		)
	)
	_toast_panel.visible = false
	_toast_panel.modulate.a = 0.0
	layout.add_child(_toast_panel)

	var toast_vb := VBoxContainer.new()
	toast_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	toast_vb.add_theme_constant_override("separation", 3)
	toast_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(toast_vb)

	_toast_title = Label.new()
	UIThemeHelper.style_marhey_title(_toast_title, 25 if _is_touch else 21, true, HORIZONTAL_ALIGNMENT_CENTER)
	toast_vb.add_child(_toast_title)

	_toast_sub = Label.new()
	UIThemeHelper.apply_rtl(_toast_sub)
	_toast_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_sub.add_theme_font_override("font", _font_sahel_reg)
	_toast_sub.add_theme_font_size_override("font_size", 18 if _is_touch else 15)
	_toast_sub.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_DEFAULT)
	toast_vb.add_child(_toast_sub)

	# Bottom-center minimal organic cluster (clear of bottom-left & bottom-right mobile gamepad!)
	var bottom_vb := VBoxContainer.new()
	bottom_vb.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_vb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom_vb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_vb.add_theme_constant_override("separation", 6)
	bottom_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(bottom_vb)

	# Temporary contextual tutorial cue (Sahel)
	_cue_panel = PanelContainer.new()
	_cue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cue_panel.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.015, 0.07, 0.10, 0.56), Color(0.95, 0.85, 0.56, 0.44), 16, 20, 8, 1)
	)
	_cue_panel.visible = false
	_cue_panel.modulate.a = 0.0
	var cue_vb := VBoxContainer.new()
	cue_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cue_vb.add_theme_constant_override("separation", 2)
	cue_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cue_panel.add_child(cue_vb)
	_cue_title = Label.new()
	UIThemeHelper.apply_rtl(_cue_title)
	_cue_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cue_title.add_theme_font_override("font", _font_sahel_bold)
	_cue_title.add_theme_font_size_override("font_size", 19 if _is_touch else 15)
	_cue_title.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_SELECTED)
	cue_vb.add_child(_cue_title)
	_cue_sub = Label.new()
	UIThemeHelper.apply_rtl(_cue_sub)
	_cue_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cue_sub.add_theme_font_override("font", _font_sahel_reg)
	_cue_sub.add_theme_font_size_override("font_size", 16 if _is_touch else 13)
	_cue_sub.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_DEFAULT)
	cue_vb.add_child(_cue_sub)
	bottom_vb.add_child(_cue_panel)

	# Delicate hidden-in-foliage indicator (Sahel)
	_hidden_badge = PanelContainer.new()
	_hidden_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hidden_badge.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.02, 0.12, 0.10, 0.58), Color(0.45, 0.88, 0.68, 0.50), 14, 14, 4, 1)
	)
	_hidden_badge.visible = false
	var hid_lbl := Label.new()
	UIThemeHelper.apply_rtl(hid_lbl)
	hid_lbl.text = "✦  پنهان در میان برگ‌ها"
	hid_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hid_lbl.add_theme_font_override("font", _font_sahel_reg)
	hid_lbl.add_theme_font_size_override("font_size", 17 if _is_touch else 13)
	hid_lbl.add_theme_color_override("font_color", Color(0.76, 0.98, 0.84))
	_hidden_badge.add_child(hid_lbl)
	bottom_vb.add_child(_hidden_badge)

	# Temporary contextual interact hint (Sahel)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.015, 0.08, 0.11, 0.58), Color(0.95, 0.85, 0.56, 0.45), 14, 16, 5, 1)
	)
	_prompt_panel.visible = false
	_prompt_panel.modulate.a = 0.0
	_prompt_label = Label.new()
	UIThemeHelper.apply_rtl(_prompt_label)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_override("font", _font_sahel_reg)
	_prompt_label.add_theme_font_size_override("font_size", 19 if _is_touch else 14)
	_prompt_label.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_DEFAULT)
	_prompt_panel.add_child(_prompt_label)
	bottom_vb.add_child(_prompt_panel)

	# Small Organic Bottom-Center HUD Widget:
	# Circular Spiritual Energy + 5 Luminous Life Petals + Delicate Gold Border + Tiny Memory Counter + Ultimate Ring
	_organic_hud = OrganicHudWidget.new()
	_organic_hud.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom_vb.add_child(_organic_hud)

	# Elegant Top-Center Organic Boss Health Bar (hidden outside boss encounter)
	_boss_health_bar = BossHealthBar.new()
	_boss_health_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_health_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_health_bar.offset_top = 12
	layout.add_child(_boss_health_bar)

	# Ergonomic Mobile Touch Combat Controls (auto-shown on touch devices)
	_mobile_controls = MobileCombatControls.new()
	add_child(_mobile_controls)


func _build_memory_journal() -> void:
	_memory_journal = _journal_scene.instantiate() as Control
	add_child(_memory_journal)
	if _memory_journal.has_signal("closed"):
		_memory_journal.closed.connect(_on_journal_closed)


func open_memory_journal() -> void:
	if _memory_journal == null or _complete_overlay.visible:
		return
	if _memory_journal.has_method("is_journal_open") and bool(_memory_journal.call("is_journal_open")):
		return
	_journal_paused_game = not get_tree().paused
	if _journal_paused_game:
		get_tree().paused = true
		PillowfortGamepad.clear_controls()
	_memory_journal.call("open_journal")


func toggle_memory_journal() -> void:
	if _memory_journal == null:
		return
	if _memory_journal.has_method("is_journal_open") and bool(_memory_journal.call("is_journal_open")):
		_memory_journal.call("close_journal")
	else:
		open_memory_journal()


func is_journal_open() -> bool:
	return _memory_journal != null and _memory_journal.has_method("is_journal_open") and bool(_memory_journal.call("is_journal_open"))


func _on_journal_closed() -> void:
	if _journal_paused_game and not _pause_overlay.visible:
		_journal_paused_game = false
		get_tree().paused = false
		resume_requested.emit()


func _build_pause_overlay() -> void:
	var is_ch2 := GameState.active_chapter == 2
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.025, 0.022, 0.062, 0.78) if is_ch2 else Color(0.008, 0.035, 0.05, 0.74)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	_pause_particles = UIGoldParticles.new()
	_pause_overlay.add_child(_pause_particles)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	UIThemeHelper.apply_rtl(card)
	card.custom_minimum_size = Vector2(410, 0)
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_chapter_panel(is_ch2, 22, 32, 26, false, true)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(vb)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 11)
	card.add_child(vb)

	var title := Label.new()
	title.text = "توقف بازی"
	UIThemeHelper.style_marhey_title(title, 32 if _is_touch else 28, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.95, 0.85, 0.58, 0.45) if is_ch2 else Color(0.95, 0.85, 0.56, 0.35)
	vb.add_child(sep)

	var resume_btn := Button.new()
	resume_btn.text = "ادامه بازی"
	UIThemeHelper.style_chapter_menu_button(resume_btn, 21, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, true, is_ch2)
	UIThemeHelper.attach_sahel_hover_fx(resume_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	resume_btn.pressed.connect(func() -> void:
		toggle_pause(false)
		resume_requested.emit()
	)
	vb.add_child(resume_btn)

	var journal_btn := Button.new()
	journal_btn.text = "دفترچه خاطرات"
	UIThemeHelper.style_chapter_menu_button(journal_btn, 20, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false, is_ch2)
	UIThemeHelper.attach_sahel_hover_fx(journal_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	journal_btn.pressed.connect(func() -> void:
		open_memory_journal()
	)
	vb.add_child(journal_btn)

	_quality_btn = Button.new()
	_quality_btn.text = "کیفیت تصویر: " + UIThemeHelper.get_persian_quality_label(GameState.quality_level)
	UIThemeHelper.style_delicate_menu_button(_quality_btn, 19, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(_quality_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	_quality_btn.pressed.connect(func() -> void:
		GameState.cycle_quality()
		_quality_btn.text = "کیفیت تصویر: " + UIThemeHelper.get_persian_quality_label(GameState.quality_level)
		quality_toggled.emit()
	)
	vb.add_child(_quality_btn)

	_pause_audio_btn = Button.new()
	_pause_audio_btn.text = "صدا: " + ("بی‌صدا" if AudioManager.muted else "روشن")
	UIThemeHelper.style_delicate_menu_button(_pause_audio_btn, 19, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(_pause_audio_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	_pause_audio_btn.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.muted)
		_pause_audio_btn.text = "صدا: " + ("بی‌صدا" if AudioManager.muted else "روشن")
	)
	vb.add_child(_pause_audio_btn)

	var music_vol_btn := Button.new()
	music_vol_btn.name = "PauseMusicVolBtn"
	music_vol_btn.text = UIThemeHelper.to_persian_digits("صدای موسیقی: %d٪" % int(round(AudioManager.music_volume * 100.0)))
	UIThemeHelper.style_delicate_menu_button(music_vol_btn, 18, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(music_vol_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	music_vol_btn.pressed.connect(func() -> void:
		var steps := [1.0, 0.75, 0.5, 0.25, 0.0]
		var next_v := 1.0
		for si in range(steps.size()):
			if absf(AudioManager.music_volume - float(steps[si])) < 0.08:
				next_v = float(steps[(si + 1) % steps.size()])
				break
		AudioManager.set_music_volume(next_v)
		GameState.music_volume = next_v
		GameState.notify_settings_changed()
		music_vol_btn.text = UIThemeHelper.to_persian_digits("صدای موسیقی: %d٪" % int(round(next_v * 100.0)))
	)
	vb.add_child(music_vol_btn)

	var sfx_vol_btn := Button.new()
	sfx_vol_btn.name = "PauseSfxVolBtn"
	sfx_vol_btn.text = UIThemeHelper.to_persian_digits("جلوه‌های صوتی: %d٪" % int(round(AudioManager.sfx_volume * 100.0)))
	UIThemeHelper.style_delicate_menu_button(sfx_vol_btn, 18, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(sfx_vol_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	sfx_vol_btn.pressed.connect(func() -> void:
		var steps := [1.0, 0.75, 0.5, 0.25, 0.0]
		var next_v := 1.0
		for si in range(steps.size()):
			if absf(AudioManager.sfx_volume - float(steps[si])) < 0.08:
				next_v = float(steps[(si + 1) % steps.size()])
				break
		AudioManager.set_sfx_volume(next_v)
		GameState.sfx_volume = next_v
		GameState.notify_settings_changed()
		sfx_vol_btn.text = UIThemeHelper.to_persian_digits("جلوه‌های صوتی: %d٪" % int(round(next_v * 100.0)))
		AudioManager.play_sfx("sanctuary", -10.0, 1.15)
	)
	vb.add_child(sfx_vol_btn)

	_reduced_motion_btn = Button.new()
	_reduced_motion_btn.text = "کاهش حرکت: " + ("روشن" if GameState.reduced_motion else "خاموش")
	UIThemeHelper.style_delicate_menu_button(_reduced_motion_btn, 18, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(_reduced_motion_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	_reduced_motion_btn.pressed.connect(func() -> void:
		GameState.reduced_motion = not GameState.reduced_motion
		_reduced_motion_btn.text = "کاهش حرکت: " + ("روشن" if GameState.reduced_motion else "خاموش")
		GameState.notify_settings_changed()
	)
	vb.add_child(_reduced_motion_btn)

	_reduced_flash_btn = Button.new()
	_reduced_flash_btn.text = "کاهش درخشش: " + ("روشن" if GameState.reduced_flash else "خاموش")
	UIThemeHelper.style_delicate_menu_button(_reduced_flash_btn, 18, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(_reduced_flash_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	_reduced_flash_btn.pressed.connect(func() -> void:
		GameState.reduced_flash = not GameState.reduced_flash
		_reduced_flash_btn.text = "کاهش درخشش: " + ("روشن" if GameState.reduced_flash else "خاموش")
		GameState.notify_settings_changed()
	)
	vb.add_child(_reduced_flash_btn)

	if _is_touch:
		_mobile_left_btn = Button.new()
		_mobile_left_btn.text = "حالت چپ‌دست: " + ("روشن" if GameState.mobile_left_handed else "خاموش")
		UIThemeHelper.style_delicate_menu_button(_mobile_left_btn, 18, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
		_mobile_left_btn.pressed.connect(func() -> void:
			GameState.mobile_left_handed = not GameState.mobile_left_handed
			_mobile_left_btn.text = "حالت چپ‌دست: " + ("روشن" if GameState.mobile_left_handed else "خاموش")
			GameState.notify_settings_changed()
		)
		vb.add_child(_mobile_left_btn)

	var restart_btn := Button.new()
	restart_btn.text = "بازگشت به آخرین محراب"
	UIThemeHelper.style_delicate_menu_button(restart_btn, 19, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(restart_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	restart_btn.pressed.connect(func() -> void:
		toggle_pause(false)
		restart_requested.emit()
	)
	vb.add_child(restart_btn)

	var title_btn := Button.new()
	title_btn.text = "بازگشت به منوی اصلی"
	UIThemeHelper.style_delicate_menu_button(title_btn, 19, _is_touch, HORIZONTAL_ALIGNMENT_CENTER, false)
	UIThemeHelper.attach_sahel_hover_fx(title_btn, HORIZONTAL_ALIGNMENT_CENTER, _pause_particles)
	title_btn.pressed.connect(func() -> void:
		toggle_pause(false)
		title_requested.emit()
	)
	vb.add_child(title_btn)


func _build_complete_overlay() -> void:
	_complete_overlay = ColorRect.new()
	_complete_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_complete_overlay.color = Color(0.01, 0.06, 0.09, 0.84)
	_complete_overlay.visible = false
	add_child(_complete_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_complete_overlay.add_child(center)

	var card := PanelContainer.new()
	UIThemeHelper.apply_rtl(card)
	card.custom_minimum_size = Vector2(490, 0)
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.02, 0.09, 0.12, 0.92), Color(0.96, 0.86, 0.58, 0.78), 22, 32, 28, 1)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(vb)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "«پایان فصل اول»"
	UIThemeHelper.style_marhey_title(title, 34, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "جنگل ارواح فراموش‌شده نور لومی را به یاد خواهد سپرد."
	UIThemeHelper.style_gandom_story_label(sub, 19, HORIZONTAL_ALIGNMENT_CENTER, 1.9)
	vb.add_child(sub)

	_complete_stats = Label.new()
	UIThemeHelper.apply_rtl(_complete_stats)
	_complete_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_stats.add_theme_font_override("font", _font_sahel_reg)
	_complete_stats.add_theme_font_size_override("font_size", 15)
	_complete_stats.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_DEFAULT)
	vb.add_child(_complete_stats)

	var back_btn := Button.new()
	back_btn.text = "بازگشت به منوی اصلی"
	UIThemeHelper.style_frosted_action_button(back_btn, true, _is_touch)
	back_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		title_requested.emit()
	)
	vb.add_child(back_btn)


func _process(delta: float) -> void:
	_hud_time += delta
	if _ending_title_persian != null and _ending_card_overlay != null and _ending_card_overlay.visible:
		var fy := sin(_hud_time * 1.4) * 3.0
		_ending_title_persian.position.y = fy
		var sh := 0.5 + 0.5 * sin(_hud_time * 1.8)
		_ending_title_persian.add_theme_color_override(
			"font_color",
			UIThemeHelper.COLOR_MARHEY_GOLD.lerp(UIThemeHelper.COLOR_MARHEY_HIGHLIGHT, sh * 0.65)
		)
		if _ending_title_glow != null and is_instance_valid(_ending_title_glow):
			_ending_title_glow.position.y = fy
			_ending_title_glow.modulate.a = 0.72 + 0.28 * sh

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_target_alpha = 0.0
	if _toast_panel != null:
		var ta := _toast_panel.modulate.a
		if not is_equal_approx(ta, _toast_target_alpha):
			var next_ta := move_toward(ta, _toast_target_alpha, delta * 2.2)
			_toast_panel.modulate.a = next_ta
			_toast_panel.visible = next_ta > 0.01

	if _prompt_panel != null:
		var pa := _prompt_panel.modulate.a
		if not is_equal_approx(pa, _prompt_target_alpha):
			var next_pa := move_toward(pa, _prompt_target_alpha, delta * 3.8)
			_prompt_panel.modulate.a = next_pa
			_prompt_panel.visible = next_pa > 0.01

	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.8)
		_flash_rect.color = Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha)
	if _cinema_fade_rect != null and not is_equal_approx(_cinema_fade_alpha, _cinema_fade_target):
		_cinema_fade_alpha = move_toward(_cinema_fade_alpha, _cinema_fade_target, delta * _cinema_fade_rate)
		_cinema_fade_rect.color.a = _cinema_fade_alpha
		_cinema_fade_rect.visible = _cinema_fade_alpha > 0.004
	if _cue_panel != null:
		var cur_a := _cue_panel.modulate.a
		if not is_equal_approx(cur_a, _cue_target_alpha):
			var next_a := move_toward(cur_a, _cue_target_alpha, delta * 2.4)
			_cue_panel.modulate.a = next_a
			_cue_panel.visible = next_a > 0.01
	if _memory_overlay != null:
		var mem_a := _memory_overlay.modulate.a
		if not is_equal_approx(mem_a, _memory_target_alpha):
			var next_ma := move_toward(mem_a, _memory_target_alpha, delta * 1.6)
			_memory_overlay.modulate.a = next_ma
			_memory_overlay.visible = next_ma > 0.01
	if _relic_overlay != null:
		var rel_a := _relic_overlay.modulate.a
		if not is_equal_approx(rel_a, _relic_target_alpha):
			var next_ra := move_toward(rel_a, _relic_target_alpha, delta * 1.4)
			_relic_overlay.modulate.a = next_ra
			_relic_overlay.visible = next_ra > 0.01
	if _persian_panel != null:
		var per_a := _persian_panel.modulate.a
		if not is_equal_approx(per_a, _persian_target_alpha):
			var next_pa2 := move_toward(per_a, _persian_target_alpha, delta * 2.0)
			_persian_panel.modulate.a = next_pa2
			_persian_panel.visible = next_pa2 > 0.01
	if _ending_card_overlay != null:
		var end_a := _ending_card_overlay.modulate.a
		if not is_equal_approx(end_a, _ending_card_target_alpha):
			var next_ea := move_toward(end_a, _ending_card_target_alpha, delta * 0.75)
			_ending_card_overlay.modulate.a = next_ea
			_ending_card_overlay.visible = next_ea > 0.01
	if _ending_sub_box != null:
		var sub_a := _ending_sub_box.modulate.a
		if not is_equal_approx(sub_a, _ending_sub_target_alpha):
			var next_sa := move_toward(sub_a, _ending_sub_target_alpha, delta * 0.9)
			_ending_sub_box.modulate.a = next_sa
			_ending_sub_box.visible = next_sa > 0.01


func _build_memory_overlay() -> void:
	_memory_overlay = ColorRect.new()
	_memory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_memory_overlay.color = Color(0.01, 0.05, 0.07, 0.82)
	_memory_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memory_overlay.visible = false
	_memory_overlay.modulate.a = 0.0
	add_child(_memory_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memory_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.02, 0.09, 0.12, 0.92), Color(0.96, 0.86, 0.58, 0.72), 20, 26, 22, 1)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	_memory_title = Label.new()
	UIThemeHelper.style_marhey_title(_memory_title, 28 if _is_touch else 25, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_memory_title)

	var img_frame := PanelContainer.new()
	img_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img_frame.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.015, 0.06, 0.08, 0.95), Color(0.95, 0.85, 0.56, 0.45), 14, 6, 6, 1)
	)
	vb.add_child(img_frame)

	_memory_image = TextureRect.new()
	_memory_image.custom_minimum_size = Vector2(680, 360)
	_memory_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_memory_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_memory_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img_frame.add_child(_memory_image)

	_memory_caption = Label.new()
	UIThemeHelper.style_gandom_story_label(_memory_caption, 22 if _is_touch else 19, HORIZONTAL_ALIGNMENT_CENTER, 1.92)
	_memory_caption.custom_minimum_size = Vector2(680, 56)
	vb.add_child(_memory_caption)

	_memory_hint = Label.new()
	UIThemeHelper.apply_rtl(_memory_hint)
	_memory_hint.text = "برای ادامه لمس کنید" if _is_touch else "برای ادامه کلید Space یا E را بزنید"
	_memory_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memory_hint.add_theme_font_override("font", _font_sahel_reg)
	_memory_hint.add_theme_font_size_override("font_size", 16 if _is_touch else 13)
	_memory_hint.add_theme_color_override("font_color", Color(0.70, 0.90, 0.90, 0.80))
	vb.add_child(_memory_hint)


func show_memory_vignette(title: String, line: String, image_path: String) -> void:
	if _memory_overlay == null:
		return
	_memory_title.text = title
	if not image_path.is_empty() and ResourceLoader.exists(image_path):
		var tex: Texture2D = load(image_path)
		_memory_image.texture = tex
		_memory_image.visible = tex != null
	else:
		_memory_image.visible = false
	_memory_overlay.visible = true
	_memory_target_alpha = 1.0
	UIThemeHelper.reveal_persian_text(_memory_caption, line, 0.72)
	if _hud_root != null:
		_hud_root.visible = false


func set_memory_vignette_line(line: String) -> void:
	if _memory_caption != null:
		UIThemeHelper.reveal_persian_text(_memory_caption, line, 0.68)


func hide_memory_vignette() -> void:
	_memory_target_alpha = 0.0
	if _hud_root != null:
		_hud_root.visible = true


func _build_relic_closeup_overlay() -> void:
	_relic_overlay = Control.new()
	_relic_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_relic_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_relic_overlay.visible = false
	_relic_overlay.modulate.a = 0.0
	add_child(_relic_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_relic_overlay.add_child(center)

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.02, 0.08, 0.10, 0.88), Color(0.98, 0.88, 0.56, 0.78), 22, 28, 22, 1)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	_relic_image = TextureRect.new()
	_relic_image.custom_minimum_size = Vector2(300, 300)
	_relic_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_relic_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_relic_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_relic_image)

	_relic_title = Label.new()
	UIThemeHelper.style_marhey_title(_relic_title, 26 if _is_touch else 23, true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_relic_title)

	_relic_sub = Label.new()
	UIThemeHelper.style_gandom_story_label(_relic_sub, 18 if _is_touch else 16, HORIZONTAL_ALIGNMENT_CENTER, 1.9)
	_relic_sub.custom_minimum_size = Vector2(460, 0)
	vb.add_child(_relic_sub)


func show_relic_closeup(title: String, subtitle: String, image_path: String) -> void:
	if _relic_overlay == null:
		return
	_relic_title.text = title
	_relic_sub.text = subtitle
	if not image_path.is_empty() and ResourceLoader.exists(image_path):
		var tex: Texture2D = load(image_path)
		_relic_image.texture = tex
		_relic_image.visible = tex != null
	else:
		_relic_image.visible = false
	_relic_overlay.visible = true
	_relic_target_alpha = 1.0


func hide_relic_closeup() -> void:
	_relic_target_alpha = 0.0


func _build_persian_dialogue_overlay() -> void:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)

	_persian_panel = PanelContainer.new()
	_persian_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_persian_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_persian_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_persian_panel.offset_bottom = -114
	_persian_panel.custom_minimum_size = Vector2(740, 0)
	_persian_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_persian_panel.visible = false
	_persian_panel.modulate.a = 0.0
	_persian_panel.add_theme_stylebox_override(
		"panel",
		UIThemeHelper.make_frosted_panel(Color(0.012, 0.052, 0.072, 0.84), Color(0.98, 0.88, 0.60, 0.62), 20, 34, 20, 1)
	)
	holder.add_child(_persian_panel)

	var vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(vb)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_persian_panel.add_child(vb)

	_persian_speaker = Label.new()
	UIThemeHelper.apply_rtl(_persian_speaker)
	_persian_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_persian_speaker.add_theme_font_override("font", _font_sahel_bold)
	_persian_speaker.add_theme_font_size_override("font_size", 17 if _is_touch else 14)
	_persian_speaker.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_SELECTED)
	vb.add_child(_persian_speaker)

	# 3. GANDOM — Emotional Persian dialogue (#FFF8E9 pearl-white, 1.95x line spacing, gradual Persian-safe reveal)
	_persian_label = Label.new()
	UIThemeHelper.style_gandom_story_label(_persian_label, 30 if _is_touch else 26, HORIZONTAL_ALIGNMENT_CENTER, 1.95, false)
	_persian_label.custom_minimum_size = Vector2(660, 48)
	vb.add_child(_persian_label)


func show_persian_dialogue(speaker_tag: String, persian_text: String, is_whisper: bool = false) -> void:
	if _persian_panel == null:
		return
	_persian_speaker.text = speaker_tag
	_persian_speaker.visible = not speaker_tag.is_empty()
	if is_whisper:
		_persian_panel.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_frosted_panel(Color(0.012, 0.054, 0.082, 0.82), Color(0.56, 0.94, 0.96, 0.58), 20, 34, 20, 1)
		)
		_persian_speaker.add_theme_color_override("font_color", Color(0.68, 0.95, 0.98, 0.90))
		_persian_label.add_theme_color_override("font_color", UIThemeHelper.COLOR_GANDOM_WHISPER)
	else:
		_persian_panel.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_frosted_panel(Color(0.014, 0.054, 0.074, 0.86), Color(0.98, 0.88, 0.60, 0.64), 20, 34, 20, 1)
		)
		_persian_speaker.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_SELECTED)
		_persian_label.add_theme_color_override("font_color", UIThemeHelper.COLOR_GANDOM_PEARL)
	_persian_panel.visible = true
	_persian_target_alpha = 1.0
	UIThemeHelper.reveal_persian_text(_persian_label, persian_text, 0.85)


func hide_persian_dialogue() -> void:
	_persian_target_alpha = 0.0


func _build_ending_card_overlay() -> void:
	_ending_card_overlay = ColorRect.new()
	_ending_card_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_card_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	_ending_card_overlay.visible = false
	_ending_card_overlay.modulate.a = 0.0
	add_child(_ending_card_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_card_overlay.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 24)
	center.add_child(vb)

	# 1. MARHEY — Luminous golden chapter ending card title
	var end_title_dict := UIThemeHelper.make_luminous_marhey_title(
		"«پایان فصل اول»",
		54 if _is_touch else 50,
		true,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var end_holder := end_title_dict["holder"] as Control
	end_holder.custom_minimum_size = Vector2(560, 82)
	_ending_title_persian = end_title_dict["main"] as Label
	_ending_title_glow = end_title_dict["glow"] as Label
	vb.add_child(end_holder)

	_ending_sub_box = VBoxContainer.new()
	_ending_sub_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_ending_sub_box.add_theme_constant_override("separation", 14)
	_ending_sub_box.visible = false
	_ending_sub_box.modulate.a = 0.0
	vb.add_child(_ending_sub_box)

	var badge := Label.new()
	badge.name = "EndingBadgeLabel"
	UIThemeHelper.apply_rtl(badge)
	badge.text = "مدرک ۰۱ ذخیره شد: گردنبند شکسته مادر   •   فصل دوم گشوده شد"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", _font_sahel_bold)
	badge.add_theme_font_size_override("font_size", 21 if _is_touch else 17)
	badge.add_theme_color_override("font_color", UIThemeHelper.COLOR_CYAN_SOFT)
	_ending_sub_box.add_child(badge)

	_ending_stats_label = Label.new()
	UIThemeHelper.apply_rtl(_ending_stats_label)
	_ending_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_stats_label.add_theme_font_override("font", _font_sahel_reg)
	_ending_stats_label.add_theme_font_size_override("font_size", 18 if _is_touch else 15)
	_ending_stats_label.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_DEFAULT)
	_ending_sub_box.add_child(_ending_stats_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	_ending_sub_box.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.name = "EndingBtnRow"
	UIThemeHelper.apply_rtl(btn_row)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	_ending_sub_box.add_child(btn_row)

	var next_ch_btn := Button.new()
	next_ch_btn.name = "NextChapterBtn"
	next_ch_btn.text = "ورود به فصل دوم؛ باغ تارهای نقره‌ای"
	UIThemeHelper.style_frosted_action_button(next_ch_btn, true, _is_touch)
	next_ch_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		hide_chapter_end_card()
		next_chapter_requested.emit()
	)
	btn_row.add_child(next_ch_btn)

	var title_btn := Button.new()
	title_btn.text = "بازگشت به منوی اصلی"
	UIThemeHelper.style_frosted_action_button(title_btn, false, _is_touch)
	title_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		hide_chapter_end_card()
		title_requested.emit()
	)
	btn_row.add_child(title_btn)

	var cont_btn := Button.new()
	cont_btn.text = "ادامه جستجو"
	UIThemeHelper.style_frosted_action_button(cont_btn, false, _is_touch)
	cont_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		hide_chapter_end_card()
		continue_after_ending_requested.emit()
	)
	btn_row.add_child(cont_btn)


func show_chapter_end_card(persian_title: String = "«پایان فصل اول»") -> void:
	if _ending_card_overlay == null:
		return
	_ending_title_persian.text = persian_title
	if _ending_title_glow != null:
		_ending_title_glow.text = persian_title
	var is_ch2 := GameState.active_chapter == 2 or persian_title.contains("دوم")
	var badge_lbl := _ending_sub_box.get_node_or_null("EndingBadgeLabel") as Label
	var next_btn := _ending_sub_box.get_node_or_null("EndingBtnRow/NextChapterBtn") as Button
	if is_ch2:
		if badge_lbl != null:
			badge_lbl.text = "سرنخ دوم ذخیره شد: انگشتر مرد ناشناس   •   فصل سوم گشوده شد"
		if next_btn != null:
			next_btn.visible = false
		var mins2 := int(GameState.ch2_play_time_sec) / 60
		var secs2 := int(GameState.ch2_play_time_sec) % 60
		_ending_stats_label.text = UIThemeHelper.to_persian_digits(
			"محراب‌ها: %d از ۱۸   •   خاطرات: %d از ۷   •   ناحیه‌های پنهان: %d از ۱۵   •   معماها: %d از ۱۰   •   زمان: %02d:%02d" % [
				GameState.ch2_activated_sanctuaries.size(),
				GameState.ch2_collected_memories.size(),
				GameState.ch2_discovered_secrets.size(),
				GameState.ch2_solved_puzzles.size(),
				mins2,
				secs2,
			]
		)
	else:
		if badge_lbl != null:
			badge_lbl.text = "مدرک ۰۱ ذخیره شد: گردنبند شکسته مادر   •   فصل دوم گشوده شد"
		if next_btn != null:
			next_btn.visible = true
		var mins := int(GameState.play_time_sec) / 60
		var secs := int(GameState.play_time_sec) % 60
		_ending_stats_label.text = UIThemeHelper.to_persian_digits(
			"محراب‌ها: %d از ۱۲   •   خاطرات: %d از ۳   •   ناحیه‌های پنهان: %d از ۸   •   زمان: %02d:%02d" % [
				GameState.activated_sanctuaries.size(),
				GameState.collected_memories.size(),
				GameState.discovered_secrets.size(),
				mins,
				secs,
			]
		)
	_ending_card_overlay.visible = true
	_ending_card_target_alpha = 1.0
	_ending_sub_box.visible = false
	_ending_sub_box.modulate.a = 0.0
	_ending_sub_target_alpha = 0.0


func reveal_chapter_end_actions() -> void:
	if _ending_sub_box != null:
		_ending_sub_box.visible = true
		_ending_sub_target_alpha = 1.0


func hide_chapter_end_card() -> void:
	_ending_card_target_alpha = 0.0
	_ending_sub_target_alpha = 0.0
	if _ending_card_overlay != null:
		_ending_card_overlay.visible = false
		_ending_card_overlay.modulate.a = 0.0
	if _ending_sub_box != null:
		_ending_sub_box.visible = false
		_ending_sub_box.modulate.a = 0.0


func set_cinematic_bars_visible(show_bars: bool) -> void:
	if _cinema_top != null:
		_cinema_top.visible = show_bars
	if _cinema_bottom != null:
		_cinema_bottom.visible = show_bars


func _build_cinematic_overlay() -> void:
	_cinema_root = Control.new()
	_cinema_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cinema_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_root.visible = false
	add_child(_cinema_root)

	_cinema_fade_rect = ColorRect.new()
	_cinema_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cinema_fade_rect.color = Color(0.0, 0.015, 0.022, 0.0)
	_cinema_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_fade_rect.visible = false
	_cinema_root.add_child(_cinema_fade_rect)

	_cinema_top = ColorRect.new()
	_cinema_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_cinema_top.custom_minimum_size = Vector2(0, 62)
	_cinema_top.offset_bottom = 62
	_cinema_top.color = Color(0.008, 0.032, 0.048, 0.88)
	_cinema_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_root.add_child(_cinema_top)

	# Localized bottom dark gradient behind cinematic subtitles for atmospheric contrast
	_cinema_bottom = UIThemeHelper.make_localized_gradient_rect(
		Vector2(0.5, 0.0),
		Vector2(0.5, 1.0),
		PackedColorArray([
			Color(0.006, 0.026, 0.038, 0.0),
			Color(0.006, 0.026, 0.038, 0.78),
			Color(0.005, 0.022, 0.032, 0.94),
		]),
		PackedFloat32Array([0.0, 0.32, 1.0])
	)
	_cinema_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_cinema_bottom.offset_top = -126
	_cinema_root.add_child(_cinema_bottom)

	var cap_vb := VBoxContainer.new()
	cap_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cap_vb.offset_top = 24
	cap_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cap_vb.add_theme_constant_override("separation", 6)
	cap_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinema_bottom.add_child(cap_vb)

	# 3. GANDOM — Cinematic subtitles (#FFF8E9 pearl-white, 1.9x line spacing)
	_cinema_caption = Label.new()
	UIThemeHelper.style_gandom_story_label(_cinema_caption, 25 if _is_touch else 22, HORIZONTAL_ALIGNMENT_CENTER, 1.9)
	cap_vb.add_child(_cinema_caption)

	_cinema_skip_lbl = Label.new()
	UIThemeHelper.apply_rtl(_cinema_skip_lbl)
	_cinema_skip_lbl.text = "برای رد کردن لمس کنید" if _is_touch else "برای رد کردن کلید Space یا Esc را بزنید"
	_cinema_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cinema_skip_lbl.add_theme_font_override("font", _font_sahel_reg)
	_cinema_skip_lbl.add_theme_font_size_override("font_size", 15 if _is_touch else 13)
	_cinema_skip_lbl.add_theme_color_override("font_color", Color(0.64, 0.88, 0.90, 0.76))
	cap_vb.add_child(_cinema_skip_lbl)


func set_cinematic_mode(active: bool) -> void:
	if _cinema_root != null:
		_cinema_root.visible = active
	if _hud_root != null:
		_hud_root.visible = not active
	if active and _cinema_skip_lbl != null:
		_cinema_skip_lbl.visible = true


func set_cinematic_skippable(skippable: bool) -> void:
	if _cinema_skip_lbl != null:
		_cinema_skip_lbl.visible = skippable


func set_blackout_alpha(alpha: float) -> void:
	_cinema_fade_alpha = clampf(alpha, 0.0, 1.0)
	_cinema_fade_target = _cinema_fade_alpha
	if _cinema_fade_rect != null:
		_cinema_fade_rect.color.a = _cinema_fade_alpha
		_cinema_fade_rect.visible = _cinema_fade_alpha > 0.004


func fade_blackout(target_alpha: float, duration: float = 2.4) -> void:
	_cinema_fade_target = clampf(target_alpha, 0.0, 1.0)
	var dist := absf(_cinema_fade_target - _cinema_fade_alpha)
	_cinema_fade_rate = dist / maxf(duration, 0.05)
	if _cinema_fade_rect != null and (_cinema_fade_alpha > 0.004 or _cinema_fade_target > 0.004):
		_cinema_fade_rect.visible = true


func set_cinematic_caption(text: String) -> void:
	if _cinema_caption != null:
		if text.begins_with("فصل ") or text.begins_with("«"):
			UIThemeHelper.style_marhey_title(_cinema_caption, 30 if _is_touch else 26, true, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			UIThemeHelper.style_gandom_story_label(_cinema_caption, 25 if _is_touch else 22, HORIZONTAL_ALIGNMENT_CENTER, 1.9)
		UIThemeHelper.reveal_persian_text(_cinema_caption, text, 0.65)


func set_tutorial_cue(title: String, subtitle: String) -> void:
	if _cue_panel == null:
		return
	_cue_title.text = title
	_cue_sub.text = subtitle
	_cue_panel.visible = true
	_cue_target_alpha = 1.0


func clear_tutorial_cue() -> void:
	_cue_target_alpha = 0.0


func _refresh_stats() -> void:
	if _organic_hud != null:
		var is_ch2 := GameState.active_chapter == 2
		var mem_cnt := GameState.ch2_collected_memories.size() if is_ch2 else GameState.collected_memories.size()
		var mem_tot := 7 if is_ch2 else 3
		_organic_hud.set_stats(
			GameState.health,
			GameState.max_health,
			GameState.energy,
			GameState.max_energy,
			mem_cnt,
			mem_tot
		)


func show_toast(title: String, subtitle: String, duration: float = 3.8) -> void:
	_toast_title.text = title
	_toast_sub.text = subtitle
	_toast_panel.visible = true
	_toast_target_alpha = 1.0
	_toast_timer = duration


func set_hidden_indicator(is_hidden: bool) -> void:
	if _hidden_badge != null:
		_hidden_badge.visible = is_hidden


func set_interact_prompt(text: String) -> void:
	if _mobile_controls != null:
		_mobile_controls.set_interact_hint_active(not text.is_empty())
	if _prompt_panel == null:
		return
	if text.is_empty():
		_prompt_target_alpha = 0.0
	else:
		_prompt_label.text = text
		_prompt_panel.visible = true
		_prompt_target_alpha = 1.0


func set_energy_recharging(active: bool) -> void:
	if _organic_hud != null:
		_organic_hud.set_recharging(active)


func _on_energy_depleted() -> void:
	if _organic_hud != null:
		_organic_hud.trigger_depleted_pulse()


func flash_screen(col: Color, alpha: float = 0.28) -> void:
	_flash_color = col
	_flash_alpha = alpha * (0.35 if GameState.reduced_flash else 1.0)


func set_combat_cooldowns(cd_map: Dictionary) -> void:
	if _organic_hud != null:
		_organic_hud.set_combat_cooldowns(cd_map)
	if _mobile_controls != null:
		_mobile_controls.update_cooldowns(cd_map)


func set_mobile_controls_enabled(enabled: bool) -> void:
	if _mobile_controls != null:
		_mobile_controls.set_controls_enabled(enabled)


func _on_boss_encounter_started(boss_name_fa: String, max_hp: float) -> void:
	if _boss_health_bar != null:
		var phases := 4 if (GameState.active_chapter == 2 and max_hp >= 2200.0) else (2 if (GameState.active_chapter == 2 and max_hp < 1200.0) else 3)
		_boss_health_bar.show_boss(boss_name_fa, max_hp, phases)


func _on_boss_health_changed(hp: float, max_hp: float, phase: int) -> void:
	if _boss_health_bar != null:
		_boss_health_bar.update_boss(hp, max_hp, phase)


func _on_boss_defeated() -> void:
	if _boss_health_bar != null:
		_boss_health_bar.hide_boss()


func _on_ability_unavailable(_ability_id: String, reason: String) -> void:
	if not reason.is_empty():
		set_interact_prompt(reason)
		_clear_unavail_prompt_soon()


func _clear_unavail_prompt_soon() -> void:
	await get_tree().create_timer(1.25).timeout
	if is_inside_tree():
		_prompt_target_alpha = 0.0


func toggle_pause(force_state: Variant = null) -> void:
	if _complete_overlay.visible:
		return
	if is_journal_open() and force_state == null:
		_memory_journal.call("close_journal")
		return
	var next_paused: bool = (not get_tree().paused) if force_state == null else bool(force_state)
	get_tree().paused = next_paused
	_pause_overlay.visible = next_paused
	if next_paused:
		if _quality_btn != null:
			_quality_btn.text = "کیفیت تصویر: " + UIThemeHelper.get_persian_quality_label(GameState.quality_level)
		if _pause_audio_btn != null:
			_pause_audio_btn.text = "صدا: " + ("بی‌صدا" if AudioManager.muted else "روشن")
		PillowfortGamepad.clear_controls()
	else:
		resume_requested.emit()


func _on_region_changed(region_name: String, subtitle: String) -> void:
	show_toast(region_name, subtitle, 3.4)


func _on_ability_unlocked(_ability_id: String, title: String, desc: String) -> void:
	if GameState.active_chapter == 2:
		show_toast("توانایی تازه بیدار شد: " + title, desc, 5.2)
	else:
		show_toast("Ability Awakened: " + title, desc, 4.8)
	flash_screen(Color(0.75, 0.94, 1.0), 0.32)


func _on_sanctuary_activated(_id: int, sanctuary_name: String) -> void:
	if GameState.active_chapter == 2:
		show_toast("محراب روشن شد", sanctuary_name + "  •  پیشرفت ذخیره شد", 3.2)
	else:
		show_toast("Sanctuary Lit", sanctuary_name + "  •  Progress Saved", 3.2)
	flash_screen(Color(0.65, 1.0, 0.90), 0.20)


func _on_lore_whisper(text: String) -> void:
	show_toast("پژواک باغ" if GameState.active_chapter == 2 else "Echo of the Forest", text, 4.4)


func _on_memory_collected(title: String, text: String, count: int) -> void:
	if GameState.active_chapter == 2:
		show_toast(UIThemeHelper.to_persian_digits("خاطره‌ی احساسی (%d از ۷): %s" % [count, title]), text, 5.2)
	else:
		show_toast("Memory Fragment (%d / 3): %s" % [count, title], text, 5.2)
	flash_screen(Color(1.0, 0.92, 0.68), 0.28)


func _on_secret_discovered(secret_name: String, desc: String, count: int) -> void:
	if GameState.active_chapter == 2:
		show_toast(UIThemeHelper.to_persian_digits("ناحیه‌ی پنهان (%d از ۱۵): %s" % [count, secret_name]), desc, 4.2)
	else:
		show_toast("Hidden Grove (%d / 8): %s" % [count, secret_name], desc, 4.0)
	flash_screen(Color(0.58, 1.0, 0.86), 0.22)


func _on_puzzle_solved(_puzzle_id: String, title: String, count: int) -> void:
	if GameState.active_chapter == 2:
		show_toast(UIThemeHelper.to_persian_digits("معمای باغ گشوده شد (%d از ۱۰)" % count), title, 4.0)
	else:
		show_toast("Forest Seal Awakened (%d / 6)" % count, title, 3.8)
	flash_screen(Color(0.45, 0.96, 1.0), 0.24)


func _on_side_quest_updated(_quest_id: String, title: String, status_text: String) -> void:
	show_toast("مأموریت فرعی: " + title, status_text, 4.4)
	flash_screen(Color(0.84, 0.94, 1.0), 0.20)


func _on_story_clue_unlocked() -> void:
	flash_screen(Color(0.75, 0.98, 1.0), 0.36)


func _on_chapter_completed() -> void:
	PillowfortGamepad.clear_controls()
	if _ending_card_overlay != null and (_ending_card_overlay.visible or _ending_card_target_alpha > 0.01):
		return
	var is_ch2 := GameState.active_chapter == 2
	var secs_total := int(GameState.ch2_play_time_sec if is_ch2 else GameState.play_time_sec)
	var mins := secs_total / 60
	var secs := secs_total % 60
	if is_ch2:
		_complete_stats.text = UIThemeHelper.to_persian_digits(
			"محراب‌ها: %d از ۱۸   •   خاطرات: %d از ۷   •   ناحیه‌های پنهان: %d از ۱۵\nمعماها: %d از ۱۰   •   گریزها: %d   •   زمان: %02d:%02d" % [
				GameState.ch2_activated_sanctuaries.size(),
				GameState.ch2_collected_memories.size(),
				GameState.ch2_discovered_secrets.size(),
				GameState.ch2_solved_puzzles.size(),
				GameState.dodges,
				mins,
				secs,
			]
		)
	else:
		_complete_stats.text = UIThemeHelper.to_persian_digits(
			"محراب‌ها: %d از ۱۲   •   خاطرات: %d از ۳   •   ناحیه‌های پنهان: %d از ۸\nمعماها: %d از ۶   •   گریزها: %d   •   زمان: %02d:%02d" % [
				GameState.activated_sanctuaries.size(),
				GameState.collected_memories.size(),
				GameState.discovered_secrets.size(),
				GameState.solved_puzzles.size(),
				GameState.dodges,
				mins,
				secs,
			]
		)
	_complete_overlay.visible = true
	get_tree().paused = true
