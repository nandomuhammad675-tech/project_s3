/// Status satu jadwal pada satu tanggal (dihitung di aplikasi, bukan dari server).
enum StatusJadwal { selesai, berlangsung, menunggu, akanDatang }  // status waktu pelaksanaan satu sesi jadwal

/// Satu baris jadwal pelajaran (GET /api/guru/jadwal). Jadwal milik kelas, bukan milik guru pengampu.
class JadwalModel {  // model satu entri jadwal pelajaran kelas
  final int id;  // ID unik jadwal pelajaran
  final int idMapel;  // ID mata pelajaran terkait
  final String hari; // senin .. sabtu (huruf kecil)
  final String jamMulai; // "07:00"
  final String jamSelesai; // "08:30"
  final String mapel;  // nama mata pelajaran
  final String? keterangan;  // catatan tambahan jadwal bila ada

  const JadwalModel({  // konstruktor data jadwal pelajaran
    this.id = 0,
    this.idMapel = 0,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.mapel,
    this.keterangan,
  });

  factory JadwalModel.fromJson(Map<String, dynamic> j) {  // bangun model jadwal dari JSON API
    final m = j['mapel'];  // ambil sub-objek atau nama mapel cadangan
    return JadwalModel(  // kembalikan objek jadwal terparsing
      id: _angka(j['id_jadwal'] ?? j['id']),
      idMapel: _angka(j['id_mapel']),
      hari: '${j['hari']}'.toLowerCase(),
      jamMulai: _jam(j['jam_mulai']),
      jamSelesai: _jam(j['jam_selesai']),
      mapel: '${j['nama_mapel'] ?? (m is Map ? m['nama_mapel'] ?? m['nama'] : m)}',
      keterangan: j['keterangan'] as String?,
    );
  }

  static int _angka(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;  // konversi nilai dinamis ke int dengan bawaan 0

  /// "07:00:00" -> "07:00"
  static String _jam(dynamic v) {  // potong string waktu menjadi format HH:MM
    final s = '$v';  // ubah nilai waktu menjadi string
    return s.length >= 5 ? s.substring(0, 5) : s;  // ambil lima karakter pertama jika panjangnya cukup
  }

  String get rentangJam => '$jamMulai - $jamSelesai';  // gabungkan jam mulai dan jam selesai untuk tampilan

  /// Status jadwal ini pada [tanggal], dilihat dari waktu [sekarang].
  StatusJadwal statusPada(DateTime tanggal, DateTime sekarang) {  // hitung status jadwal terhadap tanggal dan jam saat ini
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);  // normalisasi waktu sekarang ke tanggal saja
    final t = DateTime(tanggal.year, tanggal.month, tanggal.day);  // normalisasi tanggal jadwal ke tanggal saja
    if (t.isBefore(hariIni)) return StatusJadwal.selesai;  // jadwal di hari lampau otomatis selesai
    if (t.isAfter(hariIni)) return StatusJadwal.akanDatang;  // jadwal di hari mendatang berstatus akan datang
    String dua(int n) => n.toString().padLeft(2, '0');  // format angka jam/menit menjadi dua digit
    final jam = '${dua(sekarang.hour)}:${dua(sekarang.minute)}';  // susun jam sekarang dalam format HH:MM
    if (jam.compareTo(jamSelesai) >= 0) return StatusJadwal.selesai;  // sudah melewati jam selesai
    if (jam.compareTo(jamMulai) >= 0) return StatusJadwal.berlangsung;  // berada di antara jam mulai dan selesai
    return StatusJadwal.menunggu;  // hari ini tetapi belum memasuki jam mulai
  }
}