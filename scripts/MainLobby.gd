extends Control
# MainLobby.gd — Lobi Utama Sweet Glossy Candy Wonderland 9:16 dengan Hero Stage Card & 20-Level Grid.

signal play_level_requested(level_id: int)

var _selected_level: int = 1
var _sfx_btn: Button = null
var _hero_title: Label = null
var _hero_meta: Label = null
var _hero_play_btn: Button = null
var _stars_lbl: Label = null
var _coins_lbl: Label = null
var _level_btns: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_selected_level = clampi(SaveData.unlocked_level, 1, maxi(1, LevelCatalog.get_level_count()))
	_build_ui()
	_refresh_hero()

func _sweet_box(bg: Color, border: Color, rad: int = 24, bw: int = 3, ph: float = 16.0, pv: float = 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	sb.shadow_color = Color(0.18, 0.25, 0.42, 0.24)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb

func _sweet_btn(txt: String, bg: Color, border: Color, fsz: int = 18, min_sz: Vector2 = Vector2(180, 56)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_stylebox_override("normal", _sweet_box(bg, border, 26, 3, 18.0, 10.0))
	b.add_theme_stylebox_override("hover", _sweet_box(bg.lightened(0.08), Color(1, 1, 1, 0.9), 26, 3, 18.0, 10.0))
	b.add_theme_stylebox_override("pressed", _sweet_box(bg.darkened(0.10), border, 26, 3, 18.0, 10.0))
	b.add_theme_stylebox_override("disabled", _sweet_box(Color(0.62, 0.68, 0.76, 0.78), Color(0.76, 0.82, 0.88, 0.8), 26, 2, 18.0, 10.0))
	return b

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# 1. Header Pill Pink-Cream Glossy
	var hdr_card := PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.92, 0.96, 0.94), Color(1.0, 0.64, 0.82), 28, 3, 16.0, 10.0))
	root.add_child(hdr_card)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr_card.add_child(hdr)

	var brand_vb := VBoxContainer.new()
	brand_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_vb.add_theme_constant_override("separation", 0)
	hdr.add_child(brand_vb)
	brand_vb.add_child(EsportsTheme.make_label("SUGAR GEM RUSH", 24, Color(0.86, 0.14, 0.44)))
	brand_vb.add_child(EsportsTheme.make_label("CRYSTAL SUGAR EDITION", 12, Color(0.20, 0.52, 0.78)))

	var star_pill := PanelContainer.new()
	star_pill.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.84, 0.24), Color(1.0, 0.96, 0.75), 18, 2, 10.0, 5.0))
	hdr.add_child(star_pill)
	_stars_lbl = EsportsTheme.make_label("★ %d" % SaveData.get_total_stars(), 15, Color(0.45, 0.22, 0.02), HORIZONTAL_ALIGNMENT_CENTER)
	star_pill.add_child(_stars_lbl)

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", _sweet_box(Color(0.24, 0.72, 1.0), Color(0.82, 0.96, 1.0), 18, 2, 10.0, 5.0))
	hdr.add_child(coin_pill)
	_coins_lbl = EsportsTheme.make_label("◈ %d" % SaveData.coins, 15, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	coin_pill.add_child(_coins_lbl)

	_sfx_btn = _sweet_btn("🔊" if SaveData.sfx_enabled else "🔇", Color(0.95, 0.30, 0.58), Color(1.0, 0.84, 0.92), 16, Vector2(48, 42))
	_sfx_btn.pressed.connect(func():
		var on: bool = SaveData.toggle_sfx()
		_sfx_btn.text = "🔊" if on else "🔇"
		if on:
			Sfx.play("click")
	)
	hdr.add_child(_sfx_btn)

	# 2. Hero Card Stage Terpilih (Glossy Cream-Pink)
	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.96, 0.98, 0.95), Color(1.0, 0.52, 0.76), 28, 3, 22.0, 18.0))
	root.add_child(hero)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 8)
	hero.add_child(hvb)

	# Preview 5 permen glossy di atas judul
	var cand_row := HBoxContainer.new()
	cand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cand_row.add_theme_constant_override("separation", 10)
	hvb.add_child(cand_row)
	for ci in range(5):
		var p: String = "res://assets/gems/gem_%d.png" % ci
		if ResourceLoader.exists(p):
			var tr := TextureRect.new()
			tr.texture = load(p) as Texture2D
			tr.custom_minimum_size = Vector2(44, 44)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cand_row.add_child(tr)

	_hero_title = EsportsTheme.make_label("LEVEL 01 · BERRY GARDEN", 26, Color(0.78, 0.12, 0.42), HORIZONTAL_ALIGNMENT_CENTER)
	hvb.add_child(_hero_title)

	_hero_meta = EsportsTheme.make_label("SKOR 1400 · 18 MOVES", 15, Color(0.24, 0.36, 0.56), HORIZONTAL_ALIGNMENT_CENTER)
	hvb.add_child(_hero_meta)

	var tip := EsportsTheme.make_label("Geser 2 kristal agar sejajar 3+ · Kotak 2×2 jadi Komet penembak diagonal! ☄", 13, Color(0.16, 0.48, 0.72), HORIZONTAL_ALIGNMENT_CENTER)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hvb.add_child(tip)

	_hero_play_btn = _sweet_btn("PLAY LEVEL 01 ▶", Color(0.18, 0.78, 0.38), Color(0.84, 1.0, 0.88), 22, Vector2(340, 60))
	_hero_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hero_play_btn.pressed.connect(func():
		Sfx.play("click")
		play_level_requested.emit(_selected_level)
	)
	hvb.add_child(_hero_play_btn)

	# 3. Header Grid Level
	var sec_pill := PanelContainer.new()
	sec_pill.add_theme_stylebox_override("panel", _sweet_box(Color(0.20, 0.34, 0.56, 0.84), Color(0.75, 0.92, 1.0, 0.85), 18, 2, 14.0, 8.0))
	root.add_child(sec_pill)
	var sec_row := HBoxContainer.new()
	sec_pill.add_child(sec_row)
	var sec_lbl := EsportsTheme.make_label("PILIH LEVEL (20 STAGE)", 15, Color(1.0, 1.0, 1.0))
	sec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_row.add_child(sec_lbl)
	sec_row.add_child(EsportsTheme.make_label("TERBUKA: %d/%d" % [SaveData.unlocked_level, LevelCatalog.get_level_count()], 14, Color(1.0, 0.92, 0.45), HORIZONTAL_ALIGNMENT_RIGHT))

	# 4. Scrollable Grid 4 Kolom
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)

	for lv_v in LevelCatalog.get_all_levels():
		var lv: Dictionary = lv_v as Dictionary
		var lid: int = int(lv.get("id", 1))
		var locked: bool = lid > SaveData.unlocked_level
		var stars: int = SaveData.get_stars(lid)
		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(148, 118)
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.focus_mode = Control.FOCUS_NONE
		card_btn.disabled = locked
		var star_txt: String = "🔒" if locked else ""
		if not locked:
			for s in range(3):
				star_txt += "★" if s < stars else "☆"
		card_btn.text = "LV %02d\n%s\n%s" % [lid, String(lv.get("tier", "SWEET")), star_txt]
		card_btn.add_theme_font_size_override("font_size", 16)
		card_btn.pressed.connect(func():
			Sfx.play("click")
			_selected_level = lid
			_refresh_hero()
		)
		grid.add_child(card_btn)
		_level_btns[lid] = card_btn

func _refresh_hero() -> void:
	var lv: Dictionary = LevelCatalog.get_level(_selected_level)
	var lid: int = int(lv.get("id", 1))
	_hero_title.text = "LEVEL %02d  ·  %s" % [lid, String(lv.get("name", "SWEET"))]
	var extras: Array = ["SKOR %d" % int(lv.get("target_score", 7000)), "%d MOVES" % int(lv.get("moves", 22))]
	if int(lv.get("ice_count", 0)) > 0:
		extras.append("❄ %d ES" % int(lv.get("ice_count", 0)))
	if int(lv.get("blocker_count", 0)) > 0:
		extras.append("🌀 %d BLOK" % int(lv.get("blocker_count", 0)))
	if int(lv.get("special_target", 0)) > 0:
		extras.append("⚡ %d SPECIAL" % int(lv.get("special_target", 0)))
	_hero_meta.text = "  ·  ".join(extras)
	_hero_play_btn.text = "PLAY LEVEL %02d ▶" % lid

	for k in _level_btns.keys():
		var b_id: int = int(k)
		var b: Button = _level_btns[k] as Button
		var locked: bool = b_id > SaveData.unlocked_level
		var is_sel: bool = (b_id == _selected_level)
		var bg_col: Color = Color(1.0, 0.42, 0.68, 0.96) if is_sel else (Color(1.0, 0.95, 0.98, 0.92) if not locked else Color(0.54, 0.64, 0.74, 0.72))
		var bd_col: Color = Color(1.0, 0.92, 0.45) if is_sel else (Color(0.95, 0.56, 0.76) if not locked else Color(0.72, 0.80, 0.88, 0.7))
		b.add_theme_stylebox_override("normal", _sweet_box(bg_col, bd_col, 22, 3 if is_sel else 2, 8.0, 8.0))
		b.add_theme_stylebox_override("hover", _sweet_box(bg_col.lightened(0.06), Color(1.0, 0.88, 0.35), 22, 3, 8.0, 8.0))
		b.add_theme_stylebox_override("pressed", _sweet_box(bg_col.darkened(0.08), bd_col, 22, 3, 8.0, 8.0))
		b.add_theme_stylebox_override("disabled", _sweet_box(bg_col, bd_col, 22, 2, 8.0, 8.0))
		b.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0) if is_sel else (Color(0.32, 0.16, 0.36) if not locked else Color(0.90, 0.94, 0.98)))
