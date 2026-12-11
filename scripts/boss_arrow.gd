extends Node2D

var pos := Vector2.ZERO
var ang := 0.0
var col := Color.RED
var show_it := false

func _process(_d):
	show_it = false
	var boss = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.is_boss and not e.ghost:
			boss = e
			break
	if boss:
		var vp = get_viewport()
		var size = vp.get_visible_rect().size
		var sp = vp.get_canvas_transform() * boss.global_position
		if not Rect2(Vector2.ZERO, size).grow(boss.radius).has_point(sp):
			var c = size * 0.5
			var dir = (sp - c).normalized()
			var half = size * 0.5 - Vector2(50, 90)
			var sx = INF if absf(dir.x) < 0.001 else half.x / absf(dir.x)
			var sy = INF if absf(dir.y) < 0.001 else half.y / absf(dir.y)
			pos = c + dir * minf(sx, sy)
			ang = dir.angle()
			col = boss.color
			show_it = true
	queue_redraw()

func _draw():
	if not show_it: return
	draw_set_transform(pos, ang, Vector2.ONE)
	var pts = PackedVector2Array([Vector2(22, 0), Vector2(-14, -16), Vector2(-6, 0), Vector2(-14, 16)])
	draw_colored_polygon(pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color("1A2B5C"), 2.5)
