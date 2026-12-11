extends Node

var streams := {}
var pool: Array[AudioStreamPlayer] = []
var last_play := {}
var music: AudioStreamPlayer

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_gen()
	for i in 12:
		var p = AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music = AudioStreamPlayer.new()
	add_child(music)
	music.stream = streams["music"]
	music.finished.connect(func():
		if Game.settings.music_vol > 0.001:
			music.play())
	apply_volumes()

func apply_volumes():
	music.volume_db = linear_to_db(maxf(0.0001, Game.settings.music_vol * 0.8))
	if Game.settings.music_vol <= 0.001:
		music.stop()
	elif not music.playing:
		music.play()

func play(n: String, vol := 1.0, pitch := 1.0):
	if Game.settings.sfx_vol <= 0.001: return
	if not streams.has(n): return
	var now = Time.get_ticks_msec()
	if now - last_play.get(n, -1000) < 40: return
	last_play[n] = now
	var p: AudioStreamPlayer = null
	for x in pool:
		if not x.playing:
			p = x
			break
	if p == null: return
	p.stream = streams[n]
	p.volume_db = linear_to_db(maxf(0.0001, Game.settings.sfx_vol * vol))
	p.pitch_scale = pitch
	p.play()

func _wav(s: PackedFloat32Array, rate := 22050, loop := false) -> AudioStreamWAV:
	var d = PackedByteArray()
	d.resize(s.size() * 2)
	for i in s.size():
		d.encode_s16(i * 2, clampi(int(s[i] * 32767.0), -32768, 32767))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = d
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w

func _sweep(f0, f1, dur, amp, type := "sine") -> AudioStreamWAV:
	var n = int(dur * 22050)
	var s = PackedFloat32Array(); s.resize(n)
	var phase = 0.0
	for i in n:
		var t = float(i) / n
		phase += TAU * lerpf(f0, f1, t) / 22050.0
		var v = sin(phase)
		if type == "square": v = signf(v) * 0.6
		s[i] = v * pow(1.0 - t, 2.0) * amp
	return _wav(s)

func _noise(dur, amp, cutoff) -> AudioStreamWAV:
	var n = int(dur * 22050)
	var s = PackedFloat32Array(); s.resize(n)
	var rng = RandomNumberGenerator.new(); rng.randomize()
	var lp = 0.0
	var a = clampf(cutoff / 22050.0, 0.01, 1.0)
	for i in n:
		var t = float(i) / n
		lp += a * (rng.randf_range(-1, 1) - lp)
		s[i] = lp * pow(1.0 - t, 1.5) * amp
	return _wav(s)

func _blip(freqs: Array, note_dur, amp) -> AudioStreamWAV:
	var s = PackedFloat32Array()
	for f in freqs:
		var n = int(note_dur * 22050)
		for i in n:
			var t = float(i) / n
			s.append(sin(TAU * f * i / 22050.0) * sin(PI * t) * amp)
	return _wav(s)

func _music() -> AudioStreamWAV:
	var dur = 8.0; var rate = 22050; var n = int(dur * rate)
	var s = PackedFloat32Array(); s.resize(n)
	var chord = [220.0, 261.63, 329.63]
	var arp = [440, 523.25, 659.25, 523.25, 440, 659.25, 880, 659.25]
	for i in n:
		var t = float(i) / rate
		var v = 0.0
		for f in chord:
			v += sin(TAU * f * t + sin(TAU * 0.1 * t) * 0.5)
		v /= chord.size()
		var lfo = 0.6 + 0.4 * sin(TAU * 0.125 * t)
		var step = int(t * 2.0) % 8
		var arp_env = pow(1.0 - fmod(t * 2.0, 1.0), 3.0)
		v = v * 0.5 * lfo + sin(TAU * arp[step] * t) * arp_env * 0.12
		var edge = 1.0
		if t < 0.05: edge = t / 0.05
		elif t > dur - 0.05: edge = (dur - t) / 0.05
		s[i] = v * 0.22 * edge
	return _wav(s, rate, false)

func _gen():
	streams["laser"] = _sweep(900, 240, 0.12, 0.5)
	streams["hit"] = _noise(0.08, 0.4, 1800)
	streams["boom"] = _noise(0.45, 0.7, 600)
	streams["pickup"] = _blip([660, 990], 0.09, 0.4)
	streams["level"] = _blip([523, 659, 784, 1046], 0.1, 0.45)
	streams["hurt"] = _sweep(220, 70, 0.25, 0.6, "square")
	streams["click"] = _blip([880], 0.05, 0.3)
	streams["over"] = _sweep(440, 55, 0.8, 0.6)
	streams["win"] = _blip([523, 659, 784, 1046, 1318], 0.12, 0.5)
	streams["music"] = _music()
