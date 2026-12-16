extends Area2D

signal killed(enemy, xp, credits)
signal hp_changed(hp, max_hp)

const INK := Color("000000")
const OUTLINE := {
	"square": 2.0,
	"tri_orange": 2.0,
	"tri_pink": 1.7,
	"pentagon": 2.5,
	"hexagon": 2.5,
	"boss": 2.5,
	"boss_triangle": 2.5,
	"boss_pentagon": 2.5,
	"boss_golden": 2.5,
	"boss_square": 2.5,
	"boss_limit": 2.5,
}

var kind := "square"
var hp := 18.0
var max_hp := 18.0
var speed := 85.0
var damage := 8.0
var xp := 1
var credits := 1
var radius := 14.0
var color := Color("D9A400")
var sides := 4
var hit_flash := 0.0
var flashing := false
var contact_cd := 0.0
var shoot_cd := 1.5
var bullet_damage := 8.0
var player
var col: CollisionShape2D
var body: Node2D
var fill: Polygon2D
var outline: Line2D
var is_boss := false
var boss_t := 0.0
var boss_state := 0
var dash_dir := Vector2.RIGHT
var dashes := 0
var volley := 0
var helpers: Array = []
var spawn_cd := randf_range(2.0, 5.0)
const PHASE_NAMES := ["Треугольник", "Квадрат", "Пятиугольник", "Шестиугольник", "Семиугольник"]
var phase := 0
var trans := 0.0
var tp_state := 0
var tp_t := 0.0
var tp_cd := 7.0
var tp_target := Vector2.ZERO
var ghost := false
var spiral_a := 0.0
var label: Label
var dead := false
var turn_speed := 7.0
var spawn_t := 0.0
var spawn_total := 0.0
var _spawn_pts := PackedVector2Array()
var _spawn_active := false
var lunge_cd := randf_range(2.0, 4.0)
var lunge_state := 0
var lunge_t := 0.0
var lunge_dir := Vector2.RIGHT
var pent_next := 2.0
var fan2_t := 0.0
var spiral_left := 0
var spiral_tick := 0.0
var spiral_cd := 5.0

func _ready():
	collision_layer = 2
	collision_mask = 1
	monitoring = true
	monitorable = true
	add_to_group("enemy")
	col = CollisionShape2D.new()
	var sh = CircleShape2D.new(); sh.radius = radius
	col.shape = sh
	add_child(col)
	body = Node2D.new()
	add_child(body)
	fill = Polygon2D.new()
	body.add_child(fill)
	outline = Line2D.new()
	outline.closed = true
	outline.width = 2.5
	outline.default_color = INK
	body.add_child(outline)

func setup(k: String, wave: int, diff: float, fx := 0.7):
	kind = k
	is_boss = k.begins_with("boss")
	var w = 1.0 + float(wave) * 0.15
	match k:
		"square": hp = 26 * w; speed = 120; damage = 10; xp = 1; credits = 1; radius = 20; color = Color("D9A400"); sides = 4
		"tri_orange": hp = 22 * w; speed = 145; damage = 10; xp = 1; credits = 1; radius = 20; color = Color("E8590C"); sides = 3
		"tri_pink": hp = 14 * w; speed = 320; damage = 7; xp = 1; credits = 1; radius = 10; color = Color("FFB6D5"); sides = 3
		"pentagon": hp = 110 * w; speed = 75; damage = 20; xp = 4; credits = 4; radius = 33; color = Color("7B3FBF"); sides = 5
		"hexagon": hp = 100 * w; speed = 65; damage = 14; xp = 6; credits = 6; radius = 33; color = Color("D62828"); sides = 6
		"boss_triangle": hp = 1700; speed = 110; damage = 28; xp = 20; credits = 30; radius = 56; color = Color("E8590C"); sides = 3
		"boss_pentagon": hp = 3000; speed = 60; damage = 28; xp = 25; credits = 40; radius = 64; color = Color("7B3FBF"); sides = 5
		"boss_golden": hp = 2600; speed = 50; damage = 24; xp = 30; credits = 50; radius = 66; color = Color("D62828"); sides = 6
		"boss_square": hp = 2000; speed = 90; damage = 28; xp = 20; credits = 30; radius = 56; color = Color("D9A400"); sides = 4
		"boss_limit": hp = 5000; speed = 100; damage = 34; xp = 50; credits = 100; radius = 70; color = Color("E8590C"); sides = 3
	hp *= diff; max_hp = hp; damage *= diff
	bullet_damage = 8.0 * diff
	if k == "hexagon":
		bullet_damage = 10.0 * diff
	match k:
		"boss_triangle": boss_t = 1.4
		"boss_square": boss_t = 3.5
		"boss_golden": shoot_cd = 0.8
		"boss_limit": boss_t = 1.4; tp_cd = 5.0
	col.shape.radius = radius
	_build_shape()
	if fx > 0.0:
		_begin_spawn(fx * (1.1 if is_boss else 1.0))

func _build_shape():
	var pts = PackedVector2Array()
	var a0 = PI / 4.0 if sides == 4 else 0.0
	for i in sides:
		var a = a0 + TAU * float(i) / float(sides)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	fill.polygon = pts
	fill.color = color
	if not _spawn_active:
		_spawn_pts = pts
	if outline and is_instance_valid(outline):
		body.remove_child(outline)
		outline.queue_free()
	outline = Line2D.new()
	outline.points = pts
	outline.closed = true
	outline.width = OUTLINE.get(kind, 2.0)
	outline.default_color = INK
	body.add_child(outline)

func _physics_process(delta):
	if _spawn_active:
		if spawn_t > 0.0:
			spawn_t -= delta
		if spawn_t > 0.0:
			_spawn_step()
			return
		_spawn_active = false
		_spawn_done()
	if contact_cd > 0:
		contact_cd -= delta
	if player and is_instance_valid(player):
		if kind == "pentagon":
			spawn_cd -= delta
			if spawn_cd <= 0.0:
				spawn_cd = randf_range(3.5, 6.0)
				if player.game and player.game._count_kind("tri_pink") < 25:
					player.game.spawn_helper("tri_pink", global_position)
		var d = player.global_position - global_position
		var dist = d.length()
		var target_ang = d.angle()
		if (kind == "boss_triangle" or (kind == "boss_limit" and phase == 0)) and (boss_state == 1 or boss_state == 2):
			target_ang = dash_dir.angle()
		if is_boss:
			body.rotation = lerp_angle(body.rotation, target_ang, 1.0 - exp(-turn_speed * delta))
		else:
			body.rotation = target_ang
		if contact_cd <= 0:
			if kind == "hexagon":
				_ranged_move(d, dist, delta)
			elif kind == "tri_orange":
				_orange_move(d, dist, delta)
			elif is_boss:
				_boss_move(d, dist, delta)
			elif dist > 1:
				global_position += d.normalized() * speed * delta
	if hit_flash > 0:
		hit_flash = maxf(0, hit_flash - delta)
		if not flashing:
			flashing = true
			fill.color = Color.WHITE
	elif flashing:
		flashing = false
		fill.color = color

func _begin_spawn(t: float):
	_spawn_active = true
	spawn_total = t
	spawn_t = t
	set_deferred("monitorable", false)
	remove_from_group("enemy")
	_spawn_pts = outline.points
	outline.closed = false
	outline.points = PackedVector2Array()
	fill.modulate.a = 0.0
	body.scale = Vector2.ONE * 0.75
	if player and is_instance_valid(player):
		body.rotation = (player.global_position - global_position).angle()
	queue_redraw()

func _spawn_step():
	var pr := clampf(1.0 - spawn_t / spawn_total, 0.0, 1.0)
	var n := _spawn_pts.size()
	var total := clampf(pr / 0.55, 0.0, 1.0) * float(n)
	var full := int(floor(total))
	var pts := PackedVector2Array()
	for i in full + 1:
		pts.append(_spawn_pts[i % n])
	var rem := total - float(full)
	if rem > 0.0 and full < n:
		pts.append(_spawn_pts[full % n].lerp(_spawn_pts[(full + 1) % n], rem))
	outline.points = pts if pts.size() >= 2 else PackedVector2Array()
	var k := clampf((pr - 0.45) / 0.55, 0.0, 1.0)
	fill.modulate.a = clampf((pr - 0.4) / 0.35, 0.0, 1.0)
	body.scale = Vector2.ONE * (0.75 + 0.25 * k + 0.22 * sin(k * PI) * (1.0 - k))
	queue_redraw()

func _spawn_done():
	outline.points = _spawn_pts
	outline.closed = true
	fill.modulate.a = 1.0
	body.scale = Vector2.ONE
	set_deferred("monitorable", true)
	add_to_group("enemy")
	queue_redraw()

func _ranged_move(d: Vector2, dist: float, delta: float):
	if dist > 350.0:
		global_position += d.normalized() * speed * delta
	elif dist < 200.0:
		global_position -= d.normalized() * speed * 0.8 * delta
	if dist > 600.0:
		return
	shoot_cd -= delta
	if shoot_cd < 0.4 and hit_flash <= 0:
		fill.color = color.lerp(Color.WHITE, 0.45) if int(shoot_cd * 10.0) % 2 == 0 else color
	if shoot_cd <= 0:
		shoot_cd = 2.2
		fill.color = color
		if player.game:
			player.game.add_enemy_bullet(global_position, d.normalized(), bullet_damage)

func take_damage(amount: float, crit := false):
	if dead: return
	if trans > 0.0 or ghost: return
	if spawn_t > 0.0: return
	if player and player.game:
		player.game.dmg_dealt += minf(amount, maxf(hp, 0.0))
		if crit: player.game.crit_hits += 1
	hp -= amount
	hp_changed.emit(hp, max_hp)
	hit_flash = 0.1
	queue_redraw()
	if hp <= 0:
		dead = true
		Sfx.play("boom", 1.0 if is_boss else 0.6)
		killed.emit(self, xp, credits)
		queue_free()
	else:
		Sfx.play("hit", 0.35)

func _draw():
	if spawn_t > 0.0:
		var pr := clampf(1.0 - spawn_t / spawn_total, 0.0, 1.0)
		var ink := Color(0.1, 0.2, 0.55)
		var rr := radius * lerpf(2.6, 1.15, pr)
		draw_circle(Vector2.ZERO, radius * 1.3 * minf(pr * 2.0, 1.0), Color(ink.r, ink.g, ink.b, 0.10))
		var a0 := pr * 5.0
		for i in 10:
			var a := a0 + TAU * float(i) / 10.0
			draw_arc(Vector2.ZERO, rr, a, a + 0.32, 6, Color(ink.r, ink.g, ink.b, 0.85 * (1.0 - pr * 0.6)), 2.0)
		draw_circle(Vector2.ZERO, 3.0 * (1.0 - pr) + 1.0, Color(ink.r, ink.g, ink.b, 0.8))
	if is_boss:
		var warn = boss_state == 1 and (kind == "boss_triangle" or (kind == "boss_limit" and phase == 0 and trans <= 0.0))
		if warn:
			draw_line(Vector2.ZERO, dash_dir * 520.0, Color(0.85, 0.1, 0.1, 0.7), 3.0)
		if kind == "boss_limit" and tp_state == 1:
			var tl = to_local(tp_target)
			var k2 = clampf(tp_t / 1.3, 0.0, 1.0)
			draw_circle(tl, radius, Color(0.85, 0.1, 0.1, 0.15))
			draw_arc(tl, radius * (1.6 - 0.6 * k2), 0.0, TAU, 48, Color(0.85, 0.1, 0.1, 0.95), 3.0)
			draw_arc(tl, radius, 0.0, TAU, 48, Color(0.85, 0.1, 0.1, 0.6), 2.0)
			if not ghost:
				var k = clampf(tp_t / 0.8, 0.0, 1.0)
				for i in 3:
					var kk = fposmod(k * 1.5 + float(i) / 3.0, 1.0)
					draw_arc(Vector2.ZERO, radius * (2.4 - 1.4 * kk), 0.0, TAU, 48, Color(0.95, 0.72, 0.02, 0.2 + 0.6 * kk), 3.0)
		return
	if hp < max_hp:
		var y = -radius - 10
		draw_rect(Rect2(-radius, y, radius * 2, 4), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(-radius, y, radius * 2 * clampf(hp / max_hp, 0.0, 1.0), 4), UI.GREEN)

func _boss_move(d: Vector2, dist: float, delta: float):
	match kind:
		"boss_triangle": _boss_triangle(d, dist, delta)
		"boss_pentagon": _boss_pentagon(d, dist, delta)
		"boss_golden": _boss_golden(d, dist, delta)
		"boss_square": _boss_square(d, dist, delta)
		"boss_limit": _boss_limit(d, dist, delta)

func _boss_triangle(d: Vector2, dist: float, delta: float):
	boss_t += delta
	match boss_state:
		0:
			if dist > 1: global_position += d.normalized() * speed * delta
			if boss_t >= 2.4:
				boss_state = 1
				boss_t = 0.0
				dashes = 3 if hp < max_hp * 0.5 else 2
		1:
			if boss_t < 0.25: dash_dir = d.normalized()
			queue_redraw()
			if boss_t >= 0.45:
				boss_state = 2
				boss_t = 0.0
		2:
			queue_redraw()
			global_position += dash_dir * 750.0 * delta
			global_position = global_position.clamp(Game.ARENA.position + Vector2(40, 40), Game.ARENA.end - Vector2(40, 40))
			if boss_t >= 0.55:
				dashes -= 1
				boss_t = 0.0
				boss_state = 1 if dashes > 0 else 3
		3:
			if boss_t >= 0.5:
				boss_state = 0
				boss_t = 0.0

func _boss_pentagon(d: Vector2, dist: float, delta: float):
	if dist > 1: global_position += d.normalized() * speed * delta
	boss_t += delta
	if boss_t >= pent_next:
		boss_t = 0.0
		var low := hp < max_hp * 0.5
		pent_next = randf_range(2.2, 3.6) if low else randf_range(3.5, 5.5)
		helpers = helpers.filter(func(h): return is_instance_valid(h))
		if player.game:
			var cnt: int = randi_range(5, 9) if low else randi_range(4, 7)
			var a0 := randf() * TAU
			for i in cnt:
				if helpers.size() >= 15: break
				var p = global_position + Vector2.from_angle(a0 + TAU * float(i) / float(cnt)) * radius
				helpers.append(player.game.spawn_helper("tri_orange" if volley % 2 == 0 else "tri_pink", p))
				volley += 1

func _boss_golden(d: Vector2, dist: float, delta: float):
	if dist > 350.0: global_position += d.normalized() * speed * delta
	elif dist < 200.0: global_position -= d.normalized() * speed * 0.8 * delta
	var f = clampf(hp / max_hp, 0.0, 1.0)
	if fan2_t > 0.0:
		fan2_t -= delta
		if fan2_t <= 0.0:
			_golden_fan(d.angle(), 7)
	shoot_cd -= delta
	if shoot_cd <= 0.0:
		shoot_cd = lerpf(0.9, 2.4, f)
		volley += 1
		if f < 0.5:
			_golden_fan(d.angle(), 7)
			fan2_t = 0.35
		else:
			_golden_fan(d.angle(), 6)
	spiral_cd -= delta
	if spiral_cd <= 0.0 and spiral_left <= 0:
		spiral_cd = 8.0
		spiral_left = 12
		spiral_tick = 0.0
		spiral_a = randf() * TAU
	if spiral_left > 0:
		spiral_tick -= delta
		if spiral_tick <= 0.0:
			spiral_tick = 0.07
			if player.game:
				player.game.add_enemy_bullet(global_position, Vector2.from_angle(spiral_a), bullet_damage)
			spiral_a += deg_to_rad(137.5)
			spiral_left -= 1

func _boss_square(d: Vector2, dist: float, delta: float):
	var sp := speed * (1.25 if hp < max_hp * 0.25 else 1.0)
	if dist > 1: global_position += d.normalized() * sp * delta
	boss_t += delta
	var interval = 3.2 if hp < max_hp * 0.5 else 5.0
	if boss_t >= interval:
		boss_t = 0.0
		if player.game: player.game.spawn_cells(randi_range(8, 12))

func _add_label():
	label = Label.new()
	label.text = "e^(iπ)+1=0"
	label.size = Vector2(radius * 2.0, 20.0)
	label.position = Vector2(-radius, -11.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Color("F2B705"))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 14)
	add_child(label)

func _boss_limit(d: Vector2, dist: float, delta: float):
	if tp_state == 0: _limit_phase_check()
	if trans > 0.0:
		trans -= delta
		body.modulate.a = 0.35 if int(trans * 12.0) % 2 == 0 else 1.0
		if trans <= 0.0:
			body.modulate.a = 1.0
			_radial_burst(16)
		return
	if tp_state == 1:
		tp_t += delta
		queue_redraw()
		if not ghost:
			body.scale = Vector2.ONE * (1.0 + 0.06 * sin(tp_t * 30.0))
		if tp_t >= 0.8 and not ghost:
			ghost = true
			body.visible = false
			body.scale = Vector2.ONE
			set_deferred("monitorable", false)
			if player.game: player.game._explode(global_position, color, 30.0)
		if tp_t >= 1.3:
			global_position = tp_target
			reset_physics_interpolation()
			ghost = false
			body.set_deferred("visible", true)
			set_deferred("monitorable", true)
			if player.game: player.game._explode(global_position, color, 30.0)
			tp_state = 0
			tp_cd = 4.0 if phase >= 4 else 6.0
			boss_state = 0
			boss_t = 0.0
			shoot_cd = 1.0
			queue_redraw()
		return
	tp_cd -= delta
	if tp_cd <= 0.0:
		_start_teleport()
		return
	match phase:
		0: _boss_triangle(d, dist, delta)
		1: _boss_square(d, dist, delta)
		2: _boss_pentagon(d, dist, delta)
		3: _boss_golden(d, dist, delta)
		4: _boss_spiral(d, dist, delta)

func _start_teleport():
	tp_state = 1
	tp_t = 0.0
	tp_target = global_position
	for i in 30:
		var p = Vector2(randf_range(Game.ARENA.position.x + 80.0, Game.ARENA.end.x - 80.0), randf_range(Game.ARENA.position.y + 80.0, Game.ARENA.end.y - 80.0))
		if p.distance_to(player.global_position) >= 300.0:
			tp_target = p
			break

func _limit_phase_check():
	var f = hp / max_hp
	var ph = 0
	if f <= 0.30: ph = 4
	elif f <= 0.45: ph = 3
	elif f <= 0.60: ph = 2
	elif f <= 0.80: ph = 1
	if ph != phase:
		phase = ph
		trans = 1.0
		boss_state = 0
		boss_t = 0.0
		shoot_cd = 1.0
		helpers.clear()
		match phase:
			0: sides = 3; color = Color("E8590C"); speed = 100.0
			1: sides = 4; color = Color("D9A400"); speed = 70.0
			2: sides = 5; color = Color("7B3FBF"); speed = 50.0
			3: sides = 6; color = Color("D62828"); speed = 45.0
			4: sides = 0; speed = 45.0
		if phase < 4: _build_shape()
		if player and player.game and player.game.hud:
			player.game.hud.banner(PHASE_NAMES[phase])
	if phase == 4:
		var n = clampi(7 + int((0.30 - f) / 0.30 * 41.0), 7, 48)
		if n != sides:
			sides = n
			color = Color("2E9E44") if n == 7 else Color.from_hsv(fposmod(0.33 + float(n - 7) * 0.037, 1.0), 0.65, 0.8)
			_build_shape()

func _boss_spiral(d: Vector2, dist: float, delta: float):
	if dist > 350.0: global_position += d.normalized() * speed * delta
	elif dist < 200.0: global_position -= d.normalized() * speed * 0.8 * delta
	shoot_cd -= delta
	if shoot_cd <= 0.0:
		var t = clampf(float(sides - 7) / 41.0, 0.0, 1.0)
		shoot_cd = lerpf(1.0, 0.35, t)
		var cnt = 9 + int(t * 17.0) + randi_range(-1, 1)
		if player.game:
			for i in cnt:
				var a = d.angle() + TAU * float(i) / float(cnt)
				if i > 0: a += randf_range(-0.09, 0.09)
				player.game.add_enemy_bullet(global_position, Vector2.from_angle(a), bullet_damage)

func _orange_move(d: Vector2, dist: float, delta: float):
	match lunge_state:
		0:
			if dist > 1.0:
				global_position += d.normalized() * speed * delta
			lunge_cd -= delta
			if lunge_cd <= 0.0 and dist < 380.0 and dist > 90.0:
				lunge_state = 1
				lunge_t = 0.0
				lunge_dir = d.normalized()
		1:
			lunge_t += delta
			if lunge_t < 0.25:
				lunge_dir = d.normalized()
			fill.color = color.lerp(Color.WHITE, 0.55) if int(lunge_t * 20.0) % 2 == 0 else color
			if lunge_t >= 0.4:
				lunge_state = 2
				lunge_t = 0.0
				fill.color = color
		2:
			lunge_t += delta
			global_position += lunge_dir * 520.0 * delta
			global_position = global_position.clamp(Game.ARENA.position + Vector2(30, 30), Game.ARENA.end - Vector2(30, 30))
			if lunge_t >= 0.22:
				lunge_state = 0
				lunge_cd = randf_range(3.0, 4.0)

func _radial_burst(n: int):
	if not (player and player.game):
		return
	var a0 := randf() * TAU
	for i in n:
		player.game.add_enemy_bullet(global_position, Vector2.from_angle(a0 + TAU * float(i) / float(n)), bullet_damage)

func _golden_fan(base: float, count: int):
	if not (player and player.game):
		return
	var step = deg_to_rad(randf_range(12.0, 24.0))
	var k = randi() % count
	for i in count:
		var a = base + float(i - k) * step
		if i != k:
			a += randf_range(-0.06, 0.06)
		player.game.add_enemy_bullet(global_position, Vector2.from_angle(a), bullet_damage)
