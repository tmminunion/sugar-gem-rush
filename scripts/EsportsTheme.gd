class_name EsportsTheme
extends RefCounted
# EsportsTheme.gd — Palet warna & pembuat komponen UI Modern Esports Neon 9:16.

const BG_DARK: Color = Color(0.027, 0.043, 0.102, 1.0)
const PANEL_BG: Color = Color(0.055, 0.095, 0.205, 0.94)
const PANEL_DEEP: Color = Color(0.035, 0.062, 0.145, 0.96)
const CYAN: Color = Color(0.14, 0.90, 1.0, 1.0)
const MAGENTA: Color = Color(1.0, 0.23, 0.56, 1.0)
const GOLD: Color = Color(1.0, 0.84, 0.22, 1.0)
const EMERALD: Color = Color(0.18, 0.92, 0.55, 1.0)
const VIOLET: Color = Color(0.65, 0.37, 1.0, 1.0)
const TEXT_MAIN: Color = Color(0.95, 0.98, 1.0, 1.0)
const TEXT_SUB: Color = Color(0.66, 0.78, 0.94, 1.0)

const GEM_COLORS: Array = [
	Color(1.00, 0.22, 0.55, 1.0), # 0: Ruby Pink
	Color(0.14, 0.90, 1.00, 1.0), # 1: Sapphire Cyan
	Color(1.00, 0.83, 0.20, 1.0), # 2: Topaz Gold
	Color(0.18, 0.92, 0.54, 1.0), # 3: Emerald Lime
	Color(0.67, 0.36, 1.00, 1.0), # 4: Amethyst Violet
	Color(1.00, 0.48, 0.18, 1.0), # 5: Solar Tangerine
]

const GEM_NAMES: Array = ["RUBY", "SAPPHIRE", "TOPAZ", "EMERALD", "AMETHYST", "SOLAR"]

static func panel_box(bg: Color = PANEL_BG, border: Color = CYAN, radius: int = 18, bw: int = 2, pad_h: float = 16.0, pad_v: float = 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func make_button(text: String, accent: Color = CYAN, font_sz: int = 20, min_sz: Vector2 = Vector2(180, 56)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.04, 0.06, 0.12, 1.0) if accent.get_luminance() > 0.55 else Color(0.98, 0.99, 1.0, 1.0))
	b.add_theme_color_override("font_hover_color", Color(0.04, 0.06, 0.12, 1.0) if accent.get_luminance() > 0.55 else Color(1.0, 1.0, 1.0, 1.0))
	var normal_sb: StyleBoxFlat = panel_box(accent, accent.lightened(0.32), 14, 2, 16.0, 10.0)
	var hover_sb: StyleBoxFlat = panel_box(accent.lightened(0.12), Color(1, 1, 1, 0.85), 14, 2, 16.0, 10.0)
	var press_sb: StyleBoxFlat = panel_box(accent.darkened(0.15), accent, 14, 2, 16.0, 10.0)
	var dis_sb: StyleBoxFlat = panel_box(Color(0.14, 0.18, 0.28, 0.8), Color(0.28, 0.34, 0.46, 0.6), 14, 2, 16.0, 10.0)
	b.add_theme_stylebox_override("normal", normal_sb)
	b.add_theme_stylebox_override("hover", hover_sb)
	b.add_theme_stylebox_override("pressed", press_sb)
	b.add_theme_stylebox_override("disabled", dis_sb)
	return b

static func make_label(txt: String, font_sz: int = 18, col: Color = TEXT_MAIN, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	return l
