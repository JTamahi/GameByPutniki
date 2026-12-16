extends Control

var settings_panel: Control
var quit_panel: Control
var modes_panel: Control
var story_panel: Control
var quit_card: Control
var page

const EGGS := [
	"lim 1/n = 0\nа мы скоро увидимся",
	"π ещё вернётся",
	"e^(iπ) + 1 = 0\nдо встречи",
	"Предел недостижим.\nНо ты был близко.",
]

func _ready():
	get_window().content_scale_factor = 1.0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme
	UI.add_bg(self)
	Music.change("menu")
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
	v.add_child(UI.primary_button("ИГРАТЬ", func(): UI.flip(func(): return modes_panel, true, _show_modes)))
	v.add_child(UI.button("МАСТЕРСКАЯ ФОРМУЛ", func(): UI.flip(func(): return page, true, _open_page.bind("res://scenes/Workshop.tscn"))))
	v.add_child(UI.button("СПРАВОЧНИК", func(): UI.flip(func(): return page, true, _open_book)))
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 8)
	v.add_child(pair)
	var b_set = UI.button("НАСТРОЙКИ", func(): UI.flip(func(): return settings_panel, true, _show_settings))
	var b_about = UI.button("ОБ ИГРЕ", func(): UI.flip(func(): return page, true, _open_page.bind("res://scenes/About.tscn")))
	for b in [b_set, b_about]:
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		pair.add_child(b)
	v.add_child(UI.button("ВЫХОД", func(): _confirm_quit()))
	var ver = UI.label("v%s · byPutniki" % Game.VERSION, 14, UI.DIM)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ver)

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

	v.add_theme_constant_override("separation", 18)
	v.add_child(UI.title("РЕЖИМ ИГРЫ", 40))
	var hint = UI.label("Выберите, как играть", 18, UI.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	row.add_child(UI.card("СЮЖЕТНЫЙ РЕЖИМ", "Три главы с историей π и боссом в конце каждой. Пройдите их все, чтобы дойти до Предела.\n\nУлучшения Мастерской символов здесь не действуют.", UI.CYAN, func(): UI.crumple_flip(func(): return modes_panel, true, _open_story_under, _hide_modes), Vector2(370, 240)))
	row.add_child(UI.card("БЕСКОНЕЧНЫЙ РЕЖИМ", "Волны без конца, босс каждые 5 волн. Враги крепчают, нужно продержаться как можно дольше.\n\nРекорд: %d" % Game.high_score, UI.MAGENTA, func():
		UI.ink_to_scene("res://scenes/Game.tscn"), Vector2(370, 220)))
	v.add_child(UI.diff_picker())
	var back = UI.button("НАЗАД", func(): UI.flip(func(): return modes_panel, false, Callable(), _hide_modes))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	
func _open_book():
	page = load("res://scripts/bestiary.gd").new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.set("on_back", _close_page)
	add_child(page)

func _show_story_levels():
	modes_panel.visible = false

	var panel = Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	story_panel = panel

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
	v.add_theme_constant_override("separation", 16)
	cc.add_child(v)

	v.add_child(UI.title("СЮЖЕТНЫЙ РЕЖИМ", 40))
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)

	var chapters = [
		["I. Кромка", "Внешняя часть Листа. Впереди — Сгиб, где мир порвался.", UI.GREEN, "Контрольная клетка"],
		["II. Окрестность", "Область вокруг Предела. Здесь идол Геометрии — Золотое сечение.", UI.AMBER, "Золотое сечение"],
		["III. Предел", "Центр Окрестности. Сердце раскола. Он не злой — он застрял.", UI.MAGENTA, "Предел"],
	]
	for i in 3:
		var n = i + 1
		var ch = chapters[i]
		row.add_child(UI.card(ch[0], ch[1], ch[2], func(): _start_story_level(n), Vector2(340, 260), ch[3]))
		
	var back := UI.button("НАЗАД", func(): UI.crumple_flip(func(): return modes_panel, false, _show_modes_under, _drop_story))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)

func _hide_modes():
	modes_panel.visible = false

func _prep_story_back():
	modes_panel.visible = true

func _close_story(panel: Control):
	panel.visible = false
	modes_panel.visible = true

func _open_story_under():
	_show_story_levels()
	modes_panel.visible = true

func _show_modes_under():
	modes_panel.visible = true

func _drop_story():
	if is_instance_valid(story_panel):
		story_panel.visible = false
		story_panel.queue_free()
	story_panel = null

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
	UI.ink_to_scene("res://scenes/Cutscene.tscn")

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
	v.add_child(UI.button("НАЗАД", func(): UI.flip(func(): return settings_panel, false, Callable(), _hide_settings)))

func _hide_settings():
	settings_panel.visible = false

func _confirm_quit():
	if quit_panel:
		quit_panel.visible = true
		_pop_quit()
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
	quit_card = card
	cc.add_child(card)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	v.add_child(UI.title("ВЫЙТИ ИЗ ИГРЫ?", 34))
	var sub = UI.label("Лист будет смят и выброшен", 20, UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var yes = UI.button("Смять и выйти", _crumple_quit)
	yes.custom_minimum_size = Vector2(220, 54)
	row.add_child(yes)
	var no = UI.button("Остаться", func(): quit_panel.visible = false)
	no.custom_minimum_size = Vector2(220, 54)
	row.add_child(no)
	_pop_quit()

func _pop_quit():
	quit_panel.modulate.a = 0.0
	quit_card.scale = Vector2(0.85, 0.85)
	quit_card.rotation = -0.04
	await get_tree().process_frame
	quit_card.pivot_offset = quit_card.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(quit_panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(quit_card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(quit_card, "rotation", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _crumple_quit():
	quit_panel.visible = false
	UI.crumple_flip(func(): return self, true, _bg_under, _quit_later)

func _bg_under():
	var cl := CanvasLayer.new()
	cl.layer = -1
	get_tree().root.add_child(cl)
	var holder := Control.new()
	cl.add_child(holder)
	UI.add_bg(holder)
	var note := UI.label(EGGS.pick_random(), 38, UI.CYAN)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.modulate.a = 0.0
	holder.add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tw := note.create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(note, "modulate:a", 1.0, 0.3)

func _quit_later():
	visible = false
	await get_tree().create_timer(0.7).timeout
	get_tree().quit()

func _open_page(path: String):
	page = load(path).instantiate()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.set("on_back", _close_page)
	add_child(page)

func _close_page():
	UI.flip(func(): return page, false, Callable(), _free_page)

func _free_page():
	if is_instance_valid(page):
		page.queue_free()
	page = null
