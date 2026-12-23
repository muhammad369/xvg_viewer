import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

import 'chart.dart';
import 'hover_plot.dart';
import 'editors.dart';
import 'workspace.dart';

class ChartView extends StatelessWidget {
  const ChartView(this.workspace, {super.key, this.showDistribution = true});
  final Workspace workspace;
  final bool showDistribution;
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
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 160) {
                        return const Center(child: Text("Widen the chart"));
                      }
                      final areas = plotAreas(
                        Offset.zero & constraints.biggest,
                        showDistribution: showDistribution,
                      );
                      return Column(
                        children: [
                          Expanded(
                            child: HoverPlot(
                              xLabel: workspace.label(ChartLabel.x),
                              painter: LineChart(
                                visible,
                                ink,
                                showDistribution: showDistribution,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              SizedBox(width: areas.main.left),
                              Expanded(
                                child: Center(
                                  child: label(
                                    ChartLabel.x,
                                    'Edit X axis label',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width:
                                    areas.distribution.left - areas.main.right,
                              ),
                              if (showDistribution)
                                SizedBox(
                                  width: areas.distribution.width,
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text('Probability density'),
                                  ),
                                ),
                              const SizedBox(width: 20),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
