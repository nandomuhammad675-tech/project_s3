import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/absensi_guru_model.dart';
import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/services/absensi_service.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/laporan_service.dart';
import 'package:si_kesa/utils/berkas_helper.dart';

/// Riwayat Absen Guru (hanya baca): pilih bulan, pilih tanggal, lihat status tiap siswa.
/// Data dari GET /api/guru/absensi?date= (satu panggilan per tanggal yang dibuka).
class RiwayatAbsenGuruScreen extends StatefulWidget {  // halaman riwayat absensi guru
  const RiwayatAbsenGuruScreen({super.key});  // konstruktor layar riwayat absen

  @override
  State<RiwayatAbsenGuruScreen> createState() => _RiwayatAbsenGuruScreenState();  // buat state layar riwayat
}

class _RiwayatAbsenGuruScreenState extends State<RiwayatAbsenGuruScreen> {  // pengelola state riwayat absen
  static const _hariPendek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];  // singkatan nama hari untuk kartu tanggal
  static const _hijauHadir = Color(0xFF43A047);  // warna hijau untuk status hadir

  late DateTime _bulan; // tanggal 1 pada bulan terpilih
  DateTime? _tanggal; // null = bulan ini belum punya hari efektif yang bisa dibuka
  AbsensiHari? _data;  // data absensi untuk tanggal yang dipilih
  bool _memuat = true;  // status pemuatan data dari server
  String? _galat;  // pesan error jika pemuatan gagal
  int _versi = 0; // menolak jawaban lama bila tanggal diganti cepat
    bool _mengunduh = false;  // status proses unduh laporan Excel
  final _gulir = ScrollController(); // deretan tanggal  // [1]

  static DateTime _tanpaJam(DateTime d) => DateTime(d.year, d.month, d.day);  // hilangkan komponen jam dari tanggal

  @override
  void initState() {  // inisialisasi bulan dan tanggal bawaan
    super.initState();
    final sekarang = DateTime.now();  // ambil waktu saat ini
    _bulan = DateTime(sekarang.year, sekarang.month);  // setel bulan terpilih ke bulan ini
    final hari = _hariDalamBulan(_bulan);  // ambil daftar hari efektif bulan ini
    _tanggal = hari.isEmpty ? null : hari.last; // bawaan: tanggal terbaru  // [4]
    if (_tanggal == null) {  // matikan loading jika belum ada hari efektif
      _memuat = false;
    } else {  // muat data dan gulir ke tanggal terbaru
      _muat();  // ambil absensi untuk tanggal bawaan
      _gulirKeTanggal(); // [4]
    }
  }

  // [2] dispose + fungsi scroll
  @override
  void dispose() {  // bersihkan controller saat layar ditutup
    _gulir.dispose();  // lepas pengontrol gulir deretan tanggal
    super.dispose();
  }

  /// Menggeser deretan tanggal agar tanggal terpilih terlihat (tiap kotak 52 + jarak 8).
  void _gulirKeTanggal() {  // geser daftar tanggal agar tanggal aktif terlihat
    WidgetsBinding.instance.addPostFrameCallback((_) {  // jalankan setelah frame UI selesai dibangun
      final t = _tanggal;  // salin tanggal terpilih ke variabel lokal
      if (t == null || !_gulir.hasClients) return;  // batal jika tanggal kosong atau daftar belum terpasang
      final i = _hariDalamBulan(_bulan).indexOf(t);  // cari posisi indeks tanggal terpilih
      if (i < 0) return;  // batal jika tanggal tidak ditemukan
      final target = (i * 60.0 - 120).clamp(0.0, _gulir.position.maxScrollExtent);  // hitung posisi gulir dalam batas aman
      _gulir.jumpTo(target);  // lompat langsung ke posisi tanggal terpilih
    });
  }

  /// Hari efektif (bukan Minggu, bukan masa depan) pada [bulan], terlama (tanggal 1) lebih dulu.
  List<DateTime> _hariDalamBulan(DateTime bulan) {  // hasilkan daftar hari efektif dalam sebulan
    final hariIni = _tanpaJam(DateTime.now());  // batas maksimum tanggal hari ini
    final akhir = DateTime(bulan.year, bulan.month + 1, 0).day;  // cari jumlah hari terakhir pada bulan
    final hasil = <DateTime>[];  // penampung daftar tanggal valid
    for (var i = 1; i <= akhir; i++) { // [3]
      final d = DateTime(bulan.year, bulan.month, i);  // bentuk objek tanggal ke-i
      if (d.isAfter(hariIni) || d.weekday == DateTime.sunday) continue;  // lewati masa depan dan hari Minggu
      hasil.add(d);  // tambahkan hari efektif ke daftar
    }
    return hasil;
  }

  /// 12 bulan terakhir, bulan ini paling atas.
  List<DateTime> _daftarBulan() {  // buat pilihan 12 bulan terakhir
    final n = DateTime.now();  // ambil tanggal acuan hari ini
    return [for (var i = 0; i < 12; i++) DateTime(n.year, n.month - i)];  // susun bulan mundur dari terbaru
  }

  // ===================== Data =====================

  Future<void> _muat() async {  // muat riwayat absensi tanggal terpilih dari API
    final tgl = _tanggal;  // simpan tanggal yang akan dimuat
    if (tgl == null) return;  // hentikan jika tidak ada tanggal terpilih
    final versi = ++_versi;  // catat nomor permintaan untuk cegah respons usang
    setState(() {  // aktifkan status muat dan bersihkan error lama
      _memuat = true;
      _galat = null;
    });
    try {  // jalankan permintaan GET absensi
      final h = await AbsensiService.lihat(tgl);  // ambil data absensi dari server
      if (!mounted || versi != _versi) return;  // abaikan jika layar tutup atau respons usang
      setState(() {  // simpan data ke state dan matikan loading
        _data = h;
        _memuat = false;
      });
    } catch (e) {  // tangani kegagalan pemuatan data
      if (!mounted || versi != _versi) return;  // abaikan jika layar tutup atau respons usang
      setState(() {  // simpan pesan galat dan matikan loading
        _galat = pesanDariError(e);  // ubah error jadi pesan ramah pengguna
        _memuat = false;
      });
    }
  }

  void _pilihTanggal(DateTime d) {  // ganti tanggal aktif dan muat ulang data
    if (_tanggal == d) return;  // abaikan jika tanggal sama dengan saat ini
    setState(() {  // perbarui tanggal terpilih dan kosongkan data lama
      _tanggal = d;
      _data = null;
    });
    _muat();  // ambil data absensi tanggal baru
  }

  Future<void> _pilihBulan() async {  // tampilkan bottom sheet untuk memilih bulan
    final dipilih = await showModalBottomSheet<DateTime>(  // buka lembar pilihan 12 bulan terakhir
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(  // hindari tumpang tindih dengan navigasi sistem
        child: ListView(  // daftar gulir pilihan bulan
          shrinkWrap: true,
          children: [
            for (final b in _daftarBulan())
              ListTile(  // satu baris opsi bulan
                title: Text(
                  DateFormatter.bulanTahun(b),  // format teks bulan dan tahun
                  style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w500),
                ),
                trailing: b == _bulan ? const Icon(Icons.check, color: AppColors.headerGreen) : null,  // tanda centang untuk bulan aktif
                onTap: () => Navigator.pop(ctx, b),  // kembalikan bulan terpilih dan tutup lembar
              ),
          ],
        ),
      ),
    );
    if (dipilih == null || !mounted || dipilih == _bulan) return;  // batal jika ditutup atau bulan tak berubah

    final hari = _hariDalamBulan(dipilih);  // hitung daftar hari efektif pada bulan baru
    setState(() {  // reset state untuk bulan baru yang dipilih
      _bulan = dipilih;
      _tanggal = hari.isEmpty ? null : hari.last; // [4]
      _data = null;
      _galat = null;
      _memuat = _tanggal != null;
    });
    if (_tanggal != null) {  // muat data bila bulan memiliki hari efektif
      _muat();  // ambil data absensi tanggal terbaru di bulan baru
      _gulirKeTanggal(); // [4]
    }
  }

  int _hitung(StatusKehadiran st) =>  // hitung jumlah siswa dengan status tertentu
      _data?.items.where((s) => s.status == st).length ?? 0;

    void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // helper tampilkan notifikasi ke pengguna
    tampilkanNotifikasi(context, pesan, jenis: jenis);  // panggil utilitas notifikasi aplikasi
  }

  /// Unduh Excel laporan absensi satu semester (kelas sendiri), lalu buka menu Bagikan.
  Future<void> _unduh() async {  // unduh dan bagikan laporan absensi Excel
    if (_mengunduh) return; // cegah ketukan ganda
    setState(() => _mengunduh = true);  // aktifkan indikator loading tombol unduh
    try {  // jalankan proses ambil profil dan unduh berkas
      final guru = await GuruService.me();  // ambil profil guru dan info kelas aktif
      final kelas = guru.kelas;  // ambil data kelas yang diampu guru
      if (kelas == null || kelas.idTahunAjaran == 0) {  // pastikan guru punya kelas aktif
        _info('Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif.', jenis: JenisNotifikasi.peringatan);  // beri peringatan belum ada kelas
        return;
      }
      final semester = kelas.semester == 'genap' ? 'genap' : 'ganjil';  // normalisasi nama semester
      final bytes = await LaporanService.unduh(  // unduh berkas Excel laporan dari API
        idTahunAjaran: kelas.idTahunAjaran,
        semester: semester,
        jenis: 'absensi',
      );
      if (!mounted) return;  // batal bagikan jika layar sudah ditutup
      await bagikanExcel(  // simpan sementara dan buka lembar berbagi
        bytes,
        'Laporan-Absensi-$semester-${namaBerkasAman(kelas.tahunAjaran)}-${namaBerkasAman(kelas.nama)}.xlsx',
      );
    } catch (e) {  // tangani kegagalan saat mengunduh laporan
      if (!mounted) return;  // abaikan jika layar sudah ditutup
      _info(pesanDariError(e), jenis: JenisNotifikasi.gagal);  // tampilkan pesan gagal unduh
    } finally {  // pastikan indikator unduh selalu dimatikan
      if (mounted) setState(() => _mengunduh = false);  // kembalikan tombol unduh ke keadaan normal
    }
  }
  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {  // bangun struktur utama layar riwayat
    return Scaffold(  // kerangka halaman dengan header
      body: LayarBerheader(title: 'Riwayat Absen', builder: _isiLayar),  // konten utama berheader hijau
    );
  }

  Widget _isiLayar(double tinggiHeader) {  // bangun area konten yang dapat ditarik segarkan
    return RefreshIndicator(  // fitur tarik ke bawah untuk muat ulang
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: _muat,  // panggil fungsi muat ulang saat ditarik
      child: ListView(  // daftar vertikal utama konten layar
        physics: const AlwaysScrollableScrollPhysics(),  // izinkan tarik segarkan meski konten pendek
        padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
        children: [
          IntrinsicHeight(  // samakan tinggi kartu bulan dan tombol unduh
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 5, child: _kartuBulan()),  // pemilih bulan di sisi kiri
                const SizedBox(width: 10),
                Expanded(flex: 6, child: _tombolUnduh()),  // tombol unduh laporan di sisi kanan
              ],
            ),
          ),
          const SizedBox(height: 14),
          _barisTanggal(),  // deretan tanggal horizontal bulan terpilih
          const SizedBox(height: 14),
          _ringkasan(),  // empat kotak ringkasan jumlah status
          const SizedBox(height: 18),
          const Text(
            'Daftar Siswa',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textDark),
          ),
          const SizedBox(height: 10),
          _isiDaftar(),  // tabel daftar siswa atau status kondisi
        ],
      ),
    );
  }

  Widget _kartuBulan() {  // kartu pemilih bulan riwayat
    return InkWell(  // area tekan untuk membuka pilihan bulan
      onTap: _pilihBulan,  // buka lembar pilihan bulan saat ditekan
      borderRadius: BorderRadius.circular(10),
      child: Container(  // bingkai putih kartu bulan
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(  // kotak ikon kalender hijau
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.headerGreen,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.calendar_month, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Bulan', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  Text(
                    DateFormatter.bulanTahun(_bulan),  // tampilkan nama bulan dan tahun terpilih
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          ],
        ),
      ),
    );
  }

  /// Tombol Unduh Laporan Absensi: mengunduh Excel absensi kelas sendiri.
  Widget _tombolUnduh() {  // tombol unduh laporan Excel satu semester
    return Material(  // latar berwarna utama untuk efek riak sentuh
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(  // area tekan tombol unduh
        borderRadius: BorderRadius.circular(10),
        onTap: _mengunduh ? null : _unduh,  // nonaktifkan saat unduhan sedang berjalan
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
                            _mengunduh  // tampilkan spinner saat mengunduh atau ikon unduh
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),  // indikator proses unduh
                    )
                  : const Icon(Icons.file_download_outlined, color: Colors.white, size: 26),  // ikon unduh berkas
              const SizedBox(width: 6),
              const Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unduh Laporan Absensi',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    Text(
                      'Kelas Saya - 1 Semester',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Deretan tanggal pada bulan terpilih (tanggal 1 di kiri, terbaru di kanan).
  Widget _barisTanggal() {  // daftar gulir horizontal berisi tanggal efektif
    final hari = _hariDalamBulan(_bulan);  // ambil daftar tanggal pada bulan aktif
    if (hari.isEmpty) return const SizedBox.shrink();  // sembunyikan bila tidak ada hari efektif
    return SizedBox(
      height: 62,
      child: ListView.separated(  // daftar tanggal horizontal dengan pemisah jarak
        controller: _gulir, // [5]
        scrollDirection: Axis.horizontal,
        itemCount: hari.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {  // bangun satu kotak tanggal untuk indeks ke-i
          final d = hari[i];  // tanggal pada posisi saat ini
          final aktif = d == _tanggal;  // cek apakah tanggal ini sedang dipilih
          return InkWell(  // area tekan untuk memilih tanggal
            borderRadius: BorderRadius.circular(10),
            onTap: () => _pilihTanggal(d),  // muat riwayat untuk tanggal ini
            child: Container(  // kotak tanggal dengan sorotan jika aktif
              width: 52,
              decoration: BoxDecoration(
                color: aktif ? AppColors.headerGreen : AppColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: aktif ? AppColors.headerGreen : AppColors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _hariPendek[d.weekday - 1],  // tampilkan singkatan nama hari
                    style: TextStyle(
                      fontSize: 11,
                      color: aktif ? Colors.white : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    '${d.day}',  // tampilkan angka tanggal
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: aktif ? Colors.white : AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _ringkasan() {  // baris empat kotak penghitung status kehadiran
    Widget kotak(String label, int jumlah, Color warna) => Expanded(  // helper satu kotak ringkasan status
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: warna, width: 1.6),
            ),
            child: Column(
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textDark)),
                Text(
                  '$jumlah',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        );

    return Row(  // susun keempat kotak ringkasan sejajar
      children: [
        kotak('Hadir', _hitung(StatusKehadiran.hadir), _hijauHadir),  // jumlah siswa berstatus hadir
        const SizedBox(width: 10),
        kotak('Izin', _hitung(StatusKehadiran.izin), AppColors.accentOrange),  // jumlah siswa berstatus izin
        const SizedBox(width: 10),
        kotak('Sakit', _hitung(StatusKehadiran.sakit), AppColors.accentBlue),  // jumlah siswa berstatus sakit
        const SizedBox(width: 10),
        kotak('Alfa', _hitung(StatusKehadiran.alpa), AppColors.accentRed),  // jumlah siswa berstatus alfa
      ],
    );
  }

  Widget _isiDaftar() {  // pilih tampilan daftar siswa sesuai kondisi data
    if (_tanggal == null) {  // tampilkan kosong bila bulan belum punya hari efektif
      return const EmptyState(  // state kosong belum ada hari efektif
        message: 'Belum ada hari efektif pada bulan ini.',
        icon: Icons.event_busy,
      );
    }
    if (_memuat) {  // tampilkan indikator saat memuat data
      return const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator());  // spinner pemuatan daftar
    }
    if (_galat != null) {  // tampilkan galat bila permintaan gagal
      return ErrorState(message: _galat!, onRetry: _muat);  // widget error dengan tombol coba lagi
    }
    final data = _data;  // salin data hasil muat ke variabel lokal
    if (data == null || data.items.isEmpty) {  // tampilkan kosong bila tidak ada siswa aktif
      return const EmptyState(message: 'Belum ada siswa aktif di kelas ini.');  // pesan kelas tanpa siswa
    }
    if (data.libur) {  // tampilkan info bila tanggal terpilih hari libur
      return const EmptyState(  // state kosong khusus hari libur
        message: 'Hari libur, tidak ada absensi pada tanggal ini.',
        icon: Icons.beach_access_outlined,
      );
    }
    if (data.items.every((s) => s.status == null)) {  // cek apakah semua siswa belum diabsen
      return EmptyState(  // state kosong saat absensi belum diisi
        message: 'Absensi ${DateFormatter.lengkap(_tanggal!)} belum diisi.',
        icon: Icons.fact_check_outlined,
      );
    }
    return _tabel(data.items);  // tampilkan tabel kehadiran siswa
  }

  Widget _tabel(List<AbsensiBaris> items) {  // tabel daftar siswa dan status kehadirannya
    return Container(  // wadah kartu tabel dengan sudut membulat
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(  // baris kepala tabel berwarna krem
            color: AppColors.cardBeige,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: const Row(
              children: [
                SizedBox(width: 34, child: Text('No.', style: _gayaKepala)),
                Expanded(child: Text('Nama Siswa', style: _gayaKepala)),
                SizedBox(
                  width: 80,
                  child: Text('Status', textAlign: TextAlign.center, style: _gayaKepala),
                ),
              ],
            ),
          ),
          for (var i = 0; i < items.length; i++) _baris(items[i], i, i == items.length - 1),  // bangun setiap baris data siswa
        ],
      ),
    );
  }

  static const _gayaKepala =  // gaya teks untuk judul kolom tabel
      TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark);

  Widget _baris(AbsensiBaris s, int i, bool terakhir) {  // satu baris data siswa dalam tabel
    return Container(  // wadah baris dengan garis pemisah bawah
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: terakhir ? null : const Border(bottom: BorderSide(color: Color(0xFFEFEBDD))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${s.nomorAbsen ?? i + 1}.',  // tampilkan nomor absen atau urutan indeks
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
          ),
          Expanded(
            child: Text(
              s.nama,  // tampilkan nama lengkap siswa
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          SizedBox(width: 80, child: Center(child: _chip(s.status))),  // lencana status kehadiran siswa
        ],
      ),
    );
  }

  Widget _chip(StatusKehadiran? st) {  // lencana kapsul berwarna sesuai status
    final (teks, warna) = switch (st) {  // petakan status ke label dan warna
      StatusKehadiran.hadir => ('Hadir', _hijauHadir),  // label hijau untuk hadir
      StatusKehadiran.izin => ('Izin', const Color(0xFFFFB74D)),  // label oranye untuk izin
      StatusKehadiran.sakit => ('Sakit', const Color(0xFF4DA3F0)),  // label biru untuk sakit
      StatusKehadiran.alpa => ('Alfa', const Color(0xFFE57373)),  // label merah untuk alfa
      null => ('Belum', const Color(0xFFBDBDBD)),  // label abu-abu jika belum diisi
    };
    return Container(  // wadah kapsul lencana status
      width: 70,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(13)),
      child: Text(
        teks,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}