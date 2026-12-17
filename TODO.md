# TODO — Sugar Gem Rush

> **Status:** Versi **`1.0.1` (build 2)** — Real 3D Faceted Diamonds + Swap Match-3 Engine + Telegram CI/CD aktif.

## Phase 1: Fondasi, Engine Gameplay & CI/CD (Done)
- [x] Setup proyek Godot 4.5 Portrait 9:16 (`project.godot`, `export_presets.cfg`, `scenes/Main.tscn`, `assets/icon_512.png`)
- [x] Buat 20 level data-driven di `data/levels.json` + loader `LevelCatalog.gd` + save progress `SaveData.gd`
- [x] Bangun synthesizer audio prosedural `SfxManager.gd` (combo chime, bomb, laser, rainbow, victory)
- [x] Bangun UI Modern Esports 9:16 (`EsportsTheme.gd`, `StartupSplash.gd`, `MainLobby.gd`, `Main.gd`)
- [x] Upgrade `GameBoard.gd` & `GemMesh3D.gd` menjadi **Real 3D Diamond Board** (`SubViewport` 3D, 6 potongan berlian PBR metallic/clearcoat berputar, pencahayaan dinamis, blok es 3D, shard ledakan 3D) dengan **Sistem Geser (Swipe / Tap Swap Match-3)**, auto-cascade, auto-hint 4 detik, Multiplier Spots (`x2..x128`), Special Gems (`Line`, `Bomb`, `Rainbow Prism`), & 3 Boosters
- [x] Tambah validator `tools/check_gd.py`, workflow CI/CD `.github/workflows/build-apk.yml`, & notifikasi APK Telegram otomatis

## Phase 2: Polish & Ekspansi Berikutnya (Planned)
- [ ] Tambah BGM synth-wave esports opsional & tombol mute terpisah (BGM / SFX)
- [ ] Tambah Daily Challenge & Leaderboard online
- [ ] Tambah workflow `release-production.yml` untuk upload AAB ke Google Play Store
