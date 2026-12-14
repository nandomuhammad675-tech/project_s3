import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/disiplin_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/app_calendar_dialog.dart';
import 'package:si_kesa/widgets/app_dialog.dart';
import 'package:si_kesa/widgets/app_dropdown.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Kedisiplinan Guru: input interaktif, dukungan deskripsi hingga 500 kata (Poin #25),
/// kalender Bahasa Indonesia tanpa batas tahun, dan dialog konfirmasi sebelum simpan (Poin #24).
class DisiplinGuruScreen extends StatefulWidget {
  final CatatanDisiplinModel? catatan;
  const DisiplinGuruScreen({super.key, this.catatan});

  @override
  State<DisiplinGuruScreen> createState() => _DisiplinGuruScreenState();
}

class _DisiplinGuruScreenState extends State<DisiplinGuruScreen> {
  static const Color _merah = Color(0xFFB03A2E);
  static const int _maksKata = 500;
  static const _contohPelanggaran = [
    'Terlambat datang',
    'Seragam tidak lengkap',
    'Tidak mengerjakan tugas',
    'Kurang tertib di kelas',
  ];

  List<SiswaKelasModel> _siswa = const [];
  List<CatatanDisiplinModel> _catatan = const [];
  bool _memuat = true;
  String? _galatMuat;

  final _jenis = TextEditingController();
  final _isi = TextEditingController();

  int? _idSiswa;
  DateTime _tanggal = DateTime.now();
  bool _menyimpan = false;

  bool get _mengubah => widget.catatan != null;

  int get _jumlahKata {
    final trimmed = _isi.text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  String _namaSiswaTerpilih() {
    if (_mengubah) return widget.catatan!.namaSiswa;
    for (final s in _siswa) {
      if (s.idSiswa == _idSiswa) return s.nama;
    }
    return '-';
  }

  @override
  void initState() {
    super.initState();
    final c = widget.catatan;
    if (c != null) {
      _idSiswa = c.idSiswa;
      _tanggal = c.tanggal;
      _jenis.text = c.jenisPelanggaran;
      _isi.text = c.catatan;
      _memuat = false;
    } else {
      _muat();
    }
  }

  @override
  void dispose() {
    _jenis.dispose();
    _isi.dispose();
    super.dispose();
  }

  // ===================== Data =====================

  Future<void> _muat({bool senyap = false}) async {
    try {
      final hasil = await Future.wait<dynamic>([
        DisiplinService.siswa(),
        DisiplinService.daftar(),
      ]);
      if (!mounted) return;
      setState(() {
        _siswa = hasil[0] as List<SiswaKelasModel>;
        _catatan = hasil[1] as List<CatatanDisiplinModel>;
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

  int get _adaCatatan {
    final ids = _catatan.map((c) => c.idSiswa).toSet();
    return _siswa.where((s) => ids.contains(s.idSiswa)).length;
  }

  int get _disiplin => _siswa.length - _adaCatatan;

  // ===================== Form =====================

  void _kosongkanForm() {
    setState(() {
      _idSiswa = null;
      _tanggal = DateTime.now();
      _jenis.clear();
      _isi.clear();
      _menyimpan = false;
    });
  }

  Future<void> _pilihTanggal() async {
    // Kalender kustom Bahasa Indonesia tanpa pembatasan tahun (Poin #18 & #20)
    final dipilih = await tampilkanKalenderAplikasi(
      context,
      initialDate: _tanggal,
      judul: tr('Pilih Tanggal Catatan', 'Select Note Date'),
    );
    if (dipilih != null && mounted) {
      setState(() => _tanggal = dipilih);
    }
  }

  String? _validasi() {
    if (_idSiswa == null) {
      return tr('Pilih siswa terlebih dahulu.', 'Please select a student first.');
    }
    if (_jenis.text.trim().isEmpty) {
      return tr('Jenis pelanggaran wajib diisi.', 'Violation type is required.');
    }
    if (_isi.text.trim().isEmpty) {
      return tr('Deskripsi catatan wajib diisi.', 'Description note is required.');
    }
    if (_jumlahKata > _maksKata) {
      return tr(
        'Deskripsi catatan maksimal $_maksKata kata (saat ini $_jumlahKata kata).',
        'Description cannot exceed $_maksKata words (currently $_jumlahKata words).',
      );
    }
    return null;
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;
    final salah = _validasi();
    if (salah != null) {
      tampilkanNotifikasi(context, salah, jenis: JenisNotifikasi.peringatan);
      return;
    }

    final jenis = _jenis.text.trim();
    final isi = _isi.text.trim();
    final namaSiswa = _namaSiswaTerpilih();
    final ringkasanCatatan = isi.length > 90 ? '${isi.substring(0, 90)}...' : isi;

    // Dialog konfirmasi sebelum menyimpan agar guru yakin terlebih dahulu (Poin #24)
    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: _mengubah
          ? tr('Perbarui Catatan Kedisiplinan?', 'Update Discipline Note?')
          : tr('Simpan Catatan Kedisiplinan?', 'Save Discipline Note?'),
      pesan: tr(
        'Pastikan data catatan kedisiplinan siswa sudah sesuai sebelum disimpan.',
        'Please confirm the student discipline details before saving.',
      ),
      detailTambahan:
          '${tr('Siswa', 'Student')}: $namaSiswa\n'
          '${tr('Tanggal', 'Date')}: ${DateFormatter.lengkap(_tanggal)}\n'
          '${tr('Pelanggaran', 'Violation')}: $jenis\n'
          '${tr('Catatan', 'Note')}: $ringkasanCatatan',
      labelKonfirmasi: _mengubah ? AppStrings.t('Perbarui') : AppStrings.t('Simpan'),
      tipe: TipeDialog.konfirmasi,
      ikon: Icons.assignment_turned_in_rounded,
    );
    if (yakin != true || !mounted) return;

    setState(() => _menyimpan = true);

    try {
      if (_mengubah) {
        await DisiplinService.ubah(
          widget.catatan!.idCatatan,
          tanggal: _tanggal,
          jenis: jenis,
          catatan: isi,
        );
        if (!mounted) return;
        NotifikasiAppService.instance.kirim(
          judul: tr('Catatan Kedisiplinan Diperbarui', 'Discipline Note Updated'),
          pesan: '$namaSiswa — $jenis',
          kategori: 'disiplin',
        );
        Navigator.of(context).pop(true);
        return;
      }

      await DisiplinService.tambah(
        idSiswa: _idSiswa!,
        tanggal: _tanggal,
        jenis: jenis,
        catatan: isi,
      );
      if (!mounted) return;
      _kosongkanForm();
      tampilkanNotifikasi(
        context,
        tr('Catatan kedisiplinan tersimpan.', 'Discipline note saved.'),
        jenis: JenisNotifikasi.berhasil,
      );
      NotifikasiAppService.instance.kirim(
        judul: tr('Catatan Kedisiplinan Baru', 'New Discipline Note'),
        pesan: '$namaSiswa — $jenis',
        kategori: 'disiplin',
      );
      await _muat(senyap: true);
    } catch (e) {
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
      tampilkanNotifikasi(context, pesan, jenis: JenisNotifikasi.gagal);
    }
  }

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(
        title: _mengubah
            ? tr('Ubah Kedisiplinan', 'Edit Discipline')
            : AppStrings.t('Kedisiplinan'),
        builder: _isiLayar,
      ),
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

    final daftar = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18, tinggiHeader + 18, 18, 32),
      children: [
        if (!_mengubah) ...[
          _statistik(),
          const SizedBox(height: 22),
        ],
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            _mengubah
                ? tr('Ubah Catatan Kedisiplinan', 'Edit Discipline Note')
                : tr('Catat Kedisiplinan Siswa', 'Record Student Discipline'),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.headerGreen,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 2, bottom: 12),
          child: Text(
            _mengubah
                ? tr('Perbaiki detail catatan kedisiplinan siswa', 'Update student discipline record details')
                : tr('Tambahkan catatan pembinaan atau pelanggaran siswa', 'Add a student guidance or violation note'),
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.textMuted),
          ),
        ),
        _kartuForm(),
      ],
    );

    if (_mengubah) return daftar;

    return RefreshIndicator(
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(senyap: true),
      child: daftar,
    );
  }

  Widget _statistik() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.toggleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _angka(
              '$_disiplin',
              tr('Siswa Disiplin', 'Disciplined'),
              AppColors.headerGreen,
              Icons.verified_user_outlined,
            ),
          ),
          Container(width: 1, height: 50, color: AppColors.border),
          Expanded(
            child: _angka(
              '$_adaCatatan',
              tr('Ada Catatan', 'Has Notes'),
              _merah,
              Icons.assignment_late_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _angka(String nilai, String label, Color warna, IconData ikon) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(ikon, size: 20, color: warna),
            const SizedBox(width: 6),
            Text(
              nilai,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: warna,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _kartuForm() {
    final kata = _jumlahKata;
    final melebihi = kata > _maksKata;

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
          _label(tr('Nama Siswa', 'Student Name')),
          _pilihSiswa(),
          const SizedBox(height: 16),

          _label(tr('Tanggal Kejadian', 'Date')),
          Material(
            color: AppColors.toggleBg,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: _menyimpan ? null : _pilihTanggal,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded, size: 20, color: AppColors.headerGreen),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        DateFormatter.lengkap(_tanggal),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          _label(tr('Jenis Pelanggaran', 'Violation Type')),
          TextField(
            controller: _jenis,
            enabled: !_menyimpan,
            maxLength: 100,
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 13.5, color: AppColors.textDark),
            decoration: _dekorasiKotak(
              tr('Contoh: Terlambat, tidak memakai seragam', 'e.g. Late arrival, incomplete uniform'),
              prefixIcon: Icons.warning_amber_rounded,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final saran in _contohPelanggaran)
                InkWell(
                  onTap: _menyimpan ? null : () => setState(() => _jenis.text = saran),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.toggleBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      saran,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: AppColors.textTab,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              _label(tr('Catatan Kedisiplinan', 'Discipline Description')),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: melebihi
                      ? AppColors.accentRed.withValues(alpha: 0.12)
                      : AppColors.toggleBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: melebihi ? AppColors.accentRed : AppColors.border),
                ),
                child: Text(
                  '$kata / $_maksKata ${tr('kata', 'words')}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: melebihi ? AppColors.accentRed : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _isi,
            enabled: !_menyimpan,
            minLines: 4,
            maxLines: 10,
            maxLength: 5000,
            keyboardType: TextInputType.multiline,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.textDark,
            ),
            decoration: _dekorasiKotak(
              tr(
                'Tulis keterangan lengkap pelanggaran siswa (maks. 500 kata)...',
                'Write full discipline note details (max 500 words)...',
              ),
              errorBorder: melebihi,
            ),
          ),

          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _menyimpan ? null : () => Navigator.of(context).maybePop(),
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
              const SizedBox(width: 14),
              Expanded(
                child: SizedBox(
                  height: 48,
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
                            _mengubah ? AppStrings.t('Perbarui') : AppStrings.t('Simpan'),
                            style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pilihSiswa() {
    if (_mengubah) {
      return Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: AppColors.toggleBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.person_outline_rounded, size: 19, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.catatan!.namaSiswa,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return AppDropdown<int>(
      value: _idSiswa,
      hint: tr('Pilih Siswa', 'Select Student'),
      judulSheet: tr('Pilih Nama Siswa', 'Select Student Name'),
      prefixIcon: Icons.person_outline_rounded,
      enabled: !_menyimpan,
      searchable: true,
      items: [
        for (final s in _siswa)
          AppDropdownItem<int>(
            value: s.idSiswa,
            label: s.nama,
            subtitle: s.nomorAbsen != null ? 'No. Absen ${s.nomorAbsen}' : null,
          ),
      ],
      onChanged: (v) => setState(() => _idSiswa = v),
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

  InputDecoration _dekorasiKotak(
    String hint, {
    IconData? prefixIcon,
    bool errorBorder = false,
  }) {
    final brd = errorBorder ? AppColors.accentRed : AppColors.border;
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textHint),
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20, color: AppColors.headerGreen) : null,
      counterText: '',
      filled: true,
      fillColor: AppColors.toggleBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: brd),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: brd),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: errorBorder ? AppColors.accentRed : AppColors.primary,
          width: 1.5,
        ),
      ),
    );
  }
}
