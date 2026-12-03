# Laporan Pengujian — Minggu 12

Semua angka di bawah adalah keluaran nyata dari mesin ini (Windows 11,
Flutter 3.44.4), bukan perkiraan.

## 1. Peta pengujian

| Lapis | Berkas | Jumlah test | Yang dijaga |
|---|---|---|---|
| Unit — domain auth | `test/login_usecase_test.dart` | 4 | validasi email/kata sandi sebelum repository, penerusan failure |
| Unit — domain pengumuman | `test/get_announcements_test.dart` | 5 | urutan terbaru, judul kosong dibuang, tie-break, failure, batas halaman |
| Unit — pencarian | `test/search_announcements_test.dart` | 4 | case-insensitive, query kosong, tidak cocok |
| Unit — pagination | `test/pagination_test.dart` | 4 | satu halaman saat paint, `loadMore` sampai habis, berhenti di `hasMore=false` |
| Unit — cache | `test/announcement_cache_test.dart` | 2 | halaman dari cache tidak menambah request |
| Unit — performa | `test/load_time_test.dart` | 1 | halaman pertama ≪ memuat semua halaman |
| Unit — token | `test/token_store_test.dart` | 3 | simpan/baca/hapus token, jalur cadangan memori |
| Unit — deep link | `test/push_route_test.dart` | 4 | payload FCM → rute, format tanggal |
| Unit — AI | `test/ai_prompt_test.dart`, `ai_quota_test.dart`, `ai_offline_fallback_test.dart`, `ai_api_client_test.dart`, `ai_chat_controller_test.dart` | 18 | sensor PII, kuota, parser SSE, fallback, akumulasi streaming |
| Widget — login | `test/login_page_test.dart` | 4 | form menolak input tidak valid, pesan error domain, sukses → state auth |
| Widget — beranda | `test/home_empty_state_test.dart`, `test/home_error_state_test.dart` | 4 | empty state, error + tombol coba lagi |
| Widget — detail | `test/announcement_detail_test.dart` | 2 | item ditemukan, id asing diberi pesan |
| Widget — chat AI | `test/ai_chat_page_test.dart` | 4 | layar kosong, kirim pertanyaan, fallback berlabel, field key tersamar |
| Integrasi | `integration_test/app_test.dart` | 1 | login → daftar → cari → empty state → detail → kembali |

Total: **60 test unit/widget + 1 test integrasi**.

## 2. Hasil eksekusi

```
$ flutter analyze
No issues found!

$ flutter test
00:30 +60: All tests passed!
```

## 3. Cakupan (coverage)

```
$ flutter test --coverage
$ # hitung dari coverage/lcov.info
```

COVERAGE_TABLE_PLACEHOLDER

## 4. Pengujian integrasi

`integration_test/app_test.dart` menjalankan alur utama pada aplikasi
sungguhan (`app.main()`), bukan widget terisolasi:

1. layar login tampil,
2. isi kredensial mock → tekan Masuk,
3. beranda menampilkan daftar pengumuman,
4. cari `beasiswa` (ada hasil), cari `zzz-tidak-ada` (empty state),
5. buka detail kartu pertama → judul "Detail Pengumuman" → kembali.

INTEGRATION_RESULT_PLACEHOLDER

## 5. Temuan yang belum terselesaikan

| Temuan | Dampak | Rencana |
|---|---|---|
| FCM belum diuji di perangkat (tidak ada emulator/perangkat, tanpa `google-services.json`) | jalur notifikasi hanya teruji sampai `NoopPushRepository` + parser rute | uji di perangkat saat ada Firebase project |
| Jalur jaringan Gemini belum diuji ke server asli | diuji dengan `MockClient` + payload SSE tiruan | tambah test kontrak saat API key tersedia |
| `TokenStore` diuji lewat jalur memori, bukan Keystore/Keychain | penyimpanan asli belum tersentuh test | butuh perangkat; integration test di Android |
| Cakupan UI `routes.dart` rendah | redirect auth tidak teruji langsung | perlu widget test dengan `GoRouter` + container |
| Riverpod 3 otomatis mengulang provider gagal | request bisa berlipat tanpa terlihat | dimatikan manual (`retry: (_, _) => null`) dan diuji di `home_error_state_test.dart` |

## 6. Fake dan alasannya

| Fake | Menggantikan | Alasan |
|---|---|---|
| `_FakeAuthRepository` | `AuthRepositoryImpl` + secure storage + delay 400 ms | menghapus ketergantungan platform channel dan waktu tunggu |
| `_FlakyRepository` | API pengumuman | mensimulasikan gagal-lalu-pulih untuk menguji tombol coba lagi |
| `_FixedRepository` / `_OneItemRepository` | API pengumuman | data kecil dan deterministik untuk widget test |
| `_FailingAiRepository` | Gemini API | menguji fallback offline tanpa jaringan |
| `MockClient` (`package:http/testing.dart`) | HTTP Gemini | menguji parser SSE nyata tanpa request keluar |

Kontrak domain (`AnnouncementRepository`, `AiRepository`, `AuthRepository`)
adalah satu-satunya alasan fake ini bisa dipasang: presentation tidak pernah
membuat repository sendiri, semuanya lewat provider.
