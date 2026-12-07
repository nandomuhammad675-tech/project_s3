class DateFormatter {  // utilitas pemformatan tanggal ke format API dan tampilan
  DateFormatter._();  // konstruktor privat karena semua metode statis

  static const _hari = [  // daftar nama hari dalam bahasa Indonesia
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
  ];

  static const _bulan = [  // daftar nama bulan dalam bahasa Indonesia
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];
  /// "2026-10-05" (format tanggal yang dipakai API)
  static String iso(DateTime d) =>  // ubah tanggal ke format ISO YYYY-MM-DD
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// "senin", "selasa", ... (huruf kecil, sama dengan nilai `hari` di API)
  static String hariApi(DateTime d) => _hari[d.weekday - 1].toLowerCase();  // ambil nama hari huruf kecil untuk parameter API
  
  /// "September 2026"
  static String bulanTahun(DateTime d) => '${_bulan[d.month - 1]} ${d.year}';  // format tanggal menjadi nama bulan dan tahun

  /// "Selasa, 15 September 2026"
  static String lengkap(DateTime d) =>  // format tanggal lengkap beserta nama hari
      '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';
}