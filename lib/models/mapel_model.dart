import 'package:si_kesa/utils/json_helper.dart';

/// GET /api/guru/mapel : { id_mapel, kode_mapel, nama_mapel }
class MapelModel {  // model data mata pelajaran
  final int id;  // ID unik mata pelajaran
  final String nama;  // nama mata pelajaran

  const MapelModel({required this.id, required this.nama});  // konstruktor data mata pelajaran

  factory MapelModel.fromJson(Map<String, dynamic> j) => MapelModel(  // bangun model mapel dari JSON API
        id: asInt(j['id_mapel']) ?? 0,
        nama: '${j['nama_mapel'] ?? ''}',
      );
}