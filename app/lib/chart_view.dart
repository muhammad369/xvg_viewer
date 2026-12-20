import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

import 'chart.dart';
import 'workspace.dart';

class ChartView extends StatelessWidget {
  const ChartView(this.all, {super.key});
  final List<Trace> all;
  @override
  Widget build(BuildContext context) {
    final ink = MacosTheme.of(context).typography.body.color!;
    final visible = all.where((t) => t.visible).toList();
    if (visible.isEmpty) {
      return const Center(child: Text('Select a series to display'));
    }
    final doc = all.first.document;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          Text(
            doc.caption ?? all.first.fileName,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Row(
              children: [
                RotatedBox(quarterTurns: 3, child: Text(doc.yLabel ?? 'Y')),
                Expanded(
                  child: CustomPaint(
                    painter: LineChart(visible, ink),
                    size: Size.infinite,
                  ),
                ),
              ],
            ),
          ),
          Text(doc.xLabel ?? 'X'),
        ],
      ),
    );
  }
}
