import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/models/kelas_model.dart';
import 'package:si_kesa/models/mapel_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/jadwal_service.dart';
import 'package:si_kesa/services/nilai_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/status_jadwal_chip.dart';

/// Jadwal Mengajar Guru: form tambah/ubah jadwal + jadwal satu minggu (Senin sampai Sabtu).
/// Jadwal milik kelas sendiri dan semester berjalan. Ketuk satu jadwal untuk mengubah atau menghapusnya.
class JadwalMengajarGuruScreen extends StatefulWidget {  // layar kelola jadwal mengajar guru
  const JadwalMengajarGuruScreen({super.key});  // konstruktor layar jadwal mengajar

  @override
  State<JadwalMengajarGuruScreen> createState() => _JadwalMengajarGuruScreenState();  // buat state layar jadwal mengajar
}

class _JadwalMengajarGuruScreenState extends State<JadwalMengajarGuruScreen> {  // pengelola state form dan jadwal mingguan
  static const _hariList = [  // pilihan hari sekolah Senin hingga Sabtu
    ('senin', 'Senin'),
    ('selasa', 'Selasa'),
    ('rabu', 'Rabu'),
    ('kamis', 'Kamis'),
    ('jumat', 'Jumat'),
    ('sabtu', 'Sabtu'),
  ];

  final _gulir = ScrollController();  // pengontrol gulir layar untuk fokus ke form
  final _ket = TextEditingController();  // pengontrol input teks keterangan jadwal
  final DateTime _sekarang = DateTime.now();  // waktu acuan saat layar dibuka

  KelasModel? _kelas;  // data kelas perwalian guru aktif
  List<MapelModel> _mapel = const [];  // daftar pilihan mata pelajaran dari server
  List<JadwalModel> _jadwal = const [];  // daftar jadwal mengajar semester berjalan
  bool _memuat = true;  // penanda proses pengambilan data awal
  String? _galat;  // pesan error jika gagal memuat data

  String? _hari;  // hari yang dipilih pada form
  TimeOfDay? _mulai;  // jam mulai pelajaran pada form
  TimeOfDay? _selesai;  // jam selesai pelajaran pada form
  int? _idMapel;  // ID mata pelajaran yang dipilih pada form
  JadwalModel? _ubah; // terisi = mode ubah
  bool _menyimpan = false;  // penanda proses simpan atau hapus berjalan
  String? _pesan;  // pesan validasi atau error pada form

  String get _semester => _kelas?.semester == 'genap' ? 'genap' : 'ganjil';  // tentukan semester aktif dari data kelas

  @override
  void initState() {  // inisialisasi awal dengan memuat data
    super.initState();
    _muat();  // ambil profil, mapel, dan jadwal dari server
  }

  @override
  void dispose() {  // bersihkan controller saat layar ditutup
    _gulir.dispose();  // lepas ScrollController dari memori
    _ket.dispose();  // lepas TextEditingController dari memori
    super.dispose();
  }

  // ===================== Data =====================

  Future<void> _muat({bool tarik = false}) async {  // muat data guru, mapel, dan jadwal sekaligus
    if (!tarik) {  // tampilkan indikator muat jika bukan pull-to-refresh
      setState(() {  // reset status muat dan galat
        _memuat = true;
        _galat = null;
      });
    }
    try {  // jalankan permintaan paralel ke API
      final h = await Future.wait<dynamic>([GuruService.me(), NilaiService.mapel()]);  // ambil profil guru dan daftar mapel bersamaan
      final kelas = (h[0] as GuruModel).kelas;  // ekstrak kelas perwalian dari profil guru
      var jadwal = const <JadwalModel>[];  // siapkan daftar jadwal kosong sebagai default
      if (kelas != null) {  // ambil jadwal hanya jika guru punya kelas
        jadwal = await JadwalService.daftar(semester: kelas.semester == 'genap' ? 'genap' : 'ganjil');  // ambil jadwal sesuai semester kelas aktif
      }
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {  // perbarui state dengan data hasil muat
        _kelas = kelas;
        _mapel = h[1] as List<MapelModel>;
        _jadwal = jadwal;
        _memuat = false;
        _galat = null;
      });
    } catch (e) {  // tangani kegagalan muat data
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {  // tampilkan pesan galat dan hentikan loading
        _galat = pesanDariError(e);  // ubah error jadi pesan ramah pengguna
        _memuat = false;
      });
    }
  }

  Future<void> _segarkanJadwal() async {  // muat ulang daftar jadwal setelah perubahan
    try {  // minta daftar jadwal terbaru dari server
      final j = await JadwalService.daftar(semester: _semester);  // ambil daftar jadwal semester aktif
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() => _jadwal = j);  // perbarui daftar jadwal di tampilan
    } catch (_) {  // abaikan gagal segarkan agar daftar lama bertahan
      // Daftar lama tetap tampil; tarik layar untuk mencoba lagi.
    }
  }

  // ===================== Form =====================

  static String _teksJam(TimeOfDay t) =>  // ubah TimeOfDay menjadi string format HH:mm
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';  // pad dua digit untuk jam dan menit

  static TimeOfDay _urai(String jam) {  // konversi string jam HH:mm menjadi TimeOfDay
    final p = jam.split(':');  // pisahkan bagian jam dan menit
    return TimeOfDay(hour: int.tryParse(p[0]) ?? 0, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);  // bentuk objek TimeOfDay dengan fallback nol
  }

  Future<TimeOfDay?> _pilihJam(TimeOfDay? awal) {  // buka dialog pemilih waktu format 24 jam
    return showTimePicker(  // tampilkan dialog pemilih jam
      context: context,
      initialTime: awal ?? const TimeOfDay(hour: 7, minute: 0),
      builder: (ctx, child) => MediaQuery(  // paksa tampilan pemilih jam pakai format 24 jam
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }

  void _kosongkanForm() {  // reset seluruh isian form ke mode tambah
    setState(() {  // bersihkan nilai field form di state
      _ubah = null;
      _hari = null;
      _mulai = null;
      _selesai = null;
      _idMapel = null;
      _ket.clear();  // hapus teks pada kolom keterangan
      _pesan = null;
    });
  }

  void _mulaiUbah(JadwalModel j) {  // isi form dengan jadwal terpilih untuk diubah
    if (_menyimpan) return;  // abaikan ketukan saat proses simpan aktif
    setState(() {  // salin data jadwal ke state form
      _ubah = j;
      _hari = j.hari;
      _mulai = _urai(j.jamMulai);  // urai string jam mulai ke TimeOfDay
      _selesai = _urai(j.jamSelesai);  // urai string jam selesai ke TimeOfDay
      _idMapel = _mapel.any((m) => m.id == j.idMapel) ? j.idMapel : null;  // pastikan ID mapel masih tersedia di daftar
      _ket.text = j.keterangan ?? '';  // tampilkan keterangan lama di kolom teks
      _pesan = null;
    });
    if (_gulir.hasClients) {  // gulir ke atas agar form terlihat jelas
      _gulir.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);  // animasikan posisi gulir ke puncak layar
    }
  }

  void _info(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // tampilkan notifikasi singkat ke pengguna
    tampilkanNotifikasi(context, pesan, jenis: jenis);  // panggil helper notifikasi global
  }

  String? _validasi() {  // periksa kelengkapan dan kewajaran isian form
    if (_hari == null) return 'Pilih hari terlebih dahulu.';  // wajib memilih hari
    if (_mulai == null) return 'Jam mulai wajib diisi.';  // wajib mengisi jam mulai
    if (_selesai == null) return 'Jam selesai wajib diisi.';  // wajib mengisi jam selesai
    if (_idMapel == null) return 'Pilih mata pelajaran terlebih dahulu.';  // wajib memilih mata pelajaran
    final m = _mulai!.hour * 60 + _mulai!.minute;  // konversi jam mulai ke total menit
    final s = _selesai!.hour * 60 + _selesai!.minute;  // konversi jam selesai ke total menit
    if (s <= m) return 'Jam selesai harus setelah jam mulai';  // tolak jika rentang jam tidak valid
    if (_ket.text.trim().length > 100) return 'Keterangan maksimal 100 karakter.';  // batasi panjang teks keterangan
    return null;  // semua validasi lolos
  }

  Future<void> _simpan() async {  // simpan jadwal baru atau perbarui jadwal terpilih
    if (_menyimpan) return; // cegah ketukan ganda
    final salah = _validasi();  // jalankan validasi sebelum kirim ke API
    if (salah != null) {  // hentikan jika ada isian yang belum valid
      setState(() => _pesan = salah);  // tampilkan pesan kesalahan validasi
      return;  // batalkan proses simpan
    }
    setState(() {  // aktifkan indikator simpan dan hapus pesan lama
      _menyimpan = true;
      _pesan = null;
    });
    final ket = _ket.text.trim();  // rapikan spasi di ujung keterangan
    try {  // kirim permintaan tambah atau ubah ke API
      final target = _ubah;  // cek apakah sedang dalam mode ubah
      if (target == null) {  // cabang mode tambah jadwal baru
        await JadwalService.tambah(  // kirim data jadwal baru ke server
          semester: _semester,
          idMapel: _idMapel!,
          hari: _hari!,
          jamMulai: _teksJam(_mulai!),
          jamSelesai: _teksJam(_selesai!),
          keterangan: ket,
        );
      } else {  // cabang mode ubah jadwal yang ada
        await JadwalService.ubah(  // kirim pembaruan jadwal berdasarkan ID
          target.id,
          semester: _semester,
          idMapel: _idMapel!,
          hari: _hari!,
          jamMulai: _teksJam(_mulai!),
          jamSelesai: _teksJam(_selesai!),
          keterangan: ket,
        );
      }
      if (!mounted) return;  // batal jika layar sudah ditutup
      final ubah = _ubah != null;  // catat mode sebelum form dikosongkan
      _kosongkanForm();  // reset form setelah berhasil simpan
      setState(() => _menyimpan = false);  // matikan status sedang menyimpan
      await _segarkanJadwal();  // ambil daftar jadwal terbaru dari server
      if (!mounted) return;  // batal jika layar sudah ditutup
      _info(ubah ? 'Jadwal diperbarui' : 'Jadwal tersimpan', jenis: JenisNotifikasi.berhasil);  // tampilkan notifikasi sukses
    } catch (e) {  // tangani galat dari server seperti jadwal bentrok
      if (!mounted) return;  // batal jika layar sudah ditutup
      // 409 (jam bentrok) dan 422 tampil apa adanya; isian tetap di layar.
      setState(() {  // hentikan loading dan tampilkan pesan error
        _menyimpan = false;
        _pesan = pesanDariError(e);  // simpan pesan error agar tampil di form
      });
    }
  }

  Future<void> _hapus() async {  // hapus jadwal yang sedang diubah setelah konfirmasi
    final target = _ubah;  // ambil jadwal sasaran yang akan dihapus
    if (target == null || _menyimpan) return;  // batal jika tidak ada target atau sedang proses
    final ya = await showDialog<bool>(  // tampilkan dialog konfirmasi hapus jadwal
      context: context,
      builder: (ctx) => AlertDialog(  // kotak dialog peringatan penghapusan
        title: const Text('Hapus jadwal?'),
        content: Text('${target.mapel} (${target.rentangJam}) akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),  // tutup dialog tanpa menghapus
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),  // tutup dialog dan lanjut hapus
        ],
      ),
    );
    if (ya != true) return;  // batal jika pengguna tidak menyetujui
    setState(() => _menyimpan = true);  // aktifkan status sibuk saat menghapus
    try {  // kirim permintaan hapus ke API
      await JadwalService.hapus(target.id);  // hapus jadwal di server berdasarkan ID
      if (!mounted) return;  // batal jika layar sudah ditutup
      _kosongkanForm();  // reset form setelah jadwal dihapus
      setState(() => _menyimpan = false);  // matikan status sibuk
      await _segarkanJadwal();  // muat ulang daftar jadwal mingguan
      if (!mounted) return;  // batal jika layar sudah ditutup
      _info('Jadwal dihapus', jenis: JenisNotifikasi.berhasil);  // beri notifikasi jadwal terhapus
    } catch (e) {  // tangani kegagalan penghapusan jadwal
      if (!mounted) return;  // batal jika layar sudah ditutup
      setState(() {  // hentikan status sibuk dan tampilkan galat
        _menyimpan = false;
        _pesan = pesanDariError(e);  // tampilkan pesan error penghapusan di form
      });
    }
  }

  // ===================== Tampilan =====================

  @override
  Widget build(BuildContext context) {  // bangun struktur utama layar jadwal mengajar
    return Scaffold(  // kerangka utama halaman
      body: LayarBerheader(title: 'Jadwal Mengajar', builder: _isiLayar),  // tampilkan header melengkung dengan isi layar
    );
  }

    Widget _isiLayar(double tinggiHeader) {  // bangun konten utama di bawah header
    return LayoutBuilder(  // ukur ruang tersedia untuk pusatkan state kosong
      builder: (context, box) {
        // Tinggi area kosong di bawah header, supaya loading/pesan tepat di tengah layar.
        final tengah = (box.maxHeight - tinggiHeader - 16 - 24).clamp(200.0, double.infinity).toDouble();  // hitung tinggi minimum area konten

        Widget isi;  // penampung widget konten sesuai kondisi state
        if (_memuat) {  // tampilkan indikator muat saat mengambil data
          isi = SizedBox(height: tengah, child: const LoadingIndicator());  // indikator loading terpusat vertikal
        } else if (_galat != null) {  // tampilkan state error jika pemuatan gagal
          isi = SizedBox(height: tengah, child: ErrorState(message: _galat!, onRetry: _muat));  // tampilan galat dengan tombol coba lagi
        } else if (_kelas == null) {  // tampilkan info jika guru belum punya kelas
          isi = SizedBox(
            height: tengah,
            child: const EmptyState(  // pesan kosong penugasan wali kelas
              message: 'Anda belum ditetapkan sebagai wali kelas pada tahun ajaran aktif. Hubungi Admin.',
              icon: Icons.info_outline,
            ),
          );
        } else {  // tampilkan form dan jadwal mingguan jika siap
          isi = Column(  // susun kartu form dan kartu mingguan vertikal
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _kartuForm(),  // tampilkan form tambah atau ubah jadwal
              const SizedBox(height: 14),
              _kartuMingguan(),  // tampilkan rekap jadwal Senin hingga Sabtu
            ],
          );
        }

        return RefreshIndicator(  // aktifkan gestur tarik untuk muat ulang data
          color: AppColors.primary,
          edgeOffset: tinggiHeader,
          onRefresh: () => _muat(tarik: true),  // muat ulang data saat layar ditarik
          child: ListView(  // daftar gulir utama berisi konten layar
            controller: _gulir,
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
            children: [isi],
          ),
        );
      },
    );
  }

  BoxDecoration get _gayaKartu => BoxDecoration(  // dekorasi seragam untuk kartu utama berwarna krem
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
      );

  Widget _ikonJudul(IconData ikon) => Container(  // kotak ikon hijau untuk judul kartu
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: AppColors.headerGreen, borderRadius: BorderRadius.circular(6)),
        child: Icon(ikon, color: Colors.white, size: 18),
      );

  Widget _kartuForm() {  // bangun kartu formulir tambah dan ubah jadwal
    final mengubah = _ubah != null;  // tentukan apakah form dalam mode ubah
    return Container(  // wadah kartu formulir jadwal
      padding: const EdgeInsets.all(12),
      decoration: _gayaKartu,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(  // bagian judul dan subjudul kartu formulir
            children: [
              _ikonJudul(mengubah ? Icons.edit_calendar : Icons.add_box_outlined),  // ikon berbeda untuk mode tambah dan ubah
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(  // judul kartu sesuai mode form
                      mengubah ? 'Ubah Jadwal Mengajar' : 'Tambah Jadwal Mengajar',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                    ),
                    Text(  // petunjuk singkat pengisian formulir
                      mengubah
                          ? 'Ubah data lalu ketuk Perbarui'
                          : 'Isi data di bawah ini untuk menambahkan jadwal mengajar',
                      style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(  // baris pertama isian: hari dan jam mulai
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _isian(  // kolom pemilih hari
                  Icons.calendar_today_outlined,
                  'Hari',
                  _dropdown<String>(  // dropdown pilihan hari mengajar
                    nilai: _hari,
                    petunjuk: 'Pilih Hari',
                    pilihan: _hariList,
                    saatUbah: _menyimpan ? null : (v) => setState(() => _hari = v),  // simpan hari terpilih ke state
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _isian(  // kolom pemilih jam mulai
                  Icons.access_time,
                  'Jam Mulai',
                  _kolomJam(_mulai, (t) => setState(() => _mulai = t)),  // simpan jam mulai terpilih ke state
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(  // baris kedua isian: mata pelajaran dan jam selesai
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _isian(  // kolom pemilih mata pelajaran
                  Icons.menu_book_outlined,
                  'Mata Pelajaran',
                  _dropdown<int>(  // dropdown pilihan mata pelajaran
                    nilai: _idMapel,
                    petunjuk: 'Pilih Mata Pelajaran',
                    pilihan: [for (final m in _mapel) (m.id, m.nama)],  // ubah daftar mapel jadi pasangan ID dan nama
                    saatUbah: _menyimpan ? null : (v) => setState(() => _idMapel = v),  // simpan ID mapel terpilih ke state
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _isian(  // kolom pemilih jam selesai
                  Icons.access_time_filled,
                  'Jam Selesai',
                  _kolomJam(_selesai, (t) => setState(() => _selesai = t)),  // simpan jam selesai terpilih ke state
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(  // baris ketiga isian: kelas terkunci dan keterangan
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _isian(Icons.school_outlined, 'Kelas', _kelasTerkunci())),  // tampilkan kelas wali yang tidak bisa diubah
              const SizedBox(width: 10),
              Expanded(child: _isian(Icons.notes, 'Keterangan', _kolomKeterangan())),  // kolom input catatan tambahan opsional
            ],
          ),
          if (_pesan != null) ...[  // tampilkan pesan error form jika ada
            const SizedBox(height: 10),
            Text(_pesan!, style: const TextStyle(fontSize: 12, color: AppColors.accentRed)),  // teks peringatan validasi atau galat server
          ],
          const SizedBox(height: 12),
          _tombolForm(mengubah),  // tampilkan tombol aksi simpan, batal, atau hapus
        ],
      ),
    );
  }

  Widget _isian(IconData ikon, String label, Widget isi) {  // bungkus label berikon dengan widget input
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(  // baris ikon dan label nama field
          children: [
            Icon(ikon, size: 16, color: AppColors.textDark),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        isi,
      ],
    );
  }

  BoxDecoration get _gayaKolom => BoxDecoration(  // dekorasi kotak putih berbingkai untuk input
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      );

  Widget _dropdown<T>({  // bangun dropdown generik bergaya seragam
    required T? nilai,
    required List<(T, String)> pilihan,
    required ValueChanged<T?>? saatUbah,
    required String petunjuk,
  }) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: _gayaKolom,
      child: DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
        child: DropdownButton<T>(  // komponen pemilih nilai dari daftar pilihan
          value: nilai,
          isExpanded: true,
          hint: Text(petunjuk,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          style: const TextStyle(fontSize: 12, color: AppColors.textDark, fontFamily: 'Poppins'),
          items: [
            for (final p in pilihan)  // buat item menu dari setiap pasangan nilai
              DropdownMenuItem<T>(value: p.$1, child: Text(p.$2, maxLines: 1, overflow: TextOverflow.ellipsis)),  // opsi pilihan dropdown
          ],
          onChanged: saatUbah,
        ),
      ),
    );
  }

  Widget _kolomJam(TimeOfDay? nilai, ValueChanged<TimeOfDay> saatPilih) {  // bangun kolom ketuk untuk memilih jam
    return InkWell(  // area ketuk pembuka dialog pemilih waktu
      borderRadius: BorderRadius.circular(8),
      onTap: _menyimpan  // nonaktifkan ketukan saat sedang menyimpan
          ? null
          : () async {
              final t = await _pilihJam(nilai);  // buka pemilih jam dan tunggu pilihan
              if (t != null) saatPilih(t);  // kirim jam baru ke callback jika dipilih
            },
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.centerLeft,
        decoration: _gayaKolom,
        child: Row(
          children: [
            Expanded(
              child: Text(  // tampilkan jam terpilih atau teks petunjuk
                nilai == null ? 'Pilih Jam' : _teksJam(nilai),
                style: TextStyle(fontSize: nilai == null ? 11 : 12, color: nilai == null ? AppColors.textHint : AppColors.textDark),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          ],
        ),
      ),
    );
  }

  Widget _kelasTerkunci() {  // tampilkan kotak info kelas yang bersifat read-only
    return Container(  // kotak berlatar gelap penanda field terkunci
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9DA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(  // nama kelas wali guru saat ini
              'Kelas ${_kelas?.nama ?? ''}',
              style: const TextStyle(fontSize: 12, color: AppColors.textDark),
            ),
          ),
          const Icon(Icons.lock_outline, size: 16, color: AppColors.textMuted),  // ikon gembok penanda tidak dapat diubah
        ],
      ),
    );
  }

  Widget _kolomKeterangan() {  // bangun kolom input teks keterangan jadwal
    return SizedBox(
      height: 44,
      child: TextField(  // input teks singkat hingga 100 karakter
        controller: _ket,
        enabled: !_menyimpan,
        maxLength: 100,
        style: const TextStyle(fontSize: 12, color: AppColors.textDark),
        decoration: InputDecoration(
          counterText: '',
          hintText: 'Opsional',
          hintStyle: const TextStyle(fontSize: 11, color: AppColors.textHint),
          filled: true,
          fillColor: AppColors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }

    Widget _tombolForm(bool mengubah) {  // bangun tombol aksi sesuai mode tambah atau ubah
    final simpan = SizedBox(  // tombol utama simpan atau perbarui jadwal
      height: 46,
      child: ElevatedButton(  // tombol aksi utama berwarna primer
        onPressed: _menyimpan ? null : _simpan,  // nonaktifkan saat sedang menyimpan
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: _menyimpan  // tampilkan spinner saat menyimpan atau teks label
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),  // indikator proses simpan di dalam tombol
              )
            : Text(  // teks tombol sesuai mode tambah atau ubah
                mengubah ? 'Perbarui' : 'Simpan Jadwal',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
      ),
    );
    if (!mengubah) return simpan;  // mode tambah hanya menampilkan tombol simpan

    // Mode ubah: Perbarui selebar form, Batal dan Hapus berdampingan di bawahnya.
    return Column(  // susun tombol perbarui di atas batal dan hapus
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        simpan,
        const SizedBox(height: 10),
        Row(  // baris tombol batal dan hapus berdampingan
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(  // tombol batal untuk keluar dari mode ubah
                  onPressed: _menyimpan ? null : _kosongkanForm,  // reset form saat tombol batal ditekan
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textDark,
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text(
                    'Batal',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(  // tombol hapus jadwal berwarna merah
                  onPressed: _menyimpan ? null : _hapus,  // buka dialog konfirmasi hapus saat ditekan
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accentRed,
                    side: const BorderSide(color: AppColors.accentRed),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text(
                    'Hapus',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ----- Jadwal Mingguan -----

  /// Senin pada minggu berjalan (hari Minggu menampilkan minggu depan).
  DateTime get _seninMinggu {  // hitung tanggal hari Senin pada minggu acuan
    final h = DateTime(_sekarang.year, _sekarang.month, _sekarang.day);  // ambil tanggal hari ini tanpa komponen jam
    final selisih = _sekarang.weekday == DateTime.sunday ? 1 : -(_sekarang.weekday - 1);  // hitung jarak hari menuju Senin
    return DateTime(h.year, h.month, h.day + selisih);  // kembalikan tanggal Senin hasil perhitungan
  }

  Widget _kartuMingguan() {  // bangun kartu rekap jadwal selama satu minggu
    final senin = _seninMinggu;  // tentukan tanggal awal minggu sebagai patokan
    return Container(  // wadah kartu jadwal mingguan
      padding: const EdgeInsets.all(12),
      decoration: _gayaKartu,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(  // header kartu jadwal mingguan dan label periode
            children: [
              _ikonJudul(Icons.calendar_month),  // ikon kalender hijau pada judul kartu
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Jadwal Mingguan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
              ),
              const Text('Minggu Ini', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark)),
            ],
          ),
          const SizedBox(height: 10),
          if (_jadwal.isEmpty)  // tampilkan state kosong jika belum ada jadwal
            const EmptyState(  // info panduan menambah jadwal pertama
              message: 'Jadwal belum diisi. Isi form di atas untuk menambah.',
              icon: Icons.event_note_outlined,
            )
          else  // tampilkan kartu harian dari Senin sampai Sabtu
            for (var i = 0; i < 6; i++) _kartuHari(DateTime(senin.year, senin.month, senin.day + i)),  // render enam hari kerja berturut-turut
        ],
      ),
    );
  }

  Widget _kartuHari(DateTime tanggal) {  // bangun kartu daftar jadwal untuk satu hari
    final kunci = DateFormatter.hariApi(tanggal);  // konversi tanggal menjadi nama hari format API
    final daftar = _jadwal.where((j) => j.hari == kunci).toList()  // saring jadwal sesuai hari tersebut
      ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));  // urutkan jadwal berdasarkan jam mulai
    return Container(  // wadah kartu satu hari berwarna putih
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Text(  // header tanggal lengkap untuk kartu hari
              DateFormatter.lengkap(tanggal),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          if (daftar.isEmpty)  // tampilkan teks kosong jika hari tanpa jadwal
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Belum ada jadwal.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),  // informasi tidak ada jadwal pada hari ini
            )
          else  // tampilkan baris jadwal dipisah garis horizontal
            for (var i = 0; i < daftar.length; i++) ...[  // iterasi tiap jadwal pada hari tersebut
              if (i > 0) const Divider(height: 1, color: AppColors.border),  // garis pemisah antar jadwal
              _barisJadwal(daftar[i], tanggal),  // render satu baris jadwal yang bisa diketuk
            ],
        ],
      ),
    );
  }

  Widget _barisJadwal(JadwalModel j, DateTime tanggal) {  // bangun satu baris jadwal interaktif dalam kartu hari
    return InkWell(  // area ketuk untuk memilih jadwal ke mode ubah
      onTap: () => _mulaiUbah(j),  // muat data jadwal ini ke formulir ubah
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: IntrinsicHeight(  // samakan tinggi pembatas vertikal dengan isi baris
          child: Row(  // susun jam, pembatas, info mapel, dan chip status
            children: [
              const Icon(Icons.access_time_filled, size: 20, color: AppColors.textDark),
              const SizedBox(width: 6),
              Text(  // tampilkan rentang jam pelajaran
                j.rentangJam,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
              const VerticalDivider(width: 18, thickness: 1, color: AppColors.border),  // garis vertikal pemisah jam dan info mapel
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(  // tampilkan nama mata pelajaran
                      j.mapel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                    ),
                    Text(  // tampilkan nama kelas
                      'Kelas ${_kelas?.nama ?? ''}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textDark),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              StatusJadwalChip(status: j.statusPada(tanggal, _sekarang)),  // lencana status jadwal berdasarkan waktu
            ],
          ),
        ),
      ),
    );
  }
}