extends Control
# MainLobby.gd — Lobi Utama Planet Kilara Infinity Loop.

signal play_level_requested(level_id: int)

const SagaMapCanvasScript = preload("res://scripts/SagaMapCanvas.gd")
const CandyModal = preload("res://scripts/board/CandyModalFrame.gd")
const BoardUi = preload("res://scripts/board/BoardUiTheme.gd")
const HudMission = preload("res://scripts/board/HudMissionWidget.gd")
const LobbyShopModalScript = preload("res://scripts/lobby/LobbyShopModal.gd")
const LOGO_KILARA_TEX: Texture2D = preload("res://assets/logo_kilara.png")

var _selected_level: int = 1
var _map: Control = null
var _sfx_btn: Button = null
var _bgm_btn: Button = null
var _stars_lbl: Label = null
var _logo_rect: TextureRect = null
var _logo_t: float = 0.0
var _coins_lbl: Label = null
var _chapter_lbl: Label = null
var _play_btn: Button = null
var _daily_btn: Button = null
var _shop_modal: Control = null

var _popup_dim: Control = null
var _pop_title: Control = null
var _pop_sub: Label = null
var _pop_meta: Label = null
var _pop_stars: Control = null
var _pop_play_btn: Button = null
var _pop_missions_box: HFlowContainer = null
var _pop_card: Control = null
var _toast_lbl: Label = null
var _toast_tween: Tween = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_selected_level = maxi(1, SaveData.unlocked_level)
	_build_ui()
	_refresh_hud()

func _process(delta: float) -> void:
	_logo_t += delta
	if _logo_rect != null and is_instance_valid(_logo_rect):
		var s: float = 1.0 + sin(_logo_t * 2.4) * 0.025
		_logo_rect.pivot_offset = _logo_rect.size * 0.5
		_logo_rect.scale = Vector2(s, s)
	var bgm_n: Node = get_node_or_null("/root/Bgm")
	if bgm_n != null and bgm_n.has_method("play_track"):
		bgm_n.call("play_track", "lobby")

func _make_label(txt: String, fsz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lb := Label.new()
	lb.text = txt
	lb.horizontal_alignment = align
	lb.add_theme_font_size_override("font_size", fsz)
	lb.add_theme_color_override("font_color", col)
	return lb

func _sweet_box(bg: Color, border: Color, rad: int = 24, bw: int = 3, ph: float = 14.0, pv: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	sb.shadow_color = Color(0.18, 0.22, 0.40, 0.26)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb

func _sweet_btn(txt: String, bg: Color, border: Color, fsz: int = 18, min_sz: Vector2 = Vector2(120, 48)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_stylebox_override("normal", _sweet_box(bg, border, 24, 3, 14.0, 8.0))
	b.add_theme_stylebox_override("hover", _sweet_box(bg.lightened(0.08), Color(1, 1, 1, 0.92), 24, 3, 14.0, 8.0))
	b.add_theme_stylebox_override("pressed", _sweet_box(bg.darkened(0.10), border, 24, 3, 14.0, 8.0))
	return b

func _build_ui() -> void:
	# 1. Fullscreen Infinite Saga Map Canvas
	_map = SagaMapCanvasScript.new()
	add_child(_map)
	_map.connect("level_tapped", Callable(self, "_on_map_level_tapped"))
	_map.connect("chapter_changed", Callable(self, "_on_map_chapter_changed"))
	_map.connect("advance_animation_finished", Callable(self, "_on_advance_animation_finished"))

	# 2. Top Iconic Crystal Lobby Header (Logo KILARA 3D + Stars + Coins + Chapter + SFX/BGM)
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_left", 14)
	top_margin.add_theme_constant_override("margin_right", 14)
	top_margin.add_theme_constant_override("margin_top", 18)
	add_child(top_margin)

	var top_vb := VBoxContainer.new()
	top_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vb.add_theme_constant_override("separation", 6)
	top_margin.add_child(top_vb)

	# Baris 1: Kartu Kristal Frosted Pearl-Amethyst dengan Logo Ikonik KILARA di tengah
	var hdr_card := PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", _sweet_box(Color(0.97, 0.93, 1.0, 0.94), Color(0.68, 0.42, 0.94), 30, 3, 14.0, 8.0))
	top_vb.add_child(hdr_card)

	var hdr_vb := VBoxContainer.new()
	hdr_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_vb.add_theme_constant_override("separation", 6)
	hdr_card.add_child(hdr_vb)

	var hero_bar := HBoxContainer.new()
	hero_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_bar.add_theme_constant_override("separation", 10)
	hdr_vb.add_child(hero_bar)

	var star_pill := PanelContainer.new()
	star_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star_pill.custom_minimum_size = Vector2(96, 44)
	star_pill.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.80, 0.16), Color(1.0, 0.96, 0.72), 20, 3, 12.0, 6.0))
	hero_bar.add_child(star_pill)
	_stars_lbl = BoardUi.make_label("★ 0", 17, Color(0.42, 0.18, 0.02), HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.96, 0.78), 2)
	star_pill.add_child(_stars_lbl)

	# Logo Ikonik Modern KILARA (PNG transparan 3D kristal via preload + buffer fallback)
	var logo_wrap := CenterContainer.new()
	logo_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo_wrap.custom_minimum_size = Vector2(236, 112)
	hero_bar.add_child(logo_wrap)

	var logo_tex: Texture2D = LOGO_KILARA_TEX
	if logo_tex == null and FileAccess.file_exists("res://assets/logo_kilara.png"):
		var l_img := Image.new()
		if l_img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/logo_kilara.png")) == OK:
			logo_tex = ImageTexture.create_from_image(l_img)

	if logo_tex != null:
		_logo_rect = TextureRect.new()
		_logo_rect.texture = logo_tex
		_logo_rect.custom_minimum_size = Vector2(236, 112)
		_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_wrap.add_child(_logo_rect)
	else:
		var fallback_title := CandyModal.AnimeTitle.new()
		fallback_title.setup("KILARA", 38, Color(0.98, 0.28, 0.62), Color(0.32, 0.06, 0.26), Color(0.74, 0.14, 0.44), 5.0, 6)
		logo_wrap.add_child(fallback_title)

	var coin_pill := PanelContainer.new()
	coin_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_pill.custom_minimum_size = Vector2(106, 44)
	coin_pill.add_theme_stylebox_override("panel", _sweet_box(Color(0.18, 0.68, 0.98), Color(0.82, 0.96, 1.0), 20, 3, 12.0, 6.0))
	hero_bar.add_child(coin_pill)
	_coins_lbl = BoardUi.make_label("◈ 500", 17, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER, Color(0.08, 0.30, 0.56), 3)
	coin_pill.add_child(_coins_lbl)

	# Baris 2: Pill Chapter Elegan + Tombol SFX & BGM Kristal
	var sub_bar := HBoxContainer.new()
	sub_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_bar.add_theme_constant_override("separation", 8)
	hdr_vb.add_child(sub_bar)

	var ch_pill := PanelContainer.new()
	ch_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_pill.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 1.0, 1.0, 0.92), Color(0.82, 0.66, 0.96), 16, 2, 12.0, 4.0))
	sub_bar.add_child(ch_pill)
	_chapter_lbl = BoardUi.make_label("CH 1 · TAMAN KUARSA", 14, Color(0.34, 0.18, 0.58), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2)
	ch_pill.add_child(_chapter_lbl)

	_sfx_btn = _sweet_btn("SFX" if SaveData.sfx_enabled else "MUTE", Color(0.94, 0.24, 0.56) if SaveData.sfx_enabled else Color(0.58, 0.60, 0.70), Color(1.0, 0.84, 0.92), 13, Vector2(62, 34))
	_sfx_btn.pressed.connect(func():
		var on: bool = SaveData.toggle_sfx()
		_sfx_btn.text = "SFX" if on else "MUTE"
		if on:
			Sfx.play("click")
	)
	sub_bar.add_child(_sfx_btn)

	_bgm_btn = _sweet_btn("BGM" if SaveData.bgm_enabled else "OFF", Color(0.54, 0.28, 0.92) if SaveData.bgm_enabled else Color(0.58, 0.60, 0.70), Color(0.90, 0.82, 1.0), 13, Vector2(62, 34))
	_bgm_btn.pressed.connect(func():
		var on: bool = SaveData.toggle_bgm()
		_bgm_btn.text = "BGM" if on else "OFF"
		Sfx.play("click")
	)
	sub_bar.add_child(_bgm_btn)

	# Toast info singkat (untuk level terkunci)
	_toast_lbl = _make_label("", 14, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_toast_lbl.visible = false
	_toast_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var toast_panel := PanelContainer.new()
	toast_panel.name = "ToastPanel"
	toast_panel.visible = false
	toast_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toast_panel.add_theme_stylebox_override("panel", _sweet_box(Color(0.26, 0.14, 0.36, 0.88), Color(1.0, 0.64, 0.84), 18, 2, 16.0, 6.0))
	toast_panel.add_child(_toast_lbl)
	top_vb.add_child(toast_panel)

	# 3. Bottom Floating Dock Bar (Fokus Peta, Tombol PLAY Utama, Loncat Chapter)
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_theme_constant_override("margin_left", 16)
	bot_margin.add_theme_constant_override("margin_right", 16)
	bot_margin.add_theme_constant_override("margin_bottom", 22)
	add_child(bot_margin)

	var bot_vb := VBoxContainer.new()
	bot_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_vb.add_theme_constant_override("separation", 8)
	bot_margin.add_child(bot_vb)

	# Baris tombol cepat Peti Harian & Toko/Kostum Kila di atas Dock Utama
	var quick_row := HBoxContainer.new()
	quick_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_row.add_theme_constant_override("separation", 10)
	bot_vb.add_child(quick_row)

	_daily_btn = _sweet_btn("PETI GRATIS!", Color(0.98, 0.62, 0.10), Color(1.0, 0.94, 0.72), 14, Vector2(158, 42))
	_daily_btn.pressed.connect(func():
		Sfx.play("click")
		if _shop_modal != null:
			_shop_modal.call("open_tab", "daily")
	)
	quick_row.add_child(_daily_btn)

	var q_spacer := Control.new()
	q_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_row.add_child(q_spacer)

	var shop_btn := _sweet_btn("TOKO & KOSTUM", Color(0.62, 0.24, 0.92), Color(0.92, 0.80, 1.0), 14, Vector2(168, 42))
	shop_btn.pressed.connect(func():
		Sfx.play("click")
		if _shop_modal != null:
			_shop_modal.call("open_tab", "shop")
	)
	quick_row.add_child(shop_btn)

	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.93, 0.97, 0.95), Color(1.0, 0.56, 0.80), 30, 3, 14.0, 12.0))
	bot_vb.add_child(dock)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 10)
	dock.add_child(dock_row)

	var focus_btn := _sweet_btn("PETA", Color(0.24, 0.64, 0.96), Color(0.84, 0.95, 1.0), 16, Vector2(106, 56))
	focus_btn.pressed.connect(func():
		Sfx.play("click")
		_selected_level = maxi(1, SaveData.unlocked_level)
		_map.call("set_selected_level", _selected_level)
		_map.call("focus_level", _selected_level, true)
		_refresh_hud()
	)
	dock_row.add_child(focus_btn)

	_play_btn = _sweet_btn("PLAY LEVEL 01 ▶", Color(0.16, 0.78, 0.38), Color(0.84, 1.0, 0.88), 21, Vector2(280, 58))
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.pressed.connect(func():
		Sfx.play("click")
		play_level_requested.emit(_selected_level)
	)
	dock_row.add_child(_play_btn)

	var next_ch_btn := _sweet_btn("▲ Loop", Color(0.95, 0.34, 0.62), Color(1.0, 0.84, 0.92), 16, Vector2(106, 56))
	next_ch_btn.pressed.connect(func():
		Sfx.play("click")
		_map.call("scroll_by_chapters", 1)
	)
	dock_row.add_child(next_ch_btn)

	# 4. Modal Preview Level saat node peta disentuh
	_build_level_popup()

	# 5. Modal Peti Harian, Toko Skill, & Kostum Wayang Kila
	_shop_modal = LobbyShopModalScript.new()
	add_child(_shop_modal)
	_shop_modal.connect("state_changed", Callable(self, "_on_shop_state_changed"))

func _build_level_popup() -> void:
	_popup_dim = ColorRect.new()
	_popup_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_dim.color = Color(0.08, 0.05, 0.20, 0.72)
	_popup_dim.visible = false
	_popup_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_popup_dim)

	var modal: Dictionary = CandyModal.create_hanging_modal(_popup_dim, 616.0, Color(0.58, 0.24, 0.90), Color(0.92, 0.72, 1.0), 0.72, func():
		_popup_dim.visible = false
	)
	_pop_card = modal["card"] as Control
	var vb: VBoxContainer = modal["vbox"] as VBoxContainer

	var sub_pill := PanelContainer.new()
	sub_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sub_pill.add_theme_stylebox_override("panel", _sweet_box(Color(0.95, 0.91, 1.0, 0.98), Color(0.76, 0.54, 0.96), 18, 2, 18.0, 5.0))
	vb.add_child(sub_pill)
	_pop_sub = BoardUi.make_label("CHAPTER 1 · TAMAN KUARSA", 15, Color(0.32, 0.20, 0.58), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2)
	sub_pill.add_child(_pop_sub)

	var title_3d := CandyModal.AnimeTitle.new()
	title_3d.setup("LEVEL 01 · TAMAN KUARSA", 32, Color(0.98, 0.26, 0.60), Color(0.34, 0.06, 0.26), Color(0.74, 0.12, 0.42), 5.0, 6)
	_pop_title = title_3d
	vb.add_child(_pop_title)

	var star_row := CandyModal.CrystalStars.new()
	star_row.setup(0, 0.96)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pop_stars = star_row
	vb.add_child(_pop_stars)

	# Kotak Misi Kristal dengan HFlowContainer agar ikon besar tidak berdesakan
	var mission_card := PanelContainer.new()
	mission_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission_card.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.99, 1.0, 0.98), Color(0.86, 0.70, 0.98), 22, 2, 18.0, 14.0))
	vb.add_child(mission_card)

	var m_vb := VBoxContainer.new()
	m_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	m_vb.add_theme_constant_override("separation", 10)
	mission_card.add_child(m_vb)

	m_vb.add_child(BoardUi.make_label("TARGET MISI LEVEL", 14, Color(0.46, 0.26, 0.62), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))

	_pop_missions_box = HFlowContainer.new()
	_pop_missions_box.alignment = FlowContainer.ALIGNMENT_CENTER
	_pop_missions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pop_missions_box.add_theme_constant_override("h_separation", 12)
	_pop_missions_box.add_theme_constant_override("v_separation", 10)
	m_vb.add_child(_pop_missions_box)

	_pop_meta = BoardUi.make_label("TARGET 7000  ·  22 MOVES", 16, Color(0.32, 0.24, 0.50), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2)
	_pop_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_vb.add_child(_pop_meta)

	var spc := Control.new()
	spc.custom_minimum_size = Vector2(0, 8)
	vb.add_child(spc)

	_pop_play_btn = CandyModal.glossy_pill_btn("MAIN LEVEL 01", Color(0.54, 0.22, 0.92), Color(0.92, 0.78, 1.0), 32, Vector2(460, 90))
	_pop_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pop_play_btn.pressed.connect(func():
		Sfx.play("click")
		_popup_dim.visible = false
		play_level_requested.emit(_selected_level)
	)
	vb.add_child(_pop_play_btn)

func _refresh_hud() -> void:
	if _stars_lbl != null:
		_stars_lbl.text = "★ %d" % SaveData.get_total_stars()
	if _coins_lbl != null:
		_coins_lbl.text = "◈ %d" % SaveData.coins
	if _play_btn != null:
		_play_btn.text = "PLAY LEVEL %02d ▶" % _selected_level
	if _daily_btn != null:
		_daily_btn.text = "PETI GRATIS!" if SaveData.can_claim_daily() else "PETI HARIAN"

func _on_shop_state_changed() -> void:
	_refresh_hud()
	if _map != null:
		_map.queue_redraw()

func _on_map_chapter_changed(ch: Dictionary) -> void:
	if _chapter_lbl != null:
		_chapter_lbl.text = "CH %d · %s" % [int(ch.get("chapter", 1)), String(ch.get("title", "TAMAN KUARSA"))]

func _on_map_level_tapped(level_id: int) -> void:
	var unlocked: int = maxi(1, SaveData.unlocked_level)
	if level_id > unlocked:
		_show_toast("Selesaikan Level %d dulu untuk membuka Level %d!" % [unlocked, level_id])
		return
	_selected_level = level_id
	_refresh_hud()
	_open_level_popup(level_id)

func _open_level_popup(level_id: int) -> void:
	var lv: Dictionary = LevelCatalog.get_level(level_id)
	var ch: Dictionary = LevelCatalog.get_chapter_info(level_id)
	var stars: int = SaveData.get_stars(level_id)
	var best: int = SaveData.get_best_score(level_id)

	_pop_sub.text = "CHAPTER %d · %s" % [int(ch.get("chapter", 1)), String(ch.get("title", "TAMAN KUARSA"))]
	_pop_title.call("set_text_value", "LEVEL %02d · %s" % [level_id, String(lv.get("name", "KILARA STAGE")).to_upper()])
	_pop_stars.call("set_earned", stars)

	if _pop_missions_box != null:
		for ch_n in _pop_missions_box.get_children():
			ch_n.queue_free()
		var items: Array = []
		var col_raw: Variant = lv.get("collect", {})
		if col_raw is Dictionary:
			for k in (col_raw as Dictionary).keys():
				var ci: int = int(k)
				var gp: String = "res://assets/gems/gem_%d.png" % ci
				var gtex: Texture2D = load(gp) as Texture2D if ResourceLoader.exists(gp) else null
				items.append({"kind": "gem", "count": int((col_raw as Dictionary)[k]), "tex": gtex})
		var ice_c: int = int(lv.get("ice_count", 0))
		if ice_c > 0:
			items.append({"kind": "ice", "count": ice_c, "tex": null})
		var blk_c: int = int(lv.get("blocker_count", 0))
		if blk_c > 0:
			var btex: Texture2D = load("res://assets/gems/blocker_licorice.png") as Texture2D if ResourceLoader.exists("res://assets/gems/blocker_licorice.png") else null
			items.append({"kind": "blocker", "count": blk_c, "tex": btex})
		var sp_c: int = int(lv.get("special_target", 0))
		if sp_c > 0:
			items.append({"kind": "special", "count": sp_c, "tex": null})
		var lock_c: int = int(lv.get("lock_count", 0))
		if lock_c > 0:
			items.append({"kind": "lock", "count": lock_c, "tex": null})
		var slime_c: int = int(lv.get("slime_count", 0))
		if slime_c > 0:
			items.append({"kind": "slime", "count": slime_c, "tex": null})
		var bomb_c: int = int(lv.get("bomb_count", 0))
		if bomb_c > 0:
			items.append({"kind": "bomb", "count": bomb_c, "tex": null})
		var relic_c: int = int(lv.get("relic_count", 0))
		if relic_c > 0:
			items.append({"kind": "relic", "count": relic_c, "tex": null})
		if items.is_empty():
			items.append({"kind": "score", "count": int(lv.get("target_score", 7000)), "tex": null})
		var is_cmp: bool = items.size() >= 5
		for it_v in items:
			var it: Dictionary = it_v as Dictionary
			var tile := HudMission.MissionTile.new()
			tile.setup(String(it["kind"]), int(it["count"]), false, it["tex"] as Texture2D, is_cmp, false)
			_pop_missions_box.add_child(tile)

	var d_lbl: String = String(lv.get("diff_label", "SANTAI"))
	var extras: Array[String] = [
		d_lbl,
		"%d LANGKAH" % int(lv.get("moves", 22)),
		"SKOR %d" % int(lv.get("target_score", 7000)),
	]
	if best > 0:
		extras.append("BEST %d" % best)
	if SaveData.win_streak >= 2:
		extras.append("STREAK x%d" % SaveData.win_streak)
	_pop_meta.text = "   ·   ".join(extras)
	_pop_play_btn.text = "MAIN LEVEL %02d" % level_id
	_popup_dim.visible = true
	if _pop_card != null:
		_pop_card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_pop_card, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _show_toast(msg: String) -> void:
	var tp: Control = find_child("ToastPanel", true, false) as Control
	if tp == null or _toast_lbl == null:
		return
	_toast_lbl.text = msg
	_toast_lbl.visible = true
	tp.visible = true
	tp.modulate.a = 1.0
	if _toast_tween != null and is_instance_valid(_toast_tween):
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(tp, "modulate:a", 0.0, 0.35)
	_toast_tween.finished.connect(func():
		if is_instance_valid(tp):
			tp.visible = false
	)

func play_level_advance_animation(from_lv: int, to_lv: int) -> void:
	_selected_level = maxi(1, to_lv)
	_refresh_hud()
	if _map != null and _map.has_method("play_advance_animation"):
		_map.call("play_advance_animation", from_lv, to_lv)

func _on_advance_animation_finished(to_lv: int) -> void:
	_selected_level = maxi(1, to_lv)
	_refresh_hud()
	await get_tree().create_timer(0.32).timeout
	if is_inside_tree():
		_open_level_popup(_selected_level)
