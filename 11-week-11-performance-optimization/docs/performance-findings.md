# Temuan Profiling — Minggu 11

## Lingkungan dan cara ukur (jujur di awal)

Mesin ini **tidak punya emulator Android, perangkat fisik, atau Visual Studio**
(Windows desktop target tidak bisa dibangun), jadi Flutter DevTools Performance
tidak bisa dipakai seperti di codelab. Yang dipakai sebagai gantinya:

| Alat | Menggantikan | Catatan |
|---|---|---|
| `flutter build web --profile` + Chrome | `flutter run --profile` | dart2js teroptimasi, assertion mati — mendekati rilis |
| Sampel `requestAnimationFrame` via CDP | Flame Chart | jarak antar frame = frame time yang dilihat user |
| `BuildCounter` (`lib/perf/build_counter.dart`) dicetak tiap detik | widget rebuild di DevTools | angka build per widget, bukan tebakan |
| `Runtime.getHeapUsage` / `Performance.getMetrics` | tab Memory + Heap Snapshot | heap JS, proksi untuk heap Dart |
| `Input.dispatchTouchEvent` (swipe) | scroll manual | 40 swipe, daftar 240 item sampai dasar |

Beban kerja sama untuk sebelum dan sesudah: login → daftar 240 pengumuman →
12 ketikan di kolom cari → 40 swipe sampai item #240.

## Baseline (kode Minggu 10 apa adanya, dataset dinaikkan ke 240 item)

Dataset dinaikkan karena 3 item tidak akan pernah jank — ini yang terjadi di
aplikasi nyata ketika data bertambah.

| Metrik | Nilai terukur |
|---|---|
| Request sampai paint pertama | **13** (12 halaman + 1 penutup), serial, latensi 120 ms/request |
| Waktu memuat seluruh data (test `load_time_test.dart`) | **1608 ms** |
| Build kartu saat daftar tampil | 10 |
| Build kartu untuk 12 ketikan | +60 (seluruh halaman ikut rebuild) |
| Frame > 20 ms saat mengetik | **6** (maks 50 ms) |
| Frame > 20 ms saat scroll 240 item | **22 dari 714** (3,1 %), maks **66,7 ms** |
| Build kartu saat scroll | +196 |
| JS heap setelah scroll | **39,4 MB** |

### Masalah yang teridentifikasi (dari data di atas)

1. **Tidak ada pagination.** Seluruh 240 item diambil dulu (13 request serial)
   sebelum layar menampilkan apa pun. Paint pertama menunggu ±1,5 s.
2. **Rebuild seluruh halaman per ketikan.** `HomePage` me-watch
   `filteredAnnouncementsProvider`, jadi tiap karakter membangun ulang app bar,
   kartu status FCM, dan membuat 240 objek widget kartu — padahal yang berubah
   hanya daftar.
3. **`ListView(children: [...])`.** Semua widget kartu dibuat sebagai objek
   setiap rebuild, dan tidak ada `prototypeItem`/`itemExtent` sehingga sliver
   harus mengukur tinggi tiap item saat scroll.
4. **Tidak ada cache repository.** Setiap masuk beranda mengulang seluruh
   rantai request.
5. **Tidak ada `const` pada subtree statis** (app bar, kartu status, empty
   state), sehingga ikut dibangun ulang.

## Setelah optimasi

| Metrik | Baseline | Sesudah | Sifat bukti |
|---|---|---|---|
| Request sampai paint pertama | 13 | **1** | deterministik (counter request) |
| Waktu sampai halaman pertama siap | 1608 ms | **123 ms** | diukur di `test/load_time_test.dart` |
| Build halaman (`home=`) untuk 12 ketikan | 12 (satu per karakter) | **0** | `home=1` konstan selama 48 ketikan |
| Build kartu untuk 12 ketikan | +60 | +20…+26 | hanya item yang terlihat |
| Frame > 20 ms saat mengetik | 6 (maks 50 ms) | 0–5 (median 3) | **di dalam noise** |
| Frame > 20 ms saat scroll | 22 / 714 (3,1 %) | 16–41 / 745–778 | **di dalam noise** |
| JS heap setelah scroll | 39,4 MB | **45,0 MB** | **naik** |

Catatan yang tidak menguntungkan dan tetap ditulis: **jumlah build kartu saat
scroll naik** (196 → 493) karena `ListView.builder` membangun ulang item yang
masuk/keluar viewport. Itu harga lazy loading: paint pertama jauh lebih murah,
total kerja selama scroll lebih banyak.

### Yang tidak bisa dibuktikan di sini

Perbaikan **frame time** tidak saya klaim. Dua run pada build yang sama memberi
16 dan 41 frame lambat dari ~760 frame — rentang itu melewati angka baseline
(22). Sampling `requestAnimationFrame` di Chrome untuk aplikasi Flutter web
terlalu bising (GC, JIT, tab lain) untuk membedakan selisih sekecil ini.
Klaim yang saya pegang hanya yang deterministik: jumlah request, waktu muat
halaman pertama (test), dan hilangnya rebuild halaman.

Heap juga naik 39,4 → 45,0 MB. Penyebab paling mungkin: state pagination
memegang objek halaman per halaman selain daftar item. Kenaikan ini dicatat
sebagai trade-off, bukan disembunyikan.

## Yang sengaja tidak dikerjakan

| Kandidat | Alasan tidak dipakai |
|---|---|
| `RepaintBoundary` manual per kartu | `ListView.builder` sudah memasang repaint boundary per item; menambah lagi hanya menambah layer, tanpa efek terukur |
| `cached_network_image` / optimasi gambar | aplikasi belum menampilkan gambar sama sekali; menambah gambar jaringan palsu hanya menambah latensi dan dependency |
| Debounce pencarian | filter 240 item di memori < 1 ms; setelah isolasi rebuild, tidak ada frame > 20 ms yang tersisa untuk diperbaiki |
| `RepaintBoundary` pada Flame Chart | tidak ada chart/animasi di aplikasi ini |
