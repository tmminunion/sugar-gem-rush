extends Control
# MainLobby.gd — Lobi Utama Planet Kilara Infinity Loop.

signal play_level_requested(level_id: int)

const SagaMapCanvasScript = preload("res://scripts/SagaMapCanvas.gd")

var _selected_level: int = 1
var _map: Control = null
var _sfx_btn: Button = null
var _bgm_btn: Button = null
var _stars_lbl: Label = null
var _coins_lbl: Label = null
var _chapter_lbl: Label = null
var _play_btn: Button = null

var _popup_dim: Control = null
var _pop_title: Label = null
var _pop_sub: Label = null
var _pop_meta: Label = null
var _pop_stars: Label = null
var _pop_play_btn: Button = null
var _toast_lbl: Label = null
var _toast_tween: Tween = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_selected_level = maxi(1, SaveData.unlocked_level)
	_build_ui()
	_refresh_hud()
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

	# 2. Top Floating HUD Bar (Stars, Chapter/Biome, Coins, SFX)
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_right", 16)
	top_margin.add_theme_constant_override("margin_top", 22)
	add_child(top_margin)

	var top_vb := VBoxContainer.new()
	top_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vb.add_theme_constant_override("separation", 8)
	top_margin.add_child(top_vb)

	var hdr_card := PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.92, 0.96, 0.94), Color(1.0, 0.56, 0.80), 28, 3, 14.0, 8.0))
	top_vb.add_child(hdr_card)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr_card.add_child(hdr)

	var star_pill := PanelContainer.new()
	star_pill.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.82, 0.20), Color(1.0, 0.96, 0.74), 18, 2, 12.0, 5.0))
	hdr.add_child(star_pill)
	_stars_lbl = _make_label("★ 0", 16, Color(0.42, 0.20, 0.02), HORIZONTAL_ALIGNMENT_CENTER)
	star_pill.add_child(_stars_lbl)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vb.add_theme_constant_override("separation", 0)
	hdr.add_child(title_vb)
	title_vb.add_child(_make_label("KILARA", 21, Color(0.86, 0.14, 0.44), HORIZONTAL_ALIGNMENT_CENTER))
	_chapter_lbl = _make_label("CH 1 · TAMAN KUARSA", 12, Color(0.20, 0.46, 0.72), HORIZONTAL_ALIGNMENT_CENTER)
	title_vb.add_child(_chapter_lbl)

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", _sweet_box(Color(0.22, 0.70, 0.98), Color(0.84, 0.96, 1.0), 18, 2, 12.0, 5.0))
	hdr.add_child(coin_pill)
	_coins_lbl = _make_label("◈ 500", 16, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	coin_pill.add_child(_coins_lbl)

	_sfx_btn = _sweet_btn("🔊" if SaveData.sfx_enabled else "🔇", Color(0.95, 0.28, 0.56), Color(1.0, 0.84, 0.92), 16, Vector2(46, 42))
	_sfx_btn.pressed.connect(func():
		var on: bool = SaveData.toggle_sfx()
		_sfx_btn.text = "🔊" if on else "🔇"
		if on:
			Sfx.play("click")
	)
	hdr.add_child(_sfx_btn)

	_bgm_btn = _sweet_btn("🎵" if SaveData.bgm_enabled else "🚫", Color(0.56, 0.30, 0.90), Color(0.90, 0.82, 1.0), 16, Vector2(46, 42))
	_bgm_btn.pressed.connect(func():
		var on: bool = SaveData.toggle_bgm()
		_bgm_btn.text = "🎵" if on else "🚫"
		Sfx.play("click")
	)
	hdr.add_child(_bgm_btn)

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

	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.93, 0.97, 0.95), Color(1.0, 0.56, 0.80), 30, 3, 14.0, 12.0))
	bot_margin.add_child(dock)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 10)
	dock.add_child(dock_row)

	var focus_btn := _sweet_btn("📍 Peta", Color(0.24, 0.64, 0.96), Color(0.84, 0.95, 1.0), 16, Vector2(106, 56))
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

func _build_level_popup() -> void:
	_popup_dim = ColorRect.new()
	_popup_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_dim.color = Color(0.12, 0.08, 0.24, 0.56)
	_popup_dim.visible = false
	_popup_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_popup_dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_dim.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.97, 0.99, 0.98), Color(1.0, 0.44, 0.72), 32, 4, 24.0, 22.0))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var gem_row := HBoxContainer.new()
	gem_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gem_row.add_theme_constant_override("separation", 10)
	vb.add_child(gem_row)
	for ci in range(5):
		var p: String = "res://assets/gems/gem_%d.png" % ci
		if ResourceLoader.exists(p):
			var tr := TextureRect.new()
			tr.texture = load(p) as Texture2D
			tr.custom_minimum_size = Vector2(44, 44)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			gem_row.add_child(tr)

	_pop_sub = _make_label("CHAPTER 1 · TAMAN KUARSA", 14, Color(0.24, 0.52, 0.78), HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_pop_sub)

	_pop_title = _make_label("LEVEL 01 · BERRY GARDEN", 26, Color(0.84, 0.14, 0.44), HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_pop_title)

	_pop_stars = _make_label("☆☆☆", 28, Color(1.0, 0.74, 0.12), HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_pop_stars)

	_pop_meta = _make_label("TARGET 7000 · 22 MOVES", 15, Color(0.26, 0.34, 0.54), HORIZONTAL_ALIGNMENT_CENTER)
	_pop_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_pop_meta)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var close_btn := _sweet_btn("TUTUP", Color(0.58, 0.62, 0.74), Color(0.88, 0.90, 0.96), 17, Vector2(150, 56))
	close_btn.pressed.connect(func():
		Sfx.play("click")
		_popup_dim.visible = false
	)
	btn_row.add_child(close_btn)

	_pop_play_btn = _sweet_btn("PLAY ▶", Color(0.16, 0.78, 0.38), Color(0.84, 1.0, 0.88), 22, Vector2(240, 56))
	_pop_play_btn.pressed.connect(func():
		Sfx.play("click")
		_popup_dim.visible = false
		play_level_requested.emit(_selected_level)
	)
	btn_row.add_child(_pop_play_btn)

func _refresh_hud() -> void:
	if _stars_lbl != null:
		_stars_lbl.text = "★ %d" % SaveData.get_total_stars()
	if _coins_lbl != null:
		_coins_lbl.text = "◈ %d" % SaveData.coins
	if _play_btn != null:
		_play_btn.text = "PLAY LEVEL %02d ▶" % _selected_level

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
	_pop_title.text = "LEVEL %02d · %s" % [level_id, String(lv.get("name", "KILARA STAGE"))]
	var star_str: String = ""
	for i in range(3):
		star_str += "★" if i < stars else "☆"
	_pop_stars.text = star_str

	var extras: Array[String] = [
		"SKOR %d" % int(lv.get("target_score", 7000)),
		"%d MOVES" % int(lv.get("moves", 22)),
	]
	var ice_c: int = int(lv.get("ice_count", 0))
	var blk_c: int = int(lv.get("blocker_count", 0))
	if ice_c > 0:
		extras.append("❄ %d ES" % ice_c)
	if blk_c > 0:
		extras.append("■ %d BLOK" % blk_c)
	var lock_c: int = int(lv.get("lock_count", 0))
	var slime_c: int = int(lv.get("slime_count", 0))
	var bomb_c: int = int(lv.get("bomb_count", 0))
	if lock_c > 0:
		extras.append("⛓ %d LOCK" % lock_c)
	if slime_c > 0:
		extras.append("🍯 %d SLIME" % slime_c)
	if bomb_c > 0:
		extras.append("💣 %d BOM" % bomb_c)
	if best > 0:
		extras.append("BEST %d" % best)
	_pop_meta.text = "  ·  ".join(extras)
	_pop_play_btn.text = "PLAY LV %02d ▶" % level_id
	_popup_dim.visible = true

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
