extends Control
# GameBoard.gd — Sugar Gem Rush (Crystal Sugar Edition 9:16)
# Sprite 3D-rendered glossy HD, Shaped Boards (berundak/berlian/hati/oktagon), Swipe/Tap Swap Match-3,
# Nova Cross, Pulse Wave, Comet (kotak 2x2), Prism Burst, Multiplier Spots (x2..x128), & Squash-Stretch.

signal back_to_lobby
signal replay_level(level_id: int)
signal next_level(level_id: int)

const SP_NONE: int = 0
const SP_NOVA: int = 1
const SP_PULSE: int = 2
const SP_PRISM: int = 3
const SP_COMET: int = 4

var _lv: Dictionary = {}
var _rows: int = 7
var _cols: int = 7
var _num_colors: int = 4
var _shape: String = "cross_step"
var _moves_left: int = 18
var _score: int = 0
var _target_score: int = 1400
var _star_thresholds: Array = [1400, 2400, 3800]
var _collect_targets: Dictionary = {}
var _collect_done: Dictionary = {}
var _ice_total: int = 0
var _ice_left: int = 0
var _blocker_total: int = 0
var _blocker_left: int = 0
var _special_target: int = 0
var _special_done: int = 0

var _mask: Array = []       # [r][c] = bool (shaped board)
var _grid: Array = []       # [r][c] = int color (-1 empty, -2 licorice blocker)
var _specials: Array = []   # [r][c] = SP_*
var _spot_hits: Array = []  # [r][c] = 0..8
var _ice: Array = []        # [r][c] = bool
var _vis_pos: Array = []    # [r][c] = Vector2 current draw pos
var _vis_scale: Array = []  # [r][c] = Vector2 squash & stretch scale

var _tex_gems: Array = []
var _tex_rainbow: Texture2D = null
var _tex_fish: Texture2D = null
var _tex_blocker: Texture2D = null

var _busy: bool = false
var _game_ended: bool = false
var _hammer_mode: bool = false
var _hammer_stock: int = 2
var _shuffle_stock: int = 2
var _prism_stock: int = 1

var _selected: Vector2i = Vector2i(-1, -1)
var _drag_cell: Vector2i = Vector2i(-1, -1)
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_swapped: bool = false
var _idle_time: float = 0.0
var _hint_pair: Array = []

var _t: float = 0.0
var _shake_amp: float = 0.0
var _particles: Array = []
var _bursts: Array = []   # starburst radial glow
var _popups: Array = []
var _moves_made: int = 0
var _rush_given: int = 0
var _frost_every: int = 0
var _frost_added: int = 0
var _flying_fish: Array = [] # [{pos: Vector2, start: Vector2, target: Vector2, t: float, col: Color}]
var _callout_text: String = ""
var _callout_col: Color = Color(1.0, 0.28, 0.56)
var _callout_timer: float = 0.0

var _board_canvas: Control = null
var _moves_lbl: Label = null
var _score_lbl: Label = null
var _bar_track: Panel = null
var _bar_fill: ColorRect = null
var _star_lbls: Array = []
var _obj_box: HBoxContainer = null
var _hammer_btn: Button = null
var _shuffle_btn: Button = null
var _prism_btn: Button = null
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
		_tex_rainbow = load("res://assets/gems/sp_prism.png") as Texture2D
	if ResourceLoader.exists("res://assets/gems/sp_comet.png"):
		_tex_fish = load("res://assets/gems/sp_comet.png") as Texture2D
	if ResourceLoader.exists("res://assets/gems/blocker_licorice.png"):
		_tex_blocker = load("res://assets/gems/blocker_licorice.png") as Texture2D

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
	sb.shadow_color = Color(0.14, 0.22, 0.38, 0.25)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 3)
	return sb

func _sweet_btn(txt: String, bg: Color, border: Color, fsz: int = 16, min_sz: Vector2 = Vector2(150, 54)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_stylebox_override("normal", _sweet_box(bg, border, 24, 3, 12.0, 8.0))
	b.add_theme_stylebox_override("hover", _sweet_box(bg.lightened(0.08), Color(1, 1, 1, 0.9), 24, 3, 12.0, 8.0))
	b.add_theme_stylebox_override("pressed", _sweet_box(bg.darkened(0.10), border, 24, 3, 12.0, 8.0))
	b.add_theme_stylebox_override("disabled", _sweet_box(Color(0.58, 0.66, 0.76, 0.72), Color(0.75, 0.82, 0.88, 0.7), 24, 2, 12.0, 8.0))
	return b

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# 1. Top Glossy Pink-Cream HUD Pill
	var hud_card := PanelContainer.new()
	hud_card.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.90, 0.95, 0.96), Color(1.0, 0.62, 0.82), 30, 3, 14.0, 10.0))
	root.add_child(hud_card)

	var hud_row := HBoxContainer.new()
	hud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_row.add_theme_constant_override("separation", 10)
	hud_card.add_child(hud_row)

	var back_b := _sweet_btn("◀", Color(0.95, 0.34, 0.62), Color(1.0, 0.84, 0.92), 18, Vector2(50, 50))
	back_b.pressed.connect(func():
		Sfx.play("click")
		back_to_lobby.emit()
	)
	hud_row.add_child(back_b)

	# Moves Column
	var mv_vb := VBoxContainer.new()
	mv_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mv_vb.custom_minimum_size = Vector2(72, 0)
	mv_vb.add_theme_constant_override("separation", -2)
	hud_row.add_child(mv_vb)
	mv_vb.add_child(EsportsTheme.make_label("MOVES", 11, Color(0.75, 0.16, 0.42), HORIZONTAL_ALIGNMENT_CENTER))
	_moves_lbl = EsportsTheme.make_label("18", 34, Color(0.82, 0.08, 0.34), HORIZONTAL_ALIGNMENT_CENTER)
	mv_vb.add_child(_moves_lbl)

	# Center Progress + Pink Target Pill
	var mid_vb := VBoxContainer.new()
	mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_vb.add_theme_constant_override("separation", 6)
	hud_row.add_child(mid_vb)

	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 6)
	mid_vb.add_child(star_row)

	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(180, 14)
	_bar_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_track.add_theme_stylebox_override("panel", _sweet_box(Color(0.88, 0.72, 0.82), Color(1.0, 1.0, 1.0, 0.9), 7, 2, 0.0, 0.0))
	star_row.add_child(_bar_track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.24, 0.78, 1.0)
	_bar_fill.position = Vector2(2, 2)
	_bar_fill.size = Vector2(0, 10)
	_bar_track.add_child(_bar_fill)

	_star_lbls.clear()
	for s in range(3):
		var sl := EsportsTheme.make_label("★", 18, Color(0.80, 0.68, 0.74), HORIZONTAL_ALIGNMENT_CENTER)
		star_row.add_child(sl)
		_star_lbls.append(sl)

	var target_pill := PanelContainer.new()
	target_pill.add_theme_stylebox_override("panel", _sweet_box(Color(0.95, 0.30, 0.62), Color(1.0, 0.82, 0.92), 18, 2, 12.0, 5.0))
	mid_vb.add_child(target_pill)

	var t_row := HBoxContainer.new()
	t_row.alignment = BoxContainer.ALIGNMENT_CENTER
	t_row.add_theme_constant_override("separation", 10)
	target_pill.add_child(t_row)

	_obj_box = HBoxContainer.new()
	_obj_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_obj_box.add_theme_constant_override("separation", 8)
	t_row.add_child(_obj_box)

	_score_lbl = EsportsTheme.make_label("0/1400", 14, Color(1.0, 0.96, 0.72), HORIZONTAL_ALIGNMENT_RIGHT)
	t_row.add_child(_score_lbl)

	var retry_b := _sweet_btn("↻", Color(0.22, 0.72, 0.98), Color(0.82, 0.96, 1.0), 19, Vector2(50, 50))
	retry_b.pressed.connect(func():
		Sfx.play("click")
		replay_level.emit(int(_lv.get("id", 1)))
	)
	hud_row.add_child(retry_b)

	# 2. Center Shaped Candy Board Canvas
	_board_canvas = Control.new()
	_board_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_canvas.connect("draw", Callable(self, "_draw_board"))
	_board_canvas.connect("gui_input", Callable(self, "_on_board_input"))
	root.add_child(_board_canvas)

	# 3. Bottom Sweet Glossy Booster Bar
	var b_row := HBoxContainer.new()
	b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	b_row.add_theme_constant_override("separation", 10)
	root.add_child(b_row)

	_hammer_btn = _sweet_btn("🔨 HAMMER (2)", Color(0.94, 0.26, 0.56), Color(1.0, 0.84, 0.92), 15, Vector2(150, 54))
	_hammer_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hammer_btn.pressed.connect(func(): _on_booster_hammer())
	b_row.add_child(_hammer_btn)

	_shuffle_btn = _sweet_btn("🔀 SHUFFLE (2)", Color(0.18, 0.68, 0.98), Color(0.82, 0.96, 1.0), 15, Vector2(150, 54))
	_shuffle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shuffle_btn.pressed.connect(func(): _on_booster_shuffle())
	b_row.add_child(_shuffle_btn)

	_prism_btn = _sweet_btn("🌈 PRISM (1)", Color(1.0, 0.72, 0.14), Color(1.0, 0.95, 0.72), 15, Vector2(150, 54))
	_prism_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prism_btn.pressed.connect(func(): _on_booster_prism())
	b_row.add_child(_prism_btn)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.z_index = 40
	add_child(_modal_layer)

func start_level(lv_def: Dictionary) -> void:
	_lv = lv_def.duplicate(true)
	_rows = clampi(int(_lv.get("rows", 7)), 6, 9)
	_cols = clampi(int(_lv.get("cols", 7)), 6, 9)
	_num_colors = clampi(int(_lv.get("colors", 4)), 4, 6)
	_shape = String(_lv.get("shape", "cross_step"))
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
	_selected = Vector2i(-1, -1)
	_drag_cell = Vector2i(-1, -1)
	_idle_time = 0.0
	_hint_pair.clear()
	_particles.clear()
	_bursts.clear()
	_popups.clear()
	_flying_fish.clear()
	_moves_made = 0
	_rush_given = 0
	_frost_added = 0
	_frost_every = maxi(0, int(_lv.get("frost_every", 0)))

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
	_blocker_total = maxi(0, int(_lv.get("blocker_count", 0)))
	_blocker_left = 0
	_special_target = maxi(0, int(_lv.get("special_target", 0)))
	_special_done = 0
	_build_shape_mask()
	_init_board_data()
	_update_hud()
	call_deferred("_snap_visual_positions_with_drop")

func _build_shape_mask() -> void:
	_mask.clear()
	for r in range(_rows):
		var mr: Array = []
		for c in range(_cols):
			var on: bool = true
			if _shape == "cross_step":
				# Bentuk berundak cantik
				var dr: int = mini(r, _rows - 1 - r)
				var dc: int = mini(c, _cols - 1 - c)
				if dr + dc <= 1:
					on = false
			elif _shape == "octagon":
				var dr2: int = mini(r, _rows - 1 - r)
				var dc2: int = mini(c, _cols - 1 - c)
				if dr2 == 0 and dc2 == 0:
					on = false
			elif _shape == "diamond":
				var cy: float = float(_rows - 1) * 0.5
				var cx: float = float(_cols - 1) * 0.5
				if absf(float(r) - cy) + absf(float(c) - cx) > float(maxi(_rows, _cols)) * 0.62:
					on = false
			elif _shape == "plus":
				var dr3: int = mini(r, _rows - 1 - r)
				var dc3: int = mini(c, _cols - 1 - c)
				if dr3 == 0 and dc3 <= 1:
					on = false
				if dc3 == 0 and dr3 <= 1:
					on = false
			elif _shape == "heart":
				if r == 0 and (c == 0 or c == _cols - 1 or c == _cols / 2):
					on = false
				if r == _rows - 1 and (c <= 1 or c >= _cols - 2):
					on = false
				if r == _rows - 2 and (c == 0 or c == _cols - 1):
					on = false
			mr.append(on)
		_mask.append(mr)

func _is_active(r: int, c: int) -> bool:
	if r < 0 or r >= _rows or c < 0 or c >= _cols:
		return false
	return bool(_mask[r][c])

func _init_board_data() -> void:
	_grid.clear()
	_specials.clear()
	_spot_hits.clear()
	_ice.clear()
	_vis_pos.clear()
	_vis_scale.clear()
	var active_coords: Array = []
	for r in range(_rows):
		var gr: Array = []
		var sr: Array = []
		var hr: Array = []
		var ir: Array = []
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
			sr.append(SP_NONE)
			hr.append(0)
			ir.append(false)
			vp.append(Vector2.ZERO)
			vs.append(Vector2.ONE)
		_grid.append(gr)
		_specials.append(sr)
		_spot_hits.append(hr)
		_ice.append(ir)
		_vis_pos.append(vp)
		_vis_scale.append(vs)

	if _ice_total > 0:
		active_coords.shuffle()
		var cnt: int = mini(_ice_total, active_coords.size())
		for i in range(cnt):
			var p: Vector2i = active_coords[i] as Vector2i
			_ice[p.x][p.y] = true
		_ice_left = cnt

	if _blocker_total > 0:
		var b_cands: Array = []
		for p_v in active_coords:
			var p: Vector2i = p_v as Vector2i
			if not bool(_ice[p.x][p.y]) and p.x >= 1 and p.x <= _rows - 2:
				b_cands.append(p)
		b_cands.shuffle()
		var bcnt: int = mini(_blocker_total, b_cands.size())
		for i in range(bcnt):
			var bp: Vector2i = b_cands[i] as Vector2i
			_grid[bp.x][bp.y] = -2
		_blocker_left = bcnt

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
	var side: float = minf(sz.x - 12.0, sz.y - 12.0)
	var cell: float = floorf(side / float(maxi(_rows, _cols)))
	var bw: float = cell * float(_cols)
	var bh: float = cell * float(_rows)
	return Rect2((sz.x - bw) * 0.5, (sz.y - bh) * 0.5, bw, bh)

func _cell_center(r: int, c: int) -> Vector2:
	var br: Rect2 = _board_rect()
	var cw: float = br.size.x / float(_cols)
	var ch: float = br.size.y / float(_rows)
	return Vector2(br.position.x + (float(c) + 0.5) * cw, br.position.y + (float(r) + 0.5) * ch)

func _process(delta: float) -> void:
	_t += delta
	if _shake_amp > 0.1:
		_shake_amp = maxf(0.0, _shake_amp - delta * 28.0)
	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)

	if not _busy and not _game_ended:
		_idle_time += delta
		if _idle_time >= 4.0 and _hint_pair.is_empty():
			_hint_pair = _find_any_valid_swap()
	else:
		_idle_time = 0.0

	# Smooth fall & squash-and-stretch kenyal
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
				cur = cur.lerp(target, minf(1.0, delta * 17.0))
				if absf(target.y - prev_y) > 4.0 and absf(target.y - cur.y) <= 4.0:
					_vis_scale[r][c] = Vector2(1.18, 0.84) # squash saat mendarat!
				_vis_pos[r][c] = cur
			var sc: Vector2 = _vis_scale[r][c] as Vector2
			_vis_scale[r][c] = sc.lerp(Vector2.ONE, minf(1.0, delta * 13.0))

	# Update starbursts, particles, flying fish, popups
	var keep_b: Array = []
	for b_v in _bursts:
		var b: Dictionary = b_v as Dictionary
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) > 0.0:
			keep_b.append(b)
	_bursts = keep_b

	var keep_p: Array = []
	for p_v in _particles:
		var p: Dictionary = p_v as Dictionary
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) > 0.0:
			var vel: Vector2 = p["vel"] as Vector2
			vel.y += 460.0 * delta
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
			keep_p.append(p)
	_particles = keep_p

	var keep_f: Array = []
	for f_v in _flying_fish:
		var f: Dictionary = f_v as Dictionary
		f["t"] = float(f["t"]) + delta * 2.2
		var u: float = clampf(float(f["t"]), 0.0, 1.0)
		var st: Vector2 = f["start"] as Vector2
		var tg: Vector2 = f["target"] as Vector2
		var mid: Vector2 = (st + tg) * 0.5 + Vector2(0.0, -90.0)
		var p1: Vector2 = st.lerp(mid, u)
		var p2: Vector2 = mid.lerp(tg, u)
		f["pos"] = p1.lerp(p2, u)
		if u < 1.0:
			keep_f.append(f)
	_flying_fish = keep_f

	var keep_pop: Array = []
	for pop_v in _popups:
		var po: Dictionary = pop_v as Dictionary
		po["life"] = float(po["life"]) - delta
		if float(po["life"]) > 0.0:
			po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -52.0 * delta)
			keep_pop.append(po)
	_popups = keep_pop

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
	if int(_grid[r][c]) == -2 and not _hammer_mode:
		return Vector2i(-1, -1)
	return Vector2i(r, c)

func _on_board_input(event: InputEvent) -> void:
	if _busy or _game_ended:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_press(mb.position)
			else:
				_drag_cell = Vector2i(-1, -1)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag_cell.x >= 0 and not _drag_swapped and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_handle_drag(mm.position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_handle_press(st.position)
		else:
			_drag_cell = Vector2i(-1, -1)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _drag_cell.x >= 0 and not _drag_swapped:
			_handle_drag(sd.position)

func _handle_press(pos: Vector2) -> void:
	_idle_time = 0.0
	_hint_pair.clear()
	var cell: Vector2i = _screen_to_cell(pos)
	if cell.x < 0:
		_selected = Vector2i(-1, -1)
		return
	if _hammer_mode:
		_hammer_mode = false
		_hammer_stock = maxi(0, _hammer_stock - 1)
		_selected = Vector2i(-1, -1)
		_update_hud()
		_execute_clear_cells([cell], 0, {})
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
			if int(_specials[cell.x][cell.y]) != SP_NONE:
				_selected = Vector2i(-1, -1)
				_moves_left = maxi(0, _moves_left - 1)
				_update_hud()
				_execute_clear_cells([cell], 0, {})
				return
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
	if _is_active(target.x, target.y) and int(_grid[target.x][target.y]) >= 0:
		_try_swap(_drag_cell, target)

func _swap_cells_internal(a: Vector2i, b: Vector2i) -> void:
	var tc: int = int(_grid[a.x][a.y])
	_grid[a.x][a.y] = _grid[b.x][b.y]
	_grid[b.x][b.y] = tc
	var ts: int = int(_specials[a.x][a.y])
	_specials[a.x][a.y] = _specials[b.x][b.y]
	_specials[b.x][b.y] = ts
	var tp: Vector2 = _vis_pos[a.x][a.y] as Vector2
	_vis_pos[a.x][a.y] = _vis_pos[b.x][b.y]
	_vis_pos[b.x][b.y] = tp
	_vis_scale[a.x][a.y] = Vector2(1.15, 0.88)
	_vis_scale[b.x][b.y] = Vector2(1.15, 0.88)

func _try_swap(a: Vector2i, b: Vector2i) -> void:
	if _busy or _game_ended:
		return
	_busy = true
	Sfx.play("click", -4.0)
	_swap_cells_internal(a, b)
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree():
		return

	var sp_a: int = int(_specials[a.x][a.y])
	var sp_b: int = int(_specials[b.x][b.y])
	if sp_a == SP_PRISM or sp_b == SP_PRISM:
		_moves_left = maxi(0, _moves_left - 1)
		_update_hud()
		var tcol: int = int(_grid[b.x][b.y]) if sp_a == SP_PRISM else int(_grid[a.x][a.y])
		var cells: Array = [a, b]
		for r in range(_rows):
			for c in range(_cols):
				if _is_active(r, c) and int(_grid[r][c]) == tcol:
					cells.append(Vector2i(r, c))
		_specials[a.x][a.y] = SP_NONE
		_specials[b.x][b.y] = SP_NONE
		_special_done += 1
		Sfx.play("rainbow")
		_shake_amp = 9.0
		_show_callout("PRISM BURST!", Color(1.0, 0.25, 0.58))
		await _execute_clear_cells(cells, 0, {})
		return

	if sp_a != SP_NONE and sp_b != SP_NONE:
		_moves_left = maxi(0, _moves_left - 1)
		_update_hud()
		await _execute_clear_cells([a, b], 0, {})
		return

	var match_info: Dictionary = _find_all_matches(a, b)
	var matched: Array = match_info["cells"] as Array
	if matched.is_empty():
		Sfx.play("error", -5.0)
		_swap_cells_internal(a, b)
		await get_tree().create_timer(0.14).timeout
		_busy = false
		return

	_moves_left = maxi(0, _moves_left - 1)
	_update_hud()
	await _execute_clear_cells(matched, 0, match_info["spawns"] as Dictionary)

func _find_all_matches(pivot_a: Vector2i = Vector2i(-1, -1), pivot_b: Vector2i = Vector2i(-1, -1)) -> Dictionary:
	var h_runs: Array = []
	var v_runs: Array = []
	var cell_to_h: Dictionary = {}
	var cell_to_v: Dictionary = {}
	var all_cells: Dictionary = {}
	var spawns: Dictionary = {}

	# Horizontal 3+
	for r in range(_rows):
		var c: int = 0
		while c < _cols:
			if not _is_active(r, c) or int(_grid[r][c]) < 0:
				c += 1
				continue
			var col: int = int(_grid[r][c])
			var run: Array = [Vector2i(r, c)]
			var nc: int = c + 1
			while nc < _cols and _is_active(r, nc) and int(_grid[r][nc]) == col:
				run.append(Vector2i(r, nc))
				nc += 1
			if run.size() >= 3:
				var idx: int = h_runs.size()
				h_runs.append({"cells": run, "color": col})
				for p in run:
					cell_to_h[p] = idx
			c = nc

	# Vertical 3+
	for c in range(_cols):
		var r: int = 0
		while r < _rows:
			if not _is_active(r, c) or int(_grid[r][c]) < 0:
				r += 1
				continue
			var col: int = int(_grid[r][c])
			var run: Array = [Vector2i(r, c)]
			var nr: int = r + 1
			while nr < _rows and _is_active(nr, c) and int(_grid[nr][c]) == col:
				run.append(Vector2i(nr, c))
				nr += 1
			if run.size() >= 3:
				var idx: int = v_runs.size()
				v_runs.append({"cells": run, "color": col})
				for p in run:
					cell_to_v[p] = idx
			r = nr

	# 2x2 Square Match -> Comet (menembak dua diagonal)
	for r in range(_rows - 1):
		for c in range(_cols - 1):
			if not (_is_active(r, c) and _is_active(r, c + 1) and _is_active(r + 1, c) and _is_active(r + 1, c + 1)):
				continue
			var col: int = int(_grid[r][c])
			if col >= 0 and int(_grid[r][c + 1]) == col and int(_grid[r + 1][c]) == col and int(_grid[r + 1][c + 1]) == col:
				var sq: Array = [Vector2i(r, c), Vector2i(r, c + 1), Vector2i(r + 1, c), Vector2i(r + 1, c + 1)]
				for p in sq:
					all_cells[p] = true
				var fpos: Vector2i = Vector2i(r, c)
				if sq.has(pivot_a):
					fpos = pivot_a
				elif sq.has(pivot_b):
					fpos = pivot_b
				if not spawns.has(fpos):
					spawns[fpos] = {"sp": SP_COMET, "color": col}

	# L/T intersection -> Pulse (ledakan berbentuk wajik)
	for p_v in cell_to_h.keys():
		var p: Vector2i = p_v as Vector2i
		if cell_to_v.has(p):
			spawns[p] = {"sp": SP_PULSE, "color": int(_grid[p.x][p.y])}

	for run_d_v in h_runs + v_runs:
		var run_d: Dictionary = run_d_v as Dictionary
		var rcells: Array = run_d["cells"] as Array
		var col: int = int(run_d["color"])
		for p in rcells:
			all_cells[p] = true
		if rcells.size() >= 4:
			var sp_pos: Vector2i = rcells[rcells.size() / 2] as Vector2i
			if rcells.has(pivot_a):
				sp_pos = pivot_a
			elif rcells.has(pivot_b):
				sp_pos = pivot_b
			if not spawns.has(sp_pos):
				spawns[sp_pos] = {"sp": SP_PRISM if rcells.size() >= 5 else SP_NOVA, "color": col}

	return {"cells": all_cells.keys(), "spawns": spawns}

func _frost_tick() -> void:
	if _frost_every <= 0 or _frost_added >= 6 or _game_ended or _objectives_met():
		return
	_moves_made += 1
	if _moves_made % _frost_every != 0:
		return
	var cands: Array = []
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_grid[r][c]) >= 0 and not bool(_ice[r][c]):
				cands.append(Vector2i(r, c))
	if cands.is_empty():
		return
	var pick: Vector2i = cands[randi() % cands.size()] as Vector2i
	_ice[pick.x][pick.y] = true
	_ice_total += 1
	_ice_left += 1
	_frost_added += 1
	_spawn_particles(_cell_center(pick.x, pick.y), Color(0.7, 0.95, 1.0), 12)
	_show_callout("FROST! ❄", Color(0.35, 0.78, 1.0))
	_update_hud()

func _pick_fish_target(exclude: Dictionary) -> Vector2i:
	# Prioritaskan sel Es atau warna koleksi target!
	var ice_cands: Array = []
	var col_cands: Array = []
	var any_cands: Array = []
	for r in range(_rows):
		for c in range(_cols):
			var p := Vector2i(r, c)
			if not _is_active(r, c) or exclude.has(p) or int(_grid[r][c]) < 0:
				continue
			if bool(_ice[r][c]):
				ice_cands.append(p)
			elif _collect_targets.has(int(_grid[r][c])):
				col_cands.append(p)
			else:
				any_cands.append(p)
	if not ice_cands.is_empty():
		return ice_cands[randi() % ice_cands.size()] as Vector2i
	if not col_cands.is_empty():
		return col_cands[randi() % col_cands.size()] as Vector2i
	if not any_cands.is_empty():
		return any_cands[randi() % any_cands.size()] as Vector2i
	return Vector2i(-1, -1)

func _execute_clear_cells(initial_cells: Array, combo_idx: int, spawns: Dictionary) -> void:
	_busy = true
	var to_clear: Dictionary = {}
	var queue: Array = []
	for p_v in initial_cells:
		var p: Vector2i = p_v as Vector2i
		if _is_active(p.x, p.y) and not to_clear.has(p):
			to_clear[p] = true
			queue.append(p)

	var triggered_sp: int = SP_NONE
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front() as Vector2i
		var sp: int = int(_specials[cur.x][cur.y])
		if sp == SP_NONE:
			continue
		triggered_sp = maxi(triggered_sp, sp)
		_special_done += 1
		_specials[cur.x][cur.y] = SP_NONE
		if sp == SP_NOVA:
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
		elif sp == SP_PULSE:
			for dr in range(-2, 3):
				for dc in range(-2, 3):
					if absi(dr) + absi(dc) > 2:
						continue
					var np3 := Vector2i(cur.x + dr, cur.y + dc)
					if _is_active(np3.x, np3.y) and not to_clear.has(np3):
						to_clear[np3] = true
						queue.append(np3)
		elif sp == SP_COMET:
			var st_p: Vector2 = _cell_center(cur.x, cur.y)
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
					_flying_fish.append({"pos": st_p, "start": st_p, "target": _cell_center(last.x, last.y), "t": 0.0, "col": Color(1.0, 0.85, 0.3)})
		elif sp == SP_PRISM:
			var best_col: int = _most_common_color()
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
		if col_i == -2:
			_blocker_left = maxi(0, _blocker_left - 1)
		elif col_i >= 0 and _collect_targets.has(col_i):
			_collect_done[col_i] = int(_collect_done.get(col_i, 0)) + 1
		var hits: int = int(_spot_hits[p.x][p.y])
		if hits >= 2:
			total_mult += int(pow(2.0, float(mini(hits - 1, 7))))
		_spot_hits[p.x][p.y] = mini(hits + 1, 8)
		var cp: Vector2 = _cell_center(p.x, p.y)
		pos_sum += cp
		var gcol: Color = (EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color) if col_i >= 0 else EsportsTheme.GOLD
		_spawn_particles(cp, gcol, 6 if cleared_list.size() < 8 else 4)
		_bursts.append({"pos": cp, "life": 0.34, "max_life": 0.34, "col": gcol})
		_grid[p.x][p.y] = -1
		_specials[p.x][p.y] = SP_NONE

	# Pecahkan Es & Licorice Blocker di sel atau tetangga langsung
	for p_v in cleared_list:
		var p: Vector2i = p_v as Vector2i
		for d_v in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var d: Vector2i = d_v as Vector2i
			var nr: int = p.x + d.x
			var nc: int = p.y + d.y
			if _is_active(nr, nc) and bool(_ice[nr][nc]):
				_ice[nr][nc] = false
				_ice_left = maxi(0, _ice_left - 1)
				_spawn_particles(_cell_center(nr, nc), Color(0.75, 0.96, 1.0), 8)
			if _is_active(nr, nc) and int(_grid[nr][nc]) == -2:
				_grid[nr][nc] = -1
				_blocker_left = maxi(0, _blocker_left - 1)
				_spawn_particles(_cell_center(nr, nc), Color(0.28, 0.32, 0.42), 9)
				_bursts.append({"pos": _cell_center(nr, nc), "life": 0.30, "max_life": 0.30, "col": Color(0.85, 0.92, 1.0)})

	# Spawn Special Gems
	for sp_pos_v in spawns.keys():
		var sp_pos: Vector2i = sp_pos_v as Vector2i
		var sd: Dictionary = spawns[sp_pos_v] as Dictionary
		_grid[sp_pos.x][sp_pos.y] = int(sd["color"])
		_specials[sp_pos.x][sp_pos.y] = int(sd["sp"])
		_vis_pos[sp_pos.x][sp_pos.y] = _cell_center(sp_pos.x, sp_pos.y)
		_vis_scale[sp_pos.x][sp_pos.y] = Vector2(1.45, 1.45)

	var eff_mult: int = maxi(1, total_mult)
	var gained: int = cleared_list.size() * 45 * eff_mult * (combo_idx + 1)
	_score += gained

	var avg_p: Vector2 = pos_sum / float(maxi(1, cleared_list.size()))
	var pop_txt: String = "+%d" % gained if eff_mult <= 1 else "+%d  x%d!" % [gained, eff_mult]
	_popups.append({"pos": avg_p, "text": pop_txt, "col": Color(1.0, 0.92, 0.25) if eff_mult >= 2 else Color(1, 1, 1), "life": 0.88, "max_life": 0.88})

	if triggered_sp == SP_PRISM:
		Sfx.play("rainbow")
		_shake_amp = 9.0
		_show_callout("COLOR BOMB!", Color(1.0, 0.22, 0.56))
	elif triggered_sp == SP_COMET:
		Sfx.play("star")
		_show_callout("COMET STRIKE!", Color(0.18, 0.76, 1.0))
	elif triggered_sp == SP_PULSE:
		Sfx.play("bomb")
		_shake_amp = 8.0
		_show_callout("PULSE WAVE!", Color(1.0, 0.58, 0.14))
	elif triggered_sp == SP_NOVA:
		Sfx.play("laser")
		_shake_amp = 5.0
		_show_callout("NOVA CROSS!", Color(0.16, 0.82, 1.0))
	else:
		Sfx.play_combo_pop(combo_idx)
		if combo_idx >= 3 or eff_mult >= 8:
			_show_callout("BRILLIANT!", Color(1.0, 0.24, 0.58))
		elif combo_idx >= 2 or eff_mult >= 4:
			_show_callout("DAZZLING!", Color(1.0, 0.72, 0.12))
		elif combo_idx >= 1 or eff_mult >= 2:
			_show_callout("SPARKLE!", Color(0.18, 0.78, 0.98))

	if combo_idx == 2 and _rush_given < 3 and not _game_ended:
		_rush_given += 1
		_moves_left += 1
		_show_callout("RUSH! +1 LANGKAH", Color(1.0, 0.62, 0.12))
	_update_hud()
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree():
		return

	_apply_gravity_and_refill()
	await get_tree().create_timer(0.24).timeout
	if not is_inside_tree():
		return

	var next_m: Dictionary = _find_all_matches()
	var next_cells: Array = next_m["cells"] as Array
	if not next_cells.is_empty():
		await _execute_clear_cells(next_cells, combo_idx + 1, next_m["spawns"] as Dictionary)
		return

	_frost_tick()
	_ensure_valid_swap(true)
	_busy = false
	_check_end_state()

func _apply_gravity_and_refill() -> void:
	var br: Rect2 = _board_rect()
	var ch: float = br.size.y / float(_rows)
	for c in range(_cols):
		var active_rows: Array = []
		for r in range(_rows - 1, -1, -1):
			if _is_active(r, c) and int(_grid[r][c]) != -2:
				active_rows.append(r)
		var existing: Array = []
		for r in active_rows:
			if int(_grid[r][c]) >= 0:
				existing.append({"col": int(_grid[r][c]), "sp": int(_specials[r][c]), "pos": _vis_pos[r][c]})
				_grid[r][c] = -1
				_specials[r][c] = SP_NONE
		var idx: int = 0
		for r in active_rows:
			if idx < existing.size():
				var it: Dictionary = existing[idx] as Dictionary
				_grid[r][c] = int(it["col"])
				_specials[r][c] = int(it["sp"])
				_vis_pos[r][c] = it["pos"]
			else:
				_grid[r][c] = randi() % _num_colors
				_specials[r][c] = SP_NONE
				var drop_n: int = idx - existing.size() + 1
				var cc: Vector2 = _cell_center(r, c)
				_vis_pos[r][c] = Vector2(cc.x, br.position.y - float(drop_n) * ch)
				_vis_scale[r][c] = Vector2(0.84, 1.18)
			idx += 1

func _find_any_valid_swap() -> Array:
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c) or int(_grid[r][c]) < 0:
				continue
			if int(_specials[r][c]) == SP_PRISM:
				for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
					if _is_active(r + d.x, c + d.y) and int(_grid[r + d.x][c + d.y]) >= 0:
						return [Vector2i(r, c), Vector2i(r + d.x, c + d.y)]
			for d in [Vector2i(0, 1), Vector2i(1, 0)]:
				var nr: int = r + d.x
				var nc: int = c + d.y
				if not _is_active(nr, nc) or int(_grid[nr][nc]) < 0 or int(_grid[r][c]) == int(_grid[nr][nc]):
					continue
				var t: int = int(_grid[r][c])
				_grid[r][c] = _grid[nr][nc]
				_grid[nr][nc] = t
				var has_m: bool = not (_find_all_matches()["cells"] as Array).is_empty()
				_grid[nr][nc] = _grid[r][c]
				_grid[r][c] = t
				if has_m:
					return [Vector2i(r, c), Vector2i(nr, nc)]
	return []

func _ensure_valid_swap(show_banner: bool) -> void:
	var tries: int = 0
	while _find_any_valid_swap().is_empty() and tries < 14:
		tries += 1
		for r in range(_rows):
			for c in range(_cols):
				if _is_active(r, c) and int(_grid[r][c]) >= 0 and int(_specials[r][c]) == SP_NONE:
					_grid[r][c] = randi() % _num_colors
					_vis_scale[r][c] = Vector2(0.72, 0.72)
	if tries > 0 and show_banner:
		_show_callout("AUTO SHUFFLE!", Color(0.18, 0.78, 1.0))

func _most_common_color() -> int:
	var counts: Dictionary = {}
	var best_c: int = 0
	var best_n: int = -1
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c):
				continue
			var col: int = int(_grid[r][c])
			if col >= 0:
				var n: int = int(counts.get(col, 0)) + 1
				counts[col] = n
				if n > best_n:
					best_n = n
					best_c = col
	return best_c

func _objectives_met() -> bool:
	if _score < _target_score or _ice_left > 0 or _blocker_left > 0:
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
		var bonus: int = _moves_left * 150
		_score += bonus
		_moves_left = 0
		_update_hud()
		var stars: int = 3 if _score >= int(_star_thresholds[2]) else (2 if _score >= int(_star_thresholds[1]) else 1)
		var reward_coins: int = SaveData.record_level_clear(int(_lv.get("id", 1)), _score, stars, LevelCatalog.get_level_count())
		Sfx.play("victory", -1.5)
		var br: Rect2 = _board_rect()
		for i in range(6):
			var fp := Vector2(br.position.x + randf_range(0.15, 0.85) * br.size.x, br.position.y + randf_range(0.15, 0.8) * br.size.y)
			_spawn_particles(fp, EsportsTheme.GEM_COLORS[i % EsportsTheme.GEM_COLORS.size()] as Color, 16)
			_bursts.append({"pos": fp, "life": 0.6, "max_life": 0.6, "col": Color(1.0, 0.92, 0.35)})
		_show_end_modal(true, stars, bonus, reward_coins)
	elif _moves_left <= 0:
		_game_ended = true
		Sfx.play("lose", -2.0)
		_show_end_modal(false, 0, 0, 0)

func _show_end_modal(won: bool, stars: int, move_bonus: int, reward_coins: int) -> void:
	if _modal_layer == null:
		return
	for ch in _modal_layer.get_children():
		ch.queue_free()
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.14, 0.28, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _sweet_box(Color(1.0, 0.94, 0.97, 0.98), Color(1.0, 0.56, 0.78) if won else Color(0.55, 0.68, 0.86), 30, 4, 28.0, 26.0))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	vb.add_child(EsportsTheme.make_label("LEVEL %02d  ·  %s" % [int(_lv.get("id", 1)), String(_lv.get("name", ""))], 15, Color(0.24, 0.52, 0.78), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("CRYSTAL VICTORY! 🎉" if won else "OUT OF MOVES!", 34, Color(0.88, 0.14, 0.44) if won else Color(0.32, 0.38, 0.56), HORIZONTAL_ALIGNMENT_CENTER))

	if won:
		var st_s: String = ""
		for s in range(3):
			st_s += "★ " if s < stars else "☆ "
		vb.add_child(EsportsTheme.make_label(st_s.strip_edges(), 48, Color(1.0, 0.76, 0.08), HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(EsportsTheme.make_label("SKOR AKHIR: %d  (Bonus +%d)" % [_score, move_bonus], 18, Color(0.24, 0.26, 0.38), HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(EsportsTheme.make_label("HADIAH: +%d ◈ COINS" % reward_coins, 17, Color(0.14, 0.68, 0.36), HORIZONTAL_ALIGNMENT_CENTER))
	else:
		vb.add_child(EsportsTheme.make_label("SKOR: %d / %d" % [_score, _target_score], 18, Color(0.28, 0.32, 0.45), HORIZONTAL_ALIGNMENT_CENTER))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var cur_id: int = int(_lv.get("id", 1))
	if won and cur_id < LevelCatalog.get_level_count():
		var nb := _sweet_btn("NEXT LEVEL ▶", Color(0.18, 0.78, 0.38), Color(0.84, 1.0, 0.88), 18, Vector2(200, 56))
		nb.pressed.connect(func():
			Sfx.play("click")
			next_level.emit(cur_id + 1)
		)
		btn_row.add_child(nb)

	var rb := _sweet_btn("REPLAY ↻" if won else "TRY AGAIN ↻", Color(0.22, 0.70, 0.98), Color(0.82, 0.96, 1.0), 17, Vector2(156, 56))
	rb.pressed.connect(func():
		Sfx.play("click")
		replay_level.emit(cur_id)
	)
	btn_row.add_child(rb)

	var lb := _sweet_btn("LOBI", Color(0.94, 0.32, 0.60), Color(1.0, 0.84, 0.92), 16, Vector2(110, 56))
	lb.pressed.connect(func():
		Sfx.play("click")
		back_to_lobby.emit()
	)
	btn_row.add_child(lb)

func _on_booster_hammer() -> void:
	if _busy or _game_ended or _hammer_stock <= 0:
		Sfx.play("error", -5.0)
		return
	Sfx.play("click")
	_hammer_mode = not _hammer_mode
	_show_callout("TAP 1 PERMEN!" if _hammer_mode else "HAMMER BATAL", Color(0.94, 0.24, 0.56))
	_update_hud()

func _on_booster_shuffle() -> void:
	if _busy or _game_ended or _shuffle_stock <= 0:
		Sfx.play("error", -5.0)
		return
	Sfx.play("click")
	_shuffle_stock -= 1
	for r in range(_rows):
		for c in range(_cols):
			if _is_active(r, c) and int(_grid[r][c]) >= 0 and int(_specials[r][c]) == SP_NONE:
				_grid[r][c] = randi() % _num_colors
				_vis_scale[r][c] = Vector2(0.70, 0.70)
	_ensure_valid_swap(false)
	_show_callout("SHUFFLED!", Color(0.18, 0.72, 0.98))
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
			if _is_active(r, c) and int(_grid[r][c]) == best_col:
				targets.append(Vector2i(r, c))
	if not targets.is_empty():
		Sfx.play("rainbow")
		_execute_clear_cells(targets, 0, {})

func _show_callout(txt: String, col: Color) -> void:
	_callout_text = txt
	_callout_col = col
	_callout_timer = 1.05

func _spawn_particles(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(80.0, 260.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -70.0),
			"col": col.lightened(randf_range(0.0, 0.4)),
			"sz": randf_range(4.0, 8.5),
			"life": randf_range(0.32, 0.60),
			"max_life": 0.60,
		})

func _update_hud() -> void:
	if _moves_lbl != null:
		_moves_lbl.text = str(_moves_left)
	if _score_lbl != null:
		_score_lbl.text = "%d/%d" % [_score, _target_score]
	if _bar_fill != null and _bar_track != null:
		var ratio: float = clampf(float(_score) / float(maxi(1, int(_star_thresholds[2]))), 0.0, 1.0)
		var max_w: float = maxf(0.0, (_bar_track.size.x if _bar_track.size.x > 10.0 else 180.0) - 4.0)
		_bar_fill.size.x = max_w * ratio
		_bar_fill.color = Color(0.24, 0.78, 1.0).lerp(Color(1.0, 0.80, 0.16), ratio)
	for i in range(mini(3, _star_lbls.size())):
		var lit: bool = _score >= int(_star_thresholds[i])
		(_star_lbls[i] as Label).add_theme_color_override("font_color", Color(1.0, 0.78, 0.08) if lit else Color(0.80, 0.68, 0.74))
	if _hammer_btn != null:
		_hammer_btn.text = "🔨 ACTIVE" if _hammer_mode else "🔨 HAMMER (%d)" % _hammer_stock
		_hammer_btn.disabled = _hammer_stock <= 0
	if _shuffle_btn != null:
		_shuffle_btn.text = "🔀 SHUFFLE (%d)" % _shuffle_stock
		_shuffle_btn.disabled = _shuffle_stock <= 0
	if _prism_btn != null:
		_prism_btn.text = "🌈 PRISM (%d)" % _prism_stock
		_prism_btn.disabled = _prism_stock <= 0

	if _obj_box != null:
		for ch in _obj_box.get_children():
			ch.queue_free()
		for ci in _collect_targets.keys():
			var need: int = int(_collect_targets[ci])
			var rem: int = maxi(0, need - int(_collect_done.get(ci, 0)))
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 4)
			_obj_box.add_child(hb)
			if int(ci) < _tex_gems.size() and _tex_gems[int(ci)] != null:
				var tr := TextureRect.new()
				tr.texture = _tex_gems[int(ci)] as Texture2D
				tr.custom_minimum_size = Vector2(24, 24)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				hb.add_child(tr)
			hb.add_child(EsportsTheme.make_label("✓" if rem == 0 else str(rem), 16, Color(0.75, 1.0, 0.78) if rem == 0 else Color(1, 1, 1)))
		if _ice_total > 0:
			_obj_box.add_child(EsportsTheme.make_label("❄ %d" % _ice_left if _ice_left > 0 else "❄ ✓", 15, Color(0.82, 0.98, 1.0)))
		if _blocker_total > 0:
			_obj_box.add_child(EsportsTheme.make_label("🌀 %d" % _blocker_left if _blocker_left > 0 else "🌀 ✓", 15, Color(0.95, 0.92, 1.0)))
		if _special_target > 0:
			var s_rem: int = maxi(0, _special_target - _special_done)
			_obj_box.add_child(EsportsTheme.make_label("⚡ %d" % s_rem if s_rem > 0 else "⚡ ✓", 15, Color(1.0, 0.96, 0.62)))

func _draw_board() -> void:
	if _board_canvas == null or _grid.is_empty():
		return
	var br: Rect2 = _board_rect()
	var cw: float = br.size.x / float(_cols)
	var ch: float = br.size.y / float(_rows)
	var shake := Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp)) if _shake_amp > 0.1 else Vector2.ZERO
	var font: Font = ThemeDB.fallback_font

	# 1. Outer slate-blue frame backing untuk sel aktif (membentuk siluet papan berundak rapi
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c):
				continue
			var outer := Rect2(br.position.x + float(c) * cw - 5.0 + shake.x, br.position.y + float(r) * ch - 5.0 + shake.y, cw + 10.0, ch + 10.0)
			_board_canvas.draw_rect(outer, Color(0.18, 0.30, 0.48, 0.94), true)

	# 2. Inner slate-blue glass tiles + Multiplier Spots (x2..x128) + Ice
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c):
				continue
			var cell_r := Rect2(br.position.x + float(c) * cw + 2.0 + shake.x, br.position.y + float(r) * ch + 2.0 + shake.y, cw - 4.0, ch - 4.0)
			var hits: int = int(_spot_hits[r][c])
			var tile_col: Color = Color(0.24, 0.39, 0.58, 0.92) if ((r + c) % 2 == 0) else Color(0.28, 0.44, 0.64, 0.92)
			if hits == 1:
				tile_col = Color(0.38, 0.56, 0.80, 0.95)
			elif hits >= 2:
				var m_cols: Array = [Color(0.26, 0.72, 0.96), Color(0.24, 0.80, 0.52), Color(0.98, 0.74, 0.18), Color(0.98, 0.48, 0.22), Color(0.96, 0.28, 0.62), Color(0.68, 0.38, 0.96), Color(1.0, 0.86, 0.24)]
				tile_col = (m_cols[mini(hits - 2, m_cols.size() - 1)] as Color).darkened(0.25)
			_board_canvas.draw_rect(cell_r, tile_col, true)
			_board_canvas.draw_rect(cell_r, Color(0.55, 0.74, 0.92, 0.38), false, 1.5)

			if hits >= 2:
				var mult_val: int = int(pow(2.0, float(mini(hits - 1, 7))))
				_board_canvas.draw_string(font, cell_r.position + Vector2(4, 15), "x%d" % mult_val, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.96, 0.68))

			if bool(_ice[r][c]):
				_board_canvas.draw_rect(cell_r, Color(0.66, 0.94, 1.0, 0.38), true)
				_board_canvas.draw_rect(cell_r, Color(0.88, 0.99, 1.0, 0.90), false, 2.5)
				_board_canvas.draw_line(cell_r.position + Vector2(6, 6), cell_r.position + Vector2(cell_r.size.x * 0.45, 6), Color(1, 1, 1, 0.8), 2.5)

	# 3. Starburst radial light glows di belakang/tengah ledakan
	for b_v in _bursts:
		var b: Dictionary = b_v as Dictionary
		var a: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var bp: Vector2 = (b["pos"] as Vector2) + shake
		_board_canvas.draw_circle(bp, cw * 0.68 * (1.2 - a * 0.4), Color(1.0, 1.0, 1.0, a * 0.55))
		for k in range(8):
			var ang: float = float(k) * TAU / 8.0 + _t * 2.0
			_board_canvas.draw_line(bp, bp + Vector2(cos(ang), sin(ang)) * cw * 0.72 * a, Color(1.0, 1.0, 1.0, a * 0.75), 3.0 * a)

	# 4. Glossy 3D Glass Gems + Licorice Blockers + Special Overlays (Nova / Pulse / Comet / Prism)
	for r in range(_rows):
		for c in range(_cols):
			if not _is_active(r, c) or int(_grid[r][c]) == -1:
				continue
			var col_i: int = int(_grid[r][c])
			if col_i == -2:
				var bctr: Vector2 = _cell_center(r, c) + shake
				var brect := Rect2(bctr - Vector2(cw * 0.44, ch * 0.44), Vector2(cw * 0.88, ch * 0.88))
				if _tex_blocker != null:
					_board_canvas.draw_texture_rect(_tex_blocker, brect, false, Color(1, 1, 1, 1))
				continue
			var sp: int = int(_specials[r][c])
			var ctr: Vector2 = (_vis_pos[r][c] as Vector2) + shake
			var sc: Vector2 = _vis_scale[r][c] as Vector2
			var is_sel: bool = (_selected == Vector2i(r, c))
			var is_hint: bool = (_hint_pair.size() == 2 and (Vector2i(r, c) == _hint_pair[0] or Vector2i(r, c) == _hint_pair[1]))
			if is_sel:
				sc *= 1.14
				_board_canvas.draw_circle(ctr, cw * 0.46, Color(1.0, 0.96, 0.55, 0.35))
			elif is_hint:
				var pulse: float = 1.0 + sin(_t * 8.0) * 0.10
				sc *= pulse

			var draw_w: float = cw * 0.90 * sc.x
			var draw_h: float = ch * 0.90 * sc.y
			var drect := Rect2(ctr - Vector2(draw_w * 0.5, draw_h * 0.5), Vector2(draw_w, draw_h))

			if sp == SP_PULSE:
				var ring: float = draw_w * (0.56 + 0.05 * sin(_t * 5.0))
				_board_canvas.draw_arc(ctr, ring, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.85), 3.0, true)

			var tex: Texture2D = null
			if sp == SP_PRISM and _tex_rainbow != null:
				tex = _tex_rainbow
			elif sp == SP_COMET and _tex_fish != null:
				tex = _tex_fish
			elif col_i < _tex_gems.size():
				tex = _tex_gems[col_i] as Texture2D

			if tex != null:
				var tint := Color(1, 1, 1, 1)
				if sp == SP_COMET:
					var gc: Color = EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
					tint = gc.lightened(0.28)
				_board_canvas.draw_texture_rect(tex, drect, false, tint)

			if sp == SP_NOVA:
				var arm: float = draw_w * 0.40
				_board_canvas.draw_line(ctr + Vector2(-arm, 0), ctr + Vector2(arm, 0), Color(1.0, 1.0, 1.0, 0.92), 4.0)
				_board_canvas.draw_line(ctr + Vector2(0, -arm), ctr + Vector2(0, arm), Color(1.0, 1.0, 1.0, 0.92), 4.0)

	# 5. Flying Comets + Particles + Floating Popups + Callout
	for f_v in _flying_fish:
		var f: Dictionary = f_v as Dictionary
		var fp: Vector2 = f["pos"] as Vector2
		if _tex_fish != null:
			_board_canvas.draw_texture_rect(_tex_fish, Rect2(fp - Vector2(36, 36), Vector2(72, 72)), false, Color(1, 1, 1, 1))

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
		_board_canvas.draw_string(font, pp + Vector2(-46, 2), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color(0.12, 0.16, 0.32, a * 0.85))
		_board_canvas.draw_string(font, pp + Vector2(-48, 0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, tc)

	if _callout_timer > 0.0 and _callout_text != "":
		var ca: float = clampf(_callout_timer / 0.4, 0.0, 1.0)
		var cc_col: Color = _callout_col
		cc_col.a = ca
		var by: float = br.position.y + br.size.y * 0.48
		_board_canvas.draw_string(font, Vector2(br.position.x + 2, by + 2), _callout_text, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 42, Color(1.0, 1.0, 1.0, ca * 0.9))
		_board_canvas.draw_string(font, Vector2(br.position.x, by), _callout_text, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 42, cc_col)
