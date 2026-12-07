import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/guru/guru_main_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/widgets/app_text_field.dart';
import 'package:si_kesa/widgets/primary_button.dart';

class GuruLoginForm extends StatefulWidget {  // formulir masuk khusus pengguna dengan peran guru
  const GuruLoginForm({super.key});  // konstruktor formulir masuk guru

  @override
  State<GuruLoginForm> createState() => _GuruLoginFormState();  // buat state pengelola input dan proses login
}

class _GuruLoginFormState extends State<GuruLoginForm> {  // state pengelola autentikasi formulir guru
  final _usernameC = TextEditingController();  // controller input NIP atau username guru
  final _passwordC = TextEditingController();  // controller input kata sandi guru
  bool _loading = false;  // penanda proses login sedang berjalan
  String? _pesan;  // pesan validasi atau kesalahan login

  // Tombol aktif hanya jika username dan password terisi dan tidak sedang memproses

  @override
  void initState() {  // inisialisasi awal saat formulir ditampilkan
    super.initState();
    _isiDariTersimpan();  // muat kredensial tersimpan jika pernah login
  }

  /// Isi otomatis username & sandi dari login Guru sebelumnya.
  Future<void> _isiDariTersimpan() async {  // isi kolom otomatis dari penyimpanan lokal
    final akun = await AuthService.bacaAkunGuru();  // baca akun guru terakhir dari storage
    if (akun == null || !mounted) return;  // hentikan jika belum ada data atau layar hilang
    // Jangan menimpa kalau pengguna sudah keburu mengetik.
    if (_usernameC.text.isEmpty) _usernameC.text = akun.username;  // isi username jika kolom masih kosong
    if (_passwordC.text.isEmpty) _passwordC.text = akun.password;  // isi sandi jika kolom masih kosong
  }

  @override
  void dispose() {  // bersihkan controller saat widget dihapus
    _usernameC.dispose();  // bebaskan memori controller username
    _passwordC.dispose();  // bebaskan memori controller kata sandi
    super.dispose();
  }

    Future<void> _submit() async {  // validasi input dan kirim permintaan login guru
    if (_loading) return; // cegah ketukan ganda

    final username = _usernameC.text.trim();  // bersihkan spasi di awal dan akhir username
    final sandi = _passwordC.text;  // ambil teks kata sandi apa adanya
    if (username.isEmpty && sandi.isEmpty) {  // tolak jika kedua kolom masih kosong
      setState(() => _pesan = 'NIP/Username dan kata sandi Silakan isi dulu.');  // tampilkan pesan agar kedua kolom diisi
      return;
    }
    if (username.isEmpty) {  // tolak jika username belum diisi
      setState(() => _pesan = 'NIP/Username belum diisi. Silakan isi dulu ya.');  // tampilkan pesan peringatan kolom username
      return;
    }
    if (sandi.isEmpty) {  // tolak jika kata sandi belum diisi
      setState(() => _pesan = 'Kata sandi belum diisi. Silakan isi dulu ya.');  // tampilkan pesan peringatan kolom sandi
      return;
    }

    setState(() {  // aktifkan loading dan hapus pesan kesalahan lama
      _loading = true;
      _pesan = null;
    });
    try {  // jalankan autentikasi ke server API
      await AuthService.loginGuru(username, sandi);  // kirim kredensial guru untuk verifikasi login
      await AuthService.simpanAkunGuru(username, sandi); // hanya disimpan kalau login berhasil
      if (!mounted) return;  // batal navigasi jika layar sudah tertutup
      Navigator.of(context).pushAndRemoveUntil(  // pindah ke halaman utama dan hapus riwayat rute
        MaterialPageRoute(builder: (_) => const GuruMainScreen()),
        (route) => false,
      );
    } catch (e) {  // tangani kegagalan autentikasi atau jaringan
      if (!mounted) return;  // batal ubah state jika layar sudah tidak aktif
      _passwordC.clear(); // sesuai dokumen: gagal -> kosongkan password
      setState(() {  // hentikan loading dan tampilkan pesan galat
        _loading = false;
        _pesan = pesanDariError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {  // bangun susunan elemen formulir masuk guru
    return Column(  // susun judul, input, pesan, dan tombol vertikal
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(  // judul formulir login guru
          'Masuk ke akun Guru',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 28),
        AppTextField(  // kolom input NIP atau username
          label: 'NIP/Username',
          hint: 'Masukkan NIP atau Username',
          controller: _usernameC,
          enabled: !_loading,
          onChanged: (_) => setState(() => _pesan = null),  // hapus pesan galat saat pengguna mengetik
        ),
        const SizedBox(height: 20),
        AppTextField(  // kolom input kata sandi tersembunyi
          label: 'Kata Sandi',
          hint: 'Masukkan Kata Sandi',
          controller: _passwordC,
          isPassword: true,
          enabled: !_loading,
          onChanged: (_) => setState(() => _pesan = null),  // hapus pesan galat saat sandi diubah
        ),
        const SizedBox(height: 12),
        if (_pesan != null)  // tampilkan pesan galat jika validasi gagal
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              _pesan!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFFD32F2F)),
            ),
          ),
        const SizedBox(height: 44),
        PrimaryButton(  // tombol utama untuk mengirimkan formulir masuk
          label: 'Masuk',
          loading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 32),
        const Text(  // catatan bantuan bila guru lupa kredensial
          'Hubungi admin sekolah jika lupa akun',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}