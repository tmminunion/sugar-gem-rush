class_name CandyModalFrame
extends RefCounted
# CandyModalFrame.gd — Bingkai Modal Gantung Bergaris Permen Besar & Estetik (dipakai EndModal & MainLobby).

class HangingCardBg extends Control:
	var stripe_a: Color = Color(0.98, 0.34, 0.62)
	var stripe_b: Color = Color(1.0, 0.78, 0.88)
	var body_col: Color = Color(1.0, 0.90, 0.90, 0.99)
	var inner_box_col: Color = Color(1.0, 0.95, 0.93, 0.96)
	var divider_y_ratio: float = 0.56

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 20.0 or h <= 20.0:
			return

		# 1. Tali gantung dari atas layar ke puncak lengkung kartu
		var cx: float = w * 0.5
		draw_line(Vector2(cx, -520.0), Vector2(cx, -12.0), stripe_a.darkened(0.08), 7.0, true)
		draw_line(Vector2(cx - 1.5, -520.0), Vector2(cx - 1.5, -12.0), Color(1.0, 0.78, 0.88, 0.75), 2.2, true)

		# 2. Bayangan lembut belakang kartu
		var sh_sb := StyleBoxFlat.new()
		sh_sb.bg_color = Color(0.14, 0.06, 0.22, 0.36)
		sh_sb.set_corner_radius_all(36)
		draw_style_box(sh_sb, Rect2(Vector2(0, 10), Vector2(w, h)))

		# 3. Puncak lengkung atas + lubang gantungan (eyelet)
		var arch_pts := PackedVector2Array()
		for i in range(25):
			var t: float = float(i) / 24.0
			var ax: float = lerpf(w * 0.16, w * 0.84, t)
			var ay: float = -sin(t * PI) * 26.0 + 12.0
			arch_pts.append(Vector2(ax, ay))
		arch_pts.append(Vector2(w * 0.84, 32.0))
		arch_pts.append(Vector2(w * 0.16, 32.0))
		draw_colored_polygon(arch_pts, stripe_a)

		# 4. Bingkai luar bergaris candy-cane (pink & pastel)
		var outer_sb := StyleBoxFlat.new()
		outer_sb.bg_color = stripe_a
		outer_sb.border_color = Color(1.0, 0.96, 0.98)
		outer_sb.set_border_width_all(3)
		outer_sb.set_corner_radius_all(34)
		draw_style_box(outer_sb, Rect2(Vector2.ZERO, Vector2(w, h)))

		# Garis miring permen di sepanjang bingkai luar
		var sx: float = -h
		while sx < w + h:
			var band := PackedVector2Array([
				Vector2(clampf(sx, 8.0, w - 8.0), 4.0),
				Vector2(clampf(sx + 18.0, 8.0, w - 8.0), 4.0),
				Vector2(clampf(sx + 18.0 + 26.0, 8.0, w - 8.0), 16.0),
				Vector2(clampf(sx + 26.0, 8.0, w - 8.0), 16.0),
			])
			draw_colored_polygon(band, stripe_b)
			var band_b := PackedVector2Array([
				Vector2(clampf(sx, 8.0, w - 8.0), h - 16.0),
				Vector2(clampf(sx + 18.0, 8.0, w - 8.0), h - 16.0),
				Vector2(clampf(sx + 18.0 + 26.0, 8.0, w - 8.0), h - 4.0),
				Vector2(clampf(sx + 26.0, 8.0, w - 8.0), h - 4.0),
			])
			draw_colored_polygon(band_b, stripe_b)
			sx += 44.0

		# Garis miring di sisi kiri & kanan bingkai
		var sy: float = 20.0
		while sy < h - 20.0:
			draw_rect(Rect2(4.0, sy, 10.0, 18.0), stripe_b, true)
			draw_rect(Rect2(w - 14.0, sy + 12.0, 10.0, 18.0), stripe_b, true)
			sy += 42.0

		# 5. Isi kartu utama (krem-peach hangat & elegan)
		var inner_sb := StyleBoxFlat.new()
		inner_sb.bg_color = body_col
		inner_sb.border_color = Color(1.0, 1.0, 1.0, 0.92)
		inner_sb.set_border_width_all(3)
		inner_sb.set_corner_radius_all(26)
		draw_style_box(inner_sb, Rect2(Vector2(13, 13), Vector2(w - 26, h - 26)))

		# Lengkung atas dalam lembut
		var in_arch := PackedVector2Array()
		for i in range(21):
			var t2: float = float(i) / 20.0
			var ax2: float = lerpf(w * 0.22, w * 0.78, t2)
			var ay2: float = -sin(t2 * PI) * 16.0 + 18.0
			in_arch.append(Vector2(ax2, ay2))
		in_arch.append(Vector2(w * 0.78, 34.0))
		in_arch.append(Vector2(w * 0.22, 34.0))
		draw_colored_polygon(in_arch, body_col)

		# Eyelet cincin gantungan di puncak
		draw_circle(Vector2(cx, -12.0), 12.0, stripe_a)
		draw_circle(Vector2(cx, -12.0), 8.5, stripe_b)
		draw_circle(Vector2(cx, -12.0), 4.5, Color(0.24, 0.14, 0.34, 0.88))

		# Garis pemisah putus-putus lembut di tengah kartu
		var dy: float = h * divider_y_ratio
		var dx: float = 28.0
		while dx < w - 34.0:
			draw_line(Vector2(dx, dy), Vector2(minf(dx + 10.0, w - 28.0), dy), Color(0.84, 0.56, 0.66, 0.45), 2.0, true)
			dx += 18.0


static func glossy_pill_btn(txt: String, bg: Color, border: Color, fsz: int = 24, min_sz: Vector2 = Vector2(280, 68)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", bg.darkened(0.45))
	b.add_theme_constant_override("outline_size", 5)

	var make_sb := func(c: Color, bd: Color, sh: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.border_color = bd
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(34)
		sb.content_margin_left = 22.0
		sb.content_margin_right = 22.0
		sb.content_margin_top = 10.0
		sb.content_margin_bottom = 12.0
		sb.shadow_color = c.darkened(0.48)
		sb.shadow_size = sh
		sb.shadow_offset = Vector2(0, 5)
		return sb

	b.add_theme_stylebox_override("normal", make_sb.call(bg, border, 6))
	b.add_theme_stylebox_override("hover", make_sb.call(bg.lightened(0.08), Color(1, 1, 1), 7))
	b.add_theme_stylebox_override("pressed", make_sb.call(bg.darkened(0.10), border, 2))
	return b


static func make_close_btn(on_close: Callable) -> Button:
	var cb := Button.new()
	cb.text = "X"
	cb.custom_minimum_size = Vector2(54, 54)
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_size_override("font_size", 24)
	cb.add_theme_color_override("font_color", Color(1, 1, 1))
	cb.add_theme_color_override("font_outline_color", Color(0.55, 0.04, 0.08))
	cb.add_theme_constant_override("outline_size", 4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.22, 0.20)
	sb.border_color = Color(1.0, 0.88, 0.88)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(27)
	sb.shadow_color = Color(0.32, 0.04, 0.08, 0.42)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	cb.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(1.0, 0.30, 0.26)
	cb.add_theme_stylebox_override("hover", sb_h)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.78, 0.14, 0.14)
	cb.add_theme_stylebox_override("pressed", sb_p)
	cb.pressed.connect(func():
		Sfx.play("click")
		on_close.call()
	)
	return cb


static func create_hanging_modal(parent_dim: Control, width_px: float, stripe_primary: Color, stripe_light: Color, divider_ratio: float, on_close: Callable) -> Dictionary:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent_dim.add_child(cc)

	var card_root := Control.new()
	card_root.custom_minimum_size = Vector2(width_px, 0)
	cc.add_child(card_root)

	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(width_px, 0)
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 30.0
	empty_sb.content_margin_right = 30.0
	empty_sb.content_margin_top = 34.0
	empty_sb.content_margin_bottom = 32.0
	pc.add_theme_stylebox_override("panel", empty_sb)
	cc.remove_child(card_root)
	card_root.queue_free()
	cc.add_child(pc)

	var bg := HangingCardBg.new()
	bg.stripe_a = stripe_primary
	bg.stripe_b = stripe_light
	bg.divider_y_ratio = divider_ratio
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.show_behind_parent = true
	pc.add_child(bg)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	pc.add_child(vb)

	# Tombol X merah bulat mengambang di pojok kanan atas
	var close_holder := Control.new()
	close_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(close_holder)

	var close_btn: Button = make_close_btn(on_close)
	close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = -42.0
	close_btn.offset_right = 12.0
	close_btn.offset_top = -12.0
	close_btn.offset_bottom = 42.0
	close_holder.add_child(close_btn)

	# Animasi turun & memantul lembut seperti papan gantung
	pc.modulate.a = 0.0
	var tw := parent_dim.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pc, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pc.position.y -= 48.0
	tw.tween_property(pc, "position:y", pc.position.y + 48.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	return {"card": pc, "vbox": vb, "close_btn": close_btn}
