import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/widgets/app_dialog.dart';
import 'package:si_kesa/widgets/app_text_field.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/notifikasi.dart';
import 'package:si_kesa/widgets/primary_button.dart';

/// Ganti kata sandi Guru (PUT /api/auth/password). Berhasil -> kembali ke Profil dengan hasil true.
class GantiPasswordScreen extends StatefulWidget {
  const GantiPasswordScreen({super.key});

  @override
  State<GantiPasswordScreen> createState() => _GantiPasswordScreenState();
}

class _GantiPasswordScreenState extends State<GantiPasswordScreen> {
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();

  bool _loading = false;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  /// Validasi menyeluruh dengan istilah "kata sandi" yang konsisten (Poin #11 & #13).
  (String judul, String pesan)? _validasi() {
    if (_lama.text.isEmpty && _baru.text.isEmpty && _ulang.text.isEmpty) {
      return (
        tr('Form Belum Diisi', 'Form Empty'),
        tr(
          'Silakan lengkapi kata sandi lama, kata sandi baru, dan konfirmasi kata sandi.',
          'Please fill in your current password, new password, and confirmation.',
        ),
      );
    }
    if (_lama.text.isEmpty) {
      return (
        tr('Kata Sandi Lama Kosong', 'Current Password Required'),
        tr('Kata sandi lama wajib diisi terlebih dahulu.', 'Current password is required.'),
      );
    }
    if (_baru.text.isEmpty) {
      return (
        tr('Kata Sandi Baru Kosong', 'New Password Required'),
        tr('Kata sandi baru wajib diisi.', 'New password is required.'),
      );
    }
    if (_baru.text.length < 8) {
      return (
        tr('Kata Sandi Terlalu Pendek', 'Password Too Short'),
        tr(
          'Kata sandi baru kurang dari 8 karakter. Gunakan minimal 8 karakter.',
          'New password must be at least 8 characters long.',
        ),
      );
    }
    if (_baru.text.length > 72) {
      return (
        tr('Kata Sandi Terlalu Panjang', 'Password Too Long'),
        tr(
          'Kata sandi baru maksimal 72 karakter.',
          'New password can be at most 72 characters.',
        ),
      );
    }
    if (_baru.text == _lama.text) {
      return (
        tr('Kata Sandi Sama', 'Same Password'),
        tr(
          'Kata sandi baru tidak boleh sama dengan kata sandi lama.',
          'New password cannot be the same as the current password.',
        ),
      );
    }
    if (_ulang.text.isEmpty) {
      return (
        tr('Konfirmasi Kosong', 'Confirmation Required'),
        tr(
          'Konfirmasi kata sandi baru wajib diisi.',
          'Please confirm your new password.',
        ),
      );
    }
    if (_baru.text != _ulang.text) {
      return (
        tr('Kata Sandi Tidak Sama', 'Passwords Do Not Match'),
        tr(
          'Konfirmasi kata sandi baru tidak cocok. Pastikan penulisannya sama.',
          'Password confirmation does not match.',
        ),
      );
    }
    return null;
  }

  String _rapikanPesanServer(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('lama') && (lower.contains('salah') || lower.contains('tidak sesuai') || lower.contains('invalid'))) {
      return tr(
        'Kata sandi lama yang Anda masukkan salah. Silakan periksa kembali.',
        'The current password you entered is incorrect. Please try again.',
      );
    }
    return raw
        .replaceAll('Password', 'Kata sandi')
        .replaceAll('password', 'kata sandi');
  }

  Future<void> _simpan() async {
    if (_loading) return;
    final salah = _validasi();
    if (salah != null) {
      tampilkanNotifikasi(
        context,
        salah.$2,
        judul: salah.$1,
        jenis: JenisNotifikasi.peringatan,
        durasi: const Duration(seconds: 4),
      );
      return;
    }

    final setuju = await tampilkanDialogKonfirmasi(
      context,
      judul: tr('Simpan Kata Sandi Baru?', 'Save New Password?'),
      pesan: tr(
        'Pastikan Anda mengingat kata sandi baru ini untuk masuk kembali di lain waktu.',
        'Make sure you remember your new password for future logins.',
      ),
      labelKonfirmasi: tr('Ya, Simpan', 'Yes, Save'),
      tipe: TipeDialog.konfirmasi,
      ikon: Icons.lock_reset_rounded,
    );
    if (setuju != true || !mounted) return;

    setState(() => _loading = true);
    try {
      await AuthService.gantiPasswordGuru(_lama.text, _baru.text);
      await NotifikasiAppService.instance.kirim(
        judul: tr('Kata Sandi Diperbarui', 'Password Updated'),
        pesan: tr(
          'Kata sandi akun guru Anda telah berhasil diperbarui.',
          'Your teacher account password has been updated successfully.',
        ),
        kategori: 'sistem',
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final raw = e is ApiException
          ? (e.errors.values.firstOrNull ?? e.message)
          : pesanDariError(e);
      setState(() => _loading = false);
      tampilkanNotifikasi(
        context,
        _rapikanPesanServer(raw),
        judul: tr('Gagal Mengubah Kata Sandi', 'Failed to Change Password'),
        jenis: JenisNotifikasi.gagal,
        durasi: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(
        title: AppStrings.t('Ganti Kata Sandi'),
        builder: (tinggiHeader) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, tinggiHeader + 24, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.toggleBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.headerGreen.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: AppColors.headerGreen,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr(
                          'Gunakan kata sandi baru minimal 8 karakter dan berbeda dari kata sandi lama.',
                          'Use a new password of at least 8 characters, different from your current one.',
                        ),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              AppTextField(
                label: AppStrings.t('Kata Sandi Lama'),
                hint: AppStrings.t('Masukkan kata sandi lama'),
                controller: _lama,
                isPassword: true,
                enabled: !_loading,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: AppStrings.t('Kata Sandi Baru'),
                hint: AppStrings.t('Minimal 8 karakter'),
                controller: _baru,
                isPassword: true,
                enabled: !_loading,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: AppStrings.t('Konfirmasi Kata Sandi Baru'),
                hint: AppStrings.t('Ulangi kata sandi baru'),
                controller: _ulang,
                isPassword: true,
                enabled: !_loading,
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: AppStrings.t('Simpan Kata Sandi'),
                loading: _loading,
                onPressed: _simpan,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
