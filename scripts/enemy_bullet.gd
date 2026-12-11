extends Node2D

var dir := Vector2.RIGHT
var speed := 380.0
var damage := 8.0
var player
var life := 3.0

func _ready():
	add_to_group("enemy_bullet")
	rotation = dir.angle()
	var pts = PackedVector2Array([Vector2(9, 0), Vector2(-6, 6), Vector2(-6, -6)])
	var fill = Polygon2D.new()
	fill.polygon = pts
	fill.color = Color("D62828")
	add_child(fill)
	var outline = Line2D.new()
	outline.points = pts
	outline.closed = true
	outline.width = 1.5
	outline.default_color = Color.BLACK
	add_child(outline)

func _physics_process(delta):
	global_position += dir * speed * delta
	life -= delta
	if life <= 0 or not Game.ARENA.grow(40).has_point(global_position):
		queue_free()
		return
	for c in get_tree().get_nodes_in_group("cell"):
		if c.rect.has_point(global_position):
			queue_free()
			return
	if player and is_instance_valid(player):
		if global_position.distance_to(player.global_position) < 18.0:
			player.take_damage(damage)
			queue_free()
