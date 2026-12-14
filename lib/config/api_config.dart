class ApiConfig { // Konfigurasi alamat server untuk aplikasi Mobile Flutter
  ApiConfig._(); // Constructor private (class ini hanya berisi konstanta static)

  static const String baseUrl = String.fromEnvironment( // Alamat Backend REST API (bisa di-override lewat --dart-define)
    'API_BASE_URL', // Nama variabel build
        defaultValue: 'https://sdnegerikedungsarisatu.pbltifnganjuk.com/backend/public', // URL default server produksi
  );

  /// Alamat website (foto/gambar disajikan dari sini, bukan dari folder backend).
  static const String siteUrl = String.fromEnvironment( // Alamat Website Publik untuk memuat aset gambar
    'SITE_URL', // Nama variabel build
    defaultValue: 'https://sdnegerikedungsarisatu.pbltifnganjuk.com', // URL default website
  );

  static const Duration timeout = Duration(seconds: 20); // Batas waktu tunggu request HTTP (20 detik)
}