# AGENTS.md — Panduan Kerja Modular untuk AI / Kontributor (`sugar-gem-rush`)

Dokumen ini menjadi panduan cepat bagi AI lain atau sesi baru yang melanjutkan pengembangan **Sugar Gem Rush** (Godot 4.5, Android 9:16 Portrait, `id.nufat.sugargemrush`).

## 1. Baca Dulu Sebelum Mengubah Kode
1. **`PLAN.md`** — Arsitektur proyek, palet warna Bright Crystal Glass, dan desain fitur mendatang.
2. **`TODO.md`** — Daftar progres per fase (`[x]` selesai, `[ ]` target berikutnya).

## 2. Peta Modul (Buka Hanya File yang Relevan!)

| Tugas / Area | File yang Perlu Dibuka | Tanggung Jawab |
| :--- | :--- | :--- |
| **Bentuk Papan per Level** | `scripts/board/BoardShapes.gd` | Pure logic mask bentuk papan (`cross_step`, `octagon`, `diamond`, `plus`, `heart`, `rect`). |
| **Aturan Match-3 & Special** | `scripts/board/MatchEngine.gd` | Pure logic deteksi Match-3+, 2×2 Comet, L/T Pulse, Match-4 Nova, Match-5 Prism, valid-swap, & auto-hint. |
| **Efek Visual (VFX)** | `scripts/board/BoardVfx.gd` | Partikel kristal, starburst, Nova Laser Beams, flying comet/collectible, floating popups, callout, & shake. |
| **Modal Victory/Defeat & Style** | `scripts/board/EndModal.gd` | Helper `sweet_box`/`sweet_btn` & modal hasil level (bintang, bonus, tombol Next/Replay/Lobi). |
| **Orchestrator Gameplay** | `scripts/GameBoard.gd` | Input swipe/tap, gravitasi, multiplier spots, objektif (koleksi, es, licorice, special), HUD, & pemanggilan 4 modul di `scripts/board/`. |
| **Lobi & Peta Level** | `scripts/MainLobby.gd` | Header, Hero Stage, & pemilih 20 level (target Phase 3: Saga Path Map). |
| **Splash & Routing** | `scripts/Main.gd`, `scripts/StartupSplash.gd` | Router antar layar & loading bar mulus `0% → 100%`. |
| **Data Level (20 Stage)** | `data/levels.json`, `scripts/LevelCatalog.gd` | Definisi 20 stage (`shape`, `moves`, `target_score`, `stars`, `collect`, `ice_count`, `blocker_count`, `special_target`). |
| **Audio & Save** | `scripts/SfxManager.gd`, `scripts/SaveData.gd` | Synthesizer audio PCM prosedural & penyimpanan `user://sugar_gem_save.cfg`. |
| **Aset Kristal Orisinal** | `assets/gems/*.png`, `assets/bg_sweet_916.jpg` | 100% aset orisinal (6 kristal kaca 3D + `sp_comet` + `sp_prism` + `blocker_licorice`). |

## 3. Aturan Wajib Sebelum Commit & Push
1. **Cek Sintaks GDScript** (wajib 100% lolos):
   ```bash
   python3 tools/check_gd.py
   ```
2. **Validasi JSON Level**:
   ```bash
   python3 -c "import json; d=json.load(open('data/levels.json')); assert len(d['levels']) >= 20"
   ```
3. **Bump Versi** jika merilis fitur/fix baru ke APK: perbarui `config/version` & `config/build_code` di `project.godot` serta `version/name` & `version/code` di `export_presets.cfg`.
4. **Update Dokumentasi**: Selalu perbarui `TODO.md` dan `PLAN.md` sesuai perubahan. Jika commit hanya mengubah `.md`, tambahkan `[skip ci]` di pesan commit.
5. **CI/CD Otomatis**: Push ke `main` otomatis menjalankan `.github/workflows/build-apk.yml` (cek sintaks → export Android APK → publish GitHub Release → kirim link APK ke Telegram).
6. **Jangan gunakan aset berhak cipta pihak ketiga** — pertahankan identitas orisinal *Bright Crystal Glass* (*Nova Cross, Pulse Wave, Comet Strike, Prism Burst*).
