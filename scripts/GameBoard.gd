extends Control
# GameBoard.gd — Gameplay Sugar Gem Rush (Esports 9:16) dengan Tap Cluster, Cascade/Tumble,
# Multiplier Spots (x2..x128), Special Gems (Line/Bomb/Rainbow), Ice Tiles, & Boosters.

signal back_to_lobby
signal replay_level(level_id: int)
signal next_level(level_id: int)

const SP_NONE: int = 0
const SP_LINE: int = 1
const SP_BOMB: int = 2
const SP_RAINBOW: int = 3

var _lv: Dictionary = {}
var _rows: int = 7
var _cols: int = 7
var _num_colors: int = 4
var _moves_left: int = 18
var _score: int = 0
var _target_score: int = 1400
var _star_thresholds: Array = [1400, 2400, 3800]
var _collect_targets: Dictionary = {} # int(color) -> int(target)
var _collect_done: Dictionary = {}    # int(color) -> int(done)
var _ice_total: int = 0
var _ice_left: int = 0

var _grid: Array = []       # [r][c] = int color (-1 empty)
var _specials: Array = []   # [r][c] = SP_*
var _spot_hits: Array = []  # [r][c] = 0..8 (0=none, 1=mark, 2=x2, 3=x4 .. 8=x128)
var _ice: Array = []        # [r][c] = bool
var _y_off: Array = []      # [r][c] = float visual fall offset (px)
var _scales: Array = []     # [r][c] = float visual scale

var _busy: bool = false
var _game_ended: bool = false
var _hammer_mode: bool = false
var _hammer_stock: int = 2
var _shuffle_stock: int = 2
var _prism_stock: int = 1

var _t: float = 0.0
var _shake_amp: float = 0.0
var _particles: Array = []
var _popups: Array = []
var _rings: Array = []
var _callout_text: String = ""
var _callout_col: Color = EsportsTheme.GOLD
var _callout_timer: float = 0.0

var _board_canvas: Control = null
var _moves_lbl: Label = null
var _score_lbl: Label = null
var _bar_track: Panel = null
var _bar_fill: ColorRect = null
var _obj_box: HBoxContainer = null
var _hammer_btn: Button = null
var _shuffle_btn: Button = null
var _prism_btn: Button = null
var _stage_lbl: Label = null
var _modal_layer: Control = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func start_level(lv_def: Dictionary) -> void:
	_lv = lv_def.duplicate(true)
	_rows = clampi(int(_lv.get("rows", 7)), 6, 9)
	_cols = clampi(int(_lv.get("cols", 7)), 6, 9)
	_num_colors = clampi(int(_lv.get("colors", 4)), 4, 6)
	_moves_left = maxi(5, int(_lv.get("moves", 18)))
	_target_score = maxi(500, int(_lv.get("target_score", 1400)))
	var st_arr: Variant = _lv.get("stars", [_target_score, int(_target_score * 1.6), int(_target_score * 2.4)])
	_star_thresholds = (st_arr as Array) if (st_arr is Array and (st_arr as Array).size() >= 3) else [_target_score, int(_target_score * 1.6), int(_target_score * 2.4)]
	_score = 0
	_busy = false
	_game_ended = false
	_hammer_mode = false
	_hammer_stock = 2
	_shuffle_stock = 2
	_prism_stock = 1
	_particles.clear()
	_popups.clear()
	_rings.clear()

	_collect_targets.clear()
	_collect_done.clear()
	var col_raw: Variant = _lv.get("collect", {})
	if col_raw is Dictionary:
		for k in (col_raw as Dictionary).keys():
			var ci: int = clampi(int(k), 0, _num_colors - 1)
			_collect_targets[ci] = maxi(1, int((col_raw as Dictionary)[k]))
			_collect_done[ci] = 0

	_ice_total = maxi(0, int(_lv.get("ice_count", 0)))
	_ice_left = 0
	_init_board()
	_update_hud()
	if _stage_lbl != null:
		_stage_lbl.text = "STAGE %02d  ·  %s" % [int(_lv.get("id", 1)), String(_lv.get("name", "ARENA"))]

func _init_board() -> void:
	_grid.clear()
	_specials.clear()
	_spot_hits.clear()
	_ice.clear()
	_y_off.clear()
	_scales.clear()
	for r in range(_rows):
		var gr: Array = []
		var sr: Array = []
		var hr: Array = []
		var ir: Array = []
		var yr: Array = []
		var sc: Array = []
		for c in range(_cols):
			gr.append(randi() % _num_colors)
			sr.append(SP_NONE)
			hr.append(0)
			ir.append(false)
			yr.append(-float((_rows - r) * 34))
			sc.append(1.0)
		_grid.append(gr)
		_specials.append(sr)
		_spot_hits.append(hr)
		_ice.append(ir)
		_y_off.append(yr)
		_scales.append(sc)

	# Tempatkan blok es di area tengah-bawah secara acak
	if _ice_total > 0:
		var coords: Array = []
		for r in range(1, _rows):
			for c in range(_cols):
				coords.append(Vector2i(r, c))
		coords.shuffle()
		var cnt: int = mini(_ice_total, coords.size())
		for i in range(cnt):
			var p: Vector2i = coords[i] as Vector2i
			_ice[p.x][p.y] = true
		_ice_left = cnt

	_ensure_playable_board(false)

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# 1. Top Nav Bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)

	var back_b := EsportsTheme.make_button("◀ LOBI", EsportsTheme.PANEL_BG, 14, Vector2(96, 44))
	back_b.pressed.connect(func():
		Sfx.play("click")
		back_to_lobby.emit()
	)
	top.add_child(back_b)

	_stage_lbl = EsportsTheme.make_label("STAGE 01 · NEON SPARK", 18, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_stage_lbl)

	var retry_b := EsportsTheme.make_button("↻", EsportsTheme.PANEL_BG, 18, Vector2(54, 44))
	retry_b.pressed.connect(func():
		Sfx.play("click")
		replay_level.emit(int(_lv.get("id", 1)))
	)
	top.add_child(retry_b)

	# 2. Telemetry HUD (Moves + Score Bar + Objectives)
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_BG, EsportsTheme.CYAN, 20, 2, 16.0, 12.0))
	root.add_child(hud_panel)

	var hud_vb := VBoxContainer.new()
	hud_vb.add_theme_constant_override("separation", 10)
	hud_panel.add_child(hud_vb)

	var hud_top := HBoxContainer.new()
	hud_top.add_theme_constant_override("separation", 14)
	hud_vb.add_child(hud_top)

	# Moves Badge
	var mv_box := PanelContainer.new()
	mv_box.custom_minimum_size = Vector2(118, 72)
	mv_box.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, EsportsTheme.MAGENTA, 16, 2, 10.0, 6.0))
	hud_top.add_child(mv_box)
	var mv_vb := VBoxContainer.new()
	mv_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mv_vb.add_theme_constant_override("separation", 0)
	mv_box.add_child(mv_vb)
	mv_vb.add_child(EsportsTheme.make_label("MOVES", 12, EsportsTheme.MAGENTA, HORIZONTAL_ALIGNMENT_CENTER))
	_moves_lbl = EsportsTheme.make_label("18", 32, EsportsTheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
	mv_vb.add_child(_moves_lbl)

	# Score & Star Progress Bar
	var sc_vb := VBoxContainer.new()
	sc_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_vb.add_theme_constant_override("separation", 6)
	hud_top.add_child(sc_vb)

	var sc_row := HBoxContainer.new()
	sc_vb.add_child(sc_row)
	var sc_tag := EsportsTheme.make_label("SCORE", 13, EsportsTheme.CYAN)
	sc_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_row.add_child(sc_tag)
	_score_lbl = EsportsTheme.make_label("0 / 1400", 17, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	sc_row.add_child(_score_lbl)

	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(0, 14)
	_bar_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_track.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, Color(0.14, 0.90, 1.0, 0.55), 7, 2, 0.0, 0.0))
	sc_vb.add_child(_bar_track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = EsportsTheme.CYAN
	_bar_fill.position = Vector2(3, 3)
	_bar_fill.size = Vector2(0, 8)
	_bar_track.add_child(_bar_fill)

	# Objective Row
	_obj_box = HBoxContainer.new()
	_obj_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_obj_box.add_theme_constant_override("separation", 12)
	hud_vb.add_child(_obj_box)

	# 3. Board Canvas Area
	var board_wrap := PanelContainer.new()
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_wrap.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, Color(0.14, 0.90, 1.0, 0.65), 22, 2, 10.0, 10.0))
	root.add_child(board_wrap)

	_board_canvas = Control.new()
	_board_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_canvas.connect("draw", Callable(self, "_draw_board"))
	_board_canvas.connect("gui_input", Callable(self, "_on_board_input"))
	board_wrap.add_child(_board_canvas)

	# 4. Bottom Booster Dock
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_BG, EsportsTheme.VIOLET, 18, 2, 12.0, 10.0))
	root.add_child(dock)

	var dhb := HBoxContainer.new()
	dhb.alignment = BoxContainer.ALIGNMENT_CENTER
	dhb.add_theme_constant_override("separation", 12)
	dock.add_child(dhb)

	_hammer_btn = EsportsTheme.make_button("HAMMER (2)", EsportsTheme.MAGENTA, 15, Vector2(180, 52))
	_hammer_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hammer_btn.pressed.connect(func(): _on_booster_hammer())
	dhb.add_child(_hammer_btn)

	_shuffle_btn = EsportsTheme.make_button("SHUFFLE (2)", EsportsTheme.CYAN, 15, Vector2(180, 52))
	_shuffle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shuffle_btn.pressed.connect(func(): _on_booster_shuffle())
	dhb.add_child(_shuffle_btn)

	_prism_btn = EsportsTheme.make_button("PRISM (1)", EsportsTheme.GOLD, 15, Vector2(180, 52))
	_prism_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prism_btn.pressed.connect(func(): _on_booster_prism())
	dhb.add_child(_prism_btn)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.z_index = 40
	add_child(_modal_layer)

func _process(delta: float) -> void:
	_t += delta
	if _shake_amp > 0.05:
		_shake_amp = maxf(0.0, _shake_amp - delta * 26.0)
	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)

	# Smooth fall & scale bounce
	for r in range(_rows):
		for c in range(_cols):
			if absf(float(_y_off[r][c])) > 0.4:
				_y_off[r][c] = lerpf(float(_y_off[r][c]), 0.0, minf(1.0, delta * 15.0))
			else:
				_y_off[r][c] = 0.0
			var sc: float = float(_scales[r][c])
			if absf(sc - 1.0) > 0.005:
				_scales[r][c] = lerpf(sc, 1.0, minf(1.0, delta * 14.0))
			else:
				_scales[r][c] = 1.0

	# Update VFX particles
	var keep_p: Array = []
	for p_v in _particles:
		var p: Dictionary = p_v as Dictionary
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) > 0.0:
			var vel: Vector2 = p["vel"] as Vector2
			vel.y += 520.0 * delta
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
			keep_p.append(p)
	_particles = keep_p

	var keep_r: Array = []
	for r_v in _rings:
		var rg: Dictionary = r_v as Dictionary
		rg["life"] = float(rg["life"]) - delta
		if float(rg["life"]) > 0.0:
			rg["rad"] = float(rg["rad"]) + 280.0 * delta
			keep_r.append(rg)
	_rings = keep_r

	var keep_pop: Array = []
	for pop_v in _popups:
		var po: Dictionary = pop_v as Dictionary
		po["life"] = float(po["life"]) - delta
		if float(po["life"]) > 0.0:
			po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -56.0 * delta)
			keep_pop.append(po)
	_popups = keep_pop

	if _board_canvas != null:
		_board_canvas.queue_redraw()

func _board_rect() -> Rect2:
	if _board_canvas == null:
		return Rect2(0, 0, 640, 640)
	var sz: Vector2 = _board_canvas.size
	var side: float = minf(sz.x, sz.y) - 8.0
	var cell: float = floorf(side / float(maxi(_rows, _cols)))
	var bw: float = cell * float(_cols)
	var bh: float = cell * float(_rows)
	var ox: float = (sz.x - bw) * 0.5
	var oy: float = (sz.y - bh) * 0.5
	return Rect2(ox, oy, bw, bh)

func _cell_center(r: int, c: int) -> Vector2:
	var br: Rect2 = _board_rect()
	var cw: float = br.size.x / float(_cols)
	var ch: float = br.size.y / float(_rows)
	return Vector2(br.position.x + (float(c) + 0.5) * cw, br.position.y + (float(r) + 0.5) * ch)

func _on_board_input(event: InputEvent) -> void:
	if _busy or _game_ended:
		return
	var pressed: bool = false
	var pos: Vector2 = Vector2.ZERO
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			pressed = true
			pos = mb.position
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			pressed = true
			pos = st.position
	if not pressed:
		return
	var br: Rect2 = _board_rect()
	if not br.has_point(pos):
		return
	var c: int = clampi(int((pos.x - br.position.x) / (br.size.x / float(_cols))), 0, _cols - 1)
	var r: int = clampi(int((pos.y - br.position.y) / (br.size.y / float(_rows))), 0, _rows - 1)
	if int(_grid[r][c]) < 0:
		return
	_handle_cell_tap(r, c)

func _handle_cell_tap(r: int, c: int) -> void:
	if _hammer_mode:
		_hammer_mode = false
		_hammer_stock = maxi(0, _hammer_stock - 1)
		_update_hud()
		_execute_burst([Vector2i(r, c)], false, 0, Vector2i(-1, -1), SP_NONE)
		return

	var sp: int = int(_specials[r][c])
	if sp != SP_NONE:
		_moves_left = maxi(0, _moves_left - 1)
		_update_hud()
		_execute_burst([Vector2i(r, c)], true, 0, Vector2i(-1, -1), SP_NONE)
		return

	var cluster: Array = _find_cluster(r, c)
	if cluster.size() < 3:
		Sfx.play("error", -5.0)
		_scales[r][c] = 0.78
		return

	_moves_left = maxi(0, _moves_left - 1)
	_update_hud()
	var spawn_sp: int = SP_NONE
	if cluster.size() >= 9:
		spawn_sp = SP_RAINBOW
	elif cluster.size() >= 7:
		spawn_sp = SP_BOMB
	elif cluster.size() >= 5:
		spawn_sp = SP_LINE
	_execute_burst(cluster, true, 0, Vector2i(r, c), spawn_sp)

func _find_cluster(sr: int, sc: int) -> Array:
	var target_col: int = int(_grid[sr][sc])
	if target_col < 0:
		return []
	var visited: Dictionary = {}
	var queue: Array = [Vector2i(sr, sc)]
	var out: Array = []
	visited[Vector2i(sr, sc)] = true
	var dirs: Array = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front() as Vector2i
		out.append(cur)
		for d_v in dirs:
			var d: Vector2i = d_v as Vector2i
			var nr: int = cur.x + d.x
			var nc: int = cur.y + d.y
			if nr < 0 or nr >= _rows or nc < 0 or nc >= _cols:
				continue
			var np := Vector2i(nr, nc)
			if visited.has(np):
				continue
			if int(_grid[nr][nc]) == target_col and int(_specials[nr][nc]) == SP_NONE:
				visited[np] = true
				queue.append(np)
	return out

func _execute_burst(initial_cells: Array, trigger_cascade: bool, combo_idx: int, spawn_pos: Vector2i, spawn_sp: int) -> void:
	_busy = true
	# Expand chain reactions from any special gems inside initial_cells
	var to_clear: Dictionary = {}
	var queue: Array = []
	for p_v in initial_cells:
		var p: Vector2i = p_v as Vector2i
		if not to_clear.has(p):
			to_clear[p] = true
			queue.append(p)

	var triggered_special: int = SP_NONE
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front() as Vector2i
		var sp: int = int(_specials[cur.x][cur.y])
		if sp == SP_NONE:
			continue
		triggered_special = maxi(triggered_special, sp)
		_specials[cur.x][cur.y] = SP_NONE
		if sp == SP_LINE:
			for cc in range(_cols):
				var np := Vector2i(cur.x, cc)
				if not to_clear.has(np):
					to_clear[np] = true
					queue.append(np)
			for rr in range(_rows):
				var np2 := Vector2i(rr, cur.y)
				if not to_clear.has(np2):
					to_clear[np2] = true
					queue.append(np2)
		elif sp == SP_BOMB:
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					var nr: int = cur.x + dr
					var nc: int = cur.y + dc
					if nr >= 0 and nr < _rows and nc >= 0 and nc < _cols:
						var np3 := Vector2i(nr, nc)
						if not to_clear.has(np3):
							to_clear[np3] = true
							queue.append(np3)
		elif sp == SP_RAINBOW:
			var best_col: int = _most_common_color()
			for rr in range(_rows):
				for cc in range(_cols):
					if int(_grid[rr][cc]) == best_col:
						var np4 := Vector2i(rr, cc)
						if not to_clear.has(np4):
							to_clear[np4] = true
							queue.append(np4)

	# Hitung total Multiplier Spot Sugar Rush dari semua sel yang meledak!
	var total_mult: int = 0
	var cleared_list: Array = to_clear.keys()
	var center_sum: Vector2 = Vector2.ZERO
	var base_color_id: int = 0
	for p_v in cleared_list:
		var p: Vector2i = p_v as Vector2i
		var col_i: int = int(_grid[p.x][p.y])
		if col_i >= 0:
			base_color_id = col_i
			if _collect_targets.has(col_i):
				_collect_done[col_i] = int(_collect_done.get(col_i, 0)) + 1
		var hits: int = int(_spot_hits[p.x][p.y])
		if hits >= 2:
			total_mult += int(pow(2.0, float(mini(hits - 1, 7))))
		_spot_hits[p.x][p.y] = mini(hits + 1, 8)
		var cp: Vector2 = _cell_center(p.x, p.y)
		center_sum += cp
		var gcol: Color = (EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color) if col_i >= 0 else EsportsTheme.GOLD
		_spawn_gem_particles(cp, gcol, 7 if cleared_list.size() < 8 else 4)
		_grid[p.x][p.y] = -1

	# Pecahkan Es di sel yang meledak atau bertetangga langsung
	var dirs: Array = [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for p_v in cleared_list:
		var p: Vector2i = p_v as Vector2i
		for d_v in dirs:
			var d: Vector2i = d_v as Vector2i
			var nr: int = p.x + d.x
			var nc: int = p.y + d.y
			if nr >= 0 and nr < _rows and nc >= 0 and nc < _cols and bool(_ice[nr][nc]):
				_ice[nr][nc] = false
				_ice_left = maxi(0, _ice_left - 1)
				_spawn_gem_particles(_cell_center(nr, nc), Color(0.68, 0.96, 1.0), 8)

	# Spawn special gem jika cluster besar
	if spawn_sp != SP_NONE and spawn_pos.x >= 0 and spawn_pos.y >= 0:
		_grid[spawn_pos.x][spawn_pos.y] = base_color_id
		_specials[spawn_pos.x][spawn_pos.y] = spawn_sp
		_scales[spawn_pos.x][spawn_pos.y] = 1.45

	var effective_mult: int = maxi(1, total_mult)
	var gained: int = cleared_list.size() * 35 * effective_mult * (combo_idx + 1)
	_score += gained

	var avg_pos: Vector2 = center_sum / float(maxi(1, cleared_list.size()))
	var pop_txt: String = "+%d" % gained if effective_mult <= 1 else "+%d  x%d!" % [gained, effective_mult]
	_popups.append({"pos": avg_pos, "text": pop_txt, "col": EsportsTheme.GOLD if effective_mult >= 2 else EsportsTheme.TEXT_MAIN, "life": 0.85, "max_life": 0.85})
	_rings.append({"pos": avg_pos, "rad": 16.0, "col": EsportsTheme.GOLD if effective_mult >= 2 else EsportsTheme.CYAN, "life": 0.36, "max_life": 0.36})

	if triggered_special == SP_RAINBOW:
		Sfx.play("rainbow")
		_shake_amp = 10.0
		_show_callout("PRISM NOVA!", EsportsTheme.GOLD)
	elif triggered_special == SP_BOMB:
		Sfx.play("bomb")
		_shake_amp = 9.0
		_show_callout("CRYSTAL BOMB!", EsportsTheme.MAGENTA)
	elif triggered_special == SP_LINE:
		Sfx.play("laser")
		_shake_amp = 6.0
		_show_callout("LINE BLAST!", EsportsTheme.CYAN)
	else:
		Sfx.play_combo_pop(combo_idx)
		if effective_mult >= 8 or cleared_list.size() >= 8:
			_shake_amp = 7.0
			_show_callout("MEGA RUSH x%d!" % effective_mult if effective_mult >= 2 else "SUPER BLAST!", EsportsTheme.GOLD)
		elif effective_mult >= 2 or combo_idx >= 1:
			_show_callout("COMBO x%d!" % maxi(effective_mult, combo_idx + 1), EsportsTheme.CYAN)

	_update_hud()
	await get_tree().create_timer(0.14).timeout
	if not is_inside_tree():
		return

	_apply_gravity_and_refill()
	await get_tree().create_timer(0.22).timeout
	if not is_inside_tree():
		return

	# Cek auto-cascade jika ada cluster besar (>=5) yang terbentuk otomatis setelah jatuh!
	if trigger_cascade:
		var auto_cl: Array = _find_best_auto_cascade()
		if auto_cl.size() >= 5 and combo_idx < 4:
			await _execute_burst(auto_cl, true, combo_idx + 1, Vector2i(-1, -1), SP_NONE)
			return

	_ensure_playable_board(true)
	_busy = false
	_check_end_state()

func _apply_gravity_and_refill() -> void:
	var br: Rect2 = _board_rect()
	var ch: float = br.size.y / float(_rows)
	for c in range(_cols):
		var write_r: int = _rows - 1
		for r in range(_rows - 1, -1, -1):
			if int(_grid[r][c]) >= 0:
				if write_r != r:
					_grid[write_r][c] = _grid[r][c]
					_specials[write_r][c] = _specials[r][c]
					_y_off[write_r][c] = -float(write_r - r) * ch
					_grid[r][c] = -1
					_specials[r][c] = SP_NONE
				write_r -= 1
		var drop_idx: int = 1
		while write_r >= 0:
			_grid[write_r][c] = randi() % _num_colors
			_specials[write_r][c] = SP_NONE
			_y_off[write_r][c] = -float(drop_idx) * ch - 24.0
			_scales[write_r][c] = 0.82
			drop_idx += 1
			write_r -= 1

func _find_best_auto_cascade() -> Array:
	var visited: Dictionary = {}
	var best: Array = []
	for r in range(_rows):
		for c in range(_cols):
			var p := Vector2i(r, c)
			if visited.has(p) or int(_grid[r][c]) < 0 or int(_specials[r][c]) != SP_NONE:
				continue
			var cl: Array = _find_cluster(r, c)
			for q in cl:
				visited[q] = true
			if cl.size() > best.size():
				best = cl
	return best

func _has_valid_move() -> bool:
	for r in range(_rows):
		for c in range(_cols):
			if int(_specials[r][c]) != SP_NONE:
				return true
			if _find_cluster(r, c).size() >= 3:
				return true
	return false

func _ensure_playable_board(show_banner: bool) -> void:
	var tries: int = 0
	while not _has_valid_move() and tries < 12:
		tries += 1
		for r in range(_rows):
			for c in range(_cols):
				if int(_specials[r][c]) == SP_NONE:
					_grid[r][c] = randi() % _num_colors
					_scales[r][c] = 0.72
	if tries > 0 and show_banner:
		_show_callout("AUTO SHUFFLE!", EsportsTheme.CYAN)

func _most_common_color() -> int:
	var counts: Dictionary = {}
	var best_c: int = 0
	var best_n: int = -1
	for r in range(_rows):
		for c in range(_cols):
			var col: int = int(_grid[r][c])
			if col >= 0:
				var n: int = int(counts.get(col, 0)) + 1
				counts[col] = n
				if n > best_n:
					best_n = n
					best_c = col
	return best_c

func _objectives_met() -> bool:
	if _score < _target_score:
		return false
	if _ice_left > 0:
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
		var bonus: int = _moves_left * 150
		_score += bonus
		_moves_left = 0
		_update_hud()
		var stars: int = 1
		if _score >= int(_star_thresholds[2]):
			stars = 3
		elif _score >= int(_star_thresholds[1]):
			stars = 2
		var reward_coins: int = SaveData.record_level_clear(int(_lv.get("id", 1)), _score, stars, LevelCatalog.get_level_count())
		Sfx.play("victory", -1.5)
		_spawn_victory_fireworks()
		_show_end_modal(true, stars, bonus, reward_coins)
	elif _moves_left <= 0:
		_game_ended = true
		Sfx.play("lose", -2.0)
		_show_end_modal(false, 0, 0, 0)

func _spawn_victory_fireworks() -> void:
	var br: Rect2 = _board_rect()
	for i in range(5):
		var fx: float = br.position.x + randf_range(0.15, 0.85) * br.size.x
		var fy: float = br.position.y + randf_range(0.15, 0.75) * br.size.y
		var col: Color = EsportsTheme.GEM_COLORS[i % EsportsTheme.GEM_COLORS.size()] as Color
		_spawn_gem_particles(Vector2(fx, fy), col, 18)
		_rings.append({"pos": Vector2(fx, fy), "rad": 18.0, "col": EsportsTheme.GOLD, "life": 0.55, "max_life": 0.55})

func _show_end_modal(won: bool, stars: int, move_bonus: int, reward_coins: int) -> void:
	if _modal_layer == null:
		return
	for ch in _modal_layer.get_children():
		ch.queue_free()
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.025, 0.07, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_BG, EsportsTheme.GOLD if won else EsportsTheme.MAGENTA, 24, 3, 28.0, 26.0))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	vb.add_child(EsportsTheme.make_label("STAGE %02d  ·  %s" % [int(_lv.get("id", 1)), String(_lv.get("name", ""))], 14, EsportsTheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("VICTORY! STAGE CLEAR!" if won else "OUT OF MOVES", 32, EsportsTheme.GOLD if won else EsportsTheme.MAGENTA, HORIZONTAL_ALIGNMENT_CENTER))

	if won:
		var st_s: String = ""
		for s in range(3):
			st_s += "★ " if s < stars else "☆ "
		vb.add_child(EsportsTheme.make_label(st_s.strip_edges(), 44, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(EsportsTheme.make_label("FINAL SCORE: %d  (Bonus Moves +%d)" % [_score, move_bonus], 17, EsportsTheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(EsportsTheme.make_label("REWARD: +%d ◈ COINS" % reward_coins, 16, EsportsTheme.EMERALD, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		vb.add_child(EsportsTheme.make_label("SCORE: %d / %d" % [_score, _target_score], 18, EsportsTheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(EsportsTheme.make_label("Gunakan Multiplier Spot & Special Gem untuk combo besar!", 14, EsportsTheme.TEXT_SUB, HORIZONTAL_ALIGNMENT_CENTER))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var cur_id: int = int(_lv.get("id", 1))
	if won and cur_id < LevelCatalog.get_level_count():
		var next_b := EsportsTheme.make_button("NEXT STAGE ▶", EsportsTheme.EMERALD, 18, Vector2(210, 56))
		next_b.pressed.connect(func():
			Sfx.play("click")
			next_level.emit(cur_id + 1)
		)
		btn_row.add_child(next_b)

	var rep_b := EsportsTheme.make_button("REPLAY ↻" if won else "TRY AGAIN ↻", EsportsTheme.CYAN, 18, Vector2(160, 56))
	rep_b.pressed.connect(func():
		Sfx.play("click")
		replay_level.emit(cur_id)
	)
	btn_row.add_child(rep_b)

	var lob_b := EsportsTheme.make_button("LOBI", EsportsTheme.PANEL_DEEP, 16, Vector2(110, 56))
	lob_b.pressed.connect(func():
		Sfx.play("click")
		back_to_lobby.emit()
	)
	btn_row.add_child(lob_b)

func _on_booster_hammer() -> void:
	if _busy or _game_ended or _hammer_stock <= 0:
		Sfx.play("error", -5.0)
		return
	Sfx.play("click")
	_hammer_mode = not _hammer_mode
	_show_callout("TAP 1 BERLIAN!" if _hammer_mode else "HAMMER BATAL", EsportsTheme.MAGENTA)
	_update_hud()

func _on_booster_shuffle() -> void:
	if _busy or _game_ended or _shuffle_stock <= 0:
		Sfx.play("error", -5.0)
		return
	Sfx.play("click")
	_shuffle_stock -= 1
	for r in range(_rows):
		for c in range(_cols):
			if int(_specials[r][c]) == SP_NONE:
				_grid[r][c] = randi() % _num_colors
				_scales[r][c] = 0.72
	_ensure_playable_board(false)
	_show_callout("BOARD SHUFFLED!", EsportsTheme.CYAN)
	_update_hud()

func _on_booster_prism() -> void:
	if _busy or _game_ended or _prism_stock <= 0:
		Sfx.play("error", -5.0)
		return
	_prism_stock -= 1
	_update_hud()
	var best_col: int = _most_common_color()
	var targets: Array = []
	for r in range(_rows):
		for c in range(_cols):
			if int(_grid[r][c]) == best_col:
				targets.append(Vector2i(r, c))
	if not targets.is_empty():
		Sfx.play("rainbow")
		_execute_burst(targets, true, 0, Vector2i(-1, -1), SP_NONE)

func _show_callout(txt: String, col: Color) -> void:
	_callout_text = txt
	_callout_col = col
	_callout_timer = 1.05

func _spawn_gem_particles(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(90.0, 290.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -70.0),
			"col": col.lightened(randf_range(0.0, 0.35)),
			"sz": randf_range(3.5, 7.5),
			"life": randf_range(0.32, 0.62),
			"max_life": 0.62,
		})

func _update_hud() -> void:
	if _moves_lbl != null:
		_moves_lbl.text = str(_moves_left)
		_moves_lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.42) if _moves_left <= 5 else EsportsTheme.TEXT_MAIN)
	if _score_lbl != null:
		_score_lbl.text = "%d / %d" % [_score, _target_score]
	if _bar_fill != null and _bar_track != null:
		var ratio: float = clampf(float(_score) / float(maxi(1, int(_star_thresholds[2]))), 0.0, 1.0)
		var max_w: float = maxf(0.0, (_bar_track.size.x if _bar_track.size.x > 10.0 else 360.0) - 6.0)
		_bar_fill.size.x = max_w * ratio
		_bar_fill.color = EsportsTheme.CYAN.lerp(EsportsTheme.GOLD, ratio)
	if _hammer_btn != null:
		_hammer_btn.text = "HAMMER ON" if _hammer_mode else "HAMMER (%d)" % _hammer_stock
		_hammer_btn.disabled = _hammer_stock <= 0
	if _shuffle_btn != null:
		_shuffle_btn.text = "SHUFFLE (%d)" % _shuffle_stock
		_shuffle_btn.disabled = _shuffle_stock <= 0
	if _prism_btn != null:
		_prism_btn.text = "PRISM (%d)" % _prism_stock
		_prism_btn.disabled = _prism_stock <= 0

	if _obj_box != null:
		for ch in _obj_box.get_children():
			ch.queue_free()
		for ci in _collect_targets.keys():
			var need: int = int(_collect_targets[ci])
			var got: int = mini(need, int(_collect_done.get(ci, 0)))
			var done: bool = got >= need
			var gcol: Color = EsportsTheme.GEM_COLORS[clampi(int(ci), 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
			var gname: String = String(EsportsTheme.GEM_NAMES[clampi(int(ci), 0, EsportsTheme.GEM_NAMES.size() - 1)])
			var pill := PanelContainer.new()
			pill.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, EsportsTheme.EMERALD if done else gcol, 10, 2, 10.0, 4.0))
			_obj_box.add_child(pill)
			pill.add_child(EsportsTheme.make_label("◆ %s %d/%d" % [gname, got, need], 13, EsportsTheme.EMERALD if done else gcol, HORIZONTAL_ALIGNMENT_CENTER))
		if _ice_total > 0:
			var id_done: bool = _ice_left <= 0
			var ipill := PanelContainer.new()
			ipill.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, EsportsTheme.EMERALD if id_done else Color(0.55, 0.92, 1.0), 10, 2, 10.0, 4.0))
			_obj_box.add_child(ipill)
			ipill.add_child(EsportsTheme.make_label("❄ ES %d/%d" % [_ice_total - _ice_left, _ice_total], 13, EsportsTheme.EMERALD if id_done else Color(0.68, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER))

func _draw_board() -> void:
	if _board_canvas == null or _grid.is_empty():
		return
	var br: Rect2 = _board_rect()
	var cw: float = br.size.x / float(_cols)
	var ch: float = br.size.y / float(_rows)
	var shake := Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp)) if _shake_amp > 0.1 else Vector2.ZERO
	var font: Font = ThemeDB.fallback_font

	# 1. Gambar sel grid + Sugar Rush Multiplier Spots
	for r in range(_rows):
		for c in range(_cols):
			var cell_rect := Rect2(br.position.x + float(c) * cw + 2.0 + shake.x, br.position.y + float(r) * ch + 2.0 + shake.y, cw - 4.0, ch - 4.0)
			var hits: int = int(_spot_hits[r][c])
			var cell_bg: Color = Color(0.05, 0.09, 0.19, 0.85) if ((r + c) % 2 == 0) else Color(0.065, 0.11, 0.23, 0.85)
			var border_c: Color = Color(0.14, 0.90, 1.0, 0.16)
			if hits == 1:
				cell_bg = Color(0.12, 0.22, 0.42, 0.92)
				border_c = Color(0.24, 0.90, 1.0, 0.65)
			elif hits >= 2:
				var m_idx: int = mini(hits - 2, 6)
				var m_cols: Array = [EsportsTheme.CYAN, EsportsTheme.EMERALD, EsportsTheme.GOLD, Color(1.0, 0.52, 0.18), EsportsTheme.MAGENTA, EsportsTheme.VIOLET, Color(1.0, 0.96, 0.45)]
				var mc: Color = m_cols[m_idx] as Color
				cell_bg = mc.darkened(0.62)
				border_c = mc
			_board_canvas.draw_rect(cell_rect, cell_bg, true)
			_board_canvas.draw_rect(cell_rect, border_c, false, 2.0 if hits >= 2 else 1.0)

			if hits >= 2:
				var mult_val: int = int(pow(2.0, float(mini(hits - 1, 7))))
				var m_str: String = "x%d" % mult_val
				_board_canvas.draw_string(font, cell_rect.position + Vector2(5, 16), m_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.96, 0.65, 0.95))

	# 2. Gambar Berlian 3D-Look + Special Gems + Lapisan Es
	for r in range(_rows):
		for c in range(_cols):
			var col_i: int = int(_grid[r][c])
			if col_i < 0:
				continue
			var ctr: Vector2 = _cell_center(r, c) + Vector2(0.0, float(_y_off[r][c])) + shake
			var sc: float = float(_scales[r][c])
			var rad: float = minf(cw, ch) * 0.36 * sc
			var sp: int = int(_specials[r][c])
			var gcol: Color = EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
			_draw_diamond(ctr, rad, gcol, col_i, sp)

			if bool(_ice[r][c]):
				var ir := Rect2(ctr - Vector2(cw * 0.43, ch * 0.43), Vector2(cw * 0.86, ch * 0.86))
				_board_canvas.draw_rect(ir, Color(0.62, 0.94, 1.0, 0.28), true)
				_board_canvas.draw_rect(ir, Color(0.80, 0.98, 1.0, 0.85), false, 2.5)
				_board_canvas.draw_line(ir.position + Vector2(6, 6), ir.position + Vector2(ir.size.x * 0.4, 6), Color(1, 1, 1, 0.7), 2.0)

	# 3. Gambar VFX Rings, Particles, Floating Popups & Combo Callout
	for rg_v in _rings:
		var rg: Dictionary = rg_v as Dictionary
		var a: float = clampf(float(rg["life"]) / float(rg["max_life"]), 0.0, 1.0)
		var rc: Color = rg["col"] as Color
		rc.a = a * 0.85
		_board_canvas.draw_arc((rg["pos"] as Vector2) + shake, float(rg["rad"]), 0.0, TAU, 32, rc, 3.5 * a, true)

	for p_v in _particles:
		var p: Dictionary = p_v as Dictionary
		var a: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var pc: Color = p["col"] as Color
		pc.a = a
		_board_canvas.draw_circle((p["pos"] as Vector2) + shake, float(p["sz"]) * a, pc)

	for pop_v in _popups:
		var po: Dictionary = pop_v as Dictionary
		var a: float = clampf(float(po["life"]) / float(po["max_life"]), 0.0, 1.0)
		var tc: Color = po["col"] as Color
		tc.a = a
		var pp: Vector2 = (po["pos"] as Vector2) + shake
		_board_canvas.draw_string(font, pp + Vector2(-42, 0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 20, tc)

	if _callout_timer > 0.0 and _callout_text != "":
		var ca: float = clampf(_callout_timer / 0.4, 0.0, 1.0)
		var cc_col: Color = _callout_col
		cc_col.a = ca
		var banner_y: float = br.position.y + br.size.y * 0.46
		_board_canvas.draw_string(font, Vector2(br.position.x, banner_y), _callout_text, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 34, cc_col)

func _draw_diamond(ctr: Vector2, rad: float, col: Color, shape_id: int, sp: int) -> void:
	var pts := PackedVector2Array()
	if sp == SP_RAINBOW:
		var hue: float = fmod(_t * 0.45, 1.0)
		col = Color.from_hsv(hue, 0.85, 1.0)
		rad *= 1.06 + sin(_t * 7.0) * 0.05
		for i in range(8):
			var a: float = float(i) * TAU / 8.0 - PI * 0.5
			var rr: float = rad if (i % 2 == 0) else rad * 0.62
			pts.append(ctr + Vector2(cos(a), sin(a)) * rr)
	elif shape_id % 3 == 0:
		# Classic brilliant cut diamond
		pts = PackedVector2Array([
			ctr + Vector2(-rad * 0.58, -rad * 0.86),
			ctr + Vector2(rad * 0.58, -rad * 0.86),
			ctr + Vector2(rad * 1.02, -rad * 0.14),
			ctr + Vector2(0.0, rad * 1.02),
			ctr + Vector2(-rad * 1.02, -rad * 0.14),
		])
	elif shape_id % 3 == 1:
		# Hexagon crystal
		for i in range(6):
			var a: float = float(i) * TAU / 6.0 - PI * 0.5
			pts.append(ctr + Vector2(cos(a), sin(a)) * rad * 0.98)
	else:
		# Octagon emerald jewel
		for i in range(8):
			var a: float = float(i) * TAU / 8.0 + PI * 0.125
			pts.append(ctr + Vector2(cos(a), sin(a)) * rad * 0.96)

	# Outer glow + fill + top facet shine
	_board_canvas.draw_circle(ctr, rad * 1.08, Color(col.r, col.g, col.b, 0.18))
	_board_canvas.draw_colored_polygon(pts, col)
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(ctr.lerp(p, 0.58))
	_board_canvas.draw_colored_polygon(inner, col.lightened(0.32))
	_board_canvas.draw_circle(ctr + Vector2(-rad * 0.28, -rad * 0.34), rad * 0.18, Color(1.0, 1.0, 1.0, 0.65))
	var outline := PackedVector2Array(pts)
	outline.append(pts[0])
	_board_canvas.draw_polyline(outline, col.lightened(0.55), 2.0, true)

	if sp == SP_LINE:
		_board_canvas.draw_line(ctr + Vector2(-rad * 0.9, 0), ctr + Vector2(rad * 0.9, 0), Color(1, 1, 1, 0.95), 3.5)
		_board_canvas.draw_line(ctr + Vector2(0, -rad * 0.9), ctr + Vector2(0, rad * 0.9), Color(1, 1, 1, 0.95), 3.5)
	elif sp == SP_BOMB:
		var pulse_r: float = rad * (0.48 + sin(_t * 8.0) * 0.08)
		_board_canvas.draw_circle(ctr, pulse_r, Color(1.0, 0.92, 0.35, 0.95))
		_board_canvas.draw_arc(ctr, rad * 0.78, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.9), 2.5, true)
