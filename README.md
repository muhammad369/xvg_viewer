# XVG Viewer

XVG Viewer is a desktop app for macOS, Windows, and Linux that plots `.xvg` data from simulation tools such as GROMACS.

Open or drag files into the window. XVG Viewer groups files by X-axis quantity and unit, so `Time (ns)` and `Time (ps)` appear in separate groups. Select a group with its radio button, then use the checkboxes to compare any combination of series within it.

The chart lists distinct captions and Y-axis labels from visible files, separated by commas. Use the sidebar to change series colors or names. Click the chart title or axis labels to edit them, then export the visible chart as **PNG** or **SVG**. Your source files stay unchanged.

The right plot fits a Gaussian probability density to each visible series using its mean and population standard deviation. A constant series appears as a horizontal line. Use the header button to show or hide the distribution in the viewer and in exports.

The app remembers your choice of light, dark, or system appearance.

## Screenshots

**Radius of gyration in dark mode**

![Four radius-of-gyration series plotted against time in dark mode](screenshots/Screenshot%202026-12-20%20at%208.09.13%E2%80%AFPM.png)

**Solvent-accessible surface area in light mode**

![Solvent-accessible surface area plotted against time in light mode](screenshots/Screenshot%202026-12-20%20at%208.09.53%E2%80%AFPM.png)

See the [setup guide](app/README.md) for build instructions and file associations.
