import '../entities/announcement.dart';
import '../repositories/announcement_repository.dart';

/// Aturan bisnis per halaman: pengumuman selalu urut terbaru dan judul kosong
/// dibuang. Tidak bergantung pada widget maupun sumber data.
class GetAnnouncements {
  const GetAnnouncements(this._repository);

  final AnnouncementRepository _repository;

  Future<AnnouncementPage> call({
    required int page,
    required int pageSize,
  }) async {
    final result = await _repository.fetchPage(page: page, pageSize: pageSize);
    if (result.failure != null) {
      return (
        announcements: const <Announcement>[],
        hasMore: false,
        failure: result.failure,
      );
    }
    final items =
        result.announcements
            .where((item) => item.title.trim().isNotEmpty)
            .toList()
          ..sort((a, b) {
            final byDate = b.publishedAt.compareTo(a.publishedAt);
            // Tie-break: List.sort tidak stabil, tanpa ini urutan item
            // ber-timestamp sama bisa berubah antarbuild.
            return byDate != 0 ? byDate : a.id.compareTo(b.id);
          });
    return (announcements: items, hasMore: result.hasMore, failure: null);
  }
}
