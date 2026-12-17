# AGENTS.md — Panduan Kerja Modular untuk AI / Kontributor (`sugar-gem-rush`)

Dokumen ini menjadi panduan cepat bagi AI lain atau sesi baru yang melanjutkan pengembangan **Sugar Gem Rush** (Godot 4.5, Android 9:16 Portrait, `id.nufat.sugargemrush`).

## 1. Baca Dulu Sebelum Mengubah Kode
1. **`LOCKS.md`** — Cek file/folder yang sedang diklaim agen lain agar tidak bentrok.
2. **`PLAN.md`** — Arsitektur proyek, palet warna Bright Crystal Glass, dan desain fitur mendatang.
3. **`TODO.md`** — Daftar progres per fase (`[x]` selesai, `[ ]` target berikutnya).

## 2. Peta Modul (Buka Hanya File yang Relevan!)

| Tugas / Area | File yang Perlu Dibuka | Tanggung Jawab |
| :--- | :--- | :--- |
| **Bentuk Papan per Level** | `scripts/board/BoardShapes.gd` | Pure logic mask bentuk papan (`cross_step`, `octagon`, `diamond`, `plus`, `heart`, `rect`). |
| **Aturan Match-3 & Special** | `scripts/board/MatchEngine.gd` | Pure logic deteksi Match-3+, 2×2 Comet, L/T Pulse, Match-4 Nova, Match-5 Prism, valid-swap, & auto-hint. |
| **Efek Visual (VFX)** | `scripts/board/BoardVfx.gd` | Partikel kristal, starburst, Nova Laser Beams, flying comet/collectible, floating popups, callout, & shake. |
| **Modal Victory/Defeat & Style** | `scripts/board/EndModal.gd` | Helper `sweet_box`/`sweet_btn` & modal hasil level (bintang, bonus, tombol Next/Replay/Lobi). |
| **Orchestrator Gameplay** | `scripts/GameBoard.gd` | Input swipe/tap, gravitasi, multiplier spots, objektif (koleksi, es, licorice, special), HUD, & pemanggilan 4 modul di `scripts/board/`. |
| **Palet Biome Saga Map** | `scripts/saga/SagaBiomes.gd` | Registrasi 6 biome berulang (*Berry Meadow, Candy Factory, Mint Glacier, Citrus Valley, Choco Volcano, Aurora Crystal*). |
| **Dekorasi & Partikel Saga** | `scripts/saga/SagaPropsRenderer.gd` | Landmark biome (rumah permen, menara mesin, popsicle, kincir jeruk, gunung cokelat, kristal aurora), jembatan kayu, & partikel hidup. |
| **Canvas Peta Saga** | `scripts/SagaMapCanvas.gd` | Virtual scrolling vertikal tak terbatas (infinity loop), kurva S pita belang, node level, & pin avatar melayang. |
| **Lobi Utama & Popup Level** | `scripts/MainLobby.gd` | HUD mengambang (Stars, Chapter, Coins, SFX), Bottom Dock (`Peta`, `PLAY`, `▲ Loop`), & modal preview level. |
| **Splash & Routing** | `scripts/Main.gd`, `scripts/StartupSplash.gd` | Router antar layar & loading bar mulus `0% → 100%`. |
| **Data & Generator Level** | `data/levels.json`, `scripts/LevelCatalog.gd` | 20 stage handcrafted + generator deterministik level `21..∞` dengan info chapter & biome. |
| **Audio & Save** | `scripts/SfxManager.gd`, `scripts/SaveData.gd` | Synthesizer audio PCM prosedural & penyimpanan `user://sugar_gem_save.cfg`. |
| **Aset Kristal Orisinal** | `assets/gems/*.png`, `assets/bg_sweet_916.jpg` | 100% aset orisinal (6 kristal kaca 3D + `sp_comet` + `sp_prism` + `blocker_licorice`). |

## 3. Protokol Kerja Rame-Rame (Multi-AI Anti-Bentrok)
1. **Cek `git status` & `LOCKS.md`** sebelum menyentuh file apa pun. Klaim folder target (mis. `scripts/saga/*` atau `scripts/board/*`) agar agen lain tidak mengedit file yang sama.
2. **Stage spesifik, jangan `git add .`** jika ada perubahan milik agen lain di working tree.
3. **Gunakan `git worktree`** bila 2+ agen bekerja paralel dalam waktu lama (`git worktree add ../sgr-wt-<fitur> -b feat/<fitur>`).
4. **Pisahkan dependensi antar-domain:** modul `scripts/saga/` dan `scripts/MainLobby.gd` tidak bergantung ke `EsportsTheme.gd`/`EsportsHudKit.gd` agar aman dari perubahan UI gameplay paralel.

## 4. Aturan Wajib Sebelum Commit & Push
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
