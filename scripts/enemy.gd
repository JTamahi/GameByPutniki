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
	var w = 1.0 + float(wave) * 0.12
	match k:
		"square": hp = 18 * w; speed = 110; damage = 8; xp = 1; credits = 1; radius = 20; color = Color("D9A400"); sides = 4
		"tri_orange": hp = 15 * w; speed = 130; damage = 8; xp = 1; credits = 1; radius = 20; color = Color("E8590C"); sides = 3
		"tri_pink": hp = 12 * w; speed = 300; damage = 6; xp = 1; credits = 1; radius = 10; color = Color("FFB6D5"); sides = 3
		"pentagon": hp = 70 * w; speed = 65; damage = 16; xp = 4; credits = 4; radius = 33; color = Color("7B3FBF"); sides = 5
		"hexagon": hp = 70 * w; speed = 65; damage = 12; xp = 6; credits = 6; radius = 33; color = Color("D62828"); sides = 6
		"boss": hp = 420 * w; speed = 75; damage = 24; xp = 20; credits = 30; radius = 50; color = UI.VIOLET; sides = 8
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
		body.rotation = d.angle()
		if contact_cd <= 0:
			if kind == "hexagon":
				_ranged_move(d, dist, delta)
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
	hp -= amount
	hp_changed.emit(hp, max_hp)
	hit_flash = 0.1
	queue_redraw()
	if hp <= 0:
		Sfx.play("boom", 1.0 if kind == "boss" else 0.6)
		killed.emit(self, xp, credits)
		queue_free()
	else:
		Sfx.play("hit", 0.35)

func _draw():
	if kind == "boss" or hp < max_hp:
		var y = -radius - 10
		draw_rect(Rect2(-radius, y, radius * 2, 4), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(-radius, y, radius * 2 * clampf(hp / max_hp, 0.0, 1.0), 4), UI.GREEN)
