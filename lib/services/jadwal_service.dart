import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/utils/date_formatter.dart';

/// Jadwal pelajaran sisi Guru (READ-ONLY; dikelola Admin memakai master slot JP & istirahat).
class JadwalService {
  JadwalService._();

  static final ApiClient _api = ApiClient.instance;

  /// GET /api/guru/jadwal?semester=ganjil|genap -> JadwalResult (items + slots JP & istirahat).
  static Future<JadwalResult> daftarPenuh({required String semester, String? hari}) async {
    final d = await _api.get('/api/guru/jadwal', query: {
      'semester': semester,
      'hari': ?hari,
      'per_page': '200',
    });
    return uraiData(() => JadwalResult.fromJson(d));
  }

  /// GET /api/guru/jadwal?semester=ganjil|genap (hanya daftar items).
  static Future<List<JadwalModel>> daftar({required String semester}) async {
    final h = await daftarPenuh(semester: semester);
    return h.items;
  }

  /// Jadwal untuk hari ini, urut slot/jam mulai. Hari Minggu: kosong tanpa memanggil server.
  static Future<List<JadwalModel>> hariIni({required String semester}) async {
    final sekarang = DateTime.now();
    if (sekarang.weekday == DateTime.sunday) return const [];

    final hari = DateFormatter.hariApi(sekarang);
    final res = await daftarPenuh(semester: semester, hari: hari);
    final items = res.items.where((j) => j.hari == hari).toList()
      ..sort((a, b) {
        final ua = a.urutanSlot ?? 99;
        final ub = b.urutanSlot ?? 99;
        if (ua != ub) return ua.compareTo(ub);
        return a.jamMulai.compareTo(b.jamMulai);
      });
    return items;
  }
}
