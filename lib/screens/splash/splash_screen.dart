import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/screens/guru/guru_main_screen.dart';
import 'package:si_kesa/screens/wali/siswa_main_screen.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';

/// Layar pertama aplikasi. Menampilkan logo dengan font Poppins sambil mengecek sesi:
/// ada token Guru -> portal Guru, ada token Wali -> portal Wali, selain itu ke login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _durasiMinimal = Duration(milliseconds: 2400);

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  late final Animation<double> _fade =
      CurvedAnimation(parent: _anim, curve: Curves.easeOut);
  late final Animation<double> _skala = Tween<double>(begin: 0.82, end: 1.0)
      .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutBack));

  @override
  void initState() {
    super.initState();
    _lanjut();
  }

  Future<void> _lanjut() async {
    final cekSesi = AuthService.peran().then<Peran?>((p) => p, onError: (_) => null);
    await Future<void>.delayed(_durasiMinimal);
    final peran = await cekSesi;
    if (peran != null) {
      await NotifikasiAppService.instance.muatUntuk(peran);
    }
    if (!mounted) return;

    final Widget tujuan = switch (peran) {
      Peran.guru => const GuruMainScreen(),
      Peran.wali => const SiswaMainScreen(),
      null => const LoginScreen(),
    };

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (context, animation, secondaryAnimation) => tujuan,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.headerGreen, Color(0xFF3F4C27)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: FadeTransition(
                      opacity: _fade,
                      child: ScaleTransition(
                        scale: _skala,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/logo_sekolah.png',
                              height: 112,
                              cacheHeight: 336,
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'SI-KESA',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'SD Negeri Kedungsari 1',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr(
                                'Sistem Informasi Akademik Sekolah',
                                'School Academic Information System',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              FadeTransition(
                opacity: _fade,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 44),
                  child: LoadingIndicator.small(size: 38),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
