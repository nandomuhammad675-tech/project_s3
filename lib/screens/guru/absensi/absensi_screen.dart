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

/// Absensi Harian Guru (Dokumen 02 bagian 2.5).
/// Alur: pilih tanggal -> Tandai Semua Hadir -> ubah yang tidak hadir -> Simpan.
/// Satu permintaan untuk seluruh siswa; tombol Simpan mati saat proses (cegah ketukan ganda).
/// Hari Minggu dan hari libur: Simpan mati. Hari Sabtu boleh diisi.
class AbsensiGuruScreen extends StatefulWidget {  // halaman input absensi harian guru
  const AbsensiGuruScreen({super.key});  // konstruktor layar absensi guru

  @override
  State<AbsensiGuruScreen> createState() => _AbsensiGuruScreenState();  // buat state layar absensi
}

class _AbsensiGuruScreenState extends State<AbsensiGuruScreen> {  // pengelola state layar absensi
  static const _hijauHadir = Color(0xFF00D632);  // warna hijau untuk status hadir
  static const _emasIzin = Color(0xFFB5A55A);  // warna emas untuk teks izin

  List<AbsensiBaris> _siswa = const [];  // daftar siswa beserta status absensinya
  final Map<int, StatusKehadiran> _status = {}; // id_siswa -> pilihan (tidak ada = belum diisi)
  DateTime _tanggal = _tanpaJam(DateTime.now());  // tanggal absensi yang sedang dipilih

  bool _memuat = true; // memuat daftar siswa (pertama kali)
  String? _galat;  // pesan error saat muat awal
  bool _memuatTanggal = false; // memuat isian untuk tanggal terpilih
  String? _galatTanggal;  // pesan error saat ganti tanggal

  bool _libur = false;  // penanda apakah tanggal terpilih hari libur
  // Keadaan di server (untuk menentukan mana yang baru (POST) dan mana yang dikoreksi (PUT)).
  final Map<int, int> _idAbsensi = {}; // id_siswa -> id_absensi (hanya yang sudah tercatat)
  final Map<int, StatusKehadiran> _statusServer = {}; // id_siswa -> status tersimpan
  bool _menyimpan = false;  // status proses penyimpanan sedang berlangsung
  bool _perluCekUlang = false; // simpan gagal/bentrok: cocokkan lagi dengan server sebelum simpan ulang
  int _versi = 0; // menolak jawaban lama bila tanggal diganti cepat

  final _cariCtrl = TextEditingController();  // pengontrol teks kolom pencarian siswa
  String _cari = '';  // kata kunci pencarian nama siswa

  static DateTime _tanpaJam(DateTime d) => DateTime(d.year, d.month, d.day);  // hilangkan komponen jam dari tanggal

  /// Tanggal ini sudah pernah diabsen (ada catatan di server) -> tombol "Perbarui".
  bool get _sudahAda => _idAbsensi.isNotEmpty;  // cek apakah absensi tanggal ini sudah tersimpan

  @override
  void initState() {  // inisialisasi layar dan muat data awal
    super.initState();
    _muat(awal: true);  // ambil daftar siswa dan absensi hari ini
  }

  @override
  void dispose() {  // bersihkan resource saat layar ditutup
    _cariCtrl.dispose();  // lepas pengontrol kolom pencarian
    super.dispose();
  }

  // ===================== Data =====================

  void _terapkanServer(AbsensiHari h) {  // salin data tersimpan dari server ke cache lokal
    _idAbsensi.clear();  // kosongkan peta ID absensi lama
    _statusServer.clear();  // kosongkan peta status server lama
    for (final x in h.items) {  // telusuri setiap baris siswa dari server
      if (x.idAbsensi != null && x.status != null) {  // simpan hanya siswa yang sudah tercatat
        _idAbsensi[x.idSiswa] = x.idAbsensi!;
        _statusServer[x.idSiswa] = x.status!;
      }
    }
  }

  /// Memuat siswa + isian untuk tanggal terpilih (satu panggilan GET /api/guru/absensi).
  /// [awal] true = pertama kali (layar penuh memuat); selain itu hanya area daftar.
  Future<void> _muat({bool awal = false}) async {  // muat data siswa dan absensi dari API
    final versi = ++_versi;  // catat nomor permintaan untuk cegah respons usang
    final tgl = _tanggal;  // simpan tanggal yang diminta saat ini
    setState(() {  // tampilkan indikator muat sesuai konteks
      if (awal) {  // muat pertama kali tampilkan loading penuh
        _memuat = true;
        _galat = null;
      } else {  // ganti tanggal hanya muat area daftar
        _memuatTanggal = true;
        _galatTanggal = null;
      }
    });
    try {  // jalankan permintaan GET ke server
      final h = await AbsensiService.lihat(tgl);  // ambil data absensi tanggal terpilih
      if (!mounted || versi != _versi) return;  // abaikan jika layar tutup atau respons usang
      setState(() {  // perbarui state dengan data terbaru dari server
        _siswa = h.items;
        _libur = h.libur;
        _terapkanServer(h);  // catat status dan ID absensi server
        _status  // samakan pilihan di layar dengan status server
          ..clear()
          ..addAll(_statusServer);
        _perluCekUlang = false;
        _memuat = false;
        _memuatTanggal = false;
      });
    } catch (e) {  // tangani kegagalan saat memuat data
      if (!mounted || versi != _versi) return;  // abaikan jika layar tutup atau respons usang
      setState(() {  // simpan pesan galat dan matikan loading
        if (awal) {
          _galat = pesanDariError(e);  // ubah error jadi pesan ramah pengguna
        } else {
          _galatTanggal = pesanDariError(e);  // simpan pesan error khusus area tanggal
        }
        _memuat = false;
        _memuatTanggal = false;
      });
    }
  }

  Future<void> _pilihTanggal() async {  // buka kalender untuk pilih tanggal
    if (_menyimpan) return;  // blokir ganti tanggal saat proses simpan
    final dipilih = await showDatePicker(  // tampilkan dialog pemilih tanggal
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (dipilih == null || !mounted) return;  // batal jika ditutup atau layar hilang
    setState(() => _tanggal = _tanpaJam(dipilih));  // simpan tanggal baru ke state
    _muat();  // muat absensi untuk tanggal baru
  }

  void _semuaHadir() {  // ubah status semua siswa jadi hadir
    setState(() {  // perbarui tampilan setelah ubah massal
      for (final s in _siswa) {
        _status[s.idSiswa] = StatusKehadiran.hadir;
      }
    });
  }

  Future<bool?> _konfirmasi(int belum, bool masaDepan) {  // dialog konfirmasi sebelum simpan
    final baris = <String>[
      if (belum > 0) '$belum siswa belum diisi dan tidak akan disimpan.',
      if (masaDepan) 'Tanggal ini ada di masa depan.',
    ];
    return showDialog<bool>(  // tampilkan dialog konfirmasi ke pengguna
      context: context,
      builder: (ctx) => AlertDialog(  // kotak dialog peringatan konfirmasi
        title: const Text('Simpan absensi?'),
        content: Text(baris.join('\n')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),  // tutup dialog tanpa simpan
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),  // tutup dialog dan lanjut simpan
        ],
      ),
    );
  }

  /// Siswa baru dikirim sekali jalan (POST, transaksi); siswa yang sudah tercatat dan berubah
  /// dikoreksi satu per satu (PUT). Yang sudah berhasil dicatat, tidak dikirim ulang saat mencoba lagi.
  Future<void> _simpan() async {  // kirim data absensi baru dan koreksi ke server
    if (_menyimpan || _libur) return;  // cegah simpan ganda atau di hari libur

    final isi = <int, StatusKehadiran>{  // kumpulkan siswa yang statusnya sudah dipilih
      for (final s in _siswa)
        if (_status[s.idSiswa] != null) s.idSiswa: _status[s.idSiswa]!,
    };
    if (isi.isEmpty) {  // tolak simpan jika belum ada siswa diisi
      _pesan('Pilih status kehadiran siswa dulu.', jenis: JenisNotifikasi.peringatan);  // beri peringatan ke pengguna
      return;
    }
    final belum = _siswa.length - isi.length;  // hitung siswa yang belum diisi
    final masaDepan = _tanggal.isAfter(_tanpaJam(DateTime.now()));  // cek apakah tanggal melebihi hari ini
    if (belum > 0 || masaDepan) {  // minta konfirmasi jika belum lengkap atau masa depan
      final lanjut = await _konfirmasi(belum, masaDepan);  // tunggu keputusan pengguna dari dialog
      if (lanjut != true || !mounted) return;  // batal jika pengguna menolak atau layar hilang
    }

    setState(() => _menyimpan = true);  // aktifkan indikator loading dan kunci tombol
    try {  // jalankan proses kirim ke API
      if (_perluCekUlang) {  // sinkronkan ulang data server bila sebelumnya gagal
        // Simpan sebelumnya gagal/bentrok: cocokkan dulu dengan isi di server (pilihan di layar tetap).
        final h = await AbsensiService.lihat(_tanggal);  // ambil keadaan terbaru dari server
        _terapkanServer(h);  // perbarui cache ID dan status server
      }

      final baru = <int, StatusKehadiran>{  // pisahkan siswa yang belum tercatat di server
        for (final e in isi.entries)
          if (!_idAbsensi.containsKey(e.key)) e.key: e.value,
      };
      final koreksi = <int>[  // pisahkan siswa tercatat yang statusnya berubah
        for (final e in isi.entries)
          if (_idAbsensi.containsKey(e.key) && _statusServer[e.key] != e.value) e.key,
      ];
      if (baru.isEmpty && koreksi.isEmpty) {  // hentikan jika tidak ada perubahan data
        if (!mounted) return;  // pastikan layar masih aktif
        setState(() => _menyimpan = false);  // matikan status menyimpan
        _pesan('Tidak ada perubahan untuk disimpan.', jenis: JenisNotifikasi.info);  // kabari tidak ada perubahan
        return;
      }

      if (baru.isNotEmpty) {  // kirim semua data baru dalam satu POST
        await AbsensiService.simpanBaru(_tanggal, baru);  // simpan absensi baru ke server
        // Ambil id_absensi yang baru dibuat server supaya koreksi berikutnya bisa dilakukan.
        _terapkanServer(await AbsensiService.lihat(_tanggal));  // muat ulang ID absensi yang baru terbentuk
      }
      for (final id in koreksi) {  // kirim pembaruan status satu per satu via PUT
        await AbsensiService.ubah(_idAbsensi[id]!, isi[id]!);  // perbarui status absensi siswa di server
        _statusServer[id] = isi[id]!;  // catat status terbaru agar tidak dikirim ulang
      }

      if (!mounted) return;  // batal perbarui UI jika layar sudah tutup
      setState(() {  // matikan loading dan reset penanda cek ulang
        _menyimpan = false;
        _perluCekUlang = false;
      });
      _pesan('Absensi tersimpan', jenis: JenisNotifikasi.berhasil);  // tampilkan notifikasi sukses
    } on ApiException catch (e) {  // tangani error khusus respons API
      if (!mounted) return;  // abaikan jika layar sudah ditutup
      final jaringan = e.statusCode == null || e.statusCode! >= 500;  // deteksi gangguan jaringan atau server 5xx
      setState(() {  // matikan loading dan tandai cek ulang bila perlu
        _menyimpan = false;
        // Jaringan putus atau 409 (sudah ada): cocokkan lagi dengan server di percobaan berikutnya.
        if (jaringan || e.statusCode == 409) _perluCekUlang = true;
      });
      // Isian tetap di layar. 409/422: pesan server apa adanya.
      _pesan(jaringan ? 'Belum tersimpan. Periksa koneksi lalu coba lagi.' : e.message, jenis: JenisNotifikasi.gagal);  // tampilkan pesan gagal simpan
    } catch (_) {  // tangani error tak terduga lainnya
      if (!mounted) return;  // abaikan jika layar sudah ditutup
      setState(() {  // matikan loading dan jadwalkan sinkronisasi ulang
        _menyimpan = false;
        _perluCekUlang = true;
      });
      _pesan('Belum tersimpan. Periksa koneksi lalu coba lagi.', jenis: JenisNotifikasi.gagal);  // tampilkan notifikasi gagal koneksi
    }
  }

  void _pesan(String teks, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // helper tampilkan notifikasi ke pengguna
    tampilkanNotifikasi(context, teks, jenis: jenis);  // panggil utilitas notifikasi aplikasi
  }

  int _hitung(StatusKehadiran st) =>  // hitung jumlah siswa dengan status tertentu
      _siswa.where((s) => _status[s.idSiswa] == st).length;

  int get _belumDiisi => _siswa.where((s) => _status[s.idSiswa] == null).length;  // hitung siswa yang belum punya status

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {  // bangun struktur utama layar absensi
    return Scaffold(  // kerangka halaman dengan header dan bilah bawah
      body: LayarBerheader(title: 'Absensi Harian', builder: _isiLayar),  // konten utama dengan header hijau
      bottomNavigationBar: _bilahBawah(),  // bilah aksi simpan di bagian bawah
    );
  }

  Widget _isiLayar(double tinggiHeader) {  // bangun isi konten berdasarkan kondisi state
    if (_memuat) {  // tampilkan loading penuh saat muat awal
      return Padding(padding: EdgeInsets.only(top: tinggiHeader), child: const LoadingIndicator());  // indikator muat awal
    }
    if (_galat != null) {  // tampilkan state error jika muat awal gagal
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: ErrorState(message: _galat!, onRetry: () => _muat(awal: true)),  // tampilan galat dengan tombol coba lagi
      );
    }
    if (_siswa.isEmpty) {  // tampilkan state kosong jika kelas tanpa siswa
      return Padding(
        padding: EdgeInsets.only(top: tinggiHeader),
        child: const EmptyState(message: 'Belum ada siswa aktif di kelas ini.'),  // pesan belum ada siswa
      );
    }

    final kata = _cari.trim().toLowerCase();  // rapikan kata kunci pencarian
    final tampil = kata.isEmpty  // saring daftar siswa berdasarkan nama
        ? _siswa
        : _siswa.where((s) => s.nama.toLowerCase().contains(kata)).toList();

    return ListView(  // daftar gulir vertikal berisi kontrol dan siswa
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,  // tutup keyboard saat layar digulir
      padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 20),
      children: [
        _kartuTanggal(),  // pemilih tanggal absensi
        const SizedBox(height: 18),
        const Text(
          'Ringkasan Kehadiran',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textDark),
        ),
        const SizedBox(height: 10),
        _ringkasan(),  // empat kotak ringkasan jumlah status
        const SizedBox(height: 16),
        _kolomCari(),  // kolom pencarian nama siswa
        const SizedBox(height: 14),
        if (_memuatTanggal)  // tampilkan loading saat berganti tanggal
          const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingIndicator())
        else if (_galatTanggal != null)  // tampilkan error khusus pemuatan tanggal
          ErrorState(message: _galatTanggal!, onRetry: _muat)  // widget galat dengan coba ulang
        else if (_libur)  // tampilkan banner informasi jika hari libur
          _bannerLibur()  // kotak pemberitahuan hari libur
        else ...[  // tampilkan tombol massal dan kartu siswa
          Align(alignment: Alignment.centerRight, child: _tombolSemuaHadir()),  // tombol cepat tandai semua hadir
          const SizedBox(height: 12),
          if (tampil.isEmpty)  // pesan saat hasil pencarian kosong
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text('Siswa tidak ditemukan.', style: TextStyle(color: AppColors.textMuted)),
              ),
            )
          else  // tampilkan kartu absensi tiap siswa hasil filter
            for (final s in tampil) _kartuSiswa(s),  // bangun kartu pilihan status per siswa
        ],
      ],
    );
  }

  Widget _kartuTanggal() {  // kartu pemilih tanggal absensi
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(  // area tekan untuk membuka kalender
        onTap: _menyimpan ? null : _pilihTanggal,  // nonaktifkan saat sedang menyimpan
        borderRadius: BorderRadius.circular(10),
        child: Container(  // bingkai putih kartu tanggal
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(  // kotak ikon kalender hijau
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.headerGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.calendar_month, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tanggal Absensi',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  Text(
                    DateFormatter.lengkap(_tanggal),  // format tanggal lengkap berbahasa Indonesia
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
            ],
          ),
        ),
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

  Widget _kolomCari() {  // kolom input pencarian nama siswa
    return TextField(  // kotak teks filter daftar siswa
      controller: _cariCtrl,
      onChanged: (v) => setState(() => _cari = v),  // perbarui kata kunci setiap ketikan
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: 'Cari nama siswa...',
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.textHint),
        prefixIcon: const Icon(Icons.search, color: AppColors.textDark),
        suffixIcon: _cari.isEmpty  // tampilkan tombol hapus hanya saat ada teks
            ? null
            : IconButton(  // tombol bersihkan pencarian
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {  // kosongkan teks dan reset filter
                  _cariCtrl.clear();
                  setState(() => _cari = '');
                },
              ),
        filled: true,
        fillColor: AppColors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: AppColors.headerGreen),
        ),
      ),
    );
  }

  Widget _tombolSemuaHadir() {  // tombol pintas ubah semua siswa jadi hadir
    return ElevatedButton(  // tombol aksi massal berwarna hijau
      onPressed: _menyimpan ? null : _semuaHadir,  // nonaktifkan saat sedang menyimpan
      style: ElevatedButton.styleFrom(
        backgroundColor: _hijauHadir,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: const Text(
        'Tandai Semua Hadir',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _bannerLibur() {  // kotak info saat tanggal terpilih hari libur
    final minggu = _tanggal.weekday == DateTime.sunday;  // cek apakah jatuh pada hari Minggu
    return Container(  // wadah banner peringatan berwarna krem
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accentOrange),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.accentOrange),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              minggu  // bedakan teks hari Minggu dan libur lainnya
                  ? 'Hari Minggu libur, absensi tidak dapat diisi.'
                  : 'Hari libur, absensi tidak dapat diisi.',
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuSiswa(AbsensiBaris s) {  // kartu absensi untuk satu siswa
    final nomor = s.nomorAbsen ?? (_siswa.indexOf(s) + 1);  // pakai nomor absen atau urutan indeks
    return Container(  // bingkai kartu data siswa
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(  // lencana lingkaran nomor urut siswa
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.headerGreen, shape: BoxShape.circle),
                child: Text(
                  '$nomor',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.nama,  // tampilkan nama lengkap siswa
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(  // deretan empat tombol pilihan status
            children: [
              _tombolStatus(s, StatusKehadiran.hadir, 'Hadir', _hijauHadir, _hijauHadir),  // pilihan status hadir
              _tombolStatus(s, StatusKehadiran.izin, 'Izin', _emasIzin, AppColors.accentOrange),  // pilihan status izin
              _tombolStatus(s, StatusKehadiran.sakit, 'Sakit', AppColors.headerGreen, AppColors.accentBlue),  // pilihan status sakit
              _tombolStatus(s, StatusKehadiran.alpa, 'Alfa', AppColors.accentRed, AppColors.accentRed,
                  terakhir: true),  // pilihan status alfa
            ],
          ),
        ],
      ),
    );
  }

  Widget _tombolStatus(  // satu tombol pilihan status kehadiran siswa
    AbsensiBaris s,
    StatusKehadiran st,
    String label,
    Color warnaTeks,
    Color warnaAktif, {
    bool terakhir = false,
  }) {
    final aktif = _status[s.idSiswa] == st;  // cek apakah status ini sedang dipilih
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(right: terakhir ? 0 : 8),
        child: Material(
          color: aktif ? warnaAktif : AppColors.white,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(  // area tekan untuk memilih status
            borderRadius: BorderRadius.circular(6),
            onTap: _menyimpan ? null : () => setState(() => _status[s.idSiswa] = st),  // simpan status terpilih ke state
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: aktif ? warnaAktif : AppColors.textMuted),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: aktif ? Colors.white : warnaTeks,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Bilah bawah yang selalu terlihat: jumlah belum diisi + Simpan/Perbarui.
  Widget? _bilahBawah() {  // bilah bawah berisi ringkasan dan tombol simpan
    if (_memuat || _galat != null || _siswa.isEmpty) return null;  // sembunyikan saat data belum siap
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return null; // keyboard terbuka

    final belum = _belumDiisi;  // ambil jumlah siswa yang belum diisi
    final bisa = !_menyimpan && !_libur && !_memuatTanggal && _galatTanggal == null;  // cek syarat tombol simpan aktif
    return Container(  // wadah bilah bawah dengan garis pemisah atas
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(  // hindari tumpang tindih dengan navigasi sistem
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(  // teks informasi sisa siswa belum diisi
                  _libur
                      ? ''
                      : belum == 0
                          ? 'Semua siswa sudah diisi'
                          : 'Belum diisi: $belum siswa',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
              SizedBox(
                height: 46,
                child: ElevatedButton(  // tombol utama simpan atau perbarui absensi
                  onPressed: bisa ? _simpan : null,  // aktifkan tombol hanya saat syarat terpenuhi
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.headerGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.border,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _menyimpan  // tampilkan spinner saat menyimpan atau teks tombol
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),  // indikator proses simpan
                        )
                      : Text(
                          _sudahAda ? 'Perbarui' : 'Simpan',  // sesuaikan label bila data sudah ada
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}