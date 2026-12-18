# Keyboard and Mouse Reference

This page collects the keyboard shortcuts and mouse gestures for the WPF app and the TUI. Every shortcut listed here is implemented in the application; keys that are not listed are either standard Windows/terminal behavior (arrow keys in lists, text editing in text boxes) or not bound. For feature explanations, follow the links to the individual guides.

## WPF keyboard shortcuts

### Open, find, and filter

| Shortcut | Action |
|---|---|
| `Ctrl+O` | **Load Log Files** – choose files to replace the current session (asks for confirmation if files are open) |
| `Ctrl+Shift+O` | **Add Log Files** – append files to the current session |
| `Ctrl+F` | Open the find bar and focus the search box. Pressing it while the bar is open keeps it open and refocuses/selects the query. |
| `Ctrl+L` | Focus the **Filter logs…** box in the toolbar and select its current text |
| `F3` | Jump to the next search match |
| `Shift+F3` | Jump to the previous search match |
| `Esc` | If a flyout panel is open, close the flyout. Otherwise clear **source focus**. While a text box has focus, `Esc` only closes an open flyout; otherwise the text box handles it. |

### Rows, details, clipboard, and bookmarks

| Shortcut | Action |
|---|---|
| `Enter` | Show details for the selected row when the log list has keyboard focus |
| `Ctrl+C` | Copy the raw lines of the selected entries (when focus is not inside a text box; text boxes keep their normal copy behavior) |
| `Ctrl+Shift+C` | Copy the messages of the selected entries |
| `Ctrl+B` | Add or remove bookmarks for the selected entries |

Notes:

- The log list uses extended selection: click selects one row, `Ctrl`+click adds/removes individual rows, and `Shift`+click selects a range.
- When several rows are selected, the bulk bar above the list offers **Copy**, **Export**, **Bookmark**, and **Clear selection** buttons. Without a multi-row selection, export and copy actions use the current row.
- Right-clicking a row selects it under the cursor and opens the context menu (Copy message, Copy raw line, Copy as JSON, Toggle bookmark, Focus/Hide source, Filter/Exclude category, Focus ±30 s around entry, Show details).
- Clipboard shortcuts are ignored while a text box is focused so that `Ctrl+C` copies selected text instead.

The search and filter shortcuts are described in [Filter and Search](Filter-and-Search); row actions and details are covered in [Details and Neighbors](Details-and-Neighbors) and [Bookmarks and Highlights](Bookmarks-and-Highlights).

### Menu paths without dedicated shortcuts

These commands are available from the menu bar or toolbar rather than through a key binding:

| Where | Command |
|---|---|
| **File** menu | Load Log Files…, Add Log Files…, **Export → CSV / TXT / HTML**, Exit |
| **View** menu | **Find Bar**, **Panels** (show/hide Log Sources, Analysis, Detail, Timeline), **Light Theme**, **Dark Theme** |
| **Tools** menu | Highlight Rules (switches the right panel to the Rules tab) |
| **Help** menu | About (shows version and tagline) |
| Toolbar | **Load…**, **+ Add**, **Export**, filter box and **✕**, **Severity** presets/levels, **Find**, plugin buttons such as **Record** / **Stop**, **Dark** / **Light** theme button |
| Right panel tabs | **Statistics**, **Rules**, **Analysis** |
| Panel headers | Pin/auto-hide and close buttons; edge tabs re-open auto-hidden panels as flyouts |
| Detail header | **Copy**, **Bookmark**, **Filter** menu, previous/next error buttons |

## WPF mouse and gesture essentials

### Workspace

| Gesture | Effect |
|---|---|
| Drag files into the window | Open the dropped files and add them to the current session |
| Click a log row | Select it; the detail panel shows its parsed fields, raw line, and ±30 s neighbors |
| Double-click a log row | Open the details view for the row |
| Right-click a log row | Select the row under the cursor and open its context menu |
| Click a source card | Toggle source focus for that source (other sources are dimmed, not hidden) |
| Click the colored dot on a source card | Show or hide that source |
| Click a source card's live toggle, or the global `LIVE OFF` / `LIVE ON` switch | Toggle live tailing for one source, or for all open files |
| Click the `✕` on a source card | Close the source |
| Drag a panel splitter (or the timeline height divider) | Resize the sources, analysis, detail, or timeline panel |
| Click the pin/close buttons in a panel header | Auto-hide the panel to an edge tab, or close it (reopen via **View → Panels**) |
| Click a metric legend chip above the timeline | Show or hide that metric curve |

### Timeline

| Gesture | Effect |
|---|---|
| Mouse wheel over the chart | Zoom in or out around the pointer; the timestamp under the cursor stays anchored |
| `Shift` + mouse wheel | Pan the visible time window left or right |
| Drag with the middle mouse button | Pan the visible time window |
| Left-drag across the plot | Select a time range and apply it as a time filter |
| `Shift` + left-drag across the plot | Add another time range (multiple ranges combine) |
| Click or drag in the overview strip at the top of the chart | Move the visible window so it is centered on that position |
| Double-click the chart | **Fit** – zoom out to the full time span |
| Right-click the chart | Clear all time ranges |
| Header buttons | Resolution selector (`Auto`, `1 s`, `10 s`, `1 min`, `5 min`, `1 h`), `-` / `+` zoom, **Fit**, **Clear** |

See [Timeline](Timeline) for how zoom, selection, and filters interact.

## TUI keyboard shortcuts

> **Language note:** The TUI's menus, status messages, and inline help are currently in German. The key bindings below are verified against the TUI source and the in-app help (`F1` or `?`).

### General

| Key | Action |
|---|---|
| `Tab` / `Shift+Tab` | Switch to the next / previous area (Sources, Log, Statistics, Timeline; only visible areas are included) |
| `Alt+1` .. `Alt+4` | Focus Sources, Log, Statistics, or Timeline directly |
| `F10` | Open the menu |
| `F1` or `?` | Open the in-app help |
| `O` | Open the file dialog (open or add files) |
| `/` | Search in the filtered lines |
| `f` | Edit the text filter (not in Sources; there `f` toggles source focus). A leading `!` excludes the term. |
| `M` | Release mouse reporting so the terminal can select text, or re-enable it |
| `Ctrl+Q` | Quit (saves the recent-files list) |
| `Up` / `Down`, `Enter` | In the menu: select an item and run it |
| `Left` / `Right`, `Esc` / `F10` | In the menu: switch between menus (Datei, Filter, Zeit, Hilfe), or close the menu |

### Empty state

| Key | Action |
|---|---|
| `Up` / `Down`, `Home` / `End` | In the empty log, move the highlight across the clickable actions |
| `Enter` | Run the highlighted action (open files, load sample logs, or open a recent file) |
| `Enter` or `O` | In an empty Sources panel, open the file dialog |

### Sources area

| Key | Action |
|---|---|
| `Up` / `Down`, `Home` / `End` | Select a source |
| `Space` | Show or hide the selected source |
| `Enter` | Show only this source; press again to show all sources |
| `F` | Set or clear source focus for the selected source |
| `L` | Toggle file live mode for the selected source |
| `Delete` or `Backspace` | Close the selected source |
| `Esc` | Clear source focus |

### Log area

| Key | Action |
|---|---|
| `Up` / `Down`, `PgUp` / `PgDn` | Move by one row or one page |
| `Home` / `End` | Jump to the start or end |
| `G` | Jump to the end and enable auto-scroll |
| `Enter` | Open the full line in the detail overlay |
| `/` | Search in the filtered lines |
| `n` / `N` | Next / previous search match |
| `f` | Edit the text filter |
| `Esc` | Clear source focus first; if none is active, clear the search |

### Statistics area

| Key | Action |
|---|---|
| `Up` / `Down` | Select a level |
| `Space` or `Enter` | Show or hide the selected level |
| `PgUp` / `PgDn` | Scroll the statistics panel |
| `Home` / `End` | Scroll to the top or bottom |
| `Esc` | Clear source focus |

### Timeline area

| Key | Action |
|---|---|
| `Left` / `Right` | Move the time cursor and jump to that time |
| `Shift+Left` / `Shift+Right` | Select or extend a time range |
| `Home` / `End` | Jump to the first or last bucket (`Shift` extends the selection) |
| `Enter` | Apply the selected time range as a filter |
| `Esc` | Discard a pending selection first; otherwise clear source focus; otherwise clear the active time filter |

### Search, filter, detail, and help overlays

While typing in the search or filter input line:

| Key | Action |
|---|---|
| `Enter` | Apply the search or filter |
| `Esc` | Cancel input |
| `Left` / `Right`, `Home` / `End` | Move the text cursor |
| `Backspace` / `Delete` | Delete a character |
| `Ctrl+U` | Clear the whole input line |

In the detail or help overlay:

| Key | Action |
|---|---|
| `Esc`, `Enter`, `q`, or click the footer / `✕` | Close the overlay |
| `Up` / `Down` | Scroll one line |
| `PgUp` / `PgDn` | Scroll one page |
| `Home` / `End` | Jump to the start or end |
| Mouse wheel | Scroll three lines |

### TUI mouse

| Gesture | Effect |
|---|---|
| Click | Focus an area and select a line or source |
| Double-click a log line | Open the detail view |
| Mouse wheel | Scroll the area under the pointer |
| Click a source's visibility or live symbol | Show/hide or toggle live mode |
| Click the focus chip in the header | Clear source focus |
| Click an empty-state line | Open files, load samples, or open a recent file |
| Click a level in the statistics | Show or hide that level |
| Click the timeline bars | Jump to that time |
| `Shift` + click the timeline | Select a time range |
| Click labeled footer commands, the `✕` on overlays, or menu items | Run the command / close the overlay |
| `Shift` + drag in Windows Terminal | Select terminal text while LumeLite captures the mouse |
| `M` | Release/re-enable mouse capture so normal terminal selection works |

## TUI vs. WPF: shortcut differences that matter

| Task | WPF | TUI |
|---|---|---|
| Open files | `Ctrl+O` (replace), `Ctrl+Shift+O` (add) | `O` opens the file dialog and adds files |
| Find in log | `Ctrl+F`, `F3` / `Shift+F3` | `/`, `n` / `N` |
| Text filter | `Ctrl+L` focuses the always-visible filter box | `f` opens the filter input line |
| Source focus | Click the source card; `Esc` clears | Select source and press `F`; `Esc` clears |
| Time range | Drag on timeline applies immediately | `Shift+arrows` or `Shift+click`, then `Enter` applies |
| Detail view | Click row or `Enter`/double-click; details stay in the docked panel | `Enter` or double-click opens a full-screen overlay; close with `Esc`, `Enter`, `q`, or click |
| Clipboard and bookmarks | `Ctrl+C`, `Ctrl+Shift+C`, `Ctrl+B` | Terminal handles text selection; use `M` if mouse capture blocks it |

For complete behavior descriptions, see the [TUI Guide](TUI-Guide), [Workspace Tour](Workspace-Tour), [Details and Neighbors](Details-and-Neighbors), and [Export](Export).
