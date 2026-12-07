import 'package:si_kesa/models/kelas_model.dart';

/// GET /api/guru/me. [kelas] null = Guru belum ditetapkan sebagai wali kelas pada tahun ajaran aktif.
class GuruModel {  // model profil guru beserta kelas perwaliannya
  final String nama;  // nama lengkap guru
  final String username;  // nama pengguna akun login guru
  final String nip;  // nomor induk pegawai guru
  final String email;  // alamat email guru
  final String noTelepon;  // nomor telepon aktif guru

  /// Path relatif di server (mis. "uploads/guru/x.jpg"); null bila belum ada foto.
  final String? fotoProfil;  // path foto profil guru di server
  final KelasModel? kelas;  // data kelas yang diampu sebagai wali kelas

  const GuruModel({  // konstruktor data profil guru
    required this.nama,
    this.username = '',
    this.nip = '',
    this.email = '',
    this.noTelepon = '',
    this.fotoProfil,
    this.kelas,
  });

  bool get adaKelas => kelas != null;  // periksa apakah guru memiliki kelas perwalian

  factory GuruModel.fromJson(Map<String, dynamic> j) {  // bangun profil guru dari JSON endpoint /me
    final g = j['guru'];  // ambil sub-objek data pribadi guru
    final t = j['tahun_ajaran'];  // ambil sub-objek tahun ajaran aktif
    final k = j['kelas'];  // ambil sub-objek kelas perwalian
    String teks(String kunci) => g is Map ? '${g[kunci] ?? ''}' : '';  // helper aman untuk baca teks dari map guru
    final foto = g is Map ? g['foto_profil'] : null;  // ambil path foto profil jika tersedia
    return GuruModel(  // kembalikan objek profil guru terparsing
      nama: teks('nama_guru'),
      username: teks('username'),
      nip: teks('nip'),
      email: teks('email'),
      noTelepon: teks('no_telepon'),
      fotoProfil: foto is String && foto.isNotEmpty ? foto : null,  // kosongkan jika bukan string berisi
      kelas: k is Map<String, dynamic>  // parse objek kelas bila guru memiliki kelas
          ? KelasModel.fromJson(k, tahun: t is Map<String, dynamic> ? t : null)
          : null,
    );
  }
}