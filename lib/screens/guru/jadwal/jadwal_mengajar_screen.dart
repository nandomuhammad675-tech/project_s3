import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/models/mapel_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/jadwal_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/nilai_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_dialog.dart';
import 'package:si_kesa/widgets/app_dropdown.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/widgets/status_jadwal_chip.dart';

/// Jadwal Mengajar Guru dengan dukungan slot JP & istirahat serta UI Ubah Jadwal
/// dengan pemilih jam interaktif (Poin #16).
class JadwalMengajarGuruScreen extends StatefulWidget {
  const JadwalMengajarGuruScreen({super.key});

  @override
  State<JadwalMengajarGuruScreen> createState() => _JadwalMengajarGuruScreenState();
}

class _JadwalMengajarGuruScreenState extends State<JadwalMengajarGuruScreen> {
  DateTime _sekarang = DateTime.now();

  GuruModel? _guru;
  List<JadwalModel> _jadwal = const [];
  List<SlotJamModel> _slots = const [];
  List<MapelModel> _mapel = const [];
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
    _sekarang = DateTime.now();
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
      List<MapelModel> mapel = _mapel;
      if (guru.bisaMengajar) {
        res = await JadwalService.daftarPenuh(semester: sem);
        try {
          mapel = await NilaiService.mapel();
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _guru = guru;
        _semester = sem;
        _jadwal = res.items;
        _slots = res.slots;
        _mapel = mapel;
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
    _sekarang = DateTime.now();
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

  Future<void> _bukaUbahJadwal(JadwalModel j) async {
    final diubah = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SheetUbahJadwal(
        jadwal: j,
        semester: _semester,
        slots: _slots.where((s) => !s.isIstirahat).toList(),
        mapel: _mapel,
      ),
    );
    if (diubah == true && mounted) {
      await _muat(tarik: true);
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
      body: LayarBerheader(title: AppStrings.t('Jadwal Mengajar'), builder: _isiLayar),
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
              ? tr(
                  'Mata pelajaran yang Anda ampu belum dikonfigurasi oleh Admin.',
                  'Your assigned subjects have not been configured by the Admin.',
                )
              : (_guru?.isWaliKelas == true
                  ? tr(
                      'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
                      'You have not been assigned as a homeroom teacher yet.',
                    )
                  : tr(
                      'Akun non-mengajar tidak memiliki jadwal mengajar.',
                      'Non-teaching accounts do not have a teaching schedule.',
                    ));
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
        ? '${AppStrings.t('Jadwal Mengajar')} ${guru.namaMapel ?? 'Mapel'}'
        : '${tr('Jadwal Kelas', 'Class Schedule')} ${guru.kelas?.nama ?? ''}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6E3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD5E0B5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.headerGreen.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.edit_calendar_rounded, size: 19, color: AppColors.headerGreen),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr(
                    'Ketuk ikon ubah pada kartu jadwal bila ingin menyesuaikan hari atau jam pelajaran.',
                    'Tap the edit button on a schedule item to adjust its day or class time.',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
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

  Widget _pilihSemester() {
    final aktif = _guru?.semesterAktif ?? 'ganjil';
    Widget tombol(String nilai, String label) {
      final terpilih = _semester == nilai;
      final berjalan = aktif == nilai;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _gantiSemester(nilai),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            decoration: BoxDecoration(
              color: terpilih ? AppColors.headerGreen : AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: terpilih ? AppColors.headerGreen : AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: terpilih ? Colors.white : AppColors.textDark,
                    ),
                  ),
                ),
                if (berjalan) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: terpilih
                          ? Colors.white.withValues(alpha: 0.25)
                          : const Color(0xFFE7F3E4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      tr('Aktif', 'Active'),
                      style: TextStyle(
                        fontFamily: 'Poppins',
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
        tombol('ganjil', tr('Semester Ganjil', 'Odd Semester')),
        const SizedBox(width: 10),
        tombol('genap', tr('Semester Genap', 'Even Semester')),
      ],
    );
  }

  Widget _kartuMingguan() {
    final senin = _seninMinggu;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.headerGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('Jadwal Mingguan', 'Weekly Schedule'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '${_jadwal.length} ${tr('Jam', 'Slots')}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_jadwal.isEmpty)
            EmptyState(
              message: tr(
                'Jadwal pelajaran untuk semester ini belum disusun.',
                'Class schedule for this semester is not set yet.',
              ),
              icon: Icons.event_note_outlined,
            )
          else
            for (var i = 0; i < 6; i++)
              _kartuHari(DateTime(senin.year, senin.month, senin.day + i)),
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
        borderRadius: BorderRadius.circular(12),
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
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormatter.lengkap(tanggal),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                if (hariIni)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.headerGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      AppStrings.t('Hari Ini'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          if (barisWidgets.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                tr('Tidak ada jadwal pada hari ini.', 'No schedule on this day.'),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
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
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.accentOrange,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.free_breakfast_outlined, size: 16, color: AppColors.accentOrange),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              slot.namaSlot,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accentOrange,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisJadwal(JadwalModel j, DateTime tanggal) {
    final isGuruMapel = _guru?.isGuruMapel == true;
    final kls = j.namaKelas.isNotEmpty ? j.namaKelas : (_guru?.kelas?.nama ?? '');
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
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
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
                    isGuruMapel ? '${tr('Kelas', 'Class')} $kls' : j.mapel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    isGuruMapel ? j.mapel : (kls.isNotEmpty ? '${tr('Kelas', 'Class')} $kls' : ''),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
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
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentBlue,
                        ),
                      ),
                    ),
                  if (j.keterangan != null && j.keterangan!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        j.keterangan!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusJadwalChip(status: j.statusPada(tanggal, _sekarang)),
                const SizedBox(height: 6),
                Material(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: () => _bukaUbahJadwal(j),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.edit_rounded, size: 13, color: AppColors.primary),
                          const SizedBox(width: 3),
                          Text(
                            AppStrings.t('Ubah'),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal sheet interaktif untuk mengubah jadwal mengajar dengan pemilih jam visual yang mudah dipahami.
class _SheetUbahJadwal extends StatefulWidget {
  final JadwalModel jadwal;
  final String semester;
  final List<SlotJamModel> slots;
  final List<MapelModel> mapel;

  const _SheetUbahJadwal({
    required this.jadwal,
    required this.semester,
    required this.slots,
    required this.mapel,
  });

  @override
  State<_SheetUbahJadwal> createState() => _SheetUbahJadwalState();
}

class _SheetUbahJadwalState extends State<_SheetUbahJadwal> {
  static const _daftarHari = ['senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu'];

  late String _hari;
  late int _idMapel;
  int? _idSlot;
  late int _jamMulaiH;
  late int _jamMulaiM;
  late int _jamSelesaiH;
  late int _jamSelesaiM;
  late final TextEditingController _ketC;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _hari = _daftarHari.contains(widget.jadwal.hari) ? widget.jadwal.hari : 'senin';
    _idMapel = widget.jadwal.idMapel;
    _idSlot = widget.jadwal.idSlot;
    final (mh, mm) = _uraiJam(widget.jadwal.jamMulai, 7, 0);
    final (sh, sm) = _uraiJam(widget.jadwal.jamSelesai, 7, 35);
    _jamMulaiH = mh;
    _jamMulaiM = mm;
    _jamSelesaiH = sh;
    _jamSelesaiM = sm;
    _ketC = TextEditingController(text: widget.jadwal.keterangan ?? '');
  }

  @override
  void dispose() {
    _ketC.dispose();
    super.dispose();
  }

  (int, int) _uraiJam(String s, int defH, int defM) {
    final parts = s.split(':');
    if (parts.length < 2) return (defH, defM);
    final h = int.tryParse(parts[0]) ?? defH;
    final m = int.tryParse(parts[1]) ?? defM;
    return (h.clamp(6, 17), m.clamp(0, 59));
  }

  String _formatJam(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  int get _durasiMenit =>
      (_jamSelesaiH * 60 + _jamSelesaiM) - (_jamMulaiH * 60 + _jamMulaiM);

  Future<void> _pilihJamVisual({required bool mulai}) async {
    final awalH = mulai ? _jamMulaiH : _jamSelesaiH;
    final awalM = mulai ? _jamMulaiM : _jamSelesaiM;
    final hasil = await tampilkanDialogAnimasi<(int, int)>(
      context: context,
      builder: (ctx) => _DialogPemilihJamVisual(
        judul: mulai
            ? tr('Atur Jam Mulai', 'Set Start Time')
            : tr('Atur Jam Selesai', 'Set End Time'),
        jamAwal: awalH,
        menitAwal: awalM,
      ),
    );
    if (hasil != null && mounted) {
      setState(() {
        _idSlot = null;
        if (mulai) {
          _jamMulaiH = hasil.$1;
          _jamMulaiM = hasil.$2;
          // Jika jam selesai <= jam mulai, geser otomatis +35 menit agar tetap valid
          if (_durasiMenit <= 0) {
            final total = _jamMulaiH * 60 + _jamMulaiM + 35;
            _jamSelesaiH = (total ~/ 60).clamp(6, 17);
            _jamSelesaiM = total % 60;
          }
        } else {
          _jamSelesaiH = hasil.$1;
          _jamSelesaiM = hasil.$2;
        }
      });
    }
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;
    if (_durasiMenit <= 0) {
      tampilkanNotifikasi(
        context,
        tr(
          'Jam selesai harus lebih besar dari jam mulai.',
          'End time must be later than start time.',
        ),
        jenis: JenisNotifikasi.peringatan,
      );
      return;
    }

    final jamMulaiStr = _formatJam(_jamMulaiH, _jamMulaiM);
    final jamSelesaiStr = _formatJam(_jamSelesaiH, _jamSelesaiM);

    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: tr('Simpan Perubahan Jadwal?', 'Save Schedule Changes?'),
      pesan: tr(
        'Jadwal ${widget.jadwal.mapel} akan diperbarui menjadi ${DateFormatter.labelHariDariApi(_hari)}, $jamMulaiStr - $jamSelesaiStr.',
        'Schedule for ${widget.jadwal.mapel} will be updated to ${DateFormatter.labelHariDariApi(_hari)}, $jamMulaiStr - $jamSelesaiStr.',
      ),
      labelKonfirmasi: AppStrings.t('Perbarui'),
      tipe: TipeDialog.konfirmasi,
      ikon: Icons.schedule_rounded,
    );
    if (yakin != true || !mounted) return;

    setState(() => _menyimpan = true);
    try {
      await JadwalService.ubah(
        widget.jadwal.id,
        semester: widget.semester,
        idMapel: _idMapel,
        hari: _hari,
        jamMulai: jamMulaiStr,
        jamSelesai: jamSelesaiStr,
        idSlot: _idSlot,
        keterangan: _ketC.text.trim(),
      );
      if (!mounted) return;
      final msg = tr(
        'Jadwal ${widget.jadwal.mapel} berhasil diperbarui (${DateFormatter.labelHariDariApi(_hari)} $jamMulaiStr-$jamSelesaiStr).',
        'Schedule updated successfully.',
      );
      tampilkanNotifikasi(context, msg, jenis: JenisNotifikasi.berhasil);
      NotifikasiAppService.instance.kirim(
        judul: tr('Jadwal Diperbarui', 'Schedule Updated'),
        pesan: msg,
        kategori: 'jadwal',
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      tampilkanNotifikasi(
        context,
        pesanDariError(e),
        judul: tr('Perubahan Jadwal', 'Schedule Update'),
        jenis: JenisNotifikasi.peringatan,
        durasi: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final durasi = _durasiMenit;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_calendar_rounded, color: AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Ubah Jadwal Mengajar', 'Edit Teaching Schedule'),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(
                            widget.jadwal.mapel,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Pilih Hari dengan chip interaktif
                Text(
                  tr('Pilih Hari', 'Select Day'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final h in _daftarHari)
                      ChoiceChip(
                        label: Text(
                          DateFormatter.labelHariDariApi(h),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _hari == h ? Colors.white : AppColors.textDark,
                          ),
                        ),
                        selected: _hari == h,
                        selectedColor: AppColors.headerGreen,
                        backgroundColor: AppColors.toggleBg,
                        side: const BorderSide(color: AppColors.border),
                        onSelected: (_) => setState(() => _hari = h),
                      ),
                  ],
                ),

                if (widget.mapel.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    tr('Mata Pelajaran', 'Subject'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AppDropdown<int>(
                    value: widget.mapel.any((m) => m.id == _idMapel) ? _idMapel : null,
                    hint: widget.jadwal.mapel,
                    judulSheet: tr('Pilih Mata Pelajaran', 'Select Subject'),
                    prefixIcon: Icons.menu_book_rounded,
                    items: [
                      for (final m in widget.mapel)
                        AppDropdownItem(value: m.id, label: m.nama),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _idMapel = v);
                    },
                  ),
                ],

                // Pilihan cepat jadwal pelajaran bila tersedia
                if (widget.slots.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    tr('Pilihan Cepat Jadwal Pelajaran', 'Quick Class Schedule Presets'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final s in widget.slots)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                '${s.labelTampilSlot} (${s.rentangJam})',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _idSlot == s.id ? Colors.white : AppColors.textDark,
                                ),
                              ),
                              selected: _idSlot == s.id,
                              selectedColor: AppColors.primary,
                              backgroundColor: AppColors.toggleBg,
                              side: const BorderSide(color: AppColors.border),
                              onSelected: (_) {
                                final (mh, mm) = _uraiJam(s.jamMulai, 7, 0);
                                final (sh, sm) = _uraiJam(s.jamSelesai, 7, 35);
                                setState(() {
                                  _idSlot = s.id;
                                  _jamMulaiH = mh;
                                  _jamMulaiM = mm;
                                  _jamSelesaiH = sh;
                                  _jamSelesaiM = sm;
                                });
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                // Pemilih Jam Visual interaktif (Mulai & Selesai)
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      tr('Waktu Pelajaran', 'Class Time'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: durasi > 0
                            ? AppColors.success.withValues(alpha: 0.12)
                            : AppColors.accentRed.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        durasi > 0
                            ? '$durasi ${tr('menit', 'mins')}'
                            : tr('Jam tidak valid', 'Invalid range'),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: durasi > 0 ? AppColors.success : AppColors.accentRed,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _KartuJamInteraktif(
                        label: tr('Jam Mulai', 'Start Time'),
                        jam: _formatJam(_jamMulaiH, _jamMulaiM),
                        ikon: Icons.play_circle_outline_rounded,
                        onTap: () => _pilihJamVisual(mulai: true),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(Icons.arrow_forward_rounded, color: AppColors.textMuted),
                    ),
                    Expanded(
                      child: _KartuJamInteraktif(
                        label: tr('Jam Selesai', 'End Time'),
                        jam: _formatJam(_jamSelesaiH, _jamSelesaiM),
                        ikon: Icons.stop_circle_outlined,
                        onTap: () => _pilihJamVisual(mulai: false),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                Text(
                  tr('Keterangan (Opsional)', 'Notes (Optional)'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _ketC,
                  maxLines: 2,
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: tr('Contoh: Praktikum di ruang kelas', 'e.g. Classroom practice'),
                    hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppColors.textHint),
                    filled: true,
                    fillColor: AppColors.toggleBg,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                    ),
                  ),
                ),

                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: _menyimpan ? null : () => Navigator.of(context).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textDark,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            AppStrings.t('Batal'),
                            style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _menyimpan ? null : _simpan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _menyimpan
                              ? const LoadingIndicator.small(size: 24)
                              : Text(
                                  tr('Simpan Jadwal', 'Save Schedule'),
                                  style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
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
      ),
    );
  }
}

class _KartuJamInteraktif extends StatelessWidget {
  final String label;
  final String jam;
  final IconData ikon;
  final VoidCallback onTap;

  const _KartuJamInteraktif({
    required this.label,
    required this.jam,
    required this.ikon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.toggleBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(ikon, size: 15, color: AppColors.headerGreen),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    jam,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.access_time_rounded, size: 18, color: AppColors.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog pemilih jam yang intuitif dengan tombol +/- dan pilihan cepat jam & menit.
class _DialogPemilihJamVisual extends StatefulWidget {
  final String judul;
  final int jamAwal;
  final int menitAwal;

  const _DialogPemilihJamVisual({
    required this.judul,
    required this.jamAwal,
    required this.menitAwal,
  });

  @override
  State<_DialogPemilihJamVisual> createState() => _DialogPemilihJamVisualState();
}

class _DialogPemilihJamVisualState extends State<_DialogPemilihJamVisual> {
  static const _menitCepat = [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55];

  late int _jam;
  late int _menit;

  @override
  void initState() {
    super.initState();
    _jam = widget.jamAwal.clamp(6, 17);
    _menit = widget.menitAwal.clamp(0, 55);
  }

  @override
  Widget build(BuildContext context) {
    final jamStr = _jam.toString().padLeft(2, '0');
    final menitStr = _menit.toString().padLeft(2, '0');

    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            color: AppColors.headerGreen,
            child: Column(
              children: [
                Text(
                  widget.judul,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$jamStr : $menitStr',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Pilih Jam (06–17)', 'Select Hour (06–17)'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var h = 6; h <= 17; h++)
                      _ChipAngka(
                        teks: h.toString().padLeft(2, '0'),
                        aktif: _jam == h,
                        onTap: () => setState(() => _jam = h),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  tr('Pilih Menit', 'Select Minute'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in _menitCepat)
                      _ChipAngka(
                        teks: m.toString().padLeft(2, '0'),
                        aktif: _menit == m,
                        onTap: () => setState(() => _menit = m),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textDark,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          AppStrings.t('Batal'),
                          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop((_jam, _menit)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          tr('Terapkan', 'Apply'),
                          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipAngka extends StatelessWidget {
  final String teks;
  final bool aktif;
  final VoidCallback onTap;

  const _ChipAngka({required this.teks, required this.aktif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: aktif ? AppColors.primary : AppColors.toggleBg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 44,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: aktif ? AppColors.primary : AppColors.border),
          ),
          child: Text(
            teks,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
              color: aktif ? Colors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}
