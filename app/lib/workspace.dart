import 'dart:io';
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:flutter_state_controller/state_controller.dart';

import 'xvg/document.dart';
import 'xvg/reader.dart';

typedef LoadDocument = Future<XvgDocument> Function(String path);

Future<XvgDocument> readLocalDocument(String path) =>
    Isolate.run(() => const XyReader().parse(File(path).readAsStringSync()));

class Trace {
  final String path;
  final XvgDocument document;
  final int index;
  Color color;
  String? _alias;
  bool visible = true;
  Trace(this.path, this.document, this.index, this.color);
  XvgSeries get series => document.series[index];
  String get fileName => File(path).uri.pathSegments.last;
  String get name => _alias ?? series.legend ?? 'Y${index + 1}';
}

enum ChartLabel { caption, x, y }

class Workspace extends StateController {
  final LoadDocument load;
  Workspace(this.load);
  final traces = Rx<List<Trace>>([]);
  final notice = Rx('');
  Future<void> _pending = Future.value();
  bool _closed = false;
  int _nextColor = 0;
  Future<void> open(Iterable<String> paths) {
    final batch = paths.toList();
    return _pending = _pending.then((_) => _import(batch));
  }

  Future<void> _import(List<String> paths) async {
    final issues = <String>[];
    for (final path in paths) {
      if (_closed) return;
      if (!path.toLowerCase().endsWith('.xvg')) {
        issues.add('$path is not an XVG file.');
        continue;
      }
      if (traces.value.any((t) => t.path == path)) {
        issues.add('$path is already open.');
        continue;
      }
      try {
        final doc = await load(path);
        if (_closed) return;
        traces.value = [
          ...traces.value,
          for (var i = 0; i < doc.series.length; i++)
            Trace(
              path,
              doc,
              i,
              HSLColor.fromAHSL(
                1,
                (214 + 137.508 * _nextColor++) % 360,
                .75,
                .49,
              ).toColor(),
            ),
        ];
      } on Exception catch (error) {
        issues.add('$path — $error');
      }
    }
    if (!_closed) notice.value = issues.join('\n');
  }

  final _labels = <ChartLabel, String>{};

  String label(ChartLabel key) {
    final first = traces.value.first;
    return _labels[key] ??
        switch (key) {
          ChartLabel.caption => first.document.caption ?? first.fileName,
          ChartLabel.x => first.document.xLabel ?? 'X',
          ChartLabel.y => first.document.yLabel ?? 'Y',
        };
  }

  void editLabel(ChartLabel key, String text) {
    if (text.trim().isEmpty) return;
    _labels[key] = text.trim();
    traces.value = [...traces.value];
  }

  void rename(Trace trace, String text) {
    if (text.trim().isEmpty) return;
    trace._alias = text.trim();
    traces.value = [...traces.value];
  }

  void recolor(Trace trace, Color color) {
    trace.color = color;
    traces.value = [...traces.value];
  }

  void toggle(Trace trace) {
    trace.visible = !trace.visible;
    traces.value = [...traces.value];
  }

  void setAllVisible(bool visible) {
    for (final trace in traces.value) {
      trace.visible = visible;
    }
    traces.value = [...traces.value];
  }

  void clear() {
    _labels.clear();
    traces.value = [];
    notice.value = '';
    _nextColor = 0;
  }

  void remove(String path) {
    final remaining = traces.value.where((t) => t.path != path).toList();
    if (remaining.isEmpty) return clear();
    traces.value = remaining;
  }

  @override
  void onInit(BuildContext context) {}
  @override
  void onReady(BuildContext context) {}
  @override
  void onClose() {
    _closed = true;
    traces.close();
    notice.close();
  }
}
