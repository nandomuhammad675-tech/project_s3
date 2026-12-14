import 'package:si_kesa/utils/json_helper.dart';

/// Satu baris nilai dari GET /api/guru/nilai.
/// [nomorUh] hanya terisi untuk jenis UH. [jenis]: UH | ASTS | ASAS.
class NilaiGuruBaris {
  final int idNilai;
  final int idSiswa;
  final int idKelas;
  final String namaKelas;
  final int idMapel;
  final String namaMapel;
  final String jenisPengampu;
  final bool bisaUbah;
  final String jenis;
  final int? nomorUh;
  final int nilai;

  const NilaiGuruBaris({
    required this.idNilai,
    required this.idSiswa,
    this.idKelas = 0,
    this.namaKelas = '',
    this.idMapel = 0,
    this.namaMapel = '',
    this.jenisPengampu = 'guru_kelas',
    this.bisaUbah = true,
    required this.jenis,
    this.nomorUh,
    required this.nilai,
  });

  factory NilaiGuruBaris.fromJson(Map<String, dynamic> j) => NilaiGuruBaris(
        idNilai: asInt(j['id_nilai']) ?? 0,
        idSiswa: asInt(j['id_siswa']) ?? 0,
        idKelas: asInt(j['id_kelas']) ?? 0,
        namaKelas: '${j['nama_kelas'] ?? ''}',
        idMapel: asInt(j['id_mapel']) ?? 0,
        namaMapel: '${j['nama_mapel'] ?? ''}',
        jenisPengampu: '${j['jenis_pengampu'] ?? 'guru_kelas'}',
        bisaUbah: j['bisa_ubah'] == null ? true : (j['bisa_ubah'] == true || j['bisa_ubah'] == 1),
        jenis: '${j['jenis'] ?? ''}',
        nomorUh: asInt(j['nomor_uh']),
        nilai: asInt(j['nilai']) ?? 0,
      );
}