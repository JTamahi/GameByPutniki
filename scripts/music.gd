extends Node

const TRACKS := {
	"menu": "res://music/menu.ogg",
	"level": "res://music/level1.mp3",
	"boss_open": "res://music/boss_opening.wav",
	"boss_loop": "res://music/boss_loop.wav",
	"victory": "res://music/victory.mp3",
}
const LOOPS := ["menu", "level", "boss_loop"]
const FADE := 0.5

var _player: AudioStreamPlayer
var _current := ""
var _next := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_player.finished.connect(_on_finished)

func _vol() -> float:
	return linear_to_db(maxf(float(Game.settings.music_vol), 0.001))

func change(key: String) -> void:
	if key == _current:
		return
	_current = key
	if _player.playing:
		var t := create_tween()
		t.tween_property(_player, "volume_db", -40.0, FADE)
		await t.finished
		if key != _current:
			return
	_play(key)

func stop() -> void:
	_current = ""
	_next = ""
	_player.stop()

func _play(key: String) -> void:
	var s: AudioStream = load(TRACKS[key])
	if "loop" in s:
		s.loop = LOOPS.has(key)
	_next = key if LOOPS.has(key) else ("boss_loop" if key == "boss_open" else "")
	_player.stream = s
	_player.volume_db = _vol()
	_player.play()

func _on_finished() -> void:
	if _next != "":
		_play(_next)
		
func apply_volume() -> void:
	if _player:
		_player.volume_db = _vol()
