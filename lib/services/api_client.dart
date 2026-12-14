import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io' show SocketException;

import 'package:http/http.dart' as http;
import 'package:si_kesa/config/api_config.dart';

/// Kegagalan dari server atau jaringan. [message] aman ditampilkan apa adanya ke pengguna.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, String> errors;

  const ApiException(this.message, {this.statusCode, this.errors = const {}});

  bool get unauthorized => statusCode == 401;

  @override
  String toString() => message;
}

String pesanDariError(Object e) =>
    e is ApiException ? e.message : 'Terjadi gangguan, coba lagi.';


/// Membungkus pengurai JSON: data yang bentuknya tidak sesuai menjadi pesan yang ramah, bukan crash.
T uraiData<T>(T Function() f) {
  try {
    return f();
  } catch (_) {
    throw const ApiException('Data dari server tidak dapat dibaca.');
  }
}

/// Klien HTTP tunggal. Membungkus respons {success, message, data} sehingga pemanggil
/// langsung menerima `data`, atau ApiException bila gagal (KONTRAK_API.md bagian 0).
class ApiClient { // Klien HTTP Singleton (1 instance untuk seluruh aplikasi Mobile)
  ApiClient._();
  static final ApiClient instance = ApiClient._(); // Akses global lewat ApiClient.instance

  final http.Client _client = http.Client(); // Objek HTTP client dari package http

  /// Mengambil token tersimpan (null bila belum login atau sudah habis).
  Future<String?> Function()? tokenProvider; // Disambungkan ke AuthService.token di main.dart

  /// Dipanggil bila request ber-token dibalas 401 (sesi habis, atau siswa tidak lagi aktif).
  void Function()? onUnauthorized; // Disambungkan ke _sesiBerakhir() di main.dart

  Future<dynamic> get(String path, {Map<String, String?>? query, bool auth = true}) => // Shortcut HTTP GET
      _kirim('GET', path, query: query, auth: auth);

  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) => // Shortcut HTTP POST
      _kirim('POST', path, body: body, auth: auth);
  
  Future<dynamic> put(String path, {Map<String, dynamic>? body, bool auth = true}) => // Shortcut HTTP PUT
      _kirim('PUT', path, body: body, auth: auth);
  
  Future<dynamic> delete(String path, {bool auth = true}) => // Shortcut HTTP DELETE
      _kirim('DELETE', path, auth: auth);
    /// Mengunduh berkas Excel (.xlsx) dari server. Gagal => ApiException dengan pesan dari server.
  Future<Uint8List> unduhExcel(String path, {Map<String, String?>? query}) async { // Download file biner .xlsx dari PhpSpreadsheet backend
    final headers = <String, String>{'Accept': '*/*'};
    final token = await tokenProvider?.call(); // Ambil token JWT aktif
    if (token != null) headers['Authorization'] = 'Bearer $token'; // Kirim token lewat header (bukan URL!)

    final http.Response res;
    try {
      res = await _client.get(_uri(path, query), headers: headers).timeout(const Duration(seconds: 60)); // Timeout 60 detik untuk file Excel
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi.');
    } on SocketException {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');
    }

    final jenis = res.headers['content-type'] ?? ''; // Pastikan respons benar-benar file spreadsheetml (.xlsx)
    if (res.statusCode == 200 && jenis.contains('spreadsheetml')) return res.bodyBytes; // Kembalikan byte file Excel

    _tangani(res, true); // Jika gagal (401/403/422 JSON), lempar ApiException
    throw const ApiException('Terjadi gangguan, coba lagi.');
  }
  
  Uri _uri(String path, Map<String, String?>? query) {
    final params = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && v.isNotEmpty) params[k] = v;
    });
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    return params.isEmpty ? uri : uri.replace(queryParameters: params);
  }

    Future<dynamic> _kirim(
    String method,
    String path, {
    Map<String, String?>? query,
    Map<String, dynamic>? body,
    required bool auth,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'}; // Minta balasan JSON dari backend
    if (method != 'GET') headers['Content-Type'] = 'application/json'; // Kirim body berformat JSON untuk POST/PUT/DELETE
    if (auth) { // Jika endpoint butuh login
      final token = await tokenProvider?.call(); // Ambil token JWT dari AuthService
      if (token != null) headers['Authorization'] = 'Bearer $token'; // Tempel di header Authorization
    }

    final uri = _uri(path, query); // Gabungkan ApiConfig.baseUrl + path + query string
    final http.Response res;
    try {
      final isi = jsonEncode(body ?? <String, dynamic>{}); // Ubah Map Dart jadi string JSON
      final permintaan = switch (method) { // Pilih fungsi HTTP sesuai method
        'GET' => _client.get(uri, headers: headers),
        'PUT' => _client.put(uri, headers: headers, body: isi),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => _client.post(uri, headers: headers, body: isi),
      };
      res = await permintaan.timeout(ApiConfig.timeout); // Tunggu maksimal 20 detik
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi.');
    } on SocketException {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');
    }
    return _tangani(res, auth);
  }

  dynamic _tangani(http.Response res, bool auth) {
    Map<String, dynamic>? json;
    try {
      final d = jsonDecode(utf8.decode(res.bodyBytes));
      if (d is Map<String, dynamic>) json = d;
    } catch (_) {
      // Bukan JSON (mis. halaman error Apache); ditangani sebagai gangguan di bawah.
    }

    final kode = res.statusCode;
    if (kode >= 200 && kode < 300 && json != null && json['success'] == true) {
      return json['data'];
    }

    if (kode == 401 && auth) onUnauthorized?.call();

    final m = json?['message'];
    var pesan = m is String ? m : 'Terjadi gangguan, coba lagi.';
    if (kode >= 500 && kode != 503) pesan = 'Terjadi gangguan, coba lagi.';

    if (kode == 403) pesan = 'Anda tidak memiliki akses.';
    if (kode == 429) pesan = 'Terlalu banyak percobaan, coba lagi nanti.';
    // 409 dan 422: pesan dari server ditampilkan apa adanya.

    final errors = <String, String>{};
    final e = json?['errors'];
    if (e is Map) {
      e.forEach((k, v) => errors['$k'] = '$v');
    }
    throw ApiException(pesan, statusCode: kode, errors: errors);
  }
}
