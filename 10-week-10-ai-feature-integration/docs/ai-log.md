# AI Log — Minggu 10

Catatan mentah pemakaian AI saat membangun fitur chat kampus. Semua output di
bawah adalah keluaran yang benar-benar teramati, bukan contoh karangan.

## 1. Prompt sistem (dipakai aplikasi)

Ada di `lib/features/ai/domain/usecases/prompt.dart` sebagai `systemPrompt`
dan ikut terkirim di field `systemInstruction` setiap request:

```
Kamu asisten informasi kampus Politeknik Negeri Malang. Jawab dalam Bahasa
Indonesia, maksimal 3 kalimat, tanpa markdown. Jika pertanyaan di luar topik
kampus, tolak dengan sopan. Jangan pernah meminta atau mengulang NIM, email,
nomor telepon, atau data pribadi lain.
```

`generationConfig`: `maxOutputTokens: 512`, `temperature: 0.3`.

## 2. User prompt

Dari chip saran pertama di layar kosong:

```
Jadwal kuliah hari Senin?
```

Teks ini lewat `sanitizeQuestion()` dulu. Contoh yang diuji (test
`ai_prompt_test.dart`):

```
NIM 244107020085, email reyhan@student.polinema.ac.id, HP 081234567890, jadwal ujian?
→ NIM [disensor], email [disensor], HP [disensor], jadwal ujian?
```

## 3. Output awal yang teramati

Kondisi saat pengambilan bukti: mesin ini tidak punya API key Gemini, jadi
jalur model **belum pernah** dijalankan ke server Google. Yang terekam adalah
jalur fallback (dan jalur model diuji dengan `MockClient` SSE, bukan jaringan).

Tanggapan aplikasi terhadap prompt di atas:

```
API key belum diatur. Buka ikon kunci dan simpan API key Gemini.
Jawaban di bawah diambil dari FAQ offline.
```

Gelembung jawaban (label `FAQ offline`):

```
Jadwal kuliah dan perubahan ruang diumumkan di menu Pengumuman. Cek juga
grup kelas untuk perubahan mendadak.
```

Bukti visual: `screenshots/02-fallback-offline.png`.

Parser streaming diuji terhadap payload SSE Gemini tiruan:

```
data: {"candidates":[{"content":{"parts":[{"text":"Jadwal "}]}}]}
data: {"candidates":[{"content":{"parts":[{"text":"kuliah ada di Pengumuman."}]}}]}
data: [DONE]
→ chunk: ["Jadwal ", "kuliah ada di Pengumuman."]
```

## 4. Keputusan yang menyimpang dari draf

| Draf | Keputusan | Alasan |
|---|---|---|
| `gemini-pro` (dari codelab) | `gemini-2.5-flash` + `streamGenerateContent?alt=sse` | `gemini-pro` sudah tidak dilayani; SSE memberi efek mengetik |
| `http.post` sekali jalan | `http.Client.send` + parser `data:` per baris | jawaban muncul bertahap, bukan menunggu 3 detik |
| API key dibaca di dalam method `ask` | `ApiKeyStore` terpisah, hanya dibaca di data layer | key tidak pernah menyentuh widget/provider |
| tidak ada batas request | kuota 20/hari, fungsi murni `canAsk` | mitigasi biaya; bisa diuji tanpa jam sistem |
| error = dialog | error = notice + jawaban FAQ offline berlabel | chat tetap berguna saat API down |

## 5. Verifikasi

| Langkah | Hasil |
|---|---|
| Baca tiap baris draf | 2 bug: key ikut tercetak di pesan error, tidak ada fallback |
| `flutter analyze` | `No issues found!` |
| `flutter test` | 37 test lulus (18 di antaranya test fitur AI) |
| Uji manual browser | chip → fallback, counter 1/20, dialog key menampilkan field tersamar |
