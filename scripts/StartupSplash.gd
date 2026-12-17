extends Control
# StartupSplash.gd — Splash screen tema permen & loading bar 0%->100%.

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

	vb.add_child(EsportsTheme.make_label("Teka-teki permen manis", 18, Color(0.36, 0.38, 0.58), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("SUGAR GEM RUSH", 52, Color(0.95, 0.24, 0.55), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("Cocokkan 3, ledakkan kombonya", 16, Color(0.30, 0.16, 0.42), HORIZONTAL_ALIGNMENT_CENTER))

	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(460, 14)
	_bar_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar_track.add_theme_stylebox_override("panel", EsportsTheme.panel_box(Color(1, 1, 1, 0.92), Color(0.95, 0.24, 0.55), 7, 2, 0.0, 0.0))
	vb.add_child(_bar_track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.95, 0.24, 0.55)
	_bar_fill.position = Vector2(3, 3)
	_bar_fill.size = Vector2(0, 8)
	_bar_track.add_child(_bar_fill)

	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(460, 24)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(row)

	_status_lbl = EsportsTheme.make_label("Menyiapkan permen...", 15, Color(0.30, 0.16, 0.42))
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status_lbl)

	_pct_lbl = EsportsTheme.make_label("0%", 15, Color(0.95, 0.24, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(_pct_lbl)

	var foot := EsportsTheme.make_label("v1.0.3", 13, Color(0.30, 0.16, 0.42), HORIZONTAL_ALIGNMENT_CENTER)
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
	_bar_fill.color = Color(0.95, 0.24, 0.55).lerp(Color(1.0, 0.66, 0.16), _progress * 0.72)
	var pct: int = clampi(int(round(_progress * 100.0)), 0, 100)
	_pct_lbl.text = "%d%%" % pct
	if pct < 40:
		_status_lbl.text = "Memuat 20 level..."
	elif pct < 85:
		_status_lbl.text = "Menyiapkan efek manis & suara..."
	else:
		_status_lbl.text = "Siap bermain!"
	if _progress >= 1.0:
		_done = true
		finished.emit()

func _draw() -> void:
	var bg: Texture2D = load("res://assets/bg_sweet_916.jpg")
	var k: float = maxf(size.x / bg.get_width(), size.y / bg.get_height())
	var bs: Vector2 = bg.get_size() * k
	draw_texture_rect(bg, Rect2((size - bs) * 0.5, bs), false)
	var c := Vector2(size.x * 0.5, size.y * 0.30)
	draw_circle(c, 128.0, Color(1, 1, 1, 0.45))
	for i in 3:
		var tex: Texture2D = load("res://assets/candies/gem_%d.png" % [0, 2, 1][i])
		var bob: float = sin(_t * 2.4 + i * 1.4) * 9.0
		var side: float = 150.0 if i == 1 else 112.0
		var at := c + Vector2((i - 1) * 108.0, bob + (-18.0 if i == 1 else 20.0))
		draw_texture_rect(tex, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), false)
