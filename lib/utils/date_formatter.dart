class DateFormatter {  // utilitas pemformatan tanggal ke format API dan tampilan Bahasa Indonesia
  DateFormatter._();

  static const _hari = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
  ];

  static const _hariSingkat = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  static const _bulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  /// Daftar nama hari singkat Bahasa Indonesia (Sen..Min).
  static List<String> get daftarHariSingkat => _hariSingkat;

  /// Daftar nama bulan Bahasa Indonesia.
  static List<String> get daftarBulan => _bulan;

  /// Nama hari untuk weekday 1..7 dalam Bahasa Indonesia.
  static String namaHari(int weekday) => _hari[(weekday - 1).clamp(0, 6)];

  /// Nama bulan untuk month 1..12 dalam Bahasa Indonesia.
  static String namaBulan(int month) => _bulan[(month - 1).clamp(0, 11)];

  /// Ubah kunci hari API ('senin'..'minggu') ke nama hari kapital ('Senin'..'Minggu').
  static String labelHariDariApi(String hariApi) {
    final idx = _hari.indexWhere((h) => h.toLowerCase() == hariApi.toLowerCase());
    return idx < 0 ? hariApi : _hari[idx];
  }

  /// "2026-10-05" (format tanggal yang dipakai API)
  static String iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// "senin", "selasa", ... (huruf kecil, sesuai nilai `hari` di API)
  static String hariApi(DateTime d) => _hari[d.weekday - 1].toLowerCase();

  /// "Desember 2026"
  static String bulanTahun(DateTime d) => '${namaBulan(d.month)} ${d.year}';

  /// "Selasa, 10 Desember 2026"
  static String lengkap(DateTime d) =>
      '${namaHari(d.weekday)}, ${d.day} ${namaBulan(d.month)} ${d.year}';

  /// "10 Desember 2026"
  static String tanggalBulanTahun(DateTime d) =>
      '${d.day} ${namaBulan(d.month)} ${d.year}';
}
