extends RefCounted
# SagaBiomes.gd — Registrasi palet & konfigurasi 6 biome berulang (Infinity Loop) untuk Saga Map.
# Untuk menambah biome baru, cukup tambahkan 1 entri ke PALETTES dan renderer prop di SagaPropsRenderer.gd.

const PALETTES: Array = [
	{
		"id": "berry_meadow",
		"name": "BERRY MEADOW",
		"ground_a": Color(0.84, 0.94, 1.00),
		"ground_b": Color(0.95, 0.90, 0.99),
		"hill": Color(0.75, 0.89, 0.99),
		"road": Color(0.62, 0.84, 0.98),
		"road_edge": Color(0.96, 0.99, 1.00, 0.85),
		"accent": Color(1.00, 0.44, 0.72),
		"accent2": Color(1.00, 0.84, 0.34),
		"banner_bg": Color(0.94, 0.30, 0.62, 0.92),
		"particle": Color(1.00, 0.86, 0.94, 0.65),
	},
	{
		"id": "candy_factory",
		"name": "CANDY FACTORY",
		"ground_a": Color(0.98, 0.84, 0.93),
		"ground_b": Color(0.94, 0.78, 0.95),
		"hill": Color(0.91, 0.71, 0.89),
		"road": Color(0.96, 0.88, 0.95),
		"road_edge": Color(1.00, 0.97, 0.99, 0.88),
		"accent": Color(0.24, 0.78, 0.92),
		"accent2": Color(1.00, 0.66, 0.24),
		"banner_bg": Color(0.58, 0.30, 0.84, 0.92),
		"particle": Color(0.98, 0.74, 0.98, 0.65),
	},
	{
		"id": "mint_glacier",
		"name": "MINT GLACIER",
		"ground_a": Color(0.76, 0.96, 0.95),
		"ground_b": Color(0.64, 0.90, 0.96),
		"hill": Color(0.50, 0.84, 0.91),
		"road": Color(0.76, 0.95, 0.96),
		"road_edge": Color(0.95, 1.00, 1.00, 0.90),
		"accent": Color(1.00, 0.56, 0.16),
		"accent2": Color(0.56, 0.88, 0.22),
		"banner_bg": Color(0.12, 0.64, 0.74, 0.92),
		"particle": Color(1.00, 1.00, 1.00, 0.82),
	},
	{
		"id": "citrus_valley",
		"name": "CITRUS VALLEY",
		"ground_a": Color(0.98, 0.88, 0.44),
		"ground_b": Color(0.96, 0.78, 0.32),
		"hill": Color(0.88, 0.68, 0.20),
		"road": Color(0.56, 0.86, 0.96),
		"road_edge": Color(1.00, 0.96, 0.80, 0.88),
		"accent": Color(1.00, 0.46, 0.18),
		"accent2": Color(1.00, 0.84, 0.20),
		"banner_bg": Color(0.90, 0.50, 0.12, 0.92),
		"particle": Color(1.00, 0.96, 0.68, 0.78),
	},
	{
		"id": "choco_volcano",
		"name": "CHOCO VOLCANO",
		"ground_a": Color(0.52, 0.34, 0.28),
		"ground_b": Color(0.38, 0.22, 0.20),
		"hill": Color(0.30, 0.16, 0.14),
		"road": Color(0.92, 0.62, 0.34),
		"road_edge": Color(1.00, 0.88, 0.66, 0.88),
		"accent": Color(1.00, 0.48, 0.18),
		"accent2": Color(1.00, 0.84, 0.36),
		"banner_bg": Color(0.66, 0.24, 0.14, 0.94),
		"particle": Color(1.00, 0.72, 0.30, 0.80),
	},
	{
		"id": "aurora_crystal",
		"name": "AURORA CRYSTAL",
		"ground_a": Color(0.24, 0.22, 0.48),
		"ground_b": Color(0.14, 0.18, 0.38),
		"hill": Color(0.18, 0.32, 0.52),
		"road": Color(0.36, 0.74, 0.90),
		"road_edge": Color(0.82, 0.98, 1.00, 0.90),
		"accent": Color(0.34, 0.96, 0.82),
		"accent2": Color(0.92, 0.46, 1.00),
		"banner_bg": Color(0.22, 0.44, 0.86, 0.94),
		"particle": Color(0.58, 1.00, 0.92, 0.86),
	},
]

static func get_count() -> int:
	return PALETTES.size()

static func get_palette(chapter_idx: int) -> Dictionary:
	return PALETTES[posmod(chapter_idx, PALETTES.size())]

static func get_biome_names() -> Array[String]:
	var names: Array[String] = []
	for p in PALETTES:
		names.append(String((p as Dictionary).get("name", "BERRY MEADOW")))
	return names
