import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Bentuk pin dan tunas mengikuti aset resmi NANEM pada kanvas 240 × 240.
class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key, required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(110),
    painter: _LogoPainter(progress),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.progress);

  final double progress;

  static final Path _pin = Path()
    ..moveTo(120, 196.8)
    ..cubicTo(120, 196.8, 64.8, 144, 64.8, 103.2)
    ..cubicTo(64.8, 72.72, 89.52, 48, 120, 48)
    ..cubicTo(150.48, 48, 175.2, 72.72, 175.2, 103.2)
    ..cubicTo(175.2, 144, 120, 196.8, 120, 196.8)
    ..close();
  static final PathMetric _pinContour = _pin.computeMetrics().single;

  static final Path _sprout = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(116.16, 96, 123.84, 141.6),
        const Radius.circular(3.84),
      ),
    )
    ..moveTo(120, 117.6)
    ..cubicTo(103.2, 118.8, 90, 108, 87.6, 88.8)
    ..cubicTo(104.4, 87.6, 117.6, 97.2, 120, 117.6)
    ..close()
    ..moveTo(120, 105.6)
    ..cubicTo(121.2, 86.4, 134.4, 74.4, 153.6, 73.2)
    ..cubicTo(152.4, 92.4, 139.2, 104.4, 120, 105.6)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final tile = const Interval(
      0.08,
      0.41,
      curve: Curves.easeOutCubic,
    ).transform(progress);
    final trace = const Interval(
      0.17,
      0.59,
      curve: Curves.easeInOutCubic,
    ).transform(progress);
    final fill = const Interval(
      0.49,
      0.71,
      curve: Curves.easeOutCubic,
    ).transform(progress);
    final growth = const Interval(
      0.58,
      0.84,
      curve: Curves.easeOutCubic,
    ).transform(progress);

    canvas.save();
    canvas.scale(size.width / 240, size.height / 240);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 240, 240),
        const Radius.circular(69.6),
      ),
      Paint()..color = AppColors.primary.withValues(alpha: tile),
    );
    canvas.drawPath(
      _pin,
      Paint()..color = Colors.white.withValues(alpha: fill),
    );
    if (trace > 0 && fill < 1) {
      canvas.drawPath(
        _pinContour.extractPath(0, _pinContour.length * trace),
        Paint()
          ..color = Colors.white.withValues(alpha: 1 - fill)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5
          ..strokeCap = StrokeCap.round,
      );
    }
    if (growth > 0) {
      canvas.clipRect(Rect.fromLTRB(0, 142 - 70 * growth, 240, 157));
      canvas.drawPath(
        _sprout,
        Paint()..color = AppColors.primary.withValues(alpha: fill),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
