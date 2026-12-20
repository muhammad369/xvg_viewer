# XVG Viewer

A Flutter desktop viewer for local XY simulation tables. Run `flutter pub get` and then `flutter run -d macos` (or use `windows` or `linux` on the corresponding host). Choose **Open Files** or drop files from [_samples](../_samples/) into the window. Check or uncheck individual series to compare traces.

## Reader

The [reader](lib/xvg/reader.dart) and [model](lib/xvg/document.dart) use only Dart. The reader accepts text so it can be used independently of file access and the Flutter workspace.

```dart
import 'package:xvg_viewer/xvg/reader.dart';

final document = const XyReader().parse('@ title "Energy"\n0 -2 4\n1 -3 5');
```

Here `document.caption` is Energy, `document.x` contains 0 and 1, and `document.series[1].y` contains 4 and 5. Missing labels are null. The reader preserves Grace formatting escapes as text. Invalid tables throw FormatException.

## Checks

Run `flutter test` and `dart analyze` from the app directory. See the [specification](../_docs/spec.md) for target behavior and the [plan](../_docs/plan.md) for implementation milestones.
