# Live Mode and Sessions

Live mode keeps watching a log file that is still being written and adds new lines as they arrive. The session feature remembers your workspace between runs: which files were open, filters, level switches, theme, panel layout, highlight rules, bookmarks, and recent files. Together they let you leave a long-running investigation open and pick it up again later.

## Live mode

Live mode works per source. Each log source card has a **○ LIVE OFF / ● LIVE ON** toggle at the bottom right, and the **LOG SOURCES** header has a matching global toggle that switches all open log sources at once.

![Workspace with log sources and live toggles](assets/screenshots/wpf/wpf-workspace-dark.png)

### Turn live mode on or off step by step

1. Load the log file as usual. The file is indexed completely when it opens; live mode only adds what is appended after that.
2. Click **○ LIVE OFF** on the source card. It changes to **● LIVE ON** and the viewer starts watching that file.
3. Alternatively click the global **○ LIVE OFF / ● LIVE ON** toggle in the **LOG SOURCES** header. It turns every open source on or off. The header shows **● LIVE ON** only while every open log source is live; if even one source is off, the header shows **○ LIVE OFF**, and clicking it turns all of them on.
4. Click the per-source toggle again (or turn the global toggle off) to stop watching. Existing entries stay loaded; only future appends stop appearing.

The setting is saved per source in the session file and restored at the next startup if the file still exists. When you load a new file with **+ Add** or replace the session with **Load…**, the current global live state is applied to the newly loaded files.

### What live mode watches

- Live mode watches a text-based log file for appended bytes: when the file grows, the new bytes are parsed with the same parser that was used for the initial load, appended to the store, and merged into the global chronological order.
- Which formats: every text format parsed by the shipped parser plugins can be tailed — for example CMTrace, Logcat, JSON Lines, CSV and Universal Text. Binary event logs (`.evtx`) cannot be read as a text stream; live mode does not start a watcher for them, and toggling live on for an EVTX source has no effect on new events.
- Appends only: the watcher reacts when the file becomes larger. If the file is truncated, deleted, replaced, or rotated to a new file, the size no longer increases and no new entries arrive; the viewer has no rotation or truncation handling. Reload the file to start over.
- Byte-order marks: files opened as UTF-16 or with a byte-order mark are read from a temporary UTF-8 copy (see the temp files section below). Live mode watches the original file, and appended data is not re-transcoded into that copy, so in practice live tailing is meant for plain UTF-8 or ANSI logs without a byte-order mark.
- Performance logs and the counter recorder are separate from log-source live mode; see [Metrics-and-Performance-Data](Metrics-and-Performance-Data).

### How new entries appear

When new bytes are parsed:

1. The store re-sorts affected entries into global time order. New lines therefore land at their timestamp position across all sources, not necessarily at the very bottom if the appended lines carry older timestamps.
2. The filter runs again with your current text filter, level mask, hidden-source selection, source focus, and time filter. Entries that pass appear in the list; counts in the status bar (`N sources · N entries · N shown`) and the `E`/`W` badges and line counts on the source cards update.
3. The timeline, overview strip, and scrollbar density redraw to include the new entries.
4. **Auto-scroll:** auto-scroll is on by default. Each appended batch asks the list to scroll to the last row, so new entries stay in view even if you scrolled upward to read something; scrolling up does not pause following, and there is no on-screen toggle for auto-scroll in the WPF app. To stop moving, turn live mode off.
5. **Analysis is not retriggered by appends.** Findings and statistics from the previous analysis pass remain on screen; live appended rows are included in the list and timeline, but become part of analysis findings only after the file is loaded again or a source is closed and reopened. Turn live mode off, close the source, and open it again (or use **Load…**) when you want fresh analysis.

## Sessions

### What is saved

The session is written to `%APPDATA%\LumeLite\session.json` (typically `C:\Users\<you>\AppData\Roaming\LumeLite\session.json`) when you close the main window. It is read at startup.

| Saved | Notes |
|---|---|
| Open log sources | Their full paths and whether live mode was on. Missing files are skipped on restore |
| Filter text | Exactly what was in the filter box |
| Level filter | The seven level switches as a bit mask |
| Theme | Dark or light |
| Panel layout | Each of the four panels: docked, auto-hidden, or closed, plus its last size |
| Active right-hand tab | Statistics, Highlight Rules, or Analysis |
| Highlight rules | All fields, including colors, match mode, and enabled state |
| Bookmarks | Entry ID, note, source, timestamp, and message snapshot |
| Recent files | Up to five paths, newest first |

### What is not saved

- **Performance logs** (PDH-CSV, `.blg`, battery curves, live recordings). Save a recording or keep the original file and reopen it; see [Metrics-and-Performance-Data](Metrics-and-Performance-Data).
- **Time filter ranges**, source focus, search query, selected row, and the analysis severity filter.
- **Window size and position.** Session state has fields for them, but they are not written by the WPF app.
- **Unsaved live recording data:** closing the window stops the recorder; save the recording first if you need it.

### Restore behavior step by step

1. Start LumeLite normally. After the window loads, the session is restored: theme, filter text, level switches, panel states and sizes, right-panel tab, highlight rules, bookmarks, and the recent list are applied first.
2. Every previously open log source that still exists on disk is reopened in order. Each source is reopened with its saved live-mode setting, so a source that was live starts watching again. Sources whose files are gone are skipped. Normal file loads during restore do not add duplicate entries to the recent list.
3. When restore finishes, the status bar reports `Session restored — N file(s) reopened` or `Ready — open log files to begin`.
4. If you started the app by opening files from the shell or command line (for example dragging files onto the executable), those files are opened instead and earlier sources are not reopened. Everything else from the session — theme, filter, levels, layout, highlight rules, bookmarks, recent files — is still restored.

### Failure tolerance

Session data is treated as convenience state, never as a data store:

- If `session.json` is missing, empty, larger than 4 MB, or contains invalid JSON, the app silently starts with a fresh default session (dark theme, all levels on, empty filter, default panel layout).
- An unknown panel ID or state from another version is ignored; missing entries keep their defaults. A missing or non-positive panel size falls back to the default size.
- Recent files that no longer exist are dropped when the list is restored.
- Save errors (for example a locked or unwritable profile folder) are swallowed; closing the window still succeeds.
- An unexpected error during restore is shown as an error notification and status message (`Session restore failed: ...`) without blocking the app.

### Recent files

- The viewer remembers up to **5** recently opened log files, newest first. Loading a file successfully moves it to the front of the list.
- The list appears on the start screen as **Recent:** buttons with the file name; hover shows the full path.
- Clicking a recent file opens it into the workspace (it appends to anything already open). If the file has disappeared, it is removed from the list and an error notification `Recent file no longer exists: name` appears.
- Performance log files are not added to the recent list. There is no separate **Clear recent** menu command in the WPF app; the list is rewritten as you open other files.

![Start screen with open options and sample logs button](assets/screenshots/wpf/wpf-start.png)

### Resetting or discarding a session

There is no in-app reset command. Closing and reopening the app keeps the saved session. To start completely fresh, close the app, then delete `%APPDATA%\LumeLite\session.json`; the next start behaves like a first run. Closing individual sources and exiting saves the workspace with those sources removed, while theme, filter, layout, highlight rules, and bookmarks remain until you change or remove them in the UI.

### Temporary files and cleanup

Some formats need a temporary file; all of them live under `%TEMP%` and are cleaned up automatically when no longer needed:

| Pattern | Created for | Cleaned up when |
|---|---|---|
| `mlv2-<guid>.u8` | A UTF-8 copy of UTF-16 (LE/BE) logs, logs with a byte-order mark, and the assembled text of binary formats such as EVTX | The source is closed or the app exits normally |
| `mlv2-relog-<guid>.csv` | The PDH-CSV produced by `relog.exe` when opening a `.blg` file | The performance log is closed, **Load…** replaces the session, or the app exits |

Cleanup is best effort. If the app is terminated abnormally, leftover files with those names can remain in `%TEMP%` and are safe to delete while LumeLite is not running.

Related pages: [Open-and-Manage-Logs](Open-and-Manage-Logs), [Metrics-and-Performance-Data](Metrics-and-Performance-Data), [Bookmarks-and-Highlights](Bookmarks-and-Highlights), [Appearance-and-Layout](Appearance-and-Layout), [Troubleshooting](Troubleshooting).
