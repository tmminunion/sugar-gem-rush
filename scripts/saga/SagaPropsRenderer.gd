extends RefCounted
# SagaPropsRenderer.gd — Renderer dekorasi landmark, jembatan transisi, & partikel hidup untuk 6 biome Saga Map.

static func draw_biome_prop(canvas: CanvasItem, biome_idx: int, slot_i: int, ch_idx: int, pos_main: Vector2, pos_alt: Vector2, use_left: bool, anim_time: float) -> void:
	if biome_idx == 0:
		# Berry Meadow
		if slot_i % 2 == 0:
			draw_candy_house(canvas, pos_main, Color(1.0, 0.86, 0.60), Color(1.0, 0.46, 0.72))
		else:
			draw_lollipop_tree(canvas, pos_main, Color(1.0, 0.54, 0.78), Color(1.0, 0.90, 0.44))
		draw_lamp_post(canvas, pos_alt, Color(1.0, 0.48, 0.76))
	elif biome_idx == 1:
		# Candy Factory
		if slot_i % 2 == 0:
			draw_factory_tower(canvas, pos_main, anim_time)
		else:
			draw_candy_cane(canvas, pos_main, 1.0 if use_left else -1.0)
		draw_lamp_post(canvas, pos_alt, Color(0.28, 0.80, 0.96))
	elif biome_idx == 2:
		# Mint Glacier
		var pop_cols: Array[Color] = [
			Color(1.0, 0.52, 0.14),
			Color(0.54, 0.86, 0.22),
			Color(0.56, 0.34, 0.88),
			Color(0.98, 0.26, 0.44),
		]
		draw_popsicle(canvas, pos_main, pop_cols[(ch_idx + slot_i) % pop_cols.size()], -0.14 if use_left else 0.14)
		draw_ice_crystal(canvas, pos_alt)
	elif biome_idx == 3:
		# Citrus Valley
		if slot_i % 2 == 0:
			draw_candy_house(canvas, pos_main, Color(1.0, 0.76, 0.34), Color(0.98, 0.46, 0.52))
		else:
			draw_citrus_wheel(canvas, pos_main, anim_time)
		draw_ice_crystal(canvas, pos_alt)
	elif biome_idx == 4:
		# Choco Volcano
		if slot_i % 2 == 0:
			draw_choco_volcano(canvas, pos_main, anim_time)
		else:
			draw_marshmallow_stack(canvas, pos_main)
		draw_lamp_post(canvas, pos_alt, Color(1.0, 0.54, 0.16))
	else:
		# Aurora Crystal
		if slot_i % 2 == 0:
			draw_aurora_spire(canvas, pos_main, Color(0.32, 0.96, 0.84), anim_time)
		else:
			draw_aurora_spire(canvas, pos_main, Color(0.92, 0.44, 1.00), anim_time + 1.2)
		draw_lamp_post(canvas, pos_alt, Color(0.40, 0.96, 0.92))

	if slot_i % 2 == 1:
		var drift: float = sin(anim_time * 0.55 + float(slot_i + ch_idx)) * 16.0
		var cloud_alpha: float = 0.35 if biome_idx >= 4 else 0.72
		draw_cloud(canvas, Vector2(pos_alt.x + drift, pos_main.y - 42.0), 0.78, cloud_alpha)

static func draw_ambient_particles(canvas: CanvasItem, ch_idx: int, biome_idx: int, particle_col: Color, wy_bot: float, chapter_h: float, w: float, anim_time: float, world_to_screen_y: Callable) -> void:
	for i in range(8):
		var seed_f: float = float(ch_idx * 17 + i * 31)
		var base_wy: float = wy_bot + fposmod(seed_f * 97.0 + anim_time * (26.0 if biome_idx != 2 else -28.0), chapter_h)
		var sy: float = float(world_to_screen_y.call(base_wy))
		var sx: float = fposmod(seed_f * 131.0, maxf(120.0, w - 60.0)) + 30.0 + sin(anim_time * 1.4 + seed_f) * 14.0
		var pulse: float = 0.55 + 0.45 * sin(anim_time * 3.1 + seed_f)
		var rad: float = (4.0 if biome_idx == 2 else 3.2) + pulse * 2.4
		var c := Color(particle_col.r, particle_col.g, particle_col.b, particle_col.a * pulse)
		canvas.draw_circle(Vector2(sx, sy), rad, c)
		if biome_idx >= 4:
			canvas.draw_circle(Vector2(sx, sy), rad * 2.1, Color(c.r, c.g, c.b, c.a * 0.25))

static func draw_chapter_bridge(canvas: CanvasItem, sx: float, sy: float, accent_c: Color) -> void:
	var bw: float = 136.0
	var bh: float = 82.0
	canvas.draw_rect(Rect2(sx - bw * 0.5 + 6.0, sy - bh * 0.5 + 10.0, bw, bh), Color(0.10, 0.22, 0.36, 0.28), true)
	canvas.draw_rect(Rect2(sx - bw * 0.5 - 6.0, sy - bh * 0.5, 10.0, bh), Color(0.46, 0.24, 0.10), true)
	canvas.draw_rect(Rect2(sx + bw * 0.5 - 4.0, sy - bh * 0.5, 10.0, bh), Color(0.46, 0.24, 0.10), true)
	var planks: int = 5
	var ph: float = bh / float(planks)
	for i in range(planks):
		var py: float = sy - bh * 0.5 + float(i) * ph
		var pc: Color = Color(0.74, 0.44, 0.20) if (i % 2 == 0) else Color(0.66, 0.38, 0.16)
		canvas.draw_rect(Rect2(sx - bw * 0.5, py + 2.0, bw, ph - 4.0), pc, true)
		canvas.draw_rect(Rect2(sx - bw * 0.5, py + 2.0, bw, ph - 4.0), Color(0.42, 0.22, 0.08), false, 2.0)
	var posts: Array[Vector2] = [
		Vector2(sx - bw * 0.5, sy - bh * 0.5),
		Vector2(sx + bw * 0.5, sy - bh * 0.5),
		Vector2(sx - bw * 0.5, sy + bh * 0.5),
		Vector2(sx + bw * 0.5, sy + bh * 0.5),
	]
	for p in posts:
		canvas.draw_circle(p, 7.5, Color(0.54, 0.28, 0.12))
		canvas.draw_circle(p + Vector2(-2, -2), 3.0, Color(0.92, 0.72, 0.48))
	canvas.draw_circle(Vector2(sx - bw * 0.72, sy), 9.0, accent_c)
	canvas.draw_circle(Vector2(sx + bw * 0.72, sy), 9.0, accent_c.lightened(0.2))

static func draw_candy_house(canvas: CanvasItem, pos: Vector2, wall_c: Color, roof_c: Color) -> void:
	canvas.draw_circle(pos + Vector2(0, 28), 42.0, Color(0.18, 0.24, 0.42, 0.14))
	canvas.draw_rect(Rect2(pos.x - 32.0, pos.y - 8.0, 64.0, 40.0), wall_c, true)
	canvas.draw_rect(Rect2(pos.x - 32.0, pos.y - 8.0, 64.0, 40.0), Color(1, 1, 1, 0.75), false, 2.5)
	var roof := PackedVector2Array([
		Vector2(pos.x - 42.0, pos.y - 6.0),
		Vector2(pos.x, pos.y - 44.0),
		Vector2(pos.x + 42.0, pos.y - 6.0),
	])
	canvas.draw_colored_polygon(roof, roof_c)
	for k in range(-2, 3):
		canvas.draw_circle(Vector2(pos.x + float(k) * 14.0, pos.y - 6.0), 8.5, Color(1.0, 0.98, 0.94))
	canvas.draw_rect(Rect2(pos.x - 10.0, pos.y + 8.0, 20.0, 24.0), Color(0.62, 0.32, 0.18), true)
	canvas.draw_circle(Vector2(pos.x, pos.y - 20.0), 8.0, Color(0.76, 0.95, 1.0))

static func draw_lollipop_tree(canvas: CanvasItem, pos: Vector2, c1: Color, c2: Color) -> void:
	canvas.draw_circle(pos + Vector2(0, 34), 28.0, Color(0.18, 0.24, 0.42, 0.14))
	canvas.draw_rect(Rect2(pos.x - 6.0, pos.y - 4.0, 12.0, 38.0), Color(0.78, 0.50, 0.32), true)
	canvas.draw_circle(pos + Vector2(-18, -14), 22.0, c1)
	canvas.draw_circle(pos + Vector2(18, -12), 20.0, c2)
	canvas.draw_circle(pos + Vector2(0, -28), 26.0, c1.lightened(0.16))
	canvas.draw_circle(pos + Vector2(-7, -36), 8.0, Color(1, 1, 1, 0.48))

static func draw_factory_tower(canvas: CanvasItem, pos: Vector2, anim_time: float) -> void:
	canvas.draw_circle(pos + Vector2(0, 30), 34.0, Color(0.22, 0.16, 0.36, 0.14))
	canvas.draw_rect(Rect2(pos.x - 24.0, pos.y - 26.0, 48.0, 56.0), Color(0.28, 0.72, 0.90), true)
	canvas.draw_rect(Rect2(pos.x - 24.0, pos.y - 26.0, 48.0, 56.0), Color(1, 1, 1, 0.8), false, 2.5)
	canvas.draw_circle(pos + Vector2(0, -28), 24.0, Color(0.96, 0.42, 0.68))
	canvas.draw_circle(pos + Vector2(0, -28), 11.0, Color(1.0, 0.92, 0.48))
	var ang: float = anim_time * 0.9
	for g in range(6):
		var a: float = ang + float(g) * TAU / 6.0
		canvas.draw_circle(pos + Vector2(0, 4) + Vector2(cos(a), sin(a)) * 13.0, 4.5, Color(1.0, 0.96, 0.86))
	canvas.draw_circle(pos + Vector2(0, 4), 10.0, Color(1.0, 0.74, 0.24))

static func draw_candy_cane(canvas: CanvasItem, pos: Vector2, dir_x: float) -> void:
	canvas.draw_line(pos + Vector2(0, 30), pos + Vector2(0, -20), Color(1, 1, 1), 12.0, true)
	canvas.draw_line(pos + Vector2(0, 26), pos + Vector2(0, -16), Color(0.96, 0.22, 0.46), 6.0, true)
	canvas.draw_arc(pos + Vector2(12.0 * dir_x, -20.0), 12.0, PI if dir_x > 0.0 else 0.0, TAU if dir_x > 0.0 else PI, 14, Color(1, 1, 1), 12.0, true)
	canvas.draw_arc(pos + Vector2(12.0 * dir_x, -20.0), 12.0, PI if dir_x > 0.0 else 0.0, TAU if dir_x > 0.0 else PI, 14, Color(0.96, 0.22, 0.46), 5.0, true)

static func draw_popsicle(canvas: CanvasItem, pos: Vector2, col: Color, tilt: float) -> void:
	canvas.draw_set_transform(pos, tilt, Vector2.ONE)
	canvas.draw_rect(Rect2(-6.0, 12.0, 12.0, 28.0), Color(0.88, 0.72, 0.48), true)
	canvas.draw_rect(Rect2(-24.0, -34.0, 48.0, 50.0), col, true)
	canvas.draw_circle(Vector2(0.0, -34.0), 24.0, col)
	canvas.draw_rect(Rect2(-14.0, -30.0, 8.0, 34.0), Color(1, 1, 1, 0.34), true)
	canvas.draw_rect(Rect2(6.0, -28.0, 6.0, 32.0), col.darkened(0.16), true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_ice_crystal(canvas: CanvasItem, pos: Vector2) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0, -20),
		pos + Vector2(16, -4),
		pos + Vector2(10, 16),
		pos + Vector2(-12, 14),
		pos + Vector2(-16, -6),
	])
	canvas.draw_colored_polygon(pts, Color(0.76, 0.96, 1.0, 0.85))
	canvas.draw_polyline(pts, Color(1, 1, 1, 0.95), 2.0, true)

static func draw_citrus_wheel(canvas: CanvasItem, pos: Vector2, anim_time: float) -> void:
	canvas.draw_circle(pos, 28.0, Color(1.0, 0.56, 0.12))
	canvas.draw_circle(pos, 23.0, Color(1.0, 0.95, 0.82))
	canvas.draw_circle(pos, 19.0, Color(1.0, 0.74, 0.16))
	var ang: float = anim_time * 0.7
	for k in range(6):
		var a: float = ang + float(k) * TAU / 6.0
		canvas.draw_line(pos, pos + Vector2(cos(a), sin(a)) * 21.0, Color(1.0, 0.96, 0.86), 2.5, true)
	canvas.draw_circle(pos, 5.0, Color(1.0, 0.96, 0.86))

static func draw_choco_volcano(canvas: CanvasItem, pos: Vector2, anim_time: float) -> void:
	var cone := PackedVector2Array([
		pos + Vector2(-38, 28),
		pos + Vector2(-12, -26),
		pos + Vector2(12, -26),
		pos + Vector2(38, 28),
	])
	canvas.draw_colored_polygon(cone, Color(0.32, 0.18, 0.14))
	var lava_p: float = 0.65 + 0.35 * sin(anim_time * 3.8)
	canvas.draw_circle(pos + Vector2(0, -26), 13.0, Color(1.0, 0.54, 0.14, lava_p))
	canvas.draw_circle(pos + Vector2(0, -26), 7.5, Color(1.0, 0.88, 0.34))
	canvas.draw_line(pos + Vector2(-4, -22), pos + Vector2(-12, 16), Color(1.0, 0.56, 0.16), 5.0, true)
	canvas.draw_line(pos + Vector2(5, -22), pos + Vector2(14, 10), Color(1.0, 0.68, 0.22), 4.0, true)

static func draw_marshmallow_stack(canvas: CanvasItem, pos: Vector2) -> void:
	canvas.draw_rect(Rect2(pos.x - 20.0, pos.y + 4.0, 40.0, 24.0), Color(1.0, 0.96, 0.94), true)
	canvas.draw_rect(Rect2(pos.x - 16.0, pos.y - 18.0, 32.0, 22.0), Color(1.0, 0.86, 0.92), true)
	canvas.draw_circle(pos + Vector2(0, -18), 10.0, Color(0.96, 0.36, 0.44))

static func draw_aurora_spire(canvas: CanvasItem, pos: Vector2, col: Color, anim_time: float) -> void:
	var glow: float = 0.22 + 0.16 * sin(anim_time * 2.6)
	canvas.draw_circle(pos + Vector2(0, -10), 34.0, Color(col.r, col.g, col.b, glow))
	var main_pts := PackedVector2Array([
		pos + Vector2(0, -44),
		pos + Vector2(16, -6),
		pos + Vector2(10, 26),
		pos + Vector2(-10, 26),
		pos + Vector2(-16, -6),
	])
	canvas.draw_colored_polygon(main_pts, col)
	canvas.draw_polyline(main_pts, Color(1, 1, 1, 0.90), 2.2, true)
	var side_pts := PackedVector2Array([
		pos + Vector2(20, -22),
		pos + Vector2(30, 4),
		pos + Vector2(22, 26),
		pos + Vector2(10, 24),
	])
	canvas.draw_colored_polygon(side_pts, col.lightened(0.24))

static func draw_lamp_post(canvas: CanvasItem, pos: Vector2, glow_c: Color) -> void:
	canvas.draw_line(pos + Vector2(0, 26), pos + Vector2(0, -18), Color(0.36, 0.44, 0.64), 4.5, true)
	canvas.draw_circle(pos + Vector2(0, -22), 14.0, Color(glow_c.r, glow_c.g, glow_c.b, 0.28))
	canvas.draw_circle(pos + Vector2(0, -22), 8.0, glow_c.lightened(0.35))

static func draw_cloud(canvas: CanvasItem, pos: Vector2, sc: float, alpha: float = 0.72) -> void:
	var c := Color(1.0, 1.0, 1.0, alpha)
	canvas.draw_circle(pos + Vector2(-18.0 * sc, 4.0 * sc), 16.0 * sc, c)
	canvas.draw_circle(pos + Vector2(18.0 * sc, 4.0 * sc), 15.0 * sc, c)
	canvas.draw_circle(pos + Vector2(0.0, -5.0 * sc), 20.0 * sc, c)
