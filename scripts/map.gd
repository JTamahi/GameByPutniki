extends Node2D

const PAPER := Color("f7f4e8")
const GRID := Color(0.45, 0.65, 0.9, 0.45)
const RED := Color(0.85, 0.15, 0.15, 0.8)
const STEP := 40.0
const MARGIN := 90.0

func _ready():
	queue_redraw()

func _draw():
	var a: Rect2 = Game.ARENA
	draw_rect(a, PAPER)

	var x := a.position.x
	while x <= a.end.x:
		draw_line(Vector2(x, a.position.y), Vector2(x, a.end.y), GRID, -1.0)
		x += STEP
	var y := a.position.y
	while y <= a.end.y:
		draw_line(Vector2(a.position.x, y), Vector2(a.end.x, y), GRID, -1.0)
		y += STEP

	var cx := a.position.x + a.size.x / 2.0
	for i in 12:
		var w := 12.0 * (12 - i)
		draw_rect(Rect2(cx - w, a.position.y, w * 2.0, a.size.y), Color(0, 0, 0, 0.012))
	draw_line(Vector2(cx, a.position.y), Vector2(cx, a.end.y), Color(0.25, 0.25, 0.3, 0.6), 3.0)

	for sx in [a.position.x + MARGIN, a.end.x - MARGIN]:
		draw_line(Vector2(sx, a.position.y), Vector2(sx, a.end.y), RED, 2.0)
		draw_line(Vector2(sx + 6, a.position.y), Vector2(sx + 6, a.end.y), RED, 2.0)

	for i in range(1, int(a.size.y / 120.0)):
		var hy := a.position.y + i * 120.0
		draw_circle(Vector2(cx, hy), 5, Color(0.2, 0.2, 0.25, 0.5))

	draw_rect(a, Color(0.2, 0.2, 0.25, 0.8), false, 4.0)
