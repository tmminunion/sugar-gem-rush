extends Node
# SaveData.gd — Penyimpanan progres level, bintang, skor tertinggi, booster, & preferensi audio (SFX/BGM).

const SAVE_PATH: String = "user://sugar_gem_save.cfg"

var unlocked_level: int = 1
var level_stars: Dictionary = {}   # int(level_id) -> int(0..3)
var level_scores: Dictionary = {}  # int(level_id) -> int
var coins: int = 500
var sfx_enabled: bool = true
var bgm_enabled: bool = true

func _ready() -> void:
	load_data()

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_level = maxi(1, int(cfg.get_value("progress", "unlocked_level", 1)))
	coins = maxi(0, int(cfg.get_value("progress", "coins", 500)))
	sfx_enabled = bool(cfg.get_value("audio", "sfx_enabled", true))
	bgm_enabled = bool(cfg.get_value("audio", "bgm_enabled", true))
	var stars_raw: Variant = cfg.get_value("progress", "level_stars", {})
	if stars_raw is Dictionary:
		level_stars = {}
		for k in (stars_raw as Dictionary).keys():
			level_stars[int(k)] = clampi(int((stars_raw as Dictionary)[k]), 0, 3)
	var scores_raw: Variant = cfg.get_value("progress", "level_scores", {})
	if scores_raw is Dictionary:
		level_scores = {}
		for k in (scores_raw as Dictionary).keys():
			level_scores[int(k)] = maxi(0, int((scores_raw as Dictionary)[k]))

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	cfg.set_value("progress", "coins", coins)
	cfg.set_value("progress", "level_stars", level_stars)
	cfg.set_value("progress", "level_scores", level_scores)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("audio", "bgm_enabled", bgm_enabled)
	cfg.save(SAVE_PATH)

func get_stars(level_id: int) -> int:
	return int(level_stars.get(level_id, 0))

func get_best_score(level_id: int) -> int:
	return int(level_scores.get(level_id, 0))

func get_total_stars() -> int:
	var total: int = 0
	for v in level_stars.values():
		total += int(v)
	return total

func record_level_clear(level_id: int, score: int, stars: int, max_levels: int) -> int:
	var prev_stars: int = get_stars(level_id)
	var best_stars: int = maxi(prev_stars, clampi(stars, 1, 3))
	level_stars[level_id] = best_stars
	level_scores[level_id] = maxi(get_best_score(level_id), score)
	if level_id >= unlocked_level and level_id < max_levels:
		unlocked_level = level_id + 1
	var reward_coins: int = 50 + stars * 35 + (40 if prev_stars == 0 else 0)
	coins += reward_coins
	save_data()
	return reward_coins

func toggle_sfx() -> bool:
	sfx_enabled = not sfx_enabled
	save_data()
	return sfx_enabled

func toggle_bgm() -> bool:
	bgm_enabled = not bgm_enabled
	save_data()
	var bgm_node: Node = get_node_or_null("/root/Bgm")
	if bgm_node != null and bgm_node.has_method("apply_enabled"):
		bgm_node.call("apply_enabled", bgm_enabled)
	return bgm_enabled
