import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/guru/nilai/rekap_nilai_screen.dart';
import 'package:si_kesa/screens/guru/nilai/rekap_per_mapel_screen.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';

/// Rekap Seluruh Siswa: pilih jenis rekap.
/// Rekap Per Mapel (semua siswa, satu mapel) atau Rekap Satu Siswa (pilih siswa, lihat semua mapel).
class RekapSeluruhSiswaScreen extends StatelessWidget {  // layar menu pilihan jenis rekap nilai
  const RekapSeluruhSiswaScreen({super.key});  // konstruktor layar pilihan rekap

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama layar
    return Scaffold(  // kerangka utama halaman pilih rekap
      body: LayarBerheader(title: 'Rekap Seluruh Siswa', builder: (tinggi) => _isi(context, tinggi)),  // header hijau dengan daftar menu rekap
    );
  }

  Widget _isi(BuildContext context, double tinggiHeader) {  // bangun daftar pilihan jenis rekap
    return ListView(  // daftar gulir untuk kartu pilihan menu
      padding: EdgeInsets.fromLTRB(16, tinggiHeader + 20, 16, 24),
      children: [
        const Text(  // judul bagian pilihan jenis rekap
          'Pilih Jenis Rekap',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.headerGreen),
        ),
        const SizedBox(height: 12),
        _kartu(  // kartu menu menuju rekap per mapel
          context,
          ikon: Icons.library_books_outlined,
          judul: 'Rekap Per Mapel',
          keterangan: 'Rekap Berdasarkan Mapel',
          tujuan: const RekapPerMapelScreen(),  // halaman tujuan rekap per mapel
        ),
        const SizedBox(height: 12),
        _kartu(  // kartu menu menuju rekap per siswa
          context,
          ikon: Icons.person,
          judul: 'Rekap Satu Siswa',
          keterangan: 'Satu Siswa, Semua Mapel',
          tujuan: const RekapNilaiGuruScreen(),  // halaman tujuan rekap satu siswa
        ),
      ],
    );
  }

  Widget _kartu(  // bangun kartu menu pilihan rekap
    BuildContext context, {
    required IconData ikon,
    required String judul,
    required String keterangan,
    required Widget tujuan,
  }) {
    return Material(  // wadah kartu berlatar putih melengkung
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(  // area ketuk untuk membuka halaman tujuan
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => tujuan)),  // navigasi ke layar rekap terpilih
        child: Container(  // kotak isi kartu berbingkai dan bayangan
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Row(  // susun ikon, teks, dan panah sejajar
            children: [
              Container(  // wadah bulat hijau untuk ikon menu
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: AppColors.headerGreen, shape: BoxShape.circle),
                child: Icon(ikon, color: Colors.white, size: 32),  // tampilkan ikon jenis rekap
              ),
              const SizedBox(width: 14),
              Expanded(  // area teks judul dan keterangan menu
                child: Column(  // susun judul dan keterangan vertikal
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(  // judul utama kartu menu rekap
                      judul,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(  // keterangan singkat isi menu rekap
                      keterangan,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.headerGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textDark),  // ikon panah menuju halaman tujuan
            ],
          ),
        ),
      ),
    );
  }
}