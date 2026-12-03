import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/home_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gagal pada percobaan pertama, berhasil pada percobaan berikutnya — persis
/// skenario tombol "Coba lagi" yang ingin diuji.
class _FlakyRepository implements AnnouncementRepository {
  int calls = 0;

  @override
  Future<AnnouncementPage> fetchPage({
    required int page,
    required int pageSize,
  }) async {
    calls++;
    if (calls == 1) {
      return (
        announcements: const <Announcement>[],
        hasMore: false,
        failure: const NetworkFailure('Server pengumuman tidak merespons'),
      );
    }
    return (
      announcements: [
        Announcement(
          id: '1',
          title: 'Pulih setelah coba lagi',
          body: 'isi',
          publishedAt: DateTime(2026, 10, 20),
        ),
      ],
      hasMore: false,
      failure: null,
    );
  }
}

void main() {
  testWidgets('error menampilkan pesan domain dan tombol coba lagi', (
    tester,
  ) async {
    final repo = _FlakyRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [announcementRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server pengumuman tidak merespons'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Coba lagi'), findsOneWidget);
    expect(find.text('Pulih setelah coba lagi'), findsNothing);
  });

  testWidgets('menekan coba lagi memuat ulang dan menampilkan data', (
    tester,
  ) async {
    final repo = _FlakyRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [announcementRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Coba lagi'));
    await tester.pumpAndSettle();

    expect(repo.calls, 2);
    expect(find.text('Pulih setelah coba lagi'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Coba lagi'), findsNothing);
  });
}
