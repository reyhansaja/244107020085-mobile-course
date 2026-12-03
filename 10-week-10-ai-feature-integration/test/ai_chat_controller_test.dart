import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai/domain/repositories/ai_repository.dart';
import 'package:campus_notify/features/ai/domain/usecases/ai_quota.dart';
import 'package:campus_notify/features/ai/domain/usecases/ask_ai.dart';
import 'package:campus_notify/features/ai/domain/usecases/offline_fallback.dart';
import 'package:campus_notify/features/ai/presentation/providers/ai_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAiRepository implements AiRepository {
  _FakeAiRepository({this.chunks = const [], this.error});

  final List<String> chunks;
  final Object? error;
  final asked = <String>[];

  @override
  Stream<String> ask(String question) async* {
    asked.add(question);
    for (final chunk in chunks) {
      yield chunk;
    }
    if (error != null) throw error!;
  }
}

ProviderContainer _container(AiRepository repository) {
  final container = ProviderContainer(
    overrides: [askAiProvider.overrideWithValue(AskAi(repository))],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('chunk streaming diakumulasi ke satu gelembung assistant', () async {
    final repository = _FakeAiRepository(
      chunks: const ['Jadwal ', 'kuliah ', 'ada di Pengumuman.'],
    );
    final container = _container(repository);

    await container.read(aiChatProvider.notifier).ask('jadwal?');
    final state = container.read(aiChatProvider);

    expect(state.messages, hasLength(2));
    expect(state.messages.first.text, 'jadwal?');
    expect(state.messages.last.text, 'Jadwal kuliah ada di Pengumuman.');
    expect(state.messages.last.isOffline, isFalse);
    expect(state.streaming, isFalse);
    expect(state.usedToday, 1);
  });

  test('pertanyaan disensor sebelum keluar dari perangkat', () async {
    final repository = _FakeAiRepository(chunks: const ['ok']);
    final container = _container(repository);

    await container
        .read(aiChatProvider.notifier)
        .ask('NIM 244107020085 jadwal?');

    expect(repository.asked.single, isNot(contains('244107020085')));
  });

  test('AI gagal: fallback FAQ offline + notice, bukan layar error', () async {
    final repository = _FakeAiRepository(
      error: const NetworkFailure('Layanan AI menolak permintaan (503).'),
    );
    final container = _container(repository);

    await container.read(aiChatProvider.notifier).ask('cara ambil ktm');
    final state = container.read(aiChatProvider);

    expect(state.messages.last.isOffline, isTrue);
    expect(state.messages.last.text, offlineAnswer('cara ambil ktm'));
    expect(state.notice, contains('503'));
    expect(state.streaming, isFalse);
  });

  test('kuota harian menahan request berikutnya', () async {
    final repository = _FakeAiRepository(chunks: const ['ok']);
    final container = _container(repository);
    final notifier = container.read(aiChatProvider.notifier);

    for (var i = 0; i < dailyLimit; i++) {
      await notifier.ask('pertanyaan $i');
    }
    final before = container.read(aiChatProvider).messages.length;
    await notifier.ask('pertanyaan kelebihan');
    final state = container.read(aiChatProvider);

    expect(state.usedToday, dailyLimit);
    expect(state.messages, hasLength(before));
    expect(state.notice, contains('Kuota'));
  });
}
