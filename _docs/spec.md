# XVG Viewer product specification

XVG Viewer is a single-window Flutter desktop app for macOS, Windows and Linux. A researcher can open local simulation traces, compare them on one line chart and export the visible comparison. Source files remain unchanged.

Use [macos_ui](https://pub.dev/packages/macos_ui) for widgets and theming and [flutter_state_controller](https://pub.dev/packages/flutter_state_controller) for state management.

## One-page workspace

- **Toolbar** — Open Files, Clear All, Export and a System / Light / Dark selector. Default to System, follow live OS appearance changes in that mode and remember the selection across launches.
- **Chart** — Fill the available space. When empty, show “Drop .xvg files here” and an Open Files button. Show the chart title, axis labels, ticks and a legend for visible series.
- **Series panel** — Group files by X-axis quantity and unit. Select one group with a radio button and preserve checkbox choices across group switches. Keep files without X-axis metadata in separate groups. Each row has a visibility checkbox, color swatch and editable name. Allow scrolling and file removal. Keep hidden rows accessible. Use inline editors or popovers for changes without navigating away.
- **Feedback** — Highlight the window during a file drag. Show dismissible file-specific errors and warnings on the page. Provide keyboard access and accessible names for controls.

## Opening and comparing files

1. Accept one or more .xvg files through the system file picker, a drop anywhere in the window or an OS open request. Match extensions case-insensitively.
2. Register as an available .xvg handler and respect the user's chosen default. Opening an associated file launches directly into its chart. Route subsequent requests to the existing window.
3. Append valid files in request order. Preserve existing edits and visibility. Skip already loaded paths with a notice. Keep valid files from a mixed batch even if others fail.
4. Plot each Y column as a separate line against its own file's X values. Preserve row order and independent sampling intervals. Fit shared linear axes to visible data, padding constant ranges. Plot and export only checked series from the selected group. Never convert units automatically.
5. Start all series checked. Assign distinct colors across files, extending the palette as needed. Keep colors stable when adding, hiding or removing other series. A swatch opens a color picker. Changes update the chart and legend immediately.
6. Unchecking a row hides its line and legend entry while retaining its settings. With all rows unchecked, show “Select a series to display” and disable export. Removing the last file or clearing all files restores the initial empty workspace.

## XVG input and labels

The first release supports whitespace-delimited XY tables with one X column and one or more Y columns.

- Ignore blank lines and # comments. Read quoted title, xaxis label, yaxis label and sN legend directives after @. Ignore unrelated display directives. Map s0 to the first Y column.
- Accept signed decimal and scientific notation. Require finite numbers and a consistent column count. Report malformed data with filename and line number. Reject empty tables, unsupported data types and multiple datasets separated by & with an actionable explanation.
- Show one shared X label. Join distinct titles and distinct Y labels from visible files with commas in import order. Fall back to the filename, X and Y. Manual labels override automatic labels for the selected group until its last file closes. Group membership uses the original metadata. Use the file stem and legend together for series names, falling back to a numbered Y column. Disambiguate duplicate file stems with parent folders as needed.
- Allow editing the title, both axis labels and individual series names. Enter commits and Escape cancels. Edits and color overrides last for the current workspace only.

## Export

Enable Export when at least one series is visible. Offer PNG and SVG through a save dialog with a matching extension. Confirm overwrites and allow cancellation. Report write failures without losing chart state.

Export only the chart, including its current background, visible lines, colors, axis ranges, ticks, edited labels and legend. Exclude controls and warnings. Use the current chart aspect ratio, PNG at twice the logical dimensions and scalable SVG paths with text. Escape special characters in SVG.

## Acceptance checks

Run on all three platforms using the [sample files](../_samples/).

| Action | Expected result |
| --- | --- |
| Open gyrate.xvg by association with the app closed | One window displays four lines with 1,001 points each |
| Drop both hbond files together | Six lines total, with the two Hydrogen bonds traces identified by file |
| Open rmsd.xvg and sasa.xvg while running | Eight independently selectable series on the same chart |
| Rename, recolor, hide and restore one trace | Its edits survive and other traces keep their settings |
| Edit chart and axis labels, hide one trace and export both formats | Both files show seven lines and matching labels, with no application controls |
| Switch themes and relaunch | The saved mode applies and System tracks OS changes |
| Drop a malformed file alongside a valid new file | The valid chart loads and the error identifies the failed file |
