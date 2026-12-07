import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/services/absensi_service.dart';

/// Ringkasan kelas Guru + kartu "Absensi Hari Ini" (Sudah / Belum / Libur) dengan tombol Isi Absensi.
/// Status absensi dimuat sendiri; kegagalannya tidak memblokir Beranda. Buat ulang dengan Key baru untuk menyegarkan.
class GuruKelasCard extends StatefulWidget {  // kartu ringkasan kelas dan status absensi harian
  final GuruModel guru;  // data profil guru beserta kelas perwaliannya
  final VoidCallback onIsiAbsensi;  // aksi saat tombol isi atau perbarui absensi ditekan

  const GuruKelasCard({super.key, required this.guru, required this.onIsiAbsensi});  // konstruktor kartu ringkasan kelas guru

  @override
  State<GuruKelasCard> createState() => _GuruKelasCardState();  // buat state pengelola status absensi hari ini
}

class _GuruKelasCardState extends State<GuruKelasCard> {  // state pemuat status pengisian absensi hari ini
  late Future<StatusAbsensiHari> _status = AbsensiService.statusHariIni();  // ambil status absensi hari ini dari API

  void _muatUlang() => setState(() => _status = AbsensiService.statusHariIni());  // muat ulang status absensi dan segarkan UI

  @override
  Widget build(BuildContext context) {  // bangun tampilan identitas kelas dan status absensi
    final kelas = widget.guru.kelas!;  // ambil data kelas yang diampu guru
    return Container(  // wadah kartu krem dengan bayangan lembut
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(  // bagian atas berisi avatar dan info wali kelas
            children: [
              const CircleAvatar(  // ikon sekolah bulat berlatar hijau
                radius: 20,
                backgroundColor: AppColors.headerGreen,
                child: Icon(Icons.school, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(  // tampilkan nama kelas perwalian
                      'Wali Kelas ${kelas.nama}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(  // tampilkan nama lengkap guru
                      widget.guru.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                    ),
                    Text(  // tampilkan tahun ajaran, semester, dan jumlah siswa
                      '${kelas.tahunAjaran} \u2022 Semester ${kelas.semesterLabel}${kelas.jumlahSiswaAktif == null ? '' : ' \u2022 ${kelas.jumlahSiswaAktif} siswa aktif'}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.border),  // garis pemisah antara info kelas dan absensi
          FutureBuilder<StatusAbsensiHari>(  // tampilkan status absensi sesuai hasil API
            future: _status,
            builder: (context, snap) {
              final memuat = snap.connectionState != ConnectionState.done;  // cek apakah proses muat masih berlangsung
              final gagal = snap.hasError;  // cek apakah permintaan status mengalami galat
              final status = snap.data;  // ambil hasil status absensi bila tersedia
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(  // baris label absensi hari ini dan indikator status
                    children: [
                      const Expanded(
                        child: Text(
                          'Absensi Hari Ini',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      if (memuat)  // tampilkan indikator putar kecil saat memuat
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primary,
                          ),
                        )
                      else if (gagal)  // tampilkan tombol muat ulang jika gagal
                        TextButton.icon(  // tombol coba lagi ambil status absensi
                          onPressed: _muatUlang,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Coba Lagi'),
                        )
                      else  // tampilkan lencana status bila data siap
                        _ChipStatus(status: status!),  // chip warna status sudah, belum, atau libur
                    ],
                  ),
                  if (status != StatusAbsensiHari.libur) ...[  // sembunyikan tombol isi absensi saat hari libur
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(  // tombol utama menuju halaman pengisian absensi
                        onPressed: memuat ? null : widget.onIsiAbsensi,  // nonaktifkan tombol selama status masih dimuat
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(  // sesuaikan teks tombol dengan status absensi
                          status == StatusAbsensiHari.sudah ? 'Perbarui Absensi' : 'Isi Absensi',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ChipStatus extends StatelessWidget {  // lencana kecil penanda status absensi hari ini
  final StatusAbsensiHari status;  // nilai status absensi yang ditampilkan
  const _ChipStatus({required this.status});  // konstruktor lencana status absensi

  @override
  Widget build(BuildContext context) {  // bangun tampilan kapsul status berwarna
    final (label, warna) = switch (status) {  // petakan status ke teks label dan warna
      StatusAbsensiHari.sudah => ('Sudah', AppColors.success),
      StatusAbsensiHari.belum => ('Belum', AppColors.primary),
      StatusAbsensiHari.libur => ('Libur', AppColors.textMuted),
    };
    return Container(  // wadah kapsul berlatar transparan sesuai warna
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: warna),
      ),
    );
  }
}