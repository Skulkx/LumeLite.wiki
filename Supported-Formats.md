# Supported Formats

LumeLite detects the format of each file automatically and parses it with the matching parser. There are **15 parsers across 8 parser plugins**. Each parser lives in its own plugin assembly under `plugins\<PluginName>\`, so you only install the format families you need; the [Plugin System](Plugin-System) page explains how loading works.

## Format overview

| Format | Parser plugin | Typical files / extensions | Good for | Large-file suitability | Notes |
|---|---|---|---|---|---|
| **Windows Event Log (EVTX)** | `ParserWindowsLogs` | `.evtx` | Windows event logs | Limited: read through the Windows Event Log API and materialized in memory; not designed for huge binary files | Binary file, detected by extension only. Needs a file path on disk; permission or corruption errors appear as load errors. |
| **ETW CSV (tracerpt)** | `ParserCsv` | `.csv`, `.log` | ETW, xperf, and WPR traces exported with `tracerpt` | Text up to 32 GB; legacy parser path uses more allocations | Detected by the `EventName,Type,TID,Clock-Time` header. |
| **Docker/Kubernetes JSON** | `ParserJson` | `.json`, `.log` | Docker container and Kubernetes pod logs | Text up to 32 GB; legacy parser path | JSON object with `log`, `stream`, and `time` fields. |
| **JSON Lines** | `ParserJson` | `.json`, `.jsonl`, `.ndjson`, `.log` | Serilog, Bunyan, Winston, and generic JSONL/ndjson | Text up to 32 GB; legacy parser path | One JSON object per line; invalid lines are skipped. Non-object JSON such as arrays is not treated as a log line. |
| **W3C Extended Log** | `ParserWeb` | `.log`, `.txt`, `.w3c` | IIS, FTP, and SMTP server logs | Text up to 32 GB; legacy parser path | Detected from the W3C header and format. |
| **Combined Log Format** | `ParserWeb` | `.log`, `.access`, `.txt` | Apache and Nginx access logs | Text up to 32 GB; legacy parser path | Apache/Nginx combined log layout. |
| **Log4j / Log4net / NLog** | `ParserWeb` | `.log`, `.txt`, `.out` | Applications using standard Log4j, Log4net, or NLog layouts | Text up to 32 GB; legacy parser path | Strict layout pattern. |
| **CSV Auto-Detect** | `ParserCsv` | `.csv` | Generic CSV logs with a header row | Text up to 32 GB; legacy parser path | Searches the header for time, level, message, and source columns. |
| **Android Logcat** | `ParserLogcat` | `.log`, `.txt`, `.logcat` | Android Logcat `threadtime` and `brief` captures | Text up to 32 GB; span path (fastest path for huge files) | Logcat has no year, so the year is derived from the file modification time. In WPF, battery/sensor data in Logcat text can produce derived performance curves. |
| **SQL Server Error Log** | `ParserWindowsLogs` | `.log`, `.txt`, no extension | Microsoft SQL Server `ERRORLOG` files | Text up to 32 GB; legacy parser path | Detected by the SQL Server ERRORLOG line pattern. |
| **CMTrace** | `ParserCmTrace` | `.log`, `.lo_` | Microsoft Configuration Manager / SCCM logs | Text up to 32 GB; span path (fastest path for huge files) | Reads multiline `<![LOG[...]]LOG]!>` entries as one record and extracts time, date, component, type, thread, and file. |
| **Syslog** | `ParserLinuxLogs` | `.log`, no extension | Linux and Unix syslog files | Text up to 32 GB; legacy parser path | Standard syslog line pattern. |
| **Journald** | `ParserLinuxLogs` | `.log`, `.journal`, `.txt` | systemd-journald / `journalctl` text output | Text up to 32 GB; legacy parser path | Journald line pattern. |
| **Windows Event Log (text/CSV)** | `ParserWindowsLogs` | `.txt`, `.csv`, `.log` | Event Viewer text and CSV exports | Text up to 32 GB; legacy parser path | Useful when EVTX is impractical or when you already exported events. |
| **Universal Text** | `ParserUniversalText` | Fallback for `.log`, `.txt`, `.out`, and unknown text files | Arbitrary plain text logs | Text up to 32 GB; span path (fastest path for huge files) | **Required fallback parser.** Detects common timestamp and level patterns; unrecognized lines are kept as raw `Unknown` entries instead of failing. |

**Large-file suitability** means:
- **Span path** – CMTrace, Android Logcat, and Universal Text parse directly from the mapped bytes without allocating a separate string per line. They are the best choice for very large logs.
- **Legacy parser path** – the other text formats go through the same storage and record pipeline, but decode each line into a string first. Very large files still work, with more allocation overhead.
- **All text formats** are memory-mapped and indexed in parallel, and are supported up to **32 GB per individual file**. Files larger than 32 GB are rejected with a size message.
- **EVTX** is read through the Windows Event Log API rather than memory-mapped, so it is less suitable for very large binary files.

The full technical matrix with detection details, priorities, and analyzer coverage lives in [`docs/PARSERS.md`](https://github.com/Skulkx/LumeLite/blob/main/docs/PARSERS.md).

## How format detection works

Detection runs **per file**; you do not need to pick a format manually.

1. LumeLite checks the file extension and the parser's supported extensions.
2. For text formats, the parser inspects the first non-empty lines (up to the first 10 lines within the first 8 KB) to see whether it recognizes the content. EVTX is recognized by its `.evtx` extension alone, because binary data cannot be content-sniffed as text.
3. Parsers are ordered by **priority**. A more specific format wins over a generic one, and ties are broken alphabetically by parser name. For example, EVTX (1000) is checked before W3C (800), which is checked before CMTrace (500), which is checked before Universal Text (0).
4. If no specialized parser matches, the **Universal Text** fallback handles the file. If that plugin is not installed, loading fails with a clear error:

   ```text
   No parser matched 'mylog.txt' and the 'Universal Text' parser plugin is not loaded.
   ```

> **Tip:** If a specialized log opens with the parser label `Universal Text` instead of `CMTrace`, `Windows Event Log`, or another specific parser, the matching parser plugin is probably missing. Install it from the [releases page](https://github.com/Skulkx/LumeLite/releases); see [Install Plugins](Install-Plugins).

### Priority order at a glance

| Priority | Parser | Plugin |
|---:|---|---|
| 1000 | Windows Event Log (EVTX) | `ParserWindowsLogs` |
| 950 | ETW CSV (tracerpt) | `ParserCsv` |
| 900 | Docker/Kubernetes JSON | `ParserJson` |
| 850 | JSON Lines | `ParserJson` |
| 800 | W3C Extended | `ParserWeb` |
| 750 | Apache/Nginx Combined | `ParserWeb` |
| 700 | Log4j/Log4net/NLog | `ParserWeb` |
| 650 | CSV Auto-Detect | `ParserCsv` |
| 600 | Android Logcat | `ParserLogcat` |
| 550 | SQL Server Error Log | `ParserWindowsLogs` |
| 500 | CMTrace | `ParserCmTrace` |
| 450 | Syslog | `ParserLinuxLogs` |
| 400 | Journald | `ParserLinuxLogs` |
| 350 | Windows Event Log (text/CSV) | `ParserWindowsLogs` |
| 0 | Universal Text (fallback) | `ParserUniversalText` |

## EVTX caveats

EVTX files are binary and are read through the Windows `EventLogReader` API. Keep these points in mind:

- The file must be a real `.evtx` file accessible on disk; the parser needs a file path and reads through the Windows event log system.
- Reading depends on Windows event log permissions and `EventLogReader` behavior. Missing permissions or corrupt files are reported as load errors, not parser crashes.
- The parser materializes the events before they enter the normal log store, so EVTX is not the right format for huge binary archives.
- If you need to investigate a very large or restricted event archive, export the relevant events from Event Viewer as text or CSV and open the exported file with the Windows Event Log text/CSV parser instead.

## Bound file-size limit

Text files are memory-mapped and addressed with 35-bit offsets, which caps a single file at **32 GB**. LumeLite rejects larger individual files instead of partially loading them. Split oversized logs by time or component before opening them.

## Performance logs (not log parsers)

Performance Monitor data is handled separately from log parsers:

- **PDH-CSV** – Performance Monitor CSV exports whose first line starts with `(PDH-CSV`.
- **`.blg`** – Performance Monitor binary logs, converted with the system `relog.exe` tool.

In **WPF**, these files are intercepted before parser selection and appear under **PERFORMANCE LOGS** as metric sources whose curves overlay the timeline. `.blg` conversion requires `%SystemRoot%\System32\relog.exe` and is subject to a time limit; temporary conversion files are cleaned up when the source closes or the app exits. See [Metrics and Performance Data](Metrics-and-Performance-Data).

The TUI and PowerShell module do not host the metric store, so PDH-CSV and `.blg` files are not treated as metric overlays there.

## Analyzers and formats

Analyzers are built into the application, not into the parser plugins. The general analyzers (**Known Error Patterns**, **Repeated Message Detection**, and **Log Profile**) run across all loaded sources regardless of format. The five Android analyzer packages evaluate only entries from sources parsed by **Android Logcat** and ignore other sources in a mixed session. See [Analysis and Analyzers](Analysis-and-Analyzers).

## Related pages

- [Install Plugins](Install-Plugins) – add parser plugins to WPF, TUI, or PowerShell
- [Plugin System](Plugin-System) – how parsers are loaded and shown
- [Troubleshooting](Troubleshooting) – missing fallback parser, EVTX errors, and huge files
