extends Node
# LevelCatalog.gd — Memuat definisi 20 level dari data/levels.json.

const LEVELS_PATH: String = "res://data/levels.json"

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

func get_level_count() -> int:
	return get_all_levels().size()

func get_level(level_id: int) -> Dictionary:
	for lv in get_all_levels():
		if lv is Dictionary and int((lv as Dictionary).get("id", 0)) == level_id:
			return (lv as Dictionary).duplicate(true)
	if not _levels.is_empty():
		return (_levels[0] as Dictionary).duplicate(true)
	return {
		"id": 1,
		"name": "NEON SPARK",
		"tier": "ROOKIE",
		"rows": 7,
		"cols": 7,
		"colors": 4,
		"moves": 18,
		"target_score": 1400,
		"stars": [1400, 2400, 3800],
		"collect": {"0": 15},
		"ice_count": 0,
	}
