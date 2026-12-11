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
var pause_menu: VBoxContainer
var settings_menu: VBoxContainer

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
	joy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 24; joy.offset_top = -360; joy.offset_right = 244; joy.offset_bottom = -140

	banner_lbl = UI.label("", 40, UI.CYAN)
	banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(banner_lbl)
	banner_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner_lbl.offset_top = 120
	banner_lbl.modulate.a = 0

	level_panel = _overlay(); level_panel.visible = false; root.add_child(level_panel)
	var lv = VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 18)
	lv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_panel.add_child(lv)
	lv.add_child(UI.title("УРОВЕНЬ ПОВЫШЕН", 40))
	var hint = UI.label("Выберите улучшение", 20, UI.DIM); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lv.add_child(hint)
	cards_root = HBoxContainer.new()
	cards_root.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_root.add_theme_constant_override("separation", 16)
	lv.add_child(cards_root)

	pause_panel = _overlay(); pause_panel.visible = false; root.add_child(pause_panel)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(cc)
	var card = PanelContainer.new()
	cc.add_child(card)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	pause_menu = VBoxContainer.new()
	pause_menu.add_theme_constant_override("separation", 14)
	box.add_child(pause_menu)
	pause_menu.add_child(UI.title("ПАУЗА", 44))
	pause_menu.add_child(UI.button("Продолжить", func(): game.toggle_pause()))
	pause_menu.add_child(UI.button("Настройки", func(): _pause_page(true)))
	pause_menu.add_child(UI.button("В меню", func(): game.quit_to_menu()))

	settings_menu = VBoxContainer.new()
	settings_menu.add_theme_constant_override("separation", 14)
	settings_menu.visible = false
	box.add_child(settings_menu)
	settings_menu.add_child(UI.title("НАСТРОЙКИ", 36))
	UI.build_settings(settings_menu)
	settings_menu.add_child(UI.button("Назад", func(): _pause_page(false)))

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
	for ch in choices:
		var card = Button.new()
		card.custom_minimum_size = Vector2(220, 150)
		card.text = ch.name + "\n\n" + ch.desc
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var id = ch.id
		card.pressed.connect(func(): game.apply_upgrade(id))
		cards_root.add_child(card)
	level_panel.visible = true

func hide_level_up():
	level_panel.visible = false

func show_pause(v: bool):
	_pause_page(false)
	pause_panel.visible = v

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
