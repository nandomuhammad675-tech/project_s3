import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/dialog_keluar.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/sub_page_header.dart';

class ProfilSiswaScreen extends StatefulWidget {
  final bool showBack;
  final VoidCallback? onBack;
  const ProfilSiswaScreen({super.key, this.showBack = true, this.onBack});

  @override
  State<ProfilSiswaScreen> createState() => _ProfilSiswaScreenState();
}

class _ProfilSiswaScreenState extends State<ProfilSiswaScreen> {
  late Future<SiswaModel> _profil = WaliService.profil();
  bool _tampilSandi = false;

  void _muatUlang() {
    setState(() {
      _profil = WaliService.profil(refresh: true);
    });
  }

  Future<void> _keluar() async {
    final yakin = await tampilkanDialogKeluar(context);
    if (yakin != true) return;
    await AuthService.keluar();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      buatRuteHalaman(const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tinggi = AppHeader.tinggi(context);
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: FutureBuilder<SiswaModel>(
                    future: _profil,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return Padding(
                          padding: EdgeInsets.only(top: tinggi),
                          child: const LoadingIndicator(),
                        );
                      }
                      if (snap.hasError) {
                        return Padding(
                          padding: EdgeInsets.only(top: tinggi),
                          child: ErrorState(
                            message: pesanDariError(snap.error!),
                            onRetry: _muatUlang,
                          ),
                        );
                      }
                      final s = snap.data!;
                      return RefreshIndicator(
                        color: AppColors.primary,
                        edgeOffset: tinggi,
                        onRefresh: () async {
                          _muatUlang();
                          try {
                            await _profil;
                          } catch (_) {}
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(24, 24 + tinggi, 24, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(child: _avatar()),
                              const SizedBox(height: 12),
                              Center(
                                child: Text(
                                  s.nama,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              _label(AppStrings.t('NISN')),
                              _kolom(s.nisn),
                              const SizedBox(height: 14),
                              _label(tr('Kelas', 'Class')),
                              _kolom(s.namaKelas),
                              if (s.namaWaliKelas != null &&
                                  s.namaWaliKelas!.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                _label(AppStrings.t('Wali Kelas')),
                                _kolom(s.namaWaliKelas!),
                              ],
                              const SizedBox(height: 14),
                              _label(AppStrings.t('Kata Sandi')),
                              _kolom(
                                _tampilSandi ? s.nisn : '*' * s.nisn.length,
                                akhir: IconButton(
                                  icon: Icon(
                                    _tampilSandi
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.textDark,
                                  ),
                                  onPressed: () =>
                                      setState(() => _tampilSandi = !_tampilSandi),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SubPageHeader(
                    title: AppStrings.t('Profil Siswa'),
                    showBack: widget.showBack,
                    onBack: widget.onBack,
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _keluar,
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: Text(
                    AppStrings.t('Keluar Akun'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    return Container(
      width: 96,
      height: 96,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFDADADA),
        shape: BoxShape.circle,
      ),
      child: Container(
        width: 74,
        height: 74,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFF3F7F2A),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.person_outline, size: 48, color: Colors.white),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _kolom(String isi, {Widget? akhir}) {
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 14, right: 6),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isi,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                color: AppColors.textDark,
              ),
            ),
          ),
          ?akhir,
        ],
      ),
    );
  }
}
