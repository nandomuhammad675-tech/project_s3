import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Pemilih semester Ganjil/Genap (dipakai Rekap Nilai dan Riwayat Absen).
/// [semesterAktif] diberi penanda "Berjalan".
class SemesterToggle extends StatelessWidget {  // kartu pemilih semester Ganjil atau Genap
  final String tahunAjaran;  // label tahun ajaran yang ditampilkan di atas toggle
  final String semester; // 'ganjil' | 'genap'
  final String? semesterAktif;  // semester yang sedang berjalan untuk penanda label
  final ValueChanged<String> onChanged;  // callback saat pengguna memilih semester lain

  const SemesterToggle({  // konstruktor pemilih semester
    super.key,
    required this.tahunAjaran,
    required this.semester,
    required this.onChanged,
    this.semesterAktif,
  });

  static const _pilihan = [('ganjil', 'Ganjil'), ('genap', 'Genap')];  // daftar pasangan nilai dan label semester

  @override
  Widget build(BuildContext context) {  // bangun tampilan kartu pemilih semester
    return Container(  // kartu putih pembungkus info tahun ajaran dan toggle
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(  // header informasi tahun ajaran dengan ikon sekolah
            children: [
              const Icon(Icons.school_outlined,
                  size: 18, color: AppColors.textHint),
              const SizedBox(width: 8),
              Text(  // tampilkan teks tahun ajaran aktif
                'Tahun Ajaran $tahunAjaran',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(  // wadah toggle pilihan semester Ganjil dan Genap
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.toggleBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: _pilihan.map((p) {  // bangun tab untuk setiap opsi semester
                final aktif = semester == p.$1;  // cek apakah semester ini sedang dipilih
                final berjalan = semesterAktif == p.$1;  // cek apakah semester ini sedang berjalan
                return Expanded(
                  child: GestureDetector(  // deteksi sentuhan untuk ganti semester
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(p.$1),  // kirim kode semester terpilih ke parent
                    child: AnimatedContainer(  // animasi warna latar saat pindah semester
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: aktif ? AppColors.headerGreen : Colors.transparent,  // sorot hijau pada semester aktif
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Column(
                        children: [
                          Text(  // nama semester Ganjil atau Genap
                            'Semester ${p.$2}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  aktif ? FontWeight.w600 : FontWeight.w500,
                              color: aktif ? Colors.white : AppColors.textTab,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(  // penanda "Berjalan" atau spasi agar tinggi tetap sejajar
                            berjalan ? 'Berjalan' : ' ',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: aktif
                                  ? Colors.white70
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
