extends CharacterBody2D

signal died
signal hp_changed(hp, maxhp)

var max_hp := 100.0
var hp := 100.0
var speed := 260.0
var damage := 10.0
var fire_interval := 0.45
var bullet_speed := 620.0
var multishot := 1
var pierce := 0
var crit := 0.05
var magnet := 140.0
var fire_cd := 0.0
var invuln := 0.0
var tilt := 0.0
var walk_t := 0.0
var bob_amt := 0.0
var facing := Vector2.RIGHT
var trail: CPUParticles2D
var game
var bullet_scene = preload("res://scenes/Bullet.tscn")

func _ready():
	collision_layer = 1
	collision_mask = 0
	add_to_group("player")
	var cs = CollisionShape2D.new()
	var sh = CircleShape2D.new(); sh.radius = 16
	cs.shape = sh
	add_child(cs)
	trail = CPUParticles2D.new()
	trail.amount = 24; trail.lifetime = 0.4; trail.local_coords = false
	trail.direction = Vector2.LEFT; trail.spread = 20
	trail.initial_velocity_min = 40; trail.initial_velocity_max = 90
	trail.scale_amount_min = 1.5; trail.scale_amount_max = 3.5
	trail.gravity = Vector2.ZERO
	trail.color = UI.ca(UI.CYAN, 0.7)
	add_child(trail)

func setup(stats: Dictionary):
	max_hp = stats.hp; hp = max_hp
	speed = stats.speed; damage = stats.damage
	fire_interval = stats.fire_interval; multishot = stats.multishot
	pierce = stats.pierce; crit = stats.crit
	magnet = stats.magnet; bullet_speed = stats.bullet_speed
	hp_changed.emit(hp, max_hp)

func _physics_process(delta):
	var kb = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): kb.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): kb.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): kb.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): kb.y += 1
	var joy = Vector2.ZERO
	var j = get_tree().get_first_node_in_group("joystick")
	if j: joy = j.output
	var dir = (kb + joy).limit_length(1.0)
	velocity = velocity.move_toward(dir * speed, speed * 8.0 * delta)
	move_and_slide()
	position = position.clamp(Game.ARENA.position + Vector2(20, 20), Game.ARENA.end - Vector2(20, 20))
	var target_tilt = clampf(dir.x, -1.0, 1.0) * 0.2
	tilt = lerp_angle(tilt, target_tilt, 1.0 - exp(-10.0 * delta))
	rotation = tilt
	bob_amt = lerpf(bob_amt, dir.length(), 1.0 - exp(-10.0 * delta))
	if dir.length() > 0.05:
		facing = dir.normalized()
		walk_t += delta * 14.0
		trail.emitting = true
	else:
		trail.emitting = false
	trail.direction = (-facing).rotated(-rotation)
	invuln = maxf(0, invuln - delta)
	fire_cd -= delta
	if fire_cd <= 0:
		var target = _nearest_enemy()
		if target:
			_shoot(target)
			fire_cd = fire_interval
	queue_redraw()

func _nearest_enemy():
	var best = null; var bd = 1e9
	for e in get_tree().get_nodes_in_group("enemy"):
		var d = global_position.distance_squared_to(e.global_position)
		if d < bd: bd = d; best = e
	if best and bd < 700 * 700: return best
	return null

func _shoot(target):
	var base = (target.global_position - global_position).normalized()
	for i in multishot:
		var off = 0.0
		if multishot > 1: off = (float(i) - (multishot - 1) / 2.0) * 0.12
		var d = base.rotated(off)
		var b = bullet_scene.instantiate()
		b.global_position = global_position + d * 22
		b.dir = d; b.speed = bullet_speed; b.damage = damage
		b.pierce = pierce; b.crit = randf() < crit
		game.add_bullet(b)
		game.shots += 1
	Sfx.play("laser", 0.5, randf_range(0.95, 1.05))

func take_damage(amount: float):
	if invuln > 0: return
	if game: game.dmg_taken += amount
	hp -= amount
	invuln = 0.5
	hp_changed.emit(hp, max_hp)
	Sfx.play("hurt", 0.7)
	if game: game.shake(6.0)
	if hp <= 0:
		hp = 0
		hp_changed.emit(hp, max_hp)
		died.emit()

func heal(n: float):
	hp = minf(max_hp, hp + n)
	hp_changed.emit(hp, max_hp)

func _bez(a: Vector2, b: Vector2, c: Vector2, n := 18) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var t = float(i) / (n - 1)
		pts.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return pts

func _stroke(pts: PackedVector2Array, w0: float, w1: float, col: Color):
	var left = PackedVector2Array()
	var right = PackedVector2Array()
	var n = pts.size()
	for i in n:
		var tg = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		var nr = Vector2(-tg.y, tg.x).normalized()
		var w = lerpf(w0, w1, float(i) / (n - 1)) * 0.5
		left.append(pts[i] + nr * w)
		right.append(pts[i] - nr * w)
	right.reverse()
	draw_colored_polygon(left + right, col)
	draw_circle(pts[0], w0 * 0.5, col)
	draw_circle(pts[n - 1], w1 * 0.5, col)

func _pi_parts(col: Color):
	var bar = PackedVector2Array([Vector2(38, -24), Vector2(-18, -24)]) + _bez(Vector2(-18, -24), Vector2(-36, -24), Vector2(-39, -5), 20)
	_stroke(bar, 11, 9, col)
	_stroke(_bez(Vector2(-11, -22), Vector2(-8, 24), Vector2(-24, 34), 24), 11, 16, col)
	_stroke(_bez(Vector2(17, -22), Vector2(13, 28), Vector2(24, 36), 24), 12, 10, col)
	_stroke(_bez(Vector2(24, 36), Vector2(33, 38), Vector2(34, 27), 14), 10, 6, col)

func _draw():
	var k := 0.5
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(k, k))
	var a = 0.4 if (invuln > 0 and int(invuln * 20) % 2 == 0) else 1.0
	_pi_parts(Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
