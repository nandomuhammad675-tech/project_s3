import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/mapel_model.dart';
import 'package:si_kesa/models/nilai_guru_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/disiplin_service.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/nilai_service.dart';
import 'package:si_kesa/utils/berkas_helper.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Rekap Per Mapel (hanya baca + ekspor Excel):
/// - Wali Kelas: pilih mata pelajaran (termasuk mapel Guru Mapel) dan semester (Ganjil/Genap).
/// - Guru Mapel: pilih kelas (1-6 sesuai tingkat berlaku) dan semester (Ganjil/Genap),
///   bisa unduh Excel per kelas maupun semua kelas sekaligus.
class RekapPerMapelScreen extends StatefulWidget {
  const RekapPerMapelScreen({super.key});

  @override
  State<RekapPerMapelScreen> createState() => _RekapPerMapelScreenState();
}

class _RekapPerMapelScreenState extends State<RekapPerMapelScreen> {
  static const _lebarKiri = 176.0;
  static const _lebarNilai = 58.0;
  static const _lebarNo = 36.0;
  static const _garisSisi = BorderSide(color: AppColors.border, width: 1);
  static const _tinggiKepala = 44.0;
  static const _tinggiBaris = 52.0;

  GuruModel? _guru;
  List<MapelModel> _mapel = const [];
  List<SiswaKelasModel> _siswa = const [];
  List<NilaiGuruBaris> _nilai = const [];
  Map<String, int> _peta = const {};

  int? _idKelas;
  int? _idMapel;
  String _semester = 'ganjil';

  bool _memuat = true;
  String? _galat;
  bool _memuatNilai = false;
  String? _galatNilai;
  int _versi = 0;
  bool _mengunduh = false;

  String get _namaKelasTerpilih {
    if (_guru == null) return '';
    if (_guru!.isGuruMapel) {
      for (final k in _guru!.kelasAjar) {
        if (k.id == _idKelas) return k.nama;
      }
      return '';
    }
    return _guru!.kelas?.nama ?? '';
  }

  @override
  void initState() {
    super.initState();
    _muatAwal();
  }

  // ===================== Data =====================

  Future<void> _muatAwal({bool tarik = false}) async {
    if (!tarik) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }
    try {
      final h = await Future.wait<dynamic>([
        GuruService.me(),
        NilaiService.mapel(),
      ]);
      if (!mounted) return;
      final guru = h[0] as GuruModel;
      final mapel = h[1] as List<MapelModel>;

      int? idKelas = _idKelas;
      if (guru.isGuruMapel) {
        if (idKelas == null || !guru.kelasAjar.any((k) => k.id == idKelas)) {
          idKelas = guru.kelasAjar.isNotEmpty ? guru.kelasAjar.first.id : null;
        }
      } else {
        idKelas = guru.kelas?.id;
      }

      List<SiswaKelasModel> siswa = const [];
      if (guru.bisaMengajar && idKelas != null) {
        siswa = await DisiplinService.siswa(idKelas: guru.isGuruMapel ? idKelas : null);
      }
      if (!mounted) return;

      setState(() {
        _guru = guru;
        _mapel = mapel;
        _idKelas = idKelas;
        _siswa = siswa;
        if (!tarik) _semester = guru.semesterAktif;
        if (_idMapel == null || !mapel.any((m) => m.id == _idMapel)) {
          _idMapel = mapel.isEmpty ? null : mapel.first.id;
        }
        _memuat = false;
        _galat = null;
      });
      if (guru.bisaMengajar && idKelas != null && _idMapel != null) {
        await _muatNilai(tarik: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = pesanDariError(e);
        _memuat = false;
      });
    }
  }

  Future<void> _gantiKelas(int idKelasBaru) async {
    if (idKelasBaru == _idKelas) return;
    final versi = ++_versi;
    setState(() {
      _idKelas = idKelasBaru;
      _memuatNilai = true;
      _galatNilai = null;
    });
    try {
      final siswa = await DisiplinService.siswa(idKelas: idKelasBaru);
      if (!mounted || versi != _versi) return;
      setState(() => _siswa = siswa);
      await _muatNilai();
    } catch (e) {
      if (!mounted || versi != _versi) return;
      setState(() {
        _galatNilai = pesanDariError(e);
        _memuatNilai = false;
      });
    }
  }

  Future<void> _muatNilai({bool tarik = false}) async {
    final idMapel = _idMapel;
    final idKelas = _idKelas;
    if (idMapel == null || idKelas == null) return;
    final versi = ++_versi;
    if (!tarik) {
      setState(() {
        _memuatNilai = true;
        _galatNilai = null;
      });
    }
    try {
      final h = await NilaiService.daftar(
        idKelas: _guru?.isGuruMapel == true ? idKelas : null,
        idMapel: idMapel,
        semester: _semester,
      );
      if (!mounted || versi != _versi) return;
      final peta = <String, int>{};
      for (final b in h) {
        peta['${b.idSiswa}|${b.jenis}|${b.jenis == 'UH' ? (b.nomorUh ?? 0) : 0}'] = b.nilai;
      }
      setState(() {
        _nilai = h;
        _peta = peta;
        _memuatNilai = false;
        _galatNilai = null;
      });
    } catch (e) {
      if (!mounted || versi != _versi) return;
      setState(() {
        _galatNilai = pesanDariError(e);
        _memuatNilai = false;
      });
    }
  }

  int get _jumlahUh {
    var maks = 3;
    for (final b in _nilai) {
      final n = b.nomorUh ?? 0;
      if (b.jenis == 'UH' && n > maks && n <= 50) maks = n;
    }
    return maks;
  }

  String _teksSemester(String s) {
    final label = s == 'genap' ? 'Genap' : 'Ganjil';
    return '$label ${_guru?.tahunAjaran ?? ''}'.trim();
  }

  Future<void> _unduh({bool semuaKelas = false}) async {
    if (_mengunduh) return;
    final guru = _guru;
    final idMapel = _idMapel;
    if (guru == null || idMapel == null || guru.idTahunAjaran == 0) {
      _info('Data belum lengkap. Tarik layar ke bawah untuk memuat ulang.', jenis: JenisNotifikasi.peringatan);
      return;
    }
    setState(() => _mengunduh = true);
    try {
      final idKelasParam = guru.isGuruMapel ? (semuaKelas ? null : _idKelas) : null;
      final bytes = await NilaiService.unduhRekapMapel(
        idTahunAjaran: guru.idTahunAjaran,
        semester: _semester,
        idMapel: idMapel,
        idKelas: idKelasParam,
      );
      final namaMapel = _mapel.where((m) => m.id == idMapel).map((m) => m.nama).firstOrNull ?? 'Mapel';
      final suffixKelas = semuaKelas ? 'Semua-Kelas' : namaBerkasAman(_namaKelasTerpilih);
      final namaFile =
          'Rekap-${namaBerkasAman(namaMapel)}-$_semester-${namaBerkasAman(guru.tahunAjaran)}-$suffixKelas.xlsx';
      if (!mounted) return;
      await bagikanExcel(bytes, namaFile);
    } catch (e) {
      if (!mounted) return;
      _info(pesanDariError(e), jenis: JenisNotifikasi.gagal);
    } finally {
      if (mounted) setState(() => _mengunduh = false);
    }
  }

  void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {
    tampilkanNotifikasi(context, pesan, jenis: jenis);
  }

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(title: 'Rekap Per Mapel', builder: _isiLayar),
    );
  }

  Widget _isiLayar(double tinggiHeader) {
    return LayoutBuilder(
      builder: (context, box) {
        final tengah = (box.maxHeight - tinggiHeader - 16 - 24).clamp(200.0, double.infinity).toDouble();
        return RefreshIndicator(
          color: AppColors.primary,
          edgeOffset: tinggiHeader,
          onRefresh: () => _muatAwal(tarik: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
            children: _isi(tengah),
          ),
        );
      },
    );
  }

  List<Widget> _isi(double tengah) {
    if (_memuat) {
      return [SizedBox(height: tengah, child: const LoadingIndicator())];
    }
    if (_galat != null) {
      return [SizedBox(height: tengah, child: ErrorState(message: _galat!, onRetry: _muatAwal))];
    }
    if (_guru == null || !_guru!.bisaMengajar) {
      final pesan = _guru?.isGuruMapel == true
          ? 'Mata pelajaran yang Anda ampu belum dikonfigurasi oleh Admin.'
          : 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.';
      return [
        SizedBox(height: tengah, child: EmptyState(message: pesan, icon: Icons.info_outline)),
      ];
    }
    final guru = _guru!;
    if (guru.isGuruMapel && guru.kelasAjar.isEmpty) {
      return [
        SizedBox(
          height: tengah,
          child: const EmptyState(
            message: 'Belum ada kelas aktif yang sesuai tingkat mata pelajaran Anda.',
            icon: Icons.school_outlined,
          ),
        ),
      ];
    }
    return [
      if (guru.isGuruMapel) ...[
        _kartuPilihan(
          'Pilih Kelas (${guru.namaMapel ?? 'Mapel'})',
          _dropdown<int>(
            nilai: _idKelas,
            petunjuk: 'Pilih Kelas',
            pilihan: [
              for (final k in guru.kelasAjar) (k.id, 'Kelas ${k.nama} (${k.jumlahSiswa} siswa)'),
            ],
            saatUbah: (v) {
              if (v != null) _gantiKelas(v);
            },
          ),
        ),
        const SizedBox(height: 10),
      ],
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _kartuPilihan(
              'Pilih Mata Pelajaran',
              _dropdown<int>(
                nilai: _idMapel,
                petunjuk: 'Pilih',
                pilihan: [for (final m in _mapel) (m.id, m.nama)],
                saatUbah: guru.isGuruMapel
                    ? null
                    : (v) {
                        if (v == null || v == _idMapel) return;
                        setState(() => _idMapel = v);
                        _muatNilai();
                      },
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _kartuPilihan(
              'Pilih Semester',
              _dropdown<String>(
                nilai: _semester,
                pilihan: [('ganjil', _teksSemester('ganjil')), ('genap', _teksSemester('genap'))],
                saatUbah: (v) {
                  if (v == null || v == _semester) return;
                  setState(() => _semester = v);
                  _muatNilai();
                },
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _isiTabel(),
      const SizedBox(height: 22),
      _tombolUnduh(
        label: guru.isGuruMapel ? 'Unduh Excel Kelas $_namaKelasTerpilih' : 'Unduh Laporan',
        onTap: () => _unduh(semuaKelas: false),
      ),
      if (guru.isGuruMapel && guru.kelasAjar.length > 1) ...[
        const SizedBox(height: 10),
        _tombolUnduh(
          label: 'Unduh Excel Semua Kelas (${guru.namaMapel ?? 'Mapel'})',
          sekunder: true,
          onTap: () => _unduh(semuaKelas: true),
        ),
      ],
    ];
  }

  Widget _kartuPilihan(String label, Widget isi) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.headerGreen),
          ),
          const SizedBox(height: 6),
          isi,
        ],
      ),
    );
  }

  Widget _dropdown<T>({
    required T? nilai,
    required List<(T, String)> pilihan,
    required ValueChanged<T?>? saatUbah,
    String? petunjuk,
  }) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: saatUbah == null ? const Color(0xFFF3F3F3) : AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: pilihan.any((p) => p.$1 == nilai) ? nilai : null,
          isExpanded: true,
          hint: petunjuk == null
              ? null
              : Text(petunjuk, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          style: const TextStyle(fontSize: 12, color: AppColors.textDark, fontFamily: 'Poppins'),
          items: [
            for (final p in pilihan)
              DropdownMenuItem<T>(
                value: p.$1,
                child: Text(p.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: saatUbah,
        ),
      ),
    );
  }

  Widget _isiTabel() {
    if (_idMapel == null) {
      return const EmptyState(message: 'Belum ada mata pelajaran.');
    }
    if (_siswa.isEmpty) {
      return const EmptyState(message: 'Belum ada siswa aktif di kelas ini.');
    }
    if (_memuatNilai) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator());
    }
    if (_galatNilai != null) {
      return ErrorState(message: _galatNilai!, onRetry: _muatNilai);
    }
    return Column(
      children: [
        _tabel(),
        if (_nilai.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'Belum ada nilai pada semester ini.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
      ],
    );
  }

  Widget _tabel() {
    final kolom = <(String, String, int)>[
      for (var i = 1; i <= _jumlahUh; i++) ('UH-$i', 'UH', i),
      ('ASTS', 'ASTS', 0),
      ('ASAS', 'ASAS', 0),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: _lebarKiri,
            decoration: const BoxDecoration(border: Border(right: _garisSisi)),
            child: Column(
              children: [
                _kepalaKiri(),
                for (var i = 0; i < _siswa.length; i++) _barisKiri(_siswa[i], i, i == _siswa.length - 1),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                children: [
                  _kepalaKanan(kolom),
                  for (var i = 0; i < _siswa.length; i++)
                    _barisKanan(_siswa[i], kolom, i == _siswa.length - 1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _gayaKepala =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark);

  Widget _kepalaKiri() {
    return Container(
      height: _tinggiKepala,
      decoration: const BoxDecoration(
        color: AppColors.cardBeige,
        border: Border(bottom: _garisSisi),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: _lebarNo,
            padding: const EdgeInsets.only(left: 10),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(border: Border(right: _garisSisi)),
            child: const Text('No.', style: _gayaKepala),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Nama Siswa', style: _gayaKepala),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kepalaKanan(List<(String, String, int)> kolom) {
    return Container(
      height: _tinggiKepala,
      decoration: const BoxDecoration(
        color: AppColors.cardBeige,
        border: Border(bottom: _garisSisi),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var j = 0; j < kolom.length; j++)
            Container(
              width: _lebarNilai,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: j == kolom.length - 1 ? null : const Border(right: _garisSisi),
              ),
              child: Text(kolom[j].$1, textAlign: TextAlign.center, style: _gayaKepala),
            ),
        ],
      ),
    );
  }

  BoxDecoration _garis(bool terakhir) => BoxDecoration(
        border: terakhir ? null : const Border(bottom: _garisSisi),
      );

  Widget _barisKiri(SiswaKelasModel s, int i, bool terakhir) {
    return Container(
      height: _tinggiBaris,
      decoration: _garis(terakhir),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: _lebarNo,
            padding: const EdgeInsets.only(left: 10),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(border: Border(right: _garisSisi)),
            child: Text(
              '${s.nomorAbsen ?? i + 1}.',
              style: const TextStyle(fontSize: 12, color: AppColors.textDark),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 10, right: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  s.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisKanan(SiswaKelasModel s, List<(String, String, int)> kolom, bool terakhir) {
    return Container(
      height: _tinggiBaris,
      decoration: _garis(terakhir),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var j = 0; j < kolom.length; j++)
            Container(
              width: _lebarNilai,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: j == kolom.length - 1 ? null : const Border(right: _garisSisi),
              ),
              child: _sel(_peta['${s.idSiswa}|${kolom[j].$2}|${kolom[j].$3}']),
            ),
        ],
      ),
    );
  }

  Widget _sel(int? nilai) {
    if (nilai == null) {
      return const Text('-', style: TextStyle(fontSize: 13, color: AppColors.textMuted));
    }
    return Text(
      '$nilai',
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accentOrange),
    );
  }

  Widget _tombolUnduh({required String label, required VoidCallback onTap, bool sekunder = false}) {
    final bg = sekunder ? AppColors.white : AppColors.headerGreen;
    final fg = sekunder ? AppColors.headerGreen : Colors.white;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: _mengunduh ? null : onTap,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: sekunder
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.headerGreen, width: 1.5),
                )
              : null,
          child: _mengunduh
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.file_download_outlined, color: fg, size: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: fg),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
