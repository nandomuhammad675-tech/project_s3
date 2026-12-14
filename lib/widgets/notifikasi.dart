import 'dart:async';
import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Jenis notifikasi: menentukan warna dan ikon.
enum JenisNotifikasi { berhasil, gagal, peringatan, info }

/// Kunci navigator global yang didaftarkan oleh main.dart agar notifikasi selalu tampil di ATAS layar.
GlobalKey<NavigatorState>? _globalNavigatorKey;

/// Daftarkan navigatorKey global saat aplikasi dimulai.
void pasangNavigatorNotifikasi(GlobalKey<NavigatorState> key) {
  _globalNavigatorKey = key;
}

OverlayEntry? _entryAktif;
Timer? _timerAktif;

void _tutupNotifikasiAktif() {
  _timerAktif?.cancel();
  _timerAktif = null;
  _entryAktif?.remove();
  _entryAktif = null;
}

/// Menampilkan pop-up notifikasi mengambang di ATAS layar dengan durasi auto-hilang dan animasi halus.
void tampilkanNotifikasi(
  BuildContext context,
  String pesan, {
  JenisNotifikasi jenis = JenisNotifikasi.info,
  String? judul,
  Duration? durasi,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true) ??
      _globalNavigatorKey?.currentState?.overlay;
  if (overlay != null) {
    _tampilkanDiOverlay(overlay, pesan, jenis: jenis, judul: judul, durasi: durasi);
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(buatNotifikasi(pesan, jenis: jenis, durasi: durasi));
  }
}

/// Menampilkan notifikasi melayang di ATAS layar dari luar widget (mis. main.dart saat 401).
void tampilkanNotifikasiDi(
  ScaffoldMessengerState messenger,
  String pesan, {
  JenisNotifikasi jenis = JenisNotifikasi.info,
  String? judul,
  Duration? durasi,
}) {
  final overlay = _globalNavigatorKey?.currentState?.overlay;
  if (overlay != null) {
    _tampilkanDiOverlay(overlay, pesan, jenis: jenis, judul: judul, durasi: durasi);
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(buatNotifikasi(pesan, jenis: jenis, durasi: durasi));
}

void _tampilkanDiOverlay(
  OverlayState overlay,
  String pesan, {
  required JenisNotifikasi jenis,
  String? judul,
  Duration? durasi,
}) {
  _tutupNotifikasiAktif();

  final waktuTampil =
      durasi ?? Duration(seconds: jenis == JenisNotifikasi.gagal ? 4 : 3);

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _KartuNotifikasiAtas(
      pesan: pesan,
      judul: judul,
      jenis: jenis,
      durasi: waktuTampil,
      onTutup: () {
        if (_entryAktif == entry) {
          _tutupNotifikasiAktif();
        } else {
          entry.remove();
        }
      },
    ),
  );

  _entryAktif = entry;
  overlay.insert(entry);
  _timerAktif = Timer(waktuTampil + const Duration(milliseconds: 280), () {
    if (_entryAktif == entry) {
      _tutupNotifikasiAktif();
    }
  });
}

/// Fallback SnackBar jika Overlay tidak tersedia (misalnya pada unit test tertentu).
SnackBar buatNotifikasi(
  String pesan, {
  JenisNotifikasi jenis = JenisNotifikasi.info,
  Duration? durasi,
}) {
  final (Color warna, IconData ikon) = _gayaJenis(jenis);
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: warna,
    elevation: 6,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    duration: durasi ?? Duration(seconds: jenis == JenisNotifikasi.gagal ? 4 : 3),
    content: Row(
      children: [
        Icon(ikon, color: Colors.white, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            pesan,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ),
      ],
    ),
  );
}

(Color, IconData) _gayaJenis(JenisNotifikasi jenis) => switch (jenis) {
      JenisNotifikasi.berhasil => (const Color(0xFF2E7D32), Icons.check_circle_rounded),
      JenisNotifikasi.gagal => (AppColors.accentRed, Icons.error_rounded),
      JenisNotifikasi.peringatan => (const Color(0xFFD97706), Icons.warning_amber_rounded),
      JenisNotifikasi.info => (AppColors.headerGreen, Icons.info_rounded),
    };

class _KartuNotifikasiAtas extends StatefulWidget {
  final String pesan;
  final String? judul;
  final JenisNotifikasi jenis;
  final Duration durasi;
  final VoidCallback onTutup;

  const _KartuNotifikasiAtas({
    required this.pesan,
    required this.jenis,
    required this.durasi,
    required this.onTutup,
    this.judul,
  });

  @override
  State<_KartuNotifikasiAtas> createState() => _KartuNotifikasiAtasState();
}

class _KartuNotifikasiAtasState extends State<_KartuNotifikasiAtas>
    with TickerProviderStateMixin {
  late final AnimationController _slideCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 200),
  );
  late final AnimationController _progressCtrl = AnimationController(
    vsync: this,
    duration: widget.durasi,
  );
  bool _menutup = false;

  @override
  void initState() {
    super.initState();
    _slideCtrl.forward();
    _progressCtrl.forward().whenComplete(() {
      if (mounted && !_menutup) _mulaiTutup();
    });
  }

  Future<void> _mulaiTutup() async {
    if (_menutup) return;
    _menutup = true;
    try {
      await _slideCtrl.reverse();
    } catch (_) {}
    if (mounted) widget.onTutup();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (warna, ikon) = _gayaJenis(widget.jenis);
    final topPad = MediaQuery.of(context).padding.top + 10;

    return Positioned(
      top: topPad,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1.15),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic)),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut),
          child: Dismissible(
            key: ValueKey('notif_${widget.pesan}_${widget.hashCode}'),
            direction: DismissDirection.up,
            onDismissed: (_) => widget.onTutup(),
            child: Material(
              color: Colors.transparent,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: warna,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: warna.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 13, 10, 11),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(ikon, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.judul != null && widget.judul!.isNotEmpty) ...[
                                  Text(
                                    widget.judul!,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                ],
                                Text(
                                  widget.pesan,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12.5,
                                    height: 1.35,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: _mulaiTutup,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.close_rounded,
                                color: Colors.white.withValues(alpha: 0.85),
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Bar progres durasi auto-hilang
                    AnimatedBuilder(
                      animation: _progressCtrl,
                      builder: (context, child) => LinearProgressIndicator(
                        value: 1.0 - _progressCtrl.value,
                        minHeight: 3,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
