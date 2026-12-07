import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/kelas_model.dart';
import 'package:si_kesa/screens/guru/nilai/detail_rekap_nilai_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/disiplin_service.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';

/// Rekap Nilai Guru: daftar siswa aktif kelas sendiri (bisa dicari). Ketuk siswa untuk melihat rinciannya.
class RekapNilaiGuruScreen extends StatefulWidget {  // layar daftar siswa untuk rekap nilai
  const RekapNilaiGuruScreen({super.key});  // konstruktor layar rekap nilai guru

  @override
  State<RekapNilaiGuruScreen> createState() => _RekapNilaiGuruScreenState();  // buat state layar rekap nilai
}

class _RekapNilaiGuruScreenState extends State<RekapNilaiGuruScreen> {  // pengelola state layar rekap nilai
  final _cari = TextEditingController();  // kontroler input pencarian nama siswa
  String _kata = '';  // kata kunci pencarian aktif

  KelasModel? _kelas;  // data kelas wali guru aktif
  List<SiswaKelasModel> _siswa = const [];  // daftar siswa aktif di kelas
  bool _memuat = true;  // penanda proses muat awal berlangsung
  String? _galat;  // pesan kesalahan jika muat gagal

  @override
  void initState() {  // inisialisasi awal saat layar dibuka
    super.initState();
    _muat();  // muat data guru dan daftar siswa
  }

  @override
  void dispose() {  // bersihkan resource saat layar ditutup
    _cari.dispose();  // lepas kontroler input pencarian
    super.dispose();
  }

  /// [tarik] true = penyegaran tarik-layar (tanpa mengganti layar dengan indikator).
  Future<void> _muat({bool tarik = false}) async {  // muat data kelas dan daftar siswa
    if (!tarik) {  // tampilkan loading penuh saat bukan tarik-layar
      setState(() {  // reset status muat dan galat
        _memuat = true;
        _galat = null;
      });
    }
    try {  // jalankan permintaan data ke server
      final h = await Future.wait<dynamic>([  // ambil profil guru dan siswa secara paralel
        GuruService.me(),  // ambil profil guru beserta kelas wali
        DisiplinService.siswa(),  // ambil daftar siswa aktif di kelas
      ]);
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      setState(() {  // simpan data kelas dan siswa ke state
        _kelas = (h[0] as GuruModel).kelas;  // ekstrak kelas dari profil guru
        _siswa = h[1] as List<SiswaKelasModel>;  // simpan daftar siswa hasil API
        _memuat = false;
        _galat = null;
      });
    } catch (e) {  // tangani kegagalan pengambilan data
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      setState(() {  // tampilkan pesan kesalahan di layar
        _galat = pesanDariError(e);  // ubah error menjadi pesan ramah pengguna
        _memuat = false;
      });
    }
  }

  void _buka(SiswaKelasModel s) {  // buka halaman detail rekap nilai siswa
    final kelas = _kelas;  // ambil data kelas aktif sementara
    if (kelas == null) return;  // batal buka jika kelas belum ada
    Navigator.of(context).push(  // navigasi ke layar rincian nilai siswa
      MaterialPageRoute(builder: (_) => DetailRekapNilaiScreen(siswa: s, kelas: kelas)),  // bangun rute layar detail nilai
    );
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama layar
    return Scaffold(  // kerangka utama halaman rekap nilai
      body: LayarBerheader(title: 'Rekap Nilai Per Siswa', builder: _isiLayar),  // header hijau dengan isi layar
    );
  }

  Widget _isiLayar(double tinggiHeader) {  // bangun konten utama di bawah header
    return RefreshIndicator(  // dukung tarik ke bawah untuk muat ulang
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(tarik: true),  // muat ulang data saat ditarik
      child: ListView(  // daftar gulir vertikal untuk konten layar
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
        children: [
          const Text(  // judul bagian daftar pilihan siswa
            'Pilih Siswa',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark),
          ),
          const SizedBox(height: 12),
          _kolomCari(),  // kotak input pencarian nama siswa
          const SizedBox(height: 14),
          _isiDaftar(),  // daftar siswa atau status muat
        ],
      ),
    );
  }

  Widget _kolomCari() {  // bangun kolom input pencarian siswa
    return TextField(  // input teks untuk memfilter nama siswa
      controller: _cari,
      onChanged: (v) => setState(() => _kata = v.trim().toLowerCase()),  // perbarui kata kunci pencarian
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Cari Nama Siswa...',
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.textHint),
        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textDark),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.headerGreen),
        ),
      ),
    );
  }

  Widget _isiDaftar() {  // bangun isi daftar sesuai status data
    if (_memuat) {  // tampilkan indikator muat saat memuat
      return const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator());  // indikator loading di tengah area
    }
    if (_galat != null) {  // tampilkan status gagal jika terjadi error
      return ErrorState(message: _galat!, onRetry: _muat);  // pesan galat beserta tombol coba lagi
    }
    if (_kelas == null) {  // tampilkan info jika guru belum wali kelas
      return const EmptyState(  // status kosong belum ditetapkan wali kelas
        message: 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
        icon: Icons.info_outline,
      );
    }
    if (_siswa.isEmpty) {  // tampilkan info jika kelas belum punya siswa
      return const EmptyState(message: 'Belum ada siswa aktif di kelas ini.');  // pesan daftar siswa kosong
    }
    final tampil = [  // saring siswa berdasarkan kata kunci pencarian
      for (var i = 0; i < _siswa.length; i++)
        if (_kata.isEmpty || _siswa[i].nama.toLowerCase().contains(_kata)) (i, _siswa[i]),  // cocokkan nama dengan kata pencarian
    ];
    if (tampil.isEmpty) {  // tampilkan status kosong jika hasil saring nihil
      return const EmptyState(message: 'Siswa tidak ditemukan.', icon: Icons.search_off);  // pesan hasil pencarian kosong
    }
    return Column(  // susun kartu siswa secara vertikal
      children: [
        for (final t in tampil) _kartuSiswa(t.$2, t.$1),  // bangun kartu tiap siswa terfilter
      ],
    );
  }

  Widget _kartuSiswa(SiswaKelasModel s, int i) {  // bangun kartu satu baris siswa
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(  // wadah kartu dengan sudut melengkung
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        elevation: 0,
        child: InkWell(  // area ketuk menuju detail nilai siswa
          borderRadius: BorderRadius.circular(12),
          onTap: () => _buka(s),  // buka detail nilai siswa terpilih
          child: Container(  // kotak konten kartu berbingkai dan bayangan
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
            ),
            child: Row(  // susun nomor, nama, dan panah sejajar
              children: [
                Container(  // lencana bulat nomor absen siswa
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: AppColors.headerGreen, shape: BoxShape.circle),
                  child: Text(
                    '${s.nomorAbsen ?? i + 1}.',  // pakai nomor absen atau urutan daftar
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(  // ruang nama siswa agar memenuhi baris
                  child: Text(  // tampilkan nama lengkap siswa
                    s.nama,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Detail', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),  // label petunjuk aksi detail
                const Icon(Icons.chevron_right, size: 20, color: AppColors.textDark),  // ikon panah menuju halaman detail
              ],
            ),
          ),
        ),
      ),
    );
  }
}