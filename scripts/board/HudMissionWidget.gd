class_name HudMissionWidget
extends RefCounted
# HudMissionWidget.gd — Komponen UI Header Misi Kristal Estetik untuk Kilara.
# Menggambar banner kaca kristal melayang, kartu misi ber-pill rapi (tidak mepet tepi/arena), dan medali maskot Kila.

class BannerBackdrop extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 16.0 or h <= 16.0:
			return
		var card_rect := Rect2(Vector2(8.0, 6.0), Vector2(w - 16.0, h - 12.0))
		# Kartu kaca kristal lavender-mutiara melayang dengan bayangan lembut
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.96, 0.93, 1.0, 0.96)
		sb.set_corner_radius_all(28)
		sb.border_width_left = 2
		sb.border_width_right = 2
		sb.border_width_top = 2
		sb.border_width_bottom = 4
		sb.border_color = Color(0.72, 0.50, 0.96, 0.92)
		sb.shadow_color = Color(0.18, 0.08, 0.36, 0.22)
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 5)
		draw_style_box(sb, card_rect)

		# Lapisan dalam berkilau (inner glass rim)
		var inner_rect := Rect2(card_rect.position + Vector2(3.0, 3.0), card_rect.size - Vector2(6.0, 8.0))
		var sbi := StyleBoxFlat.new()
		sbi.bg_color = Color(1.0, 1.0, 1.0, 0.24)
		sbi.set_corner_radius_all(24)
		sbi.border_width_top = 2
		sbi.border_color = Color(1.0, 1.0, 1.0, 0.78)
		draw_style_box(sbi, inner_rect)

		# Facet cahaya kristal diagonal halus di kiri & kanan
		var facet_l := PackedVector2Array([
			Vector2(card_rect.position.x + 18.0, card_rect.position.y + 2.0),
			Vector2(card_rect.position.x + card_rect.size.x * 0.26, card_rect.position.y + 2.0),
			Vector2(card_rect.position.x + card_rect.size.x * 0.14, card_rect.end.y - 6.0),
			Vector2(card_rect.position.x + 18.0, card_rect.end.y - 6.0)
		])
		draw_colored_polygon(facet_l, Color(1.0, 1.0, 1.0, 0.26))
		var facet_r := PackedVector2Array([
			Vector2(card_rect.end.x - card_rect.size.x * 0.24, card_rect.position.y + 2.0),
			Vector2(card_rect.end.x - 18.0, card_rect.position.y + 2.0),
			Vector2(card_rect.end.x - 18.0, card_rect.end.y - 6.0),
			Vector2(card_rect.end.x - card_rect.size.x * 0.34, card_rect.end.y - 6.0)
		])
		draw_colored_polygon(facet_r, Color(0.84, 0.74, 1.0, 0.20))

		# Garis aksen kilau lembut di bagian bawah dalam kartu
		draw_line(
			Vector2(card_rect.position.x + 36.0, card_rect.end.y - 7.0),
			Vector2(card_rect.end.x - 36.0, card_rect.end.y - 7.0),
			Color(1.0, 0.94, 0.76, 0.65),
			2.0,
			true
		)


class MissionTile extends Control:
	var kind: String = "gem"
	var tex: Texture2D = null
	var count: int = 0
	var done: bool = false
	var urgent: bool = false
	var compact: bool = false

	func setup(p_kind: String, p_count: int, p_done: bool, p_tex: Texture2D = null, p_compact: bool = false, p_urgent: bool = false, p_size_px: float = 0.0) -> void:
		kind = p_kind
		count = p_count
		done = p_done
		tex = p_tex
		compact = p_compact
		urgent = p_urgent
		var tw: float = p_size_px if p_size_px > 10.0 else (62.0 if compact else 78.0)
		custom_minimum_size = Vector2(tw, 84.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 8.0:
			return
		# Zona atas khusus ikon (64% atas) agar angka di bawahnya rapi & tidak menumpuk
		var ctr := Vector2(w * 0.5, h * 0.36)
		var r: float = minf(w * 0.35, h * 0.27)

		# Aura kaca bulat lembut belakang ikon
		var bg_tint := Color(0.95, 0.92, 0.99, 0.86)
		var ring_col := Color(0.82, 0.72, 0.96, 0.70)
		if done:
			bg_tint = Color(0.84, 0.98, 0.90, 0.94)
			ring_col = Color(0.32, 0.84, 0.52, 0.85)
		elif urgent:
			bg_tint = Color(1.0, 0.84, 0.86, 0.94)
			ring_col = Color(0.96, 0.30, 0.38, 0.88)
		draw_circle(ctr, r + 4.5, bg_tint)
		draw_arc(ctr, r + 4.5, 0.0, TAU, 28, ring_col, 1.8, true)

		if (kind == "gem" or kind == "blocker") and tex != null:
			var isz: float = minf(w * 0.74, h * 0.56)
			var rect := Rect2(ctr - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz))
			draw_texture_rect(tex, rect, false, Color(1, 1, 1, 0.58 if done else 1.0))
		elif kind == "ice":
			var b := Rect2(ctr - Vector2(r * 0.86, r * 0.86), Vector2(r * 1.72, r * 1.72))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.18, 0.76, 1.0, 0.98)
			sb.border_color = Color(0.06, 0.42, 0.78, 0.98)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(9)
			draw_style_box(sb, b)
			var bi := Rect2(b.position + Vector2(3, 3), b.size - Vector2(6, 6))
			var sbi := StyleBoxFlat.new()
			sbi.bg_color = Color(0.58, 0.92, 1.0, 0.55)
			sbi.border_color = Color(0.94, 0.99, 1.0, 0.96)
			sbi.set_border_width_all(2)
			sbi.set_corner_radius_all(6)
			draw_style_box(sbi, bi)
			var sr_i: float = r * 0.46
			for k in range(3):
				var ang_i: float = float(k) * (PI / 3.0)
				var dv_i := Vector2(cos(ang_i), sin(ang_i)) * sr_i
				draw_line(ctr - dv_i, ctr + dv_i, Color(1.0, 1.0, 1.0, 0.96), 2.5, true)
			draw_circle(ctr, r * 0.15, Color(1.0, 1.0, 1.0, 0.98))
		elif kind == "lock":
			var b2 := Rect2(ctr - Vector2(r * 0.78, r * 0.78), Vector2(r * 1.56, r * 1.56))
			var sb2 := StyleBoxFlat.new()
			sb2.bg_color = Color(0.24, 0.54, 0.82, 0.35)
			sb2.border_color = Color(0.32, 0.72, 0.96)
			sb2.set_border_width_all(2)
			sb2.set_corner_radius_all(8)
			draw_style_box(sb2, b2)
			for i in range(3):
				var bx: float = b2.position.x + b2.size.x * (0.26 + float(i) * 0.24)
				draw_line(Vector2(bx, b2.position.y + 3), Vector2(bx, b2.end.y - 3), Color(0.86, 0.96, 1.0), 2.6, true)
			draw_circle(b2.end - Vector2(6, 6), 4.0, Color(1.0, 0.82, 0.18))
		elif kind == "slime":
			draw_circle(ctr + Vector2(0, 2), r * 0.76, Color(0.86, 0.18, 0.64))
			draw_circle(ctr + Vector2(-r * 0.28, -r * 0.10), r * 0.44, Color(0.94, 0.28, 0.74))
			draw_circle(ctr + Vector2(r * 0.28, r * 0.08), r * 0.42, Color(0.92, 0.24, 0.70))
			draw_circle(ctr + Vector2(-r * 0.26, -r * 0.26), r * 0.18, Color(1.0, 0.84, 0.96, 0.88))
		elif kind == "special":
			var pts := PackedVector2Array()
			for k in range(8):
				var ang: float = float(k) * (TAU / 8.0) - PI * 0.5
				var rr: float = r * (0.94 if (k % 2 == 0) else 0.40)
				pts.append(ctr + Vector2(cos(ang), sin(ang)) * rr)
			draw_colored_polygon(pts, Color(1.0, 0.72, 0.10))
			draw_polyline(pts, Color(1.0, 0.96, 0.70), 2.0, true)
			draw_circle(ctr, r * 0.26, Color(1.0, 0.98, 0.84))
		elif kind == "bomb":
			draw_circle(ctr + Vector2(0, 2), r * 0.72, Color(0.22, 0.14, 0.26))
			draw_arc(ctr + Vector2(0, 2), r * 0.72, 0.0, TAU, 24, Color(1.0, 0.28, 0.30), 2.2, true)
			draw_circle(ctr + Vector2(-r * 0.24, -r * 0.10), r * 0.18, Color(1, 1, 1, 0.55))
			draw_line(ctr + Vector2(0, -r * 0.50), ctr + Vector2(r * 0.26, -r * 0.84), Color(0.88, 0.66, 0.32), 2.2, true)
			draw_circle(ctr + Vector2(r * 0.28, -r * 0.86), 4.0, Color(1.0, 0.86, 0.18))
		elif kind == "relic":
			var cpts := PackedVector2Array([
				ctr + Vector2(-r * 0.82, r * 0.54),
				ctr + Vector2(-r * 0.94, -r * 0.34),
				ctr + Vector2(-r * 0.38, r * 0.04),
				ctr + Vector2(0.0, -r * 0.78),
				ctr + Vector2(r * 0.38, r * 0.04),
				ctr + Vector2(r * 0.94, -r * 0.34),
				ctr + Vector2(r * 0.82, r * 0.54),
			])
			draw_colored_polygon(cpts, Color(1.0, 0.78, 0.12))
			draw_polyline(cpts, Color(1.0, 0.96, 0.74), 2.0, true)
			draw_circle(ctr + Vector2(0.0, -r * 0.78), 3.2, Color(1.0, 0.24, 0.54))
		else:
			var spts := PackedVector2Array()
			for k in range(10):
				var ang2: float = float(k) * (TAU / 10.0) - PI * 0.5
				var rr2: float = r * (0.92 if (k % 2 == 0) else 0.44)
				spts.append(ctr + Vector2(cos(ang2), sin(ang2)) * rr2)
			draw_colored_polygon(spts, Color(1.0, 0.78, 0.12))
			draw_polyline(spts, Color(1.0, 0.96, 0.74), 2.0, true)

		# Kapsul angka / centang rapi di bawah ikon (jauh dari tepi bawah tray & arena)
		var pill_h: float = 22.0
		var pill_w: float = clampf(w - 8.0, 34.0, 56.0)
		var pill_ctr := Vector2(w * 0.5, h - 14.0)
		var pill_rect := Rect2(pill_ctr - Vector2(pill_w * 0.5, pill_h * 0.5), Vector2(pill_w, pill_h))
		var psb := StyleBoxFlat.new()
		psb.set_corner_radius_all(11)
		psb.set_border_width_all(2)
		if done:
			psb.bg_color = Color(0.14, 0.78, 0.42, 0.98)
			psb.border_color = Color(0.88, 1.0, 0.92, 0.96)
			draw_style_box(psb, pill_rect)
			var chk := PackedVector2Array([
				pill_ctr + Vector2(-5.0, 0.2),
				pill_ctr + Vector2(-1.4, 3.8),
				pill_ctr + Vector2(5.4, -3.6),
			])
			draw_polyline(chk, Color(1.0, 1.0, 1.0), 2.8, true)
		else:
			psb.bg_color = Color(0.84, 0.14, 0.26, 0.98) if urgent else Color(0.32, 0.16, 0.54, 0.96)
			psb.border_color = Color(1.0, 0.84, 0.86, 0.96) if urgent else Color(0.86, 0.74, 1.0, 0.95)
			draw_style_box(psb, pill_rect)
			var txt: String = str(count)
			var fsz: int = 14 if compact else 15
			var font: Font = ThemeDB.fallback_font
			var ty: float = pill_ctr.y + float(fsz) * 0.36
			var fill_col := Color(1.0, 0.96, 0.96) if urgent else Color(1.0, 0.97, 0.84)
			draw_string_outline(font, Vector2(pill_rect.position.x, ty), txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, fsz, 3, Color(0.14, 0.04, 0.28, 0.92))
			draw_string(font, Vector2(pill_rect.position.x, ty), txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, fsz, fill_col)


class KilaPortrait extends Control:
	const KILA_TEX: Texture2D = preload("res://assets/kila_standee.png")
	var _t: float = 0.0
	var charge: float = 0.0

	func set_charge(v: float) -> void:
		charge = clampf(v, 0.0, 1.0)
		queue_redraw()

	func _ready() -> void:
		custom_minimum_size = Vector2(86, 94)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var ctr := size * 0.5
		var r: float = minf(size.x, size.y) * 0.43
		var bob: float = sin(_t * 3.4) * 2.4
		var sway: float = sin(_t * 2.5) * 0.042
		var skin: Dictionary = SaveData.get_skin_info()
		var aura_c: Color = skin.get("aura", Color(0.28, 0.88, 1.0))
		var tint_c: Color = skin.get("tint", Color(1.0, 1.0, 1.0))
		var sp_c: Color = skin.get("sparkle", Color(1.0, 0.90, 0.30))

		# Bingkai medali emas-kristal berkilau + Cincin Aura Overdrive Kila
		draw_circle(ctr + Vector2(0, 3.5), r + 4.5, Color(0.18, 0.08, 0.30, 0.22))
		draw_circle(ctr, r + 4.5, Color(1.0, 1.0, 1.0))
		draw_circle(ctr, r + 1.5, aura_c.darkened(0.20))
		draw_circle(ctr, r - 2.6, Color(0.92, 0.97, 1.0))
		if charge > 0.01:
			var arc_col: Color = Color(1.0, 0.84, 0.14) if charge >= 0.75 else Color(0.18, 0.92, 1.0)
			draw_arc(ctr, r + 2.8, -PI * 0.5, -PI * 0.5 + TAU * charge, 36, arc_col, 4.2, true)

		if KILA_TEX != null:
			var aspect: float = float(KILA_TEX.get_width()) / float(maxi(1, KILA_TEX.get_height()))
			var ph: float = r * 2.34
			var pw: float = ph * aspect
			var foot := Vector2(ctr.x, ctr.y + r * 1.02 + bob)
			var xf := Transform2D(Vector2(1.0, 0.0), Vector2(sway, 1.0), foot)
			draw_set_transform_matrix(xf)
			draw_texture_rect(KILA_TEX, Rect2(-pw * 0.5, -ph, pw, ph), false, tint_c)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			var pulse: float = 0.5 + 0.5 * sin(_t * 5.0)
			draw_circle(ctr + Vector2(r * 0.68, -r * 0.66), 3.0 + pulse * 2.0, sp_c)
			draw_circle(ctr + Vector2(-r * 0.70, -r * 0.52), 2.2 + (1.0 - pulse) * 1.6, Color(1.0, 1.0, 1.0, 0.92))
