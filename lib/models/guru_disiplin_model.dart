import 'package:si_kesa/utils/json_helper.dart';

/// Siswa aktif di kelas Guru (GET /api/guru/siswa).
class SiswaKelasModel {  // model ringkas siswa aktif di kelas guru
  final int idSiswa;  // ID unik siswa
  final String nama;  // nama lengkap siswa
  final int? nomorAbsen;  // nomor urut absen siswa di kelas

  const SiswaKelasModel({required this.idSiswa, required this.nama, this.nomorAbsen});  // konstruktor data siswa kelas

  String get label => nomorAbsen == null ? nama : '$nomorAbsen. $nama';  // format nama siswa beserta nomor absen

  factory SiswaKelasModel.fromJson(Map<String, dynamic> j) => SiswaKelasModel(  // bangun model siswa kelas dari JSON API
        idSiswa: asInt(j['id_siswa']) ?? 0,
        nama: '${j['nama_siswa'] ?? ''}',
        nomorAbsen: asInt(j['nomor_absen']),
      );
}

/// Satu catatan kedisiplinan (GET /api/guru/disiplin).
class CatatanDisiplinModel {  // model satu catatan kedisiplinan untuk halaman guru
  final int idCatatan;  // ID unik catatan kedisiplinan
  final int idSiswa;  // ID siswa yang bersangkutan
  final String namaSiswa;  // nama siswa yang tercatat
  final DateTime tanggal;  // tanggal pencatatan pelanggaran
  final String jenisPelanggaran;  // jenis pelanggaran yang dilakukan
  final String catatan;  // uraian detail catatan guru

  const CatatanDisiplinModel({  // konstruktor data catatan kedisiplinan
    required this.idCatatan,
    required this.idSiswa,
    required this.namaSiswa,
    required this.tanggal,
    required this.jenisPelanggaran,
    required this.catatan,
  });

  factory CatatanDisiplinModel.fromJson(Map<String, dynamic> j) => CatatanDisiplinModel(  // bangun model catatan disiplin dari JSON API
        idCatatan: asInt(j['id_catatan']) ?? 0,
        idSiswa: asInt(j['id_siswa']) ?? 0,
        namaSiswa: '${j['nama_siswa'] ?? ''}',
        tanggal: DateTime.parse('${j['tanggal']}'),
        jenisPelanggaran: '${j['jenis_pelanggaran'] ?? ''}',
        catatan: '${j['catatan'] ?? ''}',
      );
}