import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/locale_service.dart';

/// Item pilihan untuk [AppDropdown].
class AppDropdownItem<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  const AppDropdownItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.trailing,
  });
}

/// Dropdown interaktif SI-KESA dengan animasi buka halus, pencarian otomatis untuk daftar panjang,
/// dan font Poppins konsisten di seluruh aplikasi.
class AppDropdown<T> extends StatefulWidget {
  final T? value;
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String hint;
  final String? judulSheet;
  final IconData? prefixIcon;
  final bool enabled;
  final bool? searchable;
  final bool compact;
  final Color? fillColor;
  final Color? borderColor;
  final double borderRadius;

  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint = 'Pilih',
    this.judulSheet,
    this.prefixIcon,
    this.enabled = true,
    this.searchable,
    this.compact = false,
    this.fillColor,
    this.borderColor,
    this.borderRadius = 12,
  });

  @override
  State<AppDropdown<T>> createState() => _AppDropdownState<T>();
}

class _AppDropdownState<T> extends State<AppDropdown<T>> {
  bool _terbuka = false;

  AppDropdownItem<T>? get _terpilih {
    for (final item in widget.items) {
      if (item.value == widget.value) return item;
    }
    return null;
  }

  Future<void> _bukaPemilih() async {
    if (!widget.enabled || widget.onChanged == null || widget.items.isEmpty) return;
    setState(() => _terbuka = true);
    final hasil = await showModalBottomSheet<_PilihanHasil<T>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SheetPilihanDropdown<T>(
        judul: widget.judulSheet ?? widget.hint,
        items: widget.items,
        terpilih: widget.value,
        searchable: widget.searchable ?? widget.items.length > 6,
      ),
    );
    if (mounted) setState(() => _terbuka = false);
    if (hasil != null && hasil.dipilih) {
      widget.onChanged?.call(hasil.nilai);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aktif = widget.enabled && widget.onChanged != null && widget.items.isNotEmpty;
    final item = _terpilih;
    final bg = widget.fillColor ?? (aktif ? AppColors.white : AppColors.toggleBg);
    final brd = _terbuka
        ? AppColors.primary
        : (widget.borderColor ?? AppColors.border);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: InkWell(
        onTap: aktif ? _bukaPemilih : null,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 12 : 14,
            vertical: widget.compact ? 10 : 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: brd,
              width: _terbuka ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              if (widget.prefixIcon != null) ...[
                Icon(
                  widget.prefixIcon,
                  size: widget.compact ? 18 : 20,
                  color: aktif ? AppColors.headerGreen : AppColors.textMuted,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  item?.label ?? widget.hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: widget.compact ? 13 : 13.5,
                    fontWeight: item != null ? FontWeight.w500 : FontWeight.w400,
                    color: item != null
                        ? (aktif ? AppColors.textDark : AppColors.textMuted)
                        : AppColors.textHint,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              AnimatedRotation(
                turns: _terbuka ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: widget.compact ? 20 : 22,
                  color: aktif ? AppColors.textDark : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PilihanHasil<T> {
  final bool dipilih;
  final T? nilai;
  const _PilihanHasil(this.dipilih, this.nilai);
}

class _SheetPilihanDropdown<T> extends StatefulWidget {
  final String judul;
  final List<AppDropdownItem<T>> items;
  final T? terpilih;
  final bool searchable;

  const _SheetPilihanDropdown({
    required this.judul,
    required this.items,
    required this.terpilih,
    required this.searchable,
  });

  @override
  State<_SheetPilihanDropdown<T>> createState() => _SheetPilihanDropdownState<T>();
}

class _SheetPilihanDropdownState<T> extends State<_SheetPilihanDropdown<T>> {
  final _cariC = TextEditingController();
  String _kata = '';

  @override
  void dispose() {
    _cariC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _kata.trim().toLowerCase();
    final tampil = q.isEmpty
        ? widget.items
        : widget.items
            .where((it) =>
                it.label.toLowerCase().contains(q) ||
                (it.subtitle?.toLowerCase().contains(q) ?? false))
            .toList();

    final maxHeight = MediaQuery.of(context).size.height * 0.72;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.judul,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              if (widget.searchable)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _cariC,
                    onChanged: (v) => setState(() => _kata = v),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13.5,
                      color: AppColors.textDark,
                    ),
                    decoration: InputDecoration(
                      hintText: AppStrings.t('Cari...'),
                      hintStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13.5,
                        color: AppColors.textHint,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
                      suffixIcon: _kata.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _cariC.clear();
                                setState(() => _kata = '');
                              },
                              icon: const Icon(Icons.clear_rounded, size: 18),
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.toggleBg,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                      ),
                    ),
                  ),
                ),
              const Divider(height: 1, color: AppColors.border),
              if (tampil.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                  child: Text(
                    AppStrings.t('Tidak ada hasil'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    itemCount: tampil.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final it = tampil[index];
                      final aktif = it.value == widget.terpilih;
                      return Material(
                        color: aktif
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(_PilihanHasil<T>(true, it.value)),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                if (it.icon != null) ...[
                                  Icon(
                                    it.icon,
                                    size: 20,
                                    color: aktif ? AppColors.primary : AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        it.label,
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 14,
                                          fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                                          color: aktif ? AppColors.textDark : AppColors.textTab,
                                        ),
                                      ),
                                      if (it.subtitle != null && it.subtitle!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          it.subtitle!,
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 11.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (it.trailing != null) ...[
                                  const SizedBox(width: 8),
                                  it.trailing!,
                                ],
                                if (aktif) ...[
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
