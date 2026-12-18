# Open and Manage Logs

LumeLite works on a session: a set of open log files, called **sources**, whose entries are merged into one chronological list. This page shows how to open files, what happens while they load, and how to manage the source cards on the left.

![Start screen with no files open](assets/screenshots/wpf/wpf-start.png)

## Open your first file

1. Start LumeLite. If nothing is open, the start screen appears over the workspace with **Drop log files anywhere**, the buttons **Open files…**, **+ Add files…**, and **Try the sample logs →**, and a **Recent:** row once you have opened files before.
2. Click **Open files…** (or **Load…** on the toolbar, or **File → Load Log Files…**). The shortcut is **Ctrl+O**.
3. Select one or more files in the dialog; **Ctrl**-click or **Shift**-click picks several at once.
4. Click **Open**. Multiple files load one after another into the same session.
5. When loading finishes, the source appears as a card under **LOG SOURCES**, its entries fill the log list, and the timeline appears below.

If files are already open, **Load…** asks first: **Close the N file(s) currently open and load the new selection instead?** Choose **OK** to replace the session or **Cancel** to leave it untouched. The file dialog opens before this question, so cancelling either step changes nothing.

## All the ways to open files

| Action | Where to find it | What it does |
|--------|------------------|--------------|
| **Open files…**, **Load…**, **Load Log Files…** | Start screen, toolbar, **File** menu, **Ctrl+O** | Closes the current session after confirmation, then loads the selection |
| **+ Add files…**, **+ Add**, **+ Add Logfile**, **Add Log Files…** | Start screen, toolbar, bottom of the Sources panel, **File** menu, **Ctrl+Shift+O** | Adds the files to the ones already open |
| Drag and drop | Drop files anywhere on the LumeLite window | Adds the dropped files, like **+ Add** |
| Command line | `LumeLite.exe "C:\logs\app.log"` | Opens the named files non-live at startup |
| Recent chip | **Recent:** row on the start screen | Opens that file; up to five recent files are kept, newest first |
| **Try the sample logs →** | Start screen | Opens the bundled `sample-*` demonstration logs |

Further details:

- **Drag and drop** works over the whole window, also while files are open. Folders and non-file items are ignored. The menu and toolbar stay reachable while the start screen shows.
- **Command-line files** suit registering LumeLite as a log file handler. Missing paths are reported in a notification such as **2 file(s) opened — not found: missing.log**. With command-line files, sources from your last session are not reopened, but theme, filter, highlight rules, bookmarks, recent files, and panel layout are still restored. Command-line files always start with live mode off.
- **Recent files** are stored with your session and shown only on the start screen, where the row lives. If a recent file is gone, it is removed and an error notification names it.
- **Try the sample logs →** opens every `sample-*.log` and `sample-*.json` in the `samples` folder next to the executable. The logs are generated during a normal WPF build; the release ZIP already includes them. If they are missing, LumeLite tells you to rebuild.

The file dialog filter list is built from the installed parser plugins. **All Supported Log Files** covers every extension of every loaded parser plus `.csv` and `.blg`; below it are **Performance Logs** (`*.csv, *.blg`), one entry per parser such as **Android Logcat** (`*.log`), and **All Files** (`*.*`). You never pick a parser manually: the format is detected per file.

## Loading state

Large files can take a moment, so progress appears in three places:

- A pending card at the top of **LOG SOURCES** shows the file name and a thin progress bar. It becomes the real source card when indexing finishes.
- The status bar shows a progress bar and text such as **Loading app.log: 12,000 entries (35%)**, or only an entry count when total size is unknown.
- The start screen steps aside during a load so the pending card is visible.

Success shows a notification such as **Loaded 14,228 entries from sample-service-jsonlines.json**, which disappears after about five seconds. Failures show an error notification such as **Could not load broken.log: ...** that stays until dismissed with **✕**, and the status bar repeats it. A failed file is not added as a source; other files in the same selection still load.

## Format detection and performance logs

LumeLite detects each file's format automatically: the highest-priority parser matching extension and content wins, and a universal text fallback handles plain text logs when its plugin is installed. Binary formats such as EVTX are recognized by extension. All formats are listed in [Supported Formats](Supported-Formats).

Performance data takes a separate path. PDH-CSV and `.blg` files are recognized as **metric sources**, read before parser selection, and appear under **PERFORMANCE LOGS** instead of the log list, with their curves drawn over the timeline. Both paths use the same **Load…**, **+ Add**, and drag-and-drop actions. See [Metrics and Performance Data](Metrics-and-Performance-Data).

## Add multiple sources

Every file becomes its own source card. The list does not append files one after another; entries are merged on a shared chronological timeline, and untimestamped entries sort to the start of the list.

Each source gets a color from a fixed eight-color palette in load order: blue, green, orange, red, purple, cyan, yellow, and deep orange, cycling after eight. The color links the card's dot, the strip on each row from that file, and the per-source row in Statistics. Colors are not reset while the app runs, so a new source does not steal the color of one still open.

- The same file path is not opened twice; a duplicate request is ignored.
- Visibility toggles are tracked for the first 64 loaded sources; sources beyond 64 remain visible even if hidden.
- Live tailing applies to text formats only; binary formats such as EVTX cannot be watched for appended lines.

## Anatomy of a source card

![Workspace with four sample sources](assets/screenshots/wpf/wpf-workspace-dark.png)

| Element | Meaning |
|---------|---------|
| Colored dot | Visibility switch: filled = shown, hollow ring = hidden. The dot keeps the source color so you can still match it to rows and timeline |
| File name | Display name; hover for the full path |
| **Exxx Wxxx** | Errors (including Critical) and warnings found while indexing that source |
| **✕** | Close this source |
| Parser name | Detected parser in italics, for example **Android Logcat** or **CMTrace** |
| Line count | Entries indexed from that file |
| File size | Size on disk in binary units (1 KB = 1024 bytes); raw bytes have no decimals |
| **○ LIVE OFF / ● LIVE ON** | Per-source live tail toggle; ON is filled red with white text |

Long content is trimmed with an ellipsis when the panel is narrow; widen the panel by dragging its right border.

## Show or hide a source

1. Click the colored dot left of the source name. It changes from a filled dot to a ring, and the file name turns muted.
2. Rows from that source disappear from the list, timeline counts, density map, and status counts. The source stays loaded and its card stays in the panel.
3. Click the dot again to bring the rows back.

Hiding is not a filter: it has no filter chip, and **Clear all** does not unhide sources. Hidden sources still count toward Statistics and the analysis pass, which cover all open log sources. You can also hide a row's source from its right-click menu (**Hide this source**) or the Detail area's **Filter ▾** menu.

## Focus a source

Focus makes one source stand out without removing rows.

1. Click a source card. Its border turns accent blue and a **source: filename** chip appears in the toolbar.
2. Rows from other sources are dimmed (secondary text color, untinted level badge), and the timeline draws the focused share at full opacity while dimming the rest of each bar. Shown counts do not change.
3. Clear focus by clicking the same card again, clicking the **✕** on the **source: ...** chip, clicking **✕ Focus** in the Sources header, pressing **Esc**, or using **Focus this source** on the same source again. If a panel is flown out, the first **Esc** closes the panel and the next clears focus.

A hidden source cannot be focused, and hiding the focused source clears focus automatically. Focus removes no rows, so it does not affect Statistics, export scope, or the density map.

## Live mode

Live mode tails a growing log file and appends new entries as they arrive.

- Each card has its own **○ LIVE OFF / ● LIVE ON** toggle on the second line.
- The **LOG SOURCES** header has a global toggle that switches every open source at once. It reads **● LIVE ON** only when every open source is live; turning one source off makes it read **○ LIVE OFF**.
- Replacing the session with **Load…** keeps the global live setting for the newly loaded files, and opening a recent file uses the current global setting too.

Tail behavior and session recording are covered in [Live Mode and Sessions](Live-Mode-and-Sessions).

## Close sources and close everything

Click **✕** on a source card to close that source. Its rows leave the list, timeline, and status totals, and metric curves derived from that log file are removed. If it was focused, focus is cleared.

There is no separate "Close all" button. To clear the session, close sources one by one or use **Load…** to replace them after confirming. When the last log source and performance log are closed, the start screen returns.

## Performance logs in the sidebar

The **PERFORMANCE LOGS** section appears at the bottom of the Sources panel only when a metric source is open, so a log-only session looks unchanged. Each card shows:

- Color dot, display name (full path as tooltip), and **N counters · time span**, for example **4 counters · 03.08.2026 08:00 – 11:59**.
- A red note if counters could not be read, so a missing curve is not mistaken for a flat one.
- **⤓** to save the recording as PDH-CSV (tooltip **Save this recording as a performance log**). The saved `.csv` can be reopened here or read in other performance tools.
- **✕** to close the performance log and remove its curves from the timeline.

Performance logs ignore the log-source visibility dot and focus; their individual curves are toggled from the metric legend chips above the timeline. See [Metrics and Performance Data](Metrics-and-Performance-Data) and [Build a Recording Plugin](Build-a-Recording-Plugin).

## Session restore

LumeLite saves your session on exit and restores it at the next start without command-line files. The file is `%APPDATA%\LumeLite\session.json`; read and save errors are ignored by design, so a damaged session never blocks startup. Restoring brings back open sources and their live settings, filter text, level selection, theme, active right-panel tab, panel layout and sizes, bookmarks, highlight rules, and recent files. Sources whose files are gone are skipped. See [Appearance and Layout](Appearance-and-Layout).

## Differences in TUI and PowerShell

This page describes the WPF app. The TUI and PowerShell module load logs through the same core services with their own controls and cmdlets; see [TUI Guide](TUI-Guide), [PowerShell Guide](PowerShell-Guide), and [Reference: Keyboard Shortcuts](Reference-Keyboard-Shortcuts).
