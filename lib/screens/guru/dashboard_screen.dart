import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/services/absensi_service.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/utils/ui_helper.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/guru_header.dart';
import 'package:si_kesa/widgets/guru_jadwal_hari_ini_card.dart';
import 'package:si_kesa/widgets/guru_menu_card.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/screens/guru/disiplin/form_screen.dart';
import 'package:si_kesa/screens/guru/disiplin/rekap_screen.dart';
import 'package:si_kesa/screens/guru/piket/piket_screen.dart';
import 'package:si_kesa/screens/guru/absensi/riwayat_screen.dart';
import 'package:si_kesa/screens/guru/nilai/input_nilai_screen.dart';
import 'package:si_kesa/screens/guru/nilai/rekap_seluruh_siswa_screen.dart';
import 'package:si_kesa/screens/guru/jadwal/jadwal_hari_ini_screen.dart';
import 'package:si_kesa/widgets/guru_shell_scope.dart';

/// Beranda Guru. Memanggil GET /api/guru/me (Dokumen 02 bagian 2.4):
/// - kelas terisi  : menu Akses Cepat dan jadwal hari ini
/// - kelas = null  : pesan "belum ditetapkan sebagai wali kelas", semua menu dimatikan, tanpa crash
/// - memuat/gagal  : indikator / pesan + tombol Coba Lagi
/// 401 ditangani global di ApiClient (hapus token, kembali ke Login).
class GuruDashboardScreen extends StatefulWidget {
  const GuruDashboardScreen({super.key});

  @override
  State<GuruDashboardScreen> createState() => _GuruDashboardScreenState();
}

class _MenuGuru {
  final String judul;
  final String subjudul;
  final IconData ikon;
  final Color warna;

  const _MenuGuru(this.judul, this.subjudul, this.ikon, this.warna);
}

class _GuruDashboardScreenState extends State<GuruDashboardScreen> {
  static const _menuWali = [
    _MenuGuru('Absensi Harian', 'Lihat & Lakukan absensi', Icons.person, AppColors.accentBlue),
    _MenuGuru('Riwayat Absen', 'Lihat Riwayat Kehadiran', Icons.calendar_month, AppColors.accentOrange),
    _MenuGuru('Input Nilai', 'Masukan Nilai Siswa', Icons.assignment_turned_in, AppColors.accentOrange),
    _MenuGuru('Rekap Nilai', 'Lihat Rekap Nilai', Icons.note_add, AppColors.accentBlue),
    _MenuGuru('Jadwal Mengajar', 'Lihat Jadwal Pelajaran', Icons.groups, AppColors.accentBlue),
    _MenuGuru('Jadwal Piket', 'Lihat Jadwal Piket', Icons.cleaning_services, AppColors.accentOrange),
    _MenuGuru('Kedisiplinan', 'Lihat Kedisiplinan Siswa', Icons.gavel, AppColors.accentRed),
    _MenuGuru('Rekap Kedisiplinan', 'Lihat Rekap', Icons.assignment, AppColors.accentBlue),
  ];

  static const _menuMapel = [
    _MenuGuru('Input Nilai', 'Nilai Mapel Kelas 1-6', Icons.assignment_turned_in, AppColors.accentOrange),
    _MenuGuru('Rekap Nilai', 'Rekap & Ekspor Excel', Icons.note_add, AppColors.accentBlue),
    _MenuGuru('Jadwal Mengajar', 'Jadwal Lintas Kelas', Icons.calendar_month, AppColors.headerGreen),
  ];

  late Future<GuruModel> _guru = _ambilGuruDanNotif();
  int _versi = 0; // naik tiap penyegaran agar kartu jadwal memuat ulang datanya

  Future<GuruModel> _ambilGuruDanNotif() async {
    final g = await GuruService.me();
    _sinkronNotifHarian(g);
    return g;
  }

  Future<void> _sinkronNotifHarian(GuruModel g) async {
    if (!g.isWaliKelas || !g.adaKelas) return;
    try {
      final st = await AbsensiService.statusHariIni();
      if (st == StatusAbsensiHari.belum) {
        final hariIso = DateFormatter.iso(DateTime.now());
        await NotifikasiAppService.instance.kirim(
          judul: tr('Pengingat Absensi Hari Ini', "Today's Attendance Reminder"),
          pesan: tr(
            'Absensi Kelas ${g.kelas!.nama} untuk ${DateFormatter.lengkap(DateTime.now())} belum diisi.',
            'Attendance for Class ${g.kelas!.nama} on ${DateFormatter.lengkap(DateTime.now())} has not been filled yet.',
          ),
          kategori: 'absensi',
          kunciUnik: 'pengingat_absen_guru_$hariIso',
        );
      }
    } catch (_) {}
  }

  /// Muat ulang semua (tarik layar ke bawah, atau tombol Coba Lagi).
  Future<void> _muat() async {
    setState(() {
      _guru = _ambilGuruDanNotif();
      _versi++;
    });
    try {
      await _guru;
    } catch (_) {
      // Kegagalan sudah tampil lewat ErrorState; RefreshIndicator cukup berhenti berputar.
    }
  }

  // TODO: ganti dengan Navigator.push ke layar fitur bila sudah dibuat.
        void _buka(String nama) {
    if (nama == 'Jadwal Mengajar') {
      GuruShellScope.pindahTab(context, 1); // tab Jadwal
      return;
    }
    if (nama == 'Jadwal') {
      // Tombol "Lihat Semua" pada kartu Jadwal Hari Ini di Beranda.
      Navigator.of(context).push(buatRuteHalaman(const JadwalHariIniGuruScreen()));
      return;
    }
    if (nama == 'Rekap Nilai') {
      Navigator.of(context).push(buatRuteHalaman(const RekapSeluruhSiswaScreen()));
      return;
    }
    if (nama == 'Input Nilai') {
      Navigator.of(context).push(buatRuteHalaman(const InputNilaiGuruScreen()));
      return;
    }
    if (nama == 'Absensi Harian') {
      GuruShellScope.pindahTab(context, 2); // tab Absen
      return;
    }
    if (nama == 'Riwayat Absen') {
      Navigator.of(context).push(buatRuteHalaman(const RiwayatAbsenGuruScreen()));
      return;
    }
    if (nama == 'Kedisiplinan') {
      Navigator.of(context).push(buatRuteHalaman(const DisiplinGuruScreen()));
      return;
    }
    if (nama == 'Rekap Kedisiplinan') {
      Navigator.of(context).push(buatRuteHalaman(const RekapDisiplinGuruScreen()));
      return;
    }
    if (nama == 'Jadwal Piket') {
      Navigator.of(context).push(buatRuteHalaman(const PiketGuruScreen()));
      return;
    }
    tampilkanBelumTersedia(context, nama);
  }

  @override
  Widget build(BuildContext context) {
    final tinggiHeader = AppHeader.tinggi(context);

    return Scaffold(
      body: Stack(
        children: [
          // Isi yang digulir, berada di belakang header.
          Positioned.fill(
            child: RefreshIndicator(
              color: AppColors.primary,
              edgeOffset: tinggiHeader,
              onRefresh: _muat,
              child: LayoutBuilder(
                builder: (context, box) {
                  // Tinggi area kosong di bawah header, dipakai agar loading/error tepat di tengah.
                  final tinggiTengah = box.maxHeight - tinggiHeader - 20 - 24;
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16, tinggiHeader + 20, 16, 24),
                    child: FutureBuilder<GuruModel>(
                      future: _guru,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return SizedBox(
                            height: tinggiTengah,
                            child: const LoadingIndicator(),
                          );
                        }
                        if (snap.hasError) {
                          return SizedBox(
                            height: tinggiTengah,
                            child: ErrorState(message: pesanDariError(snap.error!), onRetry: _muat),
                          );
                        }
                        return _isi(snap.data!);
                      },
                    ),
                  );
                },
              ),
            ),
          ),
          // Header tetap di atas, tidak ikut tergulir.
          const Positioned(top: 0, left: 0, right: 0, child: GuruHeader()),
        ],
      ),
    );
  }

  Widget _isi(GuruModel guru) {
    final semLabel = guru.semesterAktif == 'genap' ? 'Genap' : 'Ganjil';
    final taTeks = guru.tahunAjaran.isNotEmpty
        ? 'TA ${guru.tahunAjaran} · Semester $semLabel'
        : 'Semester $semLabel';

    if (!guru.isWaliKelas && !guru.isGuruMapel) {
      final peran = guru.jabatan.isNotEmpty
          ? guru.jabatan
          : (guru.tipeGuru == 'kepala_sekolah' ? 'Kepala Sekolah' : 'Staf');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BannerKonteksGuru(
            judul: guru.nama,
            subjudul: '$peran · $taTeks',
            ikon: Icons.badge_outlined,
          ),
          const SizedBox(height: 16),
          const _PesanStatusGuru(
            pesan:
                'Akun ini terdaftar sebagai Kepala Sekolah/Staf (non-mengajar). Fitur absensi, piket, dan input nilai hanya aktif untuk Guru Kelas atau Guru Mapel.',
          ),
        ],
      );
    }

    if (guru.isGuruMapel) {
      final aktif = guru.bisaMengajar;
      final mapelNama = guru.namaMapel ?? 'Belum ditentukan';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BannerKonteksGuru(
            judul: 'Guru Mapel: $mapelNama',
            subjudul: '${guru.kelasAjar.length} kelas aktif · $taTeks',
            ikon: Icons.menu_book_outlined,
          ),
          const SizedBox(height: 16),
          if (!aktif) ...[
            const _PesanStatusGuru(
              pesan:
                  'Mata pelajaran atau tahun ajaran aktif Anda belum dikonfigurasi oleh Admin. Hubungi Admin.',
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'Akses Cepat',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _menuMapel.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _kartu(_menuMapel[i], aktif)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < _menuMapel.length
                        ? _kartu(_menuMapel[i + 1], aktif)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
          if (aktif) ...[
            const SizedBox(height: 20),
            GuruJadwalHariIniCard(
              key: ValueKey('jadwal_mapel_$_versi'),
              semester: guru.semesterAktif,
              isGuruMapel: true,
              onLihatSemua: () => _buka('Jadwal'),
              onTapJudul: () => _buka('Jadwal Mengajar'),
            ),
          ],
        ],
      );
    }

    // Guru Kelas (Wali Kelas)
    final aktif = guru.adaKelas;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (aktif) ...[
          _BannerKonteksGuru(
            judul: '${AppStrings.t('Wali Kelas')} ${guru.kelas!.nama}',
            subjudul: guru.kelas!.jumlahSiswaAktif != null
                ? '${guru.kelas!.jumlahSiswaAktif} ${tr('siswa aktif', 'active students')} · $taTeks'
                : taTeks,
            ikon: Icons.school_outlined,
          ),
          const SizedBox(height: 16),
        ] else ...[
          const _PesanStatusGuru(
            pesan: 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
          ),
          const SizedBox(height: 20),
        ],
        const Text(
          'Akses Cepat',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _menuWali.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _kartu(_menuWali[i], aktif)),
                const SizedBox(width: 12),
                Expanded(child: _kartu(_menuWali[i + 1], aktif)),
              ],
            ),
          ),
        ],
        if (aktif) ...[
          const SizedBox(height: 20),
          GuruJadwalHariIniCard(
            key: ValueKey('jadwal$_versi'),
            semester: guru.semesterAktif,
            namaKelas: guru.kelas!.nama,
            onLihatSemua: () => _buka('Jadwal'),
            onTapJudul: () => _buka('Jadwal Mengajar'),
          ),
        ],
      ],
    );
  }

  Widget _kartu(_MenuGuru m, bool aktif) => GuruMenuCard(
        title: m.judul,
        subtitle: m.subjudul,
        icon: m.ikon,
        color: m.warna,
        onTap: aktif ? () => _buka(m.judul) : null,
      );
}

class _BannerKonteksGuru extends StatelessWidget {
  final String judul;
  final String subjudul;
  final IconData ikon;

  const _BannerKonteksGuru({
    required this.judul,
    required this.subjudul,
    required this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6E3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E0B5)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.headerGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(ikon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subjudul,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.headerGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PesanStatusGuru extends StatelessWidget {
  final String pesan;

  const _PesanStatusGuru({required this.pesan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accentOrange),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.accentOrange),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pesan,
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}