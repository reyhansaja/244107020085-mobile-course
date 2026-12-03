/// Kuota request harian per user. Fungsi murni supaya aturan biaya bisa
/// diuji tanpa jam sistem: pemanggil yang menyuplai `now`.
///
/// ponytail: counter hanya di memori (reset saat app ditutup). Cukup untuk
/// demo; pindahkan ke penyimpanan persisten saat kuota menyangkut tagihan.
const dailyLimit = 20;

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool canAsk({
  required int usedToday,
  required DateTime lastResetAt,
  required DateTime now,
  int limit = dailyLimit,
}) => sameDay(lastResetAt, now) ? usedToday < limit : true;

int usedAfterAsk({
  required int usedToday,
  required DateTime lastResetAt,
  required DateTime now,
}) => sameDay(lastResetAt, now) ? usedToday + 1 : 1;
