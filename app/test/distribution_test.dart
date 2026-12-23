import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:xvg_viewer/chart.dart';
import 'package:xvg_viewer/distribution.dart';
import 'package:xvg_viewer/workspace.dart';
import 'package:xvg_viewer/xvg/reader.dart';

class _Recorder implements ChartSurface {
  final traces = <(Color, List<Offset>)>[];
  @override
  void stroke(Iterable<Offset> points, Color color, double width) {
    if (width == 1.5) traces.add((color, points.toList()));
  }

  @override
  void text(
    String value,
    Offset center,
    Color color,
    double size, {
    bool vertical = false,
    bool bold = false,
  }) {}
}

void main() {
  test('normal fit uses population variance and is symmetric', () {
    final fit = Gaussian.fit([-1, 1]);
    expect(fit.mean, 0);
    expect(fit.sigma, 1);
    expect(fit.density(0), closeTo(.39894228, .000001));
    expect(fit.density(-1), closeTo(fit.density(1), .000001));
    expect(fit.density(1), lessThan(fit.peak));
    expect(Gaussian.fit([3]).sigma, 0);
  });
  test(
    'right plot aligns with main Y range and preserves colors and fitted peaks',
    () {
      final doc = const XyReader().parse('0 0 0\n1 0 1\n2 0 0\n3 1 1');
      final lines = [
        for (var i = 0; i < 2; i++)
          PlotLine(Trace('a.xvg', doc, i, Color(0xff000001 + i))),
      ];
      final recorder = _Recorder();
      const bounds = Rect.fromLTWH(0, 0, 800, 400);
      drawPlot(recorder, bounds, lines, const Color(0xff111111));
      final areas = plotAreas(bounds);
      expect(areas.distribution.width, lessThan(areas.main.width / 3));
      expect(areas.distribution.left, greaterThan(areas.main.right));
      expect(recorder.traces, hasLength(4));
      for (var i = 0; i < 2; i++) {
        final (color, main) = recorder.traces[i];
        final (sideColor, side) = recorder.traces[i + 2];
        expect(sideColor, color);
        expect(side.first.dy, main.first.dy);
        expect(side.last.dy, main.last.dy);
        final peak = side.reduce((a, b) => a.dx > b.dx ? a : b);
        expect(
          peak.dy,
          closeTo(
            areas.main.bottom - areas.main.height * (i == 0 ? 0.25 : 0.5),
            .001,
          ),
        );
        expect(side.length, greaterThan(30));
      }
      expect(areas.distribution.left - areas.main.right, 14);
      final onlyMain = _Recorder();
      drawPlot(
        onlyMain,
        bounds,
        lines,
        const Color(0xff111111),
        showDistribution: false,
      );
      expect(onlyMain.traces, hasLength(2));
      expect(onlyMain.traces.first.$2.last.dx, areas.distribution.right);
    },
  );
}
