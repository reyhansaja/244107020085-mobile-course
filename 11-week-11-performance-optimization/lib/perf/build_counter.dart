import 'package:flutter/foundation.dart';

/// Instrumentasi pengukuran: berapa kali sebuah widget dibangun.
///
/// ponytail: satu map global + `hit()` di awal `build`. Hanya aktif di
/// debug/profile (`kReleaseMode` = no-op), jadi nol biaya di rilis. Hapus
/// file ini kalau profiling sudah tidak dipakai.
class BuildCounter {
  const BuildCounter._();

  static final Map<String, int> counts = <String, int>{};

  static bool get enabled => !kReleaseMode;

  static void hit(String name) {
    if (!enabled) return;
    counts[name] = (counts[name] ?? 0) + 1;
  }

  static int of(String name) => counts[name] ?? 0;

  static void reset() => counts.clear();

  /// Satu baris siap dicetak ke console (tertangkap lewat `console.log`).
  static String report() {
    final parts = counts.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join(' ');
    return 'PERF $parts';
  }
}
