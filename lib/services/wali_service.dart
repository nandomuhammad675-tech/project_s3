import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/models/disiplin_model.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/models/nilai_model.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/models/wali_piket_model.dart';
import 'package:si_kesa/services/api_client.dart';

/// Endpoint Wali Murid (read-only). Scope siswa selalu dari token di server.
class WaliService {
  WaliService._();

  static final ApiClient _api = ApiClient.instance;
  static Future<SiswaModel>? _profil;

  static void hapusCache() => _profil = null;

  /// GET /api/wali/siswa (termasuk status absensi hari ini).
  static Future<SiswaModel> profil({bool refresh = false}) {
    if (refresh || _profil == null) {
      _profil = _profilDenganReset();
    }
    return _profil!;
  }

  static Future<SiswaModel> _profilDenganReset() async {
    try {
      final d = await _api.get('/api/wali/siswa');
      return _urai<SiswaModel>(() => SiswaModel.fromJson(d as Map<String, dynamic>));
    } catch (_) {
      _profil = null;
      rethrow;
    }
  }

  /// GET /api/wali/nilai.
  static Future<NilaiResult> nilai({String? semester}) async {
    final d = await _api.get('/api/wali/nilai', query: {'semester': semester});
    return _urai<NilaiResult>(() => NilaiResult.fromJson(d as Map<String, dynamic>));
  }

  /// GET /api/wali/absensi. [bulan] berformat YYYY-MM.
  static Future<AbsensiResult> absensi({String? semester, String? bulan}) async {
    final d = await _api.get('/api/wali/absensi', query: {'semester': semester, 'bulan': bulan});
    return _urai<AbsensiResult>(() => AbsensiResult.fromJson(d as Map<String, dynamic>));
  }

  /// GET /api/wali/disiplin. [bulan] berformat YYYY-MM.
  static Future<DisiplinResult> disiplin({String? bulan}) async {
    final d = await _api.get('/api/wali/disiplin', query: {'bulan': bulan});
    return _urai<DisiplinResult>(() => DisiplinResult.fromJson(d as Map<String, dynamic>));
  }

  /// GET /api/wali/jadwal?semester=&hari= (jadwal kelas anak beserta slot JP & istirahat).
  static Future<JadwalResult> jadwal({String? semester, String? hari}) async {
    final d = await _api.get('/api/wali/jadwal', query: {'semester': semester, 'hari': hari});
    return _urai<JadwalResult>(() => JadwalResult.fromJson(d));
  }

  /// GET /api/wali/piket (jadwal piket kelas anak Senin-Sabtu).
  static Future<WaliPiketResult> piket() async {
    final d = await _api.get('/api/wali/piket');
    return _urai<WaliPiketResult>(() => WaliPiketResult.fromJson(d as Map<String, dynamic>));
  }

  static T _urai<T>(T Function() f) {
    try {
      return f();
    } catch (_) {
      throw const ApiException('Data dari server tidak dapat dibaca.');
    }
  }
}
