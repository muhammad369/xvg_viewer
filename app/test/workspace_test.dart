import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_state_controller/state_controller.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xvg_viewer/appearance.dart';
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
    await tester.tap(find.byType(MacosCheckbox));
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(find.text('Select a series to display'), findsOneWidget);
    await tester.tap(find.byType(MacosCheckbox));
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(find.text('Trace'), findsOneWidget);
  });

  testWidgets('sidebar groups files and toolbar controls the chart', (
    tester,
  ) async {
    final workspace = Workspace(
      (_) async => const XyReader().parse('@ title "Compare"\n0 1 2'),
    );
    await workspace.open(['first.xvg', 'second.xvg']);
    await tester.pumpWidget(await app(workspace));
    await tester.pumpAndSettle();
    await tester.pump(Duration.zero);
    expect(find.text('first.xvg'), findsOneWidget);
    expect(find.byType(MacosCheckbox), findsNWidgets(4));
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
    expect(find.byType(MacosCheckbox), findsNWidgets(2));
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
}
