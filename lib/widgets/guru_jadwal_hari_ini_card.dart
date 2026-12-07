import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/jadwal_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';

/// Kartu "Jadwal Hari Ini" di Beranda Guru. Punya tiga keadaan: memuat, kosong, gagal (Coba Lagi).
/// Buat ulang dengan Key baru untuk menyegarkan (tarik layar ke bawah).
class GuruJadwalHariIniCard extends StatefulWidget {  // kartu ringkasan jadwal mengajar hari ini
  final String semester; // ganjil | genap
  final String namaKelas;  // nama kelas yang diampu guru
  final VoidCallback onLihatSemua;  // aksi saat menekan tombol lihat semua jadwal
  final VoidCallback? onTapJudul; // <-- BARU: ketuk icon + judul kartu

  const GuruJadwalHariIniCard({  // konstruktor kartu jadwal hari ini
    super.key,
    required this.semester,
    required this.namaKelas,
    required this.onLihatSemua,
    this.onTapJudul, // <-- BARU
  });

  @override
  State<GuruJadwalHariIniCard> createState() => _GuruJadwalHariIniCardState();  // buat state pengelola data jadwal hari ini
}

class _GuruJadwalHariIniCardState extends State<GuruJadwalHariIniCard> {  // state pemuat daftar jadwal pelajaran hari ini
  static const _batasTampil = 5;  // batas maksimal mata pelajaran yang ditampilkan

  final DateTime _sekarang = DateTime.now();  // simpan tanggal hari ini untuk judul kartu
  late Future<List<JadwalModel>> _jadwal = JadwalService.hariIni(semester: widget.semester);  // muat jadwal hari ini dari API sesuai semester

  void _muatUlang() => setState(() => _jadwal = JadwalService.hariIni(semester: widget.semester));  // panggil ulang API jadwal dan perbarui tampilan

  @override
  Widget build(BuildContext context) {  // bangun tampilan kartu jadwal hari ini
    return Container(  // wadah kartu berlatar krem dengan bayangan
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(  // baris judul kartu dan tautan lihat semua
              children: [
                Expanded(
                  child: InkWell(  // area ketuk ikon dan judul kartu jadwal
                    onTap: widget.onTapJudul ?? widget.onLihatSemua,  // jalankan aksi judul atau alihkan ke lihat semua
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(  // kotak ikon kalender berlatar hijau
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.headerGreen,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.event_note, color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(  // teks judul kartu jadwal hari ini
                              'Jadwal Hari Ini',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                InkWell(  // tombol teks untuk buka semua jadwal
                  onTap: widget.onLihatSemua,  // panggil callback menuju layar jadwal lengkap
                  borderRadius: BorderRadius.circular(6),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                    child: Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          Container(  // panel putih berisi tanggal dan daftar jadwal
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(  // perkecil teks tanggal otomatis jika layar sempit
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    DateFormatter.lengkap(_sekarang),  // format tanggal hari ini secara lengkap
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                FutureBuilder<List<JadwalModel>>(  // tampilkan konten sesuai status pemuatan API
                  future: _jadwal,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {  // tampilkan loading selama permintaan belum selesai
                      return const SizedBox(height: 120, child: LoadingIndicator());  // indikator muat di dalam kotak putih
                    }
                    if (snap.hasError) {  // tampilkan pesan galat jika gagal ambil data
                      return ErrorState(message: pesanDariError(snap.error!), onRetry: _muatUlang);  // tampilan galat dengan tombol coba lagi
                    }
                    final data = snap.data!;  // ambil daftar jadwal hasil respons API
                    if (data.isEmpty) {  // tangani kondisi tidak ada jadwal hari ini
                      return EmptyState(  // tampilkan pesan libur Minggu atau jadwal kosong
                        icon: Icons.event_busy,
                        message: _sekarang.weekday == DateTime.sunday
                            ? 'Hari Minggu libur.'
                            : 'Tidak ada jadwal pelajaran hari ini.',
                      );
                    }
                    final tampil = data.take(_batasTampil).toList();  // batasi jumlah jadwal yang dirender di kartu
                    return Column(  // susun jumlah mapel dan daftar baris jadwal
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(  // tampilkan total mata pelajaran hari ini
                          '${data.length} Mata Pelajaran',
                          style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 10),
                        Container(  // bingkai daftar baris jadwal dengan garis tepi
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < tampil.length; i++) ...[  // iterasi setiap jadwal yang ditampilkan
                                if (i > 0) const Divider(height: 1, color: AppColors.border),  // beri garis pemisah antar baris jadwal
                                _BarisJadwal(jadwal: tampil[i], namaKelas: widget.namaKelas),  // tampilkan detail satu baris mata pelajaran
                              ],
                            ],
                          ),
                        ),
                        if (data.length > _batasTampil)  // tampilkan info sisa mapel jika melebihi batas
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(  // label jumlah pelajaran tambahan lainnya
                              '+${data.length - _batasTampil} pelajaran lainnya',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisJadwal extends StatelessWidget {  // widget satu baris rincian jam dan mapel
  final JadwalModel jadwal;  // data model jadwal mata pelajaran
  final String namaKelas;  // nama kelas tujuan pengajaran

  const _BarisJadwal({required this.jadwal, required this.namaKelas});  // konstruktor baris jadwal

  @override
  Widget build(BuildContext context) {  // bangun tampilan baris jam, pembatas, dan mapel
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: IntrinsicHeight(  // samakan tinggi pembatas vertikal dengan konten baris
        child: Row(  // susun waktu di kiri dan mapel di kanan
          children: [
            const Icon(Icons.access_time_filled, size: 22, color: AppColors.textDark),  // ikon jam penanda waktu pelajaran
            const SizedBox(width: 6),
            Text(  // tampilkan rentang jam pelajaran
              jadwal.rentangJam,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            const VerticalDivider(width: 20, thickness: 1, color: AppColors.border),  // garis vertikal pemisah jam dan info mapel
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(  // tampilkan nama mata pelajaran
                    jadwal.mapel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(  // tampilkan keterangan nama kelas
                    'Kelas $namaKelas',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}