# LumeLite TUI Guide

The LumeLite TUI is a full-screen terminal interface for reading, filtering, searching, and exploring logs without leaving the console. It runs on Windows in Windows Terminal (recommended) or a classic console and shares the core engine with WPF: memory-mapped files, the shared filter engine, and parser plugins loaded from `plugins/` next to the executable. It suits servers, remote shells, and keyboard-driven work.

Interface labels are English: the menus read `File`, `Filter`, `Time`, and `Help`, and the panes are `Sources`, `Log`, `Statistics`, and `Timeline`. The demo screenshots show the English UI with German-locale dates and numbers such as `03.08.` and `74.519`; that is expected because the capture machine runs a German Windows locale.

For installation, requirements, Windows Terminal, and the optional Nerd Font for icons, see [Install-TUI](Install-TUI). The release TUI ZIP ships without parser plugins; install them as described on [Install-Plugins](Install-Plugins) and see [Plugin-System](Plugin-System). Without a Nerd Font labels remain readable, but symbols may appear as replacement characters. For the desktop equivalent, see [Workspace-Tour](Workspace-Tour).

```powershell
LumeLite.TUI.exe C:\logs\app.log C:\logs\api.log
```

Without arguments the empty workspace starts; from a checkout, `dotnet run --project TUI -- C:\logs\app.log` works too.

## Workspace tour

![LumeLite TUI with four demo logs, English menu bar and labels for Sources, Log, Statistics, and Timeline](assets/screenshots/tui/tui-workspace.png)

The screen has a menu/header bar, four areas, a status line, and a context-sensitive footer.

- **Header and menus**: clickable `File`, `Filter`, `Time`, and `Help`; `F10` opens the first menu. The right side shows the session summary (`4/4 sources · 74.519/74.519 entries`; numbers use the current culture and follow the Windows locale, so the German-locale screenshot shows `74.519`), active filter segments (for example `Filter "timeout"`, `Level 5/7`, `Time <start>–<end>`, `Sources filtered`), and the focus chip `source: sample-app-universal.log ×`.
- **`Sources`**: title `Sources · <visible>/<total>`. Rows show a color dot, eye or eye-slash icon, file name, and `LIVE` or `off`; a second line, when space allows, shows count and parser. The focused area has an accent border; the selected row is highlighted. Empty state: `No files loaded`, clickable `O  Open files`, `F10 opens the menu.`.
- **`Log`**: title `Log · <filtered> / <total>`; columns `Time`, `Level`, `Source` (hidden when narrow), `Message`. Rows show `HH:mm:ss.fff`, level abbreviations (`CRIT`, `ERROR`, `WARN`, `INFO`, `DEBUG`, `TRACE`, `UNK`), colored source name, and message; entries without timestamp show `(no time)`. Empty state: `No entries yet.`, clickable `O  Open files` and `Load sample logs`, `Recently opened:`, `F10 opens the menu.`. If filters hide everything: `No entries match the current filter.` with the hint `f Filter · Space Level (Stats) · Sources left`.
- **`Statistics`**: shown at 105+ columns; title `Statistics`, or `Statistics · computing…` while computing. Summary rows `Entries`, `Filtered`, `Errors`, `Warnings`, `Time span`, then `LEVEL`, `SOURCES`, `CATEGORIES` (up to five), and `FREQUENT MESSAGES` (up to five frequent messages). Details are below.
- **`Timeline`**: stacked bars for errors, warnings, and normal entries. The title adds `· Selection <start>–<end>` while selecting or `· Filter <start>–<end>` when applied. Axis labels show local start and end as `dd.MM. HH:mm:ss`; `▲` marks the cursor. With no timestamped entries the pane shows `No time data.`.
- **Status line and footer**: the second row from the bottom shows loading/status/activity (`Filtering…`, `Searching…`, `Computing statistics…`) on the left, and search results (`Search "timeout" 1/501`) plus auto-scroll state on the right (`↓ Auto-Scroll active`, `↓ Auto-Scroll paused (G)`, `↓ Auto-Scroll paused · 1,234 new (G)`; the count uses the current culture). The footer lists area hints, then `Tab Pane`, `F1 Help`, and `^Q Quit` (`Ctrl+Q`; help writes `Ctrl+Q`). Labeled footer commands are clickable.

Below 60×12 the TUI shows `Window too small (<width>×<height>). Minimum 60×12, recommended 100×28.` and `Ctrl+Q quits.`. `Sources` appears at 80+ columns, `Statistics` at 105+, and `Timeline` at height 12+; hidden areas are skipped by `Tab` and ignored by `Alt+1`…`Alt+4`.

## First run and loading

1. Start with files, or press `O` to open/add files; menu `F10` → `File` → `Open files …    O`. The `Open log files` dialog allows multiple selection.
2. In the empty log, `O  Open files` is selected; use `↑` / `↓`, `Home` / `End`, and `Enter`, or click a line. An empty focused `Sources` area opens files with `Enter` or `O`. `Load sample logs` loads `sample-*` `.log`/`.json` files from `samples` next to the executable (or upward to `LumeLite.slnx`); if none exist: `No sample logs found.`.
3. `Recently opened:` lists the last five files, newest first; select with arrows and `Enter` or click. They live in TUI-only `%APPDATA%\LumeLite\tui-session.json`, separate from WPF `session.json`. Reopening moves a file to the front; missing paths are skipped at startup, and selecting a file deleted during the session removes it with `File not found: <path>`. The list saves on normal exit; open files, filters, and levels are not restored.

While indexing, a card appears immediately in `Sources` with file name, `Loading …` (loading while total size is unknown) or a percentage, and a progress bar; the log list shows `Loading files …` until entries arrive. The real source replaces the card on success or error; status reports `<file>: <n> entries loaded.`, `already loaded.` for an already open file, or the error. Files in one request load sequentially; add more with `O` at any time.

## Moving between areas

Initial focus is `Log`. `Tab` cycles visible areas `Sources` → `Log` → `Statistics` → `Timeline` → `Sources`; `Shift+Tab` reverses. `Alt+1`…`Alt+4` focus `Sources`, `Log`, `Statistics`, and `Timeline` directly when visible. Clicking an area focuses it.

```mermaid
stateDiagram-v2
    state "Sources (Alt+1)" as Sources
    state "Log (Alt+2)" as Logs
    state "Statistics (Alt+3)" as Stats
    state "Timeline (Alt+4)" as Timeline
    [*] --> Logs
    Sources --> Logs: Tab
    Logs --> Stats: Tab
    Stats --> Timeline: Tab
    Timeline --> Sources: Tab
    Sources --> Timeline: Shift+Tab
    Timeline --> Stats: Shift+Tab
    Stats --> Logs: Shift+Tab
    Logs --> Sources: Shift+Tab
```

## Working with sources

| Keys in `Sources` | Action |
|---|---|
| `↑` / `↓`, `Home` / `End` | Select source |
| `Space` | Toggle visibility (`Visible`); reports `<source>: visible.` / `<source>: hidden.` |
| `Enter` | Show only this source (`Only this`) or all again (`Only <source> visible.` / `All sources visible.`) |
| `F` | Set or clear source focus (`Focus` / `Focus off`) |
| `L` | Toggle file live mode (`Live`); reports `<source>: live mode on.` / `<source>: live mode off.` |
| `Del` or `Backspace` | Close source (`Close`); reports `<source> closed.` |
| `Esc` | Clear source focus |

- Hiding removes a source's rows and clears its focus; a hidden source cannot be focused (`<source> is hidden and cannot be focused.`).
- **Source focus** never filters rows: other sources' lines remain but are dimmed, and counts stay unchanged. The header shows clickable `source: <name> ×` (`Focus: <name>.`; clearing: `Source focus cleared.`). Clear it with `Esc` in `Sources`, `Log`, or `Statistics`, by clicking the chip, or via `F10` → `Filter` → `Clear source focus`. Elsewhere `f` still edits the text filter; in the timeline `Esc` handles an open selection first. On the timeline, the focused share stays opaque at the bottom while the rest dims.
- **Live mode** reads appended lines from text files in batches; binary formats are not watched, and truncation or rotation is not handled specially.
- **Closing** removes the source, releases its mapped file, drops its hidden/focus state and pending timeline selection, and resets auto-scroll to the tail. Reopen with `O`.

![Source focus with header chip, dimmed other sources, and active text filter in the English UI](assets/screenshots/tui/tui-focus.png)

Focus is on `sample-app-universal.log`; the text filter `timeout` is still active (truncated in the header), showing that focus and filtering are independent.

## Log list and detail view

In `Log`, `↑` / `↓` move one line, `PgUp` / `PgDn` one page, `Home` / `End` jump to start/end, and `G` jumps to the end and enables auto-scroll. `Enter` or double-click opens the detail view. `/` searches; `n` / `N` jump to the next/previous match. `f` edits the text filter. `Esc` clears source focus first, otherwise the search.

Scrolling up (arrows, `PgUp`, `Home`, timeline jump, search) pauses auto-scroll. The right hint shows `↓ Auto-Scroll paused (G)`, or `↓ Auto-Scroll paused · <n> new (G)` when live entries arrive; `G`, `End`, or clicking it jumps to the newest entry and resumes (`↓ Auto-Scroll active`). Applying a filter while paused keeps the selection near the old entry; while following, it selects the newest filtered entry.

The detail overlay is titled `Detail · <file>:<line>`. It shows `Time` (`yyyy-MM-dd HH:mm:ss.fff` or `(no time)`), `Level`, `Source` (`file:line`), and, when present, `Category`, `Process`, and `Thread`, then `MESSAGE` (message) and `RAW LINE` (raw line); empty message or raw line values show `(empty)`. Scroll with arrows, `PgUp` / `PgDn`, `Home` / `End`, or the wheel; close with `Esc`, `Enter`, `q`, `×`, or the footer line.

![Detail overlay for one log entry with English field labels, message, and raw line](assets/screenshots/tui/tui-detail.png)

The TUI shows only the selected entry; see [Details-and-Neighbors](Details-and-Neighbors) for the larger workflow.

## Search and text filtering

### Search (`/`, `n`, `N`)

`/` opens the command line with `Search:` (prefilled). `Enter` runs it, `Esc` cancels; editing supports `←` / `→`, `Home` / `End`, `Backspace` / `Delete`, and `Ctrl+U`.

Search is a case-insensitive literal substring search in **messages of the currently filtered rows**. It does not shorten the list or change counts; matches are highlighted, the first match is selected, and auto-scroll pauses. The right status shows `Search "timeout" 1/501`, `Search "timeout" 0 matches`, or `Search running: "timeout"` while it runs. Each occurrence counts separately; `n` / `N` cycle with wrap-around. Clicking the search hint reopens it. When filters change, the search reruns over the new rows. `F10` → `Filter` → `Clear search` clears the search only. Above 100,000 occurrences the total stays accurate, but navigation stops at the first 100,000 collected matches.

![Search for timeout showing 1 of 501 matches highlighted, auto-scroll paused, with English status labels](assets/screenshots/tui/tui-search.png)

The list still contains all 74,519 entries; search found 501 occurrences in messages.

### Text filter (`f`)

Outside `Sources`, `f` or `F10` → `Filter` → `Edit filter …  f` opens `Filter:` (prefilled). `Enter` applies, `Esc` cancels. A leading `!` excludes matches, for example `!timeout`. Matching is a case-insensitive substring over raw line, message, and category, not a regular expression. Applying reports `Filter: <text>`; clearing reports `Filter cleared.`.

The filter updates the list, filtered counts, timeline, and `Filtered`. It combines with levels, hidden sources, and the time range in one pass. `F10` → `Filter` → `Clear all filters` clears text filter, levels, source visibility, source focus, and time filter.

![Text filter timeout showing 501 of 74519 entries and a filtered timeline in the English UI](assets/screenshots/tui/tui-filter.png)

The header shows `501/74.519 entries · Filter "timeout"`, while statistics still describe all loaded entries except `Filtered 501`. See [Filter-and-Search](Filter-and-Search).

## Levels and statistics

In `Statistics`, `↑` / `↓` select a level in this order: `Critical`, `Error`, `Warning`, `Info`, `Debug`, `Trace`, `Unknown`. `Space` or `Enter` toggles it; clicking a row selects and toggles immediately. `PgUp` / `PgDn` scroll, `Home` / `End` jump, and `Esc` clears source focus. Visible levels show an eye icon and bar; hidden levels show an eye-slash, dimmed text, and no bar. The last visible level cannot be hidden. Hidden levels leave the log and timeline, and the header shows `Level <visible>/7`.

| Row | Meaning |
|---|---|
| `Entries` / `Filtered` | All loaded entries / entries passing all filters |
| `Errors` / `Warnings` | Critical plus Error / Warning entries |
| `Time span` | Span from first to last timestamp, e.g. `5h 43m`; `—` if unavailable |
| `LEVEL` | Per-level count, bar, and visibility toggle |
| `SOURCES` | Per source: count and `· <n> E · <n> W` when errors/warnings exist |
| `CATEGORIES` | Up to five most common categories |
| `FREQUENT MESSAGES` | Up to five most common normalized error messages |

Statistics describe all loaded entries and sources, not the filtered result; only `Filtered` reflects filtering. Placeholders: `Calculating statistics…` and `No data yet.`. Statistics refresh after loads, closes, and live appends. See [Statistics](Statistics).

## Timeline

In `Timeline`, the cursor starts at the newest bucket. `←` / `→` move one bucket and jump to the first entry at or after its start; `Shift+←` / `Shift+→` select a range. `Home` / `End` jump to the first/last bucket (`Shift` extends the selection). `Enter` applies the selection and reports `Time filter: <start>–<end>`, or `No time range selected.` without one. `Esc` first discards an open selection (`Time selection discarded.`), otherwise clears source focus, otherwise clears the time filter (`Time filter cleared.`). Clicking bars jumps to that time; `Shift`+click selects a range; the wheel moves the cursor one bucket. One active range is kept; a new selection replaces it.

The title shows `Timeline · Selection <start>–<end>` with a visible selection frame, or `Timeline · Filter <start>–<end>` once applied. Time, text filter, levels, and source visibility combine; entries outside the time filter remain as dimmed timeline periphery, and with source focus the focused share stays opaque at the bottom. Entries without timestamps always pass the time filter.

![Timeline selection from 12:00 to 13:35 with active text filter in the English UI](assets/screenshots/tui/tui-timeline.png)

Here an open selection (`Selection 12:00:00–13:35:00`) and text filter `timeout` are both active, and source focus was just cleared (`Source focus cleared.`). See [Timeline](Timeline).

## Help and menus

![Help overlay listing English key bindings](assets/screenshots/tui/tui-help.png)

`F1` or `?` opens the scrollable overlay `Help and key bindings` with sections `GENERAL`, `EMPTY STATE`, `SOURCES`, `LOG`, `STATISTICS`, `TIMELINE`, and `MOUSE`. The general section lists `Tab / Shift+Tab — Switch pane`, `Alt+1 … Alt+4 — Sources, Log, Statistics, Timeline`, `F10 — Open menu`, `F1 or ? — This help`, `O — Open or add files`, and `Ctrl+Q — Quit application`; key labels elsewhere use `Del`, `Space`, `End`, `Click`, `Double-click`, `Mouse wheel`, `Focus chip`, and `Footer`. Scroll with arrows, `PgUp` / `PgDn`, `Home` / `End`, or the wheel; close with `Esc`, `Enter`, `q`, `×`, or the footer line.

`F10` opens `File` (open files, load sample logs, quit), `Filter` (edit filter/search, clear source focus, search, time filter, or all filters), `Time` (apply or discard selection), and `Help` (help, release/capture mouse). In a menu, `↑` / `↓` move, `←` / `→` switch menus, `Enter` runs, and `Esc` or `F10` closes. While a menu/overlay is open or search/filter text is being typed, other shortcuts do not fire.

## Keyboard reference

Letter shortcuts shown uppercase also work lowercase; `n` / `N` differ by `Shift`. Full cross-app list: [Reference-Keyboard-Shortcuts](Reference-Keyboard-Shortcuts).

| Area | Keys | Action |
|---|---|---|
| General | `Tab` / `Shift+Tab`, `Alt+1`…`Alt+4` | Cycle visible areas / focus Sources, Log, Statistics, Timeline |
| General | `F10`, `F1` or `?`, `O`, `M`, `Ctrl+Q` | Menu, help, open files, release mouse, quit |
| Input | `←` `→` `Home` `End`, `Backspace` `Delete`, `Ctrl+U`, `Enter`, `Esc` | Edit, clear, apply, or cancel |
| Empty log / sources | `↑` `↓` `Home` `End`, `Enter`; `O` | Select and run action; open files |
| Sources | `↑` `↓`, `Home` `End`, `Space`, `Enter` | Select; toggle visibility; show only/all |
| Sources | `F`, `L`, `Del`/`Backspace`, `Esc` | Focus; live mode; close; clear focus |
| Log | `↑` `↓`, `PgUp` `PgDn`, `Home` `End`, `G` | Navigate; `G` ends and resumes auto-scroll |
| Log | `Enter`, `/`, `n`/`N`, `f`, `Esc` | Detail; search; matches; filter; clear focus/search |
| Statistics | `↑` `↓`, `Space`/`Enter`, `PgUp` `PgDn`, `Home` `End`, `Esc` | Select/toggle level; scroll; clear focus |
| Timeline | `←` `→`, `Home` `End`, `Shift`+arrows/`Home`/`End` | Move cursor and jump; select range |
| Timeline | `Enter`, `Esc` | Apply selection; discard, clear focus, or clear time filter |
| Overlays | arrows, `PgUp` `PgDn`, `Home` `End`; `Esc` `Enter` `q` | Scroll; close |

## Mouse behavior

A click focuses an area and selects a line or source. Clicking a source's eye icon toggles visibility and `LIVE`/`off` toggles live mode; the focus chip clears source focus; empty-state lines run their action; statistics level rows toggle; double-clicking a log line opens detail. Clicking timeline bars jumps to that time; `Shift`+click selects a range. `×` closes the menu, detail, or help overlay. The wheel scrolls under the pointer (log 3 lines, sources 1 row, statistics 3 lines, timeline 1 bucket, overlays 3 lines). Footer commands and the search and auto-scroll hints are clickable.

While mouse reporting is active, dragging does not select terminal text. Use `Shift`+drag in Windows Terminal, or press `M` to release the mouse: the status shows `Mouse released: select terminal text with the mouse · M captures it again`. Press `M` again or use `F10` → `Help` → `Release / capture mouse` to re-enable; keyboard navigation still works.

## Live mode, auto-scroll, and sessions

File live mode (`L`) and auto-scroll are independent. Live mode adds appended lines to an existing text source; active filters and statistics update after a short debounce. Auto-scroll only controls whether the view follows the newest entry; scrolling up pauses it, new live entries increase the counter in `↓ Auto-Scroll paused · <n> new (G)`, and `G`, `End`, or clicking the hint resumes. Shared concepts: [Live-Mode-and-Sessions](Live-Mode-and-Sessions).

The TUI stores only the last five recent files in `%APPDATA%\LumeLite\tui-session.json`. It never writes WPF `session.json`; save errors are ignored.

## Differences and limitations compared with WPF

The TUI shares store, filters, parsers, and reading workflow, but it is not a full replacement for every WPF panel, verified against the TUI source:

| Capability | TUI behavior |
|---|---|
| Analyzer findings | None; use WPF or `Get-LogAnalysis` in the [PowerShell Guide](PowerShell-Guide). |
| Highlight rules, bookmarks, triggers | Not available; only temporary search highlighting. |
| Export (CSV, TXT, HTML) | None; use WPF or `Export-Log` in the [PowerShell Guide](PowerShell-Guide). |
| Metrics (PDH-CSV, `.blg`, recorder plugins) | No metrics overlay or metric sources; CSV opens as a log. Use WPF. |
| Detail view | Selected entry only; no neighbor view. |
| Search and text filter | Literal case-insensitive substring only; no regex; text filter supports leading `!` only. |
| Timeline | One active range; no zoom or overview strip. |
| Plugins | Parser plugins work; plugin toolbar and metric plugins are not shown. |
| Session | Only recent files; open files and filter state are not restored. |
| Appearance and layout | Fixed dark palette, no theme/column settings; panes hide when narrow; minimum 60×12. |

Supported formats are documented on [Supported-Formats](Supported-Formats); see [Troubleshooting](Troubleshooting) for help.
