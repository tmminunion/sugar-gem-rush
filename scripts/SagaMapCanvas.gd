extends Control
# SagaMapCanvas.gd — Controller Peta Saga vertikal Infinity Loop (scroll, kurva S, node level, & pin avatar).
# Palet biome ada di scripts/saga/SagaBiomes.gd; dekorasi & jembatan ada di scripts/saga/SagaPropsRenderer.gd.

signal level_tapped(level_id: int)
signal chapter_changed(chapter_info: Dictionary)

const SagaBiomes = preload("res://scripts/saga/SagaBiomes.gd")
const SagaProps = preload("res://scripts/saga/SagaPropsRenderer.gd")

const STEP_Y: float = 148.0
const CHAPTER_LEN: int = 10
const CHAPTER_H: float = STEP_Y * float(CHAPTER_LEN)
const MIN_SCROLL_Y: float = -110.0
const TOP_SAFE_MARGIN: float = 128.0
const BOTTOM_SAFE_MARGIN: float = 165.0
const PLANET_RADIUS_WY: float = 590.0
const MAX_HORIZON_RAD: float = 1.44
const MIN_BOTTOM_RAD: float = -0.82

var scroll_y: float = 0.0
var _vel_y: float = 0.0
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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_selected_level = maxi(1, SaveData.unlocked_level)
	scroll_y = _world_y_for_level(_selected_level)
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
		_emit_chapter_if_changed()
		queue_redraw()
		return
	_focus_tween = create_tween()
	_focus_tween.tween_property(self, "scroll_y", target_y, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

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

func _is_on_planet_face(wy: float) -> bool:
	var th: float = _world_theta(wy)
	return th >= MIN_BOTTOM_RAD - 0.35 and th <= MAX_HORIZON_RAD + 0.06

func _depth_scale(wy: float) -> float:
	var th: float = clampf(_world_theta(wy), MIN_BOTTOM_RAD, MAX_HORIZON_RAD)
	# Mengecil ke arah cakrawala atas (0.34x) dan membesar di dekat kamera bawah (1.16x)
	var cos_v: float = cos(clampf(th - 0.08, -0.85, 1.48))
	return clampf(0.28 + cos_v * 0.88, 0.30, 1.16)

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
	var amp: float = minf(w * 0.27, 178.0) * sc
	var t: float = wy / STEP_Y
	var phase: float = fposmod(t, float(CHAPTER_LEN))
	var dist_bridge: float = minf(phase, float(CHAPTER_LEN) - phase)
	var bridge_pinch: float = clampf((dist_bridge - 0.15) / 1.15, 0.12, 1.0)
	var wave: float = sin(t * 0.78 + 0.35) * 0.84 + sin(t * 0.34) * 0.16
	return cx + wave * amp * bridge_pinch

func _process(delta: float) -> void:
	_anim_time += delta
	if not _dragging:
		if absf(_vel_y) > 2.0:
			scroll_y += _vel_y * delta
			_vel_y *= pow(0.06, delta)
			if scroll_y < MIN_SCROLL_Y:
				scroll_y = lerpf(scroll_y, MIN_SCROLL_Y, minf(1.0, delta * 14.0))
				_vel_y *= 0.45
		elif scroll_y < MIN_SCROLL_Y:
			scroll_y = lerpf(scroll_y, MIN_SCROLL_Y, minf(1.0, delta * 12.0))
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
			scroll_y = maxf(MIN_SCROLL_Y, scroll_y + 165.0)
			_vel_y = 220.0
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if _focus_tween != null and is_instance_valid(_focus_tween):
				_focus_tween.kill()
			scroll_y = maxf(MIN_SCROLL_Y, scroll_y - 165.0)
			_vel_y = -220.0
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
		var r: float = float(d.get("r", 34.0)) + 14.0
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

	# 1. Langit Pastel & Awan Melayang di Atas Cakrawala Planet
	_draw_planet_sky_and_horizon(w, h, hy)

	# 2. Permukaan Planet Melengkung (slice dari cakrawala atas ke bawah)
	for ch_idx in range(ch_end, ch_start - 1, -1):
		_draw_biome_chunk(ch_idx, w, min_wy, max_wy)

	_draw_corridor_river(min_wy, max_wy, w)

	# 3. Props & Dekorasi di-render back-to-front (dari cakrawala ke bawah) dengan skala perspektif bumi!
	var biome_count: int = SagaBiomes.get_count()
	for ch_idx in range(ch_end, ch_start - 1, -1):
		var biome_idx: int = posmod(ch_idx, biome_count)
		var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
		var wy_base: float = float(ch_idx) * CHAPTER_H
		for slot_i in range(4, -1, -1):
			var wy: float = wy_base + (float(slot_i) + 0.55) * (CHAPTER_H / 5.0)
			if wy < min_wy or wy > max_wy:
				continue
			var sy: float = _world_to_screen_y(wy)
			if sy < hy - 12.0 or sy > h + 150.0:
				continue
			var sc: float = _depth_scale(wy)
			var px: float = _path_x_at_world_y(wy)
			var spread: float = minf(w * 0.34, 218.0) * sc
			var left_x: float = maxf(36.0, px - spread)
			var right_x: float = minf(w - 36.0, px + spread)
			var use_left: bool = ((ch_idx + slot_i) % 2) == 0
			var pos_main := Vector2(left_x if use_left else right_x, sy)
			var pos_alt := Vector2(right_x if use_left else left_x, sy + 24.0 * sc)
			draw_set_transform(pos_main, 0.0, Vector2(sc, sc))
			SagaProps.draw_biome_prop(self, biome_idx, slot_i, ch_idx, Vector2.ZERO, (pos_alt - pos_main) / maxf(0.25, sc), use_left, _anim_time)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var wy_bot: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
		SagaProps.draw_ambient_particles(self, ch_idx, biome_idx, pal["particle"], wy_bot, CHAPTER_H, w, _anim_time, Callable(self, "_world_to_screen_y"))

	# 4. Jembatan Antar-Bioma berskala perspektif bumi
	for ch_idx in range(ch_end, maxi(1, ch_start) - 1, -1):
		var bridge_wy: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
		if bridge_wy >= min_wy and bridge_wy <= max_wy:
			var pal_b: Dictionary = SagaBiomes.get_palette(ch_idx)
			var bsc: float = _depth_scale(bridge_wy)
			var bpos := Vector2(_path_x_at_world_y(bridge_wy), _world_to_screen_y(bridge_wy))
			draw_set_transform(bpos, 0.0, Vector2(bsc, bsc))
			SagaProps.draw_chapter_bridge(self, 0.0, 0.0, pal_b["accent"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for ch_idx in range(ch_end, ch_start - 1, -1):
		var banner_wy: float = float(ch_idx) * CHAPTER_H + STEP_Y * 0.12
		if banner_wy >= min_wy and banner_wy <= max_wy:
			var by: float = _world_to_screen_y(banner_wy)
			if by >= hy + 8.0 and by <= h + 70.0:
				_draw_chapter_banner(ch_idx, by, w, _depth_scale(banner_wy))

	var lv_min: int = maxi(1, int(floor(min_wy / STEP_Y)) - 1)
	var lv_max: int = maxi(lv_min + 1, int(ceil(max_wy / STEP_Y)) + 1)
	_draw_candy_ribbon(lv_min, lv_max, min_wy, max_wy)

	# 5. Node Level dari cakrawala ke depan (perspektif bola bumi)
	_visible_node_hits.clear()
	var unlocked: int = maxi(1, SaveData.unlocked_level)
	for lv in range(lv_max, lv_min - 1, -1):
		var wy: float = _world_y_for_level(lv)
		if wy < min_wy or wy > max_wy:
			continue
		var sy: float = _world_to_screen_y(wy)
		if sy < hy - 4.0 or sy > h + 90.0:
			continue
		_draw_level_node(lv, Vector2(_path_x_at_world_y(wy), sy), unlocked, _depth_scale(wy))

	# 6. Lengkungan kabut atmosfer cakrawala lembut agar planet terasa bulat nyata
	draw_rect(Rect2(0.0, hy - 8.0, w, 34.0), Color(0.95, 0.96, 1.0, 0.24), true)
	draw_rect(Rect2(0.0, hy + 24.0, w, 24.0), Color(0.95, 0.96, 1.0, 0.10), true)

	_draw_floating_avatar_pin(unlocked, w, h)

func _draw_planet_sky_and_horizon(w: float, _h: float, hy: float) -> void:
	# Gradien langit pastel cerah di atas cakrawala bumi
	var bands: int = 6
	var bh: float = (hy + 26.0) / float(bands)
	var sky_top := Color(0.76, 0.88, 1.0)
	var sky_bot := Color(1.0, 0.90, 0.96)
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
		var rh: float = 42.0 * bsc
		draw_rect(Rect2(0.0, yb - rh * 0.5, w, rh), Color(0.24, 0.62, 0.90, 0.72), true)
		draw_rect(Rect2(0.0, yb - rh * 0.5 - 3.0 * bsc, w, 5.0 * bsc), Color(0.95, 0.99, 1.0, 0.65), true)
		draw_rect(Rect2(0.0, yb + rh * 0.5 - 2.0 * bsc, w, 5.0 * bsc), Color(0.95, 0.99, 1.0, 0.65), true)

func _draw_corridor_river(min_wy: float, max_wy: float, w: float) -> void:
	var step: float = 24.0
	var wy: float = floor(min_wy / step) * step
	var base_half_w: float = minf(w * 0.27, 175.0)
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
	var label_txt: String = "CHAPTER %d · %s" % [int(ch_info.get("chapter", 1)), String(ch_info.get("title", "BERRY MEADOW"))]
	var font: Font = ThemeDB.fallback_font
	var fsz: int = clampi(int(round(16.0 * sc)), 10, 18)
	var tw: float = font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz).x
	var pw: float = clampf(tw + 38.0 * sc, 140.0 * sc, w - 60.0)
	var ph: float = maxf(20.0, 34.0 * sc)
	var bx: float = (w - pw) * 0.5
	var by: float = sy + 42.0 * sc
	draw_rect(Rect2(bx, by, pw, ph), pal["banner_bg"], true)
	draw_rect(Rect2(bx, by, pw, ph), Color(1, 1, 1, 0.88), false, maxf(1.2, 2.4 * sc))
	draw_string(font, Vector2(bx, by + ph * 0.68), label_txt, HORIZONTAL_ALIGNMENT_CENTER, pw, fsz, Color(1, 1, 1))

func _draw_candy_ribbon(lv_min: int, lv_max: int, min_wy: float, max_wy: float) -> void:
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
		draw_line(p1 + Vector2(0, 4.0 * sc), p2 + Vector2(0, 4.0 * sc), Color(0.20, 0.14, 0.34, 0.22), maxf(4.0, 16.0 * sc), true)
		draw_line(p1, p2, Color(1.0, 0.96, 0.98), maxf(3.5, 15.0 * sc), true)
		var stripe_c: Color = Color(1.0, 0.48, 0.78) if (idx % 2 == 0) else Color(1.0, 0.92, 0.96)
		draw_line(p1, p2, stripe_c, maxf(2.0, 9.0 * sc), true)
		wy += seg
		idx += 1

func _draw_level_node(lv: int, pos: Vector2, unlocked: int, sc: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var stars: int = SaveData.get_stars(lv)
	var is_active: bool = (lv == unlocked)
	var is_cleared: bool = (lv < unlocked or stars > 0)
	var is_selected: bool = (lv == _selected_level)

	var r: float = (34.0 if is_active else (28.0 if is_cleared else 22.0)) * sc
	_visible_node_hits.append({"id": lv, "pos": pos, "r": maxf(18.0, r)})
	draw_circle(pos + Vector2(0, 6.0 * sc), r + 2.0 * sc, Color(0.16, 0.14, 0.32, 0.24))

	if is_selected and not is_active:
		draw_arc(pos, r + 8.0 * sc, 0.0, TAU, 32, Color(0.16, 0.90, 1.0, 0.9), maxf(2.0, 4.0 * sc), true)

	if is_active:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.2)
		draw_circle(pos, r + (9.0 + pulse * 7.0) * sc, Color(1.0, 0.26, 0.62, 0.26 + pulse * 0.18))
		draw_circle(pos, r + 4.0 * sc, Color(1.0, 1.0, 1.0))
		draw_circle(pos, r, Color(0.92, 0.14, 0.52))
		draw_circle(pos + Vector2(-8.0, -10.0) * sc, r * 0.42, Color(1.0, 0.62, 0.82, 0.45))
		var afsz: int = clampi(int(round((24.0 if lv < 1000 else 18.0) * sc)), 11, 26)
		draw_string(font, Vector2(pos.x - 42.0 * sc, pos.y + float(afsz) * 0.36), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 84.0 * sc, afsz, Color(1, 1, 1))
		var bob: float = sin(_anim_time * 3.4) * 5.0 * sc
		var av_side: float = -1.0 if pos.x > size.x * 0.5 else 1.0
		_draw_avatar_badge(Vector2(pos.x + av_side * 64.0 * sc, pos.y - 6.0 * sc + bob), 26.0 * sc, true)
	elif is_cleared:
		var crown := PackedVector2Array([
			pos + Vector2(-18, -28 + 6) * sc,
			pos + Vector2(-22, -28 - 12) * sc,
			pos + Vector2(-8, -28 - 3) * sc,
			pos + Vector2(0, -28 - 17) * sc,
			pos + Vector2(8, -28 - 3) * sc,
			pos + Vector2(22, -28 - 12) * sc,
			pos + Vector2(18, -28 + 6) * sc,
		])
		draw_colored_polygon(crown, Color(1.0, 0.78, 0.14))
		draw_polyline(crown, Color(1.0, 0.96, 0.72), maxf(1.2, 2.0 * sc), true)
		draw_circle(pos, r + 3.0 * sc, Color(1.0, 0.96, 0.78))
		draw_circle(pos, r, Color(0.98, 0.68, 0.10))
		draw_circle(pos + Vector2(-6.0, -8.0) * sc, r * 0.42, Color(1.0, 0.95, 0.68, 0.45))
		var cfsz: int = clampi(int(round((20.0 if lv < 1000 else 15.0) * sc)), 10, 22)
		draw_string(font, Vector2(pos.x - 36.0 * sc, pos.y + float(cfsz) * 0.36), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 72.0 * sc, cfsz, Color(1, 1, 1))
		for si in range(3):
			var sx: float = pos.x + float(si - 1) * 16.0 * sc
			var sy: float = pos.y + r + 10.0 * sc
			var filled: bool = (si < stars)
			draw_circle(Vector2(sx, sy), maxf(2.5, 5.5 * sc), Color(1.0, 0.86, 0.18) if filled else Color(0.45, 0.36, 0.52, 0.45))
			if filled:
				draw_circle(Vector2(sx - 1.5 * sc, sy - 1.5 * sc), maxf(1.0, 2.0 * sc), Color(1, 1, 1, 0.85))
	else:
		draw_circle(pos, r + 2.5 * sc, Color(1.0, 0.96, 0.98))
		draw_circle(pos, r, Color(1.0, 0.66, 0.84))
		draw_circle(pos + Vector2(-5.0, -6.0) * sc, r * 0.36, Color(1, 1, 1, 0.38))
		var lfsz: int = clampi(int(round((14.0 if lv < 1000 else 11.0) * sc)), 9, 16)
		draw_string(font, Vector2(pos.x - 32.0 * sc, pos.y + float(lfsz) * 0.36), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 64.0 * sc, lfsz, Color(0.68, 0.24, 0.48, 0.82))

func _draw_avatar_badge(center: Vector2, r: float, show_alert: bool) -> void:
	draw_circle(center + Vector2(0, 4), r + 3.0, Color(0.18, 0.10, 0.28, 0.26))
	draw_circle(center, r + 3.5, Color(0.28, 0.68, 0.96))
	draw_circle(center, r, Color(0.98, 0.34, 0.62))
	draw_circle(center + Vector2(-6, -8), r * 0.38, Color(1.0, 0.72, 0.86, 0.45))
	draw_circle(center + Vector2(-7, -3), 3.6, Color(1, 1, 1))
	draw_circle(center + Vector2(7, -3), 3.6, Color(1, 1, 1))
	draw_circle(center + Vector2(-6.5, -3), 1.8, Color(0.18, 0.10, 0.24))
	draw_circle(center + Vector2(7.5, -3), 1.8, Color(0.18, 0.10, 0.24))
	draw_arc(center + Vector2(0, 3), 8.0, 0.2, PI - 0.2, 12, Color(1, 1, 1), 2.8, true)
	if show_alert:
		var badge_p := center + Vector2(r * 0.78, -r * 0.78)
		draw_circle(badge_p, 10.0, Color(1.0, 0.94, 0.98))
		draw_circle(badge_p, 8.0, Color(0.95, 0.16, 0.26))
		draw_string(ThemeDB.fallback_font, badge_p + Vector2(-8, 5), "!", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 14, Color(1, 1, 1))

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
		Vector2(pin_x, pin_y + dir_y * 42.0),
	])
	draw_colored_polygon(tri, Color(1.0, 0.96, 0.98))
	draw_circle(Vector2(pin_x, pin_y), 32.0, Color(1.0, 0.96, 0.98))
	_draw_avatar_badge(Vector2(pin_x, pin_y), 25.0, false)
	_floating_pin_rect = Rect2(pin_x - 42.0, pin_y - 42.0, 84.0, 84.0)
