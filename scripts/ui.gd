extends Node

const BG = Color("f7f6f0")
const CYAN = Color("1a3a9a")
const MAGENTA = Color("c2185b")
const GREEN = Color("2e9e2e")
const AMBER = Color("d98a00")
const RED = Color("d32f2f")
const VIOLET = Color("5a3fd6")
const TEXT = Color("1a2438")
const DIM = Color("5a6480")

var theme: Theme

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = _build_theme()

func ca(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

func _sb(bg: Color, border: Color, w := 2, r := 10) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.content_margin_left = 16; s.content_margin_right = 16
	s.content_margin_top = 10; s.content_margin_bottom = 10
	return s

func _build_theme() -> Theme:
	var t = Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 20
	_btn_style(t)
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("background", "ProgressBar", _sb(Color(0.85, 0.87, 0.9, 1), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("fill", "ProgressBar", _sb(CYAN, CYAN, 0, 6))
	t.set_stylebox("panel", "PanelContainer", _sb(Color(1, 1, 1, 0.95), ca(CYAN, 0.4)))
	return t

func title(text: String, size := 54, color := CYAN) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func label(text: String, size := 20, color := TEXT) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func button(text: String, cb: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 54)
	b.pressed.connect(cb)
	b.pressed.connect(func(): Sfx.play("click"))
	return b

func add_bg(parent: Node):
	if parent is Control:
		parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)
	var stars = Control.new()
	stars.set_script(load("res://scripts/menu_bg.gd"))
	stars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(stars)

func _btn_style(t: Theme):
	t.set_stylebox("normal", "Button", _sb(Color(1, 1, 1, 0.9), ca(CYAN, 0.6)))
	t.set_stylebox("hover", "Button", _sb(Color(0.9, 0.93, 1, 1), CYAN))
	t.set_stylebox("pressed", "Button", _sb(Color(0.8, 0.86, 1, 1), CYAN))
	t.set_stylebox("hover_pressed", "Button", _sb(Color(0.8, 0.86, 1, 1), CYAN))
	t.set_stylebox("focus", "Button", _sb(Color(0, 0, 0, 0), CYAN))
	t.set_stylebox("disabled", "Button", _sb(Color(0.9, 0.9, 0.9, 0.7), ca(DIM, 0.3)))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", CYAN)
	t.set_color("font_pressed_color", "Button", CYAN)
	t.set_color("font_hover_pressed_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", DIM)

func _dot(color: Color) -> ImageTexture:
	var img = Image.create(26, 26, false, Image.FORMAT_RGBA8)
	for x in 26:
		for y in 26:
			if Vector2(x - 12.5, y - 12.5).length() <= 12.0:
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)

func _bar(c: Color) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(4)
	s.content_margin_top = 4; s.content_margin_bottom = 4
	return s

func slider(value: float, cb: Callable) -> HSlider:
	var s = HSlider.new()
	s.min_value = 0; s.max_value = 1; s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(340, 28)
	s.add_theme_stylebox_override("slider", _bar(Color(0.85, 0.87, 0.9)))
	s.add_theme_stylebox_override("grabber_area", _bar(CYAN))
	s.add_theme_stylebox_override("grabber_area_highlight", _bar(VIOLET))
	s.add_theme_icon_override("grabber", _dot(CYAN))
	s.add_theme_icon_override("grabber_highlight", _dot(VIOLET))
	s.value_changed.connect(cb)
	return s

func build_settings(v: Container):
	v.add_child(label("Музыка", 18, DIM))
	v.add_child(slider(Game.settings.music_vol, func(val):
		Game.settings.music_vol = val
		Sfx.apply_volumes()
		Game.save_game()))
	v.add_child(label("Звуки", 18, DIM))
	v.add_child(slider(Game.settings.sfx_vol, func(val):
		Game.settings.sfx_vol = val
		Game.save_game()))
	var sh = button("", func(): pass)
	sh.custom_minimum_size = Vector2(340, 54)
	sh.clip_text = true
	sh.text = "Тряска экрана: " + ("ВКЛ" if Game.settings.shake else "ВЫКЛ")
	sh.pressed.connect(_toggle_shake.bind(sh))
	v.add_child(sh)
	var df = button("", func(): pass)
	df.custom_minimum_size = Vector2(340, 54)
	df.clip_text = true
	df.text = "Сложность: " + DIFF_NAMES[int(Game.settings.difficulty)]
	df.pressed.connect(_cycle_diff.bind(df))
	v.add_child(df)
	v.add_child(label("Джойстик", 18, DIM))
	var jrow = HBoxContainer.new()
	jrow.add_theme_constant_override("separation", 4)
	jrow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(jrow)
	var jside = button("", func(): pass)
	jside.custom_minimum_size = Vector2(168, 54)
	jside.clip_text = true
	jside.text = _joy_side_text()
	jside.pressed.connect(_toggle_joy_side.bind(jside))
	jrow.add_child(jside)
	var jmode = button("", func(): pass)
	jmode.custom_minimum_size = Vector2(168, 54)
	jmode.clip_text = true
	jmode.text = _joy_mode_text()
	jmode.pressed.connect(_toggle_joy_mode.bind(jmode))
	jrow.add_child(jmode)
	v.add_child(label("Размер джойстика", 18, DIM))
	var jsz = slider(1.0, func(val):
		Game.settings.joy_size = val
		_joy_apply())
	jsz.min_value = 0.6
	jsz.max_value = 1.6
	jsz.step = 0.1
	jsz.value = float(Game.settings.joy_size)
	v.add_child(jsz)

const DIFF_NAMES = ["Лёгкая", "Нормальная", "Тяжёлая"]

func _toggle_shake(b: Button):
	Game.settings.shake = not Game.settings.shake
	b.text = "Тряска экрана: " + ("ВКЛ" if Game.settings.shake else "ВЫКЛ")
	Game.save_game()

func _cycle_diff(b: Button):
	Game.settings.difficulty = (int(Game.settings.difficulty) + 1) % 3
	b.text = "Сложность: " + DIFF_NAMES[int(Game.settings.difficulty)]
	Game.save_game()

func primary_button(text: String, cb: Callable) -> Button:
	var b = button(text, cb)
	b.custom_minimum_size = Vector2(280, 64)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("normal", _sb(CYAN, CYAN, 0, 12))
	b.add_theme_stylebox_override("hover", _sb(Color("2b4fc4"), Color("2b4fc4"), 0, 12))
	b.add_theme_stylebox_override("pressed", _sb(Color("14307f"), Color("14307f"), 0, 12))
	b.add_theme_stylebox_override("focus", _sb(Color(0, 0, 0, 0), CYAN, 2, 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	return b

func card(title_text: String, desc: String, accent: Color, cb: Callable, size := Vector2(340, 220)) -> Button:
	var b = Button.new()
	b.custom_minimum_size = size
	b.pressed.connect(cb)
	b.pressed.connect(func(): Sfx.play("click"))
	b.add_theme_stylebox_override("normal", _sb(Color(1, 1, 1, 0.95), ca(accent, 0.6), 2, 14))
	b.add_theme_stylebox_override("hover", _sb(Color(0.95, 0.97, 1, 1), accent, 3, 14))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.88, 0.92, 1, 1), accent, 3, 14))
	b.add_theme_stylebox_override("focus", _sb(Color(0, 0, 0, 0), accent, 0, 14))
	var strip = ColorRect.new()
	strip.color = accent
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(strip)
	strip.position = Vector2(22, 20)
	strip.size = Vector2(44, 5)
	var v = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22; v.offset_top = 34; v.offset_right = -22; v.offset_bottom = -16
	var t = label(title_text, 24, accent)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var d = label(desc, 16, DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	return b

func _joy_side_text() -> String:
	return "Слева" if Game.settings.joy_side == "left" else "Справа"

func _joy_mode_text() -> String:
	return "Плавающий" if Game.settings.joy_float else "Фиксир."

func _toggle_joy_side(b: Button):
	Game.settings.joy_side = "right" if Game.settings.joy_side == "left" else "left"
	b.text = _joy_side_text()
	_joy_apply()

func _toggle_joy_mode(b: Button):
	Game.settings.joy_float = not Game.settings.joy_float
	b.text = _joy_mode_text()
	_joy_apply()

func _joy_apply():
	get_tree().call_group("joystick", "apply_settings")
	Game.save_game()
