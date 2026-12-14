import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_dialog.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Pusat notifikasi dalam aplikasi SI-KESA (Guru & Siswa).
class NotifikasiScreen extends StatelessWidget {
  const NotifikasiScreen({super.key});

  (IconData, Color) _gayaKategori(String kategori) => switch (kategori) {
        'absensi' => (Icons.fact_check_rounded, AppColors.success),
        'nilai' => (Icons.grade_rounded, AppColors.accentBlue),
        'disiplin' => (Icons.assignment_late_rounded, AppColors.accentRed),
        'jadwal' => (Icons.calendar_month_rounded, AppColors.primary),
        'piket' => (Icons.cleaning_services_rounded, AppColors.headerGreen),
        _ => (Icons.notifications_active_rounded, AppColors.primary),
      };

  String _formatWaktu(DateTime w) {
    final now = DateTime.now();
    final diff = now.difference(w);
    if (diff.inMinutes < 1) return tr('Baru saja', 'Just now');
    if (diff.inMinutes < 60) {
      return tr('${diff.inMinutes} menit lalu', '${diff.inMinutes}m ago');
    }
    if (diff.inHours < 24 && now.day == w.day) {
      final hh = w.hour.toString().padLeft(2, '0');
      final mm = w.minute.toString().padLeft(2, '0');
      return '${AppStrings.t('Hari Ini')}, $hh:$mm';
    }
    return DateFormatter.lengkap(w);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(
        title: AppStrings.t('Notifikasi'),
        builder: (tinggiHeader) => ListenableBuilder(
          listenable: NotifikasiAppService.instance,
          builder: (context, child) {
            final svc = NotifikasiAppService.instance;
            final items = svc.daftar;

            if (items.isEmpty) {
              return RefreshIndicator(
                color: AppColors.primary,
                edgeOffset: tinggiHeader,
                onRefresh: () async {},
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(24, tinggiHeader + 64, 24, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: AppColors.cardBeige,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          size: 40,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.t('Belum ada pemberitahuan'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.t(
                        'Semua pemberitahuan aktivitas terbaru akan muncul di sini.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              color: AppColors.primary,
              edgeOffset: tinggiHeader,
              onRefresh: () async {},
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, tinggiHeader + 14, 16, 28),
                itemCount: items.length + 1,
                itemBuilder: (context, idx) {
                  if (idx == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          if (svc.jumlahBelumDibaca > 0)
                            TextButton.icon(
                              onPressed: () async {
                                await svc.tandaiSemuaDibaca();
                                if (!context.mounted) return;
                                tampilkanNotifikasi(
                                  context,
                                  tr(
                                    'Semua pemberitahuan ditandai sudah dibaca.',
                                    'All notifications marked as read.',
                                  ),
                                  jenis: JenisNotifikasi.berhasil,
                                  durasi: const Duration(seconds: 2),
                                );
                              },
                              icon: const Icon(Icons.done_all_rounded, size: 17),
                              label: Text(
                                AppStrings.t('Tandai semua dibaca'),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.headerGreen,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                            ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () async {
                              final ok = await tampilkanDialogKonfirmasi(
                                context,
                                judul: tr('Hapus Semua Notifikasi?', 'Clear All Notifications?'),
                                pesan: tr(
                                  'Semua riwayat pemberitahuan dalam aplikasi akan dihapus.',
                                  'All in-app notification history will be cleared.',
                                ),
                                labelKonfirmasi: AppStrings.t('Hapus'),
                                tipe: TipeDialog.bahaya,
                              );
                              if (ok == true) {
                                await svc.hapusSemua();
                              }
                            },
                            icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                            label: Text(
                              AppStrings.t('Hapus Semua'),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.accentRed,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final item = items[idx - 1];
                  final (ikon, warna) = _gayaKategori(item.kategori);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => svc.hapus(item.id),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: AppColors.accentRed,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                      ),
                      child: Material(
                        color: item.dibaca
                            ? AppColors.white
                            : AppColors.toggleBg,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () => svc.tandaiDibaca(item.id),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: item.dibaca
                                    ? AppColors.border.withValues(alpha: 0.7)
                                    : AppColors.primary.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: warna.withValues(alpha: 0.13),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(ikon, color: warna, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.judul,
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 13.5,
                                                fontWeight: item.dibaca
                                                    ? FontWeight.w600
                                                    : FontWeight.w700,
                                                color: AppColors.textDark,
                                              ),
                                            ),
                                          ),
                                          if (!item.dibaca)
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.pesan,
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 12.5,
                                          height: 1.4,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _formatWaktu(item.waktu),
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 11,
                                          color: AppColors.textMuted.withValues(alpha: 0.8),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
