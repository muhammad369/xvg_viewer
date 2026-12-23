import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'chart.dart';
import 'workspace.dart';

enum ChartFormat { png, svg }

class ChartExport {
  final List<PlotLine> lines;
  final Color ink, background;
  final String caption, xLabel, yLabel;
  final Size viewport;
  final bool showDistribution;
  ChartExport(
    Workspace workspace,
    this.viewport,
    this.ink,
    this.background, {
    this.showDistribution = true,
  }) : lines = workspace.visibleTraces.map(PlotLine.new).toList(),
       caption = workspace.label(ChartLabel.caption),
       xLabel = workspace.label(ChartLabel.x),
       yLabel = workspace.label(ChartLabel.y);

  Future<Uint8List> encode(ChartFormat format) async {
    if (lines.isEmpty || viewport.isEmpty) throw StateError('No visible chart');
    final counts = <String, int>{};
    for (final line in lines) {
      counts.update(line.name, (n) => n + 1, ifAbsent: () => 1);
    }
    final names = [
      for (final line in lines)
        counts[line.name] == 1 ? line.name : '${line.fileName} · ${line.name}',
    ];
    final widths = names.map((name) => _measure(name, 13) + 48).toList();
    final columnWidth = widths.reduce(math.max);
    final scale = math.max(
      1.0,
      math.max(
        [
              480.0,
              columnWidth + 32,
              _measure(caption, 17, bold: true) + 40,
              (_measure(xLabel, 14) + 140) / .81,
            ].reduce(math.max) /
            viewport.width,
        math.max(340.0, _measure(yLabel, 14) + 180) / viewport.height,
      ),
    );
    var size = viewport * scale;
    final columns = math.max(1, ((size.width - 32) / columnWidth).floor());
    final rows = (lines.length / columns).ceil();
    if (size.height < 260 + rows * 24) {
      size = size * ((260 + rows * 24) / size.height);
    }
    final width = size.width, height = size.height;
    final plot = Rect.fromLTRB(30, 44, width - 12, height - 60 - rows * 24);
    void draw(ChartSurface surface) {
      final areas = plotAreas(plot, showDistribution: showDistribution);
      drawPlot(surface, plot, lines, ink, showDistribution: showDistribution);
      surface.text(caption, Offset(width / 2, 23), ink, 17, bold: true);
      surface.text(
        xLabel,
        Offset(areas.main.center.dx, plot.bottom + 10),
        ink,
        14,
      );
      if (showDistribution) {
        surface.text(
          'Probability density',
          Offset(areas.distribution.center.dx, plot.bottom + 10),
          ink,
          math.min(13.0, areas.distribution.width / 9),
        );
      }
      surface.text(
        yLabel,
        Offset(19, plot.center.dy - 10),
        ink,
        14,
        vertical: true,
      );
      for (var i = 0; i < lines.length; i++) {
        final row = i ~/ columns;
        final count = math.min(columns, lines.length - row * columns);
        final x =
            (width - count * columnWidth) / 2 + (i % columns) * columnWidth + 6;
        final y = plot.bottom + 40 + row * 24;
        surface.stroke([Offset(x, y), Offset(x + 22, y)], lines[i].color, 3);
        surface.text(
          names[i],
          Offset(x + 30 + (widths[i] - 48) / 2, y),
          ink,
          13,
        );
      }
    }

    if (format == ChartFormat.svg) {
      final svg = _SvgSurface(size, background);
      draw(svg);
      return utf8.encode(svg.finish());
    }
    final w = (width * 2).ceil(), h = (height * 2).ceil();
    if (w * h > 64000000 || w > 16384 || h > 16384) {
      throw StateError('PNG too large. Resize the window or use SVG.');
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(background, BlendMode.src)
      ..scale(2);
    draw(CanvasSurface(canvas));
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(w, h);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('PNG encoding failed');
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}

double _measure(String value, double size, {bool bold = false}) {
  final painter = TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        fontSize: size,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

String _rgb(Color color) =>
    '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

class _SvgSurface implements ChartSurface {
  final buffer = StringBuffer();
  _SvgSurface(Size size, Color background) {
    buffer.write(
      '<svg xmlns="http://www.w3.org/2000/svg" width="${size.width}" height="${size.height}" viewBox="0 0 ${size.width} ${size.height}"><rect width="100%" height="100%" fill="${_rgb(background)}"/>',
    );
  }
  @override
  void stroke(Iterable<Offset> points, Color color, double width) {
    final style =
        'fill="none" stroke="${_rgb(color)}" stroke-opacity="${color.a}" stroke-width="$width"';
    final iter = points.iterator;
    if (!iter.moveNext()) return;
    final first = iter.current;
    if (!iter.moveNext()) {
      buffer.write('<circle cx="${first.dx}" cy="${first.dy}" r="2" $style/>');
      return;
    }
    buffer.write('<path $style d="M${first.dx} ${first.dy}');
    do {
      final p = iter.current;
      buffer.write(' L${p.dx.toStringAsFixed(3)} ${p.dy.toStringAsFixed(3)}');
    } while (iter.moveNext());
    buffer.write('"/>');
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
    final escaped = const HtmlEscape(HtmlEscapeMode.element).convert(value);
    buffer.write(
      '<text transform="translate(${center.dx} ${center.dy})${vertical ? ' rotate(-90)' : ''}" text-anchor="middle" dominant-baseline="central" font-family="sans-serif" font-size="$size" font-weight="${bold ? 700 : 400}" fill="${_rgb(color)}">$escaped</text>',
    );
  }

  String finish() => '$buffer</svg>';
}
