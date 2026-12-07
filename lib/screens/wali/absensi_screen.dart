import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/semester_toggle.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/sub_page_header.dart';

class AbsensiSiswaScreen extends StatefulWidget {  // halaman riwayat absensi siswa untuk wali
  final bool showBack;  // penanda apakah tombol kembali ditampilkan
  final VoidCallback? onBack;  // aksi khusus saat tombol kembali ditekan
  const AbsensiSiswaScreen({super.key, this.showBack = true, this.onBack});  // konstruktor halaman riwayat absensi

  @override
  State<AbsensiSiswaScreen> createState() => _AbsensiSiswaScreenState();  // buat instance state layar absensi
}

class _AbsensiSiswaScreenState extends State<AbsensiSiswaScreen> {  // pengelola state halaman riwayat absensi
  late Future<_Data> _future = _muat();  // proses pemuatan awal profil dan absensi
  DateTime? _bulanDipilih;  // bulan yang sedang dipilih pada filter
  String? _semester; // null = ikut semester berjalan

  Future<_Data> _muat() async {  // ambil profil anak dan daftar absensi dari API
    final profil = await WaliService.profil();  // muat data profil siswa
    final absensi = await WaliService.absensi();  // muat seluruh riwayat absensi
    return _Data(profil, absensi.items, absensi.tahunAjaran, absensi.semesterAktif);  // gabung hasil ke objek data layar
  }

  void _muatUlang() {  // reset filter dan muat ulang data dari server
    setState(() {  // perbarui state untuk memicu muat ulang
      _bulanDipilih = null;  // kosongkan pilihan bulan agar otomatis terbaru
      _semester = null;  // kembalikan ke semester aktif server
      _future = _muat();  // jalankan ulang permintaan data
    });
  }

  // Bulan yang punya data, urut dari lama ke baru
  static List<DateTime> _daftarBulan(List<AbsensiModel> items) {  // kumpulkan daftar bulan unik yang memiliki data
    final set = <DateTime>{  // himpunan bulan unik tanpa duplikat
      for (final a in items) DateTime(a.tanggal.year, a.tanggal.month),  // ambil tahun dan bulan tiap catatan
    };
    return set.toList()..sort();  // ubah ke list dan urutkan kronologis
  }

  List<AbsensiModel> _bulanIni(List<AbsensiModel> items) {  // saring catatan absensi sesuai bulan terpilih
    final b = _bulanDipilih;  // simpan acuan bulan terpilih
    if (b == null) return const [];  // kembalikan kosong jika belum ada bulan
    final list = items  // mulai saring data per bulan
        .where((a) => a.tanggal.year == b.year && a.tanggal.month == b.month)  // cocokkan tahun dan bulan tanggal
        .toList();  // ubah hasil filter menjadi list
    list.sort((x, y) => y.tanggal.compareTo(x.tanggal)); // terbaru di atas
    return list;  // kembalikan daftar absensi terurut
  }

  int _hitung(List<AbsensiModel> data, StatusKehadiran s) =>  // hitung jumlah absensi berstatus tertentu
      data.where((a) => a.status == s).length;  // saring status cocok lalu ambil panjangnya

  static String _initials(String nama) {  // ambil dua huruf inisial dari nama siswa
    final parts = nama.trim().split(RegExp(r'\s+'));  // pecah nama berdasarkan spasi
    final first = parts.isNotEmpty && parts[0].isNotEmpty ? parts[0][0] : '';  // huruf pertama kata depan
    final second = parts.length > 1 && parts[1].isNotEmpty ? parts[1][0] : '';  // huruf pertama kata kedua jika ada
    return (first + second).toUpperCase();  // gabung inisial dalam huruf kapital
  }

  static String _label(StatusKehadiran s) => switch (s) {  // ubah enum status ke teks tampilan
        StatusKehadiran.hadir => 'Hadir',
        StatusKehadiran.sakit => 'Sakit',
        StatusKehadiran.izin => 'Izin',
        StatusKehadiran.alpa => 'Alpa',
      };

  static Color _warna(StatusKehadiran s) => switch (s) {  // tentukan warna badge per status kehadiran
        StatusKehadiran.hadir => const Color(0xFF2E8B57),
        StatusKehadiran.sakit => const Color(0xFF4B5A2F),
        StatusKehadiran.izin => const Color(0xFFB8A12A),
        StatusKehadiran.alpa => const Color(0xFFE00000),
      };

  @override
  Widget build(BuildContext context) {  // bangun tampilan utama halaman absensi
    final tinggi = AppHeader.tinggi(context); // tinggi header gelombang
    return Scaffold(  // kerangka utama layar
      body: Stack(children: [  // tumpuk konten gulir di bawah header tetap
Positioned.fill(child: FutureBuilder<_Data>(  // bangun UI sesuai status pemuatan data
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {  // tampilkan indikator saat data masih dimuat
                  return Padding(padding: EdgeInsets.only(top: tinggi), child: const LoadingIndicator());  // loading dengan jarak dari header
                }
                if (snap.hasError) {  // tampilkan pesan galat jika gagal muat
                  return Padding(
                    padding: EdgeInsets.only(top: tinggi),
                    child: ErrorState(message: pesanDariError(snap.error!), onRetry: _muatUlang),  // tampilan error dengan tombol coba lagi
                  );
                }
                final d = snap.data!;  // ambil data profil dan absensi yang selesai dimuat
                _semester ??= d.semesterAktif;  // setel semester awal dari semester aktif
                final itemSemester =  // saring absensi berdasarkan semester terpilih
                    d.items.where((a) => a.semester == _semester).toList();  // ambil hanya catatan di semester aktif
                final bulanList = _daftarBulan(itemSemester);  // daftar bulan tersedia pada semester ini
                if (_bulanDipilih == null || !bulanList.contains(_bulanDipilih)) {  // pilih bulan terbaru jika pilihan belum valid
                  _bulanDipilih = bulanList.isEmpty ? null : bulanList.last;  // gunakan bulan terakhir atau null bila kosong
                }
                final data = _bulanIni(itemSemester);  // data absensi khusus bulan yang dipilih

                return ListView(  // daftar vertikal yang bisa digulir
                  padding: EdgeInsets.fromLTRB(20, 20 + tinggi, 20, 24),
                  children: [
                    _kartuSiswa(d.siswa),  // tampilkan kartu identitas siswa
                    const SizedBox(height: 16),
                    SemesterToggle(  // pemilih semester ganjil atau genap
                      tahunAjaran: d.tahunAjaran,
                      semester: _semester!,
                      semesterAktif: d.semesterAktif,
                      onChanged: (v) => setState(() {  // perbarui semester saat tombol diubah
                        _semester = v;  // simpan semester pilihan baru
                        _bulanDipilih = null; // bulan dipilih ulang per semester
                      }),
                    ),
                    const SizedBox(height: 20),
                    if (bulanList.isEmpty)  // tampilkan pesan kosong jika tidak ada data
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'Belum ada data absensi pada semester ini.',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else ...[  // tampilkan filter, ringkasan, dan rincian absensi
                      const Text(
                        'Bulan',
                        style: TextStyle(fontSize: 13, color: AppColors.textHint),
                      ),
                      const SizedBox(height: 8),
                      _pilihBulan(bulanList),  // dropdown pemilih bulan absensi
                      const SizedBox(height: 20),
                      Row(  // baris tiga kotak ringkasan kehadiran
                        children: [
                          _kotakRingkasan(  // kotak total absensi sakit
                            _hitung(data, StatusKehadiran.sakit),
                            'Sakit',
                            const Color(0xFFFBE6D8),
                            _warna(StatusKehadiran.sakit),
                          ),
                          const SizedBox(width: 12),
                          _kotakRingkasan(  // kotak total absensi izin
                            _hitung(data, StatusKehadiran.izin),
                            'Izin',
                            const Color(0xFFFAEBD5),
                            _warna(StatusKehadiran.izin),
                          ),
                          const SizedBox(width: 12),
                          _kotakRingkasan(  // kotak total absensi alpa
                            _hitung(data, StatusKehadiran.alpa),
                            'Alpa',
                            const Color(0xFFFDE0E0),
                            _warna(StatusKehadiran.alpa),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Rincian Kehadiran',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.headerGreen,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...data.map((a) => _itemRincian(d.siswa.nama, a)),  // buat kartu untuk tiap rincian kehadiran
                    ],
                  ],
                );
              },
            )),
Positioned(top: 0, left: 0, right: 0, child: SubPageHeader(title: 'Riwayat Absen', showBack: widget.showBack, onBack: widget.onBack)),  // header gelombang tetap di atas
]),
    );
  }

  Widget _kartuSiswa(SiswaModel s) {  // kartu profil ringkas nama dan kelas siswa
    return Container(  // wadah kartu berbingkai putih
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(  // lingkaran avatar berisi inisial siswa
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEFD2),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: Text(
              _initials(s.nama),  // tampilkan inisial nama siswa
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
                color: AppColors.headerGreen,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.nama,  // tampilkan nama lengkap siswa
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text('Kelas ${s.namaKelas}', style: const TextStyle(fontSize: 13)),  // tampilkan informasi kelas siswa
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pilihBulan(List<DateTime> bulanList) {  // bangun widget dropdown pemilihan bulan
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
        child: DropdownButton<DateTime>(  // daftar pilihan bulan yang tersedia
          value: _bulanDipilih,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textHint,
          ),
          items: bulanList  // ubah daftar bulan menjadi item dropdown
              .map(
                (b) => DropdownMenuItem(
                  value: b,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month,
                        size: 20,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 8),
                      Text(DateFormatter.bulanTahun(b)),  // format tampilan nama bulan dan tahun
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {  // tangani saat bulan baru dipilih
            if (v != null) setState(() => _bulanDipilih = v);  // simpan bulan baru dan perbarui tampilan
          },
        ),
      ),
    );
  }

  Widget _kotakRingkasan(int jumlah, String label, Color bg, Color warna) {  // kotak hitung total per status kehadiran
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(  // angka jumlah hari sesuai status
              '$jumlah',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w500,
                color: warna,
              ),
            ),
            Text(  // keterangan nama status
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: warna,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemRincian(String nama, AbsensiModel a) {  // kartu satu baris riwayat absensi harian
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: 10),
                Text(  // tanggal lengkap pencatatan absensi
                  DateFormatter.lengkap(a.tanggal),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(  // label status kehadiran di sisi kanan
            _label(a.status),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _warna(a.status),
            ),
          ),
        ],
      ),
    );
  }
}

class _Data {  // penampung data gabungan layar absensi
  final SiswaModel siswa;  // data profil siswa
  final List<AbsensiModel> items;  // seluruh daftar catatan absensi
  final String tahunAjaran;  // label tahun ajaran aktif
  final String semesterAktif;  // semester berjalan dari server
  const _Data(this.siswa, this.items, this.tahunAjaran, this.semesterAktif);  // konstruktor penampung data
}