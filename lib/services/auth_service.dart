import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/storage_keys.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Siapa yang sedang login di HP ini.
enum Peran { guru, wali }

/// Hasil pengecekan batas percobaan login gagal.
class StatusGagalLogin {
  final int percobaan;
  final bool terkunci;
  final int sisaDetik;
  const StatusGagalLogin({
    required this.percobaan,
    required this.terkunci,
    required this.sisaDetik,
  });
}

/// Hasil klasifikasi pesan kesalahan login yang ramah dan spesifik.
class InfoErrorLogin {
  final String judul;
  final String pesan;
  final JenisNotifikasi jenis;
  final bool hitungGagal;
  const InfoErrorLogin({
    required this.judul,
    required this.pesan,
    required this.jenis,
    this.hitungGagal = true,
  });
}

class AuthService {
  AuthService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const int maksPercobaanLogin = 5;
  static const int durasiKunciDetik = 60;

  // ===================== Pembatas 5x Percobaan Login =====================

  static (String, String) _kunciGagal(Peran peran) => peran == Peran.guru
      ? (StorageKeys.gagalLoginGuru, StorageKeys.kunciLoginGuruSampai)
      : (StorageKeys.gagalLoginWali, StorageKeys.kunciLoginWaliSampai);

  /// Sisa detik penguncian login (0 bila tidak terkunci).
  static Future<int> sisaDetikKunci(Peran peran) async {
    try {
      final (kGagal, kKunci) = _kunciGagal(peran);
      final raw = await _storage.read(key: kKunci);
      if (raw == null || raw.isEmpty) return 0;
      final sampai = DateTime.tryParse(raw);
      if (sampai == null) return 0;
      final sisa = sampai.difference(DateTime.now()).inSeconds;
      if (sisa <= 0) {
        await _storage.delete(key: kGagal);
        await _storage.delete(key: kKunci);
        return 0;
      }
      return sisa;
    } catch (_) {
      return 0;
    }
  }

  /// Catat satu percobaan login gagal. Pada percobaan ke-5, kunci sementara selama 60 detik.
  static Future<StatusGagalLogin> catatGagalLogin(Peran peran) async {
    try {
      final (kGagal, kKunci) = _kunciGagal(peran);
      final sekarang = int.tryParse(await _storage.read(key: kGagal) ?? '0') ?? 0;
      final baru = sekarang + 1;
      if (baru >= maksPercobaanLogin) {
        final sampai = DateTime.now().add(const Duration(seconds: durasiKunciDetik));
        await _storage.write(key: kGagal, value: '$baru');
        await _storage.write(key: kKunci, value: sampai.toIso8601String());
        return const StatusGagalLogin(
          percobaan: maksPercobaanLogin,
          terkunci: true,
          sisaDetik: durasiKunciDetik,
        );
      }
      await _storage.write(key: kGagal, value: '$baru');
      return StatusGagalLogin(percobaan: baru, terkunci: false, sisaDetik: 0);
    } catch (_) {
      return const StatusGagalLogin(percobaan: 1, terkunci: false, sisaDetik: 0);
    }
  }

  /// Reset hitungan gagal login setelah berhasil masuk.
  static Future<void> resetGagalLogin(Peran peran) async {
    try {
      final (kGagal, kKunci) = _kunciGagal(peran);
      await _storage.delete(key: kGagal);
      await _storage.delete(key: kKunci);
    } catch (_) {}
  }

  // ===================== Klasifikasi Pesan Error Login =====================

  /// Deteksi kesalahan login Guru (akun dinonaktifkan, NIP/kata sandi tidak sesuai, rate limit).
  static InfoErrorLogin klasifikasiErrorLoginGuru(Object e) {
    if (e is ApiException) {
      final gabung =
          '${e.message} ${e.code ?? ''} ${e.data?['status'] ?? ''} ${e.errors.values.join(' ')}'
              .toLowerCase();

      // 1. Akun guru sudah dinonaktifkan
      if (gabung.contains('nonaktif') ||
          gabung.contains('non-aktif') ||
          gabung.contains('tidak aktif') ||
          gabung.contains('dinonaktifkan') ||
          gabung.contains('inactive') ||
          gabung.contains('deactivated') ||
          gabung.contains('suspended') ||
          gabung.contains('disabled') ||
          e.statusCode == 403 &&
              !gabung.contains('hanya untuk guru')) {
        return InfoErrorLogin(
          judul: tr('Akun Guru Dinonaktifkan', 'Teacher Account Deactivated'),
          pesan: tr(
            'Akun guru Anda telah dinonaktifkan oleh admin sekolah. Silakan hubungi pihak sekolah untuk pengaktifan kembali.',
            'Your teacher account has been deactivated by the school admin. Please contact the school.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 2. Role bukan guru (mis. Admin)
      if (gabung.contains('hanya untuk guru')) {
        return InfoErrorLogin(
          judul: tr('Akses Ditolak', 'Access Denied'),
          pesan: tr(
            'Aplikasi mobile ini hanya dapat digunakan oleh akun Guru.',
            'This mobile app is only available for Teacher accounts.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 3. Rate limit dari server (429)
      if (e.statusCode == 429) {
        return InfoErrorLogin(
          judul: tr('Terlalu Banyak Percobaan', 'Too Many Attempts'),
          pesan: tr(
            'Anda telah berulang kali salah memasukkan data login. Silakan tunggu beberapa saat sebelum mencoba lagi.',
            'You have repeatedly entered wrong credentials. Please wait a moment before trying again.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 4. NIP/Username atau kata sandi tidak serasi (401 / 422 / 404)
      if (e.statusCode == 401 ||
          e.statusCode == 404 ||
          gabung.contains('salah') ||
          gabung.contains('tidak ditemukan') ||
          gabung.contains('invalid') ||
          gabung.contains('credentials')) {
        return InfoErrorLogin(
          judul: tr('Data Masuk Tidak Sesuai', 'Invalid Credentials'),
          pesan: tr(
            'NIP/Username atau kata sandi tidak serasi. Periksa kembali dan pastikan huruf besar/kecil sudah benar.',
            'NIP/Username or password does not match. Please double-check your input.',
          ),
          jenis: JenisNotifikasi.gagal,
        );
      }

      // Gangguan jaringan (tidak dihitung sebagai kesalahan input)
      if (e.statusCode == null) {
        return InfoErrorLogin(
          judul: tr('Koneksi Bermasalah', 'Connection Error'),
          pesan: e.message,
          jenis: JenisNotifikasi.gagal,
          hitungGagal: false,
        );
      }

      return InfoErrorLogin(
        judul: tr('Gagal Masuk', 'Sign In Failed'),
        pesan: e.message,
        jenis: JenisNotifikasi.gagal,
      );
    }

    return InfoErrorLogin(
      judul: tr('Gagal Masuk', 'Sign In Failed'),
      pesan: pesanDariError(e),
      jenis: JenisNotifikasi.gagal,
      hitungGagal: false,
    );
  }

  /// Deteksi kesalahan login Siswa/Wali (siswa baru, lulus, pindah, NISN/kata sandi salah).
  static InfoErrorLogin klasifikasiErrorLoginWali(Object e) {
    if (e is ApiException) {
      final statusSiswa =
          '${e.data?['status_siswa'] ?? e.data?['status'] ?? e.code ?? ''}'.toLowerCase();
      final gabung =
          '${e.message} $statusSiswa ${e.errors.values.join(' ')}'.toLowerCase();

      // 1. Siswa sudah lulus / alumni
      if (gabung.contains('lulus') ||
          gabung.contains('alumni') ||
          gabung.contains('graduated')) {
        return InfoErrorLogin(
          judul: tr('Siswa Sudah Lulus', 'Student Graduated'),
          pesan: tr(
            'NISN ini terdaftar sebagai siswa yang sudah lulus. Akses akun siswa/wali telah ditutup.',
            'This NISN belongs to a graduated student. Account access has been closed.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 2. Siswa sudah pindah / mutasi / keluar
      if (gabung.contains('pindah') ||
          gabung.contains('mutasi') ||
          gabung.contains('keluar') ||
          gabung.contains('transferred')) {
        return InfoErrorLogin(
          judul: tr('Siswa Sudah Pindah', 'Student Transferred'),
          pesan: tr(
            'NISN ini terdaftar sebagai siswa yang sudah pindah sekolah. Akses hanya berlaku untuk siswa aktif.',
            'This NISN belongs to a transferred student. Access is only available for active students.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 3. Siswa baru / belum aktif / belum punya kelas
      if (gabung.contains('siswa baru') ||
          gabung.contains('baru') ||
          gabung.contains('belum aktif') ||
          gabung.contains('belum ditempatkan') ||
          gabung.contains('belum memiliki kelas') ||
          gabung.contains('calon') ||
          gabung.contains('pending')) {
        return InfoErrorLogin(
          judul: tr('Siswa Baru Belum Aktif', 'New Student Not Active Yet'),
          pesan: tr(
            'NISN terdaftar sebagai siswa baru dan belum diaktifkan di kelas. Hubungi admin sekolah untuk aktivasi.',
            'This NISN is registered as a new student and is not yet assigned to an active class. Please contact school admin.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 4. Siswa tidak aktif secara umum
      if (gabung.contains('nonaktif') ||
          gabung.contains('tidak aktif') ||
          gabung.contains('dinonaktifkan') ||
          e.statusCode == 403) {
        return InfoErrorLogin(
          judul: tr('Akun Siswa Tidak Aktif', 'Student Account Inactive'),
          pesan: tr(
            'NISN ini bukan siswa aktif (kemungkinan siswa baru, lulus, atau pindah). Hubungi pihak sekolah untuk verifikasi.',
            'This NISN is not an active student (possibly new, graduated, or transferred). Please contact the school.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 5. Rate limit 429
      if (e.statusCode == 429) {
        return InfoErrorLogin(
          judul: tr('Terlalu Banyak Percobaan', 'Too Many Attempts'),
          pesan: tr(
            'Anda telah berulang kali salah memasukkan NISN/kata sandi. Tunggu beberapa saat lalu coba kembali.',
            'You have repeatedly entered wrong NISN/password. Please wait a moment and try again.',
          ),
          jenis: JenisNotifikasi.peringatan,
          hitungGagal: false,
        );
      }

      // 6. NISN tidak terdaftar / tidak cocok (401/404)
      if (e.statusCode == 401 || e.statusCode == 404) {
        return InfoErrorLogin(
          judul: tr('NISN Tidak Terdaftar / Tidak Aktif', 'NISN Not Found or Inactive'),
          pesan: tr(
            'NISN tidak ditemukan pada daftar siswa aktif. Pastikan NISN benar dan bukan siswa baru, lulus, atau pindah.',
            'NISN was not found among active students. Please verify the NISN is correct and the student is active.',
          ),
          jenis: JenisNotifikasi.gagal,
        );
      }

      if (e.statusCode == null) {
        return InfoErrorLogin(
          judul: tr('Koneksi Bermasalah', 'Connection Error'),
          pesan: e.message,
          jenis: JenisNotifikasi.gagal,
          hitungGagal: false,
        );
      }

      return InfoErrorLogin(
        judul: tr('Gagal Masuk', 'Sign In Failed'),
        pesan: e.message,
        jenis: JenisNotifikasi.gagal,
      );
    }

    return InfoErrorLogin(
      judul: tr('Gagal Masuk', 'Sign In Failed'),
      pesan: pesanDariError(e),
      jenis: JenisNotifikasi.gagal,
      hitungGagal: false,
    );
  }

  // ===================== Wali Murid =====================

  /// POST /api/wali/login.
  static Future<void> loginWali(String nisn) async {
    final data = await ApiClient.instance.post(
      '/api/wali/login',
      body: {'nisn': nisn},
      auth: false,
    ) as Map<String, dynamic>;

    // Bila backend menyertakan status siswa di payload, pastikan hanya siswa aktif yang masuk.
    final siswa = data['siswa'] is Map<String, dynamic>
        ? data['siswa'] as Map<String, dynamic>
        : null;
    final statusSiswa = '${siswa?['status'] ?? data['status_siswa'] ?? ''}'.toLowerCase();
    if (statusSiswa.isNotEmpty && statusSiswa != 'aktif') {
      throw ApiException(
        'Status siswa: $statusSiswa',
        statusCode: 403,
        code: statusSiswa,
        data: {'status_siswa': statusSiswa},
      );
    }

    await _simpanToken(StorageKeys.waliToken, StorageKeys.waliHabisPada, data);
    await resetGagalLogin(Peran.wali);
  }

  // ===================== Guru =====================

  /// POST /api/auth/login. Hanya role 'guru' aktif yang boleh masuk lewat aplikasi ini.
  static Future<void> loginGuru(String username, String password) async {
    final data = await ApiClient.instance.post(
      '/api/auth/login',
      body: {'username': username, 'password': password},
      auth: false,
    ) as Map<String, dynamic>;

    final user = data['user'] as Map<String, dynamic>;
    final statusUser = '${user['status'] ?? ''}'.toLowerCase();
    final aktifFlag = user['is_active'] ?? user['aktif'];
    if (statusUser == 'nonaktif' ||
        statusUser == 'tidak_aktif' ||
        statusUser == 'inactive' ||
        aktifFlag == false ||
        aktifFlag == 0) {
      throw const ApiException(
        'Akun guru dinonaktifkan.',
        statusCode: 403,
        code: 'nonaktif',
      );
    }
    if (user['role'] != 'guru') {
      throw const ApiException('Aplikasi ini hanya untuk Guru', statusCode: 403);
    }
    await _simpanToken(StorageKeys.guruToken, StorageKeys.guruHabisPada, data);
    await resetGagalLogin(Peran.guru);
  }

  /// PUT /api/auth/password. Simpan token baru sekaligus perbarui kata sandi tersimpan.
  static Future<void> gantiPasswordGuru(String lama, String baru) async {
    final data = await ApiClient.instance.put(
      '/api/auth/password',
      body: {'password_lama': lama, 'password_baru': baru},
    ) as Map<String, dynamic>;
    await _simpanToken(StorageKeys.guruToken, StorageKeys.guruHabisPada, data);
    // Sinkronkan kata sandi baru ke penyimpanan autofill bila akun pernah diingat.
    try {
      final tersimpan = await _storage.read(key: StorageKeys.guruUsernameTersimpan);
      if (tersimpan != null && tersimpan.isNotEmpty) {
        await _storage.write(key: StorageKeys.guruPasswordTersimpan, value: baru);
      }
    } catch (_) {}
  }

  // ===================== Akun tersimpan (isi otomatis di layar login) =====================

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
    final habis = DateTime.now()
        .add(Duration(seconds: expiresIn > 30 ? expiresIn - 30 : expiresIn));

    await keluar();
    await _storage.write(key: kunciToken, value: token);
    await _storage.write(key: kunciHabis, value: habis.toIso8601String());
  }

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

  static Future<String?> token() async =>
      await _bacaToken(StorageKeys.waliToken, StorageKeys.waliHabisPada) ??
      await _bacaToken(StorageKeys.guruToken, StorageKeys.guruHabisPada);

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

  static Future<void> keluar() async {
    await _storage.delete(key: StorageKeys.waliToken);
    await _storage.delete(key: StorageKeys.waliHabisPada);
    await _storage.delete(key: StorageKeys.guruToken);
    await _storage.delete(key: StorageKeys.guruHabisPada);
    WaliService.hapusCache();
  }
}
