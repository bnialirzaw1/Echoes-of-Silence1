class_name UIGoldParticles
extends Control
## Lightweight floating golden dust motes for Sahel menu selection & Marhey titles.
## Pure 2D _draw() particles — zero shader compilation stalls in WebGL2.

var _particles: Array[Dictionary] = []
var _target_rect: Rect2 = Rect2()
var _active: bool = false
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()

const MAX_PARTICLES := 14


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	_particles.clear()
	for i in range(MAX_PARTICLES):
		_particles.append(_make_particle(true))


func set_focus_control(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
		_active = false
		return
	var gpos := ctrl.global_position - global_position
	_target_rect = Rect2(gpos, ctrl.size)
	_active = true


func clear_focus() -> void:
	_active = false


func _make_particle(random_life: bool = false) -> Dictionary:
	var life_max := _rng.randf_range(1.4, 2.8)
	var life := _rng.randf_range(0.0, life_max) if random_life else 0.0
	return {
		"offset": Vector2(_rng.randf_range(0.06, 0.96), _rng.randf_range(0.15, 0.85)),
		"drift": Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-22.0, -9.0)),
		"radius": _rng.randf_range(1.3, 2.8),
		"phase": _rng.randf_range(0.0, TAU),
		"life": life,
		"life_max": life_max,
		"warm": _rng.randf(),
	}


func _process(delta: float) -> void:
	_time += delta
	var any_visible := _active
	for i in range(_particles.size()):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["life_max"]):
			if _active:
				_particles[i] = _make_particle(false)
			else:
				p["life"] = float(p["life_max"])
		elif float(p["life"]) < float(p["life_max"]):
			any_visible = true
	if any_visible:
		queue_redraw()


func _draw() -> void:
	if _target_rect.size.x < 2.0 or _target_rect.size.y < 2.0:
		return
	for p in _particles:
		var life := float(p["life"])
		var life_max := float(p["life_max"])
		if life >= life_max:
			continue
		var t := clampf(life / maxf(life_max, 0.01), 0.0, 1.0)
		var env := sin(t * PI)
		if env <= 0.01:
			continue
		var off: Vector2 = p["offset"]
		var drift: Vector2 = p["drift"]
		var phase := float(p["phase"])
		var base_pos := Vector2(
			_target_rect.position.x + _target_rect.size.x * off.x,
			_target_rect.position.y + _target_rect.size.y * off.y
		)
		var pos := base_pos + drift * t + Vector2(sin(_time * 2.4 + phase) * 4.5, 0.0)
		var r := float(p["radius"]) * (0.75 + 0.35 * env)
		var twinkle := 0.65 + 0.35 * sin(_time * 5.2 + phase)
		var alpha := env * twinkle * (0.85 if _active else 0.45)
		var warm := float(p["warm"])
		var col := Color("#FFE6AC").lerp(Color("#FFF4D6"), warm)
		# Soft outer golden halo
		draw_circle(pos, r * 2.6, Color(col.r, col.g, col.b, alpha * 0.20))
		# Luminous core
		draw_circle(pos, r, Color(col.r, col.g, col.b, alpha * 0.88))
