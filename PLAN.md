# PLAN — Kilara (Bright Crystal Glass 9:16 Puzzle)

Panduan arsitektur, arah visual, dan roadmap pengembangan **Kilara** (`id.nufat.kilara`, sebelumnya purwarupa *Sugar Gem Rush*) di **Godot 4.5** (`720×1280` 9:16 Portrait) dengan identitas 100% orisinil **Planet Kristal & Maskot Kila** (*Nova Cross, Pulse Wave, Comet Strike, Prism Burst*) serta UI cerah, bersih, dan *juicy* 60 FPS di Android.

---

## 1. Identitas & Prinsip Desain Visual (100% Aset Orisinal)
- **Konsep Visual:** *Bright Translucent Crystal Glass* — cerah, segar, jernih seperti kaca/kristal di atas latar pastel mint-aqua (`assets/bg_sweet_916.jpg`), dengan kontras baca tinggi dan bebas aset pihak ketiga.
- **Palet UI Cerah & Bening:**
  - **Latar Arena:** Gradien pastel mint-aqua lembut (`#9FE7DF` → `#6FD3DC`) dengan cahaya lembut dari atas.
  - **Papan Kaca (*Glass Board*):** Ubin kaca biru-slate jernih transparan (`rgba(36, 78, 122, 0.72)` / `rgba(48, 96, 146, 0.72)`) dengan garis kisi putih tipis (`rgba(255,255,255,0.28)`), kilau tepi luar (*outer glass rim*), dan siluet papan berundak unik per level (`cross_step`, `octagon`, `diamond`, `plus`, `heart`, `rect`).
  - **Top HUD Pill:** Panel kapsul kaca krem-pink cerah (`rgba(255, 244, 250, 0.94)`), border putih berkilau, angka **MOVES** tebal berry-red, bar progres 3 bintang emas meledak kilau saat tercapai, dan kapsul target putih/pink jernih dengan ikon kristal asli.
  - **Bottom Booster Dock:** Bar kaca bening membulat di bawah dengan tombol bulat-pill glossy (Setting/Lobi, Hammer, Shuffle, Prism) + lencana jumlah melingkar cerah.
- **Sprite Kristal Kaca 3D Orisinal (`assets/gems/*.png`):**
  - `gem_0..5.png`: 6 bentuk kristal orisinal (Heart, Hexagon, Teardrop, Cushion, Star, Oval) dengan shader kaca 3D (*heightfield bevel*, *Fresnel bright rim*, *caustic refraction*, *crescent specular*).
  - `sp_comet.png` (Comet Strike), `sp_prism.png` (Prism Burst), `blocker_licorice.png` (Blocker Spiral), + rencana `frost_layer_1.png` & `frost_layer_2.png` (Crystal Frost 2-lapis orisinal).

---

## 2. Peta File Utama (Arsitektur Modular)
- `AGENTS.md`: Panduan onboarding & tabel kontrak modul untuk AI/kontributor lain.
- `scripts/Main.gd`: Router layar (`StartupSplash` → `MainLobby` → `GameBoard`) dengan transisi loading bar cerah mulus `0% → 100%`.
- `scripts/StartupSplash.gd`: Splash screen pastel-cerah dengan logo kristal & loading bar `0% → 100%`.
- `scripts/MainLobby.gd`: Lobi 9:16 (saat ini Hero Card + 20-Level Grid; direncanakan upgrade ke **Saga Path Map** berliku vertikal + popup kartu level).
- `scripts/GameBoard.gd`: Thin orchestrator gameplay (~560 baris) yang menghubungkan input, gravitasi, HUD, dan 4 modul terpisah di `scripts/board/`:
  - `scripts/board/BoardShapes.gd`: Pure logic mask bentuk papan (`cross_step`, `octagon`, `diamond`, `plus`, `heart`, `rect`).
  - `scripts/board/MatchEngine.gd`: Pure logic deteksi Match-3+, 2×2 Comet, L/T Pulse, Match-4 Nova, Match-5 Prism, valid-swap, & auto-hint.
  - `scripts/board/BoardVfx.gd`: Modul VFX (starburst, partikel kristal, **Full-Length Nova Laser Beams**, flying comet/collectible, floating popups, callout, & shake).
  - `scripts/board/EndModal.gd`: Helper style `sweet_box`/`sweet_btn` & Modal Victory/Defeat.
- `scripts/LevelCatalog.gd` & `data/levels.json`: 20 level progresif (`SWEET` → `DELUXE` → `ROYAL` → `MASTER` → `LEGEND`).
- `scripts/SfxManager.gd`: Synthesizer audio PCM prosedural (combo chime naik nada, laser, bomb, rainbow, star, victory, lose).
- `scripts/SaveData.gd`: Simpan progres level, bintang, best score, coins, & setting SFX (`user://sugar_gem_save.cfg`).
- `.github/workflows/build-apk.yml`: CI/CD otomatis cek sintaks GDScript, export Android APK, publish GitHub Release, & kirim notifikasi + link Direct APK ke Telegram.
- `.github/workflows/build-aab.yml`: CI/CD manual export Signed Android App Bundle (`.aab`) dengan release keystore.
- `.github/workflows/publish-playstore.yml` + `tools/playstore_publish.mjs`: CI/CD multi-track Google Play Store (`internal`, `alpha`, `beta`, `production`, atau `alpha,beta,production` sekaligus) memakai Google Play Developer API v3 (zero-dependency Node.js), auto-sync `versionCode` dengan Play Console, catatan rilis bilingual (`id` & `en-US`), auto-fallback `draft` & `changesNotSentForReview`, anti-conflict version bump commit, GitHub Release, & notifikasi Telegram.

---

## 3. Arsitektur Upgrade UI Cerah & Juicy (`v1.0.6` – `v1.0.7`)

### A. Bright Glass HUD & Board Polish (`v1.0.6`)
1. **Glassmorphic Top HUD & Bottom Dock:**
   - Panel atas & bawah memakai efek kaca bening (*frosted glass*) dengan *top specular gloss strip*, sudut membulat penuh, dan bayangan lembut berwarna biru-teal (bukan hitam pekat).
   - **Star Milestone Burst:** Saat bar skor melewati ambang `1★`, `2★`, dan `3★`, bintang di top bar membesar (pop bounce) + memancarkan percikan bintang emas + bunyi `star`!
2. **Full-Length Nova Laser Beams:**
   - Saat **Nova Cross** aktif, render sinar laser berlapis (inti putih terang + halo warna kristal yang melebar lalu memudar dalam `0.28s`) menembus penuh dari ujung ke ujung papan secara horizontal & vertikal.
3. **2-Layer Crystal Frost + Fly-to-Target Animation:**
   - Tambahkan blok **Crystal Frost 2-Lapis** (`frost_hp: 2 → 1 → 0`, aset orisinal bunga/es kristal bening pink-putih) yang terkikis 1 lapis per match tetangga.
   - Setiap kali kepingan target (Koleksi Warna, Frost, Es, atau Blocker) pecah, spawn **Flying Collectible Sprite** yang meluncur melengkung mulus dari sel papan ke kapsul target di Top HUD, memicu animasi *pulse* pada angka target!
4. **Selebrasi Akhir *"Crystal Rush!"* (Bonus Sisa Moves Beruntun):**
   - Begitu seluruh objektif terpenuhi:
     1. Tampilkan banner perayaan **"MENAKJUBKAN! LEVEL SELESAI!"** + hujan confetti warna-warni (`1.0s`).
     2. Masuk fase **"CRYSTAL RUSH!"**: setiap sisa moves diubah satu per satu menjadi **Nova Cross** di sel acak papan (dengan *skip* `"Ketuk untuk melewati"`), lalu semua meledak beruntun dengan laser warna-warni menambah bonus skor besar!
     3. Setelah selesai, tampilkan **Victory Modal Cerah** dengan mahkota + animasi 1–3 bintang emas muncul berurutan (`★ → ★ → ★`) + hadiah koin.

### B. Curved Planet Lobby — Infinity Loop & Paper Standee Pop-Up (`v1.1.0` — Implemented)
- **`scripts/SagaMapCanvas.gd` + `scripts/saga/SagaBiomes.gd` + `scripts/saga/SagaPropsRenderer.gd`**: Peta Dunia **Planet Kilara** melengkung seperti permukaan bumi (*Curved Planet Horizon*):
  - **Proyeksi Kurva Bumi:** Koordinat jalan `wy` dipetakan ke sudut kurva $\theta = (wy - \text{scroll}) / R$ sehingga jalanan S-curve, jembatan, rumah kertas, pohon kristal, menara kincir, dan node level melengkung keluar dari cakrawala atas dan membesar saat mendekati kamera.
  - **Paper Standee Pop-Up ("Kertas Berdiri"):** Setiap landmark & prop pendamping memiliki pivot engsel di dasar tanah (`Vector2.ZERO`) dan bingkai cutout kertas putih; saat muncul dari cakrawala atas, prop terbuka berdiri elastis (`stand_y: 0.04 → 1.18 → 1.0`), condong dinamis mengikuti kecepatan scroll (`_smooth_vel`) & angin, serta memproyeksikan bayangan alas lipatan kertas.
  - **Bulatan Medali 3D Besar, Angka 3D Estetik & Wayang Kertas Kila (`v1.1.1` – `v1.1.2`):** Node level diperbesar (`62px` aktif, `54px` selesai bermahkota permata + 3 bintang 5-sudut 3D, `46px` terkunci, `STEP_Y 196`) dengan silinder ekstrusi 3D, *rim bounce light*, dan *glossy glass dome*; nomor level dirender lewat `_draw_3d_number` (`FontVariation` embolden `0.85`, ekstrusi 3D bertingkat, 3-tone bevel, & *visual centering* presisi di tengah bulatan); karakter utama **Kila** tampil besar (`206px * sc`) sebagai **Wayang Kertas Berdiri** (`assets/kila_standee.png`) dengan alas lipatan kertas, animasi pop-up/goyang/lompat, bisa di-tap, serta tampil pada *Floating Locator Pin*.
  - **Prop Wayang Kertas Ilustrasi & Kostum/Toko/Peti Harian (`v1.2.0`):** `assets/props/{prop_house,prop_tree,prop_castle,prop_windmill}.png` dirender lewat `SagaPropsRenderer.draw_paper_sprite` di 6 bioma; `scripts/lobby/LobbyShopModal.gd` menghadirkan Peti Harta Harian (streak 7 hari), Toko 6 Booster Skill (terhubung dengan `SaveData.bonus_skills` & `GameBoard._consume_skill_stock`), serta 4 Kostum Aura Kila (`Klasik`, `Sakura`, `Aurora`, `Ratu Emas`) yang juga tampil di `HudMissionWidget.KilaPortrait` pada HUD gameplay & modal Victory/Defeat.
  - **Infinity Loop 6 Bioma Orisinil Kilara:** *Taman Kuarsa* → *Kota Kristal* → *Teluk Safir* → *Lembah Topaz* → *Ngarai Rubi* → *Puncak Aurora* berulang tanpa batas dengan jembatan antar-bioma.


---

## 4. Rencana Polish Living Board, Grid Besar, Animasi Slow & Audio Estetik

### 1. Grid Besar & Bersih (Tanpa Tulisan `x2 / x4 / x64` di Petak)
- **Area Papan (`GameBoard.gd` -> `_board_rect()`):** Kurangi margin horizontal `MarginContainer` dari `14px` ke `4–6px` dan padding `_board_rect()` dari `12px` ke `4px` agar ubin papan hampir memenuhi lebar layar 9:16 dan terasa chunky saat disentuh.
- **Hapus Badge/Teks Multiplier di Sel:** Hapus rendering `x2`, `x4`, `x8`, dst. dari `_draw_board()`. Bonus skor tetap dihitung murni lewat combo chain & special gem, sehingga petak papan tampil bersih seperti kaca bening tanpa gangguan teks.
- **Skala Gem:** Perbesar rasio gem dari `0.92` ke `0.96` terhadap lebar sel agar kristal 3D terlihat padat dan menonjol.

### 2. Popup & Callout Pindah ke Zona Atas
- **BoardVfx (`scripts/board/BoardVfx.gd`):** Pindahkan anchor Y callout (`SPARKLE!`, `DAZZLING!`, `BRILLIANT!`, `NOVA CROSS!`, `UNLOCKED!`, `SLIME SPREAD!`, dll.) dari tengah papan (`br.get_center().y`) ke zona atas (`br.position.y - 38.0` atau area tepat di bawah Top HUD).
- **Floating Popups:** Perkecil ukuran teks `+skor`, naikkan kecepatan pudar lembut ke atas agar tidak pernah menumpuk di tengah area main.

### 3. Animasi Lebih Slow, Empuk & Hidup
- **Timing Baru (`GameBoard.gd`):**
  - Swap: `0.15s` → **`0.24s`** (lerp/tween halus).
  - Clear / Pop Pause: `0.15s` → **`0.26s`**.
  - Gravity & Refill: `0.24s` → **`0.38s`** dengan kecepatan lerp visual posisi lebih rileks (`delta * 10.5` bukan `18+`) + *squash-and-stretch* mendarat (`Vector2(1.12, 0.88)` → `Vector2.ONE`).
- **Efek Hidup:**
  - *Idle Shimmer*: kilau miring tipis di 1–2 gem acak tiap ~1.5 detik.
  - *Flying Collectible Arc*: kepingan target meluncur melengkung ke kapsul target di Top HUD saat hancur.
  - *Sugar Rush! Celebration*: saat menang, sisa moves berubah satu per satu jadi Special yang meledak berantai + confetti (dengan *"Ketuk untuk melewati"*).

### 4. Backsound (BGM) & SFX Estetik
- **`scripts/BgmManager.gd` (Autoload baru):** Synthesizer loop WAV prosedural bergaya *cozy marimba + celesta + soft bass waltz* (sampling 22050/44100 Hz, attack/release lembut, filter low-pass hangat) dengan 2 track: **Lobby Waltz** dan **Gameplay Groove**, plus `bgm_enabled` di `SaveData.gd`.
- **`scripts/SfxManager.gd`:** Ganti gelombang kasar menjadi nada kristal/marimba harmonis dengan *envelope* lembut — tangga nada pentatonis naik untuk combo (`C5, D5, E5, G5, A5, C6, D6, E6`), *whoosh* halus saat swap, *soft thud* saat jatuh, dan *harp chime* saat target masuk HUD.

---

## 5. Rencana & Aset Publikasi Google Play Store (`id.nufat.kilara`)
- **Halaman Web Resmi (`~/profilnufat/kilara/`):**
  - Landing Page: `https://nufat.id/kilara/`
  - Privacy Policy (Play Console): `https://nufat.id/kilara/privacy/`
  - Data Safety & Deletion Info: `https://nufat.id/kilara/delete-data/`
  - Deklarasi Data Safety: 100% offline (tanpa izin `INTERNET`, tanpa SDK iklan/analitik, tanpa login, penyimpanan lokal di `user://sugar_gem_save.cfg`).
- **Pipeline Aset Branding Play Store (`playstore/` — di luar filter export APK/AAB):**
  - `playstore/build_playstore_assets.py`: Kompositor Pillow/NumPy 100% aset orisinal dengan *true Porter-Duff alpha compositing* dan ikon vektor bersih (`draw_play_triangle`, `draw_checkmark`, `draw_star5`).
  - `playstore/icon_512.png`: `512×512` RGB opaque full-bleed (kompatibel mask squircle Google Play).
  - `playstore/{id,en}/feature_graphic.png`: `1024×500` RGB supersampled 2× di atas backdrop orisinal `playstore/src_feature_bg.png`.
  - `playstore/{id,en}/phone_1..5.png`: 5 screenshot smartphone `1080×1920` (9:16) per bahasa (`id` & `en-US`) yang mencakup Planet Melengkung, Kombo Laser, 22 Arena & 5 Tantangan, Toko 6 Booster & 4 Kostum Kila, serta 6 Bioma & 100% Offline/Tanpa Iklan.
- **Status Live Play Console (`id.nufat.kilara`):**
  - Store Listing & seluruh aset grafis untuk `id` dan `en-US` aktif dan terverifikasi lewat `mcp-termux` (`playstore_listing`).
  - Signed Release `.aab` (`~28.96 MB`, `playstore/*` dikecualikan lewat `playstore/.gdignore` & `export_presets.cfg`) telah terunggah melalui GitHub Actions (`publish-playstore.yml` + `tools/playstore_publish.mjs`) ke seluruh track:
    - `internal`: `V1.0.0` (`versionCode 1`, `completed`)
    - `alpha`: `v1.0.2 (4)` (`versionCode 4`, `draft` + bilingual release notes) & `1.0.1` (`versionCode 2`, `completed`)
    - `beta`: `v1.0.2 (4)` (`versionCode 4`, `draft` + bilingual release notes)
    - `production`: `v1.0.3 (5)` (`versionCode 5`, `draft` + bilingual release notes)
  - Langkah akhir di dashboard Play Console: selesaikan checklist Data Safety / Content Rating / App Access, lalu kirim review publikasi dari Draft ke Publik (setelah aplikasi lolos review pertama, jalankan `publish-playstore.yml` dengan `play_status: completed` atau `inProgress`).
