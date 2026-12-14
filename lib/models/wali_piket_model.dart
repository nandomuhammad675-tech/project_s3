import 'package:si_kesa/utils/json_helper.dart';

class WaliPiketAnggota {
  final int idSiswa;
  final String namaSiswa;
  final bool adalahSaya;

  const WaliPiketAnggota({
    required this.idSiswa,
    required this.namaSiswa,
    required this.adalahSaya,
  });

  factory WaliPiketAnggota.fromJson(Map<String, dynamic> j) => WaliPiketAnggota(
        idSiswa: asInt(j['id_siswa']) ?? 0,
        namaSiswa: '${j['nama_siswa'] ?? ''}',
        adalahSaya: j['adalah_saya'] == true || j['adalah_saya'] == 1,
      );
}

class WaliPiketHari {
  final int idPiket;
  final String hari;
  final String? keterangan;
  final bool adalahHariSaya;
  final List<WaliPiketAnggota> siswa;

  const WaliPiketHari({
    required this.idPiket,
    required this.hari,
    this.keterangan,
    required this.adalahHariSaya,
    required this.siswa,
  });

  factory WaliPiketHari.fromJson(Map<String, dynamic> j) => WaliPiketHari(
        idPiket: asInt(j['id_piket']) ?? 0,
        hari: '${j['hari'] ?? ''}'.toLowerCase(),
        keterangan: j['keterangan'] as String?,
        adalahHariSaya: j['adalah_hari_saya'] == true || j['adalah_hari_saya'] == 1,
        siswa: ((j['siswa'] as List?) ?? const [])
            .map((e) => WaliPiketAnggota.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class WaliPiketResult {
  final String tahunAjaran;
  final String namaKelas;
  final List<String> hariPiketSaya;
  final List<WaliPiketHari> items;

  const WaliPiketResult({
    required this.tahunAjaran,
    required this.namaKelas,
    required this.hariPiketSaya,
    required this.items,
  });

  factory WaliPiketResult.fromJson(Map<String, dynamic> j) => WaliPiketResult(
        tahunAjaran: '${j['tahun_ajaran'] ?? ''}',
        namaKelas: '${j['nama_kelas'] ?? ''}',
        hariPiketSaya: ((j['hari_piket_saya'] as List?) ?? const []).map((e) => '$e'.toLowerCase()).toList(),
        items: ((j['items'] as List?) ?? const [])
            .map((e) => WaliPiketHari.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
