import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failures.dart';
import '../../data/ai_api_client.dart';
import '../../data/ai_repository_impl.dart';
import '../../data/api_key_store.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/usecases/ai_quota.dart';
import '../../domain/usecases/ask_ai.dart';
import '../../domain/usecases/offline_fallback.dart';

final apiKeyStoreProvider = Provider<ApiKeyStore>((ref) => ApiKeyStore());

final aiApiClientProvider = Provider<AiApiClient>((ref) => AiApiClient());

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  return AiRepositoryImpl(
    keyStore: ref.watch(apiKeyStoreProvider),
    client: ref.watch(aiApiClientProvider),
  );
});

final askAiProvider = Provider<AskAi>((ref) {
  return AskAi(ref.watch(aiRepositoryProvider));
});

/// Status API key untuk UI. Nilai key sendiri tidak pernah dikirim ke widget,
/// hanya ada/tidak ada.
final apiKeyStatusProvider = AsyncNotifierProvider<ApiKeyNotifier, bool>(
  ApiKeyNotifier.new,
);

class ApiKeyNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final key = await ref.watch(apiKeyStoreProvider).read();
    return key != null && key.isNotEmpty;
  }

  Future<void> save(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return;
    await ref.read(apiKeyStoreProvider).write(trimmed);
    state = const AsyncData(true);
  }

  Future<void> clear() async {
    await ref.read(apiKeyStoreProvider).delete();
    state = const AsyncData(false);
  }
}

class AiChatState {
  const AiChatState({
    this.messages = const [],
    this.streaming = false,
    this.usedToday = 0,
    this.lastResetAt,
    this.notice = '',
  });

  final List<ChatMessage> messages;
  final bool streaming;
  final int usedToday;
  final DateTime? lastResetAt;

  /// Satu baris info di atas daftar pesan (kuota habis, AI gagal, dst).
  final String notice;

  AiChatState copyWith({
    List<ChatMessage>? messages,
    bool? streaming,
    int? usedToday,
    DateTime? lastResetAt,
    String? notice,
  }) => AiChatState(
    messages: messages ?? this.messages,
    streaming: streaming ?? this.streaming,
    usedToday: usedToday ?? this.usedToday,
    lastResetAt: lastResetAt ?? this.lastResetAt,
    notice: notice ?? this.notice,
  );
}

final aiChatProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);

/// Satu-satunya tempat yang menggabungkan kuota, streaming, dan fallback.
class AiChatNotifier extends Notifier<AiChatState> {
  @override
  AiChatState build() => const AiChatState();

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || state.streaming) return;

    final now = DateTime.now();
    final lastReset = state.lastResetAt ?? now;
    if (!canAsk(usedToday: state.usedToday, lastResetAt: lastReset, now: now)) {
      state = state.copyWith(
        notice: 'Kuota $dailyLimit request/hari habis. Coba lagi besok.',
      );
      return;
    }

    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(role: ChatRole.user, text: text),
        const ChatMessage(role: ChatRole.assistant, text: ''),
      ],
      streaming: true,
      notice: '',
      lastResetAt: now,
    );

    final buffer = StringBuffer();
    try {
      await for (final chunk in ref.read(askAiProvider).call(text)) {
        buffer.write(chunk);
        state = state.copyWith(
          messages: _replaceLast(state.messages, buffer.toString()),
        );
      }
      if (buffer.isEmpty) {
        throw const NetworkFailure('Jawaban kosong dari layanan AI.');
      }
      state = state.copyWith(
        messages: _replaceLast(state.messages, buffer.toString()),
        streaming: false,
        usedToday: usedAfterAsk(
          usedToday: state.usedToday,
          lastResetAt: lastReset,
          now: now,
        ),
      );
    } catch (error) {
      final reason = error is Failure ? error.message : 'Gagal memanggil AI.';
      state = state.copyWith(
        messages: _replaceLast(
          state.messages,
          offlineAnswer(text),
          isOffline: true,
        ),
        streaming: false,
        usedToday: usedAfterAsk(
          usedToday: state.usedToday,
          lastResetAt: lastReset,
          now: now,
        ),
        notice: '$reason Jawaban di bawah diambil dari FAQ offline.',
      );
    }
  }

  void clear() => state = const AiChatState();

  static List<ChatMessage> _replaceLast(
    List<ChatMessage> messages,
    String text, {
    bool isOffline = false,
  }) => [
    ...messages.sublist(0, messages.length - 1),
    messages.last.copyWith(text: text, isOffline: isOffline),
  ];
}
