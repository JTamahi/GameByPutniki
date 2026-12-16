extends Control

var cred_lbl: Label
var grid: GridContainer
var animated := false
var on_back := Callable()
var reset_btn: Button
var confirm_panel: Control

const ITEMS = [
	{"key": "damage", "name": "Урон", "desc": "+3 урона за уровень", "glyph": "Δ"},
	{"key": "firerate", "name": "Скорострельность", "desc": "-0.05с задержка за уровень", "glyph": "λ"},
	{"key": "hp", "name": "Устойчивость", "desc": "+20 HP за уровень", "glyph": "+"},
	{"key": "speed", "name": "Ускорение", "desc": "+18 к скорости за уровень", "glyph": "ω"},
	{"key": "magnet", "name": "Магнит", "desc": "+30 радиус сбора за уровень", "glyph": "μ"},
	{"key": "luck", "name": "Вероятность", "desc": "+15% символов за уровень", "glyph": "π"},
]

func _ready():
	theme = UI.theme
	UI.add_bg(self)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	cc.add_child(v)
	v.add_child(UI.title("МАСТЕРСКАЯ СИМВОЛОВ", 42))
	var sub = UI.label("Постоянные улучшения: действуют в каждом забеге", 17, UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var chip = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI._sb(Color(1, 0.97, 0.88, 0.95), UI.ca(UI.AMBER, 0.7), 2, 20))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cred_lbl = UI.label("", 24, UI.AMBER)
	chip.add_child(cred_lbl)
	v.add_child(chip)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	v.add_child(grid)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 12)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(brow)
	brow.add_child(UI.button("НАЗАД", _go_back))
	reset_btn = UI.button("СБРОСИТЬ ВСЁ", _ask_reset)
	brow.add_child(reset_btn)
	_refresh()
	animated = true

func _go_back():
	if on_back.is_valid():
		on_back.call()
	else:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _col(key: String) -> Color:
	match key:
		"damage": return UI.RED
		"firerate": return UI.AMBER
		"hp": return UI.GREEN
		"speed": return UI.CYAN
		"magnet": return UI.VIOLET
	return UI.MAGENTA

func _val(key: String, lvl: int) -> String:
	match key:
		"damage": return "%d" % (10 + 3 * lvl)
		"firerate": return "%.2f с" % maxf(0.12, 0.45 - 0.05 * lvl)
		"hp": return "%d HP" % (100 + 20 * lvl)
		"speed": return "%d" % (260 + 18 * lvl)
		"magnet": return "%d" % (140 + 30 * lvl)
	return "%d%%" % int(round((1.0 + 0.15 * lvl) * 100.0))

func _refresh():
	for c in grid.get_children(): c.queue_free()
	cred_lbl.text = "Символы: %d" % Game.credits
	reset_btn.disabled = Game.perm_refund() == 0
	var i = 0
	for it in ITEMS:
		var card = _card(it)
		grid.add_child(card)
		if not animated:
			card.modulate.a = 0.0
			var tw = create_tween()
			tw.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.07 * i)
		i += 1

func _card(it) -> Control:
	var lvl = int(Game.perm[it.key])
	var col: Color = _col(it.key)
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(290, 0)
	card.add_theme_stylebox_override("panel", UI._sb(Color(1, 1, 1, 0.97), UI.ca(col, 0.55), 2, 16))
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var g = UI.label(it.glyph, 44, col)
	g.custom_minimum_size = Vector2(46, 0)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(g)
	var tv = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	head.add_child(tv)
	tv.add_child(UI.label(it.name, 20, UI.TEXT))
	var d = UI.label(it.desc, 13, UI.DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(d)

	var pips = HBoxContainer.new()
	pips.add_theme_constant_override("separation", 5)
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 5:
		var p = ColorRect.new()
		p.custom_minimum_size = Vector2(38, 8)
		p.color = col if i < lvl else Color(0.82, 0.85, 0.9)
		pips.add_child(p)
	v.add_child(pips)

	var prev: Label
	if lvl >= 5:
		prev = UI.label("сейчас: " + _val(it.key, lvl), 18, UI.GREEN)
	else:
		prev = UI.label("%s → %s" % [_val(it.key, lvl), _val(it.key, lvl + 1)], 18, col)
	prev.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(prev)

	if lvl >= 5:
		var mx = UI.label("МАКСИМУМ", 18, UI.GREEN)
		mx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mx.custom_minimum_size = Vector2(0, 44)
		v.add_child(mx)
	else:
		var cost = Game.perm_cost(it.key)
		var k = it.key
		var b = UI.primary_button("Купить · %d" % cost, func(): _buy(k))
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 18)
		b.disabled = Game.credits < cost
		v.add_child(b)
	return card

func _buy(key: String):
	if Game.buy_perm(key): Sfx.play("level", 0.6)
	else: Sfx.play("hurt", 0.4)
	_refresh()

func _ask_reset():
	if is_instance_valid(confirm_panel):
		return
	confirm_panel = Control.new()
	confirm_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(confirm_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.97, 0.96, 0.94, 0.85)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_panel.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_panel.add_child(cc)
	var card := PanelContainer.new()
	cc.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 16)
	card.add_child(cv)
	cv.add_child(UI.title("СБРОСИТЬ МАСТЕРСКУЮ?", 32))
	var sub := UI.label("Все улучшения обнулятся.\nВернётся символов: %d" % Game.perm_refund(), 20, UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_child(row)
	var yes := UI.button("Сбросить", _do_reset)
	yes.custom_minimum_size = Vector2(200, 54)
	row.add_child(yes)
	var no := UI.button("Отмена", _close_confirm)
	no.custom_minimum_size = Vector2(200, 54)
	row.add_child(no)
	confirm_panel.modulate.a = 0.0
	card.scale = Vector2(0.9, 0.9)
	await get_tree().process_frame
	if not is_instance_valid(confirm_panel):
		return
	card.pivot_offset = card.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(confirm_panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _close_confirm():
	if is_instance_valid(confirm_panel):
		confirm_panel.queue_free()
	confirm_panel = null

func _do_reset():
	Game.reset_perm()
	Sfx.play("level", 0.6)
	_close_confirm()
	animated = false
	_refresh()
	animated = true
