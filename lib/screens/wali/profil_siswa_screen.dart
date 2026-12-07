import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/dialog_keluar.dart';
import 'package:si_kesa/widgets/sub_page_header.dart';

class ProfilSiswaScreen extends StatefulWidget {  // halaman profil akun siswa untuk wali
  final bool showBack;  // penanda apakah tombol kembali ditampilkan
  final VoidCallback? onBack;  // aksi khusus saat tombol kembali ditekan
  const ProfilSiswaScreen({super.key, this.showBack = true, this.onBack});  // konstruktor halaman profil siswa

  @override
  State<ProfilSiswaScreen> createState() => _ProfilSiswaScreenState();  // buat instance state layar profil
}

class _ProfilSiswaScreenState extends State<ProfilSiswaScreen> {  // pengelola state halaman profil siswa
  late Future<SiswaModel> _profil = WaliService.profil();  // permintaan awal data profil siswa
  bool _tampilSandi = false;  // status tampil atau tersembunyi untuk kata sandi

  void _muatUlang() {  // muat ulang profil siswa secara paksa dari API
    setState(() {  // picu build ulang dengan data terbaru
      _profil = WaliService.profil(refresh: true);  // ambil profil terbaru tanpa cache
    });
  }

  Future<void> _keluar() async {  // proses keluar akun setelah konfirmasi pengguna
    // Konfirmasi dulu (sesuai dokumen)
    final yakin = await tampilkanDialogKeluar(context);  // tampilkan dialog konfirmasi keluar

    if (yakin != true) return;  // batalkan jika pengguna tidak menyetujui
    await AuthService.keluar(); // hapus token tersimpan
    if (!mounted) return;  // hentikan jika widget sudah tidak aktif
    Navigator.of(context).pushAndRemoveUntil(  // arahkan ke layar login dan hapus riwayat rute
      MaterialPageRoute(builder: (_) => const LoginScreen()),  // tujuan halaman masuk akun
      (route) => false,  // hapus seluruh halaman sebelumnya dari stack
    );
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama halaman profil akun
    final tinggi = AppHeader.tinggi(context); // tinggi header gelombang
    return Scaffold(  // kerangka utama layar
      body: Column(  // susun area konten di atas dan tombol keluar di bawah
        children: [
          Expanded(child: Stack(children: [  // isi ruang tersisa dengan konten dan header
Positioned.fill(child: FutureBuilder<SiswaModel>(  // bangun UI sesuai status pemuatan profil
              future: _profil,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {  // tampilkan loading selama profil dimuat
                  return Padding(padding: EdgeInsets.only(top: tinggi), child: const LoadingIndicator());  // indikator muat dengan jarak dari header
                }
                if (snap.hasError) {  // tampilkan galat jika permintaan profil gagal
                  return Padding(
                    padding: EdgeInsets.only(top: tinggi),
                    child: ErrorState(message: pesanDariError(snap.error!), onRetry: _muatUlang),  // widget galat dengan tombol coba lagi
                  );
                }
                final s = snap.data!;  // ambil data profil siswa
                return SingleChildScrollView(  // wadah gulir vertikal untuk detail profil
                  padding: EdgeInsets.fromLTRB(24, 28 + tinggi, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: _avatar()),  // tampilkan ikon avatar di tengah
                      const SizedBox(height: 12),
                      Center(
                        child: Text(  // tampilkan nama lengkap siswa
                          s.nama,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textHint,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      _label('NISN'),  // label kolom NISN
                      _kolom(s.nisn),  // nilai NISN siswa
                      const SizedBox(height: 14),
                      _label('Kelas'),  // label kolom kelas
                      _kolom(s.namaKelas),  // nama kelas siswa
                      const SizedBox(height: 14),
                      _label('Kata Sandi'),  // label kolom kata sandi
                      // Kata sandi tampilan = NISN (keputusan sekolah; bukan password tersimpan di server)
                      _kolom(  // kotak tampilan kata sandi dengan tombol mata
                        _tampilSandi ? s.nisn : '*' * s.nisn.length,  // tampilkan asli atau samarkan dengan bintang
                        akhir: IconButton(  // tombol ganti visibilitas kata sandi
                          icon: Icon(
                            _tampilSandi
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textDark,
                          ),
                          onPressed: () =>  // balik status tampil kata sandi saat ditekan
                              setState(() => _tampilSandi = !_tampilSandi),  // perbarui tampilan kata sandi
                        ),
                      ),
                    ],
                  ),
                );
              },
            )),
Positioned(top: 0, left: 0, right: 0, child: SubPageHeader(title: 'Profil Akun', showBack: widget.showBack, onBack: widget.onBack)),  // header gelombang tetap di atas
])),
          // Tombol Keluar Akun menempel di bawah (tetap tersedia walau data gagal dimuat)
          SafeArea(  // jaga jarak tombol dari area navigasi bawah
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(  // tombol merah untuk keluar dari akun
                  onPressed: _keluar,  // panggil fungsi konfirmasi keluar saat ditekan
                  icon: const Icon(Icons.logout, size: 20),
                  label: const Text(
                    'Keluar Akun',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF0000),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {  // bangun avatar lingkaran hijau dengan ikon orang
    return Container(
      width: 96,
      height: 96,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFDADADA),
        shape: BoxShape.circle,
      ),
      child: Container(
        width: 74,
        height: 74,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFF3F7F2A),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.person_outline, size: 48, color: Colors.white),
      ),
    );
  }

  Widget _label(String text) {  // bangun teks label di atas kotak isian
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _kolom(String isi, {Widget? akhir}) {  // bangun kotak baca-saja untuk satu informasi
    return Container(
      height: 46,
      padding: const EdgeInsets.only(left: 14, right: 4),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isi,
              style: const TextStyle(fontSize: 13, color: AppColors.textHint),
            ),
          ),
          ?akhir,  // sisipkan widget tambahan di kanan jika ada
        ],
      ),
    );
  }
}