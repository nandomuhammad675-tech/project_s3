import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';

class PrimaryButton extends StatelessWidget {  // tombol aksi utama selebar layar dengan state loading
  final String label;  // teks yang ditampilkan di dalam tombol
  final VoidCallback? onPressed; // null = tombol nonaktif
  final bool loading;  // status proses untuk menampilkan indikator muat

  const PrimaryButton({  // konstruktor tombol utama
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {  // bangun tampilan tombol utama
    final nonaktif = !loading && onPressed == null;
    return SizedBox(  // atur ukuran tombol penuh horizontal dengan tinggi tetap
      width: double.infinity,
      height: 52,
      child: ElevatedButton(  // tombol utama bergaya terisi
        onPressed: loading ? null : onPressed,  // nonaktifkan klik saat sedang loading
        style: ElevatedButton.styleFrom(  // atur warna dan bentuk tombol utama
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: nonaktif
              ? AppColors.primary.withValues(alpha: 0.5)
              : AppColors.primary,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: loading  // tampilkan logo loader SI-KESA saat loading
            ? const LoadingIndicator.small(size: 28)
            : Text(  // teks label tombol saat tidak loading
                label,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}
