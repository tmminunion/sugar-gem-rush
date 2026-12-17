extends Node
# SfxManager.gd — Synthesizer efek suara prosedural (crystal pop, combo chime, bomb, victory) tanpa aset berat.

const SAMPLE_RATE: int = 22050

var _players: Array = []
var _next_idx: int = 0
var _cache: Dictionary = {}

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_prebake_sfx()

func _prebake_sfx() -> void:
	_cache["click"] = _make_tone(640.0, 920.0, 0.055, 0.25, "sine")
	_cache["error"] = _make_tone(210.0, 140.0, 0.14, 0.28, "tri")
	_cache["bomb"] = _make_explosion(0.28, 0.42)
	_cache["laser"] = _make_tone(1200.0, 260.0, 0.22, 0.34, "saw")
	_cache["rainbow"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.065, 0.32)
	_cache["victory"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.095, 0.36)
	_cache["lose"] = _make_arpeggio([392.0, 349.23, 311.13, 261.63], 0.13, 0.30)
	_cache["star"] = _make_tone(880.0, 1320.0, 0.14, 0.30, "sine")
	for step in range(10):
		var f: float = 420.0 * pow(1.095, float(step))
		_cache["pop_%d" % step] = _make_tone(f, f * 1.45, 0.11, 0.32, "sine")

func play(key: String, vol_db: float = -3.0) -> void:
	var sd: Node = get_node_or_null("/root/SaveData")
	if sd != null and not bool(sd.get("sfx_enabled")):
		return
	var st: AudioStream = _cache.get(key, null) as AudioStream
	if st == null or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_idx % _players.size()] as AudioStreamPlayer
	_next_idx += 1
	p.stream = st
	p.volume_db = vol_db
	p.play()

func play_combo_pop(combo_step: int) -> void:
	play("pop_%d" % clampi(combo_step, 0, 9), -2.5)

func _make_tone(f0: float, f1: float, dur: float, amp: float, wave: String) -> AudioStreamWAV:
	var n: int = maxi(1, int(SAMPLE_RATE * dur))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = sin(minf(1.0, t * 14.0) * PI * 0.5) * pow(1.0 - t, 1.45)
		var s: float = 0.0
		if wave == "tri":
			s = 2.0 * absf(2.0 * (phase / TAU - floorf(phase / TAU + 0.5))) - 1.0
		elif wave == "saw":
			s = 2.0 * (phase / TAU - floorf(phase / TAU + 0.5))
		else:
			s = sin(phase) + 0.25 * sin(phase * 2.0)
		var sample: int = clampi(int(s * env * amp * 32767.0), -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _make_explosion(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(SAMPLE_RATE * dur))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 918273
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(180.0, 42.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.8)
		var s: float = (sin(phase) * 0.65 + rng.randf_range(-1.0, 1.0) * 0.35) * env
		var sample: int = clampi(int(s * amp * 32767.0), -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _make_arpeggio(freqs: Array, note_dur: float, amp: float) -> AudioStreamWAV:
	var per_n: int = maxi(1, int(SAMPLE_RATE * note_dur))
	var total_n: int = per_n * freqs.size()
	var data := PackedByteArray()
	data.resize(total_n * 2)
	for ni in range(freqs.size()):
		var freq: float = float(freqs[ni])
		var phase: float = 0.0
		for i in range(per_n):
			var t: float = float(i) / float(per_n)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env: float = sin(minf(1.0, t * 12.0) * PI * 0.5) * pow(1.0 - t, 1.2)
			var s: float = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env
			var idx: int = ni * per_n + i
			var sample: int = clampi(int(s * amp * 32767.0), -32767, 32767)
			data[idx * 2] = sample & 0xFF
			data[idx * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
