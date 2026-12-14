import 'package:flutter/material.dart'; // Import komponen UI Material Design Flutter
import 'package:flutter/services.dart'; // Konfigurasi warna status bar dan ikon sistem HP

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

/// Transisi halaman halus (fade + slide lembut) untuk seluruh perpindahan layar Guru & Siswa.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final slide = Tween<Offset>(
      begin: const Offset(0.06, 0),
      end: Offset.zero,
    ).animate(curved);
    final fade = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(position: slide, child: child),
    );
  }
}

/// Membuat rute halaman dengan animasi transisi halus SI-KESA.
Route<T> buatRuteHalaman<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Tema global aplikasi Flutter (dipasang di MaterialApp dalam main.dart).
class AppTheme {
  AppTheme._(); // Constructor private

  /// Status bar atas transparan (ikon putih) & bilah tombol navigasi HP bawah hitam pekat (ikon putih).
  static const SystemUiOverlayStyle statusBarStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarDividerColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static ThemeData get light => ThemeData( // Pengaturan tema terang global
        useMaterial3: true, // Pakai desain Material 3 terbaru
        fontFamily: 'Poppins', // Font default seluruh aplikasi
        scaffoldBackgroundColor: AppColors.white, // Warna latar semua layar
        colorScheme: ColorScheme.fromSeed( // Skema warna otomatis berbasis warna oranye utama
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: AppPageTransitionsBuilder(),
            TargetPlatform.iOS: AppPageTransitionsBuilder(),
            TargetPlatform.windows: AppPageTransitionsBuilder(),
            TargetPlatform.macOS: AppPageTransitionsBuilder(),
            TargetPlatform.linux: AppPageTransitionsBuilder(),
          },
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          titleTextStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
          contentTextStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13.5,
            height: 1.45,
            color: AppColors.textMuted,
          ),
        ),
        snackBarTheme: SnackBarThemeData( // Fallback gaya SnackBar bila ada yang memanggil langsung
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
