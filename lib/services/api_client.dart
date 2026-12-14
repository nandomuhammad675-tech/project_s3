import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io' show SocketException;

import 'package:http/http.dart' as http;
import 'package:si_kesa/config/api_config.dart';
import 'package:si_kesa/services/locale_service.dart';

/// Kegagalan dari server atau jaringan. [message] aman ditampilkan apa adanya ke pengguna.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final String? code;
  final Map<String, String> errors;
  final Map<String, dynamic>? data;

  const ApiException(
    this.message, {
    this.statusCode,
    this.code,
    this.errors = const {},
    this.data,
  });

  bool get unauthorized => statusCode == 401;

  @override
  String toString() => message;
}

String pesanDariError(Object e) => e is ApiException
    ? e.message
    : tr('Terjadi gangguan, coba lagi.', 'An error occurred, please try again.');

/// Membungkus pengurai JSON: data yang bentuknya tidak sesuai menjadi pesan yang ramah, bukan crash.
T uraiData<T>(T Function() f) {
  try {
    return f();
  } catch (_) {
    throw ApiException(
      tr('Data dari server tidak dapat dibaca.', 'Unable to read data from server.'),
    );
  }
}

/// Klien HTTP tunggal. Membungkus respons {success, message, data} sehingga pemanggil
/// langsung menerima `data`, atau ApiException bila gagal (KONTRAK_API.md bagian 0).
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  final http.Client _client = http.Client();

  /// Mengambil token tersimpan (null bila belum login atau sudah habis).
  Future<String?> Function()? tokenProvider;

  /// Dipanggil bila request ber-token dibalas 401 (sesi habis, atau siswa tidak lagi aktif).
  void Function()? onUnauthorized;

  Future<dynamic> get(String path, {Map<String, String?>? query, bool auth = true}) =>
      _kirim('GET', path, query: query, auth: auth);

  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _kirim('POST', path, body: body, auth: auth);

  Future<dynamic> put(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _kirim('PUT', path, body: body, auth: auth);

  Future<dynamic> delete(String path, {bool auth = true}) =>
      _kirim('DELETE', path, auth: auth);

  /// Mengunduh berkas Excel (.xlsx) dari server. Gagal => ApiException dengan pesan dari server.
  Future<Uint8List> unduhExcel(String path, {Map<String, String?>? query}) async {
    final headers = <String, String>{'Accept': '*/*'};
    final token = await tokenProvider?.call();
    if (token != null) headers['Authorization'] = 'Bearer $token';

    final http.Response res;
    try {
      res = await _client
          .get(_uri(path, query), headers: headers)
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw ApiException(
        tr('Server tidak merespons. Coba lagi.', 'Server did not respond. Please try again.'),
      );
    } on SocketException {
      throw ApiException(
        tr(
          'Tidak dapat terhubung ke server. Periksa koneksi internet.',
          'Cannot connect to server. Please check your internet connection.',
        ),
      );
    } on http.ClientException {
      throw ApiException(
        tr(
          'Tidak dapat terhubung ke server. Periksa koneksi internet.',
          'Cannot connect to server. Please check your internet connection.',
        ),
      );
    }

    final jenis = res.headers['content-type'] ?? '';
    if (res.statusCode == 200 && jenis.contains('spreadsheetml')) return res.bodyBytes;

    _tangani(res, true);
    throw ApiException(
      tr('Terjadi gangguan, coba lagi.', 'An error occurred, please try again.'),
    );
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
    final headers = <String, String>{'Accept': 'application/json'};
    if (method != 'GET') headers['Content-Type'] = 'application/json';
    if (auth) {
      final token = await tokenProvider?.call();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }

    final uri = _uri(path, query);
    final http.Response res;
    try {
      final isi = jsonEncode(body ?? <String, dynamic>{});
      final permintaan = switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'PUT' => _client.put(uri, headers: headers, body: isi),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => _client.post(uri, headers: headers, body: isi),
      };
      res = await permintaan.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw ApiException(
        tr('Server tidak merespons. Coba lagi.', 'Server did not respond. Please try again.'),
      );
    } on SocketException {
      throw ApiException(
        tr(
          'Tidak dapat terhubung ke server. Periksa koneksi internet.',
          'Cannot connect to server. Please check your internet connection.',
        ),
      );
    } on http.ClientException {
      throw ApiException(
        tr(
          'Tidak dapat terhubung ke server. Periksa koneksi internet.',
          'Cannot connect to server. Please check your internet connection.',
        ),
      );
    }
    return _tangani(res, auth);
  }

  dynamic _tangani(http.Response res, bool auth) {
    Map<String, dynamic>? json;
    try {
      final d = jsonDecode(utf8.decode(res.bodyBytes));
      if (d is Map<String, dynamic>) json = d;
    } catch (_) {
      // Bukan JSON (mis. halaman error server); ditangani sebagai gangguan di bawah.
    }

    final kode = res.statusCode;
    if (kode >= 200 && kode < 300 && json != null && json['success'] == true) {
      return json['data'];
    }

    if (kode == 401 && auth) onUnauthorized?.call();

    final rawMsg = json?['message'];
    final serverMsg = rawMsg is String ? rawMsg.trim() : '';

    String pesan;
    if (kode >= 500 && kode != 503) {
      pesan = tr('Terjadi gangguan, coba lagi.', 'Server error, please try again.');
    } else if (serverMsg.isNotEmpty) {
      // Pertahankan pesan spesifik dari server (mis. akun guru nonaktif, status siswa baru/lulus/pindah, 429, 422)
      pesan = serverMsg;
    } else if (kode == 403) {
      pesan = tr('Anda tidak memiliki akses.', 'You do not have access.');
    } else if (kode == 429) {
      pesan = tr(
        'Terlalu banyak percobaan login. Coba lagi beberapa saat.',
        'Too many login attempts. Please try again later.',
      );
    } else {
      pesan = tr('Terjadi gangguan, coba lagi.', 'An error occurred, please try again.');
    }

    final errors = <String, String>{};
    final e = json?['errors'];
    if (e is Map) {
      e.forEach((k, v) => errors['$k'] = '$v');
    }

    final code = (json?['code'] ?? json?['error_code'] ?? json?['status'])?.toString();
    final extraData = json?['data'] is Map<String, dynamic>
        ? json!['data'] as Map<String, dynamic>
        : null;

    throw ApiException(
      pesan,
      statusCode: kode,
      code: code,
      errors: errors,
      data: extraData,
    );
  }
}
