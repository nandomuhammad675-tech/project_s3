import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/services/api_client.dart';

/// Endpoint Guru yang umum. Scope kelas selalu dari token di server (tidak ada id_kelas dari layar).
class GuruService {  // layanan API informasi profil guru
  GuruService._();  // cegah instansiasi langsung karena semua method statis

  static final ApiClient _api = ApiClient.instance;  // klien HTTP tunggal untuk request API

  /// GET /api/guru/me: nama guru, kelas, dan tahun ajaran/semester aktif.
  static Future<GuruModel> me() async {  // ambil profil guru dan konteks kelas aktif
    final d = await _api.get('/api/guru/me');  // minta data akun guru yang sedang login
    return uraiData(() => GuruModel.fromJson(d as Map<String, dynamic>));  // konversi respons JSON menjadi model guru
  }
}