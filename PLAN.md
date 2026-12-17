# PLAN — Sugar Gem Rush (Bright Crystal Glass 9:16 Puzzle)

Panduan arsitektur, arah visual, dan roadmap pengembangan **Sugar Gem Rush** (`id.nufat.sugargemrush`) di **Godot 4.5** (`720×1280` 9:16 Portrait) dengan identitas orisinal **Kristal Kaca Bening 3D** (*Nova Cross, Pulse Wave, Comet Strike, Prism Burst*) serta UI cerah, bersih, dan *juicy* 60 FPS di Android.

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

### B. Curved Planet Saga World Map — Infinity Loop (`v1.0.7`)
- Buat modul terpisah **`scripts/lobby/SagaWorldMap.gd`** yang menggantikan grid statis di `MainLobby.gd` menjadi **Peta Dunia Melengkung Seperti Permukaan Bumi (*Curved Planet Horizon*)**:
  - **Proyeksi Kurva Bumi:** Setiap koordinat jarak jalan `z` dipetakan ke sudut kurva $\theta = (z - \text{scroll}) / R$ sehingga jalanan berliku, jembatan, pohon kristal, lampu pastel, dan node level muncul melengkung dari balik cakrawala, membesar secara perspektif saat turun ke tengah layar, lalu menggulung mulus ke bawah dengan momentum *flick* touch.
  - **Infinity Loop 4 Bioma Orisinal:** *Crystal Meadow* (Mint-Pink) → *Sapphire Glacier* (Biru Es) → *Topaz Valley* (Emas Hangat) → *Amethyst Cloud* (Ungu Pastel) berulang terus menerus tanpa batas (`modulo`), lengkap dengan jembatan pemisah antar-bioma.
  - **Node Level + Floating Locator Pin:** Node level selesai bermahkota + 1–3 bintang emas; level aktif berdenyut dengan badge `!`; tersedia tombol *Floating Locator Pin* di bawah untuk meluncur mulus kembali ke posisi level aktif bila user sedang scroll jauh.
  - **Pre-Level Popup & Bottom Nav:** Ketuk node level membuka **Popup Kartu Level** cerah (tujuan/target level + tombol besar **`MAIN!`**), dilengkapi Top Pill Bar (Stars, Avatar, Coins, Settings) dan Bottom Nav Bar (Peta, Misi, Koleksi, Shop).
- Tambah **BGM Ceria Prosedural / Loop Ringan** + toggle terpisah `BGM` & `SFX` di modal Settings.
