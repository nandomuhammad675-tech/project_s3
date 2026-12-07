import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/models/disiplin_model.dart';
import 'package:si_kesa/models/nilai_model.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/services/api_client.dart';

/// Endpoint Wali Murid (read-only). Scope siswa selalu dari token di server.
class WaliService {  // layanan API data siswa untuk sisi wali murid
  WaliService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API
  static Future<SiswaModel>? _profil;  // cache Future profil siswa selama sesi

  static void hapusCache() => _profil = null;  // kosongkan cache profil saat logout

  /// GET /api/wali/siswa. Hasil disimpan selama sesi agar tiap layar tidak memanggil ulang.
  static Future<SiswaModel> profil({bool refresh = false}) {  // ambil profil siswa dengan dukungan cache
    if (refresh || _profil == null) {  // muat ulang bila diminta atau cache masih kosong
      _profil = _profilDenganReset();  // simpan Future request ke cache
    }
    return _profil!;  // kembalikan hasil profil dari cache
  }

  static Future<SiswaModel> _profilDenganReset() async {  // ambil profil dari server dan reset cache jika gagal
    try {  // jalankan request profil siswa
      final d = await _api.get('/api/wali/siswa');  // minta data biodata siswa dari server
      return _urai<SiswaModel>(() => SiswaModel.fromJson(d as Map<String, dynamic>));  // konversi JSON menjadi model siswa
    } catch (_) {  // bersihkan cache jika permintaan gagal
      _profil = null; // kegagalan tidak boleh tersimpan di cache
      rethrow;  // teruskan error asli ke pemanggil
    }
  }

  /// GET /api/wali/nilai. Tanpa [semester]: kedua semester pada tahun ajaran aktif.
  static Future<NilaiResult> nilai({String? semester}) async {  // ambil rekap nilai siswa untuk wali
    final d = await _api.get('/api/wali/nilai', query: {'semester': semester});  // minta daftar nilai siswa dari server
    return _urai<NilaiResult>(() => NilaiResult.fromJson(d as Map<String, dynamic>));  // urai JSON menjadi hasil nilai
  }

  /// GET /api/wali/absensi. [bulan] berformat YYYY-MM.
  static Future<AbsensiResult> absensi({String? semester, String? bulan}) async {  // ambil riwayat absensi siswa untuk wali
    final d = await _api.get('/api/wali/absensi', query: {'semester': semester, 'bulan': bulan});  // minta data kehadiran siswa dari server
    return _urai<AbsensiResult>(() => AbsensiResult.fromJson(d as Map<String, dynamic>));  // urai JSON menjadi hasil absensi
  }

  /// GET /api/wali/disiplin. [bulan] berformat YYYY-MM.
  static Future<DisiplinResult> disiplin({String? bulan}) async {  // ambil catatan kedisiplinan siswa untuk wali
    final d = await _api.get('/api/wali/disiplin', query: {'bulan': bulan});  // minta catatan disiplin siswa dari server
    return _urai<DisiplinResult>(() => DisiplinResult.fromJson(d as Map<String, dynamic>));  // urai JSON menjadi hasil disiplin
  }

  static T _urai<T>(T Function() f) {  // bungkus parsing JSON agar error lebih ramah
    try {  // jalankan fungsi pengurai model
      return f();  // kembalikan hasil parsing bila sukses
    } catch (_) {  // tangkap error jika format respons berubah
      throw const ApiException('Data dari server tidak dapat dibaca.');  // lempar pesan error ramah ke UI
    }
  }
}
