import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

/// Dipakai untuk menu yang layarnya belum dibuat. Hapus pemanggilan ini saat layarnya sudah ada.
void tampilkanBelumTersedia(BuildContext context, String nama) {  // tampilkan notifikasi sementara untuk menu yang belum dibuat
  tampilkanNotifikasi(context, 'Halaman $nama belum tersedia.');  // kirim pesan informasi lewat helper notifikasi
}