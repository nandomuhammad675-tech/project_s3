import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/screens/guru/disiplin/form_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/disiplin_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_dialog.dart';
import 'package:si_kesa/widgets/app_dropdown.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Rekap Kedisiplinan Guru: semua catatan kelas sendiri dengan filter interaktif,
/// tombol Ubah, dan tombol Hapus berkonfirmasi (Poin #26).
class RekapDisiplinGuruScreen extends StatefulWidget {
  const RekapDisiplinGuruScreen({super.key});

  @override
  State<RekapDisiplinGuruScreen> createState() => _RekapDisiplinGuruScreenState();
}

class _RekapDisiplinGuruScreenState extends State<RekapDisiplinGuruScreen> {
  List<CatatanDisiplinModel> _catatan = const [];
  bool _memuat = true;
  String? _galat;
  int? _filterSiswa;
  int? _menghapusId;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat({bool senyap = false}) async {
    try {
      final d = await DisiplinService.daftar();
      if (!mounted) return;
      setState(() {
        _catatan = d;
        _memuat = false;
        _galat = null;
        if (_filterSiswa != null && !d.any((c) => c.idSiswa == _filterSiswa)) {
          _filterSiswa = null;
        }
      });
    } catch (e) {
      if (!mounted || senyap) return;
      setState(() {
        _galat = pesanDariError(e);
        _memuat = false;
      });
    }
  }

  void _cobaLagi() {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    _muat();
  }

  Future<void> _ubah(CatatanDisiplinModel c) async {
    final hasil = await Navigator.of(context).push<bool>(
      buatRuteHalaman(DisiplinGuruScreen(catatan: c)),
    );
    if (hasil == true && mounted) {
      tampilkanNotifikasi(
        context,
        tr('Catatan kedisiplinan diperbarui.', 'Discipline note updated.'),
        jenis: JenisNotifikasi.berhasil,
      );
      await _muat(senyap: true);
    }
  }

  Future<void> _hapus(CatatanDisiplinModel c) async {
    if (_menghapusId != null) return;
    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: tr('Hapus Catatan Kedisiplinan?', 'Delete Discipline Note?'),
      pesan: tr(
        'Catatan pelanggaran milik ${c.namaSiswa} akan dihapus jika tidak jadi diberikan.',
        'The discipline note for ${c.namaSiswa} will be permanently deleted.',
      ),
      detailTambahan:
          '${tr('Pelanggaran', 'Violation')}: ${c.jenisPelanggaran}\n'
          '${tr('Tanggal', 'Date')}: ${DateFormatter.lengkap(c.tanggal)}',
      labelKonfirmasi: AppStrings.t('Hapus'),
      tipe: TipeDialog.bahaya,
    );
    if (yakin != true || !mounted) return;

    setState(() => _menghapusId = c.idCatatan);
    try {
      await DisiplinService.hapus(c.idCatatan);
      if (!mounted) return;
      setState(() => _menghapusId = null);
      final msg = tr(
        'Catatan kedisiplinan ${c.namaSiswa} berhasil dihapus.',
        'Discipline note for ${c.namaSiswa} deleted.',
      );
      tampilkanNotifikasi(context, msg, jenis: JenisNotifikasi.berhasil);
      NotifikasiAppService.instance.kirim(
        judul: tr('Catatan Kedisiplinan Dihapus', 'Discipline Note Deleted'),
        pesan: msg,
        kategori: 'disiplin',
      );
      await _muat(senyap: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menghapusId = null);
      tampilkanNotifikasi(
        context,
        pesanDariError(e),
        judul: tr('Gagal Menghapus', 'Delete Failed'),
        jenis: JenisNotifikasi.peringatan,
        durasi: const Duration(seconds: 4),
      );
    }
  }

  List<MapEntry<int, String>> get _opsiSiswa {
    final m = <int, String>{};
    for (final c in _catatan) {
      m[c.idSiswa] = c.namaSiswa;
    }
    return m.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(title: AppStrings.t('Rekap Kedisiplinan'), builder: _isiLayar),
    );
  }

  Widget _isiLayar(double tinggiHeader) {
    if (_memuat) {
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: const LoadingIndicator(),
      );
    }
    if (_galat != null) {
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: ErrorState(message: _galat!, onRetry: _cobaLagi),
      );
    }

    final tampil =
        _catatan.where((c) => _filterSiswa == null || c.idSiswa == _filterSiswa).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(senyap: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, tinggiHeader + 20, 18, 28),
        children: [
          if (_opsiSiswa.isNotEmpty) _filter(),
          if (tampil.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14, left: 2),
              child: Text(
                '${tampil.length} ${tr('catatan', 'notes')}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          const SizedBox(height: 4),
          if (tampil.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  tr('Belum ada catatan kedisiplinan.', 'No discipline notes yet.'),
                  style: const TextStyle(fontFamily: 'Poppins', color: AppColors.textMuted),
                ),
              ),
            )
          else
            ...tampil.map(_item),
        ],
      ),
    );
  }

  Widget _filter() {
    return AppDropdown<int?>(
      value: _filterSiswa,
      hint: tr('Semua Siswa', 'All Students'),
      judulSheet: tr('Filter Berdasarkan Siswa', 'Filter by Student'),
      prefixIcon: Icons.filter_list_rounded,
      searchable: _opsiSiswa.length > 5,
      items: [
        AppDropdownItem<int?>(
          value: null,
          label: tr('Semua Siswa', 'All Students'),
          icon: Icons.groups_outlined,
        ),
        for (final e in _opsiSiswa)
          AppDropdownItem<int?>(
            value: e.key,
            label: e.value,
            icon: Icons.person_outline_rounded,
          ),
      ],
      onChanged: (v) => setState(() => _filterSiswa = v),
    );
  }

  Widget _item(CatatanDisiplinModel c) {
    final sedangHapus = _menghapusId == c.idCatatan;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: (c.bisaUbah && !sedangHapus) ? () => _ubah(c) : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.namaSiswa,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accentRed.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              c.jenisPelanggaran,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!c.bisaUbah)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F3F3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_outline, size: 14, color: AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              tr('Terkunci', 'Locked'),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (c.catatan.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    c.catatan,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.textMuted),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              DateFormatter.lengkap(c.tanggal),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          if (c.semester.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.cardBeige,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Sem. ${c.semester == 'genap' ? 'Genap' : 'Ganjil'}',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (c.bisaUbah) ...[
                      InkWell(
                        onTap: sedangHapus ? null : () => _ubah(c),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.headerGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.edit_outlined, size: 15, color: AppColors.headerGreen),
                              const SizedBox(width: 4),
                              Text(
                                AppStrings.t('Ubah'),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.headerGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: sedangHapus ? null : () => _hapus(c),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.accentRed.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: sedangHapus
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: LoadingIndicator.small(size: 16),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 15,
                                      color: AppColors.accentRed,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      AppStrings.t('Hapus'),
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.accentRed,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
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
