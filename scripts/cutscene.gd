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
var _art_p := 0.0
var _exiting := false
var _exit_t := 0.0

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
	_art_p = 0.0
	_exiting = false
	_exit_t = 0.0
	queue_redraw()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
	elif event is InputEventScreenTouch and event.pressed:
		_advance()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_advance()
	elif event.is_action_pressed("ui_cancel"):
		_finish()

func _next() -> void:
	_advance()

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
	var grid_col := Color(0.30, 0.52, 0.80, 0.25 + 0.05 * sin(_art_t * 1.2))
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
	var in_p := _ease_out_back(clampf(_panel_alpha, 0.0, 1.0))
	var breath: float = 1.0 + 0.012 * sin(_art_t * 2.0)
	var ent_scale := 0.9 + 0.1 * in_p
	var ent_rot := (1.0 - clampf(_panel_alpha, 0.0, 1.0)) * 0.035
	var ex_scale := (1.0 - 0.12 * _exit_t) if _exiting else 1.0
	var ex_rot := (-0.05 * _exit_t) if _exiting else 0.0
	var sc := breath * ent_scale * ex_scale
	var rot := ent_rot + ex_rot + sin(_art_t * 0.7) * 0.008
	draw_set_transform(art.get_center(), rot, Vector2(sc, sc))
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
		"boss_cell_defeated": _art_boss_cell_defeated(art_local, lw)
		"boss_golden_defeated": _art_boss_golden_defeated(art_local, lw)
		"boss_limit_defeated": _art_boss_limit_defeated(art_local, lw)
		
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _art_unity(r: Rect2, lw: float) -> void:
	var c: Vector2 = r.get_center()
	var u: float = minf(r.size.x, r.size.y)
	var rad: float = u * 0.30
	var p := _ease_out(_art_p)
	draw_arc(c, rad * (1.0 + 0.06 * sin(_art_t * 2.0)), 0.0, TAU, 64, Color(INK, 0.12), lw * 1.2, true)
	var cnt := int(p * 64.0)
	for i in cnt:
		var a0 := TAU * float(i) / 64.0
		var a1 := TAU * float(i + 1) / 64.0 + 0.01
		draw_arc(c, rad, a0, a1, 2, INK, lw * 1.8, true)
	var dg := _seg(_art_p, 0.25, 0.7)
	draw_line(c - Vector2(rad * dg, 0), c + Vector2(rad * dg, 0), Color(INK, 0.5), lw * 1.3, true)
	var cg := _seg(_art_p, 0.5, 1.0)
	if cg > 0.0:
		var start := -PI * 0.85
		var end := start + TAU * 0.7 * _ease_out(cg)
		draw_arc(c, rad, start, end, 48, GOLD, lw * 2.6, true)
		var hp := c + Vector2(cos(end), sin(end)) * rad
		draw_circle(hp, 3.5 + 1.5 * sin(_art_t * 8.0), GOLD)
	var lp := _seg(_art_p, 0.55, 1.0)
	_sym(c + Vector2(0.0, rad * 0.22), "d", int(rad * 0.28), Color(INK, 0.65), lp)
	_sym(c + Vector2(0.0, -rad * 1.15), "C", int(rad * 0.32), GOLD, lp)
	var pp := _ease_out_back(_seg(_art_p, 0.75, 1.0))
	_sym(c + Vector2(0.0, rad * 1.3), "π = C/d", int(rad * 0.34 * (0.8 + 0.2 * pp)), INK, clampf(pp, 0.0, 1.0))

func _art_zero(r: Rect2, lw: float) -> void:
	var fr := [Vector2(0.05, 0.5), Vector2(0.2, 0.35), Vector2(0.32, 0.6), Vector2(0.45, 0.4), Vector2(0.58, 0.62), Vector2(0.7, 0.38), Vector2(0.85, 0.58), Vector2(0.97, 0.45)]
	var total := float(fr.size())
	var prog := _ease_out(_art_p) * total
	var pts := PackedVector2Array()
	var full := int(floor(prog))
	for i in mini(full + 1, fr.size()):
		var jitter := Vector2(0.0, sin(_art_t * 2.5 + float(i) * 1.7) * r.size.y * 0.003)
		pts.append(r.position + Vector2(fr[i].x * r.size.x, fr[i].y * r.size.y) + jitter)
	if full < fr.size() - 1:
		var f := prog - float(full)
		var a := r.position + Vector2(fr[full].x * r.size.x, fr[full].y * r.size.y)
		var b := r.position + Vector2(fr[full + 1].x * r.size.x, fr[full + 1].y * r.size.y)
		pts.append(a.lerp(b, clampf(f, 0.0, 1.0)))
	if pts.size() >= 2:
		draw_polyline(pts, INK, lw * 1.6, true)
		draw_circle(pts[pts.size() - 1], 3.5 + 0.8 * sin(_art_t * 3.0), Color(RED, 0.7))
	var tp := _seg(_art_p, 0.55, 1.0)
	if tp > 0.0:
		_sym(r.get_center() + Vector2(0.0, -r.size.y * 0.22), "x ÷ 0", int(r.size.y * 0.2), RED, tp)

func _art_shatter(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var pieces := [
		[Vector2(0.2, 0.35), 0.16, 3, 0.0, Color("#E8590C")],
		[Vector2(0.5, 0.6), 0.18, 4, 0.3, Color("#D9A400")],
		[Vector2(0.78, 0.3), 0.2, 5, 0.1, Color("#7B3FBF")],
		[Vector2(0.35, 0.78), 0.15, 6, 0.0, Color("#D62828")],
		[Vector2(0.85, 0.72), 0.1, 3, 0.5, Color("#E64980")],
	]
	var center := r.get_center()
	for i in pieces.size():
		var p = pieces[i]
		var local := _seg(_art_p, 0.05 + float(i) * 0.08, 0.75 + float(i) * 0.05)
		var e := _ease_out_back(local)
		var target := r.position + Vector2(r.size.x * p[0].x, r.size.y * p[0].y)
		var pos := center.lerp(target, e)
		var rad: float = u * float(p[1]) * (0.6 + 0.4 * e)
		var rot: float = float(p[3]) + _art_t * 0.25 + (1.0 - e) * 2.0
		_poly(pos, rad, p[2], rot, p[4], lw, clampf(local * 1.5, 0.0, 1.0))

func _art_limit_birth(r: Rect2, lw: float) -> void:
	var u: float = minf(r.size.x, r.size.y)
	var c: Vector2 = r.get_center()
	var t := _ease_out(_art_p)
	var total_sides: int = clampi(3 + int(t * 15.0), 3, 18)
	for g in 3:
		var rad := u * (0.32 - float(g) * 0.055)
		var n := clampi(total_sides - g * 2, 3, 18)
		var rot := float(g) * 0.2 + _art_t * (0.25 if g % 2 == 0 else -0.18)
		_poly(c, rad, n, rot, Color(INK, 0.08), lw, 1.0)
	for i in clampi(total_sides, 3, 18):
		var ang := float(i) * TAU / float(clampi(total_sides, 3, 18)) + _art_t * 0.25 - PI / 2.0
		var vp := c + Vector2(cos(ang), sin(ang)) * u * 0.32
		draw_circle(vp, 2.0 + 1.5 * sin(_art_t * 6.0 + i), Color(GOLD, 0.8))
	_sym(c + Vector2(0.0, -u * 0.42), "n → ∞", int(u * 0.12 * (0.9 + 0.1 * sin(_art_t * 4.0))), GOLD, _seg(_art_p, 0.4, 1.0))

func _art_algebra_scatter(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var syms := [["x", Vector2(0.15, 0.25), 0.0], ["y", Vector2(0.85, 0.20), 0.5], ["Σ", Vector2(0.12, 0.75), 1.0], ["Δ", Vector2(0.88, 0.70), 1.5], ["Γ", Vector2(0.50, 0.12), 2.0]]
	var fs := int(u * 0.14)
	for i in syms.size():
		var s = syms[i]
		var local := _seg(_art_p, 0.1 + float(i) * 0.08, 0.75 + float(i) * 0.04)
		var e := _ease_out(local)
		var target := r.position + Vector2(r.size.x * s[1].x, r.size.y * s[1].y)
		var ang: float = (1.0 - e) * 2.5 + float(s[2]) + _art_t * 0.2
		var rad := c.distance_to(target) * e
		var pos := c + Vector2(cos(ang), sin(ang)) * rad
		_sym(pos, s[0], fs, Color(INK, 0.35 + 0.25 * e), clampf(local * 1.4, 0.0, 1.0))
	var pp := _ease_out_back(_seg(_art_p, 0.0, 0.5))
	if pp > 0.0:
		draw_arc(c, u * 0.14 * pp, 0.0, TAU, 40, Color(INK, 0.25 * pp), lw * 1.5, true)
		_sym(c, "π", int(u * 0.4 * (0.8 + 0.2 * pp)), INK, pp)

func _art_split(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var e := _ease_out(_art_p)
	var gap := u * 0.25 * e
	var half_len := u * 0.4 * (1.0 - 0.2 * e)
	for side: int in [-1, 1]:
		var pts := PackedVector2Array()
		var x0: float = c.x + side * gap * 0.5
		var x1: float = c.x + side * (gap * 0.5 + half_len)
		for i in 17:
			var tt := float(i) / 16.0
			var x := lerpf(x0, x1, tt)
			var y := c.y + sin(tt * TAU * 2.0 + _art_t * 4.0 * side) * u * 0.05 * (1.0 - tt * 0.5)
			pts.append(Vector2(x, y))
		if pts.size() >= 2:
			draw_polyline(pts, INK, lw * 1.5, true)
	if e > 0.1:
		draw_line(c - Vector2(0, u * 0.25), c + Vector2(0, u * 0.25), Color(GOLD, 0.35 * e * (0.7 + 0.3 * sin(_art_t * 5.0))), lw * 1.5, true)
	var lp := _seg(_art_p, 0.4, 1.0)
	_sym(c + Vector2(-u * 0.28, -u * 0.2), "x", int(u * 0.12), Color(INK, 0.5), lp)
	_sym(c + Vector2(u * 0.28, -u * 0.2), "Δ", int(u * 0.12), Color(INK, 0.5), lp)

func _art_memory(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var orbit := 0.25 + 0.04 * sin(_art_t * 1.5)
	for i in 5:
		var ang := _art_t * 0.35 + TAU * float(i) / 5.0
		var p := c + Vector2(cos(ang), sin(ang)) * u * orbit
		var sym: String = ["x", "y", "Σ", "Δ", "Γ"][i]
		_sym(p, sym, int(u * 0.10), Color(INK, 0.25), _seg(_art_p, 0.1 + i * 0.05, 0.8))
	for k in 2:
		var ring_p := fposmod(_art_t * 0.5 + float(k) * 0.5, 1.0)
		draw_arc(c, u * 0.12 + u * 0.28 * ring_p, 0.0, TAU, 48, Color(INK, 0.18 * (1.0 - ring_p)), lw * 1.2, true)
	var pp := _ease_out_back(_seg(_art_p, 0.0, 0.6))
	_sym(c, "π", int(u * 0.5 * (0.7 + 0.3 * pp)), INK, pp)
	_sym(c + Vector2(0.0, u * 0.38), "+  ×  ∑  ∫", int(u * 0.13 * (0.85 + 0.15 * sin(_art_t * 3.0))), Color(INK, 0.7), _seg(_art_p, 0.4, 1.0))

func _art_edge(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var fx := r.position.x + r.size.x * 0.62
	var seg_len := r.size.y / 24.0
	var dash_offset := fposmod(_art_t * 20.0, seg_len * 2.0)
	var y := r.position.y - dash_offset
	while y < r.end.y:
		var a := maxf(y, r.position.y)
		var b := minf(y + seg_len, r.end.y)
		if b > a:
			draw_line(Vector2(fx, a), Vector2(fx, b), Color(INK, 0.7), lw)
		y += seg_len * 2.0
	_sym(Vector2(fx, r.position.y + u * 0.08), "Сгиб", int(u * 0.1), RED, _seg(_art_p, 0.0, 0.3))
	var e := _ease_out(_seg(_art_p, 0.15, 0.7))
	var px := lerpf(r.position.x + r.size.x * 0.05, r.position.x + r.size.x * 0.18, e)
	_sym(Vector2(px, r.position.y + r.size.y * 0.55), "π", int(u * 0.3), INK, e)
	var bc := r.position + Vector2(r.size.x * 0.82, r.size.y * 0.5)
	var cp := _seg(_art_p, 0.4, 1.0)
	if cp > 0.0:
		var pr := u * 0.28 * _ease_out_back(cp)
		_poly(bc, pr, 48, _art_t * 0.15, Color(INK, 0.06), lw * 1.5, cp)
		_sym(bc + Vector2(0.0, -u * 0.38), "n → ∞", int(u * 0.12 * (0.9 + 0.1 * sin(_art_t * 4.0))), GOLD, cp)

func _art_exam(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.3, r.size.y * 0.5)
	var ep := _ease_out(_seg(_art_p, 0.0, 0.5))
	_poly(c, u * 0.26 * ep, 4, PI / 4.0 + _art_t * 0.1, Color("#D9A400"), lw * 1.5, ep)
	var cp := _seg(_art_p, 0.25, 0.7)
	if cp > 0.0:
		var cr := PackedVector2Array([c + Vector2(-u * 0.18, -u * 0.2), c + Vector2(-u * 0.02, -u * 0.04), c + Vector2(-u * 0.1, u * 0.08), c + Vector2(u * 0.08, u * 0.22)])
		var cnt := maxi(2, int(ceil(cp * cr.size())))
		draw_polyline(cr.slice(0, cnt), INK, lw * 1.2, true)
	var spots := [Vector2(0.6, 0.28), Vector2(0.78, 0.5), Vector2(0.62, 0.74), Vector2(0.88, 0.72)]
	var rots := [0.2, 0.5, 0.1, 0.4]
	for i in 4:
		var local := _seg(_art_p, 0.45 + i * 0.07, 0.9 + i * 0.05)
		var e := _ease_out_back(local)
		if e <= 0.0:
			continue
		var target := r.position + Vector2(spots[i].x * r.size.x, spots[i].y * r.size.y)
		var pos := c.lerp(target, e)
		_poly(pos, u * 0.09 * e, 4, PI / 4.0 + rots[i] + _art_t * 0.5, Color("#D9A400"), lw, clampf(local * 1.5, 0.0, 1.0))

func _art_grid(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var col := Color(0.30, 0.52, 0.80, 0.35)
	var gp := _ease_out(_seg(_art_p, 0.0, 0.6))
	for i in 8:
		var t := float(i) / 7.0
		var top_x := r.position.x + t * r.size.x
		var bot_x := lerpf(top_x, r.position.x + r.size.x * 0.72, 0.35)
		draw_line(Vector2(top_x, r.position.y), Vector2(lerpf(top_x, bot_x, gp), r.position.y + r.size.y * gp), col, lw)
	for j in 5:
		var ty := float(j) / 4.0
		var y := r.position.y + ty * r.size.y
		var sag := u * 0.05 * (1.0 - absf(ty - 0.5) * 2.0) * (1.0 + 0.15 * sin(_art_t * 2.0 + ty * 3.0))
		var pts := PackedVector2Array([Vector2(r.position.x, y), Vector2(r.get_center().x, y + sag), Vector2(r.end.x, y)])
		draw_polyline(pts, col, lw, true)
	var cell := r.size.x / 8.0
	for k in 3:
		var pulse := 0.5 + 0.5 * sin(_art_t * 4.0 - float(k) * 1.2)
		var rc := Rect2(Vector2(r.position.x + cell * (2.0 + float(k) * 2.0), r.position.y + r.size.y * (0.3 + 0.15 * float(k))), Vector2(cell, cell))
		draw_rect(rc, Color(RED, 0.15 + 0.15 * pulse))
		draw_rect(rc, Color(RED, 0.6 + 0.3 * pulse), false, lw)
	var sp := _seg(_art_p, 0.3, 0.9)
	if sp > 0.0:
		var tx := r.position.x + r.size.x * (0.3 + 0.1 * _art_t)
		var ty := r.position.y + r.size.y * 0.62
		_poly(Vector2(tx, ty), u * 0.1, 3, _art_t * 0.8, Color("#E8590C"), lw, sp)
		var sx := r.position.x + r.size.x * (0.55 - 0.08 * _art_t)
		_poly(Vector2(sx, r.position.y + r.size.y * 0.4), u * 0.11, 4, PI / 4.0 + _art_t * 0.6, Color("#D9A400"), lw, sp)
	_sym(r.position + Vector2(r.size.x * 0.12, r.size.y * 0.25), "x", int(u * 0.16), Color(INK, 0.55), _seg(_art_p, 0.2, 0.8))

func _art_glitch(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var fx := r.position.x + r.size.x * 0.62
	var seg_len := r.size.y / 24.0
	var y := r.position.y
	var i := 0
	while y < r.end.y:
		if i % 2 == 0:
			draw_line(Vector2(fx, y), Vector2(fx, minf(y + seg_len, r.end.y)), Color(INK, 0.7), lw)
		y += seg_len
		i += 1
	var ic := r.position + Vector2(r.size.x * 0.25, r.size.y * 0.5)
	var fs := int(u * 0.3)
	var jitter := Vector2(sin(_art_t * 2.0), cos(_art_t * 1.5)) * 1.0 * _art_p
	_sym(ic + Vector2(-4.0, -3.0) + jitter, "i", fs, Color(RED, 0.55))
	_sym(ic + Vector2(4.0, 3.0) - jitter, "i", fs, Color(0.2, 0.5, 1.0, 0.55))
	_sym(ic + jitter * 0.5, "i", fs, INK)
	for k in 4:
		var gy := r.position.y + r.size.y * fposmod(_art_t * 0.25 + float(k) * 0.27, 1.0)
		var gw := r.size.x * (0.2 + 0.1 * sin(_art_t * 1.2 + k))
		draw_rect(Rect2(r.position.x + r.size.x * 0.05, gy, gw, 2.0), Color(RED if k % 2 == 0 else Color(0.2, 0.5, 1.0), 0.15))
	var hc := r.position + Vector2(r.size.x * 0.82, r.size.y * 0.52)
	var hp := _ease_out_back(_seg(_art_p, 0.3, 0.9))
	if hp > 0.0:
		_poly(hc, u * 0.26 * hp, 6, _art_t * 0.15, Color("#D62828"), lw * 1.5, hp)
		_sym(hc + Vector2(0.0, -u * 0.36), "φ", int(u * 0.14 * (0.95 + 0.05 * sin(_art_t * 2.0))), GOLD, hp)

func _art_hives(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	var hp := _ease_out_back(_seg(_art_p, 0.0, 0.5))
	_poly(c, u * 0.28 * hp, 6, _art_t * 0.15, Color("#D62828"), lw * 1.5, hp)
	if hp > 0.5:
		var crack := PackedVector2Array([c + Vector2(-u * 0.05, -u * 0.28), c + Vector2(u * 0.06, -u * 0.1), c + Vector2(-u * 0.07, u * 0.05), c + Vector2(u * 0.04, u * 0.28)])
		draw_polyline(crack, INK, lw, true)
	for i in 6:
		var local := _seg(_art_p, 0.4 + i * 0.06, 0.9 + i * 0.03)
		var e := _ease_out_back(local)
		if e <= 0.0:
			continue
		var a := TAU * float(i) / 6.0 + 0.26
		var off := Vector2(cos(a), sin(a)) * u * 0.46 * e
		_poly(c + off, u * 0.08 * e, 6, a + _art_t * 0.6, Color("#D62828"), lw, clampf(local * 1.5, 0.0, 1.0))

func _art_delta(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var dp := _ease_out_back(_seg(_art_p, 0.0, 0.4))
	_sym(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.5), "Δ", int(u * 0.4 * (0.7 + 0.3 * dp)), INK, dp)
	var sides := [3, 4, 5, 6]
	for i in sides.size():
		var t := float(i) / float(sides.size())
		var local := _seg(_art_p, 0.25 + i * 0.1, 0.85)
		var e := _ease_out(local)
		if e <= 0.0:
			continue
		var pos := Vector2(r.position.x + r.size.x * (0.36 + t * 0.32), r.position.y + r.size.y * 0.52)
		_poly(pos, u * (0.06 + t * 0.08) * e, sides[i], _art_t * (0.3 + i * 0.1), Color(INK, 0.12), lw, e)
	var ghost := r.position + Vector2(r.size.x * 0.84, r.size.y * 0.52)
	var gp := _seg(_art_p, 0.5, 1.0)
	if gp > 0.0:
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * float(i) / 24.0
			pts.append(ghost + Vector2(cos(a), sin(a)) * u * 0.15)
		pts.append(pts[0])
		draw_polyline(pts, Color(INK, 0.35 * gp), lw, true)
		_sym(ghost + Vector2(0.0, -u * 0.26), "…", int(u * 0.16), Color(INK, 0.55), gp)

func _art_waves(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var mid_y := r.position.y + r.size.y * 0.55
	var wp := _ease_out(_seg(_art_p, 0.0, 0.7))
	var n := maxi(2, int(wp * 37.0))
	var sin_pts := PackedVector2Array()
	var cos_pts := PackedVector2Array()
	for i in n:
		var t := float(i) / 36.0
		var x := r.position.x + t * r.size.x
		var ph := t * TAU * 2.0 + _art_t * 2.0
		sin_pts.append(Vector2(x, mid_y + sin(ph) * u * 0.12))
		cos_pts.append(Vector2(x, mid_y + cos(ph) * u * 0.12))
	if sin_pts.size() >= 2:
		draw_polyline(sin_pts, Color("#2B5CC4"), lw * 1.6, true)
		draw_polyline(cos_pts, Color("#3E9C5C"), lw * 1.6, true)
	var pp := _ease_out_back(_seg(_art_p, 0.35, 0.8))
	if pp > 0.0:
		_sym(r.position + Vector2(r.size.x * 0.5, mid_y - u * 0.28), "π", int(u * 0.28 * (0.75 + 0.25 * pp)), INK, pp)
	_sym(r.get_center() + Vector2(0.0, -r.size.y * 0.3), "e … i … 1 … 0", int(u * 0.14), Color(INK, 0.5), _seg(_art_p, 0.6, 1.0))

func _art_many_sides(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.55)
	var t := _ease_out(_art_p)
	var sides := 8 + int(t * 22.0)
	for g in 2:
		_poly(c, u * (0.26 + float(g) * 0.05), sides + g * 4, _art_t * (0.12 + g * 0.1) + float(g) * 0.4, Color(INK, 0.05), lw, 1.0)
	var pp := _ease_out_back(_seg(_art_p, 0.3, 0.9))
	if pp > 0.0:
		_poly(c, u * 0.32 * pp, sides, _art_t * 0.08, Color(INK, 0.12), lw * 1.5, pp)
		_sym(c + Vector2(0.0, -u * 0.44), "…", int(u * 0.2), Color(INK, 0.55), pp)

func _art_circle(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	var t := _ease_in_out(_art_p)
	var n := 12
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n) + _art_t * 0.15
		var rad := lerpf(u * 0.34, u * 0.3, t)
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, Color(INK, 0.1))
	pts.append(pts[0])
	draw_polyline(pts, INK, lw, true)
	var ap := _seg(_art_p, 0.4, 1.0)
	if ap > 0.0:
		var start := -PI / 2.0
		var end := start + TAU * _ease_out(ap)
		draw_arc(c, u * 0.3, start, end, 64, GOLD, lw * 2.0, true)
		var hp := c + Vector2(cos(end), sin(end)) * u * 0.3
		draw_circle(hp, 4.0 + 1.5 * sin(_art_t * 9.0), GOLD)
	var pp := _ease_out_back(_seg(_art_p, 0.5, 1.0))
	if pp > 0.0:
		_sym(c, "π", int(u * 0.22 * (0.7 + 0.3 * pp)), INK, pp)

func _art_constants(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	var rad := u * 0.28
	var syms := ["e", "i", "π", "1", "0"]
	var t := _ease_out(_art_p)
	draw_arc(c, rad, 0.0, TAU, 64, Color(GOLD, 0.45 * t), lw, true)
	for i in 5:
		var a := -PI / 2.0 + TAU * float(i) / 5.0 + _art_t * 0.1
		var p := c + Vector2(cos(a), sin(a)) * rad
		draw_line(c, p, Color(GOLD, 0.2 * t), lw)
	for i in 5:
		var local := _seg(_art_p, float(i) * 0.05, 0.8)
		var e := _ease_out(local)
		var a := -PI / 2.0 + TAU * float(i) / 5.0 + _art_t * 0.1
		var rr := lerpf(rad * 1.8, rad, e)
		var p := c + Vector2(cos(a), sin(a)) * rr
		_sym(p, syms[i], int(u * 0.14 * (0.8 + 0.2 * e)), INK, clampf(local * 1.5, 0.0, 1.0))
	var pulse := 0.5 + 0.5 * sin(_art_t * 5.0)
	draw_circle(c, u * 0.035 * (0.7 + 0.5 * pulse) * t, GOLD)

func _art_formula(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	var ring_p := _ease_out_back(_seg(_art_p, 0.0, 0.6))
	if ring_p > 0.0:
		draw_arc(c, u * 0.34 * (0.8 + 0.2 * ring_p), 0.0, TAU, 64, Color(GOLD, 0.35 * ring_p), lw * 1.8, true)
		for k in 3:
			var a := _art_t * 0.6 + TAU * float(k) / 3.0
			var sp := c + Vector2(cos(a), sin(a)) * u * 0.34 * (0.8 + 0.2 * ring_p)
			draw_circle(sp, 2.8 + 0.6 * sin(_art_t * 2.0 + k), Color(GOLD, 0.8 * ring_p))
	var fs := int(u * 0.14)
	var sup_fs := int(fs * 0.62)
	var segs := [["e", fs, 0.0], ["(iπ)", sup_fs, -float(fs) * 0.4], [" + 1 = 0", fs, 0.0]]
	var total_w := 0.0
	for s in segs:
		total_w += _font.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s[1]).x
	var show_w := _ease_out(_seg(_art_p, 0.15, 1.0)) * total_w
	var base_x := c.x - total_w * 0.5
	var base_y := c.y + fs * 0.35
	var cursor := base_x
	for s in segs:
		var txt: String = s[0]
		var fsz: int = s[1]
		var dy: float = s[2]
		var seg_w: float = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var start_off := cursor - base_x
		if show_w > start_off:
			var avail: float = clampf(show_w - start_off, 0.0, seg_w)
			var vis := ""
			for ci in txt.length():
				var sub := txt.substr(0, ci + 1)
				var wsub := _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
				if wsub <= avail + 0.01:
					vis = sub
				else:
					break
			if vis != "":
				draw_string(_font, Vector2(cursor, base_y + dy), vis, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, GOLD)
		cursor += seg_w

func _art_whole_page(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var mid_y := r.position.y + r.size.y * 0.5
	var e := _ease_out(_art_p)
	var fade := 1.0 - e
	if fade > 0.0:
		draw_line(Vector2(r.position.x, mid_y), Vector2(r.end.x, mid_y), Color(GOLD, fade * 0.8), lw * 2.0, true)
	var grow := _ease_out(_seg(_art_p, 0.1, 1.0))
	var half := r.size.x * 0.5 * grow
	draw_line(Vector2(r.get_center().x - half, mid_y), Vector2(r.get_center().x + half, mid_y), GOLD, lw * 2.2, true)
	var c := Vector2(r.get_center().x, mid_y)
	var cp := _ease_out_back(_seg(_art_p, 0.3, 0.9))
	if cp > 0.0:
		draw_arc(c, u * 0.12 * cp, 0.0, TAU, 48, GOLD, lw * 1.5, true)
		draw_circle(c, u * 0.03 * cp, GOLD)

func _art_boss_cell(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var cell := u * 0.2
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			var idx: int = (dx + 1) * 3 + (dy + 1)
			var local: float = _seg(_art_p, float(idx) * 0.03, 0.5 + float(idx) * 0.03)
			if local <= 0.0:
				continue
			var rc := Rect2(c + Vector2(dx * cell, dy * cell) - Vector2(cell * 0.5, cell * 0.5), Vector2(cell, cell))
			var is_center: bool = dx == 0 and dy == 0
			var pulse := 0.5 + 0.5 * sin(_art_t * 1.5 + float(idx) * 0.5)
			if is_center:
				draw_rect(rc, Color(0.9, 0.1, 0.1, 0.18 + 0.08 * pulse))
			draw_rect(rc, Color(0.85, 0.1, 0.1, 0.6 + 0.2 * pulse), false, lw * 1.2)
	var pp := _ease_out_back(_seg(_art_p, 0.3, 0.8))
	if pp > 0.0:
		_sym(c, "π", int(cell * 0.7 * (0.7 + 0.3 * pp)), INK, pp)
	_sym(c + Vector2(0.0, -cell * 2.0), "экзамен", int(u * 0.1), Color(INK, 0.55), _seg(_art_p, 0.5, 1.0))

func _art_boss_golden(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var hp := _ease_out_back(_seg(_art_p, 0.0, 0.5))
	if hp > 0.0:
		_poly(c, u * 0.3 * hp, 6, _art_t * 0.2, Color("#D62828"), lw * 1.5, hp)
	var sp := _seg(_art_p, 0.15, 1.0)
	if sp > 0.0:
		var pts := PackedVector2Array()
		var n := maxi(2, int(sp * 80.0))
		for i in n:
			var t := float(i) / 79.0
			var ang := t * TAU * 3.0 + _art_t * 0.4
			var rad := u * 0.28 * (1.0 - t * 0.9)
			pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
		if pts.size() >= 2:
			draw_polyline(pts, GOLD, lw * 1.8, true)
			draw_circle(pts[pts.size() - 1], 3.5 + 1.5 * sin(_art_t * 8.0), GOLD)
	var pp := _ease_out_back(_seg(_art_p, 0.4, 0.9))
	if pp > 0.0:
		_sym(c + Vector2(0.0, -u * 0.42), "φ", int(u * 0.12 * (0.85 + 0.15 * sin(_art_t * 4.0))), GOLD, pp)

func _art_boss_limit(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var t := _ease_out(_art_p)
	var sides := clampi(12 + int(t * 24.0), 12, 36)
	for g in 3:
		var rad := u * (0.32 - float(g) * 0.04)
		var rot := float(g) * 0.15 + _art_t * (0.15 if g % 2 == 0 else -0.11)
		_poly(c, rad, sides + g * 6, rot, Color(INK, 0.06 + float(g) * 0.03), lw, 1.0)
	var gp := _seg(_art_p, 0.2, 0.8)
	if gp > 0.0:
		draw_arc(c, u * 0.34, 0.0, TAU * _ease_out(gp), 64, Color(GOLD, 0.55), lw * 1.6, true)
		for k in 4:
			var a := _art_t * 0.8 + TAU * float(k) / 4.0
			var sp := c + Vector2(cos(a), sin(a)) * u * 0.34
			draw_circle(sp, 2.5 + 1.5 * sin(_art_t * 7.0 + k), Color(GOLD, 0.8 * gp))
	var pp := _ease_out_back(_seg(_art_p, 0.4, 1.0))
	if pp > 0.0:
		_sym(c, "π", int(u * 0.18 * (0.75 + 0.25 * pp)), INK, pp)
		_sym(c + Vector2(0.0, -u * 0.42), "n → ∞", int(u * 0.1 * (0.9 + 0.1 * sin(_art_t * 4.0))), GOLD, pp)
		
func _art_boss_cell_defeated(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var cell := u * 0.2
	var t := _ease_out(_art_p)
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			var idx: int = (dx + 1) * 3 + (dy + 1)
			if idx == 5:
				continue
			var rc := Rect2(c + Vector2(dx * cell, dy * cell) - Vector2(cell * 0.5, cell * 0.5), Vector2(cell, cell))
			draw_rect(rc, Color(0.85, 0.1, 0.1, 0.12 + 0.08 * sin(_art_t * 1.5 + idx)), false, lw)
	# треснувшая центральная клетка
	var cr := PackedVector2Array([c + Vector2(-cell * 0.4, -cell * 0.35), c + Vector2(-cell * 0.05, -cell * 0.05), c + Vector2(-cell * 0.25, cell * 0.15), c + Vector2(cell * 0.1, cell * 0.4)])
	draw_polyline(cr, INK, lw * 1.2, true)
	# осколки
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.4
		var off := Vector2(cos(a), sin(a)) * u * (0.18 + 0.12 * t)
		var p := c + off + Vector2(0, sin(_art_t * 1.2 + k) * u * 0.01)
		_poly(p, u * 0.03, 4, a + _art_t * 0.2, Color("#D9A400"), lw, 0.5 * t)
	_sym(c + Vector2(0.0, -cell * 2.0), "экзамен сдан", int(u * 0.1), Color(INK, 0.55), t)

func _art_boss_golden_defeated(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var t := _ease_out(_art_p)
	# расколотый гексагон: две половины, слегка раздвинутые
	var half := u * 0.3 * t
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 4:
			var a := -PI * 0.5 + float(i) * PI / 3.0
			pts.append(c + Vector2(cos(a), sin(a)) * half + Vector2(side * u * 0.04, 0))
		draw_colored_polygon(pts, Color("#D62828", 0.25))
		pts.append(pts[0])
		draw_polyline(pts, Color(INK, 0.7), lw * 1.2, true)
	# трещина по центру
	var cr := PackedVector2Array([c + Vector2(0, -half * 0.9), c + Vector2(-u * 0.03, -half * 0.3), c + Vector2(u * 0.03, half * 0.2), c + Vector2(-u * 0.02, half * 0.8)])
	draw_polyline(cr, INK, lw * 1.2, true)
	# потухший φ
	_sym(c + Vector2(0.0, -u * 0.42), "φ", int(u * 0.12), Color(GOLD, 0.45 * t), t)
	# осыпающиеся соты
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.26
		var off := Vector2(cos(a), sin(a)) * u * (0.28 + 0.12 * t)
		var p := c + off + Vector2(0, u * 0.06 * t)
		_poly(p, u * 0.06, 6, a + _art_t * 0.15, Color("#D62828", 0.35), lw, 0.6 * t)

func _art_boss_limit_defeated(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var t := _ease_out(_art_p)
	var n := 12
	# замерший многоугольник
	_poly(c, u * 0.3 * t, n, 0.0, Color(INK, 0.08), lw * 1.5, t)
	# потухшие вершины
	for i in n:
		var a := TAU * float(i) / float(n)
		var p := c + Vector2(cos(a), sin(a)) * u * 0.3 * t
		draw_circle(p, 2.0, Color(INK, 0.35))
	# трещина
	var cr := PackedVector2Array([c + Vector2(-u * 0.04, -u * 0.25), c + Vector2(u * 0.03, -u * 0.05), c + Vector2(-u * 0.03, u * 0.1), c + Vector2(u * 0.02, u * 0.25)])
	draw_polyline(cr, INK, lw * 1.2, true)
	_sym(c, "π", int(u * 0.16), Color(INK, 0.7), t)
	_sym(c + Vector2(0.0, -u * 0.42), "n → ∞", int(u * 0.1), Color(GOLD, 0.5 * t), t)

func _speaker_color(sp: String) -> Color:
	match sp:
		"π": return Color("1A3A9A")
		"x", "Δ": return Color("2E9E2E")
		"i": return Color("5A3FD6")
		"Контрольная клетка", "Золотое сечение", "Предел": return Color("D62828")
		_: return Color("5A6480")
		
func _process(delta: float) -> void:
	_art_t += delta
	_art_p = minf(1.0, _art_p + delta / 1.5)
	if _panel_alpha < 1.0:
		_panel_alpha = minf(1.0, _panel_alpha + delta * 4.0)
	if _typing:
		_type_t += delta
		var total: int = _text.text.length()
		var shown: int = int(_type_t * 65.0)
		_text.visible_characters = mini(shown, total)
		if _text.visible_characters >= total:
			_typing = false
			_text.visible_characters = -1
	queue_redraw()

func _ease_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)

func _ease_out_back(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)

func _ease_in_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _seg(p: float, start: float, end: float) -> float:
	if end <= start:
		return 1.0 if p >= end else 0.0
	return clampf((p - start) / (end - start), 0.0, 1.0)

func _sym(pos: Vector2, ch: String, fs: int, col: Color, alpha := 1.0) -> void:
	if alpha <= 0.0 or fs <= 0:
		return
	var w: float = _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(_font, Vector2(pos.x - w * 0.5, pos.y + fs * 0.35), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.r, col.g, col.b, col.a * alpha))

func _poly(c: Vector2, rad: float, n: int, rot: float, fill: Color, lw: float, alpha := 1.0) -> void:
	if alpha <= 0.0 or n < 3 or rad <= 0.0:
		return
	var pts := PackedVector2Array()
	for i in n:
		var a: float = rot - PI / 2.0 + TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, Color(fill.r, fill.g, fill.b, fill.a * alpha))
	pts.append(pts[0])
	draw_polyline(pts, Color(INK.r, INK.g, INK.b, alpha), lw, true)
	
func _begin_exit() -> void:
	if _exiting:
		return
	_exiting = true
	_exit_t = 0.0

func _advance() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_next < 120:
		return
	_last_next = now
	if _typing:
		_typing = false
		_text.visible_characters = -1
		return
	_index += 1
	if _index >= _panels.size():
		_finish()
	else:
		_show_panel()
