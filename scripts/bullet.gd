extends Area2D

var dir := Vector2.RIGHT
var speed := 620.0
var damage := 10.0
var pierce := 0
var crit := false
var life := 1.4
var hit_ids := {}

func _ready():
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = false
	var cs = CollisionShape2D.new()
	var sh = CircleShape2D.new(); sh.radius = 6
	cs.shape = sh
	add_child(cs)
	area_entered.connect(_on_area_entered)
	rotation = dir.angle()

func _physics_process(delta):
	global_position += dir * speed * delta
	life -= delta
	if life <= 0: queue_free()
	if not Game.ARENA.grow(60).has_point(global_position): queue_free()

func _on_area_entered(area):
	if area.is_in_group("enemy") and area.has_method("take_damage"):
		var id = area.get_instance_id()
		if hit_ids.has(id): return
		hit_ids[id] = true
		area.take_damage(damage * (2.0 if crit else 1.0), crit)
		if pierce > 0: pierce -= 1
		else: queue_free()

func _draw():
	var c = UI.AMBER if crit else UI.CYAN
	draw_circle(Vector2.ZERO, 7, UI.ca(c, 0.25))
	draw_circle(Vector2.ZERO, 4, c)
	draw_circle(Vector2.ZERO, 2, Color.WHITE)
