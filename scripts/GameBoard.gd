extends Control
# GameBoard.gd — Sugar Gem Rush 3D (Esports 9:16) dengan Real 3D Faceted Diamonds,
# Sistem Geser (Swap Match-3), Auto-Cascade, Multiplier Spots (x2..x128), Special Gems, Ice 3D, & Boosters.

signal back_to_lobby
signal replay_level(level_id: int)
signal next_level(level_id: int)

const SP_NONE: int = 0
const SP_LINE: int = 1
const SP_BOMB: int = 2
const SP_RAINBOW: int = 3
const CELL_PITCH: float = 1.12

var _lv: Dictionary = {}
var _rows: int = 7
var _cols: int = 7
var _num_colors: int = 4
var _moves_left: int = 18
var _score: int = 0
var _target_score: int = 1400
var _star_thresholds: Array = [1400, 2400, 3800]
var _collect_targets: Dictionary = {}
var _collect_done: Dictionary = {}
var _ice_total: int = 0
var _ice_left: int = 0

var _grid: Array = []       # [r][c] = int color (-1 empty)
var _specials: Array = []   # [r][c] = SP_*
var _spot_hits: Array = []  # [r][c] = 0..8
var _ice: Array = []        # [r][c] = bool
var _gem_nodes: Array = []  # [r][c] = Node3D (visual 3D gem)
var _tile_meshes: Array = [] # [r][c] = MeshInstance3D
var _tile_labels: Array = [] # [r][c] = Label3D
var _ice_nodes: Array = []   # [r][c] = MeshInstance3D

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
var _hint_pair: Array = [] # [Vector2i, Vector2i]

var _t: float = 0.0
var _shake_amp: float = 0.0
var _shards: Array = [] # [{node: MeshInstance3D, vel: Vector3, rot: Vector3, life: float}]
var _popups: Array = [] # [{pos: Vector2, text: String, col: Color, life: float, max_life: float}]
var _callout_text: String = ""
var _callout_col: Color = EsportsTheme.GOLD
var _callout_timer: float = 0.0

# 3D Scene nodes
var _vp_container: SubViewportContainer = null
var _vp: SubViewport = null
var _world_root: Node3D = null
var _board_root: Node3D = null
var _gems_root: Node3D = null
var _vfx_root: Node3D = null
var _cam: Camera3D = null
var _cam_base_pos: Vector3 = Vector3.ZERO
var _sel_ring: MeshInstance3D = null
var _key_omni: OmniLight3D = null
var _vfx_overlay: Control = null

# HUD nodes
var _moves_badge: EsportsHudKit.MovesHexBadge = null
var _score_lbl: Label = null
var _bar_track: Panel = null
var _bar_fill: ColorRect = null
var _obj_box: HBoxContainer = null
var _hammer_btn: EsportsHudKit.BoosterChamferButton = null
var _shuffle_btn: EsportsHudKit.BoosterChamferButton = null
var _prism_btn: EsportsHudKit.BoosterChamferButton = null
var _stage_num_lbl: Label = null
var _stage_sub_lbl: Label = null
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
	_selected = Vector2i(-1, -1)
	_drag_cell = Vector2i(-1, -1)
	_idle_time = 0.0
	_hint_pair.clear()
	_popups.clear()
	_clear_shards()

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
	_init_board_data()
	_rebuild_3d_scene()
	_update_hud()
	if _stage_num_lbl != null:
		_stage_num_lbl.text = "STAGE %02d" % int(_lv.get("id", 1))
	if _stage_sub_lbl != null:
		_stage_sub_lbl.text = "« %s »" % String(_lv.get("name", "ARENA"))

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# 1. Top Esports Nav Bar (Hex Pause/Lobi | Chamfer Stage Ribbon | Hex Retry)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(top)

	var back_b := EsportsHudKit.HexIconButton.new()
	back_b.icon_kind = "pause"
	back_b.accent = EsportsTheme.CYAN
	back_b.pressed.connect(func():
		Sfx.play("click")
		back_to_lobby.emit()
	)
	top.add_child(back_b)

	var stage_panel := EsportsHudKit.ChamferPanel.new()
	stage_panel.cut = 14.0
	stage_panel.border_col = EsportsTheme.CYAN
	stage_panel.fill_col = Color(0.03, 0.08, 0.20, 0.90)
	stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_panel.custom_minimum_size = Vector2(0, 58)
	top.add_child(stage_panel)

	var st_vb := VBoxContainer.new()
	st_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	st_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	st_vb.add_theme_constant_override("separation", 0)
	stage_panel.add_child(st_vb)
	_stage_num_lbl = EsportsTheme.make_label("STAGE 01", 21, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	st_vb.add_child(_stage_num_lbl)
	_stage_sub_lbl = EsportsTheme.make_label("« NEON SPARK »", 12, EsportsTheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	st_vb.add_child(_stage_sub_lbl)

	var retry_b := EsportsHudKit.HexIconButton.new()
	retry_b.icon_kind = "retry"
	retry_b.accent = EsportsTheme.CYAN
	retry_b.pressed.connect(func():
		Sfx.play("click")
		replay_level.emit(int(_lv.get("id", 1)))
	)
	top.add_child(retry_b)

	# 2. Telemetry HUD (Hex MOVES Magenta | Chamfer SCORE Cyan + Objectives)
	var hud_row := HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 10)
	hud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(hud_row)

	_moves_badge = EsportsHudKit.MovesHexBadge.new()
	hud_row.add_child(_moves_badge)

	var score_panel := EsportsHudKit.ChamferPanel.new()
	score_panel.cut = 16.0
	score_panel.border_col = EsportsTheme.CYAN
	score_panel.fill_col = Color(0.03, 0.075, 0.19, 0.88)
	score_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_panel.custom_minimum_size = Vector2(0, 84)
	hud_row.add_child(score_panel)

	var sc_m := MarginContainer.new()
	sc_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc_m.add_theme_constant_override("margin_left", 18)
	sc_m.add_theme_constant_override("margin_right", 18)
	sc_m.add_theme_constant_override("margin_top", 10)
	sc_m.add_theme_constant_override("margin_bottom", 10)
	score_panel.add_child(sc_m)

	var sc_vb := VBoxContainer.new()
	sc_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_vb.add_theme_constant_override("separation", 6)
	sc_m.add_child(sc_vb)

	var sc_row := HBoxContainer.new()
	sc_vb.add_child(sc_row)
	var sc_tag := EsportsTheme.make_label("SCORE", 15, EsportsTheme.CYAN)
	sc_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_row.add_child(sc_tag)
	_score_lbl = EsportsTheme.make_label("0 / 1400", 19, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	sc_row.add_child(_score_lbl)

	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(0, 14)
	_bar_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_track.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, Color(0.14, 0.90, 1.0, 0.65), 7, 2, 0.0, 0.0))
	sc_vb.add_child(_bar_track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = EsportsTheme.CYAN
	_bar_fill.position = Vector2(3, 3)
	_bar_fill.size = Vector2(0, 8)
	_bar_track.add_child(_bar_fill)

	_obj_box = HBoxContainer.new()
	_obj_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_obj_box.add_theme_constant_override("separation", 10)
	root.add_child(_obj_box)

	# 3. Real 3D SubViewport Board Container berbingkai Chamfered Neon Cyan
	var board_frame := EsportsHudKit.ChamferPanel.new()
	board_frame.cut = 22.0
	board_frame.border_col = EsportsTheme.CYAN
	board_frame.fill_col = Color(0.02, 0.045, 0.12, 0.72)
	board_frame.side_accents = true
	board_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(board_frame)

	var stage_m := MarginContainer.new()
	stage_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_m.add_theme_constant_override("margin_left", 10)
	stage_m.add_theme_constant_override("margin_right", 10)
	stage_m.add_theme_constant_override("margin_top", 10)
	stage_m.add_theme_constant_override("margin_bottom", 10)
	board_frame.add_child(stage_m)

	var stage_holder := Control.new()
	stage_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_holder.clip_contents = true
	stage_m.add_child(stage_holder)

	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_vp_container.connect("gui_input", Callable(self, "_on_board_input"))
	stage_holder.add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_vp)

	_setup_3d_world()

	_vfx_overlay = Control.new()
	_vfx_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vfx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vfx_overlay.connect("draw", Callable(self, "_draw_vfx_overlay"))
	stage_holder.add_child(_vfx_overlay)

	# 4. Bottom Booster Bar (3 Chamfered Neon Buttons persis target UI)
	var dhb := HBoxContainer.new()
	dhb.alignment = BoxContainer.ALIGNMENT_CENTER
	dhb.add_theme_constant_override("separation", 8)
	root.add_child(dhb)

	_hammer_btn = EsportsHudKit.BoosterChamferButton.new()
	_hammer_btn.booster_title = "HAMMER"
	_hammer_btn.booster_kind = "hammer"
	_hammer_btn.accent = EsportsTheme.MAGENTA
	_hammer_btn.pressed.connect(func(): _on_booster_hammer())
	dhb.add_child(_hammer_btn)

	_shuffle_btn = EsportsHudKit.BoosterChamferButton.new()
	_shuffle_btn.booster_title = "SHUFFLE"
	_shuffle_btn.booster_kind = "shuffle"
	_shuffle_btn.accent = EsportsTheme.CYAN
	_shuffle_btn.pressed.connect(func(): _on_booster_shuffle())
	dhb.add_child(_shuffle_btn)

	_prism_btn = EsportsHudKit.BoosterChamferButton.new()
	_prism_btn.booster_title = "PRISM"
	_prism_btn.booster_kind = "prism"
	_prism_btn.accent = EsportsTheme.GOLD
	_prism_btn.pressed.connect(func(): _on_booster_prism())
	dhb.add_child(_prism_btn)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.z_index = 40
	add_child(_modal_layer)

func _setup_3d_world() -> void:
	_world_root = Node3D.new()
	_vp.add_child(_world_root)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.52, 0.85)
	env.ambient_light_energy = 0.30
	we.environment = env
	_world_root.add_child(we)

	# Key Light 3D (sudut tajam kiri-atas untuk kilau facet berlian kontras tinggi)
	var key_l := DirectionalLight3D.new()
	key_l.light_color = Color(1.0, 0.98, 0.95)
	key_l.light_energy = 1.65
	key_l.rotation_degrees = Vector3(-46.0, 34.0, 0.0)
	_world_root.add_child(key_l)

	# Rim Light Cyan dari kanan-bawah untuk aksen Esports 3D
	var rim_l := DirectionalLight3D.new()
	rim_l.light_color = Color(0.24, 0.86, 1.0)
	rim_l.light_energy = 0.65
	rim_l.rotation_degrees = Vector3(-24.0, -142.0, 0.0)
	_world_root.add_child(rim_l)

	# Dynamic OmniLight bergerak perlahan di atas papan untuk kilau specular hidup
	_key_omni = OmniLight3D.new()
	_key_omni.light_color = Color(1.0, 0.92, 0.98)
	_key_omni.light_energy = 2.6
	_key_omni.omni_range = 18.0
	_key_omni.position = Vector3(0.0, 4.5, 2.0)
	_world_root.add_child(_key_omni)

	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.fov = 38.0
	_cam.near = 0.1
	_cam.far = 120.0
	_cam.current = true
	_world_root.add_child(_cam)

	_board_root = Node3D.new()
	_world_root.add_child(_board_root)
	_gems_root = Node3D.new()
	_world_root.add_child(_gems_root)
	_vfx_root = Node3D.new()
	_world_root.add_child(_vfx_root)

	# Selection Ring 3D neon emas
	_sel_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.52
	tm.rings = 16
	tm.ring_segments = 8
	_sel_ring.mesh = tm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = EsportsTheme.GOLD
	sm.emission_enabled = true
	sm.emission = EsportsTheme.GOLD
	sm.emission_energy_multiplier = 1.6
	_sel_ring.material_override = sm
	_sel_ring.visible = false
	_world_root.add_child(_sel_ring)

func _cell_to_world(r: int, c: int, y_h: float = 0.0) -> Vector3:
	var x: float = (float(c) - float(_cols - 1) * 0.5) * CELL_PITCH
	var z: float = (float(r) - float(_rows - 1) * 0.5) * CELL_PITCH
	return Vector3(x, y_h, z)

func _init_board_data() -> void:
	_grid.clear()
	_specials.clear()
	_spot_hits.clear()
	_ice.clear()
	for r in range(_rows):
		var gr: Array = []
		var sr: Array = []
		var hr: Array = []
		var ir: Array = []
		for c in range(_cols):
			# Hindari match-3 otomatis saat spawn awal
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
			sr.append(SP_NONE)
			hr.append(0)
			ir.append(false)
		_grid.append(gr)
		_specials.append(sr)
		_spot_hits.append(hr)
		_ice.append(ir)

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

	_ensure_valid_swap(false)

func _rebuild_3d_scene() -> void:
	for ch in _board_root.get_children():
		ch.queue_free()
	for ch in _gems_root.get_children():
		ch.queue_free()
	_gem_nodes.clear()
	_tile_meshes.clear()
	_tile_labels.clear()
	_ice_nodes.clear()

	# Posisi kamera 3D KEEP_WIDTH: seluruh kolom (7x7 / 8x8) dijamin 100% muat penuh tanpa terpotong kiri-kanan!
	var half_w: float = (float(_cols) * CELL_PITCH + 0.92) * 0.5
	var dist: float = half_w / tan(deg_to_rad(_cam.fov * 0.5))
	_cam_base_pos = Vector3(0.0, dist * 0.97, dist * 0.22)
	_cam.position = _cam_base_pos
	_cam.look_at(Vector3(0.0, -0.10, 0.12), Vector3.UP)

	# Basis papan esports 3D (bingkai neon berketebalan)
	var base_mi := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(float(_cols) * CELL_PITCH + 0.55, 0.38, float(_rows) * CELL_PITCH + 0.55)
	base_mi.mesh = base_box
	base_mi.position = Vector3(0.0, -0.42, 0.0)
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.04, 0.08, 0.18)
	base_mat.metallic = 0.55
	base_mat.roughness = 0.28
	base_mat.emission_enabled = true
	base_mat.emission = Color(0.06, 0.28, 0.52)
	base_mat.emission_energy_multiplier = 0.35
	base_mi.material_override = base_mat
	_board_root.add_child(base_mi)

	# Ubin 3D per sel + Label3D multiplier + blok Es 3D + Berlian 3D
	var tile_box := BoxMesh.new()
	tile_box.size = Vector3(CELL_PITCH - 0.10, 0.16, CELL_PITCH - 0.10)
	var ice_box := BoxMesh.new()
	ice_box.size = Vector3(CELL_PITCH - 0.12, 0.78, CELL_PITCH - 0.12)
	var ice_mat: StandardMaterial3D = GemMesh3D.make_ice_material()

	for r in range(_rows):
		var tm_row: Array = []
		var tl_row: Array = []
		var ic_row: Array = []
		var gn_row: Array = []
		for c in range(_cols):
			var wp: Vector3 = _cell_to_world(r, c, -0.18)
			var tmi := MeshInstance3D.new()
			tmi.mesh = tile_box
			tmi.position = wp
			tmi.material_override = _make_tile_material(r, c, 0)
			_board_root.add_child(tmi)
			tm_row.append(tmi)

			var lbl := Label3D.new()
			lbl.text = ""
			lbl.font_size = 54
			lbl.pixel_size = 0.0055
			lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			lbl.position = Vector3(wp.x, -0.08, wp.z)
			lbl.modulate = EsportsTheme.GOLD
			lbl.outline_size = 8
			lbl.outline_modulate = Color(0.02, 0.04, 0.10)
			_board_root.add_child(lbl)
			tl_row.append(lbl)

			var imi := MeshInstance3D.new()
			imi.mesh = ice_box
			imi.position = _cell_to_world(r, c, 0.36)
			imi.material_override = ice_mat
			imi.visible = bool(_ice[r][c])
			_board_root.add_child(imi)
			ic_row.append(imi)

			var gn: Node3D = _create_gem_node(int(_grid[r][c]), int(_specials[r][c]))
			gn.position = _cell_to_world(r, c, 0.42) + Vector3(0.0, 0.0, -float(_rows - r) * 0.45)
			gn.set_meta("target_pos", _cell_to_world(r, c, 0.42))
			gn.set_meta("phase", randf_range(0.0, TAU))
			_gems_root.add_child(gn)
			gn_row.append(gn)
		_tile_meshes.append(tm_row)
		_tile_labels.append(tl_row)
		_ice_nodes.append(ic_row)
		_gem_nodes.append(gn_row)

func _make_tile_material(r: int, c: int, hits: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.metallic = 0.30
	mat.roughness = 0.32
	if hits == 0:
		mat.albedo_color = Color(0.07, 0.12, 0.26) if ((r + c) % 2 == 0) else Color(0.095, 0.15, 0.31)
	elif hits == 1:
		mat.albedo_color = Color(0.14, 0.34, 0.62)
		mat.emission_enabled = true
		mat.emission = EsportsTheme.CYAN
		mat.emission_energy_multiplier = 0.35
	else:
		var m_cols: Array = [EsportsTheme.CYAN, EsportsTheme.EMERALD, EsportsTheme.GOLD, Color(1.0, 0.52, 0.18), EsportsTheme.MAGENTA, EsportsTheme.VIOLET, Color(1.0, 0.96, 0.45)]
		var mc: Color = m_cols[mini(hits - 2, m_cols.size() - 1)] as Color
		mat.albedo_color = mc.darkened(0.35)
		mat.emission_enabled = true
		mat.emission = mc
		mat.emission_energy_multiplier = 0.85
	return mat

func _refresh_tile_visual(r: int, c: int) -> void:
	var hits: int = int(_spot_hits[r][c])
	var tmi: MeshInstance3D = _tile_meshes[r][c] as MeshInstance3D
	if tmi != null:
		tmi.material_override = _make_tile_material(r, c, hits)
	var lbl: Label3D = _tile_labels[r][c] as Label3D
	if lbl != null:
		lbl.text = ("x%d" % int(pow(2.0, float(mini(hits - 1, 7))))) if hits >= 2 else ""

func _create_gem_node(col_i: int, sp: int) -> Node3D:
	var holder := Node3D.new()
	var mi := MeshInstance3D.new()
	var gcol: Color = EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color
	if sp == SP_RAINBOW:
		mi.mesh = GemMesh3D.get_prism_mesh()
		mi.material_override = GemMesh3D.make_gem_material(Color(1.0, 0.85, 0.35), true)
	else:
		mi.mesh = GemMesh3D.get_gem_mesh(col_i)
		mi.material_override = GemMesh3D.make_gem_material(gcol, false)
	mi.name = "GemMesh"
	holder.add_child(mi)

	if sp == SP_LINE or sp == SP_BOMB or sp == SP_RAINBOW:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.40
		tm.outer_radius = 0.47
		tm.rings = 16
		tm.ring_segments = 6
		ring.mesh = tm
		var rm := StandardMaterial3D.new()
		var rcol: Color = Color(1.0, 1.0, 1.0) if sp == SP_LINE else (EsportsTheme.GOLD if sp == SP_BOMB else EsportsTheme.CYAN)
		rm.albedo_color = rcol
		rm.emission_enabled = true
		rm.emission = rcol
		rm.emission_energy_multiplier = 1.6
		ring.material_override = rm
		ring.name = "SpRing"
		holder.add_child(ring)

	holder.set_meta("color_id", col_i)
	holder.set_meta("special", sp)
	holder.set_meta("phase", randf_range(0.0, TAU))
	return holder

func _process(delta: float) -> void:
	_t += delta
	if _shake_amp > 0.01:
		_shake_amp = maxf(0.0, _shake_amp - delta * 2.4)
		if _cam != null:
			_cam.position = _cam_base_pos + Vector3(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp), 0.0)
	elif _cam != null:
		_cam.position = _cam.position.lerp(_cam_base_pos, minf(1.0, delta * 12.0))

	if _key_omni != null:
		_key_omni.position = Vector3(sin(_t * 0.9) * 3.2, 4.8, cos(_t * 0.7) * 2.6 + 1.2)

	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)

	# Auto-hint setelah 4 detik diam
	if not _busy and not _game_ended:
		_idle_time += delta
		if _idle_time >= 4.0 and _hint_pair.is_empty():
			_hint_pair = _find_any_valid_swap()
	else:
		_idle_time = 0.0

	# Animasi rotasi 3D, mengambang, lerp posisi, hint pulse, & rainbow hue
	for r in range(_rows):
		if r >= _gem_nodes.size():
			break
		for c in range(_cols):
			var gn: Node3D = _gem_nodes[r][c] as Node3D
			if gn == null or not is_instance_valid(gn):
				continue
			var tp: Vector3 = gn.get_meta("target_pos", _cell_to_world(r, c, 0.42)) as Vector3
			var is_sel: bool = (_selected == Vector2i(r, c))
			var ph: float = float(gn.get_meta("phase", 0.0))
			var bob: float = sin(_t * 2.6 + ph) * 0.045 + (0.24 if is_sel else 0.0)
			var desired := Vector3(tp.x, tp.y + bob, tp.z)
			gn.position = gn.position.lerp(desired, minf(1.0, delta * 16.0))
			gn.rotation.x = deg_to_rad(8.0)
			gn.rotation.y += delta * (1.8 if is_sel else 0.65)

			var is_hint: bool = (_hint_pair.size() == 2 and (Vector2i(r, c) == _hint_pair[0] or Vector2i(r, c) == _hint_pair[1]))
			var target_sc: float = 1.18 if is_sel else (1.0 + sin(_t * 7.5) * 0.11 if is_hint else 1.0)
			gn.scale = gn.scale.lerp(Vector3.ONE * target_sc, minf(1.0, delta * 14.0))

			var sp: int = int(gn.get_meta("special", SP_NONE))
			if sp != SP_NONE:
				var ring: Node3D = gn.get_node_or_null("SpRing") as Node3D
				if ring != null:
					ring.rotation.x += delta * 2.8
					ring.rotation.z += delta * 1.9
			if sp == SP_RAINBOW:
				var mi: MeshInstance3D = gn.get_node_or_null("GemMesh") as MeshInstance3D
				if mi != null and mi.material_override is StandardMaterial3D:
					var rc: Color = Color.from_hsv(fmod(_t * 0.45, 1.0), 0.85, 1.0)
					(mi.material_override as StandardMaterial3D).albedo_color = rc
					(mi.material_override as StandardMaterial3D).emission = rc

	if _sel_ring != null:
		if _selected.x >= 0 and not _busy:
			_sel_ring.visible = true
			_sel_ring.position = _cell_to_world(_selected.x, _selected.y, 0.05)
			_sel_ring.rotation.y += delta * 2.6
		else:
			_sel_ring.visible = false

	# Update 3D Shards
	var keep_s: Array = []
	for sh_v in _shards:
		var sh: Dictionary = sh_v as Dictionary
		sh["life"] = float(sh["life"]) - delta
		var nd: MeshInstance3D = sh["node"] as MeshInstance3D
		if float(sh["life"]) > 0.0 and nd != null and is_instance_valid(nd):
			var vel: Vector3 = sh["vel"] as Vector3
			vel.y -= 13.5 * delta
			sh["vel"] = vel
			nd.position += vel * delta
			nd.rotation += (sh["rot"] as Vector3) * delta
			nd.scale = Vector3.ONE * clampf(float(sh["life"]) / 0.55, 0.05, 1.0)
			keep_s.append(sh)
		elif nd != null and is_instance_valid(nd):
			nd.queue_free()
	_shards = keep_s

	# Update 2D Popups
	var keep_p: Array = []
	for pop_v in _popups:
		var po: Dictionary = pop_v as Dictionary
		po["life"] = float(po["life"]) - delta
		if float(po["life"]) > 0.0:
			po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -54.0 * delta)
			keep_p.append(po)
	_popups = keep_p

	if _vfx_overlay != null:
		_vfx_overlay.queue_redraw()

func _screen_to_cell(local_pos: Vector2) -> Vector2i:
	if _cam == null or _vp_container == null or _vp == null:
		return Vector2i(-1, -1)
	var vp_sz: Vector2 = Vector2(_vp.size)
	var ctr_sz: Vector2 = _vp_container.size
	if ctr_sz.x <= 1.0 or ctr_sz.y <= 1.0:
		return Vector2i(-1, -1)
	var vp_pos := Vector2(local_pos.x * vp_sz.x / ctr_sz.x, local_pos.y * vp_sz.y / ctr_sz.y)
	var ray_o: Vector3 = _cam.project_ray_origin(vp_pos)
	var ray_d: Vector3 = _cam.project_ray_normal(vp_pos)
	if absf(ray_d.y) < 0.001:
		return Vector2i(-1, -1)
	var hit_t: float = (0.35 - ray_o.y) / ray_d.y
	if hit_t <= 0.0:
		return Vector2i(-1, -1)
	var hit: Vector3 = ray_o + ray_d * hit_t
	var c: int = int(floorf(hit.x / CELL_PITCH + float(_cols) * 0.5))
	var r: int = int(floorf(hit.z / CELL_PITCH + float(_rows) * 0.5))
	if r < 0 or r >= _rows or c < 0 or c >= _cols:
		return Vector2i(-1, -1)
	return Vector2i(r, c)

func _world_to_overlay(wp: Vector3) -> Vector2:
	if _cam == null or _vp == null or _vp_container == null:
		return Vector2(320, 320)
	var sp: Vector2 = _cam.unproject_position(wp)
	var vp_sz: Vector2 = Vector2(_vp.size)
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return sp
	return Vector2(sp.x * _vp_container.size.x / vp_sz.x, sp.y * _vp_container.size.y / vp_sz.y)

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

	# Mulai tracking swipe dari sel ini
	_drag_cell = cell
	_drag_start_pos = pos
	_drag_swapped = false

	# Tap-to-swap jika sudah ada sel terpilih yang bersebelahan
	if _selected.x >= 0:
		var dist_m: int = absi(_selected.x - cell.x) + absi(_selected.y - cell.y)
		if dist_m == 1:
			var a: Vector2i = _selected
			_selected = Vector2i(-1, -1)
			_drag_swapped = true
			_try_swap(a, cell)
			return
		elif _selected == cell:
			# Tap ulang pada Special Gem langsung aktifkan!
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

func _handle_drag(pos: Vector2) -> void:
	var delta_p: Vector2 = pos - _drag_start_pos
	if delta_p.length() < 22.0:
		return
	var dir := Vector2i.ZERO
	if absf(delta_p.x) > absf(delta_p.y):
		dir = Vector2i(0, 1 if delta_p.x > 0.0 else -1)
	else:
		dir = Vector2i(1 if delta_p.y > 0.0 else -1, 0)
	var target: Vector2i = _drag_cell + dir
	_drag_swapped = true
	_selected = Vector2i(-1, -1)
	if target.x >= 0 and target.x < _rows and target.y >= 0 and target.y < _cols:
		_try_swap(_drag_cell, target)

func _swap_cells_internal(a: Vector2i, b: Vector2i) -> void:
	var tmp_c: int = int(_grid[a.x][a.y])
	_grid[a.x][a.y] = _grid[b.x][b.y]
	_grid[b.x][b.y] = tmp_c

	var tmp_s: int = int(_specials[a.x][a.y])
	_specials[a.x][a.y] = _specials[b.x][b.y]
	_specials[b.x][b.y] = tmp_s

	var tmp_n: Node3D = _gem_nodes[a.x][a.y] as Node3D
	_gem_nodes[a.x][a.y] = _gem_nodes[b.x][b.y]
	_gem_nodes[b.x][b.y] = tmp_n

	if _gem_nodes[a.x][a.y] != null:
		(_gem_nodes[a.x][a.y] as Node3D).set_meta("target_pos", _cell_to_world(a.x, a.y, 0.42))
	if _gem_nodes[b.x][b.y] != null:
		(_gem_nodes[b.x][b.y] as Node3D).set_meta("target_pos", _cell_to_world(b.x, b.y, 0.42))

func _try_swap(a: Vector2i, b: Vector2i) -> void:
	if _busy or _game_ended:
		return
	_busy = true
	Sfx.play("click", -4.0)
	_swap_cells_internal(a, b)
	await get_tree().create_timer(0.16).timeout
	if not is_inside_tree():
		return

	var sp_a: int = int(_specials[a.x][a.y])
	var sp_b: int = int(_specials[b.x][b.y])

	# Rainbow Prism swap dengan warna apa pun!
	if sp_a == SP_RAINBOW or sp_b == SP_RAINBOW:
		_moves_left = maxi(0, _moves_left - 1)
		_update_hud()
		var target_col: int = int(_grid[b.x][b.y]) if sp_a == SP_RAINBOW else int(_grid[a.x][a.y])
		var cells: Array = [a, b]
		for r in range(_rows):
			for c in range(_cols):
				if int(_grid[r][c]) == target_col:
					cells.append(Vector2i(r, c))
		_specials[a.x][a.y] = SP_NONE
		_specials[b.x][b.y] = SP_NONE
		Sfx.play("rainbow")
		_shake_amp = 0.24
		_show_callout("PRISM SWAP!", EsportsTheme.GOLD)
		await _execute_clear_cells(cells, 0, {})
		return

	# Dua Special Gem saling ditukar -> Mega Combo!
	if sp_a != SP_NONE and sp_b != SP_NONE:
		_moves_left = maxi(0, _moves_left - 1)
		_update_hud()
		await _execute_clear_cells([a, b], 0, {})
		return

	var match_info: Dictionary = _find_all_matches(a, b)
	var matched: Array = match_info["cells"] as Array
	if matched.is_empty():
		# Swap tidak cocok -> animasi balik (bounce back), tidak kurangi moves!
		Sfx.play("error", -5.0)
		_swap_cells_internal(a, b)
		await get_tree().create_timer(0.15).timeout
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

	# Scan horizontal
	for r in range(_rows):
		var c: int = 0
		while c < _cols:
			var col: int = int(_grid[r][c])
			if col < 0:
				c += 1
				continue
			var run: Array = [Vector2i(r, c)]
			var nc: int = c + 1
			while nc < _cols and int(_grid[r][nc]) == col:
				run.append(Vector2i(r, nc))
				nc += 1
			if run.size() >= 3:
				var idx: int = h_runs.size()
				h_runs.append({"cells": run, "color": col})
				for p in run:
					cell_to_h[p] = idx
			c = nc

	# Scan vertikal
	for c in range(_cols):
		var r: int = 0
		while r < _rows:
			var col: int = int(_grid[r][c])
			if col < 0:
				r += 1
				continue
			var run: Array = [Vector2i(r, c)]
			var nr: int = r + 1
			while nr < _rows and int(_grid[nr][c]) == col:
				run.append(Vector2i(nr, c))
				nr += 1
			if run.size() >= 3:
				var idx: int = v_runs.size()
				v_runs.append({"cells": run, "color": col})
				for p in run:
					cell_to_v[p] = idx
			r = nr

	var all_cells: Dictionary = {}
	var spawns: Dictionary = {} # Vector2i -> {sp: int, color: int}

	# Cek perpotongan L / T -> Crystal Bomb
	for p_v in cell_to_h.keys():
		var p: Vector2i = p_v as Vector2i
		if cell_to_v.has(p):
			var col: int = int(_grid[p.x][p.y])
			spawns[p] = {"sp": SP_BOMB, "color": col}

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
				spawns[sp_pos] = {"sp": SP_RAINBOW if rcells.size() >= 5 else SP_LINE, "color": col}

	return {"cells": all_cells.keys(), "spawns": spawns}

func _execute_clear_cells(initial_cells: Array, combo_idx: int, spawns: Dictionary) -> void:
	_busy = true
	var to_clear: Dictionary = {}
	var queue: Array = []
	for p_v in initial_cells:
		var p: Vector2i = p_v as Vector2i
		if not to_clear.has(p):
			to_clear[p] = true
			queue.append(p)

	var triggered_sp: int = SP_NONE
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front() as Vector2i
		var sp: int = int(_specials[cur.x][cur.y])
		if sp == SP_NONE:
			continue
		triggered_sp = maxi(triggered_sp, sp)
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

	var cleared_list: Array = to_clear.keys()
	var total_mult: int = 0
	var world_sum: Vector3 = Vector3.ZERO
	for p_v in cleared_list:
		var p: Vector2i = p_v as Vector2i
		var col_i: int = int(_grid[p.x][p.y])
		if col_i >= 0 and _collect_targets.has(col_i):
			_collect_done[col_i] = int(_collect_done.get(col_i, 0)) + 1
		var hits: int = int(_spot_hits[p.x][p.y])
		if hits >= 2:
			total_mult += int(pow(2.0, float(mini(hits - 1, 7))))
		_spot_hits[p.x][p.y] = mini(hits + 1, 8)
		_refresh_tile_visual(p.x, p.y)

		var wp: Vector3 = _cell_to_world(p.x, p.y, 0.42)
		world_sum += wp
		var gcol: Color = (EsportsTheme.GEM_COLORS[clampi(col_i, 0, EsportsTheme.GEM_COLORS.size() - 1)] as Color) if col_i >= 0 else EsportsTheme.GOLD
		_spawn_3d_shards(wp, gcol, 5 if cleared_list.size() < 8 else 3)

		var gn: Node3D = _gem_nodes[p.x][p.y] as Node3D
		if gn != null and is_instance_valid(gn):
			gn.queue_free()
		_gem_nodes[p.x][p.y] = null
		_grid[p.x][p.y] = -1
		_specials[p.x][p.y] = SP_NONE

	# Pecahkan Es di sel yang pecah atau bertetangga langsung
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
				var imi: MeshInstance3D = _ice_nodes[nr][nc] as MeshInstance3D
				if imi != null:
					imi.visible = false
				_spawn_3d_shards(_cell_to_world(nr, nc, 0.42), Color(0.68, 0.96, 1.0), 6)

	# Spawn Special Gems 3D hasil match-4 / L-T / match-5
	for sp_pos_v in spawns.keys():
		var sp_pos: Vector2i = sp_pos_v as Vector2i
		var sd: Dictionary = spawns[sp_pos_v] as Dictionary
		var col_s: int = int(sd["color"])
		var sp_t: int = int(sd["sp"])
		_grid[sp_pos.x][sp_pos.y] = col_s
		_specials[sp_pos.x][sp_pos.y] = sp_t
		var new_gn: Node3D = _create_gem_node(col_s, sp_t)
		new_gn.position = _cell_to_world(sp_pos.x, sp_pos.y, 0.65)
		new_gn.scale = Vector3.ONE * 1.45
		new_gn.set_meta("target_pos", _cell_to_world(sp_pos.x, sp_pos.y, 0.42))
		_gems_root.add_child(new_gn)
		_gem_nodes[sp_pos.x][sp_pos.y] = new_gn

	var eff_mult: int = maxi(1, total_mult)
	var gained: int = cleared_list.size() * 45 * eff_mult * (combo_idx + 1)
	_score += gained

	var avg_wp: Vector3 = world_sum / float(maxi(1, cleared_list.size()))
	var screen_p: Vector2 = _world_to_overlay(avg_wp)
	var pop_txt: String = "+%d" % gained if eff_mult <= 1 else "+%d  x%d!" % [gained, eff_mult]
	_popups.append({"pos": screen_p, "text": pop_txt, "col": EsportsTheme.GOLD if eff_mult >= 2 else EsportsTheme.TEXT_MAIN, "life": 0.9, "max_life": 0.9})

	if triggered_sp == SP_RAINBOW:
		Sfx.play("rainbow")
		_shake_amp = 0.24
		_show_callout("PRISM NOVA!", EsportsTheme.GOLD)
	elif triggered_sp == SP_BOMB:
		Sfx.play("bomb")
		_shake_amp = 0.22
		_show_callout("CRYSTAL BOMB!", EsportsTheme.MAGENTA)
	elif triggered_sp == SP_LINE:
		Sfx.play("laser")
		_shake_amp = 0.16
		_show_callout("LINE BLAST!", EsportsTheme.CYAN)
	else:
		Sfx.play_combo_pop(combo_idx)
		if eff_mult >= 8 or combo_idx >= 3:
			_shake_amp = 0.18
			_show_callout("MEGA RUSH x%d!" % maxi(eff_mult, combo_idx + 1), EsportsTheme.GOLD)
		elif eff_mult >= 2 or combo_idx >= 1:
			_show_callout("COMBO x%d!" % maxi(eff_mult, combo_idx + 1), EsportsTheme.CYAN)

	_update_hud()
	await get_tree().create_timer(0.14).timeout
	if not is_inside_tree():
		return

	_apply_gravity_and_refill_3d()
	await get_tree().create_timer(0.24).timeout
	if not is_inside_tree():
		return

	# Auto-cascade Match-3+ berantai setelah jatuh!
	var next_m: Dictionary = _find_all_matches()
	var next_cells: Array = next_m["cells"] as Array
	if not next_cells.is_empty():
		await _execute_clear_cells(next_cells, combo_idx + 1, next_m["spawns"] as Dictionary)
		return

	_ensure_valid_swap(true)
	_busy = false
	_check_end_state()

func _apply_gravity_and_refill_3d() -> void:
	for c in range(_cols):
		var write_r: int = _rows - 1
		for r in range(_rows - 1, -1, -1):
			if int(_grid[r][c]) >= 0:
				if write_r != r:
					_grid[write_r][c] = _grid[r][c]
					_specials[write_r][c] = _specials[r][c]
					_gem_nodes[write_r][c] = _gem_nodes[r][c]
					if _gem_nodes[write_r][c] != null:
						(_gem_nodes[write_r][c] as Node3D).set_meta("target_pos", _cell_to_world(write_r, c, 0.42))
					_grid[r][c] = -1
					_specials[r][c] = SP_NONE
					_gem_nodes[r][c] = null
				write_r -= 1
		var drop_i: int = 1
		while write_r >= 0:
			var col_new: int = randi() % _num_colors
			_grid[write_r][c] = col_new
			_specials[write_r][c] = SP_NONE
			var gn: Node3D = _create_gem_node(col_new, SP_NONE)
			var tp: Vector3 = _cell_to_world(write_r, c, 0.42)
			gn.position = Vector3(tp.x, 0.65, tp.z - float(drop_i) * CELL_PITCH - 1.4)
			gn.scale = Vector3.ONE * 0.72
			gn.set_meta("target_pos", tp)
			_gems_root.add_child(gn)
			_gem_nodes[write_r][c] = gn
			drop_i += 1
			write_r -= 1

func _find_any_valid_swap() -> Array:
	for r in range(_rows):
		for c in range(_cols):
			if int(_specials[r][c]) == SP_RAINBOW:
				if c + 1 < _cols:
					return [Vector2i(r, c), Vector2i(r, c + 1)]
				elif r + 1 < _rows:
					return [Vector2i(r, c), Vector2i(r + 1, c)]
			for d in [Vector2i(0, 1), Vector2i(1, 0)]:
				var nr: int = r + d.x
				var nc: int = c + d.y
				if nr >= _rows or nc >= _cols:
					continue
				if int(_grid[r][c]) == int(_grid[nr][nc]):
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
				if int(_specials[r][c]) == SP_NONE:
					_grid[r][c] = randi() % _num_colors
	if tries > 0:
		_sync_all_gem_meshes()
		if show_banner:
			_show_callout("AUTO SHUFFLE!", EsportsTheme.CYAN)

func _sync_all_gem_meshes() -> void:
	for r in range(_rows):
		for c in range(_cols):
			var old: Node3D = _gem_nodes[r][c] as Node3D
			if old != null and is_instance_valid(old):
				old.queue_free()
			var gn: Node3D = _create_gem_node(int(_grid[r][c]), int(_specials[r][c]))
			var tp: Vector3 = _cell_to_world(r, c, 0.42)
			gn.position = tp + Vector3(0.0, 0.6, 0.0)
			gn.scale = Vector3.ONE * 0.65
			gn.set_meta("target_pos", tp)
			_gems_root.add_child(gn)
			_gem_nodes[r][c] = gn

func _spawn_3d_shards(wp: Vector3, col: Color, count: int) -> void:
	var smesh := BoxMesh.new()
	smesh.size = Vector3(0.18, 0.18, 0.18)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = col.lightened(0.25)
	smat.emission_enabled = true
	smat.emission = col
	smat.emission_energy_multiplier = 1.2
	for i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = smesh
		mi.material_override = smat
		mi.position = wp
		_vfx_root.add_child(mi)
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(1.6, 4.2)
		_shards.append({
			"node": mi,
			"vel": Vector3(cos(ang) * spd, randf_range(2.8, 5.6), sin(ang) * spd),
			"rot": Vector3(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
			"life": randf_range(0.35, 0.58),
		})

func _clear_shards() -> void:
	for sh_v in _shards:
		var nd: Node3D = (sh_v as Dictionary).get("node", null) as Node3D
		if nd != null and is_instance_valid(nd):
			nd.queue_free()
	_shards.clear()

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
	if _score < _target_score or _ice_left > 0:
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
		for i in range(6):
			_spawn_3d_shards(Vector3(randf_range(-3.0, 3.0), 1.0, randf_range(-3.0, 3.0)), EsportsTheme.GEM_COLORS[i % EsportsTheme.GEM_COLORS.size()] as Color, 12)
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
		vb.add_child(EsportsTheme.make_label("Geser 2 berlian untuk membentuk 3+ segaris & picu combo!", 14, EsportsTheme.TEXT_SUB, HORIZONTAL_ALIGNMENT_CENTER))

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
	_ensure_valid_swap(false)
	_sync_all_gem_meshes()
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
		_shake_amp = 0.22
		_execute_clear_cells(targets, 0, {})

func _show_callout(txt: String, col: Color) -> void:
	_callout_text = txt
	_callout_col = col
	_callout_timer = 1.05

func _update_hud() -> void:
	if _moves_badge != null:
		_moves_badge.set_moves(_moves_left)
	if _score_lbl != null:
		_score_lbl.text = "%d / %d" % [_score, _target_score]
	if _bar_fill != null and _bar_track != null:
		var ratio: float = clampf(float(_score) / float(maxi(1, int(_star_thresholds[2]))), 0.0, 1.0)
		var max_w: float = maxf(0.0, (_bar_track.size.x if _bar_track.size.x > 10.0 else 360.0) - 6.0)
		_bar_fill.size.x = max_w * ratio
		_bar_fill.color = EsportsTheme.CYAN.lerp(EsportsTheme.GOLD, ratio)
	if _hammer_btn != null:
		_hammer_btn.update_state(_hammer_stock, _hammer_mode)
	if _shuffle_btn != null:
		_shuffle_btn.update_state(_shuffle_stock, false)
	if _prism_btn != null:
		_prism_btn.update_state(_prism_stock, false)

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

func _draw_vfx_overlay() -> void:
	if _vfx_overlay == null:
		return
	var font: Font = ThemeDB.fallback_font
	for pop_v in _popups:
		var po: Dictionary = pop_v as Dictionary
		var a: float = clampf(float(po["life"]) / float(po["max_life"]), 0.0, 1.0)
		var tc: Color = po["col"] as Color
		tc.a = a
		var pp: Vector2 = po["pos"] as Vector2
		_vfx_overlay.draw_string(font, pp + Vector2(-50, 0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, tc)

	if _callout_timer > 0.0 and _callout_text != "":
		var ca: float = clampf(_callout_timer / 0.4, 0.0, 1.0)
		var cc_col: Color = _callout_col
		cc_col.a = ca
		_vfx_overlay.draw_string(font, Vector2(0.0, _vfx_overlay.size.y * 0.48), _callout_text, HORIZONTAL_ALIGNMENT_CENTER, _vfx_overlay.size.x, 36, cc_col)
