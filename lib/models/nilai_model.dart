import 'package:si_kesa/utils/json_helper.dart';

/// Nilai satu mata pelajaran pada satu semester. Jenis penilaian: UH (bernomor), ASTS, ASAS.
class NilaiMapel {  // model rekap nilai satu mata pelajaran per semester
  final int idMapel;  // ID unik mata pelajaran
  final String mapel;  // nama mata pelajaran
  final String semester; // ganjil | genap
  final List<int?> uh; // indeks 0 = UH-1; null = belum ada nilai
  final int? asts;  // nilai asesmen sumatif tengah semester
  final int? asas;  // nilai asesmen sumatif akhir semester

  const NilaiMapel({  // konstruktor data nilai mata pelajaran
    this.idMapel = 0,
    required this.mapel,
    this.semester = 'ganjil',
    this.uh = const [],
    this.asts,
    this.asas,
  });

  factory NilaiMapel.fromJson(Map<String, dynamic> j) {  // bangun model nilai mapel dari JSON API
    final daftar = (j['uh'] as List? ?? const [])  // ekstrak daftar objek nilai UH dari JSON
        .map((e) => e as Map<String, dynamic>)
        .toList();

    // UH dipetakan menurut nomor_uh agar kolom UH-n tidak bergeser bila ada nomor yang kosong.
    var maks = 0;  // cari nomor UH tertinggi untuk menentukan panjang list
    for (final e in daftar) {  // telusuri seluruh entri UH
      final n = asInt(e['nomor_uh']) ?? 0;  // baca nomor urut UH
      if (n > maks && n <= 50) maks = n;  // perbarui batas atas dengan pengaman maksimal 50
    }
    final uh = List<int?>.filled(maks, null);  // inisialisasi slot nilai UH dengan null
    for (final e in daftar) {  // tempatkan tiap nilai UH ke indeks sesuai nomornya
      final n = asInt(e['nomor_uh']) ?? 0;  // baca nomor urut UH
      if (n >= 1 && n <= maks) uh[n - 1] = asInt(e['nilai']);  // isi skor pada slot indeks nomor minus satu
    }

    return NilaiMapel(  // kembalikan objek nilai mapel terparsing
      idMapel: asInt(j['id_mapel']) ?? 0,
      mapel: j['nama_mapel'] as String,
      semester: j['semester'] as String,
      uh: uh,
      asts: asInt(j['asts']),
      asas: asInt(j['asas']),
    );
  }
}

class NilaiResult {  // model hasil respons daftar nilai siswa
  final String tahunAjaran;  // nama tahun ajaran aktif
  final String semesterAktif;  // semester yang sedang berlangsung
  final List<NilaiMapel> items;  // daftar nilai seluruh mata pelajaran

  const NilaiResult({  // konstruktor hasil respons nilai
    required this.tahunAjaran,
    required this.semesterAktif,
    required this.items,
  });

  factory NilaiResult.fromJson(Map<String, dynamic> j) => NilaiResult(  // bangun hasil nilai dari JSON API
        tahunAjaran: j['tahun_ajaran'] as String,
        semesterAktif: j['semester_aktif'] as String,
        items: (j['items'] as List)  // petakan daftar JSON ke list NilaiMapel
            .map((e) => NilaiMapel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
