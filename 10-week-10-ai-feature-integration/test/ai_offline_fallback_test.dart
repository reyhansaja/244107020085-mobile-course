import 'package:campus_notify/features/ai/domain/usecases/offline_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kata kunci cocok tanpa peduli huruf besar/kecil', () {
    expect(offlineAnswer('JADWAL kuliah hari Senin?'), contains('Pengumuman'));
    expect(offlineAnswer('cara ambil ktm'), contains('Bagian Akademik'));
  });

  test('pertanyaan di luar FAQ dapat jawaban jujur, bukan karangan', () {
    final answer = offlineAnswer('Berapa harga tiket konser?');
    expect(answer, contains('belum ada di FAQ offline'));
  });
}
