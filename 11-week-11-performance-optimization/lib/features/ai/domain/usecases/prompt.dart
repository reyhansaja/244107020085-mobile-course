/// Batas perilaku model: persona, bahasa, panjang jawaban, dan larangan
/// membocorkan data pribadi. Satu konstanta, dipakai ulang oleh client.
const systemPrompt =
    'Kamu asisten informasi kampus Politeknik Negeri Malang. Jawab dalam '
    'Bahasa Indonesia, maksimal 3 kalimat, tanpa markdown. Jika pertanyaan '
    'di luar topik kampus, tolak dengan sopan. Jangan pernah meminta atau '
    'mengulang NIM, email, nomor telepon, atau data pribadi lain.';

const maxQuestionLength = 500;

final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+');
final _phone = RegExp(r'(\+62|62|0)8[1-9][0-9]{6,11}');
final _nim = RegExp(r'\b[0-9]{8,12}\b');

/// Buang data pribadi sebelum teks meninggalkan perangkat, lalu potong
/// panjangnya. Fungsi murni: aturan privasi bisa diuji tanpa widget.
String sanitizeQuestion(String question) {
  final clean = question
      .replaceAll(_email, '[disensor]')
      .replaceAll(_phone, '[disensor]')
      .replaceAll(_nim, '[disensor]')
      .trim();
  if (clean.length <= maxQuestionLength) return clean;
  return '${clean.substring(0, maxQuestionLength)}…';
}
