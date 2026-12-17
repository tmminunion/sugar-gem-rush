extends Control
# MainLobby.gd — Lobi Utama Modern Esports 9:16 dengan Hero Arena Card & 20-Level Grid Selector.

signal play_level_requested(level_id: int)

var _t: float = 0.0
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

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# Grid perspektif cyberpunk esports halus di latar belakang
	var step: float = 56.0
	var line_col := Color(0.14, 0.90, 1.0, 0.05)
	var x: float = 0.0
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), line_col, 1.0)
		x += step
	var y: float = fmod(_t * 14.0, step)
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), line_col, 1.0)
		y += step
	draw_circle(Vector2(size.x * 0.15, size.y * 0.14), 160.0, Color(0.14, 0.90, 1.0, 0.04))
	draw_circle(Vector2(size.x * 0.88, size.y * 0.30), 190.0, Color(1.0, 0.23, 0.56, 0.045))

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	# 1. Header Esports (Logo + Stars + Coins + Audio)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root.add_child(hdr)

	var brand_vb := VBoxContainer.new()
	brand_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_vb.add_theme_constant_override("separation", 0)
	hdr.add_child(brand_vb)
	brand_vb.add_child(EsportsTheme.make_label("SUGAR GEM RUSH", 28, EsportsTheme.GOLD))
	brand_vb.add_child(EsportsTheme.make_label("DIAMOND ESPORTS CIRCUIT", 12, EsportsTheme.CYAN))

	var star_pill := PanelContainer.new()
	star_pill.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, EsportsTheme.GOLD, 14, 2, 12.0, 6.0))
	hdr.add_child(star_pill)
	_stars_lbl = EsportsTheme.make_label("★ %d/%d" % [SaveData.get_total_stars(), LevelCatalog.get_level_count() * 3], 15, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	star_pill.add_child(_stars_lbl)

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, EsportsTheme.CYAN, 14, 2, 12.0, 6.0))
	hdr.add_child(coin_pill)
	_coins_lbl = EsportsTheme.make_label("◈ %d" % SaveData.coins, 15, EsportsTheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	coin_pill.add_child(_coins_lbl)

	_sfx_btn = EsportsTheme.make_button("SFX ON" if SaveData.sfx_enabled else "SFX OFF", EsportsTheme.EMERALD if SaveData.sfx_enabled else Color(0.32, 0.38, 0.50), 13, Vector2(84, 42))
	_sfx_btn.pressed.connect(func():
		var on: bool = SaveData.toggle_sfx()
		_sfx_btn.text = "SFX ON" if on else "SFX OFF"
		if on:
			Sfx.play("click")
	)
	hdr.add_child(_sfx_btn)

	# 2. Hero Card Arena Terpilih
	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_BG, EsportsTheme.MAGENTA, 22, 2, 22.0, 18.0))
	root.add_child(hero)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 10)
	hero.add_child(hvb)

	hvb.add_child(EsportsTheme.make_label("ACTIVE TOURNAMENT STAGE", 13, EsportsTheme.MAGENTA, HORIZONTAL_ALIGNMENT_CENTER))
	_hero_title = EsportsTheme.make_label("STAGE 01 · NEON SPARK", 28, EsportsTheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
	hvb.add_child(_hero_title)

	_hero_meta = EsportsTheme.make_label("TARGET: 1,400 PTS  ·  18 MOVES", 15, EsportsTheme.TEXT_SUB, HORIZONTAL_ALIGNMENT_CENTER)
	hvb.add_child(_hero_meta)

	var tip := EsportsTheme.make_label("Geser 2 berlian 3D agar sejajar 3+ · Ledakan beruntun di petak sama = Multiplier x2 → x128!", 13, Color(0.55, 0.92, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hvb.add_child(tip)

	_hero_play_btn = EsportsTheme.make_button("PLAY STAGE 01 ▶", EsportsTheme.CYAN, 22, Vector2(360, 62))
	_hero_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hero_play_btn.pressed.connect(func():
		Sfx.play("click")
		play_level_requested.emit(_selected_level)
	)
	hvb.add_child(_hero_play_btn)

	# 3. Header Grid Level
	var sec_row := HBoxContainer.new()
	root.add_child(sec_row)
	var sec_lbl := EsportsTheme.make_label("PILIH STAGE (20 ARENA)", 16, EsportsTheme.CYAN)
	sec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_row.add_child(sec_lbl)
	sec_row.add_child(EsportsTheme.make_label("TERBUKA: %d/%d" % [SaveData.unlocked_level, LevelCatalog.get_level_count()], 14, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_RIGHT))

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
		card_btn.custom_minimum_size = Vector2(148, 126)
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.focus_mode = Control.FOCUS_NONE
		card_btn.disabled = locked
		var star_txt: String = ""
		if locked:
			star_txt = "LOCKED"
		else:
			for s in range(3):
				star_txt += "★" if s < stars else "☆"
		card_btn.text = "LV %02d\n%s\n%s" % [lid, String(lv.get("tier", "ROOKIE")), star_txt]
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
	_hero_title.text = "STAGE %02d  ·  %s" % [lid, String(lv.get("name", "ARENA"))]
	var extras: Array = []
	extras.append("SKOR %d" % int(lv.get("target_score", 1000)))
	extras.append("%d MOVES" % int(lv.get("moves", 18)))
	var ice_c: int = int(lv.get("ice_count", 0))
	if ice_c > 0:
		extras.append("%d ES" % ice_c)
	var col_d: Dictionary = lv.get("collect", {}) as Dictionary
	if not col_d.is_empty():
		extras.append("%d KOLEKSI" % col_d.size())
	_hero_meta.text = "  ·  ".join(extras)
	_hero_play_btn.text = "PLAY STAGE %02d ▶" % lid

	for k in _level_btns.keys():
		var b_id: int = int(k)
		var b: Button = _level_btns[k] as Button
		var locked: bool = b_id > SaveData.unlocked_level
		var is_sel: bool = (b_id == _selected_level)
		var border_col: Color = EsportsTheme.GOLD if is_sel else (EsportsTheme.CYAN if not locked else Color(0.24, 0.30, 0.42, 0.55))
		var bg_col: Color = Color(0.11, 0.19, 0.38, 0.96) if is_sel else (EsportsTheme.PANEL_BG if not locked else Color(0.05, 0.07, 0.14, 0.72))
		b.add_theme_stylebox_override("normal", EsportsTheme.panel_box(bg_col, border_col, 16, 3 if is_sel else 2, 8.0, 8.0))
		b.add_theme_stylebox_override("hover", EsportsTheme.panel_box(bg_col.lightened(0.08), EsportsTheme.GOLD, 16, 3, 8.0, 8.0))
		b.add_theme_stylebox_override("pressed", EsportsTheme.panel_box(bg_col.darkened(0.08), EsportsTheme.MAGENTA, 16, 3, 8.0, 8.0))
		b.add_theme_stylebox_override("disabled", EsportsTheme.panel_box(bg_col, border_col, 16, 1, 8.0, 8.0))
		b.add_theme_color_override("font_color", EsportsTheme.GOLD if is_sel else (EsportsTheme.TEXT_MAIN if not locked else Color(0.45, 0.52, 0.65)))
