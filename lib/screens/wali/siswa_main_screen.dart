import 'package:flutter/material.dart';
import 'package:si_kesa/screens/wali/absensi_screen.dart';
import 'package:si_kesa/screens/wali/dashboard_screen.dart';
import 'package:si_kesa/screens/wali/disiplin_screen.dart';
import 'package:si_kesa/screens/wali/nilai_screen.dart';
import 'package:si_kesa/screens/wali/profil_siswa_screen.dart';
import 'package:si_kesa/widgets/siswa_bottom_nav.dart';

/// Cangkang Wali Murid: semua halaman utama ada di sini sehingga
/// bottom nav (footer) selalu tampil. Urutan: Home, Nilai, Absen, Disiplin, Profil.
class SiswaMainScreen extends StatefulWidget {  // cangkang utama navigasi tab untuk wali murid
  const SiswaMainScreen({super.key});  // konstruktor layar utama wali

  @override
  State<SiswaMainScreen> createState() => _SiswaMainScreenState();  // buat instance state navigasi utama
}

class _SiswaMainScreenState extends State<SiswaMainScreen> {  // pengelola state perpindahan tab wali
  int _index = 0;  // indeks tab halaman yang sedang aktif
  final Set<int> _dibuka = {0}; // tab dimuat saat pertama dibuka

  Widget _halaman(int i) {  // bangun widget halaman sesuai indeks tab
    if (!_dibuka.contains(i)) return const SizedBox.shrink();  // tunda pembuatan halaman sebelum tab dibuka
    switch (i) {  // pilih halaman berdasarkan indeks navigasi
      case 0:
        return SiswaDashboardScreen(onBukaTab: _pindah);  // halaman beranda dengan pintasan pindah tab
      case 1:
        return NilaiSiswaScreen(onBack: () => _pindah(0));  // halaman nilai kembali ke beranda
      case 2:
        return AbsensiSiswaScreen(onBack: () => _pindah(0));  // halaman absensi kembali ke beranda
      case 3:
        return DisiplinSiswaScreen(onBack: () => _pindah(0));  // halaman disiplin kembali ke beranda
      default:
        return ProfilSiswaScreen(onBack: () => _pindah(0));  // halaman profil kembali ke beranda
    }
  }

  void _pindah(int i) => setState(() {  // pindah ke tab tujuan dan tandai sudah dibuka
        _dibuka.add(i);  // catat tab agar mulai dimuat
        _index = i;  // ubah tab aktif saat ini
      });

  @override
  Widget build(BuildContext context) {  // bangun kerangka navigasi bawah dan isi tab
    return PopScope(  // atur perilaku tombol kembali sistem
      canPop: _index == 0,  // izinkan keluar hanya saat berada di tab Home
      // Tombol kembali HP: dari tab lain ke Home dulu
      onPopInvokedWithResult: (didPop, _) {  // tangani saat tombol kembali dicegat
        if (!didPop) _pindah(0);  // arahkan kembali ke tab beranda
      },
      child: Scaffold(  // kerangka utama layar navigasi wali
        body: IndexedStack(  // pertahankan state tiap tab yang sudah dibuka
          index: _index,
          children: List.generate(5, _halaman),  // sediakan lima slot halaman sesuai menu
        ),
        bottomNavigationBar: SiswaBottomNav(  // bilah navigasi bawah lima tab
          currentIndex: _index,
          onTap: _pindah,
        ),
      ),
    );
  }
}