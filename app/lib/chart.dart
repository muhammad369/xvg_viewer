import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'workspace.dart';

/// Freeze presentation settings while reusing the immutable numeric columns.
class PlotLine {
  final List<double> x, y;
  final String name, fileName;
  final Color color;
  PlotLine(Trace trace)
    : x = trace.document.x,
      y = trace.series.y,
      name = trace.name,
      fileName = trace.fileName,
      color = trace.color;
}

class LineChart extends CustomPainter {
  final List<PlotLine> lines;
  final Color ink;
  LineChart(List<Trace> traces, this.ink)
    : lines = traces.map(PlotLine.new).toList();
  @override
  void paint(Canvas canvas, Size size) =>
      drawPlot(CanvasSurface(canvas), Offset.zero & size, lines, ink);
  @override
  bool shouldRepaint(LineChart old) => old.lines != lines || old.ink != ink;
}

abstract interface class ChartSurface {
  void stroke(Iterable<Offset> points, Color color, double width);
  void text(
    String value,
    Offset center,
    Color color,
    double size, {
    bool vertical = false,
    bool bold = false,
  });
}

class CanvasSurface implements ChartSurface {
  final Canvas canvas;
  CanvasSurface(this.canvas);
  @override
  void stroke(Iterable<Offset> points, Color color, double width) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke;
    final path = Path();
    var count = 0;
    for (final p in points) {
      if (count++ == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    if (count == 1) {
      canvas.drawCircle(points.first, 2, pen);
    } else {
      canvas.drawPath(path, pen);
    }
  }

  @override
  void text(
    String value,
    Offset center,
    Color color,
    double size, {
    bool vertical = false,
    bool bold = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (vertical) canvas.rotate(-math.pi / 2);
    painter.paint(canvas, -Alignment.center.alongSize(painter.size));
    canvas.restore();
    painter.dispose();
  }
}

void drawPlot(
  ChartSurface surface,
  Rect bounds,
  List<PlotLine> lines,
  Color ink,
) {
  if (bounds.width < 130 || bounds.height < 90 || lines.isEmpty) return;
  final area = Rect.fromLTRB(
    bounds.left + 78,
    bounds.top + 12,
    bounds.right - 36,
    bounds.bottom - 32,
  );
  var left = double.infinity,
      right = double.negativeInfinity,
      bottom = double.infinity,
      top = double.negativeInfinity;
  for (final line in lines) {
    for (final x in line.x) {
      left = math.min(left, x);
      right = math.max(right, x);
    }
    for (final y in line.y) {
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
  final grid = ink.withValues(alpha: .18);
  for (var i = 0; i <= 4; i++) {
    final f = i / 4;
    final x = area.left + area.width * f, y = area.bottom - area.height * f;
    surface.stroke([Offset(x, area.top), Offset(x, area.bottom)], grid, 1);
    surface.stroke([Offset(area.left, y), Offset(area.right, y)], grid, 1);
    surface.text(
      (left + (right - left) * f).toStringAsPrecision(3),
      Offset(x, area.bottom + 13),
      ink,
      11,
    );
    surface.text(
      (bottom + (top - bottom) * f).toStringAsPrecision(3),
      Offset(area.left - 36, y),
      ink,
      11,
    );
  }
  Iterable<Offset> project(PlotLine line) sync* {
    for (var i = 0; i < line.x.length; i++) {
      yield Offset(
        area.left + area.width * ((line.x[i] - left) / (right - left)),
        area.bottom - area.height * ((line.y[i] - bottom) / (top - bottom)),
      );
    }
  }

  for (final line in lines) {
    surface.stroke(project(line), line.color, 1.5);
  }
}
