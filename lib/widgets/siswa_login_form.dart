import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/wali/siswa_main_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/widgets/app_text_field.dart';
import 'package:si_kesa/widgets/primary_button.dart';

/// Login Wali Murid. Keputusan sekolah: tampilan memiliki kolom kata sandi, nilainya sama dengan NISN
/// (id = NISN, kata sandi = NISN). Itu hanya tampilan: server hanya menerima NISN (KONTRAK_API.md bagian 3)
/// dan tidak menyimpan password Wali. Pencocokan di bawah dilakukan di aplikasi dan BUKAN lapisan keamanan;
/// perlindungan sebenarnya tetap rate limit, token pendek, dan akses read-only satu siswa.
class WaliLoginForm extends StatefulWidget {  // formulir login untuk wali murid atau siswa
  const WaliLoginForm({super.key});  // konstruktor formulir login wali

  @override
  State<WaliLoginForm> createState() => _WaliLoginFormState();  // buat state pengelola formulir login
}

class _WaliLoginFormState extends State<WaliLoginForm> {  // pengelola state dan validasi formulir login wali
  final _nisnC = TextEditingController();  // controller input kolom NISN
  final _passwordC = TextEditingController();  // controller input kolom kata sandi
  bool _loading = false;  // status proses permintaan login ke server
  String? _pesan;  // pesan kesalahan validasi atau gagal login

  // Tombol aktif jika NISN tepat 10 digit, kata sandi terisi, dan tidak sedang memproses

  @override
  void initState() {  // inisialisasi awal saat formulir dimuat
    super.initState();
    _isiDariTersimpan();  // coba isi otomatis dari akun tersimpan
  }

  /// Isi otomatis NISN & sandi dari login Siswa sebelumnya.
  Future<void> _isiDariTersimpan() async {  // muat NISN dan sandi terakhir dari penyimpanan lokal
    final akun = await AuthService.bacaAkunWali();  // baca kredensial wali yang tersimpan
    if (akun == null || !mounted) return;  // hentikan jika belum ada data atau widget hilang
    // Jangan menimpa kalau pengguna sudah keburu mengetik.
    if (_nisnC.text.isEmpty) _nisnC.text = akun.nisn;  // isi kolom NISN jika masih kosong
    if (_passwordC.text.isEmpty) _passwordC.text = akun.password;  // isi kolom kata sandi jika masih kosong
  }

  @override
  void dispose() {  // bersihkan controller saat widget dihancurkan
    _nisnC.dispose();  // lepas memori controller NISN
    _passwordC.dispose();  // lepas memori controller kata sandi
    super.dispose();
  }

    Future<void> _submit() async {  // validasi input lalu kirim permintaan login wali
    if (_loading) return; // cegah ketukan ganda

    final nisn = _nisnC.text.trim();  // ambil NISN tanpa spasi tepi
    final sandi = _passwordC.text;  // ambil teks kata sandi apa adanya
    if (nisn.isEmpty && sandi.isEmpty) {  // cek jika kedua kolom masih kosong
      setState(() => _pesan = 'NISN dan kata sandi Silakan isi dulu.');  // tampilkan pesan kolom wajib diisi
      return;
    }
    if (nisn.isEmpty) {  // cek jika kolom NISN belum diisi
      setState(() => _pesan = 'NISN belum diisi. Silakan isi dulu ya.');  // tampilkan peringatan NISN kosong
      return;
    }
    if (nisn.length != 10) {  // pastikan panjang NISN tepat 10 digit
      setState(() => _pesan = 'NISN harus terdiri dari 10 angka.');  // tampilkan peringatan format NISN
      return;
    }
    if (sandi.isEmpty) {  // cek jika kata sandi belum diisi
      setState(() => _pesan = 'Kata sandi belum diisi. Silakan isi dulu ya.');  // tampilkan peringatan kata sandi kosong
      return;
    }

    // Kata sandi harus sama dengan NISN; pesan sengaja sama dengan kegagalan login lain (tidak membocorkan apa pun).
    if (sandi != nisn) {  // cocokkan kata sandi dengan NISN sesuai aturan sekolah
      setState(() => _pesan = 'NISN atau kata sandi salah.');  // tampilkan pesan kesalahan umum
      return;
    }
    setState(() {  // aktifkan loading dan bersihkan pesan error lama
      _loading = true;
      _pesan = null;
    });
    try {  // jalankan autentikasi ke API login wali
      await AuthService.loginWali(nisn);  // kirim NISN ke server untuk masuk
      await AuthService.simpanAkunWali(nisn, sandi); // hanya disimpan kalau login berhasil
      if (!mounted) return;  // batal navigasi jika layar sudah ditutup
      Navigator.of(context).pushAndRemoveUntil(  // pindah ke halaman utama siswa dan hapus riwayat login
        MaterialPageRoute(builder: (_) => const SiswaMainScreen()),
        (route) => false,
      );
    } catch (e) {  // tangani kegagalan jaringan atau penolakan server
      if (!mounted) return;  // hindari setState jika widget sudah tidak aktif
      setState(() {  // matikan loading dan tampilkan pesan error
        _loading = false;
        _pesan = pesanDariError(e);  // ubah exception jadi pesan ramah pengguna
      });
    }
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan formulir login siswa
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(  // judul bagian formulir login
          'Masuk ke akun Siswa',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 28),
        AppTextField(  // kolom input NISN khusus angka 10 digit
          label: 'NISN',
          hint: 'Masukkan NISN',
          controller: _nisnC,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],  // batasi input hanya karakter angka
          maxLength: 10,
          onChanged: (_) => setState(() => _pesan = null),  // hapus pesan error saat pengguna mengetik ulang
        ),
        const SizedBox(height: 20),
        AppTextField(  // kolom input kata sandi tersembunyi khusus angka
          label: 'Kata Sandi',
          hint: 'Masukkan Kata Sandi',
          controller: _passwordC,
          isPassword: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],  // batasi kata sandi hanya angka
          maxLength: 10,
          onChanged: (_) => setState(() => _pesan = null),  // hapus pesan error saat sandi diubah
        ),
        const SizedBox(height: 12),
        if (_pesan != null)  // tampilkan teks error jika validasi atau login gagal
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              _pesan!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFFD32F2F)),
            ),
          ),
        const SizedBox(height: 44),
        PrimaryButton(  // tombol kirim formulir login siswa
          label: 'Masuk',
          loading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 32),
        const Text(  // informasi bantuan jika pengguna lupa akun
          'Hubungi admin sekolah jika lupa akun',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
