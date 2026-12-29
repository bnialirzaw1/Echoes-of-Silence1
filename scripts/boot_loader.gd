extends Control
## Lightweight boot screen shown immediately on launch (instead of a frozen
## engine splash) while the heavy title scene loads and its shaders compile.

const TARGET_SCENE := "res://scenes/title_screen.tscn"

var _frames := 0
var _started := false
var _dots_label: Label
var _elapsed := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := ColorRect.new()
	bg.color = Color(0.016, 0.027, 0.035, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title := Label.new()
	title.text = "ECHOES OF SILENCE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.97, 0.88, 0.66))
	box.add_child(title)

	var fa_title := Label.new()
	fa_title.text = "پژواک سکوت"
	fa_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fa_title.add_theme_font_size_override("font_size", 34)
	fa_title.add_theme_color_override("font_color", Color(0.97, 0.88, 0.66))
	box.add_child(fa_title)

	_dots_label = Label.new()
	_dots_label.text = "در حال بارگذاری..."
	_dots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots_label.add_theme_font_size_override("font_size", 26)
	_dots_label.add_theme_color_override("font_color", Color(0.85, 0.9, 0.88))
	box.add_child(_dots_label)

	var hint := Label.new()
	hint.text = "اجرای اول ممکن است یکی دو دقیقه طول بکشد؛ لطفاً صبر کنید."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.6, 0.66, 0.66))
	box.add_child(hint)


func _process(delta: float) -> void:
	_elapsed += delta
	if _started:
		return
	_frames += 1
	# Let the boot screen be presented for a few frames before the heavy
	# (blocking) load of the title scene starts.
	if _frames < 4:
		return
	_started = true
	call_deferred("_go_to_title")


func _go_to_title() -> void:
	var err := get_tree().change_scene_to_file(TARGET_SCENE)
	if err != OK:
		push_error("BootLoader: could not open %s (error %d)" % [TARGET_SCENE, err])
		_dots_label.text = "خطا در بارگذاری بازی (%d)" % err
