extends Node

const BG = Color("0a0e27")
const CYAN = Color("00e5ff")
const MAGENTA = Color("ff2e97")
const GREEN = Color("7cff4f")
const AMBER = Color("ffb300")
const RED = Color("ff3b3b")
const VIOLET = Color("7b5cff")
const TEXT = Color("e8ecff")
const DIM = Color("8a93c8")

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
	t.set_stylebox("normal", "Button", _sb(Color(0.06, 0.09, 0.23, 0.9), ca(CYAN, 0.5)))
	t.set_stylebox("hover", "Button", _sb(Color(0.09, 0.14, 0.34, 0.95), CYAN))
	t.set_stylebox("pressed", "Button", _sb(Color(0.0, 0.35, 0.45, 0.95), CYAN))
	t.set_stylebox("focus", "Button", _sb(Color(0, 0, 0, 0), CYAN))
	t.set_stylebox("disabled", "Button", _sb(Color(0.05, 0.06, 0.12, 0.6), ca(DIM, 0.3)))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("background", "ProgressBar", _sb(Color(0.05, 0.07, 0.16, 1), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("fill", "ProgressBar", _sb(CYAN, CYAN, 0, 6))
	t.set_stylebox("panel", "PanelContainer", _sb(Color(0.05, 0.07, 0.18, 0.92), ca(CYAN, 0.35)))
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
	var bg = ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)
	var stars = Control.new()
	stars.set_script(load("res://scripts/menu_stars.gd"))
	stars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(stars)
