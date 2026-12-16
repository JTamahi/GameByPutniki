extends Control

var fill_col := Color("2e9e2e")
var back_col := Color(1, 1, 1, 0.92)
var edge_col := Color("1a3a9a")
var hit_col := Color(1.0, 0.3, 0.3)
var up_col := Color(1, 1, 1)
var max_v := 100.0
var value := 100.0
var target := 100.0
var ghost := 100.0
var ghost_on := false
var low_pulse := false
var seg := 0.0
var jolt_on_rise := false
var jolt_on_drop := true
var rot_amp := 0.02
var off_amp := 4.0

var ghost_wait := 0.0
var jolt := 0.0
var flash := 0.0
var flash_col := Color.WHITE
var tm := 0.0
var sparks: Array = []
var _col := Color("2e9e2e")
var _pend_max := -1.0
var _pend_v := 0.0
var _sb := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col = fill_col

func setup(mx: float, v: float) -> void:
	max_v = maxf(mx, 0.001)
	value = v
	target = v
	ghost = v
	_pend_max = -1.0
	_col = fill_col

func set_max(mx: float) -> void:
	if _pend_max > 0.0:
		return
	max_v = maxf(mx, 0.001)

func set_to(v: float) -> void:
	if _pend_max > 0.0:
		_pend_v = v
		return
	v = clampf(v, 0.0, max_v)
	if v < target - 0.001:
		ghost_wait = 0.35
		flash = 1.0
		flash_col = hit_col
		if jolt_on_drop:
			jolt = 1.0
	elif v > target + 0.001:
		flash = 0.7
		flash_col = up_col
		if jolt_on_rise:
			jolt = 1.0
			burst(4)
	target = v

func level_up(new_max: float, new_v: float) -> void:
	_pend_max = new_max
	_pend_v = new_v
	target = max_v

func burst(n: int) -> void:
	var f := clampf((value + target) * 0.5 / maxf(max_v, 0.001), 0.0, 1.0)
	var x := 3.0 + (size.x - 6.0) * f
	for i in n:
		sparks.append([Vector2(x, size.y * 0.5), Vector2(randf_range(-40.0, 70.0), randf_range(-150.0, -50.0)), randf_range(0.35, 0.6)])

func _process(d: float) -> void:
	tm += d
	var rate := 9.0 if target >= value else 26.0
	value = lerpf(value, target, 1.0 - exp(-d * rate))
	if absf(value - target) < max_v * 0.002:
		value = target
	if _pend_max > 0.0 and value >= max_v * 0.985:
		max_v = _pend_max
		_pend_max = -1.0
		value = 0.0
		ghost = 0.0
		target = _pend_v
		flash = 1.0
		flash_col = up_col
		jolt = 1.0
		burst(14)
	if ghost_on:
		if ghost_wait > 0.0:
			ghost_wait -= d
		elif ghost > value:
			ghost = maxf(value, ghost - max_v * 0.4 * d)
		if ghost < value:
			ghost = value
	jolt = maxf(0.0, jolt - d * 3.2)
	flash = maxf(0.0, flash - d * 3.5)
	_col = _col.lerp(fill_col, 1.0 - exp(-d * 8.0))
	for s in sparks:
		s[2] -= d
		s[1].y += 260.0 * d
		s[0] += s[1] * d
	sparks = sparks.filter(func(s): return s[2] > 0.0)
	queue_redraw()

func _box(rect: Rect2, col: Color, radius: float, border := 0, bcol := Color(0, 0, 0, 0), shadow := 0) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	_sb.bg_color = col
	_sb.set_corner_radius_all(int(minf(radius, minf(rect.size.x, rect.size.y) * 0.5)))
	_sb.set_border_width_all(border)
	_sb.border_color = bcol
	_sb.shadow_size = shadow
	_sb.shadow_color = Color(0.1, 0.15, 0.3, 0.16)
	_sb.shadow_offset = Vector2(0, 3)
	draw_style_box(_sb, rect)

func _hatch(x0: float, x1: float, iy: float, ih: float, col: Color, step: float, flip: bool, boil: float) -> void:
	if x1 - x0 < 2.0:
		return
	var xs := x0 - ih + boil
	while xs < x1:
		var a := Vector2(xs, iy + ih)
		var b := Vector2(xs + ih, iy)
		if flip:
			a = Vector2(xs, iy)
			b = Vector2(xs + ih, iy + ih)
		var t0 := clampf((x0 - xs) / ih, 0.0, 1.0)
		var t1 := clampf((x1 - xs) / ih, 0.0, 1.0)
		if t1 - t0 > 0.01:
			draw_line(a + (b - a) * t0, a + (b - a) * t1, col, 1.0)
		xs += step

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 6.0 or h < 6.0:
		return
	var rot := sin(tm * 52.0) * jolt * rot_amp
	var off := Vector2(cos(tm * 43.0) * jolt * off_amp, 0.0)
	draw_set_transform(size * 0.5 + off, rot, Vector2.ONE)
	var o := -size * 0.5
	var frac := clampf(value / max_v, 0.0, 1.0)
	var gfrac := clampf(ghost / max_v, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(tm * 7.0)
	var warn := low_pulse and frac < 0.3 and frac > 0.0
	var ink := edge_col
	if warn:
		ink = edge_col.lerp(Color("d32f2f"), 0.4 + 0.6 * pulse)
	var ix := o.x + 2.0
	var iy := o.y + 2.0
	var iw := w - 4.0
	var ih := h - 4.0
	var fw := iw * frac
	var boil := float(int(tm * 5.0) % 3) * 0.7
	_box(Rect2(o, size), Color(1, 1, 1, 0.94), 3.0, 0, Color(0, 0, 0, 0), 5)
	if ghost_on and gfrac > frac:
		var gx := ix + fw
		var gw := iw * (gfrac - frac)
		_box(Rect2(gx, iy, gw, ih), Color(0.83, 0.18, 0.18, 0.18), 1.0)
		_hatch(gx, gx + gw, iy, ih, Color(0.83, 0.18, 0.18, 0.55), 6.0, true, boil)
	var fc := _col
	if warn:
		fc = fc.lerp(Color("d32f2f"), pulse * 0.4)
	_box(Rect2(ix, iy, fw, ih), Color(fc.r, fc.g, fc.b, 0.88), 1.0)
	if fw > 3.0:
		_hatch(ix, ix + fw, iy, ih, Color(0.1, 0.15, 0.3, 0.2), 7.0, false, boil)
	if seg > 0.0:
		var n := int(max_v / seg)
		for i in range(0, n + 1):
			var sx := ix + iw * (float(i) * seg / max_v)
			var ln := 7.0 if i % 5 == 0 else 4.0
			draw_line(Vector2(sx, o.y + h + 1.0), Vector2(sx, o.y + h + 1.0 + ln), Color(ink.r, ink.g, ink.b, 0.5), 1.0)
	_box(Rect2(o, size), Color(0, 0, 0, 0), 3.0, 2, Color(ink.r, ink.g, ink.b, 0.85))
	if flash > 0.0:
		_box(Rect2(ix, iy, iw, ih), Color(flash_col.r, flash_col.g, flash_col.b, flash * 0.35), 1.0)
	if fw > 2.0 and frac < 0.995:
		draw_line(Vector2(ix + fw, iy - 3.0), Vector2(ix + fw, iy + ih + 3.0), Color(ink.r, ink.g, ink.b, 0.9), 2.0)
	var sc := fc.darkened(0.2)
	for s in sparks:
		var al := clampf(s[2] / 0.6, 0.0, 1.0)
		draw_circle(o + s[0], 2.2, Color(sc.r, sc.g, sc.b, al))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
