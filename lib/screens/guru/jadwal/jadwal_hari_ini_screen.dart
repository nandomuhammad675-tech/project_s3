import 'dart:async';

import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/jadwal_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_calendar_dialog.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/status_jadwal_chip.dart';

/// Semua jadwal pada satu tanggal (bawaan hari ini). Kalender kustom Bahasa Indonesia tanpa batas tahun.
class JadwalHariIniGuruScreen extends StatefulWidget {
  const JadwalHariIniGuruScreen({super.key});

  @override
  State<JadwalHariIniGuruScreen> createState() => _JadwalHariIniGuruScreenState();
}

class _JadwalHariIniGuruScreenState extends State<JadwalHariIniGuruScreen> {
  late DateTime _tanggal;
  GuruModel? _guru;
  List<JadwalModel> _jadwal = const [];
  List<SlotJamModel> _slots = const [];
  bool _memuat = true;
  String? _galat;
  Timer? _jam;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _tanggal = DateTime(n.year, n.month, n.day);
    _muat();
    _jam = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _jam?.cancel();
    super.dispose();
  }

  Future<void> _muat({bool tarik = false}) async {
    if (!tarik) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }
    try {
      final guru = await GuruService.me();
      JadwalResult res = const JadwalResult(items: [], slots: []);
      if (guru.bisaMengajar) {
        res = await JadwalService.daftarPenuh(semester: guru.semesterAktif);
      }
      if (!mounted) return;
      setState(() {
        _guru = guru;
        _jadwal = res.items;
        _slots = res.slots;
        _memuat = false;
        _galat = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = pesanDariError(e);
        _memuat = false;
      });
    }
  }

  void _geser(int hari) {
    setState(() => _tanggal = DateTime(_tanggal.year, _tanggal.month, _tanggal.day + hari));
  }

  void _kembaliHariIni() {
    final n = DateTime.now();
    setState(() => _tanggal = DateTime(n.year, n.month, n.day));
  }

  Future<void> _pilihTanggal() async {
    // Tanpa batas tahun maksimal agar kalender berlaku selamanya (Poin #18 & #20)
    final d = await tampilkanKalenderAplikasi(
      context,
      initialDate: _tanggal,
      judul: tr('Pilih Tanggal Jadwal', 'Select Schedule Date'),
    );
    if (d != null && mounted) {
      setState(() => _tanggal = DateTime(d.year, d.month, d.day));
    }
  }

  bool get _hariIni {
    final n = DateTime.now();
    return _tanggal.year == n.year && _tanggal.month == n.month && _tanggal.day == n.day;
  }

  List<JadwalModel> get _dataHari {
    if (_tanggal.weekday == DateTime.sunday) return const [];
    final kunci = DateFormatter.hariApi(_tanggal);
    return _jadwal.where((j) => j.hari == kunci).toList()
      ..sort((a, b) {
        final ua = a.urutanSlot ?? 99;
        final ub = b.urutanSlot ?? 99;
        if (ua != ub) return ua.compareTo(ub);
        return a.jamMulai.compareTo(b.jamMulai);
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(title: AppStrings.t('Jadwal Hari Ini'), builder: _isiLayar),
    );
  }

  Widget _isiLayar(double tinggiHeader) {
    return RefreshIndicator(
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(tarik: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
        children: [
          _kartuTanggal(),
          const SizedBox(height: 14),
          ..._isiDaftar(),
        ],
      ),
    );
  }

  Widget _kartuTanggal() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _TombolGeserHari(
                icon: Icons.chevron_left_rounded,
                tooltip: tr('Hari sebelumnya', 'Previous day'),
                onTap: () => _geser(-1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Material(
                  color: AppColors.toggleBg,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _pilihTanggal,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.headerGreen,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormatter.lengkap(_tanggal),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  tr('Ketuk untuk buka kalender', 'Tap to open calendar'),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _TombolGeserHari(
                icon: Icons.chevron_right_rounded,
                tooltip: tr('Hari berikutnya', 'Next day'),
                onTap: () => _geser(1),
              ),
            ],
          ),
          if (!_hariIni) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: _kembaliHariIni,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.headerGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.today_rounded, size: 14, color: AppColors.headerGreen),
                      const SizedBox(width: 5),
                      Text(
                        tr('Kembali ke Hari Ini', 'Back to Today'),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.headerGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _isiDaftar() {
    if (_memuat) {
      return const [Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator())];
    }
    if (_galat != null) {
      return [ErrorState(message: _galat!, onRetry: _muat)];
    }
    if (_guru == null || !_guru!.bisaMengajar) {
      final pesan = _guru?.isGuruMapel == true
          ? tr(
              'Mata pelajaran yang Anda ampu belum dikonfigurasi oleh Admin.',
              'Your assigned subjects have not been configured by the Admin.',
            )
          : tr(
              'Anda belum memiliki jadwal mengajar pada tahun ajaran aktif. Hubungi Admin.',
              'You do not have a teaching schedule for the active school year.',
            );
      return [EmptyState(message: pesan, icon: Icons.info_outline)];
    }
    if (_tanggal.weekday == DateTime.sunday) {
      return [
        EmptyState(
          message: tr('Hari Minggu libur.', 'Sunday is a holiday.'),
          icon: Icons.beach_access_outlined,
        ),
      ];
    }
    final data = _dataHari;
    if (data.isEmpty) {
      return [
        EmptyState(
          message: tr(
            'Tidak ada jadwal pelajaran pada tanggal ini.',
            'No class schedule on this date.',
          ),
          icon: Icons.event_busy,
        ),
      ];
    }
    final sekarang = DateTime.now();
    final isGuruMapel = _guru!.isGuruMapel;
    final daftarWidget = <Widget>[
      Text(
        _hariIni
            ? tr('Semua Jadwal Hari Ini (${data.length})', "All Today's Schedule (${data.length})")
            : tr('Semua Jadwal Hari Itu (${data.length})', 'All Schedule on This Day (${data.length})'),
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
      ),
      const SizedBox(height: 10),
    ];

    if (!isGuruMapel && _slots.isNotEmpty) {
      final terpakai = <int>{};
      for (final slot in _slots) {
        if (slot.isIstirahat) {
          daftarWidget.add(_kartuIstirahat(slot));
        } else {
          for (final j in data.where((x) => x.idSlot == slot.id)) {
            terpakai.add(j.id);
            daftarWidget.add(_kartuJadwal(j, sekarang));
          }
        }
      }
      for (final j in data) {
        if (!terpakai.contains(j.id)) {
          daftarWidget.add(_kartuJadwal(j, sekarang));
        }
      }
    } else {
      for (final j in data) {
        daftarWidget.add(_kartuJadwal(j, sekarang));
      }
    }
    return daftarWidget;
  }

  Widget _kartuIstirahat(SlotJamModel slot) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentOrange.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.free_breakfast_outlined, size: 18, color: AppColors.accentOrange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              slot.namaSlot,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.accentOrange,
              ),
            ),
          ),
          Text(
            slot.rentangJam,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.accentOrange,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuJadwal(JadwalModel j, DateTime sekarang) {
    final isGuruMapel = _guru?.isGuruMapel == true;
    final kls = j.namaKelas.isNotEmpty ? j.namaKelas : (_guru?.kelas?.nama ?? '');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.access_time_filled, size: 17, color: AppColors.headerGreen),
              const SizedBox(width: 6),
              if (j.labelTampilSlot != null) ...[
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.headerGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      j.labelTampilSlot!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.headerGreen,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                j.rentangJam,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isGuruMapel ? '${tr('Kelas', 'Class')} $kls' : j.mapel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      isGuruMapel ? j.mapel : '${tr('Kelas', 'Class')} $kls',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (!isGuruMapel && j.isGuruMapel)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          j.namaGuru != null && j.namaGuru!.isNotEmpty
                              ? 'Guru Mapel: ${j.namaGuru}'
                              : 'Diampu Guru Mapel',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentBlue,
                          ),
                        ),
                      ),
                    if (j.keterangan != null && j.keterangan!.isNotEmpty)
                      Text(
                        j.keterangan!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusJadwalChip(status: j.statusPada(_tanggal, sekarang)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TombolGeserHari extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _TombolGeserHari({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.toggleBg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 38,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, color: AppColors.textDark, size: 22),
          ),
        ),
      ),
    );
  }
}
