import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

class ErrorState extends StatelessWidget {  // widget tampilan saat terjadi galat muat data
  final String message;  // pesan kesalahan yang ditampilkan ke pengguna
  final VoidCallback? onRetry;  // aksi opsional saat tombol coba lagi ditekan

  const ErrorState({super.key, required this.message, this.onRetry});  // konstruktor tampilan kondisi galat

  @override
  Widget build(BuildContext context) {  // bangun tampilan ikon galat dan tombol ulang
    return Center(  // pusatkan konten pesan galat di layar
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(  // susun ikon, pesan, dan tombol secara vertikal
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: AppColors.textMuted),  // ikon awan terputus sebagai penanda gagal
            const SizedBox(height: 12),
            Text(  // tampilkan rincian pesan kesalahan
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            ),
            if (onRetry != null) ...[  // tampilkan tombol muat ulang jika callback tersedia
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),  // tombol untuk mencoba memuat data lagi
            ],
          ],
        ),
      ),
    );
  }
}
