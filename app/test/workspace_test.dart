import 'dart:ui' show PointerDeviceKind;

import 'package:xvg_viewer/hover_plot.dart';
import 'package:xvg_viewer/chart.dart' show plotAreas;
import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_state_controller/state_controller.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xvg_viewer/appearance.dart';
import 'package:xvg_viewer/axis.dart';
import 'package:xvg_viewer/chart_export.dart';
import 'package:xvg_viewer/main.dart';
import 'package:xvg_viewer/workspace.dart';
import 'package:xvg_viewer/xvg/reader.dart';

Future<Widget> app(Workspace workspace) async {
  final appearance = await Appearance.load();
  return StateProvider(
    controller: () => workspace,
    view: StateProvider(controller: () => appearance, view: const ViewerApp()),
  );
}

void main() {
  testWidgets('hover interpolates visible curves only in the main plot', (
    tester,
  ) async {
    final workspace = Workspace(
      (_) async =>
          const XyReader().parse('@ xaxis label "Time(ns)"\n0 2 4\n10 6 8'),
    );
    await workspace.open(['a.xvg']);
    await tester.pumpWidget(await app(workspace));
    await tester.pumpAndSettle();
    final bounds = tester.getRect(find.byType(HoverPlot));
    final areas = plotAreas(bounds);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(areas.main.center);
    await tester.pump();
    expect(find.text('X(Time(ns)) = 5'), findsOneWidget);
    final tooltip = tester.getRect(find.byKey(const ValueKey('chart-tooltip')));
    expect(tooltip.bottomLeft, areas.main.center + const Offset(10, -8));
    expect(find.text('Y = 4'), findsOneWidget);
    expect(find.text('Y = 6'), findsOneWidget);
    await mouse.moveTo(areas.distribution.center);
    await tester.pump();
    expect(find.text('X(Time(ns)) = 5'), findsNothing);
    await mouse.moveTo(areas.main.topLeft + const Offset(1, 1));
    await tester.pump();
    expect(find.textContaining('X(Time(ns)) = '), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(find.textContaining('X(Time(ns)) = '), findsNothing);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('mixed batches preserve valid traces and skip duplicates', () async {
    final workspace = Workspace(
      (path) async =>
          const XyReader().parse(path == 'bad.xvg' ? 'bad' : '0 1 2'),
    );
    addTearDown(workspace.onClose);
    await workspace.open(['a.xvg', 'bad.xvg', 'a.xvg', 'b.xvg']);
    expect(workspace.traces.value, hasLength(4));
    expect(workspace.traces.value.map((t) => t.color).toSet(), hasLength(4));
    expect(workspace.notice.value, contains('bad.xvg'));
    expect(workspace.notice.value, contains('already open'));
  });
  testWidgets('toggle the last visible line and restore it', (tester) async {
    final workspace = Workspace(
      (_) async => const XyReader().parse('@ title "Trace"\n0 1\n1 2'),
    );
    await workspace.open(['a.xvg']);
    await tester.pumpWidget(await app(workspace));
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(find.text('Trace'), findsOneWidget);
    await tester.tap(find.byType(MacosCheckbox).last);
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(find.text('Select a series to display'), findsOneWidget);
    await tester.tap(find.byType(MacosCheckbox).last);
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(find.text('Trace'), findsOneWidget);
  });

  testWidgets('sidebar groups files and toolbar controls the chart', (
    tester,
  ) async {
    final workspace = Workspace(
      (_) async => const XyReader().parse(
        '@ title "Compare"\n@ xaxis label "Time (ns)"\n0 1 2',
      ),
    );
    await workspace.open(['first.xvg', 'second.xvg']);
    await tester.pumpWidget(await app(workspace));
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(find.text('first.xvg'), findsOneWidget);
    expect(find.byType(MacosCheckbox), findsNWidgets(6));
    expect(
      tester.getCenter(find.text('first.xvg')).dx,
      lessThan(tester.getCenter(find.text('Compare')).dx),
    );
    Future<void> tapIcon(IconData icon) async {
      await tester.tap(
        find.byWidgetPredicate((w) => w is MacosIcon && w.icon == icon).first,
      );
      await tester.pumpAndSettle();
      await tester.pump(Duration.zero);
    }

    await tapIcon(CupertinoIcons.sidebar_right);
    expect(find.text('Probability density'), findsNothing);
    await tapIcon(CupertinoIcons.waveform_path);
    expect(find.text('Probability density'), findsOneWidget);
    final exportButton = find.byWidgetPredicate(
      (w) =>
          w is MacosPulldownButton && w.icon == CupertinoIcons.square_arrow_up,
    );
    await tester.tap(exportButton);
    await tester.pumpAndSettle();
    expect(find.text('Export PNG…'), findsOneWidget);
    expect(find.text('Export SVG…'), findsOneWidget);
    await tester.tapAt(const Offset(40, 380));
    await tester.pumpAndSettle();
    await tapIcon(CupertinoIcons.eye_slash);
    expect(exportButton, findsNothing);
    expect(find.text('Select a series to display'), findsOneWidget);
    await tapIcon(CupertinoIcons.eye);
    await tapIcon(CupertinoIcons.xmark);
    expect(find.byType(MacosCheckbox), findsNWidgets(3));
    await tapIcon(CupertinoIcons.trash);
    expect(find.text('Drop .xvg files here'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(480, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(tester.takeException(), isNull);
  });

  testWidgets('edit labels, cancel a rename and customize one line', (
    tester,
  ) async {
    final workspace = Workspace(
      (_) async => const XyReader().parse('@ title "Compare"\n0 1 2'),
    );
    await workspace.open(['first.xvg']);
    final first = workspace.traces.value.first;
    final second = workspace.traces.value.last.color;
    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.pump(Duration.zero);
    }

    await tester.pumpWidget(await app(workspace));
    await settle();
    for (final item in {
      'Compare': 'Energy',
      'X': 'Time',
      'Y': 'Value',
      'Y1': 'Total',
    }.entries) {
      await tester.tap(find.text(item.key));
      await settle();
      await tester.enterText(find.byType(EditableText), item.value);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle();
      expect(find.text(item.value), findsOneWidget);
    }
    await tester.tap(find.text('Total'));
    await settle();
    await tester.enterText(find.byType(EditableText), 'Discard');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle();
    expect(first.name, 'Total');
    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w is MacosIconButton && w.semanticLabel == 'Change color of Total',
      ),
    );
    await settle();
    await tester.enterText(find.byType(EditableText), '3478AB');
    await settle();
    await tester.tap(find.text('Apply'));
    await settle();
    workspace.toggle(first);
    await settle();
    workspace.toggle(first);
    await settle();
    expect(first.color, const Color(0xff3478ab));
    expect(workspace.traces.value.last.color, second);
    expect(find.text('Total'), findsOneWidget);
    expect(first.document.caption, 'Compare');
    workspace.clear();
    await workspace.open(['new.xvg']);
    await settle();
    expect(find.text('Compare'), findsOneWidget);
  });

  testWidgets('theme menu persists overrides and follows system changes', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.light;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.pump(Duration.zero);
    }

    Future<void> launch() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await settle();
      await tester.pumpWidget(await app(Workspace(readLocalDocument)));
      await settle();
    }

    Brightness brightness() =>
        MacosTheme.of(tester.element(find.text('Drop .xvg files here')))
            .brightness;
    Future<void> choose(IconData icon, String label) async {
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is MacosPulldownButton && w.icon == icon,
        ),
      );
      await settle();
      await tester.tap(find.text(label));
      await settle();
    }

    await launch();
    expect(brightness(), Brightness.light);
    await choose(CupertinoIcons.circle_lefthalf_fill, 'Dark');
    expect(brightness(), Brightness.dark);
    await launch();
    expect(brightness(), Brightness.dark);
    platform.platformBrightnessTestValue = Brightness.dark;
    await choose(CupertinoIcons.moon, 'Light');
    expect(brightness(), Brightness.light);
    await launch();
    expect(brightness(), Brightness.light);
    await choose(CupertinoIcons.sun_max, 'System');
    expect(brightness(), Brightness.dark);
    await launch();
    expect(brightness(), Brightness.dark);
    platform.platformBrightnessTestValue = Brightness.light;
    await settle();
    expect(brightness(), Brightness.light);
  });

  test('axis compatibility requires matching type and unit', () {
    expect(axisKey(' Time (ns)', 'a'), axisKey('time [ns]', 'b'));
    expect(axisKey('Time (ns)', 'a'), isNot(axisKey('Time (ps)', 'b')));
    expect(axisKey('Time (ms)', 'a'), isNot(axisKey('Time (Ms)', 'b')));
    expect(axisKey('Time (ns)', 'a'), isNot(axisKey('Lag (ns)', 'b')));
    expect(axisKey(null, 'a'), isNot(axisKey(null, 'b')));
  });

  testWidgets(
    'one selected axis group controls labels, checked series and export',
    (tester) async {
      final workspace = Workspace((path) async {
        final axis = path == 'C.xvg' ? 'Time (ps)' : 'Time (ns)';
        final name = path[0];
        return const XyReader().parse(
          '@ title "$name"\n@ xaxis label "$axis"\n@ yaxis label "Y$name"\n0 1 2',
        );
      });
      await workspace.open(['A.xvg', 'C.xvg', 'B.xvg']);
      Future<void> settle() async {
        await tester.pumpAndSettle();
        await tester.pump(Duration.zero);
      }

      await tester.pumpWidget(await app(workspace));
      await settle();
      final radios = find.byType(MacosRadioButton<AxisKey>);
      expect(radios, findsNWidgets(2));
      expect(find.byType(MacosCheckbox), findsNWidgets(9));
      expect(find.text('A, B'), findsOneWidget);
      expect(find.text('YA, YB'), findsOneWidget);
      double opacity(String file) => tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byKey(ValueKey(file)),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      final fileBox = find.byKey(const ValueKey('file:A.xvg'));
      final firstSeries = find.byKey(ObjectKey(workspace.traces.value.first));
      final fileLeft = tester.getTopLeft(fileBox).dx;
      expect(fileLeft, greaterThan(tester.getTopLeft(radios.first).dx));
      expect(
        tester
            .getTopLeft(
              find.descendant(
                of: firstSeries,
                matching: find.byType(MacosCheckbox),
              ),
            )
            .dx,
        greaterThan(fileLeft),
      );
      expect(opacity('A.xvg'), 1);
      expect(opacity('C.xvg'), lessThan(1));
      expect(tester.widget<MacosCheckbox>(fileBox).value, true);
      await tester.tap(
        find.descendant(of: firstSeries, matching: find.byType(MacosCheckbox)),
      );
      await settle();
      expect(find.text('A, B'), findsOneWidget);
      expect(tester.widget<MacosCheckbox>(fileBox).isMixed, isTrue);
      await tester.tap(fileBox);
      await settle();
      expect(workspace.visibleTraces, hasLength(4));
      expect(tester.widget<MacosCheckbox>(fileBox).value, true);
      await tester.tap(fileBox);
      await settle();
      expect(tester.widget<MacosCheckbox>(fileBox).value, false);
      expect(find.text('YB'), findsOneWidget);
      expect(opacity('A.xvg'), 1);
      expect(opacity('B.xvg'), 1);
      await tester.tap(radios.last);
      await settle();
      expect(find.text('C'), findsOneWidget);
      expect(opacity('B.xvg'), lessThan(1));
      expect(opacity('C.xvg'), 1);
      workspace.editLabel(ChartLabel.caption, 'Custom C');
      final snapshot = ChartExport(
        workspace,
        const Size(600, 400),
        const Color(0xff222222),
        const Color(0xffffffff),
      );
      expect(snapshot.lines, hasLength(2));
      expect(snapshot.xLabel, 'Time (ps)');
      expect(snapshot.caption, 'Custom C');
      workspace.setAllVisible(false);
      await settle();
      expect(workspace.visibleTraces, isEmpty);
      await tester.tap(radios.first);
      await settle();
      expect(find.text('B'), findsOneWidget);
      expect(workspace.visibleTraces, hasLength(2));
      workspace.remove('A.xvg');
      workspace.remove('B.xvg');
      workspace.setAllVisible(true);
      await settle();
      expect(find.text('Custom C'), findsOneWidget);
      expect(radios, findsOneWidget);
    },
  );
}
