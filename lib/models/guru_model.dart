import 'package:si_kesa/models/kelas_model.dart';
import 'package:si_kesa/utils/json_helper.dart';

/// Satu kelas yang diajar oleh Guru (Wali Kelas: 1 kelas; Guru Mapel: lintas kelas 1-6).
class KelasAjarModel {
  final int id;
  final String nama;
  final int tingkat;
  final int jumlahSiswa;

  const KelasAjarModel({
    required this.id,
    required this.nama,
    required this.tingkat,
    this.jumlahSiswa = 0,
  });

  factory KelasAjarModel.fromJson(Map<String, dynamic> j) => KelasAjarModel(
        id: asInt(j['id_kelas'] ?? j['id']) ?? 0,
        nama: '${j['nama_kelas'] ?? j['nama'] ?? ''}',
        tingkat: asInt(j['tingkat_kelas']) ?? 0,
        jumlahSiswa: asInt(j['jumlah_siswa']) ?? 0,
      );
}

/// GET /api/guru/me. Mendukung Guru Kelas (Wali Kelas), Guru Mapel, Kepala Sekolah, dan Staf.
class GuruModel {
  final String nama;
  final String username;
  final String nip;
  final String tipeGuru; // guru_kelas | guru_mapel | kepala_sekolah | staf
  final String jabatan;
  final int? idMapel;
  final String? namaMapel;
  final List<int> tingkatBerlaku;
  final String email;
  final String noTelepon;
  final String? fotoProfil;
  final int idTahunAjaran;
  final String tahunAjaran;
  final String semesterAktif; // ganjil | genap
  final KelasModel? kelas;
  final List<KelasAjarModel> kelasAjar;

  const GuruModel({
    required this.nama,
    this.username = '',
    this.nip = '',
    this.tipeGuru = 'guru_kelas',
    this.jabatan = '',
    this.idMapel,
    this.namaMapel,
    this.tingkatBerlaku = const [],
    this.email = '',
    this.noTelepon = '',
    this.fotoProfil,
    this.idTahunAjaran = 0,
    this.tahunAjaran = '',
    this.semesterAktif = 'ganjil',
    this.kelas,
    this.kelasAjar = const [],
  });

  bool get isWaliKelas => tipeGuru == 'guru_kelas';
  bool get isGuruMapel => tipeGuru == 'guru_mapel';
  bool get adaKelas => kelas != null;
  bool get bisaMengajar =>
      idTahunAjaran > 0 && ((isWaliKelas && adaKelas) || (isGuruMapel && idMapel != null));

  factory GuruModel.fromJson(Map<String, dynamic> j) {
    final g = j['guru'];
    final t = j['tahun_ajaran'];
    final k = j['kelas'];
    final m = j['mapel'];
    final ka = j['kelas_ajar'];
    String teks(String kunci) => g is Map ? '${g[kunci] ?? ''}' : '';
    final foto = g is Map ? g['foto_profil'] : null;

    final tingkat = <int>[];
    if (m is Map && m['tingkat_berlaku'] is List) {
      for (final x in m['tingkat_berlaku'] as List) {
        final n = asInt(x);
        if (n != null && n >= 1 && n <= 6) tingkat.add(n);
      }
    }

    final kelasAjarList = <KelasAjarModel>[];
    if (ka is List) {
      for (final x in ka) {
        if (x is Map<String, dynamic>) {
          kelasAjarList.add(KelasAjarModel.fromJson(x));
        }
      }
    }

    final semRaw = t is Map ? '${t['semester_aktif'] ?? t['semester'] ?? 'ganjil'}'.toLowerCase() : 'ganjil';

    return GuruModel(
      nama: teks('nama_guru'),
      username: teks('username'),
      nip: teks('nip'),
      tipeGuru: teks('tipe_guru').isEmpty ? 'guru_kelas' : teks('tipe_guru'),
      jabatan: teks('jabatan'),
      idMapel: g is Map ? asInt(g['id_mapel']) : null,
      namaMapel: (g is Map && g['nama_mapel'] != null && '${g['nama_mapel']}'.isNotEmpty)
          ? '${g['nama_mapel']}'
          : (m is Map && m['nama_mapel'] != null ? '${m['nama_mapel']}' : null),
      tingkatBerlaku: tingkat,
      email: teks('email'),
      noTelepon: teks('no_telepon'),
      fotoProfil: foto is String && foto.isNotEmpty ? foto : null,
      idTahunAjaran: t is Map ? (asInt(t['id_tahun_ajaran']) ?? 0) : 0,
      tahunAjaran: t is Map ? '${t['nama_tahun'] ?? ''}' : '',
      semesterAktif: semRaw == 'genap' ? 'genap' : 'ganjil',
      kelas: k is Map<String, dynamic>
          ? KelasModel.fromJson(k, tahun: t is Map<String, dynamic> ? t : null)
          : null,
      kelasAjar: kelasAjarList,
    );
  }
}
