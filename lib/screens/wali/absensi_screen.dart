import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_dropdown.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/semester_toggle.dart';
import 'package:si_kesa/widgets/sub_page_header.dart';

/// Halaman Riwayat Absensi Siswa yang diperindah dengan warna harmonis SI-KESA,
/// persentase kehadiran, dropdown bulan interaktif, dan tarik-untuk-muat-ulang (Poin #27 & #28).
class AbsensiSiswaScreen extends StatefulWidget {
  final bool showBack;
  final VoidCallback? onBack;
  const AbsensiSiswaScreen({super.key, this.showBack = true, this.onBack});

  @override
  State<AbsensiSiswaScreen> createState() => _AbsensiSiswaScreenState();
}

class _AbsensiSiswaScreenState extends State<AbsensiSiswaScreen> {
  late Future<_Data> _future = _muat();
  DateTime? _bulanDipilih;
  String? _semester;

  Future<_Data> _muat({bool refresh = false}) async {
    final profil = await WaliService.profil(refresh: refresh);
    final absensi = await WaliService.absensi();
    return _Data(profil, absensi.items, absensi.tahunAjaran, absensi.semesterAktif);
  }

  Future<void> _segarkan() async {
    final f = _muat(refresh: true);
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  void _muatUlang() {
    setState(() {
      _bulanDipilih = null;
      _semester = null;
      _future = _muat(refresh: true);
    });
  }

  static List<DateTime> _daftarBulan(List<AbsensiModel> items) {
    final set = <DateTime>{
      for (final a in items) DateTime(a.tanggal.year, a.tanggal.month),
    };
    return set.toList()..sort();
  }

  List<AbsensiModel> _bulanIni(List<AbsensiModel> items) {
    final b = _bulanDipilih;
    if (b == null) return const [];
    final list = items
        .where((a) => a.tanggal.year == b.year && a.tanggal.month == b.month)
        .toList();
    list.sort((x, y) => y.tanggal.compareTo(x.tanggal));
    return list;
  }

  int _hitung(List<AbsensiModel> data, StatusKehadiran s) =>
      data.where((a) => a.status == s).length;

  static String _initials(String nama) {
    final parts = nama.trim().split(RegExp(r'\s+'));
    final first = parts.isNotEmpty && parts[0].isNotEmpty ? parts[0][0] : '';
    final second = parts.length > 1 && parts[1].isNotEmpty ? parts[1][0] : '';
    return (first + second).toUpperCase();
  }

  static String _label(StatusKehadiran s) => switch (s) {
        StatusKehadiran.hadir => AppStrings.t('Hadir'),
        StatusKehadiran.sakit => AppStrings.t('Sakit'),
        StatusKehadiran.izin => AppStrings.t('Izin'),
        StatusKehadiran.alpa => AppStrings.t('Alpa'),
      };

  static (Color warna, Color latar, IconData ikon) _gayaStatus(StatusKehadiran s) => switch (s) {
        StatusKehadiran.hadir => (
            AppColors.success,
            const Color(0xFFE7F5EE),
            Icons.check_circle_rounded,
          ),
        StatusKehadiran.sakit => (
            AppColors.accentBlue,
            const Color(0xFFE7F1FC),
            Icons.healing_rounded,
          ),
        StatusKehadiran.izin => (
            const Color(0xFFD97706),
            const Color(0xFFFEF3E2),
            Icons.event_note_rounded,
          ),
        StatusKehadiran.alpa => (
            AppColors.accentRed,
            const Color(0xFFFDECEC),
            Icons.cancel_rounded,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final tinggi = AppHeader.tinggi(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FutureBuilder<_Data>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Padding(
                    padding: EdgeInsets.only(top: tinggi),
                    child: const LoadingIndicator(),
                  );
                }
                if (snap.hasError) {
                  return Padding(
                    padding: EdgeInsets.only(top: tinggi),
                    child: ErrorState(
                      message: pesanDariError(snap.error!),
                      onRetry: _muatUlang,
                    ),
                  );
                }
                final d = snap.data!;
                _semester ??= d.semesterAktif;
                final itemSemester =
                    d.items.where((a) => a.semester == _semester).toList();
                final bulanList = _daftarBulan(itemSemester);
                if (_bulanDipilih == null || !bulanList.contains(_bulanDipilih)) {
                  _bulanDipilih = bulanList.isEmpty ? null : bulanList.last;
                }
                final data = _bulanIni(itemSemester);
                final hadir = _hitung(data, StatusKehadiran.hadir);
                final sakit = _hitung(data, StatusKehadiran.sakit);
                final izin = _hitung(data, StatusKehadiran.izin);
                final alpa = _hitung(data, StatusKehadiran.alpa);
                final persenHadir =
                    data.isEmpty ? 0.0 : (hadir / data.length * 100);

                return RefreshIndicator(
                  color: AppColors.primary,
                  edgeOffset: tinggi,
                  onRefresh: _segarkan,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(18, 18 + tinggi, 18, 28),
                    children: [
                      _kartuSiswa(d.siswa),
                      const SizedBox(height: 16),
                      SemesterToggle(
                        tahunAjaran: d.tahunAjaran,
                        semester: _semester!,
                        semesterAktif: d.semesterAktif,
                        onChanged: (v) => setState(() {
                          _semester = v;
                          _bulanDipilih = null;
                        }),
                      ),
                      const SizedBox(height: 18),
                      if (bulanList.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                          decoration: BoxDecoration(
                            color: AppColors.toggleBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.event_available_rounded,
                                size: 42,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                tr(
                                  'Belum ada data absensi pada semester ini.',
                                  'No attendance records for this semester yet.',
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
                        )
                      else ...[
                        Text(
                          tr('Pilih Bulan', 'Select Month'),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        AppDropdown<DateTime>(
                          value: _bulanDipilih,
                          hint: tr('Pilih Bulan', 'Select Month'),
                          judulSheet: tr('Pilih Bulan Absensi', 'Select Attendance Month'),
                          prefixIcon: Icons.calendar_month_rounded,
                          items: [
                            for (final b in bulanList)
                              AppDropdownItem<DateTime>(
                                value: b,
                                label: DateFormatter.bulanTahun(b),
                                icon: Icons.calendar_today_rounded,
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _bulanDipilih = v);
                          },
                        ),
                        const SizedBox(height: 16),
                        // Kartu persentase kehadiran bulanan
                        _kartuPersentase(persenHadir, hadir, data.length),
                        const SizedBox(height: 12),
                        // Empat kotak ringkasan warna harmonis (Hadir, Sakit, Izin, Alpa)
                        Row(
                          children: [
                            _kotakRingkasan(hadir, StatusKehadiran.hadir),
                            const SizedBox(width: 8),
                            _kotakRingkasan(sakit, StatusKehadiran.sakit),
                            const SizedBox(width: 8),
                            _kotakRingkasan(izin, StatusKehadiran.izin),
                            const SizedBox(width: 8),
                            _kotakRingkasan(alpa, StatusKehadiran.alpa),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Text(
                              tr('Rincian Kehadiran', 'Attendance Details'),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.headerGreen,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${data.length} ${tr('hari', 'days')}',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...data.map((a) => _itemRincian(d.siswa.nama, a)),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SubPageHeader(
              title: AppStrings.t('Riwayat Absensi'),
              showBack: widget.showBack,
              onBack: widget.onBack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuSiswa(SiswaModel s) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF4DC), Color(0xFFFDE6B8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: Text(
              _initials(s.nama),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.headerGreen,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.nama,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${tr('Kelas', 'Class')} ${s.namaKelas} · NISN ${s.nisn}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuPersentase(double persen, int hadir, int total) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.headerGreen, Color(0xFF3E4B26)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, size: 18, color: AppColors.navActive),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('Tingkat Kehadiran Bulan Ini', 'Monthly Attendance Rate'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '${persen.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navActive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : (hadir / total).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.navActive),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              '$hadir hadir dari $total hari tercatat',
              '$hadir present out of $total recorded days',
            ),
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kotakRingkasan(int jumlah, StatusKehadiran status) {
    final (warna, latar, ikon) = _gayaStatus(status);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          color: latar,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: warna.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(ikon, size: 17, color: warna),
            const SizedBox(height: 4),
            Text(
              '$jumlah',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: warna,
              ),
            ),
            Text(
              _label(status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: warna,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemRincian(String nama, AbsensiModel a) {
    final (warna, latar, ikon) = _gayaStatus(a.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: latar,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(ikon, size: 21, color: warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormatter.lengkap(a.tanggal),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: latar,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: warna.withValues(alpha: 0.3)),
            ),
            child: Text(
              _label(a.status),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: warna,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Data {
  final SiswaModel siswa;
  final List<AbsensiModel> items;
  final String tahunAjaran;
  final String semesterAktif;
  const _Data(this.siswa, this.items, this.tahunAjaran, this.semesterAktif);
}
