import 'dart:async';

import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/models/kelas_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/jadwal_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/status_jadwal_chip.dart';

/// Semua jadwal pada satu tanggal (bawaan hari ini). Panah kiri/kanan atau ketuk tanggal untuk pindah hari.
/// Hanya baca. Status (Selesai/Berlangsung/Menunggu/Akan Datang) dihitung dari tanggal dan jam.
class JadwalHariIniGuruScreen extends StatefulWidget {  // layar jadwal pelajaran harian guru
  const JadwalHariIniGuruScreen({super.key});  // konstruktor layar jadwal hari ini

  @override
  State<JadwalHariIniGuruScreen> createState() => _JadwalHariIniGuruScreenState();  // buat state layar jadwal harian
}

class _JadwalHariIniGuruScreenState extends State<JadwalHariIniGuruScreen> {  // pengelola state jadwal harian guru
  late DateTime _tanggal;  // tanggal aktif yang sedang ditampilkan
  KelasModel? _kelas;  // data kelas wali guru aktif
  List<JadwalModel> _jadwal = const [];  // daftar seluruh jadwal semester berjalan
  bool _memuat = true;  // penanda proses pengambilan data awal
  String? _galat;  // pesan error jika gagal memuat data
  Timer? _jam;  // timer berkala pembaru status jadwal

  @override
  void initState() {  // inisialisasi tanggal, data, dan timer
    super.initState();
    final n = DateTime.now();  // ambil waktu saat ini
    _tanggal = DateTime(n.year, n.month, n.day);  // setel tanggal awal ke hari ini
    _muat();  // muat data kelas dan jadwal awal
    // Segarkan status "Berlangsung" tiap menit tanpa memanggil server.
    _jam = Timer.periodic(const Duration(minutes: 1), (_) {  // jalankan pembaruan UI tiap satu menit
      if (mounted) setState(() {});  // bangun ulang UI jika layar masih aktif
    });
  }

  @override
  void dispose() {  // bersihkan resource saat layar ditutup
    _jam?.cancel();  // hentikan timer agar tidak bocor memori
    super.dispose();
  }

  Future<void> _muat({bool tarik = false}) async {  // ambil profil kelas dan jadwal dari API
    if (!tarik) {  // tampilkan indikator muat jika bukan pull-to-refresh
      setState(() {  // reset status muat dan galat
        _memuat = true;
        _galat = null;
      });
    }
    try {  // mulai permintaan data ke server
      final guru = await GuruService.me();  // ambil profil guru yang sedang login
      final kelas = (guru).kelas;  // ambil kelas perwalian dari profil guru
      var jadwal = const <JadwalModel>[];  // siapkan daftar jadwal kosong sebagai default
      if (kelas != null) {  // muat jadwal hanya jika guru punya kelas
        jadwal = await JadwalService.daftar(semester: kelas.semester == 'genap' ? 'genap' : 'ganjil');  // ambil daftar jadwal sesuai semester kelas
      }
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {  // simpan data kelas dan jadwal ke state
        _kelas = kelas;
        _jadwal = jadwal;
        _memuat = false;
        _galat = null;
      });
    } catch (e) {  // tangani kegagalan pengambilan data
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {  // tampilkan pesan galat dan hentikan loading
        _galat = pesanDariError(e);  // ubah objek error jadi pesan ramah pengguna
        _memuat = false;
      });
    }
  }

  void _geser(int hari) {  // geser tanggal maju atau mundur sejumlah hari
    setState(() => _tanggal = DateTime(_tanggal.year, _tanggal.month, _tanggal.day + hari));  // perbarui tanggal yang dipilih
  }

  Future<void> _pilihTanggal() async {  // buka pemilih tanggal dari kalender
    final d = await showDatePicker(  // tampilkan dialog kalender pemilih tanggal
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (d != null) setState(() => _tanggal = DateTime(d.year, d.month, d.day));  // simpan tanggal baru jika pengguna memilih
  }

  bool get _hariIni {  // cek apakah tanggal dipilih adalah hari ini
    final n = DateTime.now();  // ambil tanggal hari ini sebagai pembanding
    return _tanggal.year == n.year && _tanggal.month == n.month && _tanggal.day == n.day;  // bandingkan tahun, bulan, dan hari
  }

  List<JadwalModel> get _dataHari {  // saring jadwal sesuai hari yang dipilih
    if (_tanggal.weekday == DateTime.sunday) return const [];  // hari Minggu tidak memiliki jadwal pelajaran
    final kunci = DateFormatter.hariApi(_tanggal);  // konversi tanggal jadi nama hari format API
    return _jadwal.where((j) => j.hari == kunci).toList()  // ambil jadwal yang cocok dengan hari aktif
      ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));  // urutkan jadwal berdasarkan jam mulai
  }

  @override
  Widget build(BuildContext context) {  // bangun struktur utama layar jadwal harian
    return Scaffold(  // kerangka utama halaman
      body: LayarBerheader(title: 'Jadwal Hari Ini', builder: _isiLayar),  // tampilkan header melengkung dengan konten layar
    );
  }

  Widget _isiLayar(double tinggiHeader) {  // bangun isi layar di bawah header
    return RefreshIndicator(  // aktifkan gestur tarik untuk menyegarkan data
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(tarik: true),  // muat ulang data saat ditarik
      child: ListView(  // daftar vertikal yang dapat digulir
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
        children: [
          _kartuTanggal(),  // tampilkan navigasi dan info tanggal
          const SizedBox(height: 14),
          ..._isiDaftar(),  // tampilkan konten daftar jadwal atau state lainnya
        ],
      ),
    );
  }

  Widget _kartuTanggal() {  // bangun kartu pemilih dan penggeser tanggal
    return Container(  // wadah kartu tanggal berbayang
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Row(  // susun ikon, teks tanggal, dan panah sejajar
        children: [
          Container(  // kotak ikon kalender berwarna hijau
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: AppColors.headerGreen, borderRadius: BorderRadius.circular(6)),
            child: const Icon(Icons.calendar_month, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(  // area ketuk tanggal untuk membuka kalender
              onTap: _pilihTanggal,  // panggil dialog pemilih tanggal saat diketuk
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(  // tampilkan tanggal lengkap terpilih
                  DateFormatter.lengkap(_tanggal),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
              ),
            ),
          ),
          IconButton(  // tombol panah mundur satu hari
            tooltip: 'Hari sebelumnya',
            onPressed: () => _geser(-1),  // pindah ke tanggal sebelumnya
            icon: const Icon(Icons.chevron_left, color: AppColors.textDark),
          ),
          IconButton(  // tombol panah maju satu hari
            tooltip: 'Hari berikutnya',
            onPressed: () => _geser(1),  // pindah ke tanggal berikutnya
            icon: const Icon(Icons.chevron_right, color: AppColors.textDark),
          ),
        ],
      ),
    );
  }

  List<Widget> _isiDaftar() {  // tentukan konten daftar sesuai kondisi state
    if (_memuat) {  // tampilkan loading saat data sedang diambil
      return const [Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator())];  // indikator muat di tengah atas
    }
    if (_galat != null) {  // tampilkan state error jika pemuatan gagal
      return [ErrorState(message: _galat!, onRetry: _muat)];  // pesan galat beserta tombol coba lagi
    }
    if (_kelas == null) {  // tampilkan info jika guru belum punya kelas
      return const [
        EmptyState(  // pesan kosong penugasan wali kelas
          message: 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
          icon: Icons.info_outline,
        ),
      ];
    }
    if (_tanggal.weekday == DateTime.sunday) {  // tampilkan info libur pada hari Minggu
      return const [EmptyState(message: 'Hari Minggu libur.', icon: Icons.beach_access_outlined)];  // state kosong khusus hari libur
    }
    final data = _dataHari;  // ambil daftar jadwal terurut untuk tanggal aktif
    if (data.isEmpty) {  // tampilkan state kosong jika tidak ada jadwal
      return const [
        EmptyState(message: 'Tidak ada jadwal pelajaran pada tanggal ini.', icon: Icons.event_busy),  // info jadwal kosong pada tanggal ini
      ];
    }
    final sekarang = DateTime.now();  // ambil waktu terkini untuk hitung status jadwal
    return [
      Text(  // judul ringkasan jumlah jadwal pada hari aktif
        'Semua Jadwal ${_hariIni ? 'Hari Ini' : 'Hari Itu'} (${data.length})',
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
      ),
      const SizedBox(height: 10),
      for (final j in data) _kartuJadwal(j, sekarang),  // render kartu untuk tiap jadwal
    ];
  }

  Widget _kartuJadwal(JadwalModel j, DateTime sekarang) {  // bangun kartu rincian satu jadwal
    return Container(  // wadah kartu jadwal dengan bingkai dan bayangan
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(  // baris ikon jam dan rentang waktu pelajaran
            children: [
              const Icon(Icons.access_time_filled, size: 20, color: AppColors.textDark),
              const SizedBox(width: 6),
              Text(  // tampilkan rentang jam mulai hingga selesai
                j.rentangJam,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(  // baris info mapel di kiri dan chip status di kanan
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(  // tampilkan nama mata pelajaran
                      j.mapel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark),
                    ),
                    Text(  // tampilkan nama kelas
                      'Kelas ${_kelas?.nama ?? ''}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                    ),
                    if (j.keterangan != null && j.keterangan!.isNotEmpty)  // tampilkan keterangan hanya jika terisi
                      Text(  // teks catatan tambahan jadwal
                        j.keterangan!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusJadwalChip(status: j.statusPada(_tanggal, sekarang)),  // lencana status jadwal berdasarkan waktu
            ],
          ),
        ],
      ),
    );
  }
}