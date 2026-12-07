import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';

enum LoginRole { guru, wali }  // pilihan peran login antara guru dan wali/siswa

class RoleToggle extends StatelessWidget {  // sakelar pemilih peran login Guru atau Siswa
  final LoginRole selected;  // peran yang sedang dipilih saat ini
  final ValueChanged<LoginRole> onChanged;  // callback saat pilihan peran berubah

  const RoleToggle({  // konstruktor toggle peran login
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {  // bangun tampilan wadah toggle peran
    return Container(  // bingkai luar toggle berbentuk kapsul membulat
      height: 56,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.toggleBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(  // tampilkan dua tab peran berdampingan
        children: [
          _item('Guru', LoginRole.guru),  // tab login sebagai guru
          _item('Siswa', LoginRole.wali),  // tab login sebagai siswa/wali
        ],
      ),
    );
  }

  Widget _item(String label, LoginRole role) {  // buat satu tombol tab peran
    final active = selected == role;  // cek apakah tab ini sedang aktif
    return Expanded(
      child: GestureDetector(  // deteksi ketukan di seluruh area tab
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(role),  // kirim peran terpilih ke parent
        child: AnimatedContainer(  // transisi halus warna latar saat berpindah tab
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,  // beri warna utama pada tab aktif
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(  // label nama peran pada tab
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: active ? FontWeight.w500 : FontWeight.w400,
              color: active ? AppColors.white : AppColors.textTab,
            ),
          ),
        ),
      ),
    );
  }
}