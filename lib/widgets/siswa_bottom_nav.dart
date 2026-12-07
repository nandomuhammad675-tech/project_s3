import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

class SiswaBottomNav extends StatelessWidget {  // bilah navigasi bawah untuk portal siswa
  final int currentIndex;  // indeks tab yang sedang aktif
  final ValueChanged<int> onTap;  // callback saat salah satu tab ditekan

  const SiswaBottomNav({  // konstruktor navigasi bawah siswa
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [  // daftar pasangan ikon dan label menu bawah
    (Icons.home_rounded, 'Home'),
    (Icons.grade_rounded, 'Nilai'),
    (Icons.fact_check, 'Absen'),
    (Icons.pending_actions, 'Disiplin'),
    (Icons.person, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {  // bangun tampilan bilah navigasi bawah
    return Container(  // wadah navigasi berlatar hijau header
      color: AppColors.headerGreen,
      child: SafeArea(  // hindari tumpang tindih dengan area navigasi sistem
        top: false, // ruang bawah mengikuti tombol navigasi HP
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_items.length, (i) {  // bangun tiap item navigasi sesuai urutan
              final active = i == currentIndex;  // cek apakah tab ini sedang dipilih
              final color = active ? Colors.white : Colors.white60;  // bedakan warna ikon dan teks aktif vs pasif
              return Expanded(
                child: InkWell(  // area klik tab dengan efek sentuhan
                  onTap: () => onTap(i),  // pindahkan tab aktif ke indeks i
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_items[i].$1, color: color, size: 26),  // ikon menu tab
                      const SizedBox(height: 2),
                      Text(  // label singkat menu tab
                        _items[i].$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.w400,
                          color: color,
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