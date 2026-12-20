import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'workspace.dart';

class LineChart extends CustomPainter {
  final List<Trace> lines;
  final Color ink;
  LineChart(this.lines, this.ink);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 130 || size.height < 90 || lines.isEmpty) return;
    final area = Rect.fromLTRB(78, 12, size.width - 36, size.height - 32);
    var left = double.infinity,
        right = double.negativeInfinity,
        bottom = double.infinity,
        top = double.negativeInfinity;
    for (final line in lines) {
      for (final x in line.document.x) {
        left = math.min(left, x);
        right = math.max(right, x);
      }
      for (final y in line.series.y) {
        bottom = math.min(bottom, y);
        top = math.max(top, y);
      }
    }
    if (left == right) {
      left -= .5;
      right += .5;
    }
    if (bottom == top) {
      bottom -= .5;
      top += .5;
    }
    final grid = Paint()..color = ink.withValues(alpha: .18);
    void label(double value, Offset position, Alignment alignment) {
      final text = TextPainter(
        text: TextSpan(
          text: value.toStringAsPrecision(3),
          style: TextStyle(color: ink, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, position - alignment.alongSize(text.size));
      text.dispose();
    }

    for (var i = 0; i <= 4; i++) {
      final f = i / 4;
      final x = area.left + area.width * f, y = area.bottom - area.height * f;
      canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), grid);
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), grid);
      label(
        left + (right - left) * f,
        Offset(x, area.bottom + 6),
        Alignment.topCenter,
      );
      label(
        bottom + (top - bottom) * f,
        Offset(area.left - 6, y),
        Alignment.centerRight,
      );
    }
    for (final line in lines) {
      final path = Path();
      final pen = Paint()
        ..color = line.color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final xs = line.document.x, ys = line.series.y;
      for (var i = 0; i < xs.length; i++) {
        final x = area.left + area.width * ((xs[i] - left) / (right - left));
        final y =
            area.bottom - area.height * ((ys[i] - bottom) / (top - bottom));
        if (xs.length == 1) {
          canvas.drawCircle(Offset(x, y), 2, pen);
        }
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(LineChart old) => old.lines != lines || old.ink != ink;
}
