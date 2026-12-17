class_name BoardVfx
extends RefCounted
# BoardVfx.gd — Modul VFX papan (starburst glow, partikel kristal, laser beam, flying comet, floating popups, callout & shake).

var shake_amp: float = 0.0
var particles: Array = []
var bursts: Array = []
var lasers: Array = []
var popups: Array = []
var flying: Array = []
var callout_text: String = ""
var callout_col: Color = Color(1.0, 0.28, 0.56)
var callout_timer: float = 0.0

func clear() -> void:
	shake_amp = 0.0
	particles.clear()
	bursts.clear()
	lasers.clear()
	popups.clear()
	flying.clear()
	callout_text = ""
	callout_timer = 0.0

func add_shake(amp: float) -> void:
	shake_amp = maxf(shake_amp, amp)

func get_shake_offset() -> Vector2:
	if shake_amp <= 0.1:
		return Vector2.ZERO
	return Vector2(randf_range(-shake_amp, shake_amp), randf_range(-shake_amp, shake_amp))

func show_callout(txt: String, col: Color, dur: float = 1.05) -> void:
	callout_text = txt
	callout_col = col
	callout_timer = dur

func spawn_particles(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(80.0, 260.0)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -70.0),
			"col": col.lightened(randf_range(0.0, 0.4)),
			"sz": randf_range(4.0, 8.5),
			"life": randf_range(0.32, 0.60),
			"max_life": 0.60,
		})

func add_burst(pos: Vector2, col: Color, dur: float = 0.34) -> void:
	bursts.append({"pos": pos, "life": dur, "max_life": dur, "col": col})

func add_laser(p0: Vector2, p1: Vector2, col: Color, dur: float = 0.28) -> void:
	lasers.append({"p0": p0, "p1": p1, "col": col, "life": dur, "max_life": dur})

func add_popup(pos: Vector2, txt: String, col: Color, dur: float = 0.88) -> void:
	popups.append({"pos": pos, "text": txt, "col": col, "life": dur, "max_life": dur})

func add_flying(start_pos: Vector2, target_pos: Vector2, col: Color) -> void:
	flying.append({"pos": start_pos, "start": start_pos, "target": target_pos, "t": 0.0, "col": col})

func update(delta: float) -> void:
	if shake_amp > 0.1:
		shake_amp = maxf(0.0, shake_amp - delta * 28.0)
	if callout_timer > 0.0:
		callout_timer = maxf(0.0, callout_timer - delta)

	var keep_b: Array = []
	for b_v in bursts:
		var b: Dictionary = b_v as Dictionary
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) > 0.0:
			keep_b.append(b)
	bursts = keep_b

	var keep_l: Array = []
	for l_v in lasers:
		var l: Dictionary = l_v as Dictionary
		l["life"] = float(l["life"]) - delta
		if float(l["life"]) > 0.0:
			keep_l.append(l)
	lasers = keep_l

	var keep_p: Array = []
	for p_v in particles:
		var p: Dictionary = p_v as Dictionary
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) > 0.0:
			var vel: Vector2 = p["vel"] as Vector2
			vel.y += 460.0 * delta
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
			keep_p.append(p)
	particles = keep_p

	var keep_f: Array = []
	for f_v in flying:
		var f: Dictionary = f_v as Dictionary
		f["t"] = float(f["t"]) + delta * 2.2
		var u: float = clampf(float(f["t"]), 0.0, 1.0)
		var st: Vector2 = f["start"] as Vector2
		var tg: Vector2 = f["target"] as Vector2
		var mid: Vector2 = (st + tg) * 0.5 + Vector2(0.0, -90.0)
		f["pos"] = st.lerp(mid, u).lerp(mid.lerp(tg, u), u)
		if u < 1.0:
			keep_f.append(f)
	flying = keep_f

	var keep_pop: Array = []
	for pop_v in popups:
		var po: Dictionary = pop_v as Dictionary
		po["life"] = float(po["life"]) - delta
		if float(po["life"]) > 0.0:
			po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -52.0 * delta)
			keep_pop.append(po)
	popups = keep_pop

func draw_bursts(canvas: Control, cw: float, shake: Vector2, t: float) -> void:
	for b_v in bursts:
		var b: Dictionary = b_v as Dictionary
		var a: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var bp: Vector2 = (b["pos"] as Vector2) + shake
		canvas.draw_circle(bp, cw * 0.68 * (1.2 - a * 0.4), Color(1.0, 1.0, 1.0, a * 0.55))
		for k in range(8):
			var ang: float = float(k) * TAU / 8.0 + t * 2.0
			canvas.draw_line(bp, bp + Vector2(cos(ang), sin(ang)) * cw * 0.72 * a, Color(1.0, 1.0, 1.0, a * 0.75), 3.0 * a)

func draw_foreground(canvas: Control, br: Rect2, tex_comet: Texture2D, shake: Vector2) -> void:
	var font: Font = ThemeDB.fallback_font
	# Nova Laser Beams (inti putih terang + halo warna kristal)
	for l_v in lasers:
		var l: Dictionary = l_v as Dictionary
		var a: float = clampf(float(l["life"]) / float(l["max_life"]), 0.0, 1.0)
		var p0: Vector2 = (l["p0"] as Vector2) + shake
		var p1: Vector2 = (l["p1"] as Vector2) + shake
		var lc: Color = l["col"] as Color
		canvas.draw_line(p0, p1, Color(lc.r, lc.g, lc.b, a * 0.48), 26.0 * a)
		canvas.draw_line(p0, p1, Color(1.0, 1.0, 1.0, a * 0.96), 10.0 * a)

	for f_v in flying:
		var f: Dictionary = f_v as Dictionary
		var fp: Vector2 = f["pos"] as Vector2
		if tex_comet != null:
			canvas.draw_texture_rect(tex_comet, Rect2(fp - Vector2(36, 36), Vector2(72, 72)), false, Color(1, 1, 1, 1))

	for p_v in particles:
		var p: Dictionary = p_v as Dictionary
		var a: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var pc: Color = p["col"] as Color
		pc.a = a
		canvas.draw_circle((p["pos"] as Vector2) + shake, float(p["sz"]) * a, pc)

	for pop_v in popups:
		var po: Dictionary = pop_v as Dictionary
		var a: float = clampf(float(po["life"]) / float(po["max_life"]), 0.0, 1.0)
		var tc: Color = po["col"] as Color
		tc.a = a
		var pp: Vector2 = (po["pos"] as Vector2) + shake
		canvas.draw_string(font, pp + Vector2(-46, 2), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color(0.12, 0.16, 0.32, a * 0.85))
		canvas.draw_string(font, pp + Vector2(-48, 0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, tc)

	if callout_timer > 0.0 and callout_text != "":
		var ca: float = clampf(callout_timer / 0.4, 0.0, 1.0)
		var cc_col: Color = callout_col
		cc_col.a = ca
		var by: float = br.position.y + br.size.y * 0.48
		canvas.draw_string(font, Vector2(br.position.x + 2, by + 2), callout_text, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 42, Color(1.0, 1.0, 1.0, ca * 0.9))
		canvas.draw_string(font, Vector2(br.position.x, by), callout_text, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 42, cc_col)
