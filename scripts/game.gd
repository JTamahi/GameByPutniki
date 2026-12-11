extends Node2D

var player
var camera: Camera2D
var enemies_root: Node2D
var bullets_root: Node2D
var pickups_root: Node2D
var hud
var wave := 0
var score := 0
var xp := 0
var level := 1
var xp_next := 5
var run_credits := 0
var kills := 0
var alive_enemies := 0
var spawning := false
var spawn_timer := 0.0
var spawn_interval := 1.0
var to_spawn := 0
var between_waves := 0.0
var running := false
var paused := false
var shake_amt := 0.0
var time := 0.0
var diff := 1.0
var rng = RandomNumberGenerator.new()
var stats := {}
var victory_shown := false

var enemy_scene = preload("res://scenes/Enemy.tscn")
var pickup_scene = preload("res://scenes/Pickup.tscn")
var player_scene = preload("res://scenes/Player.tscn")
var hud_scene = preload("res://scenes/HUD.tscn")

func _ready():
	rng.randomize()
	diff = [0.8, 1.0, 1.3][int(Game.settings.difficulty)]
	_build_world()
	_init_stats()
	_spawn_player()
	camera.global_position = player.global_position
	camera.reset_smoothing()
	camera.reset_physics_interpolation.call_deferred()
	hud = hud_scene.instantiate()
	add_child(hud)
	hud.game = self
	hud.set_hp(player.hp, player.max_hp)
	_start_wave(1)
	running = true

func _build_world():
	var sf = Node2D.new()
	sf.set_script(preload("res://scripts/map.gd"))
	add_child(sf)
	enemies_root = Node2D.new(); add_child(enemies_root)
	pickups_root = Node2D.new(); add_child(pickups_root)
	bullets_root = Node2D.new(); add_child(bullets_root)
	camera = Camera2D.new()
	camera.position = Game.ARENA.get_center()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8
	camera.limit_left = int(Game.ARENA.position.x)
	camera.limit_top = int(Game.ARENA.position.y)
	camera.limit_right = int(Game.ARENA.end.x)
	camera.limit_bottom = int(Game.ARENA.end.y)
	add_child(camera)
	camera.make_current()

func _init_stats():
	var p = Game.perm
	stats = {
		"hp": 100 + p.hp * 20,
		"speed": 260 + p.speed * 18,
		"damage": 10 + p.damage * 3,
		"fire_interval": maxf(0.12, 0.45 - p.firerate * 0.05),
		"multishot": 1, "pierce": 0, "crit": 0.05,
		"magnet": 140 + p.magnet * 30,
		"bullet_speed": 620,
		"luck": 1.0 + p.luck * 0.15,
	}

func _spawn_player():
	player = player_scene.instantiate()
	add_child(player)
	player.global_position = Game.ARENA.get_center()
	player.game = self
	player.setup(stats)
	player.died.connect(_on_player_died)
	player.hp_changed.connect(_on_hp_changed)

func _physics_process(_delta):
	if not running or paused: return
	if player and is_instance_valid(player):
		camera.global_position = player.global_position

func _process(delta):
	if not running or paused: return
	time += delta
	if shake_amt > 0:
		shake_amt = maxf(0, shake_amt - delta * 30)
		camera.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake_amt
	else:
		camera.offset = Vector2.ZERO
	if spawning:
		spawn_timer -= delta
		if spawn_timer <= 0 and to_spawn > 0:
			_spawn_enemy()
			to_spawn -= 1
			spawn_timer = spawn_interval
		if to_spawn <= 0: spawning = false
	if not spawning and to_spawn <= 0 and alive_enemies <= 0 and between_waves <= 0:
		_wave_complete()
	if between_waves > 0:
		between_waves -= delta
		if between_waves <= 0:
			_start_wave(wave + 1)
	if hud: hud.update_hud()

func _start_wave(n: int):
	wave = n
	var base = 6 + n * 3
	to_spawn = base
	spawn_interval = maxf(0.25, 1.1 - n * 0.06)
	spawning = true
	spawn_timer = 0.3
	if n % 5 == 0:
		to_spawn = int(base * 0.5)
		_spawn_boss()
	if hud: hud.banner("ВОЛНА %d" % n)
	Sfx.play("click", 0.6)

func _spawn_boss():
	var e = enemy_scene.instantiate()
	enemies_root.add_child(e)
	e.player = player
	e.setup("boss", wave, diff)
	e.global_position = _spawn_pos()
	e.killed.connect(_on_enemy_killed)
	alive_enemies += 1

func _spawn_enemy():
	if alive_enemies > 70:
		to_spawn = 0
		return
	var e = enemy_scene.instantiate()
	enemies_root.add_child(e)
	var r = rng.randf()
	var kind = "grunt"
	if wave >= 2 and r < 0.3: kind = "chaser"
	if wave >= 3 and r > 0.8: kind = "tank"
	e.player = player
	e.setup(kind, wave, diff)
	e.global_position = _spawn_pos()
	e.killed.connect(_on_enemy_killed)
	alive_enemies += 1

func _spawn_pos() -> Vector2:
	var a = rng.randf() * TAU
	var dist = rng.randf_range(520, 720)
	var p = player.global_position + Vector2(cos(a), sin(a)) * dist
	p.x = clampf(p.x, Game.ARENA.position.x + 30, Game.ARENA.end.x - 30)
	p.y = clampf(p.y, Game.ARENA.position.y + 30, Game.ARENA.end.y - 30)
	return p

func _on_enemy_killed(enemy, expc, cred):
	alive_enemies -= 1
	kills += 1
	score += 10 * expc
	if enemy.kind == "boss": score += 200
	var pk = pickup_scene.instantiate()
	pickups_root.add_child(pk)
	pk.global_position = enemy.global_position
	pk.player = player
	pk.value = expc
	_explode(enemy.global_position, enemy.color, enemy.radius)
	shake(14.0 if enemy.kind == "boss" else 2.0)

func collect_core(v: int):
	xp += v
	run_credits += int(ceil(v * stats.luck))
	score += 5 * v
	if xp >= xp_next:
		xp -= xp_next
		level += 1
		xp_next = int(xp_next * 1.35) + 2
		_level_up()

func _level_up():
	Sfx.play("level", 0.8)
	var choices = _pick_upgrades(3)
	paused = true
	get_tree().paused = true
	if hud: hud.show_level_up(choices, level)

func _pick_upgrades(n: int) -> Array:
	var pool = [
		{"id":"dmg", "name":"Урон +25%", "desc":"+25% к урону снарядов"},
		{"id":"rate", "name":"Скорострельность", "desc":"-12% задержка выстрела"},
		{"id":"multi", "name":"Двойной выстрел", "desc":"+1 снаряд"},
		{"id":"speed", "name":"Ускорение", "desc":"+12% скорость героя"},
		{"id":"hp", "name":"Устойчивость", "desc":"+25 макс. HP и лечение"},
		{"id":"magnet", "name":"Магнит", "desc":"+40 радиус сбора"},
		{"id":"pierce", "name":"Пробитие", "desc":"Снаряды пробивают +1 врага"},
		{"id":"crit", "name":"Крит. шанс", "desc":"+10% шанс x2 урона"},
	]
	pool.shuffle()
	return pool.slice(0, n)

func apply_upgrade(id: String):
	match id:
		"dmg": stats.damage *= 1.25
		"rate": stats.fire_interval = maxf(0.1, stats.fire_interval * 0.88)
		"multi": stats.multishot += 1
		"speed": stats.speed *= 1.12
		"hp": stats.hp += 25; player.max_hp = stats.hp; player.heal(25)
		"magnet": stats.magnet += 40; player.magnet = stats.magnet
		"pierce": stats.pierce += 1
		"crit": stats.crit = minf(0.6, stats.crit + 0.10)
	player.damage = stats.damage
	player.fire_interval = stats.fire_interval
	player.multishot = stats.multishot
	player.speed = stats.speed
	player.pierce = stats.pierce
	player.crit = stats.crit
	paused = false
	get_tree().paused = false
	if hud: hud.hide_level_up()

func _wave_complete():
	if wave >= 10 and not victory_shown:
		victory_shown = true
		score += 500
		if hud: hud.banner("ПРЕДЕЛ ДОСТИГНУТ! +500")
		Sfx.play("win", 0.9)
	else:
		if hud: hud.banner("Волна %d пройдена" % wave)
	between_waves = 2.5

func add_bullet(b):
	bullets_root.add_child(b)

func shake(amt: float):
	if Game.settings.shake:
		shake_amt = maxf(shake_amt, amt)

func _explode(pos: Vector2, color: Color, r: float):
	var p = CPUParticles2D.new()
	p.global_position = pos
	p.amount = int(clampf(r, 8, 40))
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector2.ZERO
	p.spread = 180
	p.initial_velocity_min = 60
	p.initial_velocity_max = 220
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 2
	p.scale_amount_max = 4
	p.color = color
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.7).timeout.connect(p.queue_free)

func _on_hp_changed(hp, maxhp):
	if hud: hud.set_hp(hp, maxhp)

func _on_player_died():
	running = false
	Sfx.play("over", 0.9)
	_explode(player.global_position, UI.CYAN, 30)
	player.queue_free()
	Game.record_run(score, wave, run_credits)
	get_tree().paused = false
	get_tree().create_timer(1.0).timeout.connect(func(): get_tree().change_scene_to_file("res://scenes/GameOver.tscn"))

func toggle_pause():
	if not running: return
	paused = !paused
	get_tree().paused = paused
	if hud: hud.show_pause(paused)

func quit_to_menu():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
