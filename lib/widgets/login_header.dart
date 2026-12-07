import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

class LoginHeader extends StatelessWidget {  // header halaman login berisi logo dan identitas sekolah
  const LoginHeader({super.key});  // konstruktor header login

  @override
  Widget build(BuildContext context) {  // bangun tampilan header login
    return Container(  // wadah utama header berlatar gradasi hijau
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 24,  // beri jarak aman dari status bar
        24,
        56, // ruang kosong untuk toggle Guru/Wali nanti
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(  // gradasi hijau dari atas ke bawah
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.headerGreen, Color(0xFF3F4C27)],
        ),
      ),
      child: Column(  // susun logo, nama, dan moto sekolah vertikal
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(  // tampilkan logo sekolah dari aset lokal
            'assets/images/logo_sekolah.png',
            height: 72,
            cacheHeight: 216,  // optimalkan ukuran cache gambar di memori
          ),
          const SizedBox(height: 12),
          const Text(  // tampilkan nama sekolah
            'SD Negeri Kedungsari 1',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          const Text(  // tampilkan visi atau moto singkat sekolah
            'Cerdas, Kreatif, Beriman, Berwawasan Lingkungan dan Inovatif',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}