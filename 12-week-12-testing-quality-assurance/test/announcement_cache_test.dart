import 'package:campus_notify/features/announcements/data/repositories/announcement_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('halaman yang sudah diambil disajikan dari cache', () async {
    final repo = AnnouncementRepositoryImpl(
      api: const MockAnnouncementApi(latency: Duration.zero),
    );
    MockAnnouncementApi.requestCount = 0;

    final first = await repo.fetchPage(page: 1, pageSize: 20);
    final second = await repo.fetchPage(page: 1, pageSize: 20);

    expect(MockAnnouncementApi.requestCount, 1);
    expect(
      second.announcements.map((a) => a.id),
      first.announcements.map((a) => a.id),
    );
  });

  test('halaman terakhir menandai hasMore=false', () async {
    final repo = AnnouncementRepositoryImpl(
      api: const MockAnnouncementApi(total: 25, latency: Duration.zero),
    );

    final page1 = await repo.fetchPage(page: 1, pageSize: 20);
    final page2 = await repo.fetchPage(page: 2, pageSize: 20);

    expect(page1.announcements, hasLength(20));
    expect(page1.hasMore, isTrue);
    expect(page2.announcements, hasLength(5));
    expect(page2.hasMore, isFalse);
  });
}
