import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:macos_ui/macos_ui.dart';

import 'workspace.dart';
import 'editors.dart';

class FileSidebar extends StatelessWidget {
  const FileSidebar(this.workspace, this.scrollController, {super.key});
  final Workspace workspace;
  final ScrollController scrollController;
  @override
  Widget build(BuildContext context) {
    final files = <String, List<Trace>>{};
    for (final trace in workspace.traces.value) {
      (files[trace.path] ??= []).add(trace);
    }
    final type = MacosTheme.of(context).typography;
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      children: [
        Row(
          children: [
            Expanded(child: Text('Files', style: type.headline)),
            Text('${files.length}', style: type.caption1),
          ],
        ),
        const SizedBox(height: 12),
        if (files.isEmpty) const Text('No files open'),
        for (final entry in files.entries) ...[
          Row(
            children: [
              const MacosIcon(CupertinoIcons.doc_text, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: MacosTooltip(
                  message: entry.key,
                  child: Text(
                    entry.value.first.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.subheadline.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              MacosIconButton(
                semanticLabel: 'Close ${entry.value.first.fileName}',
                icon: const MacosIcon(CupertinoIcons.xmark, size: 12),
                onPressed: () => workspace.remove(entry.key),
              ),
            ],
          ),
          for (final trace in entry.value)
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
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}
