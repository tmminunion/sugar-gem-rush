# TODO — Sugar Gem Rush

> **Status:** Versi **`1.0.0` (build 1)** — MVP lengkap 9:16 Modern Esports Portrait siap build otomatis di GitHub Actions.

## Phase 1: Fondasi, Engine Gameplay & CI/CD (Done)
- [x] Setup proyek Godot 4.5 Portrait 9:16 (`project.godot`, `export_presets.cfg`, `scenes/Main.tscn`, `assets/icon.svg`)
- [x] Buat 20 level data-driven di `data/levels.json` + loader `LevelCatalog.gd` + save progress `SaveData.gd`
- [x] Bangun synthesizer audio prosedural `SfxManager.gd` (combo chime, bomb, laser, rainbow, victory)
- [x] Bangun UI Modern Esports 9:16 (`EsportsTheme.gd`, `StartupSplash.gd`, `MainLobby.gd`, `Main.gd`)
- [x] Bangun gameplay Sugar Rush Berlian di `GameBoard.gd` (Tap Cluster, Cascade, Multiplier Spots `x2..x128`, Special Gems, Ice Tiles, 3 Boosters, Victory Fireworks & Modal)
- [x] Tambah validator `tools/check_gd.py` dan workflow CI/CD `.github/workflows/build-apk.yml`

## Phase 2: Polish & Ekspansi Berikutnya (Planned)
- [ ] Tambah BGM synth-wave esports opsional & tombol mute terpisah (BGM / SFX)
- [ ] Tambah Daily Challenge & Leaderboard online
- [ ] Tambah workflow `release-production.yml` untuk upload AAB ke Google Play Store
