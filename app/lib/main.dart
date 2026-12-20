import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_state_controller/state_controller.dart';
import 'package:macos_ui/macos_ui.dart';

import 'chart_view.dart';
import 'file_sidebar.dart';
import 'workspace.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isMacOS) await const MacosWindowUtilsConfig().apply();
  runApp(
    StateProvider(
      controller: () =>
          Workspace(readLocalDocument)
            ..open(args.where((p) => p.toLowerCase().endsWith('.xvg'))),
      view: const MacosApp(debugShowCheckedModeBanner: false, home: Viewer()),
    ),
  );
}

class Viewer extends StatelessWidget {
  const Viewer({super.key});
  @override
  Widget build(BuildContext context) {
    final workspace = context.get<Workspace>();
    Future<void> pick() async {
      final files = await openFiles(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'XVG', extensions: ['xvg']),
        ],
      );
      if (context.mounted && files.isNotEmpty) {
        await workspace.open(files.map((f) => f.path));
      }
    }

    return DropTarget(
      onDragDone: (details) => workspace.open(details.files.map((f) => f.path)),
      child: MacosWindow(
        sidebar: Sidebar(
          minWidth: 190,
          startWidth: 240,
          maxWidth: 380,
          builder: (context, scroll) =>
              Obx(workspace.traces, () => FileSidebar(workspace, scroll)),
        ),
        child: Builder(
          builder: (context) => Obx(workspace.traces, () {
            final all = workspace.traces.value;
            final show = all.any((t) => !t.visible);
            final action = show ? 'Show All Series' : 'Hide All Series';
            return MacosScaffold(
              toolBar: ToolBar(
                leading: MacosTooltip(
                  message: 'Toggle Sidebar',
                  child: MacosIconButton(
                    icon: const MacosIcon(
                      CupertinoIcons.sidebar_left,
                      size: 20,
                    ),
                    onPressed: () =>
                        MacosWindowScope.of(context).toggleSidebar(),
                  ),
                ),
                title: const Text('XVG Viewer'),
                titleWidth: 100,
                actions: [
                  ToolBarIconButton(
                    label: 'Open Files…',
                    tooltipMessage: 'Open Files…',
                    icon: const MacosIcon(CupertinoIcons.folder_open),
                    showLabel: false,
                    onPressed: pick,
                  ),
                  ToolBarIconButton(
                    label: action,
                    tooltipMessage: action,
                    icon: MacosIcon(
                      show ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                    ),
                    showLabel: false,
                    onPressed: all.isEmpty
                        ? null
                        : () => workspace.setAllVisible(show),
                  ),
                  const ToolBarSpacer(),
                  ToolBarIconButton(
                    label: 'Clear All',
                    tooltipMessage: 'Close all files',
                    icon: const MacosIcon(CupertinoIcons.trash),
                    showLabel: false,
                    onPressed: all.isEmpty ? null : workspace.clear,
                  ),
                ],
              ),
              children: [
                ContentArea(
                  minWidth: 0,
                  builder: (context, _) => Column(
                    children: [
                      Obx(
                        workspace.notice,
                        () => workspace.notice.value.isEmpty
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  workspace.notice.value,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                      ),
                      Expanded(
                        child: all.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const MacosIcon(
                                      CupertinoIcons.graph_square,
                                      size: 44,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Drop .xvg files here',
                                      style: MacosTheme.of(context)
                                          .typography
                                          .headline,
                                    ),
                                    const SizedBox(height: 14),
                                    PushButton(
                                      controlSize: ControlSize.large,
                                      onPressed: pick,
                                      child: const Text('Open Files…'),
                                    ),
                                  ],
                                ),
                              )
                            : ChartView(workspace),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
