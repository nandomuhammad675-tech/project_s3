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
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/nilai_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/widgets/app_dialog.dart';
import 'package:si_kesa/widgets/app_dropdown.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

enum _ModeNilai { input, edit }

/// Input & Edit Nilai Guru terpisah dalam 2 tab jelas:
/// - Tab Input Nilai: khusus mengisi nilai siswa yang belum memiliki nilai.
/// - Tab Edit Nilai: khusus mengubah atau menghapus nilai siswa yang sudah tercatat.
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

  _ModeNilai _mode = _ModeNilai.input;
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
      if (idKelas == null) {
        if (guru.isGuruMapel) {
          idKelas = guru.kelasAjar.isNotEmpty ? guru.kelasAjar.first.id : null;
        } else {
          idKelas = guru.kelas?.id;
        }
      }

      List<SiswaKelasModel> siswa = const [];
      if (guru.bisaMengajar && idKelas != null) {
        siswa = await DisiplinService.siswa(idKelas: guru.isGuruMapel ? idKelas : null);
      }
      if (!mounted) return;

      MapelModel? defaultMapel;
      if (_idMapel != null && mapel.any((m) => m.id == _idMapel)) {
        defaultMapel = mapel.firstWhere((m) => m.id == _idMapel);
      } else {
        for (final m in mapel) {
          if (m.bisaInput) {
            defaultMapel = m;
            break;
          }
        }
        defaultMapel ??= mapel.isNotEmpty ? mapel.first : null;
      }

      setState(() {
        _guru = guru;
        _mapel = mapel;
        _idKelas = idKelas;
        _siswa = siswa;
        if (!tarik) _semester = guru.semesterAktif;
        _idMapel = defaultMapel?.id;
        for (final s in siswa) {
          _isi.putIfAbsent(s.idSiswa, () => TextEditingController());
        }
        _memuat = false;
      });
      if (guru.bisaMengajar && idKelas != null && _idMapel != null) {
        await _muatNilai();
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
          if (_mode == _ModeNilai.edit) {
            final daftarUh = _nomorUhTersedia;
            _nomor.text = daftarUh.isNotEmpty ? '${daftarUh.last}' : '1';
          } else {
            _nomor.text = '${_nomorBerikut()}';
          }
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

  List<int> get _nomorUhTersedia {
    final set = <int>{};
    for (final b in _ada) {
      if (b.jenis == 'UH' && b.nomorUh != null) set.add(b.nomorUh!);
    }
    return set.toList()..sort();
  }

  int _nomorBerikut() {
    final list = _nomorUhTersedia;
    return list.isEmpty ? 1 : list.last + 1;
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

  List<SiswaKelasModel> get _siswaBelumBernilai =>
      _siswa.where((s) => _cari(s.idSiswa) == null).toList();

  List<SiswaKelasModel> get _siswaSudahBernilai =>
      _siswa.where((s) => _cari(s.idSiswa) != null).toList();

  void _isiUlang() {
    for (final s in _siswa) {
      _isi[s.idSiswa]?.text = _cari(s.idSiswa)?.nilai.toString() ?? '';
    }
    _salah = {};
    _pesanNomor = null;
  }

  void _gantiMode(_ModeNilai modeBaru) {
    if (_mode == modeBaru) return;
    setState(() {
      _mode = modeBaru;
      if (_jenis == 'UH') {
        if (modeBaru == _ModeNilai.edit) {
          final tersedia = _nomorUhTersedia;
          final sekarang = int.tryParse(_nomor.text.trim());
          if (tersedia.isNotEmpty && !tersedia.contains(sekarang)) {
            _nomor.text = '${tersedia.last}';
          }
        } else {
          // Saat kembali ke tab Input Nilai, arahkan ke nomor UH yang masih kosong jika semua sudah terisi
          if (_siswaBelumBernilai.isEmpty) {
            _nomor.text = '${_nomorBerikut()}';
          }
        }
      }
      _isiUlang();
    });
  }

  // ===================== Aksi =====================

  void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info, String? judul}) {
    tampilkanNotifikasi(context, pesan, jenis: jenis, judul: judul);
  }

  Future<void> _simpan() async {
    if (_menyimpan || _terkunci) return;
    final idMapel = _idMapel;
    if (idMapel == null) {
      _info(
        tr('Pilih mata pelajaran terlebih dahulu.', 'Please select a subject first.'),
        jenis: JenisNotifikasi.peringatan,
      );
      return;
    }

    int? nomor;
    if (_jenis == 'UH') {
      nomor = int.tryParse(_nomor.text.trim());
      if (nomor == null || nomor < 1) {
        setState(() => _pesanNomor = tr('Nomor UH wajib diisi', 'UH number required'));
        _info(tr('Nomor UH wajib diisi.', 'UH number is required.'), jenis: JenisNotifikasi.peringatan);
        return;
      }
    }

    final targetSiswa = _mode == _ModeNilai.input ? _siswaBelumBernilai : _siswaSudahBernilai;
    final salah = <int, String>{};
    final tugas = <(SiswaKelasModel, int, NilaiGuruBaris?)>[];

    for (final s in targetSiswa) {
      final teks = _isi[s.idSiswa]!.text.trim();
      if (teks.isEmpty) continue;
      final n = int.tryParse(teks);
      if (n == null || n < 0 || n > 100) {
        salah[s.idSiswa] = tr('Nilai harus 0–100', 'Score must be 0–100');
        continue;
      }
      final lama = _cari(s.idSiswa);
      if (_mode == _ModeNilai.input && lama != null) continue;
      if (_mode == _ModeNilai.edit && (lama == null || lama.nilai == n)) continue;
      tugas.add((s, n, lama));
    }

    setState(() {
      _pesanNomor = null;
      _salah = salah;
    });
    if (salah.isNotEmpty) {
      _info(
        tr('Periksa nilai yang bertanda merah.', 'Please check fields marked in red.'),
        jenis: JenisNotifikasi.peringatan,
      );
      return;
    }
    if (tugas.isEmpty) {
      _info(
        _mode == _ModeNilai.input
            ? tr('Belum ada nilai baru yang diisi.', 'No new grades entered yet.')
            : tr('Belum ada nilai yang diubah.', 'No grade changes made yet.'),
        jenis: JenisNotifikasi.info,
      );
      return;
    }

    final labelJenis = _jenis == 'UH' ? 'UH-$nomor' : _jenis;
    final namaMapel = _mapelTerpilih?.nama ?? '-';
    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: _mode == _ModeNilai.input
          ? tr('Simpan Nilai Baru?', 'Save New Grades?')
          : tr('Perbarui Perubahan Nilai?', 'Update Grade Changes?'),
      pesan: _mode == _ModeNilai.input
          ? tr(
              'Anda akan menyimpan nilai $labelJenis ($namaMapel) untuk ${tugas.length} siswa.',
              'You are about to save $labelJenis ($namaMapel) grades for ${tugas.length} students.',
            )
          : tr(
              'Anda akan memperbarui nilai $labelJenis ($namaMapel) untuk ${tugas.length} siswa.',
              'You are about to update $labelJenis ($namaMapel) grades for ${tugas.length} students.',
            ),
      labelKonfirmasi: _mode == _ModeNilai.input
          ? AppStrings.t('Simpan')
          : AppStrings.t('Perbarui'),
      tipe: TipeDialog.konfirmasi,
      ikon: _mode == _ModeNilai.input ? Icons.save_rounded : Icons.edit_note_rounded,
    );
    if (yakin != true || !mounted) return;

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
        salah[t.$1.idSiswa] = tr('Belum tersimpan', 'Not saved');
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
    setState(() {
      if (gagal == 0) _isiUlang();
    });

    if (gagal == 0) {
      final msg = _mode == _ModeNilai.input
          ? tr(
              '${tugas.length} nilai $labelJenis ($namaMapel) berhasil disimpan.',
              '${tugas.length} $labelJenis ($namaMapel) grades saved.',
            )
          : tr(
              '${tugas.length} perubahan nilai $labelJenis ($namaMapel) berhasil diperbarui.',
              '${tugas.length} $labelJenis ($namaMapel) grade edits updated.',
            );
      _info(msg, jenis: JenisNotifikasi.berhasil);
      NotifikasiAppService.instance.kirim(
        judul: _mode == _ModeNilai.input
            ? tr('Nilai Tersimpan', 'Grades Saved')
            : tr('Nilai Diperbarui', 'Grades Updated'),
        pesan: msg,
        kategori: 'nilai',
      );
    } else {
      _info(
        '${tr('Sebagian belum tersimpan', 'Partially failed')} ($gagal ${tr('siswa', 'students')}). $pesanGagal',
        jenis: JenisNotifikasi.gagal,
      );
    }
  }

  Future<void> _hapus(SiswaKelasModel s, NilaiGuruBaris b) async {
    if (_terkunci) return;
    final ya = await tampilkanDialogKonfirmasi(
      context,
      judul: tr('Hapus Nilai UH?', 'Delete UH Grade?'),
      pesan: tr(
        'Nilai UH-${b.nomorUh} (${b.nilai}) milik ${s.nama} akan dihapus permanen.',
        'UH-${b.nomorUh} score (${b.nilai}) for ${s.nama} will be permanently deleted.',
      ),
      labelKonfirmasi: AppStrings.t('Hapus'),
      tipe: TipeDialog.bahaya,
    );
    if (ya != true) return;
    try {
      await NilaiService.hapus(b.idNilai);
      if (!mounted) return;
      _isi[s.idSiswa]?.clear();
      await _muatNilai(senyap: true);
      if (!mounted) return;
      setState(() => _isiUlang());
      _info(tr('Nilai UH berhasil dihapus.', 'UH grade deleted.'), jenis: JenisNotifikasi.berhasil);
    } catch (e) {
      if (!mounted) return;
      _info(pesanDariError(e), jenis: JenisNotifikasi.gagal);
    }
  }

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(
        title: _mode == _ModeNilai.input
            ? AppStrings.t('Input Nilai')
            : AppStrings.t('Edit Nilai'),
        builder: _isiLayar,
      ),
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
              ? tr(
                  'Mata pelajaran yang Anda ampu belum dikonfigurasi oleh Admin.',
                  'Your assigned subjects have not been configured by the Admin.',
                )
              : tr(
                  'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
                  'You have not been assigned as a homeroom teacher for the active year.',
                );
          isi = SizedBox(
            height: tengah,
            child: EmptyState(message: pesan, icon: Icons.info_outline),
          );
        } else if (_guru!.isGuruMapel && _guru!.kelasAjar.isEmpty) {
          isi = SizedBox(
            height: tengah,
            child: EmptyState(
              message: tr(
                'Belum ada kelas aktif yang sesuai dengan tingkat mata pelajaran Anda.',
                'No active classes match your subject grade levels.',
              ),
              icon: Icons.school_outlined,
            ),
          );
        } else {
          isi = _form();
        }

        return RefreshIndicator(
          color: AppColors.primary,
          edgeOffset: tinggiHeader,
          onRefresh: () => _muatAwal(tarik: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(12, tinggiHeader + 16, 12, 28),
            children: [isi],
          ),
        );
      },
    );
  }

  Widget _form() {
    final guru = _guru!;
    final ta = guru.tahunAjaran;
    final aktifSem = guru.semesterAktif;
    String labelSem(String s) {
      final nama = s == 'genap' ? tr('Genap', 'Even') : tr('Ganjil', 'Odd');
      final tag = s == aktifSem ? ' (${tr('Berjalan', 'Active')})' : '';
      return '$nama $ta$tag'.trim();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Pemisah jelas 2 tab: Input Nilai vs Edit Nilai (Poin #14)
        _switcherMode(),
        const SizedBox(height: 12),

        if (guru.isGuruMapel) ...[
          _kartu(
            '${tr('Pilih Kelas', 'Select Class')} (${guru.namaMapel ?? 'Mapel'})',
            AppDropdown<int>(
              value: _idKelas,
              hint: tr('Pilih Kelas', 'Select Class'),
              judulSheet: tr('Pilih Kelas', 'Select Class'),
              compact: true,
              enabled: !_menyimpan,
              items: [
                for (final k in guru.kelasAjar)
                  AppDropdownItem<int>(
                    value: k.id,
                    label: '${tr('Kelas', 'Class')} ${k.nama}',
                    subtitle: '${k.jumlahSiswa} ${tr('siswa', 'students')}',
                  ),
              ],
              onChanged: (v) {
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
                tr('Pilih Semester', 'Semester'),
                AppDropdown<String>(
                  value: _semester,
                  hint: tr('Semester', 'Semester'),
                  judulSheet: tr('Pilih Semester', 'Select Semester'),
                  compact: true,
                  enabled: !_menyimpan,
                  items: [
                    AppDropdownItem(value: 'ganjil', label: labelSem('ganjil')),
                    AppDropdownItem(value: 'genap', label: labelSem('genap')),
                  ],
                  onChanged: (v) {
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
                tr('Kategori Penilaian', 'Assessment Type'),
                AppDropdown<String>(
                  value: _jenis,
                  hint: tr('Kategori', 'Category'),
                  judulSheet: tr('Pilih Kategori Penilaian', 'Select Assessment Type'),
                  compact: true,
                  enabled: !_menyimpan,
                  items: [
                    for (final p in _jenisList)
                      AppDropdownItem(value: p.$1, label: p.$2),
                  ],
                  onChanged: (v) {
                    if (v == null || v == _jenis) return;
                    setState(() {
                      _jenis = v;
                      if (v == 'UH') {
                        if (_mode == _ModeNilai.edit && _nomorUhTersedia.isNotEmpty) {
                          _nomor.text = '${_nomorUhTersedia.last}';
                        } else if (_nomor.text.trim().isEmpty) {
                          _nomor.text = '${_nomorBerikut()}';
                        }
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
                tr('Mata Pelajaran', 'Subject'),
                AppDropdown<int>(
                  value: _mapel.any((m) => m.id == _idMapel) ? _idMapel : null,
                  hint: tr('Pilih Mapel', 'Select Subject'),
                  judulSheet: tr('Pilih Mata Pelajaran', 'Select Subject'),
                  compact: true,
                  enabled: !(_menyimpan || guru.isGuruMapel),
                  items: [
                    for (final m in _mapel)
                      AppDropdownItem<int>(
                        value: m.id,
                        label: m.nama,
                        subtitle: m.bisaInput
                            ? null
                            : tr('Guru Mapel · Hanya Lihat', 'Subject Teacher · View Only'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v == null || v == _idMapel) return;
                    setState(() => _idMapel = v);
                    _muatNilai();
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _jenis == 'UH' ? _kartu(tr('Nomor UH', 'UH Number'), _kolomNomor()) : const SizedBox.shrink(),
            ),
          ],
        ),

        // Chip cepat nomor UH yang sudah ada ketika di tab Edit Nilai
        if (_jenis == 'UH' && _mode == _ModeNilai.edit && _nomorUhTersedia.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final n in _nomorUhTersedia)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        'UH $n',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _nomor.text.trim() == '$n' ? Colors.white : AppColors.textDark,
                        ),
                      ),
                      selected: _nomor.text.trim() == '$n',
                      selectedColor: AppColors.headerGreen,
                      backgroundColor: AppColors.toggleBg,
                      side: const BorderSide(color: AppColors.border),
                      onSelected: (_) {
                        setState(() {
                          _nomor.text = '$n';
                          _isiUlang();
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],

        if (_terkunciSemester) ...[
          const SizedBox(height: 12),
          _bannerKunci(
            tr(
              'Semester tidak berjalan: saat ini Semester ${aktifSem == 'genap' ? 'Genap' : 'Ganjil'} sedang berjalan. Input/ubah nilai pada semester lain dikunci (hanya lihat).',
              'Inactive semester: editing is locked (view only).',
            ),
          ),
        ] else if (_terkunciMapel) ...[
          const SizedBox(height: 12),
          _bannerKunci(
            tr(
              'Mata pelajaran ini diampu oleh Guru Mapel${_mapelTerpilih!.guruMapel.isNotEmpty ? ' (${_mapelTerpilih!.guruMapel.join(', ')})' : ''}. Wali kelas hanya dapat melihat dan mengekspor nilainya.',
              'This subject is taught by a Subject Teacher (view only).',
            ),
          ),
        ],
        const SizedBox(height: 14),
        _daftarSiswa(),
        const SizedBox(height: 22),
        _tombol(),
      ],
    );
  }

  Widget _switcherMode() {
    final jmlInput = _siswaBelumBernilai.length;
    final jmlEdit = _siswaSudahBernilai.length;

    Widget tab(_ModeNilai mode, String judul, int jumlah, IconData ikon) {
      final aktif = _mode == mode;
      return Expanded(
        child: GestureDetector(
          onTap: () => _gantiMode(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            decoration: BoxDecoration(
              color: aktif ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(ikon, size: 17, color: aktif ? Colors.white : AppColors.textTab),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '$judul ($jumlah)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                      color: aktif ? Colors.white : AppColors.textTab,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.toggleBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          tab(_ModeNilai.input, AppStrings.t('Input Nilai'), jmlInput, Icons.add_circle_outline_rounded),
          const SizedBox(width: 4),
          tab(_ModeNilai.edit, AppStrings.t('Edit Nilai'), jmlEdit, Icons.edit_rounded),
        ],
      ),
    );
  }

  Widget _bannerKunci(String pesan) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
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
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: AppColors.textDark,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartu(String label, Widget isi) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          isi,
        ],
      ),
    );
  }

  Widget _kolomNomor() {
    return SizedBox(
      height: _pesanNomor == null ? 44 : 64,
      child: TextField(
        controller: _nomor,
        enabled: !_menyimpan,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 3,
        style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textDark),
        onChanged: (_) => setState(_isiUlang),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          hintText: tr('Contoh: 1', 'e.g. 1'),
          hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppColors.textHint),
          errorText: _pesanNomor,
          errorStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 10),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
    );
  }

  Widget _daftarSiswa() {
    if (_idMapel == null) {
      return EmptyState(message: tr('Belum ada mata pelajaran.', 'No subjects available.'));
    }
    if (_memuatNilai) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: LoadingIndicator());
    }
    if (_galatNilai != null) {
      return ErrorState(message: _galatNilai!, onRetry: _muatNilai);
    }
    if (_siswa.isEmpty) {
      return EmptyState(message: tr('Belum ada siswa aktif di kelas ini.', 'No active students in this class.'));
    }

    final daftar = _mode == _ModeNilai.input ? _siswaBelumBernilai : _siswaSudahBernilai;
    if (daftar.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.toggleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(
              _mode == _ModeNilai.input ? Icons.check_circle_outline_rounded : Icons.edit_off_outlined,
              size: 42,
              color: _mode == _ModeNilai.input ? AppColors.success : AppColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              _mode == _ModeNilai.input
                  ? tr(
                      'Semua siswa sudah memiliki nilai untuk pilihan ini.',
                      'All students already have grades for this selection.',
                    )
                  : tr(
                      'Belum ada nilai tersimpan untuk diedit pada pilihan ini.',
                      'No saved grades yet to edit for this selection.',
                    ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _gantiMode(
                _mode == _ModeNilai.input ? _ModeNilai.edit : _ModeNilai.input,
              ),
              icon: Icon(
                _mode == _ModeNilai.input ? Icons.edit_rounded : Icons.add_circle_outline_rounded,
                size: 18,
              ),
              label: Text(
                _mode == _ModeNilai.input
                    ? tr('Buka Tab Edit Nilai', 'Go to Edit Grades')
                    : tr('Buka Tab Input Nilai', 'Go to Input Grades'),
                style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.headerGreen,
                side: const BorderSide(color: AppColors.headerGreen),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      );
    }

    final tampilHapus = _mode == _ModeNilai.edit && _jenis == 'UH' && !_terkunci;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        border: const TableBorder.symmetric(
          inside: BorderSide(color: AppColors.border, width: 1),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: {
          0: const FixedColumnWidth(46),
          1: const FlexColumnWidth(),
          2: FixedColumnWidth(tampilHapus ? 126 : 92),
        },
        children: [
          TableRow(
            decoration: const BoxDecoration(color: AppColors.cardBeige),
            children: [
              _selKepala('No.', tengah: true),
              _selKepala(tr('Nama Siswa', 'Student Name')),
              _selKepala(
                _mode == _ModeNilai.input ? tr('Nilai', 'Score') : tr('Ubah', 'Edit'),
                tengah: true,
              ),
            ],
          ),
          for (var i = 0; i < daftar.length; i++) _baris(daftar[i], i, tampilHapus),
        ],
      ),
    );
  }

  static const _gayaKepala = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
  );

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
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textDark),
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
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                if (_mode == _ModeNilai.edit && ada != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${tr('Tersimpan', 'Saved')}: ${ada.nilai}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.headerGreen,
                      ),
                    ),
                  ),
                if (salah != null)
                  Text(
                    salah,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: AppColors.accentRed,
                    ),
                  ),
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
                    fontFamily: 'Poppins',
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
                    hintText: '0-100',
                    hintStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: AppColors.border,
                    ),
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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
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
                          tooltip: tr('Hapus nilai UH', 'Delete UH grade'),
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.accentRed, size: 22),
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
    final targetKosong =
        (_mode == _ModeNilai.input ? _siswaBelumBernilai : _siswaSudahBernilai).isEmpty;
    if (targetKosong) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 120,
          height: 46,
          child: OutlinedButton(
            onPressed: _menyimpan ? null : () => Navigator.of(context).maybePop(),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.textDark,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              AppStrings.t('Batal'),
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ),
        if (!_terkunci) ...[
          const SizedBox(width: 12),
          SizedBox(
            width: 146,
            height: 46,
            child: ElevatedButton(
              onPressed: (_menyimpan || _memuatNilai || _idMapel == null) ? null : _simpan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _menyimpan
                  ? const LoadingIndicator.small(size: 24)
                  : Text(
                      _mode == _ModeNilai.input
                          ? tr('Simpan Nilai', 'Save Grades')
                          : tr('Perbarui Nilai', 'Update Grades'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ],
    );
  }
}
