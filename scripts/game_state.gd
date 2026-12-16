extends Node

var splash_shown := false

const ARENA = Rect2(0, 0, 2400, 1600)
const VERSION = "1.1.0"
const AUTHORS = ["Азизов Абдульазиз", "Обыденный Альфред"]
const SAVE_PATH = "user://predel_save.json"

var credits := 0
var high_score := 0
var best_wave := 0
var perm := {"damage":0, "firerate":0, "hp":0, "speed":0, "magnet":0, "luck":0}
var settings := {"music_vol":0.7, "sfx_vol":0.8, "shake":true, "difficulty":1, "joy_side":"left", "joy_size":1.0, "joy_float":true}
var last_run := {}
var stage := 1
var carry := {}
var pending_cutscene := {}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game()

func save_game():
	var d = {"credits":credits, "high_score":high_score, "best_wave":best_wave, "perm":perm, "settings":settings}
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()

func load_game():
	if not FileAccess.file_exists(SAVE_PATH): return
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f: return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY: return
	credits = int(d.get("credits", 0))
	high_score = int(d.get("high_score", 0))
	best_wave = int(d.get("best_wave", 0))
	var p = d.get("perm", {})
	for k in perm: perm[k] = int(p.get(k, 0))
	var s = d.get("settings", {})
	for k in settings: settings[k] = s.get(k, settings[k])

func perm_cost(key: String) -> int:
	var lvl = int(perm[key])
	return 40 * (lvl + 1) * (lvl + 1)

func buy_perm(key: String) -> bool:
	var lvl = int(perm[key])
	if lvl >= 5: return false
	var c = perm_cost(key)
	if credits < c: return false
	credits -= c
	perm[key] = lvl + 1
	save_game()
	return true

func record_run(score: int, wave: int, earned: int, won := false, scene := "res://scenes/Game.tscn"):
	last_run = {"score":score, "wave":wave, "earned":earned, "new_high":score > high_score, "won":won, "scene":scene}
	if score > high_score: high_score = score
	if wave > best_wave: best_wave = wave
	credits += earned
	save_game()

func perm_refund() -> int:
	var total := 0
	for k in perm:
		for i in int(perm[k]):
			total += 40 * (i + 1) * (i + 1)
	return total

func reset_perm() -> int:
	var back := perm_refund()
	credits += back
	for k in perm:
		perm[k] = 0
	save_game()
	return back
