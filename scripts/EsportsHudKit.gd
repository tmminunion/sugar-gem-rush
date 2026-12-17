class_name EsportsHudKit
extends RefCounted
# EsportsHudKit.gd — Komponen UI Esports Chamfered Neon (Hex buttons, MOVES badge, Chamfer panels, & Booster buttons).

static func make_chamfer_poly(rect: Rect2, cut: float) -> PackedVector2Array:
	var x0: float = rect.position.x
	var y0: float = rect.position.y
	var x1: float = rect.end.x
	var y1: float = rect.end.y
	var c: float = minf(cut, minf(rect.size.x, rect.size.y) * 0.42)
	return PackedVector2Array([
		Vector2(x0 + c, y0),
		Vector2(x1 - c, y0),
		Vector2(x1, y0 + c),
		Vector2(x1, y1 - c),
		Vector2(x1 - c, y1),
		Vector2(x0 + c, y1),
		Vector2(x0, y1 - c),
		Vector2(x0, y0 + c),
	])

static func draw_chamfer_frame(ctrl: Control, rect: Rect2, cut: float, fill_col: Color, border_col: Color, glow: bool = true, bw: float = 2.4) -> void:
	var pts: PackedVector2Array = make_chamfer_poly(rect, cut)
	if glow:
		var g1 := Color(border_col.r, border_col.g, border_col.b, 0.20)
		var g2 := Color(border_col.r, border_col.g, border_col.b, 0.42)
		var loop_pts := PackedVector2Array(pts)
		loop_pts.append(pts[0])
		ctrl.draw_polyline(loop_pts, g1, bw + 8.0, true)
		ctrl.draw_polyline(loop_pts, g2, bw + 3.5, true)
	ctrl.draw_colored_polygon(pts, fill_col)
	var outline := PackedVector2Array(pts)
	outline.append(pts[0])
	ctrl.draw_polyline(outline, border_col, bw, true)
	# Inner subtle specular top line
	ctrl.draw_line(Vector2(rect.position.x + cut + 4.0, rect.position.y + 3.0), Vector2(rect.end.x - cut - 4.0, rect.position.y + 3.0), Color(1.0, 1.0, 1.0, 0.22), 1.5)

class ChamferPanel extends Control:
	var cut: float = 16.0
	var fill_col: Color = Color(0.035, 0.075, 0.175, 0.86)
	var border_col: Color = EsportsTheme.CYAN
	var side_accents: bool = false

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		if r.size.x <= 4.0 or r.size.y <= 4.0:
			return
		EsportsHudKit.draw_chamfer_frame(self, r, cut, fill_col, border_col, true, 2.4)
		if side_accents:
			var mid_y: float = size.y * 0.5
			draw_line(Vector2(4, mid_y - 46), Vector2(4, mid_y + 46), Color(0.55, 0.96, 1.0, 0.95), 4.0)
			draw_line(Vector2(size.x - 4, mid_y - 46), Vector2(size.x - 4, mid_y + 46), Color(0.55, 0.96, 1.0, 0.95), 4.0)

class HexIconButton extends Button:
	var icon_kind: String = "pause" # "pause" | "retry"
	var accent: Color = EsportsTheme.CYAN

	func _ready() -> void:
		flat = true
		text = ""
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(56, 56)

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		var fill := Color(0.06, 0.14, 0.30, 0.92) if not is_hovered() else Color(0.10, 0.22, 0.44, 0.96)
		EsportsHudKit.draw_chamfer_frame(self, r, 14.0, fill, accent, true, 2.4)
		var c: Vector2 = size * 0.5
		if icon_kind == "pause":
			draw_rect(Rect2(c.x - 8, c.y - 10, 5, 20), Color(0.95, 0.99, 1.0), true)
			draw_rect(Rect2(c.x + 3, c.y - 10, 5, 20), Color(0.95, 0.99, 1.0), true)
		else:
			draw_arc(c, 10.5, -0.6, TAU - 1.1, 20, Color(0.95, 0.99, 1.0), 3.0, true)
			var tip: Vector2 = c + Vector2(cos(-0.6), sin(-0.6)) * 10.5
			draw_colored_polygon(PackedVector2Array([tip + Vector2(3, -5), tip + Vector2(6, 4), tip + Vector2(-4, 2)]), Color(0.95, 0.99, 1.0))

class MovesHexBadge extends Control:
	var moves_value: int = 18
	var accent: Color = EsportsTheme.MAGENTA

	func _ready() -> void:
		custom_minimum_size = Vector2(138, 84)

	func set_moves(v: int) -> void:
		moves_value = v
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		var col: Color = Color(1.0, 0.22, 0.32) if moves_value <= 5 else accent
		EsportsHudKit.draw_chamfer_frame(self, r, 22.0, Color(0.14, 0.04, 0.18, 0.94), col, true, 2.8)
		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(0, 29), "MOVES", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.96, 0.82, 1.0))
		draw_string(font, Vector2(0, 66), str(moves_value), HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, Color(1.0, 1.0, 1.0))

class BoosterChamferButton extends Button:
	var booster_title: String = "HAMMER"
	var booster_kind: String = "hammer" # "hammer" | "shuffle" | "prism"
	var stock_count: int = 2
	var accent: Color = EsportsTheme.MAGENTA
	var is_active_mode: bool = false

	func _ready() -> void:
		flat = true
		text = ""
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(170, 58)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func update_state(cnt: int, active_m: bool = false) -> void:
		stock_count = cnt
		is_active_mode = active_m
		disabled = cnt <= 0
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		var col: Color = Color(0.32, 0.38, 0.48, 0.7) if disabled else (EsportsTheme.GOLD if is_active_mode else accent)
		var fill: Color = Color(0.05, 0.08, 0.16, 0.82) if disabled else (col.darkened(0.68) if not is_hovered() else col.darkened(0.52))
		fill.a = 0.94
		EsportsHudKit.draw_chamfer_frame(self, r, 15.0, fill, col, not disabled, 2.6)

		var cy: float = size.y * 0.5
		var ix: float = 28.0
		var ic: Color = Color(0.55, 0.60, 0.70) if disabled else Color(0.98, 0.99, 1.0)
		if booster_kind == "hammer":
			draw_line(Vector2(ix - 8, cy + 9), Vector2(ix + 5, cy - 4), ic, 3.5)
			draw_rect(Rect2(ix - 1, cy - 11, 13, 8), ic, true)
		elif booster_kind == "shuffle":
			draw_line(Vector2(ix - 10, cy - 6), Vector2(ix + 8, cy + 6), ic, 3.0)
			draw_line(Vector2(ix - 10, cy + 6), Vector2(ix + 8, cy - 6), ic, 3.0)
			draw_circle(Vector2(ix + 9, cy - 6), 3.0, ic)
			draw_circle(Vector2(ix + 9, cy + 6), 3.0, ic)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(ix, cy - 11), Vector2(ix + 10, cy), Vector2(ix, cy + 11), Vector2(ix - 10, cy)]), ic)

		var font: Font = ThemeDB.fallback_font
		var lbl_s: String = "ACTIVE" if is_active_mode else booster_title
		draw_string(font, Vector2(46, cy + 6), lbl_s, HORIZONTAL_ALIGNMENT_LEFT, size.x - 86, 16, ic)

		# Badge angka bulat gelap di sisi kanan
		var bx: float = size.x - 28.0
		draw_circle(Vector2(bx, cy), 14.0, Color(0.03, 0.05, 0.11, 0.95))
		draw_arc(Vector2(bx, cy), 14.0, 0.0, TAU, 20, col, 1.8, true)
		draw_string(font, Vector2(bx - 12, cy + 5), str(stock_count), HORIZONTAL_ALIGNMENT_CENTER, 24, 15, Color(1.0, 1.0, 1.0) if not disabled else Color(0.5, 0.55, 0.65))
