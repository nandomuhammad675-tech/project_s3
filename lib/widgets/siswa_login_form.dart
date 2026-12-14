import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/wali/siswa_main_screen.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/widgets/app_text_field.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/widgets/primary_button.dart';

/// Login Wali Murid / Siswa (NISN 10 digit & kata sandi = NISN).
class WaliLoginForm extends StatefulWidget {
  const WaliLoginForm({super.key});

  @override
  State<WaliLoginForm> createState() => _WaliLoginFormState();
}

class _WaliLoginFormState extends State<WaliLoginForm> {
  final _nisnC = TextEditingController();
  final _passwordC = TextEditingController();
  bool _loading = false;
  int _sisaKunci = 0;
  Timer? _timerKunci;

  @override
  void initState() {
    super.initState();
    _isiDariTersimpan();
    _cekKunci();
  }

  Future<void> _cekKunci() async {
    final sisa = await AuthService.sisaDetikKunci(Peran.wali);
    if (!mounted) return;
    if (sisa > 0) _mulaiHitungMundur(sisa);
  }

  void _mulaiHitungMundur(int detik) {
    _timerKunci?.cancel();
    setState(() => _sisaKunci = detik);
    _timerKunci = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_sisaKunci <= 1) {
        t.cancel();
        AuthService.resetGagalLogin(Peran.wali);
        setState(() => _sisaKunci = 0);
      } else {
        setState(() => _sisaKunci--);
      }
    });
  }

  Future<void> _isiDariTersimpan() async {
    final akun = await AuthService.bacaAkunWali();
    if (akun == null || !mounted) return;
    if (_nisnC.text.isEmpty) _nisnC.text = akun.nisn;
    if (_passwordC.text.isEmpty) _passwordC.text = akun.password;
  }

  @override
  void dispose() {
    _timerKunci?.cancel();
    _nisnC.dispose();
    _passwordC.dispose();
    super.dispose();
  }

  void _notif(
    String pesan, {
    JenisNotifikasi jenis = JenisNotifikasi.peringatan,
    String? judul,
    Duration? durasi,
  }) {
    if (!mounted) return;
    tampilkanNotifikasi(
      context,
      pesan,
      jenis: jenis,
      judul: judul,
      durasi: durasi,
    );
  }

  Future<void> _prosesGagalInput(String judul, String pesan) async {
    final status = await AuthService.catatGagalLogin(Peran.wali);
    if (!mounted) return;
    if (status.terkunci) {
      _mulaiHitungMundur(status.sisaDetik);
      _notif(
        tr(
          'Anda telah memasukkan data login yang salah sebanyak ${AuthService.maksPercobaanLogin} kali berturut-turut. Silakan tunggu ${status.sisaDetik} detik sebelum mencoba lagi.',
          'You have entered wrong login details ${AuthService.maksPercobaanLogin} times in a row. Please wait ${status.sisaDetik} seconds before trying again.',
        ),
        jenis: JenisNotifikasi.peringatan,
        judul: tr('Batas Percobaan Tercapai (5/5)', 'Attempt Limit Reached (5/5)'),
        durasi: const Duration(seconds: 5),
      );
      return;
    }
    final sisa = AuthService.maksPercobaanLogin - status.percobaan;
    final tambahan = sisa <= 2
        ? '\n${tr('Sisa percobaan: $sisa kali lagi.', 'Remaining attempts: $sisa left.')}'
        : '';
    _notif(
      '$pesan$tambahan',
      jenis: JenisNotifikasi.gagal,
      judul: judul,
      durasi: const Duration(seconds: 4),
    );
  }

  Future<void> _submit() async {
    if (_loading) return;

    if (_sisaKunci > 0) {
      _notif(
        tr(
          'Anda terlalu sering salah memasukkan data login (maks. 5 kali). Tunggu $_sisaKunci detik lagi.',
          'Too many failed login attempts (max 5). Please wait $_sisaKunci seconds.',
        ),
        jenis: JenisNotifikasi.peringatan,
        judul: tr('Login Dibatasi Sementara', 'Login Temporarily Locked'),
        durasi: const Duration(seconds: 4),
      );
      return;
    }

    final nisn = _nisnC.text.trim();
    final sandi = _passwordC.text.trim();

    // Validasi simetris field kosong (Poin #6)
    if (nisn.isEmpty && sandi.isEmpty) {
      _notif(
        tr(
          'NISN dan kata sandi belum diisi. Silakan isi keduanya terlebih dahulu.',
          'NISN and password are empty. Please fill in both fields first.',
        ),
        judul: tr('Form Belum Lengkap', 'Incomplete Form'),
      );
      return;
    }
    if (nisn.isEmpty) {
      _notif(
        tr(
          'NISN belum diisi. Silakan isi NISN terlebih dahulu.',
          'NISN is empty. Please enter your NISN first.',
        ),
        judul: tr('NISN Kosong', 'NISN Required'),
      );
      return;
    }
    if (sandi.isEmpty) {
      _notif(
        tr(
          'Kata sandi belum diisi. Silakan isi kata sandi terlebih dahulu.',
          'Password is empty. Please enter your password first.',
        ),
        judul: tr('Kata Sandi Kosong', 'Password Required'),
      );
      return;
    }
    if (nisn.length != 10) {
      _notif(
        tr(
          'NISN harus terdiri dari tepat 10 digit angka.',
          'NISN must be exactly 10 digits.',
        ),
        judul: tr('Format NISN Salah', 'Invalid NISN Format'),
      );
      return;
    }

    // Deteksi ketidakserasian NISN dan kata sandi (Poin #1 & #9)
    if (sandi != nisn) {
      _passwordC.clear();
      await _prosesGagalInput(
        tr('NISN & Kata Sandi Tidak Serasi', 'NISN & Password Mismatch'),
        tr(
          'NISN dan kata sandi tidak serasi. Periksa kembali kedua kolom tersebut.',
          'NISN and password do not match. Please double-check both fields.',
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService.loginWali(nisn);
      await AuthService.simpanAkunWali(nisn, sandi);
      await NotifikasiAppService.instance.muatUntuk(Peran.wali);
      if (!mounted) return;
      tampilkanNotifikasi(
        context,
        tr('Berhasil masuk ke portal Siswa.', 'Successfully signed in to Student portal.'),
        jenis: JenisNotifikasi.berhasil,
        durasi: const Duration(seconds: 2),
      );
      Navigator.of(context).pushAndRemoveUntil(
        buatRuteHalaman(const SiswaMainScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);

      final info = AuthService.klasifikasiErrorLoginWali(e);
      if (info.hitungGagal) {
        await _prosesGagalInput(info.judul, info.pesan);
      } else {
        _notif(
          info.pesan,
          jenis: info.jenis,
          judul: info.judul,
          durasi: const Duration(seconds: 4),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final terkunci = _sisaKunci > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr('Masuk ke Akun Siswa', 'Sign In to Student Account'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 24),
        AppTextField(
          label: AppStrings.t('NISN'),
          hint: AppStrings.t('Masukkan 10 digit NISN'),
          controller: _nisnC,
          enabled: !_loading && !terkunci,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 10,
        ),
        const SizedBox(height: 18),
        AppTextField(
          label: AppStrings.t('Kata Sandi'),
          hint: AppStrings.t('Masukkan Kata Sandi'),
          controller: _passwordC,
          isPassword: true,
          enabled: !_loading && !terkunci,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 10,
        ),
        if (terkunci) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_clock_rounded, size: 20, color: Color(0xFFD97706)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(
                      'Percobaan gagal mencapai batas 5 kali. Coba lagi dalam $_sisaKunci detik.',
                      'Failed attempts reached limit (5x). Try again in $_sisaKunci seconds.',
                    ),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 36),
        PrimaryButton(
          label: terkunci
              ? tr('Tunggu ($_sisaKunci dtk)', 'Wait (${_sisaKunci}s)')
              : AppStrings.t('Masuk'),
          loading: _loading,
          onPressed: terkunci ? null : _submit,
        ),
        const SizedBox(height: 28),
        Text(
          tr(
            'Akses khusus siswa aktif. Hubungi sekolah jika terkendala login.',
            'Active students only. Contact school admin if you have trouble signing in.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
