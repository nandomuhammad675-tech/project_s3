import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/mapel_model.dart';
import 'package:si_kesa/models/nilai_guru_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/disiplin_service.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/nilai_service.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Input Nilai Guru:
/// - Guru Kelas: input/ubah mapel guru_kelas di kelasnya; mapel guru_mapel hanya lihat.
/// - Guru Mapel: pilih kelas 1-6 (sesuai tingkat_berlaku), input/ubah khusus mapel ampuannya.
/// - Poin 6: input/ubah/hapus dikunci hanya untuk semester yang sedang berjalan.
class InputNilaiGuruScreen extends StatefulWidget {
  const InputNilaiGuruScreen({super.key});

  @override
  State<InputNilaiGuruScreen> createState() => _InputNilaiGuruScreenState();
}

class _InputNilaiGuruScreenState extends State<InputNilaiGuruScreen> {
  static const _jenisList = [('UH', 'UH'), ('ASTS', 'ASTS'), ('ASAS', 'ASAS')];

  GuruModel? _guru;
  List<MapelModel> _mapel = const [];
  List<SiswaKelasModel> _siswa = const [];
  List<NilaiGuruBaris> _ada = const [];

  final Map<int, TextEditingController> _isi = {};
  final _nomor = TextEditingController();

  int? _idKelas;
  String _semester = 'ganjil';
  String _jenis = 'UH';
  int? _idMapel;

  bool _memuat = true;
  String? _galat;
  bool _memuatNilai = false;
  String? _galatNilai;
  bool _menyimpan = false;
  Map<int, String> _salah = {};
  String? _pesanNomor;
  int _versi = 0;

  MapelModel? get _mapelTerpilih {
    if (_idMapel == null) return null;
    for (final m in _mapel) {
      if (m.id == _idMapel) return m;
    }
    return null;
  }

  bool get _terkunciSemester => _guru != null && _semester != _guru!.semesterAktif;
  bool get _terkunciMapel => _mapelTerpilih != null && !_mapelTerpilih!.bisaInput;
  bool get _terkunci => _terkunciSemester || _terkunciMapel;

  @override
  void initState() {
    super.initState();
    _muatAwal();
  }

  @override
  void dispose() {
    _nomor.dispose();
    for (final c in _isi.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ===================== Data =====================

  Future<void> _muatAwal() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final h = await Future.wait<dynamic>([
        GuruService.me(),
        NilaiService.mapel(),
      ]);
      if (!mounted) return;
      final guru = h[0] as GuruModel;
      final mapel = h[1] as List<MapelModel>;

      int? idKelas;
      if (guru.isGuruMapel) {
        idKelas = guru.kelasAjar.isNotEmpty ? guru.kelasAjar.first.id : null;
      } else {
        idKelas = guru.kelas?.id;
      }

      List<SiswaKelasModel> siswa = const [];
      if (guru.bisaMengajar && idKelas != null) {
        siswa = await DisiplinService.siswa(idKelas: guru.isGuruMapel ? idKelas : null);
      }
      if (!mounted) return;

      // Untuk Wali Kelas, pilih mapel pertama yang bisa diinput dulu bila ada.
      MapelModel? defaultMapel;
      for (final m in mapel) {
        if (m.bisaInput) {
          defaultMapel = m;
          break;
        }
      }
      defaultMapel ??= mapel.isNotEmpty ? mapel.first : null;

      setState(() {
        _guru = guru;
        _mapel = mapel;
        _idKelas = idKelas;
        _siswa = siswa;
        _semester = guru.semesterAktif;
        _idMapel = defaultMapel?.id;
        for (final s in siswa) {
          _isi.putIfAbsent(s.idSiswa, () => TextEditingController());
        }
        _memuat = false;
      });
      if (guru.bisaMengajar && idKelas != null && _idMapel != null) {
        _muatNilai();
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
      _salah = {};
    });
    try {
      final siswa = await DisiplinService.siswa(idKelas: idKelasBaru);
      if (!mounted || versi != _versi) return;
      setState(() {
        _siswa = siswa;
        for (final s in siswa) {
          _isi.putIfAbsent(s.idSiswa, () => TextEditingController());
        }
      });
      await _muatNilai();
    } catch (e) {
      if (!mounted || versi != _versi) return;
      setState(() {
        _galatNilai = pesanDariError(e);
        _memuatNilai = false;
      });
    }
  }

  Future<void> _muatNilai({bool senyap = false}) async {
    final idMapel = _idMapel;
    final idKelas = _idKelas;
    if (idMapel == null || idKelas == null) return;
    final versi = ++_versi;
    if (!senyap) {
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
      setState(() {
        _ada = h;
        _memuatNilai = false;
        if (!senyap) {
          _nomor.text = '${_nomorBerikut()}';
          _isiUlang();
        }
      });
    } catch (e) {
      if (!mounted || versi != _versi) return;
      if (senyap) return;
      setState(() {
        _galatNilai = pesanDariError(e);
        _memuatNilai = false;
      });
    }
  }

  int _nomorBerikut() {
    var maks = 0;
    for (final b in _ada) {
      if (b.jenis == 'UH' && (b.nomorUh ?? 0) > maks) maks = b.nomorUh!;
    }
    return maks + 1;
  }

  NilaiGuruBaris? _cari(int idSiswa) {
    final n = int.tryParse(_nomor.text.trim());
    for (final b in _ada) {
      if (b.idSiswa != idSiswa || b.jenis != _jenis) continue;
      if (_jenis == 'UH' && b.nomorUh != n) continue;
      return b;
    }
    return null;
  }

  void _isiUlang() {
    for (final s in _siswa) {
      _isi[s.idSiswa]?.text = _cari(s.idSiswa)?.nilai.toString() ?? '';
    }
    _salah = {};
    _pesanNomor = null;
  }

  // ===================== Aksi =====================

  void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {
    tampilkanNotifikasi(context, pesan, jenis: jenis);
  }

  Future<void> _simpan() async {
    if (_menyimpan || _terkunci) return;
    final idMapel = _idMapel;
    if (idMapel == null) {
      _info('Pilih mata pelajaran terlebih dahulu.', jenis: JenisNotifikasi.peringatan);
      return;
    }

    int? nomor;
    if (_jenis == 'UH') {
      nomor = int.tryParse(_nomor.text.trim());
      if (nomor == null || nomor < 1) {
        setState(() => _pesanNomor = 'Nomor UH wajib diisi');
        return;
      }
    }

    final salah = <int, String>{};
    final tugas = <(SiswaKelasModel, int, NilaiGuruBaris?)>[];
    for (final s in _siswa) {
      final teks = _isi[s.idSiswa]!.text.trim();
      if (teks.isEmpty) continue;
      final n = int.tryParse(teks);
      if (n == null || n < 0 || n > 100) {
        salah[s.idSiswa] = 'Nilai harus antara 0 dan 100';
        continue;
      }
      final lama = _cari(s.idSiswa);
      if (lama != null && lama.nilai == n) continue;
      tugas.add((s, n, lama));
    }

    setState(() {
      _pesanNomor = null;
      _salah = salah;
    });
    if (salah.isNotEmpty) {
      _info('Periksa nilai yang bertanda merah.', jenis: JenisNotifikasi.peringatan);
      return;
    }
    if (tugas.isEmpty) {
      _info('Belum ada nilai yang diisi atau diubah.', jenis: JenisNotifikasi.info);
      return;
    }

    setState(() => _menyimpan = true);
    var gagal = 0;
    String? pesanGagal;
    for (final t in tugas) {
      try {
        if (t.$3 == null) {
          await NilaiService.tambah(
            idSiswa: t.$1.idSiswa,
            idMapel: idMapel,
            semester: _semester,
            jenis: _jenis,
            nomorUh: nomor,
            nilai: t.$2,
          );
        } else {
          await NilaiService.ubah(t.$3!.idNilai, t.$2);
        }
      } catch (e) {
        gagal++;
        pesanGagal ??= pesanDariError(e);
        salah[t.$1.idSiswa] = 'Belum tersimpan';
        if (e is ApiException && e.statusCode == null) break;
      }
    }
    if (!mounted) return;
    setState(() {
      _menyimpan = false;
      _salah = salah;
    });
    await _muatNilai(senyap: true);
    if (!mounted) return;
    setState(() {});
    _info(
      gagal == 0 ? 'Nilai tersimpan' : 'Belum tersimpan ($gagal siswa). $pesanGagal',
      jenis: gagal == 0 ? JenisNotifikasi.berhasil : JenisNotifikasi.gagal,
    );
  }

  Future<void> _hapus(SiswaKelasModel s, NilaiGuruBaris b) async {
    if (_terkunci) return;
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus nilai UH?'),
        content: Text('Nilai UH-${b.nomorUh} milik ${s.nama} akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ya != true) return;
    try {
      await NilaiService.hapus(b.idNilai);
      if (!mounted) return;
      _isi[s.idSiswa]?.clear();
      await _muatNilai(senyap: true);
      if (!mounted) return;
      setState(() {});
      _info('Nilai UH dihapus', jenis: JenisNotifikasi.berhasil);
    } catch (e) {
      if (!mounted) return;
      _info(pesanDariError(e), jenis: JenisNotifikasi.gagal);
    }
  }

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(title: 'Input Nilai', builder: _isiLayar),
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
          isi = SizedBox(height: tengah, child: ErrorState(message: _galat!, onRetry: _muatAwal));
        } else if (_guru == null || !_guru!.bisaMengajar) {
          final pesan = _guru?.isGuruMapel == true
              ? 'Mata pelajaran yang Anda ampu belum dikonfigurasi oleh Admin.'
              : 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.';
          isi = SizedBox(
            height: tengah,
            child: EmptyState(message: pesan, icon: Icons.info_outline),
          );
        } else if (_guru!.isGuruMapel && _guru!.kelasAjar.isEmpty) {
          isi = SizedBox(
            height: tengah,
            child: const EmptyState(
              message: 'Belum ada kelas aktif yang sesuai dengan tingkat mata pelajaran Anda.',
              icon: Icons.school_outlined,
            ),
          );
        } else {
          isi = _form();
        }

        return ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(12, tinggiHeader + 16, 12, 24),
          children: [isi],
        );
      },
    );
  }

  Widget _form() {
    final guru = _guru!;
    final ta = guru.tahunAjaran;
    final aktifSem = guru.semesterAktif;
    String labelSem(String s) {
      final nama = s == 'genap' ? 'Genap' : 'Ganjil';
      final tag = s == aktifSem ? ' (Berjalan)' : '';
      return '$nama $ta$tag'.trim();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (guru.isGuruMapel) ...[
          _kartu(
            'Pilih Kelas (${guru.namaMapel ?? 'Mapel'})',
            _dropdown<int>(
              nilai: _idKelas,
              petunjuk: 'Pilih Kelas',
              pilihan: [
                for (final k in guru.kelasAjar)
                  (k.id, 'Kelas ${k.nama} (${k.jumlahSiswa} siswa)'),
              ],
              saatUbah: _menyimpan
                  ? null
                  : (v) {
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
              child: _kartu(
                'Pilih Semester',
                _dropdown<String>(
                  nilai: _semester,
                  pilihan: [('ganjil', labelSem('ganjil')), ('genap', labelSem('genap'))],
                  saatUbah: _menyimpan
                      ? null
                      : (v) {
                          if (v == null || v == _semester) return;
                          setState(() => _semester = v);
                          _muatNilai();
                        },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kartu(
                'Pilih Kategori Penilaian',
                _dropdown<String>(
                  nilai: _jenis,
                  pilihan: _jenisList,
                  saatUbah: _menyimpan
                      ? null
                      : (v) {
                          if (v == null || v == _jenis) return;
                          setState(() {
                            _jenis = v;
                            if (v == 'UH' && _nomor.text.trim().isEmpty) {
                              _nomor.text = '${_nomorBerikut()}';
                            }
                            _isiUlang();
                          });
                        },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _kartu(
                'Pilih Mata Pelajaran',
                _dropdown<int>(
                  nilai: _idMapel,
                  petunjuk: 'Pilih',
                  pilihan: [
                    for (final m in _mapel)
                      (m.id, m.bisaInput ? m.nama : '${m.nama} (Guru Mapel · Lihat)'),
                  ],
                  saatUbah: (_menyimpan || guru.isGuruMapel)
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
              child: _jenis == 'UH' ? _kartu('Nomor UH', _kolomNomor()) : const SizedBox.shrink(),
            ),
          ],
        ),
        if (_terkunciSemester) ...[
          const SizedBox(height: 12),
          _bannerKunci(
            'Semester tidak berjalan: saat ini Semester ${aktifSem == 'genap' ? 'Genap' : 'Ganjil'} sedang berjalan. Input/ubah nilai pada semester lain dikunci (hanya lihat).',
          ),
        ] else if (_terkunciMapel) ...[
          const SizedBox(height: 12),
          _bannerKunci(
            'Mata pelajaran ini diampu oleh Guru Mapel${_mapelTerpilih!.guruMapel.isNotEmpty ? ' (${_mapelTerpilih!.guruMapel.join(', ')})' : ''}. Wali kelas hanya dapat melihat dan mengekspor nilainya.',
          ),
        ],
        const SizedBox(height: 14),
        _daftarSiswa(),
        const SizedBox(height: 22),
        _tombol(),
      ],
    );
  }

  Widget _bannerKunci(String pesan) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accentOrange),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_outline, size: 18, color: AppColors.accentOrange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pesan,
              style: const TextStyle(fontSize: 12, color: AppColors.textDark, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartu(String label, Widget isi) {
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
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark),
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

  Widget _kolomNomor() {
    return SizedBox(
      height: _pesanNomor == null ? 40 : 62,
      child: TextField(
        controller: _nomor,
        enabled: !_menyimpan,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 3,
        style: const TextStyle(fontSize: 12, color: AppColors.textDark),
        onChanged: (_) => setState(_isiUlang),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          hintText: 'Contoh: 1',
          errorText: _pesanNomor,
          errorStyle: const TextStyle(fontSize: 10),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }

  Widget _daftarSiswa() {
    if (_idMapel == null) {
      return const EmptyState(message: 'Belum ada mata pelajaran.');
    }
    if (_memuatNilai) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: LoadingIndicator());
    }
    if (_galatNilai != null) {
      return ErrorState(message: _galatNilai!, onRetry: _muatNilai);
    }
    if (_siswa.isEmpty) {
      return const EmptyState(message: 'Belum ada siswa aktif di kelas ini.');
    }
    final tampilHapus = _jenis == 'UH' && !_terkunci;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        border: const TableBorder.symmetric(
          inside: BorderSide(color: AppColors.border, width: 1),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: {
          0: const FixedColumnWidth(48),
          1: const FlexColumnWidth(),
          2: FixedColumnWidth(tampilHapus ? 124 : 88),
        },
        children: [
          TableRow(
            decoration: const BoxDecoration(color: AppColors.cardBeige),
            children: [
              _selKepala('No.', tengah: true),
              _selKepala('Nama Siswa'),
              _selKepala('Nilai', tengah: true),
            ],
          ),
          for (var i = 0; i < _siswa.length; i++) _baris(_siswa[i], i, tampilHapus),
        ],
      ),
    );
  }

  static const _gayaKepala =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark);

  Widget _selKepala(String teks, {bool tengah = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tengah ? 4 : 10, vertical: 12),
      child: Align(
        alignment: tengah ? Alignment.center : Alignment.centerLeft,
        child: Text(teks, maxLines: 1, softWrap: false, style: _gayaKepala),
      ),
    );
  }

  TableRow _baris(SiswaKelasModel s, int i, bool tampilHapus) {
    final salah = _salah[s.idSiswa];
    final ada = _cari(s.idSiswa);
    final bisaHapus = tampilHapus && ada != null;
    final bisaKetik = !_menyimpan && !_terkunci;
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Center(
            child: Text(
              '${s.nomorAbsen ?? i + 1}.',
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                if (salah != null)
                  Text(salah, style: const TextStyle(fontSize: 11, color: AppColors.accentRed)),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _isi[s.idSiswa],
                  enabled: bisaKetik,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 3,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: bisaKetik ? AppColors.textDark : AppColors.textMuted,
                  ),
                  onChanged: (_) {
                    if (_salah.containsKey(s.idSiswa)) setState(() => _salah.remove(s.idSiswa));
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    counterText: '',
                    filled: !bisaKetik,
                    fillColor: const Color(0xFFF3F3F3),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: salah != null ? AppColors.accentRed : AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: salah != null ? AppColors.accentRed : AppColors.border),
                    ),
                  ),
                ),
              ),
              if (tampilHapus)
                SizedBox(
                  width: 36,
                  height: 40,
                  child: bisaHapus
                      ? IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Hapus nilai UH',
                          icon: const Icon(Icons.delete_outline, color: AppColors.accentRed, size: 22),
                          onPressed: _menyimpan ? null : () => _hapus(s, ada),
                        )
                      : null,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tombol() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 110,
          height: 44,
          child: OutlinedButton(
            onPressed: _menyimpan ? null : () => Navigator.of(context).maybePop(),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.textDark,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Batal', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ),
        ),
        if (!_terkunci) ...[
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
            height: 44,
            child: ElevatedButton(
              onPressed: (_menyimpan || _memuatNilai || _idMapel == null) ? null : _simpan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: _menyimpan
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Simpan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ],
    );
  }
}
