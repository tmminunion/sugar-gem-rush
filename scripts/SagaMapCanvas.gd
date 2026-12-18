extends Control
# SagaMapCanvas.gd — Controller Peta Dunia Planet Kilara (Infinity Loop melengkung seperti bumi, Paper Standee Pop-Up & Maskot Kila).
# Palet biome ada di scripts/saga/SagaBiomes.gd; dekorasi kertas pop-up & jembatan ada di scripts/saga/SagaPropsRenderer.gd.

signal level_tapped(level_id: int)
signal chapter_changed(chapter_info: Dictionary)
signal advance_animation_finished(to_level: int)

const SagaBiomes = preload("res://scripts/saga/SagaBiomes.gd")
const SagaProps = preload("res://scripts/saga/SagaPropsRenderer.gd")
const KILA_STANDEE_TEX: Texture2D = preload("res://assets/kila_standee.png")

const STEP_Y: float = 196.0
const CHAPTER_LEN: int = 10
const CHAPTER_H: float = STEP_Y * float(CHAPTER_LEN)
const MIN_SCROLL_Y: float = -136.0
const TOP_SAFE_MARGIN: float = 128.0
const BOTTOM_SAFE_MARGIN: float = 165.0
const PLANET_RADIUS_WY: float = 700.0
const MAX_HORIZON_RAD: float = 1.44
const MIN_BOTTOM_RAD: float = -0.82

var scroll_y: float = 0.0
var _prev_scroll_y: float = 0.0
var _vel_y: float = 0.0
var _smooth_vel: float = 0.0
var _dragging: bool = false
var _drag_moved: float = 0.0
var _last_pointer_y: float = 0.0
var _anim_time: float = 0.0

var _selected_level: int = 1
var _last_reported_chapter: int = -1
var _focus_tween: Tween = null

var _floating_pin_rect: Rect2 = Rect2()
var _floating_pin_visible: bool = false
var _active_puppet_rect: Rect2 = Rect2()
var _active_puppet_visible: bool = false
var _visible_node_hits: Array = []
var _walk_active: bool = false
var _walk_level_f: float = 1.0
var _walk_from: int = 1
var _walk_to: int = 1
var _walk_prog: float = 0.0
var _walk_burst_t: float = 0.0
var _walk_burst_lv: int = -1
var _bold_num_font: FontVariation = null

func _get_bold_num_font() -> Font:
	if _bold_num_font == null:
		var fv := FontVariation.new()
		fv.base_font = ThemeDB.fallback_font
		fv.variation_embolden = 0.85
		fv.spacing_glyph = 1
		_bold_num_font = fv
	return _bold_num_font

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_selected_level = maxi(1, SaveData.unlocked_level)
	scroll_y = _world_y_for_level(_selected_level)
	_prev_scroll_y = scroll_y
	_emit_chapter_if_changed()

func set_selected_level(level_id: int) -> void:
	_selected_level = maxi(1, level_id)
	queue_redraw()

func focus_level(level_id: int, animate: bool = true) -> void:
	var target_y: float = maxf(MIN_SCROLL_Y, _world_y_for_level(maxi(1, level_id)))
	_vel_y = 0.0
	if _focus_tween != null and is_instance_valid(_focus_tween):
		_focus_tween.kill()
	if not animate:
		scroll_y = target_y
		_prev_scroll_y = target_y
		_emit_chapter_if_changed()
		queue_redraw()
		return
	_focus_tween = create_tween()
	_focus_tween.tween_property(self, "scroll_y", target_y, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func play_advance_animation(from_lv: int, to_lv: int) -> void:
	var f_lv: int = maxi(1, from_lv)
	var t_lv: int = maxi(f_lv + 1, to_lv)
	_vel_y = 0.0
	if _focus_tween != null and is_instance_valid(_focus_tween):
		_focus_tween.kill()
	_walk_active = true
	_walk_from = f_lv
	_walk_to = t_lv
	_walk_level_f = float(f_lv)
	_walk_prog = 0.0
	_walk_burst_t = 0.0
	_walk_burst_lv = t_lv
	scroll_y = maxf(MIN_SCROLL_Y, _world_y_for_level(f_lv))
	_emit_chapter_if_changed()
	queue_redraw()
	var target_scroll: float = maxf(MIN_SCROLL_Y, _world_y_for_level(t_lv))
	_focus_tween = create_tween()
	_focus_tween.set_parallel(true)
	_focus_tween.tween_property(self, "scroll_y", target_scroll, 1.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_focus_tween.tween_method(func(p: float):
		_walk_prog = p
		_walk_level_f = lerpf(float(_walk_from), float(_walk_to), p)
		queue_redraw()
	, 0.0, 1.0, 1.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_focus_tween.finished.connect(func():
		_walk_active = false
		_selected_level = t_lv
		_walk_burst_t = 1.0
		Sfx.play("star", -2.0)
		_emit_chapter_if_changed()
		queue_redraw()
		advance_animation_finished.emit(t_lv)
	)

func scroll_by_chapters(delta_chapters: int) -> void:
	var cur_ch: int = maxi(0, int(floor((scroll_y + STEP_Y * 0.5) / CHAPTER_H)))
	var next_ch: int = maxi(0, cur_ch + delta_chapters)
	focus_level(next_ch * CHAPTER_LEN + 1, true)

func _world_y_for_level(lv: int) -> float:
	return float(maxi(1, lv) - 1) * STEP_Y

func _base_screen_y() -> float:
	return size.y * 0.66

func _horizon_screen_y() -> float:
	return size.y * 0.145

func _world_theta(wy: float) -> float:
	return (wy - scroll_y) / PLANET_RADIUS_WY

func _depth_scale(wy: float) -> float:
	var th: float = clampf(_world_theta(wy), MIN_BOTTOM_RAD, MAX_HORIZON_RAD)
	# Mengecil ke arah cakrawala atas (0.30x) dan membesar di dekat kamera bawah (1.16x)
	var cos_v: float = cos(clampf(th - 0.08, -0.85, 1.48))
	return clampf(0.28 + cos_v * 0.88, 0.30, 1.16)

func _standee_unfold(wy: float) -> float:
	# Kurva pop-up kertas berdiri (back-ease-out) saat prop melintasi cakrawala atas bola planet:
	# Rebah rata (0.04) di cakrawala -> melenting berdiri overshoot (1.18) -> tegak mantap (1.0)!
	var th: float = _world_theta(wy)
	if th >= MAX_HORIZON_RAD:
		return 0.04
	var horizon_band: float = 0.56
	var u: float = clampf((MAX_HORIZON_RAD - th) / horizon_band, 0.0, 1.0)
	var stand_y: float = 1.0
	if u < 1.0:
		var t: float = u - 1.0
		var c1: float = 2.40
		var c3: float = c1 + 1.0
		var eased: float = 1.0 + c3 * t * t * t + c1 * t * t
		stand_y = maxf(0.04, 0.04 + eased * 0.96)
	# Saat mendekati tepi bawah planet, sedikit rebah mengikuti lengkungan bola bumi
	if th < MIN_BOTTOM_RAD + 0.18:
		var bt: float = clampf((MIN_BOTTOM_RAD + 0.18 - th) / 0.34, 0.0, 1.0)
		stand_y *= lerpf(1.0, 0.58, bt)
	return stand_y

func _apply_paper_standee(ground_pos: Vector2, wy: float, sc: float, side_sign: float, phase: float, shadow_half_w: float) -> void:
	var stand_y: float = _standee_unfold(wy)
	SagaProps.draw_ground_shadow(self, ground_pos, shadow_half_w, sc, stand_y)
	var vel_norm: float = clampf(_smooth_vel / 1350.0, -1.0, 1.0)
	var scroll_bounce: float = 1.0 + sin(_anim_time * 10.5 + phase) * absf(vel_norm) * 0.085
	var final_sy: float = sc * stand_y * scroll_bounce
	var squash_x: float = 1.0 + (1.0 - minf(1.0, stand_y)) * 0.14
	var final_sx: float = sc * squash_x
	var wind_shear: float = sin(_anim_time * 2.1 + phase) * 0.052
	var scroll_shear: float = -vel_norm * 0.24 * side_sign
	var shear_x: float = (wind_shear + scroll_shear) * clampf(stand_y, 0.0, 1.0)
	var xf := Transform2D(
		Vector2(final_sx, 0.0),
		Vector2(shear_x * final_sy, final_sy),
		ground_pos
	)
	draw_set_transform_matrix(xf)

func _world_to_screen_y(wy: float) -> float:
	var th: float = _world_theta(wy)
	var base_y: float = _base_screen_y()
	var span_y: float = maxf(120.0, base_y - _horizon_screen_y())
	if th > MAX_HORIZON_RAD:
		return _horizon_screen_y() - (th - MAX_HORIZON_RAD) * 40.0
	if th < MIN_BOTTOM_RAD:
		return base_y - sin(MIN_BOTTOM_RAD) * span_y - (th - MIN_BOTTOM_RAD) * span_y * 0.85
	return base_y - sin(th) * span_y

func _screen_to_world_y(sy: float) -> float:
	var base_y: float = _base_screen_y()
	var span_y: float = maxf(120.0, base_y - _horizon_screen_y())
	var s: float = clampf((base_y - sy) / span_y, -0.92, 0.992)
	return scroll_y + asin(s) * PLANET_RADIUS_WY

func _path_x_at_world_y(wy: float) -> float:
	var w: float = maxf(360.0, size.x)
	var cx: float = w * 0.5
	var sc: float = _depth_scale(wy)
	var amp: float = minf(w * 0.25, 168.0) * sc
	var t: float = wy / STEP_Y
	var phase: float = fposmod(t, float(CHAPTER_LEN))
	var dist_bridge: float = minf(phase, float(CHAPTER_LEN) - phase)
	var bridge_pinch: float = clampf((dist_bridge - 0.15) / 1.15, 0.12, 1.0)
	var wave: float = sin(t * 0.78 + 0.35) * 0.84 + sin(t * 0.34) * 0.16
	return cx + wave * amp * bridge_pinch

func _process(delta: float) -> void:
	_anim_time += delta
	if _walk_burst_t > 0.0:
		_walk_burst_t = maxf(0.0, _walk_burst_t - delta * 1.4)
	if not _dragging:
		if absf(_vel_y) > 2.0:
			scroll_y += _vel_y * delta
			_vel_y *= pow(0.06, delta)
			if scroll_y < MIN_SCROLL_Y:
				scroll_y = lerpf(scroll_y, MIN_SCROLL_Y, minf(1.0, delta * 14.0))
				_vel_y *= 0.45
		elif scroll_y < MIN_SCROLL_Y:
			scroll_y = lerpf(scroll_y, MIN_SCROLL_Y, minf(1.0, delta * 12.0))
	var inst_vel: float = (scroll_y - _prev_scroll_y) / maxf(0.001, delta)
	_prev_scroll_y = scroll_y
	_smooth_vel = lerpf(_smooth_vel, clampf(inst_vel, -2600.0, 2600.0), minf(1.0, delta * 11.0))
	_emit_chapter_if_changed()
	queue_redraw()

func _emit_chapter_if_changed() -> void:
	var center_wy: float = _screen_to_world_y(size.y * 0.5)
	var center_lv: int = maxi(1, int(floor(center_wy / STEP_Y)) + 1)
	var ch: Dictionary = LevelCatalog.get_chapter_info(center_lv)
	var ch_num: int = int(ch.get("chapter", 1))
	if ch_num != _last_reported_chapter:
		_last_reported_chapter = ch_num
		chapter_changed.emit(ch)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if _focus_tween != null and is_instance_valid(_focus_tween):
				_focus_tween.kill()
			scroll_y = maxf(MIN_SCROLL_Y, scroll_y + 185.0)
			_vel_y = 260.0
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if _focus_tween != null and is_instance_valid(_focus_tween):
				_focus_tween.kill()
			scroll_y = maxf(MIN_SCROLL_Y, scroll_y - 185.0)
			_vel_y = -260.0
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _focus_tween != null and is_instance_valid(_focus_tween):
					_focus_tween.kill()
				_dragging = true
				_drag_moved = 0.0
				_last_pointer_y = mb.position.y
				_vel_y = 0.0
				accept_event()
			else:
				var was_tap: bool = _dragging and _drag_moved < 16.0
				_dragging = false
				if was_tap:
					_handle_tap(mb.position)
				accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var dy: float = mm.position.y - _last_pointer_y
		_last_pointer_y = mm.position.y
		_drag_moved += absf(dy)
		var next_scroll: float = scroll_y + dy
		if next_scroll < MIN_SCROLL_Y:
			next_scroll = MIN_SCROLL_Y + (next_scroll - MIN_SCROLL_Y) * 0.25
		scroll_y = next_scroll
		_vel_y = clampf(dy * 52.0, -2400.0, 2400.0)
		accept_event()

func _handle_tap(pos: Vector2) -> void:
	if _floating_pin_visible and _floating_pin_rect.has_point(pos):
		Sfx.play("click")
		focus_level(SaveData.unlocked_level, true)
		return
	if _active_puppet_visible and _active_puppet_rect.has_point(pos):
		var act_lv: int = maxi(1, SaveData.unlocked_level)
		Sfx.play("click")
		_selected_level = act_lv
		level_tapped.emit(act_lv)
		queue_redraw()
		return
	for item in _visible_node_hits:
		var d: Dictionary = item as Dictionary
		var npos: Vector2 = d.get("pos", Vector2.ZERO)
		var r: float = float(d.get("r", 42.0)) + 16.0
		if pos.distance_to(npos) <= r:
			var lv_id: int = int(d.get("id", 1))
			Sfx.play("click")
			_selected_level = lv_id
			level_tapped.emit(lv_id)
			queue_redraw()
			return

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 10.0:
		return

	var hy: float = _horizon_screen_y()
	var min_wy: float = scroll_y + (MIN_BOTTOM_RAD - 0.25) * PLANET_RADIUS_WY
	var max_wy: float = scroll_y + MAX_HORIZON_RAD * PLANET_RADIUS_WY
	var ch_start: int = maxi(0, int(floor(min_wy / CHAPTER_H)) - 1)
	var ch_end: int = maxi(ch_start, int(floor(max_wy / CHAPTER_H)) + 1)

	# 1. Langit Pastel & Awan Melayang di Atas Cakrawala Planet Kilara
	_draw_planet_sky_and_horizon(w, h, hy)

	# 2. Permukaan Planet Melengkung (slice dari cakrawala atas ke bawah)
	for ch_idx in range(ch_end, ch_start - 1, -1):
		_draw_biome_chunk(ch_idx, w, min_wy, max_wy)

	_draw_corridor_river(min_wy, max_wy, w)

	# 3. Props Paper Standee Pop-Up ("kertas berdiri") back-to-front (6 pasang rimbun per chapter!)
	var biome_count: int = SagaBiomes.get_count()
	for ch_idx in range(ch_end, ch_start - 1, -1):
		var biome_idx: int = posmod(ch_idx, biome_count)
		var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
		var wy_base: float = float(ch_idx) * CHAPTER_H
		for slot_i in range(5, -1, -1):
			var wy_main: float = wy_base + (float(slot_i) + 0.58) * (CHAPTER_H / 6.0)
			var use_left: bool = ((ch_idx + slot_i) % 2) == 0
			var side_sign: float = -1.0 if use_left else 1.0
			var phase: float = float(ch_idx * 7 + slot_i * 3) * 0.9

			# 3a. Prop Utama (Rumah Kertas / Pohon Besar / Menara / Kincir / Gunung)
			if wy_main >= min_wy and wy_main <= max_wy:
				var sy_m: float = _world_to_screen_y(wy_main)
				if sy_m >= hy - 14.0 and sy_m <= h + 170.0:
					var sc_m: float = _depth_scale(wy_main)
					var px_m: float = _path_x_at_world_y(wy_main)
					var spread_m: float = minf(w * 0.35, 224.0) * sc_m
					var mx: float = maxf(44.0, px_m - spread_m) if use_left else minf(w - 44.0, px_m + spread_m)
					var pos_main := Vector2(mx, sy_m)
					_apply_paper_standee(pos_main, wy_main, sc_m, side_sign, phase, 40.0)
					SagaProps.draw_main_prop(self, biome_idx, slot_i, ch_idx, use_left, _anim_time)
					draw_set_transform_matrix(Transform2D.IDENTITY)

			# 3b. Prop Samping di Sisi Seberang (Pohon Kecil / Lentera / Kristal / Semak) dengan engsel kertas sendiri!
			var wy_alt: float = wy_main - 46.0
			if wy_alt >= min_wy and wy_alt <= max_wy:
				var sy_a: float = _world_to_screen_y(wy_alt)
				if sy_a >= hy - 14.0 and sy_a <= h + 170.0:
					var sc_a: float = _depth_scale(wy_alt)
					var px_a: float = _path_x_at_world_y(wy_alt)
					var spread_a: float = minf(w * 0.35, 220.0) * sc_a
					var ax: float = minf(w - 38.0, px_a + spread_a) if use_left else maxf(38.0, px_a - spread_a)
					var pos_alt := Vector2(ax, sy_a)
					_apply_paper_standee(pos_alt, wy_alt, sc_a, -side_sign, phase + 1.6, 26.0)
					SagaProps.draw_side_prop(self, biome_idx, slot_i, ch_idx, _anim_time)
					draw_set_transform_matrix(Transform2D.IDENTITY)

					if slot_i % 2 == 1:
						var drift: float = sin(_anim_time * 0.55 + float(slot_i + ch_idx)) * 18.0 * sc_a
						var cloud_alpha: float = 0.32 if biome_idx >= 4 else 0.66
						SagaProps.draw_cloud(self, Vector2(ax + drift, sy_a - 74.0 * sc_a), 0.72 * sc_a, cloud_alpha)

		var wy_bot: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
		SagaProps.draw_ambient_particles(self, ch_idx, biome_idx, pal["particle"], wy_bot, CHAPTER_H, w, _anim_time, Callable(self, "_world_to_screen_y"))

	# 4. Jembatan Antar-Bioma berskala perspektif bumi + efek pop-up halus
	for ch_idx in range(ch_end, maxi(1, ch_start) - 1, -1):
		var bridge_wy: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
		if bridge_wy >= min_wy and bridge_wy <= max_wy:
			var pal_b: Dictionary = SagaBiomes.get_palette(ch_idx)
			var bsc: float = _depth_scale(bridge_wy)
			var bpop: float = clampf(0.40 + _standee_unfold(bridge_wy) * 0.60, 0.40, 1.08)
			var bpos := Vector2(_path_x_at_world_y(bridge_wy), _world_to_screen_y(bridge_wy))
			draw_set_transform(bpos, 0.0, Vector2(bsc, bsc * bpop))
			SagaProps.draw_chapter_bridge(self, 0.0, 0.0, pal_b["accent"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for ch_idx in range(ch_end, ch_start - 1, -1):
		var banner_wy: float = float(ch_idx) * CHAPTER_H + STEP_Y * 0.14
		if banner_wy >= min_wy and banner_wy <= max_wy:
			var by: float = _world_to_screen_y(banner_wy)
			if by >= hy + 8.0 and by <= h + 70.0:
				_draw_chapter_banner(ch_idx, by, w, _depth_scale(banner_wy))

	var lv_min: int = maxi(1, int(floor(min_wy / STEP_Y)) - 1)
	var lv_max: int = maxi(lv_min + 1, int(ceil(max_wy / STEP_Y)) + 1)
	_draw_crystal_ribbon(lv_min, lv_max, min_wy, max_wy)

	# 5. Node Level Besar & Glossy dari cakrawala ke depan (perspektif bola bumi)
	_visible_node_hits.clear()
	_active_puppet_visible = false
	var unlocked: int = maxi(1, SaveData.unlocked_level)
	var active_drawn: bool = false
	var active_pos: Vector2 = Vector2.ZERO
	var active_wy: float = 0.0
	var active_sc: float = 1.0
	for lv in range(lv_max, lv_min - 1, -1):
		var wy: float = _world_y_for_level(lv)
		if wy < min_wy or wy > max_wy:
			continue
		var sy: float = _world_to_screen_y(wy)
		if sy < hy - 4.0 or sy > h + 110.0:
			continue
		var pop_sc: float = clampf(0.45 + _standee_unfold(wy) * 0.55, 0.45, 1.08)
		var npos := Vector2(_path_x_at_world_y(wy), sy)
		var nsc: float = _depth_scale(wy) * pop_sc
		_draw_level_node(lv, npos, unlocked, nsc)
		if lv == unlocked:
			active_drawn = true
			active_pos = npos
			active_wy = wy
			active_sc = _depth_scale(wy)

	# 5b. Karakter Wayang Kertas Kila (besar, berdiri di atas alas kertas, hidup & pop-up!)
	if active_drawn and not _walk_active:
		_draw_active_kila_puppet(active_pos, active_wy, active_sc, w)

	# 6. Lengkungan kabut atmosfer cakrawala lembut agar planet terasa bulat nyata
	draw_rect(Rect2(0.0, hy - 8.0, w, 34.0), Color(0.95, 0.96, 1.0, 0.24), true)
	draw_rect(Rect2(0.0, hy + 24.0, w, 24.0), Color(0.95, 0.96, 1.0, 0.10), true)

	if _walk_active:
		_draw_walking_avatar()
	elif _walk_burst_t > 0.0 and _walk_burst_lv > 0:
		var b_wy: float = _world_y_for_level(_walk_burst_lv)
		var b_sc: float = _depth_scale(b_wy)
		var b_pos := Vector2(_path_x_at_world_y(b_wy), _world_to_screen_y(b_wy))
		var rad_b: float = (36.0 + (1.0 - _walk_burst_t) * 62.0) * b_sc
		draw_arc(b_pos, rad_b, 0.0, TAU, 36, Color(1.0, 0.88, 0.24, _walk_burst_t * 0.92), maxf(2.0, 6.0 * b_sc), true)
		for si in range(8):
			var ang: float = float(si) * (TAU / 8.0) + (1.0 - _walk_burst_t) * 1.2
			var sp_p: Vector2 = b_pos + Vector2(cos(ang), sin(ang)) * rad_b
			draw_circle(sp_p, maxf(2.0, 5.5 * b_sc * _walk_burst_t), Color(1.0, 0.96, 0.56, _walk_burst_t))
	_draw_floating_avatar_pin(unlocked, w, h)

func _draw_planet_sky_and_horizon(w: float, _h: float, hy: float) -> void:
	# Gradien langit pastel cerah di atas cakrawala Planet Kilara
	var bands: int = 6
	var bh: float = (hy + 26.0) / float(bands)
	var sky_top := Color(0.72, 0.88, 1.0)
	var sky_bot := Color(0.98, 0.90, 0.98)
	for i in range(bands):
		var t: float = float(i) / float(bands - 1)
		draw_rect(Rect2(0.0, float(i) * bh, w, bh + 2.0), sky_top.lerp(sky_bot, t), true)
	# Awan lembut melayang horizontal
	for ci in range(4):
		var cx: float = fposmod(float(ci) * (w * 0.32) + _anim_time * (10.0 + float(ci) * 3.0), w + 140.0) - 70.0
		var cy: float = hy * (0.42 + float(ci % 2) * 0.24)
		draw_circle(Vector2(cx, cy), 30.0, Color(1.0, 1.0, 1.0, 0.55))
		draw_circle(Vector2(cx + 24.0, cy + 4.0), 22.0, Color(1.0, 1.0, 1.0, 0.48))
		draw_circle(Vector2(cx - 22.0, cy + 6.0), 20.0, Color(1.0, 1.0, 1.0, 0.45))

func _draw_biome_chunk(ch_idx: int, w: float, min_wy: float, max_wy: float) -> void:
	var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
	var wy_bot: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
	var wy_top: float = wy_bot + CHAPTER_H
	var c_bot: float = maxf(wy_bot, min_wy)
	var c_top: float = minf(wy_top, max_wy)
	if c_top <= c_bot:
		return

	var slices: int = 10
	var col_a: Color = pal["ground_a"]
	var col_b: Color = pal["ground_b"]
	for i in range(slices):
		var w0: float = lerpf(c_bot, c_top, float(i) / float(slices))
		var w1: float = lerpf(c_bot, c_top, float(i + 1) / float(slices))
		var y0: float = _world_to_screen_y(w0)
		var y1: float = _world_to_screen_y(w1)
		var t: float = clampf((w0 - wy_bot) / CHAPTER_H, 0.0, 1.0)
		draw_rect(Rect2(0.0, y1 - 1.0, w, (y0 - y1) + 2.5), col_b.lerp(col_a, t), true)

	var hill_c: Color = pal["hill"]
	for k in range(5):
		var hwy: float = wy_bot + (float(k) + 0.45) * (CHAPTER_H / 5.0)
		if hwy < c_bot or hwy > c_top:
			continue
		var hy_p: float = _world_to_screen_y(hwy)
		var sc: float = _depth_scale(hwy)
		var hx: float = (w * 0.5 - w * 0.42 * sc) if (((ch_idx + k) % 2) == 0) else (w * 0.5 + w * 0.42 * sc)
		var rx: float = w * 0.34 * sc
		draw_circle(Vector2(hx, hy_p), rx, Color(hill_c.r, hill_c.g, hill_c.b, 0.52))
		draw_circle(Vector2(hx, hy_p - 12.0 * sc), rx * 0.74, Color(1.0, 1.0, 1.0, 0.14))

	if ch_idx > 0 and wy_bot >= min_wy and wy_bot <= max_wy:
		var yb: float = _world_to_screen_y(wy_bot)
		var bsc: float = _depth_scale(wy_bot)
		var rh: float = 44.0 * bsc
		draw_rect(Rect2(0.0, yb - rh * 0.5, w, rh), Color(0.24, 0.66, 0.94, 0.72), true)
		draw_rect(Rect2(0.0, yb - rh * 0.5 - 3.0 * bsc, w, 5.0 * bsc), Color(0.95, 0.99, 1.0, 0.65), true)
		draw_rect(Rect2(0.0, yb + rh * 0.5 - 2.0 * bsc, w, 5.0 * bsc), Color(0.95, 0.99, 1.0, 0.65), true)

func _draw_corridor_river(min_wy: float, max_wy: float, w: float) -> void:
	var step: float = 24.0
	var wy: float = floor(min_wy / step) * step
	var base_half_w: float = minf(w * 0.27, 178.0)
	while wy < max_wy:
		var wy2: float = minf(wy + step + 2.0, max_wy)
		var ch_idx: int = maxi(0, int(floor((wy + STEP_Y * 0.5) / CHAPTER_H)))
		var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
		var sc1: float = _depth_scale(wy)
		var sc2: float = _depth_scale(wy2)
		var hw1: float = base_half_w * sc1
		var hw2: float = base_half_w * sc2
		var x1: float = _path_x_at_world_y(wy)
		var y1: float = _world_to_screen_y(wy)
		var x2: float = _path_x_at_world_y(wy2)
		var y2: float = _world_to_screen_y(wy2)

		var poly := PackedVector2Array([
			Vector2(x1 - hw1, y1),
			Vector2(x1 + hw1, y1),
			Vector2(x2 + hw2, y2),
			Vector2(x2 - hw2, y2),
		])
		draw_colored_polygon(poly, pal["road"])
		draw_line(Vector2(x1 - hw1, y1), Vector2(x2 - hw2, y2), pal["road_edge"], maxf(2.0, 6.0 * sc1), true)
		draw_line(Vector2(x1 + hw1, y1), Vector2(x2 + hw2, y2), pal["road_edge"], maxf(2.0, 6.0 * sc1), true)

		if sin(wy * 0.025 + _anim_time * 1.8) > 0.72:
			var rx: float = (x1 + x2) * 0.5 + sin(wy * 0.09) * (hw1 * 0.45)
			var ry: float = (y1 + y2) * 0.5
			draw_line(Vector2(rx - 18.0 * sc1, ry), Vector2(rx + 18.0 * sc1, ry), Color(1.0, 1.0, 1.0, 0.34), maxf(1.5, 3.0 * sc1), true)
		wy += step

func _draw_chapter_banner(ch_idx: int, sy: float, w: float, sc: float) -> void:
	var ch_info: Dictionary = LevelCatalog.get_chapter_info(ch_idx * CHAPTER_LEN + 1)
	var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
	var label_txt: String = "CHAPTER %d · %s" % [int(ch_info.get("chapter", 1)), String(ch_info.get("title", "TAMAN KUARSA"))]
	var font: Font = ThemeDB.fallback_font
	var fsz: int = clampi(int(round(17.0 * sc)), 10, 20)
	var tw: float = font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz).x
	var pw: float = clampf(tw + 42.0 * sc, 150.0 * sc, w - 56.0)
	var ph: float = maxf(22.0, 36.0 * sc)
	var bx: float = (w - pw) * 0.5
	var by: float = sy + 68.0 * sc
	draw_rect(Rect2(bx, by, pw, ph), pal["banner_bg"], true)
	draw_rect(Rect2(bx, by, pw, ph), Color(1, 1, 1, 0.90), false, maxf(1.4, 2.8 * sc))
	draw_string(font, Vector2(bx, by + ph * 0.68), label_txt, HORIZONTAL_ALIGNMENT_CENTER, pw, fsz, Color(1, 1, 1))

func _draw_crystal_ribbon(lv_min: int, lv_max: int, min_wy: float, max_wy: float) -> void:
	var wy_start: float = maxf(_world_y_for_level(lv_min), min_wy)
	var wy_end: float = minf(_world_y_for_level(lv_max), max_wy)
	var seg: float = 16.0
	var wy: float = wy_start
	var idx: int = int(floor(wy_start / seg))
	while wy < wy_end:
		var wy2: float = minf(wy + seg, wy_end)
		var sc: float = _depth_scale(wy)
		var p1 := Vector2(_path_x_at_world_y(wy), _world_to_screen_y(wy))
		var p2 := Vector2(_path_x_at_world_y(wy2), _world_to_screen_y(wy2))
		draw_line(p1 + Vector2(0, 5.5 * sc), p2 + Vector2(0, 5.5 * sc), Color(0.18, 0.16, 0.36, 0.24), maxf(6.0, 26.0 * sc), true)
		draw_line(p1, p2, Color(0.98, 0.99, 1.0), maxf(5.5, 23.5 * sc), true)
		var stripe_c: Color = Color(0.32, 0.84, 0.98) if (idx % 2 == 0) else Color(0.96, 0.54, 0.84)
		draw_line(p1, p2, stripe_c, maxf(3.0, 14.5 * sc), true)
		wy += seg
		idx += 1

func _draw_3d_medallion(
	pos: Vector2,
	r: float,
	sc: float,
	rim_dark: Color,
	rim_mid: Color,
	outer_ring: Color,
	face_dark: Color,
	face_main: Color,
	face_bright: Color,
	bounce_light: Color
) -> void:
	# 1. Bayangan jatuh lembut di permukaan planet
	draw_set_transform(pos + Vector2(0.0, 13.0 * sc), 0.0, Vector2(1.06, 0.86))
	draw_circle(Vector2.ZERO, r + 5.0 * sc, Color(0.12, 0.10, 0.28, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 2. Silinder ekstrusi 3D bawah (ketebalan fisik koin/medali)
	var ring_r: float = r + 5.8 * sc
	draw_circle(pos + Vector2(0.0, 9.5 * sc), ring_r, rim_dark)
	draw_circle(pos + Vector2(0.0, 6.2 * sc), ring_r, rim_dark.lerp(rim_mid, 0.52))
	draw_circle(pos + Vector2(0.0, 3.0 * sc), ring_r, rim_mid)

	# 3. Bingkai glossy luar + alur bevel dalam
	draw_circle(pos, ring_r, outer_ring)
	draw_circle(pos, r + 1.8 * sc, rim_dark.lerp(face_dark, 0.45))

	# 4. Kubah 3D bergradasi (bawah gelap -> tengah menyala -> atas terang)
	draw_circle(pos, r, face_dark)
	draw_circle(pos + Vector2(0.0, -2.6 * sc), r * 0.93, face_main)
	draw_circle(pos + Vector2(0.0, -r * 0.16), r * 0.74, face_bright)

	# 5. Pantulan cahaya bawah (rim bounce light khas ilustrasi 3D)
	draw_arc(pos, r * 0.86, 0.36, PI - 0.36, 26, bounce_light, maxf(2.0, 4.6 * sc), true)

	# 6. Kubah kilau kaca bening (glossy dome) di bagian atas + specular glint
	draw_set_transform(pos + Vector2(0.0, -r * 0.43), 0.0, Vector2(1.0, 0.52))
	draw_circle(Vector2.ZERO, r * 0.68, Color(1.0, 1.0, 1.0, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(pos + Vector2(-r * 0.34, -r * 0.40), r * 0.17, Color(1.0, 1.0, 1.0, 0.66))
	draw_circle(pos + Vector2(-r * 0.50, -r * 0.22), r * 0.08, Color(1.0, 1.0, 1.0, 0.52))

func _draw_3d_number(
	center: Vector2,
	r: float,
	sc: float,
	text: String,
	face_top: Color,
	face_main: Color,
	face_shade: Color,
	extrude_col: Color,
	outline_col: Color
) -> void:
	var font: Font = _get_bold_num_font()
	var d_len: int = text.length()
	var scale_ratio: float = 1.18 if d_len <= 2 else (0.94 if d_len == 3 else 0.76)
	var fsz: int = clampi(int(round(r * scale_ratio)), 16, 82)

	# Pastikan lebar angka selalu pas lega di dalam bulatan (termasuk 3-4 digit)
	var max_w: float = r * 1.48
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	if sz.x > max_w and sz.x > 1.0:
		fsz = maxi(14, int(floor(float(fsz) * (max_w / sz.x))))
		sz = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)

	var ascent: float = font.get_ascent(fsz)
	var depth_px: float = clampf(r * 0.16, 3.2, 11.0)
	var steps: int = clampi(int(round(depth_px / 1.4)), 3, 8)
	var outline_w: int = clampi(int(round(r * 0.145)), 3, 9)

	# Centering visual presisi di tengah bulatan (memperhitungkan cap-height & ketebalan ekstrusi 3D)
	var front_pos := Vector2(
		center.x - sz.x * 0.5,
		center.y + ascent * 0.335 - depth_px * 0.45
	)

	# 1. Drop shadow lembut di permukaan bulatan
	var sh_pos := front_pos + Vector2(0.0, depth_px + maxf(2.0, 3.6 * sc))
	var sh_col := Color(0.08, 0.04, 0.18, 0.36)
	draw_string_outline(font, sh_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline_w + 2, sh_col)
	draw_string(font, sh_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, sh_col)

	# 2. Ekstrusi 3D bertingkat (solid block 3D menonjol ke depan)
	var deep_ext: Color = extrude_col.darkened(0.32)
	var deep_out: Color = outline_col.darkened(0.24)
	for i in range(steps, 0, -1):
		var frac: float = float(i) / float(steps)
		var off := Vector2(0.0, depth_px * frac)
		var p_i := front_pos + off
		var out_c: Color = outline_col.lerp(deep_out, frac)
		var ext_c: Color = extrude_col.lerp(deep_ext, frac)
		draw_string_outline(font, p_i, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline_w, out_c)
		draw_string(font, p_i, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, ext_c)

	# 3. Outline kontras tajam di wajah depan
	draw_string_outline(font, front_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline_w, outline_col)

	# 4. Sculpted 3-tone 3D bevel: highlight atas putih terang -> bayangan bawah tipis -> wajah utama glossy
	var bevel_up := Vector2(0.0, -maxf(1.5, 2.7 * sc))
	var bevel_dn := Vector2(0.0, maxf(1.0, 1.7 * sc))
	draw_string(font, front_pos + bevel_up, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, face_top)
	draw_string(font, front_pos + bevel_dn, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, face_shade)
	draw_string(font, front_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, face_main)

	# 5. Sentuhan kilau kaca halus di sudut atas-kiri huruf
	draw_string(font, front_pos + Vector2(-maxf(0.7, 1.1 * sc), -maxf(0.9, 1.5 * sc)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1.0, 1.0, 1.0, 0.34))

func _draw_star_5(center: Vector2, outer_r: float, filled: bool) -> void:
	var inner_r: float = outer_r * 0.48
	var pts := PackedVector2Array()
	var sh_pts := PackedVector2Array()
	var sh_off := Vector2(0.0, maxf(1.4, outer_r * 0.22))
	for i in range(10):
		var ang: float = -PI * 0.5 + float(i) * (PI / 5.0)
		var rr: float = outer_r if (i % 2 == 0) else inner_r
		var pt := center + Vector2(cos(ang), sin(ang)) * rr
		pts.append(pt)
		sh_pts.append(pt + sh_off)
	var outline_pts := pts.duplicate()
	outline_pts.append(pts[0])
	draw_colored_polygon(sh_pts, Color(0.32, 0.18, 0.04, 0.45) if filled else Color(0.22, 0.16, 0.34, 0.35))
	draw_colored_polygon(pts, Color(1.0, 0.84, 0.14) if filled else Color(0.56, 0.50, 0.68, 0.68))
	draw_polyline(outline_pts, Color(1.0, 0.98, 0.86) if filled else Color(0.96, 0.94, 1.0, 0.82), maxf(1.3, outer_r * 0.17), true)
	if filled:
		draw_circle(center + Vector2(-outer_r * 0.18, -outer_r * 0.20), maxf(1.4, outer_r * 0.22), Color(1.0, 1.0, 1.0, 0.85))

func _draw_level_node(lv: int, pos: Vector2, unlocked: int, sc: float) -> void:
	var stars: int = SaveData.get_stars(lv)
	var is_active: bool = (lv == unlocked)
	var is_cleared: bool = (lv < unlocked or stars > 0)
	var is_selected: bool = (lv == _selected_level)

	# Bulatan level BESAR, 3D mantap & mudah disentuh
	var r: float = (62.0 if is_active else (54.0 if is_cleared else 46.0)) * sc
	_visible_node_hits.append({"id": lv, "pos": pos, "r": maxf(30.0, r)})

	if is_selected and not is_active:
		draw_arc(pos, r + 11.5 * sc, 0.0, TAU, 40, Color(0.16, 0.94, 1.0, 0.96), maxf(3.0, 5.6 * sc), true)

	if is_active:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.2)
		# Cincin aura berkilau cyan-magenta + partikel kilau mengorbit
		draw_circle(pos, r + (15.0 + pulse * 9.0) * sc, Color(0.22, 0.90, 1.0, 0.22 + pulse * 0.16))
		draw_circle(pos, r + (9.0 + pulse * 5.0) * sc, Color(1.0, 0.26, 0.64, 0.28 + pulse * 0.16))
		for sp_i in range(4):
			var sp_ang: float = _anim_time * 1.4 + float(sp_i) * (TAU / 4.0)
			var sp_p: Vector2 = pos + Vector2(cos(sp_ang), sin(sp_ang)) * (r + 13.0 * sc)
			draw_circle(sp_p, maxf(2.2, 4.2 * sc), Color(1.0, 0.98, 0.78, 0.85))
		_draw_3d_medallion(
			pos, r, sc,
			Color(0.46, 0.04, 0.26),
			Color(0.74, 0.10, 0.42),
			Color(1.0, 1.0, 1.0),
			Color(0.78, 0.09, 0.44),
			Color(0.96, 0.18, 0.56),
			Color(1.0, 0.42, 0.72),
			Color(1.0, 0.72, 0.88, 0.58)
		)
		_draw_3d_number(
			pos, r, sc, str(lv),
			Color(1.0, 1.0, 1.0),
			Color(1.0, 0.95, 0.98),
			Color(1.0, 0.78, 0.90),
			Color(0.94, 0.44, 0.72),
			Color(0.42, 0.03, 0.24)
		)
	elif is_cleared:
		# Mahkota emas 3D berlapis permata di atas medali level selesai
		var crown_y: float = -56.0
		var crown_sh := PackedVector2Array([
			pos + Vector2(-28.0, crown_y + 13.0) * sc,
			pos + Vector2(-34.0, crown_y - 12.0) * sc,
			pos + Vector2(-13.0, crown_y - 1.0) * sc,
			pos + Vector2(0.0, crown_y - 23.0) * sc,
			pos + Vector2(13.0, crown_y - 1.0) * sc,
			pos + Vector2(34.0, crown_y - 12.0) * sc,
			pos + Vector2(28.0, crown_y + 13.0) * sc,
		])
		var crown := PackedVector2Array([
			pos + Vector2(-28.0, crown_y + 10.0) * sc,
			pos + Vector2(-34.0, crown_y - 16.0) * sc,
			pos + Vector2(-13.0, crown_y - 4.0) * sc,
			pos + Vector2(0.0, crown_y - 26.0) * sc,
			pos + Vector2(13.0, crown_y - 4.0) * sc,
			pos + Vector2(34.0, crown_y - 16.0) * sc,
			pos + Vector2(28.0, crown_y + 10.0) * sc,
		])
		draw_colored_polygon(crown_sh, Color(0.68, 0.36, 0.02))
		draw_colored_polygon(crown, Color(1.0, 0.80, 0.14))
		draw_polyline(crown, Color(1.0, 0.98, 0.82), maxf(1.8, 2.8 * sc), true)
		# Permata mini di puncak mahkota
		draw_circle(pos + Vector2(0.0, crown_y - 25.0) * sc, maxf(2.6, 5.0 * sc), Color(0.24, 0.90, 1.0))
		draw_circle(pos + Vector2(-33.0, crown_y - 15.0) * sc, maxf(2.0, 3.8 * sc), Color(1.0, 0.36, 0.68))
		draw_circle(pos + Vector2(33.0, crown_y - 15.0) * sc, maxf(2.0, 3.8 * sc), Color(1.0, 0.36, 0.68))

		_draw_3d_medallion(
			pos, r, sc,
			Color(0.60, 0.30, 0.02),
			Color(0.84, 0.50, 0.06),
			Color(1.0, 0.97, 0.84),
			Color(0.86, 0.52, 0.04),
			Color(0.99, 0.70, 0.12),
			Color(1.0, 0.86, 0.34),
			Color(1.0, 0.95, 0.68, 0.62)
		)
		_draw_3d_number(
			pos, r, sc, str(lv),
			Color(1.0, 1.0, 0.98),
			Color(1.0, 0.97, 0.84),
			Color(1.0, 0.84, 0.44),
			Color(0.88, 0.48, 0.04),
			Color(0.46, 0.20, 0.01)
		)
		# 3 Bintang 5-sudut 3D di bawah bulatan
		for si in range(3):
			var sx: float = pos.x + float(si - 1) * 26.0 * sc
			var sy: float = pos.y + r + (19.0 if si == 1 else 15.5) * sc
			var filled: bool = (si < stars)
			_draw_star_5(Vector2(sx, sy), maxf(5.5, (12.0 if si == 1 else 10.5) * sc), filled)
	else:
		_draw_3d_medallion(
			pos, r, sc,
			Color(0.44, 0.26, 0.60),
			Color(0.64, 0.44, 0.80),
			Color(0.99, 0.98, 1.0),
			Color(0.68, 0.48, 0.86),
			Color(0.82, 0.62, 0.96),
			Color(0.90, 0.76, 1.0),
			Color(0.96, 0.88, 1.0, 0.58)
		)
		_draw_3d_number(
			pos, r, sc, str(lv),
			Color(1.0, 1.0, 1.0),
			Color(0.96, 0.92, 1.0),
			Color(0.82, 0.72, 0.96),
			Color(0.56, 0.36, 0.78),
			Color(0.32, 0.16, 0.50)
		)

func _draw_paper_standee_base(ground_pos: Vector2, half_w: float, sc: float, stand_y: float, hop_ratio: float = 0.0, rim_col: Color = Color(0.76, 0.72, 0.84, 0.92), aura_col: Color = Color(0.28, 0.88, 1.0, 0.0)) -> void:
	# Bayangan jatuh lembut di permukaan planet (mengecil saat melompat)
	var sh_scale: float = clampf(1.0 - hop_ratio * 0.42, 0.45, 1.0)
	var sh_w: float = half_w * 1.18 * sh_scale
	var sh_h: float = maxf(5.0, 13.0 * sc * sh_scale)
	draw_set_transform(ground_pos + Vector2(0.0, 5.5 * sc), 0.0, Vector2(1.0, sh_h / maxf(1.0, sh_w)))
	draw_circle(Vector2.ZERO, sh_w, Color(0.14, 0.12, 0.30, 0.30 * clampf(stand_y, 0.2, 1.0)))
	if aura_col.a > 0.02:
		draw_circle(Vector2.ZERO, sh_w * 1.16, Color(aura_col.r, aura_col.g, aura_col.b, aura_col.a * clampf(stand_y, 0.2, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Alas dudukan lipatan kertas putih (paper standee base) agar terasa seperti wayang kertas berdiri
	var base_w: float = half_w * 0.96 * sh_scale
	var base_h: float = maxf(4.5, 11.5 * sc * sh_scale)
	draw_set_transform(ground_pos + Vector2(0.0, 2.5 * sc), 0.0, Vector2(1.0, base_h / maxf(1.0, base_w)))
	draw_circle(Vector2.ZERO, base_w + 2.8 * sc, Color(rim_col.r, rim_col.g, rim_col.b, 0.94))
	draw_circle(Vector2.ZERO, base_w, Color(0.99, 0.99, 1.0, 0.98))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Garis celah lipatan kertas di tengah alas
	draw_line(
		ground_pos + Vector2(-base_w * 0.62, 2.2 * sc),
		ground_pos + Vector2(base_w * 0.62, 2.2 * sc),
		Color(rim_col.r * 0.88, rim_col.g * 0.88, rim_col.b * 0.92, 0.78),
		maxf(1.5, 2.4 * sc),
		true
	)

func _draw_kila_paper_puppet(
	ground_pos: Vector2,
	puppet_h: float,
	sc: float,
	stand_y: float,
	face_dir: float,
	tilt_shear: float,
	hop_px: float = 0.0,
	squash_x: float = 1.0,
	stretch_y: float = 1.0,
	show_sparkles: bool = true
) -> void:
	var aspect: float = 326.0 / 520.0
	if KILA_STANDEE_TEX != null and KILA_STANDEE_TEX.get_height() > 0:
		aspect = float(KILA_STANDEE_TEX.get_width()) / float(KILA_STANDEE_TEX.get_height())
	var puppet_w: float = puppet_h * aspect
	var hop_ratio: float = clampf(hop_px / maxf(1.0, 40.0 * sc), 0.0, 1.0)
	var skin: Dictionary = SaveData.get_skin_info()
	var skin_tint: Color = skin.get("tint", Color(1.0, 1.0, 1.0))
	var skin_aura: Color = skin.get("aura", Color(0.28, 0.88, 1.0))
	var skin_rim: Color = skin.get("base_rim", Color(0.76, 0.72, 0.84))
	var skin_sp: Color = skin.get("sparkle", Color(1.0, 0.90, 0.30))
	var is_special_skin: bool = String(skin.get("id", "classic")) != "classic"

	# 1. Alas lipatan kertas & bayangan kontak di permukaan bumi (dengan aura kostum Kila)
	_draw_paper_standee_base(ground_pos, puppet_w * 0.44, sc, stand_y, hop_ratio, skin_rim, Color(skin_aura.r, skin_aura.g, skin_aura.b, 0.28 if is_special_skin else 0.14))

	# 2. Transformasi engsel wayang kertas (berdiri dari dasar kaki ke atas, elastis & miring alami)
	var foot_pos := ground_pos + Vector2(0.0, -hop_px)
	var flip_sign: float = -1.0 if face_dir < 0.0 else 1.0
	var sx: float = flip_sign * squash_x * (1.0 + (1.0 - minf(1.0, stand_y)) * 0.12)
	var sy: float = maxf(0.05, stand_y * stretch_y)
	var xf := Transform2D(
		Vector2(sx, 0.0),
		Vector2(tilt_shear * sy, sy),
		foot_pos
	)
	draw_set_transform_matrix(xf)

	# 3. Aura bercahaya lembut di belakang wayang kertas jika memakai kostum spesial
	var dst := Rect2(-puppet_w * 0.5, -puppet_h + 6.0 * sc, puppet_w, puppet_h)
	if is_special_skin and stand_y > 0.35:
		var glow_pulse: float = 0.5 + 0.5 * sin(_anim_time * 3.8)
		draw_circle(Vector2(0.0, -puppet_h * 0.52), puppet_w * (0.56 + glow_pulse * 0.07), Color(skin_aura.r, skin_aura.g, skin_aura.b, 0.20 + glow_pulse * 0.10))

	# 4. Gambar figur Wayang Kertas Kila (berjangkar di kaki y=0 hingga y=-puppet_h)
	if KILA_STANDEE_TEX != null:
		# Bayangan tipis belakang kertas untuk kedalaman 2.5D ekstra
		draw_texture_rect(KILA_STANDEE_TEX, Rect2(dst.position + Vector2(3.5 * sc * flip_sign, 3.0 * sc), dst.size), false, Color(0.16, 0.12, 0.30, 0.22))
		draw_texture_rect(KILA_STANDEE_TEX, dst, false, skin_tint)
	else:
		# Fallback aman jika tekstur belum termuat
		draw_circle(Vector2(0.0, -puppet_h * 0.5), puppet_w * 0.42, Color(1.0, 1.0, 1.0))
		draw_circle(Vector2(0.0, -puppet_h * 0.5), puppet_w * 0.35, skin_aura)

	# 5. Kilau bintang kristal kecil berkedip di sekitar tongkat & mahkota Kila
	if show_sparkles and stand_y > 0.65:
		var sp1: float = 0.45 + 0.55 * sin(_anim_time * 5.2)
		var sp2: float = 0.45 + 0.55 * sin(_anim_time * 4.4 + 2.1)
		var wand_tip := Vector2(puppet_w * 0.40, -puppet_h * 0.50)
		var crown_tip := Vector2(puppet_w * 0.01, -puppet_h * 0.94)
		_draw_star_5(wand_tip, maxf(3.5, 8.5 * sc * sp1), true)
		_draw_star_5(crown_tip, maxf(2.8, 6.5 * sc * sp2), true)
		if is_special_skin:
			var orb_ang: float = _anim_time * 2.4
			var orb_p := Vector2(cos(orb_ang) * puppet_w * 0.44, -puppet_h * 0.56 + sin(orb_ang * 1.4) * puppet_h * 0.18)
			draw_circle(orb_p, maxf(2.6, 5.0 * sc), Color(skin_sp.r, skin_sp.g, skin_sp.b, 0.92))

	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_active_kila_puppet(node_pos: Vector2, wy: float, sc: float, w: float) -> void:
	var node_r: float = 62.0 * sc
	var stand_y: float = _standee_unfold(wy)
	if stand_y <= 0.06:
		return

	# Figur wayang kertas AGAK BESAR & menonjol (~206px * sc -> ~230px di titik fokus!)
	var puppet_h: float = 206.0 * sc
	var aspect: float = 326.0 / 520.0
	var puppet_w: float = puppet_h * aspect

	# Tempatkan Kila di sisi layar yang paling lega di samping bulatan level aktif
	var side_sign: float = -1.0 if node_pos.x > w * 0.5 else 1.0
	var target_x: float = node_pos.x + side_sign * (node_r + puppet_w * 0.47)
	var min_x: float = puppet_w * 0.52 + 8.0
	var max_x: float = maxf(min_x, w - puppet_w * 0.52 - 8.0)
	var kx: float = clampf(target_x, min_x, max_x)
	var ky: float = node_pos.y + node_r * 0.78

	# Gerak hidup wayang kertas: napas ceria, goyang lembut, & condong mengikuti kecepatan scroll
	var vel_norm: float = clampf(_smooth_vel / 1400.0, -1.0, 1.0)
	var idle_sway: float = sin(_anim_time * 2.7) * 0.058
	var scroll_tilt: float = -vel_norm * 0.22 * side_sign
	var breath_y: float = 1.0 + sin(_anim_time * 3.8) * 0.026 + absf(vel_norm) * sin(_anim_time * 10.0) * 0.045
	var breath_x: float = 1.0 - (breath_y - 1.0) * 0.45
	# Hadapkan tangan melambai Kila ke arah bulatan level (side_sign > 0 berarti di kanan bulatan -> tangan kiri melambai ke kiri!)
	var face_dir: float = 1.0 if side_sign > 0.0 else -1.0

	_draw_kila_paper_puppet(
		Vector2(kx, ky),
		puppet_h,
		sc,
		stand_y,
		face_dir,
		(idle_sway + scroll_tilt) * clampf(stand_y, 0.0, 1.0),
		0.0,
		breath_x,
		breath_y,
		true
	)

	# Simpan hitbox figur wayang kertas agar bisa langsung di-tap untuk main level aktif!
	_active_puppet_visible = true
	_active_puppet_rect = Rect2(kx - puppet_w * 0.52, ky - puppet_h * stand_y, puppet_w * 1.04, puppet_h * stand_y + 12.0 * sc)

func _draw_floating_avatar_pin(unlocked: int, w: float, h: float) -> void:
	var active_sy: float = _world_to_screen_y(_world_y_for_level(unlocked))
	var off_bottom: bool = active_sy > h - BOTTOM_SAFE_MARGIN + 20.0
	var off_top: bool = active_sy < TOP_SAFE_MARGIN - 20.0
	if not off_bottom and not off_top:
		_floating_pin_visible = false
		return

	_floating_pin_visible = true
	var bob: float = sin(_anim_time * 4.5) * 4.5
	var pin_x: float = w * 0.5
	var pin_y: float = (h - BOTTOM_SAFE_MARGIN - 34.0 + bob) if off_bottom else (TOP_SAFE_MARGIN + 44.0 + bob)
	var dir_y: float = 1.0 if off_bottom else -1.0

	# Bayangan & pin penunjuk putih glossy
	var tri := PackedVector2Array([
		Vector2(pin_x - 28.0, pin_y + dir_y * 12.0),
		Vector2(pin_x + 28.0, pin_y + dir_y * 12.0),
		Vector2(pin_x, pin_y + dir_y * 52.0),
	])
	var tri_sh := PackedVector2Array([
		Vector2(pin_x - 28.0, pin_y + dir_y * 12.0 + 4.0),
		Vector2(pin_x + 28.0, pin_y + dir_y * 12.0 + 4.0),
		Vector2(pin_x, pin_y + dir_y * 52.0 + 4.0),
	])
	draw_colored_polygon(tri_sh, Color(0.14, 0.12, 0.30, 0.24))
	draw_circle(Vector2(pin_x, pin_y + 4.0), 44.0, Color(0.14, 0.12, 0.30, 0.24))
	var pin_skin: Dictionary = SaveData.get_skin_info()
	var pin_aura: Color = pin_skin.get("aura", Color(0.28, 0.84, 0.98))
	var pin_tint: Color = pin_skin.get("tint", Color(1.0, 1.0, 1.0))
	draw_colored_polygon(tri, Color(1.0, 0.99, 1.0))
	draw_circle(Vector2(pin_x, pin_y), 43.0, Color(1.0, 0.99, 1.0))
	draw_circle(Vector2(pin_x, pin_y), 37.5, pin_aura)
	draw_circle(Vector2(pin_x, pin_y), 34.0, Color(0.88, 0.96, 1.0))

	# Mini wayang kertas Kila pop-up berdiri di dalam pin locator
	if KILA_STANDEE_TEX != null:
		var mh: float = 82.0
		var mw: float = mh * (float(KILA_STANDEE_TEX.get_width()) / float(maxi(1, KILA_STANDEE_TEX.get_height())))
		draw_texture_rect(KILA_STANDEE_TEX, Rect2(pin_x - mw * 0.5, pin_y - mh * 0.56, mw, mh), false, pin_tint)
	_floating_pin_rect = Rect2(pin_x - 50.0, pin_y - 52.0, 100.0, 104.0)

func _draw_walking_avatar() -> void:
	var cur_wy: float = (_walk_level_f - 1.0) * STEP_Y
	var sc: float = _depth_scale(cur_wy)
	var wx: float = _path_x_at_world_y(cur_wy)
	var wy_s: float = _world_to_screen_y(cur_wy)
	var hop_wave: float = absf(sin(_walk_prog * PI * 4.0))
	var hop: float = hop_wave * 34.0 * sc
	# Jejak kilau emas di sepanjang jalan di belakang wayang kertas Kila
	for k in range(1, 5):
		var trail_lv: float = maxf(float(_walk_from), _walk_level_f - float(k) * 0.14)
		var t_wy: float = (trail_lv - 1.0) * STEP_Y
		var t_sc: float = _depth_scale(t_wy)
		var tp := Vector2(_path_x_at_world_y(t_wy), _world_to_screen_y(t_wy))
		var alpha: float = (1.0 - float(k) * 0.22) * 0.72
		draw_circle(tp, maxf(3.0, (12.0 - float(k) * 2.0) * t_sc), Color(1.0, 0.90, 0.34, alpha))
	var tilt: float = sin(_walk_prog * PI * 4.0) * 0.14
	var stretch_y: float = lerpf(0.92, 1.09, hop_wave)
	var squash_x: float = lerpf(1.08, 0.93, hop_wave)
	var next_x: float = _path_x_at_world_y(cur_wy + 20.0)
	var face_dir: float = 1.0 if next_x >= wx else -1.0
	_draw_kila_paper_puppet(
		Vector2(wx, wy_s + 16.0 * sc),
		196.0 * sc,
		sc,
		1.0,
		face_dir,
		tilt,
		hop,
		squash_x,
		stretch_y,
		true
	)
