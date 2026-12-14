import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/jadwal_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/status_jadwal_chip.dart';

/// Jadwal Mengajar Guru (HANYA LIHAT — dikelola oleh Admin dengan slot JP & istirahat).
/// Mendukung Guru Kelas (jadwal kelasnya) dan Guru Mapel (jadwal mengajar lintas kelas 1-6).
class JadwalMengajarGuruScreen extends StatefulWidget {
  const JadwalMengajarGuruScreen({super.key});

  @override
  State<JadwalMengajarGuruScreen> createState() => _JadwalMengajarGuruScreenState();
}

class _JadwalMengajarGuruScreenState extends State<JadwalMengajarGuruScreen> {
  final DateTime _sekarang = DateTime.now();

  GuruModel? _guru;
  List<JadwalModel> _jadwal = const [];
  List<SlotJamModel> _slots = const [];
  String _semester = 'ganjil';
  bool _memuat = true;
  bool _memuatJadwal = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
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
      final sem = tarik ? _semester : guru.semesterAktif;
      JadwalResult res = const JadwalResult(items: [], slots: []);
      if (guru.bisaMengajar) {
        res = await JadwalService.daftarPenuh(semester: sem);
      }
      if (!mounted) return;
      setState(() {
        _guru = guru;
        _semester = sem;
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

  Future<void> _gantiSemester(String sem) async {
    if (sem == _semester || _memuatJadwal) return;
    setState(() {
      _semester = sem;
      _memuatJadwal = true;
    });
    try {
      final res = await JadwalService.daftarPenuh(semester: sem);
      if (!mounted) return;
      setState(() {
        _jadwal = res.items;
        _slots = res.slots;
        _memuatJadwal = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = pesanDariError(e);
        _memuatJadwal = false;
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
      body: LayarBerheader(title: 'Jadwal Mengajar', builder: _isiLayar),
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
        } else if (_guru == null || !_guru!.bisaMengajar) {
          final pesan = _guru?.isGuruMapel == true
              ? 'Mata pelajaran yang Anda ampu belum dikonfigurasi oleh Admin.'
              : (_guru?.isWaliKelas == true
                  ? 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.'
                  : 'Akun non-mengajar tidak memiliki jadwal mengajar.');
          isi = SizedBox(
            height: tengah,
            child: EmptyState(message: pesan, icon: Icons.info_outline),
          );
        } else {
          isi = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bannerInfo(),
              const SizedBox(height: 12),
              _pilihSemester(),
              const SizedBox(height: 14),
              if (_memuatJadwal)
                const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator())
              else
                _kartuMingguan(),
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

  Widget _bannerInfo() {
    final guru = _guru!;
    final judul = guru.isGuruMapel
        ? 'Jadwal Mengajar ${guru.namaMapel ?? 'Mapel'}'
        : 'Jadwal Kelas ${guru.kelas?.nama ?? ''}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6E3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD5E0B5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_outline, size: 18, color: AppColors.headerGreen),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Jadwal pelajaran dikelola terpusat oleh Admin Sekolah (hanya lihat).',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pilihSemester() {
    final aktif = _guru?.semesterAktif ?? 'ganjil';
    Widget tombol(String nilai, String label) {
      final terpilih = _semester == nilai;
      final berjalan = aktif == nilai;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _gantiSemester(nilai),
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

  Widget _kartuMingguan() {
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: AppColors.headerGreen, borderRadius: BorderRadius.circular(6)),
                child: const Icon(Icons.calendar_month, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Jadwal Mingguan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
              ),
              Text(
                '${_jadwal.length} Jam',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_jadwal.isEmpty)
            const EmptyState(
              message: 'Jadwal pelajaran untuk semester ini belum disusun oleh Admin.',
              icon: Icons.event_note_outlined,
            )
          else
            for (var i = 0; i < 6; i++) _kartuHari(DateTime(senin.year, senin.month, senin.day + i)),
        ],
      ),
    );
  }

  Widget _kartuHari(DateTime tanggal) {
    final isGuruMapel = _guru?.isGuruMapel == true;
    final kunci = DateFormatter.hariApi(tanggal);
    final daftar = _jadwal.where((j) => j.hari == kunci).toList()
      ..sort((a, b) {
        final ua = a.urutanSlot ?? 99;
        final ub = b.urutanSlot ?? 99;
        if (ua != ub) return ua.compareTo(ub);
        return a.jamMulai.compareTo(b.jamMulai);
      });

    final barisWidgets = <Widget>[];
    if (daftar.isNotEmpty && !isGuruMapel && _slots.isNotEmpty) {
      // Gabungkan slot pelajaran dan slot istirahat sesuai urutan master Admin.
      final terpakai = <int>{};
      for (final slot in _slots) {
        if (slot.isIstirahat) {
          barisWidgets.add(_barisIstirahat(slot));
        } else {
          final cocok = daftar.where((j) => j.idSlot == slot.id).toList();
          for (final j in cocok) {
            terpakai.add(j.id);
            barisWidgets.add(_barisJadwal(j, tanggal));
          }
        }
      }
      // Sertakan jadwal tanpa id_slot (data lama) jika ada.
      for (final j in daftar) {
        if (!terpakai.contains(j.id)) {
          barisWidgets.add(_barisJadwal(j, tanggal));
        }
      }
    } else {
      for (final j in daftar) {
        barisWidgets.add(_barisJadwal(j, tanggal));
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
          if (barisWidgets.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Tidak ada jadwal pada hari ini.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            )
          else
            for (var i = 0; i < barisWidgets.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.border),
              barisWidgets[i],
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
    final isGuruMapel = _guru?.isGuruMapel == true;
    final kls = j.namaKelas.isNotEmpty ? j.namaKelas : (_guru?.kelas?.nama ?? '');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: IntrinsicHeight(
        child: Row(
          children: [
            SizedBox(
              width: 82,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (j.namaSlot != null && j.namaSlot!.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.headerGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        j.namaSlot!,
                        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.headerGreen),
                      ),
                    ),
                  Text(
                    j.rentangJam,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 14, thickness: 1, color: AppColors.border),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isGuruMapel ? 'Kelas $kls' : j.mapel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                  ),
                  Text(
                    isGuruMapel ? j.mapel : (kls.isNotEmpty ? 'Kelas $kls' : ''),
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  if (!isGuruMapel && j.isGuruMapel)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        j.namaGuru != null && j.namaGuru!.isNotEmpty
                            ? 'Guru Mapel: ${j.namaGuru}'
                            : 'Diampu Guru Mapel',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.accentBlue),
                      ),
                    ),
                  if (j.keterangan != null && j.keterangan!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        j.keterangan!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                      ),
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
