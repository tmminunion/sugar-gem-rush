# LOCKS.md — Papan Klaim Modul Multi-AI (`sugar-gem-rush`)

Sebelum mengedit file/folder, cek tabel di bawah agar tidak bentrok dengan agen atau kontributor lain di Termux.
Tambahkan baris saat mulai bekerja, lalu hapus kembali setelah commit & push selesai.

| Agen / Dev | Path yang Diklaim | Tugas Singkat | Waktu Mulai (WIB) |
| :--- | :--- | :--- | :--- |
| *(kosong — semua modul bebas diklaim)* | — | — | — |

## Panduan Cepat Kerja Paralel (Tanpa Bentrok)
1. **Satu agen = satu domain folder** (`scripts/board/`, `scripts/saga/`, `scripts/lobby/`, `data/`, atau `assets/`).
2. **Jangan `git add .` sembarangan** jika ada file milik agen lain di `git status` — selalu `git add <file-spesifik>`.
3. **Untuk kerja paralel jangka panjang**, gunakan Git Worktree di luar folder utama:
   ```bash
   git worktree add ../sgr-wt-saga -b feat/saga-update
   git worktree add ../sgr-wt-board -b feat/board-update
   ```
4. **Selalu jalankan `python3 tools/check_gd.py`** sebelum commit agar 100% file GDScript lolos parse.
