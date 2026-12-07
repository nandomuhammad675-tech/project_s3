import 'package:flutter/widgets.dart';

/// Dipasang di kerangka Guru supaya layar mana pun (mis. Beranda) bisa berpindah ke tab bilah bawah
/// tanpa membuka salinan layar baru.
class GuruShellScope extends InheritedWidget {  // penyedia aksi pindah tab ke seluruh turunan guru
  const GuruShellScope({super.key, required this.onPindah, required super.child});  // konstruktor scope navigasi kerangka guru

  final void Function(int tab) onPindah;  // callback pengubah indeks tab aktif

  /// Pindah ke tab: 0 Home, 1 Jadwal, 2 Absen, 3 Profil.
  static void pindahTab(BuildContext context, int tab) {  // helper statis untuk pindah tab dari layar anak
    context.getInheritedWidgetOfExactType<GuruShellScope>()?.onPindah(tab);  // cari scope terdekat lalu jalankan perpindahan tab
  }

  @override
  bool updateShouldNotify(GuruShellScope oldWidget) => false;  // tidak perlu rebuild turunan karena fungsi statis
}