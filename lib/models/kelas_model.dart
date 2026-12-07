import 'package:si_kesa/utils/json_helper.dart';

/// Kelas wali Guru pada tahun ajaran aktif.
/// GET /api/guru/me: { guru, tahun_ajaran: {id_tahun_ajaran, nama_tahun, semester}, kelas: {id_kelas, nama_kelas, ...} }
class KelasModel {  // model kelas perwalian guru beserta info semester
  final int id;  // ID unik kelas
  final String nama; // "6A"
  final int idTahunAjaran; // 0 = tidak diketahui
  final String tahunAjaran; // "2026/2027"
  final String semester; // ganjil | genap
  final int? jumlahSiswaAktif; // null = belum atau gagal dimuat

  const KelasModel({  // konstruktor data kelas perwalian
    this.id = 0,
    required this.nama,
    this.idTahunAjaran = 0,
    required this.tahunAjaran,
    required this.semester,
    this.jumlahSiswaAktif,
  });

  /// [tahun] = objek `tahun_ajaran` dari /me (sejajar dengan `kelas`, bukan di dalamnya).
  factory KelasModel.fromJson(Map<String, dynamic> j, {Map<String, dynamic>? tahun}) =>  // bangun model kelas dari JSON API
      KelasModel(
        id: asInt(j['id_kelas'] ?? j['id']) ?? 0,
        nama: '${j['nama_kelas'] ?? j['nama'] ?? ''}',
        idTahunAjaran: asInt(tahun?['id_tahun_ajaran'] ?? j['id_tahun_ajaran']) ?? 0,
        tahunAjaran: '${tahun?['nama_tahun'] ?? j['tahun_ajaran'] ?? ''}',
        semester: '${tahun?['semester'] ?? j['semester'] ?? ''}'.toLowerCase(),
        jumlahSiswaAktif: asInt(j['jumlah_siswa_aktif']),
      );

  KelasModel denganJumlahSiswa(int? jumlah) => KelasModel(  // salin objek kelas dengan jumlah siswa baru
        id: id,
        nama: nama,
        idTahunAjaran: idTahunAjaran,
        tahunAjaran: tahunAjaran,
        semester: semester,
        jumlahSiswaAktif: jumlah,
      );

  /// "Ganjil" / "Genap" untuk ditampilkan.
  String get semesterLabel =>  // kapitalisasi huruf pertama nama semester untuk UI
      semester.isEmpty ? '' : '${semester[0].toUpperCase()}${semester.substring(1)}';
}