# Workspace Tour

LumeLite's WPF app keeps everything about your logs on one screen: the files you opened, one merged list of entries, details for the selected row, a timeline that shows where things went wrong, and analysis tools beside it. This tour walks through each area so you know where to look and where to click.

![WPF workspace with numbered areas](assets/screenshots/wpf/wpf-workspace-annotated.png)

## The seven areas at a glance

| # | Area | What it is for |
|---|------|----------------|
| 1 | Filter and search toolbar | Open or add files, export, filter by text or severity, open the Find bar |
| 2 | Sources panel and performance logs | Open log files and metric sources, with visibility, focus, live mode, and close controls |
| 3 | Merged log list | Every visible entry from every source, in chronological order |
| 4 | Detail area | The full record behind the selected row |
| 5 | Metric legend and timeline | Overview strip, time buckets, metric curves, and time range selection |
| 6 | Right panel: Statistics, Rules, Analysis | Statistics, highlight rules, and analysis findings |
| 7 | Status bar | Current activity on the left, persistent counts on the right |

## 1. Filter and search toolbar

From left to right the toolbar holds:

- **Load…** and **+ Add** to open files. Load replaces the session; Add appends to it.
- **Export ▾** to save the current view as TXT, CSV, or HTML. With rows selected it changes to **💾 Export selected ▾** and exports only that selection. See [Export](Export).
- The **Filter logs…** box with its **✕** clear button. Type a keyword to narrow the list; prefix it with `!` to exclude it.
- The **Severity** button, for example **Severity: All ▾**. Its menu offers presets such as **Errors & Critical** and **Warnings & worse**, plus individual level checkboxes with counts.
- **🔍 Find** to open the Find bar for searching inside the filtered rows.
- Optional plugin buttons. The demo screenshots show **● Record**, contributed by the recording plugin; see [Plugin System](Plugin-System) and [Live Mode and Sessions](Live-Mode-and-Sessions).
- The theme toggle, showing the current theme: **🌙 Dark** or **☀️ Light**.

When a filter is active, a second line under the toolbar shows **filter chips** (severity, focus, time range) and a **Clear all** button. A text filter is not repeated as a chip because it is already visible in the box. Details are in [Filter and Search](Filter-and-Search).

## 2. Sources panel and performance logs

The left column is headed **LOG SOURCES**. Each open log file gets a card with a colored dot, the file name (full path as tooltip), error and warning badges such as **E358 W771**, a **✕** close button, a second line like **Android Logcat · 19963 lines · 1.84 MB**, and a per-source live toggle **○ LIVE OFF / ● LIVE ON**. The colored dot is also the visibility switch: filled means shown, a ring means hidden.

The panel header has the global live toggle and, while a source is focused, a **✕ Focus** button. Below the log cards, **PERFORMANCE LOGS** lists metric sources such as the demo's **sample-android-logcat.log — Battery**. The bottom buttons are **Load…** and **+ Add Logfile**.

Drag the panel's right border to resize it. The pin button docks the panel or collapses it to a vertical edge tab; **✕** closes it, and **View → Panels** reopens it. Full source management is in [Open and Manage Logs](Open-and-Manage-Logs).

## 3. Merged log list

The center of the workspace is one list that merges all visible sources into a shared chronological timeline:

| Column | What it shows |
|--------|---------------|
| (color strip) | A thin bar in the source's color; the file name is the tooltip |
| Timestamp | Local time in `yyyy-MM-dd HH:mm:ss.fff` format |
| Level | A badge with colored tint and text: Critical and Error red, Warning amber, Info blue, Debug green, Trace and Unknown muted gray without a tint |
| Category | Parser-provided component, logger, or tag when the format has one |
| Message | The parsed message; long text is trimmed with an ellipsis and shown in full as a tooltip |
| Source | The file name the entry came from |

Errors, critical entries, and warnings get a subtle row tint, and highlight rules can recolor the message cell. A row from another source than the focused one is dimmed, not removed.

Click a row to select it and fill the Detail area. Double-click a row, or press **Enter** with the list focused, to open the Detail area. Hold **Ctrl** or **Shift** to select several rows; a bulk bar then shows **N selected**, **Copy**, **Export ▾**, **Bookmark**, and **Clear selection**. Right-clicking a row selects it under the cursor and opens copy actions, **Toggle bookmark**, **Focus this source**, **Hide this source**, **Filter by this category**, **Exclude this category**, **Focus ±30 s around this entry**, and **Show details**.

At the right edge of the list, beside the scrollbar, a narrow density strip maps where warnings and errors sit across the whole filtered log. See [Scrollbar and Indicators](Scrollbar-and-Indicators).

## 4. Detail area

Under the list sits the Detail area. Until a row is selected it says **Select a row to inspect it.**

With a row selected, the header shows its time, level badge, and source file, plus **Copy ▾**, **Bookmark**, **Filter ▾**, **◀ Error**, and **Error ▶** to jump between errors in the filtered rows. Three tabs follow:

- **Parsed Fields**: Timestamp, Level, Category, Source, Thread/PID, Line #, and Message.
- **Raw Line**: the original unparsed line in a monospaced view.
- **Neighbors ±30 s**: entries from every source within 30 seconds of the selected entry, capped at 200 rows, each with a **↗** button to jump to it in the main list.

Drag the splitter above the Detail area to change its height; pin or close it with the standard panel buttons. More in [Details and Neighbors](Details-and-Neighbors).

## 5. Metric legend and timeline

Above the timeline is the metric legend, present only while metric data is loaded. In the demo it is grouped under **sample-android-logcat.log — Battery** with chips such as **Battery Level 100,0 %**, **Temperature 33,1 °C**, **Voltage 4.347 mV**, and **Current 256 mA**. Each chip toggles its curve in the chart.

The timeline header has **Resolution** (**Auto**, **1 s**, **10 s**, **1 min**, **5 min**, **1 h**), **−** and **+**, **Fit**, **Clear**, the local range readout such as **03.08.2026 08:00:00 – 13:43:11**, a **?** help button, and panel pin/close buttons. The chart has two layers: a thin overview strip across the top covering the whole loaded span, and the main plot with bars per time bucket above a local time axis.

Bars stack from the bottom: errors in red, warnings in amber, ordinary entries in blue. Dragging across the plot selects a time range, drawn as a translucent blue band; rows outside it are hidden from the list, chart bars outside are dimmed, and a chip such as **time: 09:03–09:42** appears in the toolbar. Details and gestures are in [Timeline](Timeline) and [Metrics and Performance Data](Metrics-and-Performance-Data).

## 6. Right panel: Statistics, Rules, Analysis

The right column has three tabs: **📊 Statistics** (whole-session level breakdown, rates, time span, per-source totals, top components, recurring errors), **🎨 Rules** (highlight rules that recolor rows without filtering), and **🔬 Analysis** (findings grouped by source with an **All / Critical / Warning** filter). See [Statistics](Statistics), [Bookmarks and Highlights](Bookmarks-and-Highlights), and [Analysis and Analyzers](Analysis-and-Analyzers).

On first start the **Analysis** tab is active. The panel as a whole is titled **Analysis** in **View → Panels** and on its edge tab, even though it hosts all three tabs. Its pin button collapses it to a right-edge tab, **✕** closes it, and **View → Panels → Analysis** opens it again. Drag the vertical splitter on its left to resize it.

## 7. Status bar

On the left, a progress bar appears during loading or export and a status message reports what happened, such as **Loaded 14,228 entries from sample-service-jsonlines.json** or **501 of 74,519 entries shown**. On the right, persistent counts always answer "how much am I looking at":

- **4 sources**
- **74,519 entries** (all entries in open sources)
- **74,519 shown** (entries left after filters and visibility)
- **N selected** when rows are selected

Notifications appear just above the status bar on the right. Successful actions disappear after about five seconds; errors stay until dismissed with **✕**.

## Menus, start screen, and themes

| Menu | Items |
|------|-------|
| **File** | **Load Log Files…** (Ctrl+O), **Add Log Files…** (Ctrl+Shift+O), **Export** (CSV, TXT, HTML), **Exit** |
| **View** | **Find Bar** (Ctrl+F, checkable), **Panels** (Log Sources, Analysis, Detail, Timeline), **Light Theme**, **Dark Theme** |
| **Tools** | **Highlight Rules** |
| **Help** | **About** |

When no files or performance logs are open, the start screen shows **Drop log files anywhere**, **Open files…**, **+ Add files…**, a **Recent:** row of up to five files, **Try the sample logs →**, and an example format line. The menu and toolbar stay available above it; opening files is covered in [Open and Manage Logs](Open-and-Manage-Logs).

The app starts in the dark theme. Click the toolbar button (**🌙 Dark**) to switch to light; the label becomes **☀️ Light** and clicking it switches back. **View → Light Theme** and **View → Dark Theme** do the same. The choice is saved with your session. See [Appearance and Layout](Appearance-and-Layout).

![Workspace in the light theme](assets/screenshots/wpf/wpf-workspace-light.png)

## How a file becomes visible rows and overview

```mermaid
flowchart TD
    A["Open files: Load…, + Add, drag and drop, or sample logs"] --> B["Format is detected separately for each file"]
    B --> C["Entries are indexed into one shared chronological list"]
    C --> D["Sources panel shows a card with color, E/W badges, parser, lines, size"]
    C --> E["Log list shows merged rows, narrowed by active filters"]
    C --> F["Timeline draws buckets for the current view and an overview of the full span"]
    C --> G["Statistics and analysis run in the background"]
    E --> H["Select a row to fill the Detail area"]
    E --> I["Scrollbar density map and status counts follow the shown rows"]
    F --> J["Drag a time range on the timeline to filter the rows"]
    J --> E
```

## Try it with the sample logs

The WPF build generates synthetic logs in a `samples` folder next to the executable, and **Try the sample logs →** opens them all at once. In the demo, four sources load: `sample-android-logcat.log` (Android Logcat, 19,963 lines), `sample-app-universal.log` (Universal Text, 30,480 lines), `sample-ccmexec-cmtrace.log` (CMTrace, 9,848 lines), and `sample-service-jsonlines.json` (JSON Lines, 14,228 lines), for 74,519 entries. The analysis pass also adds a performance log card for the Android battery counters.

1. Click **Try the sample logs →** on the start screen (or **File → Load Log Files…** and select the four `sample-*` files).
2. Watch the cards appear in **LOG SOURCES** and rows fill the list. The strip in front of each row matches the card's dot.
3. Click **Severity: All ▾** and choose **Errors & Critical**. The list shrinks, the status "shown" count drops, and a **Severity: Errors+** chip appears.
4. Type `timeout` in **Filter logs…**. In the demo this leaves 501 of 74,519 entries shown. Click a row to inspect it in the Detail area.
5. Click **Clear all**, then drag across the peak around 09:00 to 09:40 on the timeline. The chip shows **time: 09:03–09:42**, and the list shows 11,449 of 74,519 entries. Click **Clear** in the timeline header to remove the range.
6. Open the **📊 Statistics** tab to see the breakdown for all 74,519 entries.
7. Select an error row, press **Enter**, and try the **Raw Line** and **Neighbors ±30 s** tabs.

This tour covers the WPF app; the terminal and PowerShell interfaces use the same logs and core filtering with different controls. See [TUI Guide](TUI-Guide), [PowerShell Guide](PowerShell-Guide), and [Reference: Keyboard Shortcuts](Reference-Keyboard-Shortcuts).
