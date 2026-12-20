/// One XY table. Every series shares the same ordered X coordinates.
final class XvgDocument {
  final String? caption, xLabel, yLabel;
  final List<double> x;
  final List<XvgSeries> series;

  XvgDocument({
    this.caption,
    this.xLabel,
    this.yLabel,
    required List<double> x,
    required List<XvgSeries> series,
  }) : x = List.unmodifiable(x),
       series = List.unmodifiable(series) {
    if (x.isEmpty ||
        series.isEmpty ||
        series.any((s) => s.y.length != x.length)) {
      throw ArgumentError('Expected a nonempty rectangular XY table');
    }
  }
}

final class XvgSeries {
  final String? legend;
  final List<double> y;
  XvgSeries(this.legend, List<double> values) : y = List.unmodifiable(values);
}
