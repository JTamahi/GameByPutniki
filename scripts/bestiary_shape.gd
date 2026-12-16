extends Control

var sides := 4
var col := Color.WHITE
var rad := 60.0
var morph := false
var slide := 0.0
var alpha := 1.0
var tm := 0.0
var hero := false

func _process(delta):
	tm += delta
	queue_redraw()

func _draw():
	if hero:
		_draw_hero()
		return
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

func _draw_hero():
	var c := size * 0.5 + Vector2(slide * 260.0, sin(tm * 2.0) * 4.0 - 14.0)
	var k := rad / 45.0
	draw_set_transform(Vector2(c.x, size.y * 0.5 - 14.0 + rad * 1.08), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, rad * 0.8, Color(0.1, 0.15, 0.3, 0.12 * alpha))
	draw_set_transform(c - Vector2(0, 7) * k, sin(tm * 1.4) * 0.07, Vector2(k, k))
	_pi_parts(Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _bez(a: Vector2, b: Vector2, c: Vector2, n := 18) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var u = float(i) / (n - 1)
		pts.append(a.lerp(b, u).lerp(b.lerp(c, u), u))
	return pts

func _stroke(pts: PackedVector2Array, w0: float, w1: float, col2: Color):
	var left = PackedVector2Array()
	var right = PackedVector2Array()
	var n = pts.size()
	for i in n:
		var tg = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		var nr = Vector2(-tg.y, tg.x).normalized()
		var w = lerpf(w0, w1, float(i) / (n - 1)) * 0.5
		left.append(pts[i] + nr * w)
		right.append(pts[i] - nr * w)
	right.reverse()
	draw_colored_polygon(left + right, col2)
	draw_circle(pts[0], w0 * 0.5, col2)
	draw_circle(pts[n - 1], w1 * 0.5, col2)

func _pi_parts(col2: Color):
	var bar = PackedVector2Array([Vector2(38, -24), Vector2(-18, -24)]) + _bez(Vector2(-18, -24), Vector2(-36, -24), Vector2(-39, -5), 20)
	_stroke(bar, 11, 9, col2)
	_stroke(_bez(Vector2(-11, -22), Vector2(-8, 24), Vector2(-24, 34), 24), 11, 16, col2)
	_stroke(_bez(Vector2(17, -22), Vector2(13, 28), Vector2(24, 36), 24), 12, 10, col2)
	_stroke(_bez(Vector2(24, 36), Vector2(33, 38), Vector2(34, 27), 14), 10, 6, col2)
