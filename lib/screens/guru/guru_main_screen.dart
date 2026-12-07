import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/screens/guru/absensi/absensi_screen.dart';
import 'package:si_kesa/screens/guru/dashboard_screen.dart';
import 'package:si_kesa/screens/guru/jadwal/jadwal_mengajar_screen.dart';
import 'package:si_kesa/screens/guru/profil/profil_screen.dart';
import 'package:si_kesa/widgets/guru_bottom_nav.dart';
import 'package:si_kesa/widgets/guru_shell_scope.dart';

/// Kerangka aplikasi Guru: bilah bawah (Home, Jadwal, Absen, Profil) selalu tampil.
/// Tiap tab punya Navigator sendiri, jadi halaman fitur yang dibuka dari tab itu
/// tampil di dalam tab tanpa menutupi bilah bawah.
/// Ikon tab hanya menyala saat pengguna berada di halaman utama tab itu.
class GuruMainScreen extends StatefulWidget {  // kerangka utama navigasi tab portal guru
  const GuruMainScreen({super.key});  // konstruktor layar utama guru

  @override
  State<GuruMainScreen> createState() => _GuruMainScreenState();  // buat state layar utama guru
}

class _GuruMainScreenState extends State<GuruMainScreen> {  // pengelola state tab dan navigasi guru
  static const _jumlahTab = 4;  // total tab pada bilah navigasi bawah

  int _index = 0;  // indeks tab yang sedang aktif
  final List<GlobalKey<NavigatorState>> _kunci =  // daftar kunci navigator untuk tiap tab
      List.generate(_jumlahTab, (_) => GlobalKey<NavigatorState>());
  final List<bool> _dibuka = [true, false, false, false]; // tab dimuat saat pertama dibuka
  final List<int> _kedalaman = List.filled(_jumlahTab, 0); // jumlah halaman di atas halaman utama tab

  late final List<_PengamatTab> _pengamat = List.generate(  // pemantau kedalaman rute untuk setiap tab
    _jumlahTab,
    (i) => _PengamatTab((dalam) {
      // Ditunda ke akhir frame supaya aman dipanggil di tengah proses navigasi.
      WidgetsBinding.instance.addPostFrameCallback((_) {  // jadwalkan pembaruan state setelah frame selesai
        if (mounted && _kedalaman[i] != dalam) setState(() => _kedalaman[i] = dalam);  // perbarui kedalaman tab jika berubah
      });
    }),
  );

  Widget _halamanUtama(int i) => switch (i) {  // kembalikan halaman akar sesuai indeks tab
        0 => const GuruDashboardScreen(),  // tab pertama halaman beranda guru
        1 => const JadwalMengajarGuruScreen(),  // tab kedua halaman jadwal mengajar
        2 => const AbsensiGuruScreen(),  // tab ketiga halaman absensi harian
        _ => const ProfilGuruScreen(),  // tab keempat halaman profil akun guru
      };

  /// Tampilkan halaman utama tab [i] (dipakai ikon bilah bawah dan menu di Beranda).
  void _pindah(int i) {  // pindah ke tab tertentu dan reset tumpukannya
    _kunci[i].currentState?.popUntil((r) => r.isFirst);  // kembali ke halaman awal pada tab tujuan
    if (i != _index) {  // ubah tab aktif hanya jika berbeda
      setState(() {  // tandai tab sudah dibuka dan perbarui indeks
        _dibuka[i] = true;  // aktifkan pemuatan lazy untuk tab tersebut
        _index = i;  // simpan indeks tab baru sebagai aktif
      });
    }
  }

  /// Tombol kembali HP: tutup halaman di tab aktif; bila sudah di halaman utama tab,
  /// pindah ke Home; bila sudah di Home, keluar aplikasi.
  Future<void> _kembali() async {  // tangani aksi tombol kembali perangkat
    final nav = _kunci[_index].currentState;  // ambil navigator milik tab yang aktif
    if (nav != null && await nav.maybePop()) return;  // tutup halaman anak jika masih ada di tab
    if (!mounted) return;  // batal jika layar sudah tidak aktif
    if (_index != 0) {  // jika bukan di beranda arahkan dulu ke beranda
      setState(() => _index = 0);  // kembali ke tab beranda utama
      return;
    }
    SystemNavigator.pop();  // keluar aplikasi saat kembali ditekan di beranda
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan kerangka tab guru
    // Saat keyboard terbuka, bilah bawah disembunyikan supaya tidak ikut naik menutupi isian.
    final keyboardTerbuka = MediaQuery.of(context).viewInsets.bottom > 0;  // deteksi apakah papan ketik sedang muncul
    // -1 = tidak ada ikon yang menyala (sedang di dalam halaman fitur).
    final ikonAktif = _kedalaman[_index] > 0 ? -1 : _index;  // nonaktifkan sorotan ikon saat di halaman anak

    return GuruShellScope(  // sediakan fungsi pindah tab untuk widget turunan
      onPindah: _pindah,
      child: PopScope(  // tangkap tombol kembali sistem secara manual
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {  // jalankan logika kembali kustom saat dicegat
          if (!didPop) _kembali();  // proses navigasi kembali sesuai kondisi tab
        },
        child: Scaffold(  // kerangka utama penampung tab dan bilah bawah
          resizeToAvoidBottomInset: false, // keyboard ditangani Scaffold di tiap halaman
          body: IndexedStack(  // pertahankan state semua tab yang sudah dibuka
            index: _index,
            children: [
              for (var i = 0; i < _jumlahTab; i++)  // bangun navigator terpisah untuk tiap tab
                if (_dibuka[i])  // muat navigator hanya jika tab pernah dibuka
                  Navigator(  // navigator bersarang khusus untuk tab ini
                    key: _kunci[i],
                    observers: [_pengamat[i]],
                    onGenerateRoute: (_) => MaterialPageRoute(  // buat rute halaman utama milik tab
                      builder: (_) => _halamanUtama(i),
                    ),
                  )
                else  // placeholder kosong untuk tab belum dibuka
                  const SizedBox.shrink(),  // widget kosong hemat memori sebelum tab diakses
            ],
          ),
          bottomNavigationBar:
              keyboardTerbuka ? null : GuruBottomNav(currentIndex: ikonAktif, onTap: _pindah),  // tampilkan bilah bawah saat keyboard tertutup
        ),
      ),
    );
  }
}

/// Menghitung berapa halaman fitur yang terbuka di atas halaman utama sebuah tab.
/// Dialog dan lembar bawah (bukan PageRoute) tidak dihitung.
class _PengamatTab extends NavigatorObserver {  // pengamat push pop rute pada navigator tab
  _PengamatTab(this.saatUbah);  // konstruktor dengan callback perubahan kedalaman

  final ValueChanged<int> saatUbah;  // callback saat jumlah halaman anak berubah
  int _dalam = 0;  // penghitung halaman aktif di atas halaman utama

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {  // dipanggil saat rute baru dibuka
    if (previousRoute != null && route is PageRoute) {  // hitung hanya halaman baru di atas akar
      _dalam++;  // tambah hitungan kedalaman halaman
      saatUbah(_dalam);  // kabari pendengar tentang kedalaman baru
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {  // dipanggil saat rute ditutup
    if (route is PageRoute && _dalam > 0) {  // kurangi hitungan jika rute halaman ditutup
      _dalam--;  // kurangi kedalaman halaman aktif
      saatUbah(_dalam);  // kabari pendengar tentang kedalaman baru
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {  // dipanggil saat rute dihapus dari tumpukan
    if (route is PageRoute && _dalam > 0) {  // kurangi hitungan jika rute halaman dihapus
      _dalam--;  // kurangi kedalaman halaman aktif
      saatUbah(_dalam);  // kabari pendengar tentang kedalaman baru
    }
  }
}