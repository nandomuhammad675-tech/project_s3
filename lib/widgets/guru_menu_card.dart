import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

/// Kartu menu "Akses Cepat" Guru: latar putih, garis tepi dan bayangan berwarna.
/// [onTap] null = menu dimatikan (mis. Guru belum menjadi wali kelas).
class GuruMenuCard extends StatelessWidget {  // kartu menu akses cepat di beranda guru
  final String title;  // judul utama menu
  final String subtitle;  // deskripsi singkat fungsi menu
  final IconData icon;  // ikon representasi menu
  final Color color;  // warna aksen ikon, bingkai, dan bayangan
  final VoidCallback? onTap;  // aksi saat kartu diketuk atau null bila nonaktif

  const GuruMenuCard({  // konstruktor kartu menu guru
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {  // bangun tampilan kartu menu dengan aksesibilitas
    final radius = BorderRadius.circular(12);  // samakan sudut membulat wadah dan efek riak
    return Semantics(  // beri informasi tombol untuk pembaca layar
      button: true,
      enabled: onTap != null,
      label: '$title. $subtitle',
      child: Opacity(  // redupkan tampilan jika menu sedang dimatikan
        opacity: onTap == null ? 0.45 : 1,
        child: Container(  // bingkai kartu putih dengan tepi berwarna
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: radius,
            border: Border.all(color: color, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(  // lapisan material agar efek sentuh terlihat
            color: Colors.transparent,
            child: InkWell(  // area interaksi sentuh pada kartu menu
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(  // lingkaran berwarna sebagai wadah ikon menu
                      radius: 22,
                      backgroundColor: color,
                      child: Icon(icon, color: Colors.white, size: 26),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(  // perkecil judul otomatis jika terlalu panjang
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(  // susun deskripsi singkat dan ikon panah kanan
                      children: [
                        Expanded(
                          child: Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: AppColors.textDark),
                          ),
                        ),
                        const Icon(Icons.chevron_right, size: 20, color: AppColors.textDark),  // ikon panah penanda kartu bisa dibuka
                      ],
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