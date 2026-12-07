import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/app_header.dart';

class SubPageHeader extends StatelessWidget {  // header untuk sub-halaman dengan judul dan tombol kembali
  final String title;  // judul halaman yang ditampilkan di header
  final bool showBack;  // penentu apakah tombol kembali ditampilkan
  final VoidCallback? onBack;  // aksi kustom saat tombol kembali ditekan

  const SubPageHeader({  // konstruktor header sub-halaman
    super.key,
    required this.title,
    this.showBack = true,
    this.onBack,
  });

  /// Ada halaman sebelumnya: mundur satu halaman.
  /// Halaman utama sebuah tab: sama dengan tombol kembali HP (pindah ke Home).
  static void _kembali(BuildContext context) {  // logika navigasi mundur bawaan header
    final nav = Navigator.of(context);  // ambil navigator terdekat dari context
    if (nav.canPop()) {  // cek apakah masih ada halaman sebelumnya di tumpukan
      nav.pop();  // tutup halaman saat ini dan kembali ke sebelumnya
      return;
    }
    Navigator.of(context, rootNavigator: true).maybePop();  // serahkan ke navigator root jika di halaman utama tab
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan header sub-halaman
    return AppHeader(  // gunakan kerangka header standar aplikasi
      left: Padding(
        padding: const EdgeInsets.only(top: 10), // naikkan angka = judul & panah makin turun
        child: SizedBox(
          height: 56,
          child: Row(  // sejajarkan tombol panah kembali dan judul halaman
            children: [
              if (showBack)  // tampilkan tombol kembali hanya jika diaktifkan
                GestureDetector(  // deteksi sentuhan tombol panah kembali
                  behavior: HitTestBehavior.opaque,
                  onTap: onBack ?? () => _kembali(context),  // jalankan aksi kustom atau kembali bawaan
                  child: const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Icon(  // ikon panah kiri untuk kembali
                      Icons.chevron_left,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              Expanded(
                child: Text(  // teks judul sub-halaman
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}