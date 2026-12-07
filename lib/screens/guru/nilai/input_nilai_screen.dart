import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/kelas_model.dart';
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

/// Input Nilai Guru: pilih semester, kategori (UH/ASTS/ASAS), mata pelajaran, lalu isi nilai tiap siswa.
/// Nilai yang sudah ada tampil dan diperbaiki lewat PUT; yang belum ada disimpan lewat POST.
/// Hapus hanya untuk UH (ASTS/ASAS tidak bisa dihapus).
class InputNilaiGuruScreen extends StatefulWidget {  // layar input nilai siswa untuk guru
  const InputNilaiGuruScreen({super.key});  // konstruktor layar input nilai guru

  @override
  State<InputNilaiGuruScreen> createState() => _InputNilaiGuruScreenState();  // buat state layar input nilai guru
}

class _InputNilaiGuruScreenState extends State<InputNilaiGuruScreen> {  // pengelola state layar input nilai
  static const _jenisList = [('UH', 'UH'), ('ASTS', 'ASTS'), ('ASAS', 'ASAS')];  // daftar opsi kategori penilaian

  KelasModel? _kelas;  // data kelas wali milik guru
  List<MapelModel> _mapel = const [];  // daftar mata pelajaran yang tersedia
  List<SiswaKelasModel> _siswa = const [];  // daftar siswa aktif dalam kelas
  List<NilaiGuruBaris> _ada = const [];  // daftar nilai tersimpan untuk mapel dan semester terpilih

  final Map<int, TextEditingController> _isi = {};  // peta controller input nilai per ID siswa
  final _nomor = TextEditingController();  // controller kolom input nomor UH

  String _semester = 'ganjil';  // semester aktif yang dipilih pengguna
  String _jenis = 'UH';  // kategori penilaian yang sedang dipilih
  int? _idMapel;  // ID mata pelajaran yang dipilih

  bool _memuat = true;  // status loading muat data awal
  String? _galat;  // pesan error saat gagal memuat data awal
  bool _memuatNilai = false;  // status loading saat mengambil daftar nilai
  String? _galatNilai;  // pesan error saat gagal memuat nilai
  bool _menyimpan = false;  // status proses penyimpanan nilai ke server
  Map<int, String> _salah = {};  // peta pesan validasi error per ID siswa
  String? _pesanNomor;  // pesan validasi error untuk kolom nomor UH
  int _versi = 0; // menolak jawaban lama bila pilihan diganti cepat

  @override
  void initState() {  // inisialisasi state saat layar dibuka
    super.initState();
    _muatAwal();  // muat data kelas, mapel, dan siswa
  }

  @override
  void dispose() {  // bersihkan seluruh controller saat layar ditutup
    _nomor.dispose();  // lepas controller kolom nomor UH
    for (final c in _isi.values) {  // iterasi semua controller nilai siswa
      c.dispose();  // lepas controller input nilai tiap siswa
    }
    super.dispose();
  }

  // ===================== Data =====================

  Future<void> _muatAwal() async {  // muat data profil kelas, mapel, dan siswa dari API
    setState(() {  // aktifkan indikator loading dan reset error
      _memuat = true;
      _galat = null;
    });
    try {  // coba ambil tiga data awal secara paralel
      final h = await Future.wait<dynamic>([  // jalankan tiga permintaan API bersamaan
        GuruService.me(),  // ambil profil guru beserta kelas perwalian
        NilaiService.mapel(),  // ambil daftar seluruh mata pelajaran
        DisiplinService.siswa(),  // ambil daftar siswa aktif di kelas
      ]);
      if (!mounted) return;  // batal jika layar sudah ditutup
      final kelas = (h[0] as dynamic).kelas as KelasModel?;  // ekstrak data kelas dari profil guru
      final mapel = h[1] as List<MapelModel>;  // ekstrak daftar mata pelajaran
      final siswa = h[2] as List<SiswaKelasModel>;  // ekstrak daftar siswa kelas
      setState(() {  // simpan data awal dan siapkan controller input
        _kelas = kelas;
        _mapel = mapel;
        _siswa = siswa;
        if (kelas != null && (kelas.semester == 'ganjil' || kelas.semester == 'genap')) {  // pakai semester aktif kelas sebagai pilihan awal
          _semester = kelas.semester;
        }
        _idMapel = mapel.isEmpty ? null : mapel.first.id;  // pilih mata pelajaran pertama secara default
        for (final s in siswa) {  // siapkan controller input untuk setiap siswa
          _isi.putIfAbsent(s.idSiswa, () => TextEditingController());  // buat controller baru jika belum ada
        }
        _memuat = false;
      });
      _muatNilai();  // lanjutkan memuat nilai tersimpan untuk pilihan awal
    } catch (e) {  // tangani kegagalan saat memuat data awal
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {  // tampilkan pesan error dan hentikan loading
        _galat = pesanDariError(e);
        _memuat = false;
      });
    }
  }

  /// [senyap] true = hanya menyegarkan data tersimpan (setelah simpan/hapus),
  /// tanpa indikator dan tanpa menimpa isian di layar.
  Future<void> _muatNilai({bool senyap = false}) async {  // ambil daftar nilai tersimpan sesuai mapel dan semester
    final idMapel = _idMapel;  // ambil ID mapel yang sedang dipilih
    if (idMapel == null) return;  // batal jika belum ada mapel terpilih
    final versi = ++_versi;  // catat nomor versi permintaan terbaru
    if (!senyap) {  // tampilkan loading nilai bila bukan muat senyap
      setState(() {  // set status memuat nilai dan reset error
        _memuatNilai = true;
        _galatNilai = null;
      });
    }
    try {  // coba ambil daftar nilai dari API
      final h = await NilaiService.daftar(idMapel: idMapel, semester: _semester);  // panggil API daftar nilai per mapel dan semester
      if (!mounted || versi != _versi) return;  // abaikan jika layar hilang atau ada permintaan lebih baru
      setState(() {  // simpan daftar nilai dan perbarui tampilan form
        _ada = h;
        _memuatNilai = false;
        if (!senyap) {  // perbarui nomor UH dan isi kolom jika bukan senyap
          _nomor.text = '${_nomorBerikut()}';  // isi otomatis nomor UH berikutnya
          _isiUlang();  // sinkronkan isian kolom dengan data tersimpan
        }
      });
    } catch (e) {  // tangani kegagalan saat mengambil nilai
      if (!mounted || versi != _versi) return;  // abaikan error jika sudah usang atau layar hilang
      if (senyap) return;  // tidak tampilkan error saat pembaruan senyap
      setState(() {  // simpan pesan error nilai dan hentikan loading
        _galatNilai = pesanDariError(e);
        _memuatNilai = false;
      });
    }
  }

  /// Nomor UH berikutnya (terbesar yang ada + 1).
  int _nomorBerikut() {  // hitung saran nomor UH berikutnya
    var maks = 0;  // simpan nomor UH tertinggi yang ditemukan
    for (final b in _ada) {  // periksa seluruh nilai tersimpan
      if (b.jenis == 'UH' && (b.nomorUh ?? 0) > maks) maks = b.nomorUh!;  // perbarui nilai maksimum jika nomor UH lebih besar
    }
    return maks + 1;  // kembalikan nomor UH berikutnya
  }

  /// Nilai tersimpan untuk siswa pada pilihan sekarang (jenis, dan nomor bila UH).
  NilaiGuruBaris? _cari(int idSiswa) {  // cari data nilai tersimpan milik siswa pada filter aktif
    final n = int.tryParse(_nomor.text.trim());  // ubah teks nomor UH menjadi angka
    for (final b in _ada) {  // telusuri daftar nilai tersimpan
      if (b.idSiswa != idSiswa || b.jenis != _jenis) continue;  // lewati bila bukan siswa atau kategori yang cocok
      if (_jenis == 'UH' && b.nomorUh != n) continue;  // lewati bila nomor UH tidak sama
      return b;  // kembalikan baris nilai yang cocok
    }
    return null;  // kembalikan null jika belum ada nilai tersimpan
  }

  /// Isi kolom nilai dari data tersimpan (kosong bila belum ada).
  void _isiUlang() {  // isi ulang semua kolom teks dari data nilai tersimpan
    for (final s in _siswa) {  // iterasi tiap siswa di kelas
      _isi[s.idSiswa]?.text = _cari(s.idSiswa)?.nilai.toString() ?? '';  // tampilkan nilai tersimpan atau kosongkan kolom
    }
    _salah = {};  // bersihkan tanda validasi error siswa
    _pesanNomor = null;  // bersihkan pesan error nomor UH
  }

  // ===================== Aksi =====================

  void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // tampilkan notifikasi toast ke pengguna
    tampilkanNotifikasi(context, pesan, jenis: jenis);  // panggil helper notifikasi dengan jenis terkait
  }

  Future<void> _simpan() async {  // validasi lalu simpan perubahan nilai ke server
    if (_menyimpan) return; // cegah ketukan ganda
    final idMapel = _idMapel;  // ambil ID mata pelajaran aktif
    if (idMapel == null) {  // cegah simpan bila mapel belum dipilih
      _info('Pilih mata pelajaran terlebih dahulu.', jenis: JenisNotifikasi.peringatan);  // beri peringatan untuk memilih mapel
      return;  // hentikan proses simpan
    }

    int? nomor;  // penampung nomor UH bila kategori UH
    if (_jenis == 'UH') {  // validasi nomor UH khusus untuk kategori UH
      nomor = int.tryParse(_nomor.text.trim());  // parsing input nomor UH menjadi angka
      if (nomor == null || nomor < 1) {  // tolak jika nomor UH kosong atau kurang dari 1
        setState(() => _pesanNomor = 'Nomor UH wajib diisi');  // tampilkan error pada kolom nomor UH
        return;  // hentikan proses simpan
      }
    }

    final salah = <int, String>{};  // tampung kesalahan validasi per ID siswa
    final tugas = <(SiswaKelasModel, int, NilaiGuruBaris?)>[];  // daftar nilai yang perlu ditambah atau diubah
    for (final s in _siswa) {  // periksa isian nilai setiap siswa
      final teks = _isi[s.idSiswa]!.text.trim();  // ambil teks nilai yang diketik
      if (teks.isEmpty) continue;  // lewati siswa yang kolom nilainya kosong
      final n = int.tryParse(teks);  // ubah teks nilai menjadi bilangan bulat
      if (n == null || n < 0 || n > 100) {  // pastikan nilai berada dalam rentang 0 sampai 100
        salah[s.idSiswa] = 'Nilai harus antara 0 dan 100';  // catat pesan error validasi untuk siswa ini
        continue;  // lanjut cek siswa berikutnya
      }
      final lama = _cari(s.idSiswa);  // cek apakah siswa sudah memiliki nilai tersimpan
      if (lama != null && lama.nilai == n) continue; // tidak berubah
      tugas.add((s, n, lama));  // masukkan ke antrean simpan (POST atau PUT)
    }

    setState(() {  // perbarui state error validasi di layar
      _pesanNomor = null;
      _salah = salah;
    });
    if (salah.isNotEmpty) {  // batalkan simpan bila ada nilai tidak valid
      _info('Periksa nilai yang bertanda merah.', jenis: JenisNotifikasi.peringatan);  // beri tahu pengguna untuk memperbaiki input
      return;  // hentikan proses simpan
    }
    if (tugas.isEmpty) {  // hentikan bila tidak ada nilai baru atau berubah
      _info('Belum ada nilai yang diisi atau diubah.', jenis: JenisNotifikasi.info);  // informasikan tidak ada perubahan data
      return;  // hentikan proses simpan
    }

    setState(() => _menyimpan = true);  // aktifkan status menyimpan dan kunci input
    var gagal = 0;  // penghitung jumlah siswa yang gagal tersimpan
    String? pesanGagal;  // simpan pesan error pertama untuk notifikasi
    for (final t in tugas) {  // kirim setiap perubahan nilai satu per satu
      try {  // coba simpan nilai siswa ke API
        if (t.$3 == null) {  // tambah nilai baru lewat POST bila belum ada
          await NilaiService.tambah(  // kirim permintaan tambah nilai baru
            idSiswa: t.$1.idSiswa,
            idMapel: idMapel,
            semester: _semester,
            jenis: _jenis,
            nomorUh: nomor,
            nilai: t.$2,
          );
        } else {  // perbarui nilai lewat PUT bila sudah tersimpan
          await NilaiService.ubah(t.$3!.idNilai, t.$2);  // kirim permintaan ubah nilai yang sudah ada
        }
      } catch (e) {  // tangani error saat menyimpan nilai siswa ini
        gagal++;  // tambah penghitung kegagalan
        pesanGagal ??= pesanDariError(e);  // simpan pesan error pertama yang terjadi
        salah[t.$1.idSiswa] = 'Belum tersimpan';  // tandai baris siswa yang gagal tersimpan
        // Jaringan putus: berhenti, isian tetap di layar.
        if (e is ApiException && e.statusCode == null) break;  // hentikan loop segera bila koneksi terputus
      }
    }
    if (!mounted) return;  // batal jika layar sudah ditutup
    setState(() {  // matikan status menyimpan dan tampilkan penanda gagal
      _menyimpan = false;
      _salah = salah;
    });
    await _muatNilai(senyap: true);  // segarkan cache nilai tersimpan di latar belakang
    if (!mounted) return;  // batal jika layar sudah ditutup
    setState(() {});  // bangun ulang tampilan agar ikon hapus terbarui
    _info(gagal == 0 ? 'Nilai tersimpan' : 'Belum tersimpan ($gagal siswa). $pesanGagal', jenis: gagal == 0 ? JenisNotifikasi.berhasil : JenisNotifikasi.gagal);  // tampilkan ringkasan hasil penyimpanan
  }

  Future<void> _hapus(SiswaKelasModel s, NilaiGuruBaris b) async {  // konfirmasi lalu hapus nilai UH milik siswa
    final ya = await showDialog<bool>(  // tampilkan dialog konfirmasi penghapusan nilai
      context: context,
      builder: (ctx) => AlertDialog(  // kotak dialog konfirmasi hapus UH
        title: const Text('Hapus nilai UH?'),
        content: Text('Nilai UH-${b.nomorUh} milik ${s.nama} akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),  // tutup dialog tanpa menghapus
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),  // tutup dialog dan lanjut hapus
        ],
      ),
    );
    if (ya != true) return;  // batal jika pengguna menolak konfirmasi
    try {  // coba hapus nilai UH melalui API
      await NilaiService.hapus(b.idNilai);  // kirim permintaan DELETE nilai ke server
      if (!mounted) return;  // batal jika layar sudah ditutup
      _isi[s.idSiswa]?.clear();  // kosongkan kolom input nilai siswa
      await _muatNilai(senyap: true);  // segarkan cache nilai tersimpan secara senyap
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {});  // perbarui UI untuk menyembunyikan ikon hapus
      _info('Nilai UH dihapus', jenis: JenisNotifikasi.berhasil);  // tampilkan notifikasi hapus berhasil
    } catch (e) {  // tangani kegagalan saat menghapus nilai
      if (!mounted) return;  // batal jika layar sudah ditutup
      _info(pesanDariError(e), jenis: JenisNotifikasi.gagal);  // tampilkan pesan error gagal hapus
    }
  }

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {  // bangun struktur utama layar
    return Scaffold(  // kerangka halaman input nilai guru
      body: LayarBerheader(title: 'Input Nilai', builder: _isiLayar),  // tampilkan layout berheader dengan isi layar
    );
  }

    Widget _isiLayar(double tinggiHeader) {  // bangun konten utama di bawah header
    return LayoutBuilder(  // ukur tinggi ruang tersedia untuk posisi tengah
      builder: (context, box) {
        // Tinggi area kosong di bawah header, supaya loading/pesan tepat di tengah layar.
        final tengah = (box.maxHeight - tinggiHeader - 16 - 24).clamp(200.0, double.infinity).toDouble();  // hitung tinggi area tengah untuk loading atau pesan

        Widget isi;  // penampung widget konten sesuai status layar
        if (_memuat) {  // tampilkan loading saat memuat data awal
          isi = SizedBox(height: tengah, child: const LoadingIndicator());  // indikator loading di tengah layar
        } else if (_galat != null) {  // tampilkan error state jika muat awal gagal
          isi = SizedBox(height: tengah, child: ErrorState(message: _galat!, onRetry: _muatAwal));  // widget error dengan tombol muat ulang
        } else if (_kelas == null) {  // tampilkan pesan kosong bila guru belum jadi wali kelas
          isi = SizedBox(  // wadah pesan belum ditetapkan sebagai wali kelas
            height: tengah,
            child: const EmptyState(
              message: 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
              icon: Icons.info_outline,
            ),
          );
        } else {  // tampilkan formulir input nilai jika data siap
          isi = _form();  // bangun formulir filter dan tabel nilai
        }

        return ListView(  // daftar gulir utama yang menutup keyboard saat digeser
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(12, tinggiHeader + 16, 12, 24),
          children: [isi],
        );
      },
    );
  }

  Widget _form() {  // bangun formulir pilihan filter, tabel siswa, dan tombol aksi
    final ta = _kelas?.tahunAjaran ?? '';  // ambil teks tahun ajaran kelas aktif
    return Column(  // susun kartu filter, tabel siswa, dan tombol secara vertikal
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(  // baris pertama filter: semester dan kategori penilaian
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _kartu(  // kartu pilihan dropdown semester
                'Pilih Semester',
                _dropdown<String>(  // dropdown pilih semester ganjil atau genap
                  nilai: _semester,
                  pilihan: [('ganjil', 'Ganjil $ta'.trim()), ('genap', 'Genap $ta'.trim())],
                  saatUbah: _menyimpan  // kunci pilihan saat proses simpan berlangsung
                      ? null
                      : (v) {
                          if (v == null || v == _semester) return;  // abaikan bila pilihan tidak berubah
                          setState(() => _semester = v);  // simpan semester baru ke state
                          _muatNilai();  // muat ulang daftar nilai untuk semester baru
                        },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kartu(  // kartu pilihan dropdown kategori penilaian
                'Pilih Kategori Penilaian',
                _dropdown<String>(  // dropdown pilih UH, ASTS, atau ASAS
                  nilai: _jenis,
                  pilihan: _jenisList,
                  saatUbah: _menyimpan  // kunci pilihan saat proses simpan berlangsung
                      ? null
                      : (v) {
                          if (v == null || v == _jenis) return;  // abaikan bila kategori tidak berubah
                          setState(() {  // ubah kategori dan perbarui kolom nilai
                            _jenis = v;
                            if (v == 'UH' && _nomor.text.trim().isEmpty) {  // isi nomor UH otomatis bila masih kosong
                              _nomor.text = '${_nomorBerikut()}';  // set nomor UH ke saran berikutnya
                            }
                            _isiUlang();  // isi kolom nilai sesuai kategori baru
                          });
                        },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(  // baris kedua filter: mata pelajaran dan nomor UH
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _kartu(  // kartu pilihan dropdown mata pelajaran
                'Pilih Mata Pelajaran',
                _dropdown<int>(  // dropdown pilih mata pelajaran
                  nilai: _idMapel,
                  petunjuk: 'Pilih',
                  pilihan: [for (final m in _mapel) (m.id, m.nama)],
                  saatUbah: _menyimpan  // kunci pilihan saat proses simpan berlangsung
                      ? null
                      : (v) {
                          if (v == null || v == _idMapel) return;  // abaikan bila mata pelajaran tidak berubah
                          setState(() => _idMapel = v);  // simpan ID mata pelajaran baru ke state
                          _muatNilai();  // muat ulang daftar nilai untuk mapel baru
                        },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _jenis == 'UH' ? _kartu('Nomor UH', _kolomNomor()) : const SizedBox.shrink(),  // tampilkan kartu nomor UH hanya saat kategori UH
            ),
          ],
        ),
        const SizedBox(height: 16),
        _daftarSiswa(),  // tabel daftar siswa beserta kolom input nilai
        const SizedBox(height: 22),
        _tombol(),  // baris tombol Batal dan Simpan
      ],
    );
  }

  Widget _kartu(String label, Widget isi) {  // bangun kartu putih berlabel untuk input filter
    return Container(  // bingkai kartu filter dengan bayangan tipis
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
          Text(  // label judul kartu filter
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark),
          ),
          const SizedBox(height: 6),
          isi,
        ],
      ),
    );
  }

  Widget _dropdown<T>({  // bangun widget dropdown generik bergaya kotak
    required T? nilai,
    required List<(T, String)> pilihan,
    required ValueChanged<T?>? saatUbah,
    String? petunjuk,
  }) {
    return Container(  // wadah kotak berbingkai untuk dropdown
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
        child: DropdownButton<T>(  // tombol dropdown pilihan nilai generik
          value: nilai,
          isExpanded: true,
          hint: petunjuk == null
              ? null
              : Text(petunjuk, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          style: const TextStyle(fontSize: 12, color: AppColors.textDark, fontFamily: 'Poppins'),
          items: [
            for (final p in pilihan)  // bangun item menu untuk tiap opsi pilihan
              DropdownMenuItem<T>(  // satu baris opsi di menu dropdown
                value: p.$1,
                child: Text(p.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: saatUbah,
        ),
      ),
    );
  }

  Widget _kolomNomor() {  // bangun kolom input angka untuk nomor UH
    return SizedBox(  // sesuaikan tinggi kolom saat pesan error tampil
      height: _pesanNomor == null ? 40 : 62,
      child: TextField(  // input teks numerik nomor UH
        controller: _nomor,
        enabled: !_menyimpan,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],  // batasi input hanya menerima angka
        maxLength: 3,
        style: const TextStyle(fontSize: 12, color: AppColors.textDark),
        onChanged: (_) => setState(_isiUlang),  // muat ulang nilai tiap siswa saat nomor UH diubah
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

  Widget _daftarSiswa() {  // pilih tampilan tabel siswa berdasarkan status data
    if (_idMapel == null) {  // tampilkan pesan kosong bila belum ada mapel
      return const EmptyState(message: 'Belum ada mata pelajaran.');  // state kosong belum ada mata pelajaran
    }
    if (_memuatNilai) {  // tampilkan indikator saat nilai sedang dimuat
      return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: LoadingIndicator());  // indikator loading di area tabel siswa
    }
    if (_galatNilai != null) {  // tampilkan pesan error bila muat nilai gagal
      return ErrorState(message: _galatNilai!, onRetry: _muatNilai);  // widget error dengan tombol muat ulang nilai
    }
    if (_siswa.isEmpty) {  // tampilkan pesan kosong bila kelas belum punya siswa
      return const EmptyState(message: 'Belum ada siswa aktif di kelas ini.');  // state kosong belum ada siswa aktif
    }
    final tampilHapus = _jenis == 'UH'; // ikon hapus hanya untuk UH
    return Container(  // bingkai luar tabel input nilai siswa
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(  // tabel tiga kolom: nomor, nama siswa, dan nilai
        // Garis tabel: horizontal dan vertikal di antara semua sel.
        border: const TableBorder.symmetric(
          inside: BorderSide(color: AppColors.border, width: 1),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: {
          0: const FixedColumnWidth(48),
          1: const FlexColumnWidth(),
          // Kolom Nilai memuat kotak nilai, dan (khusus UH) ikon hapus di sebelahnya.
          2: FixedColumnWidth(tampilHapus ? 124 : 88),
        },
        children: [
          TableRow(  // baris header judul kolom tabel
            decoration: const BoxDecoration(color: AppColors.cardBeige),
            children: [
              _selKepala('No.', tengah: true),  // judul kolom nomor absen
              _selKepala('Nama Siswa'),  // judul kolom nama siswa
              _selKepala('Nilai', tengah: true),  // judul kolom input nilai
            ],
          ),
          for (var i = 0; i < _siswa.length; i++) _baris(_siswa[i], i, tampilHapus),  // buat satu baris input untuk setiap siswa
        ],
      ),
    );
  }

  static const _gayaKepala =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark);  // gaya teks header kolom tabel

  /// Sel judul kolom. Padding sama dengan sel isi supaya teks lurus dengan baris di bawahnya.
  Widget _selKepala(String teks, {bool tengah = false}) {  // bangun sel header tabel dengan perataan opsional
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tengah ? 4 : 10, vertical: 12),
      child: Align(
        alignment: tengah ? Alignment.center : Alignment.centerLeft,
        child: Text(teks, maxLines: 1, softWrap: false, style: _gayaKepala),
      ),
    );
  }

  TableRow _baris(SiswaKelasModel s, int i, bool tampilHapus) {  // bangun satu baris tabel untuk seorang siswa
    final salah = _salah[s.idSiswa];  // ambil pesan error validasi milik siswa jika ada
    final ada = _cari(s.idSiswa);  // cari nilai tersimpan siswa pada filter aktif
    final bisaHapus = _jenis == 'UH' && ada != null;  // tombol hapus aktif hanya untuk UH yang sudah tersimpan
    return TableRow(  // baris data nomor, nama, dan input nilai siswa
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Center(
            child: Text(  // tampilkan nomor absen atau urutan baris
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
                Text(  // tampilkan nama lengkap siswa
                  s.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                if (salah != null)  // tampilkan pesan error di bawah nama jika tidak valid
                  Text(salah, style: const TextStyle(fontSize: 11, color: AppColors.accentRed)),  // teks error validasi berwarna merah
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(  // kotak input angka nilai siswa (0–100)
            controller: _isi[s.idSiswa],
            enabled: !_menyimpan,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],  // batasi input hanya karakter digit
            maxLength: 3,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
            onChanged: (_) {  // hapus tanda merah begitu nilai mulai diperbaiki
              if (_salah.containsKey(s.idSiswa)) setState(() => _salah.remove(s.idSiswa));  // hilangkan error siswa dari state saat diketik
            },
            decoration: InputDecoration(
              isDense: true,
              counterText: '',
              // Tanpa hintText: tanda "-" dulu menimpa kursor saat mengetik.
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
              if (tampilHapus)  // sediakan ruang ikon hapus saat kategori UH
                SizedBox(
                  width: 36,
                  height: 40,
                  child: bisaHapus  // tampilkan ikon hapus hanya jika nilai UH sudah tersimpan
                      ? IconButton(  // tombol hapus nilai UH milik siswa
                          padding: EdgeInsets.zero,
                          tooltip: 'Hapus nilai UH',
                          icon: const Icon(Icons.delete_outline, color: AppColors.accentRed, size: 22),
                          onPressed: _menyimpan ? null : () => _hapus(s, ada),  // buka konfirmasi hapus saat tombol ditekan
                        )
                      : null,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tombol() {  // bangun baris tombol Batal dan Simpan di bagian bawah
    return Row(  // sejajarkan tombol Batal dan Simpan di tengah
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 110,
          height: 44,
          child: OutlinedButton(  // tombol batal untuk kembali ke halaman sebelumnya
            onPressed: _menyimpan ? null : () => Navigator.of(context).maybePop(),  // tutup layar bila tidak sedang menyimpan
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.textDark,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Batal', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 110,
          height: 44,
          child: ElevatedButton(  // tombol simpan seluruh perubahan nilai
            onPressed: (_menyimpan || _memuatNilai || _idMapel == null) ? null : _simpan,  // nonaktifkan simpan saat sibuk atau mapel kosong
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
              disabledForegroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: _menyimpan  // tampilkan loading putar saat proses simpan berjalan
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),  // indikator putar pada tombol simpan
                  )
                : const Text('Simpan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),  // label teks tombol simpan
          ),
        ),
      ],
    );
  }
}