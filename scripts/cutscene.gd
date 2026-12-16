extends Control

@export var story_key: String = "prologue"
@export_file("*.tscn") var next_scene: String = ""

const PAPER := Color("#f7f4e8")
const INK := Color("#1A2B5C")
const RED := Color("#D62828")
const GOLD := Color("#D9A400")

var _panels: Array = []
var _index: int = 0
var _font: Font
var _text: Label
var _counter: Label
var _hint: Label
var _skip: Button
var _last_next: int = -1000
var _speaker_lbl: Label
var _type_t := 0.0
var _typing := false
var _panel_alpha := 1.0
var _art_t := 0.0

func _ready() -> void:
	if Game.pending_cutscene.has("story_key"):
		story_key = Game.pending_cutscene["story_key"]
	if Game.pending_cutscene.has("next_scene"):
		next_scene = Game.pending_cutscene["next_scene"]
	Game.pending_cutscene = {}

	_font = ThemeDB.fallback_font
	_panels = Story.PANELS.get(story_key, [])
	if _panels.is_empty():
		push_error("Cutscene: нет панелей для ключа '%s'" % story_key)
		_finish()
		return
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_layout()
	resized.connect(_layout)
	gui_input.connect(_on_gui_input)
	_show_panel()

func _build_ui() -> void:
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_color_override("font_color", INK)
	add_child(_text)
	_counter = Label.new()
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_counter.add_theme_color_override("font_color", INK)
	add_child(_counter)
	_hint = Label.new()
	_hint.text = "Тап или пробел — далее"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color(INK, 0.55))
	add_child(_hint)
	_skip = Button.new()
	_skip.text = "Пропустить"
	_skip.add_theme_color_override("font_color", INK)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER, 0.92)
	sb.border_color = INK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10.0)
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color("#EDE7D3")
	_skip.add_theme_stylebox_override("normal", sb)
	_skip.add_theme_stylebox_override("hover", sb_hover)
	_skip.add_theme_stylebox_override("pressed", sb_hover)
	_skip.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_skip.pressed.connect(_finish)
	add_child(_skip)
	_speaker_lbl = Label.new()
	_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker_lbl.add_theme_font_size_override("font_size", 22)
	add_child(_speaker_lbl)

func _layout() -> void:
	var cell: float = size.y / 18.0
	var fs_text: int = int(maxf(20.0, size.y / 26.0))
	var fs_small: int = int(maxf(15.0, size.y / 42.0))
	_text.add_theme_font_size_override("font_size", fs_text)
	_text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_text.offset_left = cell * 1.5
	_text.offset_right = -cell * 1.5
	_text.offset_top = -size.y * 0.26
	_text.offset_bottom = -cell * 1.1
	_counter.add_theme_font_size_override("font_size", fs_small)
	_counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_counter.offset_left = -cell * 3.6
	_counter.offset_right = -cell * 0.6
	_counter.offset_top = cell * 0.5
	_counter.offset_bottom = cell * 0.5 + fs_small * 1.6
	_hint.add_theme_font_size_override("font_size", fs_small)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_left = -cell * 4.0
	_hint.offset_right = cell * 4.0
	_hint.offset_top = cell * 0.55
	_hint.offset_bottom = cell * 0.55 + fs_small * 1.5
	_skip.add_theme_font_size_override("font_size", fs_small)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_skip.position = Vector2(cell * 0.6, cell * 0.45)
	var fs_speaker: int = int(maxf(18.0, size.y / 34.0))
	_speaker_lbl.add_theme_font_size_override("font_size", fs_speaker)
	_speaker_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_speaker_lbl.offset_left = -cell * 6.0
	_speaker_lbl.offset_right = cell * 6.0
	_speaker_lbl.offset_top = -size.y * 0.30
	_speaker_lbl.offset_bottom = -size.y * 0.30 + fs_speaker * 1.6

func _show_panel() -> void:
	var p: Dictionary = _panels[_index]
	_text.text = p.get("text", "")
	_counter.text = "%d / %d" % [_index + 1, _panels.size()]
	var sp: String = p.get("speaker", "")
	_speaker_lbl.text = sp
	_speaker_lbl.visible = sp != ""
	_speaker_lbl.add_theme_color_override("font_color", _speaker_color(sp))
	_text.visible_characters = 0
	_type_t = 0.0
	_typing = true
	_panel_alpha = 0.0
	_art_t = 0.0
	queue_redraw()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _typing:
			_typing = false
			_text.visible_characters = -1
		else:
			_next()
	elif event is InputEventScreenTouch and event.pressed:
		if _typing:
			_typing = false
			_text.visible_characters = -1
		else:
			_next()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		if _typing:
			_typing = false
			_text.visible_characters = -1
		else:
			_next()
	elif event.is_action_pressed("ui_cancel"):
		_finish()

func _next() -> void:
	# Защита от двойного срабатывания (тач + эмулированная мышь).
	var now: int = Time.get_ticks_msec()
	if now - _last_next < 150:
		return
	_last_next = now
	_index += 1
	if _index >= _panels.size():
		_finish()
	else:
		_show_panel()

func _finish() -> void:
	var target: String = next_scene
	if target == "" or not ResourceLoader.exists(target):
		target = "res://scenes/MainMenu.tscn"
	get_tree().change_scene_to_file(target)

func _draw() -> void:
	if _font == null:
		_font = ThemeDB.fallback_font
	var cell: float = size.y / 18.0
	var lw: float = maxf(2.0, size.x / 640.0)
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var grid_col := Color(0.30, 0.52, 0.80, 0.28)
	var gx: float = cell
	while gx < size.x:
		draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), grid_col, lw)
		gx += cell
	var gy: float = cell
	while gy < size.y:
		draw_line(Vector2(0.0, gy), Vector2(size.x, gy), grid_col, lw)
		gy += cell
	draw_line(Vector2(cell * 3.0, 0.0), Vector2(cell * 3.0, size.y), Color(RED, 0.6), lw)
	if _panels.is_empty():
		return
	var art := Rect2(Vector2(cell * 1.2, cell * 1.8), Vector2(size.x - cell * 2.4, size.y * 0.60))
	var art_local := Rect2(Vector2(-art.size.x * 0.5, -art.size.y * 0.5), art.size)
	var breath: float = 1.0 + 0.01 * sin(_art_t * 2.0)
	draw_set_transform(art.get_center(), 0.0, Vector2(breath, breath))
	match _panels[_index].get("art", ""):
		"unity": _art_unity(art_local, lw)
		"zero": _art_zero(art_local, lw)
		"shatter": _art_shatter(art_local, lw)
		"memory": _art_memory(art_local, lw)
		"edge": _art_edge(art_local, lw)
		"exam": _art_exam(art_local, lw)
		"grid": _art_grid(art_local, lw)
		"glitch": _art_glitch(art_local, lw)
		"hives": _art_hives(art_local, lw)
		"delta": _art_delta(art_local, lw)
		"waves": _art_waves(art_local, lw)
		"many_sides": _art_many_sides(art_local, lw)
		"circle": _art_circle(art_local, lw)
		"constants": _art_constants(art_local, lw)
		"formula": _art_formula(art_local, lw)
		"whole_page": _art_whole_page(art_local, lw)
		"boss_cell": _art_boss_cell(art_local, lw)
		"boss_golden": _art_boss_golden(art_local, lw)
		"boss_limit": _art_boss_limit(art_local, lw)
		"limit_birth": _art_limit_birth(art_local, lw)
		"algebra_scatter": _art_algebra_scatter(art_local, lw)
		"split": _art_split(art_local, lw)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
func _sym(pos: Vector2, ch: String, fs: int, col: Color) -> void:
	var w: float = _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(_font, Vector2(pos.x - w * 0.5, pos.y + fs * 0.35), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _poly(c: Vector2, rad: float, n: int, rot: float, fill: Color, lw: float) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = rot - PI / 2.0 + TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, INK, lw, true)

func _art_unity(r: Rect2, lw: float) -> void:
	var c: Vector2 = r.get_center()
	var rad: float = minf(r.size.x, r.size.y) * 0.30
	# Окружность
	draw_arc(c, rad, 0.0, TAU, 64, INK, lw * 1.8, true)
	# Диаметр d — горизонтальная линия через центр
	draw_line(c - Vector2(rad, 0), c + Vector2(rad, 0), Color(INK, 0.45), lw * 1.2, true)
	# Выделенная дуга сверху — длина окружности C
	draw_arc(c, rad, -PI * 0.85, -PI * 0.15, 32, GOLD, lw * 2.4, true)
	# Подписи
	_sym(c + Vector2(0.0, rad * 0.22), "d", int(rad * 0.28), Color(INK, 0.65))
	_sym(c + Vector2(0.0, -rad * 1.15), "C", int(rad * 0.32), GOLD)
	_sym(c + Vector2(0.0, rad * 1.3), "π = C/d", int(rad * 0.34), INK)

func _art_zero(r: Rect2, lw: float) -> void:
	var fr := [Vector2(0.05, 0.5), Vector2(0.2, 0.35), Vector2(0.32, 0.6), Vector2(0.45, 0.4), Vector2(0.58, 0.62), Vector2(0.7, 0.38), Vector2(0.85, 0.58), Vector2(0.97, 0.45)]
	var pts := PackedVector2Array()
	for f in fr:
		pts.append(r.position + Vector2(f.x * r.size.x, f.y * r.size.y))
	draw_polyline(pts, INK, lw * 1.5, true)
	_sym(r.get_center() + Vector2(0.0, -r.size.y * 0.22), "x ÷ 0", int(r.size.y * 0.2), RED)

func _art_shatter(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	_poly(r.position + Vector2(r.size.x * 0.2, r.size.y * 0.35), u * 0.16, 3, 0.0, Color("#E8590C"), lw)
	_poly(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.6), u * 0.18, 4, 0.3, Color("#D9A400"), lw)
	_poly(r.position + Vector2(r.size.x * 0.78, r.size.y * 0.3), u * 0.2, 5, 0.1, Color("#7B3FBF"), lw)
	_poly(r.position + Vector2(r.size.x * 0.35, r.size.y * 0.78), u * 0.15, 6, 0.0, Color("#D62828"), lw)
	_poly(r.position + Vector2(r.size.x * 0.85, r.size.y * 0.72), u * 0.1, 3, 0.5, Color("#E64980"), lw)

func _art_memory(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var faded := Color(INK, 0.25)
	var fs: int = int(u * 0.16)
	_sym(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.25), "x", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.85, r.size.y * 0.2), "y", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.12, r.size.y * 0.75), "Σ", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.88, r.size.y * 0.7), "Δ", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.12), "Γ", fs, faded)
	_sym(r.get_center(), "π", int(u * 0.5), INK)
	_sym(r.get_center() + Vector2(0.0, u * 0.38), "+  ×  ∑  ∫", int(u * 0.13), Color(INK, 0.7))

func _art_edge(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var fx: float = r.position.x + r.size.x * 0.62
	var seg: float = r.size.y / 24.0
	var y: float = r.position.y
	var i: int = 0
	while y < r.end.y:
		if i % 2 == 0:
			draw_line(Vector2(fx, y), Vector2(fx, minf(y + seg, r.end.y)), Color(INK, 0.7), lw)
		y += seg
		i += 1
	_sym(Vector2(fx, r.position.y + u * 0.08), "Сгиб", int(u * 0.1), RED)
	_sym(r.position + Vector2(r.size.x * 0.18, r.size.y * 0.55), "π", int(u * 0.3), INK)
	var bc := r.position + Vector2(r.size.x * 0.82, r.size.y * 0.5)
	_poly(bc, u * 0.28, 48, 0.0, Color(INK, 0.06), lw * 1.5)
	_sym(bc + Vector2(0.0, -u * 0.38), "n → ∞", int(u * 0.12), GOLD)

func _art_exam(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.3, r.size.y * 0.5)
	_poly(c, u * 0.26, 4, PI / 4.0, Color("#D9A400"), lw * 1.5)
	var crack := PackedVector2Array([
		c + Vector2(-u * 0.18, -u * 0.2),
		c + Vector2(-u * 0.02, -u * 0.04),
		c + Vector2(-u * 0.1, u * 0.08),
		c + Vector2(u * 0.08, u * 0.22),
	])
	draw_polyline(crack, INK, lw, true)
	var spots: Array[Vector2] = [Vector2(0.6, 0.28), Vector2(0.78, 0.5), Vector2(0.62, 0.74), Vector2(0.88, 0.72)]
	var rots: Array[float] = [0.2, 0.5, 0.1, 0.4]
	for i in 4:
		var sc := r.position + Vector2(spots[i].x * r.size.x, spots[i].y * r.size.y)
		_poly(sc, u * 0.09, 4, PI / 4.0 + rots[i], Color("#D9A400"), lw)

func _art_grid(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var col := Color(0.30, 0.52, 0.80, 0.35)
	for i in 8:
		var t: float = float(i) / 7.0
		var top_x: float = r.position.x + t * r.size.x
		var bot_x: float = lerpf(top_x, r.position.x + r.size.x * 0.72, 0.35)
		draw_line(Vector2(top_x, r.position.y), Vector2(bot_x, r.end.y), col, lw)
	for j in 5:
		var ty: float = float(j) / 4.0
		var y: float = r.position.y + ty * r.size.y
		var sag: float = u * 0.05 * (1.0 - absf(ty - 0.5) * 2.0)
		var pts := PackedVector2Array([
			Vector2(r.position.x, y),
			Vector2(r.get_center().x, y + sag),
			Vector2(r.end.x, y),
		])
		draw_polyline(pts, col, lw, true)
	var cell: float = r.size.x / 8.0
	for k in 3:
		var rc := Rect2(Vector2(r.position.x + cell * (2.0 + float(k) * 2.0), r.position.y + r.size.y * (0.3 + 0.15 * float(k))), Vector2(cell, cell))
		draw_rect(rc, Color(RED, 0.22))
		draw_rect(rc, Color(RED, 0.7), false, lw)
	_poly(r.position + Vector2(r.size.x * 0.3, r.size.y * 0.62), u * 0.1, 3, 0.0, Color("#E8590C"), lw)
	_poly(r.position + Vector2(r.size.x * 0.55, r.size.y * 0.4), u * 0.11, 4, PI / 4.0, Color("#D9A400"), lw)
	_sym(r.position + Vector2(r.size.x * 0.12, r.size.y * 0.25), "x", int(u * 0.16), Color(INK, 0.55))

func _art_glitch(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var fx: float = r.position.x + r.size.x * 0.62
	var seg: float = r.size.y / 24.0
	var y: float = r.position.y
	var i: int = 0
	while y < r.end.y:
		if i % 2 == 0:
			draw_line(Vector2(fx, y), Vector2(fx, minf(y + seg, r.end.y)), Color(INK, 0.7), lw)
		y += seg
		i += 1
	var ic := r.position + Vector2(r.size.x * 0.25, r.size.y * 0.5)
	var fs: int = int(u * 0.3)
	_sym(ic + Vector2(-4.0, -3.0), "i", fs, Color(RED, 0.55))
	_sym(ic + Vector2(4.0, 3.0), "i", fs, Color(0.2, 0.5, 1.0, 0.55))
	_sym(ic, "i", fs, INK)
	draw_line(ic + Vector2(-u * 0.12, -u * 0.2), ic + Vector2(-u * 0.02, -u * 0.2), Color(RED, 0.6), lw)
	draw_line(ic + Vector2(u * 0.04, u * 0.22), ic + Vector2(u * 0.14, u * 0.22), Color(0.2, 0.5, 1.0, 0.6), lw)
	var hc := r.position + Vector2(r.size.x * 0.82, r.size.y * 0.52)
	_poly(hc, u * 0.26, 6, 0.0, Color("#D62828"), lw * 1.5)
	_sym(hc + Vector2(0.0, -u * 0.36), "φ", int(u * 0.14), GOLD)

func _art_hives(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	_poly(c, u * 0.28, 6, 0.0, Color("#D62828"), lw * 1.5)
	var crack := PackedVector2Array([
		c + Vector2(-u * 0.05, -u * 0.28),
		c + Vector2(u * 0.06, -u * 0.1),
		c + Vector2(-u * 0.07, u * 0.05),
		c + Vector2(u * 0.04, u * 0.28),
	])
	draw_polyline(crack, INK, lw, true)
	for i in 6:
		var a: float = TAU * float(i) / 6.0 + 0.26
		var off := Vector2(cos(a), sin(a)) * u * 0.46
		_poly(c + off, u * 0.08, 6, a, Color("#D62828"), lw)

func _art_delta(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	_sym(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.5), "Δ", int(u * 0.4), INK)
	var sides := [3, 4, 5, 6]
	for i in sides.size():
		var t: float = float(i) / float(sides.size())
		var pos := Vector2(
			r.position.x + r.size.x * (0.36 + t * 0.32),
			r.position.y + r.size.y * 0.52
		)
		_poly(pos, u * (0.06 + t * 0.08), sides[i], 0.0, Color(INK, 0.12), lw)
	var ghost := r.position + Vector2(r.size.x * 0.84, r.size.y * 0.52)
	var pts := PackedVector2Array()
	for i in 24:
		var a: float = TAU * float(i) / 24.0
		pts.append(ghost + Vector2(cos(a), sin(a)) * u * 0.15)
	pts.append(pts[0])
	draw_polyline(pts, Color(INK, 0.35), lw, true)
	_sym(ghost + Vector2(0.0, -u * 0.26), "…", int(u * 0.16), Color(INK, 0.55))

func _art_waves(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var mid_y: float = r.position.y + r.size.y * 0.55
	var sin_pts := PackedVector2Array()
	var cos_pts := PackedVector2Array()
	for i in 37:
		var t: float = float(i) / 36.0
		var x: float = r.position.x + t * r.size.x
		var ph: float = t * TAU * 2.0
		sin_pts.append(Vector2(x, mid_y + sin(ph) * u * 0.12))
		cos_pts.append(Vector2(x, mid_y + cos(ph) * u * 0.12))
	draw_polyline(sin_pts, Color("#2B5CC4"), lw * 1.5, true)
	draw_polyline(cos_pts, Color("#3E9C5C"), lw * 1.5, true)
	_sym(r.position + Vector2(r.size.x * 0.5, mid_y - u * 0.28), "π", int(u * 0.28), INK)
	_sym(r.get_center() + Vector2(0.0, -r.size.y * 0.3), "e … i … 1 … 0", int(u * 0.14), Color(INK, 0.5))

func _art_many_sides(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.55)
	for g in 2:
		_poly(c, u * (0.26 + float(g) * 0.05), 30, 0.35 + float(g) * 0.4, Color(INK, 0.05), lw)
	_poly(c, u * 0.32, 30, 0.0, Color(INK, 0.12), lw * 1.5)
	_sym(c + Vector2(0.0, -u * 0.44), "…", int(u * 0.2), Color(INK, 0.55))

func _art_circle(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	_poly(c, u * 0.34, 12, 0.0, Color(INK, 0.1), lw)
	draw_arc(c, u * 0.3, 0.0, TAU, 64, GOLD, lw * 2.0, true)
	_sym(c, "π", int(u * 0.22), INK)

func _art_constants(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	var rad: float = u * 0.28
	var syms := ["e", "i", "π", "1", "0"]
	draw_arc(c, rad, 0.0, TAU, 64, Color(GOLD, 0.45), lw, true)
	for i in 5:
		var a: float = -PI / 2.0 + TAU * float(i) / 5.0
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * rad
		draw_line(c, p, Color(GOLD, 0.25), lw)
		_sym(p, syms[i], int(u * 0.14), INK)
	draw_circle(c, u * 0.035, GOLD)

func _art_formula(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	draw_arc(c, u * 0.34, 0.0, TAU, 64, Color(GOLD, 0.3), lw * 1.5, true)
	var fs: int = int(u * 0.14)
	var sup_fs: int = int(fs * 0.62)
	var w_e: float = _font.get_string_size("e", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w_sup: float = _font.get_string_size("(iπ)", HORIZONTAL_ALIGNMENT_LEFT, -1, sup_fs).x
	var w_rest: float = _font.get_string_size(" + 1 = 0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var total: float = w_e + w_sup + w_rest
	var x: float = c.x - total * 0.5
	var base_y: float = c.y + fs * 0.35
	draw_string(_font, Vector2(x, base_y), "e", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)
	draw_string(_font, Vector2(x + w_e, base_y - fs * 0.4), "(iπ)", HORIZONTAL_ALIGNMENT_LEFT, -1, sup_fs, GOLD)
	draw_string(_font, Vector2(x + w_e + w_sup, base_y), " + 1 = 0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)

func _art_whole_page(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var mid_y: float = r.position.y + r.size.y * 0.5
	draw_line(Vector2(r.position.x, mid_y), Vector2(r.end.x, mid_y), GOLD, lw * 2.0, true)
	var c := Vector2(r.get_center().x, mid_y)
	draw_arc(c, u * 0.12, 0.0, TAU, 48, GOLD, lw * 1.5, true)
	draw_circle(c, u * 0.03, GOLD)

func _art_boss_cell(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c: Vector2 = r.get_center()
	var cell: float = u * 0.2
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var rc := Rect2(c + Vector2(dx * cell, dy * cell) - Vector2(cell * 0.5, cell * 0.5), Vector2(cell, cell))
			var is_center: bool = dx == 0 and dy == 0
			if is_center:
				draw_rect(rc, Color(0.9, 0.1, 0.1, 0.25))
			draw_rect(rc, Color(0.85, 0.1, 0.1, 0.9), false, lw * 1.2)
	_sym(c, "π", int(cell * 0.7), INK)
	_sym(c + Vector2(0.0, -cell * 2.0), "экзамен", int(u * 0.1), Color(INK, 0.55))

func _art_boss_golden(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c: Vector2 = r.get_center()
	_poly(c, u * 0.3, 6, 0.0, Color("#D62828"), lw * 1.5)
	var pts := PackedVector2Array()
	var n := 60
	for i in n:
		var t: float = float(i) / float(n - 1)
		var ang: float = t * TAU * 3.0
		var rad: float = u * 0.28 * (1.0 - t * 0.9)
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	draw_polyline(pts, GOLD, lw * 1.8, true)
	_sym(c + Vector2(0.0, -u * 0.42), "φ", int(u * 0.12), GOLD)

func _art_boss_limit(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c: Vector2 = r.get_center()
	for g in 3:
		_poly(c, u * (0.32 - float(g) * 0.04), 24 + g * 8, float(g) * 0.15, Color(INK, 0.06 + float(g) * 0.03), lw)
	draw_arc(c, u * 0.34, 0.0, TAU, 64, Color(GOLD, 0.55), lw * 1.6, true)
	_sym(c, "π", int(u * 0.18), INK)
	_sym(c + Vector2(0.0, -u * 0.42), "n → ∞", int(u * 0.1), GOLD)

func _speaker_color(sp: String) -> Color:
	match sp:
		"π": return Color("1A3A9A")
		"x", "Δ": return Color("2E9E2E")
		"i": return Color("5A3FD6")
		"Контрольная клетка", "Золотое сечение", "Предел": return Color("D62828")
		_: return Color("5A6480")
		
func _process(delta: float) -> void:
	_art_t += delta
	if _typing:
		_type_t += delta
		var total: int = _text.text.length()
		var shown: int = int(_type_t * 60.0)
		_text.visible_characters = mini(shown, total)
		if _text.visible_characters >= total:
			_typing = false
			_text.visible_characters = -1
	if _panel_alpha < 1.0:
		_panel_alpha = minf(1.0, _panel_alpha + delta * 3.0)
		_text.modulate.a = _panel_alpha
		_speaker_lbl.modulate.a = _panel_alpha
	queue_redraw()

func _art_limit_birth(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c: Vector2 = r.get_center()
	for g in 3:
		_poly(c, u * (0.30 - float(g) * 0.05), 6 + g * 4, float(g) * 0.2, Color(INK, 0.08), lw)
	_sym(c + Vector2(0.0, -u * 0.42), "n → ∞", int(u * 0.12), GOLD)

func _art_algebra_scatter(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var faded := Color(INK, 0.25)
	var fs: int = int(u * 0.14)
	_sym(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.25), "x", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.85, r.size.y * 0.2), "y", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.12, r.size.y * 0.75), "Σ", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.88, r.size.y * 0.7), "Δ", fs, faded)
	_sym(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.12), "Γ", fs, faded)
	_sym(r.get_center(), "π", int(u * 0.4), INK)

func _art_split(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c: Vector2 = r.get_center()
	var pts := PackedVector2Array()
	for i in 33:
		var t: float = float(i) / 32.0
		pts.append(c + Vector2((t - 0.5) * u * 0.8, (t - 0.5) * u * 0.1 * sin(t * TAU * 3.0)))
	draw_polyline(pts, INK, lw * 1.5, true)
	_sym(c + Vector2(-u * 0.25, -u * 0.2), "x", int(u * 0.12), Color(INK, 0.4))
	_sym(c + Vector2(u * 0.25, -u * 0.2), "Δ", int(u * 0.12), Color(INK, 0.4))
