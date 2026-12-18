extends Control
# LobbyShopModal.gd — Modal Peti Harta Harian, Toko Booster Skill, & Lemari Kostum Wayang Kertas Kila.

signal state_changed()

const CandyModal = preload("res://scripts/board/CandyModalFrame.gd")
const BoardUi = preload("res://scripts/board/BoardUiTheme.gd")
const KILA_TEX: Texture2D = preload("res://assets/kila_standee.png")

var _active_tab: String = "daily"
var _card: Control = null
var _title_3d: Control = null
var _coin_lbl: Label = null
var _tab_btns: Dictionary = {}
var _body_box: VBoxContainer = null
var _status_lbl: Label = null
var _chest_opened_now: bool = false
var _last_daily_reward: Dictionary = {}


class CrystalChestWidget extends Control:
	var is_ready: bool = true
	var is_open: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(220, 152)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var ctr := size * 0.5 + Vector2(0.0, 12.0)
		var pulse: float = 0.5 + 0.5 * sin(_t * 4.2)
		var wobble: float = sin(_t * 6.0) * 0.055 if (is_ready and not is_open) else 0.0
		var hop: float = absf(sin(_t * 3.0)) * 5.0 if (is_ready and not is_open) else 0.0

		# Sinar cahaya emas berputar di belakang peti jika siap dibuka atau baru terbuka
		if is_ready or is_open:
			draw_circle(ctr + Vector2(0, -10.0), 66.0 + pulse * 10.0, Color(1.0, 0.88, 0.28, 0.24 + pulse * 0.14))
			for i in range(8):
				var ang: float = _t * 0.9 + float(i) * (TAU / 8.0)
				var p1 := ctr + Vector2(0, -10.0) + Vector2(cos(ang), sin(ang)) * 34.0
				var p2 := ctr + Vector2(0, -10.0) + Vector2(cos(ang), sin(ang)) * (68.0 + pulse * 8.0)
				draw_line(p1, p2, Color(1.0, 0.94, 0.46, 0.52), 5.0, true)

		# Bayangan di bawah peti
		draw_set_transform(ctr + Vector2(0, 44.0), 0.0, Vector2(1.0, 0.30))
		draw_circle(Vector2.ZERO, 66.0, Color(0.16, 0.10, 0.30, 0.26))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var xf := Transform2D(wobble, ctr + Vector2(0, -hop))
		draw_set_transform_matrix(xf)

		# Badan peti bawah (ungu-magenta kristal berbingkai emas)
		var body_r := Rect2(-56.0, -8.0, 112.0, 50.0)
		draw_rect(Rect2(-60.0, -11.0, 120.0, 56.0), Color(0.98, 0.76, 0.14), true)
		draw_rect(body_r, Color(0.56, 0.18, 0.84), true)
		draw_rect(Rect2(-56.0, -8.0, 112.0, 16.0), Color(0.72, 0.30, 0.96), true)
		# Strip emas vertikal di sisi peti
		draw_rect(Rect2(-42.0, -11.0, 10.0, 56.0), Color(1.0, 0.84, 0.22), true)
		draw_rect(Rect2(32.0, -11.0, 10.0, 56.0), Color(1.0, 0.84, 0.22), true)

		if is_open:
			# Cahaya meluap keluar dari dalam peti terbuka!
			var glow := PackedVector2Array([
				Vector2(-48.0, -10.0),
				Vector2(-68.0, -68.0),
				Vector2(68.0, -68.0),
				Vector2(48.0, -10.0),
			])
			draw_colored_polygon(glow, Color(1.0, 0.94, 0.44, 0.42 + pulse * 0.18))
			# Tutup peti terbuka ke belakang
			draw_rect(Rect2(-60.0, -48.0, 120.0, 28.0), Color(0.96, 0.72, 0.12), true)
			draw_rect(Rect2(-54.0, -44.0, 108.0, 20.0), Color(0.46, 0.14, 0.72), true)
			# Permata melompat di dalam peti
			draw_circle(Vector2(-18.0, -18.0 - pulse * 4.0), 11.0, Color(0.24, 0.90, 1.0))
			draw_circle(Vector2(0.0, -24.0 - pulse * 6.0), 13.0, Color(1.0, 0.34, 0.66))
			draw_circle(Vector2(20.0, -18.0 - pulse * 4.0), 11.0, Color(1.0, 0.86, 0.18))
		else:
			# Tutup peti melengkung tertutup rapi
			draw_rect(Rect2(-62.0, -34.0, 124.0, 26.0), Color(1.0, 0.80, 0.18), true)
			draw_rect(Rect2(-56.0, -30.0, 112.0, 18.0), Color(0.68, 0.24, 0.94), true)
			draw_rect(Rect2(-54.0, -28.0, 108.0, 6.0), Color(1.0, 0.82, 0.98, 0.45), true)
			draw_rect(Rect2(-42.0, -34.0, 10.0, 26.0), Color(1.0, 0.86, 0.24), true)
			draw_rect(Rect2(32.0, -34.0, 10.0, 26.0), Color(1.0, 0.86, 0.24), true)

		# Gembok berlian kristal cyan di tengah
		var gem := PackedVector2Array([
			Vector2(0.0, -20.0),
			Vector2(14.0, -6.0),
			Vector2(0.0, 10.0),
			Vector2(-14.0, -6.0),
		])
		draw_colored_polygon(gem, Color(1.0, 0.96, 0.74))
		var gem_in := PackedVector2Array([
			Vector2(0.0, -15.0),
			Vector2(9.5, -6.0),
			Vector2(0.0, 5.0),
			Vector2(-9.5, -6.0),
		])
		draw_colored_polygon(gem_in, Color(0.22, 0.88, 1.0))
		draw_set_transform_matrix(Transform2D.IDENTITY)


class KilaSkinPreview extends Control:
	var skin_info: Dictionary = {}
	var _t: float = 0.0

	func setup(info: Dictionary) -> void:
		skin_info = info
		custom_minimum_size = Vector2(90, 116)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var ctr := size * 0.5
		var aura: Color = skin_info.get("aura", Color(0.28, 0.88, 1.0))
		var tint: Color = skin_info.get("tint", Color(1.0, 1.0, 1.0))
		var rim: Color = skin_info.get("base_rim", Color(0.76, 0.72, 0.86))
		var sp: Color = skin_info.get("sparkle", Color(1.0, 0.90, 0.30))
		var pulse: float = 0.5 + 0.5 * sin(_t * 3.8)
		var sway: float = sin(_t * 2.5) * 0.05

		# Lingkaran aura lembut & alas kertas
		draw_circle(ctr + Vector2(0.0, -2.0), 38.0 + pulse * 4.0, Color(aura.r, aura.g, aura.b, 0.24))
		draw_set_transform(Vector2(ctr.x, size.y - 10.0), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 30.0, Color(rim.r, rim.g, rim.b, 0.90))
		draw_circle(Vector2.ZERO, 26.0, Color(1.0, 1.0, 1.0, 0.98))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if KILA_TEX != null:
			var aspect: float = float(KILA_TEX.get_width()) / float(maxi(1, KILA_TEX.get_height()))
			var ph: float = size.y - 14.0
			var pw: float = ph * aspect
			var foot := Vector2(ctr.x, size.y - 10.0)
			var xf := Transform2D(Vector2(1.0, 0.0), Vector2(sway, 1.0), foot)
			draw_set_transform_matrix(xf)
			draw_texture_rect(KILA_TEX, Rect2(-pw * 0.5, -ph, pw, ph), false, tint)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			draw_circle(Vector2(ctr.x + 26.0, 22.0), 3.0 + pulse * 2.0, sp)
			draw_circle(Vector2(ctr.x - 28.0, 34.0), 2.4 + (1.0 - pulse) * 1.6, Color(1.0, 1.0, 1.0, 0.92))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_modal()

func open_tab(tab_id: String = "daily") -> void:
	_active_tab = tab_id
	_chest_opened_now = false
	_last_daily_reward = {}
	visible = true
	_rebuild_body()
	if _card != null:
		_card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_card, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func close_modal() -> void:
	visible = false

func _card_style(bg: Color, border: Color, rad: int = 20, bw: int = 2, ph: float = 12.0, pv: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	return sb

func _build_modal() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.05, 0.20, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var modal: Dictionary = CandyModal.create_hanging_modal(dim, 640.0, Color(0.58, 0.24, 0.90), Color(0.92, 0.74, 1.0), 0.78, func():
		Sfx.play("click")
		close_modal()
	)
	_card = modal["card"] as Control
	var vb: VBoxContainer = modal["vbox"] as VBoxContainer

	# Baris atas: judul & saldo koin
	var title_3d := CandyModal.AnimeTitle.new()
	title_3d.setup("TOKO & PETI KILARA", 30, Color(1.0, 0.34, 0.64), Color(0.36, 0.05, 0.24), Color(0.76, 0.12, 0.42), 4.5, 6)
	_title_3d = title_3d
	vb.add_child(_title_3d)

	var coin_pill := PanelContainer.new()
	coin_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coin_pill.add_theme_stylebox_override("panel", _card_style(Color(0.20, 0.68, 0.98), Color(0.84, 0.96, 1.0), 18, 2, 18.0, 5.0))
	vb.add_child(coin_pill)
	_coin_lbl = BoardUi.make_label("SALDO KOIN: 500", 16, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER, Color(0.06, 0.28, 0.56), 2)
	coin_pill.add_child(_coin_lbl)

	# 3 Tab Navigasi Rapi
	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 10)
	vb.add_child(tab_row)

	var tabs: Array = [
		{"id": "daily", "label": "PETI HARIAN", "col": Color(0.96, 0.62, 0.10)},
		{"id": "shop", "label": "TOKO SKILL", "col": Color(0.18, 0.68, 0.96)},
		{"id": "skins", "label": "KOSTUM KILA", "col": Color(0.94, 0.28, 0.62)},
	]
	for t_v in tabs:
		var td: Dictionary = t_v as Dictionary
		var tid: String = String(td["id"])
		var btn := CandyModal.glossy_pill_btn(String(td["label"]), td["col"] as Color, Color(1, 1, 1, 0.9), 15, Vector2(168, 44))
		btn.pressed.connect(func():
			Sfx.play("click")
			_active_tab = tid
			_rebuild_body()
		)
		tab_row.add_child(btn)
		_tab_btns[tid] = btn

	_body_box = VBoxContainer.new()
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_body_box.add_theme_constant_override("separation", 10)
	vb.add_child(_body_box)

	_status_lbl = BoardUi.make_label("", 15, Color(0.32, 0.16, 0.52), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_status_lbl)

func _rebuild_body() -> void:
	if _coin_lbl != null:
		_coin_lbl.text = "SALDO KOIN: %d" % SaveData.coins
	for tid in _tab_btns.keys():
		var b: Button = _tab_btns[tid] as Button
		if b != null:
			b.modulate = Color(1.0, 1.0, 1.0, 1.0) if String(tid) == _active_tab else Color(0.84, 0.84, 0.92, 0.78)
	for ch in _body_box.get_children():
		ch.queue_free()

	if _active_tab == "daily":
		_title_3d.call("set_text_value", "PETI KRISTAL HARIAN")
		_build_daily_tab()
	elif _active_tab == "shop":
		_title_3d.call("set_text_value", "TOKO SKILL KILARA")
		_build_shop_tab()
	else:
		_title_3d.call("set_text_value", "KOSTUM WAYANG KILA")
		_build_skins_tab()

func _build_daily_tab() -> void:
	var can_claim: bool = SaveData.can_claim_daily()
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.98, 0.94, 0.98), Color(0.98, 0.76, 0.34), 22, 2, 16.0, 14.0))
	_body_box.add_child(card)

	var cvb := VBoxContainer.new()
	cvb.alignment = BoxContainer.ALIGNMENT_CENTER
	cvb.add_theme_constant_override("separation", 10)
	card.add_child(cvb)

	var chest := CrystalChestWidget.new()
	chest.is_ready = can_claim
	chest.is_open = _chest_opened_now or not can_claim
	chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cvb.add_child(chest)

	# Bar streak 7 hari
	var s_row := HBoxContainer.new()
	s_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s_row.add_theme_constant_override("separation", 6)
	cvb.add_child(s_row)
	var cur_st: int = SaveData.daily_streak
	for day_i in range(1, 8):
		var done_d: bool = day_i <= cur_st
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(62, 40)
		p.add_theme_stylebox_override(
			"panel",
			_card_style(
				Color(1.0, 0.80, 0.16) if done_d else Color(0.93, 0.91, 0.98),
				Color(1.0, 0.96, 0.72) if done_d else Color(0.80, 0.74, 0.92),
				12, 2, 4.0, 4.0
			)
		)
		s_row.add_child(p)
		p.add_child(BoardUi.make_label("H%d" % day_i, 14, Color(0.46, 0.22, 0.02) if done_d else Color(0.42, 0.34, 0.58), HORIZONTAL_ALIGNMENT_CENTER))

	if _chest_opened_now and not _last_daily_reward.is_empty():
		var rew_txt: String = "DAPAT +%d KOIN  +  1x %s!" % [int(_last_daily_reward.get("coins", 150)), String(_last_daily_reward.get("skill_name", "Skill")).to_upper()]
		cvb.add_child(BoardUi.make_label(rew_txt, 18, Color(0.08, 0.54, 0.26), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
		_status_lbl.text = "Hadiah otomatis masuk ke saldo & stok skill kamu!"
	elif can_claim:
		var next_st: int = (SaveData.daily_streak % 7) + 1
		var next_coins: int = 120 + next_st * 25
		cvb.add_child(BoardUi.make_label("Hari ke-%d: Gratis +%d Koin & +1 Skill Acak!" % [next_st, next_coins], 16, Color(0.44, 0.24, 0.56), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
		var claim_btn := CandyModal.glossy_pill_btn("BUKA PETI GRATIS!", Color(0.14, 0.76, 0.38), Color(0.82, 1.0, 0.88), 22, Vector2(320, 60))
		claim_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		claim_btn.pressed.connect(func():
			var res: Dictionary = SaveData.claim_daily_chest()
			if bool(res.get("ok", false)):
				Sfx.play("victory")
				_chest_opened_now = true
				_last_daily_reward = res
				state_changed.emit()
				_rebuild_body()
		)
		cvb.add_child(claim_btn)
		_status_lbl.text = "Login tiap hari biar hadiah peti makin besar!"
	else:
		cvb.add_child(BoardUi.make_label("Peti hari ini sudah dibuka!", 18, Color(0.42, 0.30, 0.58), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))
		_status_lbl.text = "Kembali lagi besok untuk buka Peti Kristal berikutnya!"

func _build_shop_tab() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body_box.add_child(grid)

	for item_v in SaveData.SKILL_CATALOG:
		var it: Dictionary = item_v as Dictionary
		var sid: String = String(it["id"])
		var sname: String = String(it["name"])
		var sdesc: String = String(it["desc"])
		var qty: int = int(it["qty"])
		var cost: int = int(it["cost"])
		var acc: Color = it["accent"] as Color
		var bonus_now: int = SaveData.get_bonus_skill(sid)

		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.99, 1.0, 0.98), acc.lightened(0.32), 18, 2, 12.0, 10.0))
		grid.add_child(p)

		var ivb := VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 4)
		p.add_child(ivb)

		var top_r := HBoxContainer.new()
		ivb.add_child(top_r)
		var nm := BoardUi.make_label("%s +%d" % [sname, qty], 16, acc.darkened(0.24), HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1), 2)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(nm)
		var st_lb := BoardUi.make_label("Stok +%d" % bonus_now, 13, Color(0.36, 0.24, 0.54), HORIZONTAL_ALIGNMENT_RIGHT)
		top_r.add_child(st_lb)

		var ds := BoardUi.make_label(sdesc, 12, Color(0.42, 0.36, 0.56), HORIZONTAL_ALIGNMENT_LEFT)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ivb.add_child(ds)

		var buy_btn := CandyModal.glossy_pill_btn("BELI · %d KOIN" % cost, acc if SaveData.coins >= cost else Color(0.62, 0.60, 0.70), Color(1, 1, 1, 0.88), 14, Vector2(180, 38))
		buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_btn.pressed.connect(func():
			if SaveData.buy_skill_pack(sid, qty, cost):
				Sfx.play("star")
				_status_lbl.text = "Berhasil beli +%d %s! Otomatis aktif di gameplay." % [qty, sname]
				state_changed.emit()
				_rebuild_body()
			else:
				Sfx.play("error")
				_status_lbl.text = "Koin belum cukup! Main level atau buka Peti Harian dulu."
		)
		ivb.add_child(buy_btn)

	if _status_lbl.text.is_empty():
		_status_lbl.text = "Stok tambahan otomatis masuk ke footer skill saat mulai level!"

func _build_skins_tab() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	_body_box.add_child(grid)

	for sk_v in SaveData.SKIN_CATALOG:
		var sk: Dictionary = sk_v as Dictionary
		var sid: String = String(sk["id"])
		var sname: String = String(sk["name"])
		var price: int = int(sk["price"])
		var aura: Color = sk["aura"] as Color
		var unlocked: bool = SaveData.is_skin_unlocked(sid)
		var equipped: bool = (SaveData.selected_skin == sid)

		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override(
			"panel",
			_card_style(
				Color(0.96, 1.0, 0.98, 0.98) if equipped else Color(1.0, 0.99, 1.0, 0.98),
				aura if equipped else aura.lightened(0.36),
				20, 3 if equipped else 2, 10.0, 8.0
			)
		)
		grid.add_child(p)

		var svb := VBoxContainer.new()
		svb.alignment = BoxContainer.ALIGNMENT_CENTER
		svb.add_theme_constant_override("separation", 4)
		p.add_child(svb)

		var prev := KilaSkinPreview.new()
		prev.setup(sk)
		prev.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		svb.add_child(prev)

		svb.add_child(BoardUi.make_label(sname, 16, Color(0.28, 0.14, 0.46), HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 2))

		var b_txt: String = "DIPAKAI" if equipped else ("PAKAI" if unlocked else "BUKA · %d KOIN" % price)
		var b_col: Color = Color(0.16, 0.76, 0.42) if equipped else (aura.darkened(0.08) if unlocked else (Color(0.94, 0.28, 0.62) if SaveData.coins >= price else Color(0.62, 0.60, 0.70)))
		var btn := CandyModal.glossy_pill_btn(b_txt, b_col, Color(1, 1, 1, 0.90), 14, Vector2(180, 40))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func():
			var res: Dictionary = SaveData.unlock_or_equip_skin(sid)
			if bool(res.get("ok", false)):
				Sfx.play("star" if String(res.get("action", "")) == "unlocked" else "click")
				_status_lbl.text = "%s sekarang aktif di Peta Planet & HUD!" % sname
				state_changed.emit()
				_rebuild_body()
			else:
				Sfx.play("error")
				_status_lbl.text = "Butuh %d koin lagi untuk membuka %s!" % [int(res.get("need", 0)), sname]
		)
		svb.add_child(btn)

	if _status_lbl.text.is_empty():
		_status_lbl.text = "Ganti aura & nuansa Wayang Kertas Kila di peta dan gameplay!"
