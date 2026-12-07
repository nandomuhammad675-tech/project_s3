import 'package:si_kesa/models/absensi_guru_model.dart';
import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/utils/date_formatter.dart';

/// Absensi sisi Guru. Kelas, tahun ajaran, semester, dan id_guru selalu diisi server (dari token).
class AbsensiService {  // layanan API absensi siswa sisi guru
  AbsensiService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API

  /// Status absensi kelas pada [tanggal] (kartu Beranda). Hari Minggu selalu "libur" tanpa memanggil server.
  /// GET /api/guru/dasbor/absensi?date=YYYY-MM-DD
  static Future<StatusAbsensiHari> statusTanggal(DateTime tanggal) async {  // ambil status absensi kelas pada tanggal tertentu
    if (tanggal.weekday == DateTime.sunday) return StatusAbsensiHari.libur;  // hari Minggu langsung dianggap libur

    final d = await _api.get(  // minta ringkasan status absensi dari server
      '/api/guru/dasbor/absensi',
      query: {'date': DateFormatter.iso(tanggal)},
    );
    return uraiData(() => bacaStatusAbsensiHari(d as Map<String, dynamic>));  // konversi respons JSON ke status absensi
  }

  /// Status absensi hari ini untuk kartu Beranda.
  static Future<StatusAbsensiHari> statusHariIni() => statusTanggal(DateTime.now());  // ambil status absensi untuk tanggal hari ini

  /// Seluruh siswa aktif kelas + status absensi pada [tanggal] + status kelas (sudah/belum/libur).
  /// GET /api/guru/absensi?date=YYYY-MM-DD
  static Future<AbsensiHari> lihat(DateTime tanggal) async {  // ambil daftar absensi siswa pada tanggal tertentu
    final d = await _api.get(  // ambil data absensi harian dari server
      '/api/guru/absensi',
      query: {'date': DateFormatter.iso(tanggal)},
    );
    return uraiData(() => AbsensiHari.fromJson(d as Map<String, dynamic>));  // urai JSON menjadi model absensi harian
  }

  /// Simpan siswa yang BELUM punya catatan pada tanggal itu, dalam satu permintaan (transaksi).
  /// Server membalas 409 bila ada siswa yang sudah tercatat, dan 422 bila Minggu/libur.
  /// POST /api/guru/absensi
  static Future<void> simpanBaru(DateTime tanggal, Map<int, StatusKehadiran> isi) async {  // simpan catatan absensi baru sekaligus
    await _api.post('/api/guru/absensi', body: {  // kirim daftar status kehadiran ke server
      'tanggal': DateFormatter.iso(tanggal),
      'items': [
        for (final e in isi.entries) {'id_siswa': e.key, 'status': e.value.name},  // ubah tiap pasangan siswa-status ke format JSON
      ],
    });
  }

  /// Koreksi satu catatan yang sudah ada. PUT /api/guru/absensi/{id_absensi}
  static Future<void> ubah(int idAbsensi, StatusKehadiran status) async {  // perbarui status satu catatan absensi
    await _api.put('/api/guru/absensi/$idAbsensi', body: {'status': status.name});  // kirim pembaruan status absensi ke server
  }
}