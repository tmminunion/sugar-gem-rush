class_name SkillFooterDock
extends RefCounted
# SkillFooterDock.gd — Footer Skill Kristal Estetik dengan 6 Skill + Ikon Vektor + Limit Stok per Level.


class SkillOrbButton extends Control:
	signal triggered(skill_id: String)

	var skill_id: String = ""
	var title_txt: String = ""
	var accent: Color = Color(0.96, 0.24, 0.56)
	var accent_hi: Color = Color(1.0, 0.78, 0.90)
	var stock: int = 1
	var max_stock: int = 1
	var active_mode: bool = false
	var _t: float = 0.0
	var _press_scale: float = 1.0
	var _seen_touch: bool = false
	var _last_tap_ms: int = 0

	func setup(p_id: String, p_title: String, p_accent: Color, p_hi: Color, p_stock: int, p_max: int) -> void:
		skill_id = p_id
		title_txt = p_title
		accent = p_accent
		accent_hi = p_hi
		stock = p_stock
		max_stock = p_max
		custom_minimum_size = Vector2(72, 86)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_STOP
		queue_redraw()

	func set_state(p_stock: int, p_active: bool) -> void:
		stock = maxi(0, p_stock)
		active_mode = p_active
		queue_redraw()

	func _process(delta: float) -> void:
		if active_mode or absf(_press_scale - 1.0) > 0.005:
			_t += delta
			_press_scale = lerpf(_press_scale, 1.0, minf(1.0, delta * 12.0))
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var tapped: bool = false
		if event is InputEventScreenTouch:
			_seen_touch = true
			var st := event as InputEventScreenTouch
			if st.pressed:
				tapped = true
		elif event is InputEventMouseButton and not _seen_touch:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				tapped = true
		if tapped:
			var now_ms: int = Time.get_ticks_msec()
			if now_ms - _last_tap_ms < 220:
				accept_event()
				return
			_last_tap_ms = now_ms
			_press_scale = 0.88
			queue_redraw()
			triggered.emit(skill_id)
			accept_event()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 12.0 or h <= 12.0:
			return
		var empty_stock: bool = stock <= 0
		var r: float = minf(w * 0.42, (h - 22.0) * 0.46) * _press_scale
		var ctr := Vector2(w * 0.5, r + 9.0)

		# 1. Aura aktif berdenyut jika skill targeting sedang dipilih
		if active_mode and not empty_stock:
			var pulse: float = 1.0 + sin(_t * 7.5) * 0.09
			draw_circle(ctr, r * 1.24 * pulse, Color(1.0, 0.90, 0.28, 0.34))
			draw_arc(ctr, r * 1.16 * pulse, 0.0, TAU, 32, Color(1.0, 0.94, 0.42, 0.96), 3.4, true)
			for si in range(4):
				var ang: float = _t * 3.2 + float(si) * (PI * 0.5)
				var sp: Vector2 = ctr + Vector2(cos(ang), sin(ang)) * (r * 1.18)
				draw_circle(sp, 3.2, Color(1.0, 1.0, 0.82, 0.96))

		# 2. Bayangan lembut & Medali Kristal 3D
		var base_col: Color = Color(0.68, 0.66, 0.76, 0.85) if empty_stock else accent
		var rim_col: Color = Color(0.88, 0.86, 0.92, 0.90) if empty_stock else accent_hi
		draw_circle(ctr + Vector2(0, 4.5), r + 1.5, Color(0.14, 0.06, 0.28, 0.24))
		draw_circle(ctr, r + 3.0, Color(1.0, 1.0, 1.0, 0.96))
		draw_circle(ctr, r + 0.5, base_col.darkened(0.24))
		draw_circle(ctr + Vector2(0, -1.5), r - 1.5, base_col)
		# Kilau kaca lembut di paruh atas medali
		draw_arc(ctr + Vector2(0, -1.5), r - 3.5, PI * 1.12, PI * 1.88, 18, Color(1.0, 1.0, 1.0, 0.55 if not empty_stock else 0.22), 3.2, true)
		draw_circle(ctr + Vector2(-r * 0.26, -r * 0.36), r * 0.22, Color(1.0, 1.0, 1.0, 0.26 if not empty_stock else 0.12))
		draw_arc(ctr, r + 1.0, 0.0, TAU, 28, rim_col, 2.2, true)

		# 3. Ikon Vektor Khas per Skill (tanpa emoji Android yang rusak)
		var ic_a: float = 0.48 if empty_stock else 1.0
		_draw_skill_icon(ctr, r * 0.62, ic_a)

		# 4. Badge Limit Stok di pojok kanan atas medali
		var bp := ctr + Vector2(r * 0.74, -r * 0.70)
		var b_bg: Color = Color(0.56, 0.54, 0.64) if empty_stock else (Color(1.0, 0.72, 0.08) if active_mode else Color(0.24, 0.12, 0.44))
		draw_circle(bp, 12.0, Color(1.0, 1.0, 1.0, 0.98))
		draw_circle(bp, 10.0, b_bg)
		var font: Font = ThemeDB.fallback_font
		var st_txt: String = str(stock)
		draw_string(font, bp + Vector2(-10.0, 5.0), st_txt, HORIZONTAL_ALIGNMENT_CENTER, 20.0, 14, Color(1.0, 1.0, 1.0))

		# 5. Label Nama Skill rapi di bawah medali
		var lbl_y: float = h - 4.0
		var lbl_col: Color = Color(0.54, 0.50, 0.62) if empty_stock else Color(0.26, 0.14, 0.46)
		var show_txt: String = "PILIH!" if (active_mode and not empty_stock) else title_txt
		draw_string_outline(font, Vector2(0.0, lbl_y), show_txt, HORIZONTAL_ALIGNMENT_CENTER, w, 12, 3, Color(1.0, 1.0, 1.0, 0.95))
		draw_string(font, Vector2(0.0, lbl_y), show_txt, HORIZONTAL_ALIGNMENT_CENTER, w, 12, lbl_col)

	func _draw_skill_icon(c: Vector2, s: float, a: float) -> void:
		var white := Color(1.0, 1.0, 1.0, a)
		var gold := Color(1.0, 0.92, 0.42, a)
		if skill_id == "hammer":
			# Gagang palu miring 45 derajat + kepala palu kristal
			draw_line(c + Vector2(-s * 0.68, s * 0.68), c + Vector2(s * 0.20, -s * 0.20), Color(1.0, 0.86, 0.56, a), 5.5, true)
			var head := PackedVector2Array([
				c + Vector2(-s * 0.24, -s * 0.72),
				c + Vector2(s * 0.74, s * 0.24),
				c + Vector2(s * 0.42, s * 0.56),
				c + Vector2(-s * 0.56, -s * 0.40),
			])
			draw_colored_polygon(head, white)
			draw_polyline(head, gold, 1.8, true)
		elif skill_id == "nova":
			# Sinar laser silang 4-arah + inti berkilau
			draw_line(c + Vector2(-s * 0.95, 0), c + Vector2(s * 0.95, 0), white, 5.5, true)
			draw_line(c + Vector2(0, -s * 0.95), c + Vector2(0, s * 0.95), white, 5.5, true)
			draw_line(c + Vector2(-s * 0.52, -s * 0.52), c + Vector2(s * 0.52, s * 0.52), gold, 2.4, true)
			draw_line(c + Vector2(s * 0.52, -s * 0.52), c + Vector2(-s * 0.52, s * 0.52), gold, 2.4, true)
			draw_circle(c, s * 0.34, gold)
			draw_circle(c, s * 0.18, white)
		elif skill_id == "bomb":
			# Bola ledakan 3x3 kristal + sumbu percikan
			draw_circle(c + Vector2(0, s * 0.14), s * 0.64, Color(0.24, 0.10, 0.32, a))
			draw_arc(c + Vector2(0, s * 0.14), s * 0.64, 0.0, TAU, 24, white, 2.6, true)
			draw_circle(c + Vector2(-s * 0.20, -s * 0.04), s * 0.18, Color(1.0, 1.0, 1.0, 0.65 * a))
			draw_line(c + Vector2(s * 0.08, -s * 0.44), c + Vector2(s * 0.42, -s * 0.76), gold, 3.0, true)
			draw_circle(c + Vector2(s * 0.48, -s * 0.80), s * 0.24, gold)
			draw_circle(c + Vector2(s * 0.48, -s * 0.80), s * 0.11, white)
		elif skill_id == "shuffle":
			# Dua panah melingkar putar (acak papan)
			draw_arc(c, s * 0.64, -PI * 0.82, PI * 0.12, 16, white, 3.8, true)
			draw_arc(c, s * 0.64, PI * 0.18, PI * 1.12, 16, white, 3.8, true)
			var arr1 := PackedVector2Array([
				c + Vector2(s * 0.64, s * 0.22),
				c + Vector2(s * 0.36, -s * 0.04),
				c + Vector2(s * 0.84, -s * 0.10),
			])
			var arr2 := PackedVector2Array([
				c + Vector2(-s * 0.64, -s * 0.22),
				c + Vector2(-s * 0.36, s * 0.04),
				c + Vector2(-s * 0.84, s * 0.10),
			])
			draw_colored_polygon(arr1, gold)
			draw_colored_polygon(arr2, gold)
		elif skill_id == "prism":
			# Berlian Prism Pelangi 4-sisi + kilau bintang
			var dia := PackedVector2Array([
				c + Vector2(0, -s * 0.86),
				c + Vector2(s * 0.74, 0),
				c + Vector2(0, s * 0.86),
				c + Vector2(-s * 0.74, 0),
			])
			draw_colored_polygon(dia, white)
			var f1 := PackedVector2Array([c, c + Vector2(0, -s * 0.80), c + Vector2(s * 0.66, 0)])
			var f2 := PackedVector2Array([c, c + Vector2(s * 0.66, 0), c + Vector2(0, s * 0.80)])
			var f3 := PackedVector2Array([c, c + Vector2(0, s * 0.80), c + Vector2(-s * 0.66, 0)])
			var f4 := PackedVector2Array([c, c + Vector2(-s * 0.66, 0), c + Vector2(0, -s * 0.80)])
			draw_colored_polygon(f1, Color(1.0, 0.34, 0.68, a))
			draw_colored_polygon(f2, Color(0.22, 0.84, 1.0, a))
			draw_colored_polygon(f3, Color(1.0, 0.84, 0.16, a))
			draw_colored_polygon(f4, Color(0.68, 0.42, 1.0, a))
			draw_circle(c, s * 0.24, white)
		elif skill_id == "moves":
			# Ikon +3 Langkah Ekstra berkilau
			var font: Font = ThemeDB.fallback_font
			draw_string_outline(font, c + Vector2(-s, s * 0.38), "+3", HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, 22, 5, Color(0.06, 0.34, 0.18, a))
			draw_string(font, c + Vector2(-s, s * 0.38), "+3", HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, 22, white)
			draw_circle(c + Vector2(s * 0.56, -s * 0.54), 3.2, gold)


static func build_dock(parent: Control, on_skill_pressed: Callable) -> Dictionary:
	var dock_pad := MarginContainer.new()
	dock_pad.add_theme_constant_override("margin_left", 10)
	dock_pad.add_theme_constant_override("margin_right", 10)
	dock_pad.add_theme_constant_override("margin_bottom", 12)
	parent.add_child(dock_pad)

	var dock_card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.94, 1.0, 0.96)
	sb.border_color = Color(0.70, 0.46, 0.96, 0.94)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(28)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	sb.shadow_color = Color(0.18, 0.08, 0.34, 0.24)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	dock_card.add_theme_stylebox_override("panel", sb)
	dock_pad.add_child(dock_card)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	dock_card.add_child(row)

	var defs: Array = [
		{"id": "hammer", "title": "PALU", "col": Color(0.96, 0.22, 0.54), "hi": Color(1.0, 0.78, 0.88), "max": 2},
		{"id": "nova", "title": "LASER", "col": Color(0.10, 0.68, 0.96), "hi": Color(0.76, 0.95, 1.0), "max": 1},
		{"id": "bomb", "title": "BOM 3x3", "col": Color(1.0, 0.44, 0.14), "hi": Color(1.0, 0.86, 0.68), "max": 1},
		{"id": "shuffle", "title": "ACAK", "col": Color(0.46, 0.30, 0.94), "hi": Color(0.86, 0.78, 1.0), "max": 2},
		{"id": "prism", "title": "PRISM", "col": Color(0.94, 0.64, 0.08), "hi": Color(1.0, 0.94, 0.64), "max": 1},
		{"id": "moves", "title": "+3 MOVE", "col": Color(0.14, 0.76, 0.44), "hi": Color(0.74, 0.98, 0.84), "max": 1},
	]

	var buttons: Dictionary = {}
	for d_v in defs:
		var d: Dictionary = d_v as Dictionary
		var btn := SkillOrbButton.new()
		btn.setup(String(d["id"]), String(d["title"]), d["col"] as Color, d["hi"] as Color, int(d["max"]), int(d["max"]))
		btn.triggered.connect(on_skill_pressed)
		row.add_child(btn)
		buttons[String(d["id"])] = btn

	return {"dock": dock_pad, "buttons": buttons}
