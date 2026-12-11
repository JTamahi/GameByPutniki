extends Area2D

var dir := Vector2.RIGHT
var speed := 620.0
var damage := 10.0
var pierce := 0
var crit := false
var life := 1.4
var hit_ids := {}
var sym := 0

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
	sym = randi() % 4

func _physics_process(delta):
	global_position += dir * speed * delta
	life -= delta
	if life <= 0: queue_free()
	if not Game.ARENA.grow(60).has_point(global_position): queue_free()

func _on_area_entered(area):
	if (area.is_in_group("enemy") or area.is_in_group("cell")) and area.has_method("take_damage"):
		var id = area.get_instance_id()
		if hit_ids.has(id): return
		hit_ids[id] = true
		area.take_damage(damage * (2.0 if crit else 1.0), crit)
		if pierce > 0: pierce -= 1
		else: queue_free()

func _draw():
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	if crit:
		var gold = Color("F2B705")
		var legs = [PackedVector2Array([Vector2(-7, -4), Vector2(7, -4)]), PackedVector2Array([Vector2(-3, -4), Vector2(-3, 7)]), PackedVector2Array([Vector2(3, -4), Vector2(3, 6), Vector2(5, 7)])]
		for p in legs: draw_polyline(p, Color.BLACK, 5.0)
		for p in legs: draw_polyline(p, gold, 2.5)
		return
	var ink = Color("1F2A6B")
	var parts = []
	match sym:
		0: parts = [PackedVector2Array([Vector2(-6, 0), Vector2(6, 0)]), PackedVector2Array([Vector2(0, -6), Vector2(0, 6)])]
		1: parts = [PackedVector2Array([Vector2(-5, -5), Vector2(5, 5)]), PackedVector2Array([Vector2(-5, 5), Vector2(5, -5)])]
		2: parts = [PackedVector2Array([Vector2(5, -6), Vector2(-5, -6), Vector2(1, 0), Vector2(-5, 6), Vector2(5, 6)])]
		3: parts = [PackedVector2Array([Vector2(3, -7), Vector2(1, -6), Vector2(0, -3), Vector2(0, 3), Vector2(-1, 6), Vector2(-3, 7)])]
	for p in parts: draw_polyline(p, ink, 2.2)
