# PLAN — Sugar Gem Rush (Esports 9:16 Diamond Puzzle)

Game puzzle berlian bergaya **Modern Esports Neon (9:16 Portrait)** di **Godot 4.5**, terinspirasi dari mekanik *Sugar Rush* (Tap Cluster + Cascade/Tumble + Multiplier Spots `x2 → x128` + Special Gems) dengan sistem 20 level progresif dan CI/CD GitHub Actions otomatis.

## 1. Identitas Proyek
- **Nama:** Sugar Gem Rush
- **Package ID:** `id.nufat.sugargemrush`
- **Engine:** Godot 4.5 (`GL Compatibility`, `720×1280` 9:16 Portrait, `canvas_items` + `expand`)
- **Entry Point:** `scenes/Main.tscn` → `scripts/Main.gd`
- **Autoloads:** `SaveData`, `Sfx` (`SfxManager.gd`), `LevelCatalog`

## 2. Peta File Utama
- `scripts/Main.gd`: Router layar (`StartupSplash` → `MainLobby` → `GameBoard`) dengan transisi loading bar mulus `0% → 100%`.
- `scripts/StartupSplash.gd`: Splash screen esports berlian neon + progress bar `0% → 100%`.
- `scripts/MainLobby.gd`: Lobi 9:16 dengan Header (Stars, Coins, Toggle SFX), Hero Active Stage Card, dan Grid 20 Stage (Locked / Active / 1–3 Bintang).
- `scripts/GameBoard.gd`: Engine gameplay utama:
  - Tap cluster `>= 3` berlian sewarna → pecah, jatuh (*gravity/tumble*), dan auto-cascade jika terbentuk cluster `>= 5`.
  - **Multiplier Spots**: Setiap sel menyimpan `_spot_hits` (`0` → `1` mark → `2..8` = `x2, x4, x8, x16, x32, x64, x128`) yang dijumlahkan saat cluster pecah di atasnya.
  - **Special Gems**: Cluster `5–6` → `LINE BLAST`, `7–8` → `CRYSTAL BOMB` (3×3), `9+` → `RAINBOW PRISM` (sapu 1 warna), mendukung chain reaction.
  - **Ice Tiles**: Pecah ketika berlian di sel atau tetangga meledak.
  - **Boosters**: `HAMMER`, `SHUFFLE`, `PRISM`.
- `scripts/EsportsTheme.gd`: Palet warna neon & factory komponen UI.
- `scripts/SfxManager.gd`: Synthesizer audio PCM prosedural (pop naik nada tiap combo, bomb, laser, rainbow, victory, lose).
- `scripts/SaveData.gd`: Simpan progres level, bintang, best score, coins, dan setting SFX di `user://sugar_gem_save.cfg`.
- `scripts/LevelCatalog.gd` & `data/levels.json`: 20 level progresif (`ROOKIE`, `PRO`, `ELITE`, `MASTER`, `LEGEND`).
- `.github/workflows/build-apk.yml`: CI/CD otomatis cek sintaks GDScript, export APK Android, upload artifact, dan publish GitHub Release.
