import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/disiplin_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';

/// Kedisiplinan Guru: ringkasan angka dan form catat pelanggaran.
/// [catatan] terisi = mode ubah (dibuka dari Rekap); kembali dengan hasil true bila tersimpan.
/// Tidak ada tombol hapus (server tidak menyediakannya).
class DisiplinGuruScreen extends StatefulWidget {  // layar form kedisiplinan guru
  final CatatanDisiplinModel? catatan;  // data catatan jika masuk mode ubah
  const DisiplinGuruScreen({super.key, this.catatan});  // konstruktor dengan parameter catatan opsional

  @override
  State<DisiplinGuruScreen> createState() => _DisiplinGuruScreenState();  // buat objek state layar
}

class _DisiplinGuruScreenState extends State<DisiplinGuruScreen> {  // pengelola state form kedisiplinan
  static const Color _merah = Color(0xFFB03A2E);  // warna merah untuk angka ada catatan

  List<SiswaKelasModel> _siswa = const [];  // daftar siswa aktif di kelas
  List<CatatanDisiplinModel> _catatan = const [];  // daftar catatan kedisiplinan untuk statistik
  bool _memuat = true;  // penanda proses muat data awal
  String? _galatMuat;  // pesan galat jika gagal memuat data

  final _jenis = TextEditingController();  // kontroler input jenis pelanggaran
  final _isi = TextEditingController();  // kontroler input catatan kedisiplinan

  int? _idSiswa;  // ID siswa yang dipilih di dropdown
  DateTime _tanggal = DateTime.now();  // tanggal kejadian pelanggaran
  bool _menyimpan = false;  // penanda proses kirim data ke server
  String? _pesan;  // pesan validasi atau galat di form

  bool get _mengubah => widget.catatan != null;  // cek apakah layar dalam mode ubah

  @override
  void initState() {  // inisialisasi state saat layar dibuka
    super.initState();
    final c = widget.catatan;  // ambil data catatan yang dikirim
    if (c != null) {  // cek apakah mode ubah aktif
      // Mode ubah: isi form dari catatan, tidak perlu memuat daftar siswa.
      _idSiswa = c.idSiswa;  // set ID siswa dari catatan
      _tanggal = c.tanggal;  // set tanggal dari catatan
      _jenis.text = c.jenisPelanggaran;  // isi input jenis pelanggaran
      _isi.text = c.catatan;  // isi input keterangan catatan
      _memuat = false;  // matikan status memuat karena data sudah ada
    } else {  // mode tambah catatan baru
      _muat();  // muat daftar siswa dan catatan dari API
    }
  }

  @override
  void dispose() {  // bersihkan kontroler saat layar ditutup
    _jenis.dispose();  // lepas kontroler jenis pelanggaran
    _isi.dispose();  // lepas kontroler isi catatan
    super.dispose();
  }

  // ===================== Data =====================

  /// [senyap] true = muat ulang tanpa mengganti layar dengan indikator/galat (setelah simpan).
  Future<void> _muat({bool senyap = false}) async {  // muat data siswa dan catatan secara paralel
    try {  // mulai permintaan data ke server
      final hasil = await Future.wait<dynamic>([  // jalankan dua permintaan API bersamaan
        DisiplinService.siswa(),  // ambil daftar siswa kelas
        DisiplinService.daftar(),  // ambil daftar catatan kedisiplinan
      ]);
      if (!mounted) return;  // hentikan jika widget sudah tidak aktif
      setState(() {  // perbarui state dengan data yang diterima
        _siswa = hasil[0] as List<SiswaKelasModel>;  // simpan daftar siswa
        _catatan = hasil[1] as List<CatatanDisiplinModel>;  // simpan daftar catatan
        _memuat = false;  // hentikan indikator loading
        _galatMuat = null;  // bersihkan pesan galat sebelumnya
      });
    } catch (e) {  // tangani kegagalan muat data
      if (!mounted || senyap) return;  // abaikan jika layar hilang atau muat senyap
      setState(() {  // tampilkan galat di state layar
        _galatMuat = pesanDariError(e);  // ubah error jadi pesan ramah pengguna
        _memuat = false;  // matikan indikator loading
      });
    }
  }

  void _cobaLagi() {  // muat ulang data setelah terjadi galat
    setState(() {  // reset status ke kondisi memuat
      _memuat = true;
      _galatMuat = null;
    });
    _muat();  // panggil ulang fungsi muat data
  }

  /// Siswa aktif yang punya minimal satu catatan.
  int get _adaCatatan {  // hitung jumlah siswa yang memiliki catatan
    final ids = _catatan.map((c) => c.idSiswa).toSet();  // kumpulkan ID siswa unik dari catatan
    return _siswa.where((s) => ids.contains(s.idSiswa)).length;  // hitung siswa aktif yang tercatat
  }

  int get _disiplin => _siswa.length - _adaCatatan;  // hitung siswa tanpa catatan pelanggaran

  // ===================== Form =====================

  void _kosongkanForm() {  // bersihkan seluruh isian form setelah tersimpan
    setState(() {  // reset semua field form ke kondisi awal
      _idSiswa = null;
      _tanggal = DateTime.now();
      _jenis.clear();
      _isi.clear();
      _pesan = null;
      _menyimpan = false;
    });
  }

  Future<void> _pilihTanggal() async {  // buka kalender untuk memilih tanggal kejadian
    final sekarang = DateTime.now();  // ambil waktu saat ini sebagai batas akhir
    final dipilih = await showDatePicker(  // tampilkan dialog pemilih tanggal
      context: context,
      initialDate: _tanggal.isAfter(sekarang) ? sekarang : _tanggal,
      firstDate: DateTime(2020),
      lastDate: sekarang,
    );
    if (dipilih != null) setState(() => _tanggal = dipilih);  // perbarui tanggal jika pengguna memilih
  }

  String? _validasi() {  // periksa kelengkapan isian form sebelum simpan
    if (_idSiswa == null) return 'Pilih siswa terlebih dahulu.';  // pastikan siswa sudah dipilih
    if (_jenis.text.trim().isEmpty) return 'Jenis pelanggaran wajib diisi.';  // pastikan jenis pelanggaran terisi
    if (_isi.text.trim().isEmpty) return 'Catatan wajib diisi.';  // pastikan keterangan catatan terisi
    return null;  // kembalikan null jika semua input valid
  }

  Future<void> _simpan() async {  // kirim catatan baru atau perubahan ke server
    if (_menyimpan) return; // cegah ketukan ganda
    final salah = _validasi();  // jalankan validasi input form
    if (salah != null) {  // hentikan jika ada input tidak valid
      setState(() => _pesan = salah);  // tampilkan pesan kesalahan validasi
      return;
    }

    setState(() {  // aktifkan status menyimpan dan hapus pesan lama
      _menyimpan = true;
      _pesan = null;
    });

    final jenis = _jenis.text.trim();  // bersihkan spasi tepi jenis pelanggaran
    final isi = _isi.text.trim();  // bersihkan spasi tepi isi catatan

    try {  // kirim permintaan simpan ke API
      if (_mengubah) {  // jalankan alur pembaruan catatan
        await DisiplinService.ubah(widget.catatan!.idCatatan,  // kirim perubahan catatan ke server
            tanggal: _tanggal, jenis: jenis, catatan: isi);
        if (!mounted) return;  // hentikan jika layar sudah ditutup
        Navigator.of(context).pop(true); // Rekap yang menampilkan pesan sukses
        return;
      }

      await DisiplinService.tambah(idSiswa: _idSiswa!, tanggal: _tanggal, jenis: jenis, catatan: isi);  // kirim catatan baru ke server
      if (!mounted) return;  // hentikan jika widget tidak aktif
      _kosongkanForm();  // reset form agar siap input baru
      tampilkanNotifikasi(context, 'Catatan kedisiplinan tersimpan.', jenis: JenisNotifikasi.berhasil);  // tampilkan notifikasi berhasil simpan
      await _muat(senyap: true); // segarkan angka di atas
    } catch (e) {  // tangani galat saat menyimpan ke server
      if (!mounted) return;  // batal ubah state jika layar hilang
      String pesan;
      if (e is ApiException) {  // cek apakah error berasal dari respons API
        // Tanpa kode status = jaringan putus/timeout: isian tetap di layar.
        pesan = e.statusCode == null  // bedakan gangguan koneksi dengan galat validasi server
            ? 'Belum tersimpan. Periksa koneksi lalu coba lagi.'
            : (e.errors.values.firstOrNull ?? e.message);
      } else {  // tangani jenis error lainnya
        pesan = pesanDariError(e);  // konversi error umum menjadi pesan teks
      }
      setState(() {  // hentikan loading tombol dan tampilkan pesan galat
        _menyimpan = false;
        _pesan = pesan;
      });
    }
  }

  // ===================== Tampilan =====================

    @override
  Widget build(BuildContext context) {  // bangun struktur utama layar kedisiplinan
    return Scaffold(  // kerangka halaman utama
      body: LayarBerheader(  // tata letak standar dengan header melengkung
        title: _mengubah ? 'Ubah Kedisiplinan' : 'Kedisiplinan',
        builder: _isiLayar,
      ),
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

    final daftar = ListView(  // daftar gulir berisi statistik dan kartu form
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, tinggiHeader + 20, 20, 32),
      children: [
        if (!_mengubah) ...[  // tampilkan ringkasan hanya pada mode tambah
          _statistik(),  // tampilkan ringkasan jumlah siswa disiplin
          const SizedBox(height: 28),
        ],
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(  // judul bagian form catatan
            _mengubah ? 'Ubah Catatan' : 'Catat Pelanggaran',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.headerGreen,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 2, bottom: 12),
          child: Text(  // subjudul petunjuk pengisian form
            _mengubah
                ? 'Perbaiki catatan kedisiplinan murid'
                : 'Tambahkan catatan kedisiplinan murid',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ),
        _kartuForm(),  // tampilkan kartu formulir input pelanggaran
      ],
    );

    if (_mengubah) return daftar; // mode ubah: tidak ada data yang perlu disegarkan

    return RefreshIndicator(  // dukung tarik ke bawah untuk segarkan data
      color: AppColors.primary,
      edgeOffset: tinggiHeader,
      onRefresh: () => _muat(senyap: true),  // muat ulang data secara senyap saat ditarik
      child: daftar,
    );
  }

  Widget _statistik() {  // bangun ringkasan angka siswa disiplin vs ada catatan
    return Row(  // sejajarkan dua kolom statistik secara horizontal
      children: [
        Expanded(child: _angka('$_disiplin', 'Siswa Disiplin', AppColors.headerGreen)),  // jumlah siswa tanpa pelanggaran
        Container(width: 1, height: 56, color: AppColors.border),  // garis pemisah vertikal antar angka
        Expanded(child: _angka('$_adaCatatan', 'Ada Catatan', _merah)),  // jumlah siswa dengan catatan
      ],
    );
  }

  Widget _angka(String nilai, String label, Color warna) {  // widget satu item angka dan label statistik
    return Column(  // susun angka di atas label secara vertikal
      children: [
        Text(nilai, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: warna)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textDark)),
      ],
    );
  }

  Widget _kartuForm() {  // bangun kartu formulir input kedisiplinan
    return Container(  // wadah kartu form berbingkai putih
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(  // susun seluruh field form secara vertikal
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Nama Siswa'),  // label pilihan nama siswa
          _pilihSiswa(),  // dropdown siswa atau nama terkunci
          const SizedBox(height: 16),
          _label('Tanggal'),  // label pemilih tanggal kejadian
          InkWell(  // area sentuh untuk membuka kalender tanggal
            onTap: _menyimpan ? null : _pilihTanggal,  // nonaktifkan sentuhan saat proses simpan
            child: Container(
              height: 48,
              alignment: Alignment.centerLeft,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormatter.lengkap(_tanggal),  // tampilkan tanggal terformat lengkap
                      style: const TextStyle(fontSize: 14, color: AppColors.textDark),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textDark),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _label('Jenis Pelanggaran'),  // label input jenis pelanggaran
          TextField(  // kolom input teks jenis pelanggaran
            controller: _jenis,
            enabled: !_menyimpan,
            maxLength: 100,
            style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            decoration: _garis('Contoh: Terlambat, tidak memakai seragam'),
          ),
          const SizedBox(height: 16),
          _label('Catatan Kedisiplinan'),  // label input keterangan catatan
          TextField(  // kolom input multi-baris catatan pelanggaran
            controller: _isi,
            enabled: !_menyimpan,
            maxLength: 2000,
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            decoration: _garis('Tulis keterangan  pelanggaran siswa'),
          ),
          if (_pesan != null) ...[  // tampilkan pesan validasi atau galat bila ada
            const SizedBox(height: 12),
            Text(_pesan!, style: const TextStyle(fontSize: 13, color: AppColors.accentRed)),  // teks pesan kesalahan berwarna merah
          ],
          const SizedBox(height: 24),
          Row(  // baris tombol aksi Batal dan Simpan
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(  // tombol batal untuk kembali ke layar sebelumnya
                    onPressed: _menyimpan ? null : () => Navigator.of(context).maybePop(),  // tutup layar jika tidak sedang menyimpan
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
                  child: ElevatedButton(  // tombol utama simpan atau perbarui catatan
                    onPressed: _menyimpan ? null : _simpan,  // panggil fungsi simpan saat ditekan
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
                            _mengubah ? 'Perbarui' : 'Simpan',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Mode tambah: dropdown siswa aktif. Mode ubah: nama dikunci (server melarang ganti siswa).
  Widget _pilihSiswa() {  // bangun pemilih siswa sesuai mode layar
    if (_mengubah) {  // tampilkan teks statis jika sedang mode ubah
      return Container(  // tampilan nama siswa terkunci bergaris bawah
        height: 48,
        alignment: Alignment.centerLeft,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Text(
          widget.catatan!.namaSiswa,  // nama siswa dari catatan yang diubah
          style: const TextStyle(fontSize: 14, color: AppColors.textHint),
        ),
      );
    }
    return Container(  // wadah dropdown pilih siswa untuk mode tambah
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: DropdownButtonHideUnderline(  // sembunyikan garis bawah bawaan dropdown
        child: DropdownButton<int>(  // dropdown daftar siswa aktif kelas
          isExpanded: true,
          value: _idSiswa,
          hint: const Text('Pilih Siswa', style: TextStyle(fontSize: 14, color: AppColors.textHint)),
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textDark),
          style: const TextStyle(fontSize: 14, color: AppColors.textDark),
          items: _siswa  // ubah daftar siswa menjadi item dropdown
              .map((s) => DropdownMenuItem<int>(
                    value: s.idSiswa,
                    child: Text(s.label, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: _menyimpan ? null : (v) => setState(() => _idSiswa = v),  // simpan ID siswa yang dipilih
        ),
      ),
    );
  }

  Widget _label(String teks) {  // widget label kecil di atas setiap input
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(teks, style: const TextStyle(fontSize: 12, color: AppColors.textDark)),
    );
  }

  InputDecoration _garis(String hint) {  // dekorasi input bergaris bawah standar
    const garis = UnderlineInputBorder(borderSide: BorderSide(color: AppColors.border));  // gaya garis bawah bawaan input
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 14, color: AppColors.textHint),
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: garis,
      enabledBorder: garis,
      disabledBorder: garis,
      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
    );
  }
}