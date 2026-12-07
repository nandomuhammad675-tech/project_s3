import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/sub_page_header.dart';

/// Kerangka layar dengan header gelombang, mengikuti pola Beranda Guru:
/// isi (yang digulir) ada di belakang, header tetap di depan, jadi tidak ada garis potong putih
/// di bawah gelombang. [builder] menerima tinggi header; isi wajib memberi padding atas sebesar itu.
class LayarBerheader extends StatelessWidget {  // kerangka layar dengan header gelombang mengambang
  final String title;  // judul halaman yang ditampilkan di header
  final bool showBack;  // penanda apakah tombol kembali ditampilkan
  final Widget Function(double tinggiHeader) builder;  // pembangun isi halaman dengan parameter tinggi header

  const LayarBerheader({  // konstruktor kerangka layar berheader
    super.key,
    required this.title,
    required this.builder,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {  // bangun tumpukan isi halaman dan header
    final tinggiHeader = AppHeader.tinggi(context);  // hitung tinggi total header untuk ruang atas isi
    return Stack(  // tumpuk konten di belakang dan header di depan
      children: [
        Positioned.fill(child: builder(tinggiHeader)),  // bangun konten utama memenuhi seluruh area layar
        Positioned(  // sematkan header tetap menempel di sisi atas
          top: 0,
          left: 0,
          right: 0,
          child: SubPageHeader(title: title, showBack: showBack),  // tampilkan header sub-halaman di lapisan teratas
        ),
      ],
    );
  }
}