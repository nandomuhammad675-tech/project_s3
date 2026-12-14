import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/utils/storage_keys.dart';

/// Item pemberitahuan di dalam pusat notifikasi SI-KESA.
class NotifikasiItem {
  final String id;
  final String judul;
  final String pesan;
  final String kategori; // absensi | nilai | disiplin | jadwal | piket | sistem
  final DateTime waktu;
  final bool dibaca;

  const NotifikasiItem({
    required this.id,
    required this.judul,
    required this.pesan,
    required this.kategori,
    required this.waktu,
    this.dibaca = false,
  });

  NotifikasiItem copyWith({bool? dibaca}) => NotifikasiItem(
        id: id,
        judul: judul,
        pesan: pesan,
        kategori: kategori,
        waktu: waktu,
        dibaca: dibaca ?? this.dibaca,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'pesan': pesan,
        'kategori': kategori,
        'waktu': waktu.toIso8601String(),
        'dibaca': dibaca,
      };

  factory NotifikasiItem.fromJson(Map<String, dynamic> j) => NotifikasiItem(
        id: '${j['id'] ?? ''}',
        judul: '${j['judul'] ?? ''}',
        pesan: '${j['pesan'] ?? ''}',
        kategori: '${j['kategori'] ?? 'sistem'}',
        waktu: DateTime.tryParse('${j['waktu'] ?? ''}') ?? DateTime.now(),
        dibaca: j['dibaca'] == true,
      );
}

/// Layanan pusat notifikasi dalam aplikasi + notifikasi bar sistem Android (local notification).
class NotifikasiAppService extends ChangeNotifier {
  NotifikasiAppService._();
  static final NotifikasiAppService instance = NotifikasiAppService._();

  static const MethodChannel _channel = MethodChannel('com.sikesa/notifications');
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const int _maksItem = 50;

  Peran _peranAktif = Peran.guru;
  List<NotifikasiItem> _daftar = const [];

  List<NotifikasiItem> get daftar => List.unmodifiable(_daftar);
  int get jumlahBelumDibaca => _daftar.where((e) => !e.dibaca).length;

  String _kunciPeran(Peran peran) =>
      peran == Peran.guru ? StorageKeys.notifikasiGuru : StorageKeys.notifikasiWali;

  /// Minta izin POST_NOTIFICATIONS di Android 13+.
  Future<void> mintaIzinSistem() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('requestPermission');
    } catch (_) {}
  }

  /// Muat riwayat notifikasi sesuai peran yang sedang login.
  Future<void> muatUntuk(Peran peran) async {
    _peranAktif = peran;
    try {
      final raw = await _storage.read(key: _kunciPeran(peran));
      if (raw == null || raw.isEmpty) {
        _daftar = const [];
      } else {
        final list = jsonDecode(raw) as List<dynamic>;
        _daftar = list
            .map((e) => NotifikasiItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      _daftar = const [];
    }
    notifyListeners();
  }

  Future<void> _simpan() async {
    try {
      final encoded = jsonEncode(_daftar.map((e) => e.toJson()).toList());
      await _storage.write(key: _kunciPeran(_peranAktif), value: encoded);
    } catch (_) {}
  }

  /// Tambahkan pemberitahuan baru ke pusat notifikasi dalam aplikasi dan tampilkan pula
  /// di bar notifikasi Android (luar aplikasi) bila [tampilkanLuarAplikasi] true.
  /// Jika [kunciUnik] sudah ada, notifikasi tidak diduplikasi.
  Future<void> kirim({
    required String judul,
    required String pesan,
    String kategori = 'sistem',
    String? kunciUnik,
    bool tampilkanLuarAplikasi = true,
  }) async {
    final id = kunciUnik ?? '${DateTime.now().millisecondsSinceEpoch}_${judul.hashCode}';
    if (kunciUnik != null && _daftar.any((e) => e.id == kunciUnik)) {
      return;
    }

    final item = NotifikasiItem(
      id: id,
      judul: judul,
      pesan: pesan,
      kategori: kategori,
      waktu: DateTime.now(),
    );

    final baru = [item, ..._daftar];
    _daftar = baru.length > _maksItem ? baru.sublist(0, _maksItem) : baru;
    notifyListeners();
    await _simpan();

    if (tampilkanLuarAplikasi && !kIsWeb) {
      try {
        await _channel.invokeMethod('showNotification', {
          'id': id.hashCode & 0x7FFFFFFF,
          'title': judul,
          'body': pesan,
        });
      } catch (_) {}
    }
  }

  Future<void> tandaiDibaca(String id) async {
    _daftar = [
      for (final item in _daftar)
        if (item.id == id) item.copyWith(dibaca: true) else item,
    ];
    notifyListeners();
    await _simpan();
  }

  Future<void> tandaiSemuaDibaca() async {
    _daftar = [for (final item in _daftar) item.copyWith(dibaca: true)];
    notifyListeners();
    await _simpan();
  }

  Future<void> hapus(String id) async {
    _daftar = _daftar.where((e) => e.id != id).toList();
    notifyListeners();
    await _simpan();
  }

  Future<void> hapusSemua() async {
    _daftar = const [];
    notifyListeners();
    await _simpan();
  }
}
