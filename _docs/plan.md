# XVG Viewer implementation plan

Deliver the [product specification](spec.md) in five milestones. Keep the existing _samples directory as read-only test input.

## 1. Validate desktop foundations

- Scaffold a Flutter project for macOS, Windows and Linux. Establish build and test jobs on each OS.
- Build a resizable single-page prototype using [macos_ui](https://pub.dev/packages/macos_ui) for widgets and themes. Exercise the toolbar, checkboxes, popovers, keyboard focus and theme changes on each desktop. The package lists macOS as its platform. Isolate native dependencies and use Flutter equivalents for individual controls that fail on Windows or Linux. Resolve any package-level build blocker before expanding the UI.
- Use [flutter_state_controller](https://pub.dev/packages/flutter_state_controller) for state management. Keep theme selection in a preferences controller and chart state in a workspace controller above the page.
- Prove that a single chart layout can draw lines, ticks and labels to a Flutter canvas and generate vector SVG. Compare both outputs before committing to a renderer.

Exit when all three targets run the prototype and the export approach preserves line geometry and text.

## 2. Parse and model XVG data

- Implement a pure Dart parser returning metadata, numeric columns and structured diagnostics. Keep parsing independent of widgets and file access. Move expensive parsing off the UI thread.
- Model each series by canonical source path and Y column index. Store display name, color and visibility separately from immutable numeric data.
- Test the five fixtures for 1,001 rows each, four series in gyrate and one in each other file. Cover missing legends, duplicate legends, scientific notation, malformed rows, nonfinite values and unsupported datasets.

Exit when the sample suite produces eight distinct series and invalid input produces precise errors.

## 3. Connect every file entry point

- Route picker, drop and OS events through one ordered import queue. Buffer early launch events until the workspace is ready. Handle duplicates and partial failures consistently.
- Register macOS document types and open-file events, Windows installer file associations and launch arguments, and Linux MIME and desktop entries with multi-file support. Forward subsequent launches to the running window where needed.
- Test packaged builds using paths with spaces and Unicode, multi-selection, repeated opens, unreadable files and mixed batches.

Exit when associated files open into one chart from both a cold start and a running app on each OS.

## 4. Complete the comparison workspace

- Implement add, remove, clear, toggle, rename and recolor operations in the workspace controller. Unit-test stable identities, label defaults and preservation of edits.
- Connect the series panel and chart to the same visible-series selection. Implement shared bounds, ticks, independent X values, legend layout, conflicting-axis warnings and empty states.
- Persist theme preference. Test narrow windows, long labels, keyboard navigation, all-hidden data and constant ranges in both appearances.

Exit when the interactive checks in the specification pass without reloading source data.

## 5. Export and release verification

- Snapshot visible data, labels, bounds and resolved theme at export time. Reuse chart layout for offscreen PNG rendering and SVG serialization. Add save, cancel, overwrite and error handling.
- Decode PNGs to verify dimensions and background. Parse SVGs to verify vector paths, escaped labels and hidden-series exclusion. Compare both visually against the chart in light and dark modes.
- Run formatting, static analysis, automated tests and the full acceptance table on installed builds. Record OS versions, results and any remaining limitations.

Release when the acceptance checks pass on macOS, Windows and Linux.
