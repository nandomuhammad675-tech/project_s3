import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/storage_keys.dart';

/// Siapa yang sedang login di HP ini.
enum Peran { guru, wali }  // peran pengguna yang sedang masuk

class AuthService {  // layanan autentikasi, sesi token, dan penyimpanan akun
  AuthService._();  // cegah instansiasi karena semua method statis

  static const FlutterSecureStorage _storage = FlutterSecureStorage();  // penyimpanan aman terenkripsi untuk token dan kredensial

  // ===================== Wali Murid =====================

  /// POST /api/wali/login. Gagal -> ApiException (401 pesan generik, 429 bila terlalu sering).
  static Future<void> loginWali(String nisn) async {  // proses login wali murid menggunakan NISN
    final data = await ApiClient.instance.post(  // kirim NISN ke endpoint login wali
      '/api/wali/login',
      body: {'nisn': nisn},
      auth: false,
    ) as Map<String, dynamic>;

    await _simpanToken(StorageKeys.waliToken, StorageKeys.waliHabisPada, data);  // simpan token sesi wali ke penyimpanan aman
  }

  // ===================== Guru =====================

  /// POST /api/auth/login. Hanya role 'guru' yang boleh masuk lewat aplikasi ini.
  static Future<void> loginGuru(String username, String password) async {  // proses login guru dengan username dan password
    final data = await ApiClient.instance.post(  // kirim kredensial guru ke server
      '/api/auth/login',
      body: {'username': username, 'password': password},
      auth: false,
    ) as Map<String, dynamic>;

    final user = data['user'] as Map<String, dynamic>;  // ambil data profil pengguna dari respons
    if (user['role'] != 'guru') {  // tolak akun selain peran guru
      // Akun Admin ditolak, token TIDAK disimpan sama sekali.
      throw const ApiException('Aplikasi ini hanya untuk Guru');  // hentikan login dan beri tahu pengguna
    }
    await _simpanToken(StorageKeys.guruToken, StorageKeys.guruHabisPada, data);  // simpan token sesi guru ke penyimpanan aman
  }

  /// PUT /api/auth/password. Server menerbitkan token baru (token lama tidak berlaku lagi),
  /// jadi token baru langsung disimpan supaya Guru tidak terlempar ke layar login.
  static Future<void> gantiPasswordGuru(String lama, String baru) async {  // ubah password guru dan perbarui token
    final data = await ApiClient.instance.put(  // kirim password lama dan baru ke server
      '/api/auth/password',
      body: {'password_lama': lama, 'password_baru': baru},
    ) as Map<String, dynamic>;
    await _simpanToken(StorageKeys.guruToken, StorageKeys.guruHabisPada, data);  // simpan token baru hasil pergantian password
  }

  // ===================== Akun tersimpan (isi otomatis di layar login) =====================

  // Disimpan di secure storage (Keystore/Keychain) dan sengaja TIDAK dihapus oleh keluar(),
  // supaya setelah logout kolom login terisi lagi. Gagal menyimpan tidak boleh menggagalkan login.

  static Future<void> simpanAkunGuru(String username, String password) async {  // simpan kredensial guru untuk isi otomatis
    try {  // tulis kredensial tanpa menggagalkan alur login
      await _storage.write(key: StorageKeys.guruUsernameTersimpan, value: username);  // simpan username guru di secure storage
      await _storage.write(key: StorageKeys.guruPasswordTersimpan, value: password);  // simpan password guru di secure storage
    } catch (_) {}  // abaikan error penyimpanan lokal
  }

  static Future<({String username, String password})?> bacaAkunGuru() async {  // baca kredensial guru yang tersimpan
    try {  // baca data dari secure storage secara aman
      final u = await _storage.read(key: StorageKeys.guruUsernameTersimpan);  // ambil username tersimpan
      final p = await _storage.read(key: StorageKeys.guruPasswordTersimpan);  // ambil password tersimpan
      if (u == null || p == null) return null;  // kembalikan null jika salah satu kosong
      return (username: u, password: p);  // kembalikan pasangan kredensial guru
    } catch (_) {  // tangani kegagalan membaca secure storage
      return null;  // anggap tidak ada akun tersimpan
    }
  }

  static Future<void> simpanAkunWali(String nisn, String password) async {  // simpan kredensial wali untuk isi otomatis
    try {  // tulis data tanpa mengganggu proses login
      await _storage.write(key: StorageKeys.waliNisnTersimpan, value: nisn);  // simpan NISN wali di secure storage
      await _storage.write(key: StorageKeys.waliPasswordTersimpan, value: password);  // simpan password wali di secure storage
    } catch (_) {}  // abaikan error penyimpanan lokal
  }

  static Future<({String nisn, String password})?> bacaAkunWali() async {  // baca kredensial wali yang tersimpan
    try {  // baca data dari secure storage secara aman
      final n = await _storage.read(key: StorageKeys.waliNisnTersimpan);  // ambil NISN tersimpan
      final p = await _storage.read(key: StorageKeys.waliPasswordTersimpan);  // ambil password tersimpan
      if (n == null || p == null) return null;  // kembalikan null jika data belum lengkap
      return (nisn: n, password: p);  // kembalikan pasangan kredensial wali
    } catch (_) {  // tangani kegagalan membaca secure storage
      return null;  // anggap tidak ada akun tersimpan
    }
  }

  // ===================== Bersama =====================

  static Future<void> _simpanToken(  // simpan token baru beserta waktu kedaluwarsanya
    String kunciToken,
    String kunciHabis,
    Map<String, dynamic> data,
  ) async {
    final token = data['token'] as String;  // ambil string token JWT dari respons
    final expiresIn = (data['expires_in'] as num).toInt();  // ambil masa berlaku token dalam detik
    // Sisakan 30 detik agar token tidak dipakai tepat saat kedaluwarsa.
    final habis = DateTime.now()  // hitung waktu kedaluwarsa dengan margin aman
        .add(Duration(seconds: expiresIn > 30 ? expiresIn - 30 : expiresIn));

    await keluar(); // hapus sesi lama supaya hanya ada satu sesi (Guru ATAU Wali)
    await _storage.write(key: kunciToken, value: token);  // tulis token baru ke penyimpanan aman
    await _storage.write(key: kunciHabis, value: habis.toIso8601String());  // tulis waktu habis token dalam format ISO
  }

  /// Token yang masih berlaku, atau null (sekaligus membersihkan yang sudah habis).
  static Future<String?> _bacaToken(String kunciToken, String kunciHabis) async {  // baca token sekaligus cek masa berlakunya
    final t = await _storage.read(key: kunciToken);  // ambil nilai token tersimpan
    if (t == null) return null;  // langsung keluar jika belum ada token
    final habis = DateTime.tryParse(await _storage.read(key: kunciHabis) ?? '');  // urai waktu kedaluwarsa token
    if (habis == null || DateTime.now().isAfter(habis)) {  // bersihkan token jika sudah kedaluwarsa
      await _storage.delete(key: kunciToken);  // hapus token yang tidak valid
      await _storage.delete(key: kunciHabis);  // hapus catatan waktu kedaluwarsa
      return null;  // anggap sesi sudah berakhir
    }
    return t;  // kembalikan token yang masih aktif
  }

  /// Dipakai ApiClient di setiap request: token Wali atau Guru, mana yang ada.
  static Future<String?> token() async =>  // ambil token aktif wali atau guru
      await _bacaToken(StorageKeys.waliToken, StorageKeys.waliHabisPada) ??
      await _bacaToken(StorageKeys.guruToken, StorageKeys.guruHabisPada);

  /// Untuk gerbang awal aplikasi: harus ke Beranda Guru, Beranda Wali, atau Login.
  static Future<Peran?> peran() async {  // tentukan peran pengguna dari token yang aktif
    if (await _bacaToken(StorageKeys.guruToken, StorageKeys.guruHabisPada) != null) {  // cek apakah sesi guru aktif
      return Peran.guru;  // arahkan sebagai pengguna guru
    }
    if (await _bacaToken(StorageKeys.waliToken, StorageKeys.waliHabisPada) != null) {  // cek apakah sesi wali aktif
      return Peran.wali;  // arahkan sebagai pengguna wali
    }
    return null;  // belum ada sesi aktif
  }

  static Future<bool> punyaSesi() async => (await token()) != null;  // cek apakah pengguna sedang login

  /// Keluar: hapus token lokal saja. Server tidak mencabut token.
  static Future<void> keluar() async {  // hapus seluruh token sesi dan cache lokal
    await _storage.delete(key: StorageKeys.waliToken);  // hapus token sesi wali
    await _storage.delete(key: StorageKeys.waliHabisPada);  // hapus waktu kedaluwarsa wali
    await _storage.delete(key: StorageKeys.guruToken);  // hapus token sesi guru
    await _storage.delete(key: StorageKeys.guruHabisPada);  // hapus waktu kedaluwarsa guru
    WaliService.hapusCache();  // bersihkan cache profil siswa wali
  }
}