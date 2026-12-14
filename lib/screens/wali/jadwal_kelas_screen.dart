import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/status_jadwal_chip.dart';

/// Jadwal Pelajaran Kelas Anak untuk Wali Murid (Hanya Lihat, mengikuti slot JP & istirahat Admin).
class JadwalKelasWaliScreen extends StatefulWidget {
  const JadwalKelasWaliScreen({super.key});

  @override
  State<JadwalKelasWaliScreen> createState() => _JadwalKelasWaliScreenState();
}

class _JadwalKelasWaliScreenState extends State<JadwalKelasWaliScreen> {
  final DateTime _sekarang = DateTime.now();

  JadwalResult? _hasil;
  String? _semester;
  bool _memuat = true;
  bool _memuatUlang = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat({bool tarik = false, String? semester}) async {
    if (!tarik) {
      setState(() {
        if (_hasil == null) {
          _memuat = true;
        } else {
          _memuatUlang = true;
        }
        _galat = null;
      });
    }
    try {
      final res = await WaliService.jadwal(semester: semester ?? _semester);
      if (!mounted) return;
      setState(() {
        _hasil = res;
        _semester = res.semester ?? semester ?? res.semesterAktif ?? 'ganjil';
        _memuat = false;
        _memuatUlang = false;
        _galat = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = pesanDariError(e);
        _memuat = false;
        _memuatUlang = false;
      });
    }
  }

  DateTime get _seninMinggu {
    final h = DateTime(_sekarang.year, _sekarang.month, _sekarang.day);
    final selisih = _sekarang.weekday == DateTime.sunday ? 1 : -(_sekarang.weekday - 1);
    return DateTime(h.year, h.month, h.day + selisih);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(title: 'Jadwal Kelas', builder: _isiLayar),
    );
  }

  Widget _isiLayar(double tinggiHeader) {
    return LayoutBuilder(
      builder: (context, box) {
        final tengah = (box.maxHeight - tinggiHeader - 16 - 24).clamp(200.0, double.infinity).toDouble();

        Widget isi;
        if (_memuat) {
          isi = SizedBox(height: tengah, child: const LoadingIndicator());
        } else if (_galat != null) {
          isi = SizedBox(height: tengah, child: ErrorState(message: _galat!, onRetry: _muat));
        } else {
          final res = _hasil!;
          isi = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bannerKelas(res),
              const SizedBox(height: 12),
              _pilihSemester(res),
              const SizedBox(height: 14),
              if (_memuatUlang)
                const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator())
              else
                _kartuMingguan(res),
            ],
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          edgeOffset: tinggiHeader,
          onRefresh: () => _muat(tarik: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
            children: [isi],
          ),
        );
      },
    );
  }

  Widget _bannerKelas(JadwalResult res) {
    final kelas = (res.namaKelas != null && res.namaKelas!.isNotEmpty) ? 'Kelas ${res.namaKelas}' : 'Jadwal Kelas';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6E3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD5E0B5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_outlined, size: 22, color: AppColors.headerGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Pelajaran $kelas',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                const Text(
                  'Jadwal mingguan Senin sampai Sabtu',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pilihSemester(JadwalResult res) {
    final aktif = res.semesterAktif ?? 'ganjil';
    Widget tombol(String nilai, String label) {
      final terpilih = _semester == nilai;
      final berjalan = aktif == nilai;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            if (_semester == nilai || _memuatUlang) return;
            _muat(semester: nilai);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: terpilih ? AppColors.headerGreen : AppColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: terpilih ? AppColors.headerGreen : AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: terpilih ? Colors.white : AppColors.textDark,
                  ),
                ),
                if (berjalan) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: terpilih ? Colors.white.withValues(alpha: 0.25) : const Color(0xFFE7F3E4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Berjalan',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: terpilih ? Colors.white : AppColors.headerGreen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tombol('ganjil', 'Semester Ganjil'),
        const SizedBox(width: 10),
        tombol('genap', 'Semester Genap'),
      ],
    );
  }

  Widget _kartuMingguan(JadwalResult res) {
    final senin = _seninMinggu;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (res.items.isEmpty)
            const EmptyState(
              message: 'Jadwal pelajaran untuk semester ini belum disusun.',
              icon: Icons.event_note_outlined,
            )
          else
            for (var i = 0; i < 6; i++)
              _kartuHari(DateTime(senin.year, senin.month, senin.day + i), res),
        ],
      ),
    );
  }

  Widget _kartuHari(DateTime tanggal, JadwalResult res) {
    final kunci = DateFormatter.hariApi(tanggal);
    final daftar = res.items.where((j) => j.hari == kunci).toList()
      ..sort((a, b) {
        final ua = a.urutanSlot ?? 99;
        final ub = b.urutanSlot ?? 99;
        if (ua != ub) return ua.compareTo(ub);
        return a.jamMulai.compareTo(b.jamMulai);
      });

    final baris = <Widget>[];
    if (daftar.isNotEmpty && res.slots.isNotEmpty) {
      final terpakai = <int>{};
      for (final slot in res.slots) {
        if (slot.isIstirahat) {
          baris.add(_barisIstirahat(slot));
        } else {
          for (final j in daftar.where((x) => x.idSlot == slot.id)) {
            terpakai.add(j.id);
            baris.add(_barisJadwal(j, tanggal));
          }
        }
      }
      for (final j in daftar) {
        if (!terpakai.contains(j.id)) {
          baris.add(_barisJadwal(j, tanggal));
        }
      }
    } else {
      for (final j in daftar) {
        baris.add(_barisJadwal(j, tanggal));
      }
    }

    final hariIni = tanggal.year == _sekarang.year &&
        tanggal.month == _sekarang.month &&
        tanggal.day == _sekarang.day;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hariIni ? AppColors.headerGreen : AppColors.border,
          width: hariIni ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            decoration: BoxDecoration(
              color: hariIni ? const Color(0xFFF1F6E3) : Colors.transparent,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormatter.lengkap(tanggal),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                  ),
                ),
                if (hariIni)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.headerGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Hari Ini',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          if (baris.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Belum ada jadwal pada hari ini.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            )
          else
            for (var i = 0; i < baris.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.border),
              baris[i],
            ],
        ],
      ),
    );
  }

  Widget _barisIstirahat(SlotJamModel slot) {
    return Container(
      color: const Color(0xFFFFF8E1),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              slot.rentangJam,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.accentOrange),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.free_breakfast_outlined, size: 16, color: AppColors.accentOrange),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              slot.namaSlot,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.accentOrange),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisJadwal(JadwalModel j, DateTime tanggal) {
    final labelSlot = j.labelTampilSlot;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: IntrinsicHeight(
        child: Row(
          children: [
            SizedBox(
              width: 82,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  j.rentangJam,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
              ),
            ),
            const VerticalDivider(width: 14, thickness: 1, color: AppColors.border),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (labelSlot != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.headerGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        labelSlot,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.headerGreen,
                        ),
                      ),
                    ),
                  Text(
                    j.mapel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                  ),
                  if (j.namaGuru != null && j.namaGuru!.isNotEmpty)
                    Text(
                      j.namaGuru!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: j.isGuruMapel ? FontWeight.w600 : FontWeight.w400,
                        color: j.isGuruMapel ? AppColors.accentBlue : AppColors.textMuted,
                      ),
                    ),
                  if (j.keterangan != null && j.keterangan!.isNotEmpty)
                    Text(
                      j.keterangan!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            StatusJadwalChip(status: j.statusPada(tanggal, _sekarang)),
          ],
        ),
      ),
    );
  }
}
