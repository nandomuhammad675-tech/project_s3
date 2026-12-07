import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

class LoadingIndicator extends StatelessWidget {  // widget indikator pemuatan standar aplikasi
  const LoadingIndicator({super.key});  // konstruktor indikator pemuatan

  @override
  Widget build(BuildContext context) {  // bangun lingkaran loading di tengah layar
    return const Center(  // pusatkan indikator muat secara horizontal dan vertikal
      child: Padding(
        padding: EdgeInsets.all(32),
        child: CircularProgressIndicator(color: AppColors.primary),  // indikator putar berwarna utama aplikasi
      ),
    );
  }
}
