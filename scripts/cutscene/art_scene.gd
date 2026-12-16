extends RefCounted
class_name ArtScene

var p: float = 0.0
var t: float = 0.0
var font: Font
var rect: Rect2
var lw: float = 2.0

func setup(r: Rect2, line_width: float, f: Font) -> void:
	rect = r
	lw = line_width
	font = f

func update(delta: float, progress: float) -> void:
	t += delta
	p = progress

func draw(_ci: CanvasItem) -> void:
	pass

func _ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)

func _ease_out_back(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)

func _ease_in_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _seg(prog: float, start: float, end: float) -> float:
	if end <= start:
		return 1.0 if prog >= end else 0.0
	return clampf((prog - start) / (end - start), 0.0, 1.0)

func _sym(ci: CanvasItem, pos: Vector2, ch: String, fs: int, col: Color, alpha := 1.0) -> void:
	if alpha <= 0.0 or fs <= 0:
		return
	var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(font, Vector2(pos.x - w * 0.5, pos.y + fs * 0.35), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.r, col.g, col.b, col.a * alpha))

func _sparkle(ci: CanvasItem, pos: Vector2, rad: float, col: Color, alpha: float) -> void:
	if alpha <= 0.0 or rad <= 0.0:
		return
	ci.draw_circle(pos, rad, Color(col.r, col.g, col.b, col.a * alpha))
	ci.draw_circle(pos, rad * 2.2, Color(col.r, col.g, col.b, col.a * alpha * 0.22))
