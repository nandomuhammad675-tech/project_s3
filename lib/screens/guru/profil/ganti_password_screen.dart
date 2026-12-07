import 'package:flutter/material.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/widgets/app_text_field.dart';
import 'package:si_kesa/widgets/primary_button.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';

/// Ganti kata sandi Guru (PUT /api/auth/password). Berhasil -> kembali ke Profil dengan hasil true.
/// Server menerbitkan token baru; AuthService menyimpannya, jadi sesi tetap berjalan.
class GantiPasswordScreen extends StatefulWidget {  // halaman ubah kata sandi akun guru
  const GantiPasswordScreen({super.key});  // konstruktor layar ganti kata sandi

  @override
  State<GantiPasswordScreen> createState() => _GantiPasswordScreenState();  // buat state layar ganti kata sandi
}

class _GantiPasswordScreenState extends State<GantiPasswordScreen> {  // pengelola state form ganti kata sandi
  final _lama = TextEditingController();  // controller input password lama
  final _baru = TextEditingController();  // controller input password baru
  final _ulang = TextEditingController();  // controller input konfirmasi password baru

  bool _loading = false;  // penanda proses kirim permintaan ke server
  String? _pesan; // pesan galat di atas tombol

  @override
  void dispose() {  // bebaskan controller input saat layar ditutup
    _lama.dispose();  // bersihkan controller password lama
    _baru.dispose();  // bersihkan controller password baru
    _ulang.dispose();  // bersihkan controller konfirmasi password
    super.dispose();  // jalankan pembersihan bawaan Flutter
  }

  String? _validasi() {  // periksa kelayakan input kata sandi sebelum kirim
    if (_lama.text.isEmpty) return 'Password lama wajib diisi.';  // tolak jika password lama kosong
    if (_baru.text.length < 8) return 'Password baru minimal 8 karakter.';  // tolak jika password baru terlalu pendek
    if (_baru.text.length > 72) return 'Password baru maksimal 72 karakter.';  // tolak jika password baru terlalu panjang
    if (_baru.text == _lama.text) return 'Password baru tidak boleh sama dengan password lama.';  // tolak jika password baru sama dengan lama
    if (_baru.text != _ulang.text) return 'Konfirmasi password baru tidak sama.';  // tolak jika konfirmasi password tidak cocok
    return null;  // kembalikan null jika seluruh validasi lolos
  }

  Future<void> _simpan() async {  // validasi lalu kirim perubahan password ke API
    final salah = _validasi();  // jalankan validasi lokal pada form
    if (salah != null) {  // hentikan jika ditemukan kesalahan input
      setState(() => _pesan = salah);  // tampilkan pesan validasi ke pengguna
      return;  // batal mengirim permintaan ke server
    }
    setState(() {  // aktifkan status memuat dan bersihkan pesan lama
      _loading = true;  // kunci input dan tampilkan loading di tombol
      _pesan = null;  // hapus pesan galat sebelumnya
    });
    try {  // kirim permintaan ganti kata sandi
      await AuthService.gantiPasswordGuru(_lama.text, _baru.text);  // panggil API ubah password guru
      if (!mounted) return;  // batal navigasi jika layar sudah ditutup
      Navigator.of(context).pop(true);  // kembali ke profil dengan tanda berhasil
    } catch (e) {  // tangani kegagalan dari server atau jaringan
      if (!mounted) return;  // batal ubah state jika layar sudah ditutup
      // 422 membawa pesan per-kolom (mis. "Password lama salah."); selain itu pesan umum.
      final err = e is ApiException ? (e.errors.values.firstOrNull ?? e.message) : pesanDariError(e);  // ambil pesan error utama dari respons API
      setState(() {  // matikan status memuat dan tampilkan galat
        _loading = false;  // aktifkan kembali input dan tombol
        _pesan = err;  // simpan pesan error untuk ditampilkan
      });
    }
  }

    @override
  Widget build(BuildContext context) {  // bangun tampilan form ganti kata sandi
    return Scaffold(  // kerangka utama layar ganti kata sandi
      body: LayarBerheader(  // tata letak standar dengan header melengkung
        title: 'Ganti Kata Sandi',
        builder: (tinggiHeader) => SingleChildScrollView(  // area form dapat digulir saat keyboard terbuka
          padding: EdgeInsets.fromLTRB(24, tinggiHeader + 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(  // kolom isian password lama
                label: 'Password Lama',
                hint: 'Masukkan password lama',
                controller: _lama,
                isPassword: true,
                enabled: !_loading,
              ),
              const SizedBox(height: 16),
              AppTextField(  // kolom isian password baru
                label: 'Password Baru',
                hint: 'Minimal 8 karakter',
                controller: _baru,
                isPassword: true,
                enabled: !_loading,
              ),
              const SizedBox(height: 16),
              AppTextField(  // kolom isian konfirmasi password baru
                label: 'Ulangi Password Baru',
                hint: 'Ketik ulang password baru',
                controller: _ulang,
                isPassword: true,
                enabled: !_loading,
              ),
              if (_pesan != null) ...[  // tampilkan teks error jika validasi atau API gagal
                const SizedBox(height: 14),
                Text(  // teks pesan kesalahan berwarna merah
                  _pesan!,
                  style: const TextStyle(fontSize: 13, color: Color(0xFFE53935)),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(label: 'Simpan', loading: _loading, onPressed: _simpan),  // tombol kirim perubahan kata sandi
            ],
          ),
        ),
      ),
    );
  }
}