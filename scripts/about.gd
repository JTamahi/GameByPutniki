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
	v.add_theme_constant_override("separation", 18)
	cc.add_child(v)
	v.add_child(UI.title("ОБ ИГРЕ", 44))

	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	v.add_child(card)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	box.add_child(head)
	var glyph = Control.new()
	glyph.set_script(load("res://scripts/pi_icon.gd"))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(glyph)
	var tv = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 4)
	head.add_child(tv)
	tv.add_child(UI.label("ПРЕДЕЛ", 34, UI.CYAN))
	tv.add_child(UI.label("Континуум", 20, UI.MAGENTA))
	var tag = UI.label("Герой π идёт по тетрадному листу к Пределу. Он не злой, он просто застрял.", 16, UI.DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(tag)
	var ver = _chip("v%s" % Game.VERSION, UI.AMBER)
	ver.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tv.add_child(ver)

	box.add_child(HSeparator.new())
	_head(box, "АВТОРЫ")
	var arow = HBoxContainer.new()
	arow.add_theme_constant_override("separation", 12)
	box.add_child(arow)
	for a in Game.AUTHORS:
		arow.add_child(_chip(a, UI.CYAN))

	box.add_child(HSeparator.new())
	_head(box, "О ПРОЕКТЕ")
	_row(box, "Дисциплина", "Разработка мобильных приложений")
	_row(box, "Технологии", "Godot 4.8 · GDScript")
	_row(box, "Платформа", "Android")

	var back = UI.button("НАЗАД", _go_back)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)

	card.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.35)

func _head(parent: Control, text: String):
	parent.add_child(UI.label(text, 15, UI.CYAN))

func _row(parent: Control, k: String, val: String):
	var h = HBoxContainer.new()
	var a = UI.label(k, 18, UI.DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b = UI.label(val, 18, UI.TEXT)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(a)
	h.add_child(b)
	parent.add_child(h)

func _chip(text: String, col: Color) -> PanelContainer:
	var c = PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI._sb(Color(1, 0.97, 0.88, 0.95), UI.ca(col, 0.7), 2, 20))
	c.add_child(UI.label(text, 18, col))
	return c

func _go_back():
	if on_back.is_valid():
		on_back.call()
	else:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
