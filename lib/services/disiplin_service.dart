import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/utils/date_formatter.dart';

/// Kedisiplinan sisi Guru (kelas sendiri). Tidak ada hapus: server memang tidak menyediakannya.
class DisiplinService {  // layanan API catatan kedisiplinan siswa sisi guru
  DisiplinService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API

  /// GET /api/guru/siswa: siswa aktif kelas sendiri, urut nomor absen.
  static Future<List<SiswaKelasModel>> siswa() async {  // ambil daftar siswa aktif di kelas guru
    final d = await _api.get('/api/guru/siswa');  // minta daftar siswa kelas dari server
    return uraiData(() => (d['items'] as List)  // urai daftar JSON siswa menjadi list model
        .map((e) => SiswaKelasModel.fromJson(e as Map<String, dynamic>))  // ubah tiap item ke model siswa
        .toList());
  }

  /// GET /api/guru/disiplin: catatan terbaru di atas.
  static Future<List<CatatanDisiplinModel>> daftar() async {  // ambil daftar catatan kedisiplinan kelas
    final d = await _api.get('/api/guru/disiplin', query: {'per_page': '200'});  // ambil hingga 200 catatan disiplin terbaru
    return uraiData(() => (d['items'] as List)  // urai daftar JSON catatan disiplin
        .map((e) => CatatanDisiplinModel.fromJson(e as Map<String, dynamic>))  // ubah tiap item ke model catatan
        .toList());
  }

  /// POST /api/guru/disiplin. Kelas, tahun ajaran, dan id_guru diisi server.
  static Future<void> tambah({  // tambah catatan kedisiplinan baru untuk siswa
    required int idSiswa,
    required DateTime tanggal,
    required String jenis,
    required String catatan,
  }) async {
    await _api.post('/api/guru/disiplin', body: {  // kirim data pelanggaran baru ke server
      'id_siswa': idSiswa,
      'tanggal': DateFormatter.iso(tanggal),
      'jenis_pelanggaran': jenis,
      'catatan': catatan,
    });
  }

  /// PUT /api/guru/disiplin/{id}. Siswa pada catatan tidak boleh diganti, jadi tidak dikirim.
  static Future<void> ubah(  // perbarui isi catatan kedisiplinan yang ada
    int idCatatan, {
    required DateTime tanggal,
    required String jenis,
    required String catatan,
  }) async {
    await _api.put('/api/guru/disiplin/$idCatatan', body: {  // kirim pembaruan catatan disiplin ke server
      'tanggal': DateFormatter.iso(tanggal),
      'jenis_pelanggaran': jenis,
      'catatan': catatan,
    });
  }
}