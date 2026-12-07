import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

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
    return SizedBox(  // atur ukuran tombol penuh horizontal dengan tinggi tetap
      width: double.infinity,
      height: 52,
      child: ElevatedButton(  // tombol utama bergaya terisi
        onPressed: loading ? null : onPressed,  // nonaktifkan klik saat sedang loading
        style: ElevatedButton.styleFrom(  // atur warna dan bentuk tombol utama
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: loading  // tampilkan spinner jika loading, atau teks label
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(  // indikator loading putih di tengah tombol
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(  // teks label tombol saat tidak loading
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}