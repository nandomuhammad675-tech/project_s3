import 'package:flutter/material.dart'; // Import komponen UI Material Design Flutter

/// Kumpulan warna dari desain Figma (ubah kode hex 0xFF... di sini untuk live edit warna Mobile!).
class AppColors {
  AppColors._(); // Constructor private (hanya konstanta warna)

  static const Color primary = Color(0xFFE8963C);    // Oranye utama: tombol & tab aktif
  static const Color headerGreen = Color(0xFF4B5A2F); // Hijau olive: warna header atas
  static const Color textDark = Color(0xFF4A2E06);   // Coklat gelap: judul & label utama
  static const Color textTab = Color(0xFF4A4636);    // Warna teks tab tidak aktif
  static const Color textHint = Color(0xFF847743);   // Warna placeholder di dalam input
  static const Color textMuted = Color(0xFF8A8368);  // Warna teks keterangan/bantuan bawah
  static const Color border = Color(0xFFD8D2BC);     // Warna garis tepi input & toggle
  static const Color toggleBg = Color(0xFFFBF8F1);   // Warna latar kotak toggle role/semester
  static const Color white = Color(0xFFFFFFFF);      // Putih bersih (latar halaman & kartu)

    // Aksen kartu menu Guru (biru, oranye, merah) dan kartu krem.
  static const Color accentBlue = Color(0xFF2F80D4);   // Biru aksen kartu menu
  static const Color accentOrange = Color(0xFFF5A623); // Oranye aksen kartu menu
  static const Color accentRed = Color(0xFFE53935);    // Merah aksen peringatan/disiplin
  static const Color cardBeige = Color(0xFFF3EFE3);    // Krem latar kartu informasi
  static const Color navActive = Color(0xFFF2B84B);    // Kuning emas ikon & label bottom nav aktif
  static const Color success = Color(0xFF2E8B57);      // Hijau status berhasil/hadir
}

/// Tema global aplikasi Flutter (dipasang di MaterialApp dalam main.dart).
class AppTheme {
  AppTheme._(); // Constructor private

  static ThemeData get light => ThemeData( // Pengaturan tema terang global
        useMaterial3: true, // Pakai desain Material 3 terbaru
        fontFamily: 'Poppins', // Font default seluruh aplikasi
        scaffoldBackgroundColor: AppColors.white, // Warna latar semua layar
        colorScheme: ColorScheme.fromSeed( // Skema warna otomatis berbasis warna oranye utama
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
        // Notifikasi (SnackBar) di seluruh aplikasi: melayang, membulat, mengikuti warna aplikasi.
        snackBarTheme: SnackBarThemeData( // Gaya popup toast/snackbar di bagian bawah layar
          behavior: SnackBarBehavior.floating, // Melayang (tidak menempel penuh ke tepi)
          backgroundColor: AppColors.textDark, // Latar coklat gelap
          elevation: 6, // Tinggi bayangan
          insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16), // Jarak tepi kiri-kanan-bawah
          contentTextStyle: const TextStyle( // Gaya teks pesan di dalam SnackBar
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), // Sudut membulat
          actionTextColor: AppColors.navActive, // Warna tombol aksi di SnackBar
        ),
      );
}