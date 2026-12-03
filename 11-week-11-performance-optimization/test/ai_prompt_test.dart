import 'package:campus_notify/features/ai/domain/usecases/prompt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('system prompt membatasi bahasa, panjang, dan data pribadi', () {
    expect(systemPrompt, contains('Bahasa Indonesia'));
    expect(systemPrompt, contains('maksimal 3 kalimat'));
    expect(systemPrompt, contains('data pribadi'));
  });

  test('email, nomor HP, dan NIM disensor sebelum dikirim', () {
    final clean = sanitizeQuestion(
      'NIM 244107020085, email reyhan@student.polinema.ac.id, '
      'HP 081234567890, jadwal ujian?',
    );
    expect(clean, isNot(contains('244107020085')));
    expect(clean, isNot(contains('reyhan@student.polinema.ac.id')));
    expect(clean, isNot(contains('081234567890')));
    expect(clean, contains('[disensor]'));
    expect(clean, contains('jadwal ujian?'));
  });

  test('pertanyaan panjang dipotong di batas aman', () {
    final clean = sanitizeQuestion('a' * 900);
    expect(clean.length, lessThanOrEqualTo(maxQuestionLength + 1));
  });

  test('spasi di tepi dibuang', () {
    expect(sanitizeQuestion('   jadwal kuliah  '), 'jadwal kuliah');
  });
}
