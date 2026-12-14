import 'dart:typed_data';

import 'package:si_kesa/services/api_client.dart';

/// Laporan semester sisi Guru (Wali Kelas & Guru Mapel, hanya tahun ajaran aktif).
class LaporanService {
  LaporanService._();

  static final ApiClient _api = ApiClient.instance;

  /// GET /api/guru/laporan/excel. [jenis]: absensi | nilai | semua.
  static Future<Uint8List> unduh({
    required int idTahunAjaran,
    required String semester,
    String jenis = 'absensi',
    int? idKelas,
    int? idMapel,
    int? idSiswa,
  }) {
    return _api.unduhExcel('/api/guru/laporan/excel', query: {
      'semester': semester,
      'tahun_ajaran': '$idTahunAjaran',
      'jenis': jenis,
      'kelas': idKelas?.toString(),
      'mapel': idMapel?.toString(),
      'siswa': idSiswa?.toString(),
    });
  }
}
