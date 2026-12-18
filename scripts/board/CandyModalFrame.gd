class_name CandyModalFrame
extends RefCounted
# CandyModalFrame.gd — Bingkai Modal Kristal Original Kilara (tanpa gaya Candy Crush),
# dilengkapi judul 3D Anime-Pop, bintang mahkota 3D, dan layout center anti-overflow.


static func draw_anime_3d_text(canvas: CanvasItem, font: Font, center: Vector2, text: String, fsz: int, face_col: Color, outline_col: Color, extrude_col: Color, alpha: float = 1.0, depth_px: float = 5.0, outline_w: int = 7) -> void:
	if text.is_empty() or alpha <= 0.01:
		return
	var tsize: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	var ascent: float = font.get_ascent(fsz)
	var front_pos := Vector2(center.x - tsize.x * 0.5, center.y + ascent * 0.34 - depth_px * 0.45)

	# 1. Soft drop shadow
	var sh_pos := front_pos + Vector2(0.0, depth_px + 3.0)
	var sh_col := Color(0.08, 0.04, 0.20, 0.34 * alpha)
	canvas.draw_string_outline(font, sh_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline_w + 2, sh_col)
	canvas.draw_string(font, sh_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, sh_col)

	# 2. Multi-step 3D block extrusion (gaya angka 3D di lobi)
	var steps: int = maxi(3, int(round(depth_px)))
	var deep_ext := extrude_col.darkened(0.32)
	var deep_out := outline_col.darkened(0.22)
	for i in range(steps, 0, -1):
		var frac: float = float(i) / float(steps)
		var p_i := front_pos + Vector2(0.0, depth_px * frac)
		var oc := outline_col.lerp(deep_out, frac)
		oc.a *= alpha
		var ec := extrude_col.lerp(deep_ext, frac)
		ec.a *= alpha
		canvas.draw_string_outline(font, p_i, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline_w, oc)
		canvas.draw_string(font, p_i, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, ec)

	# 3. Sharp front outline
	var front_out := outline_col
	front_out.a *= alpha
	canvas.draw_string_outline(font, front_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline_w, front_out)

	# 4. 3-tone sculpted anime bevel
	var face_top := face_col.lightened(0.45)
	face_top.a *= alpha
	var face_shade := face_col.darkened(0.18)
	face_shade.a *= alpha
	var face_main := face_col
	face_main.a *= alpha
	canvas.draw_string(font, front_pos + Vector2(0.0, -2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, face_top)
	canvas.draw_string(font, front_pos + Vector2(0.0, 1.4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, face_shade)
	canvas.draw_string(font, front_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, face_main)

	# 5. Specular glass glint top-left
	canvas.draw_string(font, front_pos + Vector2(-1.0, -1.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1.0, 1.0, 1.0, 0.34 * alpha))


class AnimeTitle extends Control:
	var text: String = ""
	var font_size: int = 36
	var face_col: Color = Color(1.0, 0.34, 0.64)
	var outline_col: Color = Color(0.32, 0.06, 0.24)
	var extrude_col: Color = Color(0.76, 0.14, 0.44)
	var depth_px: float = 5.5
	var outline_w: int = 7

	func setup(p_text: String, p_fsz: int, p_face: Color, p_outline: Color, p_extrude: Color, p_depth: float = 5.5, p_outline_w: int = 7) -> void:
		text = p_text
		font_size = p_fsz
		face_col = p_face
		outline_col = p_outline
		extrude_col = p_extrude
		depth_px = p_depth
		outline_w = p_outline_w
		custom_minimum_size = Vector2(0, float(p_fsz) + p_depth + 16.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func set_text_value(p_text: String) -> void:
		text = p_text
		queue_redraw()

	func _draw() -> void:
		if text.is_empty():
			return
		var font: Font = ThemeDB.fallback_font
		var fsz: int = font_size
		var max_w: float = maxf(120.0, size.x - 16.0)
		while fsz > 18 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > max_w:
			fsz -= 2
		CandyModalFrame.draw_anime_3d_text(self, font, Vector2(size.x * 0.5, size.y * 0.52), text, fsz, face_col, outline_col, extrude_col, 1.0, depth_px, outline_w)


class CrystalStars extends Control:
	var earned: int = 0
	var star_scale: float = 1.0

	func setup(p_earned: int, p_scale: float = 1.0) -> void:
		earned = clampi(p_earned, 0, 3)
		star_scale = p_scale
		custom_minimum_size = Vector2(210.0 * p_scale, 74.0 * p_scale)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func set_earned(p_earned: int) -> void:
		earned = clampi(p_earned, 0, 3)
		queue_redraw()

	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.58
		var sp: float = 64.0 * star_scale
		var positions := [
			Vector2(cx - sp, cy + 5.0 * star_scale),
			Vector2(cx, cy - 8.0 * star_scale),
			Vector2(cx + sp, cy + 5.0 * star_scale),
		]
		var radii := [24.0 * star_scale, 31.0 * star_scale, 24.0 * star_scale]
		for i in range(3):
			_draw_crystal_star(positions[i], radii[i], i < earned)

	func _draw_crystal_star(center: Vector2, r: float, lit: bool) -> void:
		var inner_r: float = r * 0.46
		var pts := PackedVector2Array()
		var sh_pts := PackedVector2Array()
		var sh_off := Vector2(0.0, 4.0)
		for k in range(10):
			var ang: float = -PI * 0.5 + float(k) * (PI / 5.0)
			var rr: float = r if (k % 2 == 0) else inner_r
			var p: Vector2 = center + Vector2(cos(ang), sin(ang)) * rr
			pts.append(p)
			sh_pts.append(p + sh_off)
		draw_colored_polygon(sh_pts, Color(0.18, 0.08, 0.28, 0.28))
		if lit:
			draw_colored_polygon(pts, Color(1.0, 0.78, 0.10))
			# Facet atas lebih terang agar terasa 3D kristal
			var top_facet := PackedVector2Array([pts[0], pts[1], center, pts[9]])
			draw_colored_polygon(top_facet, Color(1.0, 0.96, 0.62, 0.85))
			var right_facet := PackedVector2Array([pts[2], pts[3], center, pts[1]])
			draw_colored_polygon(right_facet, Color(1.0, 0.86, 0.26, 0.75))
			var closed := PackedVector2Array(pts)
			closed.append(pts[0])
			draw_polyline(closed, Color(0.68, 0.34, 0.02), 3.0, true)
			draw_circle(center + Vector2(-r * 0.18, -r * 0.24), r * 0.14, Color(1.0, 1.0, 1.0, 0.88))
		else:
			draw_colored_polygon(pts, Color(0.86, 0.82, 0.90, 0.92))
			var closed2 := PackedVector2Array(pts)
			closed2.append(pts[0])
			draw_polyline(closed2, Color(0.66, 0.60, 0.74, 0.92), 2.6, true)


class CrystalCardBg extends Control:
	var accent_primary: Color = Color(0.56, 0.26, 0.88)
	var accent_light: Color = Color(0.92, 0.68, 1.0)
	var body_top: Color = Color(0.99, 0.97, 1.0, 0.99)
	var body_bottom: Color = Color(0.95, 0.92, 0.99, 0.99)
	var divider_y_ratio: float = 0.62

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 24.0 or h <= 24.0:
			return
		var cx: float = w * 0.5

		# 1. Bayangan lembut berlapis di belakang kartu kristal
		var sh1 := StyleBoxFlat.new()
		sh1.bg_color = Color(0.10, 0.05, 0.24, 0.36)
		sh1.set_corner_radius_all(34)
		draw_style_box(sh1, Rect2(Vector2(0, 12), Vector2(w, h)))

		# 2. Outer Crystal Bezel (bevel permata halus tanpa belang permen)
		var outer_sb := StyleBoxFlat.new()
		outer_sb.bg_color = accent_primary
		outer_sb.border_color = Color(1.0, 1.0, 1.0, 0.92)
		outer_sb.set_border_width_all(3)
		outer_sb.set_corner_radius_all(clampi(int(min_sz.y * 0.5), 24, 46))
		draw_style_box(outer_sb, Rect2(Vector2.ZERO, Vector2(w, h)))

		# Lapisan rim cahaya pastel bagian dalam bezel
		var mid_sb := StyleBoxFlat.new()
		mid_sb.bg_color = accent_light
		mid_sb.set_corner_radius_all(28)
		draw_style_box(mid_sb, Rect2(Vector2(5, 5), Vector2(w - 10, h - 10)))

		# 3. Badan Kartu Frosted Pearl-Quartz (bersih, mewah, kontras tinggi)
		var inner_sb := StyleBoxFlat.new()
		inner_sb.bg_color = body_top
		inner_sb.border_color = Color(1.0, 1.0, 1.0, 0.96)
		inner_sb.set_border_width_all(2)
		inner_sb.set_corner_radius_all(24)
		draw_style_box(inner_sb, Rect2(Vector2(10, 10), Vector2(w - 20, h - 20)))

		# Gradasi bawah halus + kilau kaca lembut di bagian atas dalam
		var lower_sb := StyleBoxFlat.new()
		lower_sb.bg_color = body_bottom
		lower_sb.corner_radius_bottom_left = 22
		lower_sb.corner_radius_bottom_right = 22
		draw_style_box(lower_sb, Rect2(Vector2(12, h * 0.56), Vector2(w - 24, h * 0.44 - 12)))

		# Kilau sudut kristal diagonal halus (signature Kilara gem)
		var facet_tl := PackedVector2Array([
			Vector2(16, 46), Vector2(46, 16), Vector2(88, 16), Vector2(16, 88)
		])
		draw_colored_polygon(facet_tl, Color(accent_light.r, accent_light.g, accent_light.b, 0.24))
		var facet_br := PackedVector2Array([
			Vector2(w - 16, h - 46), Vector2(w - 46, h - 16), Vector2(w - 86, h - 16), Vector2(w - 16, h - 86)
		])
		draw_colored_polygon(facet_br, Color(accent_light.r, accent_light.g, accent_light.b, 0.20))

		# 4. Mahkota Berlian Kilara mengambang rapi di tengah tepi atas
		var crest_c := Vector2(cx, 2.0)
		# Sayap kristal tipis kiri-kanan
		var wing_l := PackedVector2Array([
			crest_c + Vector2(-58, 4), crest_c + Vector2(-20, -6), crest_c + Vector2(-14, 8)
		])
		var wing_r := PackedVector2Array([
			crest_c + Vector2(58, 4), crest_c + Vector2(20, -6), crest_c + Vector2(14, 8)
		])
		draw_colored_polygon(wing_l, accent_light)
		draw_colored_polygon(wing_r, accent_light)
		# Permata berlian 3D utama di puncak
		var gem_out := PackedVector2Array([
			crest_c + Vector2(0, -24),
			crest_c + Vector2(22, 0),
			crest_c + Vector2(0, 20),
			crest_c + Vector2(-22, 0),
		])
		draw_colored_polygon(gem_out, Color(1.0, 1.0, 1.0))
		var gem_in := PackedVector2Array([
			crest_c + Vector2(0, -19),
			crest_c + Vector2(17, 0),
			crest_c + Vector2(0, 15),
			crest_c + Vector2(-17, 0),
		])
		draw_colored_polygon(gem_in, accent_primary)
		var gem_hi := PackedVector2Array([
			crest_c + Vector2(0, -18),
			crest_c + Vector2(10, -2),
			crest_c + Vector2(0, 2),
			crest_c + Vector2(-10, -2),
		])
		draw_colored_polygon(gem_hi, Color(1.0, 1.0, 1.0, 0.65))

		# 5. Garis pemisah berlian halus di atas zona tombol
		var dy: float = h * divider_y_ratio
		draw_line(Vector2(36.0, dy), Vector2(cx - 16.0, dy), Color(accent_primary.r, accent_primary.g, accent_primary.b, 0.22), 2.0, true)
		draw_line(Vector2(cx + 16.0, dy), Vector2(w - 36.0, dy), Color(accent_primary.r, accent_primary.g, accent_primary.b, 0.22), 2.0, true)
		var mid_d := PackedVector2Array([
			Vector2(cx, dy - 6.0), Vector2(cx + 7.0, dy), Vector2(cx, dy + 6.0), Vector2(cx - 7.0, dy)
		])
		draw_colored_polygon(mid_d, Color(accent_primary.r, accent_primary.g, accent_primary.b, 0.45))

		# 6. 4-point crystal sparkles halus di pojok kiri-atas & kanan-bawah
		_draw_sparkle(Vector2(34.0, 34.0), 7.5, Color(accent_primary.r, accent_primary.g, accent_primary.b, 0.36))
		_draw_sparkle(Vector2(w - 34.0, h - 34.0), 6.5, Color(accent_primary.r, accent_primary.g, accent_primary.b, 0.30))

	func _draw_sparkle(p: Vector2, r: float, col: Color) -> void:
		draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), col, 2.0, true)
		draw_line(p + Vector2(0, -r), p + Vector2(0, r), col, 2.0, true)


static func glossy_pill_btn(txt: String, bg: Color, border: Color, fsz: int = 24, min_sz: Vector2 = Vector2(280, 68)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", bg.darkened(0.52))
	b.add_theme_constant_override("outline_size", 5)

	var make_sb := func(c: Color, bd: Color, sh: int, btm_w: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.border_color = bd
		sb.border_width_left = 3
		sb.border_width_right = 3
		sb.border_width_top = 3
		sb.border_width_bottom = btm_w
		sb.set_corner_radius_all(30)
		sb.content_margin_left = 22.0
		sb.content_margin_right = 22.0
		sb.content_margin_top = 10.0
		sb.content_margin_bottom = 12.0
		sb.shadow_color = c.darkened(0.50)
		sb.shadow_size = sh
		sb.shadow_offset = Vector2(0, 4)
		return sb

	b.add_theme_stylebox_override("normal", make_sb.call(bg, border, 6, 6))
	b.add_theme_stylebox_override("hover", make_sb.call(bg.lightened(0.08), Color(1, 1, 1), 7, 6))
	b.add_theme_stylebox_override("pressed", make_sb.call(bg.darkened(0.10), border, 2, 3))
	return b


static func make_close_btn(on_close: Callable) -> Button:
	var cb := Button.new()
	cb.text = "X"
	cb.custom_minimum_size = Vector2(62, 62)
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_size_override("font_size", 26)
	cb.add_theme_color_override("font_color", Color(1, 1, 1))
	cb.add_theme_color_override("font_outline_color", Color(0.46, 0.06, 0.20))
	cb.add_theme_constant_override("outline_size", 4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.92, 0.22, 0.42)
	sb.border_color = Color(1.0, 0.94, 0.98)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(31)
	sb.shadow_color = Color(0.24, 0.06, 0.20, 0.40)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	cb.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(1.0, 0.30, 0.50)
	cb.add_theme_stylebox_override("hover", sb_h)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.76, 0.14, 0.32)
	cb.add_theme_stylebox_override("pressed", sb_p)
	cb.pressed.connect(func():
		Sfx.play("click")
		on_close.call()
	)
	return cb


static func create_hanging_modal(parent_dim: Control, width_px: float, accent_primary: Color, accent_light: Color, divider_ratio: float, on_close: Callable) -> Dictionary:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent_dim.add_child(cc)

	# PanelContainer dengan margin 0 agar bg & pad selalu 100% identik ukurannya (ANTI-OVERFLOW!)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(width_px, 0)
	pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	cc.add_child(pc)

	var bg := CrystalCardBg.new()
	bg.accent_primary = accent_primary
	bg.accent_light = accent_light
	bg.divider_y_ratio = divider_ratio
	bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_child(bg)

	# MarginContainer memberi jarak lega di semua sisi agar isi & tombol selalu rapi DI DALAM bingkai
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 32)
	pad.add_theme_constant_override("margin_right", 32)
	pad.add_theme_constant_override("margin_top", 38)
	pad.add_theme_constant_override("margin_bottom", 32)
	pc.add_child(pad)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 14)
	pad.add_child(vb)

	# Tombol X bulat kristal mengambang di pojok kanan atas
	var close_holder := Control.new()
	close_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	close_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(close_holder)

	var close_btn: Button = make_close_btn(on_close)
	close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = -44.0
	close_btn.offset_right = 18.0
	close_btn.offset_top = -18.0
	close_btn.offset_bottom = 44.0
	close_holder.add_child(close_btn)

	# Animasi pop-in elastis TANPA mengubah position.y (agar CenterContainer selalu dead-center!)
	pc.modulate.a = 0.0
	pc.scale = Vector2(0.86, 0.86)
	pc.call_deferred("set_pivot_offset", Vector2(width_px * 0.5, 240.0))
	var tw := parent_dim.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pc, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pc, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	return {"card": pc, "vbox": vb, "close_btn": close_btn}
