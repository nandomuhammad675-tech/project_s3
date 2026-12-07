import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/utils/date_formatter.dart';

/// Jadwal pelajaran sisi Guru (kelas sendiri). Kelas dan tahun ajaran diisi server (dari token).
class JadwalService {  // layanan API jadwal pelajaran sisi guru
  JadwalService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API

  /// GET /api/guru/jadwal?semester=ganjil|genap. Menerima respons berupa daftar langsung atau {items: [...]}.
  static Future<List<JadwalModel>> daftar({required String semester}) async {  // ambil semua jadwal pelajaran pada semester tertentu
    final d = await _api.get('/api/guru/jadwal', query: {'semester': semester, 'per_page': '200'});  // minta daftar jadwal semester dari server
    return uraiData(() {  // urai respons daftar jadwal secara aman
      final list = d is Map ? d['items'] as List : d as List;  // dukung format objek items maupun array langsung
      return list.map((e) => JadwalModel.fromJson(e as Map<String, dynamic>)).toList();  // ubah tiap item JSON ke model jadwal
    });
  }

  /// Jadwal untuk hari ini, urut jam mulai. Hari Minggu: kosong tanpa memanggil server.
  static Future<List<JadwalModel>> hariIni({required String semester}) async {  // ambil jadwal khusus hari ini urut jam mulai
    final sekarang = DateTime.now();  // baca tanggal dan hari saat ini
    if (sekarang.weekday == DateTime.sunday) return const [];  // hari Minggu libur sehingga jadwal kosong

    final hari = DateFormatter.hariApi(sekarang);  // ubah hari ini ke format nama hari API
    final semua = await daftar(semester: semester);  // ambil seluruh jadwal untuk semester aktif
    return semua.where((j) => j.hari == hari).toList()  // saring jadwal yang sesuai dengan hari ini
      ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));  // urutkan berdasarkan jam mulai paling awal
  }

  /// POST /api/guru/jadwal. Server menjawab 409 bila jamnya bentrok.
  static Future<void> tambah({  // tambah entri jadwal pelajaran baru
    required String semester,
    required int idMapel,
    required String hari,
    required String jamMulai,
    required String jamSelesai,
    String? keterangan,
  }) async {
    await _api.post('/api/guru/jadwal', body: {  // kirim data jadwal baru ke server
      'semester': semester,
      'id_mapel': idMapel,
      'hari': hari,
      'jam_mulai': jamMulai,
      'jam_selesai': jamSelesai,
      if (keterangan != null && keterangan.isNotEmpty) 'keterangan': keterangan,  // sertakan keterangan hanya jika diisi
    });
  }

  /// PUT /api/guru/jadwal/{id}.
  static Future<void> ubah(  // perbarui jadwal pelajaran yang sudah ada
    int id, {
    required String semester,
    required int idMapel,
    required String hari,
    required String jamMulai,
    required String jamSelesai,
    String? keterangan,
  }) async {
    await _api.put('/api/guru/jadwal/$id', body: {  // kirim perubahan jadwal ke server
      'semester': semester,
      'id_mapel': idMapel,
      'hari': hari,
      'jam_mulai': jamMulai,
      'jam_selesai': jamSelesai,
      'keterangan': keterangan ?? '',
    });
  }

  /// DELETE /api/guru/jadwal/{id}.
  static Future<void> hapus(int id) async {  // hapus satu entri jadwal berdasarkan ID
    await _api.delete('/api/guru/jadwal/$id');  // kirim permintaan hapus jadwal ke server
  }
}