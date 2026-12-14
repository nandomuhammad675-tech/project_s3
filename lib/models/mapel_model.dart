import 'package:si_kesa/utils/json_helper.dart';

/// GET /api/guru/mapel : { id_mapel, kode_mapel, nama_mapel, kategori, jenis_pengampu, bisa_input, guru_mapel }
class MapelModel {
  final int id;
  final String nama;
  final String kategori; // wajib | pilihan
  final String jenisPengampu; // guru_kelas | guru_mapel
  final bool bisaInput;
  final List<String> guruMapel;

  const MapelModel({
    required this.id,
    required this.nama,
    this.kategori = 'wajib',
    this.jenisPengampu = 'guru_kelas',
    this.bisaInput = true,
    this.guruMapel = const [],
  });

  factory MapelModel.fromJson(Map<String, dynamic> j) {
    final gm = <String>[];
    if (j['guru_mapel'] is List) {
      for (final x in j['guru_mapel'] as List) {
        if (x != null && '$x'.trim().isNotEmpty) gm.add('$x'.trim());
      }
    }
    return MapelModel(
      id: asInt(j['id_mapel']) ?? 0,
      nama: '${j['nama_mapel'] ?? ''}',
      kategori: '${j['kategori'] ?? 'wajib'}',
      jenisPengampu: '${j['jenis_pengampu'] ?? 'guru_kelas'}',
      bisaInput: j['bisa_input'] == null ? true : (j['bisa_input'] == true || j['bisa_input'] == 1),
      guruMapel: gm,
    );
  }
}
