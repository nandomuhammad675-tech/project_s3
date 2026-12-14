import 'package:flutter/material.dart';
import 'package:si_kesa/config/api_config.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/screens/auth/login_screen.dart';
import 'package:si_kesa/screens/guru/profil/ganti_password_screen.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/guru_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/widgets/dialog_keluar.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Profil Akun Guru. Menampilkan info kelas wali (Poin #29), pilihan bahasa (Poin #19),
/// ganti kata sandi, dan keluar akun.
class ProfilGuruScreen extends StatefulWidget {
  final bool showBack;
  const ProfilGuruScreen({super.key, this.showBack = true});

  @override
  State<ProfilGuruScreen> createState() => _ProfilGuruScreenState();
}

class _ProfilGuruScreenState extends State<ProfilGuruScreen> {
  late Future<GuruModel> _profil = GuruService.me();

  void _muatUlang() => setState(() => _profil = GuruService.me());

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

  Future<void> _gantiSandi() async {
    final berhasil = await Navigator.of(context).push<bool>(
      buatRuteHalaman(const GantiPasswordScreen()),
    );
    if (berhasil == true && mounted) {
      tampilkanNotifikasi(
        context,
        tr('Kata sandi berhasil diganti.', 'Password updated successfully.'),
        jenis: JenisNotifikasi.berhasil,
      );
    }
  }

  String _formatNip(String nip) {
    final n = nip.replaceAll(RegExp(r'\s'), '');
    if (n.length != 18) return nip;
    return '${n.substring(0, 8)} ${n.substring(8, 14)} ${n.substring(14, 15)} ${n.substring(15)}';
  }

  String _isi(String v) => v.isEmpty ? '-' : v;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(
        title: AppStrings.t('Profil Guru'),
        showBack: widget.showBack,
        builder: (tinggiHeader) => FutureBuilder<GuruModel>(
          future: _profil,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Padding(
                padding: EdgeInsets.only(top: tinggiHeader),
                child: const LoadingIndicator(),
              );
            }
            if (snap.hasError) {
              return Padding(
                padding: EdgeInsets.only(top: tinggiHeader),
                child: Column(
                  children: [
                    Expanded(
                      child: ErrorState(
                        message: pesanDariError(snap.error!),
                        onRetry: _muatUlang,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: _tombolKeluar(),
                    ),
                  ],
                ),
              );
            }
            final g = snap.data!;
            final kelasWali = g.kelas != null && g.kelas!.nama.isNotEmpty
                ? g.kelas!.nama
                : null;
            final kelasAjarTeks = g.kelasAjar.isNotEmpty
                ? g.kelasAjar.map((k) => k.nama).join(', ')
                : null;

            return RefreshIndicator(
              color: AppColors.primary,
              edgeOffset: tinggiHeader,
              onRefresh: () async {
                _muatUlang();
                try {
                  await _profil;
                } catch (_) {}
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, tinggiHeader + 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: _avatar(g.fotoProfil)),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        g.nama,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    // Lencana ringkas peran & kelas wali agar langsung terlihat (Poin #29)
                    if (kelasWali != null || g.isGuruMapel) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.headerGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.headerGreen.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.class_rounded,
                                size: 15,
                                color: AppColors.headerGreen,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                kelasWali != null
                                    ? '${AppStrings.t('Wali Kelas')} $kelasWali'
                                    : '${tr('Guru Mapel', 'Subject Teacher')}: ${g.namaMapel ?? '-'}',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.headerGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    _label(AppStrings.t('Jabatan')),
                    _kolom(_isi(g.jabatan.isNotEmpty
                        ? g.jabatan
                        : (g.isGuruMapel
                            ? tr('Guru Mapel', 'Subject Teacher')
                            : (g.isWaliKelas
                                ? tr('Guru Kelas', 'Homeroom Teacher')
                                : g.tipeGuru)))),
                    if (kelasWali != null) ...[
                      const SizedBox(height: 14),
                      _label(AppStrings.t('Wali Kelas')),
                      _kolom(
                        g.kelas!.jumlahSiswaAktif != null
                            ? '${tr('Kelas', 'Class')} $kelasWali (${g.kelas!.jumlahSiswaAktif} ${tr('siswa', 'students')})'
                            : '${tr('Kelas', 'Class')} $kelasWali',
                        ikonDepan: Icons.school_rounded,
                      ),
                    ],
                    if (g.isGuruMapel && g.namaMapel != null && g.namaMapel!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _label(AppStrings.t('Mata Pelajaran Diampu')),
                      _kolom(g.namaMapel!),
                    ],
                    if (g.isGuruMapel && kelasAjarTeks != null) ...[
                      const SizedBox(height: 14),
                      _label(AppStrings.t('Kelas Mengajar')),
                      _kolom(kelasAjarTeks, ikonDepan: Icons.class_outlined),
                    ],
                    const SizedBox(height: 14),
                    _label(AppStrings.t('Username')),
                    _kolom(_isi(g.username)),
                    const SizedBox(height: 14),
                    _label(AppStrings.t('NIP')),
                    _kolom(_isi(_formatNip(g.nip))),
                    const SizedBox(height: 14),
                    _label(AppStrings.t('Email')),
                    _kolom(_isi(g.email)),
                    const SizedBox(height: 14),
                    _label(AppStrings.t('No. Telp')),
                    _kolom(_isi(g.noTelepon)),
                    const SizedBox(height: 14),
                    _label(AppStrings.t('Kata Sandi')),
                    _kolom(
                      '**********',
                      onTap: _gantiSandi,
                      akhir: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.edit_outlined, size: 18, color: AppColors.headerGreen),
                            const SizedBox(width: 5),
                            Text(
                              tr('Ganti', 'Change'),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.headerGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    _tombolKeluar(),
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

  Widget _tombolKeluar() {
    return SizedBox(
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _avatar(String? foto) {
    final bawaan = Container(
      width: 74,
      height: 74,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Color(0xFF3F7F2A), shape: BoxShape.circle),
      child: const Icon(Icons.person_outline, size: 48, color: Colors.white),
    );

    return Container(
      width: 96,
      height: 96,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Color(0xFFDADADA), shape: BoxShape.circle),
      child: foto == null
          ? bawaan
          : ClipOval(
              child: Image.network(
                '${ApiConfig.siteUrl}/$foto',
                width: 96,
                height: 96,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => bawaan,
              ),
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

  Widget _kolom(String isi, {Widget? akhir, VoidCallback? onTap, IconData? ikonDepan}) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.only(left: 14, right: 6),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              if (ikonDepan != null) ...[
                Icon(ikonDepan, size: 18, color: AppColors.headerGreen),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  isi,
                  overflow: TextOverflow.ellipsis,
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
        ),
      ),
    );
  }
}
