extends Node
# SfxManager.gd — Synthesizer efek suara organik & kristal estetik (marimba pentatonis, celesta chime, soft whoosh, & warm fanfare).

const SAMPLE_RATE: int = 22050

# Tangga nada pentatonis C Mayor hangat (C5..A6) — tiap cascade terdengar merdu!
const PENTATONIC_HZ: Array[float] = [
	523.25, # C5
	587.33, # D5
	659.25, # E5
	783.99, # G5
	880.00, # A5
	1046.50, # C6
	1174.66, # D6
	1318.51, # E6
	1567.98, # G6
	1760.00, # A6
]

var _players: Array = []
var _next_idx: int = 0
var _cache: Dictionary = {}

func _ready() -> void:
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_prebake_sfx()

func _prebake_sfx() -> void:
	_cache["click"] = _make_marimba(783.99, 0.085, 0.24)
	_cache["swap"] = _make_whoosh(360.0, 620.0, 0.11, 0.18)
	_cache["land"] = _make_marimba(220.0, 0.075, 0.16)
	_cache["chime"] = _make_celesta_chord([1046.5, 1318.51, 1567.98], 0.24, 0.22)
	_cache["error"] = _make_marimba(185.0, 0.16, 0.24)
	_cache["bomb"] = _make_warm_boom(0.32, 0.36)
	_cache["laser"] = _make_crystal_beam(0.28, 0.28)
	_cache["rainbow"] = _make_arpeggio([523.25, 659.25, 783.99, 987.77, 1174.66, 1567.98], 0.068, 0.28)
	_cache["victory"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.50, 1174.66, 1318.51, 1567.98], 0.095, 0.32)
	_cache["lose"] = _make_arpeggio([440.0, 392.0, 349.23, 293.66], 0.16, 0.26)
	_cache["star"] = _make_celesta_chord([880.0, 1318.51, 1760.0], 0.28, 0.28)
	for step in range(PENTATONIC_HZ.size()):
		_cache["pop_%d" % step] = _make_marimba(PENTATONIC_HZ[step], 0.16, 0.30)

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
	play("pop_%d" % clampi(combo_step, 0, PENTATONIC_HZ.size() - 1), -2.5)

func _pack_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var s: int = clampi(int(samples[i] * 32767.0), -32767, 32767)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _make_marimba(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	# Resonansi kayu marimba + kilau lonceng kaca halus
	var n: int = maxi(1, int(SAMPLE_RATE * dur))
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(n)
		var env_fund: float = minf(1.0, t / 0.004) * exp(-t * 15.0) * (1.0 - u * 0.25)
		var env_over: float = minf(1.0, t / 0.002) * exp(-t * 42.0)
		var s: float = sin(TAU * freq * t) * env_fund * 0.78
		s += sin(TAU * freq * 2.0 * t) * env_over * 0.26
		s += sin(TAU * freq * 3.98 * t) * env_over * 0.14
		out[i] = clampf(s * amp, -0.95, 0.95)
	return _pack_wav(out)

func _make_celesta_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(SAMPLE_RATE * dur))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_c: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var acc: float = 0.0
		for fi in range(freqs.size()):
			var f: float = float(freqs[fi])
			var delay: float = float(fi) * 0.022
			if t < delay:
				continue
			var lt: float = t - delay
			var env: float = minf(1.0, lt / 0.006) * exp(-lt * 9.5)
			acc += (sin(TAU * f * lt) * 0.72 + sin(TAU * f * 2.0 * lt) * 0.28) * env
		out[i] = clampf(acc * inv_c * amp * 1.4, -0.95, 0.95)
	return _pack_wav(out)

func _make_whoosh(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(SAMPLE_RATE * dur))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, u * u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = sin(u * PI)
		out[i] = clampf(sin(phase) * env * amp, -0.95, 0.95)
	return _pack_wav(out)

func _make_crystal_beam(dur: float, amp: float) -> AudioStreamWAV:
	# Sinar kristal harmonis (bukan sawtooth kasar)
	var n: int = maxi(1, int(SAMPLE_RATE * dur))
	var out := PackedFloat32Array()
	out.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var f1: float = lerpf(1180.0, 520.0, u)
		var f2: float = lerpf(1760.0, 780.0, u)
		p1 += TAU * f1 / float(SAMPLE_RATE)
		p2 += TAU * f2 / float(SAMPLE_RATE)
		var env: float = minf(1.0, u * 16.0) * pow(1.0 - u, 1.35)
		out[i] = clampf((sin(p1) * 0.65 + sin(p2) * 0.35) * env * amp, -0.95, 0.95)
	return _pack_wav(out)

func _make_warm_boom(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(SAMPLE_RATE * dur))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var lp: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var freq: float = lerpf(150.0, 48.0, sqrt(u))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - u, 1.7)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.16)
		var s: float = (sin(phase) * 0.78 + lp * 0.22) * env
		out[i] = clampf(s * amp, -0.95, 0.95)
	return _pack_wav(out)

func _make_arpeggio(freqs: Array, note_dur: float, amp: float) -> AudioStreamWAV:
	var per_n: int = maxi(1, int(SAMPLE_RATE * note_dur))
	var tail_n: int = int(SAMPLE_RATE * 0.22)
	var total_n: int = per_n * freqs.size() + tail_n
	var out := PackedFloat32Array()
	out.resize(total_n)
	for ni in range(freqs.size()):
		var freq: float = float(freqs[ni])
		var start_i: int = ni * per_n
		var note_len: int = mini(total_n - start_i, int(SAMPLE_RATE * 0.34))
		for i in range(note_len):
			var t: float = float(i) / float(SAMPLE_RATE)
			var env: float = minf(1.0, t / 0.005) * exp(-t * 8.5)
			var s: float = (sin(TAU * freq * t) * 0.74 + sin(TAU * freq * 2.0 * t) * 0.26) * env * amp * 0.65
			out[start_i + i] = clampf(out[start_i + i] + s, -0.95, 0.95)
	return _pack_wav(out)
