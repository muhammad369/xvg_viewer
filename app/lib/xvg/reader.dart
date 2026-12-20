import 'dart:convert';

import 'document.dart';

abstract interface class XvgReader {
  XvgDocument parse(String contents);
}

/// Parses Grace-style XY text without file system or Flutter dependencies.
final class XyReader implements XvgReader {
  const XyReader();
  static final _space = RegExp(r'\s+');
  static final _metadata = RegExp(
    r'^@\s*(title|[xy]axis\s+label|s(\d+)\s+legend)\s+"((?:\\.|[^"\\])*)"',
    caseSensitive: false,
  );
  static final _type = RegExp(r'^@\s*type\s+(\S+)', caseSensitive: false);

  @override
  XvgDocument parse(String contents) {
    final labels = <String, String>{};
    final columns = <List<double>>[];
    var lineNumber = 0;
    Never fail(String reason) =>
        throw FormatException('Line $lineNumber: $reason');
    for (final raw in const LineSplitter().convert(contents)) {
      lineNumber++;
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      if (line.startsWith('&')) fail('Split datasets into separate XY files.');
      if (line.startsWith('@')) {
        final type = _type.firstMatch(line)?[1];
        if (type != null && type.toLowerCase() != 'xy') {
          fail('Unsupported type $type. Expected XY.');
        }
        final match = _metadata.firstMatch(line);
        if (match != null) {
          final key = match[1]!.toLowerCase().split(_space).first;
          final value = match[3]!.replaceAll(r'\"', '"').trim();
          if (value.isNotEmpty) labels[key] = value;
        }
        continue;
      }
      final tokens = line.split(_space);
      if (tokens.length < 2) fail('Expected X and at least one Y value.');
      if (columns.isEmpty) {
        columns.addAll(List.generate(tokens.length, (_) => <double>[]));
      }
      if (tokens.length != columns.length) {
        fail('Expected ${columns.length} columns, found ${tokens.length}.');
      }
      for (var i = 0; i < tokens.length; i++) {
        final number = double.tryParse(tokens[i]);
        if (number == null || !number.isFinite) {
          fail('Expected a finite number in column ${i + 1}.');
        }
        columns[i].add(number);
      }
    }
    if (columns.isEmpty) throw const FormatException('No XY data rows found.');
    return XvgDocument(
      caption: labels['title'],
      xLabel: labels['xaxis'],
      yLabel: labels['yaxis'],
      x: columns.first,
      series: [
        for (var i = 1; i < columns.length; i++)
          XvgSeries(labels['s${i - 1}'], columns[i]),
      ],
    );
  }
}
