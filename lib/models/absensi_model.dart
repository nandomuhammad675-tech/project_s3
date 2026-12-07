/// Nilai status sama dengan API: hadir, sakit, izin, alpa (bukan "alfa").
enum StatusKehadiran { hadir, sakit, izin, alpa }  // daftar pilihan status kehadiran siswa

class AbsensiModel {  // model satu catatan absensi siswa
  final DateTime tanggal;  // tanggal pencatatan kehadiran
  final StatusKehadiran status;  // status kehadiran pada tanggal tersebut
  final String semester; // 'ganjil' | 'genap'

  const AbsensiModel({  // konstruktor data catatan absensi
    required this.tanggal,
    required this.status,
    required this.semester,
  });

  factory AbsensiModel.fromJson(Map<String, dynamic> j) {  // bangun model absensi dari JSON API
    final s = j['status'] as String;  // ambil string status kehadiran dari JSON
    final tgl = DateTime.parse(j['tanggal'] as String);  // parse string tanggal ISO ke DateTime
    return AbsensiModel(  // kembalikan objek absensi terparsing
      tanggal: tgl,
      // cadangan bila server tidak mengirim semester: Jul-Des ganjil, Jan-Jun genap
      semester: (j['semester'] as String?) ?? (tgl.month >= 7 ? 'ganjil' : 'genap'),
      status: StatusKehadiran.values.firstWhere(  // cocokkan string status ke enum StatusKehadiran
        (e) => e.name == s,
        orElse: () => throw FormatException('Status absensi tidak dikenal: $s'),  // lempar error jika status tidak valid
      ),
    );
  }
}

class AbsensiResult {  // model hasil respons riwayat absensi siswa
  final String tahunAjaran;  // nama tahun ajaran aktif
  final String semesterAktif;  // semester yang sedang berlangsung
  final List<AbsensiModel> items;  // daftar catatan absensi siswa

  const AbsensiResult({  // konstruktor hasil respons absensi
    required this.tahunAjaran,
    required this.semesterAktif,
    required this.items,
  });

  factory AbsensiResult.fromJson(Map<String, dynamic> j) => AbsensiResult(  // bangun hasil absensi dari JSON API
        tahunAjaran: j['tahun_ajaran'] as String,
        semesterAktif: j['semester_aktif'] as String,
        items: (j['items'] as List)  // petakan daftar JSON ke list AbsensiModel
            .map((e) => AbsensiModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Status absensi kelas pada satu tanggal, untuk kartu di Beranda Guru.
enum StatusAbsensiHari { sudah, belum, libur }  // status pengisian absensi kelas pada satu hari

/// GET /api/guru/dasbor/absensi?date=YYYY-MM-DD.
/// CATATAN: bentuk respons belum ada di dokumen yang saya baca; parser ini menerima `status`
/// ("sudah"/"belum"/"libur") atau penanda boolean. Cocokkan dengan KONTRAK_API.md.
StatusAbsensiHari bacaStatusAbsensiHari(Map<String, dynamic> j) {  // terjemahkan respons status absensi harian ke enum
  if (j['libur'] == true) return StatusAbsensiHari.libur;  // kembalikan libur bila bendera libur aktif
  final s = '${j['status'] ?? ''}'.toLowerCase();  // normalisasi teks status menjadi huruf kecil
  if (s.contains('libur')) return StatusAbsensiHari.libur;  // deteksi hari libur dari teks status
  if (s.startsWith('sudah')) return StatusAbsensiHari.sudah;  // deteksi absensi sudah diisi
  if (s.startsWith('belum')) return StatusAbsensiHari.belum;  // deteksi absensi belum diisi
  if (j['sudah_absen'] == true || j['sudah'] == true || j['terisi'] == true) {  // periksa penanda boolean cadangan dari server
    return StatusAbsensiHari.sudah;  // anggap sudah terisi jika salah satu bernilai true
  }
  return StatusAbsensiHari.belum;  // nilai bawaan bila belum ada status cocok
}