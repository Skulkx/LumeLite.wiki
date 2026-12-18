# LumeLite PowerShell Guide

The `LumeLite.PowerShell` module brings LumeLite's log engine to PowerShell 7.6 on Windows. This binary module is built on `LumeLite.Core`, so it shares the parser plugins, filter engine, statistics engine, timeline buckets, and export service used by the other interfaces, and it exposes the same analyzer packages that WPF runs. Use it for scripted log filtering, recurring reports, cross-file searches, CSV/TXT/HTML exports, and analyzer checks without a window.

The module exports 11 cmdlets. This guide covers the workflow and common tasks; [PowerShell-Cmdlet-Reference](PowerShell-Cmdlet-Reference) documents every parameter, return type, and error. For installation details, see [Install-PowerShell](Install-PowerShell); for parser packaging, see [Plugin-System](Plugin-System) and [Supported-Formats](Supported-Formats).

## Prerequisites and import

Requirements: Windows, PowerShell 7.6 or newer (the manifest requires `PowerShellVersion = '7.6'` and the module targets .NET 10 / `net10.0-windows`), and the .NET 10 runtime that PowerShell 7.6 uses. Parser plugins load from `plugins/` next to `LumeLite.PowerShell.dll`. The release ZIP bundles the module, dependencies, and all parser plugins; a local Release build copies parser plugins there via `build/ParserPlugins.targets`.

From the release ZIP (replace `<version>`, for example `1.0.0`):

```powershell
Expand-Archive .\LumeLite-<version>-powershell-win-x64.zip -DestinationPath .\LumeLite.PowerShell
Import-Module .\LumeLite.PowerShell\LumeLite.PowerShell.psd1
Get-LogParser | Select-Object Name, Priority
Get-LogPlugin
```

From a local build:

```powershell
Import-Module .\PowerShell\bin\Release\net10.0-windows\LumeLite.PowerShell.psd1
Get-LogParser | Select-Object Name, Priority
Get-LogPlugin
```

With all bundled plugins, `Get-LogPlugin` lists eight parser plugins and `Get-LogParser` lists 15 parsers. If the `plugins` folder is missing or empty, both return nothing and `Open-LogFile` fails with a `LoadFailed` error explaining that no parser matched and the `Universal Text` fallback plugin is not loaded. A broken plugin yields the warning `Plugin <name> could not be loaded.` from `Get-LogPlugin`; other plugins still load.

![Get-LogPlugin and Get-LogParser output in Windows Terminal](assets/screenshots/powershell/ps-plugin-diagnostics.png)

## Core concepts

**Store session mode versus pipeline mode.** Without pipeline input, `Open-LogFile` indexes files into one shared in-process `LogStore` that stays loaded until `Close-LogFile` or until PowerShell exits. `Get-LogEntries`, `Search-Log`, `Get-LogStatistics`, `Get-LogAnalysis`, `Get-LogTimeline`, and `Export-Log` read that store. With `LogEntry` objects piped in (usually from `Get-LogEntries` or `Search-Log`), `Get-LogEntries`, `Search-Log`, `Get-LogStatistics`, and `Export-Log` work in memory on those objects instead; the shared filters still apply. An empty upstream pipeline produces empty output (or empty statistics) and never falls back to the store. `Get-LogTimeline` and `Get-LogAnalysis` have no pipeline mode.

`Open-LogFile` emits one `LogSource` summary per file with `FilePath`, `DisplayName` (file name), `ColorHex`, `ParserName`, `IsLiveMode`, `IsActive`, `LastFileSize`, and `EntryCount`. Pipe it to `Out-Null` to load quietly, or select `DisplayName`, `ParserName`, and `EntryCount`. Loading an already loaded path does not index it again; it returns the existing `LogSource` and writes the verbose message `Already loaded: <path>`.

**Lazy streaming.** Store-mode `Get-LogEntries` runs one `FilterEngine` pass to find matching rows and materializes `LogEntry` objects lazily as the pipeline consumes them. `Select-Object -First 10` stops materialization after ten matches, although the filter pass still scans the store. Narrow with `-Level`, `-Pattern`, `-After`, `-Before`, and `-Source`, and avoid formatting millions of rows. Store-mode `Search-Log` streams through all entries and emits matches; it does not inherit earlier filters, so pipe `Get-LogEntries` into it to search a subset.

**One store and closing.** Sources share one store merged in chronological order. Memory-mapped files and live watchers remain open until closed, so call `Close-LogFile -All` when done, before moving or deleting log files, or before switching log sets. `-PassThru` returns closed `LogSource` objects; `-WhatIf` previews closings.

```mermaid
sequenceDiagram
    participant U as User
    participant M as LumeLite.PowerShell
    participant S as LogService / LogStore
    participant F as Log files and exports
    U->>M: Import-Module LumeLite.PowerShell.psd1
    M->>M: Load parser plugins from plugins/
    U->>M: Get-LogPlugin and Get-LogParser
    M-->>U: Plugins and available parsers
    U->>M: Open-LogFile app.log, api.log
    M->>F: Memory-map and index files
    M->>S: Publish sources and slices
    M-->>U: LogSource summary objects
    U->>M: Get-LogEntries / Search-Log
    M->>S: Single-pass filter or store scan
    S-->>U: LogEntry objects
    U->>M: Get-LogStatistics / Get-LogAnalysis / Get-LogTimeline
    M->>S: One record scan or filter pass
    S-->>U: Statistics, findings, timeline bars or buckets
    U->>M: Export-Log -Path report.html -Format Html
    M->>F: Stream matching entries plus metadata
    U->>M: Close-LogFile -All
    M->>S: Remove sources and release mapped files
```

## First analysis with the demo logs

The walkthrough uses the synthetic demo logs in the wiki's `assets\demo` folder: `sample-app-universal.log`, `sample-service-jsonlines.json`, and `sample-ccmexec-cmtrace.log`. Open PowerShell in that folder or substitute your own paths. Screenshots use a German system in UTC+2, so local times look like `03.08.2026 08:00:01` and thousands use a dot; counts are locale-independent.

**1. Verify the module setup.** Import the module as above, then:

```powershell
Get-LogPlugin
Get-LogParser | Format-Table Name, Priority, SupportedExtensions -AutoSize
```

`Get-LogPlugin` lists the eight parser plugins; `Get-LogParser` lists 15 parsers, highest priority first, from `Windows Event Log (EVTX)` (1000) down to `Universal Text` (0).

**2. Load the demo files.**

```powershell
Open-LogFile .\sample-app-universal.log, .\sample-service-jsonlines.json, .\sample-ccmexec-cmtrace.log
Get-LogSource | Format-Table DisplayName, ParserName, EntryCount, IsLiveMode
```

The sources hold 30,480, 14,228, and 9,848 entries (54,556 total) and use `Universal Text`, `JSON Lines`, and `CMTrace`. `Get-LogSource -Path '*.json'` lists only the JSON Lines source; `-Path` accepts names, full or relative paths, and wildcards.

**3. Filter entries.**

```powershell
Get-LogEntries -Level Error -Pattern timeout -Source '*.json' |
    Select-Object -First 5 Timestamp, Level, SourceFileName, Message

Get-LogEntries -Source '*.json' -Pattern '!timeout' | Measure-Object
Get-LogEntries -Level Error -Pattern timeout -Source '*.json' `
    -After '2026-08-03 08:00:00' -Before '2026-08-03 08:30:00' | Measure-Object
```

The first query returns 501 Error entries from the JSON Lines source containing `timeout`; `-Pattern` is a case-insensitive substring over raw line, message, and category. A leading `!` negates: `!timeout` counts 13,727 entries in the JSON Lines source. `-After` and `-Before` are inclusive local times (on UTC+2 the half-hour window contains 33 timeout errors); entries without timestamps always pass. Filters in one call combine with AND.

![Get-LogSource summaries and filtered Get-LogEntries output](assets/screenshots/powershell/ps-query.png)

**4. Search with literal text or a regular expression.**

```powershell
Search-Log -Pattern 'timeout after 74s' | Select-Object -First 3 Timestamp, Message
Search-Log -Pattern 'timeout after \d+s' -UseRegex | Select-Object -First 3 Timestamp, Message
Get-LogEntries | Select-Object -First 1000 | Search-Log -Pattern 'timeout' | Measure-Object
```

Store-mode `Search-Log` streams all entries and checks `Message` and `RawLine`, case-insensitively. The literal `timeout after 74s` query finds 7 entries, `Search-Log -Pattern 'timeout'` finds 501, and the regex query matches all 501 duration messages. `-UseRegex` uses .NET regex, `IgnoreCase`, and a 250 ms timeout; invalid patterns produce `InvalidRegex`. `Search-Log` has no `!` negation and ignores `Category`, and it does not inherit filters unless you pipe entries into it (the piped demo query finds 17 hits in the first 1,000 JSON Lines entries).

**5. Statistics.**

```powershell
Get-LogStatistics | Format-List TotalEntries, ErrorCount, WarningCount, LogDurationFormatted
Get-LogStatistics | Select-Object -ExpandProperty PerSourceStats | Format-Table
```

`Get-LogStatistics` has no filter parameters. In store mode it scans all loaded entries in one record-level pass without materializing them: 54,556 entries, 1,764 errors, 4,049 warnings, duration `5h 43m`. `PerSourceStats` lists one `SourceStat` per source. For a subset, pipe entries: `Get-LogEntries -Level Error | Get-LogStatistics` summarizes only those entries with an empty `PerSourceStats`.

**6. Analyzers.**

```powershell
Get-LogAnalysis | Format-Table Severity, AnalyzerName, Title -AutoSize
Get-LogAnalysis -Analyzer 'Known*' | Format-List Severity, AnalyzerName, Title, Description, SuggestedFix
```

`Get-LogAnalysis` runs all registered record analyzers in one store scan, most severe first. On the demo data it reports Critical `Error burst: 23 errors in 60s` and repeated-message findings from `Repeated Message Detection`, Warning `Timeout (501x)` from `Known Error Patterns`, and Info findings `Top Tags` and `Top PIDs` from `Log Profile`. `-Analyzer` matches analyzer display names by exact match, substring (without wildcards), or PowerShell wildcards; the display names are English: `Known Error Patterns`, `Repeated Message Detection`, `Log Profile`, `Android Stability`, `Android Performance`, `Android Security and Radio`, `Android Resources`, and `Android Battery`.

![Get-LogStatistics summary and Get-LogAnalysis findings](assets/screenshots/powershell/ps-analysis.png)

**7. Timeline.**

```powershell
Get-LogTimeline -BucketCount 8
Get-LogTimeline -BucketCount 8 -Ascii -Width 40
Get-LogTimeline -BucketCount 8 -Color -Width 60
Get-LogTimeline -BucketCount 8 -AsObject | Format-Table Start, End, Count, ErrorCount, WarningCount
```

`-BucketCount` is a target maximum, not an exact count: the width is chosen from clock-aligned steps. For the three demo files, `-BucketCount 8` returns six hourly bars from `08-03 08:00` through `13:00`; the last includes entries through 13:43. Plain bars have no ANSI codes; `-Color` adds colors; `-Ascii` uses ASCII fills; `-AsObject` returns `LogTimelineBucket` objects with local `Start`/`End` and counts.

**8. Export.**

```powershell
Export-Log -Path .\timeout-errors.csv -Format Csv -Level Error -Pattern timeout -Source '*.json'
Export-Log -Path .\timeout-errors.html -Format Html -Level Error -Pattern timeout -Source '*.json'
```

Store-mode `Export-Log` applies the same filters, streams matching entries to the file, and writes a metadata header (filter, severity, time range, sources, counts). The CSV has 501 data rows below the metadata and column header. `-Format` accepts `Csv`, `Txt` (default), and `Html`; existing files are overwritten silently. Success produces no output object; `-Verbose` reports `Exported entries to <path>`.

**9. Close.**

```powershell
Close-LogFile -All
Get-LogSource
```

`Close-LogFile -All` removes all sources, releases mapped files, and stops watchers; `Get-LogSource` then returns nothing.

## Colored output, highlighting, and timeline rendering

`Get-LogEntries -Color` emits ANSI-colored strings instead of `LogEntry` objects: local timestamp (`yyyy-MM-dd HH:mm:ss`), level padded to 8, category padded/truncated to 18, message (newlines flattened), and `[<SourceFileName>]`. Level colors: Critical bold bright red, Error red, Warning yellow, Info cyan, Debug green, Trace gray, Unknown magenta. With `-Color`, `-Highlight 'term1','term2'` highlights extra message substrings, and a positive `-Pattern` is highlighted too; matching is case-insensitive and message-only, and a negated pattern such as `!timeout` is not highlighted. `-Highlight` has no effect without `-Color`.

```powershell
Get-LogEntries -Level Warning,Error -Color | Select-Object -First 20
Get-LogEntries -Level Error -Pattern timeout -Color -Highlight 'refused','retry' | Select-Object -First 20
```

Colored mode returns strings, so do not pipe it into `Export-Log` or other object cmdlets (PowerShell cannot bind the strings to the `LogEntry` pipeline parameter). Call `Export-Log` directly with filters, or pipe `Get-LogEntries` without `-Color`.

![Colored timeline bars from Get-LogTimeline](assets/screenshots/powershell/ps-timeline-color.png)

![Colored Get-LogEntries output with the matched word highlighted](assets/screenshots/powershell/ps-colored-entries.png)

`Get-LogTimeline` renders bars unless `-AsObject` is set:

| Option | Default | Behavior |
|---|---|---|
| `-BucketCount` | `120` | Target maximum buckets (1–4096); local clock-aligned width ladder (1s, 2s, 5s, 10s, 15s, 30s, 1m, 2m, 5m, 15m, 30m, 1h, 3h, 6h, 12h, 1d, then doubling), so fewer buckets may be returned. |
| `-Width` | `50` | Bar width in characters (10–200). |
| `-Color` | off | ANSI colors: labels gray, errors red, warnings yellow, normal cyan. |
| `-Ascii` | off | `*` error, `x` warning, `o` normal instead of Unicode `█`, `▓`, `▒`; automatic when the console encoding cannot show block characters. |
| `-AsObject` | off | Emits `LogTimelineBucket` objects; ignores `-Width`, `-Color`, and `-Ascii`. |

Rendered lines show a local time label (`MM-dd`, `MM-dd HH:mm`, `HH:mm`, or `HH:mm:ss` based on bucket span), the bar scaled against the busiest bucket, the count, and optional `E:<errors>` / `W:<warnings>`. The timeline honors `-Level`, `-Pattern`, `-After`, `-Before`, and `-Source`. With `-AsObject`, each bucket has local `Start`/`End`, `Count`, `ErrorCount`, `WarningCount`, zero-valued `Focus*` properties, and `Outside*` counts for entries excluded by `-After`/`-Before`; rendered bars show only the in-range counts.

## Live mode

`Open-LogFile -LiveMode` starts a file watcher for text log files. Appended lines are parsed into the existing source, so later queries see them. The command returns after initial indexing and offers no event stream; poll in your own loop.

```powershell
Open-LogFile -Path .\app.log -LiveMode
Get-LogSource | Format-Table DisplayName, EntryCount, IsLiveMode
Get-LogEntries -Level Error | Select-Object -Last 10 Timestamp, Message
Close-LogFile -All
```

Run the last two commands again after the application appends lines. Verified with a JSON Lines copy: one appended object increased `EntryCount` from 1 to 2 after about a second. Limitations: binary parsers such as EVTX are not watched even though `IsLiveMode` is set; rotation or truncation is not specially handled (the design assumes files that grow by appending); `Close-LogFile` stops the watcher.

## Practical recipes

These examples were run against the demo files.

**Error digest HTML report.** Export JSON Lines errors and print overall counts:

```powershell
Open-LogFile .\sample-app-universal.log, .\sample-service-jsonlines.json, .\sample-ccmexec-cmtrace.log | Out-Null
Export-Log -Path .\error-report.html -Format Html -Level Error,Critical -Source '*.json' -Verbose
Get-LogStatistics | Select-Object TotalEntries, ErrorCount, WarningCount, LogDurationFormatted
Close-LogFile -All
```

The report has 501 rows (about 89 KB); the summary prints `54556`, `1764`, `4049`, `5h 43m`.

**Triage a time window.** On a UTC+2 demo system the window holds 33 rows:

```powershell
Open-LogFile .\sample-service-jsonlines.json | Out-Null
$window = Get-LogEntries -Level Error -Pattern 'timeout' -After '2026-08-03 08:00:00' -Before '2026-08-03 08:30:00'
$window | Measure-Object
$window | Select-Object -First 3 Timestamp, Level, SourceFileName, Message
Close-LogFile -All
```

**Top timeout durations with regex.**

```powershell
Open-LogFile .\sample-service-jsonlines.json | Out-Null
Search-Log -Pattern 'timeout after \d+s' -UseRegex |
    Group-Object Message | Sort-Object Count -Descending |
    Select-Object -First 3 Count, Name
Close-LogFile -All
```

The top groups are `timeout after 118s` (15), `timeout after 110s` (13), and `timeout after 94s` (11).

**Pipeline-mode subset statistics.**

```powershell
Open-LogFile .\sample-app-universal.log | Out-Null
Get-LogEntries -Level Warning | Select-Object -First 500 |
    Get-LogStatistics | Select-Object TotalEntries, WarningCount
Close-LogFile -All
```

This reports 500 entries and 500 warnings. Piped entries need no store for in-memory steps.

**Timeline buckets for reports.**

```powershell
Open-LogFile .\sample-app-universal.log, .\sample-service-jsonlines.json, .\sample-ccmexec-cmtrace.log | Out-Null
Get-LogTimeline -BucketCount 8 -AsObject |
    Format-Table Start, End, Count, ErrorCount, WarningCount -AutoSize
Close-LogFile -All
```

The six hourly rows are 12,375 (232 E, 953 W), 12,342 (923 E, 876 W), 12,410 (259 E, 962 W), 8,180 (163 E, 583 W), 5,359 (117 E, 384 W), and 3,890 (70 E, 291 W).

**Live file check.**

```powershell
Open-LogFile -Path .\app.log -LiveMode | Out-Null
Get-LogSource | Format-Table DisplayName, ParserName, EntryCount, IsLiveMode
Get-LogEntries -Level Error | Select-Object -Last 5 Timestamp, Level, Message
Close-LogFile -All
```

## Error cases and troubleshooting

Errors are non-terminating error records, so later items and commands continue unless you use `-ErrorAction Stop`. Parameter validation errors (such as `-Width 5`, `-BucketCount 0`, or an unsupported `-Format`) occur before the cmdlet body runs.

| Error ID / symptom | Cmdlets | Cause and resolution |
|---|---|---|
| `NoSources` | `Get-LogEntries`, `Search-Log`, `Get-LogStatistics`, `Get-LogAnalysis`, `Get-LogTimeline`, `Export-Log` | `No log files are loaded. Use Open-LogFile first.` Load files or use pipeline mode. `Get-LogSource` returns nothing without error. |
| `LoadFailed` mentioning `Universal Text` | `Open-LogFile` | No parser matched and the `Universal Text` fallback plugin is missing. Check `Get-LogParser`/`Get-LogPlugin`, install plugin folders under `plugins/<AssemblyName>/`, or reinstall from the release ZIP. |
| Warning `Plugin <name> could not be loaded.` | `Get-LogPlugin` | A plugin assembly is broken or lacks a dependency; other plugins still work. |
| `FileNotFound` / `InvalidPath` | `Open-LogFile` | Missing or unresolvable path; other paths in the same command are still processed. |
| `SourceNotFound` | `Get-LogSource`, `Close-LogFile`, `Get-LogEntries`, `Get-LogTimeline`, `Export-Log` | No loaded source matches the path or `-Source` pattern; use `Get-LogSource` to see loaded sources. |
| `InvalidTimeRange` | `Get-LogEntries`, `Get-LogTimeline`, `Export-Log` | `-Before must not be earlier than -After.` |
| `InvalidRegex` / `RegexTimeout` | `Search-Log` | Invalid .NET regex, or matching exceeded the 250 ms timeout. |
| `ExportFailed` | `Export-Log` | Destination could not be written (for example missing parent folder). Check `-Path`; existing files are overwritten silently. |
| No output, no error | `Get-LogEntries`, `Search-Log`, `Export-Log` | Zero matches. An export still writes a file with headers and no data rows. |

If a missing plugin was the cause, fix the `plugins` folder and start a new PowerShell process: the module runtime loads plugin assemblies once per process.

## Culture and formatting

PowerShell displays `DateTime` and numeric properties with the current culture. On a German system the same statistics show `03.08.2026 08:00:01`, `9538,4871664926`, and `1,2s`; English systems show different date order and decimal dots. The screenshots use German localization (`03.08.2026`); that is expected. For robust scripts, process properties rather than formatted strings, use `-AsObject` for timeline data, pass explicit ISO-style dates to `-After`/`-Before` (local time when no offset is supplied), and format report values with a fixed culture. `Get-LogEntries -Color`, timeline labels and counts, and export metadata (`Exported`, `Entries`) use invariant formatting; export data-row timestamps use the current culture.
