import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/app_header.dart';

class GuruHeader extends StatelessWidget {  // header khusus halaman beranda portal guru
  const GuruHeader({super.key});  // konstruktor header portal guru

  @override
  Widget build(BuildContext context) {  // bangun header dengan sapaan untuk guru
    return const AppHeader(  // gunakan kerangka header gelombang standar
      left: Column(  // susun judul dan teks sapaan vertikal
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(  // judul utama portal guru
            'Portal Guru',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(  // teks ucapan selamat datang
            'Selamat Datang Di SI-KESA',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 2),
          Text(  // kalimat penyemangat harian di bagian bawah
            'Semoga Hari Ini Menyenangkan!',
            style: TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }
}