extends CanvasLayer

var game
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var wave_lbl: Label
var score_lbl: Label
var cred_lbl: Label
var time_lbl: Label
var level_lbl: Label
var banner_lbl: Label
var boss_box: VBoxContainer
var boss_name_lbl: Label
var boss_bar: ProgressBar
var level_panel: Control
var pause_panel: Control
var cards_root: HBoxContainer
var pause_menu: Control
var stats_box: VBoxContainer
var lvl_hint: Label
var UPG_COL := {"dmg": UI.RED, "rate": UI.AMBER, "multi": UI.VIOLET, "speed": UI.GREEN, "hp": UI.GREEN, "magnet": UI.CYAN, "pierce": UI.MAGENTA, "crit": UI.AMBER}
var UPG_GLYPH := {"dmg": "Δ", "rate": "λ", "multi": "Σ", "speed": "ω", "hp": "+", "magnet": "μ", "pierce": "θ", "crit": "π"}
var settings_menu: VBoxContainer
var pause_card: Control
var count_lbl: Label
var count_chip: Control
var bestiary_page

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()

func _build():
	var root = Control.new()
	root.theme = UI.theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top = HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16; top.offset_right = -90; top.offset_top = 12
	top.add_theme_constant_override("separation", 24)
	root.add_child(top)
	wave_lbl = UI.label("ВОЛНА 1", 22, UI.CYAN); top.add_child(wave_lbl)
	score_lbl = UI.label("СЧЁТ 0", 22); top.add_child(score_lbl)
	cred_lbl = UI.label("СИМВОЛЫ 0", 22, UI.AMBER); top.add_child(cred_lbl)
	time_lbl = UI.label("00:00", 22, UI.DIM); top.add_child(time_lbl)

	var pb = Button.new()
	pb.text = "II"
	pb.custom_minimum_size = Vector2(54, 54)
	pb.pressed.connect(func(): game.toggle_pause())
	UI.animate(pb)
	root.add_child(pb)
	pb.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pb.offset_left = -70; pb.offset_top = 12; pb.offset_right = -16

	boss_box = VBoxContainer.new()
	boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_box.offset_top = 56; boss_box.offset_left = -240; boss_box.offset_right = 240
	boss_box.add_theme_constant_override("separation", 4)
	boss_box.visible = false
	root.add_child(boss_box)
	boss_name_lbl = UI.label("", 22, UI.RED)
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_name_lbl)
	boss_bar = ProgressBar.new()
	boss_bar.custom_minimum_size = Vector2(480, 16)
	boss_bar.show_percentage = false
	boss_box.add_child(boss_bar)

	var bars = VBoxContainer.new()
	bars.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bars.offset_left = 16; bars.offset_top = -120; bars.offset_right = 360; bars.offset_bottom = -16
	bars.add_theme_constant_override("separation", 6)
	root.add_child(bars)
	level_lbl = UI.label("УРОВЕНЬ 1", 18, UI.GREEN); bars.add_child(level_lbl)
	hp_bar = ProgressBar.new(); hp_bar.custom_minimum_size = Vector2(320, 18); hp_bar.show_percentage = false; bars.add_child(hp_bar)
	xp_bar = ProgressBar.new(); xp_bar.custom_minimum_size = Vector2(320, 10); xp_bar.show_percentage = false; bars.add_child(xp_bar)

	var joy = preload("res://scenes/Joystick.tscn").instantiate()
	root.add_child(joy)
	
	banner_lbl = UI.label("", 40, UI.CYAN)
	banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(banner_lbl)
	banner_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner_lbl.offset_top = 120
	banner_lbl.modulate.a = 0
	count_chip = PanelContainer.new()
	count_chip.add_theme_stylebox_override("panel", UI._sb(Color(1, 1, 1, 0.96), UI.CYAN, 3, 40))
	count_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(count_chip)
	count_chip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	count_chip.offset_left = -40
	count_chip.offset_right = 40
	count_chip.offset_top = 150
	count_chip.offset_bottom = 230
	count_chip.modulate.a = 0.0
	count_lbl = UI.label("", 52, UI.MAGENTA)
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_chip.add_child(count_lbl)

	level_panel = _overlay(); level_panel.visible = false; root.add_child(level_panel)
	var lv = VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 18)
	lv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_panel.add_child(lv)
	lv.add_child(UI.title("УРОВЕНЬ ПОВЫШЕН", 40))
	var hint = UI.label("Выберите улучшение", 20, UI.DIM); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lv.add_child(hint)
	lvl_hint = hint
	cards_root = HBoxContainer.new()
	cards_root.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_root.add_theme_constant_override("separation", 16)
	lv.add_child(cards_root)

	pause_panel = _overlay(); pause_panel.visible = false; root.add_child(pause_panel)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(cc)
	var card = PanelContainer.new()
	pause_card = card
	card.add_theme_stylebox_override("panel", UI._sb(Color(1, 1, 1, 0.97), UI.ca(UI.CYAN, 0.5), 2, 18))
	cc.add_child(card)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	pause_menu = HBoxContainer.new()
	pause_menu.add_theme_constant_override("separation", 28)
	box.add_child(pause_menu)
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.custom_minimum_size = Vector2(250, 0)
	pause_menu.add_child(left)
	left.add_child(UI.title("ПАУЗА", 42))
	var psub = UI.label("Забег на паузе · сложность: " + UI.DIFF_NAMES[int(Game.settings.difficulty)], 16, UI.DIM)
	psub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(psub)
	left.add_child(UI.primary_button("Продолжить", func(): game.toggle_pause()))
	left.add_child(UI.button("Настройки", func(): UI.peel(func(): _pause_page(true), true)))
	left.add_child(UI.button("Справочник", func(): UI.peel(_open_bestiary, true)))
	left.add_child(UI.button("В меню", func(): game.quit_to_menu()))
	pause_menu.add_child(VSeparator.new())
	stats_box = VBoxContainer.new()
	stats_box.custom_minimum_size = Vector2(560, 0)
	stats_box.add_theme_constant_override("separation", 6)
	pause_menu.add_child(stats_box)

	settings_menu = VBoxContainer.new()
	settings_menu.add_theme_constant_override("separation", 14)
	settings_menu.visible = false
	box.add_child(settings_menu)
	settings_menu.add_child(UI.title("НАСТРОЙКИ", 36))
	UI.build_settings(settings_menu)
	settings_menu.add_child(UI.button("Назад", func(): UI.peel(func(): _pause_page(false), false)))

func _open_bestiary():
	if is_instance_valid(bestiary_page):
		return
	bestiary_page = load("res://scripts/bestiary.gd").new()
	bestiary_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bestiary_page.set("on_back", _close_bestiary)
	pause_panel.add_child(bestiary_page)

func _close_bestiary():
	UI.peel(_drop_bestiary, false)

func _drop_bestiary():
	if is_instance_valid(bestiary_page):
		bestiary_page.queue_free()
	bestiary_page = null

func _pause_page(settings: bool):
	pause_menu.visible = not settings
	settings_menu.visible = settings

func _overlay() -> Control:
	var c = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.color = Color(0.97, 0.96, 0.94, 0.88)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(bg)
	return c

func update_hud():
	if not game: return
	if game.mode == "level":
		wave_lbl.text = "УРОВЕНЬ %d · ВОЛНА %d/%d" % [game.stage, game.wave, game.BOSS_WAVE]
	else:
		wave_lbl.text = "ВОЛНА %d" % game.wave
	score_lbl.text = "СЧЁТ %d" % game.score
	cred_lbl.text = "СИМВОЛЫ %d" % game.run_credits
	var m = int(game.time) / 60; var s = int(game.time) % 60
	time_lbl.text = "%02d:%02d" % [m, s]
	level_lbl.text = "РАНГ %d" % game.level
	xp_bar.max_value = game.xp_next
	xp_bar.value = game.xp

func set_hp(hp, maxhp):
	hp_bar.max_value = maxhp
	hp_bar.value = hp
	var fill = hp_bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	var ratio = hp / maxhp
	fill.bg_color = UI.GREEN if ratio > 0.5 else (UI.AMBER if ratio > 0.25 else UI.RED)
	hp_bar.add_theme_stylebox_override("fill", fill)

func banner(text: String):
	banner_lbl.text = text
	banner_lbl.modulate.a = 1
	var tw = create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(banner_lbl, "modulate:a", 0.0, 0.6)

func show_level_up(choices: Array, level: int):
	for c in cards_root.get_children(): c.queue_free()
	lvl_hint.text = "Ранг %d · выберите улучшение" % level
	var i = 0
	for ch in choices:
		var card = _upgrade_card(ch)
		cards_root.add_child(card)
		card.modulate.a = 0.0
		card.pivot_offset = card.custom_minimum_size * 0.5
		card.scale = Vector2(0.92, 0.92)
		var tw = create_tween().set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)
		tw.tween_property(card, "scale", Vector2.ONE, 0.25).set_delay(0.08 * i)
		i += 1
	level_panel.visible = true

func _upgrade_card(ch: Dictionary) -> Button:
	var id = ch.id
	var accent: Color = UPG_COL.get(id, UI.CYAN)
	var b = Button.new()
	b.custom_minimum_size = Vector2(230, 280)
	b.add_theme_stylebox_override("normal", UI._sb(Color(1, 1, 1, 0.97), UI.ca(accent, 0.6), 2, 16))
	b.add_theme_stylebox_override("hover", UI._sb(Color(0.95, 0.97, 1, 1), accent, 3, 16))
	b.add_theme_stylebox_override("pressed", UI._sb(Color(0.88, 0.92, 1, 1), accent, 3, 16))
	b.add_theme_stylebox_override("focus", UI._sb(Color(0, 0, 0, 0), accent, 0, 16))
	b.pressed.connect(func():
		Sfx.play("click")
		game.apply_upgrade(id))
	var v = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14; v.offset_top = 12; v.offset_right = -14; v.offset_bottom = -12
	var items = [
		UI.label(UPG_GLYPH.get(id, "?"), 64, accent),
		UI.label(ch.name, 22, UI.TEXT),
		UI.label(ch.desc, 15, UI.DIM),
	]
	for l in items:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var sp = Control.new()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var prev = UI.label(_preview(id), 19, accent)
	prev.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(prev)
	var n = int(game.picked.get(id, 0))
	var own = UI.label("уже взято: ×%d" % n if n > 0 else " ", 14, UI.DIM)
	own.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(own)
	UI.animate(b)
	return b

func _preview(id: String) -> String:
	var s = game.stats
	match id:
		"dmg": return "%.1f → %.1f" % [float(s.damage), float(s.damage) * 1.25]
		"rate": return "%.1f → %.1f в сек." % [1.0 / float(s.fire_interval), 1.0 / maxf(0.1, float(s.fire_interval) * 0.88)]
		"multi": return "%d → %d снаряда" % [int(s.multishot), int(s.multishot) + 1]
		"speed": return "%d → %d" % [int(s.speed), int(float(s.speed) * 1.12)]
		"hp": return "%d → %d HP" % [int(s.hp), int(s.hp) + 25]
		"magnet": return "%d → %d" % [int(s.magnet), int(s.magnet) + 40]
		"pierce": return "%d → %d врагов" % [int(s.pierce), int(s.pierce) + 1]
		"crit": return "%d%% → %d%%" % [int(round(float(s.crit) * 100.0)), int(round(minf(0.6, float(s.crit) + 0.1) * 100.0))]
	return ""

func hide_level_up():
	level_panel.visible = false

func show_pause(v: bool):
	if is_instance_valid(bestiary_page):
		bestiary_page.queue_free()
		bestiary_page = null
	_pause_page(false)
	pause_panel.visible = v
	if v:
		_fill_pause_stats()
		_pause_in()

func _pause_in():
	pause_panel.modulate.a = 0.0
	pause_card.rotation = 0.0
	pause_card.scale = Vector2.ONE
	pause_card.modulate.a = 1.0
	await get_tree().process_frame
	pause_card.pivot_offset = pause_card.size * 0.5
	pause_card.rotation = -0.06
	pause_card.scale = Vector2(0.9, 0.9)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pause_panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(pause_card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pause_card, "rotation", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func(): UI.reset_buttons(pause_card))

func resume_anim():
	if is_instance_valid(bestiary_page):
		bestiary_page.queue_free()
		bestiary_page = null
	var t1 := create_tween().set_parallel(true)
	t1.tween_property(pause_card, "scale", Vector2(0.7, 0.7), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t1.tween_property(pause_card, "rotation", 0.18, 0.2)
	t1.tween_property(pause_panel, "modulate:a", 0.0, 0.25)
	await t1.finished
	pause_panel.visible = false
	count_chip.pivot_offset = Vector2(40, 40)
	for n in [3, 2, 1]:
		count_lbl.text = str(n)
		count_chip.scale = Vector2(1.4, 1.4)
		count_chip.modulate.a = 1.0
		Sfx.play("click", 0.4)
		var t2 := create_tween().set_parallel(true)
		t2.tween_property(count_chip, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.3).timeout
	var t3 := create_tween()
	t3.tween_property(count_chip, "modulate:a", 0.0, 0.12)
	await t3.finished

func show_boss(n: String, hp, maxhp):
	boss_name_lbl.text = n
	boss_bar.max_value = maxhp
	boss_bar.value = hp
	var fill = boss_bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	fill.bg_color = UI.RED
	boss_bar.add_theme_stylebox_override("fill", fill)
	boss_box.visible = true

func set_boss_hp(hp, maxhp):
	boss_bar.max_value = maxhp
	boss_bar.value = maxf(hp, 0.0)

func hide_boss():
	boss_box.visible = false

func _head(parent: Control, text: String):
	parent.add_child(UI.label(text, 15, UI.CYAN))
	parent.add_child(HSeparator.new())

func _row(parent: Control, k: String, v: String, vc: Color = UI.TEXT):
	var h = HBoxContainer.new()
	var a = UI.label(k, 17, UI.DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b = UI.label(v, 17, vc)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(a)
	h.add_child(b)
	parent.add_child(h)

func _fill_pause_stats():
	for c in stats_box.get_children(): c.queue_free()
	var g = game
	var s = g.stats
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 28)
	stats_box.add_child(top)
	var c1 = VBoxContainer.new()
	var c2 = VBoxContainer.new()
	for c in [c1, c2]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 4)
		top.add_child(c)
	_head(c1, "ХАРАКТЕРИСТИКИ")
	_row(c1, "Урон", "%.1f" % float(s.damage))
	_row(c1, "Скорострельность", "%.1f/с" % (1.0 / float(s.fire_interval)))
	_row(c1, "Снарядов за залп", str(int(s.multishot)))
	_row(c1, "Пробитие", str(int(s.pierce)))
	_row(c1, "Шанс крита", "%d%%" % int(round(float(s.crit) * 100.0)))
	_row(c1, "Скорость", str(int(s.speed)))
	_row(c1, "Макс. HP", str(int(s.hp)))
	_row(c1, "Радиус сбора", str(int(s.magnet)))
	_head(c2, "УЛУЧШЕНИЯ")
	var any = false
	for id in g.UPG_NAMES:
		var n = int(g.picked.get(id, 0))
		if n > 0:
			any = true
			_row(c2, g.UPG_NAMES[id], "× %d" % n, UI.GREEN)
	if not any: c2.add_child(UI.label("Пока ничего не выбрано", 16, UI.DIM))
	_head(stats_box, "СТАТИСТИКА ЗАБЕГА")
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_box.add_child(grid)
	var dps = g.dmg_dealt / maxf(g.time, 1.0)
	var items = [
		["Нанесено урона", str(int(g.dmg_dealt))], ["Получено урона", str(int(g.dmg_taken))],
		["Убито врагов", str(g.kills)], ["Выстрелов", str(g.shots)],
		["Критических", str(g.crit_hits)], ["Урон в секунду", "%.1f" % dps],
		["Символов", str(g.run_credits)], ["Время", "%02d:%02d" % [int(g.time) / 60, int(g.time) % 60]],
	]
	for it in items:
		var l = UI.label(it[0], 17, UI.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val = UI.label(it[1], 17, UI.TEXT)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(l)
		grid.add_child(val)
