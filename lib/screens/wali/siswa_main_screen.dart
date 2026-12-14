import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/screens/wali/absensi_screen.dart';
import 'package:si_kesa/screens/wali/dashboard_screen.dart';
import 'package:si_kesa/screens/wali/disiplin_screen.dart';
import 'package:si_kesa/screens/wali/nilai_screen.dart';
import 'package:si_kesa/screens/wali/profil_siswa_screen.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/notifikasi_app_service.dart';
import 'package:si_kesa/widgets/siswa_bottom_nav.dart';

/// Cangkang Wali Murid / Siswa: arsitektur disamakan dengan GuruMainScreen (tiap tab punya
/// Navigator sendiri sehingga bilah bawah tetap tampil konsisten saat membuka halaman fitur).
class SiswaMainScreen extends StatefulWidget {
  const SiswaMainScreen({super.key});

  @override
  State<SiswaMainScreen> createState() => _SiswaMainScreenState();
}

class _SiswaMainScreenState extends State<SiswaMainScreen> {
  static const _jumlahTab = 5;

  int _index = 0;
  final List<GlobalKey<NavigatorState>> _kunci =
      List.generate(_jumlahTab, (_) => GlobalKey<NavigatorState>());
  final List<bool> _dibuka = [true, false, false, false, false];
  final List<int> _kedalaman = List.filled(_jumlahTab, 0);

  @override
  void initState() {
    super.initState();
    NotifikasiAppService.instance.muatUntuk(Peran.wali);
  }

  late final List<_PengamatTabSiswa> _pengamat = List.generate(
    _jumlahTab,
    (i) => _PengamatTabSiswa((dalam) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _kedalaman[i] != dalam) setState(() => _kedalaman[i] = dalam);
      });
    }),
  );

  Widget _halamanUtama(int i) => switch (i) {
        0 => SiswaDashboardScreen(onBukaTab: _pindah),
        1 => NilaiSiswaScreen(showBack: false, onBack: () => _pindah(0)),
        2 => AbsensiSiswaScreen(showBack: false, onBack: () => _pindah(0)),
        3 => DisiplinSiswaScreen(showBack: false, onBack: () => _pindah(0)),
        _ => ProfilSiswaScreen(showBack: false, onBack: () => _pindah(0)),
      };

  void _pindah(int i) {
    _kunci[i].currentState?.popUntil((r) => r.isFirst);
    if (i != _index) {
      setState(() {
        _dibuka[i] = true;
        _index = i;
      });
    }
  }

  Future<void> _kembali() async {
    final nav = _kunci[_index].currentState;
    if (nav != null && await nav.maybePop()) return;
    if (!mounted) return;
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardTerbuka = MediaQuery.of(context).viewInsets.bottom > 0;
    final ikonAktif = _kedalaman[_index] > 0 ? -1 : _index;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _kembali();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < _jumlahTab; i++)
              if (_dibuka[i])
                Navigator(
                  key: _kunci[i],
                  observers: [_pengamat[i]],
                  onGenerateRoute: (_) => buatRuteHalaman(_halamanUtama(i)),
                )
              else
                const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: keyboardTerbuka
            ? null
            : SiswaBottomNav(
                currentIndex: ikonAktif,
                onTap: _pindah,
              ),
      ),
    );
  }
}

class _PengamatTabSiswa extends NavigatorObserver {
  _PengamatTabSiswa(this.saatUbah);

  final ValueChanged<int> saatUbah;
  int _dalam = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null && route is PageRoute) {
      _dalam++;
      saatUbah(_dalam);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && _dalam > 0) {
      _dalam--;
      saatUbah(_dalam);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && _dalam > 0) {
      _dalam--;
      saatUbah(_dalam);
    }
  }
}
