import 'dart:typed_data';

import 'package:si_kesa/services/api_client.dart';

/// Laporan semester sisi Guru (kelas sendiri, hanya tahun ajaran aktif).
class LaporanService {  // layanan unduh laporan Excel sisi guru
  LaporanService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API

  /// GET /api/guru/laporan/excel. [jenis]: absensi | nilai | semua.
  /// [idMapel] dan [idSiswa] opsional, hanya mempersempit rekap nilai.
  static Future<Uint8List> unduh({  // unduh file laporan Excel sesuai filter
    required int idTahunAjaran,
    required String semester,
    String jenis = 'absensi',
    int? idMapel,
    int? idSiswa,
  }) {
    return _api.unduhExcel('/api/guru/laporan/excel', query: {  // minta berkas Excel rekap dari server
      'semester': semester,
      'tahun_ajaran': '$idTahunAjaran',
      'jenis': jenis,
      'mapel': idMapel?.toString(),
      'siswa': idSiswa?.toString(),
    });
  }
}