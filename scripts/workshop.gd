extends Control

var cred_lbl: Label
var grid: GridContainer
const ITEMS = [
	{"key":"damage", "name":"Урон", "desc":"+3 урона за уровень"},
	{"key":"firerate", "name":"Скорострельность", "desc":"-0.05с задержка за уровень"},
	{"key":"hp", "name":"Устойчивость", "desc":"+20 HP за уровень"},
	{"key":"speed", "name":"Ускорение", "desc":"+18 скорость за уровень"},
	{"key":"magnet", "name":"Магнит", "desc":"+30 радиус сбора за уровень"},
	{"key":"luck", "name":"Вероятность", "desc":"+15% символов за уровень"},
]

func _ready():
	theme = UI.theme
	UI.add_bg(self)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	v.add_child(UI.title("МАСТЕРСКАЯ СИМВОЛОВ", 48))
	cred_lbl = UI.label("", 26, UI.AMBER)
	cred_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cred_lbl)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	var back = UI.button("НАЗАД", func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	_refresh()

func _refresh():
	for c in grid.get_children(): c.queue_free()
	cred_lbl.text = "Символы: %d" % Game.credits
	for it in ITEMS:
		grid.add_child(_card(it))

func _card(it) -> Control:
	var lvl = int(Game.perm[it.key])
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(430, 0)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var info = VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UI.label(it.name, 22, UI.CYAN))
	info.add_child(UI.label(it.desc, 15, UI.DIM))
	var pips = HBoxContainer.new()
	pips.add_theme_constant_override("separation", 5)
	for i in 5:
		var p = ColorRect.new()
		p.custom_minimum_size = Vector2(26, 8)
		p.color = UI.CYAN if i < lvl else Color(0.82, 0.85, 0.9)
		pips.add_child(p)
	info.add_child(pips)

	if lvl >= 5:
		var mx = UI.label("МАКС", 20, UI.GREEN)
		mx.custom_minimum_size = Vector2(130, 0)
		mx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(mx)
	else:
		var cost = Game.perm_cost(it.key)
		var k = it.key
		var b = UI.button("Купить\n%d" % cost, func(): _buy(k))
		b.custom_minimum_size = Vector2(130, 64)
		b.disabled = Game.credits < cost
		row.add_child(b)
	return card

func _buy(key: String):
	if Game.buy_perm(key): Sfx.play("level", 0.6)
	else: Sfx.play("hurt", 0.4)
	_refresh()
