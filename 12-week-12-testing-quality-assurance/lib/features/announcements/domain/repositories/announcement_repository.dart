import '../../../../core/failures.dart';
import '../entities/announcement.dart';

/// Satu halaman pengumuman. `hasMore` menentukan apakah `loadMore` masih
/// berguna; UI tidak menebak dari panjang list.
typedef AnnouncementPage = ({
  List<Announcement> announcements,
  bool hasMore,
  Failure? failure,
});

abstract class AnnouncementRepository {
  Future<AnnouncementPage> fetchPage({
    required int page,
    required int pageSize,
  });
}
