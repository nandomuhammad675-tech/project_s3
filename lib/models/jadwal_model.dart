/// Status satu jadwal pada satu tanggal (dihitung di aplikasi, bukan dari server).
enum StatusJadwal { selesai, berlangsung, menunggu, akanDatang }

/// Ubah singkatan "JP 1" / "JP" dari server menjadi "Jadwal Pelajaran 1" / "Jadwal Pelajaran".
String formatLabelSlot(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return '';
  return t.replaceFirst(
    RegExp(r'^JP\b', caseSensitive: false),
    'Jadwal Pelajaran',
  );
}

/// Master slot jam pelajaran (JP 1..terakhir + istirahat) yang dikelola Admin.
class SlotJamModel {
  final int id;
  final int urutan;
  final String namaSlot;
  final String jenis; // pelajaran | istirahat
  final String jamMulai; // "07:00"
  final String jamSelesai; // "07:35"

  const SlotJamModel({
    required this.id,
    required this.urutan,
    required this.namaSlot,
    required this.jenis,
    required this.jamMulai,
    required this.jamSelesai,
  });

  bool get isIstirahat => jenis == 'istirahat';
  String get rentangJam => '$jamMulai - $jamSelesai';
  String get labelTampilSlot => formatLabelSlot(namaSlot);

  factory SlotJamModel.fromJson(Map<String, dynamic> j) => SlotJamModel(
        id: _angka(j['id_slot']),
        urutan: _angka(j['urutan']),
        namaSlot: '${j['nama_slot'] ?? ''}',
        jenis: '${j['jenis'] ?? 'pelajaran'}',
        jamMulai: _jam(j['jam_mulai']),
        jamSelesai: _jam(j['jam_selesai']),
      );

  static int _angka(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
  static String _jam(dynamic v) {
    final s = '$v';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }
}

/// Satu baris jadwal pelajaran (GET /api/guru/jadwal atau /api/wali/jadwal).
class JadwalModel {
  final int id;
  final int idKelas;
  final String namaKelas;
  final int idMapel;
  final int? idSlot;
  final int? urutanSlot;
  final String? namaSlot;
  final String jenisPengampu; // guru_kelas | guru_mapel
  final String? namaGuru;
  final String hari; // senin .. sabtu (huruf kecil)
  final String jamMulai; // "07:00"
  final String jamSelesai; // "07:35"
  final String mapel;
  final String? keterangan;

  const JadwalModel({
    this.id = 0,
    this.idKelas = 0,
    this.namaKelas = '',
    this.idMapel = 0,
    this.idSlot,
    this.urutanSlot,
    this.namaSlot,
    this.jenisPengampu = 'guru_kelas',
    this.namaGuru,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.mapel,
    this.keterangan,
  });

  bool get isGuruMapel => jenisPengampu == 'guru_mapel';
  String? get labelTampilSlot {
    if (namaSlot == null || namaSlot!.trim().isEmpty) return null;
    return formatLabelSlot(namaSlot!);
  }

  factory JadwalModel.fromJson(Map<String, dynamic> j) {
    final m = j['mapel'];
    return JadwalModel(
      id: _angka(j['id_jadwal'] ?? j['id']),
      idKelas: _angka(j['id_kelas']),
      namaKelas: '${j['nama_kelas'] ?? ''}',
      idMapel: _angka(j['id_mapel']),
      idSlot: j['id_slot'] == null ? null : _angka(j['id_slot']),
      urutanSlot: j['urutan_slot'] == null ? null : _angka(j['urutan_slot']),
      namaSlot: j['nama_slot'] as String?,
      jenisPengampu: '${j['jenis_pengampu'] ?? 'guru_kelas'}',
      namaGuru: j['nama_guru'] as String?,
      hari: '${j['hari']}'.toLowerCase(),
      jamMulai: _jam(j['jam_mulai']),
      jamSelesai: _jam(j['jam_selesai']),
      mapel: '${j['nama_mapel'] ?? (m is Map ? m['nama_mapel'] ?? m['nama'] : m)}',
      keterangan: j['keterangan'] as String?,
    );
  }

  static int _angka(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  static String _jam(dynamic v) {
    final s = '$v';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  String get rentangJam => '$jamMulai - $jamSelesai';

  /// Status jadwal ini pada [tanggal], dilihat dari waktu [sekarang].
  StatusJadwal statusPada(DateTime tanggal, DateTime sekarang) {
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final t = DateTime(tanggal.year, tanggal.month, tanggal.day);
    if (t.isBefore(hariIni)) return StatusJadwal.selesai;
    if (t.isAfter(hariIni)) return StatusJadwal.akanDatang;
    String dua(int n) => n.toString().padLeft(2, '0');
    final jam = '${dua(sekarang.hour)}:${dua(sekarang.minute)}';
    if (jam.compareTo(jamSelesai) >= 0) return StatusJadwal.selesai;
    if (jam.compareTo(jamMulai) >= 0) return StatusJadwal.berlangsung;
    return StatusJadwal.menunggu;
  }
}

/// Paket hasil jadwal lengkap beserta daftar slot JP & istirahat.
class JadwalResult {
  final List<JadwalModel> items;
  final List<SlotJamModel> slots;
  final String? namaKelas;
  final String? semester;
  final String? semesterAktif;

  const JadwalResult({
    required this.items,
    required this.slots,
    this.namaKelas,
    this.semester,
    this.semesterAktif,
  });

  factory JadwalResult.fromJson(dynamic d) {
    if (d is List) {
      return JadwalResult(
        items: d.map((e) => JadwalModel.fromJson(e as Map<String, dynamic>)).toList(),
        slots: const [],
      );
    }
    final map = d as Map<String, dynamic>;
    final rawItems = (map['items'] as List?) ?? const [];
    final rawSlots = (map['slots'] as List?) ?? const [];
    return JadwalResult(
      items: rawItems.map((e) => JadwalModel.fromJson(e as Map<String, dynamic>)).toList(),
      slots: rawSlots.map((e) => SlotJamModel.fromJson(e as Map<String, dynamic>)).toList(),
      namaKelas: map['nama_kelas'] as String?,
      semester: map['semester'] as String?,
      semesterAktif: map['semester_aktif'] as String?,
    );
  }
}
