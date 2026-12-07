import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Bilah bawah Guru sesuai desain: Home, Jadwal, Absen, Profil. Tab aktif berwarna emas.
class GuruBottomNav extends StatelessWidget {  // bilah navigasi bawah khusus portal guru
  final int currentIndex;  // indeks tab yang sedang aktif
  final ValueChanged<int> onTap;  // callback saat pengguna memilih tab lain

  const GuruBottomNav({super.key, required this.currentIndex, required this.onTap});  // konstruktor bilah navigasi bawah guru

  static const _items = [  // daftar pasangan ikon dan label setiap tab
    (Icons.home_rounded, 'Home'),
    (Icons.edit_calendar, 'Jadwal'),
    (Icons.fact_check, 'Absen'),
    (Icons.person, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {  // bangun tampilan bilah navigasi bawah
    return Container(  // wadah bilah navigasi berlatar hijau header
      color: AppColors.headerGreen,
      child: SafeArea(  // jaga jarak aman dari area gestur bawah
        top: false, // ruang bawah mengikuti tombol navigasi HP
        child: SizedBox(
          height: 64,
          child: Row(  // susun semua item tab sejajar horizontal
            children: List.generate(_items.length, (i) {  // bangun setiap item tab berdasarkan daftar
              final aktif = i == currentIndex;  // cek apakah tab ini sedang dipilih
              final warna = aktif ? AppColors.navActive : Colors.white;  // warna emas untuk aktif dan putih untuk lainnya
              return Expanded(
                child: InkWell(  // area ketuk untuk berpindah ke tab ini
                  onTap: () => onTap(i),  // kirim indeks tab terpilih ke induk
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_items[i].$1, color: warna, size: 28),  // tampilkan ikon menu tab
                      const SizedBox(height: 2),
                      Text(  // tampilkan label teks di bawah ikon
                        _items[i].$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
                          color: warna,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}