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
	_warmup.call_deferred()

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
	animate(b)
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
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	v.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	_section(box, "ЗВУК")
	_slider_row(box, "Музыка", float(Game.settings.music_vol), func(val):
		Game.settings.music_vol = val
		Sfx.apply_volumes()
		Music.apply_volume()
		Game.save_game())
	_slider_row(box, "Звуки", float(Game.settings.sfx_vol), func(val):
		Game.settings.sfx_vol = val
		Sfx.play("click", 1.0)
		Game.save_game())

	_section(box, "ЭКРАН")
	var sh := button("", func(): pass)
	sh.custom_minimum_size = Vector2(150, 44)
	sh.text = "ВКЛ" if Game.settings.shake else "ВЫКЛ"
	sh.pressed.connect(_toggle_shake.bind(sh))
	_row(box, "Тряска экрана", sh)

	_section(box, "УПРАВЛЕНИЕ")
	var jrow := HBoxContainer.new()
	jrow.add_theme_constant_override("separation", 8)
	jrow.alignment = BoxContainer.ALIGNMENT_END
	var jside := button("", func(): pass)
	jside.custom_minimum_size = Vector2(150, 44)
	jside.text = _joy_side_text()
	jside.pressed.connect(_toggle_joy_side.bind(jside))
	jrow.add_child(jside)
	var jmode := button("", func(): pass)
	jmode.custom_minimum_size = Vector2(150, 44)
	jmode.text = _joy_mode_text()
	jmode.pressed.connect(_toggle_joy_mode.bind(jmode))
	jrow.add_child(jmode)
	_row(box, "Джойстик", jrow)
	_slider_row(box, "Размер джойстика", float(Game.settings.joy_size), func(val):
		Game.settings.joy_size = val
		_joy_apply(), 0.6, 1.6, 0.1, false)

func _section(parent: Container, text: String) -> void:
	parent.add_child(label(text, 15, CYAN))
	parent.add_child(HSeparator.new())

func _row(parent: Container, name: String, ctrl: Control, val_lbl: Label = null) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var l := label(name, 19)
	l.custom_minimum_size = Vector2(190, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ctrl)
	if val_lbl:
		val_lbl.custom_minimum_size = Vector2(56, 0)
		val_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(val_lbl)
	parent.add_child(h)

func _slider_row(parent: Container, name: String, value: float, cb: Callable, lo := 0.0, hi := 1.0, st := 0.05, pct := true) -> void:
	var vl := label("", 18, DIM)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var fmt := func(x: float) -> String:
		return ("%d%%" % int(round(x * 100.0))) if pct else ("%.1f×" % x)
	var s := slider(value, func(x):
		vl.text = fmt.call(x)
		cb.call(x))
	s.min_value = lo
	s.max_value = hi
	s.step = st
	s.set_value_no_signal(value)
	s.custom_minimum_size = Vector2(240, 28)
	vl.text = fmt.call(value)
	_row(parent, name, s, vl)

const DIFF_NAMES = ["Лёгкая", "Нормальная", "Тяжёлая"]

func _toggle_shake(b: Button):
	Game.settings.shake = not Game.settings.shake
	b.text = "ВКЛ" if Game.settings.shake else "ВЫКЛ"
	Game.save_game()

func diff_picker() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var cap := label("Сложность", 18, DIM)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for i in DIFF_NAMES.size():
		var b := button(DIFF_NAMES[i], _set_diff.bind(i))
		b.custom_minimum_size = Vector2(160, 48)
		b.toggle_mode = true
		b.set_pressed_no_signal(i == int(Game.settings.difficulty))
		b.set_meta("diff", i)
		b.add_to_group("diff_btn")
		row.add_child(b)
	return box

func _set_diff(i: int) -> void:
	Game.settings.difficulty = i
	Game.save_game()
	_refresh_diff()

func _refresh_diff() -> void:
	for b in get_tree().get_nodes_in_group("diff_btn"):
		b.set_pressed_no_signal(int(b.get_meta("diff")) == int(Game.settings.difficulty))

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

func card(title_text: String, desc: String, accent: Color, cb: Callable, size := Vector2(340, 220), boss_name: String = "") -> Button:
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
	if boss_name != "":
		var spacer = Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(spacer)
		var bl = label("Босс: " + boss_name, 14, accent)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(bl)
	animate(b)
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

var _dent_cache: GradientTexture2D

func _dent_tex() -> GradientTexture2D:
	if _dent_cache:
		return _dent_cache
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.1, 0.15, 0.3, 0.30), Color(0.1, 0.15, 0.3, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 128
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	_dent_cache = t
	return t

func animate(b: Button) -> void:
	b.pivot_offset = b.size * 0.5
	var mat := ShaderMaterial.new()
	mat.shader = _get_crumple_shader()
	b.material = mat
	b.resized.connect(func():
		b.pivot_offset = b.size * 0.5
		mat.set_shader_parameter("size", b.size))
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.clip_contents = true
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(layer)
	var dent := TextureRect.new()
	dent.texture = _dent_tex()
	dent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dent.size = Vector2(180, 180)
	dent.pivot_offset = Vector2(90, 90)
	dent.modulate.a = 0.0
	layer.add_child(dent)
	b.ready.connect(func(): _paper_shadow(b), CONNECT_ONE_SHOT)
	b.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			b.set_meta("press_pos", e.position))
	b.button_down.connect(func():
		_paper_press(b, mat, dent, b.get_meta("press_pos", b.size * 0.5)))
	b.button_up.connect(func(): _paper_release(b, mat, dent))
	if not DisplayServer.is_touchscreen_available():
		b.mouse_entered.connect(func():
			if not b.disabled and not b.button_pressed:
				_btn_scale(b, 1.03, 0.1))
		b.mouse_exited.connect(func(): _btn_scale(b, 1.0, 0.1))


func _paper_shadow(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb = b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			var c: StyleBoxFlat = sb.duplicate()
			c.set_corner_radius_all(3)
			c.shadow_color = Color(0.1, 0.15, 0.3, 0.16)
			if st.contains("pressed"):
				c.shadow_size = 1
				c.shadow_offset = Vector2(0, 1)
			else:
				c.shadow_size = 8 if st == "hover" else 6
				c.shadow_offset = Vector2(0, 4)
			b.add_theme_stylebox_override(st, c)
	var d = b.get_theme_stylebox("disabled")
	if d is StyleBoxFlat:
		var dc: StyleBoxFlat = d.duplicate()
		dc.set_corner_radius_all(3)
		b.add_theme_stylebox_override("disabled", dc)
	var nsb = b.get_theme_stylebox("normal")
	if nsb is StyleBoxFlat and b.material is ShaderMaterial:
		b.material.set_shader_parameter("border_w", float(nsb.border_width_left))
		b.material.set_shader_parameter("border_col", nsb.border_color)

func _paper_press(b: Button, mat: ShaderMaterial, dent: TextureRect, p: Vector2) -> void:
	_btn_scale(b, 0.97, 0.07)
	for key in ["fade_tw", "press_tw"]:
		if b.has_meta(key):
			var old = b.get_meta(key)
			if old is Tween and old.is_valid():
				old.kill()
	var rt := b.create_tween()
	rt.tween_property(b, "rotation", randf_range(-0.012, 0.012), 0.06)
	dent.position = p - dent.size * 0.5
	dent.scale = Vector2(0.3, 0.3)
	mat.set_shader_parameter("size", b.size)
	mat.set_shader_parameter("origin", p)
	mat.set_shader_parameter("seed", Vector2(randf() * 500.0, randf() * 500.0))
	mat.set_shader_parameter("grow", 0.0)
	mat.set_shader_parameter("fade", 1.0)
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(dent, "modulate:a", 1.0, 0.08)
	tw.tween_property(dent, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("grow", v), 0.0, 1.0, 0.2)
	b.set_meta("press_tw", tw)

func _paper_release(b: Button, mat: ShaderMaterial, dent: TextureRect) -> void:
	_btn_scale(b, 1.0, 0.16, true)
	if b.has_meta("press_tw"):
		var old = b.get_meta("press_tw")
		if old is Tween and old.is_valid():
			old.kill()
	var rt := b.create_tween()
	rt.tween_property(b, "rotation", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(dent, "modulate:a", 0.0, 0.3)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.7)
	b.set_meta("fade_tw", tw)

func _btn_scale(b: Control, to: float, t: float, bounce := false) -> void:
	if b.has_meta("scale_tw"):
		var old = b.get_meta("scale_tw")
		if old is Tween and old.is_valid():
			old.kill()
	var tw := b.create_tween()
	var tr = tw.tween_property(b, "scale", Vector2(to, to), t)
	if bounce:
		tr.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tr.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.set_meta("scale_tw", tw)

var _crease_curve: Curve

func _get_crease_curve() -> Curve:
	if _crease_curve:
		return _crease_curve
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.05))
	c.add_point(Vector2(0.5, 1.0))
	c.add_point(Vector2(1.0, 0.05))
	_crease_curve = c
	return c

var _crumple_shader: Shader

func _get_crumple_shader() -> Shader:
	if _crumple_shader:
		return _crumple_shader
	var s := Shader.new()
	s.code = """
shader_type canvas_item;
uniform vec2 size = vec2(100.0);
uniform vec2 origin = vec2(50.0);
uniform vec2 seed = vec2(0.0);
uniform float grow = 0.0;
uniform float fade = 0.0;
uniform float cell = 40.0;
uniform float strength = 1.0;
uniform float bite = 6.0;
uniform float chamfer = 14.0;
uniform float border_w = 0.0;
uniform vec4 border_col : source_color = vec4(0.0);
varying vec2 lpos;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float eh(float i, float s) {
	return hash2(vec2(i + seed.y, s + seed.x)).x;
}

float edge_depth(float x, float s) {
	float u = x / 28.0;
	float i = floor(u);
	return mix(eh(i, s), eh(i + 1.0, s), fract(u));
}

void vor(vec2 p, out float facet, out float edge) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(ip + g) - fp;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = ip + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	edge = sqrt(d2) - sqrt(d1);
	vec2 t = hash2(id + 7.3) * 2.0 - 1.0;
	facet = dot(t, normalize(vec2(-0.6, -0.8)));
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	if (grow * fade > 0.001) {
		vec2 q = (lpos + seed) / cell;
		q = vec2(q.x * 0.8 + q.y * 0.35, q.y * 1.25 - q.x * 0.2);
		float f1;
		float e1;
		float f2;
		float e2;
		vor(q, f1, e1);
		vor(q * 2.1 + 13.7, f2, e2);
		float crease = max(1.0 - smoothstep(0.0, 0.07, e1), 0.55 * (1.0 - smoothstep(0.0, 0.06, e2)));
		float shade = f1 * 0.10 + f2 * 0.05;
		float R = length(size) + 60.0;
		float reveal = 1.0 - smoothstep(grow * R - 60.0, grow * R, distance(lpos, origin));
		float inside = step(0.0, lpos.x) * step(lpos.x, size.x) * step(0.0, lpos.y) * step(lpos.y, size.y);
		float k = reveal * fade * inside * strength;
		COLOR.rgb *= 1.0 + k * (shade - crease * 0.14);
		COLOR.rgb += k * max(shade, 0.0) * 0.5;

		float e = fade * min(grow * 4.0, 1.0);
		float A = min(bite, min(size.x, size.y) * 0.14) * e;
		float C = min(chamfer, min(size.x, size.y) * 0.4) * e;
		float m = 1000.0;
		m = min(m, lpos.y - edge_depth(lpos.x, 1.0) * A);
		m = min(m, size.y - lpos.y - edge_depth(lpos.x, 2.0) * A);
		m = min(m, lpos.x - edge_depth(lpos.y, 3.0) * A);
		m = min(m, size.x - lpos.x - edge_depth(lpos.y, 4.0) * A);
		m = min(m, (lpos.x + lpos.y - eh(11.0, 5.0) * C) * 0.7071);
		m = min(m, ((size.x - lpos.x) + lpos.y - eh(12.0, 5.0) * C) * 0.7071);
		m = min(m, (lpos.x + (size.y - lpos.y) - eh(13.0, 5.0) * C) * 0.7071);
		m = min(m, ((size.x - lpos.x) + (size.y - lpos.y) - eh(14.0, 5.0) * C) * 0.7071);
		if (m < 0.0) {
			COLOR.a = 0.0;
		} else if (border_w > 0.0) {
			float bm = 1.0 - smoothstep(border_w - 0.7, border_w, m);
			COLOR.rgb = mix(COLOR.rgb, border_col.rgb, bm);
		}
	}
}
"""
	_crumple_shader = s
	return s

var _flipping := false
var _flip_shader: Shader

func _calm(n: Node) -> void:
	if n is Button and n.material is ShaderMaterial:
		(n.material as ShaderMaterial).set_shader_parameter("fade", 0.0)
		n.scale = Vector2.ONE
		n.rotation = 0.0
		for ch in n.get_children():
			for d in ch.get_children():
				if d is TextureRect:
					d.modulate.a = 0.0
	for c in n.get_children():
		_calm(c)

func _get_flip_shader() -> Shader:
	if _flip_shader:
		return _flip_shader
	var s := Shader.new()
	s.code = """
shader_type canvas_item;
uniform sampler2D leaf_tex : filter_linear;
uniform vec2 size = vec2(1280.0, 720.0);
uniform float c = -200.0;
uniform float r = 55.0;
uniform float phi = 0.16;
uniform float flip = 1.0;
const float PIV = 3.14159265;

bool inside(vec2 q) {
	return q.x >= 0.0 && q.x <= size.x && q.y >= 0.0 && q.y <= size.y;
}

vec2 to_uv(vec2 q) {
	vec2 uv = q / size;
	if (flip > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	return uv;
}

vec3 grid_paper(vec2 src) {
	float st = size.y / 18.0;
	vec2 g = abs(fract(src / st + 0.5) - 0.5) * st;
	float ln = 1.0 - smoothstep(1.0, 1.5, min(g.x, g.y));
	return mix(vec3(0.969, 0.965, 0.941), vec3(0.45, 0.65, 0.9), ln * 0.3);
}

void fragment() {
	vec2 pos = UV * size;
	if (flip > 0.5) {
		pos.x = size.x - pos.x;
	}
	vec2 n = vec2(cos(phi), sin(phi));
	float d = dot(pos, n) + 7.0 * sin(pos.y * 0.018 + c * 0.015);
	vec3 paper = vec3(0.97, 0.96, 0.92);
	vec4 res = vec4(0.0);
	if (d < c) {
		float ds = c + PIV * r + (c - d);
		vec2 q = pos + n * (ds - d);
		if (inside(q)) {
			vec3 t = texture(leaf_tex, to_uv(q)).rgb;
			vec3 gp = grid_paper(vec2(flip > 0.5 ? size.x - q.x : q.x, q.y));
			res = vec4(mix(gp, t, 0.10) * 0.98, 1.0);
		} else {
			res = vec4(texture(leaf_tex, to_uv(pos)).rgb, 1.0);
		}
	} else if (d < c + r) {
		float th = asin(clamp((d - c) / r, 0.0, 1.0));
		vec2 q3 = pos + n * (c + r * (PIV - th) - d);
		vec2 q2 = pos + n * (c + r * th - d);
		if (inside(q3)) {
			vec3 t = texture(leaf_tex, to_uv(q3)).rgb;
			float a = (th - 1.0) / 0.35;
			vec3 gp = grid_paper(vec2(flip > 0.5 ? size.x - q3.x : q3.x, q3.y));
			vec3 col = mix(gp, t, 0.10) * (1.0 - 0.14 * sin(th)) + exp(-a * a) * 0.07;
			res = vec4(col, 1.0);
		} else if (inside(q2)) {
			vec3 t = texture(leaf_tex, to_uv(q2)).rgb;
			res = vec4(t * (1.0 - 0.22 * sin(th)), 1.0);
		}
	} else {
		float k = clamp(1.0 - (d - c - r) / 45.0, 0.0, 1.0);
		res = vec4(0.0, 0.0, 0.0, 0.22 * k * k);
	}
	COLOR = res;
}
"""
	_flip_shader = s
	return s

func _set_layer(n: Node, layer: int) -> void:
	if n is CanvasItem:
		(n as CanvasItem).visibility_layer = layer
	for ch in n.get_children():
		_set_layer(ch, layer)

func _make_sub(vp: Viewport, vsize: Vector2) -> SubViewport:
	var sub := SubViewport.new()
	sub.size = Vector2i(vsize)
	sub.world_2d = vp.world_2d
	sub.transparent_bg = false
	sub.disable_3d = true
	sub.canvas_cull_mask = 2
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub)
	return sub

func flip(getter: Callable, forward := true, before := Callable(), after := Callable()) -> void:
	if _flipping:
		return
	_flipping = true
	_calm(get_tree().root)
	if before.is_valid():
		before.call()
	var x: Control = getter.call()
	var vp := get_viewport()
	var vsize := vp.get_visible_rect().size
	var anc: Array = []
	var a := x.get_parent()
	while a:
		if a is CanvasItem:
			(a as CanvasItem).visibility_layer = 3
			anc.append(a)
		a = a.get_parent()
	_set_layer(x, 2 if forward else 3)
	vp.canvas_cull_mask = 1
	var sub := _make_sub(vp, vsize)
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var phi := -0.3 if forward else 0.3
	var radius := 55.0
	var axis := Vector2(cos(phi), sin(phi))
	var dots := [0.0, vsize.x * axis.x, vsize.y * axis.y, vsize.x * axis.x + vsize.y * axis.y]
	var c_far: float = dots.max() + 14.0
	var c_gone: float = dots.min() - (radius + 60.0)
	var mat := ShaderMaterial.new()
	mat.shader = _get_flip_shader()
	mat.set_shader_parameter("leaf_tex", sub.get_texture())
	mat.set_shader_parameter("size", vsize)
	mat.set_shader_parameter("r", radius)
	mat.set_shader_parameter("phi", phi)
	mat.set_shader_parameter("flip", 1.0)
	var from := c_gone if forward else c_far
	var to := c_far if forward else c_gone
	mat.set_shader_parameter("c", c_gone if forward else -10000.0)
	rect.material = mat
	if not forward:
		await RenderingServer.frame_post_draw
		_set_layer(x, 2)
		mat.set_shader_parameter("c", c_far)
	var tw := layer.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("c", v), from, to, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		if is_instance_valid(x):
			_set_layer(x, 1)
		for n in anc:
			if is_instance_valid(n):
				n.visibility_layer = 1
		vp.canvas_cull_mask = 4294967295
		if after.is_valid():
			after.call()
		sub.queue_free()
		layer.queue_free()
		_flipping = false)

var _cf_shader: Shader
var _crumple_seed := Vector2(3.0, 7.0)

func _get_cf_shader() -> Shader:
	if _cf_shader:
		return _cf_shader
	var s := Shader.new()
	s.code = """
shader_type canvas_item;
uniform sampler2D leaf_tex : filter_linear;
uniform vec2 size = vec2(1280.0, 720.0);
uniform float p = 0.0;
uniform vec2 target = vec2(1500.0, -200.0);
uniform int nf = 7;
uniform vec2 fa[16];
uniform vec2 fn[16];
uniform float fstep = 0.07;
uniform float fdur = 0.22;
uniform float fly0 = 0.68;

vec4 sheet(vec2 u) {
	vec2 hs = size * 0.5;
	float cps[16];
	float psis[16];
	for (int j = 0; j < 16; j++) {
		float ps = 3.14159265 * smoothstep(float(j) * fstep, float(j) * fstep + fdur, p);
		psis[j] = ps;
		cps[j] = cos(ps);
	}
	vec2 spos[24];
	int sk[24];
	int smask[24];
	float scr[24];
	int top = 1;
	spos[0] = u;
	sk[0] = nf - 1;
	smask[0] = 0;
	scr[0] = 0.0;
	float best_z = -1.0;
	vec3 best_col = vec3(0.0);
	for (int it = 0; it < 600; it++) {
		if (top <= 0) {
			break;
		}
		top--;
		vec2 pos = spos[top];
		int k = sk[top];
		int mask = smask[top];
		float cr = scr[top];
		if (abs(pos.x) > hs.x + 0.5 || abs(pos.y) > hs.y + 0.5) {
			continue;
		}
		if (k < 0) {
			float z = 0.0;
			float facing = 1.0;
			float sh = 1.0;
			for (int j = 0; j < 16; j++) {
				if (j >= nf) {
					break;
				}
				bool b = ((mask >> j) & 1) == 1;
				bool flipped = cps[j] < 0.0;
				if (b) {
					z = flipped ? 0.5 + 0.5 * (1.0 - z) : 0.5 + 0.5 * z;
					if (flipped) {
						facing = -facing;
					}
					sh *= 0.78 + 0.22 * abs(cps[j]);
				} else {
					z = 0.5 * z;
				}
			}
			vec3 c = texture(leaf_tex, (pos + hs) / size).rgb;
			float gst = size.y / 18.0;
			vec2 gd = abs(fract((pos + hs) / gst + 0.5) - 0.5) * gst;
			float ln = 1.0 - smoothstep(1.0, 1.5, min(gd.x, gd.y));
			if (facing < 0.0) {
				vec3 gp = mix(vec3(0.969, 0.965, 0.941), vec3(0.45, 0.65, 0.9), ln * 0.3);
				c = mix(gp, c, 0.10) * 0.97;
			}
			c *= sh * (1.0 - cr);
			if (z > best_z) {
				best_z = z;
				best_col = c;
			}
		} else {
			vec2 A = fa[k];
			vec2 n = fn[k];
			float s = dot(pos - A, n);
			float cp = cps[k];
			float crs = (1.0 - smoothstep(0.0, 1.5, abs(s))) * 0.25 * smoothstep(0.1, 0.6, psis[k]);
			if (s <= 0.0 && top < 22) {
				spos[top] = pos;
				sk[top] = k - 1;
				smask[top] = mask;
				scr[top] = cr + crs;
				top++;
			}
			if (((cp >= 0.0 && s > 0.0) || (cp < 0.0 && s < 0.0)) && top < 22) {
				float cpp = cp >= 0.0 ? max(cp, 0.001) : min(cp, -0.001);
				float ssrc = s / cpp;
				spos[top] = pos + n * (ssrc - s);
				sk[top] = k - 1;
				smask[top] = mask | (1 << k);
				scr[top] = cr + crs;
				top++;
			}
		}
	}
	if (best_z < 0.0) {
		return vec4(0.0);
	}
	return vec4(best_col, 1.0);
}

void fragment() {
	vec2 o = UV * size;
	float t = smoothstep(fly0, 1.0, p);
	float S = mix(1.0, 0.07, smoothstep(0.08, 1.0, t));
	vec2 P0 = size * 0.5;
	vec2 P1 = vec2(size.x * 0.34, size.y * 0.8);
	vec2 C = (1.0 - t) * (1.0 - t) * P0 + 2.0 * (1.0 - t) * t * P1 + t * t * target;
	C += vec2(sin(t * 11.0) * 22.0, cos(t * 8.0) * 14.0) * sin(t * 3.14159);
	float ang = t * 2.2 + sin(t * 7.0) * 0.18;
	vec2 rel = o - C;
	float ca = cos(-ang);
	float sa = sin(-ang);
	vec2 u = vec2(ca * rel.x - sa * rel.y, sa * rel.x + ca * rel.y) / S;
	u.x /= 0.65 + 0.35 * abs(cos(t * 5.0));
	vec4 res = sheet(u);
	if (res.a < 0.5) {
		float sh = sheet(u - vec2(8.0, 12.0) / S).a;
		res = vec4(0.0, 0.0, 0.0, 0.22 * sh);
	}
	COLOR = res;
}
"""
	_cf_shader = s
	return s

func crumple_flip(getter: Callable, away := true, before := Callable(), after := Callable()) -> void:
	if _flipping:
		return
	_flipping = true
	_calm(get_tree().root)
	var x: Control = getter.call()
	var vp := get_viewport()
	var vsize := vp.get_visible_rect().size
	var anc: Array = []
	var a := x.get_parent()
	while a:
		if a is CanvasItem:
			(a as CanvasItem).visibility_layer = 3
			anc.append(a)
		a = a.get_parent()
	_set_layer(x, 3 if away else 2)
	vp.canvas_cull_mask = 1
	var sub := _make_sub(vp, vsize)
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if away:
		_crumple_seed = Vector2(randf() * 50.0, randf() * 50.0)
	var mat := ShaderMaterial.new()
	mat.shader = _get_cf_shader()
	mat.set_shader_parameter("leaf_tex", sub.get_texture())
	mat.set_shader_parameter("size", vsize)
	mat.set_shader_parameter("target", Vector2(vsize.x * 1.15, -vsize.y * 0.3))
	mat.set_shader_parameter("seed", _crumple_seed)
	var lines := _fold_lines(vsize)
	var fa := PackedVector2Array()
	var fnn := PackedVector2Array()
	for i in 16:
		if i < lines.size():
			fa.append(lines[i][0])
			fnn.append(lines[i][1])
		else:
			fa.append(Vector2.ZERO)
			fnn.append(Vector2(1.0, 0.0))
	var fdur := 0.18
	mat.set_shader_parameter("nf", lines.size())
	mat.set_shader_parameter("fa", fa)
	mat.set_shader_parameter("fn", fnn)
	mat.set_shader_parameter("fdur", fdur)
	mat.set_shader_parameter("fstep", (0.70 - fdur) / float(maxi(lines.size() - 1, 1)))
	mat.set_shader_parameter("fly0", 0.72)
	var from := 0.0 if away else 1.0
	var to := 1.0 if away else 0.0
	mat.set_shader_parameter("p", from)
	rect.material = mat
	if away:
		await RenderingServer.frame_post_draw
		_set_layer(x, 2)
	if before.is_valid():
		before.call()
	var tw := layer.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("p", v), from, to, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		if is_instance_valid(x):
			_set_layer(x, 1)
		for n in anc:
			if is_instance_valid(n):
				n.visibility_layer = 1
		vp.canvas_cull_mask = 4294967295
		if after.is_valid():
			after.call()
		sub.queue_free()
		layer.queue_free()
		_flipping = false)

func _fold_lines(vsize: Vector2) -> Array:
	var lines: Array = []
	var weff := minf(vsize.x, vsize.y * 16.0 / 9.0)
	var hh := vsize.y
	if vsize.x > weff + 1.0:
		lines.append([Vector2(-weff * 0.5, 0.0), Vector2(-1.0, 0.0)])
		lines.append([Vector2(weff * 0.5, 0.0), Vector2(1.0, 0.0)])
	var rr := minf(hh * 0.30, weff * 0.5)
	var tp: Array = [
		Vector2(0.0, -rr), Vector2(0.951 * rr, -0.309 * rr), Vector2(0.588 * rr, 0.809 * rr),
		Vector2(-0.588 * rr, 0.809 * rr), Vector2(-0.951 * rr, -0.309 * rr)]
	var cs: Array = [
		Vector2(-weff * 0.5, -hh * 0.5), Vector2(weff * 0.5, -hh * 0.5),
		Vector2(weff * 0.5, hh * 0.5), Vector2(-weff * 0.5, hh * 0.5)]
	var ed: Array = []
	for i in 5:
		var a: Vector2 = tp[i]
		var b: Vector2 = tp[(i + 1) % 5]
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		if (-a).dot(n) > 0.0:
			n = -n
		ed.append([a, n])
	for idx in [0, 4, 1, 3, 2]:
		var a2: Vector2 = ed[idx][0]
		var n2: Vector2 = ed[idx][1]
		if idx != 2:
			var dep := 0.0
			for c in cs:
				dep = maxf(dep, (c - a2).dot(n2))
			var fr: Array = [0.5] if (idx == 0 or idx == 4) else [0.35, 0.7]
			for f in fr:
				lines.append([a2 + n2 * f * dep, n2])
		lines.append([a2, n2])
	return lines

func _warmup() -> void:
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var layer := CanvasLayer.new()
	layer.layer = 99
	add_child(layer)
	for sh in [_get_flip_shader(), _get_cf_shader(), _get_crumple_shader()]:
		var r := ColorRect.new()
		r.size = Vector2(2, 2)
		r.modulate.a = 0.02
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("leaf_tex", tex)
		m.set_shader_parameter("base_tex", tex)
		r.material = m
		layer.add_child(r)
	await get_tree().create_timer(0.6).timeout
	layer.queue_free()

var _ink_shader: Shader
var _inking := false

func _get_ink_shader() -> Shader:
	if _ink_shader:
		return _ink_shader
	var s := Shader.new()
	s.code = """
shader_type canvas_item;
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec2 center = vec2(640.0, 320.0);
uniform float fall = 0.0;
uniform float grow = 0.0;
uniform float drain = 0.0;
uniform float R = 1200.0;
uniform vec4 ink : source_color = vec4(0.07, 0.10, 0.28, 1.0);

float h(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

float vn(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 p = UV * size;
	float m = 0.0;
	if (grow <= 0.0) {
		if (fall > 0.0) {
			float py = mix(-60.0, center.y, fall);
			float dx = p.x - center.x;
			float dy = p.y - py;
			float dc = length(vec2(dx, dy)) - 16.0;
			float tl = 1.0;
			if (dy < 0.0 && dy > -50.0) {
				tl = abs(dx) - 16.0 * (1.0 + dy / 50.0);
			}
			m = max(1.0 - smoothstep(-1.0, 1.0, dc), 1.0 - smoothstep(-1.0, 1.0, tl));
		}
	} else {
		vec2 dv = p - center;
		float dist = length(dv);
		float a = atan(dv.y, dv.x);
		float wob = 0.06 * sin(a * 5.0 + 1.3) + 0.035 * sin(a * 9.0 + 4.1) + 0.015 * sin(a * 17.0 + 2.0);
		float r = (16.0 + (R - 16.0) * grow) * (1.0 + wob * (1.0 - grow * 0.6));
		m = 1.0 - smoothstep(r - 1.5, r + 0.5, dist);
	}
	float dm = 1.0;
	if (drain > 0.0) {
		float s = 0.5 * sin(p.x * 0.011 + 1.0) + 0.3 * sin(p.x * 0.023 + 2.5) + 0.2 * sin(p.x * 0.041 + 4.0);
		float lag = 200.0 * (0.5 + 0.5 * s);
		float edge = drain * (size.y + 230.0) - lag;
		dm = smoothstep(edge - 2.0, edge + 2.0, p.y);
	}
	vec3 col = ink.rgb * (0.9 + 0.2 * vn(p.x * 0.01 + p.y * 0.013));
	COLOR = vec4(col, ink.a * m * dm);
}
"""
	_ink_shader = s
	return s

func ink_to_scene(path: String) -> void:
	if _inking or _flipping:
		return
	_inking = true
	var vsize := get_viewport().get_visible_rect().size
	var layer := CanvasLayer.new()
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := Vector2(vsize.x * 0.5, vsize.y * 0.45)
	var far := maxf(maxf(center.length(), center.distance_to(Vector2(vsize.x, 0.0))), maxf(center.distance_to(Vector2(0.0, vsize.y)), center.distance_to(vsize)))
	var mat := ShaderMaterial.new()
	mat.shader = _get_ink_shader()
	mat.set_shader_parameter("size", vsize)
	mat.set_shader_parameter("center", center)
	mat.set_shader_parameter("R", far * 1.2)
	rect.material = mat
	var tw := layer.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("fall", v), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float): mat.set_shader_parameter("grow", v), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		get_tree().paused = false
		get_tree().change_scene_to_file(path))
	tw.tween_interval(0.25)
	tw.tween_method(func(v: float): mat.set_shader_parameter("drain", v), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		layer.queue_free()
		_inking = false)

func turn_to_scene(path: String, forward := true) -> void:
	if _flipping or _inking:
		return
	_flipping = true
	_calm(get_tree().root)
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	var vsize := vp.get_visible_rect().size
	var tex := ImageTexture.create_from_image(vp.get_texture().get_image())
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var phi := -0.2 if forward else 0.2
	var radius := 55.0
	var axis := Vector2(cos(phi), sin(phi))
	var dots := [0.0, vsize.x * axis.x, vsize.y * axis.y, vsize.x * axis.x + vsize.y * axis.y]
	var c_far: float = dots.max() + 14.0
	var c_gone: float = dots.min() - (radius + 60.0)
	var mat := ShaderMaterial.new()
	mat.shader = _get_flip_shader()
	mat.set_shader_parameter("leaf_tex", tex)
	mat.set_shader_parameter("size", vsize)
	mat.set_shader_parameter("r", radius)
	mat.set_shader_parameter("phi", phi)
	mat.set_shader_parameter("flip", 0.0 if forward else 1.0)
	mat.set_shader_parameter("c", c_far)
	rect.material = mat
	get_tree().change_scene_to_file(path)
	var tw := layer.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("c", v), c_far, c_gone, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		layer.queue_free()
		_flipping = false)

func peel(swap: Callable, forward := true) -> void:
	if _flipping or _inking:
		return
	_flipping = true
	reset_buttons(get_tree().root)
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	var vsize := vp.get_visible_rect().size
	var tex := ImageTexture.create_from_image(vp.get_texture().get_image())
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var phi := -0.2 if forward else 0.2
	var radius := 55.0
	var axis := Vector2(cos(phi), sin(phi))
	var dots := [0.0, vsize.x * axis.x, vsize.y * axis.y, vsize.x * axis.x + vsize.y * axis.y]
	var c_far: float = dots.max() + 14.0
	var c_gone: float = dots.min() - (radius + 60.0)
	var mat := ShaderMaterial.new()
	mat.shader = _get_flip_shader()
	mat.set_shader_parameter("leaf_tex", tex)
	mat.set_shader_parameter("size", vsize)
	mat.set_shader_parameter("r", radius)
	mat.set_shader_parameter("phi", phi)
	mat.set_shader_parameter("flip", 0.0 if forward else 1.0)
	mat.set_shader_parameter("c", c_far)
	rect.material = mat
	swap.call()
	reset_buttons(get_tree().root)
	await RenderingServer.frame_post_draw
	var tw := layer.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("c", v), c_far, c_gone, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		reset_buttons(get_tree().root)
		layer.queue_free()
		_flipping = false)

func reset_buttons(n: Node) -> void:
	if n is Button:
		var b := n as Button
		for key in ["scale_tw", "press_tw", "fade_tw"]:
			if b.has_meta(key):
				var old = b.get_meta(key)
				if old is Tween and old.is_valid():
					old.kill()
		b.scale = Vector2.ONE
		b.rotation = 0.0
		b.release_focus()
		if b.material is ShaderMaterial:
			(b.material as ShaderMaterial).set_shader_parameter("fade", 0.0)
			(b.material as ShaderMaterial).set_shader_parameter("grow", 0.0)
		for ch in b.get_children():
			for d in ch.get_children():
				if d is TextureRect:
					d.modulate.a = 0.0
	for c in n.get_children():
		reset_buttons(c)
