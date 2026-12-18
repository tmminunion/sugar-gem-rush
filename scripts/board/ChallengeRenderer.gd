extends RefCounted
# ChallengeRenderer.gd — Renderer visual untuk 3 mekanik tantangan baru: Crystal Lock (Sangkar), Countdown Bomb, & Spreading Sugar Slime.

static func draw_slime_tile(canvas: CanvasItem, cell_r: Rect2, t: float, seed_i: int) -> void:
	var ctr: Vector2 = cell_r.get_center()
	var rad: float = minf(cell_r.size.x, cell_r.size.y) * 0.44
	var wobble: float = sin(t * 2.8 + float(seed_i) * 1.3) * 2.2

	# Bayangan slime
	canvas.draw_circle(ctr + Vector2(0, 4), rad + 1.0, Color(0.12, 0.02, 0.16, 0.42))
	# Badan gooey plum-magenta pekat dengan lobus organik
	var base_c := Color(0.42, 0.08, 0.36, 0.96)
	var mid_c := Color(0.66, 0.14, 0.52, 0.95)
	canvas.draw_circle(ctr, rad, base_c)
	canvas.draw_circle(ctr + Vector2(-rad * 0.42, -rad * 0.34 + wobble * 0.4), rad * 0.46, base_c)
	canvas.draw_circle(ctr + Vector2(rad * 0.44, -rad * 0.28 - wobble * 0.4), rad * 0.44, base_c)
	canvas.draw_circle(ctr + Vector2(-rad * 0.36, rad * 0.38 - wobble * 0.3), rad * 0.42, base_c)
	canvas.draw_circle(ctr + Vector2(rad * 0.38, rad * 0.34 + wobble * 0.3), rad * 0.45, base_c)
	canvas.draw_circle(ctr + Vector2(0, -2), rad * 0.78, mid_c)

	# Gelembung animasi + kilau basah
	var b1_r: float = 4.0 + 2.2 * absf(sin(t * 2.2 + float(seed_i)))
	var b2_r: float = 3.0 + 1.8 * absf(cos(t * 2.7 + float(seed_i) * 0.7))
	canvas.draw_circle(ctr + Vector2(-rad * 0.32, -rad * 0.26), b1_r, Color(0.98, 0.54, 0.86, 0.78))
	canvas.draw_circle(ctr + Vector2(rad * 0.26, rad * 0.18), b2_r, Color(0.96, 0.42, 0.80, 0.68))
	canvas.draw_circle(ctr + Vector2(-rad * 0.36, -rad * 0.34), 2.5, Color(1.0, 1.0, 1.0, 0.85))

static func draw_crystal_lock(canvas: CanvasItem, cell_r: Rect2, t: float) -> void:
	var pad: float = 4.0
	var r := Rect2(cell_r.position + Vector2(pad, pad), cell_r.size - Vector2(pad * 2.0, pad * 2.0))
	var pulse: float = 0.75 + 0.25 * sin(t * 3.2)
	var bar_c := Color(0.76, 0.92, 1.0, 0.92)
	var glow_c := Color(0.24, 0.82, 1.0, 0.45 * pulse)

	# Bingkai sangkar metalik-cyan
	canvas.draw_rect(r, glow_c, false, 6.0)
	canvas.draw_rect(r, bar_c, false, 3.0)

	# Jeruji silang tipis di depan gem (tetap terlihat warna gem di belakangnya)
	var x1: float = r.position.x + r.size.x * 0.32
	var x2: float = r.position.x + r.size.x * 0.68
	canvas.draw_line(Vector2(x1, r.position.y), Vector2(x1, r.end.y), Color(0.84, 0.96, 1.0, 0.65), 2.5, true)
	canvas.draw_line(Vector2(x2, r.position.y), Vector2(x2, r.end.y), Color(0.84, 0.96, 1.0, 0.65), 2.5, true)

	# Rivet sudut + gembok emas kecil di pojok kanan-bawah
	for corner in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		canvas.draw_circle(corner, 3.5, Color(1.0, 0.96, 0.82))
	var lock_c := Vector2(r.end.x - 10.0, r.end.y - 10.0)
	canvas.draw_circle(lock_c, 9.0, Color(0.14, 0.22, 0.42, 0.92))
	canvas.draw_circle(lock_c, 7.0, Color(1.0, 0.78, 0.14))
	canvas.draw_circle(lock_c, 2.5, Color(0.32, 0.18, 0.04))

static func draw_bomb_badge(canvas: CanvasItem, ctr: Vector2, cw: float, timer_val: int, t: float) -> void:
	if timer_val <= 0:
		return
	var urgent: bool = (timer_val <= 3)
	var speed: float = 9.0 if urgent else 3.6
	var pulse: float = 0.5 + 0.5 * sin(t * speed)
	var bpos := ctr + Vector2(cw * 0.24, -cw * 0.24)
	var rad: float = (15.5 if urgent else 13.5) + (pulse * 2.5 if urgent else 0.0)

	# Halo bahaya
	if urgent:
		canvas.draw_circle(bpos, rad + 6.0 + pulse * 4.0, Color(1.0, 0.14, 0.22, 0.32 + pulse * 0.26))

	# Percikan sumbu di atas kanan badge
	var spark_p := bpos + Vector2(rad * 0.72, -rad * 0.78)
	canvas.draw_line(bpos + Vector2(rad * 0.4, -rad * 0.4), spark_p, Color(0.95, 0.86, 0.64), 2.5, true)
	canvas.draw_circle(spark_p, 3.5 + pulse * 2.0, Color(1.0, 0.92, 0.30))

	# Lingkaran bom + angka countdown tebal
	canvas.draw_circle(bpos, rad + 2.0, Color(1.0, 0.96, 0.86))
	var fill_c: Color = Color(0.94, 0.10, 0.20) if urgent else Color(0.16, 0.14, 0.28)
	canvas.draw_circle(bpos, rad, fill_c)
	var txt_c: Color = Color(1.0, 1.0, 1.0) if urgent else Color(1.0, 0.86, 0.24)
	var font: Font = ThemeDB.fallback_font
	canvas.draw_string(font, bpos + Vector2(-16.0, 6.0), str(timer_val), HORIZONTAL_ALIGNMENT_CENTER, 32.0, 16, txt_c)

static func draw_relic_crown(canvas: CanvasItem, ctr: Vector2, cw: float, t: float) -> void:
	var bob: float = sin(t * 3.6) * 2.4
	var p := ctr + Vector2(0.0, bob)
	var r: float = cw * 0.36
	var pulse: float = 0.5 + 0.5 * sin(t * 4.5)

	# Aura emas berkilau di belakang mahkota
	canvas.draw_circle(p + Vector2(0, 3.0), r * 1.18, Color(0.24, 0.10, 0.02, 0.28))
	canvas.draw_circle(p, r * (1.06 + pulse * 0.12), Color(1.0, 0.88, 0.24, 0.28 + pulse * 0.16))

	# Siluet Mahkota Kristal Emas 3-Puncak
	var pts := PackedVector2Array([
		p + Vector2(-r * 0.88, r * 0.58),
		p + Vector2(-r * 1.00, -r * 0.36),
		p + Vector2(-r * 0.42, r * 0.04),
		p + Vector2(0.0, -r * 0.82),
		p + Vector2(r * 0.42, r * 0.04),
		p + Vector2(r * 1.00, -r * 0.36),
		p + Vector2(r * 0.88, r * 0.58),
	])
	canvas.draw_colored_polygon(pts, Color(1.0, 0.78, 0.12))
	canvas.draw_polyline(pts, Color(1.0, 0.96, 0.74), 2.6, true)
	canvas.draw_line(pts[pts.size() - 1], pts[0], Color(0.76, 0.44, 0.04), 3.2, true)

	# Permata rubi & safir di puncak mahkota
	canvas.draw_circle(p + Vector2(0.0, -r * 0.82), 4.2, Color(1.0, 0.24, 0.54))
	canvas.draw_circle(p + Vector2(-r * 1.00, -r * 0.36), 3.4, Color(0.22, 0.84, 1.0))
	canvas.draw_circle(p + Vector2(r * 1.00, -r * 0.36), 3.4, Color(0.22, 0.84, 1.0))
	canvas.draw_circle(p + Vector2(0.0, r * 0.26), 4.0, Color(1.0, 0.96, 0.82))

static func draw_relic_exit(canvas: CanvasItem, cell_r: Rect2, t: float) -> void:
	var pulse: float = 0.5 + 0.5 * sin(t * 4.2)
	var cx: float = cell_r.position.x + cell_r.size.x * 0.5
	var by: float = cell_r.end.y + 5.0 + pulse * 3.0
	var tri := PackedVector2Array([
		Vector2(cx - 9.0, by - 5.0),
		Vector2(cx + 9.0, by - 5.0),
		Vector2(cx, by + 4.5),
	])
	canvas.draw_colored_polygon(tri, Color(1.0, 0.84, 0.16, 0.72 + pulse * 0.26))

static func draw_chameleon_overlay(canvas: CanvasItem, ctr: Vector2, cw: float, next_col: Color, t: float) -> void:
	var r: float = cw * 0.44
	var ang0: float = t * 2.4
	canvas.draw_arc(ctr, r, ang0, ang0 + PI * 0.85, 18, Color(1.0, 0.36, 0.78, 0.82), 2.4, true)
	canvas.draw_arc(ctr, r, ang0 + PI, ang0 + PI * 1.85, 18, Color(0.24, 0.92, 1.0, 0.82), 2.4, true)
	var dot_p := ctr + Vector2(cw * 0.27, cw * 0.26)
	canvas.draw_circle(dot_p, 7.6, Color(1.0, 1.0, 1.0, 0.96))
	canvas.draw_circle(dot_p, 5.4, next_col)
