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
	t.set_stylebox("normal", "Button", _sb(Color(1, 1, 1, 0.9), ca(CYAN, 0.6)))
	t.set_stylebox("hover", "Button", _sb(Color(0.9, 0.93, 1, 1), CYAN))
	t.set_stylebox("pressed", "Button", _sb(Color(0.8, 0.86, 1, 1), CYAN))
	t.set_stylebox("focus", "Button", _sb(Color(0, 0, 0, 0), CYAN))
	t.set_stylebox("disabled", "Button", _sb(Color(0.9, 0.9, 0.9, 0.7), ca(DIM, 0.3)))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", CYAN)
	t.set_color("font_pressed_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("background", "ProgressBar", _sb(Color(0.85, 0.87, 0.9, 1), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("fill", "ProgressBar", _sb(CYAN, CYAN, 0, 6))
	t.set_stylebox("panel", "PanelContainer", _sb(Color(1, 1, 1, 0.95), ca(CYAN, 0.4)))
	t.set_color("font_color", "OptionButton", TEXT)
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
