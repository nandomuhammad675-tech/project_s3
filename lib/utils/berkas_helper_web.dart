import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

const String _mimeXlsx = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';  // tipe MIME standar berkas Excel XLSX

/// Web: berkas langsung terunduh lewat browser (masuk folder Download).
Future<void> bagikanExcel(Uint8List bytes, String namaFile) async {  // picu unduhan berkas Excel lewat browser
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: _mimeXlsx));  // bungkus bytes menjadi Blob berformat XLSX
  final url = web.URL.createObjectURL(blob);  // buat URL sementara dari Blob
  final tautan = web.HTMLAnchorElement()  // buat elemen tautan HTML untuk unduh
    ..href = url
    ..download = namaFile;
  web.document.body?.append(tautan);  // tempelkan tautan sementara ke dokumen web
  tautan.click();  // simulasikan klik untuk mulai mengunduh
  tautan.remove();  // hapus elemen tautan dari dokumen
  web.URL.revokeObjectURL(url);  // bebaskan memori URL sementara
}