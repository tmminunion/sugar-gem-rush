# TODO — Sugar Gem Rush

> **Status:** Versi **`1.0.3` (build 4)** — Sweet Glossy Candy Aesthetic (3D-rendered glossy PNG sprites, Shaped Boards berundak/berlian/hati, 2×2 Flying Jelly Fish, Striped & Wrapped Candy, Pastel Candy Wonderland 9:16).

## Phase 1: Fondasi, Engine Gameplay & CI/CD (Done)
- [x] Setup proyek Godot 4.5 Portrait 9:16 (`project.godot`, `export_presets.cfg`, `scenes/Main.tscn`, `assets/icon_512.png`, `assets/bg_arena_916.jpg`)
- [x] Buat 20 level data-driven di `data/levels.json` + loader `LevelCatalog.gd` + save progress `SaveData.gd`
- [x] Bangun synthesizer audio prosedural `SfxManager.gd` (combo chime, bomb, laser, rainbow, victory)
- [x] Bangun UI Modern Esports 9:16 (`EsportsTheme.gd`, `EsportsHudKit.gd`, `StartupSplash.gd`, `MainLobby.gd`, `Main.gd`) dengan tombol heksagonal, MOVES hex badge magenta, chamfered stage ribbon, bingkai papan glow cyan, dan 3 tombol booster chamfered ber-badge
- [x] Upgrade `GameBoard.gd` & `GemMesh3D.gd`: vertex-shaded faceted 3D diamonds + PBR clearcoat, fix `Camera3D.KEEP_WIDTH` agar 7×7/8×8 muat 100% tanpa terpotong, Swap Match-3 + auto-cascade + Multiplier Spots (`x2..x128`) + Special Gems + Ice 3D
- [x] Tambah validator `tools/check_gd.py`, workflow CI/CD `.github/workflows/build-apk.yml`, & notifikasi APK Telegram otomatis

## Phase 2: Polish & Ekspansi Berikutnya (Planned)
- [ ] Tambah BGM synth-wave esports opsional & tombol mute terpisah (BGM / SFX)
- [ ] Tambah Daily Challenge & Leaderboard online
- [ ] Tambah workflow `release-production.yml` untuk upload AAB ke Google Play Store
