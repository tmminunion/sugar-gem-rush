extends Node
# BgmManager.gd — Backsound prosedural estetik (cozy marimba, celesta music-box, & soft bass waltz) untuk Lobi & Gameplay.

const SAMPLE_RATE: int = 22050

var _player: AudioStreamPlayer = null
var _tracks: Dictionary = {}
var _current_track: String = ""

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	_player.volume_db = -11.5
	add_child(_player)
	call_deferred("_init_audio")

const BGM_OGG_PATH: String = "res://assets/audio/bgm_kilara.ogg"

func _init_audio() -> void:
	var loaded_ogg: AudioStream = null
	if ResourceLoader.exists(BGM_OGG_PATH):
		loaded_ogg = load(BGM_OGG_PATH) as AudioStream
		if loaded_ogg is AudioStreamOggVorbis:
			(loaded_ogg as AudioStreamOggVorbis).loop = true
	if loaded_ogg != null:
		_tracks["lobby"] = loaded_ogg
		_tracks["game"] = loaded_ogg
	else:
		_tracks["lobby"] = _build_waltz_track(false)
		_tracks["game"] = _build_waltz_track(true)
	play_track("lobby")

func play_track(track_name: String) -> void:
	_current_track = track_name
	var sd: Node = get_node_or_null("/root/SaveData")
	if sd != null and not bool(sd.get("bgm_enabled")):
		if _player != null:
			_player.stop()
		return
	var st: AudioStream = _tracks.get(track_name, null) as AudioStream
	if st == null or _player == null:
		return
	var target_db: float = -12.5 if track_name == "game" else -9.5
	if _player.stream == st and _player.playing:
		var tw := create_tween()
		tw.tween_property(_player, "volume_db", target_db, 0.35)
		return
	_player.stream = st
	_player.volume_db = target_db
	_player.play()

func apply_enabled(enabled: bool) -> void:
	if _player == null:
		return
	if not enabled:
		_player.stop()
	else:
		var target: String = _current_track if _current_track != "" else "lobby"
		_current_track = ""
		play_track(target)

func _midi_to_hz(midi: int) -> float:
	return 440.0 * pow(2.0, float(midi - 69) / 12.0)

func _add_plucked(buf: PackedFloat32Array, start_sec: float, freq: float, dur_sec: float, amp: float, warm: bool) -> void:
	var s0: int = int(start_sec * float(SAMPLE_RATE))
	var n: int = int(dur_sec * float(SAMPLE_RATE))
	var total: int = buf.size()
	var decay: float = 5.2 if warm else 7.8
	for i in range(n):
		var idx: int = s0 + i
		if idx < 0 or idx >= total:
			continue
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.012) * exp(-t * decay)
		var v: float = sin(TAU * freq * t) * 0.78
		if warm:
			v += sin(TAU * freq * 2.0 * t) * 0.16 * exp(-t * 14.0)
		else:
			v += sin(TAU * freq * 2.0 * t) * 0.24 * exp(-t * 10.0)
			v += sin(TAU * freq * 3.0 * t) * 0.08 * exp(-t * 18.0)
		buf[idx] += v * env * amp

func _build_waltz_track(is_gameplay: bool) -> AudioStreamWAV:
	# 8 bar x 3 ketuk waltz (24 ketuk total) -> loop mulus & menenangkan
	var bpm: float = 112.0 if is_gameplay else 96.0
	var beat_sec: float = 60.0 / bpm
	var total_beats: int = 24
	var total_sec: float = float(total_beats) * beat_sec
	var total_samples: int = int(total_sec * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(total_samples)

	# Progresi akor manis: Cmaj7 - Am7 - Fmaj7 - G6 (diulang 2x)
	var chords: Array = [
		[48, 60, 64, 67, 71], # Cmaj7
		[45, 57, 60, 64, 67], # Am7
		[41, 53, 57, 60, 64], # Fmaj7
		[43, 55, 59, 62, 64], # G6
		[48, 60, 64, 67, 71], # Cmaj7
		[45, 57, 60, 64, 67], # Am7
		[41, 53, 57, 60, 64], # Fmaj7
		[43, 55, 59, 62, 67], # G
	]

	# Melodi lembut bergaya kotak musik / marimba
	var mel_lobby: Array[int] = [
		76, 79, 84,   83, 79, 76,   77, 81, 84,   79, 76, 74,
		76, 79, 84,   88, 84, 81,   79, 77, 76,   74, 79, 0,
	]
	var mel_game: Array[int] = [
		72, 76, 79,   81, 79, 76,   74, 77, 81,   79, 76, 74,
		76, 79, 84,   81, 79, 76,   77, 79, 81,   79, 74, 72,
	]
	var melody: Array[int] = mel_game if is_gameplay else mel_lobby

	for bar in range(8):
		var ch: Array = chords[bar] as Array
		var bar_t: float = float(bar * 3) * beat_sec
		# Ketuk 1: Bass lembut
		_add_plucked(buf, bar_t, _midi_to_hz(int(ch[0])), beat_sec * 1.8, 0.24, true)
		# Ketuk 2 & 3: Pad akor waltz lembut (oom-pah-pah)
		for b_off in [1, 2]:
			var ct: float = bar_t + float(b_off) * beat_sec
			_add_plucked(buf, ct, _midi_to_hz(int(ch[1])), beat_sec * 0.9, 0.11, true)
			_add_plucked(buf, ct, _midi_to_hz(int(ch[2])), beat_sec * 0.9, 0.10, true)
			_add_plucked(buf, ct, _midi_to_hz(int(ch[3])), beat_sec * 0.9, 0.09, true)

	for step in range(total_beats):
		var note: int = melody[step]
		if note > 0:
			var nt: float = float(step) * beat_sec
			_add_plucked(buf, nt, _midi_to_hz(note), beat_sec * 1.25, 0.20, false)
			if is_gameplay and (step % 3 == 1):
				_add_plucked(buf, nt + beat_sec * 0.5, _midi_to_hz(note + 4), beat_sec * 0.6, 0.09, false)

	# Soft low-pass filter 1-pole agar suara super hangat & tidak menusuk telinga
	var lp: float = 0.0
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	for i in range(total_samples):
		lp = lerpf(lp, buf[i], 0.38)
		var s: int = clampi(int(clampf(lp, -0.92, 0.92) * 32767.0), -32767, 32767)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = data
	return wav
