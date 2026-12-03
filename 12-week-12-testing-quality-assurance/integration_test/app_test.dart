import 'package:campus_notify/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Satu alur utama, dari aplikasi kosong sampai detail pengumuman:
/// login → daftar → cari → buka detail → kembali.
///
/// Dijalankan di perangkat/emulator/Chrome+chromedriver:
///   flutter test integration_test/app_test.dart -d chrome
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login lalu cari dan buka pengumuman', (tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 1. Layar login.
    expect(find.text('Campus Notification App'), findsOneWidget);

    // 2. Isi kredensial mock lalu masuk.
    await tester.enterText(find.byType(TextFormField).at(0), 'a@b.c');
    await tester.enterText(find.byType(TextFormField).at(1), 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // 3. Beranda tampil dengan daftar.
    expect(find.text('Pengumuman Kampus'), findsOneWidget);
    expect(find.textContaining('#1'), findsWidgets);

    // 4. Cari: query yang cocok menyisakan item, query asing memunculkan empty state.
    await tester.enterText(
      find.widgetWithText(TextField, 'Cari judul pengumuman'),
      'beasiswa',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('beasiswa'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari judul pengumuman'),
      'zzz-tidak-ada',
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Tidak ada pengumuman yang cocok'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari judul pengumuman'),
      '',
    );
    await tester.pumpAndSettle();

    // 5. Buka detail dari kartu pertama, lalu kembali.
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(find.text('Detail Pengumuman'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Pengumuman Kampus'), findsOneWidget);
  });
}
