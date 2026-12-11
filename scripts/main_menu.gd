extends Control

var settings_panel: Control
var quit_panel: Control
var modes_panel: Control

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme
	UI.add_bg(self)
	if Game.splash_shown:
		_build_menu()
	else:
		Game.splash_shown = true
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
	v.add_child(UI.button("ИГРАТЬ", func(): _show_modes()))
	v.add_child(UI.button("МАСТЕРСКАЯ ФОРМУЛ", func(): get_tree().change_scene_to_file("res://scenes/Workshop.tscn")))
	v.add_child(UI.button("НАСТРОЙКИ", func(): _show_settings()))
	v.add_child(UI.button("ОБ ИГРЕ", func(): get_tree().change_scene_to_file("res://scenes/About.tscn")))
	v.add_child(UI.button("ВЫХОД", func(): _confirm_quit()))

func _show_modes():
	if modes_panel:
		modes_panel.visible = true
		return
	modes_panel = Control.new()
	modes_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modes_panel)

	var bg = ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modes_panel.add_child(bg)

	var art = Control.new()
	art.set_script(load("res://scripts/menu_bg.gd"))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modes_panel.add_child(art)

	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modes_panel.add_child(cc)

	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)

	v.add_child(UI.title("РЕЖИМ ИГРЫ", 40))
	v.add_child(UI.button("СЮЖЕТНЫЙ РЕЖИМ", func(): _show_story_levels()))
	v.add_child(UI.button("БЕСКОНЕЧНЫЙ РЕЖИМ", func():
		get_tree().change_scene_to_file("res://scenes/Game.tscn")))
	v.add_child(UI.button("НАЗАД", func(): modes_panel.visible = false))
	
func _show_story_levels():
	# Закрываем панель режимов, чтобы не плодить окна
	modes_panel.visible = false

	var panel = Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)

	var bg = ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bg)

	var art = Control.new()
	art.set_script(load("res://scripts/menu_bg.gd"))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(art)

	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(cc)

	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)

	v.add_child(UI.title("СЮЖЕТНЫЙ РЕЖИМ", 40))
	v.add_child(UI.button("УРОВЕНЬ 1", func(): _start_story_level(1)))
	v.add_child(UI.button("УРОВЕНЬ 2", func(): _start_story_level(2)))
	v.add_child(UI.button("УРОВЕНЬ 3", func(): _start_story_level(3)))
	v.add_child(UI.button("НАЗАД", func(): panel.queue_free(); _show_modes()))

func _start_story_level(level: int):
	var key: String = ""
	if level == 1:
		key = "prologue"
	elif level == 2:
		key = "after_level1"
	elif level == 3:
		key = "after_level2"
	else:
		return
	Game.pending_cutscene = {
		"story_key": key,
		"next_scene": "res://scenes/Level%d.tscn" % level
	}
	get_tree().change_scene_to_file("res://scenes/Cutscene.tscn")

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
	UI.build_settings(v)
	v.add_child(UI.button("НАЗАД", func(): settings_panel.visible = false))
	
func _confirm_quit():
	if quit_panel:
		quit_panel.visible = true
		return
	quit_panel = Control.new()
	quit_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(quit_panel)
	var dim = ColorRect.new()
	dim.color = Color(0.97, 0.96, 0.94, 0.85)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quit_panel.add_child(dim)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quit_panel.add_child(cc)
	var card = PanelContainer.new()
	cc.add_child(card)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	v.add_child(UI.title("ВЫЙТИ ИЗ ИГРЫ?", 34))
	var sub = UI.label("Вы уверены?", 20, UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var yes = UI.button("Да", func(): get_tree().quit())
	yes.custom_minimum_size = Vector2(200, 54)
	row.add_child(yes)
	var no = UI.button("Отмена", func(): quit_panel.visible = false)
	no.custom_minimum_size = Vector2(200, 54)
	row.add_child(no)
