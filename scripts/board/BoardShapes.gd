class_name BoardShapes
extends RefCounted
# BoardShapes.gd — Modul pure logic pembuat mask bentuk papan (cross_step, octagon, diamond, plus, heart, rect).

static func build_mask(shape: String, rows: int, cols: int) -> Array:
	var mask: Array = []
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
