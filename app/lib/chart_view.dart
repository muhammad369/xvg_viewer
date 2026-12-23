import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

import 'chart.dart';
import 'editors.dart';
import 'workspace.dart';

class ChartView extends StatelessWidget {
  const ChartView(this.workspace, {super.key});
  final Workspace workspace;
  @override
  Widget build(BuildContext context) {
    final ink = MacosTheme.of(context).typography.body.color!;
    final visible = workspace.visibleTraces;
    if (visible.isEmpty) {
      return const Center(child: Text('Select a series to display'));
    }
    Widget label(ChartLabel key, String hint, {bool bold = false}) =>
        EditableLabel(
          key: ValueKey((workspace.selected, key)),
          text: workspace.label(key),
          hint: hint,
          bold: bold,
          chartLabel: true,
          onSave: (text) => workspace.editLabel(key, text),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          label(ChartLabel.caption, 'Edit chart caption', bold: true),
          Expanded(
            child: Row(
              children: [
                RotatedBox(
                  quarterTurns: 3,
                  child: label(ChartLabel.y, 'Edit Y axis label'),
                ),
                Expanded(
                  child: CustomPaint(
                    painter: LineChart(visible, ink),
                    size: Size.infinite,
                  ),
                ),
              ],
            ),
          ),
          label(ChartLabel.x, 'Edit X axis label'),
        ],
      ),
    );
  }
}
