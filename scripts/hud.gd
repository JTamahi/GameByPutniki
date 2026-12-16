extends CanvasLayer

var game
const HudBar := preload("res://scripts/hud_bar.gd")
var hp_bar
var xp_bar
var wave_lbl: Label
var score_lbl: Label
var cred_lbl: Label
var time_lbl: Label
var level_lbl: Label
var banner_lbl: Label
var boss_box: VBoxContainer
var boss_name_lbl: Label
var boss_bar
var level_panel: Control
var pause_panel: Control
var cards_root: HBoxContainer
var pause_menu: Control
var stats_box: VBoxContainer
var ui_root: Control
var _hp_seen := -1.0
var _lvl_seen := 0
var _next_seen := 5
var _xp_seen := 0
var _score_shown := 0.0
var _cred_seen := 0
var _wave_seen := 0
var _gain_acc := 0
var _gain_last := 0
var lvl_hint: Label
var UPG_COL := {"dmg": UI.RED, "rate": UI.AMBER, "multi": UI.VIOLET, "speed": UI.GREEN, "hp": UI.GREEN, "magnet": UI.CYAN, "pierce": UI.MAGENTA, "crit": UI.AMBER}
var UPG_GLYPH := {"dmg": "Δ", "rate": "λ", "multi": "Σ", "speed": "ω", "hp": "+", "magnet": "μ", "pierce": "θ", "crit": "π"}
var settings_menu: VBoxContainer
var pause_card: Control
var settings_panel: Control
var bestiary_page
var _bold: FontVariation
var _banner_node: Control
var _score_last := 0
var _pop_t := 0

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
	ui_root = root

	var tl := PanelContainer.new()
	var tsb := UI._sb(Color(1, 1, 1, 0.94), UI.ca(UI.CYAN, 0.55), 2, 3)
	tsb.shadow_color = Color(0.1, 0.15, 0.3, 0.14)
	tsb.shadow_size = 6
	tsb.shadow_offset = Vector2(0, 3)
	tsb.content_margin_left = 16
	tsb.content_margin_right = 18
	tsb.content_margin_top = 6
	tsb.content_margin_bottom = 8
	tl.add_theme_stylebox_override("panel", tsb)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl)
	tl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	tl.offset_left = 16
	tl.offset_top = 12
	var tv := HBoxContainer.new()
	tv.add_theme_constant_override("separation", 14)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(tv)
	wave_lbl = UI.label("ВОЛНА 1", 18, UI.VIOLET)
	wave_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	wave_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(wave_lbl)
	tv.add_child(_sep())
	score_lbl = _num("0", 34, UI.CYAN)
	score_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	score_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(score_lbl)
	tv.add_child(_sep())
	cred_lbl = _num("Σ 0", 22, UI.AMBER)
	cred_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cred_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(cred_lbl)
	tv.add_child(_sep())
	time_lbl = UI.label("00:00", 18, UI.DIM)
	time_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(time_lbl)

	var pb = Button.new()
	pb.text = "II"
	pb.custom_minimum_size = Vector2(54, 54)
	pb.pressed.connect(func(): game.toggle_pause())
	UI.animate(pb)
	root.add_child(pb)
	pb.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pb.offset_left = -70; pb.offset_top = 12; pb.offset_right = -16

	boss_box = VBoxContainer.new()
	boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_box.offset_top = 80; boss_box.offset_left = -240; boss_box.offset_right = 240
	boss_box.add_theme_constant_override("separation", 4)
	boss_box.visible = false
	root.add_child(boss_box)
	boss_name_lbl = UI.label("", 22, UI.RED)
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_name_lbl)
	boss_bar = HudBar.new()
	boss_bar.custom_minimum_size = Vector2(480, 24)
	boss_bar.fill_col = UI.RED
	boss_bar.ghost_on = true
	boss_box.add_child(boss_bar)

	var bars = VBoxContainer.new()
	bars.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bars.offset_left = -260; bars.offset_right = 260; bars.offset_top = -86; bars.offset_bottom = -16
	bars.add_theme_constant_override("separation", 10)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bars)

	hp_bar = HudBar.new()
	hp_bar.custom_minimum_size = Vector2(520, 30)
	hp_bar.ghost_on = true
	hp_bar.low_pulse = true
	hp_bar.seg = 10.0
	hp_bar.fill_col = UI.GREEN
	bars.add_child(hp_bar)

	var xrow := HBoxContainer.new()
	xrow.add_theme_constant_override("separation", 10)
	xrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(xrow)
	level_lbl = UI.label("РАНГ 1", 16, UI.VIOLET)
	xrow.add_child(_chip(level_lbl))
	xp_bar = HudBar.new()
	xp_bar.custom_minimum_size = Vector2(0, 18)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_bar.fill_col = UI.VIOLET
	xp_bar.jolt_on_rise = true
	xp_bar.jolt_on_drop = false
	xp_bar.rot_amp = 0.014
	xp_bar.off_amp = 0.0
	xp_bar.setup(5.0, 0.0)
	xrow.add_child(xp_bar)

	var joy = preload("res://scenes/Joystick.tscn").instantiate()
	root.add_child(joy)
	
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
	lvl_hint = hint
	cards_root = HBoxContainer.new()
	cards_root.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_root.add_theme_constant_override("separation", 16)
	lv.add_child(cards_root)

	pause_panel = _overlay(); pause_panel.visible = false; root.add_child(pause_panel)
	var cc = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(cc)
	var card = PanelContainer.new()
	pause_card = card
	card.add_theme_stylebox_override("panel", UI._sb(Color(1, 1, 1, 0.97), UI.ca(UI.CYAN, 0.5), 2, 18))
	cc.add_child(card)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	pause_menu = HBoxContainer.new()
	pause_menu.add_theme_constant_override("separation", 28)
	box.add_child(pause_menu)
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.custom_minimum_size = Vector2(250, 0)
	pause_menu.add_child(left)
	left.add_child(UI.title("ПАУЗА", 42))
	var psub = UI.label("Забег на паузе · сложность: " + UI.DIFF_NAMES[int(Game.settings.difficulty)], 16, UI.DIM)
	psub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(psub)
	left.add_child(UI.primary_button("Продолжить", func(): game.toggle_pause()))
	left.add_child(UI.button("Настройки", func(): UI.flip(func(): return settings_panel, true, func(): settings_panel.visible = true)))
	left.add_child(UI.button("Справочник", func(): UI.flip(func(): return bestiary_page, true, _make_bestiary)))
	left.add_child(UI.button("В меню", func(): game.quit_to_menu()))
	pause_menu.add_child(VSeparator.new())
	stats_box = VBoxContainer.new()
	stats_box.custom_minimum_size = Vector2(560, 0)
	stats_box.add_theme_constant_override("separation", 6)
	pause_menu.add_child(stats_box)

	settings_panel = Control.new()
	settings_panel.visible = false
	root.add_child(settings_panel)
	UI.add_bg(settings_panel)
	var scc := CenterContainer.new()
	scc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel.add_child(scc)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 16)
	scc.add_child(sv)
	sv.add_child(UI.title("НАСТРОЙКИ", 40))
	UI.build_settings(sv)
	sv.add_child(UI.button("Назад", func(): UI.flip(func(): return settings_panel, false, Callable(), func(): settings_panel.visible = false)))

func _make_bestiary():
	if is_instance_valid(bestiary_page):
		return
	bestiary_page = load("res://scripts/bestiary.gd").new()
	bestiary_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bestiary_page.set("on_back", _close_bestiary)
	pause_panel.add_child(bestiary_page)

func _close_bestiary():
	UI.flip(func(): return bestiary_page, false, Callable(), _drop_bestiary)

func _drop_bestiary():
	if is_instance_valid(bestiary_page):
		bestiary_page.queue_free()
	bestiary_page = null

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
	var g = game
	if g.mode == "level":
		wave_lbl.text = "УРОВЕНЬ %d · ВОЛНА %d/%d" % [g.stage, g.wave, g.BOSS_WAVE]
	else:
		wave_lbl.text = "ВОЛНА %d" % g.wave
	if g.wave != _wave_seen:
		if _wave_seen != 0: _pop(wave_lbl, 1.2)
		_wave_seen = g.wave
	_score_shown = lerpf(_score_shown, float(g.score), minf(1.0, get_process_delta_time() * 10.0))
	if absf(_score_shown - float(g.score)) < 1.0:
		_score_shown = float(g.score)
	score_lbl.text = str(int(round(_score_shown)))
	if g.score > _score_last:
		var now := Time.get_ticks_msec()
		if now - _pop_t > 140:
			_pop(score_lbl, 1.1)
			_pop_t = now
	_score_last = g.score
	if g.run_credits != _cred_seen:
		if g.run_credits > _cred_seen: _pop(cred_lbl, 1.3)
		_cred_seen = g.run_credits
	cred_lbl.text = "Σ %d" % g.run_credits
	time_lbl.text = "%02d:%02d" % [int(g.time) / 60, int(g.time) % 60]
	level_lbl.text = "РАНГ %d" % g.level
	_track_xp()

func set_hp(hp, maxhp):
	var ratio = hp / maxhp
	hp_bar.fill_col = UI.GREEN if ratio > 0.5 else (UI.AMBER if ratio > 0.25 else UI.RED)
	if _hp_seen < 0.0:
		hp_bar.setup(float(maxhp), float(hp))
	else:
		hp_bar.set_max(float(maxhp))
		hp_bar.set_to(float(hp))
	_hp_seen = hp

func _ul_p(v: float, ul: Control) -> void:
	ul.set_meta("p", v)
	ul.queue_redraw()

func banner(text: String) -> void:
	if is_instance_valid(_banner_node):
		_banner_node.queue_free()
	var low := text.to_lower()
	var col: Color = UI.CYAN
	var boss := text.contains("БОСС")
	if boss:
		col = UI.RED
	elif low.contains("пройден") or low.contains("достигнут"):
		col = UI.GREEN
	var strip := PanelContainer.new()
	var sb := UI._sb(Color(1, 1, 1, 0.94), UI.ca(col, 0.75), 2, 3)
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.shadow_color = Color(0.1, 0.15, 0.3, 0.16)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_top = 10
	sb.content_margin_bottom = 8
	strip.add_theme_stylebox_override("panel", sb)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.modulate.a = 0.0
	ui_root.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	strip.offset_top = 170
	_banner_node = strip
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(vb)
	var chars: Array = []
	for line in text.split("\n"):
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(row)
		for ch in line:
			var l := UI.label(ch, 40, col)
			l.modulate.a = 0.0
			row.add_child(l)
			chars.append(l)
	var ul := Control.new()
	ul.custom_minimum_size = Vector2(10, 10)
	ul.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ul.set_meta("p", 0.0)
	ul.draw.connect(func():
		var p: float = ul.get_meta("p")
		if p <= 0.0:
			return
		var wd := ul.size.x
		var pts := PackedVector2Array()
		var steps := 40
		for k in range(int(steps * p) + 1):
			var x := wd * float(k) / steps
			pts.append(Vector2(x, 5.0 + sin(x * 0.045) * 1.6))
		if pts.size() >= 2:
			ul.draw_polyline(pts, col, 3.0, true)
			ul.draw_circle(pts[0], 1.5, col)
			ul.draw_circle(pts[pts.size() - 1], 1.5, col))
	vb.add_child(ul)
	await get_tree().process_frame
	if not is_instance_valid(strip):
		return
	var wsum := 0.0
	for c in vb.get_child(0).get_children():
		wsum += c.size.x + 3.0
	ul.custom_minimum_size = Vector2(wsum, 10)
	var n := chars.size()
	var tw := strip.create_tween()
	tw.tween_property(strip, "modulate:a", 1.0, 0.2)
	tw.tween_interval(0.2 + 0.035 * n + 0.35 + 1.0)
	tw.tween_property(strip, "modulate:a", 0.0, 0.3)
	tw.tween_callback(strip.queue_free)
	var i := 0
	for l in chars:
		l.create_tween().tween_property(l, "modulate:a", 1.0, 0.12).set_delay(0.15 + 0.035 * i)
		i += 1
	ul.create_tween().tween_method(_ul_p.bind(ul), 0.0, 1.0, 0.35).set_delay(0.2 + 0.035 * n).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _bold_font() -> Font:
	if _bold:
		return _bold
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = 0.9
	_bold = f
	return f

func _num(text: String, size: int, col: Color, _shadow := Color.TRANSPARENT) -> Label:
	return UI.label(text, size, col)

func _sep() -> ColorRect:
	var r := ColorRect.new()
	r.color = UI.ca(UI.CYAN, 0.5)
	r.custom_minimum_size = Vector2(2, 22)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func show_level_up(choices: Array, level: int):
	for c in cards_root.get_children(): c.queue_free()
	lvl_hint.text = "Ранг %d · выберите улучшение" % level
	var i = 0
	for ch in choices:
		var card = _upgrade_card(ch)
		cards_root.add_child(card)
		card.modulate.a = 0.0
		card.pivot_offset = card.custom_minimum_size * 0.5
		card.scale = Vector2(0.92, 0.92)
		var tw = create_tween().set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)
		tw.tween_property(card, "scale", Vector2.ONE, 0.25).set_delay(0.08 * i)
		i += 1
	level_panel.visible = true

func _upgrade_card(ch: Dictionary) -> Button:
	var id = ch.id
	var accent: Color = UPG_COL.get(id, UI.CYAN)
	var b = Button.new()
	b.custom_minimum_size = Vector2(230, 280)
	b.add_theme_stylebox_override("normal", UI._sb(Color(1, 1, 1, 0.97), UI.ca(accent, 0.6), 2, 16))
	b.add_theme_stylebox_override("hover", UI._sb(Color(0.95, 0.97, 1, 1), accent, 3, 16))
	b.add_theme_stylebox_override("pressed", UI._sb(Color(0.88, 0.92, 1, 1), accent, 3, 16))
	b.add_theme_stylebox_override("focus", UI._sb(Color(0, 0, 0, 0), accent, 0, 16))
	b.pressed.connect(func():
		Sfx.play("click")
		game.apply_upgrade(id))
	var v = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14; v.offset_top = 12; v.offset_right = -14; v.offset_bottom = -12
	var items = [
		UI.label(UPG_GLYPH.get(id, "?"), 64, accent),
		UI.label(ch.name, 22, UI.TEXT),
		UI.label(ch.desc, 15, UI.DIM),
	]
	for l in items:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var sp = Control.new()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var prev = UI.label(_preview(id), 19, accent)
	prev.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(prev)
	var n = int(game.picked.get(id, 0))
	var own = UI.label("уже взято: ×%d" % n if n > 0 else " ", 14, UI.DIM)
	own.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(own)
	UI.animate(b)
	return b

func _preview(id: String) -> String:
	var s = game.stats
	match id:
		"dmg": return "%.1f → %.1f" % [float(s.damage), float(s.damage) * 1.25]
		"rate": return "%.1f → %.1f в сек." % [1.0 / float(s.fire_interval), 1.0 / maxf(0.1, float(s.fire_interval) * 0.88)]
		"multi": return "%d → %d снаряда" % [int(s.multishot), int(s.multishot) + 1]
		"speed": return "%d → %d" % [int(s.speed), int(float(s.speed) * 1.12)]
		"hp": return "%d → %d HP" % [int(s.hp), int(s.hp) + 25]
		"magnet": return "%d → %d" % [int(s.magnet), int(s.magnet) + 40]
		"pierce": return "%d → %d врагов" % [int(s.pierce), int(s.pierce) + 1]
		"crit": return "%d%% → %d%%" % [int(round(float(s.crit) * 100.0)), int(round(minf(0.6, float(s.crit) + 0.1) * 100.0))]
	return ""

func hide_level_up():
	level_panel.visible = false

func show_pause(v: bool):
	if is_instance_valid(bestiary_page):
		bestiary_page.queue_free()
		bestiary_page = null
	settings_panel.visible = false
	pause_panel.visible = v
	if v:
		_fill_pause_stats()
		_pause_in()

func _pause_in():
	pause_panel.modulate.a = 0.0
	pause_card.rotation = 0.0
	pause_card.scale = Vector2.ONE
	pause_card.modulate.a = 1.0
	await get_tree().process_frame
	pause_card.pivot_offset = pause_card.size * 0.5
	pause_card.rotation = -0.06
	pause_card.scale = Vector2(0.9, 0.9)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pause_panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(pause_card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pause_card, "rotation", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func resume_anim():
	if is_instance_valid(bestiary_page):
		bestiary_page.queue_free()
		bestiary_page = null
	var t1 := create_tween().set_parallel(true)
	t1.tween_property(pause_card, "scale", Vector2(0.7, 0.7), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t1.tween_property(pause_card, "rotation", 0.18, 0.2)
	t1.tween_property(pause_panel, "modulate:a", 0.0, 0.25)
	await t1.finished
	pause_panel.visible = false

func show_boss(n: String, hp, maxhp):
	boss_name_lbl.text = n
	boss_bar.setup(float(maxhp), float(hp))
	boss_box.visible = true

func set_boss_hp(hp, maxhp):
	boss_bar.set_max(float(maxhp))
	boss_bar.set_to(maxf(float(hp), 0.0))

func hide_boss():
	boss_box.visible = false

func _head(parent: Control, text: String):
	parent.add_child(UI.label(text, 15, UI.CYAN))
	parent.add_child(HSeparator.new())

func _row(parent: Control, k: String, v: String, vc: Color = UI.TEXT):
	var h = HBoxContainer.new()
	var a = UI.label(k, 17, UI.DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b = UI.label(v, 17, vc)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(a)
	h.add_child(b)
	parent.add_child(h)

func _fill_pause_stats():
	for c in stats_box.get_children(): c.queue_free()
	var g = game
	var s = g.stats
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 28)
	stats_box.add_child(top)
	var c1 = VBoxContainer.new()
	var c2 = VBoxContainer.new()
	for c in [c1, c2]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 4)
		top.add_child(c)
	_head(c1, "ХАРАКТЕРИСТИКИ")
	_row(c1, "Урон", "%.1f" % float(s.damage))
	_row(c1, "Скорострельность", "%.1f/с" % (1.0 / float(s.fire_interval)))
	_row(c1, "Снарядов за залп", str(int(s.multishot)))
	_row(c1, "Пробитие", str(int(s.pierce)))
	_row(c1, "Шанс крита", "%d%%" % int(round(float(s.crit) * 100.0)))
	_row(c1, "Скорость", str(int(s.speed)))
	_row(c1, "Макс. HP", str(int(s.hp)))
	_row(c1, "Радиус сбора", str(int(s.magnet)))
	_head(c2, "УЛУЧШЕНИЯ")
	var any = false
	for id in g.UPG_NAMES:
		var n = int(g.picked.get(id, 0))
		if n > 0:
			any = true
			_row(c2, g.UPG_NAMES[id], "× %d" % n, UI.GREEN)
	if not any: c2.add_child(UI.label("Пока ничего не выбрано", 16, UI.DIM))
	_head(stats_box, "СТАТИСТИКА ЗАБЕГА")
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_box.add_child(grid)
	var dps = g.dmg_dealt / maxf(g.time, 1.0)
	var items = [
		["Нанесено урона", str(int(g.dmg_dealt))], ["Получено урона", str(int(g.dmg_taken))],
		["Убито врагов", str(g.kills)], ["Выстрелов", str(g.shots)],
		["Критических", str(g.crit_hits)], ["Урон в секунду", "%.1f" % dps],
		["Символов", str(g.run_credits)], ["Время", "%02d:%02d" % [int(g.time) / 60, int(g.time) % 60]],
	]
	for it in items:
		var l = UI.label(it[0], 17, UI.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val = UI.label(it[1], 17, UI.TEXT)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(l)
		grid.add_child(val)

func _kill(t: Tween) -> void:
	if t and t.is_valid():
		t.kill()

func _pop(l: Control, s := 1.25) -> void:
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(s, s)
	create_tween().tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _track_xp() -> void:
	var g = game
	if _lvl_seen == 0:
		_lvl_seen = g.level
		_next_seen = g.xp_next
		_xp_seen = g.xp
		xp_bar.setup(float(g.xp_next), float(g.xp))
		return
	if g.level != _lvl_seen:
		_lvl_seen = g.level
		_next_seen = g.xp_next
		_xp_seen = g.xp
		xp_bar.level_up(float(g.xp_next), float(g.xp))
		_pop(level_lbl, 1.5)
		_float_text("РАНГ %d" % g.level, xp_bar.global_position + Vector2(xp_bar.size.x * 0.5 - 30.0, -34.0), UI.MAGENTA, 24)
		return
	if g.xp != _xp_seen:
		var gain: int = g.xp - _xp_seen
		_xp_seen = g.xp
		xp_bar.set_to(float(g.xp))
		if gain > 0:
			_gain_acc += gain
			var now := Time.get_ticks_msec()
			if now - _gain_last > 250:
				_float_text("+%d" % _gain_acc, xp_bar.global_position + Vector2(randf_range(20.0, maxf(30.0, xp_bar.size.x - 40.0)), -30.0), UI.VIOLET, 22)
				_gain_acc = 0
				_gain_last = now

func _float_text(text: String, pos: Vector2, col: Color, size := 18) -> void:
	var l := UI.label(text, size, col)
	l.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = pos
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 26.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.finished.connect(l.queue_free)

func _chip(content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UI._sb(Color(1, 1, 1, 0.94), UI.ca(UI.CYAN, 0.55), 2, 3)
	sb.shadow_color = Color(0.1, 0.15, 0.3, 0.16)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(content)
	return p
