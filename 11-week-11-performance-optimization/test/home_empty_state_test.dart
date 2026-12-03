import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/home_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository palsu: satu item, satu halaman. Dipakai supaya widget test
/// tidak menyentuh latensi jaringan tiruan.
class _OneItemRepository implements AnnouncementRepository {
  @override
  Future<AnnouncementPage> fetchPage({
    required int page,
    required int pageSize,
  }) async => (
    announcements: [
      Announcement(
        id: '1',
        title: 'Jadwal kuliah berubah',
        body: 'isi',
        publishedAt: DateTime(2026, 10, 1),
      ),
    ],
    hasMore: false,
    failure: null,
  );
}

Widget _app() => ProviderScope(
  overrides: [
    announcementRepositoryProvider.overrideWithValue(_OneItemRepository()),
  ],
  child: const MaterialApp(home: HomePage()),
);

void main() {
  testWidgets('empty state muncul saat query tidak cocok', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'zzz-tak-ada');
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Tidak ada pengumuman yang cocok'),
      findsOneWidget,
    );
    expect(find.text('Jadwal kuliah berubah'), findsNothing);
  });

  testWidgets('daftar tampil saat query cocok', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'JADWAL');
    await tester.pumpAndSettle();

    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);
  });
}
