import 'package:flutter/material.dart';

/// Kumpulan warna dari desain Figma.
class AppColors {  // palet warna terpusat aplikasi
  AppColors._();  // konstruktor privat karena semua warna statis

  static const Color primary = Color(0xFFE8963C);    // oranye: tombol & tab aktif
  static const Color headerGreen = Color(0xFF4B5A2F); // hijau olive (perkiraan)
  static const Color textDark = Color(0xFF4A2E06);   // judul & label
  static const Color textTab = Color(0xFF4A4636);    // tab tidak aktif
  static const Color textHint = Color(0xFF847743);   // placeholder input
  static const Color textMuted = Color(0xFF8A8368);  // teks bantuan bawah
  static const Color border = Color(0xFFD8D2BC);     // garis tepi input & toggle
  static const Color toggleBg = Color(0xFFFBF8F1);   // latar kotak toggle
  static const Color white = Color(0xFFFFFFFF);  // warna putih dasar latar

    // Aksen kartu menu Guru (biru, oranye, merah) dan kartu krem.
  static const Color accentBlue = Color(0xFF2F80D4);  // warna aksen biru kartu menu guru
  static const Color accentOrange = Color(0xFFF5A623);  // warna aksen oranye kartu menu guru
  static const Color accentRed = Color(0xFFE53935);  // warna aksen merah untuk peringatan
  static const Color cardBeige = Color(0xFFF3EFE3);  // warna latar krem untuk kartu
  static const Color navActive = Color(0xFFF2B84B); // ikon & label tab aktif (bilah bawah Guru)
  static const Color success = Color(0xFF2E8B57);  // warna hijau untuk status berhasil
}

/// Tema global aplikasi.
class AppTheme {  // penyedia konfigurasi tema global aplikasi
  AppTheme._();  // konstruktor privat agar tidak diinstansiasi

  static ThemeData get light => ThemeData(  // tema terang utama aplikasi
        useMaterial3: true,
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: AppColors.white,
        colorScheme: ColorScheme.fromSeed(  // skema warna berbasis warna primer
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
        // Notifikasi (SnackBar) di seluruh aplikasi: melayang, membulat, mengikuti warna aplikasi.
        snackBarTheme: SnackBarThemeData(  // gaya default SnackBar melayang
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textDark,
          elevation: 6,
          insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          contentTextStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          actionTextColor: AppColors.navActive,
        ),
      );
}