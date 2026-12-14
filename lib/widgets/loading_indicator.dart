import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/services/locale_service.dart';

/// Indikator pemuatan resmi SI-KESA menggunakan logo sekolah dengan cincin animasi halus.
class LoadingIndicator extends StatefulWidget {
  final double size;
  final String? label;
  final bool compact;

  const LoadingIndicator({
    super.key,
    this.size = 64,
    this.label,
    this.compact = false,
  });

  /// Versi ringkas untuk tombol atau area pemuatan kecil.
  const LoadingIndicator.small({
    super.key,
    this.size = 24,
  })  : label = null,
        compact = true;

  @override
  State<LoadingIndicator> createState() => _LoadingIndicatorState();
}

class _LoadingIndicatorState extends State<LoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final logoSize = s * 0.62;

    final emblem = AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final pulse = 0.94 + 0.06 * math.sin(_ctrl.value * 2 * math.pi);
        return SizedBox(
          width: s,
          height: s,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: _ctrl.value * 2 * math.pi,
                child: CustomPaint(
                  size: Size(s, s),
                  painter: _CincinLogoPainter(strokeWidth: widget.compact ? 2.4 : 3.4),
                ),
              ),
              Transform.scale(
                scale: pulse,
                child: Container(
                  width: s * 0.78,
                  height: s * 0.78,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    boxShadow: widget.compact
                        ? null
                        : [
                            BoxShadow(
                              color: AppColors.headerGreen.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                  ),
                  padding: EdgeInsets.all(widget.compact ? 2 : 5),
                  child: child,
                ),
              ),
            ],
          ),
        );
      },
      child: Image.asset(
        'assets/images/logo_sekolah.png',
        width: logoSize,
        height: logoSize,
        fit: BoxFit.contain,
      ),
    );

    if (widget.compact) {
      return Center(child: emblem);
    }

    final teks = widget.label ?? AppStrings.t('Memuat...');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            emblem,
            if (teks.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                teks,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CincinLogoPainter extends CustomPainter {
  final double strokeWidth;
  const _CincinLogoPainter({required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final deflated = rect.deflate(strokeWidth / 2);

    final trackPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(deflated, 0, 2 * math.pi, false, trackPaint);

    final arcPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 1.4,
        colors: [
          AppColors.headerGreen,
          AppColors.primary,
          AppColors.navActive,
        ],
      ).createShader(deflated)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    canvas.drawArc(deflated, -math.pi / 2, math.pi * 1.25, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _CincinLogoPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth;
}
