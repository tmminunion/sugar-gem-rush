extends Control
# GameBoard.gd — Thin Orchestrator Modular untuk Kilara.
# Logika terpisah di scripts/board/: BoardShapes.gd, MatchEngine.gd, BoardVfx.gd, EndModal.gd.

signal back_to_lobby
signal level_completed_to_lobby(from_level: int, to_level: int)
signal replay_level(level_id: int)
signal next_level(level_id: int)

const BoardUi = preload("res://scripts/board/BoardUiTheme.gd")
const ChallengeArt = preload("res://scripts/board/ChallengeRenderer.gd")
const HudMission = preload("res://scripts/board/HudMissionWidget.gd")
const SkillDock = preload("res://scripts/board/SkillFooterDock.gd")

var _lv: Dictionary = {}
var _rows: int = 7
var _cols: int = 7
var _num_colors: int = 4
var _shape: String = "cross_step"
var _moves_left: int = 22
var _score: int = 0
var _target_score: int = 7000
var _star_thresholds: Array = [7000, 12000, 19000]
var _collect_targets: Dictionary = {}
var _collect_done: Dictionary = {}
var _ice_total: int = 0
var _ice_left: int = 0
var _blocker_total: int = 0
var _blocker_left: int = 0
var _special_target: int = 0
var _special_done: int = 0
var _lock_total: int = 0
var _lock_left: int = 0
var _slime_total: int = 0
var _slime_left: int = 0
var _double_ice_total: int = 0
var _relic_total: int = 0
var _relic_left: int = 0
var _bomb_total: int = 0
var _bomb_timer_init: int = 10
var _bomb_exploded: bool = false
var _slime_cleared_this_turn: bool = false
var _slime_idle_turns: int = 0
var _shimmer_cell: Vector2i = Vector2i(-1, -1)
var _shimmer_t: float = 0.0
var _shimmer_cd: float = 1.2

var _mask: Array = []       # [r][c] = bool
var _grid: Array = []       # [r][c] = int color (-1 empty, -2 licorice blocker)
var _specials: Array = []   # [r][c] = MatchEngine.SP_*
var _spot_hits: Array = []  # [r][c] = 0..8
var _ice: Array = []        # [r][c] = bool
var _locked: Array = []     # [r][c] = bool (Crystal Lock / Cage)
var _bombs: Array = []      # [r][c] = int countdown (0 = none)
var _vis_pos: Array = []    # [r][c] = Vector2
var _vis_scale: Array = []  # [r][c] = Vector2

var _tex_gems: Array = []
var _tex_prism: Texture2D = null
var _tex_comet: Texture2D = null
var _tex_blocker: Texture2D = null

var _vfx: BoardVfx = BoardVfx.new()
var _busy: bool = false
var _game_ended: bool = false
var _bonus_active: bool = false
var _skip_bonus: bool = false
var _skip_lbl: Label = null
var _active_skill: String = ""
var _seen_touch: bool = false
var _kila_portrait: Control = null
var _kila_charge: float = 0.0
var _chameleon_total: int = 0
var _chameleon: Array = []
var _skill_stocks: Dictionary = {"hammer": 2, "nova": 1, "bomb": 1, "shuffle": 2, "prism": 1, "moves": 1}
var _skill_free_left: Dictionary = {"hammer": 2, "nova": 1, "bomb": 1, "shuffle": 2, "prism": 1, "moves": 1}
var _skill_btns: Dictionary = {}

var _selected: Vector2i = Vector2i(-1, -1)
var _drag_cell: Vector2i = Vector2i(-1, -1)
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_swapped: bool = false
var _idle_time: float = 0.0
var _hint_pair: Array = []
var _t: float = 0.0
var _hop_cell: Vector2i = Vector2i(-1, -1)
var _hop_t: float = 0.0
var _hop_cd: float = 1.6
var _moves_made: int = 0
var _stars_earned_live: int = 0
var _rush_given: int = 0
var _frost_every: int = 0
var _frost_added: int = 0

var _board_canvas: Control = null
var _moves_lbl: Label = null
var _score_lbl: Label = null
var _level_lbl: Label = null
var _bar_track: Panel = null
var _bar_fill: Panel = null
var _bar_fill_sb: StyleBoxFlat = null
var _star_lbls: Array = []
var _obj_box: HBoxContainer = null
# Skill dock buttons managed in _skill_btns
var _modal_layer: Control = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_textures()
	_build_ui()

func _load_textures() -> void:
	_tex_gems.clear()
	for i in range(6):
		var p: String = "res://assets/gems/gem_%d.png" % i
		_tex_gems.append(load(p) as Texture2D if ResourceLoader.exists(p) else null)
	if ResourceLoader.exists("res://assets/gems/sp_prism.png"):
		_tex_prism = load("res://assets/gems/sp_prism.png") as Texture2D
	if ResourceLoader.exists("res://assets/gems/sp_comet.png"):
		_tex_comet = load("res://assets/gems/sp_comet.png") as Texture2D
	if ResourceLoader.exists("res://assets/gems/blocker_licorice.png"):
		_tex_blocker = load("res://assets/gems/blocker_licorice.png") as Texture2D

func _build_ui() -> void:
	clip_contents = true
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.clip_contents = true
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	# 1. Top Hero Crystal Mission Banner (Kartu Kaca Kristal Melayang, Lega & Tidak Mepet Arena)
	var banner_host := Control.new()
	banner_host.custom_minimum_size = Vector2(0, 204)
	banner_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(banner_host)

	var banner_bg := HudMission.BannerBackdrop.new()
	banner_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner_host.add_child(banner_bg)

	var hud_pad := MarginContainer.new()
	hud_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_pad.add_theme_constant_override("margin_left", 22)
	hud_pad.add_theme_constant_override("margin_right", 22)
	hud_pad.add_theme_constant_override("margin_top", 22)
	hud_pad.add_theme_constant_override("margin_bottom", 18)
	banner_host.add_child(hud_pad)

	var hud_vb := VBoxContainer.new()
	hud_vb.add_theme_constant_override("separation", 10)
	hud_pad.add_child(hud_vb)

	# Baris 1: Tombol Kembali, Level, Crystal Progress Bar, Bintang, Skor, Tombol Ulang
	var top_strip := HBoxContainer.new()
	top_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	top_strip.add_theme_constant_override("separation", 8)
	hud_vb.add_child(top_strip)

	var back_b := BoardUi.esports_3d_btn("◀", Color(0.96, 0.22, 0.56), Color(1.0, 0.86, 0.94), 17, Vector2(44, 40), 16)
	back_b.pressed.connect(func():
		Sfx.play("click")
		back_to_lobby.emit()
	)
	top_strip.add_child(back_b)

	var lv_pill := PanelContainer.new()
	lv_pill.add_theme_stylebox_override("panel", BoardUi.esports_card(Color(1.0, 0.98, 1.0, 0.96), Color(0.92, 0.54, 0.84), 16, 2, 12.0, 5.0, 3))
	top_strip.add_child(lv_pill)
	_level_lbl = BoardUi.make_label("LV 01", 14, Color(0.76, 0.14, 0.48), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2)
	lv_pill.add_child(_level_lbl)

	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(120, 20)
	_bar_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar_track.clip_contents = true
	_bar_track.add_theme_stylebox_override("panel", BoardUi.esports_card(Color(0.32, 0.14, 0.44, 0.90), Color(0.90, 0.78, 1.0), 10, 2, 0.0, 0.0, 2))
	top_strip.add_child(_bar_track)

	_bar_fill = Panel.new()
	_bar_fill.position = Vector2(2, 2)
	_bar_fill.size = Vector2(0, 16)
	_bar_fill_sb = StyleBoxFlat.new()
	_bar_fill_sb.bg_color = Color(1.0, 0.78, 0.16)
	_bar_fill_sb.set_corner_radius_all(8)
	_bar_fill.add_theme_stylebox_override("panel", _bar_fill_sb)
	_bar_track.add_child(_bar_fill)

	var bar_gloss := ColorRect.new()
	bar_gloss.color = Color(1.0, 1.0, 1.0, 0.34)
	bar_gloss.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar_gloss.offset_left = 4.0
	bar_gloss.offset_right = -4.0
	bar_gloss.offset_top = 2.0
	bar_gloss.offset_bottom = 6.0
	bar_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.add_child(bar_gloss)

	_star_lbls.clear()
	for s in range(3):
		var sl := BoardUi.make_label("★", 22, Color(0.82, 0.70, 0.84), HORIZONTAL_ALIGNMENT_CENTER, Color(0.38, 0.14, 0.44, 0.85), 3)
		top_strip.add_child(sl)
		_star_lbls.append(sl)

	var sc_pill := PanelContainer.new()
	sc_pill.add_theme_stylebox_override("panel", BoardUi.esports_card(Color(1.0, 0.98, 0.93, 0.97), Color(0.96, 0.68, 0.32), 16, 2, 11.0, 5.0, 3))
	top_strip.add_child(sc_pill)
	_score_lbl = BoardUi.make_label("0/7000", 13, Color(0.68, 0.24, 0.06), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2)
	sc_pill.add_child(_score_lbl)

	var retry_b := BoardUi.esports_3d_btn("↻", Color(0.12, 0.68, 1.0), Color(0.82, 0.96, 1.0), 19, Vector2(44, 40), 16)
	retry_b.pressed.connect(func():
		Sfx.play("click")
		replay_level.emit(int(_lv.get("id", 1)))
	)
	top_strip.add_child(retry_b)

	# Baris 2: Hero LANGKAH (kiri) + Kartu MISI Kristal Rapi (tengah) + Medali Maskot Kila (kanan)
	var hero_row := HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 10)
	hud_vb.add_child(hero_row)

	var mv_card := PanelContainer.new()
	mv_card.add_theme_stylebox_override("panel", BoardUi.esports_card(Color(0.95, 0.18, 0.52), Color(1.0, 0.92, 0.96), 24, 3, 8.0, 6.0, 5))
	mv_card.custom_minimum_size = Vector2(98, 100)
	hero_row.add_child(mv_card)

	var mv_vb := VBoxContainer.new()
	mv_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mv_vb.add_theme_constant_override("separation", -2)
	mv_card.add_child(mv_vb)
	mv_vb.add_child(BoardUi.make_label("LANGKAH", 10, Color(1.0, 0.92, 0.96), HORIZONTAL_ALIGNMENT_CENTER, Color(0.56, 0.04, 0.24), 2))
	_moves_lbl = BoardUi.make_label("22", 40, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER, Color(0.54, 0.04, 0.26), 5)
	mv_vb.add_child(_moves_lbl)

	var mission_tray := PanelContainer.new()
	mission_tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission_tray.clip_contents = true
	mission_tray.custom_minimum_size = Vector2(0, 100)
	mission_tray.add_theme_stylebox_override("panel", BoardUi.esports_card(Color(0.99, 0.98, 1.0, 0.98), Color(0.74, 0.56, 0.96), 24, 2, 10.0, 6.0, 4))
	hero_row.add_child(mission_tray)

	_obj_box = HBoxContainer.new()
	_obj_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_obj_box.add_theme_constant_override("separation", 6)
	mission_tray.add_child(_obj_box)

	_kila_portrait = HudMission.KilaPortrait.new()
	hero_row.add_child(_kila_portrait)

	# 2. Board Canvas
	_board_canvas = Control.new()
	_board_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_canvas.connect("draw", Callable(self, "_draw_board"))
	_board_canvas.connect("gui_input", Callable(self, "_on_board_input"))
	root.add_child(_board_canvas)

	# 3. Bottom Crystal Skill Footer Dock (6 Skill Berikon Vektor + Limit Stok)
	var dock_res: Dictionary = SkillDock.build_dock(root, Callable(self, "_on_skill_pressed"))
	_skill_btns = dock_res["buttons"] as Dictionary

	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.z_index = 40
	add_child(_modal_layer)
func start_level(lv_def: Dictionary) -> void:
	_lv = lv_def.duplicate(true)
	_rows = clampi(int(_lv.get("rows", 8)), 6, 10)
	_cols = clampi(int(_lv.get("cols", 8)), 6, 9)
	_num_colors = clampi(int(_lv.get("colors", 4)), 4, 6)
	_shape = String(_lv.get("shape", "cross_step"))
	_moves_left = maxi(5, int(_lv.get("moves", 22)))
	_target_score = maxi(500, int(_lv.get("target_score", 7000)))
	var st_arr: Variant = _lv.get("stars", [_target_score, int(_target_score * 1.6), int(_target_score * 2.4)])
	_star_thresholds = (st_arr as Array) if (st_arr is Array and (st_arr as Array).size() >= 3) else [_target_score, int(_target_score * 1.6), int(_target_score * 2.4)]
	_score = 0
	_busy = false
	_game_ended = false
	_bonus_active = false
	_skip_bonus = false
	if _skip_lbl != null and is_instance_valid(_skip_lbl):
		_skip_lbl.queue_free()
		_skip_lbl = null
	_active_skill = ""
	_skill_free_left = {"hammer": 2, "nova": 1, "bomb": 1, "shuffle": 2, "prism": 1, "moves": 1}
	_skill_stocks = {}
	for sk_k in _skill_free_left.keys():
		var sk_id: String = String(sk_k)
		_skill_stocks[sk_id] = int(_skill_free_left[sk_id]) + SaveData.get_bonus_skill(sk_id)
	_selected = Vector2i(-1, -1)
	_drag_cell = Vector2i(-1, -1)
	_idle_time = 0.0
	_hint_pair.clear()
	_moves_made = 0
	_stars_earned_live = 0
	_rush_given = 0
	_frost_added = 0
	_frost_every = 4 if int(_lv.get("id", 1)) >= 8 else 0
	_vfx.clear()

	_collect_targets.clear()
	_collect_done.clear()
	var col_raw: Variant = _lv.get("collect", {})
	if col_raw is Dictionary:
		for k in (col_raw as Dictionary).keys():
			var ci: int = clampi(int(k), 0, _num_colors - 1)
			_collect_targets[ci] = maxi(1, int((col_raw as Dictionary)[k]))
			_collect_done[ci] = 0

	_ice_total = maxi(0, int(_lv.get("ice_count", 0)))
	_double_ice_total = maxi(0, int(_lv.get("double_ice_count", 0)))
	_ice_left = 0
	_relic_total = maxi(0, int(_lv.get("relic_count", 0)))
	_relic_left = 0
	_blocker_total = maxi(0, int(_lv.get("blocker_count", 0)))
	_blocker_left = 0
	_special_target = maxi(0, int(_lv.get("special_target", 0)))
	_special_done = 0
	_lock_total = maxi(0, int(_lv.get("lock_count", 0)))
	_lock_left = 0
	_slime_total = maxi(0, int(_lv.get("slime_count", 0)))
	_slime_left = 0
	_bomb_total = maxi(0, int(_lv.get("bomb_count", 0)))
	_bomb_timer_init = clampi(int(_lv.get("bomb_timer", 14)), 11, 18)
	_bomb_exploded = false
	_slime_cleared_this_turn = false

	# 3. Kristal Bunglon berganti warna tiap akhir giliran
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and bool(_chameleon[r][c]) and int(_grid[r][c]) >= 0 and not bool(_locked[r][c]):
				_grid[r][c] = (int(_grid[r][c]) + 1) % _num_colors
				_vis_scale[r][c] = Vector2(1.16, 0.88)
				var n_col: Color = EsportsTheme.GEM_COLORS[clampi(int(_grid[r][c]), 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
				_vfx.spawn_particles(_cell_center(r, c), n_col, 4)
	_slime_idle_turns = 0
	_kila_charge = 0.0
	_chameleon_total = maxi(0, int(_lv.get("chameleon_count", 0)))

	_mask = BoardShapes.build_mask(_shape, _rows, _cols)
	_init_board_data()
	_update_hud()
	call_deferred("_snap_visual_positions_with_drop")
	var bgm_n: Node = get_node_or_null("/root/Bgm")
	if bgm_n != null and bgm_n.has_method("play_track"):
		bgm_n.call("play_track", "game")

func _is_active(r: int, c: int) -> bool:
	return BoardShapes.is_active(_mask, r, c)

func _init_board_data() -> void:
	_grid.clear()
	_specials.clear()
	_spot_hits.clear()
	_ice.clear()
	_locked.clear()
	_bombs.clear()
	_chameleon.clear()
	_vis_pos.clear()
	_vis_scale.clear()
	var active_coords: Array = []
	for r in range(_rows):
		var gr: Array = []
		var sr: Array = []
		var hr: Array = []
		var ir: Array = []
		var lr: Array = []
		var br_arr: Array = []
		var cr_arr: Array = []
		var vp: Array = []
		var vs: Array = []
		for c in range(_cols):
			if not _is_active(r, c):
				gr.append(-1)
			else:
				var pick: int = randi() % _num_colors
				var guard: int = 0
				while guard < 12:
					var bad_h: bool = (c >= 2 and int(gr[c - 1]) == pick and int(gr[c - 2]) == pick)
					var bad_v: bool = (r >= 2 and int(_grid[r - 1][c]) == pick and int(_grid[r - 2][c]) == pick)
					if not bad_h and not bad_v:
						break
					pick = (pick + 1) % _num_colors
					guard += 1
				gr.append(pick)
				if r >= 1:
					active_coords.append(Vector2i(r, c))
			sr.append(MatchEngine.SP_NONE)
			hr.append(0)
			ir.append(0)
			lr.append(false)
			br_arr.append(0)
			cr_arr.append(false)
			vp.append(Vector2.ZERO)
			vs.append(Vector2.ONE)
		_grid.append(gr)
		_specials.append(sr)
		_spot_hits.append(hr)
		_ice.append(ir)
		_locked.append(lr)
		_bombs.append(br_arr)
		_chameleon.append(cr_arr)
		_vis_pos.append(vp)
		_vis_scale.append(vs)

	# Batas kepadatan rintangan sesuai 5 tingkatan (Mudah 18%, Sedang 22%, Sulit 27%, Sangat Sulit 32%, Bonus 8%)
	var n_active: int = maxi(1, active_coords.size())
	var diff_k: String = String(_lv.get("difficulty", "easy"))
	var budget_ratio: float = 0.32 if diff_k == "very_hard" else (0.27 if diff_k == "hard" else (0.22 if diff_k == "medium" else (0.08 if diff_k == "bonus" else 0.18)))
	var hard_budget: int = maxi(3, int(floor(float(n_active) * budget_ratio)))

	if _ice_total > 0:
		active_coords.shuffle()
		var cnt: int = mini(_ice_total, maxi(2, int(floor(float(n_active) * 0.26))))
		var dbl_cnt: int = mini(_double_ice_total, cnt)
		var total_layers: int = 0
		for i in range(cnt):
			var p: Vector2i = active_coords[i] as Vector2i
			var lv_ice: int = 2 if i < dbl_cnt else 1
			_ice[p.x][p.y] = lv_ice
			total_layers += lv_ice
		_ice_left = total_layers
		_ice_total = total_layers

	if _blocker_total > 0:
		var b_cands: Array = []
		for p_v in active_coords:
			var p: Vector2i = p_v as Vector2i
			if int(_ice[p.x][p.y]) == 0 and p.x >= 1 and p.x <= _rows - 2:
				b_cands.append(p)
		b_cands.shuffle()
		var b_cap: int = mini(hard_budget, maxi(1, int(floor(float(n_active) * 0.12))))
		var bcnt: int = mini(mini(_blocker_total, b_cap), b_cands.size())
		for i in range(bcnt):
			var bp: Vector2i = b_cands[i] as Vector2i
			_grid[bp.x][bp.y] = -2
		_blocker_left = bcnt
		_blocker_total = bcnt
		hard_budget = maxi(0, hard_budget - bcnt)

	if _slime_total > 0 and hard_budget > 0:
		var s_cands: Array = []
		for p_v in active_coords:
			var p: Vector2i = p_v as Vector2i
			if int(_grid[p.x][p.y]) >= 0 and int(_ice[p.x][p.y]) == 0 and p.x >= _rows - 3:
				s_cands.append(p)
		if s_cands.size() < _slime_total:
			for p_v in active_coords:
				var p2: Vector2i = p_v as Vector2i
				if int(_grid[p2.x][p2.y]) >= 0 and int(_ice[p2.x][p2.y]) == 0 and not s_cands.has(p2):
					s_cands.append(p2)
		s_cands.shuffle()
		var s_cap: int = mini(hard_budget, maxi(1, int(floor(float(n_active) * 0.10))))
		var scnt: int = mini(mini(_slime_total, s_cap), s_cands.size())
		for i in range(scnt):
			var sp_c: Vector2i = s_cands[i] as Vector2i
			_grid[sp_c.x][sp_c.y] = -3
		_slime_left = scnt
		_slime_total = scnt
		hard_budget = maxi(0, hard_budget - scnt)
	else:
		_slime_left = 0
		_slime_total = 0

	if _lock_total > 0 and hard_budget > 0:
		var l_cands: Array = []
		for p_v in active_coords:
			var p: Vector2i = p_v as Vector2i
			if int(_grid[p.x][p.y]) >= 0 and int(_ice[p.x][p.y]) == 0:
				l_cands.append(p)
		l_cands.shuffle()
		var l_cap: int = mini(hard_budget, maxi(1, int(floor(float(n_active) * 0.12))))
		var lcnt: int = mini(mini(_lock_total, l_cap), l_cands.size())
		for i in range(lcnt):
			var lp: Vector2i = l_cands[i] as Vector2i
			_locked[lp.x][lp.y] = true
		_lock_left = lcnt
		_lock_total = lcnt
	else:
		_lock_left = 0
		_lock_total = 0

	if _bomb_total > 0:
		# Bom hanya muncul di petak terbuka (bukan es/gembok) yang punya >= 2 tetangga bebas
		var bm_cands: Array = []
		for p_v in active_coords:
			var p: Vector2i = p_v as Vector2i
			if int(_grid[p.x][p.y]) >= 0 and not bool(_locked[p.x][p.y]) and int(_ice[p.x][p.y]) == 0:
				var free_n: int = 0
				for d_v in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var np: Vector2i = p + (d_v as Vector2i)
					if _is_active(np.x, np.y) and int(_grid[np.x][np.y]) >= 0 and not bool(_locked[np.x][np.y]):
						free_n += 1
				if free_n >= 2:
					bm_cands.append(p)
		if bm_cands.is_empty():
			for p_v in active_coords:
				var p2: Vector2i = p_v as Vector2i
				if int(_grid[p2.x][p2.y]) >= 0 and not bool(_locked[p2.x][p2.y]):
					bm_cands.append(p2)
		bm_cands.shuffle()
		var bmcnt: int = mini(_bomb_total, bm_cands.size())
		for i in range(bmcnt):
			var bmp: Vector2i = bm_cands[i] as Vector2i
			_bombs[bmp.x][bmp.y] = _bomb_timer_init + (i % 2)

	if _relic_total > 0:
		var rel_cols: Array[int] = []
		for cc in range(_cols):
			rel_cols.append(cc)
		rel_cols.shuffle()
		var r_placed: int = 0
		for cc in rel_cols:
			if r_placed >= _relic_total:
				break
			var bot_r: int = _bottom_active_row(cc)
			for rr in range(mini(3, _rows - 2)):
				if rr < bot_r and _is_active(rr, cc) and int(_grid[rr][cc]) >= 0 and not bool(_locked[rr][cc]) and int(_bombs[rr][cc]) == 0:
					_grid[rr][cc] = -4
					_specials[rr][cc] = MatchEngine.SP_NONE
					r_placed += 1
					break
		_relic_left = r_placed
		_relic_total = r_placed

	if _chameleon_total > 0:
		var ch_cands: Array = []
		for p_v in active_coords:
			var p: Vector2i = p_v as Vector2i
			if int(_grid[p.x][p.y]) >= 0 and not bool(_locked[p.x][p.y]) and int(_bombs[p.x][p.y]) == 0 and int(_specials[p.x][p.y]) == MatchEngine.SP_NONE:
				ch_cands.append(p)
		ch_cands.shuffle()
		var ch_cnt: int = mini(_chameleon_total, ch_cands.size())
		for i in range(ch_cnt):
			var chp: Vector2i = ch_cands[i] as Vector2i
			_chameleon[chp.x][chp.y] = true

	var streak_bonus: int = 2 if SaveData.win_streak >= 4 else (1 if SaveData.win_streak >= 2 else 0)
	if streak_bonus > 0:
		var st_cands: Array = []
		for p_v in active_coords:
			var p: Vector2i = p_v as Vector2i
			if int(_grid[p.x][p.y]) >= 0 and not bool(_locked[p.x][p.y]) and int(_bombs[p.x][p.y]) == 0 and int(_specials[p.x][p.y]) == MatchEngine.SP_NONE and not bool(_chameleon[p.x][p.y]):
				st_cands.append(p)
		st_cands.shuffle()
		var sp_placed: int = 0
		for i in range(mini(streak_bonus, st_cands.size())):
			var sp_p: Vector2i = st_cands[i] as Vector2i
			_specials[sp_p.x][sp_p.y] = MatchEngine.SP_NOVA if i % 2 == 0 else MatchEngine.SP_PULSE
			sp_placed += 1
		if sp_placed > 0:
			_vfx.show_callout("STREAK x%d! +%d SPESIAL" % [SaveData.win_streak, sp_placed], Color(1.0, 0.78, 0.14))

	_ensure_valid_swap(false)

func _snap_visual_positions_with_drop() -> void:
	for r in range(_rows):
		for c in range(_cols):
			var cc: Vector2 = _cell_center(r, c)
			_vis_pos[r][c] = cc + Vector2(0.0, -float(_rows - r) * 38.0 - 40.0)
			_vis_scale[r][c] = Vector2(0.86, 1.14)

func _board_rect() -> Rect2:
	if _board_canvas == null:
		return Rect2(0, 0, 640, 640)
	var sz: Vector2 = _board_canvas.size
	var vp_w: float = get_viewport_rect().size.x
	var avail_w: float = minf(sz.x, vp_w) if vp_w > 100.0 else sz.x
	var max_cw: float = floorf(maxf(20.0, avail_w - 14.0) / float(maxi(1, _cols)))
	var max_ch: float = floorf(maxf(20.0, sz.y - 42.0) / float(maxi(1, _rows)))
	var cell: float = minf(max_cw, max_ch)
	var bw: float = cell * float(_cols)
	var bh: float = cell * float(_rows)
	var by: float = clampf((sz.y - bh) * 0.5 + 6.0, 24.0, maxf(24.0, sz.y - bh - 14.0))
	return Rect2((avail_w - bw) * 0.5, by, bw, bh)

func _bottom_active_row(c: int) -> int:
	for r in range(_rows - 1, -1, -1):
		if _is_active(r, c):
			return r
	return -1

func _cell_center(r: int, c: int) -> Vector2:
	var br: Rect2 = _board_rect()
	var cw: float = br.size.x / float(_cols)
	var ch: float = br.size.y / float(_rows)
	return Vector2(br.position.x + (float(c) + 0.5) * cw, br.position.y + (float(r) + 0.5) * ch)

func _process(delta: float) -> void:
	_t += delta
	_vfx.update(delta)

	if not _busy and not _game_ended:
		_idle_time += delta
		if _idle_time >= 4.0 and _hint_pair.is_empty():
			_hint_pair = MatchEngine.find_any_valid_swap(_grid, _specials, _mask, _rows, _cols)
	else:
		_idle_time = 0.0

	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c):
				continue
			var target: Vector2 = _cell_center(r, c)
			var cur: Vector2 = _vis_pos[r][c] as Vector2
			if cur == Vector2.ZERO:
				_vis_pos[r][c] = target
			else:
				var prev_y: float = cur.y
				cur = cur.lerp(target, minf(1.0, delta * 10.5))
				if absf(target.y - prev_y) > 4.0 and absf(target.y - cur.y) <= 4.0:
					_vis_scale[r][c] = Vector2(1.25, 0.77)
				_vis_pos[r][c] = cur
			_vis_scale[r][c] = (_vis_scale[r][c] as Vector2).lerp(Vector2.ONE, minf(1.0, delta * 8.5))

	_shimmer_cd -= delta
	if _shimmer_t > 0.0:
		_shimmer_t = maxf(0.0, _shimmer_t - delta * 1.45)
	elif _shimmer_cd <= 0.0 and not _grid.is_empty():
		_shimmer_cd = randf_range(1.1, 1.8)
		for _try in range(10):
			var rr: int = randi() % _rows
			var cc: int = randi() % _cols
			if _is_active(rr, cc) and int(_grid[rr][cc]) >= 0:
				_shimmer_cell = Vector2i(rr, cc)
				_shimmer_t = 1.0
				break

	# Lompatan kecil acak agar gem di papan terasa hidup & tidak kaku
	if _hop_t > 0.0:
		_hop_t = maxf(0.0, _hop_t - delta * 2.15)
	elif not _busy and not _game_ended and not _grid.is_empty():
		_hop_cd -= delta
		if _hop_cd <= 0.0:
			_hop_cd = randf_range(1.25, 2.25)
			for _try_h in range(12):
				var hr: int = randi() % _rows
				var hc: int = randi() % _cols
				if _is_active(hr, hc) and int(_grid[hr][hc]) >= 0 and not bool(_locked[hr][hc]) and Vector2i(hr, hc) != _selected:
					_hop_cell = Vector2i(hr, hc)
					_hop_t = 1.0
					break

	if _board_canvas != null:
		_board_canvas.queue_redraw()

func _screen_to_cell(pos: Vector2) -> Vector2i:
	var br: Rect2 = _board_rect()
	if not br.has_point(pos):
		return Vector2i(-1, -1)
	var c: int = clampi(int((pos.x - br.position.x) / (br.size.x / float(_cols))), 0, _cols - 1)
	var r: int = clampi(int((pos.y - br.position.y) / (br.size.y / float(_rows))), 0, _rows - 1)
	if not _is_active(r, c) or int(_grid[r][c]) == -1:
		return Vector2i(-1, -1)
	if int(_grid[r][c]) == -2 and _active_skill == "":
		return Vector2i(-1, -1)
	return Vector2i(r, c)

func _on_board_input(event: InputEvent) -> void:
	if _bonus_active:
		if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
			_skip_bonus = true
		return
	if _busy or _game_ended:
		return
	if event is InputEventScreenTouch:
		_seen_touch = true
		var st := event as InputEventScreenTouch
		if st.pressed:
			_handle_press(st.position)
		else:
			_drag_cell = Vector2i(-1, -1)
	elif event is InputEventScreenDrag:
		_seen_touch = true
		var sd := event as InputEventScreenDrag
		if _drag_cell.x >= 0 and not _drag_swapped:
			_handle_drag(sd.position)
	elif event is InputEventMouseButton and not _seen_touch:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_press(mb.position)
			else:
				_drag_cell = Vector2i(-1, -1)
	elif event is InputEventMouseMotion and not _seen_touch:
		var mm := event as InputEventMouseMotion
		if _drag_cell.x >= 0 and not _drag_swapped and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_handle_drag(mm.position)

func _handle_press(pos: Vector2) -> void:
	_idle_time = 0.0
	_hint_pair.clear()
	var cell: Vector2i = _screen_to_cell(pos)
	if cell.x < 0:
		_selected = Vector2i(-1, -1)
		return
	if _active_skill != "":
		var sk: String = _active_skill
		if sk == "hammer" and int(_grid[cell.x][cell.y]) == -4:
			Sfx.play("error", -5.0)
			_vfx.show_callout("MAHKOTA TAK BISA DIPALU!", Color(1.0, 0.78, 0.14))
			return
		_active_skill = ""
		_busy = true
		_consume_skill_stock(sk)
		_selected = Vector2i(-1, -1)
		_update_hud()
		var br_s: Rect2 = _board_rect()
		var cp_s: Vector2 = _cell_center(cell.x, cell.y)
		if sk == "hammer":
			Sfx.play("bomb", -3.0)
			_vfx.add_ring(cp_s, Color(0.98, 0.24, 0.56), 120.0, 0.42)
			_vfx.spawn_confetti_burst(cp_s, 16)
			_vfx.add_shake(4.5)
			_execute_clear_cells([cell], 0, {})
		elif sk == "nova":
			Sfx.play("laser")
			_vfx.add_laser(Vector2(br_s.position.x, cp_s.y), Vector2(br_s.end.x, cp_s.y), Color(0.14, 0.84, 1.0))
			_vfx.add_laser(Vector2(cp_s.x, br_s.position.y), Vector2(cp_s.x, br_s.end.y), Color(0.14, 0.84, 1.0))
			_vfx.add_ring(cp_s, Color(0.14, 0.84, 1.0), 155.0, 0.48)
			_vfx.spawn_confetti_burst(cp_s, 22)
			_vfx.add_shake(6.0)
			_vfx.show_callout("LASER SILANG!", Color(0.14, 0.78, 1.0))
			var cross_cells: Array = []
			for cc in range(_cols):
				if _is_active(cell.x, cc):
					cross_cells.append(Vector2i(cell.x, cc))
			for rr in range(_rows):
				if rr != cell.x and _is_active(rr, cell.y):
					cross_cells.append(Vector2i(rr, cell.y))
			_execute_clear_cells(cross_cells, 0, {})
		elif sk == "bomb":
			Sfx.play("bomb")
			_vfx.add_ring(cp_s, Color(1.0, 0.48, 0.14), 165.0, 0.52)
			_vfx.add_ring(cp_s, Color(1.0, 0.90, 0.34), 110.0, 0.38)
			_vfx.spawn_confetti_burst(cp_s, 26)
			_vfx.add_shake(7.5)
			_vfx.show_callout("BOM 3x3!", Color(1.0, 0.46, 0.14))
			var area_cells: Array = []
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					var nr: int = cell.x + dr
					var nc: int = cell.y + dc
					if _is_active(nr, nc):
						area_cells.append(Vector2i(nr, nc))
			_execute_clear_cells(area_cells, 0, {})
		return

	if int(_grid[cell.x][cell.y]) < 0 or bool(_locked[cell.x][cell.y]):
		Sfx.play("error", -5.0)
		_vfx.add_shake(2.5)
		_selected = Vector2i(-1, -1)
		return
	_drag_cell = cell
	_drag_start_pos = pos
	_drag_swapped = false

	if _selected.x >= 0:
		var dist_m: int = absi(_selected.x - cell.x) + absi(_selected.y - cell.y)
		if dist_m == 1:
			var a: Vector2i = _selected
			_selected = Vector2i(-1, -1)
			_drag_swapped = true
			_try_swap(a, cell)
			return
		elif _selected == cell:
			# Gem spesial (garis/level-up/prism) TIDAK meledak saat di-tap:
			# garis & level-up harus jadi match-3 dulu, bonus-5 (prism) digeser ke gem target.
			_selected = Vector2i(-1, -1)
			return

	Sfx.play("click", -6.0)
	_selected = cell
	_vis_scale[cell.x][cell.y] = Vector2(1.16, 1.16)

func _handle_drag(pos: Vector2) -> void:
	var dp: Vector2 = pos - _drag_start_pos
	if dp.length() < 22.0:
		return
	var dir := Vector2i(0, 1 if dp.x > 0.0 else -1) if absf(dp.x) > absf(dp.y) else Vector2i(1 if dp.y > 0.0 else -1, 0)
	var target: Vector2i = _drag_cell + dir
	_drag_swapped = true
	_selected = Vector2i(-1, -1)
	if _is_active(target.x, target.y) and int(_grid[target.x][target.y]) >= 0 and not bool(_locked[target.x][target.y]) and not bool(_locked[_drag_cell.x][_drag_cell.y]):
		_try_swap(_drag_cell, target)

func _swap_cells_internal(a: Vector2i, b: Vector2i) -> void:
	var tc: int = int(_grid[a.x][a.y])
	_grid[a.x][a.y] = _grid[b.x][b.y]
	_grid[b.x][b.y] = tc
	var ts: int = int(_specials[a.x][a.y])
	_specials[a.x][a.y] = _specials[b.x][b.y]
	_specials[b.x][b.y] = ts
	var tb: int = int(_bombs[a.x][a.y])
	_bombs[a.x][a.y] = _bombs[b.x][b.y]
	_bombs[b.x][b.y] = tb
	var tch: bool = bool(_chameleon[a.x][a.y])
	_chameleon[a.x][a.y] = _chameleon[b.x][b.y]
	_chameleon[b.x][b.y] = tch
	var tp: Vector2 = _vis_pos[a.x][a.y] as Vector2
	_vis_pos[a.x][a.y] = _vis_pos[b.x][b.y]
	_vis_pos[b.x][b.y] = tp
	_vis_scale[a.x][a.y] = Vector2(1.15, 0.88)
	_vis_scale[b.x][b.y] = Vector2(1.15, 0.88)

func _try_swap(a: Vector2i, b: Vector2i) -> void:
	if _busy or _game_ended:
		return
	var ga: int = int(_grid[a.x][a.y])
	var gb_v: int = int(_grid[b.x][b.y])
	if (ga < 0 and ga != -4) or (gb_v < 0 and gb_v != -4) or (ga == -4 and gb_v == -4) or bool(_locked[a.x][a.y]) or bool(_locked[b.x][b.y]):
		Sfx.play("error", -5.0)
		return
	_slime_cleared_this_turn = false
	_busy = true
	Sfx.play("swap", -4.0)
	_swap_cells_internal(a, b)
	await get_tree().create_timer(0.24).timeout
	if not is_inside_tree():
		return

	var sp_a: int = int(_specials[a.x][a.y])
	var sp_b: int = int(_specials[b.x][b.y])
	var br_c: Rect2 = _board_rect()
	if (sp_a == MatchEngine.SP_PRISM or sp_b == MatchEngine.SP_PRISM) and int(_grid[a.x][a.y]) != -4 and int(_grid[b.x][b.y]) != -4:
		_moves_left = maxi(0, _moves_left - 1)
		_moves_made += 1
		_special_done += 1
		_update_hud()
		var prism_pos: Vector2i = a if sp_a == MatchEngine.SP_PRISM else b
		var other_pos: Vector2i = b if sp_a == MatchEngine.SP_PRISM else a
		var other_sp: int = sp_b if sp_a == MatchEngine.SP_PRISM else sp_a
		var p_ctr: Vector2 = _cell_center(prism_pos.x, prism_pos.y)
		var cells: Array = [a, b]
		if sp_a == MatchEngine.SP_PRISM and sp_b == MatchEngine.SP_PRISM:
			# PRISM + PRISM: GALAXY WIPE seluruh papan + sinar pelangi + hujan confetti!
			var mid_b: Vector2 = br_c.position + br_c.size * 0.5
			_vfx.add_ring(mid_b, Color(1.0, 0.30, 0.72), 260.0, 0.65)
			_vfx.add_ring(mid_b, Color(0.24, 0.90, 1.0), 210.0, 0.55)
			_vfx.spawn_confetti(br_c, 54)
			for r in range(_rows):
				for c in range(_cols):
					if _is_active(r, c):
						var cp_all := Vector2i(r, c)
						if not cells.has(cp_all):
							cells.append(cp_all)
						if (r + c) % 3 == 0:
							var rc: Color = EsportsTheme.GEM_COLORS[(r + c) % EsportsTheme.GEM_COLORS.size()] as Color
							_vfx.add_laser(p_ctr, _cell_center(r, c), rc, 0.42, 0.75)
			_specials[a.x][a.y] = MatchEngine.SP_NONE
			_specials[b.x][b.y] = MatchEngine.SP_NONE
			_vfx.show_callout("GALAXY WIPE!", Color(1.0, 0.22, 0.62))
			Sfx.play("rainbow")
			_vfx.add_shake(11.0)
			await get_tree().create_timer(0.28).timeout
			if not is_inside_tree():
				return
			await _execute_clear_cells(cells, 0, {})
			return
		else:
			var tcol: int = int(_grid[other_pos.x][other_pos.y])
			var gcol_p: Color = EsportsTheme.GEM_COLORS[clampi(tcol, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
			var matched_gems: Array = []
			for r in range(_rows):
				for c in range(_cols):
					if _is_active(r, c) and int(_grid[r][c]) == tcol:
						var cp_t := Vector2i(r, c)
						matched_gems.append(cp_t)
						if not cells.has(cp_t):
							cells.append(cp_t)
						# Tembakkan sinar energi listrik kristal langsung dari Prism ke tiap gem target!
						_vfx.add_laser(p_ctr, _cell_center(r, c), gcol_p, 0.46, 0.72)
						_vfx.spawn_particles(_cell_center(r, c), gcol_p, 5)
			_specials[prism_pos.x][prism_pos.y] = MatchEngine.SP_NONE
			_vfx.add_ring(p_ctr, gcol_p, 195.0, 0.56)
			if other_sp != MatchEngine.SP_NONE:
				# PRISM + SPESIAL: ubah SEMUA gem warna itu jadi spesial lalu ledakkan berantai!
				for mp_v in matched_gems:
					var mp: Vector2i = mp_v as Vector2i
					if mp != prism_pos and int(_specials[mp.x][mp.y]) == MatchEngine.SP_NONE:
						_specials[mp.x][mp.y] = other_sp
						_vis_scale[mp.x][mp.y] = Vector2(1.48, 1.48)
				_vfx.spawn_confetti(br_c, 46)
				_vfx.show_callout("PRISM OVERDRIVE!", Color(1.0, 0.36, 0.78))
				Sfx.play("rainbow")
				_vfx.add_shake(10.0)
				await get_tree().create_timer(0.36).timeout
				if not is_inside_tree():
					return
			else:
				_specials[other_pos.x][other_pos.y] = MatchEngine.SP_NONE
				_vfx.spawn_confetti_burst(p_ctr, 28)
				_vfx.show_callout("PRISM BURST!", Color(1.0, 0.25, 0.58))
				Sfx.play("rainbow")
				_vfx.add_shake(8.5)
				await get_tree().create_timer(0.22).timeout
				if not is_inside_tree():
					return
			await _execute_clear_cells(cells, 0, {})
			return

	if sp_a != MatchEngine.SP_NONE and sp_b != MatchEngine.SP_NONE:
		# PERPADUAN 2 SKILL SPESIAL (MEGA COMBO!)
		_moves_left = maxi(0, _moves_left - 1)
		_moves_made += 1
		_special_done += 2
		_update_hud()
		var pivot: Vector2i = b
		var p_ctr2: Vector2 = _cell_center(pivot.x, pivot.y)
		var combo_cells: Array = [a, b]
		var has_nova: bool = (sp_a == MatchEngine.SP_NOVA or sp_b == MatchEngine.SP_NOVA)
		var has_pulse: bool = (sp_a == MatchEngine.SP_PULSE or sp_b == MatchEngine.SP_PULSE)
		var has_comet: bool = (sp_a == MatchEngine.SP_COMET or sp_b == MatchEngine.SP_COMET)
		_specials[a.x][a.y] = MatchEngine.SP_NONE
		_specials[b.x][b.y] = MatchEngine.SP_NONE

		if has_nova and has_pulse:
			# NOVA + PULSE = MEGA CROSS 3 BARIS x 3 KOLOM!
			for d_off in [-1, 0, 1]:
				var rr: int = pivot.x + d_off
				if rr >= 0 and rr < _rows:
					var cy_l: float = _cell_center(rr, pivot.y).y
					_vfx.add_laser(Vector2(br_c.position.x, cy_l), Vector2(br_c.end.x, cy_l), Color(0.18, 0.86, 1.0), 0.52, 1.55)
					for cc in range(_cols):
						if _is_active(rr, cc) and not combo_cells.has(Vector2i(rr, cc)):
							combo_cells.append(Vector2i(rr, cc))
				var cc2: int = pivot.y + d_off
				if cc2 >= 0 and cc2 < _cols:
					var cx_l: float = _cell_center(pivot.x, cc2).x
					_vfx.add_laser(Vector2(cx_l, br_c.position.y), Vector2(cx_l, br_c.end.y), Color(1.0, 0.44, 0.78), 0.52, 1.55)
					for rr2 in range(_rows):
						if _is_active(rr2, cc2) and not combo_cells.has(Vector2i(rr2, cc2)):
							combo_cells.append(Vector2i(rr2, cc2))
			_vfx.add_ring(p_ctr2, Color(0.20, 0.90, 1.0), 210.0, 0.56)
			_vfx.add_ring(p_ctr2, Color(1.0, 0.78, 0.18), 150.0, 0.46)
			_vfx.spawn_confetti(br_c, 42)
			_vfx.show_callout("MEGA CROSS 3x3!", Color(0.14, 0.80, 1.0))
			Sfx.play("laser")
			_vfx.add_shake(10.0)
		elif sp_a == MatchEngine.SP_PULSE and sp_b == MatchEngine.SP_PULSE:
			# PULSE + PULSE = SUPERNOVA 5x5!
			for dr in range(-2, 3):
				for dc in range(-2, 3):
					var np := Vector2i(pivot.x + dr, pivot.y + dc)
					if _is_active(np.x, np.y) and not combo_cells.has(np):
						combo_cells.append(np)
			_vfx.add_ring(p_ctr2, Color(1.0, 0.46, 0.14), 230.0, 0.58)
			_vfx.add_ring(p_ctr2, Color(1.0, 0.88, 0.24), 165.0, 0.48)
			_vfx.spawn_confetti(br_c, 42)
			_vfx.show_callout("SUPERNOVA 5x5!", Color(1.0, 0.44, 0.12))
			Sfx.play("bomb")
			_vfx.add_shake(10.5)
		elif sp_a == MatchEngine.SP_NOVA and sp_b == MatchEngine.SP_NOVA:
			# NOVA + NOVA = HYPER CROSS LASER!
			_vfx.add_laser(Vector2(br_c.position.x, p_ctr2.y), Vector2(br_c.end.x, p_ctr2.y), Color(0.18, 0.88, 1.0), 0.52, 1.8)
			_vfx.add_laser(Vector2(p_ctr2.x, br_c.position.y), Vector2(p_ctr2.x, br_c.end.y), Color(1.0, 0.34, 0.74), 0.52, 1.8)
			for cc in range(_cols):
				if _is_active(pivot.x, cc) and not combo_cells.has(Vector2i(pivot.x, cc)):
					combo_cells.append(Vector2i(pivot.x, cc))
			for rr in range(_rows):
				if _is_active(rr, pivot.y) and not combo_cells.has(Vector2i(rr, pivot.y)):
					combo_cells.append(Vector2i(rr, pivot.y))
			_vfx.add_ring(p_ctr2, Color(0.20, 0.88, 1.0), 190.0, 0.52)
			_vfx.spawn_confetti_burst(p_ctr2, 32)
			_vfx.show_callout("HYPER CROSS!", Color(0.18, 0.82, 1.0))
			Sfx.play("laser")
			_vfx.add_shake(8.5)
		elif has_comet:
			# COMET + SPESIAL = METEOR 8-ARAH!
			for dir_v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var dv: Vector2i = dir_v as Vector2i
				var last_p: Vector2i = pivot
				var cur_p: Vector2i = pivot + dv
				while cur_p.x >= 0 and cur_p.x < _rows and cur_p.y >= 0 and cur_p.y < _cols:
					if _is_active(cur_p.x, cur_p.y):
						last_p = cur_p
						if not combo_cells.has(cur_p):
							combo_cells.append(cur_p)
					cur_p += dv
				if last_p != pivot:
					_vfx.add_laser(p_ctr2, _cell_center(last_p.x, last_p.y), Color(1.0, 0.82, 0.22), 0.48, 1.1)
			_vfx.add_ring(p_ctr2, Color(1.0, 0.82, 0.22), 210.0, 0.56)
			_vfx.spawn_confetti(br_c, 40)
			_vfx.show_callout("METEOR 8-ARAH!", Color(1.0, 0.72, 0.10))
			Sfx.play("star")
			_vfx.add_shake(9.5)

		await get_tree().create_timer(0.14).timeout
		if not is_inside_tree():
			return
		await _execute_clear_cells(combo_cells, 0, {})
		return

	var match_info: Dictionary = MatchEngine.find_all_matches(_grid, _mask, _rows, _cols, a, b)
	var matched: Array = match_info["cells"] as Array
	if matched.is_empty():
		Sfx.play("error", -5.0)
		_swap_cells_internal(a, b)
		await get_tree().create_timer(0.14).timeout
		_busy = false
		return

	_moves_left = maxi(0, _moves_left - 1)
	_moves_made += 1
	_update_hud()
	await _execute_clear_cells(matched, 0, match_info["spawns"] as Dictionary)

func _frost_tick() -> void:
	if _frost_every <= 0 or _frost_added >= 4 or _moves_made <= 0 or (_moves_made % _frost_every) != 0:
		return
	var cands: Array = []
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_ice[r][c]) == 0 and int(_grid[r][c]) >= 0 and int(_specials[r][c]) == MatchEngine.SP_NONE:
				cands.append(Vector2i(r, c))
	if cands.is_empty():
		return
	var p: Vector2i = cands[randi() % cands.size()] as Vector2i
	_ice[p.x][p.y] = 1
	_ice_total += 1
	_ice_left += 1
	_frost_added += 1
	_vfx.spawn_particles(_cell_center(p.x, p.y), Color(0.65, 0.94, 1.0), 8)
	_vfx.show_callout("FROST SPREAD!", Color(0.35, 0.85, 1.0))

func _challenge_turn_tick() -> void:
	# 1. Countdown Bombs
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_bombs[r][c]) > 0:
				_bombs[r][c] = int(_bombs[r][c]) - 1
				if int(_bombs[r][c]) <= 0:
					_bomb_exploded = true
					_vfx.add_shake(14.0)
					_vfx.spawn_particles(_cell_center(r, c), Color(1.0, 0.20, 0.14), 22)
					_vfx.show_callout("BOM MELEDAK!", Color(1.0, 0.16, 0.18))

	# 2. Spreading Sugar Slime (santai: hanya menyebar setelah 2 giliran berturut tanpa hancur slime, maks 7 petak)
	if _slime_cleared_this_turn or _slime_left <= 0:
		_slime_idle_turns = 0
	else:
		_slime_idle_turns += 1
	var is_vh: bool = String(_lv.get("difficulty", "easy")) == "very_hard"
	var slime_cap: int = 9 if is_vh else 7
	var slime_idle_need: int = 1 if is_vh else 2
	if not _bomb_exploded and _slime_left > 0 and _slime_left < slime_cap and _slime_idle_turns >= slime_idle_need:
		_slime_idle_turns = 0
		var spread_cands: Array = []
		for r in range(_rows):
			for c in range(_cols):
				if _is_active(r, c) and int(_grid[r][c]) == -3:
					for d_v in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
						var d: Vector2i = d_v as Vector2i
						var nr: int = r + d.x
						var nc: int = c + d.y
						if _is_active(nr, nc) and int(_grid[nr][nc]) >= 0 and not bool(_locked[nr][nc]) and int(_bombs[nr][nc]) == 0 and int(_specials[nr][nc]) == MatchEngine.SP_NONE:
							var cand := Vector2i(nr, nc)
							if not spread_cands.has(cand):
								spread_cands.append(cand)
		if not spread_cands.is_empty():
			var pick: Vector2i = spread_cands[randi() % spread_cands.size()] as Vector2i
			_grid[pick.x][pick.y] = -3
			_slime_left += 1
			_vfx.spawn_particles(_cell_center(pick.x, pick.y), Color(0.84, 0.20, 0.66), 10)
			_vfx.show_callout("SLIME MENYEBAR!", Color(0.92, 0.24, 0.68))
	_slime_cleared_this_turn = false

func _execute_clear_cells(initial_cells: Array, combo_idx: int, spawns: Dictionary) -> void:
	_busy = true
	var to_clear: Dictionary = {}
	var queue: Array = []
	for p_v in initial_cells:
		var p: Vector2i = p_v as Vector2i
		if _is_active(p.x, p.y) and not to_clear.has(p):
			to_clear[p] = true
			queue.append(p)

	var br: Rect2 = _board_rect()
	var triggered_sp: int = MatchEngine.SP_NONE
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front() as Vector2i
		var sp: int = int(_specials[cur.x][cur.y])
		if sp == MatchEngine.SP_NONE:
			continue
		triggered_sp = maxi(triggered_sp, sp)
		_special_done += 1
		_specials[cur.x][cur.y] = MatchEngine.SP_NONE
		var cur_col_i: int = clampi(int(_grid[cur.x][cur.y]), 0, EsportsTheme.GEM_COLORS.size() - 1)
		var lcol: Color = EsportsTheme.GEM_COLORS[cur_col_i] as Color
		if sp == MatchEngine.SP_NOVA:
			var cp_n: Vector2 = _cell_center(cur.x, cur.y)
			_vfx.add_laser(Vector2(br.position.x, cp_n.y), Vector2(br.end.x, cp_n.y), lcol)
			_vfx.add_laser(Vector2(cp_n.x, br.position.y), Vector2(cp_n.x, br.end.y), lcol)
			_vfx.add_ring(cp_n, lcol, 130.0, 0.44)
			_vfx.spawn_confetti_burst(cp_n, 16)
			for cc in range(_cols):
				var np := Vector2i(cur.x, cc)
				if _is_active(np.x, np.y) and not to_clear.has(np):
					to_clear[np] = true
					queue.append(np)
			for rr in range(_rows):
				var np2 := Vector2i(rr, cur.y)
				if _is_active(np2.x, np2.y) and not to_clear.has(np2):
					to_clear[np2] = true
					queue.append(np2)
		elif sp == MatchEngine.SP_PULSE:
			var cp_p: Vector2 = _cell_center(cur.x, cur.y)
			_vfx.add_ring(cp_p, lcol, 165.0, 0.50)
			_vfx.add_ring(cp_p, Color(1.0, 0.94, 0.52), 115.0, 0.38)
			_vfx.spawn_confetti_burst(cp_p, 22)
			for dr in range(-2, 3):
				for dc in range(-2, 3):
					if absi(dr) + absi(dc) > 2:
						continue
					var np3 := Vector2i(cur.x + dr, cur.y + dc)
					if _is_active(np3.x, np3.y) and not to_clear.has(np3):
						to_clear[np3] = true
						queue.append(np3)
		elif sp == MatchEngine.SP_COMET:
			var st_p: Vector2 = _cell_center(cur.x, cur.y)
			_vfx.add_ring(st_p, Color(1.0, 0.88, 0.30), 150.0, 0.48)
			_vfx.spawn_confetti_burst(st_p, 20)
			for dir_v in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var dirv: Vector2i = dir_v as Vector2i
				var last: Vector2i = cur
				var np5: Vector2i = cur + dirv
				while np5.x >= 0 and np5.x < _rows and np5.y >= 0 and np5.y < _cols:
					if _is_active(np5.x, np5.y):
						last = np5
						if not to_clear.has(np5):
							to_clear[np5] = true
							queue.append(np5)
					np5 += dirv
				if last != cur:
					_vfx.add_flying(st_p, _cell_center(last.x, last.y), Color(1.0, 0.85, 0.24))
		elif sp == MatchEngine.SP_PRISM:
			var cp_pr: Vector2 = _cell_center(cur.x, cur.y)
			_vfx.add_ring(cp_pr, Color(1.0, 0.42, 0.84), 210.0, 0.62)
			_vfx.spawn_confetti_burst(cp_pr, 30)
			_vfx.spawn_confetti(br, 36)
			var best_col: int = MatchEngine.most_common_color(_grid, _mask, _rows, _cols)
			for rr in range(_rows):
				for cc in range(_cols):
					if _is_active(rr, cc) and int(_grid[rr][cc]) == best_col:
						var np4 := Vector2i(rr, cc)
						if not to_clear.has(np4):
							to_clear[np4] = true
							queue.append(np4)

	var cleared_list: Array = to_clear.keys()
	var total_mult: int = 0
	var pos_sum: Vector2 = Vector2.ZERO
	for p_v in cleared_list:
		var p: Vector2i = p_v as Vector2i
		var col_i: int = int(_grid[p.x][p.y])
		var cp: Vector2 = _cell_center(p.x, p.y)
		pos_sum += cp
		if bool(_locked[p.x][p.y]):
			_locked[p.x][p.y] = false
			_lock_left = maxi(0, _lock_left - 1)
			_vfx.spawn_particles(cp, Color(0.68, 0.94, 1.0), 10)
			_vfx.add_popup(cp, "UNLOCKED!", Color(0.45, 0.96, 1.0))
			continue
		if col_i == -2:
			_blocker_left = maxi(0, _blocker_left - 1)
		elif col_i == -3:
			_slime_left = maxi(0, _slime_left - 1)
			_slime_cleared_this_turn = true
		elif col_i >= 0 and _collect_targets.has(col_i):
			var prev_c: int = int(_collect_done.get(col_i, 0))
			_collect_done[col_i] = prev_c + 1
			if prev_c < int(_collect_targets[col_i]):
				var hud_target := Vector2(br.position.x + br.size.x * 0.5, maxf(10.0, br.position.y - 54.0))
				var gtex: Texture2D = (_tex_gems[col_i] as Texture2D) if col_i < _tex_gems.size() else null
				var gcol_f: Color = EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
				_vfx.add_flying(cp, hud_target, gcol_f, gtex)
				Sfx.play("chime", -8.0)
				if prev_c + 1 == int(_collect_targets[col_i]):
					_vfx.add_ring(cp, gcol_f, 125.0, 0.48)
					_vfx.spawn_confetti_burst(hud_target, 16)
					_vfx.add_popup(cp, "TARGET OK!", Color(0.28, 1.0, 0.62))
		if int(_bombs[p.x][p.y]) > 0:
			_bombs[p.x][p.y] = 0
			_score += 800
			_vfx.add_popup(cp, "DEFUSED +800!", Color(0.28, 1.0, 0.56))
		var hits: int = int(_spot_hits[p.x][p.y])
		if hits >= 2:
			total_mult += int(pow(2.0, float(mini(hits - 1, 7))))
		_spot_hits[p.x][p.y] = mini(hits + 1, 8)
		var gcol: Color = (EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color) if col_i >= 0 else EsportsTheme.GOLD
		_vfx.spawn_particles(cp, gcol, 6 if cleared_list.size() < 8 else 4)
		_vfx.add_burst(cp, gcol)
		if col_i != -4:
			_grid[p.x][p.y] = -1
			_specials[p.x][p.y] = MatchEngine.SP_NONE
			_chameleon[p.x][p.y] = false

	var ice_hit_once: Dictionary = {}
	for p_v in cleared_list:
		var p: Vector2i = p_v as Vector2i
		for d_v in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var d: Vector2i = d_v as Vector2i
			var nr: int = p.x + d.x
			var nc: int = p.y + d.y
			var ikey: Vector2i = Vector2i(nr, nc)
			if _is_active(nr, nc) and int(_ice[nr][nc]) > 0 and not ice_hit_once.has(ikey):
				ice_hit_once[ikey] = true
				var next_ice: int = int(_ice[nr][nc]) - 1
				_ice[nr][nc] = next_ice
				_ice_left = maxi(0, _ice_left - 1)
				_vfx.spawn_particles(_cell_center(nr, nc), Color(0.42, 0.82, 1.0) if next_ice > 0 else Color(0.75, 0.96, 1.0), 8)
			if _is_active(nr, nc) and int(_grid[nr][nc]) == -2:
				_grid[nr][nc] = -1
				_blocker_left = maxi(0, _blocker_left - 1)
				_vfx.spawn_particles(_cell_center(nr, nc), Color(0.28, 0.32, 0.42), 9)
				_vfx.add_burst(_cell_center(nr, nc), Color(0.85, 0.92, 1.0), 0.30)
			if _is_active(nr, nc) and int(_grid[nr][nc]) == -3:
				_grid[nr][nc] = -1
				_slime_left = maxi(0, _slime_left - 1)
				_slime_cleared_this_turn = true
				_vfx.spawn_particles(_cell_center(nr, nc), Color(0.86, 0.24, 0.68), 10)
				_vfx.add_burst(_cell_center(nr, nc), Color(1.0, 0.54, 0.88), 0.32)

	# Efek gelombang kenyal pada gem tetangga saat ledakan 4+ gem atau spesial
	if cleared_list.size() >= 4 or triggered_sp != MatchEngine.SP_NONE:
		for p_v in cleared_list:
			var p: Vector2i = p_v as Vector2i
			for d_v in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var d: Vector2i = d_v as Vector2i
				var nr: int = p.x + d.x
				var nc: int = p.y + d.y
				if _is_active(nr, nc) and int(_grid[nr][nc]) >= 0:
					_vis_scale[nr][nc] = Vector2(1.16, 0.86)

	for sp_pos_v in spawns.keys():
		var sp_pos: Vector2i = sp_pos_v as Vector2i
		var sd: Dictionary = spawns[sp_pos_v] as Dictionary
		var sp_col_i: int = int(sd["color"])
		_grid[sp_pos.x][sp_pos.y] = sp_col_i
		_specials[sp_pos.x][sp_pos.y] = int(sd["sp"])
		var sp_cp: Vector2 = _cell_center(sp_pos.x, sp_pos.y)
		_vis_pos[sp_pos.x][sp_pos.y] = sp_cp
		_vis_scale[sp_pos.x][sp_pos.y] = Vector2(1.55, 1.55)
		var sp_col: Color = EsportsTheme.GEM_COLORS[clampi(sp_col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
		_vfx.add_ring(sp_cp, sp_col, 115.0, 0.44)
		_vfx.spawn_confetti_burst(sp_cp, 14)

	var eff_mult: int = maxi(1, total_mult)
	var gained: int = cleared_list.size() * 45 * eff_mult * (combo_idx + 1)
	_score += gained
	_kila_charge = minf(1.0, _kila_charge + float(cleared_list.size()) * 0.018)

	var avg_p: Vector2 = pos_sum / float(maxi(1, cleared_list.size()))
	var pop_txt: String = "+%d" % gained if eff_mult <= 1 else "+%d  x%d!" % [gained, eff_mult]
	_vfx.add_popup(avg_p, pop_txt, Color(1.0, 0.92, 0.25) if eff_mult >= 2 else Color(1, 1, 1))

	if triggered_sp == MatchEngine.SP_PRISM:
		Sfx.play("rainbow")
		_vfx.add_shake(9.0)
		_vfx.show_callout("PRISM BURST!", Color(1.0, 0.22, 0.56))
	elif triggered_sp == MatchEngine.SP_COMET:
		Sfx.play("star")
		_vfx.show_callout("COMET STRIKE!", Color(0.18, 0.76, 1.0))
	elif triggered_sp == MatchEngine.SP_PULSE:
		Sfx.play("bomb")
		_vfx.add_shake(8.0)
		_vfx.show_callout("PULSE WAVE!", Color(1.0, 0.58, 0.14))
	elif triggered_sp == MatchEngine.SP_NOVA:
		Sfx.play("laser")
		_vfx.add_shake(5.0)
		_vfx.show_callout("NOVA CROSS!", Color(0.16, 0.82, 1.0))
	else:
		Sfx.play_combo_pop(combo_idx)
		if combo_idx >= 3 or eff_mult >= 8:
			_vfx.show_callout("BRILLIANT!", Color(1.0, 0.24, 0.58))
			_vfx.spawn_confetti(br, 44)
			_vfx.add_ring(avg_p, Color(1.0, 0.32, 0.68), 185.0, 0.55)
			_vfx.add_shake(5.5)
		elif combo_idx >= 2 or eff_mult >= 4:
			_vfx.show_callout("DAZZLING!", Color(1.0, 0.72, 0.12))
			_vfx.spawn_confetti(br, 26)
			_vfx.add_ring(avg_p, Color(1.0, 0.78, 0.18), 150.0, 0.48)
			_vfx.add_shake(3.5)
		elif combo_idx >= 1 or eff_mult >= 2:
			_vfx.show_callout("SPARKLE!", Color(0.18, 0.78, 0.98))
			_vfx.spawn_confetti_burst(avg_p, 14)
			_vfx.add_ring(avg_p, Color(0.22, 0.86, 1.0), 120.0, 0.42)

	if combo_idx == 2 and _rush_given < 3 and not _game_ended:
		_rush_given += 1
		_moves_left += 1
		_vfx.show_callout("RUSH +1 MOVE!", Color(0.18, 0.88, 0.48))
		_vfx.spawn_confetti(br, 32)

	_update_hud()
	await get_tree().create_timer(0.26).timeout
	if not is_inside_tree():
		return

	_apply_gravity_and_refill()
	var rel_guard: int = 0
	while _collect_bottom_relics() and rel_guard < 4:
		rel_guard += 1
		_apply_gravity_and_refill()
	Sfx.play("land", -9.0)
	await get_tree().create_timer(0.36).timeout
	if not is_inside_tree():
		return

	var next_m: Dictionary = MatchEngine.find_all_matches(_grid, _mask, _rows, _cols)
	var next_cells: Array = next_m["cells"] as Array
	if not next_cells.is_empty():
		await _execute_clear_cells(next_cells, combo_idx + 1, next_m["spawns"] as Dictionary)
		return

	_frost_tick()
	_challenge_turn_tick()
	if _kila_charge >= 1.0 and not _game_ended and not _objectives_met():
		_trigger_kila_overdrive()
	_ensure_valid_swap(true)
	_busy = false
	_check_end_state()

func _apply_gravity_and_refill() -> void:
	var br: Rect2 = _board_rect()
	var ch: float = br.size.y / float(_rows)
	for c in range(_cols):
		var active_rows: Array = []
		for r in range(_rows - 1, -1, -1):
			if _is_active(r, c) and int(_grid[r][c]) != -2 and int(_grid[r][c]) != -3 and not bool(_locked[r][c]):
				active_rows.append(r)
		var existing: Array = []
		for r in active_rows:
			if int(_grid[r][c]) >= 0 or int(_grid[r][c]) == -4:
				existing.append({"col": int(_grid[r][c]), "sp": int(_specials[r][c]), "bomb": int(_bombs[r][c]), "cham": bool(_chameleon[r][c]), "pos": _vis_pos[r][c]})
				_grid[r][c] = -1
				_specials[r][c] = MatchEngine.SP_NONE
				_bombs[r][c] = 0
				_chameleon[r][c] = false
		var idx: int = 0
		for r in active_rows:
			if idx < existing.size():
				var it: Dictionary = existing[idx] as Dictionary
				_grid[r][c] = int(it["col"])
				_specials[r][c] = int(it["sp"])
				_bombs[r][c] = int(it["bomb"])
				_chameleon[r][c] = bool(it["cham"])
				_vis_pos[r][c] = it["pos"]
			else:
				_grid[r][c] = _pick_refill_color()
				_specials[r][c] = MatchEngine.SP_NONE
				_bombs[r][c] = 0
				_chameleon[r][c] = false
				var drop_n: int = idx - existing.size() + 1
				var cc: Vector2 = _cell_center(r, c)
				_vis_pos[r][c] = Vector2(cc.x, br.position.y - float(drop_n) * ch)
				_vis_scale[r][c] = Vector2(0.84, 1.18)
			idx += 1

func _pick_refill_color() -> int:
	var diff_k: String = String(_lv.get("difficulty", "easy"))
	var bias: float = 0.04 if diff_k == "very_hard" else (0.07 if diff_k == "hard" else (0.11 if diff_k == "medium" else (0.22 if diff_k == "bonus" else 0.14)))
	if not _collect_targets.is_empty() and randf() < bias:
		var need: Array[int] = []
		for k in _collect_targets.keys():
			var ci: int = int(k)
			if ci >= 0 and ci < _num_colors and int(_collect_done.get(ci, 0)) < int(_collect_targets[k]):
				need.append(ci)
		if not need.is_empty():
			return need[randi() % need.size()]
	return randi() % _num_colors

func _ensure_valid_swap(show_banner: bool) -> void:
	var tries: int = 0
	while MatchEngine.find_any_valid_swap(_grid, _specials, _mask, _rows, _cols).is_empty() and tries < 14:
		tries += 1
		for r in range(_rows):
			for c in range(_cols):
				if _is_active(r, c) and int(_grid[r][c]) >= 0 and int(_specials[r][c]) == MatchEngine.SP_NONE and not bool(_locked[r][c]) and int(_bombs[r][c]) == 0:
					_grid[r][c] = randi() % _num_colors
					_vis_scale[r][c] = Vector2(0.72, 0.72)
	if tries > 0 and show_banner:
		_vfx.show_callout("AUTO SHUFFLE!", Color(0.18, 0.78, 1.0))

func _collect_bottom_relics() -> bool:
	if _relic_left <= 0:
		return false
	var any_col: bool = false
	for c in range(_cols):
		var br_r: int = _bottom_active_row(c)
		if br_r >= 0 and int(_grid[br_r][c]) == -4:
			_grid[br_r][c] = -1
			_relic_left = maxi(0, _relic_left - 1)
			_score += 500
			var cp: Vector2 = _cell_center(br_r, c)
			_vfx.spawn_confetti_burst(cp, 22)
			_vfx.add_ring(cp, Color(1.0, 0.84, 0.16), 130.0, 0.50)
			_vfx.add_popup(cp, "MAHKOTA +500!", Color(1.0, 0.88, 0.24))
			Sfx.play("star", -2.0)
			any_col = true
	if any_col:
		_update_hud()
	return any_col

func _objectives_met() -> bool:
	if _score < _target_score or _ice_left > 0 or _blocker_left > 0 or _lock_left > 0 or _slime_left > 0 or _relic_left > 0:
		return false
	if _special_target > 0 and _special_done < _special_target:
		return false
	for ci in _collect_targets.keys():
		if int(_collect_done.get(ci, 0)) < int(_collect_targets[ci]):
			return false
	return true

func _check_end_state() -> void:
	if _game_ended:
		return
	if _objectives_met():
		_game_ended = true
		_busy = true
		_play_victory_bonus_finale()
	elif _bomb_exploded or _moves_left <= 0:
		_game_ended = true
		SaveData.record_level_fail()
		Sfx.play("lose", -2.0)
		var reason: String = "bomb" if _bomb_exploded else "moves"
		EndModal.show_modal(_modal_layer, _lv, false, _score, _target_score, 0, 0, 0, LevelCatalog.get_level_count(),
			func(nid: int): next_level.emit(nid),
			func(rid: int): replay_level.emit(rid),
			func(): back_to_lobby.emit(),
			reason)

func _play_victory_bonus_finale() -> void:
	_bonus_active = true
	_skip_bonus = false
	var br: Rect2 = _board_rect()
	var bonus_total: int = 0

	# Label bawah "Ketuk untuk melewati" (gaya Candy Crush finale)
	_skip_lbl = BoardUi.make_label("Ketuk layar untuk melewati", 18, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER, Color(0.16, 0.08, 0.30), 4)
	_skip_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_skip_lbl.offset_top = -112
	_skip_lbl.offset_bottom = -78
	_skip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_lbl.z_index = 35
	add_child(_skip_lbl)

	# Fase 1: Banner Menakjubkan! Level Selesai! + konfeti
	Sfx.play("victory", -2.0)
	_vfx.show_callout("MENAKJUBKAN! LEVEL SELESAI!", Color(1.0, 0.24, 0.58), 1.35)
	_vfx.spawn_confetti(br, 64)
	for i in range(6):
		var fp := Vector2(br.position.x + randf_range(0.14, 0.86) * br.size.x, br.position.y + randf_range(0.14, 0.82) * br.size.y)
		_vfx.spawn_particles(fp, EsportsTheme.GEM_COLORS[i % EsportsTheme.GEM_COLORS.size()] as Color, 14)
		_vfx.add_burst(fp, Color(1.0, 0.92, 0.35), 0.55)

	if not _skip_bonus:
		await get_tree().create_timer(0.85).timeout
	if not is_inside_tree():
		return

	# Fase 2: Konversi sisa langkah menjadi Gem Garis / Pulse Bonus (KILARA RUSH!)
	if _moves_left > 0:
		_vfx.show_callout("KILARA RUSH! BONUS +%d LANGKAH!" % _moves_left, Color(1.0, 0.62, 0.08), 1.4)
		var mv_origin := Vector2(br.position.x + 86.0, maxf(18.0, br.position.y - 68.0))
		while _moves_left > 0 and not _skip_bonus:
			var cands: Array = []
			for r in range(_rows):
				for c in range(_cols):
					if _is_active(r, c) and int(_grid[r][c]) >= 0 and int(_specials[r][c]) == MatchEngine.SP_NONE and not bool(_locked[r][c]):
						cands.append(Vector2i(r, c))
			_moves_left = maxi(0, _moves_left - 1)
			bonus_total += 220
			_score += 220
			_update_hud()
			if not cands.is_empty():
				var pick: Vector2i = cands[randi() % cands.size()] as Vector2i
				_specials[pick.x][pick.y] = MatchEngine.SP_NOVA if (randi() % 3 != 0) else MatchEngine.SP_PULSE
				_vis_scale[pick.x][pick.y] = Vector2(1.48, 1.48)
				var cp_p: Vector2 = _cell_center(pick.x, pick.y)
				_vfx.add_flying(mv_origin, cp_p, Color(1.0, 0.86, 0.24))
				_vfx.add_burst(cp_p, Color(1.0, 0.90, 0.36), 0.35)
				Sfx.play("chime", -5.0)
			await get_tree().create_timer(0.11).timeout
			if not is_inside_tree():
				return

	# Jika user mengetuk skip saat masih ada sisa langkah
	if _moves_left > 0:
		var rem_b: int = _moves_left * 300
		bonus_total += rem_b
		_score += rem_b
		_moves_left = 0
		_update_hud()

	# Fase 3: Ledakkan semua Gem Spesial di papan secara beruntun!
	var waves: int = 0
	while not _skip_bonus and waves < 6:
		var sp_cells: Array = []
		for r in range(_rows):
			for c in range(_cols):
				if _is_active(r, c) and int(_specials[r][c]) != MatchEngine.SP_NONE:
					sp_cells.append(Vector2i(r, c))
		if sp_cells.is_empty():
			break
		waves += 1
		sp_cells.shuffle()
		var batch: Array = sp_cells.slice(0, mini(3, sp_cells.size()))
		bonus_total += await _bonus_detonate_wave(batch)
		if not is_inside_tree():
			return

	# Hitung sisa special yang belum sempat meledak jika di-skip
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_specials[r][c]) != MatchEngine.SP_NONE:
				_specials[r][c] = MatchEngine.SP_NONE
				bonus_total += 250
				_score += 250
	_update_hud()

	_bonus_active = false
	if _skip_lbl != null and is_instance_valid(_skip_lbl):
		_skip_lbl.queue_free()
		_skip_lbl = null

	var cur_id: int = int(_lv.get("id", 1))
	var max_lv: int = LevelCatalog.get_level_count()
	var next_id: int = mini(cur_id + 1, max_lv)
	var stars: int = 3 if _score >= int(_star_thresholds[2]) else (2 if _score >= int(_star_thresholds[1]) else 1)
	var c_mult: float = float(_lv.get("coin_mult", 1.0))
	var reward_coins: int = SaveData.record_level_clear(cur_id, _score, stars, max_lv, c_mult)
	Sfx.play("victory", -1.0)
	_vfx.spawn_confetti(br, 52)
	EndModal.show_modal(_modal_layer, _lv, true, _score, _target_score, stars, bonus_total, reward_coins, max_lv,
		func(nid: int): level_completed_to_lobby.emit(cur_id, nid),
		func(rid: int): replay_level.emit(rid),
		func(): level_completed_to_lobby.emit(cur_id, next_id))

func _bonus_detonate_wave(batch: Array) -> int:
	var to_clear: Dictionary = {}
	var queue: Array = []
	for p_v in batch:
		var p: Vector2i = p_v as Vector2i
		if _is_active(p.x, p.y) and not to_clear.has(p):
			to_clear[p] = true
			queue.append(p)
	var br: Rect2 = _board_rect()
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front() as Vector2i
		var sp: int = int(_specials[cur.x][cur.y])
		if sp == MatchEngine.SP_NONE:
			continue
		_specials[cur.x][cur.y] = MatchEngine.SP_NONE
		var ci: int = clampi(int(_grid[cur.x][cur.y]), 0, EsportsTheme.GEM_COLORS.size() - 1)
		var lcol: Color = EsportsTheme.GEM_COLORS[ci] as Color
		if sp == MatchEngine.SP_NOVA:
			var cp_n: Vector2 = _cell_center(cur.x, cur.y)
			_vfx.add_laser(Vector2(br.position.x, cp_n.y), Vector2(br.end.x, cp_n.y), lcol)
			_vfx.add_laser(Vector2(cp_n.x, br.position.y), Vector2(cp_n.x, br.end.y), lcol)
			for cc in range(_cols):
				var np := Vector2i(cur.x, cc)
				if _is_active(np.x, np.y) and not to_clear.has(np):
					to_clear[np] = true
					queue.append(np)
			for rr in range(_rows):
				var np2 := Vector2i(rr, cur.y)
				if _is_active(np2.x, np2.y) and not to_clear.has(np2):
					to_clear[np2] = true
					queue.append(np2)
		elif sp == MatchEngine.SP_PULSE:
			for dr in range(-2, 3):
				for dc in range(-2, 3):
					if absi(dr) + absi(dc) <= 2:
						var np3 := Vector2i(cur.x + dr, cur.y + dc)
						if _is_active(np3.x, np3.y) and not to_clear.has(np3):
							to_clear[np3] = true
							queue.append(np3)
		elif sp == MatchEngine.SP_PRISM:
			var bc: int = MatchEngine.most_common_color(_grid, _mask, _rows, _cols)
			for rr in range(_rows):
				for cc in range(_cols):
					if _is_active(rr, cc) and int(_grid[rr][cc]) == bc:
						var np4 := Vector2i(rr, cc)
						if not to_clear.has(np4):
							to_clear[np4] = true
							queue.append(np4)
	var cleared: Array = to_clear.keys()
	var pos_sum: Vector2 = Vector2.ZERO
	for p_v in cleared:
		var p: Vector2i = p_v as Vector2i
		var cp: Vector2 = _cell_center(p.x, p.y)
		pos_sum += cp
		var ci2: int = clampi(int(_grid[p.x][p.y]), 0, EsportsTheme.GEM_COLORS.size() - 1)
		var gcol: Color = EsportsTheme.GEM_COLORS[ci2] as Color
		_vfx.spawn_particles(cp, gcol, 4)
		_vfx.add_burst(cp, gcol, 0.35)
		_grid[p.x][p.y] = -1
		_specials[p.x][p.y] = MatchEngine.SP_NONE
	var gained: int = cleared.size() * 85
	_score += gained
	_vfx.add_popup(pos_sum / float(maxi(1, cleared.size())), "+%d BONUS!" % gained, Color(1.0, 0.94, 0.28))
	_vfx.add_shake(5.0)
	Sfx.play("laser", -3.0)
	_update_hud()
	await get_tree().create_timer(0.20).timeout
	if not is_inside_tree():
		return gained
	_apply_gravity_and_refill()
	await get_tree().create_timer(0.24).timeout
	return gained

func _on_skill_pressed(skill_id: String) -> void:
	if _busy or _game_ended:
		return
	var st: int = int(_skill_stocks.get(skill_id, 0))
	if st <= 0:
		Sfx.play("error", -5.0)
		_vfx.show_callout("STOK HABIS!", Color(0.62, 0.54, 0.72))
		return
	if skill_id == "hammer" or skill_id == "nova" or skill_id == "bomb":
		Sfx.play("click")
		_active_skill = "" if _active_skill == skill_id else skill_id
		if _active_skill == "hammer":
			_vfx.show_callout("TAP 1 SEL: PALU!", Color(0.96, 0.22, 0.54))
		elif _active_skill == "nova":
			_vfx.show_callout("TAP 1 SEL: LASER!", Color(0.10, 0.72, 0.98))
		elif _active_skill == "bomb":
			_vfx.show_callout("TAP 1 SEL: BOM 3x3!", Color(1.0, 0.44, 0.14))
		else:
			_vfx.show_callout("SKILL BATAL", Color(0.56, 0.50, 0.68))
		_update_hud()
	elif skill_id == "shuffle":
		_active_skill = ""
		_on_booster_shuffle()
	elif skill_id == "prism":
		_active_skill = ""
		_on_booster_prism()
	elif skill_id == "moves":
		_active_skill = ""
		_on_booster_moves()

func _consume_skill_stock(sk: String) -> void:
	_skill_stocks[sk] = maxi(0, int(_skill_stocks.get(sk, 0)) - 1)
	var free_now: int = int(_skill_free_left.get(sk, 0))
	if free_now > 0:
		_skill_free_left[sk] = free_now - 1
	else:
		SaveData.consume_bonus_skill(sk)

func _on_booster_shuffle() -> void:
	if _busy or _game_ended or int(_skill_stocks.get("shuffle", 0)) <= 0:
		Sfx.play("error", -5.0)
		return
	_busy = true
	Sfx.play("chime")
	_consume_skill_stock("shuffle")
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_grid[r][c]) >= 0 and int(_specials[r][c]) == MatchEngine.SP_NONE and not bool(_locked[r][c]):
				_grid[r][c] = randi() % _num_colors
				_vis_scale[r][c] = Vector2(0.62, 1.30)
	var br: Rect2 = _board_rect()
	var mid: Vector2 = br.position + br.size * 0.5
	_vfx.add_ring(mid, Color(0.46, 0.34, 0.96), 190.0, 0.52)
	_vfx.spawn_confetti_burst(mid, 20)
	_vfx.show_callout("ACAK PAPAN!", Color(0.42, 0.36, 0.98))
	_update_hud()
	# Tunggu 0.24 detik lalu otomatis pecahkan semua match-3 yang terbentuk dari hasil acak!
	await get_tree().create_timer(0.24).timeout
	if not is_inside_tree():
		return
	var m: Dictionary = MatchEngine.find_all_matches(_grid, _mask, _rows, _cols)
	var m_cells: Array = m["cells"] as Array
	if not m_cells.is_empty():
		await _execute_clear_cells(m_cells, 0, m["spawns"] as Dictionary)
		return
	_ensure_valid_swap(false)
	_busy = false

func _trigger_kila_overdrive() -> void:
	_kila_charge = 0.0
	var cands: Array = []
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_grid[r][c]) >= 0 and int(_specials[r][c]) == MatchEngine.SP_NONE and not bool(_locked[r][c]) and int(_bombs[r][c]) == 0:
				cands.append(Vector2i(r, c))
	cands.shuffle()
	var spawned: int = 0
	for i in range(mini(2, cands.size())):
		var p: Vector2i = cands[i] as Vector2i
		_specials[p.x][p.y] = MatchEngine.SP_NOVA if i == 0 else MatchEngine.SP_PULSE
		_vis_scale[p.x][p.y] = Vector2(1.45, 1.45)
		var cp: Vector2 = _cell_center(p.x, p.y)
		_vfx.add_ring(cp, Color(1.0, 0.36, 0.74), 130.0, 0.48)
		_vfx.spawn_confetti_burst(cp, 18)
		spawned += 1
	if spawned > 0:
		Sfx.play("rainbow", -2.0)
		_vfx.show_callout("AURA KILA OVERDRIVE!", Color(0.96, 0.24, 0.64))
		_update_hud()

func _on_booster_prism() -> void:
	if _busy or _game_ended or int(_skill_stocks.get("prism", 0)) <= 0:
		Sfx.play("error", -5.0)
		return
	_busy = true
	_consume_skill_stock("prism")
	_update_hud()
	var best_col: int = MatchEngine.most_common_color(_grid, _mask, _rows, _cols)
	var targets: Array = []
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_grid[r][c]) == best_col:
				targets.append(Vector2i(r, c))
	if not targets.is_empty():
		var br: Rect2 = _board_rect()
		var mid: Vector2 = br.position + br.size * 0.5
		Sfx.play("rainbow")
		_vfx.add_ring(mid, Color(1.0, 0.72, 0.14), 210.0, 0.58)
		_vfx.spawn_confetti(br, 36)
		_vfx.show_callout("PRISM BLAST!", Color(1.0, 0.58, 0.12))
		_execute_clear_cells(targets, 0, {})
	else:
		_busy = false

func _on_booster_moves() -> void:
	if _busy or _game_ended or int(_skill_stocks.get("moves", 0)) <= 0:
		Sfx.play("error", -5.0)
		return
	_consume_skill_stock("moves")
	_moves_left += 3
	Sfx.play("chime")
	var br: Rect2 = _board_rect()
	var mid: Vector2 = br.position + br.size * 0.5
	_vfx.add_ring(mid, Color(0.16, 0.84, 0.48), 170.0, 0.50)
	_vfx.spawn_confetti(br, 30)
	_vfx.show_callout("+3 LANGKAH!", Color(0.12, 0.80, 0.44))
	_update_hud()

func _update_hud() -> void:
	if _level_lbl != null:
		var d_short: String = String(_lv.get("diff_short", ""))
		var d_key: String = String(_lv.get("difficulty", "easy"))
		_level_lbl.text = ("LV %02d · %s" % [int(_lv.get("id", 1)), d_short]) if d_key != "easy" and d_short != "" else ("LV %02d" % int(_lv.get("id", 1)))
		var lv_col: Color = Color(0.64, 0.06, 0.40) if d_key == "very_hard" else (Color(0.88, 0.14, 0.28) if d_key == "hard" else (Color(0.86, 0.44, 0.06) if d_key == "medium" else (Color(0.76, 0.48, 0.02) if d_key == "bonus" else Color(0.14, 0.62, 0.34))))
		_level_lbl.add_theme_color_override("font_color", lv_col)
	if _moves_lbl != null:
		_moves_lbl.text = str(_moves_left)
	if _score_lbl != null:
		_score_lbl.text = "%d/%d" % [_score, _target_score]
	if _bar_fill != null and _bar_track != null:
		var ratio: float = clampf(float(_score) / float(maxi(1, int(_star_thresholds[2]))), 0.0, 1.0)
		var max_w: float = maxf(0.0, (_bar_track.size.x if _bar_track.size.x > 10.0 else 180.0) - 4.0)
		_bar_fill.size.x = max_w * ratio
		if _bar_fill_sb != null:
			_bar_fill_sb.bg_color = Color(0.24, 0.78, 1.0).lerp(Color(1.0, 0.80, 0.16), ratio)
	var cur_stars: int = 0
	for i in range(mini(3, _star_lbls.size())):
		var lit: bool = _score >= int(_star_thresholds[i])
		if lit:
			cur_stars += 1
		(_star_lbls[i] as Label).add_theme_color_override("font_color", Color(1.0, 0.78, 0.08) if lit else Color(0.80, 0.68, 0.74))
	if cur_stars > _stars_earned_live and not _game_ended and not _bonus_active:
		_stars_earned_live = cur_stars
		var br_st: Rect2 = _board_rect()
		var top_burst := Vector2(br_st.position.x + br_st.size.x * 0.5, maxf(18.0, br_st.position.y - 26.0))
		_vfx.add_ring(top_burst, Color(1.0, 0.82, 0.14), 160.0, 0.52)
		_vfx.spawn_confetti_burst(top_burst, 24)
		_vfx.show_callout("BINTANG %d!" % cur_stars, Color(1.0, 0.76, 0.08))
		Sfx.play("star", -3.0)
	if _kila_portrait != null and _kila_portrait.has_method("set_charge"):
		_kila_portrait.call("set_charge", _kila_charge)
	for sk_id in _skill_btns.keys():
		var sb_n: Control = _skill_btns[sk_id] as Control
		if sb_n != null and sb_n.has_method("set_state"):
			sb_n.call("set_state", int(_skill_stocks.get(sk_id, 0)), _active_skill == String(sk_id))

	if _obj_box != null:
		for ch in _obj_box.get_children():
			ch.queue_free()
		var items: Array = []
		for ci in _collect_targets.keys():
			var need: int = int(_collect_targets[ci])
			var rem: int = maxi(0, need - int(_collect_done.get(ci, 0)))
			var gtex: Texture2D = (_tex_gems[int(ci)] as Texture2D) if int(ci) < _tex_gems.size() else null
			items.append({"kind": "gem", "count": rem, "done": rem == 0, "tex": gtex, "urgent": false})
		if _ice_total > 0:
			items.append({"kind": "ice", "count": _ice_left, "done": _ice_left == 0, "tex": null, "urgent": false})
		if _blocker_total > 0:
			items.append({"kind": "blocker", "count": _blocker_left, "done": _blocker_left == 0, "tex": _tex_blocker, "urgent": false})
		if _special_target > 0:
			var s_rem: int = maxi(0, _special_target - _special_done)
			items.append({"kind": "special", "count": s_rem, "done": s_rem == 0, "tex": null, "urgent": false})
		if _lock_total > 0:
			items.append({"kind": "lock", "count": _lock_left, "done": _lock_left == 0, "tex": null, "urgent": false})
		if _slime_total > 0:
			items.append({"kind": "slime", "count": _slime_left, "done": _slime_left == 0, "tex": null, "urgent": false})
		var min_bomb: int = 999
		for rr in range(_rows):
			for cc in range(_cols):
				if _is_active(rr, cc) and int(_bombs[rr][cc]) > 0:
					min_bomb = mini(min_bomb, int(_bombs[rr][cc]))
		if min_bomb < 999:
			items.append({"kind": "bomb", "count": min_bomb, "done": false, "tex": null, "urgent": min_bomb <= 3})
		if _relic_total > 0:
			items.append({"kind": "relic", "count": _relic_left, "done": _relic_left == 0, "tex": null, "urgent": false})
		if items.is_empty():
			var s_rem2: int = maxi(0, _target_score - _score)
			items.append({"kind": "score", "count": s_rem2, "done": s_rem2 == 0, "tex": null, "urgent": false})
		var cnt_it: int = items.size()
		var is_compact: bool = cnt_it >= 5
		var tile_px: float = 82.0 if cnt_it <= 3 else (72.0 if cnt_it == 4 else (62.0 if cnt_it == 5 else (54.0 if cnt_it == 6 else 48.0)))
		_obj_box.add_theme_constant_override("separation", 4 if cnt_it >= 6 else (6 if cnt_it == 5 else 10))
		for it_v in items:
			var it: Dictionary = it_v as Dictionary
			var tile := HudMission.MissionTile.new()
			tile.setup(String(it["kind"]), int(it["count"]), bool(it["done"]), it["tex"] as Texture2D, is_compact, bool(it["urgent"]), tile_px)
			_obj_box.add_child(tile)

func _draw_board() -> void:
	if _board_canvas == null or _grid.is_empty():
		return
	var br: Rect2 = _board_rect()
	var cw: float = br.size.x / float(_cols)
	var ch: float = br.size.y / float(_rows)
	var shake: Vector2 = _vfx.get_shake_offset()
	var font: Font = ThemeDB.fallback_font

	# 1. Outer rounded glossy pearl-cream glass frame (terang & kontras tinggi untuk semua warna gem)
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c):
				continue
			var outer := Rect2(br.position.x + float(c) * cw - 6.0 + shake.x, br.position.y + float(r) * ch - 6.0 + shake.y, cw + 12.0, ch + 12.0)
			BoardUi.draw_rounded_box(_board_canvas, outer, Color(0.95, 0.88, 0.94, 0.95), Color(1.0, 1.0, 1.0, 0.96), 16, 2, Color(0.24, 0.14, 0.34, 0.22), 7)

	# 2. Inner rounded bright frosted pearl-ivory glass tiles (tidak biru agar gem biru tidak nyaru!)
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c):
				continue
			var cell_r := Rect2(br.position.x + float(c) * cw + 2.0 + shake.x, br.position.y + float(r) * ch + 2.0 + shake.y, cw - 4.0, ch - 4.0)
			var hits: int = int(_spot_hits[r][c])
			var tile_col: Color = Color(0.98, 0.96, 0.99, 0.92) if ((r + c) % 2 == 0) else Color(0.93, 0.89, 0.95, 0.92)
			var rim_col: Color = Color(0.84, 0.76, 0.90, 0.65)
			if hits == 1:
				tile_col = Color(1.0, 0.97, 0.89, 0.95)
				rim_col = Color(0.98, 0.84, 0.48, 0.75)
			elif hits >= 2:
				tile_col = Color(1.0, 0.94, 0.80, 0.96)
				rim_col = Color(1.0, 0.76, 0.28, 0.88)

			BoardUi.draw_rounded_box(_board_canvas, cell_r, tile_col, rim_col, 11, 2)
			# Kilau kaca putih lembut di sisi atas tiap sel
			_board_canvas.draw_line(cell_r.position + Vector2(8, 3), cell_r.position + Vector2(cell_r.size.x - 8, 3), Color(1.0, 1.0, 1.0, 0.72), 2.2, true)

			var ice_lv: int = int(_ice[r][c])
			if ice_lv >= 2:
				# Es Tebal 2-Lapis (Safir Gelap Kristal Ganda)
				BoardUi.draw_rounded_box(_board_canvas, cell_r, Color(0.08, 0.34, 0.86, 0.94), Color(0.04, 0.18, 0.58, 0.98), 11, 4)
				var inner_ice2 := Rect2(cell_r.position + Vector2(5, 5), cell_r.size - Vector2(10, 10))
				BoardUi.draw_rounded_box(_board_canvas, inner_ice2, Color(0.28, 0.68, 1.0, 0.72), Color(0.92, 0.98, 1.0, 0.98), 8, 3)
			elif ice_lv == 1:
				# Es 1-Lapis (Glasier Cyan Cerah)
				BoardUi.draw_rounded_box(_board_canvas, cell_r, Color(0.14, 0.74, 1.0, 0.86), Color(0.06, 0.44, 0.80, 0.98), 11, 4)
				var inner_ice := Rect2(cell_r.position + Vector2(4, 4), cell_r.size - Vector2(8, 8))
				BoardUi.draw_rounded_box(_board_canvas, inner_ice, Color(0.56, 0.92, 1.0, 0.52), Color(0.94, 0.99, 1.0, 0.95), 8, 2)
			if _relic_total > 0 and r == _bottom_active_row(c):
				ChallengeArt.draw_relic_exit(_board_canvas, cell_r, _t)

	# 3. Starbursts di belakang kristal
	_vfx.draw_bursts(_board_canvas, cw, shake, _t)

	# 4. Ultra-Plump 3D Glossy Gems + Contact Shadows + Licorice Blockers + Special Overlays
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c) or int(_grid[r][c]) == -1:
				continue
			var col_i: int = int(_grid[r][c])
			if col_i == -2:
				var bctr: Vector2 = _cell_center(r, c) + shake
				BoardUi.draw_gem_contact_shadow(_board_canvas, bctr, cw * 0.88, ch * 0.88)
				if _tex_blocker != null:
					_board_canvas.draw_texture_rect(_tex_blocker, Rect2(bctr - Vector2(cw * 0.44, ch * 0.44), Vector2(cw * 0.88, ch * 0.88)), false, Color(1, 1, 1, 1))
				continue
			if col_i == -3:
				var srect := Rect2(br.position.x + float(c) * cw + 3.0 + shake.x, br.position.y + float(r) * ch + 3.0 + shake.y, cw - 6.0, ch - 6.0)
				ChallengeArt.draw_slime_tile(_board_canvas, srect, _t, r * 11 + c)
				continue
			if col_i == -4:
				var rctr: Vector2 = (_vis_pos[r][c] as Vector2) + shake
				ChallengeArt.draw_relic_crown(_board_canvas, rctr, cw, _t)
				continue
			var sp: int = int(_specials[r][c])
			var ctr: Vector2 = (_vis_pos[r][c] as Vector2) + shake
			var sc: Vector2 = _vis_scale[r][c] as Vector2
			var is_sel: bool = (_selected == Vector2i(r, c))
			var is_hint: bool = (_hint_pair.size() == 2 and (Vector2i(r, c) == _hint_pair[0] or Vector2i(r, c) == _hint_pair[1]))
			var is_locked_cell: bool = bool(_locked[r][c])

			# Animasi napas kenyal (organic jelly breathing) + melayang lembut per-sel agar gem hidup
			if not is_locked_cell:
				var phase: float = float(r) * 0.72 + float(c) * 1.13
				var breath: float = sin(_t * 2.55 + phase)
				sc.x *= (1.0 + breath * 0.025)
				sc.y *= (1.0 - breath * 0.025)
				ctr.y -= absf(breath) * 1.5

			# Lompatan ceria acak pada satu gem
			if _hop_t > 0.0 and _hop_cell == Vector2i(r, c):
				var hp: float = 1.0 - _hop_t
				var jump_arc: float = sin(hp * PI)
				ctr.y -= jump_arc * ch * 0.20
				var sq: float = sin(hp * TAU) * 0.09
				sc.x *= (1.0 - sq)
				sc.y *= (1.0 + sq)

			if is_sel:
				var wob: float = sin(_t * 10.5) * 0.06
				sc.x *= (1.14 + wob)
				sc.y *= (1.14 - wob)
				_board_canvas.draw_circle(ctr, cw * 0.49, Color(0.32, 0.92, 1.0, 0.34))
				_board_canvas.draw_arc(ctr, cw * 0.47, 0.0, TAU, 32, Color(1.0, 0.96, 0.56, 0.96), 3.2, true)
				for si in range(4):
					var ang: float = _t * 3.4 + float(si) * (PI * 0.5)
					var sp_pt: Vector2 = ctr + Vector2(cos(ang), sin(ang)) * (cw * 0.47)
					_board_canvas.draw_circle(sp_pt, 3.6, Color(1.0, 0.98, 0.72, 0.96))
			elif is_hint:
				var other: Vector2i = (_hint_pair[1] as Vector2i) if Vector2i(r, c) == _hint_pair[0] else (_hint_pair[0] as Vector2i)
				var nudge_dir := Vector2(float(other.y - c), float(other.x - r))
				var pulse_h: float = sin(_t * 6.5)
				ctr += nudge_dir * maxf(0.0, pulse_h) * 4.8
				sc *= (1.03 + pulse_h * 0.08)
				_board_canvas.draw_arc(ctr, cw * (0.44 + 0.04 * pulse_h), 0.0, TAU, 28, Color(1.0, 0.92, 0.36, 0.55 + 0.35 * absf(pulse_h)), 2.6, true)

			var draw_w: float = cw * 0.96 * sc.x
			var draw_h: float = ch * 0.96 * sc.y
			var drect := Rect2(ctr - Vector2(draw_w * 0.5, draw_h * 0.5), Vector2(draw_w, draw_h))

			# Bayangan kontak 3D di bawah setiap gem agar pop keluar dari papan
			BoardUi.draw_gem_contact_shadow(_board_canvas, ctr, draw_w, draw_h)

			if sp == MatchEngine.SP_PULSE:
				var pr1: float = draw_w * (0.48 + 0.06 * sin(_t * 5.5))
				var pr2: float = draw_w * (0.41 + 0.05 * cos(_t * 5.5))
				_board_canvas.draw_arc(ctr, pr1, 0.0, TAU, 36, Color(0.48, 0.96, 1.0, 0.90), 3.6, true)
				_board_canvas.draw_arc(ctr, pr2, 0.0, TAU, 32, Color(1.0, 0.88, 0.38, 0.78), 2.4, true)
			elif sp == MatchEngine.SP_PRISM:
				var hue_p: float = fmod(_t * 0.55, 1.0)
				_board_canvas.draw_arc(ctr, draw_w * (0.49 + 0.04 * sin(_t * 6.0)), 0.0, TAU, 36, Color.from_hsv(hue_p, 0.72, 1.0, 0.88), 3.5, true)
				for pi in range(4):
					var pa: float = _t * 2.8 + float(pi) * (PI * 0.5)
					var pp: Vector2 = ctr + Vector2(cos(pa), sin(pa)) * (draw_w * 0.49)
					_board_canvas.draw_circle(pp, 3.8, Color.from_hsv(fmod(hue_p + float(pi) * 0.25, 1.0), 0.65, 1.0, 0.96))
			elif sp == MatchEngine.SP_COMET:
				_board_canvas.draw_arc(ctr, draw_w * (0.47 + 0.04 * sin(_t * 7.0)), 0.0, TAU, 30, Color(1.0, 0.86, 0.32, 0.72), 2.6, true)

			var tex: Texture2D = null
			if sp == MatchEngine.SP_PRISM and _tex_prism != null:
				tex = _tex_prism
			elif sp == MatchEngine.SP_COMET and _tex_comet != null:
				tex = _tex_comet
			elif col_i < _tex_gems.size():
				tex = _tex_gems[col_i] as Texture2D

			if tex != null:
				var tint := Color(1, 1, 1, 1)
				if sp == MatchEngine.SP_COMET:
					tint = (EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color).lightened(0.28)
				_board_canvas.draw_texture_rect(tex, drect, false, tint)
				if _shimmer_t > 0.0 and _shimmer_cell == Vector2i(r, c):
					var sh_a: float = sin(_shimmer_t * PI) * 0.72
					var sh_off: float = (0.5 - _shimmer_t) * draw_w * 0.65
					_board_canvas.draw_line(ctr + Vector2(sh_off - 10.0, -draw_h * 0.26), ctr + Vector2(sh_off + 10.0, draw_h * 0.26), Color(1.0, 1.0, 1.0, sh_a), 5.0, true)

			if sp == MatchEngine.SP_NOVA:
				for off in [-0.20, 0.0, 0.20]:
					var yy: float = ctr.y + draw_h * off
					_board_canvas.draw_line(Vector2(ctr.x - draw_w * 0.35, yy), Vector2(ctr.x + draw_w * 0.35, yy), Color(0.32, 0.94, 1.0, 0.55), 7.0, true)
					_board_canvas.draw_line(Vector2(ctr.x - draw_w * 0.33, yy), Vector2(ctr.x + draw_w * 0.33, yy), Color(1.0, 1.0, 1.0, 0.96), 3.5, true)

			if int(_ice[r][c]) > 0:
				# Lapisan kaca es kristal + sudut beku DI ATAS gem agar es langsung terlihat jelas!
				var irect := Rect2(br.position.x + float(c) * cw + 2.0 + shake.x, br.position.y + float(r) * ch + 2.0 + shake.y, cw - 4.0, ch - 4.0)
				BoardUi.draw_rounded_box(_board_canvas, irect, Color(0.42, 0.88, 1.0, 0.22), Color(0.86, 0.98, 1.0, 0.96), 11, 3)
				var cs: float = minf(irect.size.x, irect.size.y) * 0.24
				var frost_col := Color(0.86, 0.98, 1.0, 0.88)
				# 4 sudut kristal es memeluk tepi sel
				_board_canvas.draw_colored_polygon(PackedVector2Array([irect.position + Vector2(3, 3), irect.position + Vector2(3 + cs, 3), irect.position + Vector2(3, 3 + cs)]), frost_col)
				_board_canvas.draw_colored_polygon(PackedVector2Array([Vector2(irect.end.x - 3, irect.position.y + 3), Vector2(irect.end.x - 3 - cs, irect.position.y + 3), Vector2(irect.end.x - 3, irect.position.y + 3 + cs)]), frost_col)
				_board_canvas.draw_colored_polygon(PackedVector2Array([Vector2(irect.position.x + 3, irect.end.y - 3), Vector2(irect.position.x + 3 + cs, irect.end.y - 3), Vector2(irect.position.x + 3, irect.end.y - 3 - cs)]), frost_col)
				_board_canvas.draw_colored_polygon(PackedVector2Array([irect.end - Vector2(3, 3), irect.end - Vector2(3 + cs, 3), irect.end - Vector2(3, 3 + cs)]), frost_col)
				# Kilau garis es diagonal & kilap bintang salju berkedip
				_board_canvas.draw_line(irect.position + Vector2(8, 14), irect.position + Vector2(20, 6), Color(1.0, 1.0, 1.0, 0.92), 3.0, true)
				_board_canvas.draw_line(irect.end - Vector2(20, 7), irect.end - Vector2(7, 18), Color(1.0, 1.0, 1.0, 0.78), 2.4, true)
				var glint: float = 0.50 + 0.50 * absf(sin(_t * 3.4 + float(r * 5 + c)))
				var gp := irect.position + Vector2(irect.size.x - 11.0, 11.0)
				_board_canvas.draw_line(gp + Vector2(-4.5, 0), gp + Vector2(4.5, 0), Color(1.0, 1.0, 1.0, glint), 2.0, true)
				_board_canvas.draw_line(gp + Vector2(0, -4.5), gp + Vector2(0, 4.5), Color(1.0, 1.0, 1.0, glint), 2.0, true)

			if bool(_locked[r][c]):
				var lrect := Rect2(br.position.x + float(c) * cw + 3.0 + shake.x, br.position.y + float(r) * ch + 3.0 + shake.y, cw - 6.0, ch - 6.0)
				ChallengeArt.draw_crystal_lock(_board_canvas, lrect, _t)

			if bool(_chameleon[r][c]) and col_i >= 0:
				ChallengeArt.draw_chameleon_overlay(_board_canvas, ctr, cw, (col_i + 1) % _num_colors, _t)

			if int(_bombs[r][c]) > 0:
				ChallengeArt.draw_bomb_badge(_board_canvas, ctr, cw, int(_bombs[r][c]), _t)

	if _active_skill != "":
		var pulse_a: float = 0.55 + 0.40 * absf(sin(_t * 6.5))
		var sk_col: Color = Color(0.98, 0.24, 0.56, pulse_a) if _active_skill == "hammer" else (Color(0.14, 0.84, 1.0, pulse_a) if _active_skill == "nova" else Color(1.0, 0.48, 0.14, pulse_a))
		var aim_rect := Rect2(br.position - Vector2(6.0, 6.0) + shake, br.size + Vector2(12.0, 12.0))
		BoardUi.draw_rounded_box(_board_canvas, aim_rect, Color(0, 0, 0, 0), sk_col, 16, 4)

	# 5. Lasers, Flying Comets, Particles, Popups & Callouts
	_vfx.draw_foreground(_board_canvas, br, _tex_comet, shake)
