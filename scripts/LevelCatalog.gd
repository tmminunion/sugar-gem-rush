extends Node
# LevelCatalog.gd — Memuat 20 level handcrafted dari data/levels.json + generator deterministik tak terbatas (Infinity Loop).

const SagaBiomes = preload("res://scripts/saga/SagaBiomes.gd")
const BoardShapesRef = preload("res://scripts/board/BoardShapes.gd")

const LEVELS_PATH: String = "res://data/levels.json"
const CHAPTER_SIZE: int = 10
const MAX_INFINITE_LEVELS: int = 999999

const ENDLESS_TIERS: Array[String] = [
	"CRYSTAL",
	"PRISM",
	"ROYAL",
	"MASTER",
	"LEGEND",
	"MYTHIC",
	"COSMIC",
]

const ENDLESS_SUBTITLES: Array[String] = [
	"KILAU",
	"PRISMA",
	"CAHAYA",
	"KRISTAL",
	"KARNIVAL",
	"MENARA",
	"SAFIR",
	"LEMBAH",
	"MAHKOTA",
	"PUNCAK",
]

var _levels: Array = []

func _ready() -> void:
	_load_levels()

func _load_levels() -> void:
	_levels.clear()
	if not FileAccess.file_exists(LEVELS_PATH):
		return
	var txt: String = FileAccess.get_file_as_string(LEVELS_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary and (parsed as Dictionary).has("levels"):
		var arr: Variant = (parsed as Dictionary)["levels"]
		if arr is Array:
			_levels = arr as Array

func get_all_levels() -> Array:
	if _levels.is_empty():
		_load_levels()
	return _levels

func get_base_level_count() -> int:
	return get_all_levels().size()

func get_level_count() -> int:
	return MAX_INFINITE_LEVELS

func get_chapter_info(level_id: int) -> Dictionary:
	var lv: int = maxi(1, level_id)
	var chapter_idx: int = int((lv - 1) / CHAPTER_SIZE)
	var biome_names: Array[String] = SagaBiomes.get_biome_names()
	var biome_count: int = maxi(1, biome_names.size())
	var biome_idx: int = chapter_idx % biome_count
	var loop_num: int = int(chapter_idx / biome_count) + 1
	var biome_name: String = biome_names[biome_idx]
	var title: String = biome_name if loop_num <= 1 else ("%s %s" % [biome_name, _to_roman(loop_num)])
	return {
		"chapter": chapter_idx + 1,
		"chapter_idx": chapter_idx,
		"biome_idx": biome_idx,
		"loop": loop_num,
		"biome_name": biome_name,
		"title": title,
	}

func _to_roman(num: int) -> String:
	if num <= 1:
		return ""
	var vals: Array[int] = [100, 90, 50, 40, 10, 9, 5, 4, 1]
	var syms: Array[String] = ["C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var n: int = clampi(num, 1, 399)
	var out: String = ""
	for i in range(vals.size()):
		while n >= vals[i]:
			out += syms[i]
			n -= vals[i]
	return out

func get_level(level_id: int) -> Dictionary:
	var lv_num: int = maxi(1, level_id)
	var all_lv: Array = get_all_levels()
	for lv in all_lv:
		if lv is Dictionary and int((lv as Dictionary).get("id", 0)) == lv_num:
			return (lv as Dictionary).duplicate(true)

	if all_lv.is_empty():
		return {
			"id": lv_num,
			"name": "KILAU PERTAMA",
			"tier": "CRYSTAL",
			"shape": "rect",
			"rows": 7,
			"cols": 7,
			"colors": 4,
			"moves": 22,
			"target_score": 7000 + (lv_num - 1) * 2500,
			"stars": [7000, 12000, 19000],
			"collect": {"0": 18},
			"ice_count": 0,
			"blocker_count": 0,
			"special_target": 1,
		}

	var base_count: int = all_lv.size()
	var loop_tier: int = int((lv_num - 1) / base_count)
	var ch: Dictionary = get_chapter_info(lv_num)
	var biome_idx: int = int(ch.get("biome_idx", 0))
	var sub_idx: int = (lv_num - 1) % ENDLESS_SUBTITLES.size()
	var tier_idx: int = mini(ENDLESS_TIERS.size() - 1, 2 + loop_tier + int(biome_idx / 2))

	# Pilih bentuk papan deterministik; papan sempit otomatis pakai 4 warna agar lega & gampang kombo!
	var all_shapes: Array[String] = BoardShapesRef.get_all_shapes()
	var shape_idx: int = (lv_num * 5 + loop_tier * 3) % all_shapes.size()
	var shape_name: String = all_shapes[shape_idx]
	var tight_shapes: Array[String] = ["diamond", "hourglass", "donut", "cross_step", "heart", "butterfly", "checker_void"]
	var is_tight: bool = tight_shapes.has(shape_name)

	# Rotasi 6 tema fokus — maksimal 2-3 objektif per level agar seru, logis, & penghilang stres!
	var theme: int = lv_num % 6
	var colors: int = 4 if (is_tight or theme == 5) else 5
	var moves: int = clampi(28 + mini(8, loop_tier * 2) + (2 if theme == 4 else 0), 28, 36)

	# Target skor santai & masuk akal (bukan 100k+!)
	var target_score: int = clampi(int(round((22000.0 + float(lv_num - base_count) * 450.0) / 500.0)) * 500, 22000, 52000)
	var star2: int = int(round((float(target_score) * 1.50) / 500.0)) * 500
	var star3: int = int(round((float(target_score) * 2.20) / 500.0)) * 500

	var c0: int = (lv_num * 3 + loop_tier) % colors
	var c1: int = (c0 + 1 + (lv_num % maxi(1, colors - 1))) % colors
	var new_collect: Dictionary = {}
	var ice_count: int = 0
	var blocker_count: int = 0
	var special_target: int = 0
	var lock_count: int = 0
	var slime_count: int = 0
	var bomb_count: int = 0
	var bomb_timer: int = 16

	var mild_step: int = mini(4, loop_tier)
	if theme == 0:
		# Tema 0: Panen Kristal + Es
		new_collect[str(c0)] = clampi(16 + mild_step * 2, 16, 24)
		new_collect[str(c1)] = clampi(14 + mild_step * 2, 14, 22)
		ice_count = clampi(5 + mild_step, 5, 9)
	elif theme == 1:
		# Tema 1: Bongkar Gembok & Blocker
		new_collect[str(c0)] = clampi(18 + mild_step * 2, 18, 24)
		lock_count = clampi(3 + int(mild_step / 2), 3, 5)
		blocker_count = clampi(3 + int(mild_step / 2), 3, 5)
	elif theme == 2:
		# Tema 2: Bersihkan Slime + Special
		new_collect[str(c0)] = clampi(16 + mild_step * 2, 16, 22)
		slime_count = clampi(3 + int(mild_step / 2), 3, 5)
		special_target = clampi(2 + int(mild_step / 2), 2, 3)
	elif theme == 3:
		# Tema 3: Cairkan Gletser (Es + Special)
		ice_count = clampi(7 + mild_step, 7, 11)
		blocker_count = clampi(2 + int(mild_step / 2), 2, 4)
		special_target = clampi(2 + int(mild_step / 2), 2, 4)
	elif theme == 4:
		# Tema 4: Jinakkan Bom Kristal (timer lega 14-16, papan terbuka)
		new_collect[str(c0)] = clampi(16 + mild_step * 2, 16, 22)
		bomb_count = clampi(1 + int(loop_tier >= 2), 1, 2)
		bomb_timer = clampi(16 - mini(2, loop_tier), 14, 16)
		lock_count = clampi(2 + int(mild_step / 2), 2, 4)
	else:
		# Tema 5: Pesta Kombo Santai (4 warna, tanpa blocker/slime/bom!)
		new_collect[str(c0)] = clampi(18 + mild_step * 2, 18, 24)
		new_collect[str(c1)] = clampi(16 + mild_step * 2, 16, 22)
		special_target = clampi(3 + int(mild_step / 2), 3, 4)

	return {
		"id": lv_num,
		"name": "%s %s" % [String(ch.get("biome_name", "KILARA")).split(" ")[0], ENDLESS_SUBTITLES[sub_idx]],
		"tier": ENDLESS_TIERS[tier_idx],
		"shape": shape_name,
		"rows": 8,
		"cols": 8,
		"colors": colors,
		"moves": moves,
		"target_score": target_score,
		"stars": [target_score, star2, star3],
		"collect": new_collect,
		"ice_count": ice_count,
		"blocker_count": blocker_count,
		"special_target": special_target,
		"lock_count": lock_count,
		"slime_count": slime_count,
		"bomb_count": bomb_count,
		"bomb_timer": bomb_timer,
	}
