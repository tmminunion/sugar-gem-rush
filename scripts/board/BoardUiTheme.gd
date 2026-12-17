extends RefCounted
# BoardUiTheme.gd — Tema UI Esports Cerah, Ceria & Modern (Bright Glossy 3D Glass) untuk papan gameplay Sugar Gem Rush.

static func make_label(txt: String, fsz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, outline_col: Color = Color(0, 0, 0, 0), outline_sz: int = 0) -> Label:
	var lb := Label.new()
	lb.text = txt
	lb.horizontal_alignment = align
	lb.add_theme_font_size_override("font_size", fsz)
	lb.add_theme_color_override("font_color", col)
	if outline_sz > 0:
		lb.add_theme_color_override("font_outline_color", outline_col)
		lb.add_theme_constant_override("outline_size", outline_sz)
	return lb

static func esports_card(bg: Color, border: Color, rad: int = 26, bw: int = 3, ph: float = 14.0, pv: float = 10.0, bottom_lip: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = maxi(bw, bottom_lip)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	sb.shadow_color = Color(0.10, 0.22, 0.44, 0.24)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	return sb

static func esports_3d_btn(txt: String, bg: Color, rim: Color, fsz: int = 16, min_sz: Vector2 = Vector2(120, 54), rad: int = 22) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 0.94))
	b.add_theme_color_override("font_outline_color", bg.darkened(0.45))
	b.add_theme_constant_override("outline_size", 3)

	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = bg
	sb_norm.border_color = rim
	sb_norm.border_width_left = 2
	sb_norm.border_width_right = 2
	sb_norm.border_width_top = 3
	sb_norm.border_width_bottom = 6
	sb_norm.set_corner_radius_all(rad)
	sb_norm.content_margin_left = 12.0
	sb_norm.content_margin_right = 12.0
	sb_norm.content_margin_top = 8.0
	sb_norm.content_margin_bottom = 10.0
	sb_norm.shadow_color = bg.darkened(0.50)
	sb_norm.shadow_size = 6
	sb_norm.shadow_offset = Vector2(0, 3)

	var sb_hov := sb_norm.duplicate() as StyleBoxFlat
	sb_hov.bg_color = bg.lightened(0.10)
	sb_hov.border_color = Color(1.0, 1.0, 1.0, 0.96)

	var sb_prs := sb_norm.duplicate() as StyleBoxFlat
	sb_prs.bg_color = bg.darkened(0.08)
	sb_prs.border_width_bottom = 2
	sb_prs.content_margin_top = 11.0
	sb_prs.content_margin_bottom = 7.0
	sb_prs.shadow_size = 2

	var sb_dis := sb_norm.duplicate() as StyleBoxFlat
	sb_dis.bg_color = Color(0.66, 0.72, 0.80, 0.82)
	sb_dis.border_color = Color(0.84, 0.88, 0.94, 0.85)
	sb_dis.border_width_bottom = 3

	b.add_theme_stylebox_override("normal", sb_norm)
	b.add_theme_stylebox_override("hover", sb_hov)
	b.add_theme_stylebox_override("pressed", sb_prs)
	b.add_theme_stylebox_override("disabled", sb_dis)
	return b

static func draw_rounded_box(canvas: CanvasItem, rect: Rect2, bg: Color, border: Color = Color(0, 0, 0, 0), rad: int = 12, bw: int = 0, shadow_col: Color = Color(0, 0, 0, 0), shadow_sz: int = 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	if shadow_sz > 0:
		sb.shadow_color = shadow_col
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, 4)
	sb.draw(canvas.get_canvas_item(), rect)

static func draw_gem_contact_shadow(canvas: CanvasItem, ctr: Vector2, draw_w: float, draw_h: float) -> void:
	var sh_pos := ctr + Vector2(0.0, draw_h * 0.34)
	canvas.draw_set_transform(sh_pos, 0.0, Vector2(1.0, 0.42))
	canvas.draw_circle(Vector2.ZERO, draw_w * 0.38, Color(0.04, 0.12, 0.28, 0.34))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
