extends Area2D

var value := 1
var player
var vel := Vector2.ZERO
var t := 0.0

func _ready():
	collision_layer = 8
	collision_mask = 1
	monitoring = true
	set_deferred("monitorable", false)
	var cs = CollisionShape2D.new()
	var sh = CircleShape2D.new(); sh.radius = 12
	cs.shape = sh
	add_child.call_deferred(cs)
	body_entered.connect(_on_body_entered)
	var rng = RandomNumberGenerator.new(); rng.randomize()
	vel = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 60

func _physics_process(delta):
	t += delta
	if player and is_instance_valid(player):
		var d = player.global_position - global_position
		if d.length() < player.magnet:
			vel = vel.lerp(d.normalized() * 420, 0.2)
		else:
			vel = vel.lerp(Vector2.ZERO, 0.05)
	global_position += vel * delta
	queue_redraw()

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.game: body.game.collect_core(value)
		Sfx.play("pickup", 0.5, randf_range(0.9, 1.2))
		queue_free()

func _draw():
	var bob = sin(t * 4) * 2
	var pts = PackedVector2Array([Vector2(0, -9 + bob), Vector2(7, bob), Vector2(0, 9 + bob), Vector2(-7, bob)])
	draw_colored_polygon(pts, UI.ca(UI.GREEN, 0.3))
	var pts2 = PackedVector2Array([Vector2(0, -6 + bob), Vector2(4.5, bob), Vector2(0, 6 + bob), Vector2(-4.5, bob)])
	draw_colored_polygon(pts2, UI.GREEN)
