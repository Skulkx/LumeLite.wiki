# Introduction and Quick Start

When something breaks across a Windows environment, the evidence is rarely in one file. You might have a ConfigMgr CMTrace log, an application's JSON Lines output, a plain text service log, an Android Logcat capture, and a Windows event export, all recording the same incident from different angles. Opening them one at a time makes it hard to see cause and effect. Opening huge files in a text editor makes it worse.

LumeLite puts all of those files on **one shared timeline**. Each source keeps its own color, rows from different files interleave in chronological order, and the timeline chart shows where errors cluster. You can filter, search, inspect details, compare neighboring lines across sources, and export what you found. Because it uses memory-mapped files and compact fixed-size records, it stays responsive on very large logs too: roughly 30 million entries need around 1.2 GB of memory, and text files are supported up to 32 GB per individual file.

## Three ways to use LumeLite

| Interface | Best for | Highlights |
|---|---|---|
| **WPF desktop app** | Interactive investigation at a desk | Full workspace, timeline, analysis, statistics, detail/neighbors, performance logs, metric overlay, and the optional recorder plugin |
| **TUI** | Quick keyboard-driven triage over SSH or in Windows Terminal | Sources, log, statistics, and timeline in one terminal screen |
| **PowerShell module** | Repeatable checks and automation | Streams log entries as objects, runs the same analyzers, exports, and returns timeline bars |

All three interfaces use the same core: the same parser plugins, the same filtering semantics, and the same statistics engine. WPF and PowerShell also run the built-in analyzer packages; the TUI focuses on sources, log, statistics, and timeline. The WPF app is the only interface that hosts performance logs and the metric store.

## Five-minute Quick Start (WPF)

This tour uses the synthetic sample logs that ship in the WPF release ZIP under `samples\`. They cover the same incident in four formats: Universal Text, CMTrace, JSON Lines, and Android Logcat.

> **Before you start:** The WPF release ZIP does not include parser plugins. To load all four sample logs, unpack at least `ParserUniversalText` and ideally all eight parser plugin ZIPs into the app folder. See [Install WPF](Install-WPF) and [Install Plugins](Install-Plugins). With only the fallback plugin installed, open `samples\sample-app-universal.log` directly instead of loading all samples.

```mermaid
flowchart LR
    A["Start LumeLite"] --> B["Try the sample logs"]
    B --> C["Read sources and analysis"]
    C --> D["Filter and search"]
    D --> E["Open detail and neighbors"]
    E --> F["Zoom timeline and inspect metrics"]
```

### 1. Start the app

Run `LumeLite.exe` from the unpacked folder. The empty workspace shows the start screen with **Open files…**, **+ Add files…**, and **Try the sample logs →**.

![LumeLite start screen](assets/screenshots/wpf/wpf-start.png)

### 2. Load the sample logs

Select **Try the sample logs →**. LumeLite loads the `sample-*` files from the `samples` folder next to the executable and merges them onto one timeline. On the reference data set the status bar at the bottom right shows 4 sources, 74,519 entries, and 74,519 shown.

While a file is indexing, a card with a progress bar appears in the sources panel. Analysis starts automatically after loading finishes.

### 3. Read the workspace

![Annotated LumeLite workspace](assets/screenshots/wpf/wpf-workspace-annotated.png)

- **Left – LOG SOURCES:** one card per file with its color dot, error/warning counts (`E…` / `W…`), parser name, line count, size, visibility switch, live toggle, and close button. A **PERFORMANCE LOGS** section appears below when metric data is available, such as the battery curves derived from the Android Logcat sample.
- **Center – log list:** every source merged chronologically. The colored bar at the left edge of each row matches its source card; the columns show timestamp, level, category, message, and source.
- **Right – Analysis / Statistics / Rules:** the default view lists findings grouped by source, with **All**, **Critical**, and **Warning** filters. Switch tabs to see log statistics or highlight rules.
- **Bottom – timeline and metrics:** the timeline shows counts over time with error and warning density, plus metric curves and legend chips when performance logs are open.
- **Status bar:** shows load progress and messages on the left, and persistent `sources · entries · shown` counts on the right.

The [Workspace Tour](Workspace-Tour) explains every panel in detail.

### 4. Filter and search

1. Type `timeout` into the **Filter logs…** box in the toolbar. The list narrows to matching entries; the status bar, timeline, and scrollbar density map all reflect the filtered result. Active filters appear as chips under the toolbar.
2. Open the **Severity: All** menu to choose a preset (`Errors & Critical`, `Warnings & worse`, `Info & worse`) or toggle individual levels.
3. Select **Find** or press `Ctrl+F` to open the find bar. Type a term, enable **Regex** if needed, then use `F3` and `Shift+F3` (or the arrow buttons) to step through matches. The counter shows the current match out of the total.

Clear the filter with the **✕** button or **Clear all** on the chips. See [Filter and Search](Filter-and-Search).

### 5. Open details and neighbors

Select an error row in the list. The detail panel at the bottom shows:

- **Parsed Fields** – timestamp, level, category, source, thread/process IDs, line number, and full message.
- **Raw Line** – the unchanged original line.
- **Neighbors ±30 s** – all entries from all sources around the selected time (up to 200 rows), which makes it easy to see what other logs did just before or after an error.

The detail header offers **Copy**, **Bookmark**, **Filter** actions (focus source, hide source, filter/exclude category, focus around the entry), and previous/next error buttons. `Enter` in the log list or a double-click also opens the details view. See [Details and Neighbors](Details-and-Neighbors) and [Bookmarks and Highlights](Bookmarks-and-Highlights).

### 6. Try the timeline and metrics

- Scroll the mouse wheel over the timeline to zoom around the pointer.
- Hold `Shift` and scroll, or drag with the middle mouse button, to pan.
- Drag left across the chart to select a time range and filter the list to it; hold `Shift` while dragging to add another range.
- Right-click the chart to clear time ranges; double-click or press **Fit** to show the full span.
- In the metric legend above the chart, click chips to show or hide curves. The Android sample's derived battery curves are easy to spot against the incident window.

See [Timeline](Timeline), [Metrics and Performance Data](Metrics-and-Performance-Data), and [Scrollbar and Indicators](Scrollbar-and-Indicators).

### Next steps

Open your own logs with **Load…** (replace the session) or **+ Add** (append), or drag files anywhere into the window. Continue with the [Workspace Tour](Workspace-Tour), then explore [Open and Manage Logs](Open-and-Manage-Logs), [Analysis and Analyzers](Analysis-and-Analyzers), [Export](Export), and [Live Mode and Sessions](Live-Mode-and-Sessions).

## Optional: three-step TUI Quick Start

The TUI release ZIP contains `LumeLite.TUI.exe` and a `samples` folder, but parser plugins ship separately.

1. Unpack the TUI ZIP and the parser plugin ZIPs (at least `ParserUniversalText`, all eight for every format) into the same folder, so `LumeLite.TUI.exe` and `plugins\<Name>\<Name>.dll` sit side by side. See [Install TUI](Install-TUI).
2. Start `.\LumeLite.TUI.exe` in Windows Terminal, or pass files directly: `.\LumeLite.TUI.exe C:\Logs\app.log C:\Logs\api.log`.
3. In the empty workspace, press `O` to open the file dialog, or select **Load sample logs** to load the included samples. Press `F1` or `?` for the in-app key help.

The TUI labels, menus, status messages, and inline help are in English; the keys behave as described in the [TUI Guide](TUI-Guide) and the [Keyboard and Mouse Reference](Reference-Keyboard-Shortcuts).

## Optional: three-step PowerShell Quick Start

The PowerShell module requires PowerShell 7.6 or newer. Its release ZIP already bundles all eight parser plugins under `plugins\` and does not include a `samples` folder.

1. Unpack `LumeLite-<version>-powershell-win-x64.zip` and import the module:

   ```pwsh
   Import-Module .\LumeLite.PowerShell\LumeLite.PowerShell.psd1
   Get-LogParser
   ```

2. Open one or more logs (use any log on your machine, or a sample from the WPF/TUI release ZIP):

   ```pwsh
   Open-LogFile C:\Logs\app.log, C:\Logs\api.log
   ```

3. Run a first query and export the matches:

   ```pwsh
   Get-LogEntries -Level Error,Warning -Pattern timeout | Select-Object -First 20
   Get-LogEntries -Level Error -Pattern timeout | Export-Log -Path .\errors.csv -Format Csv
   ```

Run `Close-LogFile -All` when you are done, or simply exit PowerShell. See [Install PowerShell](Install-PowerShell), the [PowerShell Guide](PowerShell-Guide), and the [PowerShell Cmdlet Reference](PowerShell-Cmdlet-Reference).
