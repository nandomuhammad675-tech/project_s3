import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/screens/guru/disiplin/form_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/disiplin_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';

/// Rekap Kedisiplinan Guru: semua catatan kelas sendiri, terbaru di atas.
/// Ketuk kartu untuk mengubah catatan. Tidak ada hapus (server tidak menyediakannya).
class RekapDisiplinGuruScreen extends StatefulWidget {  // layar rekap kedisiplinan guru
  const RekapDisiplinGuruScreen({super.key});  // konstruktor layar rekap kedisiplinan

  @override
  State<RekapDisiplinGuruScreen> createState() => _RekapDisiplinGuruScreenState();  // buat objek state layar rekap
}

class _RekapDisiplinGuruScreenState extends State<RekapDisiplinGuruScreen> {  // pengelola state layar rekap kedisiplinan
  List<CatatanDisiplinModel> _catatan = const [];  // daftar seluruh catatan kedisiplinan kelas
  bool _memuat = true;  // penanda proses pengambilan data
  String? _galat;  // pesan galat jika gagal memuat data
  int? _filterSiswa; // null = semua siswa

  @override
  void initState() {  // inisialisasi state saat layar dibuka
    super.initState();
    _muat();  // muat daftar catatan kedisiplinan awal
  }

  Future<void> _muat({bool senyap = false}) async {  // ambil daftar catatan kedisiplinan dari API
    try {  // mulai permintaan data ke server
      final d = await DisiplinService.daftar();  // ambil seluruh catatan kelas
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      setState(() {  // perbarui state dengan catatan terbaru
        _catatan = d;  // simpan daftar catatan ke state
        _memuat = false;  // matikan indikator loading
        _galat = null;  // hapus pesan galat sebelumnya
        // Filter yang siswanya sudah tidak punya catatan dikembalikan ke "Semua".
        if (_filterSiswa != null && !d.any((c) => c.idSiswa == _filterSiswa)) {  // cek apakah siswa terfilter masih ada
          _filterSiswa = null;  // reset filter ke semua siswa
        }
      });
    } catch (e) {  // tangani kegagalan saat memuat data
      if (!mounted || senyap) return;  // abaikan jika layar hilang atau muat senyap
      setState(() {  // simpan pesan galat dan hentikan loading
        _galat = pesanDariError(e);  // ubah error menjadi pesan ramah pengguna
        _memuat = false;  // matikan indikator loading
      });
    }
  }

  void _cobaLagi() {  // muat ulang data setelah terjadi galat
    setState(() {  // kembalikan tampilan ke kondisi memuat
      _memuat = true;
      _galat = null;
    });
    _muat();  // panggil ulang permintaan daftar catatan
  }

  Future<void> _ubah(CatatanDisiplinModel c) async {  // buka layar ubah untuk catatan terpilih
    final hasil = await Navigator.of(context).push<bool>(  // navigasi ke form mode ubah dan tunggu hasil
      MaterialPageRoute(builder: (_) => DisiplinGuruScreen(catatan: c)),  // bangun rute form dengan data catatan
    );
    if (hasil == true && mounted) {  // proses jika catatan berhasil diperbarui
      tampilkanNotifikasi(context, 'Catatan diperbarui.', jenis: JenisNotifikasi.berhasil);  // tampilkan notifikasi sukses ubah
      await _muat(senyap: true);  // segarkan daftar catatan secara senyap
    }
  }

  /// Siswa yang punya catatan, urut nama (untuk pilihan filter).
  List<MapEntry<int, String>> get _opsiSiswa {  // susun daftar unik siswa untuk dropdown filter
    final m = <int, String>{};  // peta ID siswa ke nama untuk hilangkan duplikat
    for (final c in _catatan) {  // telusuri seluruh catatan yang dimuat
      m[c.idSiswa] = c.namaSiswa;  // simpan pasangan ID dan nama siswa
    }
    return m.entries.toList()..sort((a, b) => a.value.compareTo(b.value));  // urutkan siswa berdasarkan abjad nama
  }

    @override
  Widget build(BuildContext context) {  // bangun struktur utama layar rekap
    return Scaffold(  // kerangka halaman utama
      body: LayarBerheader(title: 'Rekap Kedisiplinan', builder: _isiLayar),  // tata letak standar dengan header melengkung
    );
  }

  Widget _isiLayar(double tinggiHeader) {  // susun konten rekap sesuai status muat
    if (_memuat) {  // tampilkan loading saat data sedang diambil
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: const LoadingIndicator(),  // indikator memuat data
      );
    }
    if (_galat != null) {  // tampilkan tampilan galat jika muat gagal
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: ErrorState(message: _galat!, onRetry: _cobaLagi),  // tampilan error dengan tombol coba lagi
      );
    }

    final tampil = _catatan.where((c) => _filterSiswa == null || c.idSiswa == _filterSiswa).toList();  // saring catatan sesuai filter siswa

    return RefreshIndicator(  // dukung tarik ke bawah untuk segarkan daftar
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(senyap: true),  // muat ulang data secara senyap saat ditarik
      child: ListView(  // daftar gulir berisi filter dan kartu catatan
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, tinggiHeader + 24, 20, 24),
        children: [
          if (_opsiSiswa.isNotEmpty) _filter(),  // tampilkan dropdown filter jika ada catatan
          if (tampil.isNotEmpty)  // tampilkan jumlah catatan hasil filter
            Padding(
              padding: const EdgeInsets.only(top: 14, left: 2),
              child: Text(
                '${tampil.length} catatan',  // label total catatan yang ditampilkan
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          const SizedBox(height: 4),
          if (tampil.isEmpty)  // tampilkan status kosong jika belum ada catatan
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  'Belum ada catatan kedisiplinan.',  // pesan saat daftar catatan kosong
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          else  // tampilkan daftar kartu catatan
            ...tampil.map(_item),  // ubah setiap catatan menjadi widget kartu
        ],
      ),
    );
  }

  Widget _filter() {  // bangun dropdown filter berdasarkan nama siswa
    return Container(  // wadah kotak putih berbingkai untuk dropdown
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
        child: DropdownButton<int?>(  // dropdown pilihan filter siswa
          isExpanded: true,
          value: _filterSiswa,
          hint: const Text('Semua Siswa', style: TextStyle(fontSize: 14, color: AppColors.textDark)),
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          style: const TextStyle(fontSize: 14, color: AppColors.textDark),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Semua Siswa')),  // opsi tampilkan semua siswa
            ..._opsiSiswa.map((e) => DropdownMenuItem<int?>(  // opsi tiap siswa yang memiliki catatan
                  value: e.key,
                  child: Text(e.value, overflow: TextOverflow.ellipsis),
                )),
          ],
          onChanged: (v) => setState(() => _filterSiswa = v),  // perbarui filter siswa terpilih
        ),
      ),
    );
  }

  Widget _item(CatatanDisiplinModel c) {  // bangun satu kartu catatan kedisiplinan
    return Container(  // wadah kartu berbayangan dengan sudut membulat
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Material(  // permukaan transparan untuk efek riak sentuhan
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(  // buat seluruh kartu dapat diketuk untuk ubah
          onTap: () => _ubah(c),  // buka layar ubah catatan saat kartu diketuk
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(  // sejajarkan detail catatan dan tombol ubah
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama siswa: paling menonjol
                      Text(  // tampilkan nama siswa di bagian atas kartu
                        c.namaSiswa,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Jenis pelanggaran sebagai label berwarna
                      Container(  // lencana pil untuk jenis pelanggaran
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accentRed.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          c.jenisPelanggaran,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentRed,
                          ),
                        ),
                      ),
                      if (c.catatan.isNotEmpty) ...[  // tampilkan keterangan jika isi catatan tidak kosong
                        const SizedBox(height: 8),
                        Text(  // teks deskripsi catatan kedisiplinan
                          c.catatan,
                          style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.textDark),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(  // baris ikon kalender dan tanggal kejadian
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.textMuted),
                          const SizedBox(width: 5),
                          Text(
                            DateFormatter.lengkap(c.tanggal),  // format tanggal kejadian secara lengkap
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TextButton.icon(  // tombol aksi ubah catatan di kanan kartu
                  onPressed: () => _ubah(c),  // buka layar ubah catatan saat ditekan
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Ubah', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.headerGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
