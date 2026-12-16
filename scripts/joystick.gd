extends Control

var output := Vector2.ZERO
var active := false
var touch_index := -1
var using_mouse := false
var knob_offset := Vector2.ZERO
var base_pos := Vector2.ZERO
var rest_pos := Vector2.ZERO
var _r := 110.0

var vis := 0.0:
	set(v):
		vis = v
		queue_redraw()
var _tw: Tween

func _fade(to: float, t: float) -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "vis", to, t)

func _ready():
	add_to_group("joystick")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(apply_settings)
	apply_settings()

func apply_settings():
	_r = 110.0 * float(Game.settings.joy_size)
	var margin := _r + 36.0
	var x = margin if Game.settings.joy_side == "left" else size.x - margin
	rest_pos = Vector2(x, size.y - _r - 140.0)
	if not active:
		base_pos = rest_pos
	queue_redraw()

func _in_zone(p: Vector2) -> bool:
	if p.y < size.y * 0.25:
		return false
	if bool(Game.settings.joy_float):
		var left = Game.settings.joy_side == "left"
		return p.x < size.x * 0.5 if left else p.x > size.x * 0.5
	return p.distance_to(rest_pos) <= _r * 1.4

func _input(event):
	if get_tree().paused:
		if active:
			_release()
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and not using_mouse and _in_zone(event.position):
			touch_index = event.index
			_begin(event.position)
		elif not event.pressed and event.index == touch_index:
			_release()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and touch_index == -1 and not active and _in_zone(event.position):
			using_mouse = true
			_begin(event.position)
		elif not event.pressed and using_mouse:
			_release()
	elif event is InputEventMouseMotion and using_mouse:
		_update(event.position)

func _begin(pos: Vector2):
	active = true
	_fade(1.0, 0.12)
	if bool(Game.settings.joy_float):
		base_pos = Vector2(clampf(pos.x, _r, size.x - _r), clampf(pos.y, _r, size.y - _r))
	else:
		base_pos = rest_pos
	_update(pos)

func _update(pos: Vector2):
	var v = pos - base_pos
	if v.length() > _r:
		v = v.normalized() * _r
	output = v / _r
	if output.length() < 0.1:
		output = Vector2.ZERO
	knob_offset = v
	queue_redraw()

func _release():
	active = false
	touch_index = -1
	using_mouse = false
	output = Vector2.ZERO
	knob_offset = Vector2.ZERO
	_fade(0.0, 0.22)
	_tw.finished.connect(func(): if not active: base_pos = rest_pos)
	queue_redraw()

func _draw():
	if vis <= 0.01:
		return
	var r := _r * (0.88 + 0.12 * vis)
	var c := UI.CYAN
	draw_circle(base_pos, r, UI.ca(c, 0.07 * vis))
	draw_arc(base_pos, r, 0, TAU, 64, UI.ca(c, 0.55 * vis), 3.0, true)
	draw_arc(base_pos, r * 0.62, 0, TAU, 48, UI.ca(c, 0.18 * vis), 1.5, true)
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0)
		draw_line(base_pos + d * r * 0.84, base_pos + d * r * 0.98, UI.ca(c, 0.6 * vis), 3.0, true)
	var kp := base_pos + knob_offset
	var kr := _r * 0.4
	draw_circle(kp + Vector2(0, 4), kr, Color(0, 0, 0, 0.12 * vis))
	draw_circle(kp, kr, UI.ca(c, 0.85 * vis))
	draw_arc(kp, kr, 0, TAU, 32, Color(1, 1, 1, 0.9 * vis), 2.5, true)
	draw_circle(kp - Vector2(kr * 0.25, kr * 0.25), kr * 0.25, Color(1, 1, 1, 0.45 * vis))
