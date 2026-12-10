extends Control

var settings_panel: Control

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme
	UI.add_bg(self)
	_splash()

func _splash():
	var logo = UI.label("byPutniki", 34, UI.CYAN)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	logo.modulate.a = 0
	var tw = create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.6)
	tw.tween_interval(0.8)
	tw.tween_property(logo, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): logo.queue_free(); _build_menu())

func _build_menu():
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	v.add_child(UI.title("Предел", 64))
	var sub = UI.label("Континуум", 22, UI.MAGENTA)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var stats = UI.label("Рекорд: %d   Лучшая волна: %d   Символы: %d" % [Game.high_score, Game.best_wave, Game.credits], 18, UI.DIM)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stats)
	v.add_child(UI.button("ИГРАТЬ", func(): get_tree().change_scene_to_file("res://scenes/Game.tscn")))
	v.add_child(UI.button("МАСТЕРСКАЯ ФОРМУЛ", func(): get_tree().change_scene_to_file("res://scenes/Workshop.tscn")))
	v.add_child(UI.button("НАСТРОЙКИ", func(): _show_settings()))
	v.add_child(UI.button("ОБ ИГРЕ", func(): get_tree().change_scene_to_file("res://scenes/About.tscn")))
	v.add_child(UI.button("ВЫХОД", func(): get_tree().quit()))

func _show_settings():
	if settings_panel:
		settings_panel.visible = true
		return
	settings_panel = Control.new()
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(settings_panel)
	var bg = ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel.add_child(bg)
	var art = Control.new()
	art.set_script(load("res://scripts/menu_bg.gd"))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel.add_child(art)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel.add_child(cc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	cc.add_child(v)
	v.add_child(UI.title("НАСТРОЙКИ", 40))
	v.add_child(UI.label("Музыка", 18))
	var ms = HSlider.new()
	ms.min_value = 0; ms.max_value = 1; ms.step = 0.05
	ms.value = Game.settings.music_vol
	ms.custom_minimum_size = Vector2(300, 20)
	ms.value_changed.connect(func(val): Game.settings.music_vol = val; Sfx.apply_volumes(); Game.save_game())
	v.add_child(ms)
	v.add_child(UI.label("Звуки", 18))
	var ss = HSlider.new()
	ss.min_value = 0; ss.max_value = 1; ss.step = 0.05
	ss.value = Game.settings.sfx_vol
	ss.custom_minimum_size = Vector2(300, 20)
	ss.value_changed.connect(func(val): Game.settings.sfx_vol = val; Game.save_game())
	v.add_child(ss)
	var shake = CheckButton.new()
	shake.text = "Тряска экрана"
	shake.button_pressed = Game.settings.shake
	shake.toggled.connect(func(on): Game.settings.shake = on; Game.save_game())
	v.add_child(shake)
	v.add_child(UI.label("Сложность", 18))
	var diff = OptionButton.new()
	diff.add_item("Лёгкая", 0)
	diff.add_item("Нормальная", 1)
	diff.add_item("Тяжёлая", 2)
	diff.selected = int(Game.settings.difficulty)
	diff.item_selected.connect(func(i): Game.settings.difficulty = i; Game.save_game())
	v.add_child(diff)
	v.add_child(UI.button("НАЗАД", func(): settings_panel.visible = false))
