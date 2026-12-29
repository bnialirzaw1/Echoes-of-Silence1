class_name MobileCombatControls
extends Control
## Ergonomic Touch Combat Controls for Android & Mobile Browsers (Section 22).
## - Multi-touch virtual movement joystick on left (or right in left-handed mode)
## - Ergonomic curved layout of transparent circular glass buttons with soft golden edges
##   and animated radial cooldown rings on the opposite side
## - Automatically hides locked abilities until discovered
## - Supports adjustable size, opacity, vertical offset, left-handed mode, and haptic feedback.

const JOY_BASE_RADIUS := 68.0
const JOY_KNOB_RADIUS := 28.0

var _joy_touch_idx: int = -1
var _joy_center: Vector2 = Vector2(126.0, 580.0)
var _joy_vec: Vector2 = Vector2.ZERO
var _joy_pressed_actions: Dictionary = {}

# Button descriptors: id -> {action, label_fa, ability_req, radius, base_offset, touch_idx, cd_ratio, ready}
var _buttons: Array[Dictionary] = []
var _cooldown_snapshot: Dictionary = {}
var _active_enabled: bool = true
var _interact_hint_active: bool = false
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_init_buttons()
	visible = _should_show_touch()
	GameState.stats_changed.connect(queue_redraw)
	GameState.settings_changed.connect(queue_redraw)


func _should_show_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")


func set_controls_enabled(enabled: bool) -> void:
	_active_enabled = enabled
	if not enabled:
		_release_all_inputs()
	visible = enabled and _should_show_touch()


func set_interact_hint_active(active: bool) -> void:
	if _interact_hint_active != active:
		_interact_hint_active = active
		queue_redraw()


func update_cooldowns(cd_map: Dictionary) -> void:
	_cooldown_snapshot = cd_map


func _init_buttons() -> void:
	# Curved thumb-reach arc relative to bottom-right anchor (mirrored cleanly in left-handed mode)
	_buttons = [
		{"id": "jump", "action": "jump", "label": "پرش", "req": "", "r": 42.0, "off": Vector2(-92.0, -86.0), "touch": -1},
		{"id": "spirit_orb", "action": "spirit_orb", "label": "گوی", "req": "spirit_orb", "r": 40.0, "off": Vector2(-190.0, -78.0), "touch": -1},
		{"id": "light_blade", "action": "light_blade", "label": "تیغه", "req": "light_blade", "r": 38.0, "off": Vector2(-176.0, -172.0), "touch": -1},
		{"id": "divine_shield", "action": "divine_shield", "label": "سپر", "req": "divine_shield", "r": 36.0, "off": Vector2(-84.0, -184.0), "touch": -1},
		{"id": "spirit_dash", "action": "spirit_dash", "label": "شتاب", "req": "spirit_dash", "r": 36.0, "off": Vector2(-276.0, -118.0), "touch": -1},
		{"id": "light_explosion", "action": "light_explosion", "label": "موج", "req": "light_explosion", "r": 36.0, "off": Vector2(-264.0, -212.0), "touch": -1},
		{"id": "mothers_embrace", "action": "mothers_embrace", "label": "مادر", "req": "mothers_embrace", "r": 38.0, "off": Vector2(-168.0, -264.0), "touch": -1},
		{"id": "spirit_thread", "action": "silver_grapple", "label": "رشته", "req": "spirit_thread", "r": 40.0, "off": Vector2(-356.0, -104.0), "touch": -1, "contextual": true},
		{"id": "resonance_pulse", "action": "resonance_pulse", "label": "هم‌آوایی", "req": "resonance_pulse", "r": 34.0, "off": Vector2(-348.0, -196.0), "touch": -1},
		{"id": "moonlit_phase", "action": "moonlit_phase", "label": "مهتاب", "req": "moonlit_phase", "r": 34.0, "off": Vector2(-260.0, -296.0), "touch": -1},
		{"id": "interact", "action": "interact", "label": "تعامل", "req": "", "r": 32.0, "off": Vector2(-78.0, -274.0), "touch": -1},
	]


func _is_button_visible(btn: Dictionary) -> bool:
	var req: String = str(btn["req"])
	if req == "spirit_thread":
		if not (GameState.has_ability("spirit_thread") or GameState.has_ability("silver_grapple")):
			return false
		var st_info: Dictionary = _cooldown_snapshot.get("spirit_thread", {})
		return bool(st_info.get("contextual_ready", false)) or bool(st_info.get("active", false))
	if req == "resonance_pulse":
		return GameState.has_ability("resonance_pulse") or GameState.has_ability("memory_vision")
	if req.is_empty():
		return true
	return GameState.has_ability(req)


func _get_button_center(btn: Dictionary) -> Vector2:
	var vp := size
	var sc := GameState.mobile_btn_scale
	var off: Vector2 = btn["off"]
	var off_y := GameState.mobile_btn_offset_y
	if GameState.mobile_left_handed:
		return Vector2(-off.x * sc, vp.y + off.y * sc + off_y)
	return Vector2(vp.x + off.x * sc, vp.y + off.y * sc + off_y)


func _get_joy_origin() -> Vector2:
	var vp := size
	var off_y := GameState.mobile_btn_offset_y
	if GameState.mobile_left_handed:
		return Vector2(vp.x - 128.0, vp.y - 122.0 + off_y)
	return Vector2(128.0, vp.y - 122.0 + off_y)


func _input(event: InputEvent) -> void:
	if not visible or not _active_enabled or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			_handle_touch_down(ev.index, ev.position)
		else:
			_handle_touch_up(ev.index)
	elif event is InputEventScreenDrag:
		var dev := event as InputEventScreenDrag
		if dev.index == _joy_touch_idx:
			_update_joystick(dev.position)


func _handle_touch_down(idx: int, pos: Vector2) -> void:
	var sc := GameState.mobile_btn_scale
	# 1. Check combat buttons first
	for btn in _buttons:
		if not _is_button_visible(btn):
			continue
		var center := _get_button_center(btn)
		var rad := float(btn["r"]) * sc * 1.15
		if pos.distance_to(center) <= rad:
			btn["touch"] = idx
			Input.action_press(str(btn["action"]))
			if GameState.mobile_haptics:
				Input.vibrate_handheld(16)
			queue_redraw()
			return

	# 2. Check joystick half of screen
	var vp_w := size.x
	var on_joy_side := (pos.x > vp_w * 0.55) if GameState.mobile_left_handed else (pos.x < vp_w * 0.45)
	if on_joy_side and _joy_touch_idx == -1:
		_joy_touch_idx = idx
		_joy_center = _get_joy_origin()
		_update_joystick(pos)


func _handle_touch_up(idx: int) -> void:
	if idx == _joy_touch_idx:
		_joy_touch_idx = -1
		_joy_vec = Vector2.ZERO
		_sync_joy_actions()
		queue_redraw()
		return
	for btn in _buttons:
		if int(btn["touch"]) == idx:
			btn["touch"] = -1
			Input.action_release(str(btn["action"]))
			queue_redraw()


func _update_joystick(pos: Vector2) -> void:
	var diff := pos - _joy_center
	var max_r := JOY_BASE_RADIUS * GameState.mobile_btn_scale
	if diff.length() > max_r:
		diff = diff.normalized() * max_r
	_joy_vec = diff / maxf(max_r, 1.0)
	_sync_joy_actions()
	queue_redraw()


func _sync_joy_actions() -> void:
	_set_joy_action("move_left", _joy_vec.x < -0.22, absf(_joy_vec.x))
	_set_joy_action("move_right", _joy_vec.x > 0.22, absf(_joy_vec.x))
	_set_joy_action("move_up", _joy_vec.y < -0.45, absf(_joy_vec.y))
	_set_joy_action("move_down", _joy_vec.y > 0.45, absf(_joy_vec.y))


func _set_joy_action(act: String, pressed: bool, strength: float) -> void:
	var was: bool = bool(_joy_pressed_actions.get(act, false))
	if pressed:
		Input.action_press(act, clampf(strength, 0.35, 1.0))
		_joy_pressed_actions[act] = true
	elif was:
		Input.action_release(act)
		_joy_pressed_actions[act] = false


func _release_all_inputs() -> void:
	_joy_touch_idx = -1
	_joy_vec = Vector2.ZERO
	_sync_joy_actions()
	for btn in _buttons:
		if int(btn["touch"]) != -1:
			btn["touch"] = -1
			Input.action_release(str(btn["action"]))


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var alpha := GameState.mobile_btn_opacity
	var sc := GameState.mobile_btn_scale
	var font := UIThemeHelper.get_sahel_bold()

	# 1. Draw translucent glass virtual joystick
	var jc := _get_joy_origin()
	var jr := JOY_BASE_RADIUS * sc
	draw_circle(jc, jr, Color(0.02, 0.08, 0.11, 0.30 * alpha))
	draw_arc(jc, jr, 0.0, TAU, 36, Color(0.95, 0.85, 0.56, 0.52 * alpha), 1.6, true)
	var knob := jc + _joy_vec * (jr * 0.72)
	draw_circle(knob, JOY_KNOB_RADIUS * sc, Color(0.85, 0.96, 0.98, 0.42 * alpha))
	draw_arc(knob, JOY_KNOB_RADIUS * sc, 0.0, TAU, 24, Color(1.0, 0.90, 0.60, 0.78 * alpha), 1.5, true)

	# 2. Draw curved glass ability buttons with radial cooldown rings
	for btn in _buttons:
		if not _is_button_visible(btn):
			continue
		var center := _get_button_center(btn)
		var r := float(btn["r"]) * sc
		var pressed := int(btn["touch"]) != -1
		var bid: String = str(btn["id"])

		var is_mv_slot := (bid == "resonance_pulse") and GameState.has_ability("memory_vision")
		var cd_info: Dictionary = _cooldown_snapshot.get("memory_vision" if is_mv_slot else bid, {})
		var cd_val := float(cd_info.get("cd", 0.0))
		var max_cd := maxf(0.01, float(cd_info.get("max_cd", 1.0)))
		var cd_frac := clampf(cd_val / max_cd, 0.0, 1.0)
		var is_mv_active := is_mv_slot and bool(cd_info.get("active", false))
		var is_silver_shield := (bid == "divine_shield") and GameState.has_ability("silver_reflection")
		var is_ult_ready := (bid == "mothers_embrace") and GameState.is_ultimate_ready()
		var is_ctx_thread := (bid == "spirit_thread")
		var is_ctx_interact := (bid == "interact") and _interact_hint_active

		var bg_col := Color(0.04, 0.14, 0.18, (0.58 if pressed else 0.36) * alpha)
		var rim_col := Color(0.98, 0.88, 0.58, (0.95 if pressed else 0.62) * alpha)
		if is_silver_shield:
			rim_col = Color(0.92, 0.96, 1.0, (0.98 if pressed else 0.80) * alpha)
		if is_ult_ready or is_ctx_thread or is_mv_active or is_ctx_interact:
			var pulse := 0.75 + 0.25 * sin(_time * 4.5)
			draw_circle(center, r + 6.0, Color(1.0, 0.88, 0.54, 0.24 * pulse * alpha))
			rim_col = Color(1.0, 0.92, 0.66, 0.96 * alpha)

		draw_circle(center, r, bg_col)
		draw_arc(center, r, 0.0, TAU, 32, rim_col, 1.8 if pressed else 1.3, true)

		# Animated radial cooldown or active duration ring
		if is_mv_active:
			var rem_frac := clampf(float(cd_info.get("remaining", 0.0)) / maxf(0.1, float(cd_info.get("duration", 8.0))), 0.0, 1.0)
			draw_arc(center, r - 3.5, -PI * 0.5, -PI * 0.5 + TAU * rem_frac, 28, Color(1.0, 0.90, 0.56, 0.92 * alpha), 3.0, true)
		elif cd_frac > 0.01:
			draw_arc(center, r - 3.5, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cd_frac), 28, Color(0.45, 0.95, 1.0, 0.85 * alpha), 3.0, true)

		if font != null:
			var lbl: String = "خاطره" if is_mv_slot else str(btn["label"])
			var fsz := int(round(14.0 * sc))
			var tsz := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			draw_string(font, center + Vector2(-tsz.x * 0.5, fsz * 0.36), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.98, 0.95, 0.86, 0.92 * alpha))
