/// Angka dari JSON bisa datang sebagai int, double, atau String; samakan menjadi int?.
int? asInt(dynamic v) {  // konversi nilai dinamis JSON ke int dengan aman
  if (v == null) return null;  // kembalikan null bila nilai kosong
  if (v is num) return v.toInt();  // ubah langsung jika sudah bertipe angka
  return int.tryParse('$v');  // coba parse dari string sebagai cadangan
}
