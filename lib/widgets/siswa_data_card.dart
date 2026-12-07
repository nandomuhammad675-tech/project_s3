import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

class SiswaDataCard extends StatelessWidget {  // kartu ringkasan identitas dan data diri siswa
  final String nama;  // nama lengkap siswa
  final String kelas;  // nama atau tingkat kelas siswa
  final String nisn;  // nomor induk siswa nasional
  final String status;  // status keaktifan siswa
  final String? waliKelas; // null = baris disembunyikan

  const SiswaDataCard({  // konstruktor kartu data diri siswa
    super.key,
    required this.nama,
    required this.kelas,
    required this.nisn,
    required this.status,
    this.waliKelas,
  });

  // Inisial dari dua kata pertama nama, misal "Aji Ariya" -> "AA"
  String get _initials {  // ambil huruf inisial maksimal dua kata dari nama
    final parts = nama.trim().split(RegExp(r'\s+'));  // pecah nama berdasarkan spasi
    final first = parts.isNotEmpty && parts[0].isNotEmpty ? parts[0][0] : '';  // ambil huruf awal kata pertama
    final second = parts.length > 1 ? parts[1][0] : '';  // ambil huruf awal kata kedua jika ada
    return (first + second).toUpperCase();  // gabungkan inisial dalam huruf kapital
  }

  @override
  Widget build(BuildContext context) {  // bangun tampilan kartu data diri siswa
    return Container(  // wadah luar kartu bernuansa krem dengan bayangan
      decoration: BoxDecoration(
        color: const Color(0xFFF3EFE3),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Judul kartu
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(  // baris header kartu berisi ikon orang dan judul
              children: const [
                CircleAvatar(  // ikon kecil penanda profil siswa
                  radius: 11,
                  backgroundColor: AppColors.textDark,
                  child: Icon(Icons.person, size: 15, color: Colors.white),
                ),
                SizedBox(width: 8),
                Text(  // teks judul kartu data diri
                  'Data Diri Siswa',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          // Isi kartu (putih)
          Container(  // kotak putih berisi biodata utama siswa
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(  // bagian atas berisi avatar inisial, nama, dan kelas
                  children: [
                    Container(  // lingkaran avatar berisi inisial nama siswa
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEFD2),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary, width: 2),
                      ),
                      child: Text(  // tampilkan huruf inisial siswa
                        _initials,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(  // susun nama lengkap dan label kelas siswa
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(  // tampilkan nama siswa satu baris dengan elipsis
                            nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(  // tampilkan keterangan kelas siswa
                            'Kelas $kelas',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _row('NISN', nisn),  // baris informasi NISN siswa
                _row('Status', status),  // baris informasi status siswa
                if (waliKelas != null) _row('Wali Kelas', waliKelas!),  // tampilkan wali kelas jika datanya tersedia
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {  // bangun satu baris pasangan label dan nilai biodata
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(  // sejajarkan label tetap, titik dua, dan isi nilai
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(  // lebar tetap agar tanda titik dua selalu lurus
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          Expanded(
            child: Text(  // nilai biodata yang dapat membungkus jika panjang
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}