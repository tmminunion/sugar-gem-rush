class_name BoardVfx
extends RefCounted
# BoardVfx.gd — Modul VFX papan hidup: starburst, partikel, confetti, laser beam, flying target gems, floating score halus, & callout zona atas.

var shake_amp: float = 0.0
var particles: Array = []
var bursts: Array = []
var lasers: Array = []
var popups: Array = []
var flying: Array = []
var callout_text: String = ""
var callout_col: Color = Color(1.0, 0.28, 0.56)
var callout_timer: float = 0.0
var callout_max: float = 1.25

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

func show_callout(txt: String, col: Color, dur: float = 1.25) -> void:
	callout_text = txt
	callout_col = col
	callout_timer = dur
	callout_max = maxf(0.2, dur)

func spawn_particles(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(60.0, 210.0)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -65.0),
			"col": col.lightened(randf_range(0.05, 0.42)),
			"sz": randf_range(4.0, 8.0),
			"life": randf_range(0.42, 0.78),
			"max_life": 0.78,
			"confetti": false,
		})

func spawn_confetti(br: Rect2, count: int = 42) -> void:
	var cols: Array[Color] = [
		Color(1.0, 0.24, 0.58),
		Color(0.18, 0.80, 1.0),
		Color(1.0, 0.82, 0.16),
		Color(0.20, 0.90, 0.48),
		Color(0.76, 0.34, 1.0),
	]
	for i in range(count):
		var sx: float = br.position.x + randf_range(0.05, 0.95) * br.size.x
		var sy: float = br.position.y - randf_range(10.0, 80.0)
		particles.append({
			"pos": Vector2(sx, sy),
			"vel": Vector2(randf_range(-95.0, 95.0), randf_range(40.0, 160.0)),
			"col": cols[i % cols.size()],
			"sz": randf_range(6.0, 10.5),
			"life": randf_range(1.1, 1.8),
			"max_life": 1.8,
			"confetti": true,
		})

func add_burst(pos: Vector2, col: Color, dur: float = 0.44) -> void:
	bursts.append({"pos": pos, "life": dur, "max_life": dur, "col": col})

func add_laser(p0: Vector2, p1: Vector2, col: Color, dur: float = 0.38) -> void:
	lasers.append({"p0": p0, "p1": p1, "col": col, "life": dur, "max_life": dur})

func add_popup(pos: Vector2, txt: String, col: Color, dur: float = 0.95) -> void:
	popups.append({"pos": pos, "text": txt, "col": col, "life": dur, "max_life": dur})

func add_flying(start_pos: Vector2, target_pos: Vector2, col: Color, tex: Texture2D = null) -> void:
	flying.append({
		"pos": start_pos,
		"start": start_pos,
		"target": target_pos,
		"t": 0.0,
		"col": col,
		"tex": tex,
		"side": randf_range(-75.0, 75.0),
	})

func update(delta: float) -> void:
	if shake_amp > 0.1:
		shake_amp = maxf(0.0, shake_amp - delta * 22.0)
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
			var is_cf: bool = bool(p.get("confetti", false))
			vel.y += (180.0 if is_cf else 360.0) * delta
			if is_cf:
				vel.x *= pow(0.65, delta)
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
			keep_p.append(p)
	particles = keep_p

	var keep_f: Array = []
	for f_v in flying:
		var f: Dictionary = f_v as Dictionary
		f["t"] = float(f["t"]) + delta * 1.55
		var u: float = clampf(float(f["t"]), 0.0, 1.0)
		var ease_u: float = u * u * (3.0 - 2.0 * u)
		var st: Vector2 = f["start"] as Vector2
		var tg: Vector2 = f["target"] as Vector2
		var side: float = float(f.get("side", 0.0))
		var mid: Vector2 = (st + tg) * 0.5 + Vector2(side, -95.0)
		f["pos"] = st.lerp(mid, ease_u).lerp(mid.lerp(tg, ease_u), ease_u)
		if u < 1.0:
			keep_f.append(f)
	flying = keep_f

	var keep_pop: Array = []
	for pop_v in popups:
		var po: Dictionary = pop_v as Dictionary
		po["life"] = float(po["life"]) - delta
		if float(po["life"]) > 0.0:
			po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -44.0 * delta)
			keep_pop.append(po)
	popups = keep_pop

func draw_bursts(canvas: Control, cw: float, shake: Vector2, t: float) -> void:
	for b_v in bursts:
		var b: Dictionary = b_v as Dictionary
		var a: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var bp: Vector2 = (b["pos"] as Vector2) + shake
		var bc: Color = b["col"] as Color
		canvas.draw_circle(bp, cw * 0.64 * (1.25 - a * 0.45), Color(bc.r, bc.g, bc.b, a * 0.34))
		canvas.draw_circle(bp, cw * 0.44 * (1.15 - a * 0.3), Color(1.0, 1.0, 1.0, a * 0.52))
		for k in range(8):
			var ang: float = float(k) * TAU / 8.0 + t * 1.8
			canvas.draw_line(bp, bp + Vector2(cos(ang), sin(ang)) * cw * 0.70 * a, Color(1.0, 1.0, 1.0, a * 0.72), 2.8 * a)

func draw_foreground(canvas: Control, br: Rect2, tex_comet: Texture2D, shake: Vector2) -> void:
	var font: Font = ThemeDB.fallback_font
	# Nova Laser Beams
	for l_v in lasers:
		var l: Dictionary = l_v as Dictionary
		var a: float = clampf(float(l["life"]) / float(l["max_life"]), 0.0, 1.0)
		var p0: Vector2 = (l["p0"] as Vector2) + shake
		var p1: Vector2 = (l["p1"] as Vector2) + shake
		var lc: Color = l["col"] as Color
		canvas.draw_line(p0, p1, Color(lc.r, lc.g, lc.b, a * 0.48), 28.0 * a)
		canvas.draw_line(p0, p1, Color(1.0, 1.0, 1.0, a * 0.96), 10.0 * a)

	# Flying target gems / comets menuju HUD atas
	for f_v in flying:
		var f: Dictionary = f_v as Dictionary
		var fp: Vector2 = f["pos"] as Vector2
		var u: float = clampf(float(f["t"]), 0.0, 1.0)
		var fc: Color = f["col"] as Color
		var ftex: Texture2D = f.get("tex", null) as Texture2D
		canvas.draw_circle(fp, 18.0 * (1.0 - u * 0.35), Color(fc.r, fc.g, fc.b, 0.32 * (1.0 - u * 0.5)))
		if ftex != null:
			var sz: float = lerpf(42.0, 26.0, u)
			canvas.draw_texture_rect(ftex, Rect2(fp - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false, Color(1, 1, 1, 1))
		elif tex_comet != null:
			canvas.draw_texture_rect(tex_comet, Rect2(fp - Vector2(30, 30), Vector2(60, 60)), false, Color(1, 1, 1, 1))

	for p_v in particles:
		var p: Dictionary = p_v as Dictionary
		var a: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var pc: Color = p["col"] as Color
		pc.a = a
		var pp: Vector2 = (p["pos"] as Vector2) + shake
		if bool(p.get("confetti", false)):
			var s: float = float(p["sz"])
			canvas.draw_rect(Rect2(pp - Vector2(s * 0.5, s * 0.35), Vector2(s, s * 0.65)), pc, true)
		else:
			canvas.draw_circle(pp, float(p["sz"]) * a, pc)

	# Floating score kecil & halus (tidak menutupi papan)
	for pop_v in popups:
		var po: Dictionary = pop_v as Dictionary
		var a: float = clampf(float(po["life"]) / float(po["max_life"]), 0.0, 1.0)
		var tc: Color = po["col"] as Color
		tc.a = a * 0.92
		var pp: Vector2 = (po["pos"] as Vector2) + shake
		canvas.draw_string(font, pp + Vector2(-46, 1.5), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 92, 16, Color(0.08, 0.14, 0.30, a * 0.72))
		canvas.draw_string(font, pp + Vector2(-47, 0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 92, 16, tc)

	# Callout dipindah ke ZONA ATAS papan (tidak pernah menutupi tengah arena!)
	if callout_timer > 0.0 and callout_text != "":
		var prog: float = 1.0 - clampf(callout_timer / callout_max, 0.0, 1.0)
		var fade_in: float = clampf(prog / 0.16, 0.0, 1.0)
		var fade_out: float = clampf(callout_timer / 0.36, 0.0, 1.0)
		var ca: float = minf(fade_in, fade_out)
		var fsz: int = 28
		var tw: float = font.get_string_size(callout_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz).x
		var pw: float = clampf(tw + 48.0, 180.0, canvas.size.x - 36.0)
		var ph: float = 42.0
		var bx: float = (canvas.size.x - pw) * 0.5
		var top_y: float = clampf(br.position.y - ph - 14.0, 8.0, maxf(8.0, br.position.y - 10.0))
		var slide_y: float = (1.0 - fade_in) * 10.0
		var pill_r := Rect2(bx, top_y - slide_y, pw, ph)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.98, 1.0, 0.94 * ca)
		sb.border_color = Color(callout_col.r, callout_col.g, callout_col.b, 0.95 * ca)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(21)
		sb.shadow_color = Color(0.10, 0.16, 0.34, 0.24 * ca)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
		sb.draw(canvas.get_canvas_item(), pill_r)
		var txt_c := Color(callout_col.r, callout_col.g, callout_col.b, ca)
		canvas.draw_string(font, Vector2(bx, pill_r.position.y + 30.0), callout_text, HORIZONTAL_ALIGNMENT_CENTER, pw, fsz, txt_c)
