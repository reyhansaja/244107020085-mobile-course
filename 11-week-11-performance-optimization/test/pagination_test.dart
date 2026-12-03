import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _PagedRepository implements AnnouncementRepository {
  _PagedRepository(this.total);

  final int total;
  final List<int> requestedPages = [];

  @override
  Future<AnnouncementPage> fetchPage({
    required int page,
    required int pageSize,
  }) async {
    requestedPages.add(page);
    final start = (page - 1) * pageSize;
    if (start >= total) {
      return (
        announcements: const <Announcement>[],
        hasMore: false,
        failure: null,
      );
    }
    final end = (start + pageSize).clamp(0, total);
    return (
      announcements: [
        for (var i = start; i < end; i++)
          Announcement(
            id: '$i',
            title: 'Judul $i',
            body: 'isi',
            publishedAt: DateTime(2026, 10, 26).subtract(Duration(hours: i)),
          ),
      ],
      hasMore: end < total,
      failure: null,
    );
  }
}

void main() {
  test('halaman pertama saja dimuat saat paint pertama', () async {
    final repo = _PagedRepository(45);
    final container = ProviderContainer(
      overrides: [announcementRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final state = await container.read(announcementsProvider.future);

    expect(state.items, hasLength(announcementPageSize));
    expect(state.hasMore, isTrue);
    expect(repo.requestedPages, [1]);
  });

  test('loadMore menambah halaman sampai hasMore=false', () async {
    final repo = _PagedRepository(45);
    final container = ProviderContainer(
      overrides: [announcementRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await container.read(announcementsProvider.future);
    final notifier = container.read(announcementsProvider.notifier);

    await notifier.loadMore();
    expect(container.read(announcementsProvider).value!.items, hasLength(40));

    await notifier.loadMore();
    final state = container.read(announcementsProvider).value!;
    expect(state.items, hasLength(45));
    expect(state.hasMore, isFalse);
    expect(repo.requestedPages, [1, 2, 3]);
  });

  test('loadMore tidak jalan lagi setelah data habis', () async {
    final repo = _PagedRepository(20);
    final container = ProviderContainer(
      overrides: [announcementRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await container.read(announcementsProvider.future);
    final notifier = container.read(announcementsProvider.notifier);

    await notifier.loadMore();

    expect(repo.requestedPages, [1]);
    expect(container.read(announcementsProvider).value!.hasMore, isFalse);
  });

  test('view terfilter tidak memuat ulang data', () async {
    final repo = _PagedRepository(45);
    final container = ProviderContainer(
      overrides: [announcementRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await container.read(announcementsProvider.future);

    container.read(searchQueryProvider.notifier).set('judul 1');

    expect(container.read(announcementsViewProvider).items, isNotEmpty);
    expect(repo.requestedPages, [1]);
  });
}
