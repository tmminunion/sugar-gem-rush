class_name EndModal
extends RefCounted
# EndModal.gd — Modal Victory & Langkah Habis Original Kilara (Kristal Permata + Judul 3D Anime).

const CandyModal = preload("res://scripts/board/CandyModalFrame.gd")
const BoardUi = preload("res://scripts/board/BoardUiTheme.gd")
const HudMission = preload("res://scripts/board/HudMissionWidget.gd")

static func sweet_box(bg: Color, border: Color, rad: int = 22, bw: int = 2, ph: float = 16.0, pv: float = 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	sb.shadow_color = Color(0.16, 0.08, 0.30, 0.14)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func sweet_btn(txt: String, bg: Color, border: Color, fsz: int = 18, min_sz: Vector2 = Vector2(160, 56)) -> Button:
	return CandyModal.glossy_pill_btn(txt, bg, border, fsz, min_sz)

static func show_modal(layer: Control, lv: Dictionary, won: bool, score: int, target_score: int, stars: int, move_bonus: int, reward_coins: int, max_levels: int, on_next: Callable, on_replay: Callable, on_lobby: Callable, lose_reason: String = "moves") -> void:
	if layer == null:
		return
	for ch in layer.get_children():
		ch.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.05, 0.20, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)

	var accent_a: Color = Color(0.58, 0.24, 0.90) if won else Color(0.24, 0.46, 0.92)
	var accent_b: Color = Color(0.92, 0.72, 1.0) if won else Color(0.72, 0.86, 1.0)
	var modal: Dictionary = CandyModal.create_hanging_modal(dim, 616.0, accent_a, accent_b, 0.67, on_lobby)
	var vb: VBoxContainer = modal["vbox"] as VBoxContainer

	var cur_id: int = int(lv.get("id", 1))

	# 1. Pill Subjudul Level (rapi di dalam padding atas)
	var lv_pill := PanelContainer.new()
	lv_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lv_pill.add_theme_stylebox_override("panel", sweet_box(Color(0.96, 0.92, 1.0, 0.98), accent_a.lightened(0.32), 18, 2, 20.0, 5.0))
	vb.add_child(lv_pill)
	lv_pill.add_child(BoardUi.make_label("LEVEL %02d  ·  %s" % [cur_id, String(lv.get("name", "KILARA")).to_upper()], 15, Color(0.30, 0.20, 0.56), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))

	# 2. Judul 3D Anime-Pop (gaya huruf 3D lobi)
	var title_3d := CandyModal.AnimeTitle.new()
	if won:
		title_3d.setup("LEVEL SELESAI!", 40, Color(1.0, 0.30, 0.64), Color(0.34, 0.05, 0.24), Color(0.76, 0.12, 0.42), 5.5, 7)
	elif lose_reason == "bomb":
		title_3d.setup("BOM MELEDAK!", 40, Color(1.0, 0.32, 0.20), Color(0.42, 0.06, 0.06), Color(0.80, 0.14, 0.08), 5.5, 7)
	else:
		title_3d.setup("LANGKAH HABIS!", 38, Color(0.34, 0.66, 1.0), Color(0.08, 0.18, 0.44), Color(0.16, 0.36, 0.78), 5.5, 7)
	vb.add_child(title_3d)

	# 3. Potret Maskot Kila + 3 Bintang Kristal Mahkota
	var hero_box := HBoxContainer.new()
	hero_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_box.add_theme_constant_override("separation", 18)
	vb.add_child(hero_box)

	var kila := HudMission.KilaPortrait.new()
	kila.custom_minimum_size = Vector2(88, 88)
	hero_box.add_child(kila)

	if won:
		var cstars := CandyModal.CrystalStars.new()
		cstars.setup(stars, 1.02)
		hero_box.add_child(cstars)
	else:
		var msg_vb := VBoxContainer.new()
		msg_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		msg_vb.add_theme_constant_override("separation", 4)
		hero_box.add_child(msg_vb)
		var l_head: String = "Bom kristal meledak!" if lose_reason == "bomb" else "Sedikit lagi berhasil!"
		var l_sub: String = "Cocokkan gem bom sebelum angka 0!" if lose_reason == "bomb" else "Coba lagi dan raih 3 bintang!"
		msg_vb.add_child(BoardUi.make_label(l_head, 23, Color(0.32, 0.18, 0.48), HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1), 3))
		msg_vb.add_child(BoardUi.make_label(l_sub, 15, Color(0.44, 0.34, 0.56), HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1), 2))

	# 4. Kartu Statistik Skor & Hadiah (frosted crystal card dengan margin lega)
	var stat_card := PanelContainer.new()
	stat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_card.add_theme_stylebox_override("panel", sweet_box(Color(1.0, 0.99, 1.0, 0.98), accent_b, 22, 2, 20.0, 14.0))
	vb.add_child(stat_card)

	var st_vb := VBoxContainer.new()
	st_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	st_vb.add_theme_constant_override("separation", 8)
	stat_card.add_child(st_vb)

	if won:
		st_vb.add_child(BoardUi.make_label("SKOR AKHIR", 14, Color(0.46, 0.30, 0.60), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
		var score_3d := CandyModal.AnimeTitle.new()
		score_3d.setup(str(score), 40, Color(1.0, 0.78, 0.14), Color(0.42, 0.18, 0.02), Color(0.82, 0.46, 0.04), 5.0, 6)
		st_vb.add_child(score_3d)

		var rew_row := HBoxContainer.new()
		rew_row.alignment = BoxContainer.ALIGNMENT_CENTER
		rew_row.add_theme_constant_override("separation", 12)
		st_vb.add_child(rew_row)

		var bonus_pill := PanelContainer.new()
		bonus_pill.add_theme_stylebox_override("panel", sweet_box(Color(1.0, 0.94, 0.76), Color(0.98, 0.72, 0.18), 18, 2, 16.0, 6.0))
		rew_row.add_child(bonus_pill)
		bonus_pill.add_child(BoardUi.make_label("BONUS +%d" % move_bonus, 16, Color(0.58, 0.28, 0.02), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))

		var coin_pill := PanelContainer.new()
		coin_pill.add_theme_stylebox_override("panel", sweet_box(Color(0.84, 0.98, 0.90), Color(0.20, 0.76, 0.46), 18, 2, 16.0, 6.0))
		rew_row.add_child(coin_pill)
		coin_pill.add_child(BoardUi.make_label("+%d KOIN" % reward_coins, 16, Color(0.06, 0.48, 0.24), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
	else:
		st_vb.add_child(BoardUi.make_label("SKOR TERCAPAI", 14, Color(0.42, 0.34, 0.56), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
		var score_fail := CandyModal.AnimeTitle.new()
		score_fail.setup("%d / %d" % [score, target_score], 32, Color(0.32, 0.58, 0.98), Color(0.10, 0.20, 0.48), Color(0.18, 0.36, 0.76), 4.5, 6)
		st_vb.add_child(score_fail)

	var spc := Control.new()
	spc.custom_minimum_size = Vector2(0, 8)
	vb.add_child(spc)

	# 5. Tombol Aksi Utama (100% di dalam bingkai kristal)
	if won and cur_id < max_levels:
		var nb := CandyModal.glossy_pill_btn("LANJUT KE PETA", Color(0.54, 0.22, 0.92), Color(0.92, 0.78, 1.0), 24, Vector2(360, 68))
		nb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		nb.pressed.connect(func():
			Sfx.play("click")
			on_next.call(cur_id + 1)
		)
		vb.add_child(nb)
	else:
		var tb := CandyModal.glossy_pill_btn("COBA LAGI", Color(0.94, 0.22, 0.54), Color(1.0, 0.82, 0.92), 24, Vector2(340, 68))
		tb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tb.pressed.connect(func():
			Sfx.play("click")
			on_replay.call(cur_id)
		)
		vb.add_child(tb)

	# 6. Baris Tombol Sekunder Rapi
	var sec_row := HBoxContainer.new()
	sec_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sec_row.add_theme_constant_override("separation", 14)
	vb.add_child(sec_row)

	if won:
		var rb := CandyModal.glossy_pill_btn("ULANGI", Color(0.14, 0.66, 0.96), Color(0.80, 0.95, 1.0), 18, Vector2(180, 54))
		rb.pressed.connect(func():
			Sfx.play("click")
			on_replay.call(cur_id)
		)
		sec_row.add_child(rb)

	var lb := CandyModal.glossy_pill_btn("KEMBALI KE LOBI", Color(0.52, 0.54, 0.72), Color(0.88, 0.90, 0.98), 18, Vector2(214, 54))
	lb.pressed.connect(func():
		Sfx.play("click")
		on_lobby.call()
	)
	sec_row.add_child(lb)
