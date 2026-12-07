import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io' show SocketException;

import 'package:http/http.dart' as http;
import 'package:si_kesa/config/api_config.dart';

/// Kegagalan dari server atau jaringan. [message] aman ditampilkan apa adanya ke pengguna.
class ApiException implements Exception {  // pengecualian khusus kegagalan API dan jaringan
  final int? statusCode;  // kode status HTTP dari respons server
  final String message;  // pesan error ramah untuk ditampilkan ke pengguna
  final Map<String, String> errors;  // rincian error validasi per field

  const ApiException(this.message, {this.statusCode, this.errors = const {}});  // konstruktor pengecualian API

  bool get unauthorized => statusCode == 401;  // cek apakah error karena belum terautentikasi

  @override
  String toString() => message;  // tampilkan pesan error saat diubah ke string
}

String pesanDariError(Object e) =>  // ambil pesan error yang aman untuk UI
    e is ApiException ? e.message : 'Terjadi gangguan, coba lagi.';


/// Membungkus pengurai JSON: data yang bentuknya tidak sesuai menjadi pesan yang ramah, bukan crash.
T uraiData<T>(T Function() f) {  // jalankan parsing data dengan penanganan error aman
  try {  // coba jalankan fungsi pengurai JSON
    return f();  // kembalikan hasil parsing jika berhasil
  } catch (_) {  // tangkap error bila struktur JSON tidak sesuai
    throw const ApiException('Data dari server tidak dapat dibaca.');  // lempar pesan error ramah pengganti crash
  }
}

/// Klien HTTP tunggal. Membungkus respons {success, message, data} sehingga pemanggil
/// langsung menerima `data`, atau ApiException bila gagal (KONTRAK_API.md bagian 0).
class ApiClient {  // klien HTTP terpusat untuk komunikasi dengan backend
  ApiClient._();  // konstruktor privat untuk pola singleton
  static final ApiClient instance = ApiClient._();  // instans tunggal klien HTTP

  final http.Client _client = http.Client();  // klien HTTP bawaan untuk eksekusi request

  /// Mengambil token tersimpan (null bila belum login atau sudah habis).
  Future<String?> Function()? tokenProvider;  // penyedia token JWT aktif

  /// Dipanggil bila request ber-token dibalas 401 (sesi habis, atau siswa tidak lagi aktif).
  void Function()? onUnauthorized;  // callback saat server membalas status 401

  Future<dynamic> get(String path, {Map<String, String?>? query, bool auth = true}) =>  // kirim permintaan HTTP GET
      _kirim('GET', path, query: query, auth: auth);

  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) =>  // kirim permintaan HTTP POST
      _kirim('POST', path, body: body, auth: auth);
  
  // tambahkan di bawah method post(...)
  Future<dynamic> put(String path, {Map<String, dynamic>? body, bool auth = true}) =>  // kirim permintaan HTTP PUT
      _kirim('PUT', path, body: body, auth: auth);
  
  Future<dynamic> delete(String path, {bool auth = true}) =>  // kirim permintaan HTTP DELETE
      _kirim('DELETE', path, auth: auth);
    /// Mengunduh berkas Excel (.xlsx) dari server. Gagal => ApiException dengan pesan dari server.
  Future<Uint8List> unduhExcel(String path, {Map<String, String?>? query}) async {  // unduh file Excel biner dari endpoint server
    final headers = <String, String>{'Accept': '*/*'};  // terima semua tipe konten untuk unduhan file
    final token = await tokenProvider?.call();  // ambil token autentikasi aktif
    if (token != null) headers['Authorization'] = 'Bearer $token';  // sisipkan header otorisasi jika token tersedia

    final http.Response res;  // penampung respons HTTP dari server
    try {  // jalankan request unduhan dengan batas waktu
      res = await _client.get(_uri(path, query), headers: headers).timeout(const Duration(seconds: 60));  // kirim GET unduh Excel maksimal 60 detik
    } on TimeoutException {  // tangani waktu tunggu request habis
      throw const ApiException('Server tidak merespons. Coba lagi.');  // lempar error timeout ke pemanggil
    } on SocketException {  // tangani perangkat tidak terhubung jaringan
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');  // lempar error koneksi jaringan
    } on http.ClientException {  // tangani kegagalan klien HTTP
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');  // lempar error koneksi ke pemanggil
    }

    final jenis = res.headers['content-type'] ?? '';  // baca tipe MIME dari header respons
    if (res.statusCode == 200 && jenis.contains('spreadsheetml')) return res.bodyBytes;  // kembalikan byte Excel jika respons valid

    _tangani(res, true); // gagal: melempar ApiException (401 ikut ditangani)
    throw const ApiException('Terjadi gangguan, coba lagi.');  // fallback error jika format bukan Excel
  }
  
  Uri _uri(String path, Map<String, String?>? query) {  // bangun URL lengkap beserta query parameter
    final params = <String, String>{};  // penampung query parameter yang valid
    query?.forEach((k, v) {  // saring parameter bernilai null atau kosong
      if (v != null && v.isNotEmpty) params[k] = v;  // masukkan hanya parameter yang berisi nilai
    });
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');  // gabungkan base URL dengan path endpoint
    return params.isEmpty ? uri : uri.replace(queryParameters: params);  // tempelkan query string bila ada parameter
  }

    Future<dynamic> _kirim(  // inti pengirim semua request JSON ke server
    String method,
    String path, {
    Map<String, String?>? query,
    Map<String, dynamic>? body,
    required bool auth,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};  // minta respons dalam format JSON
    if (method != 'GET') headers['Content-Type'] = 'application/json'; // <-- UBAH (dulu: method == 'POST')
    if (auth) {  // tambahkan header token jika endpoint butuh autentikasi
      final token = await tokenProvider?.call();  // ambil token sesi dari penyimpanan
      if (token != null) headers['Authorization'] = 'Bearer $token';  // pasang Bearer token ke header
    }

    final uri = _uri(path, query);  // susun URI tujuan request
    final http.Response res;  // penampung hasil respons HTTP
    try {  // eksekusi permintaan HTTP dan tangani error jaringan
      // <-- UBAH: tiga baris "final permintaan = method == 'GET' ? ... : ..." diganti blok ini
      final isi = jsonEncode(body ?? <String, dynamic>{});  // serialisasi body request ke string JSON
      final permintaan = switch (method) {  // pilih method HTTP sesuai parameter
        'GET' => _client.get(uri, headers: headers),  // jalankan request GET
        'PUT' => _client.put(uri, headers: headers, body: isi),  // jalankan request PUT dengan body JSON
        'DELETE' => _client.delete(uri, headers: headers),  // jalankan request DELETE
        _ => _client.post(uri, headers: headers, body: isi),  // default jalankan request POST dengan body JSON
      };
      res = await permintaan.timeout(ApiConfig.timeout);  // tunggu respons dengan batas waktu konfigurasi
    } on TimeoutException {  // tangani permintaan melebihi batas waktu
      throw const ApiException('Server tidak merespons. Coba lagi.');  // lempar error timeout
    } on SocketException {  // tangani kegagalan koneksi jaringan
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');  // lempar error tidak ada koneksi
    } on http.ClientException {  // tangani kegagalan klien HTTP
      throw const ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');  // lempar error koneksi gagal
    }
    return _tangani(res, auth);  // proses respons dan ekstrak bagian data
  }

  dynamic _tangani(http.Response res, bool auth) {  // validasi respons server dan lempar ApiException jika gagal
    Map<String, dynamic>? json;  // penampung hasil decode body JSON
    try {  // coba urai body respons sebagai objek JSON
      final d = jsonDecode(utf8.decode(res.bodyBytes));  // decode byte UTF-8 menjadi struktur JSON
      if (d is Map<String, dynamic>) json = d;  // simpan hanya jika berbentuk objek Map
    } catch (_) {  // abaikan gagal decode bila respons bukan JSON
      // Bukan JSON (mis. halaman error Apache); ditangani sebagai gangguan di bawah.
    }

    final kode = res.statusCode;  // ambil kode status HTTP
    if (kode >= 200 && kode < 300 && json != null && json['success'] == true) {  // sukses jika status 2xx dan flag success benar
      return json['data'];  // kembalikan payload data ke pemanggil
    }

    if (kode == 401 && auth) onUnauthorized?.call();  // picu logout otomatis saat sesi tidak valid

    final m = json?['message'];  // ambil pesan error bawaan dari JSON server
    var pesan = m is String ? m : 'Terjadi gangguan, coba lagi.';  // gunakan pesan default bila server tak mengirim teks
    if (kode >= 500) pesan = 'Terjadi gangguan, coba lagi.';  // samarkan detail error internal server 5xx

    if (kode == 403) pesan = 'Anda tidak memiliki akses.';  // tampilkan pesan khusus untuk akses ditolak
    if (kode == 429) pesan = 'Terlalu banyak percobaan, coba lagi nanti.';  // tampilkan pesan batas percobaan terlalu sering
    // 409 dan 422: pesan dari server ditampilkan apa adanya.

    final errors = <String, String>{};  // penampung peta error validasi tiap field
    final e = json?['errors'];  // ambil objek rincian error dari respons
    if (e is Map) {  // konversi setiap pasangan field-pesan ke string
      e.forEach((k, v) => errors['$k'] = '$v');  // simpan pesan validasi berdasarkan nama field
    }
    throw ApiException(pesan, statusCode: kode, errors: errors);  // lempar pengecualian lengkap ke pemanggil
  }
}
