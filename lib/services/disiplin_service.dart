import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';

/// Kedisiplinan & daftar siswa aktif sisi Guru.
class DisiplinService {
  DisiplinService._();

  static final ApiClient _api = ApiClient.instance;

  /// GET /api/guru/siswa?id_kelas=: siswa aktif kelas sendiri (Wali Kelas) atau kelas terpilih (Guru Mapel).
  static Future<List<SiswaKelasModel>> siswa({int? idKelas}) async {
    final d = await _api.get('/api/guru/siswa', query: {
      if (idKelas != null) 'id_kelas': '$idKelas',
    });
    return uraiData(() => (d['items'] as List)
        .map((e) => SiswaKelasModel.fromJson(e as Map<String, dynamic>))
        .toList());
  }

  /// GET /api/guru/disiplin: catatan terbaru di atas.
  static Future<List<CatatanDisiplinModel>> daftar() async {
    final d = await _api.get('/api/guru/disiplin', query: {'per_page': '200'});
    return uraiData(() => (d['items'] as List)
        .map((e) => CatatanDisiplinModel.fromJson(e as Map<String, dynamic>))
        .toList());
  }

  /// POST /api/guru/disiplin.
  static Future<void> tambah({
    required int idSiswa,
    required DateTime tanggal,
    required String jenis,
    required String catatan,
  }) async {
    await _api.post('/api/guru/disiplin', body: {
      'id_siswa': idSiswa,
      'tanggal': DateFormatter.iso(tanggal),
      'jenis_pelanggaran': jenis,
      'catatan': catatan,
    });
  }

  /// PUT /api/guru/disiplin/{id}.
  static Future<void> ubah(
    int idCatatan, {
    required DateTime tanggal,
    required String jenis,
    required String catatan,
  }) async {
    await _api.put('/api/guru/disiplin/$idCatatan', body: {
      'tanggal': DateFormatter.iso(tanggal),
      'jenis_pelanggaran': jenis,
      'catatan': catatan,
    });
  }

  /// DELETE /api/guru/disiplin/{id}. Jika endpoint hapus belum diaktifkan di server (404/405),
  /// tampilkan pesan yang ramah dan jelas.
  static Future<void> hapus(int idCatatan) async {
    try {
      await _api.delete('/api/guru/disiplin/$idCatatan');
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) {
        throw ApiException(
          tr(
            'Fitur hapus catatan kedisiplinan belum diaktifkan di server backend. Hubungi admin server untuk mengaktifkan endpoint DELETE disiplin.',
            'Delete discipline record endpoint is not yet enabled on the backend server.',
          ),
          statusCode: e.statusCode,
        );
      }
      rethrow;
    }
  }
}
