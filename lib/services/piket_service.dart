import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/piket_model.dart';
import 'package:si_kesa/services/api_client.dart';

/// Piket kebersihan kelas sendiri. Kelas dan tahun ajaran selalu dari token di server.
class PiketService {  // layanan API jadwal piket kelas sisi guru
  PiketService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API

  /// GET /api/guru/piket: piket per hari, urut Senin sampai Sabtu.
  static Future<List<PiketModel>> daftar() async {  // ambil daftar jadwal piket per hari
    final d = await _api.get('/api/guru/piket');  // minta data piket kelas dari server
    return uraiData(() => (d['items'] as List)  // urai daftar JSON jadwal piket
        .map((e) => PiketModel.fromJson(e as Map<String, dynamic>))  // ubah tiap item ke model piket
        .toList());
  }

  /// GET /api/guru/siswa: siswa aktif kelas sendiri (pilihan siswa piket).
  static Future<List<SiswaKelasModel>> siswa() async {  // ambil daftar siswa aktif untuk pilihan piket
    final d = await _api.get('/api/guru/siswa');  // minta daftar siswa kelas dari server
    return uraiData(() => (d['items'] as List)  // urai daftar JSON siswa kelas
        .map((e) => SiswaKelasModel.fromJson(e as Map<String, dynamic>))  // ubah tiap item ke model siswa
        .toList());
  }

  /// POST /api/guru/piket. Hari yang sudah ada dibalas 409.
  static Future<void> tambah({required String hari, required List<int> idSiswa}) async {  // buat jadwal piket baru untuk hari tertentu
    await _api.post('/api/guru/piket', body: {'hari': hari, 'id_siswa': idSiswa});  // kirim hari dan daftar siswa piket ke server
  }

  /// PUT /api/guru/piket/{id}. Daftar siswa yang dikirim MENGGANTI seluruh daftar lama.
  static Future<void> ubah(int idPiket, {required List<int> idSiswa}) async {  // perbarui daftar anggota piket pada jadwal
    await _api.put('/api/guru/piket/$idPiket', body: {'id_siswa': idSiswa});  // ganti seluruh daftar siswa piket di server
  }

  /// DELETE /api/guru/piket/{id}. Daftar siswa bertugas ikut terhapus.
  static Future<void> hapus(int idPiket) async {  // hapus satu jadwal piket berdasarkan ID
    await _api.delete('/api/guru/piket/$idPiket');  // kirim permintaan hapus piket ke server
  }
}