class_name EndModal
extends RefCounted
# EndModal.gd — Helper StyleBox Sweet Glass & builder Modal Victory/Defeat untuk Sugar Gem Rush.

static func sweet_box(bg: Color, border: Color, rad: int = 24, bw: int = 3, ph: float = 14.0, pv: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	sb.shadow_color = Color(0.14, 0.22, 0.38, 0.25)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func sweet_btn(txt: String, bg: Color, border: Color, fsz: int = 16, min_sz: Vector2 = Vector2(150, 54)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_stylebox_override("normal", sweet_box(bg, border, 24, 3, 12.0, 8.0))
	b.add_theme_stylebox_override("hover", sweet_box(bg.lightened(0.08), Color(1, 1, 1, 0.9), 24, 3, 12.0, 8.0))
	b.add_theme_stylebox_override("pressed", sweet_box(bg.darkened(0.10), border, 24, 3, 12.0, 8.0))
	b.add_theme_stylebox_override("disabled", sweet_box(Color(0.58, 0.66, 0.76, 0.72), Color(0.75, 0.82, 0.88, 0.7), 24, 2, 12.0, 8.0))
	return b

static func show_modal(layer: Control, lv: Dictionary, won: bool, score: int, target_score: int, stars: int, move_bonus: int, reward_coins: int, max_levels: int, on_next: Callable, on_replay: Callable, on_lobby: Callable) -> void:
	if layer == null:
		return
	for ch in layer.get_children():
		ch.queue_free()
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.14, 0.28, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", sweet_box(Color(1.0, 0.95, 0.98, 0.98), Color(1.0, 0.56, 0.78) if won else Color(0.55, 0.68, 0.86), 30, 4, 28.0, 26.0))
	cc.add_child(card)
	card.modulate.a = 0.0
	var tw_in := dim.create_tween()
	tw_in.tween_property(card, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var cur_id: int = int(lv.get("id", 1))
	vb.add_child(EsportsTheme.make_label("LEVEL %02d  ·  %s" % [cur_id, String(lv.get("name", ""))], 15, Color(0.24, 0.52, 0.78), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("KILARA VICTORY! ✨" if won else "OUT OF MOVES!", 34, Color(0.88, 0.14, 0.44) if won else Color(0.32, 0.38, 0.56), HORIZONTAL_ALIGNMENT_CENTER))

	if won:
		var st_s: String = ""
		for s in range(3):
			st_s += "★ " if s < stars else "☆ "
		vb.add_child(EsportsTheme.make_label(st_s.strip_edges(), 48, Color(1.0, 0.76, 0.08), HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(EsportsTheme.make_label("SKOR AKHIR: %d  (Bonus +%d)" % [score, move_bonus], 18, Color(0.24, 0.26, 0.38), HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(EsportsTheme.make_label("HADIAH: +%d ◈ COINS" % reward_coins, 17, Color(0.14, 0.68, 0.36), HORIZONTAL_ALIGNMENT_CENTER))
	else:
		vb.add_child(EsportsTheme.make_label("SKOR: %d / %d" % [score, target_score], 18, Color(0.28, 0.32, 0.45), HORIZONTAL_ALIGNMENT_CENTER))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	if won and cur_id < max_levels:
		var nb := sweet_btn("LANJUT KE PETA ▶", Color(0.16, 0.78, 0.38), Color(0.84, 1.0, 0.88), 18, Vector2(228, 58))
		nb.pressed.connect(func():
			Sfx.play("click")
			on_next.call(cur_id + 1)
		)
		btn_row.add_child(nb)

	var rb := sweet_btn("REPLAY ↻" if won else "TRY AGAIN ↻", Color(0.22, 0.70, 0.98), Color(0.82, 0.96, 1.0), 17, Vector2(156, 56))
	rb.pressed.connect(func():
		Sfx.play("click")
		on_replay.call(cur_id)
	)
	btn_row.add_child(rb)

	var lb := sweet_btn("LOBI", Color(0.94, 0.32, 0.60), Color(1.0, 0.84, 0.92), 16, Vector2(110, 56))
	lb.pressed.connect(func():
		Sfx.play("click")
		on_lobby.call()
	)
	btn_row.add_child(lb)
