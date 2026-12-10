extends Control

var cred_lbl: Label
var list: VBoxContainer
const ITEMS = [
	{"key":"damage", "name":"Урон", "desc":"+3 урона за уровень"},
	{"key":"firerate", "name":"Скорострельность", "desc":"-0.05с задержка за уровень"},
	{"key":"hp", "name":"Устойчивость", "desc":"+20 HP за уровень"},
	{"key":"speed", "name":"Ускорение", "desc":"+18 скорость за уровень"},
	{"key":"magnet", "name":"Магнит", "desc":"+30 радиус сбора за уровень"},
	{"key":"luck", "name":"Вероятность", "desc":"+15% кредитов за уровень"},
]

func _ready():
	theme = UI.theme
	UI.add_bg(self)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	cc.add_child(v)
	v.add_child(UI.title("МАСТЕРСКАЯ СИМВОЛОВ", 48))
	cred_lbl = UI.label("Символы: %d" % Game.credits, 22, UI.AMBER)
	v.add_child(cred_lbl)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	v.add_child(list)
	v.add_child(UI.button("НАЗАД", func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")))
	_refresh()

func _refresh():
	for c in list.get_children(): c.queue_free()
	cred_lbl.text = "Символы: %d" % Game.credits
	for it in ITEMS:
		var lvl = int(Game.perm[it.key])
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var info = UI.label("%s  [ур. %d/5]\n%s" % [it.name, lvl, it.desc], 16)
		info.custom_minimum_size = Vector2(360, 50)
		row.add_child(info)
		if lvl >= 5:
			row.add_child(UI.label("МАКС", 18, UI.GREEN))
		else:
			var cost = Game.perm_cost(it.key)
			var k = it.key
			var b = UI.button("Купить (%d)" % cost, func(): _buy(k))
			b.custom_minimum_size = Vector2(180, 48)
			b.disabled = Game.credits < cost
			row.add_child(b)

func _buy(key: String):
	if Game.buy_perm(key): Sfx.play("level", 0.6)
	else: Sfx.play("hurt", 0.4)
	_refresh()
