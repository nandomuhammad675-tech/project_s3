import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/disiplin_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/sub_page_header.dart';

class DisiplinSiswaScreen extends StatefulWidget {  // halaman rekap catatan kedisiplinan siswa
  final bool showBack;  // penanda apakah tombol kembali ditampilkan
  final VoidCallback? onBack;  // aksi khusus saat tombol kembali ditekan
  const DisiplinSiswaScreen({super.key, this.showBack = true, this.onBack});  // konstruktor halaman kedisiplinan

  @override
  State<DisiplinSiswaScreen> createState() => _DisiplinSiswaScreenState();  // buat instance state layar disiplin
}

class _DisiplinSiswaScreenState extends State<DisiplinSiswaScreen> {  // pengelola state halaman kedisiplinan
  late Future<_Data> _future = _muat();  // permintaan awal data profil dan disiplin

  Future<_Data> _muat() async {  // ambil profil anak dan daftar catatan disiplin
    final profil = await WaliService.profil();  // muat data profil siswa
    final hasil = await WaliService.disiplin();  // muat daftar catatan kedisiplinan
    return _Data(profil.nama, hasil.items);  // gabung nama siswa dan daftar catatan
  }

  void _muatUlang() {  // muat ulang data kedisiplinan dari server
    setState(() {  // perbarui state untuk memicu FutureBuilder
      _future = _muat();  // jalankan ulang permintaan data
    });
  }

  Future<void> _segarkan() async {
    final f = _muat();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama halaman kedisiplinan
    final tinggi = AppHeader.tinggi(context); // tinggi header gelombang
    return Scaffold(  // kerangka utama layar
      body: Stack(children: [  // tumpuk daftar gulir di bawah header tetap
Positioned.fill(child: FutureBuilder<_Data>(  // bangun tampilan sesuai status muat data
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {  // tampilkan indikator saat data dimuat
                  return Padding(padding: EdgeInsets.only(top: tinggi), child: const LoadingIndicator());  // loading dengan jarak dari header
                }
                if (snap.hasError) {  // tampilkan tampilan galat jika gagal muat
                  return Padding(
                    padding: EdgeInsets.only(top: tinggi),
                    child: ErrorState(message: pesanDariError(snap.error!), onRetry: _muatUlang),  // pesan error dengan tombol coba lagi
                  );
                }
                final d = snap.data!;  // ambil data nama dan daftar catatan
                // Terbaru di atas
                final data = [...d.items]..sort((a, b) => b.tanggal.compareTo(a.tanggal));  // salin daftar lalu urutkan tanggal terbaru

                return RefreshIndicator(
                  color: AppColors.primary,
                  edgeOffset: tinggi,
                  onRefresh: _segarkan,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20, 24 + tinggi, 20, 24),
                    children: [
                      if (data.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 2),
                          child: Text(
                            '${data.length} catatan',
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ),
                      if (data.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Text(
                              'Belum ada catatan kedisiplinan.',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                        )
                      else
                        ...data.map((x) => _item(d.nama, x)),
                    ],
                  ),
                );
              },
            )),
Positioned(top: 0, left: 0, right: 0, child: SubPageHeader(title: 'Rekap Kedisiplinan', showBack: widget.showBack, onBack: widget.onBack)),  // header gelombang tetap di atas
]),
    );
  }

  Widget _item(String nama, DisiplinModel d) {  // bangun kartu satu catatan kedisiplinan
    return Container(  // wadah kartu catatan berbayangan
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nama siswa: paling menonjol
          Text(  // tampilkan nama siswa di bagian atas kartu
            nama,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          // Jenis pelanggaran sebagai label berwarna
          Container(  // lencana berwarna untuk jenis pelanggaran
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accentRed.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              d.jenisPelanggaran,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accentRed,
              ),
            ),
          ),
          if (d.catatan.isNotEmpty) ...[  // tampilkan deskripsi catatan jika tidak kosong
            const SizedBox(height: 8),
            Text(  // isi detail catatan dari guru
              d.catatan,
              style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.textDark),
            ),
          ],
          const SizedBox(height: 10),
          Row(  // baris ikon kalender dan tanggal kejadian
            children: [
              const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.textMuted),
              const SizedBox(width: 5),
              Text(
                DateFormatter.lengkap(d.tanggal),  // format tanggal kejadian secara lengkap
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Data {  // penampung data gabungan layar kedisiplinan
  final String nama;  // nama siswa pemilik catatan
  final List<DisiplinModel> items;  // daftar catatan kedisiplinan siswa
  const _Data(this.nama, this.items);  // konstruktor penampung data
}