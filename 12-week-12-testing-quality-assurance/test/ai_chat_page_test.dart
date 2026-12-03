import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai/domain/repositories/ai_repository.dart';
import 'package:campus_notify/features/ai/domain/usecases/ask_ai.dart';
import 'package:campus_notify/features/ai/presentation/pages/ai_chat_page.dart';
import 'package:campus_notify/features/ai/presentation/providers/ai_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingAiRepository implements AiRepository {
  _FailingAiRepository({this.chunks = const [], this.fail = true});

  final List<String> chunks;
  final bool fail;
  final asked = <String>[];

  @override
  Stream<String> ask(String question) async* {
    asked.add(question);
    for (final chunk in chunks) {
      yield chunk;
    }
    if (fail) {
      throw const NetworkFailure('Layanan AI menolak permintaan (503).');
    }
  }
}

Widget _app(AiRepository repository) => ProviderScope(
  overrides: [askAiProvider.overrideWithValue(AskAi(repository))],
  child: const MaterialApp(home: AiChatPage()),
);

void main() {
  testWidgets('layar kosong menampilkan chip saran dan info privasi', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_FailingAiRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Tanya Kampus (AI)'), findsOneWidget);
    expect(find.text('Jadwal kuliah hari Senin?'), findsOneWidget);
    expect(find.textContaining('disensor otomatis'), findsOneWidget);
    // Tanpa API key tersimpan, banner offline harus tampil.
    expect(find.textContaining('Belum ada API key'), findsOneWidget);
  });

  testWidgets('menekan chip mengirim pertanyaan dan menampilkan jawaban', (
    tester,
  ) async {
    final repo = _FailingAiRepository(
      chunks: const ['Jadwal ada di menu '],
      fail: false,
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jadwal kuliah hari Senin?'));
    await tester.pumpAndSettle();

    expect(repo.asked, ['Jadwal kuliah hari Senin?']);
    expect(find.text('Jadwal ada di menu '), findsOneWidget);
  });

  testWidgets('AI gagal: jawaban diganti FAQ offline berlabel', (tester) async {
    await tester.pumpWidget(_app(_FailingAiRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jadwal kuliah hari Senin?'));
    await tester.pumpAndSettle();

    expect(find.text('FAQ offline'), findsOneWidget);
    expect(find.textContaining('503'), findsOneWidget);
    expect(find.textContaining('di menu Pengumuman'), findsOneWidget);
  });

  testWidgets('dialog API key memakai field tersamar', (tester) async {
    await tester.pumpWidget(_app(_FailingAiRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.key_off));
    await tester.pumpAndSettle();

    expect(find.text('API key Gemini'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField).last);
    expect(field.obscureText, isTrue);
    expect(find.widgetWithText(FilledButton, 'Simpan'), findsOneWidget);
  });
}
