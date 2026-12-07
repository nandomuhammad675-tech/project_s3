import 'package:flutter/material.dart';
import 'package:si_kesa/models/jadwal_model.dart';

/// Label kecil status jadwal: Selesai (hijau), Berlangsung (biru), Menunggu (kuning), Akan Datang (krem).
class StatusJadwalChip extends StatelessWidget {  // chip penanda status waktu pelaksanaan jadwal
  final StatusJadwal status;  // status jadwal yang akan ditampilkan

  const StatusJadwalChip({super.key, required this.status});  // konstruktor chip status jadwal

  @override
  Widget build(BuildContext context) {  // bangun tampilan chip warna sesuai status
    final (teks, latar, huruf) = switch (status) {  // petakan status jadwal ke teks dan pasangan warna
      StatusJadwal.selesai => ('Selesai', const Color(0xFFD8F3DC), const Color(0xFF2E7D32)),  // gaya hijau untuk jadwal selesai
      StatusJadwal.berlangsung => ('Berlangsung', const Color(0xFFD6EBFF), const Color(0xFF1565C0)),  // gaya biru untuk jadwal berlangsung
      StatusJadwal.menunggu => ('Menunggu', const Color(0xFFFFF3B0), const Color(0xFF8A6D00)),  // gaya kuning untuk jadwal menunggu
      StatusJadwal.akanDatang => ('Akan Datang', const Color(0xFFF3EFE3), const Color(0xFF4A2E06)),  // gaya krem untuk jadwal mendatang
    };
    return Container(  // kotak label kecil membulat untuk status
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(6)),
      child: Text(  // tampilkan teks status jadwal
        teks,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: huruf),
      ),
    );
  }
}