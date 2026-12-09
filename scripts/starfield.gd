extends Node2D

var stars := []
var nebulae := []

func _ready():
	var rng = RandomNumberGenerator.new(); rng.seed = 42
	for i in 260:
		stars.append({"p":Vector2(rng.randf_range(0, Game.ARENA.end.x), rng.randf_range(0, Game.ARENA.end.y)), "s":rng.randf_range(0.5, 2.0), "c":_pick(rng)})
	for i in 6:
		nebulae.append({"p":Vector2(rng.randf_range(0, Game.ARENA.end.x), rng.randf_range(0, Game.ARENA.end.y)), "r":rng.randf_range(180, 360), "c":_neb(rng)})
	queue_redraw()

func _pick(rng) -> Color:
	var r = rng.randf()
	if r < 0.7: return Color(0.85, 0.9, 1, 0.7)
	if r < 0.85: return UI.ca(UI.CYAN, 0.7)
	return UI.ca(UI.VIOLET, 0.7)

func _neb(rng) -> Color:
	var arr = [UI.ca(UI.VIOLET, 0.05), UI.ca(UI.CYAN, 0.04), UI.ca(UI.MAGENTA, 0.04)]
	return arr[rng.randi() % arr.size()]

func _draw():
	draw_rect(Game.ARENA, Color("070a1e"))
	for n in nebulae:
		draw_circle(n.p, n.r, n.c)
	for s in stars:
		draw_circle(s.p, s.s, s.c)
	draw_rect(Game.ARENA, UI.ca(UI.CYAN, 0.4), false, 3.0)
