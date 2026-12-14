import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Bilah bawah Guru sesuai desain: Home, Jadwal, Absen (khusus Wali Kelas), Profil. Tab aktif berwarna emas.
class GuruBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool tampilAbsen;

  const GuruBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.tampilAbsen = true,
  });

  static const _semua = [
    (0, Icons.home_rounded, 'Home'),
    (1, Icons.edit_calendar, 'Jadwal'),
    (2, Icons.fact_check, 'Absen'),
    (3, Icons.person, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final items = tampilAbsen ? _semua : _semua.where((e) => e.$1 != 2).toList();
    return Container(
      color: AppColors.headerGreen,
      child: SafeArea(
        top: false, // ruang bawah mengikuti tombol navigasi HP
        child: SizedBox(
          height: 64,
          child: Row(
            children: items.map((item) {
              final tabIndex = item.$1;
              final aktif = tabIndex == currentIndex;
              final warna = aktif ? AppColors.navActive : Colors.white;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(tabIndex),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.$2, color: warna, size: 28),
                      const SizedBox(height: 2),
                      Text(
                        item.$3,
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
            }).toList(),
          ),
        ),
      ),
    );
  }
}