extends Control

var output := Vector2.ZERO
var active := false
var touch_index := -1
var knob_offset := Vector2.ZERO

func _ready():
	add_to_group("joystick")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220, 220)

func _radius() -> float:
	var r = minf(size.x, size.y) * 0.5
	return r if r > 0 else 110.0

func _input(event):
	var center = global_position + size * 0.5
	var r = _radius()
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and (event.position - center).length() <= r * 1.3:
			touch_index = event.index; active = true; _update(event.position, center, r)
		elif not event.pressed and event.index == touch_index:
			_release()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update(event.position, center, r)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and (event.position - center).length() <= r * 1.3:
			active = true; _update(event.position, center, r)
		elif not event.pressed and active and touch_index == -1:
			_release()
	elif event is InputEventMouseMotion and active and touch_index == -1:
		_update(event.position, center, r)

func _update(pos, center, r):
	var v = pos - center
	if v.length() > r: v = v.normalized() * r
	output = v / r
	knob_offset = v
	queue_redraw()

func _release():
	active = false; touch_index = -1
	output = Vector2.ZERO; knob_offset = Vector2.ZERO
	queue_redraw()

func _draw():
	var c = size * 0.5
	var r = _radius()
	draw_circle(c, r, Color(1, 1, 1, 0.06))
	draw_arc(c, r, 0, TAU, 48, UI.ca(UI.CYAN, 0.5), 2)
	draw_circle(c + knob_offset, r * 0.4, UI.ca(UI.CYAN, 0.6))
