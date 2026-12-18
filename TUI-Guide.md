# LumeLite TUI Guide

The LumeLite TUI is a full-screen terminal interface for reading, filtering, searching, and exploring logs without leaving the console. It runs on Windows in Windows Terminal (recommended) or a classic console and shares the core engine with WPF: memory-mapped files, the shared filter engine, and parser plugins loaded from `plugins/` next to the executable. It suits servers, remote shells, and keyboard-driven work.

Interface labels are currently German. Exact German labels appear in backticks (`Quellen`, `Protokoll`, `Statistik`, `Zeitachse`) with English explanations. Screenshots likewise show the German UI and localized dates and numbers such as `03.08.2026` and `74.519`; that is expected.

For installation, requirements, Windows Terminal, and the optional Nerd Font for icons, see [Install-TUI](Install-TUI). The release TUI ZIP ships without parser plugins; install them as described on [Install-Plugins](Install-Plugins) and see [Plugin-System](Plugin-System). Without a Nerd Font labels remain readable, but symbols may appear as replacement characters. For the desktop equivalent, see [Workspace-Tour](Workspace-Tour).

```powershell
LumeLite.TUI.exe C:\logs\app.log C:\logs\api.log
```

Without arguments the empty workspace starts; from a checkout, `dotnet run --project TUI -- C:\logs\app.log` works too.

## Workspace tour

![LumeLite TUI with four demo logs, sources, log list, statistics, and timeline](assets/screenshots/tui/tui-workspace.png)

The screen has a menu/header bar, four areas, a status line, and a context-sensitive footer.

- **Header and menus**: clickable `Datei` (File), `Filter`, `Zeit` (Time), `Hilfe` (Help); `F10` opens the first menu. The right side shows the session summary (`4/4 Quellen · 74.519/74.519 Einträge`; numbers use current culture), filter segments (`Filter "timeout"`, `Level 5/7`, `Zeit …`, `Quellen gefiltert`), and the focus chip `source: sample-app-universal.log ×`.
- **`Quellen` (Sources)**: title `Quellen · <visible>/<total>`. Rows show a color dot, eye or eye-slash icon, file name, and `LIVE` or `aus` (off); a second line, when space allows, shows count and parser. The focused area has an accent border; the selected row is highlighted. Empty state: `Keine Dateien geladen` (no files loaded), clickable `O  Dateien öffnen`, `F10 öffnet das Menü.`.
- **`Protokoll` (Log list)**: title `Protokoll · <filtered> / <total>`; columns `Zeit` (time), `Level`, `Quelle` (source, hidden when narrow), `Nachricht` (message). Rows show `HH:mm:ss.fff`, level abbreviations (`CRIT`, `ERROR`, `WARN`, `INFO`, `DEBUG`, `TRACE`, `UNK`), colored source name, and message; entries without timestamp show `(keine Zeit)`. Empty state: `Noch keine Einträge.` (no entries yet), clickable `O  Dateien öffnen` and `Beispiellogs laden` (load sample logs), `Zuletzt geöffnet:` (recently opened), `F10 öffnet das Menü.`. If filters hide everything: `Keine Einträge für den aktuellen Filter.`.
- **`Statistik` (Statistics)**: shown at 105+ columns; title `Statistik`, or `Statistik · rechnet …` while computing. Summary rows `Einträge` (entries), `Gefiltert` (filtered), `Fehler` (errors), `Warnungen` (warnings), `Zeitraum` (span), then `LEVEL`, `QUELLEN` (sources), `KATEGORIEN` (up to five), and `HÄUFIGE MELDUNGEN` (up to five frequent messages). Details are below.
- **`Zeitachse` (Timeline)**: stacked bars for errors, warnings, and normal entries. The title adds `· Auswahl <start>–<end>` while selecting or `· Filter <start>–<end>` when applied. Axis labels show local start and end as `dd.MM. HH:mm:ss`; `▲` marks the cursor.
- **Status line and footer**: the second row from the bottom shows loading/status/activity (`Filter läuft …`) on the left, and search results (`Suche "timeout" 1/501`) plus auto-scroll state on the right (`↓ Auto-Scroll aktiv`, `↓ Auto-Scroll pausiert (G)`, `↓ Auto-Scroll pausiert · 1.234 neu (G)`). The footer lists area hints, then `Tab Bereich`, `F1 Hilfe`, and `^Q Beenden` (`Ctrl+Q`; help writes `Strg+Q`). Labeled footer commands are clickable.

Below 60×12 the TUI shows `Fenster zu klein (<width>×<height>). Mindestens 60×12, empfohlen 100×28.` and `Strg+Q beendet.`. `Quellen` appears at 80+ columns, `Statistik` at 105+, and `Zeitachse` at height 12+; hidden areas are skipped by `Tab` and ignored by `Alt+1`…`Alt+4`.

## First run and loading

1. Start with files, or press `O` to open/add files; menu `F10` → `Datei` → `Dateien öffnen …    O`. The `Logdateien öffnen` dialog allows multiple selection.
2. In the empty log, `O  Dateien öffnen` is selected; use `↑` / `↓`, `Home` / `End`, and `Enter`, or click a line. An empty focused `Quellen` area opens files with `Enter` or `O`. `Beispiellogs laden` loads `sample-*` `.log`/`.json` files from `samples` next to the executable (or upward to `LumeLite.slnx`); if none exist: `Keine Beispiellogs gefunden.`.
3. `Zuletzt geöffnet:` lists the last five files, newest first; select with arrows and `Enter` or click. They live in TUI-only `%APPDATA%\LumeLite\tui-session.json`, separate from WPF `session.json`. Reopening moves a file to the front; missing paths are skipped at startup, and selecting a file deleted during the session removes it with `Datei nicht gefunden: <path>` (file not found). The list saves on normal exit; open files, filters, and levels are not restored.

While indexing, a card appears immediately in `Quellen` with file name, `Lädt …` (loading while total size is unknown) or a percentage, and a progress bar. The real source replaces it on success or error; status reports `<file>: <n> Einträge geladen.`, `bereits geladen.` for an already open file, or the error. Files in one request load sequentially; add more with `O` at any time.

## Moving between areas

Initial focus is `Protokoll`. `Tab` cycles visible areas `Quellen` → `Protokoll` → `Statistik` → `Zeitachse` → `Quellen`; `Shift+Tab` reverses. `Alt+1`…`Alt+4` focus `Quellen`, `Protokoll`, `Statistik`, and `Zeitachse` directly when visible. Clicking an area focuses it.

```mermaid
stateDiagram-v2
    state "Quellen (Alt+1)" as Sources
    state "Protokoll (Alt+2)" as Logs
    state "Statistik (Alt+3)" as Stats
    state "Zeitachse (Alt+4)" as Timeline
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

| Keys in `Quellen` | Action |
|---|---|
| `↑` / `↓`, `Home` / `End` | Select source |
| `Space` | Toggle visibility (`Sichtbar`); reports `sichtbar.` / `ausgeblendet.` |
| `Enter` | Show only this source (`Nur diese`) or all again (`Nur <name> sichtbar.` / `Alle Quellen sichtbar.`) |
| `F` | Set or clear source focus (`Fokus` / `Fokus aus`) |
| `L` | Toggle file live mode (`Live`); reports `Live-Modus an.` / `aus.` |
| `Del` or `Backspace` | Close source (`Schließen`); reports `<name> geschlossen.` |
| `Esc` | Clear source focus |

- Hiding removes a source's rows and clears its focus; a hidden source cannot be focused (`<name> ist ausgeblendet und kann nicht fokussiert werden.`).
- **Source focus** never filters rows: other sources' lines remain but are dimmed, and counts stay unchanged. The header shows clickable `source: <name> ×` (`Fokus: <name>.`; clearing: `Quellenfokus aufgehoben.`). Clear it with `Esc` in `Quellen`, `Protokoll`, or `Statistik`, by clicking the chip, or via `F10` → `Filter` → `Quellenfokus aufheben`. Elsewhere `f` still edits the text filter; in the timeline `Esc` handles an open selection first. On the timeline, the focused share stays opaque at the bottom while the rest dims.
- **Live mode** reads appended lines from text files in batches; binary formats are not watched, and truncation or rotation is not handled specially.
- **Closing** removes the source, releases its mapped file, drops its hidden/focus state and pending timeline selection, and resets auto-scroll to the tail. Reopen with `O`.

![Source focus with header chip, dimmed other sources, and active text filter](assets/screenshots/tui/tui-focus.png)

Focus is on `sample-app-universal.log`; the text filter `timeout` is still active (truncated in the header), showing that focus and filtering are independent.

## Log list and detail view

In `Protokoll`, `↑` / `↓` move one line, `PgUp` / `PgDn` one page, `Home` / `End` jump to start/end, and `G` jumps to the end and enables auto-scroll. `Enter` or double-click opens the detail view. `/` searches; `n` / `N` jump to the next/previous match. `f` edits the text filter. `Esc` clears source focus first, otherwise the search.

Scrolling up (arrows, `PgUp`, `Home`, timeline jump, search) pauses auto-scroll. The right hint shows `↓ Auto-Scroll pausiert (G)`, or `↓ Auto-Scroll pausiert · <n> neu (G)` when live entries arrive; `G`, `End`, or clicking it jumps to the newest entry and resumes (`↓ Auto-Scroll aktiv`). Applying a filter while paused keeps the selection near the old entry; while following, it selects the newest filtered entry.

The detail overlay is titled `Detail · <file>:<line>`. It shows `Zeit` (`yyyy-MM-dd HH:mm:ss.fff` or `(keine Zeit)`), `Level`, `Quelle` (`file:line`), and, when present, `Kategorie`, `Prozess`, and `Thread`, then `MELDUNG` (message) and `ROHZEILE` (raw line). Scroll with arrows, `PgUp` / `PgDn`, `Home` / `End`, or the wheel; close with `Esc`, `Enter`, `q`, `×`, or the footer line.

![Detail overlay for one log entry with message and raw line](assets/screenshots/tui/tui-detail.png)

The TUI shows only the selected entry; see [Details-and-Neighbors](Details-and-Neighbors) for the larger workflow.

## Search and text filtering

### Search (`/`, `n`, `N`)

`/` opens the command line with `Suche:` (prefilled). `Enter` runs it, `Esc` cancels; editing supports `←` / `→`, `Home` / `End`, `Backspace` / `Delete`, and `Ctrl+U`.

Search is a case-insensitive literal substring search in **messages of the currently filtered rows**. It does not shorten the list or change counts; matches are highlighted, the first match is selected, and auto-scroll pauses. The right status shows `Suche "timeout" 1/501` or `0 Treffer`. Each occurrence counts separately; `n` / `N` cycle with wrap-around. Clicking the search hint reopens it. When filters change, the search reruns over the new rows. `F10` → `Filter` → `Suche löschen` clears the search only. Above 100,000 occurrences the total stays accurate, but navigation stops at the first 100,000 collected matches.

![Search for timeout showing 1 of 501 matches highlighted, auto-scroll paused](assets/screenshots/tui/tui-search.png)

The list still contains all 74,519 entries; search found 501 occurrences in messages.

### Text filter (`f`)

Outside `Quellen`, `f` or `F10` → `Filter` → `Filter bearbeiten …  f` opens `Filter:` (prefilled). `Enter` applies, `Esc` cancels. A leading `!` excludes matches, for example `!timeout`. Matching is a case-insensitive substring over raw line, message, and category, not a regular expression. Applying reports `Filter: <text>`; clearing reports `Filter gelöscht.`.

The filter updates the list, filtered counts, timeline, and `Gefiltert`. It combines with levels, hidden sources, and the time range in one pass. `F10` → `Filter` → `Alle Filter löschen` clears text filter, levels, source visibility, source focus, and time filter.

![Text filter timeout showing 501 of 74519 entries and a filtered timeline](assets/screenshots/tui/tui-filter.png)

The header reads `501/74.519 Einträge · Filter "timeout"`, while statistics still describe all loaded entries except `Gefiltert 501`. See [Filter-and-Search](Filter-and-Search).

## Levels and statistics

In `Statistik`, `↑` / `↓` select a level in this order: `Critical`, `Error`, `Warning`, `Info`, `Debug`, `Trace`, `Unknown`. `Space` or `Enter` toggles it; clicking a row selects and toggles immediately. `PgUp` / `PgDn` scroll, `Home` / `End` jump, and `Esc` clears source focus. Visible levels show an eye icon and bar; hidden levels show an eye-slash, dimmed text, and no bar. The last visible level cannot be hidden. Hidden levels leave the log and timeline, and the header shows `Level <visible>/7`.

| Row | Meaning |
|---|---|
| `Einträge` / `Gefiltert` | All loaded entries / entries passing all filters |
| `Fehler` / `Warnungen` | Critical plus Error / Warning entries |
| `Zeitraum` | Span from first to last timestamp, e.g. `5h 43m`; `—` if unavailable |
| `LEVEL` | Per-level count, bar, and visibility toggle |
| `QUELLEN` | Per source: count and `· <n> E · <n> W` when errors/warnings exist |
| `KATEGORIEN` | Up to five most common categories |
| `HÄUFIGE MELDUNGEN` | Up to five most common normalized error messages |

Statistics describe all loaded entries and sources, not the filtered result; only `Gefiltert` reflects filtering. Placeholders: `Statistik wird berechnet …` and `Noch keine Daten.`. Statistics refresh after loads, closes, and live appends. See [Statistics](Statistics).

## Timeline

In `Zeitachse`, the cursor starts at the newest bucket. `←` / `→` move one bucket and jump to the first entry at or after its start; `Shift+←` / `Shift+→` select a range. `Home` / `End` jump to the first/last bucket (`Shift` extends the selection). `Enter` applies the selection and reports `Zeitfilter: <start>–<end>`, or `Kein Zeitbereich ausgewählt.` without one. `Esc` first discards an open selection (`Zeitauswahl verworfen.`), otherwise clears source focus, otherwise clears the time filter (`Zeitfilter gelöscht.`). Clicking bars jumps to that time; `Shift`+click selects a range; the wheel moves the cursor one bucket. One active range is kept; a new selection replaces it.

The title shows `Zeitachse · Auswahl <start>–<end>` with a visible selection frame, or `Zeitachse · Filter <start>–<end>` once applied. Time, text filter, levels, and source visibility combine; entries outside the time filter remain as dimmed timeline periphery, and with source focus the focused share stays opaque at the bottom. Entries without timestamps always pass the time filter.

![Timeline selection from 12:00 to 13:35 with active text filter](assets/screenshots/tui/tui-timeline.png)

Here an open selection (`Auswahl 12:00:00–13:35:00`) and text filter `timeout` are both active, and source focus was just cleared (`Quellenfokus aufgehoben.`). See [Timeline](Timeline).

## Help and menus

![Help overlay listing German key bindings](assets/screenshots/tui/tui-help.png)

`F1` or `?` opens the scrollable overlay `Hilfe und Tastenbelegung` (help and key bindings) with sections `ALLGEMEIN` (general), `LEERER ZUSTAND` (empty state), `QUELLEN`, `PROTOKOLL`, `STATISTIK`, `ZEITACHSE`, and `MAUS` (mouse). Scroll with arrows, `PgUp` / `PgDn`, `Home` / `End`, or the wheel; close with `Esc`, `Enter`, `q`, `×`, or the footer line.

`F10` opens `Datei` (open files, load sample logs, quit), `Filter` (edit filter/search, clear source focus, search, time filter, or all filters), `Zeit` (apply or discard selection), and `Hilfe` (help, release/activate mouse). In a menu, `↑` / `↓` move, `←` / `→` switch menus, `Enter` runs, and `Esc` or `F10` closes. While a menu/overlay is open or search/filter text is being typed, other shortcuts do not fire.

## Keyboard reference

Letter shortcuts shown uppercase also work lowercase; `n` / `N` differ by `Shift`. `Del` appears as `Entf` in German. Full cross-app list: [Reference-Keyboard-Shortcuts](Reference-Keyboard-Shortcuts).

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

A click focuses an area and selects a line or source. Clicking a source's eye icon toggles visibility and `LIVE`/`aus` toggles live mode; the focus chip clears source focus; empty-state lines run their action; statistics level rows toggle; double-clicking a log line opens detail. Clicking timeline bars jumps to that time; `Shift`+click selects a range. `×` closes the menu, detail, or help overlay. The wheel scrolls under the pointer (log 3 lines, sources 1 row, statistics 3 lines, timeline 1 bucket, overlays 3 lines). Footer commands and the search and auto-scroll hints are clickable.

While mouse reporting is active, dragging does not select terminal text. Use `Shift`+drag in Windows Terminal, or press `M` to release the mouse: the status shows `Maus freigegeben: Text mit der Maus auswählen · M aktiviert Maus wieder`. Press `M` again or use `F10` → `Hilfe` → `Maus freigeben / aktivieren` to re-enable; keyboard navigation still works.

## Live mode, auto-scroll, and sessions

File live mode (`L`) and auto-scroll are independent. Live mode adds appended lines to an existing text source; active filters and statistics update after a short debounce. Auto-scroll only controls whether the view follows the newest entry; scrolling up pauses it, new live entries increase the counter in `↓ Auto-Scroll pausiert · <n> neu (G)`, and `G`, `End`, or clicking the hint resumes. Shared concepts: [Live-Mode-and-Sessions](Live-Mode-and-Sessions).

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
| Appearance and layout | Fixed dark palette, German UI, no theme/column settings; panes hide when narrow; minimum 60×12. |

Supported formats are documented on [Supported-Formats](Supported-Formats); see [Troubleshooting](Troubleshooting) for help.
