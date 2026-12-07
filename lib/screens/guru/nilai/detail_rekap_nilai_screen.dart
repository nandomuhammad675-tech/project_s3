import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/kelas_model.dart';
import 'package:si_kesa/models/mapel_model.dart';
import 'package:si_kesa/models/nilai_guru_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/laporan_service.dart';
import 'package:si_kesa/services/nilai_service.dart';
import 'package:si_kesa/utils/berkas_helper.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';

/// Rincian nilai satu siswa pada semester berjalan: satu tabel berisi semua mata pelajaran
/// dengan kolom UH-1.., ASTS, dan ASAS. Hanya baca; tombol Unduh Laporan mengunduh Excel nilai siswa ini.
class DetailRekapNilaiScreen extends StatefulWidget {  // layar detail rekap nilai per siswa
  final SiswaKelasModel siswa;  // data siswa yang ditampilkan
  final KelasModel kelas;  // data kelas dan semester siswa

  const DetailRekapNilaiScreen({super.key, required this.siswa, required this.kelas});  // konstruktor dengan data siswa dan kelas

  @override
  State<DetailRekapNilaiScreen> createState() => _DetailRekapNilaiScreenState();  // buat state layar detail rekap nilai
}

class _DetailRekapNilaiScreenState extends State<DetailRekapNilaiScreen> {  // pengelola state layar detail rekap nilai
  static const _lebarKiri = 150.0;  // lebar kolom tetap mata pelajaran
  static const _lebarNilai = 56.0;  // lebar setiap kolom nilai
  static const _garisSisi = BorderSide(color: AppColors.border, width: 1);  // garis batas sel tabel
  static const _tinggiKepala = 44.0;  // tinggi baris header tabel
  static const _tinggiBaris = 60.0;  // tinggi tiap baris mata pelajaran

  List<MapelModel> _mapel = const [];  // daftar seluruh mata pelajaran
  List<NilaiGuruBaris> _nilai = const [];  // daftar nilai siswa dari API
  Map<String, int> _peta = const {}; // kunci: "idMapel|UH|nomor" atau "idMapel|ASTS|0"
  bool _memuat = true;  // status loading muat data awal
  String? _galat;  // pesan error saat gagal memuat data
  bool _mengunduh = false;  // status proses unduh laporan Excel

  String get _semester => widget.kelas.semester == 'genap' ? 'genap' : 'ganjil';  // normalisasi nilai semester berjalan

  String get _teksSemester {  // teks tampilan semester dan tahun ajaran
    final label = _semester == 'genap' ? 'Genap' : 'Ganjil';  // ubah semester menjadi label kapital
    return 'Semester $label ${widget.kelas.tahunAjaran}'.trim();  // gabungkan label semester dan tahun ajaran
  }

  @override
  void initState() {  // inisialisasi state saat layar dibuka
    super.initState();
    _muat();  // muat data mapel dan nilai siswa
  }

  Future<void> _muat({bool tarik = false}) async {  // ambil daftar mapel dan nilai siswa dari API
    if (!tarik) {  // tampilkan loading penuh bila bukan tarik segar
      setState(() {  // set status memuat dan bersihkan error
        _memuat = true;
        _galat = null;
      });
    }
    try {  // coba ambil data secara paralel
      final h = await Future.wait<dynamic>([  // jalankan dua permintaan API bersamaan
        NilaiService.mapel(),  // ambil daftar semua mata pelajaran
        NilaiService.daftar(idSiswa: widget.siswa.idSiswa, semester: _semester),  // ambil nilai siswa pada semester ini
      ]);
      if (!mounted) return;  // batal jika layar sudah ditutup
      final nilai = h[1] as List<NilaiGuruBaris>;  // ekstrak hasil daftar nilai siswa
      final peta = <String, int>{};  // siapkan peta nilai agar pencarian cepat
      for (final b in nilai) {  // petakan tiap nilai berdasarkan mapel dan jenis
        peta['${b.idMapel}|${b.jenis}|${b.jenis == 'UH' ? (b.nomorUh ?? 0) : 0}'] = b.nilai;  // simpan nilai ke kunci unik sel tabel
      }
      setState(() {  // perbarui state dengan data yang berhasil dimuat
        _mapel = h[0] as List<MapelModel>;
        _nilai = nilai;
        _peta = peta;
        _memuat = false;
        _galat = null;
      });
    } catch (e) {  // tangani kegagalan saat memuat data
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {  // simpan pesan error dan matikan loading
        _galat = pesanDariError(e);
        _memuat = false;
      });
    }
  }

  /// Jumlah kolom UH: minimal 3, bertambah bila ada UH dengan nomor lebih besar.
  int get _jumlahUh {  // hitung jumlah kolom UH yang ditampilkan
    var maks = 3;  // minimal tampilkan tiga kolom UH
    for (final b in _nilai) {  // cek nomor UH tertinggi dari data nilai
      final n = b.nomorUh ?? 0;  // ambil nomor UH atau nol jika kosong
      if (b.jenis == 'UH' && n > maks && n <= 50) maks = n;  // perbarui batas kolom UH hingga maksimal 50
    }
    return maks;  // kembalikan jumlah kolom UH akhir
  }

  void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // tampilkan notifikasi toast ke pengguna
    tampilkanNotifikasi(context, pesan, jenis: jenis);  // panggil helper notifikasi dengan jenis terkait
  }

  /// Unduh Excel nilai siswa ini (semua mapel), lalu buka menu Bagikan.
  Future<void> _unduh() async {  // unduh berkas Excel rekap nilai siswa
    if (_mengunduh) return; // cegah ketukan ganda
    final kelas = widget.kelas;  // ambil data kelas siswa saat ini
    if (kelas.idTahunAjaran == 0) {  // cegah unduh jika ID tahun ajaran tidak valid
      _info('Data kelas belum lengkap. Kembali ke daftar siswa lalu coba lagi.', jenis: JenisNotifikasi.peringatan);  // beri peringatan data kelas belum lengkap
      return;  // hentikan proses unduh
    }
    setState(() => _mengunduh = true);  // aktifkan indikator loading pada tombol unduh
    try {  // coba unduh dan bagikan file Excel
      final bytes = await LaporanService.unduh(  // unduh byte file Excel nilai dari API
        idTahunAjaran: kelas.idTahunAjaran,
        semester: _semester,
        jenis: 'nilai',
        idSiswa: widget.siswa.idSiswa,
      );
      if (!mounted) return;  // batal jika layar sudah ditutup
      await bagikanExcel(  // buka dialog bagikan untuk berkas Excel
        bytes,
        'Rekap-Nilai-${namaBerkasAman(widget.siswa.nama)}-$_semester-${namaBerkasAman(kelas.tahunAjaran)}.xlsx',
      );
    } catch (e) {  // tangani kegagalan proses unduh
      if (!mounted) return;  // batal jika layar sudah ditutup
      _info(pesanDariError(e), jenis: JenisNotifikasi.gagal);  // tampilkan pesan error unduh ke pengguna
    } finally {  // pastikan status unduh selalu direset
      if (mounted) setState(() => _mengunduh = false);  // matikan indikator loading tombol unduh
    }
  }

  @override
  Widget build(BuildContext context) {  // bangun struktur utama layar
    return Scaffold(  // kerangka halaman detail rekap nilai
      body: LayarBerheader(title: 'Detail Rekap Nilai', builder: _isiLayar),  // tampilkan layout berheader dengan isi layar
    );
  }

  Widget _isiLayar(double tinggiHeader) {  // bangun konten utama di bawah header
    return LayoutBuilder(  // ukur tinggi ruang tersedia untuk penempatan loading
      builder: (context, box) {
        // Tinggi area kosong di bawah header, supaya loading tepat di tengah layar.
        final tengah = (box.maxHeight - tinggiHeader - 16 - 24).clamp(200.0, double.infinity).toDouble();  // hitung tinggi area tengah untuk indikator loading

        return RefreshIndicator(  // fitur tarik ke bawah untuk menyegarkan data
          color: AppColors.primary,
          edgeOffset: tinggiHeader,
          onRefresh: () => _muat(tarik: true),  // muat ulang data saat ditarik
          child: ListView(  // daftar gulir vertikal untuk konten layar
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
            children: _memuat  // tampilkan loading atau konten utama rekap
                ? [SizedBox(height: tengah, child: const LoadingIndicator())]  // indikator loading di tengah layar
                : [
                    _kartuSiswa(),  // kartu identitas siswa dan semester
                    const SizedBox(height: 16),
                    _isiTabel(),  // area tabel rekap nilai atau status kosong/error
                    const SizedBox(height: 18),
                    _tombolUnduh(),  // tombol unduh laporan Excel
                  ],
          ),
        );
      },
    );
  }

  Widget _kartuSiswa() {  // bangun kartu informasi singkat siswa
    return Container(  // wadah kartu identitas siswa berwarna hijau lembut
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6E3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E0B5)),
      ),
      child: Row(
        children: [
          Container(  // kotak ikon avatar profil siswa
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.headerGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person, color: Colors.white, size: 34),  // ikon profil standar siswa
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(  // tampilkan nama lengkap siswa
                  widget.siswa.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                const SizedBox(height: 2),
                Text(  // tampilkan nama kelas siswa
                  'Kelas ${widget.kelas.nama}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textDark),
                ),
                Text(  // tampilkan semester dan tahun ajaran
                  _teksSemester,
                  style: const TextStyle(fontSize: 11, color: AppColors.textDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _isiTabel() {  // pilih tampilan tabel berdasarkan status data
    if (_memuat) {  // tampilkan indikator saat data masih dimuat
      return const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator());  // tampilkan widget loading di area tabel
    }
    if (_galat != null) {  // tampilkan pesan error jika muat data gagal
      return ErrorState(message: _galat!, onRetry: _muat);  // widget error dengan tombol coba lagi
    }
    if (_mapel.isEmpty) {  // tampilkan status kosong jika belum ada mapel
      return const EmptyState(message: 'Belum ada mata pelajaran.');  // pesan belum ada mata pelajaran
    }
    return Column(  // susun tabel nilai dan catatan opsional di bawahnya
      children: [
        _tabel(),  // tampilkan tabel rekap nilai per mapel
        if (_nilai.isEmpty)  // tampilkan keterangan bila belum ada nilai terisi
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

  Widget _tabel() {  // bangun tabel dua bagian (kolom mapel tetap dan nilai geser)
    final kolom = <(String, String, int)>[  // definisikan daftar kolom nilai (label, jenis, nomor)
      for (var i = 1; i <= _jumlahUh; i++) ('UH-$i', 'UH', i),  // buat kolom UH-1 sampai UH terakhir
      ('ASTS', 'ASTS', 0),  // tambahkan kolom nilai ASTS
      ('ASAS', 'ASAS', 0),  // tambahkan kolom nilai ASAS
    ];

    return Container(  // bingkai luar tabel dengan bayangan dan sudut membulat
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
          // Kiri (tetap): Mata Pelajaran
          Container(  // panel kiri tetap berisi daftar mata pelajaran
            width: _lebarKiri,
            decoration: const BoxDecoration(border: Border(right: _garisSisi)),
            child: Column(
              children: [
                _kepalaKiri(),  // header kolom mata pelajaran
                for (var i = 0; i < _mapel.length; i++) _barisKiri(_mapel[i], i == _mapel.length - 1),  // buat baris nama tiap mata pelajaran
              ],
            ),
          ),
          // Kanan (bisa digeser): UH-1.., ASTS, ASAS
          Expanded(  // panel kanan yang mengisi sisa lebar layar
            child: SingleChildScrollView(  // gulir horizontal untuk kolom nilai
              scrollDirection: Axis.horizontal,
              child: Column(
                children: [
                  _kepalaKanan(kolom),  // header kolom UH, ASTS, dan ASAS
                  for (var i = 0; i < _mapel.length; i++)  // ulangi untuk setiap baris mata pelajaran
                    _barisKanan(_mapel[i], kolom, i == _mapel.length - 1),  // buat baris nilai untuk mapel ke-i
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

  Widget _kepalaKiri() {  // bangun sel header untuk kolom mata pelajaran
    return Container(  // wadah header kiri dengan warna krem
      height: _tinggiKepala,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: AppColors.cardBeige,
        border: Border(bottom: _garisSisi),
      ),
      child: const Text('Mata Pelajaran', style: _gayaKepala),
    );
  }

  Widget _kepalaKanan(List<(String, String, int)> kolom) {  // bangun baris header untuk kolom-kolom nilai
    return Container(  // wadah header kanan dengan garis bawah
      height: _tinggiKepala,
      decoration: const BoxDecoration(
        color: AppColors.cardBeige,
        border: Border(bottom: _garisSisi),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var j = 0; j < kolom.length; j++)  // buat sel header untuk tiap kolom nilai
            Container(  // kotak judul satu kolom nilai
              width: _lebarNilai,
              alignment: Alignment.center,
              // garis pemisah antar kolom (kolom terakhir tidak, sudah ada garis tepi luar)
              decoration: BoxDecoration(
                border: j == kolom.length - 1 ? null : const Border(right: _garisSisi),
              ),
              child: Text(kolom[j].$1, textAlign: TextAlign.center, style: _gayaKepala),  // tampilkan label kolom (UH-x, ASTS, ASAS)
            ),
        ],
      ),
    );
  }

  BoxDecoration _garis(bool terakhir) => BoxDecoration(  // dekorasi garis bawah kecuali pada baris terakhir
        border: terakhir ? null : const Border(bottom: _garisSisi),
      );

  Widget _barisKiri(MapelModel m, bool terakhir) {  // bangun sel nama satu mata pelajaran
    return Container(  // wadah sel nama mapel pada kolom kiri
      height: _tinggiBaris,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: _garis(terakhir),
      child: Text(  // tampilkan nama mata pelajaran maksimal tiga baris
        m.nama,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11.5,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _barisKanan(MapelModel m, List<(String, String, int)> kolom, bool terakhir) {  // bangun satu baris sel nilai untuk mapel tertentu
    return Container(  // wadah baris nilai pada kolom kanan
      height: _tinggiBaris,
      decoration: _garis(terakhir),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var j = 0; j < kolom.length; j++)  // isi setiap sel nilai sesuai definisi kolom
            Container(  // kotak satu sel nilai dengan garis pemisah
              width: _lebarNilai,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: j == kolom.length - 1 ? null : const Border(right: _garisSisi),
              ),
              child: _sel(_peta['${m.id}|${kolom[j].$2}|${kolom[j].$3}']),  // ambil nilai dari peta berdasarkan kunci sel
            ),
        ],
      ),
    );
  }

  Widget _sel(int? nilai) {  // bangun tampilan teks isi sel nilai
    if (nilai == null) {  // tampilkan tanda strip bila nilai belum ada
      return const Text('-', style: TextStyle(fontSize: 13, color: AppColors.textMuted));  // teks penanda nilai kosong
    }
    return Text(  // tampilkan angka nilai dengan warna oranye tebal
      '$nilai',
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accentOrange),
    );
  }

  Widget _tombolUnduh() {  // bangun tombol unduh laporan Excel
    return Material(  // latar tombol hijau dengan sudut kapsul
      color: AppColors.headerGreen,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(  // efek riak sentuh saat tombol ditekan
        borderRadius: BorderRadius.circular(28),
        onTap: _mengunduh ? null : _unduh,  // nonaktifkan klik selama proses unduh berlangsung
        child: Container(
          height: 50,
          alignment: Alignment.center,
          child: _mengunduh  // ganti isi tombol dengan loading saat mengunduh
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),  // indikator putar saat file sedang diunduh
                )
              : const Row(  // ikon dan label tombol unduh
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.file_download_outlined, color: Colors.white, size: 22),
                    SizedBox(width: 8),
                    Text(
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