import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/nilai_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/semester_toggle.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/sub_page_header.dart';

class NilaiSiswaScreen extends StatefulWidget {  // halaman rekap nilai siswa untuk wali
  final bool showBack;  // penanda apakah tombol kembali ditampilkan
  final VoidCallback? onBack;  // aksi khusus saat tombol kembali ditekan
  const NilaiSiswaScreen({super.key, this.showBack = true, this.onBack});  // konstruktor halaman rekap nilai

  @override
  State<NilaiSiswaScreen> createState() => _NilaiSiswaScreenState();  // buat instance state layar nilai
}

class _NilaiSiswaScreenState extends State<NilaiSiswaScreen> {  // pengelola state halaman rekap nilai
  int _tab = 0; // 0 = UH, 1 = ASTS, 2 = ASAS

  static const _tabLabel = ['UH', 'ASTS', 'ASAS'];  // label tab jenis penilaian
  static const double _lebarKolom = 58;  // lebar tetap tiap kolom skor pada tabel

  late Future<NilaiResult> _future = WaliService.nilai();  // permintaan awal rekap nilai dari API
  String? _semester; // null = ikut semester_aktif dari server
  List<NilaiMapel> _data = const []; // nilai pada semester yang dipilih

  void _muatUlang() {  // muat ulang data nilai dari server
    setState(() {  // picu muat ulang melalui FutureBuilder
      _future = WaliService.nilai();  // ambil ulang seluruh data nilai
    });
  }

  Future<void> _segarkan() async {
    final f = WaliService.nilai();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  // Jumlah kolom UH mengikuti data terpanjang
  int get _jumlahUh => _data.fold<int>(  // hitung jumlah kolom UH terbanyak dari semua mapel
        0,
        (maks, m) => m.uh.length > maks ? m.uh.length : maks,  // bandingkan panjang daftar UH tiap mapel
      );

  List<String> get _judulKolom {  // tentukan daftar judul kolom sesuai tab aktif
    switch (_tab) {  // pilih format kolom berdasarkan jenis penilaian
      case 0:
        return List.generate(_jumlahUh, (i) => 'UH-${i + 1}');  // buat judul kolom UH-1 sampai UH-N
      case 1:
        return ['ASTS'];  // satu kolom untuk nilai ASTS
      default:
        return ['ASAS'];  // satu kolom untuk nilai ASAS
    }
  }

  List<int?> _nilaiBaris(NilaiMapel m) {  // ambil daftar skor satu mapel sesuai tab aktif
    switch (_tab) {  // sesuaikan sumber skor dengan jenis ujian
      case 0:
        return List.generate(  // susun skor UH sejajar dengan jumlah kolom
          _jumlahUh,
          (i) => i < m.uh.length ? m.uh[i] : null,  // isi null jika mapel belum punya nilai UH ke-i
        );
      case 1:
        return [m.asts];  // kembalikan nilai tunggal ASTS
      default:
        return [m.asas];  // kembalikan nilai tunggal ASAS
    }
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama halaman rekap nilai
    final tinggi = AppHeader.tinggi(context); // tinggi header gelombang
    return Scaffold(  // kerangka utama layar
      body: Stack(children: [  // tumpuk konten gulir di bawah header tetap
Positioned.fill(child: FutureBuilder<NilaiResult>(  // bangun UI sesuai status pemuatan nilai
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {  // tampilkan indikator saat data dimuat
                  return Padding(padding: EdgeInsets.only(top: tinggi), child: const LoadingIndicator());  // loading dengan jarak dari header
                }
                if (snap.hasError) {  // tampilkan pesan galat jika gagal muat
                  return Padding(
                    padding: EdgeInsets.only(top: tinggi),
                    child: ErrorState(message: pesanDariError(snap.error!), onRetry: _muatUlang),  // widget error dengan tombol coba lagi
                  );
                }
                final hasil = snap.data!;  // ambil data nilai yang berhasil dimuat
                _semester ??= hasil.semesterAktif;  // setel semester awal dari semester aktif
                _data = hasil.items.where((m) => m.semester == _semester).toList();  // saring nilai sesuai semester terpilih

                return RefreshIndicator(
                  color: AppColors.primary,
                  edgeOffset: tinggi,
                  onRefresh: _segarkan,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16, 24 + tinggi, 16, 24),
                    children: [
                      _pilihSemester(hasil.tahunAjaran, hasil.semesterAktif),
                      const SizedBox(height: 18),
                      _tabBar(),
                      const SizedBox(height: 22),
                      if (_data.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Text(
                              'Belum ada nilai.',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                        )
                      else
                        _tabel(),
                    ],
                  ),
                );
              },
            )),
Positioned(top: 0, left: 0, right: 0, child: SubPageHeader(title: 'Rekap Nilai', showBack: widget.showBack, onBack: widget.onBack)),  // header gelombang tetap di atas
]),
    );
  }

  Widget _pilihSemester(String tahunAjaran, String semesterAktif) {  // bangun kontrol pemilih semester
    return SemesterToggle(  // widget toggle semester ganjil atau genap
      tahunAjaran: tahunAjaran,
      semester: _semester ?? semesterAktif,
      semesterAktif: semesterAktif,
      onChanged: (v) => setState(() => _semester = v),  // simpan semester baru dan perbarui tampilan
    );
  }

  Widget _tabBar() {  // bangun deretan tab pemilih jenis nilai
    return Row(  // susun tombol tab secara horizontal
      children: List.generate(_tabLabel.length, (i) {  // buat tombol untuk tiap jenis nilai
        final aktif = _tab == i;  // cek apakah tab ini sedang dipilih
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == _tabLabel.length - 1 ? 0 : 10),
            child: GestureDetector(  // deteksi ketukan untuk ganti tab
              onTap: () => setState(() => _tab = i),  // ubah indeks tab aktif
              child: Container(
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: aktif ? AppColors.headerGreen : AppColors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: aktif ? AppColors.headerGreen : AppColors.primary,
                  ),
                ),
                child: Text(
                  _tabLabel[i],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: aktif ? Colors.white : AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _tabel() {  // bangun tabel nilai per mata pelajaran
    final judul = _judulKolom;  // ambil daftar header kolom sesuai tab

    return Container(  // wadah tabel berwarna putih dengan bayangan
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(  // potong sudut isi tabel mengikuti lengkungan
        borderRadius: BorderRadius.circular(10),
        child: Column(
          children: [
            // Baris judul kolom
            Container(  // baris header nama kolom tabel
              color: const Color(0xFFF3EFE3),
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: Text(
                        'Mata Pelajaran',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                  ...judul.map(  // render tiap header kolom skor
                    (j) => SizedBox(
                      width: _lebarKolom,
                      child: Text(
                        j,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Baris mata pelajaran
            ..._data.map((m) {  // render satu baris untuk setiap mata pelajaran
              final nilai = _nilaiBaris(m);  // ambil deretan skor baris ini
              return IntrinsicHeight(  // samakan tinggi sel nama mapel dan skor
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFEEF0F4)),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 16, 8, 16),
                          child: Text(  // tampilkan nama mata pelajaran
                            m.mapel,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ),
                      ...nilai.map(  // render tiap sel kolom nilai
                        (n) => Container(
                          width: _lebarKolom,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            border: Border(
                              left: BorderSide(color: Color(0xFFEEF0F4)),
                            ),
                          ),
                          child: Text(
                            n?.toString() ?? '-',  // tampilkan tanda hubung jika nilai kosong
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: n == null
                                  ? AppColors.textMuted
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}