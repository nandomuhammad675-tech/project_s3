import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/utils/json_helper.dart';


/// Satu siswa aktif beserta absensinya pada satu tanggal.
/// [idAbsensi] dan [status] null = siswa itu belum diabsen pada tanggal tersebut.
class AbsensiBaris {  // model satu baris siswa pada layar absensi guru
  final int idSiswa;  // ID unik siswa
  final String nama;  // nama lengkap siswa
  final int? nomorAbsen;  // nomor urut absen di kelas
  final int? idAbsensi;  // ID data absensi bila sudah tercatat
  final StatusKehadiran? status;  // status kehadiran siswa pada tanggal terpilih

  const AbsensiBaris({  // konstruktor data baris absensi siswa
    required this.idSiswa,
    required this.nama,
    this.nomorAbsen,
    this.idAbsensi,
    this.status,
  });

  factory AbsensiBaris.fromJson(Map<String, dynamic> j) {  // bangun model baris absensi dari JSON API
    final s = j['status'];  // ambil string status kehadiran mentah
    StatusKehadiran? status;  // siapkan variabel hasil pencocokan enum
    for (final e in StatusKehadiran.values) {  // cari enum yang cocok dengan string status
      if (e.name == s) status = e;  // simpan enum jika nama status cocok
    }
    return AbsensiBaris(  // kembalikan objek baris absensi terparsing
      idSiswa: asInt(j['id_siswa']) ?? 0,
      nama: '${j['nama_siswa'] ?? ''}',
      nomorAbsen: asInt(j['nomor_absen']),
      idAbsensi: asInt(j['id_absensi']),
      status: status,
    );
  }
}

/// GET /api/guru/absensi?date= : { tanggal, status_kelas, items: [...] }
class AbsensiHari {  // model respons absensi kelas untuk satu hari
  final String statusKelas; // sudah | belum | libur
  final List<AbsensiBaris> items;  // daftar baris absensi seluruh siswa kelas

  const AbsensiHari({required this.statusKelas, required this.items});  // konstruktor data absensi harian kelas

  bool get libur => statusKelas == 'libur';  // periksa apakah tanggal tersebut hari libur

  factory AbsensiHari.fromJson(Map<String, dynamic> j) => AbsensiHari(  // bangun model absensi harian dari JSON API
        statusKelas: '${j['status_kelas'] ?? ''}',
        items: (j['items'] as List)  // ubah setiap elemen JSON menjadi AbsensiBaris
            .map((e) => AbsensiBaris.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}