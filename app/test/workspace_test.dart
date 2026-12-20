import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_state_controller/state_controller.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:xvg_viewer/main.dart';
import 'package:xvg_viewer/workspace.dart';
import 'package:xvg_viewer/xvg/reader.dart';

void main() {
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
    await tester.pumpWidget(
      StateProvider(
        controller: () => workspace,
        view: const MacosApp(home: Viewer()),
      ),
    );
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
    await tester.pumpWidget(
      StateProvider(
        controller: () => workspace,
        view: const MacosApp(home: Viewer()),
      ),
    );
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

    await tapIcon(CupertinoIcons.eye_slash);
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
}
