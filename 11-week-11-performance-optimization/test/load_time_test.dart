import 'package:campus_notify/features/announcements/data/repositories/announcement_repository_impl.dart';
import 'package:campus_notify/features/announcements/domain/usecases/get_announcements.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bukan micro-benchmark: ini mengukur jalur muat yang sebenarnya dengan
/// latensi tiruan 120 ms/request, untuk membuktikan pagination memotong waktu
/// paint pertama (bukan sekadar "terasa lebih cepat").
void main() {
  const latency = Duration(milliseconds: 120);

  test('paint pertama: 1 halaman vs seluruh 240 item', () async {
    // Baseline: ambil semua halaman berurutan sebelum menampilkan apa pun.
    final baselineRepo = AnnouncementRepositoryImpl(
      api: const MockAnnouncementApi(latency: latency),
    );
    final baseline = GetAnnouncements(baselineRepo);
    final baselineWatch = Stopwatch()..start();
    for (var page = 1; ; page++) {
      final result = await baseline(page: page, pageSize: 20);
      if (!result.hasMore) break;
    }
    baselineWatch.stop();

    // Sesudah: hanya halaman pertama yang ditunggu.
    final pagedRepo = AnnouncementRepositoryImpl(
      api: const MockAnnouncementApi(latency: latency),
    );
    final paged = GetAnnouncements(pagedRepo);
    final pagedWatch = Stopwatch()..start();
    final first = await paged(page: 1, pageSize: 20);
    pagedWatch.stop();

    expect(first.announcements, hasLength(20));
    expect(first.hasMore, isTrue);
    // ignore: avoid_print — angka ini yang dilaporkan di docs/performance-report.md
    print(
      'MUAT baseline(all 240)=${baselineWatch.elapsedMilliseconds}ms '
      'paged(page 1)=${pagedWatch.elapsedMilliseconds}ms',
    );
    // 12 halaman berurutan × 120 ms ≈ 1,4 s; satu halaman ≈ 0,12 s.
    expect(baselineWatch.elapsedMilliseconds, greaterThan(1200));
    expect(pagedWatch.elapsedMilliseconds, lessThan(400));
  });
}
