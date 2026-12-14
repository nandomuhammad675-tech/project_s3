import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/locale_service.dart';

/// Jenis tampilan ikon & warna aksen pada pop-up dialog aplikasi.
enum TipeDialog { konfirmasi, bahaya, sukses, info }

/// Menampilkan dialog kustom dengan animasi pop-up lembut (scale + fade).
Future<T?> tampilkanDialogAnimasi<T>({
  required BuildContext context,
  required Widget Function(BuildContext dialogContext) builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, animation, secondaryAnimation) =>
        builder(dialogContext),
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final scale = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      final fade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
      );
      return FadeTransition(
        opacity: fade,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.88, end: 1.0).animate(scale),
          child: child,
        ),
      );
    },
  );
}

/// Dialog konfirmasi interaktif standar SI-KESA untuk seluruh aplikasi.
Future<bool?> tampilkanDialogKonfirmasi(
  BuildContext context, {
  required String judul,
  required String pesan,
  String? detailTambahan,
  String? labelBatal,
  String? labelKonfirmasi,
  TipeDialog tipe = TipeDialog.konfirmasi,
  IconData? ikon,
  Widget? kontenTambahan,
}) {
  final (Color warna, Color latarIkon, IconData ikonBawaan) = switch (tipe) {
    TipeDialog.bahaya => (
        AppColors.accentRed,
        AppColors.accentRed.withValues(alpha: 0.12),
        Icons.delete_outline_rounded,
      ),
    TipeDialog.sukses => (
        AppColors.success,
        AppColors.success.withValues(alpha: 0.12),
        Icons.check_circle_outline_rounded,
      ),
    TipeDialog.info => (
        AppColors.headerGreen,
        AppColors.headerGreen.withValues(alpha: 0.12),
        Icons.info_outline_rounded,
      ),
    TipeDialog.konfirmasi => (
        AppColors.primary,
        AppColors.primary.withValues(alpha: 0.14),
        Icons.help_outline_rounded,
      ),
  };

  return tampilkanDialogAnimasi<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.white,
      elevation: 10,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.of(ctx).pop(false),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 20, color: AppColors.textMuted),
                ),
              ),
            ),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: latarIkon,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon ?? ikonBawaan, size: 32, color: warna),
            ),
            const SizedBox(height: 14),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                height: 1.48,
                color: AppColors.textMuted,
              ),
            ),
            if (detailTambahan != null && detailTambahan.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.toggleBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  detailTambahan,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
            if (kontenTambahan != null) ...[
              const SizedBox(height: 12),
              kontenTambahan,
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textDark,
                        backgroundColor: AppColors.toggleBg,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        labelBatal ?? AppStrings.t('Batal'),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: warna,
                        foregroundColor: Colors.white,
                        elevation: 3,
                        shadowColor: warna.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        labelKonfirmasi ?? AppStrings.t('Simpan'),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dialog informasi/sukses satu tombol dengan animasi halus.
Future<void> tampilkanDialogInfo(
  BuildContext context, {
  required String judul,
  required String pesan,
  String? labelTombol,
  TipeDialog tipe = TipeDialog.sukses,
  IconData? ikon,
}) {
  final (Color warna, Color latarIkon, IconData ikonBawaan) = switch (tipe) {
    TipeDialog.bahaya => (
        AppColors.accentRed,
        AppColors.accentRed.withValues(alpha: 0.12),
        Icons.error_outline_rounded,
      ),
    TipeDialog.sukses => (
        AppColors.success,
        AppColors.success.withValues(alpha: 0.12),
        Icons.check_circle_rounded,
      ),
    TipeDialog.konfirmasi => (
        AppColors.primary,
        AppColors.primary.withValues(alpha: 0.14),
        Icons.notifications_active_outlined,
      ),
    TipeDialog.info => (
        AppColors.headerGreen,
        AppColors.headerGreen.withValues(alpha: 0.12),
        Icons.info_rounded,
      ),
  };

  return tampilkanDialogAnimasi<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.white,
      elevation: 10,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(color: latarIkon, shape: BoxShape.circle),
              child: Icon(ikon ?? ikonBawaan, size: 34, color: warna),
            ),
            const SizedBox(height: 14),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                height: 1.48,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: warna,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  labelTombol ?? AppStrings.t('Tutup'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
