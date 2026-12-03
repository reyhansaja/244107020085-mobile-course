import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../perf/build_counter.dart';
import '../../../../routes.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../notifications/presentation/providers/push_providers.dart';
import '../../domain/entities/announcement.dart';
import '../providers/announcement_providers.dart';

/// Halaman beranda. Tidak ada `ref.watch` di level halaman: tiap bagian punya
/// consumer sendiri, jadi mengetik di kolom cari tidak membangun ulang app bar
/// maupun kartu status.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    BuildCounter.hit('home');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengumuman Kampus'),
        actions: const [_AiChatButton(), _LogoutButton()],
      ),
      body: Column(
        children: const [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _PushStatusCard(),
          ),
          _SearchField(),
          Expanded(child: _AnnouncementList()),
        ],
      ),
    );
  }
}

class _AiChatButton extends StatelessWidget {
  const _AiChatButton();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Tanya Kampus (AI)',
    onPressed: () => context.push(AppRoutes.aiChat),
    icon: const Icon(Icons.auto_awesome),
  );
}

class _LogoutButton extends ConsumerWidget {
  const _LogoutButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: 'Logout',
    onPressed: () => ref.read(authStateProvider.notifier).logout(),
    icon: const Icon(Icons.logout),
  );
}

/// Kolom cari tidak me-watch query: ia hanya menulis. Karena itu widget ini
/// tidak pernah rebuild saat user mengetik.
class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: TextField(
      controller: _controller,
      onChanged: (value) => ref.read(searchQueryProvider.notifier).set(value),
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        hintText: 'Cari judul pengumuman',
        border: OutlineInputBorder(),
        isDense: true,
      ),
    ),
  );
}

class _AnnouncementList extends ConsumerStatefulWidget {
  const _AnnouncementList();

  @override
  ConsumerState<_AnnouncementList> createState() => _AnnouncementListState();
}

class _AnnouncementListState extends ConsumerState<_AnnouncementList> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Ambang 400 px: halaman berikutnya diminta sebelum user menyentuh dasar.
  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    final remaining =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    if (remaining < 400) ref.read(announcementsProvider.notifier).loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(announcementsProvider);

    return state.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(announcementErrorMessage(error)),
            TextButton(
              onPressed: () => ref.invalidate(announcementsProvider),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
      data: (data) {
        final view = ref.watch(announcementsViewProvider);
        if (view.items.isEmpty) {
          return Center(
            child: Text(
              view.query.trim().isEmpty
                  ? 'Belum ada pengumuman.'
                  : 'Tidak ada pengumuman yang cocok dengan "${view.query}".',
            ),
          );
        }
        final showLoader = view.hasMore;
        return ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          // prototypeItem: semua kartu tingginya sama, jadi sliver tidak perlu
          // mengukur tiap item saat scroll (layout lebih murah).
          prototypeItem: _AnnouncementCard(
            item: Announcement(
              id: '0',
              title: 'prototipe',
              body: 'prototipe',
              publishedAt: DateTime(2026),
            ),
            onTap: () {},
          ),
          // Hanya item yang terlihat yang dibangun; sisa daftar tidak pernah
          // dibuat sebagai widget.
          itemCount: view.items.length + (showLoader ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= view.items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final item = view.items[index];
            return _AnnouncementCard(
              item: item,
              onTap: () => context.push(AppRoutes.announcementDetail(item.id)),
            );
          },
        );
      },
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.item, required this.onTap});

  final Announcement item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    BuildCounter.hit('card');
    return Card(
      child: ListTile(
        title: Text(item.title),
        subtitle: Text(item.body),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _PushStatusCard extends ConsumerWidget {
  const _PushStatusCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(deviceTokenProvider);
    final status = ref.watch(deviceStatusProvider);
    final pushEnabled = ref.watch(pushRepositoryProvider).enabled;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pushEnabled ? 'FCM aktif' : 'FCM belum dikonfigurasi (mode mock)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('Token: ${_mask(token)}'),
            Text('Status token: $status'),
            const SizedBox(height: 8),
            const Text(
              'Klik pengumuman = simulasi payload notification + '
              'data {route: /pengumuman/:id}.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  /// Token tidak pernah ditampilkan penuh.
  static String _mask(String? token) {
    if (token == null || token.isEmpty) return '- (belum ada)';
    if (token.length <= 12) return '${token.substring(0, 4)}…';
    return '${token.substring(0, 6)}…${token.substring(token.length - 4)}';
  }
}
