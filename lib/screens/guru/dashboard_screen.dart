import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/utils/ui_helper.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/guru_header.dart';
import 'package:si_kesa/widgets/guru_jadwal_hari_ini_card.dart';
import 'package:si_kesa/widgets/guru_menu_card.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/screens/guru/disiplin/form_screen.dart';
import 'package:si_kesa/screens/guru/disiplin/rekap_screen.dart';
import 'package:si_kesa/screens/guru/piket/piket_screen.dart';
import 'package:si_kesa/screens/guru/absensi/riwayat_screen.dart';
import 'package:si_kesa/screens/guru/nilai/input_nilai_screen.dart';
import 'package:si_kesa/screens/guru/nilai/rekap_seluruh_siswa_screen.dart';
import 'package:si_kesa/screens/guru/jadwal/jadwal_hari_ini_screen.dart';
import 'package:si_kesa/widgets/guru_shell_scope.dart';

/// Beranda Guru. Memanggil GET /api/guru/me (Dokumen 02 bagian 2.4):
/// - kelas terisi  : menu Akses Cepat dan jadwal hari ini
/// - kelas = null  : pesan "belum ditetapkan sebagai wali kelas", semua menu dimatikan, tanpa crash
/// - memuat/gagal  : indikator / pesan + tombol Coba Lagi
/// 401 ditangani global di ApiClient (hapus token, kembali ke Login).
class GuruDashboardScreen extends StatefulWidget {  // halaman beranda utama guru
  const GuruDashboardScreen({super.key});  // konstruktor beranda guru

  @override
  State<GuruDashboardScreen> createState() => _GuruDashboardScreenState();  // buat state beranda guru
}

class _MenuGuru {  // model item menu akses cepat guru
  final String judul;  // judul utama kartu menu
  final String subjudul;  // keterangan singkat kartu menu
  final IconData ikon;  // ikon representasi menu
  final Color warna;  // warna aksen kartu menu

  const _MenuGuru(this.judul, this.subjudul, this.ikon, this.warna);  // konstruktor data item menu
}

class _GuruDashboardScreenState extends State<GuruDashboardScreen> {  // pengelola state beranda guru
  static const _menu = [  // daftar tetap menu akses cepat guru
    _MenuGuru('Absensi Harian', 'Lihat & Lakukan absensi', Icons.person, AppColors.accentBlue),
    _MenuGuru('Riwayat Absen', 'Lihat Riwayat Kehadiran', Icons.calendar_month, AppColors.accentOrange),
    _MenuGuru('Input Nilai', 'Masukan Nilai Siswa', Icons.assignment_turned_in, AppColors.accentOrange),
    _MenuGuru('Rekap Nilai', 'Lihat Rekap Nilai', Icons.note_add, AppColors.accentBlue),
    _MenuGuru('Jadwal Mengajar', 'Lihat Jadwal Pelajaran', Icons.groups, AppColors.accentBlue),
    _MenuGuru('Jadwal Piket', 'Lihat Jadwal Piket', Icons.cleaning_services, AppColors.accentOrange),
    _MenuGuru('Kedisiplinan', 'Lihat Kedisiplinan Siswa', Icons.gavel, AppColors.accentRed),
    _MenuGuru('Rekap Kedisiplinan', 'Lihat Rekap', Icons.assignment, AppColors.accentBlue),
  ];

  late Future<GuruModel> _guru = GuruService.me();  // permintaan data profil dan kelas guru
  int _versi = 0; // naik tiap penyegaran agar kartu jadwal memuat ulang datanya

  /// Muat ulang semua (tarik layar ke bawah, atau tombol Coba Lagi).
  Future<void> _muat() async {  // muat ulang data guru dan jadwal
    setState(() {  // perbarui future dan versi untuk refresh
      _guru = GuruService.me();  // ambil ulang data guru dari API
      _versi++;  // naikkan versi agar kartu jadwal segar ulang
    });
    try {  // tunggu proses pemuatan selesai
      await _guru;  // pastikan future selesai sebelum indikator berhenti
    } catch (_) {  // tangkap error agar refresh tidak melempar eksepsi
      // Kegagalan sudah tampil lewat ErrorState; RefreshIndicator cukup berhenti berputar.
    }
  }

  // TODO: ganti dengan Navigator.push ke layar fitur bila sudah dibuat.
        void _buka(String nama) {  // arahkan navigasi sesuai nama menu dipilih
    if (nama == 'Jadwal Mengajar') {  // buka tab jadwal mengajar
      GuruShellScope.pindahTab(context, 1); // tab Jadwal
      return;
    }
    if (nama == 'Jadwal') {  // buka halaman jadwal lengkap hari ini
      // Tombol "Lihat Semua" pada kartu Jadwal Hari Ini di Beranda.
      Navigator.of(context).push(  // dorong layar jadwal hari ini ke stack
        MaterialPageRoute(builder: (_) => const JadwalHariIniGuruScreen()),  // rute menuju layar jadwal hari ini
      );
      return;
    }
    if (nama == 'Rekap Nilai') {  // buka halaman rekap nilai seluruh siswa
      Navigator.of(context).push(  // dorong layar rekap nilai ke stack
        MaterialPageRoute(builder: (_) => const RekapSeluruhSiswaScreen()),  // rute menuju layar rekap nilai
      );
      return;
    }
          if (nama == 'Input Nilai') {  // buka halaman input nilai siswa
      Navigator.of(context).push(  // dorong layar input nilai ke stack
        MaterialPageRoute(builder: (_) => const InputNilaiGuruScreen()),  // rute menuju layar input nilai
      );
      return;
    }
    if (nama == 'Absensi Harian') {  // buka tab absensi harian
      GuruShellScope.pindahTab(context, 2); // tab Absen
      return;
    }
       if (nama == 'Riwayat Absen') {  // buka halaman riwayat absensi siswa
     Navigator.of(context).push(  // dorong layar riwayat absen ke stack
       MaterialPageRoute(builder: (_) => const RiwayatAbsenGuruScreen()),  // rute menuju layar riwayat absen
     );
     return;
   }
    if (nama == 'Kedisiplinan') {  // buka halaman form catatan kedisiplinan
      Navigator.of(context).push(  // dorong layar kedisiplinan ke stack
        MaterialPageRoute(builder: (_) => const DisiplinGuruScreen()),  // rute menuju layar input disiplin
      );
      return;
    }
    if (nama == 'Rekap Kedisiplinan') {  // buka halaman rekap kedisiplinan siswa
      Navigator.of(context).push(  // dorong layar rekap disiplin ke stack
        MaterialPageRoute(builder: (_) => const RekapDisiplinGuruScreen()),  // rute menuju layar rekap disiplin
      );
      return;
    }
    if (nama == 'Jadwal Piket') {  // buka halaman jadwal piket kelas
      Navigator.of(context).push(  // dorong layar piket ke stack
        MaterialPageRoute(builder: (_) => const PiketGuruScreen()),  // rute menuju layar jadwal piket
      );
      return;
    }
    tampilkanBelumTersedia(context, nama);  // tampilkan info jika fitur belum tersedia
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama beranda guru
    final tinggiHeader = AppHeader.tinggi(context);  // hitung tinggi header untuk ruang atas konten

    return Scaffold(  // kerangka utama layar beranda guru
      body: Stack(  // tumpuk konten gulir dengan header melayang
        children: [
          // Isi yang digulir, berada di belakang header.
          Positioned.fill(
            child: RefreshIndicator(  // fitur tarik ke bawah untuk muat ulang
              color: AppColors.primary,
              edgeOffset: tinggiHeader,
              onRefresh: _muat,  // jalankan fungsi muat ulang saat ditarik
              child: LayoutBuilder(  // baca ukuran area tersedia untuk posisi tengah
                builder: (context, box) {
                  // Tinggi area kosong di bawah header, dipakai agar loading/error tepat di tengah.
                  final tinggiTengah = box.maxHeight - tinggiHeader - 20 - 24;  // hitung tinggi area tengah di bawah header
                  return SingleChildScrollView(  // area konten beranda yang dapat digulir
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16, tinggiHeader + 20, 16, 24),
                    child: FutureBuilder<GuruModel>(  // bangun UI sesuai status permintaan data guru
                      future: _guru,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {  // tampilkan indikator saat data masih dimuat
                          return SizedBox(
                            height: tinggiTengah,
                            child: const LoadingIndicator(),  // komponen animasi sedang memuat
                          );
                        }
                        if (snap.hasError) {  // tampilkan pesan galat jika permintaan gagal
                          return SizedBox(
                            height: tinggiTengah,
                            child: ErrorState(message: pesanDariError(snap.error!), onRetry: _muat),  // tampilan error dengan tombol coba lagi
                          );
                        }
                        return _isi(snap.data!);  // tampilkan konten beranda saat data siap
                      },
                    ),
                  );
                },
              ),
            ),
          ),
          // Header tetap di atas, tidak ikut tergulir.
          const Positioned(top: 0, left: 0, right: 0, child: GuruHeader()),  // header guru tetap menempel di atas
        ],
      ),
    );
  }

  Widget _isi(GuruModel guru) {  // bangun isi beranda berdasarkan data guru
    final aktif = guru.adaKelas;  // cek apakah guru sudah memiliki kelas binaan
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!aktif) ...[  // tampilkan peringatan jika belum jadi wali kelas
          const _PesanBelumWaliKelas(),  // banner pemberitahuan belum punya kelas
          const SizedBox(height: 20),
        ],
        const Text(  // judul bagian menu akses cepat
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
          IntrinsicHeight(  // samakan tinggi kedua kartu dalam satu baris
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _kartu(_menu[i], aktif)),  // kartu menu kolom kiri
                const SizedBox(width: 12),
                Expanded(child: _kartu(_menu[i + 1], aktif)),  // kartu menu kolom kanan
              ],
            ),
          ),
        ],
        if (aktif) ...[  // tampilkan kartu jadwal hanya jika punya kelas
          const SizedBox(height: 20),
          GuruJadwalHariIniCard(  // kartu ringkasan jadwal mengajar hari ini
            key: ValueKey('jadwal$_versi'),  // kunci unik agar kartu ikut segar saat refresh
            semester: guru.kelas!.semester,
            namaKelas: guru.kelas!.nama,
            onLihatSemua: () => _buka('Jadwal'),  // buka detail seluruh jadwal hari ini
            onTapJudul: () => _buka('Jadwal Mengajar'),  // pindah ke tab jadwal mengajar
          ),
        ],
      ],
    );
  }

  Widget _kartu(_MenuGuru m, bool aktif) => GuruMenuCard(  // bangun satu kartu menu akses cepat
        title: m.judul,
        subtitle: m.subjudul,
        icon: m.ikon,
        color: m.warna,
        onTap: aktif ? () => _buka(m.judul) : null, // belum jadi wali kelas: semua menu mati
      );
}

class _PesanBelumWaliKelas extends StatelessWidget {  // widget kotak peringatan belum jadi wali kelas
  const _PesanBelumWaliKelas();  // konstruktor widget peringatan wali kelas

  @override
  Widget build(BuildContext context) {  // bangun tampilan kotak peringatan
    return Container(  // wadah kotak peringatan berbingkai oranye
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accentOrange),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.accentOrange),  // ikon informasi peringatan
          SizedBox(width: 10),
          Expanded(
            child: Text(  // pesan arahan menghubungi admin
              'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
              style: TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}