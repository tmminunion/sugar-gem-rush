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
	var base_idx: int = (lv_num - 1) % base_count
	var loop_tier: int = int((lv_num - 1) / base_count)
	var tpl: Dictionary = (all_lv[base_idx] as Dictionary).duplicate(true)

	var ch: Dictionary = get_chapter_info(lv_num)
	var biome_idx: int = int(ch.get("biome_idx", 0))
	var sub_idx: int = (lv_num - 1) % ENDLESS_SUBTITLES.size()
	var tier_idx: int = mini(ENDLESS_TIERS.size() - 1, 2 + loop_tier + int(biome_idx / 2))

	var scale: float = 1.0 + float(loop_tier) * 0.24 + float(lv_num - base_count) * 0.012
	scale = minf(scale, 6.5)

	var base_target: int = int(tpl.get("target_score", 20000))
	var target_score: int = int(round((float(base_target) * scale) / 500.0)) * 500
	var star2: int = int(round((float(target_score) * 1.55) / 500.0)) * 500
	var star3: int = int(round((float(target_score) * 2.35) / 500.0)) * 500

	var colors: int = clampi(int(tpl.get("colors", 5)) + (1 if loop_tier >= 2 else 0), 4, 6)
	var moves: int = clampi(int(tpl.get("moves", 28)) + mini(6, loop_tier * 2), 20, 42)
	var ice_count: int = clampi(int(tpl.get("ice_count", 4)) + mini(10, loop_tier * 2), 0, 22)
	var blocker_count: int = clampi(int(tpl.get("blocker_count", 4)) + mini(8, loop_tier * 2), 0, 16)
	var special_target: int = clampi(int(tpl.get("special_target", 2)) + mini(4, loop_tier), 1, 8)

	var raw_collect: Variant = tpl.get("collect", {})
	var new_collect: Dictionary = {}
	if raw_collect is Dictionary and not (raw_collect as Dictionary).is_empty():
		var shift: int = (lv_num * 3 + loop_tier) % colors
		for k in (raw_collect as Dictionary).keys():
			var c_id: int = (int(k) + shift) % colors
			var amt: int = clampi(int((raw_collect as Dictionary)[k]) + mini(14, loop_tier * 3), 12, 46)
			new_collect[str(c_id)] = amt
	else:
		var c0: int = lv_num % colors
		new_collect[str(c0)] = clampi(20 + loop_tier * 4, 18, 40)

	tpl["id"] = lv_num
	tpl["name"] = "%s %s" % [String(ch.get("biome_name", "KILARA")).split(" ")[0], ENDLESS_SUBTITLES[sub_idx]]
	tpl["tier"] = ENDLESS_TIERS[tier_idx]
	tpl["colors"] = colors
	tpl["moves"] = moves
	tpl["target_score"] = target_score
	tpl["stars"] = [target_score, star2, star3]
	tpl["collect"] = new_collect
	var all_shapes: Array[String] = BoardShapesRef.get_all_shapes()
	var shape_idx: int = (lv_num * 5 + loop_tier * 3) % all_shapes.size()
	tpl["shape"] = all_shapes[shape_idx]
	tpl["rows"] = 8
	tpl["cols"] = 8
	tpl["ice_count"] = ice_count
	tpl["blocker_count"] = blocker_count
	tpl["special_target"] = special_target
	tpl["lock_count"] = clampi(int(tpl.get("lock_count", 4)) + mini(6, loop_tier), 2, 12)
	tpl["slime_count"] = clampi(int(tpl.get("slime_count", 3)) + mini(5, loop_tier), 0, 10) if (lv_num % 2 == 0 or lv_num % 5 == 0) else 0
	tpl["bomb_count"] = clampi(1 + int((lv_num % 3) == 0) + mini(2, loop_tier), 1, 4) if (lv_num % 3 == 0 or lv_num % 5 == 0) else 0
	tpl["bomb_timer"] = clampi(10 - mini(3, loop_tier), 7, 10)
	return tpl
