extends Control

var tm := 0.0

func _ready():
	custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta):
	tm += delta
	queue_redraw()

func _bez(a: Vector2, b: Vector2, c: Vector2, n := 18) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var u = float(i) / (n - 1)
		pts.append(a.lerp(b, u).lerp(b.lerp(c, u), u))
	return pts

func _stroke(pts: PackedVector2Array, w0: float, w1: float, col: Color):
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
	draw_colored_polygon(left + right, col)
	draw_circle(pts[0], w0 * 0.5, col)
	draw_circle(pts[n - 1], w1 * 0.5, col)

func _pi_parts(col: Color):
	var bar = PackedVector2Array([Vector2(38, -24), Vector2(-18, -24)]) + _bez(Vector2(-18, -24), Vector2(-36, -24), Vector2(-39, -5), 20)
	_stroke(bar, 11, 9, col)
	_stroke(_bez(Vector2(-11, -22), Vector2(-8, 24), Vector2(-24, 34), 24), 11, 16, col)
	_stroke(_bez(Vector2(17, -22), Vector2(13, 28), Vector2(24, 36), 24), 12, 10, col)
	_stroke(_bez(Vector2(24, 36), Vector2(33, 38), Vector2(34, 27), 14), 10, 6, col)

func _draw():
	var k := 1.1
	var bob := sin(tm * 2.2) * 3.0
	draw_set_transform(size * 0.5 + Vector2(0, bob) - Vector2(0, 7) * k, sin(tm * 1.5) * 0.04, Vector2(k, k))
	_pi_parts(UI.CYAN)
