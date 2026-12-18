# Troubleshooting

Most LumeLite problems come from one of three places: a parser plugin that is missing or in the wrong folder, permissions needed for a special data source, or a file/feature limit. Use the table below to find the likely cause, then read the matching short section for details.

## Symptom, cause, and fix

| Symptom | Likely cause | What to do |
|---|---|---|
| A text file fails with `No parser matched '<file>' and the 'Universal Text' parser plugin is not loaded.` | The fallback parser plugin `ParserUniversalText` is missing, or it is not in the right `plugins\<Name>\<Name>.dll` layout | Unpack `ParserUniversalText-<version>-win-x64.zip` into the host folder so `plugins\ParserUniversalText\ParserUniversalText.dll` exists, then restart. See [Install Plugins](Install-Plugins). |
| A CMTrace, Logcat, JSON, CSV, web, Linux, or Windows event log opens as `Universal Text` instead of its specific parser | The specific parser plugin is missing, so the file falls through to the fallback | Install the matching parser plugin from the [releases page](https://github.com/Skulkx/LumeLite/releases). The format-to-plugin mapping is on [Supported Formats](Supported-Formats). |
| Status line says `Plugin <Name> could not be loaded.` or `Get-LogPlugin` warns about a plugin | The plugin DLL is broken, has a missing dependency, is not compatible, or failed during initialization | Check that the folder is `plugins\<Name>\` with `<Name>.dll` matching the folder name, re-extract the plugin ZIP, and restart. Other plugins and formats keep working. |
| No `Record` button appears in WPF | `PerfCounterRecorder` is not installed, or the app was not restarted after adding it | Unpack `PerfCounterRecorder-<version>-win-x64.zip` into the WPF app folder and restart. Note that release WPF ZIPs and screenshots may differ: the plugin ships separately. |
| The recorder or a plugin button does not appear in TUI or PowerShell | The TUI has no plugin toolbar, and neither TUI nor PowerShell hosts the metric store; the recorder is WPF-only | Use the WPF app for recording and metric overlays. Parser plugins work in all three hosts. |
| Clicking `Record` reports that no performance counters could be opened | The account lacks permission to read performance counters, or is not yet in the local **Performance Log Users** group in the current logon session | Add the account to the local **Performance Log Users** group, sign out, and sign back in. See [Performance counters and permissions](#performance-counters-and-permissions). |
| EVTX file cannot be opened or reports an error | Corrupt or truncated `.evtx`, missing read permission, or a restriction in the Windows Event Log system | Open the file in Event Viewer to verify it, copy it to a location you can read, or export the events as text/CSV and open the export instead. See [EVTX errors](#evtx-errors). |
| `.blg` file fails with `... was not found` or conversion failed | `relog.exe` is missing from `%SystemRoot%\System32`, the file is corrupt, or conversion timed out | Check that `%SystemRoot%\System32\relog.exe` exists. Convert the `.blg` to PDH-CSV manually or limit the time range, then open the CSV. See [BLG conversion](#blg-conversion-and-relogexe). |
| TUI shows boxes or replacement characters instead of icons | The terminal font is not a Nerd Font | Set a Nerd Font in Windows Terminal (Profile → Appearance → Font face). Labels remain readable even without one. |
| Loading a huge file is slow, or a file over 32 GB is rejected | Legacy parser formats allocate more per line; single files over 32 GB exceed LumeLite's 35-bit offset limit | Split very large files; prefer CMTrace, Android Logcat, or Universal Text for multi-GB logs; see [Huge files and performance](#huge-files-and-performance). |
| Session is not restored after restarting WPF (or recent files are missing in the TUI) | Session file is missing, corrupt, oversized, too deeply nested, or the files no longer exist; WPF also skips session sources when started with file arguments | See [Sessions and restored state](#sessions-and-restored-state). |
| CSV exported from LumeLite has leading apostrophes or looks slightly changed | Deliberate CSV formula neutralization | See [CSV exports look altered](#csv-exports-look-altered). |
| Text filter or search finds nothing and shows a message after a complex regex | A regex pattern timed out after 250 ms, or the pattern is invalid | Simplify the regular expression or use plain text. See [Security and Privacy](Security-and-Privacy). |

## Missing formats and plugin folders

LumeLite loads plugins only from:

```text
<host folder>\plugins\<Name>\<Name>.dll
```

Common extraction mistakes:

- Extracting a plugin ZIP **one level too deep**, producing `plugins\ParserUniversalText\plugins\ParserUniversalText\...` or a separate folder outside the app folder.
- Renaming the plugin folder or DLL so they no longer match (`plugins\UniversalText\ParserUniversalText.dll` will not load).
- Extracting the WPF/TUI app ZIP over a new folder and forgetting to copy the `plugins` folder across.
- Adding a plugin while the app is running; the `plugins` folder is scanned only at startup.

For PowerShell, the module's `plugins` folder must sit next to `LumeLite.PowerShell.dll`. Check the result with:

```pwsh
Get-LogPlugin
Get-LogParser
```

For WPF and TUI, open a file and check the parser name on the source card. There is no separate plugin manager in those interfaces.

## Performance counters and permissions

The recorder needs permission to read Windows performance counters. A standard user account may not have it. If no counter can be opened, LumeLite shows this status message:

```text
No performance counters could be opened. Add your account to the "Performance Log Users" group and sign out and back in.
```

Steps:

1. Open **Computer Management → Local Users and Groups → Groups** (the group name may be localized on non-English Windows) and add your account to **Performance Log Users**.
2. Sign out of Windows and sign back in. Group membership changes do not take effect in an existing logon session.
3. Start WPF and click `Record` again.

Some counters can be unavailable even with correct permissions:

- GPU counters may not exist on older Windows versions, virtual machines, or Remote Desktop sessions.
- When only some counters are missing, recording still starts and the performance log card shows `N of M counters unavailable`. The missing curves are absent; the remaining counters record normally.

See [Metrics and Performance Data](Metrics-and-Performance-Data) and [Plugin System](Plugin-System).

## EVTX errors

EVTX files are binary and are read through the Windows Event Log API (`EventLogReader`), not through the memory-mapped text pipeline.

- Make sure the file is a valid, complete `.evtx` file. Copying an event log while Windows is writing it can leave a truncated file; export from Event Viewer or copy it with a tool that handles locked files.
- Make sure your account can read the file. The reader also depends on the Windows event log system; blocked or corrupt files are reported as load errors.
- EVTX is not designed for huge binary archives. For large collections, filter in Event Viewer and export the events as text or CSV, then open the export with the **Windows Event Log** text/CSV parser.
- EVTX needs a real file path; paths must point to an existing `.evtx` file.

## BLG conversion and relog.exe

`.blg` performance logs are converted to CSV by running the system tool `%SystemRoot%\System32\relog.exe`. LumeLite never searches `PATH` for it.

- If the error says `... was not found`, verify the file exists:

  ```pwsh
  Test-Path "$env:SystemRoot\System32\relog.exe"
  ```

  On normal Windows installations it is part of the OS. If it is missing, repair Windows system files or use another machine.
- If conversion fails, the `.blg` may be corrupt or locked. Try converting it manually with `relog.exe` or Performance Monitor.
- Conversion has a five-minute time limit; a process that hangs is terminated together with its child processes. For a very large or long `.blg`, narrow the export with `relog` or Performance Monitor and open the resulting PDH-CSV instead.
- PDH-CSV files do not need `relog.exe`; only `.blg` does.
- Temporary conversion CSV files live in `%TEMP%` and are deleted when the source closes or on normal app exit. After a hard crash, a `mlv2-relog-*.csv` file can remain and is safe to delete.

Metric overlays are a WPF feature; TUI and PowerShell do not load performance log sources.

## TUI symbols and fonts

If panel icons appear as boxes or question marks, the terminal is missing the icon glyphs from a Nerd Font. The text labels (`Quellen`, `Protokoll`, `Statistik`, `Zeitachse`) remain readable. To fix the icons:

1. Install a Nerd Font on Windows.
2. In Windows Terminal, open **Settings → Profiles → Appearance → Font face** and choose the Nerd Font.
3. Restart the TUI.

If borders look broken, run the TUI in **Windows Terminal** rather than the legacy console host, and use a reasonably sized window.

## Huge files and performance

- **32 GB per file limit:** Text files larger than 32 GB are rejected with a message like `'<file>' ist <size> GB groß. Einzeldateien über 32 GB werden nicht unterstützt.` (the message is in German in the current build). Split the file by time or component.
- **Parser choice matters:** CMTrace, Android Logcat, and Universal Text use the fast span path directly on mapped bytes. JSON Lines, W3C, CSV, Log4j, Syslog, Journald, SQL Server, and Combined spend more work per line through the legacy adapter. A multi-GB JSONL or CSV file will load more slowly than a similar-sized CMTrace or plain text file.
- **Use filters to narrow the view:** The log list only materializes visible rows, and exporting streams entries lazily. Filtering by source, severity, time range, or text reduces the row set and makes interaction snappier.
- **Close sources you do not need:** Closing a source releases its mapped slice and any derived curves.
- **Memory expectation:** Around 30 million entries need roughly 1.2 GB of RAM. Keep enough free disk for exports and for UTF-16 transcoding temp files if your logs are not UTF-8.
- **EVTX:** Large `.evtx` files are materialized through the Windows API and are not a good fit for LumeLite's huge-file path. Export the relevant events as text/CSV instead.

See [Supported Formats](Supported-Formats) and [Install WPF](Install-WPF).

## Sessions and restored state

**WPF** stores its session in `%APPDATA%\LumeLite\session.json`:

- It saves open source paths and their live flags, bookmarks, highlight rules, recent files (up to 5), auto-scroll, theme, filter text, severity mask, active right panel, and panel states/sizes. It is written when the window closes.
- A session file larger than **4 MiB**, with JSON nesting deeper than **64**, or with invalid JSON is discarded; LumeLite starts with an empty session instead of crashing.
- On startup, WPF reopens saved sources only if the files still exist. Missing files are skipped.
- If you start WPF by passing file paths on the command line (or by double-clicking a log file associated with LumeLite), the saved source list is **not** reopened; only the command-line files are shown. Other settings such as theme, filter, highlights, and bookmarks are still restored.
- The recent list on the start screen also drops paths that no longer exist.

**TUI** stores only its recent-files list in `%APPDATA%\LumeLite\tui-session.json`:

- It is saved on exit and holds at most five existing files.
- Missing files are removed from the list; it is separate from the WPF session.

**PowerShell** has no session file. Loaded sources exist only in memory for the current `pwsh` process and are gone when you exit.

To reset a suspect session, close the app and delete the session file (or rename it to keep a backup):

```pwsh
Rename-Item "$env:APPDATA\LumeLite\session.json" "session.json.bak" -ErrorAction SilentlyContinue
```

See [Live Mode and Sessions](Live-Mode-and-Sessions) and [Security and Privacy](Security-and-Privacy).

## CSV exports look altered

LumeLite protects CSV exports from spreadsheet formula injection. If a cell starts with `=`, `+`, `-`, `@`, a tab, a carriage return, or a line break — even after leading whitespace — LumeLite prefixes it with an apostrophe (`'`) and quotes it when needed. Spreadsheet programs then display the text instead of evaluating it as a formula. This is intentional and applies to all fields.

- If you need the exact raw text without CSV escaping, export as **TXT** (raw plain text) or copy rows to the clipboard.
- HTML exports encode all content, so HTML/script-like text in logs displays as text instead of running.
- WPF exports and store-mode `Export-Log` include an export metadata header (filter, severity, time range, sources, counts); pipeline-mode `Export-Log` writes only the rows you pipe in. In WPF, a row selection exports only the selected rows; otherwise the current filtered rows are exported.

See [Export](Export) and [Security and Privacy](Security-and-Privacy).

## Regex timeouts and invalid patterns

User-supplied regular expressions in WPF search, highlight rules, and PowerShell run with a **250 ms** match timeout. A pathological pattern such as `(a+)+$` stops instead of freezing the UI.

- Search reports no matches and shows a message; simplify the expression or avoid nested quantifiers.
- A highlight rule that times out is skipped for the rest of the run; other rules keep working.
- Invalid regex patterns produce an error message or are ignored for highlights.

## Still stuck?

Check the [Security and Privacy](Security-and-Privacy) page and the repository [`SECURITY.md`](https://github.com/Skulkx/LumeLite/blob/main/SECURITY.md) for known residual risks and limits. For security vulnerabilities, use GitHub's **Private Vulnerability Reporting** from the repository's **Security** tab rather than opening a public issue. For other problems, include the LumeLite version (see **Help → About** in WPF), your Windows version, the file format and size, and any status/notification message when asking for help.
