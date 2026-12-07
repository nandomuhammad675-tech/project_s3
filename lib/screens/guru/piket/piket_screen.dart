import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/piket_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/piket_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';

/// Jadwal Piket Guru: form tambah/ubah piket per hari + enam kartu hari (Senin sampai Sabtu).
/// Memilih hari yang sudah punya piket otomatis membuka mode ubah (satu piket per hari).
class PiketGuruScreen extends StatefulWidget {  // layar pengelolaan jadwal piket guru
  const PiketGuruScreen({super.key});  // konstruktor layar jadwal piket

  @override
  State<PiketGuruScreen> createState() => _PiketGuruScreenState();  // buat objek state jadwal piket
}

class _PiketGuruScreenState extends State<PiketGuruScreen> {  // pengelola state layar jadwal piket
  static const _hariApi = ['senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu'];  // daftar nilai hari sesuai format API
  static const _namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];  // label nama hari untuk tampilan UI

  List<PiketModel> _piket = const [];  // daftar jadwal piket yang sudah tersimpan
  List<SiswaKelasModel> _siswa = const [];  // daftar seluruh siswa aktif di kelas
  bool _memuat = true;  // penanda proses muat data awal
  String? _galatMuat;  // pesan galat jika gagal memuat data

  String? _hari; // hari yang sedang dikerjakan di form
  PiketModel? _diubah; // null = mode tambah
  final List<int> _terpilih = []; // id siswa bertugas, urut sesuai pemilihan
  bool _menyimpan = false;  // penanda proses simpan atau hapus ke server
  String? _pesan;  // pesan validasi atau galat pada form

  final _scroll = ScrollController();  // kontroler gulir untuk kembali ke atas form

  @override
  void initState() {  // inisialisasi state saat layar dibuka
    super.initState();
    _muat();  // muat jadwal piket dan daftar siswa awal
  }

  @override
  void dispose() {  // bersihkan kontroler saat layar ditutup
    _scroll.dispose();  // lepas kontroler gulir dari memori
    super.dispose();
  }

  // ===================== Data =====================

  /// [senyap] true = muat ulang tanpa mengganti layar dengan indikator/galat (setelah simpan).
  Future<void> _muat({bool senyap = false}) async {  // muat jadwal piket dan siswa secara paralel
    try {  // mulai permintaan data ke server
      final hasil = await Future.wait<dynamic>([  // jalankan dua permintaan API bersamaan
        PiketService.daftar(),  // ambil daftar jadwal piket kelas
        PiketService.siswa(),  // ambil daftar siswa kelas
      ]);
      if (!mounted) return;  // hentikan jika widget sudah tidak aktif
      setState(() {  // perbarui state dengan data terbaru
        _piket = hasil[0] as List<PiketModel>;  // simpan daftar jadwal piket
        _siswa = hasil[1] as List<SiswaKelasModel>;  // simpan daftar siswa kelas
        _memuat = false;  // matikan indikator loading
        _galatMuat = null;  // hapus pesan galat sebelumnya
      });
    } catch (e) {  // tangani kegagalan saat memuat data
      if (!mounted || senyap) return;  // abaikan jika layar hilang atau muat senyap
      setState(() {  // tampilkan galat di state layar
        _galatMuat = pesanDariError(e);  // ubah error jadi pesan ramah pengguna
        _memuat = false;  // matikan indikator loading
      });
    }
  }

  void _cobaLagi() {  // muat ulang data setelah terjadi galat
    setState(() {  // reset tampilan ke kondisi memuat
      _memuat = true;
      _galatMuat = null;
    });
    _muat();  // panggil ulang fungsi muat data
  }

  PiketModel? _cari(String hari) {  // cari jadwal piket berdasarkan nama hari
    for (final p in _piket) {  // telusuri daftar jadwal yang tersedia
      if (p.hari == hari) return p;  // kembalikan jadwal jika hari cocok
    }
    return null;  // kembalikan null jika hari belum ada jadwal
  }

  String _namaSiswa(int id) {  // cari nama siswa berdasarkan ID
    for (final s in _siswa) {  // telusuri daftar siswa aktif
      if (s.idSiswa == id) return s.nama;  // kembalikan nama jika ID cocok
    }
    return 'Siswa #$id';  // fallback teks jika siswa tidak ditemukan
  }

  // ===================== Form =====================

  void _reset() {  // kosongkan seluruh isian form ke mode awal
    setState(() {  // reset hari, target ubah, dan pilihan siswa
      _hari = null;
      _diubah = null;
      _terpilih.clear();
      _pesan = null;
      _menyimpan = false;
    });
  }

  /// Dipakai dropdown Hari dan tombol Ubah/Tambah di kartu.
  /// Hari yang sudah punya piket -> mode ubah (siswa terisi). Hari kosong -> mode tambah.
  void _fokusHari(String hari) {  // muat hari terpilih ke form tambah atau ubah
    final ada = _cari(hari);  // periksa apakah hari sudah punya jadwal
    setState(() {  // perbarui state form sesuai jadwal hari
      _pesan = null;
      _hari = hari;
      if (ada != null) {  // masuk mode ubah jika jadwal sudah ada
        _diubah = ada;  // simpan referensi jadwal yang sedang diubah
        _terpilih  // isi chip dengan siswa dari jadwal tersimpan
          ..clear()
          ..addAll(ada.siswa.map((s) => s.idSiswa));
      } else {  // masuk mode tambah untuk hari yang kosong
        if (_diubah != null) _terpilih.clear(); // pindah dari mode ubah ke hari kosong
        _diubah = null;  // pastikan mode ubah dinonaktifkan
      }
    });
  }

  void _keAtas() {  // gulir layar mulus ke bagian atas form
    if (_scroll.hasClients) {  // pastikan kontroler sudah terpasang ke ListView
      _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);  // animasikan gulir menuju posisi paling atas
    }
  }

  Future<void> _simpan() async {  // simpan jadwal piket baru atau pembaruan ke server
    if (_menyimpan) return; // cegah ketukan ganda
    if (_hari == null) {  // validasi hari wajib dipilih
      setState(() => _pesan = 'Pilih hari terlebih dahulu.');  // tampilkan pesan peringatan pilih hari
      return;
    }
    if (_terpilih.isEmpty) {  // validasi minimal satu siswa piket dipilih
      setState(() => _pesan = 'Pilih minimal satu siswa piket.');  // tampilkan pesan peringatan pilih siswa
      return;
    }

    setState(() {  // aktifkan status menyimpan dan bersihkan pesan lama
      _menyimpan = true;
      _pesan = null;
    });

    final mengubah = _diubah != null;  // tentukan apakah operasi berupa ubah atau tambah
    try {  // kirim data jadwal piket ke API
      if (mengubah) {  // panggil endpoint ubah jadwal piket
        await PiketService.ubah(_diubah!.idPiket, idSiswa: List.of(_terpilih));  // kirim daftar siswa piket terbaru
      } else {  // panggil endpoint tambah jadwal piket baru
        await PiketService.tambah(hari: _hari!, idSiswa: List.of(_terpilih));  // kirim hari dan daftar siswa piket
      }
      if (!mounted) return;  // hentikan jika layar sudah ditutup
      _reset();  // bersihkan form setelah berhasil simpan
      _tampilkanPesan(mengubah ? 'Jadwal piket diperbarui.' : 'Jadwal piket tersimpan.', jenis: JenisNotifikasi.berhasil);  // tampilkan notifikasi sukses sesuai mode
      await _muat(senyap: true);  // segarkan kartu jadwal secara senyap
    } catch (e) {  // tangani kegagalan saat menyimpan jadwal
      _gagal(e);  // proses dan tampilkan pesan galat
    }
  }

  Future<void> _hapus() async {  // hapus jadwal piket hari yang sedang diubah
    final piket = _diubah;  // ambil jadwal piket target penghapusan
    if (piket == null || _menyimpan) return;  // abaikan jika tidak ada target atau sedang proses

    final yakin = await showDialog<bool>(  // tampilkan dialog konfirmasi sebelum menghapus
      context: context,
      builder: (ctx) => AlertDialog(  // kotak dialog peringatan hapus jadwal
        title: Text('Hapus piket hari ${_namaHari[_hariApi.indexOf(piket.hari)]}?'),
        content: const Text('Daftar siswa piket hari ini ikut terhapus.'),
        actions: [
          TextButton(  // tombol batal menghapus jadwal
            onPressed: () => Navigator.of(ctx).pop(false),  // tutup dialog dengan hasil batal
            child: const Text('Batal'),
          ),
          TextButton(  // tombol konfirmasi hapus jadwal
            onPressed: () => Navigator.of(ctx).pop(true),  // tutup dialog dengan hasil setuju hapus
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFFF0000))),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;  // batal jika ditolak atau layar sudah hilang

    setState(() {  // tandai proses penghapusan sedang berjalan
      _menyimpan = true;
      _pesan = null;
    });
    try {  // kirim permintaan hapus jadwal ke API
      await PiketService.hapus(piket.idPiket);  // hapus jadwal berdasarkan ID piket
      if (!mounted) return;  // hentikan jika widget tidak aktif
      _reset();  // kosongkan form setelah jadwal dihapus
      _tampilkanPesan('Jadwal piket dihapus.', jenis: JenisNotifikasi.berhasil);  // tampilkan notifikasi sukses hapus
      await _muat(senyap: true);  // segarkan daftar jadwal secara senyap
    } catch (e) {  // tangani kegagalan saat menghapus jadwal
      _gagal(e);  // proses dan tampilkan pesan galat
    }
  }

  void _gagal(Object e) {  // olah error simpan atau hapus menjadi pesan form
    if (!mounted) return;  // batal ubah state jika layar hilang
    String pesan;
    if (e is ApiException) {  // periksa apakah error berasal dari respons API
      // Tanpa kode status = jaringan putus/timeout: pilihan tetap di layar.
      pesan = e.statusCode == null  // bedakan gangguan koneksi dengan galat validasi server
          ? 'Belum tersimpan. Periksa koneksi lalu coba lagi.'
          : (e.errors.values.firstOrNull ?? e.message);
    } else {  // tangani jenis error umum lainnya
      pesan = pesanDariError(e);  // ubah error umum menjadi teks ramah pengguna
    }
    setState(() {  // hentikan status menyimpan dan tampilkan pesan galat
      _menyimpan = false;
      _pesan = pesan;
    });
  }

  void _tampilkanPesan(String teks, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // helper tampilkan notifikasi mengambang
    tampilkanNotifikasi(context, teks, jenis: jenis);  // teruskan notifikasi ke widget global
  }

  // ===================== Tampilan =====================

    @override
  Widget build(BuildContext context) {  // bangun struktur utama layar jadwal piket
    return Scaffold(  // kerangka halaman utama
      body: LayarBerheader(title: 'Jadwal Piket', builder: _isiLayar),  // tata letak standar dengan header melengkung
    );
  }

  Widget _isiLayar(double tinggiHeader) {  // susun konten layar sesuai status data
    if (_memuat) {  // tampilkan loading saat data sedang diambil
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: const LoadingIndicator(),  // indikator memuat data
      );
    }
    if (_galatMuat != null) {  // tampilkan tampilan galat jika muat gagal
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: ErrorState(message: _galatMuat!, onRetry: _cobaLagi),  // tampilan error dengan tombol coba lagi
      );
    }

    final sekarang = DateTime.now();  // ambil tanggal hari ini untuk hitung minggu
    // Minggu: tampilkan minggu depan. Selain itu: minggu berjalan.
    final awal = sekarang.weekday == DateTime.sunday  // hitung tanggal hari Senin acuan
        ? sekarang.day + 1
        : sekarang.day - (sekarang.weekday - 1);
    final hariIni = sekarang.weekday == DateTime.sunday ? null : _hariApi[sekarang.weekday - 1];  // tentukan kunci hari ini untuk lencana

    return RefreshIndicator(  // dukung tarik ke bawah untuk segarkan jadwal
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(senyap: true),  // muat ulang data secara senyap saat ditarik
      child: ListView(  // daftar gulir berisi form dan kartu mingguan
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, tinggiHeader + 20, 16, 28),
        children: [
          _kartuForm(),  // tampilkan kartu formulir tambah atau ubah piket
          const SizedBox(height: 24),
          const Row(  // judul bagian daftar jadwal piket mingguan
            children: [
              Icon(Icons.event_note, size: 24, color: AppColors.headerGreen),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Jadwal Piket Mingguan Murid Minggu Ini',
                  style: TextStyle(fontSize: 13, color: AppColors.textDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _hariApi.length; i++)  // iterasi enam hari dari Senin sampai Sabtu
            _kartuHari(  // tampilkan kartu jadwal untuk tiap hari
              i,
              DateTime(sekarang.year, sekarang.month, awal + i),
              _hariApi[i] == hariIni,
            ),
        ],
      ),
    );
  }

  Widget _kartuForm() {  // bangun kartu formulir tambah atau ubah jadwal piket
    final mengubah = _diubah != null;  // cek apakah form berada di mode ubah
    final sisa = _siswa.where((s) => !_terpilih.contains(s.idSiswa)).toList();  // saring siswa yang belum dipilih

    return Container(  // wadah kartu form berbingkai putih
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(  // susun header form, input, dan tombol aksi
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(  // bagian header kartu form dengan ikon dan judul
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.cleaning_services, size: 28, color: AppColors.headerGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(  // judul form sesuai mode tambah atau ubah
                      mengubah ? 'Ubah Jadwal Piket' : 'Tambah Jadwal Piket',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Tentukan siswa piket untuk hari tertentu',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _label('Hari'),  // label dropdown pemilihan hari piket
          Container(  // wadah kotak berbingkai untuk dropdown hari
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: _kotak(),
            child: DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
              child: DropdownButton<String>(  // dropdown pemilihan hari Senin sampai Sabtu
                isExpanded: true,
                value: _hari,
                hint: const Text('Pilih Hari', style: TextStyle(fontSize: 14, color: AppColors.textHint)),
                icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
                style: const TextStyle(fontSize: 14, color: AppColors.textDark),
                items: [
                  for (var i = 0; i < _hariApi.length; i++)  // buat opsi untuk setiap hari kerja
                    DropdownMenuItem<String>(value: _hariApi[i], child: Text(_namaHari[i])),
                ],
                onChanged: _menyimpan ? null : (v) => v == null ? null : _fokusHari(v),  // muat hari terpilih ke form
              ),
            ),
          ),
          const SizedBox(height: 16),
          _label('Siswa Piket'),  // label pemilih siswa petugas piket
          Container(  // wadah kotak berisi chip terpilih dan dropdown tambah
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
            decoration: _kotak(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_terpilih.isNotEmpty)  // tampilkan deretan chip jika ada siswa terpilih
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Wrap(  // susun chip siswa agar otomatis pindah baris
                      spacing: 8,
                      runSpacing: 8,
                      children: _terpilih.map(_chip).toList(),  // ubah ID siswa terpilih menjadi widget chip
                    ),
                  ),
                DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
                  child: DropdownButton<int>(  // dropdown untuk menambahkan siswa ke daftar
                    isExpanded: true,
                    value: null, // selalu menampilkan hint; pilihan masuk ke chip di atas
                    hint: Text(
                      sisa.isEmpty ? 'Semua murid sudah dipilih' : '+ Tambah Murid',
                      style: const TextStyle(fontSize: 14, color: AppColors.textHint),
                    ),
                    icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
                    style: const TextStyle(fontSize: 14, color: AppColors.textDark),
                    items: sisa  // ubah sisa siswa belum dipilih menjadi opsi
                        .map((s) => DropdownMenuItem<int>(
                              value: s.idSiswa,
                              child: Text(s.label, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: _menyimpan  // tambahkan ID siswa terpilih ke daftar chip
                        ? null
                        : (v) {
                            if (v != null) setState(() => _terpilih.add(v));  // masukkan siswa ke daftar terpilih
                          },
                  ),
                ),
              ],
            ),
          ),
          if (_pesan != null) ...[  // tampilkan pesan validasi atau galat bila ada
            const SizedBox(height: 12),
            Text(_pesan!, style: const TextStyle(fontSize: 13, color: AppColors.accentRed)),  // teks pesan kesalahan berwarna merah
          ],
          const SizedBox(height: 20),
          Row(  // baris tombol aksi Batal dan Simpan
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(  // tombol batal untuk mereset isian form
                    onPressed: _menyimpan ? null : _reset,  // kosongkan form saat ditekan
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textDark,
                      backgroundColor: AppColors.white,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text('Batal', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(  // tombol utama simpan jadwal piket
                    onPressed: _menyimpan ? null : _simpan,  // kirim jadwal piket ke server
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.primary,
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: _menyimpan  // ganti label dengan spinner saat menyimpan
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),  // indikator proses simpan
                          )
                        : Text(
                            mengubah ? 'Simpan' : 'Simpan',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
              ),
            ],
          ),
          if (mengubah) ...[  // tampilkan tombol hapus hanya saat mode ubah
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(  // tombol hapus jadwal piket hari terpilih
                onPressed: _menyimpan ? null : _hapus,  // buka konfirmasi hapus jadwal
                icon: const Icon(Icons.delete_outline, size: 20),
                label: const Text('Hapus Jadwal', style: TextStyle(fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accentRed,
                  backgroundColor: AppColors.accentRed.withValues(alpha: 0.06),
                  side: BorderSide(color: AppColors.accentRed.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(int id) {  // bangun chip nama siswa dengan tombol hapus
    return Container(  // wadah pil berwarna krem untuk nama siswa
      padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
      decoration: BoxDecoration(
        color: const Color(0xFFE6E2D3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(  // tombol silang untuk keluarkan siswa dari pilihan
            borderRadius: BorderRadius.circular(12),
            onTap: _menyimpan ? null : () => setState(() => _terpilih.remove(id)),  // hapus ID siswa dari daftar terpilih
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close, size: 16, color: AppColors.textDark),
            ),
          ),
          Flexible(
            child: Text(
              _namaSiswa(id),  // tampilkan nama siswa sesuai ID
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.textTab),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuHari(int i, DateTime tanggal, bool hariIni) {  // bangun satu kartu jadwal piket per hari
    final api = _hariApi[i];  // ambil kunci hari format API
    final p = _cari(api);  // cari data piket tersimpan untuk hari ini
    final dikerjakan = _hari == api;  // cek apakah kartu sedang aktif di form
    final adaSiswa = p != null && p.siswa.isNotEmpty;  // cek apakah hari sudah memiliki siswa piket

    return Container(  // wadah kartu hari dengan sorotan border aktif
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: dikerjakan ? AppColors.primary : AppColors.border,
          width: dikerjakan ? 1.5 : 1,
        ),
      ),
      child: Row(  // sejajarkan informasi jadwal dan tombol aksi
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(  // baris nama hari dan lencana hari ini
                  children: [
                    Text(
                      _namaHari[i],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (hariIni) ...[  // tampilkan lencana penanda jika cocok hari ini
                      const SizedBox(width: 8),
                      Container(  // lencana hijau bertuliskan Hari ini
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3F1DC),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Hari ini',
                          style: TextStyle(fontSize: 11, color: AppColors.success),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(  // tampilkan tanggal lengkap untuk hari tersebut
                  '${tanggal.day} ${DateFormatter.bulanTahun(tanggal)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 10),
                Text(  // tampilkan daftar nama siswa atau status kosong
                  adaSiswa ? p.namaSiswa : 'Belum ada siswa piket',
                  style: TextStyle(
                    fontSize: 13,
                    color: adaSiswa ? AppColors.textDark : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(  // tombol aksi Tambah atau Ubah jadwal hari
            borderRadius: BorderRadius.circular(6),
            onTap: _menyimpan  // fokuskan hari ke form lalu gulir ke atas
                ? null
                : () {
                    _fokusHari(api);  // muat jadwal hari ke dalam form
                    _keAtas();  // gulir layar ke bagian form di atas
                  },
            child: Container(  // tampilan tombol ungu muda dengan ikon dan teks
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFD9DDF7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    p == null ? Icons.add : Icons.edit,
                    size: 14,
                    color: const Color(0xFF3B4BB8),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    p == null ? 'Tambah' : 'Ubah',
                    style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String teks) {  // widget label di atas input form
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textHint,
        ),
      ),
    );
  }

  BoxDecoration _kotak() => BoxDecoration(  // dekorasi kotak putih berbingkai standar
        color: AppColors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      );
}