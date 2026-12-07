import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/app_header.dart';

class SiswaHeader extends StatelessWidget {  // header halaman beranda portal siswa
  const SiswaHeader({super.key});  // konstruktor header portal siswa

  @override
  Widget build(BuildContext context) {  // bangun tampilan header sapaan siswa
    return const AppHeader(  // gunakan kerangka header standar aplikasi
      left: Column(  // susun judul portal dan pesan sambutan vertikal
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(  // judul utama portal siswa
            'Portal Siswa',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(  // sapaan selamat datang di aplikasi
            'Selamat Datang Di SI-KESA',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 2),
          Text(  // pesan penyemangat singkat di bawah sapaan
            'Semoga Hari Ini Menyenangkan!',
            style: TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }
}