import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/screens/guru/guru_main_screen.dart';
import 'package:si_kesa/screens/wali/siswa_main_screen.dart';
import 'package:si_kesa/services/auth_service.dart';

/// Layar pertama aplikasi. Menampilkan logo sebentar sambil mengecek sesi:
/// ada token Guru -> portal Guru, ada token Wali -> portal Wali, selain itu ke login.
/// Token yang sudah mati ketahuan di layar berikutnya (401 -> kembali ke Login).
class SplashScreen extends StatefulWidget {  // layar pembuka saat aplikasi dijalankan
  const SplashScreen({super.key});  // konstruktor layar splash

  @override
  State<SplashScreen> createState() => _SplashScreenState();  // buat state layar splash
}

class _SplashScreenState extends State<SplashScreen>  // pengelola state layar splash
    with SingleTickerProviderStateMixin {  // penyedia ticker untuk satu animasi
  /// Lama minimal splash tampil (ubah di sini kalau mau lebih cepat/lambat).
  static const Duration _durasiMinimal = Duration(milliseconds: 2500);  // batas waktu minimal tampilan splash

  late final AnimationController _anim = AnimationController(  // pengatur animasi masuk logo
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();  // langsung jalankan animasi saat dibuat

  late final Animation<double> _fade =  // animasi transparansi muncul perlahan
      CurvedAnimation(parent: _anim, curve: Curves.easeOut);
  late final Animation<double> _skala = Tween<double>(begin: 0.8, end: 1.0)  // animasi skala membesar dari 0.8 ke 1
      .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutBack));

  @override
  void initState() {  // inisialisasi state saat layar mulai tampil
    super.initState();  // jalankan inisialisasi bawaan Flutter
    _lanjut();  // mulai cek sesi dan navigasi berikutnya
  }

  Future<void> _lanjut() async {  // cek status login lalu arahkan ke layar tujuan
    // Cek sesi dan tunggu durasi minimal berjalan bersamaan.
    final cekSesi = AuthService.peran().then<Peran?>((p) => p, onError: (_) => null);  // ambil peran tersimpan atau null jika gagal
    await Future<void>.delayed(_durasiMinimal);  // tunggu minimal durasi splash selesai
    final peran = await cekSesi;  // tunggu hasil pengecekan sesi selesai
    if (!mounted) return;  // batal navigasi jika layar sudah ditutup

    final Widget tujuan = switch (peran) {  // tentukan halaman tujuan berdasarkan peran
      Peran.guru => const GuruMainScreen(),  // arahkan ke beranda utama guru
      Peran.wali => const SiswaMainScreen(),  // arahkan ke beranda utama wali siswa
      null => const LoginScreen(),  // arahkan ke layar login jika belum masuk
    };

    Navigator.of(context).pushReplacement(  // ganti layar splash dengan halaman tujuan
      PageRouteBuilder<void>(  // rute khusus dengan transisi pudar
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => tujuan,  // kembalikan widget halaman tujuan
        transitionsBuilder: (_, animation, __, child) =>  // bangun animasi transisi antar layar
            FadeTransition(opacity: animation, child: child),  // efek pudar masuk ke halaman berikutnya
      ),
    );
  }

  @override
  void dispose() {  // bersihkan resource saat layar ditutup
    _anim.dispose();  // hentikan dan bebaskan controller animasi
    super.dispose();  // jalankan pembersihan bawaan Flutter
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan layar splash
    return Scaffold(  // kerangka utama layar splash
      body: Container(  // wadah latar belakang layar penuh
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(  // gradasi hijau khas aplikasi
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.headerGreen, Color(0xFF3F4C27)],
          ),
        ),
        child: SafeArea(  // hindari tumpang tindih dengan area sistem
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FadeTransition(  // terapkan animasi pudar pada logo
                    opacity: _fade,
                    child: ScaleTransition(  // terapkan animasi skala pada logo
                      scale: _skala,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(  // tampilkan gambar logo sekolah
                            'assets/images/logo_sekolah.png',
                            height: 110,
                            cacheHeight: 330,
                          ),
                          const SizedBox(height: 20),
                          const Text(  // teks nama singkat aplikasi
                            'SI-KESA',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(  // teks nama resmi sekolah
                            'SD Negeri Kedungsari 1',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              FadeTransition(  // animasi pudar untuk indikator memuat
                opacity: _fade,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(  // indikator proses pengecekan sesi
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.navActive),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
