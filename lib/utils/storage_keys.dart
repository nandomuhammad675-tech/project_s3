class StorageKeys {  // kumpulan kunci penyimpanan lokal SharedPreferences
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
}
