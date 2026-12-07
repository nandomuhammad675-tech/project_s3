import 'package:si_kesa/utils/json_helper.dart';

/// GET /api/wali/siswa. namaWaliKelas hanya terisi bila backend mengirimnya (belum ada pada kontrak v1).
class SiswaModel {  // model profil lengkap siswa untuk tampilan wali murid
  final String nama;  // nama lengkap siswa
  final String nisn;  // nomor induk siswa nasional
  final String namaKelas;  // nama kelas siswa saat ini
  final int tingkatKelas;  // tingkat jenjang kelas dalam angka
  final int? nomorAbsen;  // nomor urut absen siswa di kelas
  final String tahunAjaran;  // nama tahun ajaran aktif
  final String semester;  // semester berjalan siswa
  final String? namaWaliKelas;  // nama guru wali kelas bila tersedia

  const SiswaModel({  // konstruktor data profil siswa
    required this.nama,
    required this.nisn,
    required this.namaKelas,
    required this.tingkatKelas,
    this.nomorAbsen,
    required this.tahunAjaran,
    required this.semester,
    this.namaWaliKelas,
  });

  factory SiswaModel.fromJson(Map<String, dynamic> j) => SiswaModel(  // bangun model siswa dari JSON API
        nama: j['nama_siswa'] as String,
        nisn: j['nisn'] as String,
        namaKelas: j['nama_kelas'] as String,
        tingkatKelas: asInt(j['tingkat_kelas']) ?? 0,
        nomorAbsen: asInt(j['nomor_absen']),
        tahunAjaran: j['tahun_ajaran'] as String,
        semester: j['semester'] as String,
        namaWaliKelas: j['nama_wali_kelas'] as String?,
      );
}
