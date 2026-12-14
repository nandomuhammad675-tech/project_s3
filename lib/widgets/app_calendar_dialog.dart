import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_dialog.dart';

/// Kalender kustom interaktif SI-KESA berbahasa Indonesia (dan mendukung Inggris saat bahasa diubah),
/// menampilkan format lengkap (mis. "Selasa, 10 Desember 2026"), dan tidak membatasi tahun ke depan.
Future<DateTime?> tampilkanKalenderAplikasi(
  BuildContext context, {
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
  String? judul,
}) {
  return tampilkanDialogAnimasi<DateTime>(
    context: context,
    builder: (ctx) => _KalenderDialog(
      initialDate: DateTime(initialDate.year, initialDate.month, initialDate.day),
      firstDate: firstDate == null
          ? null
          : DateTime(firstDate.year, firstDate.month, firstDate.day),
      lastDate: lastDate == null
          ? null
          : DateTime(lastDate.year, lastDate.month, lastDate.day),
      judul: judul,
    ),
  );
}

class _KalenderDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String? judul;

  const _KalenderDialog({
    required this.initialDate,
    this.firstDate,
    this.lastDate,
    this.judul,
  });

  @override
  State<_KalenderDialog> createState() => _KalenderDialogState();
}

class _KalenderDialogState extends State<_KalenderDialog> {
  late DateTime _terpilih;
  late int _tahunTampil;
  late int _bulanTampil;
  bool _modeTahun = false;
  late int _awalRentangTahun;

  @override
  void initState() {
    super.initState();
    _terpilih = widget.initialDate;
    _tahunTampil = _terpilih.year;
    _bulanTampil = _terpilih.month;
    _awalRentangTahun = (_tahunTampil ~/ 12) * 12;
  }

  bool _dalamBatas(DateTime d) {
    if (widget.firstDate != null && d.isBefore(widget.firstDate!)) return false;
    if (widget.lastDate != null && d.isAfter(widget.lastDate!)) return false;
    return true;
  }

  void _geserBulan(int delta) {
    final target = DateTime(_tahunTampil, _bulanTampil + delta, 1);
    if (target.year < 1900) return;
    setState(() {
      _tahunTampil = target.year;
      _bulanTampil = target.month;
    });
  }

  void _pilihHariIni() {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    if (!_dalamBatas(hariIni)) return;
    setState(() {
      _terpilih = hariIni;
      _tahunTampil = hariIni.year;
      _bulanTampil = hariIni.month;
      _modeTahun = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final namaBulanTahun =
        '${DateFormatter.namaBulan(_bulanTampil)} $_tahunTampil';

    return Dialog(
      backgroundColor: AppColors.white,
      elevation: 12,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header hijau SI-KESA dengan tampilan tanggal lengkap "Selasa, 10 Desember 2026"
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.headerGreen, Color(0xFF3E4B26)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.judul ?? AppStrings.t('Pilih Tanggal'),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormatter.lengkap(_terpilih),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // Navigasi bulan / tahun
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _modeTahun = !_modeTahun;
                      _awalRentangTahun = (_tahunTampil ~/ 12) * 12;
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _modeTahun
                          ? AppColors.primary.withValues(alpha: 0.14)
                          : AppColors.toggleBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _modeTahun ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _modeTahun
                              ? '$_awalRentangTahun - ${_awalRentangTahun + 11}'
                              : namaBulanTahun,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _modeTahun
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                _TombolPanah(
                  icon: Icons.chevron_left_rounded,
                  onTap: () {
                    if (_modeTahun) {
                      if (_awalRentangTahun - 12 >= 1900) {
                        setState(() => _awalRentangTahun -= 12);
                      }
                    } else {
                      _geserBulan(-1);
                    }
                  },
                ),
                const SizedBox(width: 6),
                _TombolPanah(
                  icon: Icons.chevron_right_rounded,
                  onTap: () {
                    if (_modeTahun) {
                      setState(() => _awalRentangTahun += 12);
                    } else {
                      _geserBulan(1);
                    }
                  },
                ),
              ],
            ),
          ),

          // Isi: pemilih tahun tanpa batas ke depan ATAU kisi tanggal bulanan
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _modeTahun ? _bangunGridTahun() : _bangunGridHari(hariIni),
            ),
          ),

          // Footer aksi: Hari Ini, Batal, Pilih
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              children: [
                if (_dalamBatas(hariIni))
                  TextButton.icon(
                    onPressed: _pilihHariIni,
                    icon: const Icon(Icons.today_rounded, size: 17),
                    label: Text(
                      AppStrings.t('Hari Ini'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.headerGreen,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
                  child: Text(
                    AppStrings.t('Batal'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(_terpilih),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    tr('Pilih', 'Select'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bangunGridTahun() {
    final tahunList = List.generate(12, (i) => _awalRentangTahun + i);
    return GridView.builder(
      key: ValueKey('years_$_awalRentangTahun'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.1,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: tahunList.length,
      itemBuilder: (context, idx) {
        final y = tahunList[idx];
        final aktif = y == _tahunTampil;
        final cocokBatas = (widget.firstDate == null || y >= widget.firstDate!.year) &&
            (widget.lastDate == null || y <= widget.lastDate!.year);
        return Material(
          color: aktif ? AppColors.primary : AppColors.toggleBg,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: cocokBatas
                ? () {
                    setState(() {
                      _tahunTampil = y;
                      _modeTahun = false;
                    });
                  }
                : null,
            borderRadius: BorderRadius.circular(12),
            child: Center(
              child: Text(
                '$y',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: aktif ? FontWeight.w700 : FontWeight.w600,
                  color: aktif
                      ? Colors.white
                      : (cocokBatas ? AppColors.textDark : AppColors.border),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _bangunGridHari(DateTime hariIni) {
    final labelHari = DateFormatter.daftarHariSingkat;
    final awalBulan = DateTime(_tahunTampil, _bulanTampil, 1);
    final jumlahHari = DateTime(_tahunTampil, _bulanTampil + 1, 0).day;
    final offsetKosong = awalBulan.weekday - 1; // Senin = 0 .. Minggu = 6
    final totalSel = offsetKosong + jumlahHari;

    return Column(
      key: ValueKey('month_${_tahunTampil}_$_bulanTampil'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: List.generate(7, (i) {
              final minggu = i == 6;
              return Expanded(
                child: Center(
                  child: Text(
                    labelHari[i],
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: minggu ? AppColors.accentRed : AppColors.textMuted,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: totalSel,
          itemBuilder: (context, idx) {
            if (idx < offsetKosong) return const SizedBox.shrink();
            final tgl = idx - offsetKosong + 1;
            final tanggal = DateTime(_tahunTampil, _bulanTampil, tgl);
            final terpilih = tanggal.year == _terpilih.year &&
                tanggal.month == _terpilih.month &&
                tanggal.day == _terpilih.day;
            final adalahHariIni = tanggal.year == hariIni.year &&
                tanggal.month == hariIni.month &&
                tanggal.day == hariIni.day;
            final minggu = tanggal.weekday == DateTime.sunday;
            final valid = _dalamBatas(tanggal);

            return Material(
              color: terpilih
                  ? AppColors.primary
                  : (adalahHariIni
                      ? AppColors.headerGreen.withValues(alpha: 0.12)
                      : Colors.transparent),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: valid ? () => setState(() => _terpilih = tanggal) : null,
                child: Container(
                  decoration: adalahHariIni && !terpilih
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.headerGreen, width: 1.4),
                        )
                      : null,
                  alignment: Alignment.center,
                  child: Text(
                    '$tgl',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: terpilih || adalahHariIni
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: !valid
                          ? AppColors.border
                          : terpilih
                              ? Colors.white
                              : minggu
                                  ? AppColors.accentRed
                                  : AppColors.textDark,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TombolPanah extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _TombolPanah({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.toggleBg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 22, color: AppColors.textDark),
        ),
      ),
    );
  }
}
