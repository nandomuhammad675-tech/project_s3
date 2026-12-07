import 'package:si_kesa/utils/json_helper.dart';

/// Siswa yang bertugas pada satu piket.
class SiswaPiketModel {  // model ringkas siswa petugas piket
  final int idSiswa;  // ID unik siswa
  final String nama;  // nama siswa petugas piket

  const SiswaPiketModel({required this.idSiswa, required this.nama});  // konstruktor data siswa piket

  factory SiswaPiketModel.fromJson(Map<String, dynamic> j) => SiswaPiketModel(  // bangun model siswa piket dari JSON API
        idSiswa: asInt(j['id_siswa']) ?? 0,
        nama: '${j['nama_siswa'] ?? ''}',
      );
}

/// Satu piket per hari (GET /api/guru/piket). Piket berulang tiap minggu, bukan per tanggal.
class PiketModel {  // model jadwal piket kelas mingguan
  final int idPiket;  // ID unik jadwal piket
  final String hari; // senin .. sabtu (huruf kecil)
  final String? keterangan;  // catatan tambahan tugas piket
  final List<SiswaPiketModel> siswa;  // daftar siswa yang bertugas piket

  const PiketModel({  // konstruktor data jadwal piket
    required this.idPiket,
    required this.hari,
    this.keterangan,
    this.siswa = const [],
  });

  String get namaSiswa => siswa.map((s) => s.nama).join(', ');  // gabungkan nama semua petugas piket dengan koma

  factory PiketModel.fromJson(Map<String, dynamic> j) {  // bangun model piket dari JSON API
    final s = j['siswa'];  // ambil daftar mentah siswa piket
    return PiketModel(  // kembalikan objek piket terparsing
      idPiket: asInt(j['id_piket']) ?? 0,
      hari: '${j['hari']}'.toLowerCase(),
      keterangan: j['keterangan'] as String?,
      siswa: s is List  // petakan daftar siswa jika berbentuk List
          ? s.map((e) => SiswaPiketModel.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
    );
  }
}