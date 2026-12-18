extends RefCounted
# SagaPropsRenderer.gd — Renderer dekorasi Paper Standee Pop-Up ("kertas berdiri") orisinil Kilara untuk 6 bioma Planet Kilara.
# CATATAN PENTING: Semua prop digambar dengan pivot/engsel dasar tepat di Vector2.ZERO (garis tanah) dan menjulang ke atas (y < 0),
# sehingga transformasi pop-up standee (scale_y 0.05 -> 1.15 -> 1.0 + shear/sway) melipat & berdiri natural dari permukaan planet!

const PAPER_EDGE := Color(1.0, 0.99, 1.0, 0.96)
const PAPER_SHADE := Color(0.84, 0.88, 0.96, 0.95)

const TEX_HOUSE: Texture2D = preload("res://assets/props/prop_house.png")
const TEX_TREE: Texture2D = preload("res://assets/props/prop_tree.png")
const TEX_CASTLE: Texture2D = preload("res://assets/props/prop_castle.png")
const TEX_WINDMILL: Texture2D = preload("res://assets/props/prop_windmill.png")

static func draw_paper_sprite(canvas: CanvasItem, tex: Texture2D, target_h: float, tint: Color = Color(1.0, 1.0, 1.0, 1.0), flip_x: bool = false) -> void:
	if tex == null or tex.get_height() <= 0:
		return
	var aspect: float = float(tex.get_width()) / float(tex.get_height())
	var w: float = target_h * aspect
	var rx: float = w * 0.5 if flip_x else -w * 0.5
	var rw: float = -w if flip_x else w
	var ry: float = -target_h + 6.0
	# Bayangan ketebalan kertas tipis di belakang prop
	canvas.draw_texture_rect(tex, Rect2(rx + (3.0 if not flip_x else -3.0), ry + 2.5, rw, target_h), false, Color(0.14, 0.12, 0.28, 0.18))
	canvas.draw_texture_rect(tex, Rect2(rx, ry, rw, target_h), false, tint)

static func draw_ground_shadow(canvas: CanvasItem, pos: Vector2, half_w: float, sc: float, stand_y: float) -> void:
	# Bayangan lipatan kertas lembut menempel di permukaan planet (digambar sebelum transformasi berdiri)
	var rw: float = maxf(6.0, half_w * sc)
	var rh: float = maxf(3.0, rw * (0.28 + 0.12 * clampf(stand_y, 0.0, 1.2)))
	var pts := PackedVector2Array()
	var segs: int = 16
	for i in range(segs):
		var a: float = float(i) * TAU / float(segs)
		pts.append(pos + Vector2(cos(a) * rw, sin(a) * rh + 2.0 * sc))
	canvas.draw_colored_polygon(pts, Color(0.14, 0.18, 0.34, 0.17 * clampf(stand_y + 0.25, 0.0, 1.0)))
	# Garis engsel lipatan kertas tipis
	canvas.draw_line(pos + Vector2(-rw * 0.55, 0.5 * sc), pos + Vector2(rw * 0.55, 0.5 * sc), Color(1.0, 1.0, 1.0, 0.42), maxf(1.0, 2.0 * sc), true)

static func draw_main_prop(canvas: CanvasItem, biome_idx: int, slot_i: int, ch_idx: int, use_left: bool, anim_time: float) -> void:
	var kind: int = posmod(slot_i, 3)
	var flip_it: bool = not use_left
	if biome_idx == 0:
		# Taman Kuarsa: Rumah Dongeng Kilara & Pohon Sakura Kristal (Ilustrasi Wayang Kertas)
		if kind == 0:
			draw_paper_sprite(canvas, TEX_HOUSE, 134.0, Color(1.0, 1.0, 1.0), flip_it)
		elif kind == 1:
			draw_paper_sprite(canvas, TEX_TREE, 144.0, Color(1.0, 1.0, 1.0), flip_it)
		else:
			draw_paper_sprite(canvas, TEX_TREE, 136.0, Color(0.95, 1.0, 0.98), not flip_it)
	elif biome_idx == 1:
		# Kota Kristal: Kastil Prisma, Rumah Kristal & Pohon Kristal
		if kind == 0:
			draw_paper_sprite(canvas, TEX_CASTLE, 162.0, Color(1.0, 1.0, 1.0), flip_it)
		elif kind == 1:
			draw_paper_sprite(canvas, TEX_HOUSE, 132.0, Color(0.93, 0.95, 1.0), flip_it)
		else:
			draw_paper_sprite(canvas, TEX_TREE, 140.0, Color(0.90, 0.96, 1.0), not flip_it)
	elif biome_idx == 2:
		# Teluk Safir: Kastil Es Safir, Pohon Kristal Es & Rumah Safir
		if kind == 0:
			draw_paper_sprite(canvas, TEX_CASTLE, 158.0, Color(0.86, 0.98, 1.0), flip_it)
		elif kind == 1:
			draw_paper_sprite(canvas, TEX_TREE, 142.0, Color(0.84, 0.97, 1.0), flip_it)
		else:
			draw_paper_sprite(canvas, TEX_HOUSE, 132.0, Color(0.88, 0.96, 1.0), flip_it)
	elif biome_idx == 3:
		# Lembah Topaz: Kincir Angin Topaz, Rumah Madu Emas & Pohon Emas
		if kind == 0:
			draw_paper_sprite(canvas, TEX_WINDMILL, 158.0, Color(1.0, 1.0, 1.0), flip_it)
		elif kind == 1:
			draw_paper_sprite(canvas, TEX_HOUSE, 134.0, Color(1.0, 0.96, 0.88), flip_it)
		else:
			draw_paper_sprite(canvas, TEX_TREE, 142.0, Color(1.0, 0.95, 0.84), not flip_it)
	elif biome_idx == 4:
		# Ngarai Rubi: Kastil Rubi, Puncak Rubi Kristal & Pohon Sakura Rubi
		if kind == 0:
			draw_paper_sprite(canvas, TEX_CASTLE, 158.0, Color(1.0, 0.86, 0.90), flip_it)
		elif kind == 1:
			draw_ruby_peak(canvas, anim_time)
		else:
			draw_paper_sprite(canvas, TEX_TREE, 140.0, Color(1.0, 0.86, 0.90), flip_it)
	else:
		# Puncak Aurora: Kastil Aurora, Menara Aurora Bercahaya & Pohon Aurora
		if kind == 0:
			draw_paper_sprite(canvas, TEX_CASTLE, 164.0, Color(0.92, 0.96, 1.0), flip_it)
		elif kind == 1:
			draw_aurora_spire(canvas, Color(0.32, 0.96, 0.86), anim_time + float(ch_idx))
		else:
			draw_paper_sprite(canvas, TEX_TREE, 142.0, Color(0.88, 0.95, 1.0), not flip_it)

static func draw_side_prop(canvas: CanvasItem, biome_idx: int, slot_i: int, ch_idx: int, anim_time: float) -> void:
	var alt_kind: int = posmod(slot_i + ch_idx, 3)
	var flip_s: bool = (slot_i % 2 == 1)
	if biome_idx == 0:
		if alt_kind == 0:
			draw_paper_sprite(canvas, TEX_TREE, 96.0, Color(1.0, 1.0, 1.0), flip_s)
		elif alt_kind == 1:
			draw_lamp_post(canvas, Color(1.0, 0.50, 0.80), anim_time)
		else:
			draw_crystal_bush(canvas, Color(0.38, 0.86, 0.66), Color(1.0, 0.82, 0.34))
	elif biome_idx == 1:
		if alt_kind == 0:
			draw_lamp_post(canvas, Color(0.32, 0.84, 0.98), anim_time)
		elif alt_kind == 1:
			draw_paper_sprite(canvas, TEX_TREE, 94.0, Color(0.90, 0.96, 1.0), flip_s)
		else:
			draw_ice_crystal(canvas, Color(0.76, 0.90, 1.0))
	elif biome_idx == 2:
		if alt_kind == 0:
			draw_ice_crystal(canvas, Color(0.68, 0.95, 1.0))
		elif alt_kind == 1:
			draw_paper_sprite(canvas, TEX_TREE, 94.0, Color(0.84, 0.97, 1.0), flip_s)
		else:
			draw_lamp_post(canvas, Color(0.44, 0.94, 1.0), anim_time)
	elif biome_idx == 3:
		if alt_kind == 0:
			draw_paper_sprite(canvas, TEX_TREE, 94.0, Color(1.0, 0.95, 0.84), flip_s)
		elif alt_kind == 1:
			draw_crystal_bush(canvas, Color(0.98, 0.68, 0.22), Color(1.0, 0.44, 0.52))
		else:
			draw_lamp_post(canvas, Color(1.0, 0.78, 0.28), anim_time)
	elif biome_idx == 4:
		if alt_kind == 0:
			draw_lamp_post(canvas, Color(1.0, 0.52, 0.22), anim_time)
		elif alt_kind == 1:
			draw_paper_sprite(canvas, TEX_TREE, 92.0, Color(1.0, 0.86, 0.90), flip_s)
		else:
			draw_ice_crystal(canvas, Color(1.0, 0.56, 0.42))
	else:
		if alt_kind == 0:
			draw_lamp_post(canvas, Color(0.40, 0.98, 0.92), anim_time)
		elif alt_kind == 1:
			draw_paper_sprite(canvas, TEX_TREE, 94.0, Color(0.88, 0.95, 1.0), flip_s)
		else:
			draw_ice_crystal(canvas, Color(0.82, 0.62, 1.0))

static func draw_ambient_particles(canvas: CanvasItem, ch_idx: int, biome_idx: int, particle_col: Color, wy_bot: float, chapter_h: float, w: float, anim_time: float, world_to_screen_y: Callable) -> void:
	for i in range(9):
		var seed_f: float = float(ch_idx * 17 + i * 31)
		var base_wy: float = wy_bot + fposmod(seed_f * 97.0 + anim_time * (26.0 if biome_idx != 2 else -28.0), chapter_h)
		var sy: float = float(world_to_screen_y.call(base_wy))
		var sx: float = fposmod(seed_f * 131.0, maxf(120.0, w - 60.0)) + 30.0 + sin(anim_time * 1.4 + seed_f) * 16.0
		var pulse: float = 0.55 + 0.45 * sin(anim_time * 3.1 + seed_f)
		var rad: float = (4.2 if biome_idx == 2 else 3.4) + pulse * 2.4
		var c := Color(particle_col.r, particle_col.g, particle_col.b, particle_col.a * pulse)
		canvas.draw_circle(Vector2(sx, sy), rad, c)
		if biome_idx >= 4 or (i % 3 == 0):
			canvas.draw_circle(Vector2(sx, sy), rad * 2.1, Color(c.r, c.g, c.b, c.a * 0.24))

static func draw_chapter_bridge(canvas: CanvasItem, sx: float, sy: float, accent_c: Color) -> void:
	var bw: float = 152.0
	var bh: float = 84.0
	canvas.draw_rect(Rect2(sx - bw * 0.5 + 6.0, sy - bh * 0.5 + 10.0, bw, bh), Color(0.10, 0.22, 0.36, 0.26), true)
	# Pinggiran kertas putih jembatan
	canvas.draw_rect(Rect2(sx - bw * 0.5 - 10.0, sy - bh * 0.5 - 4.0, bw + 20.0, bh + 8.0), PAPER_EDGE, true)
	canvas.draw_rect(Rect2(sx - bw * 0.5 - 6.0, sy - bh * 0.5, 11.0, bh), Color(0.46, 0.28, 0.16), true)
	canvas.draw_rect(Rect2(sx + bw * 0.5 - 5.0, sy - bh * 0.5, 11.0, bh), Color(0.46, 0.28, 0.16), true)
	var planks: int = 5
	var ph: float = bh / float(planks)
	for i in range(planks):
		var py: float = sy - bh * 0.5 + float(i) * ph
		var pc: Color = Color(0.80, 0.54, 0.30) if (i % 2 == 0) else Color(0.72, 0.46, 0.24)
		canvas.draw_rect(Rect2(sx - bw * 0.5, py + 2.0, bw, ph - 4.0), pc, true)
		canvas.draw_rect(Rect2(sx - bw * 0.5, py + 2.0, bw, ph - 4.0), Color(0.46, 0.26, 0.12), false, 2.0)
	var posts: Array[Vector2] = [
		Vector2(sx - bw * 0.5, sy - bh * 0.5),
		Vector2(sx + bw * 0.5, sy - bh * 0.5),
		Vector2(sx - bw * 0.5, sy + bh * 0.5),
		Vector2(sx + bw * 0.5, sy + bh * 0.5),
	]
	for p in posts:
		canvas.draw_circle(p, 9.0, PAPER_EDGE)
		canvas.draw_circle(p, 6.8, accent_c)
		canvas.draw_circle(p + Vector2(-2, -2), 2.5, Color(1, 1, 1, 0.85))
	canvas.draw_circle(Vector2(sx - bw * 0.72, sy), 11.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(sx - bw * 0.72, sy), 8.2, accent_c)
	canvas.draw_circle(Vector2(sx + bw * 0.72, sy), 11.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(sx + bw * 0.72, sy), 8.2, accent_c.lightened(0.2))

# --- PAPER STANDEE LANDMARKS (Base pivot = Vector2.ZERO, berdiri ke y < 0) ---

static func draw_kilara_house(canvas: CanvasItem, wall_c: Color, roof_c: Color, gem_c: Color) -> void:
	# 1. Siluet cutout kertas putih tebal (paper standee backing)
	canvas.draw_rect(Rect2(-39.0, -51.0, 78.0, 52.0), PAPER_EDGE, true)
	var roof_bg := PackedVector2Array([
		Vector2(-52.0, -45.0),
		Vector2(0.0, -96.0),
		Vector2(52.0, -45.0),
	])
	canvas.draw_colored_polygon(roof_bg, PAPER_EDGE)
	# Cerobong kertas
	canvas.draw_rect(Rect2(16.0, -86.0, 17.0, 32.0), PAPER_EDGE, true)
	canvas.draw_rect(Rect2(19.0, -83.0, 11.0, 26.0), roof_c.darkened(0.18), true)
	# 2. Dinding rumah
	canvas.draw_rect(Rect2(-34.0, -46.0, 68.0, 46.0), wall_c, true)
	# Sisi bayangan kertas kanan untuk kesan lipatan 3D
	canvas.draw_rect(Rect2(12.0, -46.0, 22.0, 46.0), wall_c.darkened(0.08), true)
	# 3. Atap prisma cerah
	var roof := PackedVector2Array([
		Vector2(-45.0, -45.0),
		Vector2(0.0, -89.0),
		Vector2(45.0, -45.0),
	])
	canvas.draw_colored_polygon(roof, roof_c)
	var roof_hi := PackedVector2Array([
		Vector2(-45.0, -45.0),
		Vector2(0.0, -89.0),
		Vector2(-4.0, -45.0),
	])
	canvas.draw_colored_polygon(roof_hi, Color(1.0, 1.0, 1.0, 0.18))
	# Renda tepi atap
	for k in range(-2, 3):
		canvas.draw_circle(Vector2(float(k) * 15.0, -45.0), 8.0, Color(1.0, 0.99, 0.97))
	# 4. Pintu melengkung & jendela kristal menyala
	canvas.draw_rect(Rect2(-11.0, -25.0, 22.0, 25.0), Color(0.48, 0.28, 0.42), true)
	canvas.draw_circle(Vector2(0.0, -25.0), 11.0, Color(0.48, 0.28, 0.42))
	canvas.draw_circle(Vector2(5.0, -13.0), 2.5, Color(1.0, 0.88, 0.36))
	# Jendela loteng kristal
	canvas.draw_circle(Vector2(0.0, -64.0), 10.5, PAPER_EDGE)
	canvas.draw_circle(Vector2(0.0, -64.0), 8.0, gem_c)
	canvas.draw_circle(Vector2(-2.5, -66.5), 3.0, Color(1, 1, 1, 0.78))
	# Jendela samping kiri-kanan
	canvas.draw_rect(Rect2(-28.0, -34.0, 11.0, 12.0), gem_c.lightened(0.25), true)
	canvas.draw_rect(Rect2(17.0, -34.0, 11.0, 12.0), gem_c.lightened(0.25), true)

static func draw_crystal_tree(canvas: CanvasItem, c1: Color, c2: Color, phase: float) -> void:
	var sway_top: float = sin(phase * 2.4) * 3.0
	# Cutout kertas putih (batang + mahkota)
	canvas.draw_rect(Rect2(-12.0, -40.0, 24.0, 41.0), PAPER_EDGE, true)
	canvas.draw_circle(Vector2(-22.0 + sway_top * 0.5, -52.0), 27.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(22.0 + sway_top * 0.5, -50.0), 25.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(sway_top, -74.0), 31.0, PAPER_EDGE)
	# Batang kayu hangat
	canvas.draw_rect(Rect2(-7.5, -40.0, 15.0, 40.0), Color(0.72, 0.46, 0.30), true)
	canvas.draw_rect(Rect2(0.0, -40.0, 7.5, 40.0), Color(0.58, 0.36, 0.22), true)
	# Daun berlapis ala pop-up paper craft
	canvas.draw_circle(Vector2(-22.0 + sway_top * 0.5, -52.0), 22.0, c1)
	canvas.draw_circle(Vector2(22.0 + sway_top * 0.5, -50.0), 20.0, c2)
	canvas.draw_circle(Vector2(sway_top, -74.0), 26.0, c1.lightened(0.14))
	# Faset/kilau kristal di daun
	canvas.draw_circle(Vector2(-9.0 + sway_top, -83.0), 8.5, Color(1, 1, 1, 0.46))
	canvas.draw_circle(Vector2(14.0 + sway_top * 0.5, -57.0), 5.0, Color(1, 1, 1, 0.40))
	# Buah kristal mini berkilau
	canvas.draw_circle(Vector2(-15.0 + sway_top * 0.6, -54.0), 4.2, Color(1.0, 0.94, 0.52))
	canvas.draw_circle(Vector2(8.0 + sway_top * 0.8, -68.0), 4.2, Color(1.0, 0.94, 0.52))

static func draw_mini_tree(canvas: CanvasItem, c1: Color, c2: Color) -> void:
	canvas.draw_rect(Rect2(-8.0, -24.0, 16.0, 25.0), PAPER_EDGE, true)
	canvas.draw_circle(Vector2(-12.0, -34.0), 17.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(12.0, -32.0), 16.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(0.0, -48.0), 20.0, PAPER_EDGE)
	canvas.draw_rect(Rect2(-4.5, -24.0, 9.0, 24.0), Color(0.70, 0.46, 0.30), true)
	canvas.draw_circle(Vector2(-12.0, -34.0), 13.0, c1)
	canvas.draw_circle(Vector2(12.0, -32.0), 12.0, c2)
	canvas.draw_circle(Vector2(0.0, -48.0), 16.0, c1.lightened(0.16))
	canvas.draw_circle(Vector2(-5.0, -54.0), 5.5, Color(1, 1, 1, 0.45))

static func draw_crystal_bush(canvas: CanvasItem, leaf_c: Color, bloom_c: Color) -> void:
	canvas.draw_circle(Vector2(-16.0, -14.0), 17.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(16.0, -14.0), 17.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(0.0, -22.0), 21.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(-16.0, -14.0), 13.0, leaf_c)
	canvas.draw_circle(Vector2(16.0, -14.0), 13.0, leaf_c.darkened(0.08))
	canvas.draw_circle(Vector2(0.0, -22.0), 17.0, leaf_c.lightened(0.12))
	canvas.draw_circle(Vector2(-9.0, -22.0), 4.5, bloom_c)
	canvas.draw_circle(Vector2(8.0, -26.0), 4.5, bloom_c)
	canvas.draw_circle(Vector2(1.0, -14.0), 4.0, Color(1, 1, 1, 0.85))

static func draw_prism_tower(canvas: CanvasItem, body_c: Color, dome_c: Color, anim_time: float) -> void:
	canvas.draw_rect(Rect2(-30.0, -68.0, 60.0, 69.0), PAPER_EDGE, true)
	canvas.draw_circle(Vector2(0.0, -68.0), 30.0, PAPER_EDGE)
	canvas.draw_rect(Rect2(-25.0, -64.0, 50.0, 64.0), body_c, true)
	canvas.draw_rect(Rect2(6.0, -64.0, 19.0, 64.0), body_c.darkened(0.10), true)
	canvas.draw_circle(Vector2(0.0, -68.0), 25.0, dome_c)
	canvas.draw_circle(Vector2(-7.0, -76.0), 8.0, Color(1, 1, 1, 0.36))
	canvas.draw_circle(Vector2(0.0, -68.0), 11.0, Color(1.0, 0.94, 0.56))
	# Roda prisma berputar hidup
	var ang: float = anim_time * 1.1
	for g in range(6):
		var a: float = ang + float(g) * TAU / 6.0
		canvas.draw_circle(Vector2(0.0, -32.0) + Vector2(cos(a), sin(a)) * 15.0, 5.2, Color(1.0, 0.98, 0.90))
	canvas.draw_circle(Vector2(0.0, -32.0), 11.0, Color(1.0, 0.78, 0.24))
	canvas.draw_circle(Vector2(0.0, -32.0), 5.0, Color(1, 1, 1, 0.85))

static func draw_prism_arch(canvas: CanvasItem, dir_x: float, c1: Color, c2: Color) -> void:
	# Lengkungan pilar kristal berpendar (pengganti candy cane)
	canvas.draw_line(Vector2(0.0, 0.0), Vector2(0.0, -56.0), PAPER_EDGE, 20.0, true)
	canvas.draw_arc(Vector2(15.0 * dir_x, -56.0), 15.0, PI if dir_x > 0.0 else 0.0, TAU if dir_x > 0.0 else PI, 14, PAPER_EDGE, 20.0, true)
	canvas.draw_line(Vector2(0.0, -2.0), Vector2(0.0, -56.0), c1, 12.0, true)
	canvas.draw_line(Vector2(0.0, -4.0), Vector2(0.0, -52.0), c2, 5.0, true)
	canvas.draw_arc(Vector2(15.0 * dir_x, -56.0), 15.0, PI if dir_x > 0.0 else 0.0, TAU if dir_x > 0.0 else PI, 14, c1, 12.0, true)
	canvas.draw_arc(Vector2(15.0 * dir_x, -56.0), 15.0, PI if dir_x > 0.0 else 0.0, TAU if dir_x > 0.0 else PI, 14, c2, 5.0, true)
	# Permata gantung di ujung
	canvas.draw_circle(Vector2(30.0 * dir_x, -46.0), 8.0, PAPER_EDGE)
	canvas.draw_circle(Vector2(30.0 * dir_x, -46.0), 5.5, Color(1.0, 0.90, 0.36))

static func draw_sapphire_obelisk(canvas: CanvasItem, col: Color, anim_time: float) -> void:
	var pulse: float = 0.20 + 0.15 * sin(anim_time * 3.0)
	canvas.draw_circle(Vector2(0.0, -44.0), 36.0, Color(col.r, col.g, col.b, pulse))
	var back := PackedVector2Array([
		Vector2(-24.0, 1.0),
		Vector2(-29.0, -42.0),
		Vector2(0.0, -90.0),
		Vector2(29.0, -42.0),
		Vector2(24.0, 1.0),
	])
	canvas.draw_colored_polygon(back, PAPER_EDGE)
	var body := PackedVector2Array([
		Vector2(-19.0, -2.0),
		Vector2(-23.0, -42.0),
		Vector2(0.0, -82.0),
		Vector2(23.0, -42.0),
		Vector2(19.0, -2.0),
	])
	canvas.draw_colored_polygon(body, col)
	var facet := PackedVector2Array([
		Vector2(-19.0, -2.0),
		Vector2(-23.0, -42.0),
		Vector2(0.0, -82.0),
		Vector2(0.0, -2.0),
	])
	canvas.draw_colored_polygon(facet, Color(1, 1, 1, 0.24))
	canvas.draw_line(Vector2(-8.0, -56.0), Vector2(0.0, -74.0), Color(1, 1, 1, 0.85), 3.0, true)

static func draw_ice_crystal(canvas: CanvasItem, col: Color) -> void:
	var back := PackedVector2Array([
		Vector2(-18.0, 1.0),
		Vector2(-23.0, -22.0),
		Vector2(0.0, -48.0),
		Vector2(23.0, -22.0),
		Vector2(18.0, 1.0),
	])
	canvas.draw_colored_polygon(back, PAPER_EDGE)
	var pts := PackedVector2Array([
		Vector2(-13.0, -2.0),
		Vector2(-17.0, -22.0),
		Vector2(0.0, -42.0),
		Vector2(17.0, -22.0),
		Vector2(13.0, -2.0),
	])
	canvas.draw_colored_polygon(pts, col)
	var hi := PackedVector2Array([
		Vector2(-13.0, -2.0),
		Vector2(-17.0, -22.0),
		Vector2(0.0, -42.0),
		Vector2(0.0, -2.0),
	])
	canvas.draw_colored_polygon(hi, Color(1, 1, 1, 0.30))

static func draw_topaz_windmill(canvas: CanvasItem, anim_time: float) -> void:
	# Menara penyangga kertas
	var tower_bg := PackedVector2Array([
		Vector2(-24.0, 1.0),
		Vector2(-15.0, -64.0),
		Vector2(15.0, -64.0),
		Vector2(24.0, 1.0),
	])
	canvas.draw_colored_polygon(tower_bg, PAPER_EDGE)
	var tower := PackedVector2Array([
		Vector2(-19.0, -2.0),
		Vector2(-11.0, -60.0),
		Vector2(11.0, -60.0),
		Vector2(19.0, -2.0),
	])
	canvas.draw_colored_polygon(tower, Color(1.0, 0.88, 0.62))
	canvas.draw_rect(Rect2(-7.0, -22.0, 14.0, 20.0), Color(0.66, 0.38, 0.18), true)
	# Roda kincir topaz berputar di puncak
	var hub := Vector2(0.0, -62.0)
	canvas.draw_circle(hub, 32.0, PAPER_EDGE)
	canvas.draw_circle(hub, 27.0, Color(1.0, 0.60, 0.14))
	canvas.draw_circle(hub, 22.0, Color(1.0, 0.96, 0.82))
	canvas.draw_circle(hub, 18.0, Color(1.0, 0.78, 0.18))
	var ang: float = anim_time * 1.15
	for k in range(6):
		var a: float = ang + float(k) * TAU / 6.0
		canvas.draw_line(hub, hub + Vector2(cos(a), sin(a)) * 22.0, Color(1.0, 0.97, 0.88), 3.0, true)
	canvas.draw_circle(hub, 6.0, PAPER_EDGE)
	canvas.draw_circle(hub, 3.8, Color(0.98, 0.42, 0.24))

static func draw_ruby_peak(canvas: CanvasItem, anim_time: float) -> void:
	var cone_bg := PackedVector2Array([
		Vector2(-46.0, 1.0),
		Vector2(-16.0, -68.0),
		Vector2(16.0, -68.0),
		Vector2(46.0, 1.0),
	])
	canvas.draw_colored_polygon(cone_bg, PAPER_EDGE)
	var cone := PackedVector2Array([
		Vector2(-40.0, -2.0),
		Vector2(-13.0, -63.0),
		Vector2(13.0, -63.0),
		Vector2(40.0, -2.0),
	])
	canvas.draw_colored_polygon(cone, Color(0.42, 0.22, 0.30))
	var lava_p: float = 0.68 + 0.32 * sin(anim_time * 3.8)
	canvas.draw_circle(Vector2(0.0, -64.0), 17.0, Color(1.0, 0.44, 0.26, lava_p))
	canvas.draw_circle(Vector2(0.0, -64.0), 9.5, Color(1.0, 0.88, 0.36))
	canvas.draw_line(Vector2(-4.0, -58.0), Vector2(-14.0, -14.0), Color(1.0, 0.46, 0.26), 5.5, true)
	canvas.draw_line(Vector2(5.0, -58.0), Vector2(15.0, -20.0), Color(1.0, 0.70, 0.24), 4.5, true)

static func draw_gem_cairn(canvas: CanvasItem, c1: Color, c2: Color) -> void:
	canvas.draw_rect(Rect2(-28.0, -32.0, 56.0, 33.0), PAPER_EDGE, true)
	canvas.draw_rect(Rect2(-22.0, -58.0, 44.0, 28.0), PAPER_EDGE, true)
	canvas.draw_circle(Vector2(0.0, -64.0), 16.0, PAPER_EDGE)
	canvas.draw_rect(Rect2(-23.0, -28.0, 46.0, 26.0), c1, true)
	canvas.draw_rect(Rect2(-17.0, -53.0, 34.0, 24.0), c2, true)
	canvas.draw_circle(Vector2(0.0, -64.0), 11.5, c1.lightened(0.22))
	canvas.draw_circle(Vector2(-3.5, -67.5), 4.0, Color(1, 1, 1, 0.72))

static func draw_aurora_spire(canvas: CanvasItem, col: Color, anim_time: float) -> void:
	var glow: float = 0.22 + 0.16 * sin(anim_time * 2.6)
	canvas.draw_circle(Vector2(0.0, -48.0), 40.0, Color(col.r, col.g, col.b, glow))
	var main_bg := PackedVector2Array([
		Vector2(0.0, -96.0),
		Vector2(22.0, -44.0),
		Vector2(16.0, 1.0),
		Vector2(-16.0, 1.0),
		Vector2(-22.0, -44.0),
	])
	canvas.draw_colored_polygon(main_bg, PAPER_EDGE)
	var side_bg := PackedVector2Array([
		Vector2(24.0, -68.0),
		Vector2(37.0, -32.0),
		Vector2(28.0, 1.0),
		Vector2(10.0, 1.0),
	])
	canvas.draw_colored_polygon(side_bg, PAPER_EDGE)
	var main_pts := PackedVector2Array([
		Vector2(0.0, -88.0),
		Vector2(17.0, -44.0),
		Vector2(11.0, -2.0),
		Vector2(-11.0, -2.0),
		Vector2(-17.0, -44.0),
	])
	canvas.draw_colored_polygon(main_pts, col)
	var facet := PackedVector2Array([
		Vector2(0.0, -88.0),
		Vector2(-17.0, -44.0),
		Vector2(-11.0, -2.0),
		Vector2(0.0, -2.0),
	])
	canvas.draw_colored_polygon(facet, Color(1, 1, 1, 0.26))
	var side_pts := PackedVector2Array([
		Vector2(23.0, -61.0),
		Vector2(32.0, -32.0),
		Vector2(24.0, -2.0),
		Vector2(13.0, -2.0),
	])
	canvas.draw_colored_polygon(side_pts, col.lightened(0.24))

static func draw_lamp_post(canvas: CanvasItem, glow_c: Color, anim_time: float = 0.0) -> void:
	var pulse: float = 0.24 + 0.14 * sin(anim_time * 3.4)
	canvas.draw_line(Vector2(0.0, 0.0), Vector2(0.0, -52.0), PAPER_EDGE, 10.5, true)
	canvas.draw_circle(Vector2(0.0, -56.0), 13.5, PAPER_EDGE)
	canvas.draw_line(Vector2(0.0, -1.0), Vector2(0.0, -50.0), Color(0.36, 0.44, 0.64), 5.0, true)
	canvas.draw_circle(Vector2(0.0, -56.0), 19.0, Color(glow_c.r, glow_c.g, glow_c.b, pulse))
	canvas.draw_circle(Vector2(0.0, -56.0), 9.2, glow_c.lightened(0.30))
	canvas.draw_circle(Vector2(-2.5, -58.5), 3.2, Color(1, 1, 1, 0.85))

static func draw_cloud(canvas: CanvasItem, pos: Vector2, sc: float, alpha: float = 0.72) -> void:
	var c := Color(1.0, 1.0, 1.0, alpha)
	canvas.draw_circle(pos + Vector2(-18.0 * sc, 4.0 * sc), 16.0 * sc, c)
	canvas.draw_circle(pos + Vector2(18.0 * sc, 4.0 * sc), 15.0 * sc, c)
	canvas.draw_circle(pos + Vector2(0.0, -5.0 * sc), 20.0 * sc, c)
