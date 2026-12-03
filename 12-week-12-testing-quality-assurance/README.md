# 12 — Pengujian dan Jaminan Kualitas

Project yang diuji: `campus_notify` hasil Minggu 7–11 (Clean Architecture,
Riverpod, pagination, fitur AI chat). Codelab ini tidak menambah fitur baru;
yang ditambahkan adalah **pengujian, fake, satu test integrasi, dan angka
cakupan** — plus satu perbaikan perilaku yang ditemukan justru karena menulis
test (lihat bagian "Bug yang ditemukan test").

## Hasil mesin

```bash
flutter analyze                     # No issues found!
flutter test                        # +60: All tests passed!
flutter test --coverage             # laporan lcov di coverage/lcov.info
```

| Lapis | Test | Berkas |
|---|---|---|
| Unit (domain, data, performa) | 41 | `test/*_test.dart` (12 berkas) |
| Widget (login, beranda, detail, chat AI) | 19 | `test/login_page_test.dart`, `home_empty_state_test.dart`, `home_error_state_test.dart`, `announcement_detail_test.dart`, `ai_chat_page_test.dart` |
| Integrasi (alur utama) | 1 | `integration_test/app_test.dart` |
| **Total** | **60 + 1** | |

Rincian skenario, hasil per berkas, angka cakupan, dan temuan yang belum
terselesaikan: [`docs/testing-report.md`](docs/testing-report.md).

## Cakupan yang diuji

| Fitur | Sukses | Input tidak valid | Error |
|---|---|---|---|
| Login | sesi dibuat, state auth `true` | email tanpa `@`, kata sandi < 6 | kredensial ditolak → pesan domain |
| Daftar pengumuman | 20 item per halaman, `loadMore` | query tanpa hasil → empty state | failure → pesan + tombol Coba lagi |
| Detail pengumuman | judul & isi tampil | id tidak ada → pesan jelas | — |
| Chat AI | streaming terakumulasi | pertanyaan kosong ditolak di domain | API gagal → FAQ offline berlabel |
| Privasi AI | NIM/email/HP disensor | pertanyaan > 500 karakter dipotong | tanpa API key → `AuthFailure` |
| Kuota AI | 20 request/hari | request ke-21 ditahan | — |
| Token | simpan → baca | — | secure storage tidak tersedia → jalur memori |
| Deep link FCM | payload → rute | payload kosong → beranda | rute tanpa slash dinormalkan |

## Bug yang ditemukan test

`test/home_error_state_test.dart` gagal dengan pesan "Found 0 widgets with text
…" padahal kode error terlihat benar. Setelah ditelusuri, **Riverpod 3
mengulang provider yang gagal secara otomatis** — repository palsu yang
"gagal sekali lalu pulih" dipanggil dua kali sebelum layar sempat menampilkan
error. Di aplikasi nyata ini berarti request berlipat diam-diam dan kegagalan
tersembunyi dari user.

Perbaikan di `announcement_providers.dart`:

```dart
retry: (_, _) => null, // pemulihan lewat tombol "Coba lagi", bukan diam-diam
```

## Test integrasi

```bash
# web (butuh chromedriver di port 4444)
chromedriver --port=4444
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart -d chrome
```

INTEGRATION_RESULT_PLACEHOLDER

## Struktur tambahan

```
integration_test/app_test.dart      # alur utama di aplikasi sungguhan
test_driver/integration_test.dart   # driver untuk flutter drive (web)
test/login_page_test.dart           # widget: validasi form + error + sukses
test/home_error_state_test.dart     # widget: error + tombol coba lagi
test/announcement_detail_test.dart  # widget: detail ditemukan / tidak
test/ai_chat_page_test.dart         # widget: chip, kirim, fallback, dialog key
test/token_store_test.dart          # unit: simpan/baca/hapus token
docs/testing-report.md              # laporan lengkap
```

## Jawaban refleksi

- **Bug yang paling mungkin terlewat tanpa test:** pengulangan provider gagal
  di Riverpod 3. Tidak terlihat dari layar (UI tetap benar), hanya terlihat
  sebagai jumlah request yang berlipat — persis hal yang ditangkap test
  dengan repository penghitung panggilan.
- **Bagian yang perlu fake:** semua yang menyentuh platform (secure storage,
  Firebase) dan jaringan (Gemini, API pengumuman). Fake membuat test
  deterministik: tanpa delay 400 ms, tanpa `MissingPluginException`, tanpa
  kuota API nyata.
- **Nilai widget vs integrasi:** widget test membuktikan logika tampilan per
  layar (form menolak input, error muncul) dan cepat dijalankan; test
  integrasi membuktikan sambungan antarlayar (navigasi, redirect auth, data
  dari repository asli) — sesuatu yang tidak bisa dibuktikan widget test
  terisolasi.
