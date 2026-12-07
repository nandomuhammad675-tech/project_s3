import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/screens/splash/splash_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();  // kunci global navigasi antar layar
final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey<ScaffoldMessengerState>();  // kunci global untuk tampilkan notifikasi
bool _sesiBerakhirDiproses = false;  // penanda proses sesi berakhir sedang berjalan

/// Server membalas 401 pada request ber-token (token habis, atau siswa tidak lagi aktif):
/// hapus token lokal lalu kembali ke layar login (KONTRAK_API.md bagian 0).
Future<void> _sesiBerakhir() async {  // tangani sesi berakhir akibat respons 401
  if (_sesiBerakhirDiproses) return; // beberapa request bisa gagal bersamaan
  _sesiBerakhirDiproses = true;  // kunci agar tidak diproses ganda
  try {  // jalankan pembersihan sesi dan pindah ke login
    await AuthService.keluar();  // hapus token dan data sesi lokal
    _navigatorKey.currentState?.pushAndRemoveUntil(  // pindah ke login dan hapus semua riwayat layar
      MaterialPageRoute(builder: (_) => const LoginScreen()),  // buat rute menuju halaman login
      (route) => false,  // hapus seluruh rute sebelumnya
    );
    final messenger = _messengerKey.currentState;  // ambil pengelola notifikasi aktif
    if (messenger != null) {  // pastikan messenger tersedia sebelum tampilkan pesan
      tampilkanNotifikasiDi(  // tampilkan peringatan sesi berakhir
        messenger,
        'Sesi berakhir. Silakan masuk lagi.',
        jenis: JenisNotifikasi.peringatan,
      );
    }
  } finally {  // buka kembali kunci proses sesi berakhir
    _sesiBerakhirDiproses = false;  // izinkan penanganan sesi berakhir berikutnya
  }
}

void main() {  // titik masuk utama aplikasi Flutter
  WidgetsFlutterBinding.ensureInitialized();  // pastikan binding Flutter siap sebelum inisialisasi
  ApiClient.instance.tokenProvider = AuthService.token;  // pasang penyedia token untuk setiap request API
  ApiClient.instance.onUnauthorized = _sesiBerakhir;  // pasang callback saat server membalas 401
  runApp(const SiKesaApp());  // jalankan widget akar aplikasi
}

class SiKesaApp extends StatelessWidget {  // widget akar aplikasi SI-KESA
  const SiKesaApp({super.key});  // konstruktor konstan widget utama

  @override
  Widget build(BuildContext context) {  // bangun struktur utama aplikasi Material
    return MaterialApp(  // konfigurasi aplikasi MaterialApp global
      title: 'SI-KESA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      home: const SplashScreen(),  // layar pertama saat aplikasi dibuka
    );
  }
}
