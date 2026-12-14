import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/storage_keys.dart';

/// Siapa yang sedang login di HP ini.
enum Peran { guru, wali }

class AuthService {
  AuthService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(); // Penyimpanan terenkripsi (Keystore/Keychain) untuk token JWT

  // ===================== Wali Murid =====================

  /// POST /api/wali/login. Gagal -> ApiException (401 pesan generik, 429 bila terlalu sering).
  static Future<void> loginWali(String nisn) async { // Login Wali Murid cukup kirim NISN 10 digit
    final data = await ApiClient.instance.post(
      '/api/wali/login',
      body: {'nisn': nisn}, // Server tidak menyimpan password Wali (hanya terima NISN)
      auth: false, // Login belum punya token
    ) as Map<String, dynamic>;

    await _simpanToken(StorageKeys.waliToken, StorageKeys.waliHabisPada, data); // Simpan token Wali (berlaku 60 menit)
  }

  // ===================== Guru =====================

  /// POST /api/auth/login. Hanya role 'guru' yang boleh masuk lewat aplikasi ini.
  static Future<void> loginGuru(String username, String password) async { // Login Guru lewat aplikasi Mobile
    final data = await ApiClient.instance.post(
      '/api/auth/login',
      body: {'username': username, 'password': password},
      auth: false,
    ) as Map<String, dynamic>;

    final user = data['user'] as Map<String, dynamic>;
    if (user['role'] != 'guru') { // Tolak jika akun Admin mencoba login di Mobile
      // Akun Admin ditolak, token TIDAK disimpan sama sekali.
      throw const ApiException('Aplikasi ini hanya untuk Guru');
    }
    await _simpanToken(StorageKeys.guruToken, StorageKeys.guruHabisPada, data); // Simpan token Guru (berlaku 8 jam)
  }

  /// PUT /api/auth/password. Server menerbitkan token baru (token lama tidak berlaku lagi),
  /// jadi token baru langsung disimpan supaya Guru tidak terlempar ke layar login.
  static Future<void> gantiPasswordGuru(String lama, String baru) async { // Ubah password & langsung ganti token lama dengan token baru
    final data = await ApiClient.instance.put(
      '/api/auth/password',
      body: {'password_lama': lama, 'password_baru': baru},
    ) as Map<String, dynamic>;
    await _simpanToken(StorageKeys.guruToken, StorageKeys.guruHabisPada, data); // Simpan token baru hasil terbitan server
  }

  // ===================== Akun tersimpan (isi otomatis di layar login) =====================

  // Disimpan di secure storage (Keystore/Keychain) dan sengaja TIDAK dihapus oleh keluar(),
  // supaya setelah logout kolom login terisi lagi. Gagal menyimpan tidak boleh menggagalkan login.

  static Future<void> simpanAkunGuru(String username, String password) async {
    try {
      await _storage.write(key: StorageKeys.guruUsernameTersimpan, value: username);
      await _storage.write(key: StorageKeys.guruPasswordTersimpan, value: password);
    } catch (_) {}
  }

  static Future<({String username, String password})?> bacaAkunGuru() async {
    try {
      final u = await _storage.read(key: StorageKeys.guruUsernameTersimpan);
      final p = await _storage.read(key: StorageKeys.guruPasswordTersimpan);
      if (u == null || p == null) return null;
      return (username: u, password: p);
    } catch (_) {
      return null;
    }
  }

  static Future<void> simpanAkunWali(String nisn, String password) async {
    try {
      await _storage.write(key: StorageKeys.waliNisnTersimpan, value: nisn);
      await _storage.write(key: StorageKeys.waliPasswordTersimpan, value: password);
    } catch (_) {}
  }

  static Future<({String nisn, String password})?> bacaAkunWali() async {
    try {
      final n = await _storage.read(key: StorageKeys.waliNisnTersimpan);
      final p = await _storage.read(key: StorageKeys.waliPasswordTersimpan);
      if (n == null || p == null) return null;
      return (nisn: n, password: p);
    } catch (_) {
      return null;
    }
  }

  // ===================== Bersama =====================

  static Future<void> _simpanToken(
    String kunciToken,
    String kunciHabis,
    Map<String, dynamic> data,
  ) async {
    final token = data['token'] as String;
    final expiresIn = (data['expires_in'] as num).toInt();
    // Sisakan 30 detik agar token tidak dipakai tepat saat kedaluwarsa.
    final habis = DateTime.now()
        .add(Duration(seconds: expiresIn > 30 ? expiresIn - 30 : expiresIn));

    await keluar(); // hapus sesi lama supaya hanya ada satu sesi (Guru ATAU Wali)
    await _storage.write(key: kunciToken, value: token);
    await _storage.write(key: kunciHabis, value: habis.toIso8601String());
  }

  /// Token yang masih berlaku, atau null (sekaligus membersihkan yang sudah habis).
  static Future<String?> _bacaToken(String kunciToken, String kunciHabis) async {
    final t = await _storage.read(key: kunciToken);
    if (t == null) return null;
    final habis = DateTime.tryParse(await _storage.read(key: kunciHabis) ?? '');
    if (habis == null || DateTime.now().isAfter(habis)) {
      await _storage.delete(key: kunciToken);
      await _storage.delete(key: kunciHabis);
      return null;
    }
    return t;
  }

  /// Dipakai ApiClient di setiap request: token Wali atau Guru, mana yang ada.
  static Future<String?> token() async =>
      await _bacaToken(StorageKeys.waliToken, StorageKeys.waliHabisPada) ??
      await _bacaToken(StorageKeys.guruToken, StorageKeys.guruHabisPada);

  /// Untuk gerbang awal aplikasi: harus ke Beranda Guru, Beranda Wali, atau Login.
  static Future<Peran?> peran() async {
    if (await _bacaToken(StorageKeys.guruToken, StorageKeys.guruHabisPada) != null) {
      return Peran.guru;
    }
    if (await _bacaToken(StorageKeys.waliToken, StorageKeys.waliHabisPada) != null) {
      return Peran.wali;
    }
    return null;
  }

  static Future<bool> punyaSesi() async => (await token()) != null;

  /// Keluar: hapus token lokal saja. Server tidak mencabut token.
  static Future<void> keluar() async {
    await _storage.delete(key: StorageKeys.waliToken);
    await _storage.delete(key: StorageKeys.waliHabisPada);
    await _storage.delete(key: StorageKeys.guruToken);
    await _storage.delete(key: StorageKeys.guruHabisPada);
    WaliService.hapusCache();
  }
}