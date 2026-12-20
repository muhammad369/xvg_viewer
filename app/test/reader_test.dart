import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xvg_viewer/xvg/reader.dart';

void main() {
  const reader = XyReader();
  test('all repository samples preserve rows and series', () {
    for (final name in [
      'gyrate',
      'hbond_mainchain',
      'hbond_sidechain',
      'sasa',
      'rmsd',
    ]) {
      final doc = reader.parse(
        File('../_samples/$name.xvg').readAsStringSync(),
      );
      expect(doc.x, hasLength(1001));
      expect(doc.xLabel, 'Time (ns)');
      expect(doc.caption, isNotEmpty);
      expect(doc.series, hasLength(name == 'gyrate' ? 4 : 1));
      if (name == 'gyrate') {
        expect(doc.yLabel, 'Radius (nm)');
        expect(doc.series.first.legend, 'Rg');
      }
      if (name == 'rmsd') expect(doc.series.single.legend, isNull);
    }
  });
  test('irregular rows in time order, sparse legends and escaped text', () {
    final doc = reader.parse(r'''# header
@ title "A \"quoted\" title"
@ yaxis label "Area (nm\S2\N)"
@ s1 legend "B"
@TYPE xy
2 +.1 2e-2
-1 3 4''');
    expect(doc.caption, 'A "quoted" title');
    expect(doc.yLabel, r'Area (nm\S2\N)');
    expect(doc.x, [2, -1]);
    expect(doc.series.first.y, [.1, 3]);
    expect(doc.series.last.y, [.02, 4]);
    expect(doc.series.last.legend, 'B');
    expect(() => doc.x.clear(), throwsUnsupportedError);
  });
  for (final bad in [
    '0',
    '1 2 3',
    '0 NaN',
    '0 Infinity',
    '0 text',
    '&',
    '@TYPE xydy',
  ]) {
    test('reports line of $bad', () {
      expect(
        () => reader.parse('0 1\n$bad'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Line 2'),
          ),
        ),
      );
    });
  }
  test(
    'empty table',
    () => expect(() => reader.parse('# empty'), throwsFormatException),
  );
}
