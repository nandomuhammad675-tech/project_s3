import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Potongan gelombang di bagian bawah header.
class WaveClipper extends CustomClipper<Path> {  // pemotong bentuk gelombang bagian bawah header
  @override
  Path getClip(Size size) {  // bentuk jalur kurva gelombang berdasarkan ukuran
    final path = Path()..lineTo(0, size.height - 24);  // mulai garis dari kiri atas ke kiri bawah
    path.quadraticBezierTo(  // buat lengkungan gelombang pertama sisi kiri
      size.width * 0.25, size.height,
      size.width * 0.5, size.height - 14,
    );
    path.quadraticBezierTo(  // buat lengkungan gelombang kedua sisi kanan
      size.width * 0.78, size.height - 32,
      size.width, size.height - 10,
    );
    path.lineTo(size.width, 0);  // tarik garis ke sudut kanan atas
    path.close();  // tutup jalur membentuk bidang tertutup
    return path;  // kembalikan jalur potongan gelombang
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;  // tidak perlu potong ulang karena bentuk statis
}

/// Header induk: SEMUA ukuran header diatur di sini saja.
class AppHeader extends StatelessWidget {  // widget header utama bergelombang dengan logo sekolah
  /// Isi bagian kiri (judul, tombol kembali, dll).
  final Widget left;  // konten di sisi kiri header

  const AppHeader({super.key, required this.left});  // konstruktor header utama

  // ===== Atur ukuran header di sini (berlaku untuk semua layar) =====
  static const double _tinggiHijau = 104;  // tinggi dasar lapisan hijau header
  static const double _tebalGaris = 8;  // ketebalan garis aksen emas di bawah
  static const double _tinggiLogo = 60;  // tinggi tampilan logo sekolah
  static const String _logo = 'assets/images/logo_sekolah.png';  // path aset gambar logo sekolah
  static double tinggi(BuildContext context) =>  // hitung total tinggi header termasuk status bar
      _tinggiHijau + _tebalGaris + MediaQuery.of(context).padding.top;
  // ===================================================================

  @override
  Widget build(BuildContext context) {  // bangun tampilan tumpukan lapisan header
    final top = MediaQuery.of(context).padding.top;  // ambil tinggi padding status bar perangkat

    return Stack(  // tumpuk lapisan emas di belakang lapisan hijau
      children: [
        // Lapisan emas di belakang (garis gelombang tipis)
        ClipPath(  // potong lapisan latar emas berbentuk gelombang
          clipper: WaveClipper(),
          child: Container(
            height: _tinggiHijau + _tebalGaris + top,
            color: const Color(0xFFB5A55A),
          ),
        ),
        // Lapisan hijau olive di depan
        ClipPath(  // potong lapisan utama hijau berbentuk gelombang
          clipper: WaveClipper(),
          child: Container(
            height: _tinggiHijau + top,
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, top + 6, 16, 0),
            color: AppColors.headerGreen,
            child: Row(  // susun konten kiri dan logo sejajar horizontal
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: left),  // isi ruang kiri dengan judul atau tombol
                Padding(
                  padding: const EdgeInsets.only(top: 8), // naikkan angka = logo makin turun
                  child: Image.asset(  // tampilkan gambar logo sekolah di sisi kanan
                    _logo,
                    height: _tinggiLogo,
                    cacheHeight: (_tinggiLogo * 3).toInt(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}