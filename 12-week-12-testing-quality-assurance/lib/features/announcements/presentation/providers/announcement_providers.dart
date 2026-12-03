import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failures.dart';
import '../../data/repositories/announcement_repository_impl.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../../domain/usecases/get_announcements.dart';
import '../../domain/usecases/search_announcements.dart';

const announcementPageSize = 20;

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  return AnnouncementRepositoryImpl();
});

final getAnnouncementsProvider = Provider<GetAnnouncements>((ref) {
  return GetAnnouncements(ref.watch(announcementRepositoryProvider));
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

/// State daftar: item yang sudah dimuat + penanda masih ada halaman berikut.
class AnnouncementsState {
  const AnnouncementsState({
    this.items = const [],
    this.hasMore = true,
    this.loadingMore = false,
  });

  final List<Announcement> items;
  final bool hasMore;
  final bool loadingMore;

  AnnouncementsState copyWith({
    List<Announcement>? items,
    bool? hasMore,
    bool? loadingMore,
  }) => AnnouncementsState(
    items: items ?? this.items,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

/// Memuat satu halaman per kali. Halaman pertama cukup untuk paint pertama;
/// sisanya menyusul saat user menggulir (lazy loading).
class AnnouncementsNotifier extends AsyncNotifier<AnnouncementsState> {
  int _nextPage = 1;

  @override
  Future<AnnouncementsState> build() async {
    _nextPage = 1;
    return _fetchPage(const AnnouncementsState());
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    state = AsyncData(await _fetchPage(current));
  }

  Future<AnnouncementsState> _fetchPage(AnnouncementsState current) async {
    final result = await ref
        .read(getAnnouncementsProvider)
        .call(page: _nextPage, pageSize: announcementPageSize);
    final failure = result.failure;
    if (failure != null) {
      if (current.items.isEmpty) throw failure;
      return current.copyWith(loadingMore: false, hasMore: false);
    }
    _nextPage++;
    return AnnouncementsState(
      items: [...current.items, ...result.announcements],
      hasMore: result.hasMore,
      loadingMore: false,
    );
  }
}

final announcementsProvider =
    AsyncNotifierProvider<AnnouncementsNotifier, AnnouncementsState>(
      AnnouncementsNotifier.new,
      // Riverpod 3 mengulang provider yang gagal secara otomatis. Di sini
      // sengaja dimatikan: pemulihan harus lewat tombol "Coba lagi", supaya
      // kegagalan terlihat oleh user dan request tidak berlipat diam-diam.
      retry: (_, _) => null,
    );

/// Satu nilai turunan untuk daftar: item tersaring + status pagination.
typedef AnnouncementsView = ({
  List<Announcement> items,
  bool hasMore,
  bool loadingMore,
  String query,
});

final announcementsViewProvider = Provider<AnnouncementsView>((ref) {
  final query = ref.watch(searchQueryProvider);
  final state = ref.watch(announcementsProvider).value;
  return (
    items: filterAnnouncements(state?.items ?? const [], query),
    hasMore: state?.hasMore ?? false,
    loadingMore: state?.loadingMore ?? false,
    query: query,
  );
});

/// Jumlah item saja — dipakai widget yang hanya perlu tahu "ada data baru".
final announcementCountProvider = Provider<int>(
  (ref) => ref.watch(announcementsProvider).value?.items.length ?? 0,
);

String announcementErrorMessage(Object? error) {
  if (error is Failure) return error.message;
  return 'Gagal memuat pengumuman.';
}
