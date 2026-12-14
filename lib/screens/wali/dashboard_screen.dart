import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/screens/wali/jadwal_kelas_screen.dart';
import 'package:si_kesa/screens/wali/jadwal_piket_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/guru_menu_card.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/siswa_data_card.dart';
import 'package:si_kesa/widgets/siswa_header.dart';

/// Beranda Wali Murid (Hanya Baca):
/// - Kartu Status Absensi Hari Ini (Poin 8)
/// - Pintasan Akses Cepat: Riwayat Absen, Rekap Nilai, Rekap Kedisiplinan, Jadwal Kelas, Jadwal Piket
/// - Data Diri Anak
class SiswaDashboardScreen extends StatefulWidget {
  /// Pindah tab pada SiswaMainScreen (1 Nilai, 2 Absen, 3 Disiplin).
  final ValueChanged<int> onBukaTab;
  const SiswaDashboardScreen({super.key, required this.onBukaTab});

  @override
  State<SiswaDashboardScreen> createState() => _SiswaDashboardScreenState();
}

class _MenuSiswa {
  final String judul;
  final String subjudul;
  final IconData ikon;
  final Color warna;
  final int? tab; // indeks tab di SiswaMainScreen; null = buka layar baru

  const _MenuSiswa(this.judul, this.subjudul, this.ikon, this.warna, {this.tab});
}

class _SiswaDashboardScreenState extends State<SiswaDashboardScreen> {
  static const _menu = [
    _MenuSiswa('Riwayat Absen', 'Lihat Riwayat Kehadiran', Icons.calendar_month, AppColors.accentOrange, tab: 2),
    _MenuSiswa('Rekap Nilai', 'Lihat Rekap Nilai', Icons.note_add, AppColors.accentBlue, tab: 1),
    _MenuSiswa('Rekap Kedisiplinan', 'Lihat Kedisiplinan Anak', Icons.assignment, AppColors.accentRed, tab: 3),
    _MenuSiswa('Jadwal Kelas', 'Lihat Jadwal Pelajaran', Icons.event_note, AppColors.headerGreen),
    _MenuSiswa('Jadwal Piket', 'Lihat Jadwal Piket Kelas', Icons.cleaning_services, AppColors.accentOrange),
  ];

  late Future<SiswaModel> _profil = _ambilProfilDanNotif();

  Future<SiswaModel> _ambilProfilDanNotif({bool refresh = false}) async {
    final s = await WaliService.profil(refresh: refresh);
    _sinkronNotifSiswa(s);
    return s;
  }

  Future<void> _sinkronNotifSiswa(SiswaModel s) async {
    final abs = s.absensiHariIni;
    if (abs == null || abs.status.isEmpty || abs.status == 'belum') return;
    final tglIso = abs.tanggal.isNotEmpty ? abs.tanggal : DateFormatter.iso(DateTime.now());
    final labelStatus = switch (abs.status) {
      'hadir' => tr('Hadir di sekolah', 'Present at school'),
      'sakit' => tr('Tercatat Sakit', 'Marked Sick'),
      'izin' => tr('Tercatat Izin', 'Marked Excused'),
      'alpa' => tr('Tidak hadir (Alpa)', 'Absent without notice'),
      'libur' => tr('Hari Libur', 'School Holiday'),
      _ => abs.status,
    };
    await NotifikasiAppService.instance.kirim(
      judul: tr('Status Kehadiran Hari Ini', "Today's Attendance Status"),
      pesan: '${s.nama} (${tr('Kelas', 'Class')} ${s.namaKelas}): $labelStatus.',
      kategori: 'absensi',
      kunciUnik: 'absen_wali_${tglIso}_${abs.status}',
    );
  }

  Future<void> _muat() async {
    setState(() {
      _profil = _ambilProfilDanNotif(refresh: true);
    });
    try {
      await _profil;
    } catch (_) {}
  }

  void _bukaMenu(_MenuSiswa m) {
    if (m.tab != null) {
      widget.onBukaTab(m.tab!);
      return;
    }
    if (m.judul == 'Jadwal Kelas') {
      Navigator.of(context).push(buatRuteHalaman(const JadwalKelasWaliScreen()));
      return;
    }
    if (m.judul == 'Jadwal Piket') {
      Navigator.of(context).push(buatRuteHalaman(const JadwalPiketWaliScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tinggiHeader = AppHeader.tinggi(context);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: RefreshIndicator(
              color: AppColors.primary,
              edgeOffset: tinggiHeader,
              onRefresh: _muat,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, tinggiHeader + 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FutureBuilder<SiswaModel>(
                      future: _profil,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return const SizedBox(height: 110, child: LoadingIndicator());
                        }
                        if (snap.hasError) {
                          return ErrorState(message: pesanDariError(snap.error!), onRetry: _muat);
                        }
                        final s = snap.data!;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kartuAbsensiHariIni(s.absensiHariIni),
                            const SizedBox(height: 20),
                            _aksesCepat(),
                            const SizedBox(height: 20),
                            SiswaDataCard(
                              nama: s.nama,
                              kelas: s.namaKelas,
                              nisn: s.nisn,
                              status: 'Aktif',
                              waliKelas: s.namaWaliKelas,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(top: 0, left: 0, right: 0, child: SiswaHeader()),
        ],
      ),
    );
  }

  Widget _kartuAbsensiHariIni(AbsensiHariIniModel? abs) {
    final status = abs?.status ?? 'belum';
    final tgl = (abs != null && abs.tanggal.isNotEmpty)
        ? (DateTime.tryParse(abs.tanggal) ?? DateTime.now())
        : DateTime.now();

    final (String label, String ket, Color warna, Color bg, IconData ikon) = switch (status) {
      'hadir' => (
          'Hadir',
          'Anak tercatat hadir di sekolah hari ini.',
          const Color(0xFF1E8449),
          const Color(0xFFEAF7EE),
          Icons.check_circle_outline,
        ),
      'sakit' => (
          'Sakit',
          'Anak tercatat sakit hari ini.',
          AppColors.accentBlue,
          const Color(0xFFEAF3FB),
          Icons.local_hospital_outlined,
        ),
      'izin' => (
          'Izin',
          'Anak tercatat izin hari ini.',
          AppColors.accentOrange,
          const Color(0xFFFFF6E6),
          Icons.assignment_late_outlined,
        ),
      'alpa' => (
          'Alpa',
          'Anak tercatat tidak hadir tanpa keterangan.',
          AppColors.accentRed,
          const Color(0xFFFDECEC),
          Icons.cancel_outlined,
        ),
      'libur' => (
          'Hari Libur',
          (abs?.keteranganLibur != null && abs!.keteranganLibur!.isNotEmpty)
              ? abs.keteranganLibur!
              : 'Kegiatan belajar diliburkan hari ini.',
          const Color(0xFF546E7A),
          const Color(0xFFECEFF1),
          Icons.beach_access_outlined,
        ),
      _ => (
          'Belum Diabsen',
          'Wali kelas belum mengisi absensi hari ini.',
          AppColors.textMuted,
          AppColors.cardBeige,
          Icons.schedule,
        ),
    };

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => widget.onBukaTab(2),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: warna.withValues(alpha: 0.45), width: 1.4),
            boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(12)),
                child: Icon(ikon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Absensi Hari Ini · ${DateFormatter.lengkap(tgl)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: warna),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ket,
                      style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: warna),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aksesCepat() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Akses Cepat',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _menu.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _kartu(_menu[i])),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < _menu.length ? _kartu(_menu[i + 1]) : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _kartu(_MenuSiswa m) => GuruMenuCard(
        title: m.judul,
        subtitle: m.subjudul,
        icon: m.ikon,
        color: m.warna,
        onTap: () => _bukaMenu(m),
      );
}
