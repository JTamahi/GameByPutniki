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
var _cam_zoom := 1.0
var _cam_target_zoom := 1.0
var _cam_shake := 0.0
var _cam_shake_t := 0.0
var _bg_syms: Array = []
var _bg_rng := RandomNumberGenerator.new()
var _art_xform := Transform2D.IDENTITY
var _art_scene: ArtScene = null
var _bg_items: Array = []
var _rng := RandomNumberGenerator.new()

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
	var bg = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/paper.gdshader")
	bg.material = mat
	add_child(bg)
	_build_ui()
	_layout()
	resized.connect(_layout)
	gui_input.connect(_on_gui_input)
	_show_panel()
	_bg_rng.seed = 20260611
	var sym_pool := ["π", "Σ", "Δ", "Γ", "x", "y", "=", "+", "−", "∞", "√", "∫", "∑"]
	for i in 18:
		_bg_syms.append({
			"x": _bg_rng.randf(),
			"y": _bg_rng.randf(),
			"size": _bg_rng.randi_range(14, 26),
			"speed": _bg_rng.randf_range(0.006, 0.014),
			"alpha": _bg_rng.randf_range(0.04, 0.10),
			"sym": sym_pool[_bg_rng.randi() % sym_pool.size()],
			"phase": _bg_rng.randf() * TAU,
		})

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
	_cam_zoom = 1.0
	_cam_target_zoom = 1.0
	_cam_shake = 0.0
	_art_scene = null
	var art_key: String = p.get("art", "")
	if art_key == "unity":
		_art_scene = ArtUnity.new()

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
	var grid_col := Color(0.30, 0.52, 0.80, 0.22)
	var gx: float = cell
	while gx < size.x:
		draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), grid_col, lw)
		gx += cell
	var gy: float = cell
	while gy < size.y:
		draw_line(Vector2(0.0, gy), Vector2(size.x, gy), grid_col, lw)
		gy += cell
	draw_line(Vector2(cell * 3.0, 0.0), Vector2(cell * 3.0, size.y), Color(RED, 0.6), lw)

	for s in _bg_syms:
		var tt: float = _art_t * s.speed * 8.0 + s.phase
		var sx: float = s.x * size.x + sin(tt * 0.6) * 25.0
		var sy: float = fposmod(s.y * size.y + _art_t * s.speed * size.y * 5.0, size.y + 60.0) - 30.0
		var sa: float = s.alpha * (0.6 + 0.4 * sin(tt * 1.3))
		var bw: float = _font.get_string_size(s.sym, HORIZONTAL_ALIGNMENT_LEFT, -1, s.size).x
		draw_string(_font, Vector2(sx - bw * 0.5, sy), s.sym, HORIZONTAL_ALIGNMENT_LEFT, -1, s.size, Color(INK.r, INK.g, INK.b, sa))

	if _panels.is_empty():
		return

	var art_rect := Rect2(Vector2(cell * 1.2, cell * 1.8), Vector2(size.x - cell * 2.4, size.y * 0.60))
	var art_local := Rect2(Vector2(-art_rect.size.x * 0.5, -art_rect.size.y * 0.5), art_rect.size)
	var center := art_rect.get_center()
	var u := minf(art_rect.size.x, art_rect.size.y)

	var pp_a := clampf(_panel_alpha, 0.0, 1.0)
	var ent := 0.72 + 0.28 * pp_a
	var zoom := _cam_zoom * ent
	var rot := (1.0 - pp_a) * 0.06 + sin(_art_t * 0.7) * 0.006
	var cam_y := (1.0 - pp_a) * 40.0
	var shake_v := Vector2.ZERO
	if _cam_shake > 0.0:
		shake_v = Vector2(sin(_cam_shake_t), cos(_cam_shake_t * 1.3)) * _cam_shake * 12.0
	_art_xform = Transform2D(rot, Vector2(zoom, zoom), 0.0, center + shake_v + Vector2(0, cam_y))
	draw_set_transform_matrix(_art_xform)

	var art_key: String = _panels[_index].get("art", "")
	match art_key:
		"unity": _scene_unity(u)
		"zero": _scene_zero(u)
		"shatter": _scene_shatter(u)
		"limit_birth": _scene_limit_birth(u)
		"split": _scene_split(u)
		"memory": _scene_memory(u)
		"edge": _scene_edge(u)
		"algebra_scatter": _scene_algebra_scatter(u)
		"exam": _scene_exam(u)
		"boss_cell": _scene_boss_cell(u)
		"boss_cell_defeated": _scene_boss_cell_defeated(u)
		"grid": _scene_grid(u)
		"glitch": _scene_glitch(u)
		"hives": _scene_hives(u)
		"boss_golden": _scene_boss_golden(u)
		"boss_golden_defeated": _scene_boss_golden_defeated(u)
		"delta": _scene_delta(u)
		"many_sides": _scene_many_sides(u)
		"boss_limit": _scene_boss_limit(u)
		"boss_limit_defeated": _scene_boss_limit_defeated(u)
		"circle": _scene_circle(u)
		"constants": _scene_constants(u)
		"formula": _scene_formula(u)
		"whole_page": _scene_whole_page(u)
		_: _draw_old_scene(art_key, lw, art_local)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _art_unity(r: Rect2, lw: float) -> void:
	var c: Vector2 = r.get_center()
	var u: float = minf(r.size.x, r.size.y)
	var rad: float = u * 0.30
	var p := _ease_out(_art_p)
	for k in 2:
		var rp := fposmod(_art_t * 0.3 + float(k) * 0.5, 1.0)
		_ring(c, rad * (1.1 + 0.35 * rp), GOLD, (1.0 - rp) * 0.22 * p, lw * 1.1)
	var cnt := int(p * 72.0)
	for i in cnt:
		var a0 := TAU * float(i) / 72.0
		var a1 := TAU * float(i + 1) / 72.0 + 0.01
		draw_arc(c, rad, a0, a1, 2, INK, lw * 1.8, true)
	var dg := _seg(_art_p, 0.25, 0.7)
	draw_line(c - Vector2(rad * dg, 0), c + Vector2(rad * dg, 0), Color(INK, 0.5), lw * 1.3, true)
	var cg := _seg(_art_p, 0.5, 1.0)
	if cg > 0.0:
		var start := -PI * 0.85
		var end := start + TAU * 0.7 * _ease_out(cg)
		draw_arc(c, rad, start, end, 56, GOLD, lw * 2.6, true)
		var hp := c + Vector2(cos(end), sin(end)) * rad
		_sparkle(hp, 4.0 + 1.5 * sin(_art_t * 3.0), GOLD, 0.9)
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
	var orbit := 0.25 + 0.04 * sin(_art_t * 1.2)
	for i in 5:
		var ang := _art_t * 0.3 + TAU * float(i) / 5.0
		var p := c + Vector2(cos(ang), sin(ang)) * u * orbit
		var sym: String = ["x", "y", "Σ", "Δ", "Γ"][i]
		_sym(p, sym, int(u * 0.11), Color(INK, 0.35), _seg(_art_p, 0.1 + i * 0.05, 0.8))
	for k in 3:
		var ring_p := fposmod(_art_t * 0.35 + float(k) * 0.33, 1.0)
		_ring(c, u * 0.14 + u * 0.30 * ring_p, GOLD, (1.0 - ring_p) * 0.18, lw * 1.1)
	var pp := _ease_out_back(_seg(_art_p, 0.0, 0.6))
	_sym(c, "π", int(u * 0.5 * (0.7 + 0.3 * pp)), INK, pp)
	_sym(c + Vector2(0.0, u * 0.38), "+  ×  ∑  ∫", int(u * 0.13 * (0.85 + 0.15 * sin(_art_t * 2.5))), Color(INK, 0.7), _seg(_art_p, 0.4, 1.0))

func _art_edge(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var fx := r.position.x + r.size.x * 0.62
	var seg_len := r.size.y / 24.0
	var dash_offset := fposmod(_art_t * 16.0, seg_len * 2.0)
	var y := r.position.y - dash_offset
	while y < r.end.y:
		var a := maxf(y, r.position.y)
		var b := minf(y + seg_len, r.end.y)
		if b > a:
			draw_line(Vector2(fx, a), Vector2(fx, b), Color(INK, 0.75), lw)
		y += seg_len * 2.0
	_sym(Vector2(fx, r.position.y + u * 0.08), "Сгиб", int(u * 0.11), RED, _seg(_art_p, 0.0, 0.3))
	var e := _ease_out(_seg(_art_p, 0.15, 0.7))
	var px := lerpf(r.position.x + r.size.x * 0.05, r.position.x + r.size.x * 0.18, e)
	_sym(Vector2(px, r.position.y + r.size.y * 0.55), "π", int(u * 0.32), INK, e)
	var bc := r.position + Vector2(r.size.x * 0.82, r.size.y * 0.5)
	var cp := _seg(_art_p, 0.4, 1.0)
	if cp > 0.0:
		var pr := u * 0.28 * _ease_out_back(cp)
		for g in 3:
			_poly(bc, pr * (1.0 - g * 0.12), 48, _art_t * (0.12 + g * 0.04), Color(INK, 0.06), lw * 1.2, cp)
		_sym(bc + Vector2(0.0, -u * 0.4), "n → ∞", int(u * 0.12 * (0.9 + 0.1 * sin(_art_t * 2.5))), GOLD, cp)
		for k in 6:
			var a := TAU * float(k) / 6.0 + _art_t * 0.4
			var p := bc + Vector2(cos(a), sin(a)) * pr * 1.15
			_sparkle(p, 1.8, GOLD, 0.6 * cp)

func _art_exam(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5)
	var t := _ease_out(_art_p)
	_poly(c, u * 0.28 * t, 4, PI / 4.0 + _art_t * 0.15, Color("#D9A400"), lw * 1.5, t)
	_poly(c, u * 0.2 * t, 4, PI / 4.0 + _art_t * 0.15, Color(PAPER.r, PAPER.g, PAPER.b, 0.0), lw, 0.0)
	_sym(c, "экзамен", int(u * 0.12), Color(INK, 0.7 * t), t)
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI / 4.0 + _art_t * 0.3
		var local := _seg(_art_p, 0.3 + i * 0.06, 0.85)
		if local <= 0.0:
			continue
		var p := c + Vector2(cos(a), sin(a)) * u * 0.42 * _ease_out_back(local)
		_poly(p, u * 0.07 * local, 4, a + _art_t * 0.4, Color("#D9A400"), lw, local * 0.85)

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
	var t := _ease_out(_art_p)
	for ring in 3:
		var n: int = 6 + ring * 6
		var rad: float = u * (0.30 + ring * 0.14)
		for i in n:
			var local := _seg(_art_p, 0.05 + ring * 0.08 + float(i) * 0.018, 0.55 + ring * 0.08)
			if local <= 0.0:
				continue
			var a := TAU * float(i) / float(n) + _art_t * (0.08 + ring * 0.04)
			var p := c + Vector2(cos(a), sin(a)) * rad * _ease_out_back(local)
			_poly(p, u * 0.055 * local, 6, a + _art_t * 0.25, Color("#D62828"), lw * 0.8, local * 0.8)
	var pp := _ease_out_back(_seg(_art_p, 0.0, 0.5))
	if pp > 0.0:
		_poly(c, u * 0.26 * pp, 6, _art_t * 0.18, Color("#D62828"), lw * 1.6, pp)
		_sym(c, "φ", int(u * 0.14 * (0.85 + 0.15 * sin(_art_t * 2.5))), GOLD, pp)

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
	var n := maxi(2, int(wp * 48.0))
	var sin_pts := PackedVector2Array()
	var cos_pts := PackedVector2Array()
	for i in n:
		var t := float(i) / 47.0
		var x := r.position.x + t * r.size.x
		var ph := t * TAU * 2.0 + _art_t * 1.5
		var amp := u * 0.12 * (0.6 + 0.4 * sin(t * PI))
		sin_pts.append(Vector2(x, mid_y + sin(ph) * amp))
		cos_pts.append(Vector2(x, mid_y + cos(ph) * amp))
	if sin_pts.size() >= 2:
		draw_polyline(sin_pts, Color("#2B5CC4"), lw * 1.6, true)
		draw_polyline(cos_pts, Color("#3E9C5C"), lw * 1.6, true)
	var pp := _ease_out_back(_seg(_art_p, 0.35, 0.8))
	if pp > 0.0:
		_sym(r.position + Vector2(r.size.x * 0.5, mid_y - u * 0.28), "π", int(u * 0.28 * (0.75 + 0.25 * pp)), INK, pp)
	_sym(r.get_center() + Vector2(0.0, -r.size.y * 0.3), "e … i … 1 … 0", int(u * 0.14), Color(INK, 0.5), _seg(_art_p, 0.6, 1.0))
	for k in 6:
		var a := _art_t * 0.6 + TAU * float(k) / 6.0
		var p := Vector2(r.position.x + r.size.x * 0.5 + cos(a) * u * 0.5, mid_y + sin(a) * u * 0.18)
		_sparkle(p, 2.0, Color("#2B5CC4") if k % 2 == 0 else Color("#3E9C5C"), 0.5 * wp)

func _art_many_sides(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.55)
	var t := _ease_out(_art_p)
	var sides := 8 + int(t * 22.0)
	for g in 3:
		var rad := u * (0.24 + float(g) * 0.04)
		_poly(c, rad, sides + g * 6, _art_t * (0.08 + g * 0.06) + float(g) * 0.3, Color(INK, 0.05 + g * 0.02), lw * 1.0, 1.0)
	var pp := _ease_out_back(_seg(_art_p, 0.3, 0.9))
	if pp > 0.0:
		_poly(c, u * 0.30 * pp, sides, _art_t * 0.06, Color(INK, 0.12), lw * 1.5, pp)
		_sym(c + Vector2(0.0, -u * 0.46), "…", int(u * 0.2), Color(INK, 0.55), pp)
	for i in sides:
		var a := TAU * float(i) / float(sides) + _art_t * 0.06
		var p := c + Vector2(cos(a), sin(a)) * u * 0.30 * pp
		_sparkle(p, 1.6, GOLD, 0.5 * pp)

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
			var local: float = _seg(_art_p, float(idx) * 0.05, 0.55 + float(idx) * 0.03)
			if local <= 0.0:
				continue
			var shrink: float = 1.0 - local * 0.75
			var fade: float = 1.0 - local * 0.85
			var rc_size: float = cell * shrink
			var rc := Rect2(c + Vector2(dx * cell, dy * cell) - Vector2(rc_size * 0.5, rc_size * 0.5), Vector2(rc_size, rc_size))
			draw_rect(rc, Color(0.85, 0.1, 0.1, 0.35 * fade), false, lw)
			if local > 0.25:
				var rise: float = (local - 0.25) * u * 0.55
				var px: float = c.x + dx * cell + sin(_art_t * 2.5 + idx) * 8.0
				var py: float = c.y + dy * cell - rise
				_sparkle(Vector2(px, py), 2.6 * fade, Color("#D9A400"), fade)
	for k in 10:
		var a := TAU * float(k) / 10.0 + _art_t * 0.6
		var rad := u * 0.36 * t
		var pp := c + Vector2(cos(a), sin(a)) * rad + Vector2(0, -_art_t * 18.0 * t)
		_sparkle(pp, 2.4, Color("#E8590C"), (1.0 - t) * 0.8)
	_sym(c + Vector2(0.0, -cell * 2.4), "экзамен сдан", int(u * 0.11), Color(INK, 0.55), t)

func _art_boss_golden_defeated(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var t := _ease_out(_art_p)
	for i in 6:
		var local := _seg(_art_p, float(i) * 0.06, 0.5 + float(i) * 0.04)
		if local <= 0.0:
			continue
		var e := _ease_out_back(local)
		var a := TAU * float(i) / 6.0 + 0.26
		var drift := u * 0.46 * e
		var p := c + Vector2(cos(a), sin(a)) * drift + Vector2(0, u * 0.05 * sin(_art_t * 1.6 + i))
		var fr := u * 0.085 * (1.0 - e * 0.35)
		_poly(p, fr, 6, a + _art_t * 0.35, Color("#D62828"), lw, 1.0 - e * 0.65)
		if local > 0.4:
			_sparkle(p + Vector2(0, u * 0.08), 2.2, Color(GOLD), (local - 0.4) * 1.2)
	_sym(c + Vector2(0.0, -u * 0.42), "φ", int(u * 0.13), Color(GOLD, 0.55 * (1.0 - t * 0.6)), 1.0 - t * 0.5)
	for k in 8:
		var a2 := TAU * float(k) / 8.0 + _art_t * 0.4
		var pr := u * 0.34 * t
		var pp := c + Vector2(cos(a2), sin(a2)) * pr + Vector2(0, u * 0.12 * sin(_art_t * 2.0 + k))
		_sparkle(pp, 2.0, Color(GOLD), (1.0 - t) * 0.7)

func _art_boss_limit_defeated(r: Rect2, lw: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var t := _ease_out(_art_p)
	var sides: int = maxi(3, 36 - int(t * 30.0))
	_poly(c, u * 0.28 * t, sides, _art_t * 0.05, Color(INK, 0.08), lw * 1.5, t)
	var ring_p := fposmod(_art_t * 0.4, 1.0)
	_ring(c, u * 0.28 + u * 0.18 * ring_p, GOLD, (1.0 - ring_p) * 0.5 * t, lw * 1.2)
	var ring_p2 := fposmod(_art_t * 0.4 + 0.5, 1.0)
	_ring(c, u * 0.28 + u * 0.18 * ring_p2, GOLD, (1.0 - ring_p2) * 0.35 * t, lw)
	for i in sides:
		var a := TAU * float(i) / float(sides)
		var p := c + Vector2(cos(a), sin(a)) * u * 0.28 * t
		var pulse := 0.5 + 0.5 * sin(_art_t * 3.0 + i * 0.6)
		_sparkle(p, 1.8 + 0.8 * pulse, GOLD, 0.7 * t)
	var pp := _ease_out_back(_seg(_art_p, 0.3, 1.0))
	_sym(c, "π", int(u * 0.15 * (0.8 + 0.2 * pp)), Color(INK, 0.85), pp)
	_sym(c + Vector2(0.0, -u * 0.42), "n → ∞", int(u * 0.1), Color(GOLD, 0.45 * (1.0 - t * 0.5)), pp)
	
func _speaker_color(sp: String) -> Color:
	match sp:
		"π": return Color("1A3A9A")
		"x", "Δ": return Color("2E9E2E")
		"i": return Color("5A3FD6")
		"Контрольная клетка", "Золотое сечение", "Предел": return Color("D62828")
		_: return Color("5A6480")
		
func _process(delta: float) -> void:
	_art_t += delta
	_art_p = minf(1.0, _art_p + delta / 2.0)
	if _panel_alpha < 1.0:
		_panel_alpha = minf(1.0, _panel_alpha + delta * 3.0)
	if _typing:
		_type_t += delta
		var total: int = _text.text.length()
		var shown: int = int(_type_t * 55.0)
		_text.visible_characters = mini(shown, total)
		if _text.visible_characters >= total:
			_typing = false
			_text.visible_characters = -1
	_cam_zoom = lerpf(_cam_zoom, _cam_target_zoom, 1.0 - exp(-4.0 * delta))
	_cam_shake = maxf(0.0, _cam_shake - delta * 2.5)
	_cam_shake_t += delta * 30.0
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

func _ring(pos: Vector2, rad: float, col: Color, alpha: float, w: float) -> void:
	if alpha <= 0.0 or rad <= 0.0:
		return
	draw_arc(pos, rad, 0.0, TAU, 56, Color(col.r, col.g, col.b, col.a * alpha), w, true)

# ==== ФОЛБЭК СТАРЫХ АРТОВ ====

func _draw_old_scene(art_key: String, lw: float, r: Rect2) -> void:
	match art_key:
		"exam": _art_exam(r, lw)
		"grid": _art_grid(r, lw)
		"glitch": _art_glitch(r, lw)
		"hives": _art_hives(r, lw)
		"delta": _art_delta(r, lw)
		"waves": _art_waves(r, lw)
		"many_sides": _art_many_sides(r, lw)
		"circle": _art_circle(r, lw)
		"constants": _art_constants(r, lw)
		"formula": _art_formula(r, lw)
		"whole_page": _art_whole_page(r, lw)
		"boss_cell": _art_boss_cell(r, lw)
		"boss_golden": _art_boss_golden(r, lw)
		"boss_limit": _art_boss_limit(r, lw)
		"boss_cell_defeated": _art_boss_cell_defeated(r, lw)
		"boss_golden_defeated": _art_boss_golden_defeated(r, lw)
		"boss_limit_defeated": _art_boss_limit_defeated(r, lw)
		"algebra_scatter": _art_algebra_scatter(r, lw)
		"edge": _art_edge(r, lw)
		"memory": _art_memory(r, lw)
		_: pass

# ==== НОВЫЕ СЦЕНЫ ПРОЛОГА ====

func _scene_unity(u: float) -> void:
	var e := _ease_out(_art_p)
	var rad := u * 0.30 * (0.7 + 0.3 * e)
	var pulse := 1.0 + 0.03 * sin(_art_t * 1.2)
	var R := rad * pulse
	for k in 5:
		draw_circle(Vector2.ZERO, R * (1.4 + 0.2 * k), Color(GOLD.r, GOLD.g, GOLD.b, 0.06 * e * (1.0 - k * 0.18)))
	draw_arc(Vector2.ZERO, R, 0.0, TAU, 96, Color(INK.r, INK.g, INK.b, e), 3.0, true)
	draw_arc(Vector2.ZERO, R * 0.88, 0.0, TAU, 80, Color(INK.r, INK.g, INK.b, 0.35 * e), 1.5, true)
	var pi_bob := sin(_art_t * 2.0) * u * 0.01
	_draw_pi_character(Vector2(0, pi_bob), R * 0.65, 0.0, e)
	for k in 10:
		var a := _art_t * 0.4 + TAU * float(k) / 10.0
		var pr := R * (1.15 + 0.05 * sin(_art_t * 2.0 + k))
		_sparkle(Vector2(cos(a), sin(a)) * pr, 2.5, GOLD, 0.8 * e)
	var fa := _seg(_art_p, 0.4, 1.0)
	if fa > 0.0:
		_sym(Vector2(0, R + u * 0.10), "π = C/d", int(u * 0.08), INK, fa)
		_sym(Vector2(0, R + u * 0.19), "C — длина окружности, d — диаметр", int(u * 0.045), Color(INK.r, INK.g, INK.b, 0.6), fa)
	_cam_target_zoom = 1.15 - 0.15 * e

func _scene_zero(u: float) -> void:
	var e := _ease_out(_art_p)
	var rad := u * 0.30
	var R := rad * (1.0 + 0.02 * sin(_art_t * 1.0))
	var intact_a: float = 1.0 - _seg(_art_p, 0.55, 0.75)
	if intact_a > 0.0:
		draw_arc(Vector2.ZERO, R, 0.0, TAU, 96, Color(INK.r, INK.g, INK.b, intact_a), 3.0, true)
		draw_arc(Vector2.ZERO, R * 0.88, 0.0, TAU, 80, Color(INK.r, INK.g, INK.b, 0.35 * intact_a), 1.5, true)
		_draw_pi_character(Vector2.ZERO, R * 0.65, 0.0, intact_a)
	var crack_p := _seg(_art_p, 0.1, 0.9)
	if crack_p > 0.0:
		var crack_len := crack_p * R * 2.2
		var pts := PackedVector2Array()
		for i in 17:
			var t := float(i) / 16.0
			var y := (t - 0.5) * crack_len
			var x := sin(t * 14.0 + _art_t * 2.0) * 5.0 * crack_p + sin(t * 7.0) * 3.0
			pts.append(Vector2(x, y))
		for k in 3:
			draw_polyline(pts, Color(RED.r, RED.g, RED.b, 0.15 * crack_p), 8.0 + k * 6.0, true)
		draw_polyline(pts, Color(RED.r, RED.g, RED.b, crack_p), 3.5, true)
		var glow_r := R * 0.15 * crack_p * (1.0 + 0.1 * sin(_art_t * 4.0))
		draw_circle(Vector2.ZERO, glow_r, Color(RED.r, RED.g, RED.b, 0.3 * crack_p))
		draw_circle(Vector2.ZERO, glow_r * 0.6, Color(1.0, 0.9, 0.8, 0.4 * crack_p))
		if crack_p > 0.7 and crack_p < 0.95:
			_cam_shake = 1.5
	if crack_p > 0.6:
		_sym(Vector2(0, R + u * 0.12), "÷ 0", int(u * 0.09), RED, _seg(crack_p, 0.6, 1.0))
	_cam_target_zoom = 1.0 + 0.15 * crack_p

func _scene_shatter(u: float) -> void:
	var rad := u * 0.30
	var init_a: float = 1.0 - _seg(_art_p, 0.0, 0.15)
	if init_a > 0.0:
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 96, Color(INK.r, INK.g, INK.b, init_a), 3.0, true)
		_draw_pi_character(Vector2.ZERO, rad * 0.65, 0.0, init_a)
	var expl := _seg(_art_p, 0.0, 1.0)
	if expl > 0.0:
		var e := _ease_out(expl)
		var flash: float = maxf(0.0, 1.0 - expl * 3.0)
		if flash > 0.0:
			draw_circle(Vector2.ZERO, rad * (1.0 + flash * 2.0), Color(1.0, 0.95, 0.7, flash * 0.5))
		var pieces_data := [
			[0.0, Color("#E8590C"), 3, 0.12, 3.5],
			[0.7, Color("#D9A400"), 4, 0.14, 3.0],
			[1.4, Color("#7B3FBF"), 5, 0.13, 3.2],
			[2.1, Color("#D62828"), 6, 0.15, 2.8],
			[2.8, Color("#E8590C"), 3, 0.11, 3.6],
			[3.5, Color("#D9A400"), 4, 0.12, 3.3],
			[4.2, Color("#7B3FBF"), 5, 0.11, 3.4],
			[4.9, Color("#D62828"), 4, 0.12, 3.1],
			[5.6, Color("#E64980"), 3, 0.10, 3.5],
		]
		for piece in pieces_data:
			var pe := _ease_out(clampf(expl * 1.2, 0.0, 1.0))
			var dist: float = rad * float(piece[4]) * pe
			var pos := Vector2(cos(piece[0]), sin(piece[0])) * dist
			pos.y += pe * pe * u * 0.15
			var rot := _art_t * (2.0 * (1.0 - pe * 0.5)) + float(piece[0])
			_poly(pos, u * float(piece[3]) * (1.0 - pe * 0.15), piece[2], rot, piece[1], 2.5, 1.0)
		var ring_r := rad * (1.0 + e * 5.0)
		var ring_a: float = maxf(0.0, 1.0 - e * 1.5)
		if ring_a > 0.0:
			draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 64, Color(GOLD.r, GOLD.g, GOLD.b, ring_a * 0.7), 3.0 * ring_a + 1.0, true)
		for k in 24:
			var ang := TAU * float(k) / 24.0 + _art_t * 0.2
			var dist := rad * (2.0 + e * 4.0) * (0.7 + 0.3 * sin(k * 3.0))
			var pos := Vector2(cos(ang), sin(ang)) * dist
			pos.y += e * e * u * 0.3
			draw_circle(pos, 2.5, Color(GOLD.r, GOLD.g, GOLD.b, maxf(0.0, 1.0 - e * 1.2) * 0.7))
		if expl < 0.3:
			_cam_shake = 3.0
	_cam_target_zoom = 1.0 - 0.15 * _seg(_art_p, 0.0, 1.0)

func _scene_limit_birth(u: float) -> void:
	var e := _ease_out(_art_p)
	for k in 4:
		draw_circle(Vector2.ZERO, u * (0.35 + 0.08 * k), Color(0.02, 0.03, 0.08, 0.15 * e))
	var point_a := _seg(_art_p, 0.0, 0.15)
	if point_a > 0.0:
		var pr := u * 0.025 * point_a * (1.0 + 0.2 * sin(_art_t * 5.0))
		for k in 3:
			draw_circle(Vector2.ZERO, pr * (2.0 + k), Color(GOLD.r, GOLD.g, GOLD.b, 0.2 * point_a * (1.0 - k * 0.3)))
		draw_circle(Vector2.ZERO, pr, Color(1.0, 0.95, 0.7, point_a))
	var sides_start := 0.15
	var sides_end := 0.75
	var sides: int = 0
	if _art_p > sides_start:
		sides = clampi(3 + int((_art_p - sides_start) / (sides_end - sides_start) * 15.0), 3, 18)
	if sides >= 3:
		var grow := _ease_out(_seg(_art_p, sides_start, 1.0))
		var rad := u * 0.32 * grow
		var R := rad * (1.0 + 0.02 * sin(_art_t * 1.5))
		_poly(Vector2.ZERO, R, sides, _art_t * 0.08, Color(INK.r, INK.g, INK.b, 0.85 * grow), 3.0, 1.0)
		for i in sides:
			var a := TAU * float(i) / float(sides) + _art_t * 0.08 - PI / 2.0
			_sparkle(Vector2(cos(a), sin(a)) * R, 3.5, GOLD, 0.9 * grow)
		if _art_p > 0.5:
			var inner_e := _seg(_art_p, 0.5, 1.0)
			for i in 3:
				_poly(Vector2.ZERO, R * (0.55 - i * 0.12) * inner_e, 3 + i * 2, _art_t * (0.3 + i * 0.15), Color(INK.r, INK.g, INK.b, 0.08), 1.5, 0.9 * inner_e)
	if _art_p > 0.35:
		var pi_a := _seg(_art_p, 0.35, 0.7)
		_draw_pi_character(Vector2(-u * 0.35, u * 0.35), u * 0.08, 0.0, pi_a)
	if _art_p > 0.6:
		_sym(Vector2(0, -u * 0.42), "n → ∞", int(u * 0.08), GOLD, _seg(_art_p, 0.6, 1.0))
	_cam_target_zoom = 1.0 + 0.2 * _seg(_art_p, 0.4, 1.0)

func _scene_split(u: float) -> void:
	var e := _ease_out(_art_p)
	var sep := e * u * 0.32
	var tear_p := _seg(_art_p, 0.1, 0.8)
	if tear_p > 0.0:
		var len_v := u * 0.45 * tear_p
		var pts := PackedVector2Array()
		for i in 21:
			var t := float(i) / 20.0
			var y := (t - 0.5) * len_v * 2.0
			var x := sin(t * 12.0 + _art_t * 3.0) * 4.0
			pts.append(Vector2(x, y))
		for k in 3:
			draw_polyline(pts, Color(GOLD.r, GOLD.g, GOLD.b, 0.15 * tear_p), 8.0 + k * 6.0, true)
		draw_polyline(pts, Color(GOLD.r, GOLD.g, GOLD.b, 0.9 * tear_p), 3.0, true)
	var alg_syms := ["x", "y", "Σ", "Δ", "Γ"]
	for i in alg_syms.size():
		var base_y: float = (i - 2) * u * 0.1
		var dx: float = -sep + sin(_art_t * 1.2 + i * 0.5) * 6.0
		var dy: float = sin(_art_t * 1.5 + i) * 4.0
		_sym(Vector2(dx, base_y + dy), alg_syms[i], int(u * 0.09), INK, _seg(_art_p, 0.0, 0.4))
	var geo_shapes := [3, 4, 5, 6, 3]
	var geo_cols := [Color("#E8590C"), Color("#D9A400"), Color("#7B3FBF"), Color("#D62828"), Color("#E64980")]
	for i in geo_shapes.size():
		var base_y: float = (i - 2) * u * 0.1
		var dx: float = sep + sin(_art_t * 1.2 + i * 0.5) * 6.0
		var dy: float = sin(_art_t * 1.5 + i) * 4.0
		_poly(Vector2(dx, base_y + dy), u * 0.045, geo_shapes[i], _art_t * 0.5 + i, geo_cols[i], 2.0, _seg(_art_p, 0.0, 0.4))
	for k in 8:
		var side := -1.0 if k % 2 == 0 else 1.0
		var a := _art_t * 0.5 + float(k) * 0.8
		_sparkle(Vector2(side * sep, sin(a) * u * 0.15), 2.0, GOLD if side < 0 else Color("#E8590C"), 0.5 * e)
	_cam_target_zoom = 1.0 - 0.08 * e

func _scene_memory(u: float) -> void:
	var e := _ease_out(_art_p)
	var pi_bob := sin(_art_t * 1.2) * u * 0.012
	# Призрачное кольцо — воспоминание о круге
	draw_arc(Vector2.ZERO, u * 0.36 * (0.8 + 0.2 * e), 0.0, TAU, 80, Color(INK.r, INK.g, INK.b, 0.12 * e), 2.0, true)
	_draw_pi_character(Vector2(0, pi_bob), u * 0.24, 0.0, e)
	for k in 3:
		var gr := u * (0.16 + k * 0.07) * (0.85 + 0.15 * sin(_art_t * 0.8 + k))
		var ga := 0.15 * e * (1.0 - k * 0.25) * (0.7 + 0.3 * sin(_art_t * 0.6 + k))
		draw_arc(Vector2.ZERO, gr, 0.0, TAU, 48, Color(GOLD.r, GOLD.g, GOLD.b, ga), 2.0, true)
	for k in 10:
		var rise := fposmod(_art_t * 0.25 + float(k) * 0.1, 1.0)
		var bx := sin(k * 3.0 + _art_t * 0.8) * u * 0.35
		var by := u * 0.45 - rise * u * 0.9
		_sparkle(Vector2(bx, by), 2.5, GOLD, sin(rise * PI) * 0.4 * e)
	_cam_target_zoom = 1.0 + 0.1 * e

# ==== ПЕРСОНАЖ π ====

func _draw_pi_character(pos: Vector2, size_p: float, tilt: float, alpha: float) -> void:
	if alpha <= 0.0 or size_p <= 0.0:
		return
	var col := Color(INK.r, INK.g, INK.b, alpha)
	var w := size_p * 0.17
	var local := Transform2D(tilt, pos)
	draw_set_transform_matrix(_art_xform * local)
	var bar_y := -size_p * 0.35
	draw_line(Vector2(-size_p * 0.55, bar_y), Vector2(size_p * 0.55, bar_y), col, w, true)
	draw_line(Vector2(-size_p * 0.25, bar_y), Vector2(-size_p * 0.22, size_p * 0.3), col, w * 1.1, true)
	draw_line(Vector2(-size_p * 0.22, size_p * 0.3), Vector2(-size_p * 0.38, size_p * 0.55), col, w * 1.2, true)
	draw_line(Vector2(size_p * 0.25, bar_y), Vector2(size_p * 0.25, size_p * 0.35), col, w * 1.1, true)
	draw_line(Vector2(size_p * 0.25, size_p * 0.35), Vector2(size_p * 0.42, size_p * 0.5), col, w * 1.15, true)
	draw_set_transform_matrix(_art_xform)

func _sparkle(pos: Vector2, rad: float, col: Color, alpha: float) -> void:
	if alpha <= 0.0 or rad <= 0.0:
		return
	draw_circle(pos, rad, Color(col.r, col.g, col.b, col.a * alpha))
	draw_circle(pos, rad * 2.5, Color(col.r, col.g, col.b, col.a * alpha * 0.15))

# ==== СЦЕНЫ ГЛАВ 1–3 И ФИНАЛА ====

func _scene_edge(u: float) -> void:
	var e := _ease_out(_art_p)
	var fx := u * 0.26
	var seg_len: float = u * 0.05
	var off: float = fposmod(_art_t * u * 0.25, seg_len * 2.0)
	var yy: float = -u * 0.45 - off
	while yy < u * 0.45:
		var a: float = maxf(yy, -u * 0.45)
		var b: float = minf(yy + seg_len, u * 0.45)
		if b > a:
			draw_line(Vector2(fx, a), Vector2(fx, b), Color(INK.r, INK.g, INK.b, 0.75 * e), 2.0, true)
		yy += seg_len * 2.0
	_sym(Vector2(fx, -u * 0.48), "Сгиб", int(u * 0.06), RED, _seg(_art_p, 0.0, 0.3))
	var px: float = lerpf(-u * 0.42, -u * 0.1, e)
	var bob := sin(_art_t * 1.6) * u * 0.015
	_draw_pi_character(Vector2(px, bob), u * 0.14, 0.0, e)
	var bc := Vector2(u * 0.42, 0.0)
	var cp := _seg(_art_p, 0.35, 1.0)
	if cp > 0.0:
		var pr := u * 0.16 * _ease_out_back(cp)
		for g in 3:
			_poly(bc, pr * (1.0 - g * 0.12), 48, _art_t * (0.12 + g * 0.04), Color(INK.r, INK.g, INK.b, 0.08), 1.5, cp)
		_sym(bc + Vector2(0, -u * 0.24), "n → ∞", int(u * 0.055), GOLD, cp)
		for k in 6:
			var a := _art_t * 0.4 + TAU * float(k) / 6.0
			_sparkle(bc + Vector2(cos(a), sin(a)) * pr * 1.25, 2.0, GOLD, 0.6 * cp)
	_cam_target_zoom = 1.0 + 0.08 * e

func _scene_algebra_scatter(u: float) -> void:
	var e := _ease_out(_art_p)
	var syms := ["x", "y", "Σ", "Δ", "Γ"]
	var targets := [Vector2(-0.38, -0.28), Vector2(0.36, -0.32), Vector2(-0.36, 0.3), Vector2(0.38, 0.26), Vector2(0.0, -0.42)]
	for i in syms.size():
		var local := _seg(_art_p, 0.1 + float(i) * 0.07, 0.8)
		if local <= 0.0:
			continue
		var ee := _ease_out(local)
		var target: Vector2 = targets[i] * u
		var ang := (1.0 - ee) * 3.0 + float(i) * 0.7 + _art_t * 0.2
		var pos := Vector2(cos(ang), sin(ang)) * target.length() * ee
		_sym(pos, syms[i], int(u * 0.085), Color(INK.r, INK.g, INK.b, 0.35 + 0.35 * ee), clampf(local * 1.4, 0.0, 1.0))
	var pp := _ease_out_back(_seg(_art_p, 0.0, 0.5))
	if pp > 0.0:
		draw_arc(Vector2.ZERO, u * 0.11 * pp, 0.0, TAU, 48, Color(INK.r, INK.g, INK.b, 0.25 * pp), 2.0, true)
		_draw_pi_character(Vector2.ZERO, u * 0.16, 0.0, pp)
	for k in 8:
		var a := _art_t * 0.4 + TAU * float(k) / 8.0
		_sparkle(Vector2(cos(a), sin(a)) * u * 0.2, 2.2, GOLD, 0.5 * e)
	_cam_target_zoom = 1.0 + 0.06 * e

func _scene_exam(u: float) -> void:
	var e := _ease_out(_art_p)
	var cell := u * 0.16
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			var idx: int = (dx + 1) * 3 + (dy + 1)
			var local := _seg(_art_p, float(idx) * 0.03, 0.55 + float(idx) * 0.03)
			if local <= 0.0:
				continue
			var rc := Rect2(Vector2(dx * cell, dy * cell) - Vector2(cell * 0.5, cell * 0.5), Vector2(cell, cell))
			var center_cell: bool = dx == 0 and dy == 0
			var pulse := 0.5 + 0.5 * sin(_art_t * 2.0 + float(idx) * 0.5)
			if center_cell:
				draw_rect(rc, Color(0.9, 0.1, 0.1, 0.12 + 0.08 * pulse * local))
				draw_rect(rc, Color(0.85, 0.1, 0.1, 0.7 * local), false, 2.5)
			else:
				draw_rect(rc, Color(0.85, 0.1, 0.1, 0.25 * local * (0.6 + 0.4 * pulse)), false, 1.6)
	var pp := _ease_out_back(_seg(_art_p, 0.25, 0.7))
	if pp > 0.0:
		_poly(Vector2.ZERO, cell * 0.6 * pp, 4, PI / 4.0 + _art_t * 0.15, Color("#D9A400"), 2.5, pp)
		_sym(Vector2.ZERO, "экзамен", int(u * 0.055), Color(INK.r, INK.g, INK.b, 0.8), pp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.2), u * 0.11, 0.0, _seg(_art_p, 0.4, 0.8))
	for k in 6:
		var a := _art_t * 0.5 + TAU * float(k) / 6.0
		_sparkle(Vector2(cos(a), sin(a)) * cell * 1.9, 2.0, GOLD, 0.35 * e)
	_cam_target_zoom = 1.0 + 0.05 * e

func _scene_boss_cell(u: float) -> void:
	var e := _ease_out(_art_p)
	var cell := u * 0.16
	var pulse := 0.5 + 0.5 * sin(_art_t * 2.5)
	var big := u * 0.22 * (0.85 + 0.15 * e)
	_poly(Vector2.ZERO, big, 4, PI / 4.0 + _art_t * 0.1, Color("#D9A400"), 3.0, e)
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var rc := Rect2(Vector2(dx * cell * 1.6, dy * cell * 1.6) - Vector2(cell * 0.45, cell * 0.45), Vector2(cell * 0.9, cell * 0.9))
			var la := _seg(_art_p, 0.2 + float(dx + dy) * 0.05, 0.7)
			if la > 0.0:
				draw_rect(rc, Color(0.9, 0.1, 0.1, 0.15 * la * (0.5 + 0.5 * pulse)), true)
				draw_rect(rc, Color(0.85, 0.1, 0.1, 0.8 * la), false, 2.0)
	var pp := _ease_out_back(_seg(_art_p, 0.35, 0.85))
	if pp > 0.0:
		_sym(Vector2.ZERO, "π", int(big * 0.45 * (0.7 + 0.3 * pp)), INK, pp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.28), u * 0.09, 0.0, _seg(_art_p, 0.5, 0.9))
	for k in 10:
		var a := _art_t * 0.6 + TAU * float(k) / 10.0
		_sparkle(Vector2(cos(a), sin(a)) * big * 1.5, 2.4, GOLD, 0.4 * e)
	if pulse > 0.85:
		_cam_shake = 1.0
	_cam_target_zoom = 1.0 + 0.08 * e

func _scene_boss_cell_defeated(u: float) -> void:
	var e := _ease_out(_art_p)
	var cell := u * 0.16
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			var idx: int = (dx + 1) * 3 + (dy + 1)
			var local := _seg(_art_p, float(idx) * 0.05, 0.55 + float(idx) * 0.03)
			if local <= 0.0:
				continue
			var shrink: float = 1.0 - local * 0.8
			var fade: float = 1.0 - local * 0.85
			var rc_size: float = cell * 0.9 * shrink
			var rc := Rect2(Vector2(dx * cell * 1.6, dy * cell * 1.6) - Vector2(rc_size * 0.5, rc_size * 0.5), Vector2(rc_size, rc_size))
			draw_rect(rc, Color(0.85, 0.1, 0.1, 0.35 * fade), false, 1.8)
			if local > 0.25:
				var rise: float = (local - 0.25) * u * 0.55
				var px: float = dx * cell * 1.6 + sin(_art_t * 2.5 + idx) * 8.0
				var py: float = dy * cell * 1.6 - rise
				_sparkle(Vector2(px, py), 2.6 * fade, Color("#D9A400"), fade)
	for k in 10:
		var a := TAU * float(k) / 10.0 + _art_t * 0.6
		var rad := u * 0.3 * e
		_sparkle(Vector2(cos(a), sin(a)) * rad + Vector2(0, -_art_t * 18.0 * e), 2.4, Color("#E8590C"), (1.0 - e) * 0.8)
	_draw_pi_character(Vector2(0, sin(_art_t * 1.5) * u * 0.01), u * 0.12, 0.0, _seg(_art_p, 0.3, 0.8))
	_sym(Vector2(0, -u * 0.42), "экзамен сдан", int(u * 0.07), Color(INK.r, INK.g, INK.b, 0.55), _seg(_art_p, 0.5, 1.0))
	_cam_target_zoom = 1.0 + 0.1 * e
	if e > 0.3 and e < 0.4:
		_cam_shake = 2.0

func _scene_grid(u: float) -> void:
	var e := _ease_out(_art_p)
	var gp := _seg(_art_p, 0.0, 0.6)
	var col := Color(0.30, 0.52, 0.80, 0.35)
	for i in 8:
		var t := float(i) / 7.0
		var top_x := (t - 0.5) * u * 0.8
		var bot_x := lerpf(top_x, (t - 0.5) * u * 0.6, 0.35)
		draw_line(Vector2(top_x, -u * 0.35), Vector2(lerpf(top_x, bot_x, gp), -u * 0.35 + u * 0.7 * gp), col, 2.0, true)
	for j in 5:
		var ty := float(j) / 4.0
		var y := -u * 0.35 + ty * u * 0.7
		var sag := u * 0.05 * (1.0 - absf(ty - 0.5) * 2.0) * (1.0 + 0.15 * sin(_art_t * 2.0 + ty * 3.0))
		var pts := PackedVector2Array([Vector2(-u * 0.4, y), Vector2(0, y + sag), Vector2(u * 0.4, y)])
		draw_polyline(pts, col, 2.0, true)
	var cell := u * 0.12
	for k in 3:
		var pulse := 0.5 + 0.5 * sin(_art_t * 2.5 - float(k) * 1.2)
		var rc := Rect2(Vector2(-u * 0.3 + cell * float(k) * 2.2, -u * 0.15 + cell * float(k) * 1.2), Vector2(cell, cell))
		draw_rect(rc, Color(0.85, 0.1, 0.1, 0.15 + 0.12 * pulse))
		draw_rect(rc, Color(0.85, 0.1, 0.1, 0.6 + 0.25 * pulse), false, 2.0)
	var sp := _seg(_art_p, 0.3, 0.9)
	if sp > 0.0:
		var tx: float = -u * 0.1 + sin(_art_t * 1.2) * u * 0.05
		var ty2: float = u * 0.22
		_poly(Vector2(tx, ty2), u * 0.06, 3, _art_t * 0.6, Color("#E8590C"), 2.0, sp)
		var sx: float = u * 0.18 + cos(_art_t * 1.0) * u * 0.04
		_poly(Vector2(sx, -u * 0.18), u * 0.065, 4, PI / 4.0 + _art_t * 0.5, Color("#D9A400"), 2.0, sp)
	_sym(Vector2(-u * 0.42, -u * 0.3), "x", int(u * 0.09), Color(INK.r, INK.g, INK.b, 0.55), _seg(_art_p, 0.2, 0.8))
	for k in 6:
		var a := _art_t * 0.5 + TAU * float(k) / 6.0
		_sparkle(Vector2(cos(a), sin(a)) * u * 0.35, 2.0, Color("#D9A400"), 0.3 * e)
	_cam_target_zoom = 1.0 + 0.04 * e

func _scene_glitch(u: float) -> void:
	var e := _ease_out(_art_p)
	var ic := Vector2(-u * 0.1, 0)
	var jitter := Vector2(sin(_art_t * 2.0), cos(_art_t * 1.5)) * u * 0.006 * e
	_sym(ic + Vector2(-6, -5) + jitter, "i", int(u * 0.32), Color(RED.r, RED.g, RED.b, 0.55 * e), 1.0)
	_sym(ic + Vector2(6, 5) - jitter, "i", int(u * 0.32), Color(0.2, 0.5, 1.0, 0.55 * e), 1.0)
	_sym(ic + jitter * 0.5, "i", int(u * 0.32), Color(INK.r, INK.g, INK.b, e), 1.0)
	for k in 5:
		var gy: float = -u * 0.35 + u * 0.7 * fposmod(_art_t * 0.3 + float(k) * 0.27, 1.0)
		var gw: float = u * (0.2 + 0.12 * sin(_art_t * 1.5 + k))
		draw_rect(Rect2(-u * 0.35, gy, gw, 2.0), Color(RED if k % 2 == 0 else Color(0.2, 0.5, 1.0), 0.18 * e))
	var hc := Vector2(u * 0.32, 0.0)
	var hp := _ease_out_back(_seg(_art_p, 0.3, 0.9))
	if hp > 0.0:
		_poly(hc, u * 0.14 * hp, 6, _art_t * 0.15, Color("#D62828"), 2.5, hp)
		_sym(hc + Vector2(0, -u * 0.2), "φ", int(u * 0.065), GOLD, hp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.28), u * 0.09, 0.0, _seg(_art_p, 0.45, 0.9))
	for k in 4:
		var a := _art_t * 0.6 + TAU * float(k) / 4.0
		_sparkle(ic + Vector2(cos(a), sin(a)) * u * 0.14, 2.2, Color(0.5, 0.3, 0.9), 0.4 * e)
	_cam_target_zoom = 1.0 + 0.05 * e

func _scene_hives(u: float) -> void:
	var e := _ease_out(_art_p)
	for ring in 3:
		var n: int = 6 + ring * 6
		var rad: float = u * (0.16 + ring * 0.11)
		for i in n:
			var local := _seg(_art_p, 0.05 + ring * 0.08 + float(i) * 0.015, 0.55 + ring * 0.08)
			if local <= 0.0:
				continue
			var a := TAU * float(i) / float(n) + _art_t * (0.08 + ring * 0.04)
			var p := Vector2(cos(a), sin(a)) * rad * _ease_out_back(local)
			_poly(p, u * 0.03 * local, 6, a + _art_t * 0.25, Color("#D62828"), 1.5, local * 0.7)
	var pp := _ease_out_back(_seg(_art_p, 0.0, 0.5))
	if pp > 0.0:
		_poly(Vector2.ZERO, u * 0.13 * pp, 6, _art_t * 0.18, Color("#D62828"), 2.5, pp)
		_sym(Vector2.ZERO, "φ", int(u * 0.075 * (0.85 + 0.15 * sin(_art_t * 2.5))), GOLD, pp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.28), u * 0.09, 0.0, _seg(_art_p, 0.4, 0.9))
	for k in 8:
		var a := _art_t * 0.4 + TAU * float(k) / 8.0
		_sparkle(Vector2(cos(a), sin(a)) * u * 0.3, 2.0, GOLD, 0.35 * e)
	_cam_target_zoom = 1.0 + 0.06 * e

func _scene_boss_golden(u: float) -> void:
	var e := _ease_out(_art_p)
	var hp := _ease_out_back(_seg(_art_p, 0.0, 0.5))
	var big := u * 0.16 * hp
	if hp > 0.0:
		_poly(Vector2.ZERO, big, 6, _art_t * 0.15, Color("#D62828"), 3.0, hp)
		_sym(Vector2.ZERO, "φ", int(big * 0.5 * (0.8 + 0.2 * sin(_art_t * 2.0))), GOLD, hp)
	var sp := _seg(_art_p, 0.2, 0.9)
	if sp > 0.0:
		for i in 6:
			var a := TAU * float(i) / 6.0 + _art_t * 0.3
			var len_p := big * (1.1 + 0.3 * sin(_art_t * 2.0 + i)) * sp
			var p1 := Vector2(cos(a), sin(a)) * big
			var p2 := Vector2(cos(a), sin(a)) * (big + len_p)
			draw_line(p1, p2, Color(GOLD.r, GOLD.g, GOLD.b, 0.7 * sp), 2.4, true)
			_sparkle(p2, 3.0, GOLD, 0.7 * sp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.28), u * 0.09, 0.0, _seg(_art_p, 0.45, 0.9))
	for k in 6:
		var a := _art_t * 0.5 + TAU * float(k) / 6.0
		_sparkle(Vector2(cos(a), sin(a)) * big * 1.7, 2.2, GOLD, 0.3 * e)
	_cam_target_zoom = 1.0 + 0.08 * e

func _scene_boss_golden_defeated(u: float) -> void:
	var e := _ease_out(_art_p)
	for i in 6:
		var local := _seg(_art_p, float(i) * 0.06, 0.5 + float(i) * 0.04)
		if local <= 0.0:
			continue
		var ee := _ease_out_back(local)
		var a := TAU * float(i) / 6.0 + 0.26
		var drift := u * 0.3 * ee
		var p := Vector2(cos(a), sin(a)) * drift + Vector2(0, u * 0.05 * sin(_art_t * 1.6 + i))
		var fr := u * 0.06 * (1.0 - ee * 0.35)
		_poly(p, fr, 6, a + _art_t * 0.35, Color("#D62828"), 2.0, 1.0 - ee * 0.65)
		if local > 0.4:
			_sparkle(p + Vector2(0, u * 0.08), 2.2, GOLD, (local - 0.4) * 1.2)
	var fa := 1.0 - _seg(_art_p, 0.3, 0.9)
	if fa > 0.0:
		_sym(Vector2.ZERO, "φ", int(u * 0.07), Color(GOLD.r, GOLD.g, GOLD.b, 0.6 * fa), fa)
	for k in 8:
		var a2 := TAU * float(k) / 8.0 + _art_t * 0.4
		_sparkle(Vector2(cos(a2), sin(a2)) * u * 0.24 * e + Vector2(0, u * 0.12 * sin(_art_t * 2.0 + k)), 2.0, GOLD, (1.0 - e) * 0.7)
	_draw_pi_character(Vector2(0, sin(_art_t * 1.5) * u * 0.01), u * 0.12, 0.0, _seg(_art_p, 0.3, 0.8))
	_cam_target_zoom = 1.0 + 0.1 * e
	if e > 0.3 and e < 0.4:
		_cam_shake = 2.0

func _scene_delta(u: float) -> void:
	var e := _ease_out(_art_p)
	var dp := _ease_out_back(_seg(_art_p, 0.0, 0.4))
	if dp > 0.0:
		_sym(Vector2(-u * 0.3, 0), "Δ", int(u * 0.24 * (0.7 + 0.3 * dp)), INK, dp)
		draw_arc(Vector2(-u * 0.3, 0), u * 0.17 * dp, 0.0, TAU, 48, Color(GOLD.r, GOLD.g, GOLD.b, 0.25 * dp), 2.0, true)
	var sides := [3, 4, 5, 6]
	var cols := [Color("#E8590C"), Color("#D9A400"), Color("#7B3FBF"), Color("#D62828")]
	for i in sides.size():
		var local := _seg(_art_p, 0.2 + i * 0.1, 0.85)
		if local <= 0.0:
			continue
		var ee := _ease_out(local)
		var pos := Vector2(u * 0.08 + float(i) * u * 0.1, -u * 0.05 + float(i) * u * 0.03)
		_poly(pos, u * (0.04 + i * 0.008) * ee, sides[i], _art_t * (0.3 + i * 0.1), cols[i], 2.0, ee)
	var pp := _ease_out_back(_seg(_art_p, 0.3, 0.8))
	if pp > 0.0:
		_draw_pi_character(Vector2(u * 0.42, u * 0.25), u * 0.1, 0.0, pp)
	for k in 8:
		var a := _art_t * 0.5 + TAU * float(k) / 8.0
		_sparkle(Vector2(cos(a), sin(a)) * u * 0.3, 2.0, GOLD, 0.3 * e)
	_cam_target_zoom = 1.0 + 0.05 * e

func _scene_many_sides(u: float) -> void:
	var e := _ease_out(_art_p)
	var sides: int = clampi(8 + int(e * 22.0), 8, 32)
	for g in 3:
		_poly(Vector2.ZERO, u * (0.14 + float(g) * 0.04), sides + g * 6, _art_t * (0.06 + g * 0.04) + float(g) * 0.3, Color(INK.r, INK.g, INK.b, 0.06 + g * 0.02), 2.0, e)
	var pp := _ease_out_back(_seg(_art_p, 0.3, 0.9))
	if pp > 0.0:
		_poly(Vector2.ZERO, u * 0.22 * pp, sides, _art_t * 0.05, Color(INK.r, INK.g, INK.b, 0.14), 3.0, pp)
		_sym(Vector2(0, -u * 0.3), "…", int(u * 0.12), Color(INK.r, INK.g, INK.b, 0.55), pp)
		_sym(Vector2(0, u * 0.3), "n → ∞", int(u * 0.06), GOLD, pp)
	for i in sides:
		var a := TAU * float(i) / float(sides) + _art_t * 0.05
		_sparkle(Vector2(cos(a), sin(a)) * u * 0.22 * pp, 2.2, GOLD, 0.6 * pp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.28), u * 0.09, 0.0, _seg(_art_p, 0.4, 0.9))
	_cam_target_zoom = 1.0 + 0.08 * e

func _scene_boss_limit(u: float) -> void:
	var e := _ease_out(_art_p)
	var sides: int = clampi(12 + int(e * 24.0), 12, 36)
	for g in 3:
		_poly(Vector2.ZERO, u * (0.16 - float(g) * 0.02), sides + g * 6, _art_t * (0.08 if g % 2 == 0 else -0.06), Color(INK.r, INK.g, INK.b, 0.06 + g * 0.03), 2.0, e)
	var gp := _seg(_art_p, 0.2, 0.8)
	if gp > 0.0:
		draw_arc(Vector2.ZERO, u * 0.18, 0.0, TAU * _ease_out(gp), 64, Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 2.4, true)
		for k in 4:
			var a := _art_t * 0.6 + TAU * float(k) / 4.0
			_sparkle(Vector2(cos(a), sin(a)) * u * 0.18, 2.5, GOLD, 0.8 * gp)
	var pp := _ease_out_back(_seg(_art_p, 0.35, 0.95))
	if pp > 0.0:
		_sym(Vector2.ZERO, "π", int(u * 0.09 * (0.75 + 0.25 * pp)), INK, pp)
		_sym(Vector2(0, -u * 0.3), "n → ∞", int(u * 0.055), GOLD, pp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.28), u * 0.09, 0.0, _seg(_art_p, 0.45, 0.9))
	for k in 10:
		var a := _art_t * 0.4 + TAU * float(k) / 10.0
		_sparkle(Vector2(cos(a), sin(a)) * u * 0.26, 2.0, GOLD, 0.3 * e)
	_cam_target_zoom = 1.0 + 0.1 * e

func _scene_boss_limit_defeated(u: float) -> void:
	var e := _ease_out(_art_p)
	var sides: int = maxi(3, 36 - int(e * 30.0))
	_poly(Vector2.ZERO, u * 0.16 * e, sides, _art_t * 0.03, Color(INK.r, INK.g, INK.b, 0.08), 2.5, e)
	var rp := fposmod(_art_t * 0.35, 1.0)
	draw_arc(Vector2.ZERO, u * 0.16 + u * 0.1 * rp, 0.0, TAU, 56, Color(GOLD.r, GOLD.g, GOLD.b, (1.0 - rp) * 0.5 * e), 2.0, true)
	var rp2 := fposmod(_art_t * 0.35 + 0.5, 1.0)
	draw_arc(Vector2.ZERO, u * 0.16 + u * 0.1 * rp2, 0.0, TAU, 56, Color(GOLD.r, GOLD.g, GOLD.b, (1.0 - rp2) * 0.35 * e), 1.6, true)
	for i in sides:
		var a := TAU * float(i) / float(sides)
		var p := Vector2(cos(a), sin(a)) * u * 0.16 * e
		var pulse := 0.5 + 0.5 * sin(_art_t * 2.5 + i * 0.6)
		_sparkle(p, 1.8 + 0.8 * pulse, GOLD, 0.7 * e)
	var pp := _ease_out_back(_seg(_art_p, 0.3, 1.0))
	if pp > 0.0:
		_sym(Vector2.ZERO, "π", int(u * 0.08 * (0.8 + 0.2 * pp)), Color(INK.r, INK.g, INK.b, 0.85), pp)
		_sym(Vector2(0, -u * 0.3), "n → ∞", int(u * 0.05), Color(GOLD.r, GOLD.g, GOLD.b, 0.45 * (1.0 - e * 0.5)), pp)
	_draw_pi_character(Vector2(-u * 0.42, u * 0.28), u * 0.09, 0.0, _seg(_art_p, 0.4, 0.9))
	_cam_target_zoom = 1.0 + 0.08 * e
	if e > 0.25 and e < 0.35:
		_cam_shake = 1.5

func _scene_circle(u: float) -> void:
	var e := _ease_out(_art_p)
	var rad := u * 0.22 * (0.7 + 0.3 * e)
	var pulse := 1.0 + 0.02 * sin(_art_t * 1.5)
	draw_arc(Vector2.ZERO, rad * pulse, 0.0, TAU, 96, Color(GOLD.r, GOLD.g, GOLD.b, 0.8 * e), 3.0, true)
	draw_arc(Vector2.ZERO, rad * pulse * 0.9, 0.0, TAU, 80, Color(GOLD.r, GOLD.g, GOLD.b, 0.3 * e), 1.5, true)
	_draw_pi_character(Vector2.ZERO, rad * 0.55, 0.0, e)
	for k in 12:
		var a := _art_t * 0.5 + TAU * float(k) / 12.0
		var pr := rad * (1.15 + 0.08 * sin(_art_t * 2.0 + k))
		_sparkle(Vector2(cos(a), sin(a)) * pr, 2.4, GOLD, 0.7 * e)
	_cam_target_zoom = 1.0 + 0.06 * e

func _scene_constants(u: float) -> void:
	var e := _ease_out(_art_p)
	var syms := ["e", "i", "π", "1", "0"]
	var rad := u * 0.2
	draw_arc(Vector2.ZERO, rad * e, 0.0, TAU, 64, Color(GOLD.r, GOLD.g, GOLD.b, 0.35 * e), 2.0, true)
	for i in 5:
		var local := _seg(_art_p, float(i) * 0.06, 0.8)
		if local <= 0.0:
			continue
		var ee := _ease_out(local)
		var a := -PI / 2.0 + TAU * float(i) / 5.0 + _art_t * 0.1
		var rr := lerpf(rad * 1.8, rad, ee)
		var p := Vector2(cos(a), sin(a)) * rr
		_sym(p, syms[i], int(u * 0.085 * (0.8 + 0.2 * ee)), INK, clampf(local * 1.5, 0.0, 1.0))
		draw_line(Vector2.ZERO, p, Color(GOLD.r, GOLD.g, GOLD.b, 0.2 * ee), 1.5, true)
	var pulse := 0.5 + 0.5 * sin(_art_t * 3.0)
	draw_circle(Vector2.ZERO, u * 0.025 * (0.7 + 0.5 * pulse) * e, GOLD)
	for k in 10:
		var a := _art_t * 0.6 + TAU * float(k) / 10.0
		_sparkle(Vector2(cos(a), sin(a)) * rad * 1.1, 2.0, GOLD, 0.4 * e)
	_cam_target_zoom = 1.0 + 0.08 * e

func _scene_formula(u: float) -> void:
	var e := _ease_out(_art_p)
	var ring_p := _ease_out_back(_seg(_art_p, 0.0, 0.6))
	if ring_p > 0.0:
		draw_arc(Vector2.ZERO, u * 0.22 * (0.8 + 0.2 * ring_p), 0.0, TAU, 64, Color(GOLD.r, GOLD.g, GOLD.b, 0.35 * ring_p), 2.4, true)
		for k in 4:
			var a := _art_t * 0.8 + TAU * float(k) / 4.0
			_sparkle(Vector2(cos(a), sin(a)) * u * 0.22 * (0.8 + 0.2 * ring_p), 2.6, GOLD, 0.8 * ring_p)
	var fs: int = int(u * 0.09)
	var sup_fs: int = int(fs * 0.62)
	var text_full := "e"
	var sup := "(iπ)"
	var rest := " + 1 = 0"
	var w_e := _font.get_string_size(text_full, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w_sup := _font.get_string_size(sup, HORIZONTAL_ALIGNMENT_LEFT, -1, sup_fs).x
	var w_rest := _font.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var total := w_e + w_sup + w_rest
	var show_w := _ease_out(_seg(_art_p, 0.15, 1.0)) * total
	var base_x := -total * 0.5
	var base_y := fs * 0.35
	if show_w > 0.0:
		draw_string(_font, Vector2(base_x, base_y), text_full, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)
	if show_w > w_e:
		draw_string(_font, Vector2(base_x + w_e, base_y - fs * 0.4), sup, HORIZONTAL_ALIGNMENT_LEFT, -1, sup_fs, GOLD)
	if show_w > w_e + w_sup:
		var rest_vis: float = clampf(show_w - w_e - w_sup, 0.0, w_rest)
		var vis := ""
		for ci in rest.length():
			var sub := rest.substr(0, ci + 1)
			if _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= rest_vis + 0.01:
				vis = sub
			else:
				break
		if vis != "":
			draw_string(_font, Vector2(base_x + w_e + w_sup, base_y), vis, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)
	for k in 12:
		var a := _art_t * 0.5 + TAU * float(k) / 12.0
		_sparkle(Vector2(cos(a), sin(a)) * u * 0.28 * e, 2.0, GOLD, 0.4 * e)
	_cam_target_zoom = 1.0 + 0.1 * e

func _scene_whole_page(u: float) -> void:
	var e := _ease_out(_art_p)
	var fade := 1.0 - e
	if fade > 0.0:
		draw_line(Vector2(-u * 0.4, 0), Vector2(u * 0.4, 0), Color(GOLD.r, GOLD.g, GOLD.b, fade * 0.8), 3.0, true)
	var grow := _ease_out(_seg(_art_p, 0.1, 1.0))
	var half := u * 0.35 * grow
	draw_line(Vector2(-half, 0), Vector2(half, 0), GOLD, 3.5, true)
	var cp := _ease_out_back(_seg(_art_p, 0.3, 0.9))
	if cp > 0.0:
		draw_arc(Vector2.ZERO, u * 0.1 * cp, 0.0, TAU, 48, Color(GOLD.r, GOLD.g, GOLD.b, cp), 2.4, true)
		draw_circle(Vector2.ZERO, u * 0.025 * cp, GOLD)
		for k in 8:
			var a := TAU * float(k) / 8.0 + _art_t * 0.4
			var pr := u * 0.1 + u * 0.06 * fposmod(_art_t * 0.35 + float(k) * 0.13, 1.0)
			_sparkle(Vector2(cos(a), sin(a)) * pr, 2.0, GOLD, 0.6 * (1.0 - fposmod(_art_t * 0.35 + k * 0.13, 1.0)))
		_draw_pi_character(Vector2(0, sin(_art_t * 1.5) * u * 0.008), u * 0.09, 0.0, cp)
	_cam_target_zoom = 1.0 + 0.05 * e
