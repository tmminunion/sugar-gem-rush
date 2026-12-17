class_name BoardShapes
extends RefCounted
# BoardShapes.gd — Modul pure logic pembuat 16 variasi mask bentuk arena (koridor, lubang tengah, menara kembar, kastil, labirin, dll).

const ALL_SHAPES: Array[String] = [
	"cross_step",
	"octagon",
	"diamond",
	"plus",
	"heart",
	"rect",
	"donut",
	"hourglass",
	"twin_towers",
	"butterfly",
	"castle",
	"staircase",
	"checker_void",
	"h_bridge",
	"crown",
	"maze_cross",
]

static func get_all_shapes() -> Array[String]:
	return ALL_SHAPES

static func build_mask(shape: String, rows: int, cols: int) -> Array:
	var mask: Array = []
	var mr_mid: int = rows / 2
	var mc_mid: int = cols / 2
	for r in range(rows):
		var mr: Array = []
		for c in range(cols):
			var on: bool = true
			if shape == "cross_step":
				var dr: int = mini(r, rows - 1 - r)
				var dc: int = mini(c, cols - 1 - c)
				if dr + dc <= 1:
					on = false
			elif shape == "octagon":
				var dr2: int = mini(r, rows - 1 - r)
				var dc2: int = mini(c, cols - 1 - c)
				if dr2 == 0 and dc2 == 0:
					on = false
			elif shape == "diamond":
				var cy: float = float(rows - 1) * 0.5
				var cx: float = float(cols - 1) * 0.5
				if absf(float(r) - cy) + absf(float(c) - cx) > float(maxi(rows, cols)) * 0.62:
					on = false
			elif shape == "plus":
				var dr3: int = mini(r, rows - 1 - r)
				var dc3: int = mini(c, cols - 1 - c)
				if dr3 == 0 and dc3 <= 1:
					on = false
				if dc3 == 0 and dr3 <= 1:
					on = false
			elif shape == "heart":
				if r == 0 and (c == 0 or c == cols - 1 or c == cols / 2):
					on = false
				if r == rows - 1 and (c <= 1 or c >= cols - 2):
					on = false
				if r == rows - 2 and (c == 0 or c == cols - 1):
					on = false
			elif shape == "donut":
				# Arena cincin dengan lubang tengah 2x2 (atau 1x1 pada 7x7)
				if rows >= 8 and cols >= 8:
					if (r == mr_mid - 1 or r == mr_mid) and (c == mc_mid - 1 or c == mc_mid):
						on = false
				else:
					if absi(r - mr_mid) <= 0 and absi(c - mc_mid) <= 0:
						on = false
					if (r == 0 or r == rows - 1) and (c == 0 or c == cols - 1):
						on = false
			elif shape == "hourglass":
				# Jam pasir: lebar di atas & bawah, menyempit di tengah
				var dist_mid: int = absi(r - mr_mid)
				if dist_mid == 0 and (c <= 1 or c >= cols - 2):
					on = false
				elif dist_mid == 1 and (c == 0 or c == cols - 1):
					on = false
			elif shape == "twin_towers":
				# 2 menara vertikal dihubungkan jembatan sempit di tengah
				var is_gap_col: bool = (c == mc_mid) if (cols % 2 == 1) else (c == mc_mid - 1 or c == mc_mid)
				if is_gap_col and absi(r - mr_mid) > 1:
					on = false
			elif shape == "butterfly":
				# Sayap kupu-kupu dengan lekukan V di atas & bawah
				if (r == 0 or r == rows - 1) and absi(c - mc_mid) <= 1:
					on = false
				if (r == 1 or r == rows - 2) and c == mc_mid:
					on = false
			elif shape == "castle":
				# Benteng dengan menara atas bergerigi & 2 pilar kosong di halaman
				if r == 0 and (c % 2 == 1):
					on = false
				if r == mr_mid and (c == 1 or c == cols - 2):
					on = false
			elif shape == "staircase":
				# Tangga diagonal bertingkat
				if r == 0 and c >= cols - 2:
					on = false
				if r == 1 and c == cols - 1:
					on = false
				if r == rows - 1 and c <= 1:
					on = false
				if r == rows - 2 and c == 0:
					on = false
			elif shape == "checker_void":
				# 4 pilar void simetris di dalam arena
				if (r == 1 or r == rows - 2) and (c == 1 or c == cols - 2):
					on = false
				if (r == 0 or r == rows - 1) and (c == 0 or c == cols - 1):
					on = false
			elif shape == "h_bridge":
				# Arena huruf H besar dengan jembatan tengah
				if (r <= 1 or r >= rows - 2) and c >= 2 and c <= cols - 3:
					on = false
			elif shape == "crown":
				# Mahkota 3 puncak
				if r == 0 and (c == 1 or c == cols - 2):
					on = false
				if r == 0 and cols >= 8 and (c == 2 or c == cols - 3):
					on = false
				if r == 1 and (c == 1 or c == cols - 2):
					on = false
				if r == rows - 1 and (c == 0 or c == cols - 1):
					on = false
			elif shape == "maze_cross":
				# 4 ruangan sudut terhubung koridor silang di tengah
				if (r == 2 or r == rows - 3) and (c == 2 or c == cols - 3):
					on = false
				if (r == 0 or r == rows - 1) and (c == 0 or c == cols - 1):
					on = false
			mr.append(on)
		mask.append(mr)
	return mask

static func is_active(mask: Array, r: int, c: int) -> bool:
	if r < 0 or r >= mask.size():
		return false
	var row: Array = mask[r] as Array
	if c < 0 or c >= row.size():
		return false
	return bool(row[c])
