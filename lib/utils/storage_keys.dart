class StorageKeys {  // kumpulan kunci penyimpanan lokal terenkripsi
  StorageKeys._();  // konstruktor privat agar kelas tidak diinstansiasi

  static const String waliToken = 'wali_token';  // kunci token autentikasi wali murid
  static const String waliHabisPada = 'wali_habis_pada';  // kunci waktu kedaluwarsa token wali
  static const String guruToken = 'guru_token';  // kunci token autentikasi guru
  static const String guruHabisPada = 'guru_habis_pada';  // kunci waktu kedaluwarsa token guru

  // Akun yang diingat untuk isi otomatis di layar login (TIDAK ikut terhapus saat logout).
  static const String guruUsernameTersimpan = 'guru_username_tersimpan';  // kunci username guru untuk fitur ingat saya
  static const String guruPasswordTersimpan = 'guru_password_tersimpan';  // kunci password guru untuk fitur ingat saya
  static const String waliNisnTersimpan = 'wali_nisn_tersimpan';  // kunci NISN wali untuk fitur ingat saya
  static const String waliPasswordTersimpan = 'wali_password_tersimpan';  // kunci password wali untuk fitur ingat saya

  // Pembatas percobaan login salah (maksimal 5 kali sebelum jeda)
  static const String gagalLoginGuru = 'gagal_login_guru';  // jumlah percobaan login guru gagal
  static const String kunciLoginGuruSampai = 'kunci_login_guru_sampai';  // batas waktu kunci login guru
  static const String gagalLoginWali = 'gagal_login_wali';  // jumlah percobaan login wali gagal
  static const String kunciLoginWaliSampai = 'kunci_login_wali_sampai';  // batas waktu kunci login wali

  // Pusat notifikasi aplikasi per peran
  static const String notifikasiGuru = 'notifikasi_app_guru';  // riwayat notifikasi in-app guru
  static const String notifikasiWali = 'notifikasi_app_wali';  // riwayat notifikasi in-app siswa/wali
}
