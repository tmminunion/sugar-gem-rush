extends Node
# LevelCatalog.gd — 20 level handcrafted (data/levels.json) + generator tak terbatas dengan Siklus 10-Level:
# Digit 1-5: EASY (Santai) | Digit 6-7: SUSAH (Tantangan Seru +40% Koin) | Digit 8-9: LUMAYAN (+20% Koin) | Digit 0: BONUS (Pesta Kombo 2x Koin)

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

func get_difficulty_info(level_id: int) -> Dictionary:
	var d: int = maxi(1, level_id) % 10
	if d == 0:
		return {
			"key": "bonus",
			"short": "BONUS",
			"label": "LEVEL BONUS · 2x KOIN",
			"coin_mult": 2.0,
			"color": Color(0.92, 0.62, 0.04),
		}
	if d == 6 or d == 7:
		return {
			"key": "hard",
			"short": "SUSAH",
			"label": "SUSAH · +40% KOIN",
			"coin_mult": 1.4,
			"color": Color(0.88, 0.14, 0.36),
		}
	if d == 8 or d == 9:
		return {
			"key": "medium",
			"short": "LUMAYAN",
			"label": "LUMAYAN · +20% KOIN",
			"coin_mult": 1.2,
			"color": Color(0.90, 0.44, 0.08),
		}
	return {
		"key": "easy",
		"short": "SANTAI",
		"label": "SANTAI",
		"coin_mult": 1.0,
		"color": Color(0.14, 0.66, 0.36),
	}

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
	var diff_info: Dictionary = get_difficulty_info(lv_num)
	var all_lv: Array = get_all_levels()
	for lv in all_lv:
		if lv is Dictionary and int((lv as Dictionary).get("id", 0)) == lv_num:
			var out_lv: Dictionary = (lv as Dictionary).duplicate(true)
			out_lv["difficulty"] = String(diff_info["key"])
			out_lv["diff_short"] = String(diff_info["short"])
			out_lv["diff_label"] = String(diff_info["label"])
			out_lv["coin_mult"] = float(diff_info["coin_mult"])
			return out_lv

	if all_lv.is_empty():
		return {
			"id": lv_num,
			"name": "KILAU PERTAMA",
			"tier": "CRYSTAL",
			"difficulty": String(diff_info["key"]),
			"diff_short": String(diff_info["short"]),
			"diff_label": String(diff_info["label"]),
			"coin_mult": float(diff_info["coin_mult"]),
			"shape": "rect",
			"rows": 7,
			"cols": 7,
			"colors": 4,
			"moves": 22,
			"target_score": 8000,
			"stars": [8000, 12000, 17500],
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
	var d: int = lv_num % 10
	var diff_key: String = String(diff_info["key"])

	var all_shapes: Array[String] = BoardShapesRef.get_all_shapes()
	var shape_idx: int = (lv_num * 5 + loop_tier * 3) % all_shapes.size()
	var shape_name: String = all_shapes[shape_idx]
	if diff_key == "bonus":
		# Level bonus selalu pakai papan lebar terbuka agar kombo meledak maksimal!
		var wide_shapes: Array[String] = ["rect", "octa", "bridge", "arch"]
		shape_name = wide_shapes[(int(lv_num / 10)) % wide_shapes.size()]
	var tight_shapes: Array[String] = ["diamond", "hourglass", "donut", "cross_step", "heart", "butterfly", "checker_void"]
	var is_tight: bool = tight_shapes.has(shape_name)

	var mild_step: int = mini(5, loop_tier)
	var colors: int = 5
	var moves: int = 25
	var target_score: int = 26000
	var new_collect: Dictionary = {}
	var ice_count: int = 0
	var blocker_count: int = 0
	var special_target: int = 0
	var lock_count: int = 0
	var slime_count: int = 0
	var bomb_count: int = 0
	var bomb_timer: int = 15

	if diff_key == "bonus":
		# Digit 0 (10, 20, 30, ...): PESTA KOMBO BONUS — 4 warna, 0 rintangan berat, 2x koin!
		colors = 4
		moves = clampi(27 + mini(3, mild_step), 27, 30)
		target_score = clampi(int(round((24000.0 + float(mild_step) * 3500.0) / 500.0)) * 500, 24000, 44000)
	elif diff_key == "hard":
		# Digit 6 & 7: SUSAH — menantang & strategis tapi tetap adil (5 warna, 72%+ papan terbuka)
		colors = 5
		moves = clampi(25 + mini(3, int(mild_step / 2)), 25, 28)
		target_score = clampi(int(round((32000.0 + float(mild_step) * 4500.0) / 500.0)) * 500, 32000, 56000)
	elif diff_key == "medium":
		# Digit 8 & 9: LUMAYAN — tantangan menengah-atas sebelum Bonus
		colors = 4 if is_tight else 5
		moves = clampi(26 + mini(3, int(mild_step / 2)), 26, 29)
		target_score = clampi(int(round((27000.0 + float(mild_step) * 3800.0) / 500.0)) * 500, 27000, 46000)
	else:
		# Digit 1-5: EASY (SANTAI) — enak mengalir tapi tidak terlalu singkat
		colors = 4 if (is_tight or d <= 2) else 5
		moves = clampi(24 + mini(3, int(mild_step / 2)), 24, 27)
		target_score = clampi(int(round((21000.0 + float(mild_step) * 3200.0) / 500.0)) * 500, 21000, 38000)

	var c0: int = (lv_num * 3 + loop_tier) % colors
	var c1: int = (c0 + 1 + (lv_num % maxi(1, colors - 1))) % colors

	if diff_key == "bonus":
		new_collect[str(c0)] = clampi(26 + mild_step * 2, 26, 36)
		new_collect[str(c1)] = clampi(24 + mild_step * 2, 24, 34)
		special_target = clampi(3 + int(mild_step / 2), 3, 5)
	elif diff_key == "hard":
		if d == 6:
			# Susah Tipe A: Gletser + Blocker + Panen 2 Warna + Special
			new_collect[str(c0)] = clampi(26 + mild_step * 2, 26, 36)
			new_collect[str(c1)] = clampi(24 + mild_step * 2, 24, 34)
			ice_count = clampi(10 + mild_step, 10, 15)
			blocker_count = clampi(5 + int(mild_step / 2), 5, 7)
			special_target = clampi(2 + int(mild_step / 2), 2, 4)
		else:
			# Susah Tipe B (Digit 7): Gembok + Slime + Bom Adil (timer 12-13)
			new_collect[str(c0)] = clampi(26 + mild_step * 2, 26, 36)
			lock_count = clampi(5 + int(mild_step / 2), 5, 7)
			slime_count = clampi(4 + int(mild_step / 2), 4, 6)
			bomb_count = clampi(1 + int(mild_step >= 1), 1, 2)
			bomb_timer = clampi(13 - int(mild_step >= 3), 12, 13)
			special_target = 2
	elif diff_key == "medium":
		if d == 8:
			# Lumayan Tipe A: Es + Blocker + Panen + Special
			new_collect[str(c0)] = clampi(24 + mild_step * 2, 24, 32)
			ice_count = clampi(8 + mild_step, 8, 12)
			blocker_count = clampi(4 + int(mild_step / 2), 4, 6)
			special_target = clampi(2 + int(mild_step / 2), 2, 4)
		else:
			# Lumayan Tipe B (Digit 9): Gembok/Slime + 1 Bom Adil + Special
			new_collect[str(c0)] = clampi(24 + mild_step * 2, 24, 32)
			if loop_tier % 2 == 0:
				slime_count = clampi(3 + int(mild_step / 2), 3, 5)
			else:
				lock_count = clampi(4 + int(mild_step / 2), 4, 6)
			bomb_count = 1
			bomb_timer = clampi(14 - int(mild_step >= 3), 13, 14)
			special_target = clampi(3 + int(mild_step / 2), 3, 4)
	else:
		# Easy (Digit 1-5): Variasi 5 pola ringan-seru
		if d == 1:
			new_collect[str(c0)] = clampi(22 + mild_step * 2, 22, 30)
			new_collect[str(c1)] = clampi(18 + mild_step * 2, 18, 26)
			special_target = 2
		elif d == 2:
			new_collect[str(c0)] = clampi(22 + mild_step * 2, 22, 30)
			ice_count = clampi(6 + mild_step, 6, 10)
			blocker_count = 3
		elif d == 3:
			new_collect[str(c0)] = clampi(20 + mild_step * 2, 20, 28)
			lock_count = clampi(3 + int(mild_step / 2), 3, 5)
			special_target = 2
		elif d == 4:
			new_collect[str(c0)] = clampi(22 + mild_step * 2, 22, 30)
			ice_count = clampi(7 + mild_step, 7, 11)
			special_target = 2
		else:
			new_collect[str(c0)] = clampi(22 + mild_step * 2, 22, 30)
			new_collect[str(c1)] = clampi(20 + mild_step * 2, 20, 28)
			blocker_count = clampi(3 + int(mild_step / 2), 3, 5)

	var star2: int = int(round((float(target_score) * 1.45) / 500.0)) * 500
	var star3: int = int(round((float(target_score) * 2.10) / 500.0)) * 500

	var lv_name: String = "%s %s" % [String(ch.get("biome_name", "KILARA")).split(" ")[0], ENDLESS_SUBTITLES[sub_idx]]
	if diff_key == "bonus":
		lv_name = "BONUS %s" % String(ch.get("biome_name", "KILARA")).split(" ")[0]

	return {
		"id": lv_num,
		"name": lv_name,
		"tier": ENDLESS_TIERS[tier_idx],
		"difficulty": diff_key,
		"diff_short": String(diff_info["short"]),
		"diff_label": String(diff_info["label"]),
		"coin_mult": float(diff_info["coin_mult"]),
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
