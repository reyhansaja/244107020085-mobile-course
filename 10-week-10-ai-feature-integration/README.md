# 10 — Integrasi Fitur AI

Fitur yang ditambahkan ke project Minggu 7 (`campus_notify`): **chat tanya
kampus dengan streaming jawaban + fallback FAQ offline**. Project lama
disalin utuh ke folder ini, lalu satu feature baru masuk dengan struktur
domain/data/presentation yang sama.

## Fitur yang dipilih: chat (bukan OCR / STT)

Chat paling murah untuk diuji: satu endpoint teks, tanpa izin kamera/mikrofon,
dan bisa diuji penuh dengan `MockClient`. OCR dan Speech-to-Text butuh plugin
native (`image_picker`, `record`) yang tidak bisa dijalankan di web/CI, jadi
tidak dipakai di codelab ini.

## Struktur

```
lib/features/ai/
├── domain/
│   ├── entities/chat_message.dart
│   ├── repositories/ai_repository.dart        # Stream<String> ask()
│   └── usecases/
│       ├── prompt.dart                        # systemPrompt + sanitizeQuestion
│       ├── ask_ai.dart                        # bersihkan → kirim
│       ├── ai_quota.dart                      # 20 request/hari (fungsi murni)
│       └── offline_fallback.dart              # FAQ lokal per kata kunci
├── data/
│   ├── api_key_store.dart                     # flutter_secure_storage
│   ├── ai_api_client.dart                     # Gemini SSE, http.Client disuntik
│   └── ai_repository_impl.dart
└── presentation/
    ├── providers/ai_providers.dart            # AiChatNotifier (streaming+kuota+fallback)
    └── pages/ai_chat_page.dart
```

Rute: `/ai` (`AppRoutes.aiChat`), dibuka dari ikon ✨ di app bar beranda.
Model: `gemini-2.5-flash` lewat `streamGenerateContent?alt=sse`.

## Alur satu pertanyaan

1. Teks dibersihkan `sanitizeQuestion()` — email, nomor HP, dan NIM diganti
   `[disensor]`, panjang dipotong 500 karakter.
2. `canAsk()` mengecek kuota harian (20). Habis → notice, request tidak dikirim.
3. Key dibaca dari secure storage; kosong → `AuthFailure`, tidak ada request.
4. Chunk SSE ditambahkan ke gelembung assistant yang sama (efek mengetik).
5. Error apa pun → gelembung diganti jawaban FAQ offline berlabel `FAQ offline`
   plus notice alasan. Chat tidak pernah menampilkan layar error.

## Tabel risiko dan mitigasi

| Risiko | Mitigasi di kode |
|---|---|
| Bocor data pribadi ke API | `sanitizeQuestion()` sensor email/HP/NIM sebelum request; system prompt melarang meminta data pribadi; key hanya di secure storage dan tidak pernah dicetak |
| Biaya melonjak | Kuota 20 request/hari (`ai_quota.dart`), `maxOutputTokens: 512`; pertanyaan berulang tidak dikirim ulang |
| API error / down | `NetworkFailure` ditangkap di notifier → jawaban FAQ offline + coba lagi lewat input biasa; tanpa dialog error |
| Respons tidak relevan / di luar topik | `temperature: 0.3`, batas 3 kalimat di system prompt, output ditampilkan sebagai teks biasa (tanpa render markdown/HTML) |
| Key dicuri dari perangkat | `flutter_secure_storage` (Keystore/Keychain), field input `obscureText`, key tidak masuk log maupun widget |

## Bukti mesin hijau

```bash
flutter analyze   # No issues found! (ran in 76.1s)
flutter test      # 00:22 +37: All tests passed!
```

Test baru untuk fitur ini (18 test):

| File | Yang diuji |
|---|---|
| `test/ai_prompt_test.dart` | isi system prompt, sensor email/HP/NIM, potong 500 char, trim |
| `test/ai_quota_test.dart` | batas 20/hari, reset hari berikutnya, kenaikan counter |
| `test/ai_offline_fallback_test.dart` | cocok kata kunci case-insensitive, jawaban jujur untuk topik tak dikenal |
| `test/ai_api_client_test.dart` | parse SSE → chunk berurutan, system prompt + key di request, 429 → `NetworkFailure`, baris rusak diabaikan |
| `test/ai_chat_controller_test.dart` | akumulasi streaming, sensor sebelum kirim, fallback saat error, kuota menahan request |

Jalur model diuji dengan `MockClient` (payload SSE tiruan) karena mesin ini
tidak punya API key Gemini — jalur jaringan nyata belum pernah dijalankan.
Lihat [`docs/ai-log.md`](docs/ai-log.md).

## Screenshot

| File | Isi |
|---|---|
| `screenshots/01-ai-chat-empty.png` | layar kosong: banner tanpa key, 3 chip saran |
| `screenshots/02-fallback-offline.png` | pertanyaan chip → notice error + jawaban `FAQ offline`, counter 1/20 |
| `screenshots/03-api-key-dialog.png` | dialog API key, field tersamar |

## Cara menjalankan

```bash
flutter pub get
flutter run -d chrome
flutter analyze && flutter test
```

Login mock: email mengandung `@`, kata sandi ≥ 6 karakter. Ikon ✨ di app bar
beranda membuka chat. Untuk memakai AI sungguhan, ketuk ikon kunci dan simpan
API key Gemini (aistudio.google.com); tanpa key, semua jawaban dari FAQ offline.

## Jawaban pertanyaan refleksi

- **Fitur mana dan mengapa:** chat, karena satu-satunya jalur AI yang bisa
  diuji penuh tanpa plugin native dan tanpa perangkat.
- **Privasi:** sensor NIM/email/HP di domain sebelum request, system prompt
  melarang meminta data pribadi, key di secure storage dan tidak pernah
  ditampilkan lagi.
- **Fallback:** FAQ lokal per kata kunci + notice alasan + label `FAQ offline`,
  sehingga aplikasi tetap menjawab saat key kosong, kuota habis, atau API down.
- **Satu pelajaran UX:** streaming lebih penting daripada akurasi untuk kesan
  "AI hidup" — tapi jawaban fallback harus diberi label jelas, karena jawaban
  lokal yang menyamar sebagai jawaban model merusak kepercayaan.
