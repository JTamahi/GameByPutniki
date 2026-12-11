extends Control

func _ready():
	theme = UI.theme
	UI.add_bg(self)
	var r = Game.last_run
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	var won = r.get("won", false)
	v.add_child(UI.title("УРОВЕНЬ ПРОЙДЕН" if won else "ГЕРОЙ СТЁРТ", 44, UI.GREEN if won else UI.RED))
	v.add_child(UI.label("Счёт: %d" % int(r.get("score", 0)), 26))
	v.add_child(UI.label("Волна: %d" % int(r.get("wave", 0)), 22))
	v.add_child(UI.label("Символов заработано: %d" % int(r.get("earned", 0)), 22, UI.AMBER))
	if r.get("new_high", false):
		v.add_child(UI.label("НОВЫЙ РЕКОРД!", 24, UI.MAGENTA))
	v.add_child(UI.label("Рекорд: %d" % Game.high_score, 18, UI.DIM))
	var again = r.get("scene", "res://scenes/Game.tscn")
	v.add_child(UI.button("ЕЩЁ РАЗ", func(): get_tree().change_scene_to_file(again)))
	v.add_child(UI.button("МАСТЕРСКАЯ ФОРМУЛ", func(): get_tree().change_scene_to_file("res://scenes/Workshop.tscn")))
	v.add_child(UI.button("В МЕНЮ", func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")))
