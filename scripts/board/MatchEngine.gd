class_name MatchEngine
extends RefCounted
# MatchEngine.gd — Pure logic Match-3+ (Horizontal/Vertikal, 2x2 Comet, L/T Pulse, Match-4 Nova, Match-5 Prism, Valid Swap).

const SP_NONE: int = 0
const SP_NOVA: int = 1
const SP_PULSE: int = 2
const SP_PRISM: int = 3
const SP_COMET: int = 4

static func find_all_matches(grid: Array, mask: Array, rows: int, cols: int, pivot_a: Vector2i = Vector2i(-1, -1), pivot_b: Vector2i = Vector2i(-1, -1)) -> Dictionary:
	var h_runs: Array = []
	var v_runs: Array = []
	var cell_to_h: Dictionary = {}
	var cell_to_v: Dictionary = {}
	var all_cells: Dictionary = {}
	var spawns: Dictionary = {}

	# Horizontal 3+
	for r in range(rows):
		var c: int = 0
		while c < cols:
			if not BoardShapes.is_active(mask, r, c) or int(grid[r][c]) < 0:
				c += 1
				continue
			var col: int = int(grid[r][c])
			var run: Array = [Vector2i(r, c)]
			var nc: int = c + 1
			while nc < cols and BoardShapes.is_active(mask, r, nc) and int(grid[r][nc]) == col:
				run.append(Vector2i(r, nc))
				nc += 1
			if run.size() >= 3:
				var idx: int = h_runs.size()
				h_runs.append({"cells": run, "color": col})
				for p in run:
					cell_to_h[p] = idx
			c = nc

	# Vertical 3+
	for c in range(cols):
		var r: int = 0
		while r < rows:
			if not BoardShapes.is_active(mask, r, c) or int(grid[r][c]) < 0:
				r += 1
				continue
			var col: int = int(grid[r][c])
			var run: Array = [Vector2i(r, c)]
			var nr: int = r + 1
			while nr < rows and BoardShapes.is_active(mask, nr, c) and int(grid[nr][c]) == col:
				run.append(Vector2i(nr, c))
				nr += 1
			if run.size() >= 3:
				var idx: int = v_runs.size()
				v_runs.append({"cells": run, "color": col})
				for p in run:
					cell_to_v[p] = idx
			r = nr

	# 2x2 Square -> Comet Strike
	for r in range(rows - 1):
		for c in range(cols - 1):
			if not (BoardShapes.is_active(mask, r, c) and BoardShapes.is_active(mask, r, c + 1) and BoardShapes.is_active(mask, r + 1, c) and BoardShapes.is_active(mask, r + 1, c + 1)):
				continue
			var col: int = int(grid[r][c])
			if col >= 0 and int(grid[r][c + 1]) == col and int(grid[r + 1][c]) == col and int(grid[r + 1][c + 1]) == col:
				var sq: Array = [Vector2i(r, c), Vector2i(r, c + 1), Vector2i(r + 1, c), Vector2i(r + 1, c + 1)]
				for p in sq:
					all_cells[p] = true
				var fpos := Vector2i(r, c)
				if sq.has(pivot_a):
					fpos = pivot_a
				elif sq.has(pivot_b):
					fpos = pivot_b
				if not spawns.has(fpos):
					spawns[fpos] = {"sp": SP_COMET, "color": col}

	# L/T intersection -> Pulse Wave
	for p_v in cell_to_h.keys():
		var p: Vector2i = p_v as Vector2i
		if cell_to_v.has(p):
			spawns[p] = {"sp": SP_PULSE, "color": int(grid[p.x][p.y])}

	for run_d_v in h_runs + v_runs:
		var run_d: Dictionary = run_d_v as Dictionary
		var rcells: Array = run_d["cells"] as Array
		var col: int = int(run_d["color"])
		for p in rcells:
			all_cells[p] = true
		if rcells.size() >= 4:
			var sp_pos: Vector2i = rcells[rcells.size() / 2] as Vector2i
			if rcells.has(pivot_a):
				sp_pos = pivot_a
			elif rcells.has(pivot_b):
				sp_pos = pivot_b
			if not spawns.has(sp_pos):
				spawns[sp_pos] = {"sp": SP_PRISM if rcells.size() >= 5 else SP_NOVA, "color": col}

	return {"cells": all_cells.keys(), "spawns": spawns}

static func find_any_valid_swap(grid: Array, specials: Array, mask: Array, rows: int, cols: int) -> Array:
	for r in range(rows):
		for c in range(cols):
			if not BoardShapes.is_active(mask, r, c) or int(grid[r][c]) < 0:
				continue
			if int(specials[r][c]) == SP_PRISM:
				for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
					if BoardShapes.is_active(mask, r + d.x, c + d.y) and int(grid[r + d.x][c + d.y]) >= 0:
						return [Vector2i(r, c), Vector2i(r + d.x, c + d.y)]
			for d in [Vector2i(0, 1), Vector2i(1, 0)]:
				var nr: int = r + d.x
				var nc: int = c + d.y
				if not BoardShapes.is_active(mask, nr, nc) or int(grid[nr][nc]) < 0 or int(grid[r][c]) == int(grid[nr][nc]):
					continue
				var t: int = int(grid[r][c])
				grid[r][c] = grid[nr][nc]
				grid[nr][nc] = t
				var has_m: bool = not (find_all_matches(grid, mask, rows, cols)["cells"] as Array).is_empty()
				grid[nr][nc] = grid[r][c]
				grid[r][c] = t
				if has_m:
					return [Vector2i(r, c), Vector2i(nr, nc)]
	return []

static func most_common_color(grid: Array, mask: Array, rows: int, cols: int) -> int:
	var counts: Dictionary = {}
	var best_c: int = 0
	var best_n: int = -1
	for r in range(rows):
		for c in range(cols):
			if not BoardShapes.is_active(mask, r, c):
				continue
			var col: int = int(grid[r][c])
			if col >= 0:
				var n: int = int(counts.get(col, 0)) + 1
				counts[col] = n
				if n > best_n:
					best_n = n
					best_c = col
	return best_c
