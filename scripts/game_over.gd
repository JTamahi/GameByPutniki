extends Control

const GLYPHS := ["π", "Σ", "Δ", "∞", "λ", "θ", "μ", "ω"]
const CHAPTERS := ["I. Кромка", "II. Окрестность", "III. Предел"]
const BOSSES := ["Контрольная клетка", "Золотое сечение", "Предел"]

var stamp: Control
var card: Control
var sub: Label
var badge: Control
var score_lbl: Label
var credits_lbl: Label
var cells: Array = []
var late: Array = []
var score := 0
var earned := 0
var won := false

func _ready():
	get_window().content_scale_factor = 1.0
	theme = UI.theme
	UI.add_bg(self)
	var r: Dictionary = Game.last_run
	var st: Dictionary = r.get("stats", {})
	won = r.get("won", false)
	score = int(r.get("score", 0))
	earned = int(r.get("earned", 0))
	var is_final: bool = r.get("final", false)
	var scene_path: String = r.get("scene", "res://scenes/Game.tscn")
	var accent: Color = UI.GREEN if won else UI.RED
	var title_text := "ПРЕДЕЛ ДОСТИГНУТ" if is_final else ("УРОВЕНЬ ПРОЙДЕН" if won else "ГЕРОЙ СТЁРТ")
	var sub_text := "Бесконечный режим"
	if scene_path.contains("Level"):
		var n := clampi(int(scene_path.get_file().replace("Level", "").replace(".tscn", "")) - 1, 0, 2)
		sub_text = "Глава " + CHAPTERS[n]
		if won:
			sub_text += "  ·  босс побеждён: " + BOSSES[n]

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)

	stamp = _make_stamp(title_text, accent)
	stamp.modulate.a = 0.0
	v.add_child(stamp)
	sub = UI.label(sub_text, 18, UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate.a = 0.0
	v.add_child(sub)

	card = PanelContainer.new()
	card.custom_minimum_size = Vector2(580, 0)
	card.modulate.a = 0.0
	v.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var top := HBoxContainer.new()
	box.add_child(top)
	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_theme_constant_override("separation", 0)
	top.add_child(sv)
	sv.add_child(UI.label("СЧЁТ", 14, UI.DIM))
	score_lbl = UI.label("0", 56, UI.CYAN)
	sv.add_child(score_lbl)
	if r.get("new_high", false):
		badge = _chip("НОВЫЙ РЕКОРД", UI.MAGENTA)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.modulate.a = 0.0
		top.add_child(badge)

	box.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	var t := int(st.get("time", 0.0))
	_cell(grid, "ВОЛНА", str(int(r.get("wave", 0))))
	_cell(grid, "ВРЕМЯ", "%02d:%02d" % [t / 60, t % 60])
	_cell(grid, "УБИТО", str(int(st.get("kills", 0))))
	_cell(grid, "УРОН НАНЕСЁН", str(int(st.get("dealt", 0.0))))
	_cell(grid, "УРОН ПОЛУЧЕН", str(int(st.get("taken", 0.0))))
	credits_lbl = _cell(grid, "СИМВОЛЫ", "+0", UI.AMBER)
	box.add_child(HSeparator.new())
	var rec := UI.label("Рекорд: %d  ·  Лучшая волна: %d" % [Game.high_score, Game.best_wave], 16, UI.DIM)
	rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rec)

	var next_scene: String = r.get("next_scene", "")
	var main_btn: Button
	if next_scene != "":
		main_btn = UI.primary_button("ПРОДОЛЖИТЬ", func(): UI.ink_to_scene(next_scene))
	else:
		main_btn = UI.primary_button("ЕЩЁ РАЗ", func(): UI.ink_to_scene(scene_path))
	main_btn.modulate.a = 0.0
	v.add_child(main_btn)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 8)
	pair.modulate.a = 0.0
	v.add_child(pair)
	var b1 := UI.button("МАСТЕРСКАЯ", func(): UI.ink_to_scene("res://scenes/Workshop.tscn"))
	var b2 := UI.button("В МЕНЮ", func(): UI.ink_to_scene("res://scenes/MainMenu.tscn"))
	for b in [b1, b2]:
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(b)
	late = [main_btn, pair]
	_play()

func _make_stamp(text: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r, accent.g, accent.b, 0.06)
	sb.border_color = accent
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.add_child(UI.title(text, 40, accent))
	return p

func _chip(text: String, col: Color) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI._sb(Color(1, 0.95, 0.97, 0.95), UI.ca(col, 0.7), 2, 20))
	c.add_child(UI.label(text, 17, col))
	return c

func _cell(parent: Control, key: String, val: String, col: Color = UI.TEXT) -> Label:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(UI.label(key, 13, UI.DIM))
	var l := UI.label(val, 24, col)
	c.add_child(l)
	c.modulate.a = 0.0
	parent.add_child(c)
	cells.append(c)
	return l

func _play() -> void:
	await get_tree().process_frame
	stamp.pivot_offset = stamp.size * 0.5
	card.pivot_offset = card.size * 0.5
	stamp.rotation = -0.05
	stamp.scale = Vector2(2.4, 2.4)
	card.scale = Vector2(0.95, 0.95)
	var t1 := create_tween().set_parallel(true)
	t1.tween_property(stamp, "modulate:a", 1.0, 0.1)
	t1.tween_property(stamp, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t1.finished
	Sfx.play("boom", 0.5)
	if won:
		Sfx.play("win", 0.6)
		_confetti()
	var t2 := create_tween().set_parallel(true)
	t2.tween_property(sub, "modulate:a", 1.0, 0.3)
	t2.tween_property(card, "modulate:a", 1.0, 0.3)
	t2.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if badge:
		t2.tween_property(badge, "modulate:a", 1.0, 0.3).set_delay(0.6)
	for i in cells.size():
		create_tween().tween_property(cells[i], "modulate:a", 1.0, 0.25).set_delay(0.35 + 0.08 * i)
	create_tween().tween_method(func(x: float): score_lbl.text = str(int(x)), 0.0, float(score), 0.9).set_delay(0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(x: float): credits_lbl.text = "+%d" % int(x), 0.0, float(earned), 0.9).set_delay(0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for n in late:
		create_tween().tween_property(n, "modulate:a", 1.0, 0.3).set_delay(1.0)
	if badge:
		await get_tree().create_timer(0.9).timeout
		badge.pivot_offset = badge.size * 0.5
		var p := create_tween().set_loops()
		p.tween_property(badge, "scale", Vector2(1.08, 1.08), 0.5)
		p.tween_property(badge, "scale", Vector2.ONE, 0.5)

func _confetti() -> void:
	var sz := get_viewport_rect().size
	var cols := [UI.CYAN, UI.MAGENTA, UI.AMBER, UI.GREEN, UI.VIOLET]
	for i in 28:
		var l := UI.label(GLYPHS.pick_random(), randi_range(22, 44), cols.pick_random())
		l.modulate.a = 0.0
		l.position = Vector2(randf() * sz.x, -60.0)
		l.rotation = randf() * TAU
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		move_child(l, 2)
		var d := randf_range(1.6, 2.8)
		var delay := randf() * 0.9
		var tw := create_tween().set_parallel(true)
		tw.tween_property(l, "modulate:a", 0.8, 0.2).set_delay(delay)
		tw.tween_property(l, "position:y", sz.y + 60.0, d).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(l, "rotation", l.rotation + randf_range(-4.0, 4.0), d).set_delay(delay)
		tw.finished.connect(l.queue_free)
