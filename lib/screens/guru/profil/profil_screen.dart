import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/config/api_config.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/screens/guru/profil/ganti_password_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/widgets/dialog_keluar.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';

/// Profil Akun Guru. Data dari GET /api/guru/me (hanya dibaca; perubahan data guru lewat Admin).
/// Yang bisa dilakukan Guru di sini: mengganti kata sandi dan keluar akun.
class ProfilGuruScreen extends StatefulWidget {  // halaman profil akun guru
  final bool showBack;  // penanda apakah tombol kembali ditampilkan
  const ProfilGuruScreen({super.key, this.showBack = true});  // konstruktor layar profil guru

  @override
  State<ProfilGuruScreen> createState() => _ProfilGuruScreenState();  // buat state layar profil guru
}

class _ProfilGuruScreenState extends State<ProfilGuruScreen> {  // pengelola state halaman profil guru
  late Future<GuruModel> _profil = GuruService.me();  // permintaan data profil guru dari API
  

  void _muatUlang() => setState(() => _profil = GuruService.me());  // muat ulang data profil dari server

  Future<void> _keluar() async {  // proses keluar akun dengan konfirmasi
    final yakin = await tampilkanDialogKeluar(context);  // tampilkan dialog konfirmasi keluar akun
    if (yakin != true) return;  // batal keluar jika pengguna menolak

    await AuthService.keluar(); // hapus token tersimpan
    if (!mounted) return;  // batal navigasi jika layar sudah ditutup
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(  // pindah ke login dan hapus semua riwayat rute
      MaterialPageRoute(builder: (_) => const LoginScreen()),  // rute menuju layar login
      (route) => false,
    );
  }

  Future<void> _gantiSandi() async {  // buka layar ganti kata sandi
    final berhasil = await Navigator.of(context).push<bool>(  // tunggu hasil dari layar ganti password
      MaterialPageRoute(builder: (_) => const GantiPasswordScreen()),  // rute menuju layar ganti kata sandi
    );
    if (berhasil == true && mounted) {  // tampilkan notifikasi jika ganti sandi sukses
      tampilkanNotifikasi(context, 'Kata sandi berhasil diganti.', jenis: JenisNotifikasi.berhasil);  // beri tahu pengguna kata sandi telah diubah
    }
  }

  /// NIP 18 digit ditampilkan per bagian: 19850312 201001 2 015. Selain itu apa adanya.
  String _formatNip(String nip) {  // format NIP 18 digit agar mudah dibaca
    final n = nip.replaceAll(RegExp(r'\s'), '');  // hapus semua spasi dari string NIP
    if (n.length != 18) return nip;  // kembalikan apa adanya jika panjang bukan 18
    return '${n.substring(0, 8)} ${n.substring(8, 14)} ${n.substring(14, 15)} ${n.substring(15)}';  // pecah NIP menjadi empat kelompok digit
  }

  String _isi(String v) => v.isEmpty ? '-' : v;  // tampilkan tanda strip jika nilai kosong

    @override
  Widget build(BuildContext context) {  // bangun tampilan layar profil guru
    return Scaffold(  // kerangka utama layar profil akun
      body: LayarBerheader(  // tata letak standar dengan header aplikasi
        title: 'Profil Akun',
        showBack: widget.showBack,
        builder: (tinggiHeader) => FutureBuilder<GuruModel>(  // bangun UI sesuai status permintaan profil
          future: _profil,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {  // tampilkan indikator saat data masih dimuat
              return Padding(
                padding: EdgeInsets.only(top: tinggiHeader),
                child: const LoadingIndicator(),  // komponen animasi sedang memuat
              );
            }
            if (snap.hasError) {  // tampilkan pesan galat dan tombol keluar
              // Saat data gagal dimuat, tombol keluar tetap tersedia di bawah pesan galat.
              return Padding(
                padding: EdgeInsets.only(top: tinggiHeader),
                child: Column(
                  children: [
                    Expanded(
                      child: ErrorState(  // tampilan galat dengan opsi muat ulang
                        message: pesanDariError(snap.error!),
                        onRetry: _muatUlang,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: _tombolKeluar(),  // tombol keluar tetap bisa dipakai saat error
                    ),
                  ],
                ),
              );
            }
            final g = snap.data!;  // ambil objek data profil guru
            return RefreshIndicator(  // fitur tarik ke bawah untuk menyegarkan profil
              color: AppColors.primary,
              edgeOffset: tinggiHeader,
              onRefresh: () async {  // jalankan pemuatan ulang saat layar ditarik
                _muatUlang();  // pemicu permintaan ulang data profil
                try {  // tunggu permintaan selesai sebelum refresh berhenti
                  await _profil;  // pastikan future selesai diproses
                } catch (_) {  // abaikan error karena sudah ditangani FutureBuilder
                  // Kegagalan tampil lewat ErrorState.
                }
              },
              child: SingleChildScrollView(  // area konten profil yang dapat digulir
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, tinggiHeader + 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: _avatar(g.fotoProfil)),  // foto profil guru di tengah atas
                    const SizedBox(height: 12),
                    Center(
                      child: Text(  // nama lengkap guru di bawah avatar
                        g.nama,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHint,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    _label('Username'),
                    _kolom(_isi(g.username)),  // tampilkan username akun guru
                    const SizedBox(height: 14),
                    _label('NIP'),
                    _kolom(_isi(_formatNip(g.nip))),  // tampilkan NIP yang sudah diformat
                    const SizedBox(height: 14),
                    _label('Email'),
                    _kolom(_isi(g.email)),  // tampilkan email akun guru
                    const SizedBox(height: 14),
                    _label('No.Telp'),
                    _kolom(_isi(g.noTelepon)),  // tampilkan nomor telepon guru
                    const SizedBox(height: 14),
                    _label('Kata Sandi'),
                    _kolom(  // kolom kata sandi yang bisa diketuk untuk ubah
                      '**********',
                      onTap: _gantiSandi,  // buka layar ubah kata sandi saat diketuk
                      akhir: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_outlined, size: 18, color: AppColors.headerGreen),
                            SizedBox(width: 5),
                            Text(
                              'Ganti',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.headerGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _tombolKeluar(),  // tombol aksi keluar dari akun
                                        const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _tombolKeluar() {  // bangun tombol merah untuk keluar akun
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(  // tombol aksi keluar dengan ikon logout
        onPressed: _keluar,  // jalankan alur konfirmasi dan logout
        icon: const Icon(Icons.logout, size: 20),
        label: const Text(
          'Keluar Akun',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF0000),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  Widget _avatar(String? foto) {  // bangun tampilan foto profil atau ikon bawaan
    final bawaan = Container(  // avatar lingkaran hijau saat foto tidak tersedia
      width: 74,
      height: 74,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Color(0xFF3F7F2A), shape: BoxShape.circle),
      child: const Icon(Icons.person_outline, size: 48, color: Colors.white),
    );

    return Container(  // bingkai lingkaran abu-abu di luar avatar
      width: 96,
      height: 96,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Color(0xFFDADADA), shape: BoxShape.circle),
      child: foto == null  // cek apakah URL foto profil tersedia
          ? bawaan  // pakai ikon bawaan jika foto kosong
          : ClipOval(  // potong gambar foto menjadi bentuk lingkaran
              child: Image.network(  // muat foto profil dari server
                '${ApiConfig.baseUrl}/$foto',
                width: 96,
                height: 96,
                fit: BoxFit.cover,
                // Foto belum ada di server / gagal dimuat: pakai ikon bawaan.
                errorBuilder: (_, _, _) => bawaan,
              ),
            ),
    );
  }

  Widget _label(String text) {  // bangun teks label di atas kolom info
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _kolom(String isi, {Widget? akhir, VoidCallback? onTap}) {  // bangun kotak tampilan satu baris data profil
    return Material(  // permukaan material agar efek sentuh terlihat
      color: AppColors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(  // area sentuh jika kolom memiliki aksi
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(  // kotak berbingkai penampung nilai data
          height: 48,
          padding: const EdgeInsets.only(left: 14, right: 4),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  isi,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppColors.textHint),
                ),
              ),
              ?akhir,  // tampilkan widget tambahan di kanan jika ada
            ],
          ),
        ),
      ),
    );
  }
}