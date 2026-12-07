import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:si_kesa/config/theme_config.dart';

class AppTextField extends StatefulWidget {  // komponen kolom input teks standar aplikasi
  final String label;  // teks label di atas kolom input
  final String hint;  // teks petunjuk saat input masih kosong
  final TextEditingController controller;  // controller pengendali teks input
  final bool isPassword;  // penanda apakah input berupa kata sandi
  final TextInputType keyboardType;  // jenis keyboard yang ditampilkan saat mengetik
  final List<TextInputFormatter>? inputFormatters;  // daftar formatter penyaring karakter input
  final int? maxLength;  // batas maksimal jumlah karakter input
  final ValueChanged<String>? onChanged;  // callback saat isi teks berubah
  final bool enabled;  // status aktif atau nonaktif kolom input

  const AppTextField({  // konstruktor kolom input teks
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.maxLength,
    this.onChanged,
    this.enabled = true,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();  // buat state untuk kelola visibilitas sandi
}

class _AppTextFieldState extends State<AppTextField> {  // state pengelola tampil atau sembunyi kata sandi
  late bool _obscure = widget.isPassword;  // status apakah teks sedang disembunyikan

  OutlineInputBorder _border(Color color) => OutlineInputBorder(  // buat gaya garis tepi kolom sesuai warna
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: color),
      );

  @override
  Widget build(BuildContext context) {  // bangun tampilan label dan kolom input
    return Column(  // susun label di atas kolom teks
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(  // tampilkan label kolom input
          widget.label,
          style: const TextStyle(fontSize: 13, color: AppColors.textDark),
        ),
        const SizedBox(height: 8),
        TextField(  // kolom input teks utama
          controller: widget.controller,
          enabled: widget.enabled,
          obscureText: _obscure,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          maxLength: widget.maxLength,
          onChanged: widget.onChanged,
          style: const TextStyle(fontSize: 14, color: AppColors.textDark),
          decoration: InputDecoration(  // dekorasi tampilan dan batas kolom input
            counterText: '', // sembunyikan hitungan karakter
            hintText: widget.hint,
            hintStyle: const TextStyle(fontSize: 14, color: AppColors.textHint),
            filled: true,
            fillColor: AppColors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            enabledBorder: _border(AppColors.border),
            disabledBorder: _border(AppColors.border),
            focusedBorder: _border(AppColors.primary),
            suffixIcon: widget.isPassword  // tampilkan tombol mata hanya untuk kolom sandi
                ? IconButton(  // tombol pengubah status visibilitas kata sandi
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textDark,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),  // balikkan status sembunyi atau tampilkan sandi
                  )
                : null,
          ),
        ),
      ],
    );
  }
}