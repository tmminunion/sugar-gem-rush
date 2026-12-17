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
	return size.y * 0.64

func _world_to_screen_y(wy: float) -> float:
	return _base_screen_y() - (wy - scroll_y)

func _screen_to_world_y(sy: float) -> float:
	return scroll_y + (_base_screen_y() - sy)

func _path_x_at_world_y(wy: float) -> float:
	var w: float = maxf(360.0, size.x)
	var cx: float = w * 0.5
	var amp: float = minf(w * 0.25, 168.0)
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

	var min_wy: float = _screen_to_world_y(h + 260.0)
	var max_wy: float = _screen_to_world_y(-260.0)
	var ch_start: int = maxi(0, int(floor(min_wy / CHAPTER_H)) - 1)
	var ch_end: int = maxi(ch_start, int(floor(max_wy / CHAPTER_H)) + 1)

	for ch_idx in range(ch_start, ch_end + 1):
		_draw_biome_chunk(ch_idx, w)

	_draw_corridor_river(min_wy, max_wy, w)

	var biome_count: int = SagaBiomes.get_count()
	for ch_idx in range(ch_start, ch_end + 1):
		var biome_idx: int = posmod(ch_idx, biome_count)
		var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
		var wy_base: float = float(ch_idx) * CHAPTER_H
		for slot_i in range(5):
			var wy: float = wy_base + (float(slot_i) + 0.55) * (CHAPTER_H / 5.0)
			var sy: float = _world_to_screen_y(wy)
			if sy < -150.0 or sy > h + 150.0:
				continue
			var px: float = _path_x_at_world_y(wy)
			var left_x: float = maxf(54.0, px - minf(w * 0.34, 218.0))
			var right_x: float = minf(w - 54.0, px + minf(w * 0.34, 218.0))
			var use_left: bool = ((ch_idx + slot_i) % 2) == 0
			var pos_main := Vector2(left_x if use_left else right_x, sy)
			var pos_alt := Vector2(right_x if use_left else left_x, sy + 28.0)
			SagaProps.draw_biome_prop(self, biome_idx, slot_i, ch_idx, pos_main, pos_alt, use_left, _anim_time)

		var wy_bot: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
		SagaProps.draw_ambient_particles(self, ch_idx, biome_idx, pal["particle"], wy_bot, CHAPTER_H, w, _anim_time, Callable(self, "_world_to_screen_y"))

	for ch_idx in range(maxi(1, ch_start), ch_end + 1):
		var bridge_wy: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
		if bridge_wy >= min_wy - 120.0 and bridge_wy <= max_wy + 120.0:
			var pal_b: Dictionary = SagaBiomes.get_palette(ch_idx)
			SagaProps.draw_chapter_bridge(self, _path_x_at_world_y(bridge_wy), _world_to_screen_y(bridge_wy), pal_b["accent"])

	for ch_idx in range(ch_start, ch_end + 1):
		var banner_wy: float = float(ch_idx) * CHAPTER_H + STEP_Y * 0.12
		var by: float = _world_to_screen_y(banner_wy)
		if by >= -80.0 and by <= h + 80.0:
			_draw_chapter_banner(ch_idx, by, w)

	var lv_min: int = maxi(1, int(floor(min_wy / STEP_Y)) - 1)
	var lv_max: int = maxi(lv_min + 1, int(ceil(max_wy / STEP_Y)) + 2)
	_draw_candy_ribbon(lv_min, lv_max)

	_visible_node_hits.clear()
	var unlocked: int = maxi(1, SaveData.unlocked_level)
	for lv in range(lv_min, lv_max + 1):
		var wy: float = _world_y_for_level(lv)
		var sy: float = _world_to_screen_y(wy)
		if sy < -90.0 or sy > h + 90.0:
			continue
		_draw_level_node(lv, Vector2(_path_x_at_world_y(wy), sy), unlocked)

	_draw_floating_avatar_pin(unlocked, w, h)

func _draw_biome_chunk(ch_idx: int, w: float) -> void:
	var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
	var wy_bot: float = float(ch_idx) * CHAPTER_H - STEP_Y * 0.5
	var wy_top: float = wy_bot + CHAPTER_H
	var y_top: float = _world_to_screen_y(wy_top)
	var y_bot: float = _world_to_screen_y(wy_bot)

	var slices: int = 8
	var sh: float = (y_bot - y_top) / float(slices)
	var col_a: Color = pal["ground_a"]
	var col_b: Color = pal["ground_b"]
	for i in range(slices):
		var t: float = float(i) / float(slices - 1)
		draw_rect(Rect2(0.0, y_top + float(i) * sh - 1.0, w, sh + 2.5), col_a.lerp(col_b, t), true)

	var hill_c: Color = pal["hill"]
	for k in range(5):
		var hwy: float = wy_bot + (float(k) + 0.45) * (CHAPTER_H / 5.0)
		var hy: float = _world_to_screen_y(hwy)
		var hx: float = (w * 0.08) if (((ch_idx + k) % 2) == 0) else (w * 0.92)
		var rx: float = w * 0.34
		draw_circle(Vector2(hx, hy), rx, Color(hill_c.r, hill_c.g, hill_c.b, 0.55))
		draw_circle(Vector2(hx, hy - 14.0), rx * 0.74, Color(1.0, 1.0, 1.0, 0.14))

	if ch_idx > 0:
		draw_rect(Rect2(0.0, y_bot - 22.0, w, 44.0), Color(0.24, 0.62, 0.90, 0.72), true)
		draw_rect(Rect2(0.0, y_bot - 25.0, w, 6.0), Color(0.95, 0.99, 1.0, 0.65), true)
		draw_rect(Rect2(0.0, y_bot + 19.0, w, 6.0), Color(0.95, 0.99, 1.0, 0.65), true)

func _draw_corridor_river(min_wy: float, max_wy: float, w: float) -> void:
	var step: float = 28.0
	var wy: float = floor(min_wy / step) * step
	var half_w: float = minf(w * 0.25, 165.0)
	while wy < max_wy:
		var wy2: float = wy + step + 2.0
		var ch_idx: int = maxi(0, int(floor((wy + STEP_Y * 0.5) / CHAPTER_H)))
		var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
		var x1: float = _path_x_at_world_y(wy)
		var y1: float = _world_to_screen_y(wy)
		var x2: float = _path_x_at_world_y(wy2)
		var y2: float = _world_to_screen_y(wy2)

		var poly := PackedVector2Array([
			Vector2(x1 - half_w, y1),
			Vector2(x1 + half_w, y1),
			Vector2(x2 + half_w, y2),
			Vector2(x2 - half_w, y2),
		])
		draw_colored_polygon(poly, pal["road"])
		draw_line(Vector2(x1 - half_w, y1), Vector2(x2 - half_w, y2), pal["road_edge"], 6.0, true)
		draw_line(Vector2(x1 + half_w, y1), Vector2(x2 + half_w, y2), pal["road_edge"], 6.0, true)

		if sin(wy * 0.025 + _anim_time * 1.8) > 0.72:
			var rx: float = (x1 + x2) * 0.5 + sin(wy * 0.09) * (half_w * 0.45)
			var ry: float = (y1 + y2) * 0.5
			draw_line(Vector2(rx - 18.0, ry), Vector2(rx + 18.0, ry), Color(1.0, 1.0, 1.0, 0.32), 3.0, true)
		wy += step

func _draw_chapter_banner(ch_idx: int, sy: float, w: float) -> void:
	var ch_info: Dictionary = LevelCatalog.get_chapter_info(ch_idx * CHAPTER_LEN + 1)
	var pal: Dictionary = SagaBiomes.get_palette(ch_idx)
	var label_txt: String = "CHAPTER %d · %s" % [int(ch_info.get("chapter", 1)), String(ch_info.get("title", "BERRY MEADOW"))]
	var font: Font = ThemeDB.fallback_font
	var fsz: int = 16
	var tw: float = font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz).x
	var pw: float = clampf(tw + 44.0, 210.0, w - 60.0)
	var ph: float = 34.0
	var bx: float = (w - pw) * 0.5
	var by: float = sy + 52.0
	draw_rect(Rect2(bx, by, pw, ph), pal["banner_bg"], true)
	draw_rect(Rect2(bx, by, pw, ph), Color(1, 1, 1, 0.88), false, 2.5)
	draw_string(font, Vector2(bx, by + 23.0), label_txt, HORIZONTAL_ALIGNMENT_CENTER, pw, fsz, Color(1, 1, 1))

func _draw_candy_ribbon(lv_min: int, lv_max: int) -> void:
	var wy_start: float = _world_y_for_level(lv_min)
	var wy_end: float = _world_y_for_level(lv_max)
	var seg: float = 16.0
	var wy: float = wy_start
	var idx: int = int(floor(wy_start / seg))
	while wy < wy_end:
		var wy2: float = minf(wy + seg, wy_end)
		var p1 := Vector2(_path_x_at_world_y(wy), _world_to_screen_y(wy))
		var p2 := Vector2(_path_x_at_world_y(wy2), _world_to_screen_y(wy2))
		draw_line(p1 + Vector2(0, 4), p2 + Vector2(0, 4), Color(0.20, 0.14, 0.34, 0.22), 16.0, true)
		draw_line(p1, p2, Color(1.0, 0.96, 0.98), 15.0, true)
		var stripe_c: Color = Color(1.0, 0.48, 0.78) if (idx % 2 == 0) else Color(1.0, 0.92, 0.96)
		draw_line(p1, p2, stripe_c, 9.0, true)
		wy += seg
		idx += 1

func _draw_level_node(lv: int, pos: Vector2, unlocked: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var stars: int = SaveData.get_stars(lv)
	var is_active: bool = (lv == unlocked)
	var is_cleared: bool = (lv < unlocked or stars > 0)
	var is_selected: bool = (lv == _selected_level)

	var r: float = 34.0 if is_active else (28.0 if is_cleared else 22.0)
	_visible_node_hits.append({"id": lv, "pos": pos, "r": r})
	draw_circle(pos + Vector2(0, 6), r + 2.0, Color(0.16, 0.14, 0.32, 0.24))

	if is_selected and not is_active:
		draw_arc(pos, r + 8.0, 0.0, TAU, 32, Color(0.16, 0.90, 1.0, 0.9), 4.0, true)

	if is_active:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.2)
		draw_circle(pos, r + 9.0 + pulse * 7.0, Color(1.0, 0.26, 0.62, 0.26 + pulse * 0.18))
		draw_circle(pos, r + 4.0, Color(1.0, 1.0, 1.0))
		draw_circle(pos, r, Color(0.92, 0.14, 0.52))
		draw_circle(pos + Vector2(-8, -10), r * 0.42, Color(1.0, 0.62, 0.82, 0.45))
		draw_string(font, Vector2(pos.x - 42.0, pos.y + 9.0), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 84.0, 24 if lv < 1000 else 18, Color(1, 1, 1))
		var bob: float = sin(_anim_time * 3.4) * 5.0
		var av_side: float = -1.0 if pos.x > size.x * 0.5 else 1.0
		_draw_avatar_badge(Vector2(pos.x + av_side * 66.0, pos.y - 6.0 + bob), 28.0, true)
	elif is_cleared:
		var crown := PackedVector2Array([
			pos + Vector2(-18, -r + 6),
			pos + Vector2(-22, -r - 12),
			pos + Vector2(-8, -r - 3),
			pos + Vector2(0, -r - 17),
			pos + Vector2(8, -r - 3),
			pos + Vector2(22, -r - 12),
			pos + Vector2(18, -r + 6),
		])
		draw_colored_polygon(crown, Color(1.0, 0.78, 0.14))
		draw_polyline(crown, Color(1.0, 0.96, 0.72), 2.0, true)
		draw_circle(pos, r + 3.0, Color(1.0, 0.96, 0.78))
		draw_circle(pos, r, Color(0.98, 0.68, 0.10))
		draw_circle(pos + Vector2(-6, -8), r * 0.42, Color(1.0, 0.95, 0.68, 0.45))
		draw_string(font, Vector2(pos.x - 36.0, pos.y + 7.0), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 72.0, 20 if lv < 1000 else 15, Color(1, 1, 1))
		for si in range(3):
			var sx: float = pos.x + float(si - 1) * 16.0
			var sy: float = pos.y + r + 10.0
			var filled: bool = (si < stars)
			draw_circle(Vector2(sx, sy), 5.5, Color(1.0, 0.86, 0.18) if filled else Color(0.45, 0.36, 0.52, 0.45))
			if filled:
				draw_circle(Vector2(sx - 1.5, sy - 1.5), 2.0, Color(1, 1, 1, 0.85))
	else:
		draw_circle(pos, r + 2.5, Color(1.0, 0.96, 0.98))
		draw_circle(pos, r, Color(1.0, 0.66, 0.84))
		draw_circle(pos + Vector2(-5, -6), r * 0.36, Color(1, 1, 1, 0.38))
		draw_string(font, Vector2(pos.x - 32.0, pos.y + 5.0), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 64.0, 14 if lv < 1000 else 11, Color(0.68, 0.24, 0.48, 0.82))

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
