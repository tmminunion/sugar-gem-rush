class_name HudMissionWidget
extends RefCounted
# HudMissionWidget.gd — Komponen UI Header Misi Besar & Estetik (Candy-Esports) untuk Kilara.
# Menggambar banner bergaris pastel, ikon misi vektor/tekstur (tanpa emoji rusak di Android), dan medali maskot Kila.

class BannerBackdrop extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return
		# Latar Kaca Kristal Lavender-Pearl Original Kilara (bukan belang permen)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.95, 0.90, 0.99, 0.97)
		sb.corner_radius_bottom_left = 30
		sb.corner_radius_bottom_right = 30
		sb.border_width_bottom = 5
		sb.border_color = Color(0.64, 0.34, 0.92, 0.95)
		sb.shadow_color = Color(0.16, 0.08, 0.32, 0.26)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 4)
		draw_style_box(sb, Rect2(Vector2.ZERO, Vector2(w, h - 4.0)))

		# Facet cahaya kristal diagonal halus di kiri & kanan banner
		var facet_l := PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(w * 0.28, 0.0), Vector2(w * 0.14, h - 8.0), Vector2(0.0, h - 8.0)
		])
		draw_colored_polygon(facet_l, Color(1.0, 1.0, 1.0, 0.30))
		var facet_r := PackedVector2Array([
			Vector2(w * 0.78, 0.0), Vector2(w, 0.0), Vector2(w, h - 8.0), Vector2(w * 0.66, h - 8.0)
		])
		draw_colored_polygon(facet_r, Color(0.84, 0.72, 1.0, 0.24))

		# Kilau lembut di tepi atas & bawah
		draw_rect(Rect2(0, 0, w, 14.0), Color(1.0, 1.0, 1.0, 0.32), true)
		draw_line(Vector2(28.0, h - 9.0), Vector2(w - 28.0, h - 9.0), Color(1.0, 1.0, 1.0, 0.62), 2.5, true)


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
		var dim: float = p_size_px if p_size_px > 10.0 else (64.0 if compact else 78.0)
		custom_minimum_size = Vector2(dim, dim)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var ctr := Vector2(w * 0.5, h * 0.48)
		var r: float = minf(w, h) * 0.42

		# Soft circular aura belakang ikon
		var bg_tint := Color(0.96, 0.92, 0.96, 0.72)
		if done:
			bg_tint = Color(0.84, 0.98, 0.88, 0.90)
		elif urgent:
			bg_tint = Color(1.0, 0.82, 0.84, 0.92)
		draw_circle(ctr, r + 3.0, bg_tint)

		if (kind == "gem" or kind == "blocker") and tex != null:
			var isz: float = minf(w, h) * 0.94
			var rect := Rect2(ctr - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz))
			draw_texture_rect(tex, rect, false, Color(1, 1, 1, 0.55 if done else 1.0))
		elif kind == "ice":
			var b := Rect2(ctr - Vector2(r * 0.88, r * 0.88), Vector2(r * 1.76, r * 1.76))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.18, 0.76, 1.0, 0.98)
			sb.border_color = Color(0.06, 0.42, 0.78, 0.98)
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(10)
			draw_style_box(sb, b)
			var bi := Rect2(b.position + Vector2(3, 3), b.size - Vector2(6, 6))
			var sbi := StyleBoxFlat.new()
			sbi.bg_color = Color(0.58, 0.92, 1.0, 0.55)
			sbi.border_color = Color(0.94, 0.99, 1.0, 0.96)
			sbi.set_border_width_all(2)
			sbi.set_corner_radius_all(7)
			draw_style_box(sbi, bi)
			# Kristal salju 6-ujung putih tegas di tengah kubus es
			var sr_i: float = r * 0.48
			for k in range(3):
				var ang_i: float = float(k) * (PI / 3.0)
				var dv_i := Vector2(cos(ang_i), sin(ang_i)) * sr_i
				draw_line(ctr - dv_i, ctr + dv_i, Color(1.0, 1.0, 1.0, 0.96), 2.8, true)
			draw_circle(ctr, r * 0.16, Color(1.0, 1.0, 1.0, 0.98))
		elif kind == "lock":
			var b2 := Rect2(ctr - Vector2(r * 0.80, r * 0.80), Vector2(r * 1.60, r * 1.60))
			var sb2 := StyleBoxFlat.new()
			sb2.bg_color = Color(0.24, 0.54, 0.82, 0.35)
			sb2.border_color = Color(0.32, 0.72, 0.96)
			sb2.set_border_width_all(3)
			sb2.set_corner_radius_all(8)
			draw_style_box(sb2, b2)
			for i in range(3):
				var bx: float = b2.position.x + b2.size.x * (0.26 + float(i) * 0.24)
				draw_line(Vector2(bx, b2.position.y + 3), Vector2(bx, b2.end.y - 3), Color(0.86, 0.96, 1.0), 3.0, true)
			draw_circle(b2.end - Vector2(7, 7), 4.5, Color(1.0, 0.82, 0.18))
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
			draw_polyline(pts, Color(1.0, 0.96, 0.70), 2.2, true)
			draw_circle(ctr, r * 0.26, Color(1.0, 0.98, 0.84))
		elif kind == "bomb":
			draw_circle(ctr + Vector2(0, 3), r * 0.72, Color(0.22, 0.14, 0.26))
			draw_arc(ctr + Vector2(0, 3), r * 0.72, 0.0, TAU, 24, Color(1.0, 0.28, 0.30), 2.5, true)
			draw_circle(ctr + Vector2(-r * 0.24, -r * 0.10), r * 0.18, Color(1, 1, 1, 0.55))
			draw_line(ctr + Vector2(0, -r * 0.52), ctr + Vector2(r * 0.28, -r * 0.88), Color(0.88, 0.66, 0.32), 2.5, true)
			draw_circle(ctr + Vector2(r * 0.30, -r * 0.90), 4.5, Color(1.0, 0.86, 0.18))
		else:
			# Score target star
			var spts := PackedVector2Array()
			for k in range(10):
				var ang2: float = float(k) * (TAU / 10.0) - PI * 0.5
				var rr2: float = r * (0.92 if (k % 2 == 0) else 0.44)
				spts.append(ctr + Vector2(cos(ang2), sin(ang2)) * rr2)
			draw_colored_polygon(spts, Color(1.0, 0.78, 0.12))
			draw_polyline(spts, Color(1.0, 0.96, 0.74), 2.0, true)

		# Badge pojok kanan bawah: centang hijau vektor jika selesai, atau angka tebal ber-outline
		var badge_p := Vector2(w - 13.0, h - 12.0)
		if done:
			draw_circle(badge_p, 11.5, Color(1.0, 1.0, 1.0))
			draw_circle(badge_p, 9.5, Color(0.14, 0.78, 0.34))
			var chk := PackedVector2Array([
				badge_p + Vector2(-4.8, 0.2),
				badge_p + Vector2(-1.2, 4.0),
				badge_p + Vector2(5.2, -3.6),
			])
			draw_polyline(chk, Color(1.0, 1.0, 1.0), 3.0, true)
		else:
			var txt: String = str(count)
			var fsz: int = 23 if compact else 26
			var font: Font = ThemeDB.fallback_font
			var tx: float = w - 42.0
			var ty: float = h - 3.0
			var outline_col := Color(0.18, 0.08, 0.34, 0.98) if not urgent else Color(0.45, 0.04, 0.10, 0.98)
			var fill_col := Color(1.0, 0.36, 0.42) if urgent else Color(1.0, 0.96, 0.72)
			# Ekstrusi 3D mini & outline tebal gaya anime agar angka sangat terbaca
			draw_string_outline(font, Vector2(tx, ty + 2.5), txt, HORIZONTAL_ALIGNMENT_RIGHT, 42.0, fsz, 6, Color(0.12, 0.04, 0.24, 0.75))
			draw_string_outline(font, Vector2(tx, ty), txt, HORIZONTAL_ALIGNMENT_RIGHT, 42.0, fsz, 6, outline_col)
			draw_string(font, Vector2(tx, ty - 1.0), txt, HORIZONTAL_ALIGNMENT_RIGHT, 42.0, fsz, Color(1.0, 1.0, 1.0, 0.95))
			draw_string(font, Vector2(tx, ty), txt, HORIZONTAL_ALIGNMENT_RIGHT, 42.0, fsz, fill_col)


class KilaPortrait extends Control:
	var _t: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(72, 72)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var ctr := size * 0.5
		var r: float = minf(size.x, size.y) * 0.45
		var bob: float = sin(_t * 3.0) * 2.2

		# Bingkai medali emas-krem lembut (gaya potret karakter Candy Crush)
		draw_circle(ctr + Vector2(0, 3.0), r + 3.0, Color(0.24, 0.10, 0.30, 0.24))
		draw_circle(ctr, r + 3.5, Color(1.0, 1.0, 1.0))
		draw_circle(ctr, r + 1.0, Color(0.98, 0.78, 0.38))
		draw_circle(ctr, r - 3.0, Color(0.84, 0.96, 1.0))

		# Tubuh kristal Kila (berlian cyan-magenta ceria)
		var kc := ctr + Vector2(0, 3.0 + bob)
		var body := PackedVector2Array([
			kc + Vector2(0, -r * 0.66),
			kc + Vector2(r * 0.58, -r * 0.08),
			kc + Vector2(r * 0.42, r * 0.56),
			kc + Vector2(-r * 0.42, r * 0.56),
			kc + Vector2(-r * 0.58, -r * 0.08),
		])
		draw_colored_polygon(body, Color(0.96, 0.28, 0.60))
		draw_polyline(body, Color(1.0, 0.88, 0.94), 2.0, true)
		var facet := PackedVector2Array([
			kc + Vector2(0, -r * 0.64),
			kc + Vector2(r * 0.24, -r * 0.08),
			kc + Vector2(-r * 0.24, -r * 0.08),
		])
		draw_colored_polygon(facet, Color(1.0, 0.64, 0.82, 0.62))

		# Mahkota emas mini
		var cr := PackedVector2Array([
			kc + Vector2(-10, -r * 0.62),
			kc + Vector2(-12, -r * 0.88),
			kc + Vector2(-4, -r * 0.72),
			kc + Vector2(0, -r * 0.94),
			kc + Vector2(4, -r * 0.72),
			kc + Vector2(12, -r * 0.88),
			kc + Vector2(10, -r * 0.62),
		])
		draw_colored_polygon(cr, Color(1.0, 0.82, 0.16))
		draw_polyline(cr, Color(1.0, 0.98, 0.76), 1.4, true)

		# Mata ceria & pipi merona & senyum
		var blink: bool = fposmod(_t, 4.2) > 4.05
		if blink:
			draw_line(kc + Vector2(-11, -2), kc + Vector2(-5, -2), Color(0.22, 0.06, 0.20), 2.2, true)
			draw_line(kc + Vector2(5, -2), kc + Vector2(11, -2), Color(0.22, 0.06, 0.20), 2.2, true)
		else:
			draw_circle(kc + Vector2(-8, -2), 4.0, Color(1, 1, 1))
			draw_circle(kc + Vector2(8, -2), 4.0, Color(1, 1, 1))
			draw_circle(kc + Vector2(-7.3, -2), 2.2, Color(0.18, 0.06, 0.24))
			draw_circle(kc + Vector2(8.7, -2), 2.2, Color(0.18, 0.06, 0.24))
			draw_circle(kc + Vector2(-8.8, -3.4), 1.1, Color(1, 1, 1))
			draw_circle(kc + Vector2(7.2, -3.4), 1.1, Color(1, 1, 1))
		draw_circle(kc + Vector2(-13, 4), 3.4, Color(1.0, 0.60, 0.76, 0.72))
		draw_circle(kc + Vector2(13, 4), 3.4, Color(1.0, 0.60, 0.76, 0.72))
		draw_arc(kc + Vector2(0, 4), 6.5, 0.2, PI - 0.2, 12, Color(1, 1, 1), 2.5, true)
