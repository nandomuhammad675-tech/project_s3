import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const String _mimeXlsx = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';  // tipe MIME standar berkas Excel XLSX

/// Menyimpan [bytes] sebagai berkas sementara, lalu membuka menu Bagikan
/// (simpan ke Drive/File, kirim WhatsApp, atau buka di aplikasi Excel).
Future<void> bagikanExcel(Uint8List bytes, String namaFile) async {  // simpan berkas Excel lalu buka menu bagikan
  final dir = await getTemporaryDirectory();  // ambil direktori sementara perangkat
  final berkas = File('${dir.path}/$namaFile');  // siapkan objek berkas tujuan sementara
  await berkas.writeAsBytes(bytes, flush: true);  // tulis data biner Excel ke berkas
  await SharePlus.instance.share(  // buka dialog bagikan sistem operasi
    ShareParams(  // parameter berkas dan judul untuk dibagikan
      files: [XFile(berkas.path, mimeType: _mimeXlsx, name: namaFile)],
      subject: namaFile,
    ),
  );
}