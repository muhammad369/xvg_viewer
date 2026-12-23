import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'chart.dart';

/// Match the straight segments drawn by drawPlot, without extrapolating.
double? valueAt(PlotLine line, double x) {
  final xs = line.x, ys = line.y;
  double segment(int i) {
    final t = (x - xs[i]) / (xs[i + 1] - xs[i]);
    return ys[i] * (1 - t) + ys[i + 1] * t;
  }

  if (line.order == 0) {
    // A folded line can cross the cursor several times. Use the first crossing.
    for (var i = 0; i < xs.length; i++) {
      if (xs[i] == x) return ys[i];
      if (i > 0 && (xs[i - 1] < x) != (xs[i] < x)) return segment(i - 1);
    }
    return null;
  }
  var lo = 0, hi = xs.length;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (line.order > 0 ? xs[mid] < x : xs[mid] > x) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  if (lo < xs.length && xs[lo] == x) return ys[lo];
  if (lo == 0 || lo == xs.length) return null;
  return segment(lo - 1);
}

String _number(double n) =>
    double.parse(n.toStringAsPrecision(7))
        .toString()
        .replaceFirst(RegExp(r'\.0$'), '');

class HoverPlot extends StatefulWidget {
  const HoverPlot({super.key, required this.xLabel, required this.painter});
  final String xLabel;
  final LineChart painter;
  @override
  State<HoverPlot> createState() => _HoverPlotState();
}

class _HoverPlotState extends State<HoverPlot> {
  Offset? pointer;
  void move(Offset? p) {
    if (pointer != p) setState(() => pointer = p);
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (e) => move(e.localPosition),
    onHover: (e) => move(e.localPosition),
    onExit: (_) => move(null),
    child: LayoutBuilder(
      builder: (context, c) {
        final chart = widget.painter;
        final size = c.biggest;
        final area = plotAreas(
          Offset.zero & size,
          showDistribution: chart.showDistribution,
        ).main;
        final p = pointer;
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: chart)),
            if (p != null &&
                size.width >= 130 &&
                size.height >= 90 &&
                area.inflate(0.001).contains(p))
              IgnorePointer(child: _overlay(chart, area, p, size)),
          ],
        );
      },
    ),
  );
  Widget _overlay(LineChart chart, Rect area, Offset p, Size size) {
    final (:left, :right, :bottom, :top) = chart.range;
    final fraction = (p.dx - area.left) / area.width;
    final x = fraction <= 0
        ? left
        : fraction >= 1
        ? right
        : left + (right - left) * fraction;
    final hits = <({PlotLine line, double y, double pixel})>[];
    for (final line in chart.lines) {
      final y = valueAt(line, x);
      if (y != null) {
        hits.add((
          line: line,
          y: y,
          pixel: area.bottom - area.height * (y - bottom) / (top - bottom),
        ));
      }
    }
    if (hits.isEmpty) return const SizedBox.shrink();
    final dark = chart.ink.computeLuminance() > .5;
    final width = math.min(210.0, size.width - 8);
    final limit = math.min(8, ((size.height - 20) / 18).floor() - 1);
    final truncate = hits.length > limit;
    if (truncate) {
      hits.sort(
        (a, b) => (a.pixel - p.dy).abs().compareTo((b.pixel - p.dy).abs()),
      );
    }
    final rows = truncate ? limit - 1 : hits.length;
    final height = 12.0 + 18 * (1 + rows + (truncate ? 1 : 0));
    final label = widget.xLabel.trim();
    final heading = label.isEmpty || label == 'X' ? 'X' : 'X($label)';
    final dx = p.dx + width + 12 <= size.width ? p.dx + 10 : p.dx - width - 10;
    return Stack(
      children: [
        Positioned(
          left: p.dx,
          top: area.top,
          width: 1,
          height: area.height,
          child: ColoredBox(color: chart.ink.withValues(alpha: .4)),
        ),
        for (final h in hits)
          Positioned(
            left: p.dx - 3,
            top: h.pixel - 3,
            width: 6,
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: h.line.color,
                shape: BoxShape.circle,
              ),
            ),
          ),
        Positioned(
          left: dx.clamp(4.0, size.width - width - 4),
          top: (p.dy - height - 8).clamp(4.0, size.height - height - 4),
          width: width,
          height: height,
          child: DecoratedBox(
            key: const ValueKey('chart-tooltip'),
            decoration: BoxDecoration(
              color: dark ? const Color(0xf5232326) : const Color(0xf5ffffff),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: chart.ink.withValues(alpha: .2)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: DefaultTextStyle(
                style: TextStyle(color: chart.ink, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 18,
                      child: Text(
                        '$heading = ${_number(x)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    for (final h in hits.take(rows))
                      SizedBox(
                        height: 18,
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: h.line.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(child: Text(h.line.name)),
                            Flexible(child: Text('Y = ${_number(h.y)}')),
                          ],
                        ),
                      ),
                    if (truncate)
                      SizedBox(
                        height: 18,
                        child: Text('+${hits.length - rows} more'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
