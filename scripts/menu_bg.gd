extends Control

const CHALK := Color(0.1, 0.2, 0.55)
const GRID := Color(0.45, 0.65, 0.9, 0.3)
const SYMBOLS := ["π", "Σ", "Δ", "Γ", "x", "y", "=", "+", "−", "²", "θ", "α", "β", "λ", "μ", "ω"]

var items := []

func _ready():
	var rng = RandomNumberGenerator.new()
	rng.seed = 20260611
	for i in 45:
		items.append({
			"p": Vector2(rng.randf(), rng.randf()),
			"s": rng.randi_range(22, 64),
			"v": rng.randf_range(0.006, 0.02),
			"a": rng.randf_range(0.08, 0.22),
			"r": rng.randf_range(-0.3, 0.3),
			"t": SYMBOLS[rng.randi() % SYMBOLS.size()],
		})

func _process(_d):
	queue_redraw()

func _draw():
	var step := size.y / 18.0
	var lw := maxf(2.0, size.y / 300.0)
	var x := 0.0
	while x <= size.x + 1.0:
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID, lw)
		x += step
	var y := 0.0
	while y <= size.y + 1.0:
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID, lw)
		y += step
	var f = ThemeDB.fallback_font
	var now = Time.get_ticks_msec() / 1000.0
	for it in items:
		var py = fposmod(it.p.y - it.v * now + 0.1, 1.2) - 0.1
		var pos = Vector2(it.p.x * size.x, py * size.y)
		draw_set_transform(pos, it.r, Vector2.ONE)
		draw_string(f, Vector2.ZERO, it.t, HORIZONTAL_ALIGNMENT_LEFT, -1, it.s, Color(CHALK.r, CHALK.g, CHALK.b, it.a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
