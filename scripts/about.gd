extends Control

var on_back := Callable()

func _ready():
	theme = UI.theme
	UI.add_bg(self)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	v.add_child(UI.title("ОБ ИГРЕ", 48))
	v.add_child(UI.label("ПРЕДЕЛ: Континуум", 26, UI.CYAN))
	v.add_child(UI.label("Версия %s" % Game.VERSION, 18, UI.DIM))
	v.add_child(UI.label("Авторы:", 22, UI.AMBER))
	for a in Game.AUTHORS:
		v.add_child(UI.label("• %s" % a, 20))
	v.add_child(UI.label("Дисциплина: Разработка мобильных приложений", 18, UI.DIM))
	v.add_child(UI.label("Технологии: Godot 4.8, GDScript", 18, UI.DIM))
	v.add_child(UI.label("Платформа: Android", 18, UI.DIM))
	v.add_child(UI.button("НАЗАД", _go_back))

func _go_back():
	if on_back.is_valid():
		on_back.call()
	else:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
