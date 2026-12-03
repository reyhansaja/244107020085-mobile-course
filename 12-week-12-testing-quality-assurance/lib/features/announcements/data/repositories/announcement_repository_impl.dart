import '../../../../core/failures.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';

/// Sumber data tiruan dengan latensi jaringan buatan. 240 pengumuman supaya
/// daftar cukup panjang untuk mengukur jank (3 item tidak akan pernah jank).
/// Deterministik: id, tanggal, dan isi hanya bergantung pada indeks.
class MockAnnouncementApi {
  const MockAnnouncementApi({this.total = 240, this.latency = _defaultLatency});

  static const _defaultLatency = Duration(milliseconds: 120);

  final int total;
  final Duration latency;

  /// Jumlah request yang benar-benar "keluar" — dipakai untuk membuktikan
  /// cache bekerja (tidak naik saat halaman disajikan dari cache).
  static int requestCount = 0;

  static const _topics = [
    'Jadwal kuliah berubah',
    'Praktikum minggu ini',
    'Batas unggah tugas',
    'Pengumuman beasiswa',
    'Maintenance SIAKAD',
    'Seminar nasional',
    'Perubahan ruang ujian',
    'Kuota KRS dibuka',
  ];

  static const _bodies = [
    'Kelas Mobile pindah ke Ruang A2 jam 13.00 mulai pekan depan.',
    'Bawa laptop dan akun Firebase. Kuota Spark cukup, tanpa kartu kredit.',
    'Unggah paling lambat Minggu 23.59 ke repository portfolio.',
    'Syarat umum: IPK minimal 3.0 dan tidak sedang cuti akademik.',
    'Layanan SIAKAD tidak tersedia Sabtu 22.00-23.00 untuk pemeliharaan.',
    'Terbuka untuk seluruh mahasiswa, sertifikat disediakan.',
    'Cek ulang jadwal di menu ujian, ruang bisa berubah mendadak.',
    'Kuota per kelas 40 mahasiswa, diambil otomatis lewat SIAKAD.',
  ];

  Future<List<Announcement>> fetch({
    required int page,
    required int pageSize,
  }) async {
    requestCount++;
    await Future<void>.delayed(latency);
    final start = (page - 1) * pageSize;
    if (start >= total) return const [];
    final end = (start + pageSize).clamp(0, total);
    return [
      for (var i = start; i < end; i++)
        Announcement(
          id: '${i + 1}',
          title: '${_topics[i % _topics.length]} #${i + 1}',
          body: _bodies[i % _bodies.length],
          publishedAt: DateTime(2026, 10, 26).subtract(Duration(hours: i * 3)),
        ),
    ];
  }
}

/// Cache halaman di memori: halaman yang pernah diambil disajikan tanpa
/// request ulang (stale-while-revalidate sederhana, tanpa TTL karena data
/// codelab statis).
class AnnouncementRepositoryImpl implements AnnouncementRepository {
  AnnouncementRepositoryImpl({MockAnnouncementApi? api})
    : _api = api ?? const MockAnnouncementApi();

  final MockAnnouncementApi _api;
  final Map<int, List<Announcement>> _cache = {};

  @override
  Future<AnnouncementPage> fetchPage({
    required int page,
    required int pageSize,
  }) async {
    final cached = _cache[page];
    if (cached != null) {
      return (
        announcements: cached,
        hasMore: cached.length == pageSize,
        failure: null,
      );
    }
    try {
      final items = await _api.fetch(page: page, pageSize: pageSize);
      _cache[page] = items;
      return (
        announcements: items,
        hasMore: items.length == pageSize,
        failure: null,
      );
    } catch (e) {
      return (
        announcements: const <Announcement>[],
        hasMore: false,
        failure: LocalFailure('Gagal membaca pengumuman: $e'),
      );
    }
  }
}
