extends Control

const CYAN = Color("00e5ff")
const VIOLET = Color("7b5cff")
const MAGENTA = Color("ff2e97")

var stars := []
var t := 0.0

func _ready():
	var rng = RandomNumberGenerator.new(); rng.randomize()
	for i in 140:
		stars.append({"p":Vector2(rng.randf(), rng.randf()), "s":rng.randf_range(0.6, 2.2), "v":rng.randf_range(0.005, 0.03), "c":_pick(rng)})

func _ca(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

func _pick(rng) -> Color:
	var r = rng.randf()
	if r < 0.6: return Color(0.8, 0.9, 1, 0.8)
	if r < 0.8: return _ca(CYAN, 0.8)
	if r < 0.92: return _ca(VIOLET, 0.8)
	return _ca(MAGENTA, 0.8)

func _process(d):
	t += d
	for s in stars:
		s.p.y += s.v * d
		if s.p.y > 1.0: s.p.y -= 1.0
	queue_redraw()

func _draw():
	for s in stars:
		var pos = Vector2(s.p.x * size.x, s.p.y * size.y)
		var tw = 0.6 + 0.4 * sin(t * 2.0 + s.p.x * 20.0)
		draw_circle(pos, s.s, Color(s.c.r, s.c.g, s.c.b, s.c.a * tw))
