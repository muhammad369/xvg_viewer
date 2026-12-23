import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:macos_ui/macos_ui.dart';

import 'axis.dart';
import 'workspace.dart';
import 'editors.dart';

class FileSidebar extends StatelessWidget {
  const FileSidebar(this.workspace, this.scrollController, {super.key});
  final Workspace workspace;
  final ScrollController scrollController;
  @override
  Widget build(BuildContext context) {
    final groups = workspace.groups;
    final count = groups.values.fold<int>(0, (n, files) => n + files.length);
    final type = MacosTheme.of(context).typography;
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      children: [
        Row(
          children: [
            Expanded(child: Text('Files', style: type.headline)),
            Text('$count', style: type.caption1),
          ],
        ),
        const SizedBox(height: 12),
        if (groups.isEmpty) const Text('No files open'),
        for (final group in groups.entries) ...[
          Opacity(
            opacity: group.key == workspace.selected ? 1 : 0.55,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  MacosRadioButton<AxisKey>(
                    value: group.key,
                    groupValue: workspace.selected,
                    semanticLabel:
                        group.value.values.first.first.document.xLabel ??
                        'Unknown X axis',
                    onChanged: (_) => workspace.selectGroup(group.key),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => workspace.selectGroup(group.key),
                      child: Text(
                        group.value.values.first.first.document.xLabel ??
                            'Unknown X axis',
                        style: type.headline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final entry in group.value.entries)
            _FileBranch(
              key: ValueKey(entry.key),
              workspace: workspace,
              series: entry.value,
              active: group.key == workspace.selected,
            ),
        ],
      ],
    );
  }
}

class _FileBranch extends StatelessWidget {
  const _FileBranch({
    super.key,
    required this.workspace,
    required this.series,
    required this.active,
  });

  final Workspace workspace;
  final List<Trace> series;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final file = series.first;
    final checked = series.where((trace) => trace.visible).length;
    return Padding(
      padding: const EdgeInsets.only(left: 24, bottom: 14),
      child: Opacity(
        opacity: active ? 1 : 0.55,
        child: Column(
          children: [
            Row(
              children: [
                MacosCheckbox(
                  key: ValueKey('file:${file.path}'),
                  value: checked == 0
                      ? false
                      : checked == series.length
                      ? true
                      : null,
                  semanticLabel: 'All series in ${file.fileName}',
                  onChanged: (visible) =>
                      workspace.setFileVisible(file.path, visible),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: MacosTooltip(
                    message: file.path,
                    child: Text(
                      file.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MacosTheme.of(context).typography.subheadline
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                MacosIconButton(
                  semanticLabel: 'Close ${file.fileName}',
                  icon: const MacosIcon(CupertinoIcons.xmark, size: 12),
                  onPressed: () => workspace.remove(file.path),
                ),
              ],
            ),
            for (final trace in series)
              Padding(
                key: ObjectKey(trace),
                padding: const EdgeInsets.fromLTRB(22, 2, 0, 2),
                child: Row(
                  children: [
                    MacosCheckbox(
                      value: trace.visible,
                      onChanged: (_) => workspace.toggle(trace),
                    ),
                    const SizedBox(width: 4),
                    MacosTooltip(
                      message: 'Change series color',
                      child: MacosIconButton(
                        semanticLabel: 'Change color of ${trace.name}',
                        icon: Container(
                          width: 18,
                          height: 9,
                          decoration: BoxDecoration(
                            color: trace.color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        onPressed: () async {
                          final color = await pickSeriesColor(
                            context,
                            trace.color,
                          );
                          if (context.mounted && color != null) {
                            workspace.recolor(trace, color);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: EditableLabel(
                        text: trace.name,
                        hint: 'Rename series',
                        onSave: (text) => workspace.rename(trace, text),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
