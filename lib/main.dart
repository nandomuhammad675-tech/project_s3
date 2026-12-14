import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/screens/splash/splash_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey<ScaffoldMessengerState>();
bool _sesiBerakhirDiproses = false;

/// Server membalas 401 pada request ber-token (token habis, atau siswa tidak lagi aktif):
/// hapus token lokal lalu kembali ke layar login (KONTRAK_API.md bagian 0).
Future<void> _sesiBerakhir() async {
  if (_sesiBerakhirDiproses) return;
  _sesiBerakhirDiproses = true;
  try {
    await AuthService.keluar();
    _navigatorKey.currentState?.pushAndRemoveUntil(
      buatRuteHalaman(const LoginScreen()),
      (route) => false,
    );
    final messenger = _messengerKey.currentState;
    if (messenger != null) {
      tampilkanNotifikasiDi(
        messenger,
        'Sesi Anda telah berakhir. Silakan masuk kembali.',
        jenis: JenisNotifikasi.peringatan,
      );
    }
  } finally {
    _sesiBerakhirDiproses = false;
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.statusBarStyle);
  pasangNavigatorNotifikasi(_navigatorKey);
  NotifikasiAppService.instance.mintaIzinSistem();
  ApiClient.instance.tokenProvider = AuthService.token;
  ApiClient.instance.onUnauthorized = _sesiBerakhir;
  runApp(const SiKesaApp());
}

class SiKesaApp extends StatelessWidget {
  const SiKesaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.statusBarStyle,
      child: MaterialApp(
        title: 'SI-KESA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _messengerKey,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final bottomInset = mq.viewPadding.bottom;
          if (bottomInset <= 0 || child == null) {
            return child ?? const SizedBox.shrink();
          }
          final adjustedKeyboard =
              (mq.viewInsets.bottom - bottomInset).clamp(0.0, double.infinity);
          return Column(
            children: [
              Expanded(
                child: MediaQuery(
                  data: mq.copyWith(
                    padding: mq.padding.copyWith(bottom: 0),
                    viewPadding: mq.viewPadding.copyWith(bottom: 0),
                    viewInsets: mq.viewInsets.copyWith(bottom: adjustedKeyboard),
                  ),
                  child: child,
                ),
              ),
              Container(
                height: bottomInset,
                width: double.infinity,
                color: Colors.black,
              ),
            ],
          );
        },
        home: const SplashScreen(),
      ),
    );
  }
}
