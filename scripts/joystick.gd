extends Control

var output := Vector2.ZERO
var active := false
var touch_index := -1
var using_mouse := false
var knob_offset := Vector2.ZERO
var base_pos := Vector2.ZERO
var rest_pos := Vector2.ZERO
var _r := 110.0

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
	base_pos = rest_pos
	queue_redraw()

func _draw():
	var a = 1.0 if active else 0.45
	draw_circle(base_pos, _r, Color(1, 1, 1, 0.06 * a))
	draw_arc(base_pos, _r, 0, TAU, 48, UI.ca(UI.CYAN, 0.5 * a), 2)
	draw_circle(base_pos + knob_offset, _r * 0.4, UI.ca(UI.CYAN, 0.6 * a))
