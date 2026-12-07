class DisiplinModel {  // model satu catatan pelanggaran disiplin siswa
  final DateTime tanggal;  // tanggal terjadinya pelanggaran
  final String jenisPelanggaran;  // kategori atau jenis pelanggaran disiplin
  final String catatan;  // keterangan tambahan dari guru

  const DisiplinModel({  // konstruktor data catatan disiplin
    required this.tanggal,
    required this.jenisPelanggaran,
    this.catatan = '',
  });

  factory DisiplinModel.fromJson(Map<String, dynamic> j) => DisiplinModel(  // bangun model disiplin dari JSON API
        tanggal: DateTime.parse(j['tanggal'] as String),
        jenisPelanggaran: j['jenis_pelanggaran'] as String,
        catatan: (j['catatan'] as String?) ?? '',
      );
}

class DisiplinResult {  // model hasil respons riwayat disiplin siswa
  final String tahunAjaran;  // nama tahun ajaran aktif
  final int total;  // jumlah total catatan disiplin
  final List<DisiplinModel> items;  // daftar seluruh catatan disiplin

  const DisiplinResult({  // konstruktor hasil respons disiplin
    required this.tahunAjaran,
    required this.total,
    required this.items,
  });

  factory DisiplinResult.fromJson(Map<String, dynamic> j) => DisiplinResult(  // bangun hasil disiplin dari JSON API
        tahunAjaran: j['tahun_ajaran'] as String,
        total: (j['total'] as num).toInt(),
        items: (j['items'] as List)  // petakan daftar JSON ke list DisiplinModel
            .map((e) => DisiplinModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
