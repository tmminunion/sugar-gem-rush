extends Node
# SaveData.gd — Penyimpanan progres level, bintang, skor tertinggi, booster, & preferensi audio (SFX/BGM).

const SAVE_PATH: String = "user://sugar_gem_save.cfg"

var unlocked_level: int = 1
var level_stars: Dictionary = {}   # int(level_id) -> int(0..3)
var level_scores: Dictionary = {}  # int(level_id) -> int
var coins: int = 500
var sfx_enabled: bool = true
var bgm_enabled: bool = true
var bonus_skills: Dictionary = {}  # String(skill_id) -> int
var selected_skin: String = "classic"
var unlocked_skins: Array = ["classic"]
var last_daily_claim: String = ""
var daily_streak: int = 0
var win_streak: int = 0

const SKILL_CATALOG: Array = [
	{"id": "hammer", "name": "Palu Kristal", "desc": "Hancurkan 1 petak pilihan", "qty": 2, "cost": 90, "accent": Color(0.96, 0.24, 0.54)},
	{"id": "nova", "name": "Laser Nova", "desc": "Sapu 1 baris + 1 kolom penuh", "qty": 1, "cost": 120, "accent": Color(0.18, 0.72, 0.98)},
	{"id": "bomb", "name": "Bom 3x3", "desc": "Ledakkan area 3x3 sekaligus", "qty": 1, "cost": 120, "accent": Color(1.0, 0.46, 0.14)},
	{"id": "shuffle", "name": "Acak Papan", "desc": "Acak ulang susunan gem", "qty": 2, "cost": 80, "accent": Color(0.18, 0.78, 0.46)},
	{"id": "prism", "name": "Bintang Prisma", "desc": "Hapus semua gem 1 warna", "qty": 1, "cost": 160, "accent": Color(0.62, 0.28, 0.96)},
	{"id": "moves", "name": "+3 Langkah", "desc": "Tambah 3 langkah ekstra", "qty": 1, "cost": 150, "accent": Color(0.96, 0.68, 0.12)},
]

const SKIN_CATALOG: Array = [
	{
		"id": "classic",
		"name": "Kila Klasik",
		"desc": "Aura Cyan-Pink Planet Kilara",
		"price": 0,
		"tint": Color(1.0, 1.0, 1.0),
		"aura": Color(0.28, 0.88, 1.0),
		"sparkle": Color(1.0, 0.90, 0.30),
		"base_rim": Color(0.76, 0.72, 0.86),
	},
	{
		"id": "sakura",
		"name": "Kila Sakura",
		"desc": "Nuansa Mawar & Kelopak Pink",
		"price": 250,
		"tint": Color(1.0, 0.91, 0.96),
		"aura": Color(1.0, 0.44, 0.76),
		"sparkle": Color(1.0, 0.76, 0.94),
		"base_rim": Color(0.98, 0.56, 0.80),
	},
	{
		"id": "aurora",
		"name": "Kila Aurora",
		"desc": "Kristal Es Mint & Cahaya Kutub",
		"price": 400,
		"tint": Color(0.86, 0.98, 1.0),
		"aura": Color(0.18, 0.96, 0.86),
		"sparkle": Color(0.62, 1.0, 0.96),
		"base_rim": Color(0.32, 0.88, 0.96),
	},
	{
		"id": "royal",
		"name": "Kila Ratu Emas",
		"desc": "Kilau Mahkota & Aura Emas Royal",
		"price": 650,
		"tint": Color(1.0, 0.96, 0.84),
		"aura": Color(1.0, 0.82, 0.18),
		"sparkle": Color(1.0, 0.95, 0.52),
		"base_rim": Color(0.96, 0.72, 0.16),
	},
]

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
	var skills_raw: Variant = cfg.get_value("shop", "bonus_skills", {})
	if skills_raw is Dictionary:
		bonus_skills = {}
		for k in (skills_raw as Dictionary).keys():
			bonus_skills[String(k)] = maxi(0, int((skills_raw as Dictionary)[k]))
	selected_skin = String(cfg.get_value("shop", "selected_skin", "classic"))
	var skins_raw: Variant = cfg.get_value("shop", "unlocked_skins", ["classic"])
	if skins_raw is Array:
		unlocked_skins = []
		for s in (skins_raw as Array):
			var sid: String = String(s)
			if not unlocked_skins.has(sid):
				unlocked_skins.append(sid)
	if not unlocked_skins.has("classic"):
		unlocked_skins.insert(0, "classic")
	if not unlocked_skins.has(selected_skin):
		selected_skin = "classic"
	last_daily_claim = String(cfg.get_value("daily", "last_claim", ""))
	daily_streak = clampi(int(cfg.get_value("daily", "streak", 0)), 0, 7)
	win_streak = maxi(0, int(cfg.get_value("progress", "win_streak", 0)))

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	cfg.set_value("progress", "coins", coins)
	cfg.set_value("progress", "win_streak", win_streak)
	cfg.set_value("progress", "level_stars", level_stars)
	cfg.set_value("progress", "level_scores", level_scores)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("audio", "bgm_enabled", bgm_enabled)
	cfg.set_value("shop", "bonus_skills", bonus_skills)
	cfg.set_value("shop", "selected_skin", selected_skin)
	cfg.set_value("shop", "unlocked_skins", unlocked_skins)
	cfg.set_value("daily", "last_claim", last_daily_claim)
	cfg.set_value("daily", "streak", daily_streak)
	cfg.save(SAVE_PATH)

func get_bonus_skill(skill_id: String) -> int:
	return maxi(0, int(bonus_skills.get(skill_id, 0)))

func add_bonus_skill(skill_id: String, qty: int = 1) -> void:
	bonus_skills[skill_id] = get_bonus_skill(skill_id) + maxi(1, qty)
	save_data()

func consume_bonus_skill(skill_id: String) -> bool:
	var cur: int = get_bonus_skill(skill_id)
	if cur <= 0:
		return false
	bonus_skills[skill_id] = cur - 1
	save_data()
	return true

func buy_skill_pack(skill_id: String, qty: int, cost: int) -> bool:
	if coins < cost:
		return false
	coins -= cost
	bonus_skills[skill_id] = get_bonus_skill(skill_id) + maxi(1, qty)
	save_data()
	return true

func get_skin_info(skin_id: String = "") -> Dictionary:
	var target: String = selected_skin if skin_id.is_empty() else skin_id
	for entry in SKIN_CATALOG:
		var d: Dictionary = entry as Dictionary
		if String(d.get("id", "")) == target:
			return d
	return SKIN_CATALOG[0] as Dictionary

func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)

func unlock_or_equip_skin(skin_id: String) -> Dictionary:
	var info: Dictionary = get_skin_info(skin_id)
	var sid: String = String(info.get("id", "classic"))
	if is_skin_unlocked(sid):
		selected_skin = sid
		save_data()
		return {"ok": true, "action": "equipped", "skin": info}
	var price: int = int(info.get("price", 0))
	if coins < price:
		return {"ok": false, "action": "no_coins", "need": price - coins}
	coins -= price
	unlocked_skins.append(sid)
	selected_skin = sid
	save_data()
	return {"ok": true, "action": "unlocked", "skin": info}

func _today_key() -> String:
	return Time.get_date_string_from_system()

func can_claim_daily() -> bool:
	return last_daily_claim != _today_key()

func claim_daily_chest() -> Dictionary:
	if not can_claim_daily():
		return {"ok": false}
	last_daily_claim = _today_key()
	daily_streak = (daily_streak % 7) + 1
	var reward_coins: int = 120 + daily_streak * 25
	coins += reward_coins
	var pick_idx: int = (daily_streak + unlocked_level) % SKILL_CATALOG.size()
	var sk_d: Dictionary = SKILL_CATALOG[pick_idx] as Dictionary
	var sk_id: String = String(sk_d.get("id", "hammer"))
	var sk_name: String = String(sk_d.get("name", "Palu Kristal"))
	bonus_skills[sk_id] = get_bonus_skill(sk_id) + 1
	save_data()
	return {
		"ok": true,
		"coins": reward_coins,
		"skill_id": sk_id,
		"skill_name": sk_name,
		"streak": daily_streak,
	}

func get_stars(level_id: int) -> int:
	return int(level_stars.get(level_id, 0))

func get_best_score(level_id: int) -> int:
	return int(level_scores.get(level_id, 0))

func get_total_stars() -> int:
	var total: int = 0
	for v in level_stars.values():
		total += int(v)
	return total

func record_level_clear(level_id: int, score: int, stars: int, max_levels: int, coin_mult: float = 1.0) -> int:
	var prev_stars: int = get_stars(level_id)
	var best_stars: int = maxi(prev_stars, clampi(stars, 1, 3))
	level_stars[level_id] = best_stars
	level_scores[level_id] = maxi(get_best_score(level_id), score)
	if level_id >= unlocked_level and level_id < max_levels:
		unlocked_level = level_id + 1
	var base_coins: int = 50 + stars * 35 + (40 if prev_stars == 0 else 0)
	var reward_coins: int = int(round(float(base_coins) * maxf(1.0, coin_mult)))
	coins += reward_coins
	win_streak += 1
	save_data()
	return reward_coins

func record_level_fail() -> void:
	if win_streak != 0:
		win_streak = 0
		save_data()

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
