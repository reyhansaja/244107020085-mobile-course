# 11 — Optimasi Performa

Optimasi pada project Minggu 7–10 (`campus_notify`). Bukan fitur baru: yang
berubah adalah cara daftar pengumuman dimuat dan dirender.

## Ringkasan hasil

| Metrik | Sebelum | Sesudah |
|---|---|---|
| Request sampai paint pertama | 13 (serial, ±1,6 s) | **1 (123 ms)** |
| Rebuild halaman per ketikan | 1 per karakter | **0** |
| Build kartu untuk 12 ketikan | +60 | +20…+26 |
| Frame lambat saat scroll | 22 / 714 | 16–41 / 778 (di dalam noise) |
| JS heap setelah scroll | 39,4 MB | 45,0 MB (naik) |

Angka lengkap, alat ukur, dan hal yang **tidak** berhasil dibuktikan ada di
[`docs/performance-findings.md`](docs/performance-findings.md).

## Optimasi yang diterapkan

| # | Teknik | Lokasi | Alasan dipilih |
|---|---|---|---|
| 1 | **Pagination + lazy load** (20 item/halaman, ambang 400 px) | `announcements_providers.dart` (`AnnouncementsNotifier`), `home_page.dart` (`_AnnouncementListState._maybeLoadMore`) | masalah terbesar: 13 request serial sebelum layar terisi |
| 2 | **`ListView.builder` + `prototypeItem`** | `home_page.dart` | 240 widget kartu dibuat di setiap rebuild; sliver juga mengukur tiap item |
| 3 | **Pecah widget + consumer per bagian** (app bar, kolom cari, daftar, kartu status masing-masing sendiri) | `home_page.dart` | kolom cari hanya menulis state, tidak pernah rebuild; kartu status tidak ikut berubah saat query berubah |
| 4 | **`const` pada subtree statis** | `home_page.dart` | app bar & empty state tidak perlu dibangun ulang |
| 5 | **Cache halaman di repository** | `announcement_repository_impl.dart` | masuk ulang beranda = 0 request (diuji di `test/announcement_cache_test.dart`) |

Yang **tidak** dipakai: `RepaintBoundary` manual (sudah ada per item di
`ListView.builder`), `cached_network_image` (aplikasi belum menampilkan
gambar), debounce pencarian (filter 240 item < 1 ms, tidak ada frame lambat
tersisa). Alasannya per baris di `docs/performance-findings.md`.

## Cara mengukur ulang

```bash
# 1. Angka deterministik (tanpa browser)
flutter test test/load_time_test.dart     # mencetak MUAT baseline=…ms paged=…ms
flutter test test/pagination_test.dart
flutter test test/announcement_cache_test.dart

# 2. Angka UI (butuh Chrome)
flutter build web --profile
cd build/web && python -m http.server 8124
# buka http://127.0.0.1:8124/ → login → buka DevTools console
# console mencetak tiap detik: "PERF home=N card=N requests=N"
```

`lib/perf/build_counter.dart` adalah satu-satunya instrumentasi. Nol biaya di
rilis (`kReleaseMode` → no-op); hapus file + pemanggilan `hit()` kalau
profiling sudah tidak dipakai.

## Bukti mesin hijau

```bash
flutter analyze   # No issues found!
flutter test      # +45: All tests passed!
```

| Test | Isi |
|---|---|
| `test/pagination_test.dart` (4) | halaman pertama saja saat paint; `loadMore` sampai habis; `loadMore` berhenti di `hasMore=false`; filter tidak memicu request |
| `test/announcement_cache_test.dart` (2) | halaman dari cache tidak menambah request; `hasMore=false` di halaman terakhir |
| `test/load_time_test.dart` (1) | 12 halaman serial > 1200 ms vs 1 halaman < 400 ms |
| `test/get_announcements_test.dart` (5) | urutan, judul kosong, tie-break, failure, batas halaman |
| test lama (Minggu 1–10) | 33 test, tidak ada yang dihapus |

## Screenshot

| File | Isi |
|---|---|
| `screenshots/before-list.png` | baseline: 240 item, semua dimuat dulu (13 request) |
| `screenshots/after-list.png` | sesudah: halaman pertama tampil dari 1 request |

## Struktur perubahan

```
lib/perf/build_counter.dart                       # baru: instrumentasi build
lib/main.dart                                     # cetak PERF tiap detik (debug/profile)
lib/features/announcements/
├── domain/repositories/announcement_repository.dart   # fetchAll → fetchPage
├── domain/usecases/get_announcements.dart             # per halaman
├── data/repositories/announcement_repository_impl.dart # MockApi 240 item + cache
└── presentation/
    ├── providers/announcement_providers.dart          # AsyncNotifier + loadMore + view terfilter
    └── pages/home_page.dart                           # 4 widget terpisah, ListView.builder
```

## Jawaban refleksi

- **Optimasi berdampak terbesar:** pagination. 13 request serial → 1, dan itu
  satu-satunya perbaikan yang terasa langsung oleh user (1,6 s → 0,12 s).
- **Verifikasi bukan placebo:** hanya memakai angka deterministik (jumlah
  request, Stopwatch di test). Frame time dari sampling rAF saya buang karena
  varians antarrun lebih besar dari selisih yang diukur.
- **Trade-off:** kode bertambah (state pagination, 4 widget, cache) dan heap
  naik 5,6 MB. Lazy loading juga membuat total build kartu selama scroll naik.
- **Kapan hindari optimasi prematur:** selama belum ada angka. Baseline awalnya
  hanya 3 item — di ukuran itu semua optimasi di atas tidak terukur. Dataset
  harus dinaikkan dulu supaya masalahnya nyata, baru dioptimasi.
