import 'package:flutter/material.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/widgets/app_header.dart';
import 'package:si_kesa/widgets/guru_header.dart';

class SiswaHeader extends StatelessWidget {
  const SiswaHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return AppHeader(
      left: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Portal Siswa', 'Student Portal'),
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            tr('Selamat Datang Di SI-KESA', 'Welcome to SI-KESA'),
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr('Semoga Hari Ini Menyenangkan!', 'Have a Wonderful Day!'),
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
      trailing: const TombolNotifikasiHeader(),
    );
  }
}
