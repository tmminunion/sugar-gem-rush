class_name BoardVfx
extends RefCounted
const AnimeText = preload("res://scripts/board/CandyModalFrame.gd")
# BoardVfx.gd — Modul VFX papan hidup & variatif: tumbling 3D confetti, shockwave rings, 4-point star sparkles,
# crystal shards, ambient fairy dust, laser beams, flying target gems, floating score, & callout zona atas.

var shake_amp: float = 0.0
var particles: Array = []
var bursts: Array = []
var rings: Array = []
var lasers: Array = []
var popups: Array = []
var flying: Array = []
var callout_text: String = ""
var callout_col: Color = Color(1.0, 0.28, 0.56)
var callout_timer: float = 0.0
var callout_max: float = 1.25
var _vfx_t: float = 0.0

const CONFETTI_COLS: Array[Color] = [
	Color(1.0, 0.22, 0.56),
	Color(0.14, 0.80, 1.0),
	Color(1.0, 0.82, 0.14),
	Color(0.18, 0.88, 0.46),
	Color(0.76, 0.34, 1.0),
	Color(1.0, 0.54, 0.14),
]

func clear() -> void:
	shake_amp = 0.0
	particles.clear()
	bursts.clear()
	rings.clear()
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

func add_ring(pos: Vector2, col: Color, max_r: float = 140.0, dur: float = 0.48) -> void:
	rings.append({"pos": pos, "col": col, "max_r": max_r, "life": dur, "max_life": dur})

func spawn_particles(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(75.0, 240.0)
		var kind: String = "spark" if (i % 3 == 0) else ("shard" if (i % 3 == 1) else "orb")
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -75.0),
			"col": col.lightened(randf_range(0.06, 0.44)),
			"sz": randf_range(5.0, 9.5),
			"life": randf_range(0.45, 0.85),
			"max_life": 0.85,
			"kind": kind,
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-9.0, 9.0),
		})

func spawn_confetti(br: Rect2, count: int = 48) -> void:
	for i in range(count):
		var sx: float = br.position.x + randf_range(0.04, 0.96) * br.size.x
		var sy: float = br.position.y - randf_range(8.0, 90.0)
		particles.append({
			"pos": Vector2(sx, sy),
			"vel": Vector2(randf_range(-110.0, 110.0), randf_range(55.0, 185.0)),
			"col": CONFETTI_COLS[i % CONFETTI_COLS.size()],
			"sz": randf_range(7.0, 12.5),
			"life": randf_range(1.25, 2.05),
			"max_life": 2.05,
			"kind": "confetti",
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(5.0, 12.0) * (1.0 if (i % 2 == 0) else -1.0),
			"sway": randf_range(28.0, 62.0),
		})

func spawn_confetti_burst(pos: Vector2, count: int = 18) -> void:
	for i in range(count):
		var ang: float = randf_range(-PI * 0.92, -PI * 0.08) + randf_range(-0.35, 0.35)
		var spd: float = randf_range(130.0, 310.0)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -60.0),
			"col": CONFETTI_COLS[i % CONFETTI_COLS.size()],
			"sz": randf_range(6.5, 11.5),
			"life": randf_range(0.90, 1.55),
			"max_life": 1.55,
			"kind": "confetti",
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(6.0, 14.0) * (1.0 if (i % 2 == 0) else -1.0),
			"sway": randf_range(24.0, 52.0),
		})

func add_burst(pos: Vector2, col: Color, dur: float = 0.44) -> void:
	bursts.append({"pos": pos, "life": dur, "max_life": dur, "col": col})

func add_laser(p0: Vector2, p1: Vector2, col: Color, dur: float = 0.44, width_mult: float = 1.0) -> void:
	lasers.append({"p0": p0, "p1": p1, "col": col, "life": dur, "max_life": dur, "wmult": width_mult})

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
	_vfx_t += delta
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

	var keep_r: Array = []
	for r_v in rings:
		var rg: Dictionary = r_v as Dictionary
		rg["life"] = float(rg["life"]) - delta
		if float(rg["life"]) > 0.0:
			keep_r.append(rg)
	rings = keep_r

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
			var kind: String = String(p.get("kind", "orb"))
			var is_cf: bool = (kind == "confetti")
			vel.y += (210.0 if is_cf else 360.0) * delta
			if is_cf:
				vel.x *= pow(0.45, delta)
			p["vel"] = vel
			var rot: float = float(p.get("rot", 0.0)) + float(p.get("spin", 0.0)) * delta
			p["rot"] = rot
			var sway_dx: float = (sin(rot) * float(p.get("sway", 30.0)) * delta) if is_cf else 0.0
			p["pos"] = (p["pos"] as Vector2) + vel * delta + Vector2(sway_dx, 0.0)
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
			po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -48.0 * delta)
			keep_pop.append(po)
	popups = keep_pop

func draw_bursts(canvas: Control, cw: float, shake: Vector2, t: float) -> void:
	for b_v in bursts:
		var b: Dictionary = b_v as Dictionary
		var a: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var bp: Vector2 = (b["pos"] as Vector2) + shake
		var bc: Color = b["col"] as Color
		canvas.draw_circle(bp, cw * 0.66 * (1.28 - a * 0.45), Color(bc.r, bc.g, bc.b, a * 0.36))
		canvas.draw_circle(bp, cw * 0.46 * (1.16 - a * 0.3), Color(1.0, 1.0, 1.0, a * 0.58))
		for k in range(8):
			var ang: float = float(k) * TAU / 8.0 + t * 2.2
			canvas.draw_line(bp, bp + Vector2(cos(ang), sin(ang)) * cw * 0.74 * a, Color(1.0, 1.0, 1.0, a * 0.78), 3.0 * a)

func draw_foreground(canvas: Control, br: Rect2, tex_comet: Texture2D, shake: Vector2) -> void:
	var font: Font = ThemeDB.fallback_font

	# 0. Ambient Fairy Sparkles halus mengambang di sekitar papan agar arena selalu hidup
	for mi in range(7):
		var seed_f: float = float(mi) * 1.73
		var mx: float = br.position.x + fposmod(0.11 * float(mi + 1) + sin(_vfx_t * 0.35 + seed_f) * 0.08, 1.0) * br.size.x
		var my: float = br.position.y + fposmod(1.0 - fposmod(_vfx_t * 0.045 + float(mi) * 0.14, 1.0), 1.0) * br.size.y
		var twk: float = 0.28 + 0.72 * absf(sin(_vfx_t * 2.4 + seed_f * 2.1))
		var mp := Vector2(mx, my)
		var r_m: float = 2.8 + twk * 2.4
		canvas.draw_line(mp + Vector2(-r_m, 0), mp + Vector2(r_m, 0), Color(1.0, 0.98, 0.84, twk * 0.48), 1.6, true)
		canvas.draw_line(mp + Vector2(0, -r_m), mp + Vector2(0, r_m), Color(1.0, 0.98, 0.84, twk * 0.48), 1.6, true)

	# 1. Expanding Shockwave Rings
	for r_v in rings:
		var rg: Dictionary = r_v as Dictionary
		var a: float = clampf(float(rg["life"]) / float(rg["max_life"]), 0.0, 1.0)
		var u: float = 1.0 - a
		var rad: float = lerpf(16.0, float(rg["max_r"]), 1.0 - pow(1.0 - u, 2.0))
		var rp: Vector2 = (rg["pos"] as Vector2) + shake
		var rc: Color = rg["col"] as Color
		canvas.draw_arc(rp, rad, 0.0, TAU, 36, Color(rc.r, rc.g, rc.b, a * 0.78), maxf(2.0, 7.0 * a), true)
		canvas.draw_arc(rp, rad * 0.88, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, a * 0.55), maxf(1.2, 3.0 * a), true)

	# 2. Radiant Crystal Laser & Prism Energy Beams (dengan jejak bintang berkilau!)
	for l_v in lasers:
		var l: Dictionary = l_v as Dictionary
		var a: float = clampf(float(l["life"]) / float(l["max_life"]), 0.0, 1.0)
		var wm: float = float(l.get("wmult", 1.0))
		var p0: Vector2 = (l["p0"] as Vector2) + shake
		var p1: Vector2 = (l["p1"] as Vector2) + shake
		var lc: Color = l["col"] as Color
		canvas.draw_line(p0, p1, Color(lc.r, lc.g, lc.b, a * 0.34), 42.0 * wm * a)
		canvas.draw_line(p0, p1, Color(lc.r, lc.g, lc.b, a * 0.72), 22.0 * wm * a)
		canvas.draw_line(p0, p1, Color(1.0, 1.0, 1.0, a * 0.98), 9.5 * wm * a)
		# Kilau bintang 4-ujung di sepanjang jalur sinar laser
		var segs: int = clampi(int(p0.distance_to(p1) / 56.0), 3, 12)
		for si in range(segs):
			var frac: float = (float(si) + 0.5) / float(segs)
			var sp: Vector2 = p0.lerp(p1, frac) + Vector2(sin(_vfx_t * 18.0 + float(si) * 2.1), cos(_vfx_t * 15.0 + float(si) * 1.7)) * (6.0 * wm)
			var sr: float = (7.0 + 4.0 * wm) * a
			canvas.draw_line(sp + Vector2(-sr, 0), sp + Vector2(sr, 0), Color(1.0, 1.0, 0.92, a * 0.92), 2.4, true)
			canvas.draw_line(sp + Vector2(0, -sr), sp + Vector2(0, sr), Color(1.0, 1.0, 0.92, a * 0.92), 2.4, true)
		canvas.draw_circle(p1, 14.0 * wm * a, Color(1.0, 1.0, 1.0, a * 0.80))

	# 3. Flying target gems / comets menuju HUD atas dengan jejak kilau
	for f_v in flying:
		var f: Dictionary = f_v as Dictionary
		var fp: Vector2 = f["pos"] as Vector2
		var u: float = clampf(float(f["t"]), 0.0, 1.0)
		var fc: Color = f["col"] as Color
		var ftex: Texture2D = f.get("tex", null) as Texture2D
		canvas.draw_circle(fp, 20.0 * (1.0 - u * 0.3), Color(fc.r, fc.g, fc.b, 0.36 * (1.0 - u * 0.4)))
		canvas.draw_circle(fp, 11.0 * (1.0 - u * 0.3), Color(1.0, 1.0, 1.0, 0.60 * (1.0 - u * 0.4)))
		if ftex != null:
			var sz: float = lerpf(44.0, 28.0, u)
			canvas.draw_texture_rect(ftex, Rect2(fp - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false, Color(1, 1, 1, 1))
		elif tex_comet != null:
			canvas.draw_texture_rect(tex_comet, Rect2(fp - Vector2(30, 30), Vector2(60, 60)), false, Color(1, 1, 1, 1))

	# 4. Varied Particles: 3D-Flip Confetti, 4-Point Sparkle Stars, Rotating Crystal Shards, Glowing Orbs
	for p_v in particles:
		var p: Dictionary = p_v as Dictionary
		var a: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var pc: Color = p["col"] as Color
		pc.a = a
		var pp: Vector2 = (p["pos"] as Vector2) + shake
		var kind: String = String(p.get("kind", "orb"))
		var s: float = float(p["sz"])
		var rot: float = float(p.get("rot", 0.0))
		if kind == "confetti":
			var flip_h: float = maxf(0.22, absf(cos(rot))) * s * 0.72
			var hw: float = s * 0.55
			var ca: float = cos(rot * 0.6)
			var sa: float = sin(rot * 0.6)
			var ux := Vector2(ca, sa) * hw
			var uy := Vector2(-sa, ca) * flip_h
			var quad := PackedVector2Array([pp - ux - uy, pp + ux - uy, pp + ux + uy, pp - ux + uy])
			canvas.draw_colored_polygon(quad, pc)
			var hi := Color(1.0, 1.0, 1.0, a * 0.45)
			canvas.draw_line(pp - ux - uy, pp + ux - uy, hi, 1.4, true)
		elif kind == "spark":
			var r_sp: float = s * (0.65 + 0.55 * a)
			canvas.draw_line(pp + Vector2(-r_sp, 0), pp + Vector2(r_sp, 0), pc, 2.6 * a, true)
			canvas.draw_line(pp + Vector2(0, -r_sp), pp + Vector2(0, r_sp), pc, 2.6 * a, true)
			canvas.draw_circle(pp, r_sp * 0.34, Color(1.0, 1.0, 1.0, a * 0.92))
		elif kind == "shard":
			var r_sh: float = s * 0.85 * a
			var ca2: float = cos(rot)
			var sa2: float = sin(rot)
			var vx := Vector2(ca2, sa2) * r_sh
			var vy := Vector2(-sa2, ca2) * (r_sh * 0.55)
			var dia := PackedVector2Array([pp + vx, pp + vy, pp - vx, pp - vy])
			canvas.draw_colored_polygon(dia, pc)
		else:
			canvas.draw_circle(pp, s * a, pc)
			canvas.draw_circle(pp - Vector2(1.5, 1.5), s * 0.35 * a, Color(1, 1, 1, a * 0.7))

	# 5. Floating Score & Status Pop-Up Gaya 3D Anime-Pop (ekstrusi + outline tebal)
	for pop_v in popups:
		var po: Dictionary = pop_v as Dictionary
		var prog_p: float = 1.0 - clampf(float(po["life"]) / float(po["max_life"]), 0.0, 1.0)
		var a: float = clampf(float(po["life"]) / (float(po["max_life"]) * 0.45), 0.0, 1.0)
		var pop_scale: float = 1.0 + sin(minf(prog_p * 5.0, 1.0) * PI) * 0.26
		var txt_p: String = String(po["text"])
		var is_big: bool = txt_p.find("x") >= 0 or txt_p.find("!") >= 0
		var fsz_p: int = int(round((26.0 if is_big else 21.0) * pop_scale))
		var tc: Color = po["col"] as Color
		var face_p: Color = Color(1.0, 0.94, 0.46) if (tc.r > 0.95 and tc.g > 0.95 and tc.b > 0.95) else tc.lightened(0.14)
		var out_p: Color = face_p.darkened(0.68)
		var ext_p: Color = face_p.darkened(0.32)
		var pp: Vector2 = (po["pos"] as Vector2) + shake
		AnimeText.draw_anime_3d_text(canvas, font, pp, txt_p, fsz_p, face_p, out_p, ext_p, a, 3.8 if is_big else 3.0, 6 if is_big else 5)

	# 6. Callout Kombo & Spesial Gaya 3D Anime-Pop (tanpa kotak putih kaku, dengan kilau anime!)
	if callout_timer > 0.0 and callout_text != "":
		var prog: float = 1.0 - clampf(callout_timer / callout_max, 0.0, 1.0)
		var fade_in: float = clampf(prog / 0.14, 0.0, 1.0)
		var fade_out: float = clampf(callout_timer / 0.32, 0.0, 1.0)
		var ca: float = minf(fade_in, fade_out)
		var bounce: float = 1.0 + sin(minf(prog * 4.5, 1.0) * PI) * 0.24
		var base_fsz: float = 38.0 * bounce
		var fsz: int = clampi(int(round(base_fsz)), 22, 48)
		var max_cw: float = maxf(200.0, canvas.size.x - 40.0)
		while fsz > 22 and font.get_string_size(callout_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > max_cw:
			fsz -= 2
		var cy: float = clampf(br.position.y - 30.0, 26.0, maxf(26.0, br.position.y - 24.0)) - (1.0 - fade_in) * 16.0
		var center_c := Vector2(canvas.size.x * 0.5, cy)
		# Pancaran sinar kilau anime halus di belakang huruf 3D
		var tw_c: float = font.get_string_size(callout_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		for k in range(6):
			var side: float = -1.0 if (k % 2 == 0) else 1.0
			var sp_x: float = center_c.x + side * (tw_c * 0.46 + float(k / 2) * 16.0)
			var sp_y: float = center_c.y + sin(_vfx_t * 6.0 + float(k) * 1.4) * 12.0
			var sr: float = (6.5 + float(k % 3) * 2.2) * ca
			var sc_col := Color(1.0, 0.96, 0.64, 0.92 * ca)
			canvas.draw_line(Vector2(sp_x - sr, sp_y), Vector2(sp_x + sr, sp_y), sc_col, 2.6, true)
			canvas.draw_line(Vector2(sp_x, sp_y - sr), Vector2(sp_x, sp_y + sr), sc_col, 2.6, true)
		var c_face: Color = callout_col.lightened(0.16)
		var c_out: Color = callout_col.darkened(0.68)
		var c_ext: Color = callout_col.darkened(0.30)
		AnimeText.draw_anime_3d_text(canvas, font, center_c, callout_text, fsz, c_face, c_out, c_ext, ca, 6.5, 8)
