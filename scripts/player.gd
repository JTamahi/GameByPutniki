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
	velocity = dir * speed
	move_and_slide()
	position = position.clamp(Game.ARENA.position + Vector2(20, 20), Game.ARENA.end - Vector2(20, 20))
	if dir.length() > 0.05:
		facing = dir.normalized()
		rotation = facing.angle()
		trail.emitting = true
	else:
		trail.emitting = false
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
	Sfx.play("laser", 0.5, randf_range(0.95, 1.05))

func take_damage(amount: float):
	if invuln > 0: return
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

func _draw():
	var glow = PackedVector2Array([Vector2(26, 0), Vector2(-18, 16), Vector2(-10, 0), Vector2(-18, -16)])
	draw_colored_polygon(glow, UI.ca(UI.CYAN, 0.18))
	var body = PackedVector2Array([Vector2(20, 0), Vector2(-14, 12), Vector2(-8, 0), Vector2(-14, -12)])
	draw_colored_polygon(body, UI.CYAN)
	draw_circle(Vector2(2, 0), 4, Color.WHITE)
	if invuln > 0 and int(invuln * 20) % 2 == 0:
		draw_arc(Vector2.ZERO, 22, 0, TAU, 24, UI.ca(UI.RED, 0.8), 2)
