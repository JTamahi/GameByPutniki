extends Control

var on_back := Callable()
var idx := 0
var busy := false
var view
var type_lbl: Label
var name_lbl: Label
var desc_lbl: Label
var tip_lbl: Label
var dots_row: HBoxContainer
var text_box: VBoxContainer
var bars: Array = []
var vals: Array = []

var entries: Array = [
	{"type": "ГЕРОЙ", "name": "π, наш герой", "sides": 3, "color": "1A3A9A", "size": 100, "hero": true, "hp": "100", "spd": "260", "dmg": "10",
	 "desc": "Герой игры. Сам стреляет в ближайшего врага в радиусе 700 пикселей, вам остаётся только двигаться. Здесь показаны базовые значения: урон героя считается за один выстрел, а у врагов за касание. В сюжетном режиме улучшения Мастерской не действуют, в бесконечном они добавляются к этим цифрам.",
	 "tip": "Не стойте на месте: герой стреляет сам, а ваша задача не дать себя окружить."},
	{"type": "ВРАГ", "name": "Квадрат", "sides": 4, "color": "D9A400", "size": 56, "hp": "18", "spd": "110", "dmg": "8",
	 "desc": "Самый простой противник: молча бежит на героя и бьёт при касании. Опасен числом, а не силой.",
	 "tip": "Не стойте на месте: отходите по кругу и стреляйте в ближних."},
	{"type": "ВРАГ", "name": "Оранжевый треугольник", "sides": 3, "color": "E8590C", "size": 56, "hp": "15", "spd": "130", "dmg": "8",
	 "desc": "Чуть быстрее и хрупче квадрата. Идёт плотной толпой и быстро окружает героя.",
	 "tip": "Держитесь края толпы и не заходите в угол арены."},
	{"type": "ВРАГ", "name": "Розовый треугольник", "sides": 3, "color": "FFB6D5", "size": 38, "hp": "12", "spd": "300", "dmg": "6",
	 "desc": "Мелкий и очень быстрый. Появляется со 2-й волны, а ещё его выпускают пятиугольники.",
	 "tip": "Хорошо работают скорострельность и пробитие."},
	{"type": "ВРАГ", "name": "Пятиугольник", "sides": 5, "color": "7B3FBF", "size": 80, "hp": "70", "spd": "65", "dmg": "16",
	 "desc": "Медленный и прочный. Каждые 4–7 секунд выпускает розового треугольника, а когда его уничтожают, распадается на трёх. Встречается с 4-й волны.",
	 "tip": "Убивайте его подальше от героя: после смерти рядом окажутся три быстрых треугольника."},
	{"type": "ВРАГ", "name": "Шестиугольник", "sides": 6, "color": "D62828", "size": 80, "hp": "70", "spd": "65", "dmg": "12",
	 "desc": "Стрелок. Держится на расстоянии 200–350 пикселей и раз в 2,2 секунды стреляет в героя, перед выстрелом мигает. Встречается с 6-й волны.",
	 "tip": "Сближайтесь, пока он мигает, и добивайте."},
	{"type": "БОСС", "name": "Треугольник", "sides": 3, "color": "E8590C", "size": 110, "hp": "1000", "spd": "110", "dmg": "24",
	 "desc": "Босс бесконечного режима. Останавливается, показывает красную линию и делает рывок по ней. Когда здоровья остаётся меньше половины, рывков становится два подряд.",
	 "tip": "Уходите в сторону от линии сразу после её появления."},
	{"type": "БОСС", "name": "Контрольная клетка", "sides": 4, "color": "D9A400", "size": 110, "hp": "1300", "spd": "90", "dmg": "24",
	 "desc": "Ставит на арене красные клетки. Через секунду клетка вспыхивает и бьёт тех, кто внутри, а иначе становится стеной, которую можно разбить выстрелами. После смерти распадается на четыре квадрата. Босс 1-й главы.",
	 "tip": "Не стойте в клетке, пока она мигает красным."},
	{"type": "БОСС", "name": "Пятиугольник", "sides": 5, "color": "7B3FBF", "size": 120, "hp": "1500", "spd": "60", "dmg": "24",
	 "desc": "Медленный босс-рой. Каждые 5 секунд (3,5 ниже половины здоровья) выпускает до пяти треугольников, всего не больше десяти. После смерти распадается на пять пятиугольников.",
	 "tip": "Расчищайте помощников, пока их не набралось десять."},
	{"type": "БОСС", "name": "Золотое сечение", "sides": 6, "color": "D62828", "size": 120, "hp": "1500", "spd": "50", "dmg": "20",
	 "desc": "Стрелок-босс. Держит дистанцию и стреляет веером из шести пуль, одна из которых летит точно в героя. Чем меньше у него здоровья, тем чаще залпы. После смерти распадается на шесть шестиугольников. Босс 2-й главы.",
	 "tip": "Отходите вбок: прицельная пуля одна, остальные расходятся."},
	{"type": "БОСС", "name": "Предел", "sides": 3, "color": "E8590C", "size": 120, "morph": true, "hp": "2700", "spd": "100", "dmg": "30",
	 "desc": "Финальный босс. Проходит пять форм: треугольник, квадрат, пятиугольник, шестиугольник и спираль, и применяет приёмы каждой. Время от времени исчезает и телепортируется, а в последней форме число граней растёт по мере потери здоровья. Босс 3-й главы.",
	 "tip": "Место телепорта подсвечено кольцом: не стойте рядом."},
]

func _ready():
	theme = UI.theme
	UI.add_bg(self)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	v.add_child(UI.title("СПРАВОЧНИК", 40))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(body)

	body.add_child(_arrow("‹", -1))

	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 10)
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(mid)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(400, 320)
	stage.clip_contents = true
	mid.add_child(stage)
	view = Control.new()
	view.set_script(load("res://scripts/bestiary_shape.gd"))
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dots_row = HBoxContainer.new()
	dots_row.add_theme_constant_override("separation", 4)
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(dots_row)

	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(card)
	
	body.add_child(_arrow("›", 1))
	
	text_box = VBoxContainer.new()
	text_box.add_theme_constant_override("separation", 8)
	text_box.custom_minimum_size = Vector2(400, 0)
	card.add_child(text_box)
	type_lbl = UI.label("", 15)
	text_box.add_child(type_lbl)
	name_lbl = UI.title("", 28, UI.TEXT)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(name_lbl)
	text_box.add_child(HSeparator.new())
	desc_lbl = UI.label("", 16, UI.DIM)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(400, 170)
	text_box.add_child(desc_lbl)
	_stat_row("ЗДОРОВЬЕ", UI.GREEN)
	_stat_row("СКОРОСТЬ", UI.CYAN)
	_stat_row("УРОН", UI.RED)
	tip_lbl = UI.label("", 15, UI.AMBER)
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.custom_minimum_size = Vector2(400, 60)
	text_box.add_child(tip_lbl)

	var back := UI.button("НАЗАД", _go_back)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)

	_apply()
	view.slide = 1.0
	view.alpha = 0.0
	text_box.modulate.a = 0.0
	_enter()

func _stat_row(title: String, col: Color) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := UI.label(title, 14, UI.DIM)
	l.custom_minimum_size = Vector2(90, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 1.0
	b.step = 0.001
	b.show_percentage = false
	b.custom_minimum_size = Vector2(150, 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("background", UI._bar(Color(0.85, 0.87, 0.9)))
	b.add_theme_stylebox_override("fill", UI._bar(col))
	h.add_child(b)
	var vl := UI.label("", 17, col.darkened(0.25))
	vl.custom_minimum_size = Vector2(52, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(vl)
	text_box.add_child(h)
	bars.append(b)
	vals.append(vl)

func _arrow(txt: String, dir: int) -> Button:
	var b := UI.button(txt, _go.bind(dir))
	b.custom_minimum_size = Vector2(76, 130)
	b.add_theme_font_size_override("font_size", 56)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

func _apply():
	var e: Dictionary = entries[idx]
	var col := Color(e.color)
	var accent := col.darkened(0.3)
	view.sides = e.sides
	view.col = col
	view.rad = e.size
	view.morph = e.get("morph", false)
	view.hero = e.get("hero", false)
	type_lbl.text = e.type
	var tc: Color = UI.DIM
	if e.type == "БОСС":
		tc = UI.RED
	elif e.type == "ГЕРОЙ":
		tc = UI.CYAN
	type_lbl.add_theme_color_override("font_color", tc)
	name_lbl.text = e.name
	desc_lbl.text = e.desc
	tip_lbl.text = "Совет: " + e.tip
	var targets := [sqrt(float(e.hp) / 2700.0), float(e.spd) / 300.0, float(e.dmg) / 30.0]
	var texts := [e.hp, e.spd, e.dmg]
	for i in 3:
		vals[i].text = texts[i]
		bars[i].value = 0.0
		create_tween().tween_property(bars[i], "value", clampf(targets[i], 0.04, 1.0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.08 * i)
	for c in dots_row.get_children():
		dots_row.remove_child(c)
		c.queue_free()
	for i in entries.size():
		var d := ColorRect.new()
		d.custom_minimum_size = Vector2(14, 5)
		d.color = accent if i == idx else Color(0.82, 0.85, 0.9)
		dots_row.add_child(d)

func _chip(text: String, col: Color) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI._sb(Color(1, 0.97, 0.88, 0.95), UI.ca(col, 0.7), 2, 20))
	c.add_child(UI.label(text, 17, col))
	return c

func _enter():
	var t := create_tween().set_parallel(true)
	t.tween_property(view, "slide", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(view, "alpha", 1.0, 0.2)
	t.tween_property(text_box, "modulate:a", 1.0, 0.25)
	await t.finished
	busy = false

func _go(dir: int):
	if busy:
		return
	busy = true
	Sfx.play("click", 0.5)
	var t1 := create_tween().set_parallel(true)
	t1.tween_property(view, "slide", -float(dir), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t1.tween_property(view, "alpha", 0.0, 0.16)
	t1.tween_property(text_box, "modulate:a", 0.0, 0.14)
	await t1.finished
	if not is_inside_tree():
		return
	idx = posmod(idx + dir, entries.size())
	_apply()
	view.slide = float(dir)
	_enter()

func _input(ev):
	if not is_visible_in_tree():
		return
	if ev.is_action_pressed("ui_left"):
		_go(-1)
	elif ev.is_action_pressed("ui_right"):
		_go(1)

func _go_back():
	if on_back.is_valid():
		on_back.call()
