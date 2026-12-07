import 'dart:typed_data';

import 'package:si_kesa/models/mapel_model.dart';
import 'package:si_kesa/models/nilai_guru_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/utils/json_helper.dart';

/// Nilai sisi Guru. Kelas, tahun ajaran, dan id_guru selalu diisi server (dari token).
class NilaiService {  // layanan API pengelolaan nilai siswa sisi guru
  NilaiService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API

  /// GET /api/guru/mapel : daftar mata pelajaran (baca saja).
  static Future<List<MapelModel>> mapel() async {  // ambil daftar seluruh mata pelajaran
    final d = await _api.get('/api/guru/mapel', query: {'per_page': '200'});  // minta daftar mata pelajaran dari server
    return uraiData(() => (d['items'] as List)  // urai daftar JSON mata pelajaran
        .map((e) => MapelModel.fromJson(e as Map<String, dynamic>))  // ubah tiap item ke model mapel
        .toList());
  }

  /// GET /api/guru/nilai?id_mapel=&id_siswa=&semester= (semua penyaring opsional).
  /// Memuat halaman demi halaman sampai semua baris terambil.
  static Future<List<NilaiGuruBaris>> daftar({  // ambil semua baris nilai sesuai filter dengan paginasi
    int? idMapel,
    int? idSiswa,
    required String semester,
  }) async {
    final hasil = <NilaiGuruBaris>[];  // penampung gabungan nilai dari semua halaman
    var halaman = 1;  // mulai pengambilan dari halaman pertama
    while (true) {  // ulangi sampai seluruh halaman nilai terambil
      final d = await _api.get('/api/guru/nilai', query: {  // ambil satu halaman data nilai dari server
        'id_mapel': idMapel?.toString(),
        'id_siswa': idSiswa?.toString(),
        'semester': semester,
        'per_page': '200',
        'page': '$halaman',
      });
      final items = uraiData(() => (d['items'] as List)  // urai item nilai pada halaman saat ini
          .map((e) => NilaiGuruBaris.fromJson(e as Map<String, dynamic>))  // ubah tiap baris JSON ke model nilai
          .toList());
      final total = uraiData(() => asInt(d['total']) ?? 0);  // baca jumlah total baris nilai dari server
      hasil.addAll(items);  // gabungkan hasil halaman ini ke daftar utama
      if (items.isEmpty || hasil.length >= total) break;  // berhenti jika data habis atau sudah lengkap
      halaman++;  // lanjut ke nomor halaman berikutnya
    }
    return hasil;  // kembalikan seluruh baris nilai terkumpul
  }

   static Future<Uint8List> unduhRekapMapel({  // unduh file Excel rekap nilai per mapel
    required int idTahunAjaran,
    required String semester,
    required int idMapel,
  }) {
    return _api.unduhExcel('/api/guru/laporan/excel', query: {  // minta berkas Excel nilai mapel dari server
      'semester': semester,
      'tahun_ajaran': '$idTahunAjaran',
      'jenis': 'nilai',
      'mapel': '$idMapel',
    });
  }
  
  /// POST /api/guru/nilai. [nomorUh] hanya dikirim untuk jenis UH.
  static Future<void> tambah({  // tambah catatan nilai baru untuk siswa
    required int idSiswa,
    required int idMapel,
    required String semester,
    required String jenis,
    int? nomorUh,
    required int nilai,
  }) async {
    await _api.post('/api/guru/nilai', body: {  // kirim data nilai baru ke server
      'id_siswa': idSiswa,
      'id_mapel': idMapel,
      'semester': semester,
      'jenis': jenis,
      if (jenis == 'UH') 'nomor_uh': nomorUh,  // sertakan nomor ulangan khusus jenis UH
      'nilai': nilai,
    });
  }

  /// PUT /api/guru/nilai/{id} : perbaiki angkanya saja.
  static Future<void> ubah(int idNilai, int nilai) async {  // perbarui skor nilai yang sudah tercatat
    await _api.put('/api/guru/nilai/$idNilai', body: {'nilai': nilai});  // kirim angka nilai baru ke server
  }

  /// DELETE /api/guru/nilai/{id} : hanya UH. ASTS/ASAS ditolak server (422).
  static Future<void> hapus(int idNilai) async {  // hapus satu catatan nilai ulangan harian
    await _api.delete('/api/guru/nilai/$idNilai');  // kirim permintaan hapus nilai ke server
  }
}