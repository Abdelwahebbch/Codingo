import 'package:flutter/material.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

/// Progress drawn as a row of amber squares, the "bits" of the logo.
///
/// The website draws all progress this way too. The squares have a fixed
/// [size] and shrink when there is not enough room for them.
class Bits extends StatelessWidget {
  const Bits({
    super.key,
    required this.value,
    this.count = 10,
    this.size = 14,
    this.onBrand = false,
  });

  /// From 0 to 1. A square can be partly filled.
  final double value;
  final int count;
  final double size;

  /// Whether it is on the brand gradient instead of a normal surface.
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final fraction = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final gap = size * 0.3;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: 'Progress',
      value: '${(fraction * 100).round()}%',
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: CustomPaint(
          size: Size(count * size + (count - 1) * gap, size),
          painter: _BitsPainter(
            filled: fraction * count,
            count: count,
            empty: onBrand
                ? Colors.white.withValues(alpha: 0.24)
                : isDark
                    ? AppTheme.bitEmptyDark
                    : AppTheme.bitEmptyLight,
          ),
        ),
      ),
    );
  }
}

class _BitsPainter extends CustomPainter {
  const _BitsPainter(
      {required this.filled, required this.count, required this.empty});

  final double filled;
  final int count;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    // Squares and gaps of 0.3 squares share the width.
    final side = size.width / (count + (count - 1) * 0.3);
    final top = (size.height - side) / 2;
    final emptyPaint = Paint()..color = empty;
    final fullPaint = Paint()..color = AppTheme.bitColor;
    for (var i = 0; i < count; i++) {
      final rect = Rect.fromLTWH(i * side * 1.3, top, side, side);
      final square =
          RRect.fromRectAndRadius(rect, Radius.circular(side * 0.28));
      final part = (filled - i).clamp(0.0, 1.0);
      if (part < 1) canvas.drawRRect(square, emptyPaint);
      if (part <= 0) continue;
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(rect.left, top, side * part, side))
        ..drawRRect(square, fullPaint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BitsPainter old) =>
      old.filled != filled || old.count != count || old.empty != empty;
}
