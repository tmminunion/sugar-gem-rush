extends Control
# SagaMapCanvas.gd — Controller Peta Dunia Planet Kilara (Infinity Loop melengkung seperti bumi, Paper Standee Pop-Up & Maskot Kila).
# Palet biome ada di scripts/saga/SagaBiomes.gd; dekorasi kertas pop-up & jembatan ada di scripts/saga/SagaPropsRenderer.gd.

signal level_tapped(level_id: int)
signal chapter_changed(chapter_info: Dictionary)
signal advance_animation_finished(to_level: int)

const SagaBiomes = preload("res://scripts/saga/SagaBiomes.gd")
const SagaProps = preload("res://scripts/saga/SagaPropsRenderer.gd")

const STEP_Y: float = 166.0
const CHAPTER_LEN: int = 10
const CHAPTER_H: float = STEP_Y * float(CHAPTER_LEN)
const MIN_SCROLL_Y: float = -120.0
const TOP_SAFE_MARGIN: float = 128.0
const BOTTOM_SAFE_MARGIN: float = 165.0
const PLANET_RADIUS_WY: float = 640.0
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
var _visible_node_hits: Array = []
var _walk_active: bool = false
var _walk_level_f: float = 1.0
var _walk_from: int = 1
var _walk_to: int = 1
var _walk_prog: float = 0.0
var _walk_burst_t: float = 0.0
var _walk_burst_lv: int = -1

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
	var unlocked: int = maxi(1, SaveData.unlocked_level)
	for lv in range(lv_max, lv_min - 1, -1):
		var wy: float = _world_y_for_level(lv)
		if wy < min_wy or wy > max_wy:
			continue
		var sy: float = _world_to_screen_y(wy)
		if sy < hy - 4.0 or sy > h + 110.0:
			continue
		var pop_sc: float = clampf(0.45 + _standee_unfold(wy) * 0.55, 0.45, 1.08)
		_draw_level_node(lv, Vector2(_path_x_at_world_y(wy), sy), unlocked, _depth_scale(wy) * pop_sc)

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
	var by: float = sy + 52.0 * sc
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
		draw_line(p1 + Vector2(0, 5.0 * sc), p2 + Vector2(0, 5.0 * sc), Color(0.18, 0.16, 0.36, 0.22), maxf(5.0, 21.0 * sc), true)
		draw_line(p1, p2, Color(0.98, 0.99, 1.0), maxf(4.5, 19.0 * sc), true)
		var stripe_c: Color = Color(0.32, 0.84, 0.98) if (idx % 2 == 0) else Color(0.96, 0.54, 0.84)
		draw_line(p1, p2, stripe_c, maxf(2.5, 11.5 * sc), true)
		wy += seg
		idx += 1

func _draw_level_node(lv: int, pos: Vector2, unlocked: int, sc: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var stars: int = SaveData.get_stars(lv)
	var is_active: bool = (lv == unlocked)
	var is_cleared: bool = (lv < unlocked or stars > 0)
	var is_selected: bool = (lv == _selected_level)

	# Bulatan level lebih besar, mantap & mudah disentuh
	var r: float = (46.0 if is_active else (39.0 if is_cleared else 32.0)) * sc
	_visible_node_hits.append({"id": lv, "pos": pos, "r": maxf(24.0, r)})
	# Bayangan jatuh lembut di tanah
	draw_circle(pos + Vector2(0, 8.5 * sc), r + 3.0 * sc, Color(0.14, 0.14, 0.34, 0.26))

	if is_selected and not is_active:
		draw_arc(pos, r + 9.0 * sc, 0.0, TAU, 36, Color(0.16, 0.92, 1.0, 0.95), maxf(2.5, 4.8 * sc), true)

	if is_active:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.2)
		# Cincin aura berkilau cyan-magenta
		draw_circle(pos, r + (11.0 + pulse * 8.0) * sc, Color(0.24, 0.88, 1.0, 0.22 + pulse * 0.16))
		draw_circle(pos, r + (6.0 + pulse * 4.0) * sc, Color(1.0, 0.28, 0.64, 0.26 + pulse * 0.16))
		# Rim tebal 3D & bingkai putih glossy
		draw_circle(pos + Vector2(0, 4.5 * sc), r + 5.0 * sc, Color(0.62, 0.08, 0.36))
		draw_circle(pos, r + 5.2 * sc, Color(1.0, 1.0, 1.0))
		draw_circle(pos, r, Color(0.94, 0.16, 0.54))
		# Kilau kaca 3D atas & cahaya dalam
		draw_circle(pos + Vector2(-10.0, -13.0) * sc, r * 0.44, Color(1.0, 0.68, 0.86, 0.48))
		draw_circle(pos + Vector2(-14.0, -17.0) * sc, r * 0.16, Color(1.0, 1.0, 1.0, 0.72))
		var afsz: int = clampi(int(round((32.0 if lv < 1000 else 24.0) * sc)), 14, 36)
		draw_string(font, Vector2(pos.x - 52.0 * sc, pos.y + float(afsz) * 0.38 + 2.0 * sc), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 104.0 * sc, afsz, Color(0.42, 0.04, 0.24, 0.65))
		draw_string(font, Vector2(pos.x - 52.0 * sc, pos.y + float(afsz) * 0.36), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 104.0 * sc, afsz, Color(1, 1, 1))
		if not _walk_active:
			var bob: float = sin(_anim_time * 3.4) * 5.5 * sc
			var av_side: float = -1.0 if pos.x > size.x * 0.5 else 1.0
			_draw_avatar_badge(Vector2(pos.x + av_side * 80.0 * sc, pos.y - 8.0 * sc + bob), 30.0 * sc, true)
	elif is_cleared:
		var crown_y: float = -41.0
		var crown := PackedVector2Array([
			pos + Vector2(-22.0, crown_y + 8.0) * sc,
			pos + Vector2(-27.0, crown_y - 13.0) * sc,
			pos + Vector2(-10.0, crown_y - 3.0) * sc,
			pos + Vector2(0.0, crown_y - 20.0) * sc,
			pos + Vector2(10.0, crown_y - 3.0) * sc,
			pos + Vector2(27.0, crown_y - 13.0) * sc,
			pos + Vector2(22.0, crown_y + 8.0) * sc,
		])
		draw_colored_polygon(crown, Color(1.0, 0.78, 0.14))
		draw_polyline(crown, Color(1.0, 0.97, 0.78), maxf(1.5, 2.4 * sc), true)
		draw_circle(pos + Vector2(0, 4.0 * sc), r + 4.2 * sc, Color(0.76, 0.44, 0.04))
		draw_circle(pos, r + 4.2 * sc, Color(1.0, 0.97, 0.84))
		draw_circle(pos, r, Color(0.98, 0.68, 0.10))
		draw_circle(pos + Vector2(-9.0, -11.0) * sc, r * 0.44, Color(1.0, 0.96, 0.70, 0.48))
		draw_circle(pos + Vector2(-13.0, -15.0) * sc, r * 0.15, Color(1.0, 1.0, 1.0, 0.72))
		var cfsz: int = clampi(int(round((26.0 if lv < 1000 else 20.0) * sc)), 12, 30)
		draw_string(font, Vector2(pos.x - 46.0 * sc, pos.y + float(cfsz) * 0.38 + 2.0 * sc), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 92.0 * sc, cfsz, Color(0.54, 0.28, 0.02, 0.62))
		draw_string(font, Vector2(pos.x - 46.0 * sc, pos.y + float(cfsz) * 0.36), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 92.0 * sc, cfsz, Color(1, 1, 1))
		for si in range(3):
			var sx: float = pos.x + float(si - 1) * 20.0 * sc
			var sy: float = pos.y + r + 13.0 * sc
			var filled: bool = (si < stars)
			draw_circle(Vector2(sx, sy), maxf(3.5, 8.2 * sc), Color(1.0, 1.0, 1.0, 0.90))
			draw_circle(Vector2(sx, sy), maxf(2.6, 6.4 * sc), Color(1.0, 0.84, 0.14) if filled else Color(0.52, 0.46, 0.64, 0.55))
			if filled:
				draw_circle(Vector2(sx - 1.8 * sc, sy - 1.8 * sc), maxf(1.2, 2.3 * sc), Color(1, 1, 1, 0.88))
	else:
		draw_circle(pos + Vector2(0, 3.5 * sc), r + 3.2 * sc, Color(0.64, 0.44, 0.78, 0.72))
		draw_circle(pos, r + 3.4 * sc, Color(0.99, 0.98, 1.0))
		draw_circle(pos, r, Color(0.84, 0.64, 0.96))
		draw_circle(pos + Vector2(-7.0, -9.0) * sc, r * 0.42, Color(1, 1, 1, 0.44))
		draw_circle(pos + Vector2(-10.0, -12.0) * sc, r * 0.14, Color(1, 1, 1, 0.72))
		var lfsz: int = clampi(int(round((20.0 if lv < 1000 else 15.0) * sc)), 11, 22)
		draw_string(font, Vector2(pos.x - 40.0 * sc, pos.y + float(lfsz) * 0.36), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 80.0 * sc, lfsz, Color(0.42, 0.22, 0.58, 0.92))

func _draw_avatar_badge(center: Vector2, r: float, show_alert: bool) -> void:
	# Maskot orisinil "Kila" (roh kristal berlian cyan-magenta bermahkota emas mini)
	draw_circle(center + Vector2(0, 4.5), r + 4.0, Color(0.16, 0.12, 0.32, 0.26))
	draw_circle(center, r + 4.2, Color(1.0, 1.0, 1.0))
	draw_circle(center, r + 1.5, Color(0.28, 0.84, 0.98))
	draw_circle(center, r - 1.2, Color(0.86, 0.94, 1.0))

	# Tubuh kristal berlian faset Kila
	var kr: float = r * 0.78
	var gem_poly := PackedVector2Array([
		center + Vector2(0.0, -kr * 0.95),
		center + Vector2(kr * 0.92, -kr * 0.18),
		center + Vector2(kr * 0.62, kr * 0.76),
		center + Vector2(0.0, kr * 0.98),
		center + Vector2(-kr * 0.62, kr * 0.76),
		center + Vector2(-kr * 0.92, -kr * 0.18),
	])
	draw_colored_polygon(gem_poly, Color(0.32, 0.86, 0.98))
	# Faset kanan ungu-magenta lembut
	var facet_r := PackedVector2Array([
		center + Vector2(0.0, -kr * 0.95),
		center + Vector2(kr * 0.92, -kr * 0.18),
		center + Vector2(kr * 0.62, kr * 0.76),
		center + Vector2(0.0, kr * 0.98),
	])
	draw_colored_polygon(facet_r, Color(0.76, 0.44, 0.98, 0.58))
	# Kilau faset atas kaca bening
	var facet_top := PackedVector2Array([
		center + Vector2(0.0, -kr * 0.95),
		center + Vector2(kr * 0.52, -kr * 0.32),
		center + Vector2(-kr * 0.52, -kr * 0.32),
	])
	draw_colored_polygon(facet_top, Color(1.0, 1.0, 1.0, 0.52))
	draw_polyline(gem_poly, Color(1.0, 1.0, 1.0, 0.92), maxf(1.2, r * 0.06), true)

	# Mata berbinar, pipi merona, & senyum ceria Kila
	var ex: float = r * 0.27
	var ey: float = -r * 0.06
	var er: float = maxf(2.4, r * 0.15)
	draw_circle(center + Vector2(-ex, ey), er, Color(0.16, 0.14, 0.34))
	draw_circle(center + Vector2(ex, ey), er, Color(0.16, 0.14, 0.34))
	draw_circle(center + Vector2(-ex - er * 0.25, ey - er * 0.28), er * 0.42, Color(1, 1, 1))
	draw_circle(center + Vector2(ex - er * 0.25, ey - er * 0.28), er * 0.42, Color(1, 1, 1))
	draw_circle(center + Vector2(-ex * 1.25, ey + er * 1.15), er * 0.55, Color(1.0, 0.52, 0.70, 0.58))
	draw_circle(center + Vector2(ex * 1.25, ey + er * 1.15), er * 0.55, Color(1.0, 0.52, 0.70, 0.58))
	draw_arc(center + Vector2(0.0, r * 0.14), r * 0.22, 0.18, PI - 0.18, 10, Color(0.24, 0.12, 0.38), maxf(1.8, r * 0.08), true)

	# Mahkota emas mini Kila di atas
	var cbase := center + Vector2(0.0, -r * 0.84)
	var cw: float = r * 0.44
	var ch: float = r * 0.36
	var crown := PackedVector2Array([
		cbase + Vector2(-cw, ch * 0.35),
		cbase + Vector2(-cw * 1.1, -ch * 0.55),
		cbase + Vector2(-cw * 0.38, 0.0),
		cbase + Vector2(0.0, -ch * 0.85),
		cbase + Vector2(cw * 0.38, 0.0),
		cbase + Vector2(cw * 1.1, -ch * 0.55),
		cbase + Vector2(cw, ch * 0.35),
	])
	draw_colored_polygon(crown, Color(1.0, 0.82, 0.18))
	draw_polyline(crown, Color(1.0, 0.98, 0.80), maxf(1.0, r * 0.05), true)

	if show_alert:
		var badge_p := center + Vector2(r * 0.84, -r * 0.80)
		draw_circle(badge_p, maxf(8.0, r * 0.36), Color(1.0, 0.96, 0.98))
		draw_circle(badge_p, maxf(6.5, r * 0.29), Color(0.96, 0.18, 0.34))
		var bsz: int = clampi(int(round(r * 0.48)), 10, 16)
		draw_string(ThemeDB.fallback_font, badge_p + Vector2(-8.0, float(bsz) * 0.36), "!", HORIZONTAL_ALIGNMENT_CENTER, 16.0, bsz, Color(1, 1, 1))

func _draw_floating_avatar_pin(unlocked: int, w: float, h: float) -> void:
	var active_sy: float = _world_to_screen_y(_world_y_for_level(unlocked))
	var off_bottom: bool = active_sy > h - BOTTOM_SAFE_MARGIN + 20.0
	var off_top: bool = active_sy < TOP_SAFE_MARGIN - 20.0
	if not off_bottom and not off_top:
		_floating_pin_visible = false
		return

	_floating_pin_visible = true
	var bob: float = sin(_anim_time * 4.5) * 4.0
	var pin_x: float = w * 0.5
	var pin_y: float = (h - BOTTOM_SAFE_MARGIN - 26.0 + bob) if off_bottom else (TOP_SAFE_MARGIN + 34.0 + bob)
	var dir_y: float = 1.0 if off_bottom else -1.0

	var tri := PackedVector2Array([
		Vector2(pin_x - 24.0, pin_y + dir_y * 10.0),
		Vector2(pin_x + 24.0, pin_y + dir_y * 10.0),
		Vector2(pin_x, pin_y + dir_y * 44.0),
	])
	draw_colored_polygon(tri, Color(1.0, 0.98, 1.0))
	draw_circle(Vector2(pin_x, pin_y), 35.0, Color(1.0, 0.98, 1.0))
	_draw_avatar_badge(Vector2(pin_x, pin_y), 28.0, false)
	_floating_pin_rect = Rect2(pin_x - 44.0, pin_y - 44.0, 88.0, 88.0)

func _draw_walking_avatar() -> void:
	var cur_wy: float = (_walk_level_f - 1.0) * STEP_Y
	var sc: float = _depth_scale(cur_wy)
	var wx: float = _path_x_at_world_y(cur_wy)
	var wy_s: float = _world_to_screen_y(cur_wy)
	var hop: float = absf(sin(_walk_prog * PI * 4.0)) * 22.0 * sc
	# Jejak kilau emas di sepanjang jalan di belakang maskot Kila
	for k in range(1, 5):
		var trail_lv: float = maxf(float(_walk_from), _walk_level_f - float(k) * 0.14)
		var t_wy: float = (trail_lv - 1.0) * STEP_Y
		var t_sc: float = _depth_scale(t_wy)
		var tp := Vector2(_path_x_at_world_y(t_wy), _world_to_screen_y(t_wy))
		var alpha: float = (1.0 - float(k) * 0.22) * 0.72
		draw_circle(tp, maxf(3.0, (11.0 - float(k) * 1.8) * t_sc), Color(1.0, 0.90, 0.34, alpha))
	_draw_avatar_badge(Vector2(wx, wy_s - 14.0 * sc - hop), 30.0 * sc, false)
