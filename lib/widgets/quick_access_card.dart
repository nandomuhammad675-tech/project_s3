import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

class QuickAccessCard extends StatelessWidget {  // kartu pintasan menu cepat di halaman beranda
  final String title;  // judul utama kartu pintasan
  final String subtitle;  // keterangan singkat di bawah judul
  final IconData icon;  // ikon fitur di dalam lingkaran
  final Color cardColor;  // warna latar kartu
  final Color iconColor;  // warna latar lingkaran ikon
  final VoidCallback? onTap;  // aksi saat kartu ditekan

  const QuickAccessCard({  // konstruktor kartu akses cepat
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.cardColor,
    required this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {  // bangun tampilan kartu pintasan
    return Material(  // wadah kartu dengan elevasi dan sudut membulat
      color: cardColor,
      elevation: 3,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(  // area sentuh dengan efek riak saat ditekan
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
          child: Column(  // susun ikon, judul, dan subjudul vertikal
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(  // badge lingkaran berisi ikon fitur
                radius: 20,
                backgroundColor: iconColor,
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 8),
              FittedBox(  // perkecil teks judul otomatis agar muat satu baris
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(  // judul menu pintasan
                  title,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Row(  // baris subjudul dan panah navigasi ke kanan
                children: [
                  Expanded(
                    child: Text(  // deskripsi singkat maksimal dua baris
                      subtitle,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const Icon(  // panah penanda kartu dapat dibuka
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.textDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}