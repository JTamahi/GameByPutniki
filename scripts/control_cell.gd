extends Area2D

const SIZE := 80.0
var state := 0
var t := 0.0
var hp := 3
var life := 7.0
var dmg := 15.0
var player
var rect := Rect2()
var hit_t := 0.0
var touch_cd := 0.0

func _ready():
	add_to_group("cell_any")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = false
	rect = Rect2(position - Vector2(SIZE, SIZE) * 0.5, Vector2(SIZE, SIZE))
	var cs = CollisionShape2D.new()
	var sh = RectangleShape2D.new()
	sh.size = Vector2(SIZE, SIZE)
	cs.shape = sh
	add_child(cs)

func _physics_process(delta):
	t += delta
	hit_t = maxf(0.0, hit_t - delta)
	if state == 0:
		if t >= 0.75: _burst()
	else:
		life -= delta
		touch_cd = maxf(0.0, touch_cd - delta)
		if touch_cd <= 0.0 and player and is_instance_valid(player) and rect.grow(16.0).has_point(player.global_position):
			player.take_damage(dmg)
			touch_cd = 1.0
		if life <= 0.0:
			queue_free()
			return
	queue_redraw()

func _burst():
	if player and is_instance_valid(player) and rect.grow(16.0).has_point(player.global_position):
		player.take_damage(dmg)
		queue_free()
		return
	state = 1
	hp = 3 + randi() % 2
	life = randf_range(5.0, 10.0)
	set_deferred("monitorable", true)
	add_to_group("cell")
	var wall = StaticBody2D.new()
	wall.collision_layer = 8
	wall.collision_mask = 0
	var ws = CollisionShape2D.new()
	var wsh = RectangleShape2D.new()
	wsh.size = Vector2(SIZE, SIZE)
	ws.shape = wsh
	wall.add_child(ws)
	add_child.call_deferred(wall)

func take_damage(_amount: float, _crit := false):
	if state != 1: return
	hp -= 1
	hit_t = 0.1
	Sfx.play("hit", 0.3)
	if hp <= 0: queue_free()

func _draw():
	var r = Rect2(-SIZE * 0.5, -SIZE * 0.5, SIZE, SIZE)
	if state == 0:
		var a = 0.18 + 0.32 * float(int(t * 8.0) % 2)
		draw_rect(r, Color(0.9, 0.1, 0.1, a))
		draw_rect(r, Color(0.85, 0.1, 0.1, 0.9), false, 3.0)
		return
	if life < 1.0 and int(life * 10.0) % 2 == 0: return
	var fill = Color(1, 1, 1, 0.9) if hit_t > 0.0 else Color(0.85, 0.64, 0.0, 0.35)
	var ink = Color("1A2B5C")
	draw_rect(r, fill)
	draw_rect(r, ink, false, 3.0)
	if hp <= 2: draw_line(Vector2(-30, -30), Vector2(-4, 2), ink, 2.0)
	if hp <= 1: draw_line(Vector2(30, -26), Vector2(6, 8), ink, 2.0)
