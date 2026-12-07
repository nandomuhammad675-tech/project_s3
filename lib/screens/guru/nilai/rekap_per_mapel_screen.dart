import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/kelas_model.dart';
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

/// Rekap Per Mapel (hanya baca): pilih mata pelajaran dan semester, lihat nilai UH, ASTS, ASAS semua siswa kelas.
/// Tombol Unduh Laporan mengunduh Excel rekap mapel (HP: menu Bagikan, Web: langsung terunduh).
class RekapPerMapelScreen extends StatefulWidget {  // layar rekap nilai semua siswa per mapel
  const RekapPerMapelScreen({super.key});  // konstruktor layar rekap per mapel

  @override
  State<RekapPerMapelScreen> createState() => _RekapPerMapelScreenState();  // buat state layar rekap per mapel
}

class _RekapPerMapelScreenState extends State<RekapPerMapelScreen> {  // pengelola state layar rekap per mapel
  static const _lebarKiri = 176.0;  // lebar kolom tetap nomor dan nama
  static const _lebarNilai = 58.0;  // lebar setiap kolom nilai di kanan
  static const _lebarNo = 36.0;  // lebar kolom nomor absen siswa
  static const _garisSisi = BorderSide(color: AppColors.border, width: 1);  // gaya garis pemisah antar sel tabel
  static const _tinggiKepala = 44.0;  // tinggi baris header tabel
  static const _tinggiBaris = 52.0;  // tinggi setiap baris data siswa

  KelasModel? _kelas;  // data kelas wali guru aktif
  List<MapelModel> _mapel = const [];  // daftar mata pelajaran yang tersedia
  List<SiswaKelasModel> _siswa = const [];  // daftar siswa aktif di kelas
  List<NilaiGuruBaris> _nilai = const [];  // daftar mentah nilai siswa dari API
  Map<String, int> _peta = const {}; // kunci: "idSiswa|UH|nomor" atau "idSiswa|ASTS|0"

  int? _idMapel;  // ID mata pelajaran yang sedang dipilih
  String _semester = 'ganjil';  // semester yang sedang dipilih

  bool _memuat = true;  // penanda proses muat data awal
  String? _galat;  // pesan kesalahan muat data awal
  bool _memuatNilai = false;  // penanda proses muat daftar nilai
  String? _galatNilai;  // pesan kesalahan saat muat nilai
  int _versi = 0; // menolak jawaban lama bila pilihan diganti cepat
  bool _mengunduh = false;  // penanda proses unduh Excel berlangsung

  @override
  void initState() {  // inisialisasi awal saat layar dibuka
    super.initState();
    _muatAwal();  // muat data kelas, mapel, dan siswa
  }

  // ===================== Data =====================

  Future<void> _muatAwal({bool tarik = false}) async {  // muat data awal layar rekap per mapel
    if (!tarik) {  // tampilkan loading penuh saat bukan tarik-layar
      setState(() {  // reset status muat dan galat awal
        _memuat = true;
        _galat = null;
      });
    }
    try {  // ambil data kelas, mapel, dan siswa
      final h = await Future.wait<dynamic>([  // panggil tiga layanan API secara paralel
        GuruService.me(),  // ambil profil guru dan kelas aktif
        NilaiService.mapel(),  // ambil daftar mata pelajaran
        DisiplinService.siswa(),  // ambil daftar siswa di kelas
      ]);
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      final kelas = (h[0] as GuruModel).kelas;  // ekstrak kelas dari profil guru
      final mapel = h[1] as List<MapelModel>;  // ambil hasil daftar mata pelajaran
      setState(() {  // simpan data awal dan pilih default filter
        _kelas = kelas;
        _mapel = mapel;
        _siswa = h[2] as List<SiswaKelasModel>;
        if (kelas != null && (kelas.semester == 'ganjil' || kelas.semester == 'genap')) {  // sesuaikan semester dengan semester kelas aktif
          _semester = kelas.semester;  // pakai semester aktif dari kelas
        }
        if (_idMapel == null || !mapel.any((m) => m.id == _idMapel)) {  // pilih mapel pertama bila pilihan belum valid
          _idMapel = mapel.isEmpty ? null : mapel.first.id;  // atur default ID mata pelajaran
        }
        _memuat = false;
        _galat = null;
      });
      await _muatNilai(tarik: true);  // lanjutkan muat nilai untuk filter terpilih
    } catch (e) {  // tangani galat saat muat data awal
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      setState(() {  // tampilkan pesan kesalahan di layar
        _galat = pesanDariError(e);  // ubah error menjadi pesan ramah pengguna
        _memuat = false;
      });
    }
  }

  Future<void> _muatNilai({bool tarik = false}) async {  // muat nilai siswa untuk mapel dan semester terpilih
    final idMapel = _idMapel;  // salin ID mapel aktif saat ini
    if (idMapel == null) return;  // batal muat jika mapel belum dipilih
    final versi = ++_versi;  // catat versi permintaan terbaru untuk cegah balapan
    if (!tarik) {  // tampilkan loading tabel saat bukan tarik-layar
      setState(() {  // reset status muat dan galat nilai
        _memuatNilai = true;
        _galatNilai = null;
      });
    }
    try {  // panggil API daftar nilai per mapel
      final h = await NilaiService.daftar(idMapel: idMapel, semester: _semester);  // ambil nilai sesuai mapel dan semester
      if (!mounted || versi != _versi) return;  // abaikan jika layar tutup atau respons usang
      final peta = <String, int>{};  // peta nilai untuk akses cepat per sel
      for (final b in h) {  // ubah daftar nilai menjadi peta kunci
        peta['${b.idSiswa}|${b.jenis}|${b.jenis == 'UH' ? (b.nomorUh ?? 0) : 0}'] = b.nilai;  // simpan nilai berdasarkan siswa, jenis, dan nomor
      }
      setState(() {  // perbarui state nilai dan peta tabel
        _nilai = h;
        _peta = peta;
        _memuatNilai = false;
        _galatNilai = null;
      });
    } catch (e) {  // tangani kegagalan saat muat nilai
      if (!mounted || versi != _versi) return;  // abaikan jika layar tutup atau respons usang
      setState(() {  // tampilkan pesan galat di area tabel
        _galatNilai = pesanDariError(e);  // ubah error menjadi pesan ramah pengguna
        _memuatNilai = false;
      });
    }
  }

  /// Jumlah kolom UH: minimal 3, bertambah bila ada UH dengan nomor lebih besar.
  int get _jumlahUh {  // hitung jumlah kolom UH yang perlu ditampilkan
    var maks = 3;  // jumlah kolom UH minimal tiga
    for (final b in _nilai) {  // periksa nomor UH terbesar dalam data
      final n = b.nomorUh ?? 0;  // ambil nomor UH atau nol jika kosong
      if (b.jenis == 'UH' && n > maks && n <= 50) maks = n;  // perbesar batas kolom hingga maksimal 50
    }
    return maks;  // kembalikan jumlah kolom UH akhir
  }

  String _teksSemester(String s) {  // susun label semester beserta tahun ajaran
    final label = s == 'genap' ? 'Genap' : 'Ganjil';  // ubah kode semester menjadi huruf kapital
    return '$label ${_kelas?.tahunAjaran ?? ''}'.trim();  // gabungkan label semester dan tahun ajaran
  }

    /// Unduh Excel rekap mapel terpilih, simpan sementara di HP, lalu buka menu Bagikan.
  Future<void> _unduh() async {  // unduh dan bagikan berkas Excel rekap mapel
    if (_mengunduh) return; // cegah ketukan ganda
    final kelas = _kelas;  // ambil data kelas aktif sementara
    final idMapel = _idMapel;  // ambil ID mapel terpilih sementara
    if (kelas == null || idMapel == null || kelas.idTahunAjaran == 0) {  // validasi kelengkapan data sebelum unduh
      _info('Data kelas belum lengkap. Tarik layar ke bawah untuk memuat ulang.', jenis: JenisNotifikasi.peringatan);  // beri peringatan jika data belum siap
      return;  // batalkan proses unduh laporan
    }
    setState(() => _mengunduh = true);  // aktifkan indikator loading di tombol unduh
    try {  // jalankan permintaan unduh berkas Excel
      final bytes = await NilaiService.unduhRekapMapel(  // unduh data biner Excel dari server
        idTahunAjaran: kelas.idTahunAjaran,
        semester: _semester,
        idMapel: idMapel,
      );
      final namaMapel = _mapel.where((m) => m.id == idMapel).map((m) => m.nama).firstOrNull ?? 'Mapel';  // cari nama mapel terpilih untuk nama berkas
      final namaFile =
          'Rekap-${namaBerkasAman(namaMapel)}-$_semester-${namaBerkasAman(kelas.tahunAjaran)}-${namaBerkasAman(kelas.nama)}.xlsx';  // susun nama berkas Excel yang aman
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      await bagikanExcel(bytes, namaFile);  // simpan dan buka menu bagikan berkas
    } catch (e) {  // tangani kegagalan saat mengunduh laporan
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      _info(pesanDariError(e), jenis: JenisNotifikasi.gagal);  // tampilkan notifikasi galat unduh
    } finally {  // pastikan status unduh selalu direset
      if (mounted) setState(() => _mengunduh = false);  // matikan indikator loading tombol unduh
    }
  }

  void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // tampilkan notifikasi pesan ke pengguna
    tampilkanNotifikasi(context, pesan, jenis: jenis);  // panggil helper notifikasi aplikasi
  }
  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama layar
    return Scaffold(  // kerangka utama halaman rekap per mapel
      body: LayarBerheader(title: 'Rekap Per Mapel', builder: _isiLayar),  // header hijau dengan isi layar
    );
  }

   Widget _isiLayar(double tinggiHeader) {  // bangun konten utama di bawah header
    return LayoutBuilder(  // ukur tinggi ruang tersedia di layar
      builder: (context, box) {
        // Tinggi area kosong di bawah header, supaya loading/pesan tepat di tengah layar.
        final tengah = (box.maxHeight - tinggiHeader - 16 - 24).clamp(200.0, double.infinity).toDouble();  // hitung tinggi area tengah di bawah header
        return RefreshIndicator(  // dukung tarik ke bawah untuk muat ulang
          color: AppColors.primary,
          edgeOffset: tinggiHeader,
          onRefresh: () => _muatAwal(tarik: true),  // muat ulang seluruh data saat ditarik
          child: ListView(  // daftar gulir vertikal untuk konten layar
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
            children: _isi(tengah),  // bangun daftar widget isi layar
          ),
        );
      },
    );
  }

    List<Widget> _isi(double tengah) {  // susun widget isi sesuai status data
    if (_memuat) {  // tampilkan loading di tengah saat memuat awal
      return [SizedBox(height: tengah, child: const LoadingIndicator())];  // indikator muat setinggi ruang layar
    }
    if (_galat != null) {  // tampilkan status galat jika muat gagal
      return [SizedBox(height: tengah, child: ErrorState(message: _galat!, onRetry: _muatAwal))];  // pesan galat beserta tombol coba lagi
    }
    if (_kelas == null) {  // tampilkan info jika guru belum wali kelas
      return [
        SizedBox(
          height: tengah,
          child: const EmptyState(  // status kosong belum ditetapkan wali kelas
            message: 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
            icon: Icons.info_outline,
          ),
        ),
      ];
    }
    return [  // daftar konten utama saat data siap
      Row(  // baris dua filter mapel dan semester
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(  // kartu filter pilih mata pelajaran
            child: _kartuPilihan(  // bungkus dropdown mapel dalam kartu
              'Pilih Mata Pelajaran',
              _dropdown<int>(  // dropdown daftar mata pelajaran
                nilai: _idMapel,
                petunjuk: 'Pilih',
                pilihan: [for (final m in _mapel) (m.id, m.nama)],  // ubah daftar mapel menjadi pasangan pilihan
                saatUbah: (v) {  // tangani perubahan mata pelajaran terpilih
                  if (v == null || v == _idMapel) return;  // abaikan jika pilihan kosong atau sama
                  setState(() => _idMapel = v);  // simpan ID mapel baru ke state
                  _muatNilai();  // muat ulang nilai untuk mapel baru
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(  // kartu filter pilih semester
            child: _kartuPilihan(  // bungkus dropdown semester dalam kartu
              'Pilih Semester',
              _dropdown<String>(  // dropdown pilihan ganjil atau genap
                nilai: _semester,
                pilihan: [('ganjil', _teksSemester('ganjil')), ('genap', _teksSemester('genap'))],  // opsi semester ganjil dan genap
                saatUbah: (v) {  // tangani perubahan semester terpilih
                  if (v == null || v == _semester) return;  // abaikan jika semester kosong atau sama
                  setState(() => _semester = v);  // simpan semester baru ke state
                  _muatNilai();  // muat ulang nilai untuk semester baru
                },
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _isiTabel(),  // area tabel rekap nilai siswa
      const SizedBox(height: 22),
      _tombolUnduh(),  // tombol unduh laporan Excel di bawah
    ];
  }

  Widget _kartuPilihan(String label, Widget isi) {  // bangun kartu wadah untuk dropdown filter
    return Container(  // kotak berbingkai dan bayangan tipis
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(  // susun label di atas dan dropdown di bawah
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(  // judul label kartu pilihan
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.headerGreen),
          ),
          const SizedBox(height: 6),
          isi,  // widget dropdown di dalam kartu
        ],
      ),
    );
  }

  Widget _dropdown<T>({  // bangun dropdown generik untuk filter
    required T? nilai,
    required List<(T, String)> pilihan,
    required ValueChanged<T?> saatUbah,
    String? petunjuk,
  }) {
    return Container(  // bingkai dropdown dengan sudut melengkung
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
        child: DropdownButton<T>(  // tombol pilihan menu tarik-turun
          value: nilai,
          isExpanded: true,
          hint: petunjuk == null
              ? null
              : Text(petunjuk, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          style: const TextStyle(fontSize: 12, color: AppColors.textDark, fontFamily: 'Poppins'),
          items: [  // daftar opsi item di dalam dropdown
            for (final p in pilihan)
              DropdownMenuItem<T>(  // satu baris item pilihan dropdown
                value: p.$1,
                child: Text(p.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: saatUbah,  // panggil callback saat opsi berubah
        ),
      ),
    );
  }

  Widget _isiTabel() {  // tampilkan tabel atau status muat nilai
    if (_idMapel == null) {  // tampilkan kosong jika belum ada mapel
      return const EmptyState(message: 'Belum ada mata pelajaran.');  // pesan daftar mapel kosong
    }
    if (_siswa.isEmpty) {  // tampilkan kosong jika kelas belum punya siswa
      return const EmptyState(message: 'Belum ada siswa aktif di kelas ini.');  // pesan daftar siswa kosong
    }
    if (_memuatNilai) {  // tampilkan indikator saat nilai sedang dimuat
      return const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator());  // indikator loading area tabel
    }
    if (_galatNilai != null) {  // tampilkan galat jika muat nilai gagal
      return ErrorState(message: _galatNilai!, onRetry: _muatNilai);  // pesan galat nilai dengan tombol coba lagi
    }
    return Column(  // susun tabel dan catatan bila nilai kosong
      children: [
        _tabel(),  // tampilkan tabel rekap nilai
        if (_nilai.isEmpty)  // tampilkan catatan jika belum ada nilai
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(  // informasi nilai semester masih kosong
              'Belum ada nilai pada semester ini.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
      ],
    );
  }

  Widget _tabel() {  // bangun tabel dua bagian tetap dan gulir
    final kolom = <(String, String, int)>[  // definisi kolom nilai dinamis dan ujian
      for (var i = 1; i <= _jumlahUh; i++) ('UH-$i', 'UH', i),  // tambah kolom UH sesuai jumlah terbanyak
      ('ASTS', 'ASTS', 0),  // tambah kolom nilai ASTS
      ('ASAS', 'ASAS', 0),  // tambah kolom nilai ASAS
    ];

    return Container(  // wadah luar tabel berbingkai dan bayangan
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(  // bagi tabel menjadi kolom kiri dan kanan
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kiri (tetap): No. dan Nama Siswa
          Container(  // kolom tetap kiri berisi nomor dan nama
            width: _lebarKiri,
            decoration: const BoxDecoration(border: Border(right: _garisSisi)),
            child: Column(  // susun header dan baris siswa kiri
              children: [
                _kepalaKiri(),  // baris judul kolom nomor dan nama
                for (var i = 0; i < _siswa.length; i++) _barisKiri(_siswa[i], i, i == _siswa.length - 1),  // bangun baris kiri tiap siswa
              ],
            ),
          ),
          // Kanan (bisa digeser): UH-1.., ASTS, ASAS
          Expanded(  // area kanan yang bisa digeser horizontal
            child: SingleChildScrollView(  // izinkan gulir horizontal untuk kolom nilai
              scrollDirection: Axis.horizontal,
              child: Column(  // susun header dan baris nilai kanan
                children: [
                  _kepalaKanan(kolom),  // baris judul kolom UH, ASTS, ASAS
                  for (var i = 0; i < _siswa.length; i++)  // iterasi tiap siswa untuk baris nilai
                    _barisKanan(_siswa[i], kolom, i == _siswa.length - 1),  // bangun sel nilai kanan tiap siswa
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _gayaKepala =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark);  // gaya teks header kolom tabel

  Widget _kepalaKiri() {  // bangun header kolom nomor dan nama siswa
    return Container(  // baris header kiri dengan latar krem
      height: _tinggiKepala,
      decoration: const BoxDecoration(
        color: AppColors.cardBeige,
        border: Border(bottom: _garisSisi),
      ),
      child: Row(  // susun sel judul nomor dan nama sejajar
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(  // sel judul kolom nomor absen
            width: _lebarNo,
            padding: const EdgeInsets.only(left: 10),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(border: Border(right: _garisSisi)),
            child: const Text('No.', style: _gayaKepala),
          ),
          const Expanded(  // sel judul kolom nama siswa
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

  Widget _kepalaKanan(List<(String, String, int)> kolom) {  // bangun header kolom nilai di sisi kanan
    return Container(  // baris header kanan dengan latar krem
      height: _tinggiKepala,
      decoration: const BoxDecoration(
        color: AppColors.cardBeige,
        border: Border(bottom: _garisSisi),
      ),
      child: Row(  // susun judul setiap kolom nilai sejajar
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var j = 0; j < kolom.length; j++)  // iterasi seluruh kolom nilai
            Container(  // sel judul satu kolom nilai
              width: _lebarNilai,
              alignment: Alignment.center,
              // garis pemisah antar kolom (kolom terakhir tidak, sudah ada garis tepi luar)
              decoration: BoxDecoration(
                border: j == kolom.length - 1 ? null : const Border(right: _garisSisi),
              ),
              child: Text(kolom[j].$1, textAlign: TextAlign.center, style: _gayaKepala),  // tampilkan label kolom nilai
            ),
        ],
      ),
    );
  }

  BoxDecoration _garis(bool terakhir) => BoxDecoration(  // beri garis bawah kecuali baris terakhir
        border: terakhir ? null : const Border(bottom: _garisSisi),
      );

  Widget _barisKiri(SiswaKelasModel s, int i, bool terakhir) {  // bangun baris nomor dan nama satu siswa
    return Container(  // wadah baris kiri dengan tinggi tetap
      height: _tinggiBaris,
      decoration: _garis(terakhir),
      child: Row(  // susun nomor absen dan nama sejajar
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(  // sel nomor absen siswa
            width: _lebarNo,
            padding: const EdgeInsets.only(left: 10),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(border: Border(right: _garisSisi)),
            child: Text(
              '${s.nomorAbsen ?? i + 1}.',  // pakai nomor absen atau urutan daftar
              style: const TextStyle(fontSize: 12, color: AppColors.textDark),
            ),
          ),
          Expanded(  // sel nama lengkap siswa
            child: Padding(
              padding: const EdgeInsets.only(left: 10, right: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(  // tampilkan nama siswa maksimal dua baris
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

  Widget _barisKanan(SiswaKelasModel s, List<(String, String, int)> kolom, bool terakhir) {  // bangun baris sel nilai satu siswa
    return Container(  // wadah baris kanan dengan tinggi tetap
      height: _tinggiBaris,
      decoration: _garis(terakhir),
      child: Row(  // susun seluruh sel nilai siswa sejajar
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var j = 0; j < kolom.length; j++)  // iterasi tiap kolom nilai
            Container(  // satu sel nilai berbingkai kanan
              width: _lebarNilai,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: j == kolom.length - 1 ? null : const Border(right: _garisSisi),
              ),
              child: _sel(_peta['${s.idSiswa}|${kolom[j].$2}|${kolom[j].$3}']),  // ambil nilai siswa dari peta kunci
            ),
        ],
      ),
    );
  }

  Widget _sel(int? nilai) {  // tampilkan isi satu sel nilai atau strip
    if (nilai == null) {  // tampilkan tanda strip jika nilai kosong
      return const Text('-', style: TextStyle(fontSize: 13, color: AppColors.textMuted));  // penanda nilai belum terisi
    }
    return Text(  // tampilkan angka nilai dengan warna aksen
      '$nilai',
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accentOrange),
    );
  }

    Widget _tombolUnduh() {  // bangun tombol unduh laporan Excel
    return Material(  // latar tombol hijau berbentuk kapsul
      color: AppColors.headerGreen,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(  // area ketuk tombol unduh laporan
        borderRadius: BorderRadius.circular(28),
        onTap: _mengunduh ? null : _unduh,  // nonaktifkan ketukan saat sedang mengunduh
        child: Container(  // wadah isi tombol setinggi 50 piksel
          height: 50,
          alignment: Alignment.center,
          child: _mengunduh  // ganti isi tombol dengan loading saat mengunduh
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),  // animasi putar proses unduh
                )
              : const Row(  // susun ikon dan label unduh sejajar
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.file_download_outlined, color: Colors.white, size: 22),  // ikon unduh berkas
                    SizedBox(width: 8),
                    Text(  // label teks tombol unduh laporan
                      'Unduh Laporan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}