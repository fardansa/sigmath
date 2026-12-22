import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Ilustrasi kartu sambutan: sumbu Navy, parabola Burgundy terbuka ke atas,
/// dan titik Amber. Dipakai di Beranda sebagai representasi fungsi kuadrat,
/// bukan grafik presisi (grafik presisi ada di layar Tinjau Penjelasan).
class ParabolaIllustration extends StatelessWidget {
  const ParabolaIllustration({super.key, this.height = 140});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _ParabolaPainter()),
    );
  }
}

class _ParabolaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = AppColors.navy.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final curvePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final pointPaint = Paint()
      ..color = AppColors.amber
      ..style = PaintingStyle.fill;

    final originX = size.width * 0.5;
    final baseY = size.height * 0.88;
    final topY = size.height * 0.08;

    // Sumbu x dan y.
    canvas.drawLine(Offset(0, baseY), Offset(size.width, baseY), axisPaint);
    canvas.drawLine(Offset(originX, topY), Offset(originX, baseY), axisPaint);

    // Kurva parabola y = x^2, diskalakan ke kanvas, terbuka ke atas.
    final path = Path();
    const steps = 48;
    final span = size.width * 0.42;
    final heightSpan = baseY - topY;
    for (var i = 0; i <= steps; i++) {
      final t = (i / steps) * 2 - 1; // -1..1
      final x = originX + t * span;
      final normalizedY = t * t; // 0..1, puncak di t=0
      final y = baseY - normalizedY * heightSpan * 0.82;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, curvePaint);

    // Titik-titik Amber pada t = -1, -0.5, 0, 0.5, 1.
    for (final t in const [-1.0, -0.5, 0.0, 0.5, 1.0]) {
      final x = originX + t * span;
      final normalizedY = t * t;
      final y = baseY - normalizedY * heightSpan * 0.82;
      canvas.drawCircle(Offset(x, y), 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
