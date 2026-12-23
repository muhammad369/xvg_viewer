import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_state_controller/state_controller.dart';
import 'package:macos_ui/macos_ui.dart';

import 'appearance.dart';
import 'chart_view.dart';
import 'chart_export.dart';
import 'file_activation.dart';
import 'file_sidebar.dart';
import 'workspace.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isMacOS) await const MacosWindowUtilsConfig().apply();
  final appearance = await Appearance.load();
  final workspace = Workspace(readLocalDocument);
  await FileActivation(workspace.open).start(args);
  runApp(
    StateProvider(
      controller: () => workspace,
      view: StateProvider(
        controller: () => appearance,
        view: const ViewerApp(),
      ),
    ),
  );
}

class ViewerApp extends StatelessWidget {
  const ViewerApp({super.key});
  @override
  Widget build(BuildContext context) {
    final appearance = context.get<Appearance>();
    return Obx(
      appearance.mode,
      () => MacosApp(
        debugShowCheckedModeBanner: false,
        themeMode: appearance.mode.value,
        home: const Viewer(),
      ),
    );
  }
}

class Viewer extends StatefulWidget {
  const Viewer({super.key});
  @override
  State<Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<Viewer> {
  final chartKey = GlobalKey();
  bool showDistribution = true;

  Future<void> exportChart(Workspace workspace, ChartFormat format) async {
    final chart = chartKey.currentContext;
    if (chart == null || workspace.visibleTraces.isEmpty) return;
    final theme = MacosTheme.of(chart);
    final snapshot = ChartExport(
      workspace,
      chart.size!,
      theme.typography.body.color!,
      theme.canvasColor,
      showDistribution: showDistribution,
    );
    final ext = format.name;
    try {
      final target = await getSaveLocation(
        suggestedName: 'chart.$ext',
        confirmButtonText: 'Export',
        acceptedTypeGroups: [
          XTypeGroup(label: ext.toUpperCase(), extensions: [ext]),
        ],
      );
      if (target == null) return;
      final exact = target.path.toLowerCase().endsWith('.$ext');
      final file = File(exact ? target.path : '${target.path}.$ext');
      final bytes = await snapshot.encode(format);
      // Only the path chosen in the native dialog has been checked for overwrite.
      if (!exact) await file.create(exclusive: true);
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) workspace.notice.value = '';
    } catch (error) {
      if (mounted) {
        workspace.notice.value =
            'Could not export ${ext.toUpperCase()}: $error';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final workspace = context.get<Workspace>();
    final appearance = context.get<Appearance>();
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
          builder: (context) => Obx(
            appearance.mode,
            () => Obx(workspace.traces, () {
              final all = workspace.activeTraces;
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
                    ToolBarIconButton(
                      label: showDistribution
                          ? 'Hide Distribution'
                          : 'Show Distribution',
                      tooltipMessage: showDistribution
                          ? 'Hide Gaussian distribution'
                          : 'Show Gaussian distribution',
                      icon: MacosIcon(
                        showDistribution
                            ? CupertinoIcons.sidebar_right
                            : CupertinoIcons.waveform_path,
                      ),
                      showLabel: false,
                      onPressed: () =>
                          setState(() => showDistribution = !showDistribution),
                    ),
                    if (all.any((t) => t.visible))
                      ToolBarPullDownButton(
                        label: 'Export',
                        tooltipMessage: 'Export Chart',
                        icon: CupertinoIcons.square_arrow_up,
                        items: [
                          for (final format in ChartFormat.values)
                            MacosPulldownMenuItem(
                              label: 'Export ${format.name.toUpperCase()}…',
                              title: Text(
                                'Export ${format.name.toUpperCase()}…',
                              ),
                              onTap: () => exportChart(workspace, format),
                            ),
                        ],
                      )
                    else
                      const ToolBarIconButton(
                        label: 'Export',
                        tooltipMessage: 'Export Chart',
                        icon: MacosIcon(CupertinoIcons.square_arrow_up),
                        showLabel: false,
                      ),
                    appearanceMenu(appearance, () {
                      if (mounted) {
                        workspace.notice.value =
                            'Could not save the theme for next launch.';
                      }
                    }),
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
                              : ChartView(
                                  workspace,
                                  key: chartKey,
                                  showDistribution: showDistribution,
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}
