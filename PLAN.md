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
- `scripts/GemMesh3D.gd`: Generator mesh 3D faceted diamond (6 potongan: Brilliant, Hex Bipyramid, Cushion Octagon, Emerald Cut, Star Gem, Solar Hex) dengan material PBR metallic/clearcoat/rim & blok es transparan 3D.
- `assets/bg_sweet_916.jpg` & `assets/candies/*.png`: Latar pastel Candy Wonderland 9:16 HD + 8 sprite permen glossy 3D-rendered (`gem_0..5`, `sp_rainbow`, `sp_fish`).
- `scripts/GameBoard.gd`: Engine Match-3 Sweet Glossy 9:16 dengan papan berbentuk unik per level (`cross_step`, `octagon`, `diamond`, `plus`, `heart`, `rect`), Top HUD Pill pink-cream, Striped/Wrapped/Color Bomb, 2×2 Flying Jelly Fish, Multiplier Spots (`x2..x128`), dan animasi *squash & stretch*.
- `scripts/EsportsTheme.gd` & `scripts/EsportsHudKit.gd`: Palet warna neon, komponen UI chamfered glow (`ChamferPanel`, `HexIconButton`, `MovesHexBadge`, `BoosterChamferButton`), & latar arena 9:16 (`assets/bg_arena_916.jpg`).
- `scripts/SfxManager.gd`: Synthesizer audio PCM prosedural (pop naik nada tiap combo, bomb, laser, rainbow, victory, lose).
- `scripts/SaveData.gd`: Simpan progres level, bintang, best score, coins, dan setting SFX di `user://sugar_gem_save.cfg`.
- `scripts/LevelCatalog.gd` & `data/levels.json`: 20 level progresif (`ROOKIE`, `PRO`, `ELITE`, `MASTER`, `LEGEND`).
- `.github/workflows/build-apk.yml`: CI/CD otomatis cek sintaks GDScript, export APK Android, upload artifact, dan publish GitHub Release.
