import 'package:si_kesa/utils/json_helper.dart';

/// Status absensi anak hari ini (untuk ditampilkan langsung di Home Mobile Wali, Poin 8).
class AbsensiHariIniModel {
  final String tanggal; // YYYY-MM-DD
  final String status; // hadir | sakit | izin | alpa | belum | libur
  final String? keteranganLibur;

  const AbsensiHariIniModel({
    required this.tanggal,
    required this.status,
    this.keteranganLibur,
  });

  factory AbsensiHariIniModel.fromJson(Map<String, dynamic> j) => AbsensiHariIniModel(
        tanggal: '${j['tanggal'] ?? ''}',
        status: '${j['status'] ?? 'belum'}'.toLowerCase(),
        keteranganLibur: j['keterangan_libur'] as String?,
      );
}

/// GET /api/wali/siswa. Memuat data siswa + status absensi hari ini.
class SiswaModel {
  final String nama;
  final String nisn;
  final String namaKelas;
  final int tingkatKelas;
  final int? nomorAbsen;
  final String tahunAjaran;
  final String semester;
  final String? namaWaliKelas;
  final AbsensiHariIniModel? absensiHariIni;

  const SiswaModel({
    required this.nama,
    required this.nisn,
    required this.namaKelas,
    required this.tingkatKelas,
    this.nomorAbsen,
    required this.tahunAjaran,
    required this.semester,
    this.namaWaliKelas,
    this.absensiHariIni,
  });

  factory SiswaModel.fromJson(Map<String, dynamic> j) => SiswaModel(
        nama: j['nama_siswa'] as String,
        nisn: j['nisn'] as String,
        namaKelas: j['nama_kelas'] as String,
        tingkatKelas: asInt(j['tingkat_kelas']) ?? 0,
        nomorAbsen: asInt(j['nomor_absen']),
        tahunAjaran: j['tahun_ajaran'] as String,
        semester: j['semester'] as String,
        namaWaliKelas: j['nama_wali_kelas'] as String?,
        absensiHariIni: j['absensi_hari_ini'] is Map<String, dynamic>
            ? AbsensiHariIniModel.fromJson(j['absensi_hari_ini'] as Map<String, dynamic>)
            : null,
      );
}
