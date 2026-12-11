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
var dead := false
var turn_speed := 7.0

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

func setup(k: String, wave: int, diff: float):
	kind = k
	is_boss = k.begins_with("boss")
	var w = 1.0 + float(wave) * 0.12
	match k:
		"square": hp = 18 * w; speed = 110; damage = 8; xp = 1; credits = 1; radius = 20; color = Color("D9A400"); sides = 4
		"tri_orange": hp = 15 * w; speed = 130; damage = 8; xp = 1; credits = 1; radius = 20; color = Color("E8590C"); sides = 3
		"tri_pink": hp = 12 * w; speed = 300; damage = 6; xp = 1; credits = 1; radius = 10; color = Color("FFB6D5"); sides = 3
		"pentagon": hp = 70 * w; speed = 65; damage = 16; xp = 4; credits = 4; radius = 33; color = Color("7B3FBF"); sides = 5
		"hexagon": hp = 70 * w; speed = 65; damage = 12; xp = 6; credits = 6; radius = 33; color = Color("D62828"); sides = 6
		"boss_triangle": hp = 800; speed = 100; damage = 24; xp = 20; credits = 30; radius = 48; color = Color("E8590C"); sides = 3
		"boss_pentagon": hp = 1000; speed = 50; damage = 24; xp = 25; credits = 40; radius = 60; color = Color("7B3FBF"); sides = 5
		"boss_golden": hp = 1200; speed = 45; damage = 20; xp = 30; credits = 50; radius = 60; color = Color("D62828"); sides = 6
		"boss_square": hp = 900; speed = 70; damage = 24; xp = 20; credits = 30; radius = 48; color = Color("D9A400"); sides = 4
	hp *= diff; max_hp = hp; damage *= diff
	bullet_damage = 8.0 * diff
	col.shape.radius = radius
	_build_shape()

func _build_shape():
	var pts = PackedVector2Array()
	var a0 = PI / 4.0 if sides == 4 else 0.0
	for i in sides:
		var a = a0 + TAU * float(i) / float(sides)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	fill.polygon = pts
	fill.color = color
	outline.points = pts
	outline.width = OUTLINE.get(kind, 2.0)

func _physics_process(delta):
	if contact_cd > 0:
		contact_cd -= delta
	if player and is_instance_valid(player):
		var d = player.global_position - global_position
		var dist = d.length()
		var target_ang = d.angle()
		if kind == "boss_triangle" and (boss_state == 1 or boss_state == 2):
			target_ang = dash_dir.angle()
		if is_boss:
			body.rotation = lerp_angle(body.rotation, target_ang, 1.0 - exp(-turn_speed * delta))
		else:
			body.rotation = target_ang
		if contact_cd <= 0:
			if kind == "hexagon":
				_ranged_move(d, dist, delta)
			elif is_boss:
				_boss_move(d, dist, delta)
			elif dist > 1:
				global_position += d.normalized() * speed * delta
			if dist < radius + 16:
				player.take_damage(damage)
				contact_cd = 0.6
				global_position -= d.normalized() * 30.0
	if hit_flash > 0:
		hit_flash = maxf(0, hit_flash - delta)
		if not flashing:
			flashing = true
			fill.color = Color.WHITE
	elif flashing:
		flashing = false
		fill.color = color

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
	if is_boss:
		if kind == "boss_triangle" and boss_state == 1:
			draw_line(Vector2.ZERO, dash_dir * 520.0, Color(0.85, 0.1, 0.1, 0.7), 3.0)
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

func _boss_triangle(d: Vector2, dist: float, delta: float):
	boss_t += delta
	match boss_state:
		0:
			if dist > 1: global_position += d.normalized() * speed * delta
			if boss_t >= 3.0:
				boss_state = 1
				boss_t = 0.0
				dashes = 2 if hp < max_hp * 0.5 else 1
		1:
			if boss_t < 0.5: dash_dir = d.normalized()
			queue_redraw()
			if boss_t >= 0.8:
				boss_state = 2
				boss_t = 0.0
		2:
			queue_redraw()
			global_position += dash_dir * 600.0 * delta
			global_position = global_position.clamp(Game.ARENA.position + Vector2(40, 40), Game.ARENA.end - Vector2(40, 40))
			if boss_t >= 0.6:
				dashes -= 1
				boss_t = 0.0
				boss_state = 1 if dashes > 0 else 3
		3:
			if boss_t >= 1.0:
				boss_state = 0
				boss_t = 0.0

func _boss_pentagon(d: Vector2, dist: float, delta: float):
	if dist > 1: global_position += d.normalized() * speed * delta
	boss_t += delta
	var interval = 3.5 if hp < max_hp * 0.5 else 5.0
	if boss_t >= interval:
		boss_t = 0.0
		helpers = helpers.filter(func(h): return is_instance_valid(h))
		if player.game:
			for i in 5:
				if helpers.size() >= 10: break
				var p = global_position + Vector2.from_angle(body.rotation + TAU * i / 5.0) * radius
				helpers.append(player.game.spawn_helper("tri_orange" if volley % 2 == 0 else "tri_pink", p))
				volley += 1

func _boss_golden(d: Vector2, dist: float, delta: float):
	if dist > 350.0: global_position += d.normalized() * speed * delta
	elif dist < 200.0: global_position -= d.normalized() * speed * 0.8 * delta
	shoot_cd -= delta
	if shoot_cd <= 0:
		shoot_cd = 2.0 if hp < max_hp * 0.5 else 3.0
		var base = d.angle() + deg_to_rad(15.0) * float(volley % 3 - 1)
		volley += 1
		if player.game:
			for i in 6:
				var a = base + deg_to_rad((i - 2.5) * 14.0)
				player.game.add_enemy_bullet(global_position, Vector2.from_angle(a), bullet_damage)

func _boss_square(d: Vector2, dist: float, delta: float):
	if dist > 1: global_position += d.normalized() * speed * delta
	boss_t += delta
	var interval = 4.0 if hp < max_hp * 0.5 else 6.0
	if boss_t >= interval:
		boss_t = 0.0
		if player.game: player.game.spawn_cells(randi_range(6, 10))
