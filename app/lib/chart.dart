import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'distribution.dart';
import 'workspace.dart';

/// Freeze presentation settings while reusing the immutable numeric columns.
class PlotLine {
  late final int order = _order();
  int _order() {
    final ascending = x.first <= x.last;
    for (var i = 1; i < x.length; i++) {
      if (ascending ? x[i] < x[i - 1] : x[i] > x[i - 1]) return 0;
    }
    return ascending ? 1 : -1;
  }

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
  late final PlotRange range = plotRange(lines);
  final List<PlotLine> lines;
  final Color ink;
  final bool showDistribution;
  LineChart(List<Trace> traces, this.ink, {this.showDistribution = true})
    : lines = traces.map(PlotLine.new).toList();
  @override
  void paint(Canvas canvas, Size size) => drawPlot(
    CanvasSurface(canvas),
    Offset.zero & size,
    lines,
    ink,
    range: range,
    showDistribution: showDistribution,
  );
  @override
  bool shouldRepaint(LineChart old) =>
      old.lines != lines ||
      old.ink != ink ||
      old.showDistribution != showDistribution;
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

/// Both on-screen and exported charts use the same margins and shared Y bounds.
({Rect main, Rect distribution}) plotAreas(
  Rect bounds, {
  bool showDistribution = true,
}) {
  final compact = bounds.width < 380;
  final frame = Rect.fromLTRB(
    bounds.left + (compact ? 48 : 78),
    bounds.top + 12,
    bounds.right - 20,
    bounds.bottom - 32,
  );
  if (!showDistribution) {
    return (
      main: frame,
      distribution: Rect.fromLTWH(frame.right, frame.top, 0, frame.height),
    );
  }
  final gap = compact ? 8.0 : 14.0;
  final width = (frame.width * .19).clamp(compact ? 32.0 : 70.0, 220.0);
  final distribution = Rect.fromLTRB(
    frame.right - width,
    frame.top,
    frame.right,
    frame.bottom,
  );
  return (
    main: Rect.fromLTRB(
      frame.left,
      frame.top,
      distribution.left - gap,
      frame.bottom,
    ),
    distribution: distribution,
  );
}

Iterable<Offset> _curve(
  Rect area,
  Gaussian fit,
  double low,
  double high,
  double maximum,
) sync* {
  Offset point(double value) => Offset(
    area.left + area.width * (fit.density(value) / maximum),
    area.bottom - area.height * ((value - low) / (high - low)),
  );
  if (fit.sigma == 0) {
    final y = point(fit.mean).dy;
    yield Offset(area.left, y);
    yield Offset(area.right, y);
    return;
  }
  // Sample around the mean so even narrow fits retain their peak.
  yield point(low);
  for (var i = -120; i <= 120; i++) {
    final value = fit.mean + fit.sigma * (i / 24);
    if (value > low && value < high) yield point(value);
  }
  yield point(high);
}

typedef PlotRange = ({double left, double right, double bottom, double top});
PlotRange plotRange(List<PlotLine> lines) {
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
  return (left: left, right: right, bottom: bottom, top: top);
}

void drawPlot(
  ChartSurface surface,
  Rect bounds,
  List<PlotLine> lines,
  Color ink, {
  PlotRange? range,
  bool showDistribution = true,
}) {
  if (bounds.width < 130 || bounds.height < 90 || lines.isEmpty) return;
  final areas = plotAreas(bounds, showDistribution: showDistribution);
  final area = areas.main;
  final side = areas.distribution;
  final (:left, :right, :bottom, :top) = range ?? plotRange(lines);
  final grid = ink.withValues(alpha: .18);
  for (var i = 0; i <= 4; i++) {
    final f = i / 4;
    final x = area.left + area.width * f, y = area.bottom - area.height * f;
    if (showDistribution) {
      surface.stroke([Offset(side.left, y), Offset(side.right, y)], grid, 1);
    }
    if (area.width >= 210 ||
        (area.width >= 100 && i.isEven) ||
        i == 0 ||
        i == 4) {
      surface.stroke([Offset(x, area.top), Offset(x, area.bottom)], grid, 1);

      surface.text(
        (left + (right - left) * f).toStringAsPrecision(3),
        Offset(x, area.bottom + 13),
        ink,
        11,
      );
    }
    surface.stroke([Offset(area.left, y), Offset(area.right, y)], grid, 1);
    surface.text(
      (bottom + (top - bottom) * f).toStringAsPrecision(3),
      Offset(area.left - (bounds.width < 380 ? 25 : 36), y),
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
  if (!showDistribution) return;
  final fits = [for (final line in lines) Gaussian.fit(line.y)];
  final peak = fits.map((fit) => fit.peak).reduce(math.max);
  final maximum = peak == 0 ? 1.0 : peak;
  for (final x in [side.left, side.center.dx, side.right]) {
    surface.stroke([Offset(x, side.top), Offset(x, side.bottom)], grid, 1);
  }
  for (var i = 0; i < lines.length; i++) {
    surface.stroke(
      _curve(side, fits[i], bottom, top, maximum),
      lines[i].color,
      1.5,
    );
  }
  if (peak > 0) {
    if (side.width >= 70) {
      surface.text('0', Offset(side.left + 9, side.bottom + 13), ink, 11);
    }
    surface.text(
      peak.toStringAsPrecision(3),
      Offset(side.right - 10, side.bottom + 13),
      ink,
      11,
    );
  }
}
