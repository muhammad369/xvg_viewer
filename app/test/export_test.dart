import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:xvg_viewer/chart_export.dart';
import 'package:xvg_viewer/workspace.dart';
import 'package:xvg_viewer/xvg/reader.dart';
import 'package:xml/xml.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Workspace workspace;
  late ChartExport export;
  setUp(() async {
    workspace = Workspace((_) async => const XyReader().parse('0 1 5\n1 3 7'));
    await workspace.open(['test.xvg']);
    final lines = workspace.traces.value;
    workspace.rename(lines.first, 'R & <G>');
    workspace.rename(lines.last, 'Hidden');
    workspace.recolor(lines.first, const ui.Color(0xffff0000));
    workspace.toggle(lines.last);
    workspace.editLabel(ChartLabel.caption, 'A & B');
    workspace.editLabel(ChartLabel.x, 'Time');
    workspace.editLabel(ChartLabel.y, 'Distance');
    export = ChartExport(
      workspace,
      const ui.Size(600, 400),
      const ui.Color(0xff222222),
      const ui.Color(0xffffffff),
    );
    workspace.setAllVisible(true);
    workspace.rename(lines.first, 'Changed');
    workspace.recolor(lines.first, const ui.Color(0xff0000ff));
  });
  tearDown(() => workspace.onClose());
  test('hidden distribution is omitted from export', () async {
    final chart = ChartExport(
      workspace,
      export.viewport,
      export.ink,
      export.background,
      showDistribution: false,
    );
    final svg = utf8.decode(await chart.encode(ChartFormat.svg));
    expect(svg, isNot(contains('Probability density')));
    expect(
      XmlDocument.parse(svg)
          .findAllElements('path')
          .where((p) => p.getAttribute('stroke-width') == '1.5'),
      hasLength(2),
    );
  });
  test(
    'SVG snapshot preserves edited labels, vector paths and visible colors',
    () async {
      final svg = XmlDocument.parse(
        utf8.decode(await export.encode(ChartFormat.svg)),
      );
      final labels = svg.findAllElements('text').map((e) => e.innerText);
      expect(labels, containsAll(['A & B', 'Time', 'Distance', 'R & <G>']));
      expect(labels, isNot(contains('Hidden')));
      expect(svg.findAllElements('image'), isEmpty);
      final paths = svg
          .findAllElements('path')
          .where((p) => p.getAttribute('stroke-width') == '1.5');
      expect(labels, containsAll(['Probability density', '0.399']));
      expect(paths, hasLength(2));
      for (final path in paths) {
        expect(path.getAttribute('stroke'), '#ff0000');
        expect(path.getAttribute('d'), contains(' L'));
      }
    },
  );
  test(
    'PNG decodes at double resolution with the selected background and line',
    () async {
      final codec = await ui.instantiateImageCodec(
        await export.encode(ChartFormat.png),
      );
      final image = (await codec.getNextFrame()).image;
      addTearDown(image.dispose);
      addTearDown(codec.dispose);
      expect(image.width, 1200);
      expect(image.height, 800);
      final pixels = (await image.toByteData())!.buffer.asUint8List();
      expect(pixels.take(4), [255, 255, 255, 255]);
      var red = 0;
      for (var i = 0; i < pixels.length; i += 4) {
        if (pixels[i] == 255 && pixels[i + 1] == 0 && pixels[i + 2] == 0) red++;
      }
      expect(red, greaterThan(500));
    },
  );
}
