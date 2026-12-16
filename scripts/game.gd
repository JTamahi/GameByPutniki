extends Node2D

const BOSS_WAVE := 5
const MAX_STAGE := 3
const LEVEL_BOSSES = ["boss_square", "boss_golden", "boss_limit"]
const LEVEL_NAMES = ["Контрольная клетка", "Золотое сечение", "Предел"]
const ENDLESS_BOSSES = ["boss_triangle", "boss_square", "boss_pentagon", "boss_golden", "boss_limit"]
const ENDLESS_NAMES = ["Треугольник", "Контрольная клетка", "Пятиугольник", "Золотое сечение", "Предел"]

const FORCE_MOBILE := false
const MOBILE_SCALE := 1.2

@export_enum("endless", "level") var mode := "endless"
@export var stage_id := 1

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
var stage := 1
var stage_done := false
var _resume_boss := false
var _resume_hp := -1.0
const UPG_NAMES = {"dmg": "Урон +25%", "rate": "Скорострельность", "multi": "Двойной выстрел", "speed": "Ускорение", "hp": "Устойчивость", "magnet": "Магнит", "pierce": "Пробитие", "crit": "Крит. шанс"}
var picked := {}
var dmg_dealt := 0.0
var dmg_taken := 0.0
var shots := 0
var crit_hits := 0
var _ramp := 0
var _resuming := false
var boss_alive := false
var trickle_cd := 3.0

var enemy_scene = preload("res://scenes/Enemy.tscn")
var pickup_scene = preload("res://scenes/Pickup.tscn")
var player_scene = preload("res://scenes/Player.tscn")
var hud_scene = preload("res://scenes/HUD.tscn")

func _ready():
	rng.randomize()
	diff = [0.8, 1.0, 1.3][int(Game.settings.difficulty)]
	_build_world()
	_apply_mobile_scale()
	get_window().size_changed.connect(_apply_mobile_scale)
	stage = stage_id if mode == "level" else 1
	_init_stats()
	if Game.carry.get("resume_at_boss", false):
		_resume_boss = true
		stage = int(Game.carry.get("stage", stage))
		score = int(Game.carry.get("score", 0))
		xp = int(Game.carry.get("xp", 0))
		level = int(Game.carry.get("level", 1))
		xp_next = int(Game.carry.get("xp_next", 5))
		run_credits = int(Game.carry.get("run_credits", 0))
		kills = int(Game.carry.get("kills", 0))
		time = float(Game.carry.get("time", 0.0))
		dmg_dealt = float(Game.carry.get("dealt", 0.0))
		dmg_taken = float(Game.carry.get("taken", 0.0))
		shots = int(Game.carry.get("shots", 0))
		crit_hits = int(Game.carry.get("crits", 0))
		picked = Game.carry.get("picked", {}).duplicate()
		stats = Game.carry.get("stats", stats).duplicate()
		_resume_hp = float(Game.carry.get("player_hp", -1.0))
		Game.carry = {}
	_spawn_player()
	if _resume_hp > 0.0 and is_instance_valid(player):
		player.hp = clampf(_resume_hp, 1.0, player.max_hp)
		player.hp_changed.emit(player.hp, player.max_hp)
	camera.global_position = player.global_position
	camera.reset_smoothing()
	camera.reset_physics_interpolation.call_deferred()
	hud = hud_scene.instantiate()
	add_child(hud)
	hud.game = self
	hud.set_hp(player.hp, player.max_hp)
	var arrow_layer = CanvasLayer.new()
	arrow_layer.layer = 3
	var arrow = Node2D.new()
	arrow.set_script(preload("res://scripts/boss_arrow.gd"))
	arrow_layer.add_child(arrow)
	add_child(arrow_layer)
	if _resume_boss:
		_start_wave(BOSS_WAVE)
	else:
		_start_wave(1)
	running = true

func _apply_mobile_scale() -> void:
	if not is_inside_tree():
		return
	var w := get_window()
	var f := 1.0
	if OS.has_feature("mobile") or FORCE_MOBILE:
		var a := float(w.size.x) / maxf(float(w.size.y), 1.0)
		f = clampf(0.55 * a, 1.0, MOBILE_SCALE)
	if absf(w.content_scale_factor - f) > 0.001:
		w.content_scale_factor = f
	if camera:
		camera.zoom = Vector2.ONE / f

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
	camera.zoom = Vector2.ONE / get_window().content_scale_factor

func _init_stats():
	var p = Game.perm
	if mode == "level":
		p = {"damage": 0, "firerate": 0, "hp": 0, "speed": 0, "magnet": 0, "luck": 0}
	stats = {
		"hp": 100 + p.hp * 20,
		"speed": 260 + p.speed * 18,
		"damage": 10 + p.damage * 3,
		"fire_interval": maxf(0.12, 0.45 - p.firerate * 0.05),
		"multishot": 1, "pierce": 0, "crit": 0.05,
		"magnet": 140 + p.magnet * 30,
		"bullet_speed": 1000,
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
	_separate_enemies()

func _separate_enemies():
	var list = enemies_root.get_children()
	var grid := {}
	for e in list:
		var c = Vector2i(floori(e.global_position.x / 100.0), floori(e.global_position.y / 100.0))
		if not grid.has(c): grid[c] = []
		grid[c].append(e)
	for e in list:
		var c = Vector2i(floori(e.global_position.x / 100.0), floori(e.global_position.y / 100.0))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var cell = Vector2i(c.x + dx, c.y + dy)
				if not grid.has(cell): continue
				for o in grid[cell]:
					if o.get_instance_id() <= e.get_instance_id(): continue
					var dv = e.global_position - o.global_position
					var min_d = (e.radius + o.radius) * 0.9
					var dsq = dv.length_squared()
					if dsq >= min_d * min_d: continue
					var dist = sqrt(dsq)
					var dir = dv / dist if dist > 0.01 else Vector2.from_angle(rng.randf() * TAU)
					var push = dir * (min_d - dist) * 0.35
					e.global_position += push
					o.global_position -= push

func _process(delta):
	if not running or paused: return
	camera.zoom = Vector2.ONE / get_window().content_scale_factor
	time += delta
	if shake_amt > 0:
		shake_amt = maxf(0, shake_amt - delta * 30)
		camera.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake_amt
	else:
		camera.offset = Vector2.ZERO
	if spawning:
		spawn_timer -= delta
		if spawn_timer <= 0 and to_spawn > 0:
			if _spawn_enemy():
				to_spawn -= 1
			spawn_timer = spawn_interval
			if to_spawn <= 0: spawning = false
	if boss_alive and not spawning:
		trickle_cd -= delta
		if trickle_cd <= 0.0:
			trickle_cd = randf_range(2.8, 4.2)
			if _regular_count() < 8:
				_spawn_enemy()
	if not spawning and to_spawn <= 0 and alive_enemies <= 0 and _no_enemies() and between_waves <= 0:
		_wave_complete()
	if between_waves > 0:
		between_waves -= delta
		if between_waves <= 0:
			_start_wave(wave + 1)
	if hud: hud.update_hud()

func _regular_count() -> int:
	var c := 0
	for e in enemies_root.get_children():
		if not e.is_boss and not e.is_queued_for_deletion():
			c += 1
	return c

func _start_wave(n: int):
	wave = n
	var base = 8 + int(3.5 * n)
	to_spawn = base
	spawn_interval = maxf(0.2, 1.0 - n * 0.05)
	spawning = true
	spawn_timer = 0.3
	if _is_boss_wave(n):
		to_spawn = int(base * 0.3)
		_spawn_boss()
	var t = "ВОЛНА %d" % n
	if n == 1 and mode == "level": t = "УРОВЕНЬ %d\nВОЛНА 1" % stage
	if _is_boss_wave(n): t = "ВОЛНА %d: БОСС" % n
	if hud: hud.banner(t)
	Music.change("boss_open" if _is_boss_wave(n) else "level")
	Sfx.play("click", 0.6)

func _spawn_boss():
	var e = enemy_scene.instantiate()
	e.position = _spawn_pos()
	e.player = player
	enemies_root.add_child(e)
	e.setup(_boss_kind(), _hp_wave(), diff)
	if mode == "endless":
		var cyc := maxi(int(wave / float(BOSS_WAVE)) - 1, 0)
		e.hp *= 1.0 + 0.12 * cyc
		e.max_hp = e.hp
	boss_alive = true
	trickle_cd = 3.0
	e.killed.connect(_on_enemy_killed)
	alive_enemies += 1
	if hud:
		hud.show_boss(_boss_name(), e.hp, e.max_hp)
		e.hp_changed.connect(hud.set_boss_hp)

func _no_enemies() -> bool:
	for e in enemies_root.get_children():
		if not e.is_queued_for_deletion(): return false
	return true

func _max_alive() -> int:
	return int(clampf(30.0 + wave * 3.0, 30.0, 120.0))

func _count_kind(k: String) -> int:
	var c = 0
	for e in enemies_root.get_children():
		if e.kind == k: c += 1
	return c

func _pick_kind() -> String:
	var pool = [["square", 40], ["tri_orange", 35]]
	if wave >= 2 and _count_kind("tri_pink") < 25:
		pool.append(["tri_pink", 20])
	if wave >= 4 and _count_kind("pentagon") < 2 + floori(wave / 3.0):
		pool.append(["pentagon", 10])
	if wave >= 6 and _count_kind("hexagon") < mini(4, 1 + floori(wave / 3.0)):
		pool.append(["hexagon", 7])
	var total = 0
	for p in pool: total += p[1]
	var r = rng.randf() * total
	for p in pool:
		r -= p[1]
		if r <= 0: return p[0]
	return "square"

func _spawn_enemy() -> bool:
	if alive_enemies >= _max_alive():
		return false
	var kind = _pick_kind()
	var n := 1
	var base_pos := _spawn_pos()
	for i in n:
		if i > 0 and (alive_enemies >= _max_alive() or _count_kind("tri_pink") >= 25):
			break
		var e = enemy_scene.instantiate()
		var p := base_pos
		if i > 0:
			p += Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 50.0)
			p.x = clampf(p.x, Game.ARENA.position.x + 30, Game.ARENA.end.x - 30)
			p.y = clampf(p.y, Game.ARENA.position.y + 30, Game.ARENA.end.y - 30)
		e.position = p
		e.player = player
		enemies_root.add_child(e)
		e.setup(kind, _hp_wave(), diff)
		e.killed.connect(_on_enemy_killed)
		alive_enemies += 1
	return true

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
	if enemy.is_boss:
		score += 200
		if hud: hud.hide_boss()
	var pk = pickup_scene.instantiate()
	pk.position = enemy.global_position
	pk.player = player
	pk.value = expc
	pickups_root.add_child(pk)
	_explode(enemy.global_position, enemy.color, enemy.radius)
	if enemy.is_boss:
		boss_alive = false
		shake(14.0)
	if enemy.kind == "pentagon":
		alive_enemies += 3
		_split_pentagon.call_deferred(enemy.global_position)
	elif enemy.kind == "boss_golden":
		alive_enemies += 6
		_spawn_ring.call_deferred("hexagon", 6, enemy.global_position, 50.0)
	elif enemy.kind == "boss_square":
		alive_enemies += 4
		_spawn_ring.call_deferred("square", 4, enemy.global_position, 40.0)
	elif enemy.kind == "boss_pentagon":
		alive_enemies += 5
		_spawn_ring.call_deferred("pentagon", 5, enemy.global_position, 70.0)

func _split_pentagon(pos: Vector2):
	var a0 = rng.randf() * TAU
	for i in 3:
		var e = enemy_scene.instantiate()
		e.position = pos + Vector2.from_angle(a0 + TAU * i / 3.0) * 24.0
		e.player = player
		enemies_root.add_child(e)
		e.setup("tri_pink", _hp_wave(), diff, 0.25)
		e.killed.connect(_on_enemy_killed)
		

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
	picked[id] = int(picked.get(id, 0)) + 1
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
	if stage_done:
		return
	if not (mode == "level" and wave >= BOSS_WAVE):
		_heal_after_wave()
	if mode == "level" and wave == BOSS_WAVE - 1:
		stage_done = true
		_save_carry_for_boss()
		get_tree().paused = false
		Game.pending_cutscene = {
			"story_key": "before_boss%d" % stage,
			"next_scene": "res://scenes/Level%d.tscn" % stage
		}
		get_tree().change_scene_to_file("res://scenes/Cutscene.tscn")
		return
	if mode == "level" and wave >= BOSS_WAVE:
		stage_done = true
		Sfx.play("win", 0.9)
		Music.change("victory")
		if stage >= MAX_STAGE:
			score += 500
			if hud: hud.banner("ПРЕДЕЛ ДОСТИГНУТ! +500")
		else:
			score += 200
			if hud: hud.banner("УРОВЕНЬ %d ПРОЙДЕН" % stage)
		get_tree().create_timer(4.0).timeout.connect(_advance_story)
		return
	if hud: hud.banner("Волна %d пройдена" % wave)
	between_waves = 2.5

func _heal_after_wave() -> void:
	if is_instance_valid(player):
		player.heal(player.max_hp * 0.15)

func _hp_wave() -> int:
	return wave + (stage - 1) * 4

func _finish_run():
	if not running: return
	running = false
	get_tree().paused = false
	_record(true)
	get_tree().change_scene_to_file("res://scenes/GameOver.tscn")

func _record(won := false) -> void:
	Game.record_run(score, wave, run_credits, won, scene_file_path)
	Game.last_run["stats"] = {"time": time, "kills": kills, "dealt": dmg_dealt, "taken": dmg_taken, "shots": shots}

func _advance_story():
	if not running:
		return
	running = false
	get_tree().paused = false

	if stage < MAX_STAGE:
		_record(true)
		Game.last_run["next_scene"] = "res://scenes/Level%d.tscn" % (stage + 1)
		Game.pending_cutscene = {
			"story_key": "after_level%d" % stage,
			"next_scene": "res://scenes/GameOver.tscn"
		}
		get_tree().change_scene_to_file("res://scenes/Cutscene.tscn")
	else:
		_record(true)
		Game.last_run["final"] = true
		Game.pending_cutscene = {
			"story_key": "finale",
			"next_scene": "res://scenes/GameOver.tscn"
		}
		get_tree().change_scene_to_file("res://scenes/Cutscene.tscn")

func _save_carry_for_boss():
	Game.carry = {
		"resume_at_boss": true,
		"stage": stage,
		"score": score,
		"xp": xp,
		"level": level,
		"xp_next": xp_next,
		"run_credits": run_credits,
		"kills": kills,
		"time": time,
		"dealt": dmg_dealt,
		"taken": dmg_taken,
		"shots": shots,
		"crits": crit_hits,
		"picked": picked.duplicate(),
		"stats": stats.duplicate(),
		"player_hp": player.hp if is_instance_valid(player) else 0.0,
	}

func add_bullet(b):
	bullets_root.add_child(b)

func add_enemy_bullet(pos: Vector2, dir: Vector2, dmg: float):
	if get_tree().get_nodes_in_group("enemy_bullet").size() >= 160: return
	var b = Node2D.new()
	b.set_script(preload("res://scripts/enemy_bullet.gd"))
	b.dir = dir
	b.damage = dmg
	b.player = player
	b.position = pos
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
	Music.stop()
	_explode(player.global_position, UI.CYAN, 30)
	player.queue_free()
	_record(false)
	get_tree().paused = false
	get_tree().create_timer(1.0).timeout.connect(func(): get_tree().change_scene_to_file("res://scenes/GameOver.tscn"))

func toggle_pause():
	if not running or _resuming:
		return
	if hud and hud.level_panel.visible:
		return
	if not paused:
		_ramp += 1
		Engine.time_scale = 1.0
		if is_instance_valid(player):
			player.modulate.a = 1.0
		paused = true
		get_tree().paused = true
		if hud:
			hud.show_pause(true)
		return
	if hud:
		_resuming = true
		await hud.resume_anim()
		_resuming = false
	if not is_inside_tree():
		return
	paused = false
	get_tree().paused = false
	if hud:
		hud.show_pause(false)
	_soft_resume()

func _soft_resume() -> void:
	_ramp += 1
	var my := _ramp
	var t0 := Time.get_ticks_msec()
	while is_inside_tree() and my == _ramp:
		var k := clampf(float(Time.get_ticks_msec() - t0) / 900.0, 0.0, 1.0)
		Engine.time_scale = lerpf(0.2, 1.0, k * k)
		if is_instance_valid(player):
			player.modulate.a = 1.0 if k >= 1.0 else 0.5 + 0.5 * absf(sin(k * 14.0))
		if k >= 1.0:
			break
		await get_tree().process_frame
	if my == _ramp:
		Engine.time_scale = 1.0
		if is_instance_valid(player):
			player.modulate.a = 1.0

func _exit_tree():
	Engine.time_scale = 1.0
	var w := get_tree().root
	if w.size_changed.is_connected(_apply_mobile_scale):
		w.size_changed.disconnect(_apply_mobile_scale)
	w.content_scale_factor = 1.0

func quit_to_menu():
	Game.stage = 1
	Game.carry = {}
	running = false
	UI.ink_to_scene("res://scenes/MainMenu.tscn")
	
func _is_boss_wave(n: int) -> bool:
	if mode == "level": return n == BOSS_WAVE
	return n % BOSS_WAVE == 0

func _boss_index() -> int:
	if mode == "level": return clampi(stage - 1, 0, 2)
	return (int(wave / float(BOSS_WAVE)) - 1) % 5

func _boss_kind() -> String:
	return LEVEL_BOSSES[_boss_index()] if mode == "level" else ENDLESS_BOSSES[_boss_index()]

func _boss_name() -> String:
	return LEVEL_NAMES[_boss_index()] if mode == "level" else ENDLESS_NAMES[_boss_index()]

func spawn_helper(kind: String, pos: Vector2):
	var e = enemy_scene.instantiate()
	e.position = pos
	e.player = player
	enemies_root.add_child(e)
	e.setup(kind, _hp_wave(), diff, 0.25)
	e.killed.connect(_on_enemy_killed)
	alive_enemies += 1
	return e

func spawn_cells(n: int):
	if not player or not is_instance_valid(player): return
	var centers: Array = []
	for c in get_tree().get_nodes_in_group("cell_any"):
		centers.append(c.position)
	var made := 0
	var tries := 0
	while made < n and tries < 80:
		tries += 1
		if get_tree().get_nodes_in_group("cell_any").size() >= 15: break
		var off: Vector2
		if made == 0: off = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, 40)
		elif made == 1: off = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(140, 200)
		else: off = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(100, 420)
		var p = player.global_position + off
		var c = Vector2(floorf(p.x / 40.0) * 40.0 + 40.0, floorf(p.y / 40.0) * 40.0 + 40.0)
		c.x = clampf(c.x, Game.ARENA.position.x + 40.0, Game.ARENA.end.x - 40.0)
		c.y = clampf(c.y, Game.ARENA.position.y + 40.0, Game.ARENA.end.y - 40.0)
		var ok = true
		for q in centers:
			if q.distance_to(c) < 140.0:
				ok = false
				break
		if not ok: continue
		centers.append(c)
		var cell = Area2D.new()
		cell.set_script(preload("res://scripts/control_cell.gd"))
		cell.position = c
		cell.player = player
		cell.dmg = 15.0 * diff
		bullets_root.add_child(cell)
		made += 1

func _spawn_ring(kind: String, n: int, pos: Vector2, dist: float):
	var a0 = rng.randf() * TAU
	for i in n:
		var e = enemy_scene.instantiate()
		e.position = pos + Vector2.from_angle(a0 + TAU * float(i) / float(n)) * dist
		e.player = player
		enemies_root.add_child(e)
		e.setup(kind, _hp_wave(), diff, 0.25)
		if kind == "hexagon": e.shoot_cd = 1.5 + 0.35 * i
		e.killed.connect(_on_enemy_killed)
