import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/guru_menu_card.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/siswa_data_card.dart';
import 'package:si_kesa/widgets/siswa_header.dart';

/// Beranda Wali Murid. Hanya membaca: tiga pintasan (Absen, Nilai, Kedisiplinan) dan data diri anak.
/// Tata letak mengikuti Beranda Guru (header di depan, isi tergulir di belakang gelombang).
class SiswaDashboardScreen extends StatefulWidget {  // halaman beranda utama untuk wali murid
  /// Pindah tab pada SiswaMainScreen (1 Nilai, 2 Absen, 3 Disiplin).
  final ValueChanged<int> onBukaTab;  // callback untuk pindah ke tab tertentu
  const SiswaDashboardScreen({super.key, required this.onBukaTab});  // konstruktor halaman beranda wali

  @override
  State<SiswaDashboardScreen> createState() => _SiswaDashboardScreenState();  // buat instance state beranda wali
}

class _MenuSiswa {  // model item pintasan menu akses cepat
  final String judul;  // judul utama kartu menu
  final String subjudul;  // deskripsi singkat fungsi menu
  final IconData ikon;  // ikon representasi menu
  final Color warna;  // warna aksen kartu menu
  final int tab; // indeks tab di SiswaMainScreen

  const _MenuSiswa(this.judul, this.subjudul, this.ikon, this.warna, this.tab);  // konstruktor data menu pintasan
}

class _SiswaDashboardScreenState extends State<SiswaDashboardScreen> {  // pengelola state halaman beranda wali
  static const _menu = [  // daftar menu akses cepat pada beranda
    _MenuSiswa('Riwayat Absen', 'Lihat Riwayat Kehadiran', Icons.calendar_month, AppColors.accentOrange, 2),  // pintasan ke tab absensi
    _MenuSiswa('Rekap Nilai', 'Lihat Rekap Nilai', Icons.note_add, AppColors.accentBlue, 1),  // pintasan ke tab nilai
    _MenuSiswa('Rekap Kedisiplinan', 'Lihat Rekap Kedisiplinan Siswa', Icons.assignment, AppColors.accentRed, 3),  // pintasan ke tab disiplin
  ];

  late Future<SiswaModel> _profil = WaliService.profil();  // muat data profil siswa pertama kali

  /// Muat ulang data anak (tarik layar ke bawah, atau tombol Coba Lagi).
  Future<void> _muat() async {  // muat ulang profil siswa secara paksa dari API
    setState(() {  // picu build ulang dengan permintaan baru
      _profil = WaliService.profil(refresh: true);  // ambil data terbaru tanpa cache
    });
    try {  // tunggu proses muat agar indikator refresh selesai tepat waktu
      await _profil;  // selesaikan permintaan profil
    } catch (_) {  // abaikan exception agar refresh indicator tetap berhenti
      // Kegagalan tampil lewat ErrorState; RefreshIndicator cukup berhenti berputar.
    }
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama beranda wali
    final tinggiHeader = AppHeader.tinggi(context);  // hitung tinggi header gelombang

    return Scaffold(  // kerangka utama halaman beranda
      body: Stack(  // tumpuk konten gulir di belakang header
        children: [
          // Isi yang digulir, berada di belakang header.
          Positioned.fill(  // isi penuh area layar untuk konten gulir
            child: RefreshIndicator(  // dukung tarik ke bawah untuk muat ulang
              color: AppColors.primary,
              edgeOffset: tinggiHeader,
              onRefresh: _muat,
              child: SingleChildScrollView(  // wadah gulir vertikal utama
                physics: const AlwaysScrollableScrollPhysics(),  // pastikan tetap bisa ditarik walau konten pendek
                padding: EdgeInsets.fromLTRB(16, tinggiHeader + 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(  // judul bagian akses cepat
                      'Akses Cepat',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < _menu.length; i += 2) ...[  // susun kartu menu dua kolom per baris
                      if (i > 0) const SizedBox(height: 12),
                      IntrinsicHeight(  // samakan tinggi dua kartu dalam satu baris
                        child: Row(  // baris pasangan kartu menu
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _kartu(_menu[i])),  // kartu menu kolom kiri
                            const SizedBox(width: 12),
                            // Jumlah menu ganjil: kolom kanan baris terakhir dibiarkan kosong.
                            Expanded(
                              child: i + 1 < _menu.length  // cek apakah masih ada menu di kolom kanan
                                  ? _kartu(_menu[i + 1])  // tampilkan kartu menu kedua
                                  : const SizedBox.shrink(),  // biarkan kosong jika jumlah menu ganjil
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FutureBuilder<SiswaModel>(  // tampilkan kartu data diri anak sesuai status muat
                      future: _profil,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {  // tampilkan loading selama data dimuat
                          return const SizedBox(height: 160, child: LoadingIndicator());  // indikator muat setinggi kartu
                        }
                        if (snap.hasError) {  // tampilkan pesan gagal jika permintaan error
                          return ErrorState(message: pesanDariError(snap.error!), onRetry: _muat);  // widget galat dengan tombol coba lagi
                        }
                        final s = snap.data!;  // ambil objek data siswa
                        return SiswaDataCard(  // kartu ringkasan identitas siswa
                          nama: s.nama,
                          kelas: s.namaKelas,
                          nisn: s.nisn,
                          status: 'Aktif',
                          waliKelas: s.namaWaliKelas,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Header tetap di atas, tidak ikut tergulir.
          const Positioned(top: 0, left: 0, right: 0, child: SiswaHeader()),  // header profil wali tetap di atas
        ],
      ),
    );
  }

  Widget _kartu(_MenuSiswa m) => GuruMenuCard(  // bangun kartu pintasan menu
        title: m.judul,
        subtitle: m.subjudul,
        icon: m.ikon,
        color: m.warna,
        onTap: () => widget.onBukaTab(m.tab),  // pindah ke tab tujuan saat kartu ditekan
      );
}