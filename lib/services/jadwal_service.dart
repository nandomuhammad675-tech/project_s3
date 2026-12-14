import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';

/// Jadwal pelajaran sisi Guru (mendukung slot JP & istirahat serta permintaan ubah jadwal).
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

  /// PUT /api/guru/jadwal/{id}. Jika server mengunci jadwal hanya untuk Admin (403/404/405),
  /// lemparkan pesan ramah agar pengguna memahami status server.
  static Future<void> ubah(
    int id, {
    required String semester,
    required int idMapel,
    required String hari,
    required String jamMulai,
    required String jamSelesai,
    int? idSlot,
    String? keterangan,
  }) async {
    try {
      await _api.put('/api/guru/jadwal/$id', body: {
        'semester': semester,
        'id_mapel': idMapel,
        'hari': hari,
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'id_slot': ?idSlot,
        'keterangan': keterangan ?? '',
      });
    } on ApiException catch (e) {
      if (e.statusCode == 403 || e.statusCode == 404 || e.statusCode == 405) {
        throw ApiException(
          tr(
            'Perubahan jadwal saat ini dikunci oleh server (hanya Admin Sekolah yang dapat mengubah jadwal). Hubungi Admin bila perlu penyesuaian.',
            'Schedule editing is currently locked by the server (School Admin only). Please contact the Admin if an update is needed.',
          ),
          statusCode: e.statusCode,
        );
      }
      rethrow;
    }
  }
}
