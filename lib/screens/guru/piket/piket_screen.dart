import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/piket_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/services/piket_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_dialog.dart';
import 'package:si_kesa/widgets/app_dropdown.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Jadwal Piket Guru: UI rapi, penataan penambahan siswa lebih jelas, dropdown interaktif,
/// serta pop-up dialog konfirmasi untuk simpan, perbarui, dan hapus (Poin #22).
class PiketGuruScreen extends StatefulWidget {
  const PiketGuruScreen({super.key});

  @override
  State<PiketGuruScreen> createState() => _PiketGuruScreenState();
}

class _PiketGuruScreenState extends State<PiketGuruScreen> {
  static const _hariApi = ['senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu'];

  List<PiketModel> _piket = const [];
  List<SiswaKelasModel> _siswa = const [];
  bool _memuat = true;
  String? _galatMuat;

  String? _hari;
  PiketModel? _diubah;
  final List<int> _terpilih = [];
  bool _menyimpan = false;

  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // ===================== Data =====================

  Future<void> _muat({bool senyap = false}) async {
    try {
      final hasil = await Future.wait<dynamic>([
        PiketService.daftar(),
        PiketService.siswa(),
      ]);
      if (!mounted) return;
      setState(() {
        _piket = hasil[0] as List<PiketModel>;
        _siswa = hasil[1] as List<SiswaKelasModel>;
        _memuat = false;
        _galatMuat = null;
      });
    } catch (e) {
      if (!mounted || senyap) return;
      setState(() {
        _galatMuat = pesanDariError(e);
        _memuat = false;
      });
    }
  }

  void _cobaLagi() {
    setState(() {
      _memuat = true;
      _galatMuat = null;
    });
    _muat();
  }

  PiketModel? _cari(String hari) {
    for (final p in _piket) {
      if (p.hari == hari) return p;
    }
    return null;
  }

  String _namaSiswa(int id) {
    for (final s in _siswa) {
      if (s.idSiswa == id) return s.nama;
    }
    return 'Siswa #$id';
  }

  String _inisial(String nama) {
    final parts = nama.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return '?';
    final a = parts[0][0];
    final b = parts.length > 1 && parts[1].isNotEmpty ? parts[1][0] : '';
    return (a + b).toUpperCase();
  }

  // ===================== Form =====================

  void _reset() {
    setState(() {
      _hari = null;
      _diubah = null;
      _terpilih.clear();
      _menyimpan = false;
    });
  }

  void _fokusHari(String hari) {
    final ada = _cari(hari);
    setState(() {
      _hari = hari;
      if (ada != null) {
        _diubah = ada;
        _terpilih
          ..clear()
          ..addAll(ada.siswa.map((s) => s.idSiswa));
      } else {
        if (_diubah != null) _terpilih.clear();
        _diubah = null;
      }
    });
  }

  void _keAtas() {
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;
    if (_hari == null) {
      _tampilkanPesan(
        tr('Pilih hari piket terlebih dahulu.', 'Please select a duty day first.'),
        jenis: JenisNotifikasi.peringatan,
      );
      return;
    }
    if (_terpilih.isEmpty) {
      _tampilkanPesan(
        tr('Pilih minimal satu siswa piket.', 'Please select at least one student.'),
        jenis: JenisNotifikasi.peringatan,
      );
      return;
    }

    final mengubah = _diubah != null;
    final labelHari = DateFormatter.labelHariDariApi(_hari!);
    final daftarNama = _terpilih.map(_namaSiswa).join(', ');

    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: mengubah
          ? tr('Perbarui Jadwal Piket?', 'Update Duty Roster?')
          : tr('Simpan Jadwal Piket?', 'Save Duty Roster?'),
      pesan: mengubah
          ? tr(
              'Perubahan jadwal piket hari $labelHari (${_terpilih.length} siswa) akan disimpan.',
              'Updates to $labelHari duty roster (${_terpilih.length} students) will be saved.',
            )
          : tr(
              'Jadwal piket hari $labelHari untuk ${_terpilih.length} siswa akan ditambahkan.',
              'Duty roster for $labelHari with ${_terpilih.length} students will be saved.',
            ),
      detailTambahan: '${tr('Petugas Piket', 'Students')}: $daftarNama',
      labelKonfirmasi: mengubah ? AppStrings.t('Perbarui') : AppStrings.t('Simpan'),
      tipe: TipeDialog.konfirmasi,
      ikon: mengubah ? Icons.edit_calendar_rounded : Icons.cleaning_services_rounded,
    );
    if (yakin != true || !mounted) return;

    setState(() => _menyimpan = true);

    try {
      if (mengubah) {
        await PiketService.ubah(_diubah!.idPiket, idSiswa: List.of(_terpilih));
      } else {
        await PiketService.tambah(hari: _hari!, idSiswa: List.of(_terpilih));
      }
      if (!mounted) return;
      _reset();
      final msg = mengubah
          ? tr('Jadwal piket hari $labelHari berhasil diperbarui.', '$labelHari duty roster updated.')
          : tr('Jadwal piket hari $labelHari berhasil disimpan.', '$labelHari duty roster saved.');
      _tampilkanPesan(msg, jenis: JenisNotifikasi.berhasil);
      NotifikasiAppService.instance.kirim(
        judul: mengubah
            ? tr('Jadwal Piket Diperbarui', 'Duty Roster Updated')
            : tr('Jadwal Piket Tersimpan', 'Duty Roster Saved'),
        pesan: msg,
        kategori: 'piket',
      );
      await _muat(senyap: true);
    } catch (e) {
      _gagal(e);
    }
  }

  Future<void> _hapus({PiketModel? target}) async {
    final piket = target ?? _diubah;
    if (piket == null || _menyimpan) return;

    final labelHari = DateFormatter.labelHariDariApi(piket.hari);
    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: tr('Hapus Piket Hari $labelHari?', 'Delete $labelHari Duty Roster?'),
      pesan: tr(
        'Seluruh daftar siswa piket pada hari $labelHari akan dihapus.',
        'All students assigned for $labelHari duty will be removed.',
      ),
      detailTambahan: piket.namaSiswa.isNotEmpty
          ? '${tr('Siswa', 'Students')}: ${piket.namaSiswa}'
          : null,
      labelKonfirmasi: AppStrings.t('Hapus'),
      tipe: TipeDialog.bahaya,
    );
    if (yakin != true || !mounted) return;

    setState(() => _menyimpan = true);
    try {
      await PiketService.hapus(piket.idPiket);
      if (!mounted) return;
      _reset();
      final msg = tr('Jadwal piket hari $labelHari berhasil dihapus.', '$labelHari duty roster deleted.');
      _tampilkanPesan(msg, jenis: JenisNotifikasi.berhasil);
      NotifikasiAppService.instance.kirim(
        judul: tr('Jadwal Piket Dihapus', 'Duty Roster Deleted'),
        pesan: msg,
        kategori: 'piket',
      );
      await _muat(senyap: true);
    } catch (e) {
      _gagal(e);
    }
  }

  void _gagal(Object e) {
    if (!mounted) return;
    String pesan;
    if (e is ApiException) {
      pesan = e.statusCode == null
          ? tr('Belum tersimpan. Periksa koneksi lalu coba lagi.', 'Not saved. Check your connection.')
          : (e.errors.values.firstOrNull ?? e.message);
    } else {
      pesan = pesanDariError(e);
    }
    setState(() => _menyimpan = false);
    _tampilkanPesan(pesan, jenis: JenisNotifikasi.gagal);
  }

  void _tampilkanPesan(String teks, {JenisNotifikasi jenis = JenisNotifikasi.info}) {
    tampilkanNotifikasi(context, teks, jenis: jenis);
  }

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(title: AppStrings.t('Jadwal Piket'), builder: _isiLayar),
    );
  }

  Widget _isiLayar(double tinggiHeader) {
    if (_memuat) {
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: const LoadingIndicator(),
      );
    }
    if (_galatMuat != null) {
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: ErrorState(message: _galatMuat!, onRetry: _cobaLagi),
      );
    }

    final sekarang = DateTime.now();
    final awal = sekarang.weekday == DateTime.sunday
        ? sekarang.day + 1
        : sekarang.day - (sekarang.weekday - 1);
    final hariIni = sekarang.weekday == DateTime.sunday ? null : _hariApi[sekarang.weekday - 1];

    return RefreshIndicator(
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(senyap: true),
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, tinggiHeader + 18, 16, 28),
        children: [
          _kartuForm(),
          const SizedBox(height: 22),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.headerGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.event_note_rounded, size: 20, color: AppColors.headerGreen),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr('Jadwal Piket Mingguan Kelas', 'Weekly Class Duty Roster'),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                '${_piket.length}/6 ${tr('hari', 'days')}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.headerGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _hariApi.length; i++)
            _kartuHari(
              i,
              DateTime(sekarang.year, sekarang.month, awal + i),
              _hariApi[i] == hariIni,
            ),
        ],
      ),
    );
  }

  Widget _kartuForm() {
    final mengubah = _diubah != null;
    final sisa = _siswa.where((s) => !_terpilih.contains(s.idSiswa)).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: (mengubah ? AppColors.primary : AppColors.headerGreen)
                      .withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  mengubah ? Icons.edit_calendar_rounded : Icons.cleaning_services_rounded,
                  size: 22,
                  color: mengubah ? AppColors.primary : AppColors.headerGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mengubah
                          ? tr('Ubah Jadwal Piket', 'Edit Duty Roster')
                          : tr('Atur Jadwal Piket', 'Set Duty Roster'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      tr(
                        'Pilih hari lalu tambahkan siswa petugas piket',
                        'Select a day then add assigned students',
                      ),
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
          const SizedBox(height: 16),

          _label(tr('Hari Piket', 'Duty Day')),
          AppDropdown<String>(
            value: _hari,
            hint: tr('Pilih Hari', 'Select Day'),
            judulSheet: tr('Pilih Hari Piket', 'Select Duty Day'),
            prefixIcon: Icons.calendar_today_rounded,
            enabled: !_menyimpan,
            items: [
              for (final h in _hariApi)
                AppDropdownItem<String>(
                  value: h,
                  label: DateFormatter.labelHariDariApi(h),
                  subtitle: _cari(h) != null
                      ? '${_cari(h)!.siswa.length} ${tr('siswa sudah terjadwal', 'students assigned')}'
                      : tr('Belum ada jadwal', 'No roster yet'),
                ),
            ],
            onChanged: (v) {
              if (v != null) _fokusHari(v);
            },
          ),

          const SizedBox(height: 16),
          Row(
            children: [
              _label(tr('Daftar Siswa Piket', 'Assigned Students')),
              const Spacer(),
              if (_terpilih.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.headerGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_terpilih.length} ${tr('terpilih', 'selected')}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.headerGreen,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          AppDropdown<int>(
            value: null,
            hint: sisa.isEmpty
                ? tr('Semua siswa sudah ditambahkan', 'All students added')
                : tr('+ Tambah Siswa ke Daftar Piket', '+ Add Student to Roster'),
            judulSheet: tr('Pilih Siswa Piket', 'Select Student for Duty'),
            prefixIcon: Icons.person_add_alt_1_rounded,
            enabled: !_menyimpan && sisa.isNotEmpty,
            searchable: true,
            items: [
              for (final s in sisa)
                AppDropdownItem<int>(
                  value: s.idSiswa,
                  label: s.nama,
                  subtitle: s.nomorAbsen != null ? 'No. Absen ${s.nomorAbsen}' : null,
                  icon: Icons.person_outline_rounded,
                ),
            ],
            onChanged: (v) {
              if (v != null && !_terpilih.contains(v)) {
                setState(() => _terpilih.add(v));
              }
            },
          ),

          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.toggleBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: _terpilih.isEmpty
                ? Row(
                    children: [
                      const Icon(Icons.group_outlined, size: 18, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(
                            'Belum ada siswa dipilih. Gunakan tombol di atas untuk menambah siswa.',
                            'No students selected yet. Use the picker above to add students.',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _terpilih.map(_chip).toList(),
                  ),
          ),

          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: _menyimpan ? null : _reset,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textDark,
                      backgroundColor: AppColors.white,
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
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _menyimpan ? null : _simpan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.primary,
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _menyimpan
                        ? const LoadingIndicator.small(size: 24)
                        : Text(
                            mengubah ? AppStrings.t('Perbarui') : AppStrings.t('Simpan'),
                            style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ),
            ],
          ),
          if (mengubah) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _menyimpan ? null : () => _hapus(),
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
                label: Text(
                  tr('Hapus Jadwal Hari Ini', 'Delete This Day Roster'),
                  style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accentRed,
                  backgroundColor: AppColors.accentRed.withValues(alpha: 0.06),
                  side: BorderSide(color: AppColors.accentRed.withValues(alpha: 0.45)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(int id) {
    final nama = _namaSiswa(id);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: AppColors.headerGreen.withValues(alpha: 0.14),
            child: Text(
              _inisial(nama),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.headerGreen,
              ),
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 165),
            child: Text(
              nama,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _menyimpan ? null : () => setState(() => _terpilih.remove(id)),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 16, color: AppColors.accentRed),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuHari(int i, DateTime tanggal, bool hariIni) {
    final api = _hariApi[i];
    final p = _cari(api);
    final dikerjakan = _hari == api;
    final adaSiswa = p != null && p.siswa.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: dikerjakan
              ? AppColors.primary
              : (hariIni ? AppColors.headerGreen : AppColors.border),
          width: (dikerjakan || hariIni) ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          DateFormatter.labelHariDariApi(api),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (hariIni) ...[
                          const SizedBox(width: 8),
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
                      ],
                    ),
                    Text(
                      DateFormatter.tanggalBulanTahun(tanggal),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (p != null) ...[
                IconButton(
                  tooltip: AppStrings.t('Hapus'),
                  onPressed: _menyimpan ? null : () => _hapus(target: p),
                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.accentRed),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 2),
              ],
              Material(
                color: p == null
                    ? AppColors.headerGreen.withValues(alpha: 0.12)
                    : AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _menyimpan
                      ? null
                      : () {
                          _fokusHari(api);
                          _keAtas();
                        },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          p == null ? Icons.add_rounded : Icons.edit_rounded,
                          size: 15,
                          color: p == null ? AppColors.headerGreen : AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          p == null ? tr('Tambah', 'Add') : AppStrings.t('Ubah'),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p == null ? AppColors.headerGreen : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!adaSiswa)
            Text(
              tr('Belum ada siswa piket terjadwal', 'No students scheduled yet'),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                color: AppColors.textMuted,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in p.siswa)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.toggleBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      s.nama,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _label(String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        teks,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
    );
  }
}
