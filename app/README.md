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

## Desktop file associations

Run these commands from `app/` on each target platform. Installing registers XVG Viewer as a handler for local `.xvg` files. If you have already picked a different default, use your file manager's **Open With** settings to select XVG Viewer.

- **macOS** — Run `flutter build macos` and copy `build/macos/Build/Products/Release/XVG Viewer.app` to Applications. Finder reads the document type from the bundle. In **Get Info → Open with**, choose XVG Viewer and click **Change All** to switch the default.
- **Windows x64** — Run `flutter build windows`, then compile `windows/installer.iss` with Inno Setup 6 using `iscc windows/installer.iss`. Run `build/windows/XVG-Viewer-Setup.exe`. The installer registers the application for the current user. Pick **Open with → Choose another app → Always** if Windows prompts.
- **Linux** — Install the distribution's `shared-mime-info` and `desktop-file-utils` tools. Run `flutter build linux`, then `./linux/install.sh`. For ARM64, pass `build/linux/arm64/release/bundle` as the script argument. This installs the bundle, icon, MIME type and launcher under the current user's data directory. To explicitly make it the default, run `xdg-mime default org.xvgviewer.Viewer.desktop application/x-xvg`. Single-instance activation uses the desktop session's D-Bus.

To check the integration, quit the app, double-click `hbond_mainchain.xvg`, rename its series and double-click `hbond_sidechain.xvg`. Both files should appear in one sidebar, with the first rename intact. Opening the first file again should leave two files.

## Icon

Run `swift tool/icon.swift` on macOS to regenerate the AppKit icon set, multi-resolution Windows ICO and Linux PNG from the same drawing.
