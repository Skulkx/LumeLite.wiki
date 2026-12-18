# LumeLite PowerShell Cmdlet Reference

The `LumeLite.PowerShell` module exports **11 cmdlets**. This page is the complete reference for their parameters, defaults, return values, pipeline behavior, and error cases. For task-oriented walkthroughs and verified examples with the demo logs, see the [PowerShell Guide](PowerShell-Guide); for installation, see [Install-PowerShell](Install-PowerShell).

All cmdlets are compiled `PSCmdlet` classes, so they support the PowerShell common parameters such as `-Verbose`, `-ErrorAction`, `-WarningAction`, and `-ErrorVariable`. Command errors are written as non-terminating error records unless you choose `-ErrorAction Stop`. In the syntax blocks below, common parameters are omitted. `<...>` marks a required value and `[...]` an optional value.

| Cmdlet | Reads or changes | Pipeline input | Output |
|---|---|---|---|
| `Open-LogFile` | Loads files into the shared store | `string[]` paths | `LogSource` per file |
| `Get-LogSource` | Lists loaded sources | `string[]` paths | `LogSource` |
| `Close-LogFile` | Removes sources and releases files | paths or objects with `FilePath` | `LogSource` only with `-PassThru` |
| `Get-LogEntries` | Filters the store or piped entries | `LogEntry` objects | `LogEntry` or `string` with `-Color` |
| `Search-Log` | Searches the store or piped entries | `LogEntry` objects | `LogEntry` |
| `Get-LogStatistics` | Computes statistics for the store or piped entries | `LogEntry` objects | `LogStatistics` |
| `Get-LogAnalysis` | Runs all record analyzers on the store | none | `AnalysisResult` |
| `Get-LogTimeline` | Builds timeline bars or buckets from the store | none | `string` or `LogTimelineBucket` |
| `Export-Log` | Writes filtered entries to CSV, TXT, or HTML | `LogEntry` objects | none (writes a file) |
| `Get-LogParser` | Lists registered parsers | none | `ILogParser` |
| `Get-LogPlugin` | Lists loaded plugins and load warnings | none | `LoadedPluginInfo` plus warnings |

## Shared filter parameters

`Get-LogEntries`, `Get-LogTimeline`, and `Export-Log` share these five optional parameters. They all default to "do nothing", so omitting them applies no restriction. In store mode they are translated into a `FilterSpec` and evaluated in one `FilterEngine` pass. In pipeline mode (`Get-LogEntries` and `Export-Log` with `LogEntry` input) they are evaluated in memory with the same semantics.

| Parameter | Type | Default | Behavior |
|---|---|---|---|
| `-Level` | `LogLevel[]` | All levels when omitted or empty | Any listed level matches. Valid names: `Trace`, `Debug`, `Info`, `Warning`, `Error`, `Critical`, `Unknown`. Example: `-Level Error,Warning`. |
| `-Pattern` | `string` | No text filter | Case-insensitive substring. A leading `!` negates the match. See details below. |
| `-After` | `DateTime` | No lower bound | Inclusive lower local-time bound. Entries without a timestamp pass. |
| `-Before` | `DateTime` | No upper bound | Inclusive upper local-time bound. Entries without a timestamp pass. |
| `-Source` | `string[]` | All sources | Restricts to loaded sources by path, file name, relative path, or wildcard. See matching rules below. |

### `-Pattern` matching and `!` negation

- Matching is a case-insensitive literal substring check, not a regular expression and not a wildcard match. In the store and pipeline paths, `-Pattern` is matched against the entry's full `RawLine`, its `Message`, and its `Category`.
- A leading `!` inverts the check: entries containing the remaining text are excluded. For example, `-Pattern '!debug'` returns entries that do not contain `debug` anywhere in raw line, message, or category. The `!` must be the first character; leading whitespace before it makes it an ordinary substring.
- Only the first `!` is treated as negation; further `!` characters are part of the text. If the text after `!` is empty or whitespace (for example `!` or `!   `), no text filter is applied. `-Pattern ''` or whitespace also applies no text filter.
- Special characters have no special meaning in `-Pattern` (use `Search-Log -UseRegex` for regular expressions).

### `-After` / `-Before` time semantics

- Values are local times. A `DateTime` with `Kind = Local` is converted to UTC; `Kind = Utc` is kept; `Kind = Unspecified` (the usual result of parsing a date string without an offset) is treated as local time.
- Both bounds are inclusive: an entry passes when `After <= Timestamp <= Before`. Both bounds are optional; omit either one for an open-ended range.
- Entries without a timestamp always pass the time filter, even when both bounds are set.
- If `-Before` is earlier than `-After`, the cmdlet writes an `InvalidTimeRange` error (`-Before must not be earlier than -After.`) and processes nothing.
- Sub-second precision matters. The demo entry at `08:00:01.665` is included by `-After '2026-08-03 08:00:01'` but excluded by `-Before '2026-08-03 08:00:01'` because `08:00:01` means `08:00:01.000`. Use fractional seconds such as `'2026-08-03 08:00:01.665'` or use the next second as the upper bound.

### `-Source` and wildcard matching

The same matching function is used by `-Source` and by `-Path` on `Get-LogSource` and `Close-LogFile`. For each pattern, matching is case-insensitive and any match is enough:

1. Exact equality with the loaded file's full `FilePath` or its file name (`Path.GetFileName`).
2. If the pattern contains no PowerShell wildcard characters (`*`, `?`, `[`), the pattern is also resolved to a full path against the current PowerShell location (like `.\logs\app.log`) and compared with the full path or file name.
3. If the pattern contains wildcard characters, a PowerShell `WildcardPattern` with `IgnoreCase` is tested against both the full `FilePath` and the file name. These are PowerShell wildcards, not regular expressions: `-Source '*.json'`, `-Source '*service*'`, or `-Source 'C:\logs\2026-*.log'`.

A file name without a directory matches any loaded file with that name, even if it was loaded from another directory. If two loaded files share a file name, use a full path to select one. For the store cmdlets (`Get-LogEntries`, `Get-LogTimeline`, `Export-Log`), if no loaded source matches any `-Source` pattern, the cmdlet writes a `SourceNotFound` error (`No loaded log source matches -Source.`) and produces no output or file. In pipeline mode, `-Source` is matched against each entry's `SourceFile` path using the same rules.

## Formatting and return-type notes

The module includes formatting definitions (`LumeLite.PowerShell.ps1xml`):

- `LogEntry` uses a table with `Timestamp`, `Level`, `Category`, `Message`, `Source`; narrow consoles can clip the last column.
- `LogSource` uses a table with `DisplayName`, `Parser`, `Entries`, `Live`, `FilePath`. When a table does not fit the host width, PowerShell may show a list instead.
- `LogStatistics` and `AnalysisResult` use list views.
- `LogTimelineBucket` uses a table with `Start`, `End`, `Count`, `Errors`, `Warnings`.
- `LoadedPluginInfo` uses a table with `Id`, `DisplayName`, `Version`, `AssemblyName`.

Use `Select-Object` or `Format-Table` in scripts when you need stable columns. PowerShell displays `DateTime` and floating-point values with the current culture (for example `03.08.2026 08:00:01` and `9538,4871664926` on a German system). See the culture section in the [PowerShell Guide](PowerShell-Guide).

## Open-LogFile

Indexes one or more files into the shared `LogStore` and outputs a `LogSource` summary for each file. This is the entry point for all store-mode cmdlets.

```powershell
Open-LogFile [-Path] <string[]> [-LiveMode] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Path` | `string[]` | None | Yes, position 0 | Accepts pipeline input. Relative and provider paths are resolved against the current PowerShell location. |
| `-LiveMode` | `SwitchParameter` | Off | No | Watches text files for appended lines. |

**Behavior**

- Paths are resolved with PowerShell's path resolver. A path that cannot be resolved writes an `InvalidPath` error; a path that does not exist writes `FileNotFound` (`File not found: <path>`). Both are non-terminating and the remaining paths in the command are still processed.
- If the resolved path is already loaded, no second copy is indexed: the cmdlet writes the existing `LogSource` and emits the verbose message `Already loaded: <path>`.
- `LoadFileAsync` runs to completion before the cmdlet continues. Failures are reported as `LoadFailed` errors. For example, when the parser plugins are missing this carries the message `No parser matched '<file>' and the 'Universal Text' parser plugin is not loaded.`
- `-LiveMode` sets `IsLiveMode` on the source and starts a `FileSystemWatcher` for text parsers. Binary parsers such as EVTX are not watched. Newly appended lines are parsed into the store in the background; there is no event or blocking stream, so query again to see new entries.

**Returns** `LumeLite.Core.Models.LogSource` with these properties: `FilePath`, `DisplayName` (file name), `ColorHex` (ARGB color assigned to the source), `ParserName`, `IsLiveMode`, `IsActive`, `LastFileSize`, and `EntryCount`.

**Examples**

```powershell
Open-LogFile .\logs\app.log, .\logs\api.log
Get-ChildItem .\logs\*.log | Open-LogFile -LiveMode
Open-LogFile .\logs\app.log | Select-Object DisplayName, ParserName, EntryCount
```

## Get-LogSource

Lists loaded sources, optionally filtered by path, file name, or wildcard.

```powershell
Get-LogSource [[-Path] <string[]>] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Path` | `string[]` | None | No, position 0 | Accepts pipeline input. Uses the same matching rules as `-Source`. |

**Behavior**

- Without `-Path`, returns all loaded sources ordered by load/slice index and then by display name.
- With `-Path`, returns matching sources (`DistinctBy FilePath`). If nothing matches, writes a `SourceNotFound` error (`No loaded log source matches the specified path.`) and no objects.
- When invoked inside a pipeline with empty input and no explicit `-Path`, it emits nothing instead of listing all sources.

**Returns** `LumeLite.Core.Models.LogSource` objects with the same properties as `Open-LogFile`.

**Examples**

```powershell
Get-LogSource | Format-Table DisplayName, ParserName, EntryCount, IsLiveMode, FilePath
Get-LogSource -Path '*.json'
Get-LogSource -Path '.\logs\app.log'
```

## Close-LogFile

Removes loaded sources from the shared store, disposes their memory-mapped files, and stops live watchers.

```powershell
Close-LogFile [[-Path] <string[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
Close-LogFile -All [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Path` | `string[]` | None | No (Path parameter set), position 0 | Accepts pipeline input by value and by property name; aliases `FilePath` and `FullName`. Uses the source matching rules above. |
| `-All` | `SwitchParameter` | Off | Yes in the All parameter set | Closes every loaded source. Cannot be combined with `-Path`. |
| `-PassThru` | `SwitchParameter` | Off | No | Emits a `LogSource` for each closed source. |

**Behavior**

- Supports `ShouldProcess` (`SupportsShouldProcess = true`, `ConfirmImpact = Medium`): `-WhatIf` previews each close (`Close log file` on the full path), `-Confirm` prompts, and with the default `$ConfirmPreference = High` no prompt appears. The action is invoked with the full file path as target.
- `-All` removes all currently loaded sources once per invocation. With `-Path`, all matching sources are removed; if none match, a `SourceNotFound` error is written (`No loaded log source matches -Path.`).
- Calling it without `-Path` and without `-All` is a no-op. Closing emits no output unless `-PassThru` is specified; `-Verbose` reports `Closed <path>`.
- Because a real `LogSource` has a `FilePath` property, `Get-LogSource | Close-LogFile` binds through `ValueFromPipelineByPropertyName`.

**Returns** Nothing by default; `LogSource` objects with `-PassThru`.

**Examples**

```powershell
Close-LogFile -Path '*.json' -PassThru
Close-LogFile -All -WhatIf
Get-LogSource -Path 'app.log' | Close-LogFile
```

## Get-LogEntries

Streams log entries that match the filters, either from the loaded store or from `LogEntry` objects received through the pipeline.

```powershell
Get-LogEntries [-Level <LogLevel[]>] [-Pattern <string>] [-After <DateTime>] [-Before <DateTime>]
    [-Source <string[]>] [-InputObject <LogEntry[]>] [-Color] [-Highlight <string[]>] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Level`, `-Pattern`, `-After`, `-Before`, `-Source` | See shared filter parameters | No restriction | No | Shared filters; apply in both store and pipeline mode. |
| `-InputObject` | `LogEntry[]` | None | No | Accepts pipeline input. When supplied (or when upstream input is expected), the cmdlet filters those objects in memory. |
| `-Color` | `SwitchParameter` | Off | No | Emits ANSI-formatted strings instead of `LogEntry` objects and enables highlighting. |
| `-Highlight` | `string[]` | None | No | Additional message substrings to highlight. Effective only together with `-Color`. |

**Behavior**

- **Store mode** (no pipeline input): requires at least one loaded source, otherwise writes `NoSources` (`No log files are loaded. Use Open-LogFile first.`). It validates the time range (`InvalidTimeRange`) and `-Source` (`SourceNotFound`), runs one `FilterEngine.Apply` pass over the store, and materializes only matching rows as they are written to the pipeline. Order is the store's global chronological order. No full array of entries is allocated.
- **Pipeline mode**: each incoming `LogEntry` is tested against `-Level`, `-Pattern`, `-After`/`-Before`, and `-Source` using in-memory matching. An empty upstream pipeline produces nothing and does not query the store; no files need to be loaded in this mode.
- **`-Color`** formats each entry as a string with ANSI escape codes: local timestamp `yyyy-MM-dd HH:mm:ss`, level padded to 8 characters, category padded or truncated to 18 characters, message (with embedded newlines flattened to ` | ` or spaces), and `[<SourceFileName>]`. Level colors: Critical bold bright red (`1;91`), Error red (`31`), Warning yellow (`33`), Info cyan (`36`), Debug green (`32`), Trace bright black (`90`), Unknown magenta (`35`). A positive `-Pattern` plus all non-empty `-Highlight` terms are highlighted in the message only, case-insensitively, longest term first, with up to 256 spans; a negated `-Pattern` is not highlighted. Without `-Color`, `-Highlight` has no effect.
- `-Color` changes the return type from `LogEntry` objects to `string` values. Do not pipe colored output into `Export-Log` or other object-based cmdlets; PowerShell cannot bind those strings to the `LogEntry` pipeline parameter. Pipe `Get-LogEntries` without `-Color`, or call `Export-Log` with filters directly.

**Returns** `LumeLite.Core.Models.LogEntry` objects, or `System.String` lines with `-Color`. `LogEntry` properties: `Id`, `Timestamp` (local `DateTime?`), `Level`, `Message`, `Source`, `Category`, `ProcessId`, `ThreadId`, `RawLine`, `LineNumber`, `SourceFile`, `SourceFileName` (computed), `SourceColorHex`, and `IsTimelineBlockStart`.

**Examples**

```powershell
Get-LogEntries -Level Error,Warning -Pattern timeout -Source '*.json' | Select-Object -First 10
Get-LogEntries -Pattern '!debug' -After '2026-08-03 09:00:00' -Before '2026-08-03 10:00:00'
Get-LogEntries -Level Error -Pattern timeout -Color -Highlight refused,retry | Select-Object -First 20
Get-LogEntries | Select-Object -First 100 | Get-LogEntries -Level Error
```

## Search-Log

Searches entries for a literal substring or a regular expression in `Message` and `RawLine`.

```powershell
Search-Log [-Pattern] <string> [-UseRegex] [-InputObject <LogEntry[]>] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Pattern` | `string` | None | Yes, position 0 | Search text or, with `-UseRegex`, a .NET regular expression. |
| `-UseRegex` | `SwitchParameter` | Off | No | Uses `Regex` with `IgnoreCase` and a 250 ms match timeout instead of literal substring matching. |
| `-InputObject` | `LogEntry[]` | None | No | Accepts pipeline input. When supplied, only those entries are searched. |

**Behavior**

- Tests `entry.Message` and `entry.RawLine`, case-insensitively. It does not search `Category`. There is no negation or wildcard syntax; `!` is an ordinary character. Use `-UseRegex` for regex patterns such as `'timeout after \d+s'`.
- **Store mode** (no pipeline input): requires loaded sources (`NoSources`). It streams through all store entries (`MaterializeAll`) and emits matches; it does not apply filters from earlier `Get-LogEntries` calls. Pipe `Get-LogEntries` into `Search-Log` to search a filtered subset. The store scan runs once per invocation.
- **Pipeline mode**: searches the objects passed in. An empty upstream pipeline yields nothing and does not search the store.
- An invalid regex writes `InvalidRegex` (category `InvalidArgument`) and stops processing. If a regex exceeds the 250 ms timeout, writes `RegexTimeout` (category `OperationTimeout`); in pipeline mode further entries are skipped.

**Returns** `LumeLite.Core.Models.LogEntry` objects for each matching entry.

**Examples**

```powershell
Search-Log -Pattern 'timeout after 74s'
Search-Log -Pattern 'timeout after \d+s' -UseRegex | Select-Object -First 5 Timestamp, Message
Get-LogEntries -Level Error | Select-Object -First 1000 | Search-Log -Pattern 'refused'
```

## Get-LogStatistics

Computes an aggregate `LogStatistics` object over the loaded store or over piped entries.

```powershell
Get-LogStatistics [-InputObject <LogEntry[]>] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-InputObject` | `LogEntry[]` | None | No | Accepts pipeline input. Entries are collected and summarized when the pipeline ends. |

**Behavior**

- **Store mode** (no pipeline input): requires loaded sources (`NoSources`). Runs `StatisticsService.Compute` over the whole store in one record-level scan without materializing entries. There are no filter parameters; statistics always describe all loaded entries and all loaded sources, regardless of any filter you used elsewhere. Writes one `LogStatistics` object.
- **Pipeline mode**: collects incoming `LogEntry` objects and computes statistics over exactly those entries at `EndProcessing`. An empty upstream pipeline produces an empty `LogStatistics` object (`TotalEntries` = 0), not store statistics. `PerSourceStats` is empty in pipeline mode because no source list is supplied.

**Returns** one `LumeLite.Core.Models.LogStatistics` object.

| Property | Meaning |
|---|---|
| `TotalEntries` | Number of entries summarized |
| `CriticalCount`, `ErrorCount`, `WarningCount`, `InfoCount`, `DebugCount`, `TraceCount`, `UnknownCount` | Count per level |
| `EntriesWithTimestamp` | Entries that have a timestamp |
| `FirstEntry`, `LastEntry` | Earliest and latest timestamp (`DateTime?`) |
| `LogDuration`, `LogDurationFormatted` | Span (`TimeSpan?`), and English formatted text such as `5h 43m`, `2.0 days`, `1m 5s`, or `—` |
| `ErrorRatio`, `WarningRatio` | Fractions from 0 to 1 |
| `EntriesPerHour`, `ErrorsPerHour`, `EntriesPerMinute` | Rate values |
| `BusiestMinuteStart`, `BusiestMinuteCount` | Busiest minute and its entry count |
| `BusiestHourStart`, `BusiestHourCount` | Busiest hour and its entry count |
| `LongestSilence`, `LongestSilenceFormatted` | Longest gap between consecutive timed entries |
| `PerSourceStats` | List of `SourceStat`: `FileName`, `ColorHex`, `TotalEntries`, `ErrorCount`, `WarningCount`, `ParserName`, `ErrorRatio`, `WarningRatio` |
| `TopCategories` | Up to 8 `CategoryStat` items: `Name`, `Count`, `Ratio` |
| `TopErrors` | Up to 5 `MessageStat` items: `Message` (normalized numbers/paths/IDs, truncated to 90 characters plus `…`), `Count`, `Level` |

The default list view defined in the formatting file shows 20 properties; `ErrorRatio`, `WarningRatio`, `LogDuration`, `EntriesPerMinute`, `BusiestHourStart`, `BusiestHourCount`, and `LongestSilence` are omitted from that view but are available through `Format-List *` or `Select-Object`.

**Examples**

```powershell
Get-LogStatistics | Format-List TotalEntries, ErrorCount, WarningCount, LogDurationFormatted
Get-LogStatistics | Select-Object -ExpandProperty PerSourceStats | Format-Table
Get-LogEntries -Level Error | Get-LogStatistics | Select-Object TotalEntries, ErrorCount
```

## Get-LogAnalysis

Runs every registered record analyzer over the loaded store in one scan and returns its findings.

```powershell
Get-LogAnalysis [[-Analyzer] <string[]>] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Analyzer` | `string[]` | None (all results) | No, position 0 | Alias `Name`. Filters results by analyzer display name; matching is case-insensitive exact match, substring match when no wildcard is present, or PowerShell wildcard match (`Known*`, `Repeated*`). |

**Behavior**

- Requires loaded sources (`NoSources`); there is no pipeline input.
- Calls `LogService.RunAnalysis` with all registered analyzer factories; fresh analyzer instances are created for each run. Analyzers include a statistics collector in the same scan, but only `AnalysisResult` findings are returned by this cmdlet.
- Results are ordered by `Severity` descending (Critical, Error, Warning, Info for findings produced by the built-in analyzers). `-Analyzer` is applied to `AnalyzerName` after the run.
- Registered analyzer display names with the bundled module: `Known Error Patterns`, `Repeated Message Detection`, `Log Profile`, `Android Stability`, `Android Performance`, `Android Security and Radio`, `Android Resources`, and `Android Battery`. Analyzer display names and finding titles are English. The Android analyzers produce findings only on logs that contain the corresponding Android logcat signals.

**Returns** `LumeLite.Core.Models.AnalysisResult` objects with these properties:

| Property | Meaning |
|---|---|
| `AnalyzerName` | Display name of the analyzer, for example `Known Error Patterns` |
| `Title` | Short finding title, for example `Timeout (501x)` |
| `Description` | Explanation text |
| `SuggestedFix` | Optional suggested fix (`string?`) |
| `Severity` | `LogLevel`: typically `Critical`, `Error`, `Warning`, or `Info` |
| `RelatedEntryIds` | `List<long>` of `LogEntry.Id` values related to the finding |
| `DetectedAt` | Local timestamp when the run produced the result |

**Examples**

```powershell
Get-LogAnalysis | Format-Table Severity, AnalyzerName, Title -AutoSize
Get-LogAnalysis -Analyzer 'Known*' | Format-List Severity, AnalyzerName, Title, Description, SuggestedFix
Get-LogAnalysis -Analyzer 'Repeated*', 'Log Profile'
```

## Get-LogTimeline

Builds timeline buckets from the loaded store using the shared filters, and either renders text bars or returns the raw bucket objects.

```powershell
Get-LogTimeline [-Level <LogLevel[]>] [-Pattern <string>] [-After <DateTime>] [-Before <DateTime>]
    [-Source <string[]>] [-BucketCount <int>] [-Width <int>] [-Color] [-Ascii] [-AsObject] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Validation / notes |
|---|---|---|---|---|
| `-Level`, `-Pattern`, `-After`, `-Before`, `-Source` | See shared filter parameters | No restriction | No | Shared filters. Only store mode; there is no pipeline input. |
| `-BucketCount` | `int` | `120` | No | Target maximum bucket count; must be 1–4096. |
| `-Width` | `int` | `50` | No | Bar width in characters; must be 10–200. |
| `-Color` | `SwitchParameter` | Off | No | Adds ANSI color codes to the rendered bars. |
| `-Ascii` | `SwitchParameter` | Off | No | Forces ASCII fill characters. |
| `-AsObject` | `SwitchParameter` | Off | No | Returns raw `LogTimelineBucket` objects; `-Width`, `-Color`, and `-Ascii` are then ignored. |

**Behavior**

- Requires loaded sources (`NoSources`); validates the time range (`InvalidTimeRange`) and source patterns (`SourceNotFound`).
- Runs the same single `FilterEngine` pass as `Get-LogEntries` with `TimelineBucketCount = BucketCount` and a local wall-clock alignment offset. Buckets cover the loaded store's time span (earliest to latest timestamp) and are snapped to a local clock-aligned width chosen from the ladder 1s, 2s, 5s, 10s, 15s, 30s, 1m, 2m, 5m, 15m, 30m, 1h, 3h, 6h, 12h, 1d, then doubling. The returned count is therefore often smaller than `-BucketCount` (for example `-BucketCount 8` on the demo logs returns 6 hourly buckets). The bucket array is capped at 4,096.
- `Count` counts entries matching all filters inside the bucket; `ErrorCount` counts Critical and Error entries; `WarningCount` counts Warning entries. With `-After`/`-Before`, entries outside the time bounds are not counted in `Count`; instead they populate the `Outside*` properties described below.
- **Rendered mode** (default): emits one string per bucket. Each line has a local time label, two spaces, a bar, the bucket count, and optional `E:<n>` / `W:<n>` suffixes. The label format depends on bucket width: `MM-dd` for a day or more, `MM-dd HH:mm` for an hour or more, `HH:mm` for a minute or more, and `HH:mm:ss` otherwise. Bar segments are sized against the busiest bucket and scaled to `-Width`: errors use the red segment (Unicode `█`, ASCII `*`), warnings yellow (Unicode `▓`, ASCII `x`), and normal entries cyan (Unicode `▒`, ASCII `o`). Plain output has no ANSI codes; `-Color` wraps label (`90`), errors (`31`), warnings (`33`), and normal bars (`36`) with ANSI codes and resets. `-Ascii` is applied automatically when the console encoding cannot represent the block characters. Counts in the line are formatted with invariant culture (`N0`, for example `12,375`).
- **`-AsObject` mode**: emits one object per bucket instead of rendering. This is the mode to use for calculations and reports.

**Returns** one rendered `System.String` per bucket by default, or `LumeLite.PowerShell.Models.LogTimelineBucket` objects with `-AsObject`.

| `LogTimelineBucket` property | Meaning |
|---|---|
| `Start`, `End` | Local `DateTime` bucket boundaries |
| `Count`, `ErrorCount`, `WarningCount` | Matching entries in the bucket |
| `FocusCount`, `FocusError`, `FocusWarning` | Always 0 from PowerShell (no source-focus concept in the module) |
| `OutsideCount`, `OutsideError`, `OutsideWarning` | Entries excluded by `-After`/`-Before` that fall in this bucket; nonzero only when a time filter is used |

**Examples**

```powershell
Get-LogTimeline -BucketCount 48
Get-LogTimeline -BucketCount 48 -Color -Width 60
Get-LogTimeline -BucketCount 8 -Ascii -Width 20 -Level Error -Pattern timeout
Get-LogTimeline -BucketCount 8 -AsObject | Format-Table Start, End, Count, ErrorCount, WarningCount
```

## Export-Log

Exports filtered entries to a CSV, TXT, or HTML file.

```powershell
Export-Log -Path <string> [-Format <string>] [-Level <LogLevel[]>] [-Pattern <string>]
    [-After <DateTime>] [-Before <DateTime>] [-Source <string[]>] [-InputObject <LogEntry[]>] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Path` | `string` | None | Yes (named parameter; no position) | Destination file path, resolved with PowerShell's path resolver. |
| `-Format` | `string` | `Txt` | No | Validate set: `Csv`, `Txt`, `Html`. |
| `-Level`, `-Pattern`, `-After`, `-Before`, `-Source` | See shared filter parameters | No restriction | No | Shared filters; apply in store and pipeline mode. |
| `-InputObject` | `LogEntry[]` | None | No | Accepts pipeline input; matching piped entries are buffered until export. |

**Behavior**

- **Store mode** (no pipeline input): requires loaded sources (`NoSources`), validates filters (`InvalidTimeRange`, `SourceNotFound`), runs the store query, and streams matching entries directly to the output file without materializing them all. It writes metadata lines above the data in all three formats. `Severity` metadata is `All` or the supplied level names; `Time range` is `All` or the supplied bounds with `…` for an open end; `Sources` lists the display names of the loaded sources in scope.
- **Pipeline mode**: filters each piped `LogEntry` in memory and buffers all matches until `EndProcessing`, then writes the file **without** metadata header lines (CSV still has its column header row; TXT has only data lines; HTML has the table without the metadata block). Prefer store mode for large exports because pipeline mode holds the matches in memory. An empty upstream pipeline writes an empty export file.
- **File overwrite**: the file is created with UTF-8 (no BOM) using create/truncate semantics, so an existing file at `-Path` is overwritten silently. The parent directory must exist. Any I/O failure writes an `ExportFailed` error (category `WriteError`) and no success object is emitted; use `-Verbose` to print `Exported entries to <path>` on success.
- Do not pipe `Get-LogEntries -Color` into `Export-Log`: colored output is strings, not `LogEntry` objects, and binding fails. Call `Export-Log` with filters directly or pipe `Get-LogEntries` without `-Color`.

**Output formats**

| Format | Layout |
|---|---|
| `Csv` | Store mode starts with `# LumeLite Export` and `# ` metadata lines (`Exported`, `Filter`, `Severity`, `Time range`, `Sources`, `Entries`), then `Timestamp,Level,Category,Source,Message`. Each row contains timestamp `yyyy-MM-dd HH:mm:ss` or empty, level enum name, category or empty, source file name, and message. Fields are quoted when they contain commas, quotes, or newlines; a field beginning with `=`, `+`, `-`, `@`, tab, CR, or LF (after optional leading whitespace) is prefixed with `'` to prevent spreadsheet formula injection. |
| `Txt` | Store mode writes the same `# ` metadata lines followed by a blank line (pipeline mode has neither). Each data line is `<timestamp or 19 spaces>  <Level padded to 8>  <Category padded/truncated to 20>  <Message>`. No source file column is included. |
| `Html` | A standalone UTF-8 HTML document with a dark table style, `<title>LumeLite Export</title>`, and a table with `Timestamp`, `Level`, `Category`, `Source`, `Message`. Store mode adds a `<header class="export-meta">` block containing the metadata; pipeline mode omits it. Values are HTML-encoded and level cells carry classes (`CRITICAL`, `ERROR`, `WARNING`, `INFO`, `DEBUG`, `TRACE`) for coloring. |

The metadata `Exported` timestamp is invariant `yyyy-MM-dd HH:mm:ss`; the `Entries` line reads `<count> filtered of <shown> shown, <total> total` (counts invariant with commas). Entry timestamps in the data rows are formatted with the current culture's date/time formatting.

**Examples**

```powershell
Export-Log -Path .\errors.csv -Format Csv -Level Error,Critical -Pattern timeout -Source '*.json'
Export-Log -Path .\errors.html -Format Html -Level Error -After '2026-08-03 09:00:00'
Get-LogEntries -Level Warning | Select-Object -First 100 | Export-Log -Path .\warnings.txt -Format Txt
Export-Log -Path .\last-hour.csv -Format Csv -After '2026-08-03 12:00:00' -Before '2026-08-03 13:00:00'
```

## Get-LogParser

Lists the parsers currently registered from loaded parser plugins.

```powershell
Get-LogParser [[-Name] <string[]>] [<CommonParameters>]
```

| Parameter | Type | Default | Required | Notes |
|---|---|---|---|---|
| `-Name` | `string[]` | None | No, position 0 | Filters by parser name: case-insensitive exact match, substring match when no wildcard is present, or PowerShell wildcard match. |

**Behavior**

- Does not require loaded files. Parsers are sorted by `Priority` descending and then by `Name`. With the bundled plugins there are 15 parsers:

| Parser `Name` | `Priority` | `SupportedExtensions` | `RequiresFilePath` |
|---|---|---|---|
| `Windows Event Log (EVTX)` | 1000 | `.evtx` | True |
| `ETW CSV (tracerpt)` | 950 | `.csv`, `.log` | False |
| `Docker/Kubernetes JSON` | 900 | `.json`, `.log` | False |
| `JSON Lines` | 850 | `.json`, `.jsonl`, `.ndjson`, `.log` | False |
| `W3C Extended` | 800 | `.log`, `.txt`, `.w3c` | False |
| `Apache/Nginx Combined` | 750 | `.log`, `.access`, `.txt` | False |
| `Log4j/Log4net/NLog` | 700 | `.log`, `.txt`, `.out` | False |
| `CSV Auto-Detect` | 650 | `.csv` | False |
| `Android Logcat` | 600 | `.log`, `.txt`, `.logcat` | False |
| `SQL Server Error Log` | 550 | `.log`, `.txt` | False |
| `CMTrace` | 500 | `.log`, `.lo_` | False |
| `Syslog` | 450 | `.log` | False |
| `Journald` | 400 | `.log`, `.journal`, `.txt` | False |
| `Windows Event Log` | 350 | `.txt`, `.csv`, `.log` | False |
| `Universal Text` | 0 | `.log`, `.txt`, `.out` | False |

**Returns** `ILogParser` objects. The user-facing properties are `Name`, `Description`, `SupportedExtensions`, `Priority`, and `RequiresFilePath` (the objects also expose parser methods). Format them explicitly with `Format-Table Name, Priority, SupportedExtensions` for stable output.

**Examples**

```powershell
Get-LogParser | Format-Table Name, Priority, SupportedExtensions -AutoSize
Get-LogParser -Name '*json*'
Get-LogParser -Name 'CMTrace'
```

## Get-LogPlugin

Lists the plugins loaded from the module's `plugins` folder and reports plugin load problems as warnings.

```powershell
Get-LogPlugin [<CommonParameters>]
```

**Behavior**

- Has no module-specific parameters. The plugin runtime is initialized once per PowerShell process from `plugins\<Name>\<Name>.dll` next to `LumeLite.PowerShell.dll`; each plugin loads in its own collectible assembly context, and a broken plugin does not stop the others.
- Emits one `LoadedPluginInfo` per loaded plugin, then emits each recorded plugin status message with `WriteWarning`. A broken plugin therefore appears as warning `Plugin <Name> could not be loaded.` If the `plugins` directory is missing, the cmdlet returns nothing without a warning.
- With the bundled parser plugins, eight plugins are reported:

| `Id` | `DisplayName` | `Version` | `AssemblyName` |
|---|---|---|---|
| `parser-cm-trace` | `CMTrace parser` | `1.0.0` | `ParserCmTrace` |
| `parser-csv` | `CSV and ETW CSV parsers` | `1.0.0` | `ParserCsv` |
| `parser-json` | `JSON log parsers` | `1.0.0` | `ParserJson` |
| `parser-linux-logs` | `Linux system log parsers` | `1.0.0` | `ParserLinuxLogs` |
| `parser-logcat` | `Android Logcat parser` | `1.0.0` | `ParserLogcat` |
| `parser-universal-text` | `Universal Text fallback parser` | `1.0.0` | `ParserUniversalText` |
| `parser-web` | `Web and log4net parsers` | `1.0.0` | `ParserWeb` |
| `parser-windows-logs` | `Windows log parsers` | `1.0.0` | `ParserWindowsLogs` |

**Returns** `LumeLite.PowerShell.Infrastructure.LoadedPluginInfo` objects with `Id`, `DisplayName`, `Version`, and `AssemblyName`; plus warning records for load failures.

**Examples**

```powershell
Get-LogPlugin
Get-LogPlugin -WarningAction SilentlyContinue | Format-Table Id, DisplayName, Version, AssemblyName
```

## Error identifiers

| Error ID | Cmdlets | Typical message / cause |
|---|---|---|
| `NoSources` | `Get-LogEntries`, `Search-Log`, `Get-LogStatistics`, `Get-LogAnalysis`, `Get-LogTimeline`, `Export-Log` | `No log files are loaded. Use Open-LogFile first.` |
| `FileNotFound` | `Open-LogFile` | `File not found: <full path>`; the remaining paths are still processed. |
| `InvalidPath` | `Open-LogFile` | The supplied path could not be resolved by PowerShell. |
| `LoadFailed` | `Open-LogFile` | Loading or parsing failed; for missing plugins the message names the missing `Universal Text` fallback parser. |
| `SourceNotFound` | `Get-LogSource`, `Close-LogFile`, `Get-LogEntries`, `Get-LogTimeline`, `Export-Log` | No loaded source matches the supplied path or `-Source` pattern (`No loaded log source matches ...`). |
| `InvalidTimeRange` | `Get-LogEntries`, `Get-LogTimeline`, `Export-Log` | `-Before must not be earlier than -After.` |
| `InvalidRegex` | `Search-Log` | The `-UseRegex` pattern is not a valid .NET regular expression. |
| `RegexTimeout` | `Search-Log` | A regex match exceeded the 250 ms timeout (`OperationTimeout`). |
| `ExportFailed` | `Export-Log` | The output file could not be written (`WriteError`), for example because the parent directory is missing. |

In addition, PowerShell raises parameter-binding errors before a cmdlet runs for invalid ranges (`-BucketCount` outside 1–4096, `-Width` outside 10–200) and for values outside the `-Format` validate set (`Csv`, `Txt`, `Html`).
