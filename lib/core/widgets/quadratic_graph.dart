import 'package:flutter/material.dart';

import '../../models/blueprint.dart';
import '../theme/app_colors.dart';

/// Pratinjau berskala dari data matematika blueprint.
class QuadraticGraph extends StatelessWidget {
  const QuadraticGraph({super.key, required this.math});
  final MathData math;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Grafik parabola dengan titik puncak (${math.vertex.join(', ')}), terbuka ke atas.',
      child: Container(
        height: 240,
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: CustomPaint(size: Size.infinite, painter: _GraphPainter(math)),
      ),
    );
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter(this.math);
  final MathData math;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(32, 14, size.width - 16, size.height - 28);
    if (plot.width <= 0 || plot.height <= 0) return;
    const xmin = -3.2, xmax = 3.2;
    final ymin = (math.c < 0 ? math.c - 2 : -2).toDouble();
    final ymax = (math.c + 10 > 2 ? math.c + 10 : 2).toDouble();
    double sx(double x) => plot.left + (x - xmin) / (xmax - xmin) * plot.width;
    double sy(double y) =>
        plot.bottom - (y - ymin) / (ymax - ymin) * plot.height;
    void label(String text, Offset position) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(color: AppColors.navy, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, position);
    }

    final grid = Paint()
      ..color = AppColors.outlineStrong.withValues(alpha: .22)
      ..strokeWidth = 1;
    final axis = Paint()
      ..color = AppColors.navy.withValues(alpha: .65)
      ..strokeWidth = 1.4;
    for (var x = -3; x <= 3; x++) {
      canvas.drawLine(
        Offset(sx(x.toDouble()), plot.top),
        Offset(sx(x.toDouble()), plot.bottom),
        x == 0 ? axis : grid,
      );
      label('$x', Offset(sx(x.toDouble()) - 5, plot.bottom + 4));
    }
    final step = ((ymax - ymin) / 6).ceil().clamp(1, 10);
    for (var y = (ymin / step).ceil() * step; y <= ymax; y += step) {
      canvas.drawLine(
        Offset(plot.left, sy(y.toDouble())),
        Offset(plot.right, sy(y.toDouble())),
        y == 0 ? axis : grid,
      );
      label('$y', Offset(2, sy(y.toDouble()) - 6));
    }
    canvas.drawLine(Offset(plot.left, sy(0)), Offset(plot.right, sy(0)), axis);
    final path = Path();
    for (var i = 0; i <= 120; i++) {
      final x = xmin + (xmax - xmin) * i / 120;
      final y = x * x + math.c;
      if (i == 0) {
        path.moveTo(sx(x), sy(y));
      } else {
        path.lineTo(sx(x), sy(y));
      }
    }
    canvas.save();
    canvas.clipRect(plot);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    final dot = Paint()..color = AppColors.primary;
    for (final point in math.points) {
      if (point.length >= 2) {
        canvas.drawCircle(
          Offset(sx(point[0].toDouble()), sy(point[1].toDouble())),
          4,
          dot,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) =>
      oldDelegate.math != math;
}
