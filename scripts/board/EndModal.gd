class_name EndModal
extends RefCounted
# EndModal.gd — Modal Victory & Out of Moves Besar & Estetik (Hanging Candy-Ribbon Style) untuk Kilara.

const CandyModal = preload("res://scripts/board/CandyModalFrame.gd")
const BoardUi = preload("res://scripts/board/BoardUiTheme.gd")
const HudMission = preload("res://scripts/board/HudMissionWidget.gd")

static func sweet_box(bg: Color, border: Color, rad: int = 24, bw: int = 3, ph: float = 16.0, pv: float = 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	sb.shadow_color = Color(0.18, 0.12, 0.30, 0.22)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func sweet_btn(txt: String, bg: Color, border: Color, fsz: int = 18, min_sz: Vector2 = Vector2(160, 56)) -> Button:
	return CandyModal.glossy_pill_btn(txt, bg, border, fsz, min_sz)

static func show_modal(layer: Control, lv: Dictionary, won: bool, score: int, target_score: int, stars: int, move_bonus: int, reward_coins: int, max_levels: int, on_next: Callable, on_replay: Callable, on_lobby: Callable) -> void:
	if layer == null:
		return
	for ch in layer.get_children():
		ch.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.08, 0.24, 0.68)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)

	var stripe_a: Color = Color(0.96, 0.26, 0.56) if won else Color(0.32, 0.56, 0.94)
	var stripe_b: Color = Color(1.0, 0.78, 0.88) if won else Color(0.76, 0.88, 1.0)
	var modal: Dictionary = CandyModal.create_hanging_modal(dim, 624.0, stripe_a, stripe_b, 0.62, on_lobby)
	var vb: VBoxContainer = modal["vbox"] as VBoxContainer

	var cur_id: int = int(lv.get("id", 1))

	# 1. Header Level + Judul Besar Ber-Outline
	var lv_pill := PanelContainer.new()
	lv_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lv_pill.add_theme_stylebox_override("panel", sweet_box(Color(1.0, 1.0, 1.0, 0.94), stripe_a.lightened(0.28), 18, 2, 18.0, 5.0))
	vb.add_child(lv_pill)
	lv_pill.add_child(BoardUi.make_label("LEVEL %02d  ·  %s" % [cur_id, String(lv.get("name", "KILARA")).to_upper()], 16, Color(0.28, 0.36, 0.64), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))

	var title_txt: String = "LEVEL SELESAI!" if won else "LANGKAH HABIS!"
	var title_col: Color = Color(0.94, 0.14, 0.46) if won else Color(0.20, 0.40, 0.82)
	vb.add_child(BoardUi.make_label(title_txt, 42, title_col, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 1.0, 1.0), 6))

	# 2. Potret Maskot Kila + 3 Bintang Besar
	var hero_box := HBoxContainer.new()
	hero_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_box.add_theme_constant_override("separation", 18)
	vb.add_child(hero_box)

	var kila := HudMission.KilaPortrait.new()
	kila.custom_minimum_size = Vector2(92, 92)
	hero_box.add_child(kila)

	if won:
		var star_hb := HBoxContainer.new()
		star_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		star_hb.add_theme_constant_override("separation", 8)
		hero_box.add_child(star_hb)
		for s in range(3):
			var lit: bool = s < stars
			var sl := BoardUi.make_label("★", 64 if s == 1 else 54, Color(1.0, 0.78, 0.08) if lit else Color(0.82, 0.74, 0.78), HORIZONTAL_ALIGNMENT_CENTER, Color(0.56, 0.28, 0.04) if lit else Color(0.55, 0.48, 0.56), 5)
			star_hb.add_child(sl)
	else:
		var msg_vb := VBoxContainer.new()
		msg_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		msg_vb.add_theme_constant_override("separation", 4)
		hero_box.add_child(msg_vb)
		msg_vb.add_child(BoardUi.make_label("Sedikit lagi berhasil!", 24, Color(0.42, 0.22, 0.36), HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1), 3))
		msg_vb.add_child(BoardUi.make_label("Coba lagi dan raih 3 bintang!", 16, Color(0.46, 0.34, 0.48), HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1), 2))

	# 3. Kartu Statistik Skor & Hadiah Besar (kotak krem lembut di tengah)
	var stat_card := PanelContainer.new()
	stat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_card.add_theme_stylebox_override("panel", sweet_box(Color(1.0, 0.96, 0.94, 0.98), Color(0.96, 0.70, 0.80), 22, 2, 20.0, 16.0))
	vb.add_child(stat_card)

	var st_vb := VBoxContainer.new()
	st_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	st_vb.add_theme_constant_override("separation", 10)
	stat_card.add_child(st_vb)

	if won:
		st_vb.add_child(BoardUi.make_label("SKOR AKHIR", 14, Color(0.54, 0.34, 0.46), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
		st_vb.add_child(BoardUi.make_label(str(score), 40, Color(0.92, 0.16, 0.48), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 4))
		var rew_row := HBoxContainer.new()
		rew_row.alignment = BoxContainer.ALIGNMENT_CENTER
		rew_row.add_theme_constant_override("separation", 12)
		st_vb.add_child(rew_row)

		var bonus_pill := PanelContainer.new()
		bonus_pill.add_theme_stylebox_override("panel", sweet_box(Color(1.0, 0.92, 0.72), Color(1.0, 0.74, 0.22), 18, 2, 14.0, 6.0))
		rew_row.add_child(bonus_pill)
		bonus_pill.add_child(BoardUi.make_label("BONUS +%d" % move_bonus, 17, Color(0.62, 0.30, 0.02), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))

		var coin_pill := PanelContainer.new()
		coin_pill.add_theme_stylebox_override("panel", sweet_box(Color(0.82, 0.98, 0.88), Color(0.22, 0.78, 0.44), 18, 2, 14.0, 6.0))
		rew_row.add_child(coin_pill)
		coin_pill.add_child(BoardUi.make_label("+%d KOIN" % reward_coins, 17, Color(0.08, 0.52, 0.24), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
	else:
		st_vb.add_child(BoardUi.make_label("SKOR TERCAPAI", 15, Color(0.46, 0.36, 0.52), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
		st_vb.add_child(BoardUi.make_label("%d  /  %d" % [score, target_score], 34, Color(0.22, 0.38, 0.78), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 4))

	# Spasi pemisah visual ke zona tombol
	var spc := Control.new()
	spc.custom_minimum_size = Vector2(0, 6)
	vb.add_child(spc)

	# 4. Tombol Aksi Utama Besar & Mengkilap (gaya tombol "Main!" Candy Crush)
	if won and cur_id < max_levels:
		var nb := CandyModal.glossy_pill_btn("LANJUT KE PETA ▶", Color(0.98, 0.14, 0.50), Color(1.0, 0.80, 0.90), 25, Vector2(360, 74))
		nb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		nb.pressed.connect(func():
			Sfx.play("click")
			on_next.call(cur_id + 1)
		)
		vb.add_child(nb)
	else:
		var tb := CandyModal.glossy_pill_btn("COBA LAGI ↻", Color(0.98, 0.14, 0.50), Color(1.0, 0.80, 0.90), 26, Vector2(340, 74))
		tb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tb.pressed.connect(func():
			Sfx.play("click")
			on_replay.call(cur_id)
		)
		vb.add_child(tb)

	# 5. Baris Tombol Sekunder Rapi
	var sec_row := HBoxContainer.new()
	sec_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sec_row.add_theme_constant_override("separation", 14)
	vb.add_child(sec_row)

	if won:
		var rb := CandyModal.glossy_pill_btn("ULANGI ↻", Color(0.14, 0.68, 0.98), Color(0.80, 0.96, 1.0), 18, Vector2(180, 56))
		rb.pressed.connect(func():
			Sfx.play("click")
			on_replay.call(cur_id)
		)
		sec_row.add_child(rb)

	var lb := CandyModal.glossy_pill_btn("KEMBALI KE LOBI", Color(0.56, 0.58, 0.74), Color(0.88, 0.90, 0.98), 18, Vector2(210, 56))
	lb.pressed.connect(func():
		Sfx.play("click")
		on_lobby.call()
	)
	sec_row.add_child(lb)
