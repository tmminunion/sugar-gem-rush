extends Control
# StartupSplash.gd — Splash screen orisinal KILARA (Planet Kristal) dengan emblem kristal & loading bar mulus 0%->100%.

signal finished

var _t: float = 0.0
var _progress: float = 0.0
var _done: bool = false
var _bar_track: Panel = null
var _bar_fill: ColorRect = null
var _pct_lbl: Label = null
var _status_lbl: Label = null
var _bg_tex: Texture2D = null
var _icon_tex: Texture2D = null
var _gem_texs: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://assets/bg_sweet_916.jpg"):
		_bg_tex = load("res://assets/bg_sweet_916.jpg") as Texture2D
	if ResourceLoader.exists("res://assets/icon_512.png"):
		_icon_tex = load("res://assets/icon_512.png") as Texture2D
	for idx in [0, 2, 1]:
		var p: String = "res://assets/gems/gem_%d.png" % idx
		_gem_texs.append(load(p) as Texture2D if ResourceLoader.exists(p) else null)
	_build_ui()

func _build_ui() -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(540, 0)
	cc.add_child(vb)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(280, 280)
	spacer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(spacer)

	vb.add_child(EsportsTheme.make_label("PLANET KRISTAL  ·  NUFAT STUDIO", 15, Color(0.22, 0.42, 0.66), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("KILARA", 62, Color(0.90, 0.16, 0.50), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label("Kilau Kristal Kaca · Jelajahi Dunia Tak Terbatas", 15, Color(0.26, 0.18, 0.44), HORIZONTAL_ALIGNMENT_CENTER))

	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(460, 16)
	_bar_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar_track.add_theme_stylebox_override("panel", EsportsTheme.panel_box(Color(1, 1, 1, 0.94), Color(0.92, 0.22, 0.56), 8, 2, 0.0, 0.0))
	vb.add_child(_bar_track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.18, 0.84, 1.0)
	_bar_fill.position = Vector2(3, 3)
	_bar_fill.size = Vector2(0, 10)
	_bar_track.add_child(_bar_fill)

	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(460, 24)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(row)

	_status_lbl = EsportsTheme.make_label("Menyiapkan Planet Kilara...", 15, Color(0.26, 0.18, 0.44))
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status_lbl)

	_pct_lbl = EsportsTheme.make_label("0%", 15, Color(0.90, 0.16, 0.50), HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(_pct_lbl)

	var ver_s: String = String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var foot := EsportsTheme.make_label("KILARA  v%s  ·  nufat.id" % ver_s, 13, Color(0.26, 0.22, 0.44, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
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
	_bar_fill.color = Color(0.18, 0.84, 1.0).lerp(Color(0.95, 0.24, 0.58), _progress * 0.82)
	var pct: int = clampi(int(round(_progress * 100.0)), 0, 100)
	_pct_lbl.text = "%d%%" % pct
	if pct < 40:
		_status_lbl.text = "Memuat bioma Planet Kilara..."
	elif pct < 85:
		_status_lbl.text = "Memoles kristal kaca & audio..."
	else:
		_status_lbl.text = "Siap berpetualang!"
	if _progress >= 1.0:
		_done = true
		finished.emit()

func _draw() -> void:
	if _bg_tex != null:
		var k: float = maxf(size.x / _bg_tex.get_width(), size.y / _bg_tex.get_height())
		var bs: Vector2 = _bg_tex.get_size() * k
		draw_texture_rect(_bg_tex, Rect2((size - bs) * 0.5, bs), false)

	var c := Vector2(size.x * 0.5, size.y * 0.30)
	var pulse: float = 1.0 + sin(_t * 2.4) * 0.04
	draw_circle(c, 134.0 * pulse, Color(1, 1, 1, 0.42))
	draw_arc(c, 146.0 * pulse, _t * 0.8, _t * 0.8 + TAU * 0.72, 40, Color(0.24, 0.86, 1.0, 0.65), 4.0, true)
	draw_arc(c, 158.0 / pulse, -_t * 0.6, -_t * 0.6 + TAU * 0.55, 40, Color(1.0, 0.38, 0.72, 0.55), 3.0, true)

	# Emblem utama Kilara mengambang lembut
	var bob_c: float = sin(_t * 2.6) * 8.0
	if _icon_tex != null:
		var isz: float = 176.0
		var ip := c + Vector2(0.0, bob_c)
		draw_circle(ip + Vector2(0, 8), isz * 0.52, Color(0.18, 0.16, 0.38, 0.22))
		draw_texture_rect(_icon_tex, Rect2(ip - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false)

	# Kristal kaca mengorbit kiri & kanan
	for i in range(mini(3, _gem_texs.size())):
		if i == 1:
			continue
		var tex: Texture2D = _gem_texs[i] as Texture2D
		if tex == null:
			continue
		var bob: float = sin(_t * 2.8 + float(i) * 1.7) * 10.0
		var side: float = 82.0
		var at := c + Vector2((i - 1) * 126.0, bob + 38.0)
		draw_texture_rect(tex, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), false)
