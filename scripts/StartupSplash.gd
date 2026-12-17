extends Control
# StartupSplash.gd — Splash screen Esports 9:16 dengan logo berlian neon & loading bar 0%->100%.

signal finished

var _t: float = 0.0
var _progress: float = 0.0
var _done: bool = false
var _bar_track: Panel = null
var _bar_fill: ColorRect = null
var _pct_lbl: Label = null
var _status_lbl: Label = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	vb.custom_minimum_size = Vector2(540, 0)
	cc.add_child(vb)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(260, 260)
	spacer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(spacer)

	vb.add_child(EsportsTheme.make_label("ESPORTS PUZZLE EDITION", 15, EsportsTheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("SUGAR GEM RUSH", 44, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("DIAMOND CASCADE  ·  MULTIPLIER X128", 15, EsportsTheme.TEXT_SUB, HORIZONTAL_ALIGNMENT_CENTER))

	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(460, 14)
	_bar_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar_track.add_theme_stylebox_override("panel", EsportsTheme.panel_box(EsportsTheme.PANEL_DEEP, Color(0.14, 0.90, 1.0, 0.6), 7, 2, 0.0, 0.0))
	vb.add_child(_bar_track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = EsportsTheme.CYAN
	_bar_fill.position = Vector2(3, 3)
	_bar_fill.size = Vector2(0, 8)
	_bar_track.add_child(_bar_fill)

	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(460, 24)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(row)

	_status_lbl = EsportsTheme.make_label("Memuat engine berlian...", 15, EsportsTheme.TEXT_SUB)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status_lbl)

	_pct_lbl = EsportsTheme.make_label("0%", 15, EsportsTheme.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(_pct_lbl)

	var foot := EsportsTheme.make_label("v1.0.0  ·  9:16 PORTRAIT ESPORTS", 13, Color(0.48, 0.62, 0.82, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -44.0
	foot.offset_bottom = -16.0
	add_child(foot)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _done:
		return
	_progress = clampf(_progress + delta * 0.95, 0.0, 1.0)
	var max_w: float = maxf(0.0, (_bar_track.size.x if _bar_track.size.x > 10.0 else 460.0) - 6.0)
	_bar_fill.size.x = max_w * _progress
	_bar_fill.color = EsportsTheme.CYAN.lerp(EsportsTheme.GOLD, _progress * 0.72)
	var pct: int = clampi(int(round(_progress * 100.0)), 0, 100)
	_pct_lbl.text = "%d%%" % pct
	if pct < 40:
		_status_lbl.text = "Memuat 20 arena level..."
	elif pct < 85:
		_status_lbl.text = "Menyiapkan efek kristal & audio..."
	else:
		_status_lbl.text = "Siap bermain!"
	if _progress >= 1.0:
		_done = true
		finished.emit()

func _draw() -> void:
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.34 + sin(_t * 2.6) * 8.0
	var pulse: float = 1.0 + sin(_t * 2.2) * 0.045
	draw_arc(Vector2(cx, cy), 124.0 * pulse, 0.0, TAU, 48, Color(0.14, 0.90, 1.0, 0.22), 2.5, true)
	draw_arc(Vector2(cx, cy), 96.0 / pulse, 0.0, TAU, 40, Color(1.0, 0.23, 0.56, 0.22), 2.0, true)

	# Berlian neon prosedural di tengah
	var pts := PackedVector2Array([
		Vector2(cx - 52, cy - 42),
		Vector2(cx + 52, cy - 42),
		Vector2(cx + 88, cy - 2),
		Vector2(cx, cy + 88),
		Vector2(cx - 88, cy - 2),
	])
	draw_colored_polygon(pts, Color(0.67, 0.26, 1.0, 0.95))
	var top_pts := PackedVector2Array([
		Vector2(cx - 52, cy - 42),
		Vector2(cx + 52, cy - 42),
		Vector2(cx + 88, cy - 2),
		Vector2(cx - 88, cy - 2),
	])
	draw_colored_polygon(top_pts, Color(0.18, 0.88, 1.0, 0.85))
	var shine := PackedVector2Array([
		Vector2(cx - 52, cy - 42),
		Vector2(cx, cy - 2),
		Vector2(cx - 88, cy - 2),
	])
	draw_colored_polygon(shine, Color(1.0, 1.0, 1.0, 0.35))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[0]]), Color(0.75, 0.98, 1.0, 0.9), 3.0, true)
