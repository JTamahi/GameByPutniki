extends Control

var sides := 4
var col := Color.WHITE
var rad := 60.0
var morph := false
var slide := 0.0
var alpha := 1.0
var tm := 0.0

func _process(delta):
	tm += delta
	queue_redraw()

func _draw():
	var c := size * 0.5 + Vector2(slide * 260.0, sin(tm * 2.0) * 4.0 - 14.0)
	var n := sides
	if morph:
		n = 3 + int(tm * 1.3) % 8
	var a0 := PI / 4.0 if n == 4 else 0.0
	var rot := tm * 0.7 + sin(tm * 1.6) * 0.25
	var pts := PackedVector2Array()
	for i in n:
		var a := a0 + rot + TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	var fc := Color(col.r, col.g, col.b, alpha)
	if morph:
		fc = Color.from_hsv(fposmod(0.06 + tm * 0.05, 1.0), 0.65, 0.88, alpha)
	draw_set_transform(Vector2(c.x, size.y * 0.5 - 14.0 + rad * 1.08), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, rad * 0.8, Color(0.1, 0.15, 0.3, 0.12 * alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_colored_polygon(pts, fc)
	var ol := pts.duplicate()
	ol.append(pts[0])
	draw_polyline(ol, Color(0, 0, 0, alpha), 3.0, true)
