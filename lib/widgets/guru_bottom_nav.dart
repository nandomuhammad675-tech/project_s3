import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/locale_service.dart';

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
    (1, Icons.edit_calendar_rounded, 'Jadwal'),
    (2, Icons.fact_check_rounded, 'Absen'),
    (3, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final items = tampilAbsen ? _semua : _semua.where((e) => e.$1 != 2).toList();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.headerGreen,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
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
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3,
                        width: aktif ? 24 : 0,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: AppColors.navActive,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Icon(item.$2, color: warna, size: 26),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.t(item.$3),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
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
