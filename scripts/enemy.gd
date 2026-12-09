extends Area2D

signal killed(enemy, xp, credits)

var kind := "grunt"
var hp := 20.0
var max_hp := 20.0
var speed := 90.0
var damage := 10.0
var xp := 1
var credits := 1
var radius := 16.0
var color := UI.RED
var hit_flash := 0.0
var player
var col: CollisionShape2D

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

func setup(k: String, wave: int, diff: float):
	kind = k
	var w = 1.0 + float(wave) * 0.12
	match k:
		"grunt": hp = 18 * w; speed = 85 + wave * 2; damage = 8; xp = 1; credits = 1; radius = 14; color = UI.RED
		"chaser": hp = 12 * w; speed = 150 + wave * 3; damage = 6; xp = 1; credits = 1; radius = 11; color = UI.MAGENTA
		"tank": hp = 60 * w; speed = 55; damage = 16; xp = 3; credits = 3; radius = 22; color = UI.AMBER
		"boss": hp = 420 * w; speed = 60; damage = 24; xp = 20; credits = 30; radius = 44; color = UI.VIOLET
	hp *= diff; max_hp = hp; damage *= diff
	col.shape.radius = radius

func _physics_process(delta):
	if player and is_instance_valid(player):
		var d = player.global_position - global_position
		var dist = d.length()
		if dist > 1:
			global_position += d.normalized() * speed * delta
			rotation = d.angle()
		if dist < radius + 16:
			player.take_damage(damage)
	hit_flash = maxf(0, hit_flash - delta)
	queue_redraw()

func take_damage(amount: float, crit := false):
	hp -= amount
	hit_flash = 0.1
	if hp <= 0:
		Sfx.play("boom", 1.0 if kind == "boss" else 0.6)
		killed.emit(self, xp, credits)
		queue_free()
	else:
		Sfx.play("hit", 0.35)

func _draw():
	var c = Color.WHITE if hit_flash > 0 else color
	var n = 8 if kind == "boss" else (6 if kind == "tank" else (3 if kind == "chaser" else 5))
	var pts = PackedVector2Array()
	for i in n:
		var a = TAU * float(i) / n
		var r = radius * (0.85 + 0.15 * sin(a * 3))
		pts.append(Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, c)
	for i in n:
		draw_line(pts[i], pts[(i + 1) % n], UI.ca(Color.WHITE, 0.5), 1.5)
	if kind == "boss" or hp < max_hp:
		draw_rect(Rect2(-radius, -radius - 8, radius * 2, 4), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(-radius, -radius - 8, radius * 2 * (hp / max_hp), 4), UI.GREEN)
