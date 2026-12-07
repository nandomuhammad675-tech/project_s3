import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Keadaan "kosong": pesan ramah, bukan layar kosong.
class EmptyState extends StatelessWidget {  // widget tampilan saat data masih kosong
  final String message;  // pesan informasi kondisi kosong
  final IconData icon;  // ikon ilustrasi keadaan kosong

  const EmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined});  // konstruktor tampilan data kosong

  @override
  Widget build(BuildContext context) {  // bangun tampilan ikon dan pesan di tengah
    return Center(  // pusatkan konten keadaan kosong di layar
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(  // susun ikon di atas teks pesan
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textMuted),  // tampilkan ikon penanda data kosong
            const SizedBox(height: 8),
            Text(  // tampilkan pesan ramah untuk pengguna
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
          ],
        ),
      ),
    );
  }
}