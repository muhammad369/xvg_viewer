import 'dart:io';
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:flutter_state_controller/state_controller.dart';

import 'axis.dart';
import 'xvg/document.dart';
import 'xvg/reader.dart';

typedef LoadDocument = Future<XvgDocument> Function(String path);

Future<XvgDocument> readLocalDocument(String path) =>
    Isolate.run(() => const XyReader().parse(File(path).readAsStringSync()));

class Trace {
  final String path;
  final XvgDocument document;
  final int index;
  late final AxisKey axis = axisKey(document.xLabel, path);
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

  AxisKey? _selected;
  final _labels = <AxisKey, Map<ChartLabel, String>>{};

  AxisKey? get selected => _selected ?? traces.value.firstOrNull?.axis;

  Map<AxisKey, Map<String, List<Trace>>> get groups {
    final result = <AxisKey, Map<String, List<Trace>>>{};
    for (final trace in traces.value) {
      final files = result[trace.axis] ??= {};
      (files[trace.path] ??= []).add(trace);
    }
    return result;
  }

  List<Trace> get activeTraces {
    final axis = selected;
    return traces.value.where((trace) => trace.axis == axis).toList();
  }

  List<Trace> get visibleTraces =>
      activeTraces.where((trace) => trace.visible).toList();

  void selectGroup(AxisKey axis) {
    if (axis == selected || !traces.value.any((t) => t.axis == axis)) return;
    _selected = axis;
    traces.value = [...traces.value];
  }

  String label(ChartLabel key) {
    final custom = _labels[selected]?[key];
    if (custom != null) return custom;
    final lines = visibleTraces;
    if (key == ChartLabel.x) return lines.firstOrNull?.document.xLabel ?? 'X';
    return lines
        .map(
          (t) => key == ChartLabel.caption
              ? t.document.caption ?? t.fileName
              : t.document.yLabel ?? 'Y',
        )
        .toSet()
        .join(', ');
  }

  void editLabel(ChartLabel key, String text) {
    final axis = selected;
    if (axis == null || text.trim().isEmpty) return;
    (_labels[axis] ??= {})[key] = text.trim();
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

  void setFileVisible(String path, bool visible) =>
      _setVisible(traces.value.where((trace) => trace.path == path), visible);

  void setAllVisible(bool visible) => _setVisible(activeTraces, visible);

  void _setVisible(Iterable<Trace> series, bool visible) {
    for (final trace in series) {
      trace.visible = visible;
    }
    traces.value = [...traces.value];
  }

  void clear() {
    _selected = null;
    _labels.clear();
    traces.value = [];
    notice.value = '';
    _nextColor = 0;
  }

  void remove(String path) {
    final remaining = traces.value.where((t) => t.path != path).toList();
    if (remaining.isEmpty) return clear();
    final axes = remaining.map((t) => t.axis).toSet();
    _labels.removeWhere((axis, _) => !axes.contains(axis));
    if (!axes.contains(selected)) _selected = remaining.first.axis;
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
