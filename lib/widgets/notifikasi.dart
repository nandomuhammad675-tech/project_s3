import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Jenis notifikasi: menentukan warna dan ikon.
enum JenisNotifikasi { berhasil, gagal, peringatan, info }  // kategori notifikasi untuk warna dan ikon

/// Membuat SnackBar bergaya aplikasi: melayang, membulat, ada ikon dan warna sesuai jenis.
SnackBar buatNotifikasi(String pesan, {JenisNotifikasi jenis = JenisNotifikasi.info}) {  // rakit SnackBar melayang sesuai jenis notifikasi
  final (Color warna, IconData ikon) = switch (jenis) {  // petakan jenis notifikasi ke warna dan ikon
    JenisNotifikasi.berhasil => (const Color(0xFF2E7D32), Icons.check_circle_rounded),  // hijau untuk aksi berhasil
    JenisNotifikasi.gagal => (AppColors.accentRed, Icons.error_rounded),  // merah untuk pesan kesalahan
    JenisNotifikasi.peringatan => (AppColors.primary, Icons.warning_amber_rounded),  // oranye untuk peringatan
    JenisNotifikasi.info => (AppColors.textDark, Icons.info_rounded),  // gelap untuk informasi umum
  };
  return SnackBar(  // buat komponen SnackBar kustom
    behavior: SnackBarBehavior.floating,  // tampilkan melayang di atas tepi bawah layar
    backgroundColor: warna,
    elevation: 6,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    duration: Duration(seconds: jenis == JenisNotifikasi.gagal ? 4 : 3),  // tampil lebih lama jika notifikasi gagal
    content: Row(  // susun ikon dan teks pesan sejajar
      children: [
        Icon(ikon, color: Colors.white, size: 22),  // ikon penanda status notifikasi
        const SizedBox(width: 12),
        Expanded(
          child: Text(  // tampilkan isi pesan notifikasi
            pesan,
            style: const TextStyle(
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

/// Menampilkan notifikasi memakai BuildContext (menggantikan notifikasi yang sedang tampil).
void tampilkanNotifikasi(  // tampilkan notifikasi melalui BuildContext aktif
  BuildContext context,
  String pesan, {
  JenisNotifikasi jenis = JenisNotifikasi.info,
}) {
  tampilkanNotifikasiDi(ScaffoldMessenger.of(context), pesan, jenis: jenis);  // delegasikan ke ScaffoldMessenger dari context
}

/// Sama seperti di atas, tetapi memakai ScaffoldMessengerState langsung
/// (dipakai saat tidak ada BuildContext, misalnya dari main.dart).
void tampilkanNotifikasiDi(  // tampilkan notifikasi langsung lewat ScaffoldMessengerState
  ScaffoldMessengerState messenger,
  String pesan, {
  JenisNotifikasi jenis = JenisNotifikasi.info,
}) {
  messenger  // ganti notifikasi lama dengan yang baru
    ..hideCurrentSnackBar()  // sembunyikan SnackBar yang masih tampil
    ..showSnackBar(buatNotifikasi(pesan, jenis: jenis));  // tampilkan SnackBar baru
}
