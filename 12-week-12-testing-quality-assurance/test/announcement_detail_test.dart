import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_page.dart'
    as detail;
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedRepository implements AnnouncementRepository {
  _FixedRepository(this.items);

  final List<Announcement> items;

  @override
  Future<AnnouncementPage> fetchPage({
    required int page,
    required int pageSize,
  }) async => (
    announcements: page == 1 ? items : const <Announcement>[],
    hasMore: false,
    failure: null,
  );
}

Announcement _item(String id) => Announcement(
  id: id,
  title: 'Judul $id',
  body: 'Isi pengumuman $id',
  publishedAt: DateTime(2026, 10, 20),
);

Widget _app(String id) => ProviderScope(
  overrides: [
    announcementRepositoryProvider.overrideWithValue(
      _FixedRepository([_item('1'), _item('2')]),
    ),
  ],
  child: MaterialApp(home: detail.AnnouncementPage(id: id)),
);

void main() {
  testWidgets('detail menampilkan judul dan isi yang cocok', (tester) async {
    await tester.pumpWidget(_app('2'));
    await tester.pumpAndSettle();

    expect(find.text('Judul 2'), findsOneWidget);
    expect(find.text('Isi pengumuman 2'), findsOneWidget);
  });

  testWidgets('id yang tidak ada memberi pesan jelas, bukan layar kosong', (
    tester,
  ) async {
    await tester.pumpWidget(_app('99'));
    await tester.pumpAndSettle();

    expect(find.textContaining('tidak ditemukan'), findsOneWidget);
  });
}
