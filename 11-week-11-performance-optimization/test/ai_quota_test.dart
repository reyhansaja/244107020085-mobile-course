import 'package:campus_notify/features/ai/domain/usecases/ai_quota.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 10, 26, 10);

  test('masih boleh bertanya di bawah batas', () {
    expect(canAsk(usedToday: 19, lastResetAt: today, now: today), isTrue);
  });

  test('batas harian menolak request ke-21', () {
    expect(canAsk(usedToday: 20, lastResetAt: today, now: today), isFalse);
  });

  test('hari baru mereset kuota', () {
    final tomorrow = DateTime(2026, 10, 27, 8);
    expect(canAsk(usedToday: 20, lastResetAt: today, now: tomorrow), isTrue);
    expect(usedAfterAsk(usedToday: 20, lastResetAt: today, now: tomorrow), 1);
  });

  test('hitung naik satu di hari yang sama', () {
    expect(usedAfterAsk(usedToday: 3, lastResetAt: today, now: today), 4);
  });
}
