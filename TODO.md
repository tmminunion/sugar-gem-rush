# TODO — Kilara (Original 3D Crystal Puzzle)

> **Status:** Play Store Release **`v1.0.3` (`versionCode 5`)** — **Living Paper-Craft World + Play Store Branding, Web `nufat.id/kilara/` & CI/CD Multi-Track GitHub Actions**: Prop ilustrasi wayang kertas (`assets/props/prop_house.png`, `prop_tree.png`, `prop_castle.png`, `prop_windmill.png`) di seluruh 6 bioma Planet Kilara, Karakter Wayang Kertas Kila Besar (`assets/kila_standee.png`), **Peti Kristal Harian (Streak 7 Hari)**, **Toko Booster 6 Skill**, **4 Kostum Aura Kila**, halaman resmi & privasi di `https://nufat.id/kilara/`, **Google Play Store Listing & Aset Branding Lengkap** (`id` & `en-US`), serta **Signed `.aab` terunggah via GitHub Actions ke `internal`, `alpha`, `beta`, dan `production`**.
> **Fokus Berikutnya:** Pantau review publikasi Google Play Console (`production` `v1.0.3` code `5` sudah **`completed`**!), lalu **2-Layer Crystal Frost & Ekspansi Biome 7–8**.

---

## Phase 1: Fondasi, Engine Match-3 & CI/CD (Done)
- [x] Setup proyek Godot 4.5 Portrait 9:16 (`project.godot`, `export_presets.cfg`, `scenes/Main.tscn`, `assets/icon_512.png`, `assets/bg_sweet_916.jpg`)
- [x] Buat 20 level data-driven di `data/levels.json` + loader `LevelCatalog.gd` + save progress `SaveData.gd`
- [x] Bangun synthesizer audio prosedural `SfxManager.gd` & validator `tools/check_gd.py`
- [x] Refactor modular `scripts/board/` (`BoardShapes.gd`, `MatchEngine.gd`, `BoardVfx.gd`, `EndModal.gd`, `BoardUiTheme.gd`, `ChallengeRenderer.gd`) + `AGENTS.md` & `LOCKS.md`
- [x] Workflow CI/CD `.github/workflows/build-apk.yml` + notifikasi APK Telegram

---

## Phase 2: Infinite Saga Map, 3D Glossy Gems & Hard Challenges (Done)
- [x] **2.1 Infinite Loop Saga Map (`scripts/saga/SagaBiomes.gd`, `SagaPropsRenderer.gd`, `SagaMapCanvas.gd`, `MainLobby.gd`):** Peta vertikal tak terbatas dengan 6 biome berulang, jembatan kayu, pita belang S-curve, pin avatar melayang, & generator level `21..∞` di `LevelCatalog.gd`.
- [x] **2.2 Ultra-Plump 3D SDF Gems (`tools/render_3d_gems.py`, `assets/gems/*.png`):** 8 sprite kristal 3D supersampled (512→256) + bayangan kontak 3D di papan.
- [x] **2.3 Bright Esports Glass HUD & Rounded Board (`scripts/board/BoardUiTheme.gd`, `GameBoard.gd`):** Top HUD kaca terang, badge MOVES menonjol, ubin papan kaca membulat, & Bottom Booster Dock 3D.
- [x] **2.4 16 Variasi Arena & 3 Tantangan Hard-Mode (`BoardShapes.gd`, `ChallengeRenderer.gd`, `data/levels.json`):** Tambah 10 arena baru (`donut`, `hourglass`, `twin_towers`, `butterfly`, `castle`, `staircase`, `checker_void`, `h_bridge`, `crown`, `maze_cross`) + **⛓ Crystal Lock**, **🍯 Spreading Sugar Slime**, & **💣 Countdown Bomb**.

---

## Phase 3: Living Board, Grid Besar Bersih, Animasi Slow & Audio Estetik (Done)
> Referensi feel & ritme: *cozy, bersih, responsif, animasi empuk tidak terburu-buru, dan audio kristal-marimba hangat.*

### 3.1 Grid Kotak Lebih Besar & Bersih Tanpa Tulisan `x2 / x4 / x8` (`scripts/GameBoard.gd`)
- [x] **Perbesar Ukuran Papan & Petak:** Perkecil margin kiri-kanan (`14px → 4–6px`) dan padding papan (`_board_rect()`) agar grid terasa besar, lega, dan nyaman disentuh di layar HP 9:16 (seperti referensi).
- [x] **Hapus Tulisan `x2 / x4 / x16 / x64` di Dalam Kotak:** Hilangkan seluruh teks/chip angka multiplier dari atas sel papan agar papan 100% bersih dan fokus ke gem 3D. (Efek bonus beruntun tetap bisa berjalan diam-diam lewat kilau warna halus atau combo chain tanpa tulisan di petak.)
- [x] **Rasio Gem Lebih Chunky:** Naikkan skala gambar gem di dalam sel (`0.92 → 0.96`) dengan padding sel minimal agar kristal terasa penuh dan empuk.

### 3.2 Pindahkan Semua Tulisan Popup / Callout ke Atas (`scripts/board/BoardVfx.gd`, `scripts/GameBoard.gd`)
- [x] **Zona Callout di Atas Papan (Bukan Tengah):** Pindahkan posisi callout (`SPARKLE!`, `DAZZLING!`, `BRILLIANT!`, `NOVA CROSS!`, `SLIME SPREAD!`, `UNLOCKED!`, `DEFUSED!`) ke area aman di **atas papan** (antara Top HUD dan tepi atas board) supaya tidak pernah menutupi gem yang sedang dimainkan.
- [x] **Floating Score Ringkas & Tidak Mengganggu:** Buat angka skor `+xxx` tampil kecil-elegan, cepat naik ke atas, dan transparan lembut tanpa menumpuk di tengah grid.

### 3.3 Animasi Lebih Slow, Empuk & Terasa Hidup (`scripts/GameBoard.gd`, `scripts/board/BoardVfx.gd`)
- [x] **Perlambat Tempo Animasi (Smooth & Readable):**
  - Swap gem: `0.15s → 0.24s` (dengan kurva *ease-out back* halus).
  - Jeda pecah/clear sebelum gravitasi: `0.15s → 0.26s` agar mata sempat menikmati efek pecah & laser.
  - Gravitasi jatuh & refill: `0.24s → 0.38s` dengan interpolasi lebih lembut + efek **squash-and-stretch bounce** saat gem mendarat di sel.
- [x] **Efek Hidup di Papan:**
  - **Idle Shimmer:** Kilauan cahaya diagonal lembut melintas acak pada 1–2 gem setiap ~1.5 detik sehingga papan terasa berkilau hidup saat diam.
  - **Flying Target Arc:** Saat gem/es/lock/slime target hancur, kepingan mini **terbang melengkung** ke ikon objektif di Top HUD disertai efek *pulse* pada angka target.
  - **Star Milestone Burst:** Saat progress bar skor melewati `1★`, `2★`, `3★`, bintang di Top HUD membesar (*pop bounce*) + percikan emas.
  - **Selebrasi "Sugar Rush!" di Akhir Level:** Saat menang, tampilkan banner perayaan + confetti, lalu ubah sisa *moves* satu per satu menjadi Special yang meledak beruntun dengan tempo nikmat (disertai opsi *"Ketuk untuk melewati"*).

### 3.4 Backsound (BGM) & Sound Effect (SFX) Lebih Estetik (`scripts/BgmManager.gd`, `scripts/SfxManager.gd`, `scripts/SaveData.gd`)
- [ ] **BGM Prosedural Estetik (`scripts/BgmManager.gd` baru + Autoload):**
  - Buat loop musik latar hangat bergaya *cozy marimba + celesta/music-box + soft bass waltz* (melodi ceria yang menenangkan, tidak berisik/8-bit kasar).
  - Sediakan 2 mood otomatis: **Lobby Waltz** (santai & hangat di Saga Map) dan **Gameplay Groove** (ringan & ceria di papan).
  - Tambah pengaturan `bgm_enabled` di `SaveData.gd` + tombol toggle BGM & SFX terpisah di HUD/Lobi.
- [x] **Upgrade SFX Organik & Kristal (`scripts/SfxManager.gd`):**
  - **Combo Pop Pentatonis:** Nada marimba/kaca lembut naik tangga nada pentatonis (`C5 → D5 → E5 → G5 → A5 → C6 → D6 → E6`) agar tiap cascade terdengar merdu dan memuaskan.
  - **Swap Whoosh & Soft Landing Thud:** Bunyi geser udara halus & bunyi mendarat empuk (*soft wooden/jelly tap*).
  - **Target Collect Chime & Warm Victory Fanfare:** Arpeggio harpa lembut saat target masuk HUD + chord kemenangan hangat.

---

## Phase 3.5: Rebrand Orisinil **Kilara** & Living Pop-Up Planet Lobby (`v1.1.0`) (Done)
- [x] **Rebrand 100% Orisinil & Aman Hak Cipta (`Kilara` / `id.nufat.kilara`):**
  - Ikon aplikasi full-bleed baru `assets/icon_512.png` (maskot kristal **Kila** cyan-magenta bermahkota emas).
  - Pembaruan `project.godot`, `export_presets.cfg`, `.github/workflows/build-apk.yml` (`Kilara-v1.1.0-debug.apk`), `StartupSplash.gd`, `MainLobby.gd`, `Main.gd`, `EndModal.gd`, `GameBoard.gd` (`KILARA RUSH!`), `LevelCatalog.gd`, `data/levels.json`, dan 6 bioma (`TAMAN KUARSA`, `KOTA KRISTAL`, `TELUK SAFIR`, `LEMBAH TOPAZ`, `NGARAI RUBI`, `PUNCAK AURORA`).
- [x] **Upgrade Lobby Planet Kilara (`scripts/SagaMapCanvas.gd`, `scripts/saga/SagaPropsRenderer.gd`) (`v1.1.0` → `v1.1.1`):**
  - **Bulatan Medali 3D Besar & Angka 3D Estetik (`v1.1.1`):** Radius diperbesar (`Active 62px`, `Cleared 54px`, `Locked 46px`, `STEP_Y 196`) dengan silinder ekstrusi 3D, *rim bounce light*, kubah kaca *glossy dome*, mahkota 3D berpermata, 3 bintang 5-sudut 3D, serta **Angka 3D Bertingkat (`_draw_3d_number`)** memakai `FontVariation` embolden (`0.85`), ekstrusi solid bertingkat, *3-tone sculpted bevel*, *specular glint*, dan *visual centering* presisi tepat di tengah bulatan (auto-fit hingga 4+ digit).
  - **Efek Kertas Berdiri Pop-Up (*Paper Standee*) Saat Di-scroll:** Seluruh rumah, pohon, menara, kincir, lentera, dan kristal berbingkai cutout kertas putih, rebah rata di cakrawala atas lalu melenting berdiri (`back-ease-out` `0.04 → 1.18 → 1.0`), condong responsif terhadap kecepatan scroll + angin lembut, dan bayangan alas lipatan kertas di permukaan bumi.
  - **Karakter Wayang Kertas Kila Besar (`v1.1.2`):** Aset ilustrasi orisinal `assets/kila_standee.png` (transparent die-cut white paper cutout + tepi karton) dirender besar (`206px * sc`) berdiri di atas alas lipatan kertas putih samping bulatan level aktif, melenting pop-up saat melewati cakrawala, berayun & condong dinamis saat scroll, melompat-lompat riang saat pindah level, dapat di-tap langsung untuk mulai main, serta hadir di *Floating Locator Pin*.

---

## Phase 4: Living Paper-Craft Props, Peti Harian, Toko Skill & Kostum Kila (`v1.2.0`) (Done)
- [x] **Prop Ilustrasi Wayang Kertas Bioma (`assets/props/*.png`, `scripts/saga/SagaPropsRenderer.gd`):** 4 prop ilustrasi *die-cut paper standee* orisinal (`prop_house.png`, `prop_tree.png`, `prop_castle.png`, `prop_windmill.png`) transparan bebas green-halo terintegrasi ke seluruh 6 bioma Planet Kilara dengan pop-up lipatan kertas & ayunan scroll.
- [x] **Peti Harta Harian, Toko Booster & Kostum Kila (`scripts/lobby/LobbyShopModal.gd`, `scripts/SaveData.gd`, `scripts/MainLobby.gd`, `scripts/GameBoard.gd`):**
  - Peti Kristal Harian 3D dengan streak 7 hari (hadiah koin + 1 skill bonus acak gratis tiap hari).
  - Toko 6 Booster Skill (`hammer`, `nova`, `bomb`, `shuffle`, `prism`, `moves`) tersambung langsung ke stok footer gameplay (kuota gratis level terpakai dulu, baru cadangan toko).
  - 4 Kostum Aura Wayang Kertas Kila (`Klasik`, `Sakura`, `Aurora`, `Ratu Emas`) aktif real-time di peta planet, Floating Pin, Top HUD, & Modal Victory/Defeat (`HudMissionWidget.gd` -> `KilaPortrait`).

## Phase 4.5: Publikasi Google Play Store, Branding & CI/CD Multi-Track (`id.nufat.kilara`) (Done)
- [x] **Halaman Web Resmi & Privasi di `nufat.id` (`~/profilnufat/kilara/`):** Deploy live `https://nufat.id/kilara/`, `https://nufat.id/kilara/privacy/`, dan `https://nufat.id/kilara/delete-data/` (bilingual ID/EN, 100% offline/no-data-collection policy, SEO & `sitemap.xml`).
- [x] **Generator & Aset Branding Play Store 100% Orisinal (`playstore/build_playstore_assets.py` + `playstore/.gdignore`):**
  - App Icon full-bleed `playstore/icon_512.png` (`512×512` RGB).
  - Feature Graphic supersampled `playstore/{id,en}/feature_graphic.png` (`1024×500` RGB) dengan backdrop kristal pastel orisinal (`playstore/src_feature_bg.png`), Kila, logo resmi, prop wayang kertas, & 3 pill fitur.
  - 5 Phone Screenshots `playstore/{id,en}/phone_1..5.png` (`1080×1920` 9:16): Planet Melengkung, Kombo Laser Nova Cross, 22 Arena & 5 Tantangan + Kila Overdrive, 4 Kostum Kila + Peti 7 Hari + 6 Booster, dan 6 Bioma + 100% Offline/Tanpa Iklan.
  - File `playstore/.gdignore` + `exclude_filter` di `export_presets.cfg` mengecualikan `playstore/*` & `*.mjs` agar export AAB/APK ramping (~28.96 MB) dan bebas error import.
- [x] **Upload Live ke Google Play Console (`id.nufat.kilara`):** Store Listing teks (Title, Short & Full Description) + Icon + Feature Graphic + 5 Phone Screenshots terunggah dan terverifikasi untuk locale `id` dan `en-US`.
- [x] **CI/CD Multi-Track Play Store GitHub Actions (`.github/workflows/publish-playstore.yml`, `tools/playstore_publish.mjs`, `export_presets.cfg`):**
  - Mendukung upload 1× signed `.aab` ke track satuan (`internal`, `alpha`, `beta`, `production`) maupun **multi-track sekaligus** (`alpha,beta,production` / `internal,alpha,beta,production`) dalam 1 Edit atomik Google Play Developer API v3.
  - Sinkronisasi otomatis `versionCode` dengan max bundle di Play Console (`--max-code`), release notes bilingual (`id` & `en-US`), auto-fallback `draft` untuk draft app, auto-retry `changesNotSentForReview`, GitHub Release + Artifact AAB, dan notifikasi Telegram.
  - Terverifikasi live di Play Console (`id.nufat.kilara`): `internal` (`V1.0.0`, code `1`, `completed`), `alpha` (`1.0.1`, code `2`, `completed` + `v1.0.2`, code `4`, `draft`), `beta` (`v1.0.2`, code `4`, `completed`), dan `production` (`v1.0.3`, code `5`, `completed`).

## Phase 5: Ekspansi Lanjutan (Planned)
- [ ] **2-Layer Crystal Frost (`frost_hp: 2 → 1 → 0`):** Blok es kristal 2 lapis yang terkikis bertahap.
- [ ] **Ekspansi Biome 7–8 di `scripts/saga/SagaBiomes.gd` & `SagaPropsRenderer.gd`.**
