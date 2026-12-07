import 'package:si_kesa/utils/json_helper.dart';

/// Satu baris nilai dari GET /api/guru/nilai.
/// [nomorUh] hanya terisi untuk jenis UH. [jenis]: UH | ASTS | ASAS.
class NilaiGuruBaris {  // model satu entri nilai siswa pada sisi guru
  final int idNilai;  // ID unik record nilai
  final int idSiswa;  // ID siswa pemilik nilai
  final int idMapel;  // ID mata pelajaran terkait
  final String namaMapel;  // nama mata pelajaran
  final String jenis;  // jenis penilaian seperti UH, ASTS, atau ASAS
  final int? nomorUh;  // nomor urut ulangan harian bila jenisnya UH
  final int nilai;  // skor nilai angka siswa

  const NilaiGuruBaris({  // konstruktor data satu baris nilai guru
    required this.idNilai,
    required this.idSiswa,
    this.idMapel = 0,
    this.namaMapel = '',
    required this.jenis,
    this.nomorUh,
    required this.nilai,
  });

  factory NilaiGuruBaris.fromJson(Map<String, dynamic> j) => NilaiGuruBaris(  // bangun model baris nilai dari JSON API
        idNilai: asInt(j['id_nilai']) ?? 0,
        idSiswa: asInt(j['id_siswa']) ?? 0,
        idMapel: asInt(j['id_mapel']) ?? 0,
        namaMapel: '${j['nama_mapel'] ?? ''}',
        jenis: '${j['jenis'] ?? ''}',
        nomorUh: asInt(j['nomor_uh']),
        nilai: asInt(j['nilai']) ?? 0,
      );
}