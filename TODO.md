# TODO — Sugar Gem Rush

> **Status:** Versi **`1.0.5` (build 6)** — 3D Translucent Glass Crystal Sprites (`assets/gems/*.png`), Skor Target 5× Lipat (`7.000`–`130.000`), Licorice Spiral Blockers (`🌀`), & Target Special (`⚡`). Fokus berikutnya: **Phase 2 (`v1.0.6`) — UI Lebih Cerah & Bening + Laser Beam + Crystal Rush! Finale**.

---

## Phase 1: Fondasi, Engine Match-3 & CI/CD (Done)
- [x] Setup proyek Godot 4.5 Portrait 9:16 (`project.godot`, `export_presets.cfg`, `scenes/Main.tscn`, `assets/icon_512.png`, `assets/bg_sweet_916.jpg`)
- [x] Buat 20 level data-driven di `data/levels.json` dengan bentuk papan unik (`cross_step`, `octagon`, `diamond`, `plus`, `heart`, `rect`) + loader `LevelCatalog.gd` + save progress `SaveData.gd`
- [x] Bangun synthesizer audio prosedural `SfxManager.gd` (combo chime, bomb, laser, rainbow, star, victory, lose)
- [x] Bangun sprite kristal kaca bening 3D orisinal di `assets/gems/*.png` (`gem_0..5`, `sp_comet`, `sp_prism`, `blocker_licorice`)
- [x] Bangun engine Swap Match-3 di `GameBoard.gd`: Swipe/Tap swap, auto-cascade, auto-hint 4 detik, Multiplier Spots (`x2..x128`), Nova/Pulse/Comet/Prism, skor target 5× lipat, Ice, Licorice Blocker, & Target Special (`⚡`)
- [x] **Refactor Modular & `AGENTS.md`:** Pecah `GameBoard.gd` (~1.400 → ~560 baris) menjadi 4 modul bersih di `scripts/board/` (`BoardShapes.gd`, `MatchEngine.gd`, `BoardVfx.gd` + Nova Laser Beams, `EndModal.gd`) & tambah panduan AI `AGENTS.md`.
- [x] Tambah validator `tools/check_gd.py`, workflow CI/CD `.github/workflows/build-apk.yml`, & notifikasi APK Telegram otomatis

---

## Phase 2: Bright Crystal Glass UI & Juicy VFX (`v1.0.6`) (Next)
- [ ] **2.1 Glassmorphic Bright HUD & Board Frame (`GameBoard.gd`):**
  - [ ] Upgrade Top HUD Pill & Bottom Booster Dock menjadi gaya kaca bening cerah (*frosted glass* + kilau gloss atas + shadow pastel lembut, tanpa kotak gelap berat).
  - [ ] Perhalus papan kaca biru-aqua bening dengan sudut membulat lembut, inner glass grid tipis, dan *starburst* kilau bintang di atas Special Gem aktif.
  - [ ] Tambah animasi **Star Milestone Pop** saat bar skor melewati ambang `1★`, `2★`, dan `3★` (bintang membesar + percikan emas + SFX `star`).
- [ ] **2.2 Full-Length Nova Laser Beams (`GameBoard.gd`):**
  - [ ] Render sinar laser bercahaya penuh dari ujung ke ujung papan (inti putih + halo warna kristal) setiap kali **Nova Cross** meledak horizontal/vertikal.
- [ ] **2.3 Blok Crystal Frost 2-Lapis & Animasi Terbang ke Target (`assets/gems/`, `GameBoard.gd`, `data/levels.json`):**
  - [ ] Generate aset orisinal `frost_layer_1.png` (kristal putih bening) & `frost_layer_2.png` (kristal pink-putih 2-lapis).
  - [ ] Tambah mekanik kikis 2 lapis + animasi kepingan target **terbang melengkung ke kapsul target di Top HUD** disertai efek *pulse* counter.
- [ ] **2.4 Selebrasi Akhir *"Crystal Rush!"* (`GameBoard.gd`):**
  - [ ] Banner perayaan *"MENAKJUBKAN! LEVEL SELESAI!"* + hujan confetti warna-warni.
  - [ ] Fase **Crystal Rush!**: konversi sisa *moves* satu per satu menjadi Special Gem di papan lalu meledak beruntun dengan laser warna-warni (tersedia *"Ketuk untuk melewati"*).
  - [ ] Modal Victory cerah dengan mahkota + animasi bintang muncul berurutan (`1★ → 2★ → 3★`).
- [ ] **2.5 Callout Tebal & Sparkle Hidup (`GameBoard.gd`):**
  - [ ] Tambah callout besar ber-outline tebal (`SPARKLE!`, `DAZZLING!`, `BRILLIANT!`, `CRYSTAL RUSH!`) dengan efek *pop-in* elastis.

---

## Phase 3: Saga Path Level Map & Audio (`v1.0.7`) (Planned)
- [ ] **3.1 Saga Path Map di `MainLobby.gd`:** Ganti grid level menjadi peta jalur berliku vertikal (`1 → 2 → ... → 20`) di atas latar pastel dunia kristal dengan node bulat bernomor & bintang.
- [ ] **3.2 Pre-Level Popup Card:** Tap nomor level menampilkan kartu target + preview ikon + tombol besar glossy `MAIN!`.
- [ ] **3.3 BGM Ceria & Modal Settings:** Tambah BGM ringan ceria + tombol toggle `BGM` & `SFX` terpisah.

---

## Phase 4: Ekspansi & Google Play Production (Planned)
- [ ] Tambah Daily Challenge & 20 level lanjutan (Stage 21–40)
- [ ] Tambah workflow `release-production.yml` untuk export Signed AAB & upload Google Play Store
