import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/screens/splash/splash_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>(); // Kunci navigasi global agar bisa redirect ke Login dari luar Widget
final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey<ScaffoldMessengerState>(); // Kunci tampilkan SnackBar notifikasi secara global
bool _sesiBerakhirDiproses = false; // Flag cegah redirect 401 berjalan berulang bersamaan

/// Server membalas 401 pada request ber-token (token habis, atau siswa tidak lagi aktif):
/// hapus token lokal lalu kembali ke layar login (KONTRAK_API.md bagian 0).
Future<void> _sesiBerakhir() async { // Callback global otomatis saat API membalas 401 Unauthorized
  if (_sesiBerakhirDiproses) return; // Abaikan jika proses logout 401 sedang berjalan
  _sesiBerakhirDiproses = true;
  try {
    await AuthService.keluar(); // 1. Hapus token JWT dari FlutterSecureStorage
    _navigatorKey.currentState?.pushAndRemoveUntil( // 2. Bersihkan seluruh riwayat layar & lempar ke LoginScreen
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    final messenger = _messengerKey.currentState; // 3. Tampilkan pesan peringatan di bawah layar
    if (messenger != null) {
      tampilkanNotifikasiDi(
        messenger,
        'Sesi berakhir. Silakan masuk lagi.',
        jenis: JenisNotifikasi.peringatan,
      );
    }
  } finally {
    _sesiBerakhirDiproses = false;
  }
}

void main() { // Pintu masuk pertama aplikasi Flutter saat dijalankan
  WidgetsFlutterBinding.ensureInitialized(); // Wajib sebelum mengakses storage/plugin native
  ApiClient.instance.tokenProvider = AuthService.token; // Hubungkan ApiClient agar otomatis mengambil token JWT aktif
  ApiClient.instance.onUnauthorized = _sesiBerakhir; // Hubungkan handler otomatis jika server balas 401
  runApp(const SiKesaApp()); // Jalankan root widget aplikasi
}

class SiKesaApp extends StatelessWidget { // Widget utama aplikasi SI-KESA
  const SiKesaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SI-KESA', // Nama aplikasi
      debugShowCheckedModeBanner: false, // Sembunyikan pita merah "DEBUG" di pojok kanan atas
      theme: AppTheme.light, // Pakai tema & palet warna dari config/theme_config.dart
      navigatorKey: _navigatorKey, // Pasang kunci navigator global
      scaffoldMessengerKey: _messengerKey, // Pasang kunci notifikasi global
      home: const SplashScreen(), // Layar pertama: cek sesi token lalu arahkan ke Login / Guru / Wali
    );
  }
}
