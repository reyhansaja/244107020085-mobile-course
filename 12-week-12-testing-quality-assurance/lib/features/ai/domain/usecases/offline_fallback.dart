/// Jawaban lokal saat AI tidak bisa dipakai (tanpa key, kuota habis, atau
/// jaringan gagal). Data FAQ statis: satu sumber, tanpa request.
const _faq = <String, String>{
  'jadwal':
      'Jadwal kuliah dan perubahan ruang diumumkan di menu Pengumuman. '
      'Cek juga grup kelas untuk perubahan mendadak.',
  'ktm':
      'KTM diambil di Bagian Akademik dengan membawa KHS terakhir dan '
      'pas foto 3x4. Prosesnya 3 hari kerja.',
  'wifi':
      'Akun wifi kampus memakai NIM dan kata sandi SIAKAD. Jika gagal '
      'login, reset di helpdesk lantai 1 gedung A.',
  'beasiswa':
      'Pendaftaran beasiswa dibuka awal semester lewat menu Beasiswa di '
      'SIAKAD. Syarat umum: IPK minimal 3.0 dan tidak sedang cuti.',
  'tugas':
      'Batas unggah tugas mengikuti kontrak kuliah tiap mata kuliah; '
      'biasanya Minggu 23.59 di repository portfolio.',
};

/// Pencocokan kata kunci sederhana, case-insensitive. Fungsi murni.
String offlineAnswer(String question) {
  final q = question.toLowerCase();
  for (final entry in _faq.entries) {
    if (q.contains(entry.key)) return entry.value;
  }
  return 'Layanan AI sedang tidak tersedia dan pertanyaan ini belum ada di '
      'FAQ offline. Hubungi admin akademik atau coba lagi nanti.';
}
