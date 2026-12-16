extends ArtScene
class_name ArtUnity

const INK := Color(0.1, 0.17, 0.36)
const GOLD := Color(0.85, 0.65, 0.0)

func draw(ci: CanvasItem) -> void:
	var c := rect.get_center()
	var u := minf(rect.size.x, rect.size.y)
	var rad := u * 0.30
	var e := _ease_out(p)

	# Внешние пульсирующие кольца
	for k in 2:
		var rp := fposmod(t * 0.3 + float(k) * 0.5, 1.0)
		ci.draw_arc(c, rad * (1.1 + 0.35 * rp), 0.0, TAU, 64, Color(GOLD.r, GOLD.g, GOLD.b, (1.0 - rp) * 0.22 * e), lw * 1.1, true)

	# Круг прорисовывается по сегментам
	var cnt := int(e * 72.0)
	for i in cnt:
		var a0 := TAU * float(i) / 72.0
		var a1 := TAU * float(i + 1) / 72.0 + 0.01
		ci.draw_arc(c, rad, a0, a1, 2, INK, lw * 1.8, true)

	# Диаметр d
	var dg := _seg(p, 0.25, 0.7)
	ci.draw_line(c - Vector2(rad * dg, 0), c + Vector2(rad * dg, 0), Color(INK.r, INK.g, INK.b, 0.5), lw * 1.3, true)

	# Дуга C с искрой на конце
	var cg := _seg(p, 0.5, 1.0)
	if cg > 0.0:
		var start := -PI * 0.85
		var end := start + TAU * 0.7 * _ease_out(cg)
		ci.draw_arc(c, rad, start, end, 56, GOLD, lw * 2.6, true)
		var hp := c + Vector2(cos(end), sin(end)) * rad
		_sparkle(ci, hp, 4.0 + 1.5 * sin(t * 3.0), GOLD, 0.9)

	# Подписи
	var lp := _seg(p, 0.55, 1.0)
	_sym(ci, c + Vector2(0.0, rad * 0.22), "d", int(rad * 0.28), Color(INK.r, INK.g, INK.b, 0.65), lp)
	_sym(ci, c + Vector2(0.0, -rad * 1.15), "C", int(rad * 0.32), GOLD, lp)
	var pp := _ease_out_back(_seg(p, 0.75, 1.0))
	_sym(ci, c + Vector2(0.0, rad * 1.3), "π = C/d", int(rad * 0.34 * (0.8 + 0.2 * pp)), INK, clampf(pp, 0.0, 1.0))

	# Частицы по орбите
	for k in 12:
		var a := t * 0.4 + TAU * float(k) / 12.0
		var pr := rad * (1.15 + 0.15 * sin(t * 2.0 + k))
		var pp2 := c + Vector2(cos(a), sin(a)) * pr
		ci.draw_circle(pp2, 1.6, Color(GOLD.r, GOLD.g, GOLD.b, 0.35 * e))
