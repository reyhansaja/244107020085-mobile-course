import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chat_message.dart';
import '../../domain/usecases/ai_quota.dart';
import '../providers/ai_providers.dart';

/// Chat kampus dengan streaming + fallback offline. Widget hanya membaca
/// state; semua aturan (kuota, sensor, fallback) ada di domain/provider.
class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  static const _suggestions = [
    'Jadwal kuliah hari Senin?',
    'Bagaimana cara ambil KTM?',
    'Kenapa wifi kampus tidak bisa login?',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty) return;
    _controller.clear();
    ref.read(aiChatProvider.notifier).ask(text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(aiChatProvider);
    final hasKey = ref.watch(apiKeyStatusProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tanya Kampus (AI)'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '${state.usedToday}/$dailyLimit',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
          IconButton(
            tooltip: hasKey ? 'API key tersimpan' : 'Atur API key',
            onPressed: () => _showKeyDialog(context, ref),
            icon: Icon(hasKey ? Icons.key : Icons.key_off),
          ),
          IconButton(
            tooltip: 'Bersihkan percakapan',
            onPressed: () => ref.read(aiChatProvider.notifier).clear(),
            icon: const Icon(Icons.delete_sweep),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!hasKey) const _KeyHint(),
          if (state.notice.isNotEmpty) _Notice(text: state.notice),
          Expanded(
            child: state.messages.isEmpty
                ? _EmptyState(suggestions: _suggestions, onPick: _send)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: state.messages.length,
                    itemBuilder: (context, index) => _Bubble(
                      message: state.messages[index],
                      streaming:
                          state.streaming && index == state.messages.length - 1,
                    ),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Tanya jadwal, KTM, wifi…',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: state.streaming ? null : () => _send(),
                    icon: const Icon(Icons.send),
                    tooltip: 'Kirim',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showKeyDialog(BuildContext context, WidgetRef ref) async {
    final input = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('API key Gemini'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Key disimpan di secure storage perangkat dan tidak pernah '
              'ditampilkan lagi setelah disimpan.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: input,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'API key',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(apiKeyStatusProvider.notifier).clear();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Hapus'),
          ),
          FilledButton(
            onPressed: () async {
              await ref.read(apiKeyStatusProvider.notifier).save(input.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    input.dispose();
  }
}

class _KeyHint extends StatelessWidget {
  const _KeyHint();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: Theme.of(context).colorScheme.secondaryContainer,
    padding: const EdgeInsets.all(12),
    child: const Text(
      'Belum ada API key: jawaban diambil dari FAQ offline. '
      'Ketuk ikon kunci untuk mengaktifkan AI.',
      style: TextStyle(fontSize: 12),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: Theme.of(context).colorScheme.errorContainer,
    padding: const EdgeInsets.all(12),
    child: Text(text, style: const TextStyle(fontSize: 12)),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.suggestions, required this.onPick});

  final List<String> suggestions;
  final void Function(String) onPick;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        'Tanya apa saja soal kampus. Pertanyaan dikirim tanpa NIM, email, '
        'atau nomor telepon (disensor otomatis).',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 16),
      for (final suggestion in suggestions)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ActionChip(
            label: Text(suggestion),
            onPressed: () => onPick(suggestion),
          ),
        ),
    ],
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.streaming});

  final ChatMessage message;
  final bool streaming;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    final scheme = Theme.of(context).colorScheme;
    final text = message.text.isEmpty && streaming ? '…' : message.text;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser
              ? scheme.primaryContainer
              : message.isOffline
              ? scheme.surfaceContainerHighest
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.isOffline)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'FAQ offline',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            Text(text),
          ],
        ),
      ),
    );
  }
}
