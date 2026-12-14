import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/locale_service.dart';

enum LoginRole { guru, wali }

class RoleToggle extends StatelessWidget {
  final LoginRole selected;
  final ValueChanged<LoginRole> onChanged;

  const RoleToggle({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.toggleBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _item(AppStrings.t('Guru'), LoginRole.guru),
          _item(AppStrings.t('Siswa'), LoginRole.wali),
        ],
      ),
    );
  }

  Widget _item(String label, LoginRole role) {
    final active = selected == role;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? AppColors.white : AppColors.textTab,
            ),
          ),
        ),
      ),
    );
  }
}
