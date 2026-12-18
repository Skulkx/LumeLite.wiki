# Build a Parser Plugin

This walkthrough builds a complete, working LumeLite parser plugin for a small custom
log format called **Key-Value Log**. The plugin contributes one parser through
`IPluginHost.AddParser` and works unchanged in WPF, TUI and PowerShell, because parser
plugins only depend on `Core` (no UI types).

The example is deliberately not one of the formats listed on
[Supported Formats](Supported-Formats): its format marker is a header line `#KVLOG 1`.
The code on this page is verified to build with 0 warnings and its tests pass. For the
concepts behind plugin loading see [Plugin System](Plugin-System) and
[Developer Overview](Developer-Overview).

## What you are building

The Key-Value Log format looks like this (file extension `.kvlog`, or `.log` with the
header):

```text
#KVLOG 1
ts=2026-12-18T09:15:30.123 level=INFO component=Billing source=web01 message="Invoice 4711 sent"
ts=2026-12-18T09:15:31.500 level=WARN component=Mail source=web01 message="Retry 1 for invoice 4711"
ts=2026-12-18T09:15:33 level=ERROR component=Mail source=web01 message="Giving up on invoice 4711"
this line is malformed
```

Format rules used by the parser:

- The first line must be exactly `#KVLOG 1` (no leading blank lines); that header is
  what `CanParse` checks, so the parser never claims unrelated `.log` files.
- Following lines are whitespace-separated `key=value` pairs. Keys are
  case-insensitive. A value containing spaces must be double-quoted
  (`message="..."`); quotes are not unescaped and a quote cannot appear inside a value,
  so the message text is always a contiguous substring of the raw line.
- `ts` is local wall-clock time in `yyyy-MM-ddTHH:mm:ss` or
  `yyyy-MM-ddTHH:mm:ss.fff` form (no zone suffix). The parser converts it to UTC once.
- `level` is mapped with `LogLevelText.Parse` (`TRACE`/`VERBOSE`, `DEBUG`,
  `INFO`/`INFORMATION`, `WARN`/`WARNING`, `ERROR`/`ERR`, `CRIT`/`CRITICAL`/`FATAL`;
  anything else is `Unknown`).
- `component` becomes `LogEntry.Category`, `source` becomes `LogEntry.Source`,
  `message` becomes `LogEntry.Message`. A line without a usable `message` is preserved
  as a raw line with level `Unknown` and no timestamp instead of being dropped or
  throwing.

The plugin is one assembly with one plugin entry point and one parser:

```text
Plugins/ParserKeyValueLog/
  ParserKeyValueLog.csproj
  ParserKeyValueLogPlugin.cs
  KeyValueLogParser.cs
```

You can place this folder under `Plugins/` in the main repository (following the
existing `Plugins/Parser*` projects) or use it as a standalone project outside the
repository that references `Core/LumeLite.Core.csproj`. Keep the project/assembly name
equal to the plugin folder name: the loader only looks for
`plugins/<Name>/<Name>.dll`.

## How loading and parser selection work

```mermaid
sequenceDiagram
    participant Host as Host
    participant Loader as PluginLoader
    participant Plugin as ParserKeyValueLogPlugin
    participant PHost as PluginHost
    participant Registry as ParserRegistry
    participant Log as LogService
    participant Adapter as LegacyParserAdapter
    participant Store as LogStore

    Host->>Loader: LoadAll("plugins", host)
    Loader->>Loader: load DLL in collectible context
    Loader->>Plugin: Initialize(host)
    Plugin->>PHost: AddParser(new KeyValueLogParser())
    PHost->>Registry: Register(parser)
    Note over Registry: sorted by Priority descending, then Name
    Host->>Log: LoadFileAsync(path)
    Log->>Log: read first 8 KiB, take 10 non-empty lines
    Log->>Registry: GetBestParser(path, firstLines)
    Registry-->>Log: Key-Value Log
    Log->>Log: parser.ForFile(path)
    Log->>Adapter: wrap legacy ILogParser
    Log->>Adapter: ParseBlock(block, offset, firstLine, sink)
    Adapter->>Adapter: split block lines, call Parse(...)
    Adapter->>Store: LogRecord with UTC ticks or NoTimestamp
```

`ParserRegistry.GetBestParser` lowercases the file extension, checks parsers in
priority order (higher first), and requires both an extension match and
`CanParse(firstLines) == true`. The parser named literally `Universal Text` is skipped
until the end as the fallback; its priority stays `0`. If no parser matches and no
Universal Text fallback is loaded, loading fails with a clear
`InvalidOperationException` naming the missing fallback.

## Step 1: Create the project

Create `Plugins/ParserKeyValueLog/ParserKeyValueLog.csproj`:

```xml
<Project Sdk="Microsoft.NET.Sdk">

  <PropertyGroup>
    <TargetFramework>net10.0-windows</TargetFramework>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>enable</Nullable>
    <AssemblyName>ParserKeyValueLog</AssemblyName>
    <RootNamespace>LumeLite.Plugins.ParserKeyValueLog</RootNamespace>
  </PropertyGroup>

  <ItemGroup>
    <ProjectReference Include="..\..\Core\LumeLite.Core.csproj" />
  </ItemGroup>

</Project>
```

Why these settings:

- `net10.0-windows` matches the rest of the solution, and nullable/implicit usings
  match the existing parser plugin projects.
- The only reference is Core. Do not reference `WPF`, `TUI` or `PowerShell`; the plugin
  contract lives in `Core/Plugins` and is UI-free.
- `<AssemblyName>` determines the DLL name and therefore the required plugin folder
  name. Existing parser projects use the same plain `ProjectReference` pattern; the
  WPF/TUI/PowerShell build targets and release packaging remove `LumeLite.Core.dll`
  from the copied plugin output, and you should not copy Core into a plugin folder
  yourself. If you reference Core from a standalone project outside the repository,
  adjust the relative path to point at `Core/LumeLite.Core.csproj` (for example with an
  absolute path or a linked checkout).

If you add this project inside the main repository:

- Add it to `LumeLite.slnx` so the solution builds it.
- Add a `ParserPluginProject` entry in `build/ParserPlugins.targets` so local
  WPF/TUI/PowerShell builds build and auto-copy it into `plugins/ParserKeyValueLog/`.
- Add a `ProjectReference` to `Tests/LumeLite.Tests.csproj` so tests can instantiate
  the parser and plugin directly.
- Run `dotnet restore` once and commit the generated `packages.lock.json`; the repo sets
  `RestorePackagesWithLockFile` and CI restores in `--locked-mode`.
- The release workflow discovers every `Plugins/**/*.csproj` automatically and
  packages it as `ParserKeyValueLog-<version>-win-x64.zip` containing
  `plugins/ParserKeyValueLog/`. No workflow edit is needed.

## Step 2: The plugin entry point

Create `Plugins/ParserKeyValueLog/ParserKeyValueLogPlugin.cs`:

```csharp
using LumeLite.Core.Plugins;
using LumeLite.Plugins.Parsers;

namespace LumeLite.Plugins.ParserKeyValueLog;

public sealed class ParserKeyValueLogPlugin : ILogViewerPlugin
{
    public string Id => "parser-keyvalue-log";
    public string DisplayName => "Key-Value log parser";

    public void Initialize(IPluginHost host)
    {
        host.AddParser(new KeyValueLogParser());
    }

    public void Shutdown()
    {
    }
}
```

- `ILogViewerPlugin` requires a public parameterless constructor, `Id`, `DisplayName`,
  `Initialize(IPluginHost)` and `Shutdown()`. `Version` has a default implementation
  returning `"1.0.0"`, so it can be omitted; override it if your plugin versions
  independently.
- `Initialize` is called once by `PluginLoader` after the host is ready. Register every
  parser the assembly provides with `host.AddParser(...)`; a single plugin may register
  several parsers (the JSON plugin registers two, for example).
- Keep exactly one public parameterless `ILogViewerPlugin` implementation in the
  assembly. The loader picks the first qualifying type by full name if there are
  several and ignores the rest.
- `Shutdown` runs when the plugin is disposed on host exit. This parser has no
  resources to release, so it is a no-op. Do not block or throw in `Initialize` or
  `Shutdown`.

## Step 3: The parser

Create `Plugins/ParserKeyValueLog/KeyValueLogParser.cs`:

```csharp
using System.Globalization;
using LumeLite.Core.Interfaces;
using LumeLite.Core.Models;

namespace LumeLite.Plugins.Parsers;

public sealed class KeyValueLogParser : ILogParser
{
    public const string Header = "#KVLOG 1";

    private static readonly string[] TimestampFormats =
    [
        "yyyy-MM-dd'T'HH:mm:ss.fff",
        "yyyy-MM-dd'T'HH:mm:ss",
    ];

    public string Name => "Key-Value Log";
    public string Description => "Header-marked key=value log lines (#KVLOG 1)";
    public IEnumerable<string> SupportedExtensions => [".kvlog", ".log"];
    public int Priority => 200;

    public bool CanParse(string[] firstLines)
        => firstLines.Length > 0
           && string.Equals(firstLines[0].Trim(), Header, StringComparison.OrdinalIgnoreCase);

    public IEnumerable<LogEntry> Parse(IEnumerable<string> lines, string sourceFile)
    {
        long id = 0;
        int lineNumber = 0;

        foreach (string line in lines)
        {
            lineNumber++;

            if (lineNumber == 1 && string.Equals(line.Trim(), Header, StringComparison.OrdinalIgnoreCase))
                continue;
            if (string.IsNullOrWhiteSpace(line))
                continue;

            var fields = ParseFields(line);

            if (!fields.TryGetValue("message", out string? message) || string.IsNullOrEmpty(message))
            {
                yield return RawEntry(line, lineNumber, sourceFile, id++);
                continue;
            }

            LogLevel level = LogLevel.Unknown;
            if (fields.TryGetValue("level", out string? rawLevel) && rawLevel.Length > 0)
                level = LogLevelText.Parse(rawLevel);

            DateTime? timestamp = null;
            if (fields.TryGetValue("ts", out string? rawTs)
                && DateTime.TryParseExact(rawTs, TimestampFormats, CultureInfo.InvariantCulture,
                                          DateTimeStyles.None, out DateTime local))
            {
                // Log lines carry local wall-clock time without a zone. Convert it exactly
                // once, here, so the record store receives UTC ticks.
                timestamp = DateTime.SpecifyKind(local, DateTimeKind.Local).ToUniversalTime();
            }

            fields.TryGetValue("source", out string? source);
            fields.TryGetValue("component", out string? component);

            yield return new LogEntry
            {
                Id         = id++,
                Timestamp  = timestamp,
                Level      = level,
                Message    = message,
                Source     = source,
                Category   = component,
                RawLine    = line,
                LineNumber = lineNumber,
                SourceFile = sourceFile,
            };
        }
    }

    private static LogEntry RawEntry(string line, int lineNumber, string sourceFile, long id) => new()
    {
        Id         = id,
        Timestamp  = null,
        Level      = LogLevel.Unknown,
        Message    = line,
        RawLine    = line,
        LineNumber = lineNumber,
        SourceFile = sourceFile,
    };

    private static Dictionary<string, string> ParseFields(string line)
    {
        var fields = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        int i = 0;

        while (i < line.Length)
        {
            while (i < line.Length && char.IsWhiteSpace(line[i])) i++;
            if (i >= line.Length) break;

            int keyStart = i;
            while (i < line.Length && !char.IsWhiteSpace(line[i]) && line[i] != '=') i++;
            if (i >= line.Length || line[i] != '=')
            {
                // Token without '=': skip it and keep going instead of failing the line.
                continue;
            }

            string key = line[keyStart..i];
            i++; // skip '='

            string value;
            if (i < line.Length && line[i] == '"')
            {
                i++;
                int valueStart = i;
                while (i < line.Length && line[i] != '"') i++;
                value = line[valueStart..i];
                if (i < line.Length) i++; // skip closing quote
            }
            else
            {
                int valueStart = i;
                while (i < line.Length && !char.IsWhiteSpace(line[i])) i++;
                value = line[valueStart..i];
            }

            if (key.Length > 0) fields[key] = value;
        }

        return fields;
    }
}
```

### Contract details that matter

| Member | Notes |
|---|---|
| `Name` | Unique parser name (duplicates are ignored case-insensitively by `Register`). It is stored as the source's `ParserName`, used by `Get-LogParser`, and used to find the parser again for live tail. |
| `Description` | Shown in `Get-LogParser`. |
| `SupportedExtensions` | Lower-case extensions including the leading dot. `GetBestParser` compares them by exact match against the lower-cased file extension. This parser accepts `.kvlog` and `.log`; the strict header check keeps it from claiming unrelated `.log` files. |
| `Priority` | Higher values are tried first; ties are broken alphabetically by name. Built-in specific formats cover 350–1000 and Universal Text is the fallback at 0. `200` is positive (tried before the fallback) and below all specific built-ins. |
| `CanParse` | `LogService` passes the first 10 non-empty lines from the first 8 KiB of the file. Check a specific marker, handle an empty array without throwing, and do not allocate or perform I/O. Do not match generic timestamp/level patterns that Universal Text already handles. |
| `Parse` | The legacy line-enumeration contract. Return one `LogEntry` per input line (or skip blank/comment lines deliberately). It is called on blocks of a file, not always the whole file; for the adapter, `LineNumber` is 1-based over every line in the supplied sequence, including skipped lines. |
| `ForFile` | Default returns `this`. `SliceIndexer` parses blocks in parallel, so the parser must be immutable/stateless. For per-file context, override `ForFile` and return a fresh immutable parser instance (Android Logcat does this with the file's modification time). |
| `RequiresFilePath` / `ParseFile` | Stay `false`/unused for text formats. Only binary parsers such as EVTX override them. |

### How fields reach the record store

A legacy `ILogParser` is wrapped in `LegacyParserAdapter`. It converts each entry into a
40-byte `LogRecord` in the mapped file and later materialises `LogEntry` rows on demand.

- `Timestamp`: `null` means no timestamp and becomes `LogRecord.NoTimestamp`. When
  present, the store must get UTC ticks. This parser converts local wall-clock time to
  UTC itself (`DateTimeKind.Utc`), so it round-trips to the original local time in the
  UI. If a timestamp carries a zone or offset, parse it to UTC directly. Always parse
  with `CultureInfo.InvariantCulture` (or manually) so `de-DE` and `en-US` behave
  identically. The adapter also converts local/unspecified `DateTime` values, but doing
  the conversion in the parser makes the intent explicit and testable.
- `Level`: map through `LogLevelText.Parse` rather than string comparisons. Do not use
  `Level >= LogLevel.Error` anywhere: `LogLevel.Unknown` is declared last and matches.
  Use `IsAtLeastError()` / `IsWarningOrWorse()` from `LogLevelExtensions`.
- `Message`, `RawLine`: `RawLine` must be the original line. If `Message` is a
  contiguous substring of `RawLine`, the adapter stores it as a byte slice into the
  mapped file. If not (for example after unescaping or joining), the adapter stores it
  in a separate overflow table, which still works but uses more memory.
- `Category`, `Source`, `ThreadId`: interned into string tables. These, together with
  the fields above, are what the legacy adapter carries into `LogRecord`. `Id`,
  `ProcessId`, `SourceFile` and `SourceColorHex` are not carried by the legacy adapter;
  `LogFileSlice.Materialize` assigns IDs and the source file path itself.
- `LineNumber`: the adapter maps `LineNumber - 1` back to the block's line list to
  recover raw byte offsets and the physical line number. Increment it for every input
  line, including the header and blank lines you skip, or entries will point at the
  wrong raw line.
- Malformed input: never throw. Preserve unparseable lines as raw text with
  `LogLevel.Unknown` and no timestamp (or skip them if the format semantics say so).
  All parsers are expected to survive corrupt, truncated, binary and mutated input.

### Next step: the span path

`ILogParser` is the legacy contract. It still uses the memory-mapped record store,
global timeline, filters, search, analyzers and export, but `LegacyParserAdapter`
allocates a string per line. For high-volume formats, implement `ISpanLogParser`
(in `Core/Storage/ILogRecordSink.cs`) instead:

- `bool TryDetect(ReadOnlySpan<byte> head)` — content sniff over the first bytes.
- `void ParseBlock(ReadOnlySpan<byte> block, long blockOffset, int firstLineNumber,
  ILogRecordSink sink)` — parse raw bytes directly into `LogRecord` values; offsets are
  absolute file positions (`RawPosition = blockOffset + start`).
- `int FindRecordBoundary(ReadOnlySpan<byte> block, int from)` — override when entries
  span multiple physical lines, so parallel blocks are not split inside an entry.

`Plugins/ParserUniversalText/UniversalTextLogParser.cs` and
`Plugins/ParserCmTrace/CmTraceLogParser.cs` (the latter overrides
`FindRecordBoundary`) are complete, working examples. Do not implement both paths
differently; the span path is authoritative for indexing and the legacy `Parse` remains
for compatibility. Start with the legacy path above when you are learning the contract
or the file sizes are moderate.

## Step 4: Build and install

Build the plugin in Release:

```powershell
dotnet build Plugins/ParserKeyValueLog/ParserKeyValueLog.csproj -c Release
```

The output is `Plugins/ParserKeyValueLog/bin/Release/net10.0-windows/`, which contains
`ParserKeyValueLog.dll`, `ParserKeyValueLog.deps.json`, a `.pdb`, and a copy of
`LumeLite.Core.dll`. If the project is wired into `build/ParserPlugins.targets`, the
normal `dotnet build LumeLite.slnx` builds it and copies the plugin automatically into
`plugins/ParserKeyValueLog/` next to the WPF, TUI and PowerShell outputs.

For a standalone deployment, copy **only the plugin files** (not `LumeLite.Core.dll`,
not the `.pdb`) into a folder whose name matches the DLL name:

```powershell
$app = 'C:\Tools\LumeLite'   # folder with LumeLite.exe, LumeLite.TUI.exe or LumeLite.PowerShell.psd1
New-Item -ItemType Directory -Force "$app\plugins\ParserKeyValueLog" | Out-Null
Copy-Item .\Plugins\ParserKeyValueLog\bin\Release\net10.0-windows\ParserKeyValueLog.dll "$app\plugins\ParserKeyValueLog\"
Copy-Item .\Plugins\ParserKeyValueLog\bin\Release\net10.0-windows\ParserKeyValueLog.deps.json "$app\plugins\ParserKeyValueLog\"
```

If you built a standalone project outside the repository, replace the source path with
`.\bin\Release\net10.0-windows\...`. If your plugin has private NuGet dependencies,
publish or copy those dependency assemblies into the same plugin folder as well; Core
and other `LumeLite.*` assemblies always come from the host and must not be bundled.
Restart the host so `PluginLoader.LoadAll` runs again.

Test it:

- **WPF:** open the sample `.kvlog` file. The source card in the left panel shows the
  parser name `Key-Value Log`; the entries appear with levels, category/source fields
  and local timestamps, and the malformed line is kept as `Unparsed`/`Unknown`. A
  broken plugin would instead show `Plugin ParserKeyValueLog could not be loaded.` in
  the status bar.
- **TUI:** start the TUI, open the file; the source details show the parser name
  `Key-Value Log`.
- **PowerShell:** the release ZIP already bundles the built-in parser plugins under
  `plugins/` next to `LumeLite.PowerShell.psd1`; a custom plugin goes into
  `<module folder>\plugins\ParserKeyValueLog\`. Use a fresh PowerShell session (the
  module composes and loads plugins lazily on first cmdlet use) and check:

```powershell
Import-Module .\LumeLite.PowerShell.psd1
Get-LogParser
Get-LogPlugin
Open-LogFile .\sample.kvlog
Get-LogEntries | Format-Table Timestamp, Level, Category, Source, Message
```

`Get-LogParser` lists `Key-Value Log` with its extensions and priority; `Get-LogPlugin`
lists the loaded plugin and emits any load warnings.

## Step 5: Test the parser

The repository tests instantiate parser classes directly (the `Tests` project
references every plugin project). Save the following as
`Tests/Parsers/KeyValueLogParserTests.cs` and add
`<ProjectReference Include="..\Plugins\ParserKeyValueLog\ParserKeyValueLog.csproj" />`
to `Tests/LumeLite.Tests.csproj`:

```csharp
using System.Text;
using LumeLite.Core.Models;
using LumeLite.Core.Storage;
using LumeLite.Plugins.Parsers;
using LumeLite.Tests;
using Xunit;

namespace LumeLite.Tests.Parsers;

public class KeyValueLogParserTests
{
    private readonly KeyValueLogParser _parser = new();

    [Fact]
    public void CanParseRequiresTheHeader()
    {
        Assert.True(_parser.CanParse(["#KVLOG 1"]));
        Assert.False(_parser.CanParse(["ts=2026-12-18T09:15:30 level=INFO message=hi"]));
        Assert.False(_parser.CanParse([]));
    }

    [Fact]
    public void ParsesFieldsAndConvertsLocalTimeToUtc()
    {
        var entries = _parser.Parse(
                ["#KVLOG 1", "ts=2026-12-18T09:15:30.123 level=WARN component=Mail source=web01 message=\"Retry\""],
                "sample.kvlog")
            .ToList();

        var entry = Assert.Single(entries);
        Assert.Equal("Retry", entry.Message);
        Assert.Equal(LogLevel.Warning, entry.Level);
        Assert.Equal("Mail", entry.Category);
        Assert.Equal("web01", entry.Source);
        Assert.Equal(2, entry.LineNumber);

        var expectedUtc = new DateTime(2026, 12, 18, 9, 15, 30, 123, DateTimeKind.Local).ToUniversalTime();
        Assert.Equal(expectedUtc, entry.Timestamp);
        Assert.Equal(DateTimeKind.Utc, entry.Timestamp!.Value.Kind);
    }

    [Fact]
    public void LegacyAdapterKeepsRawOffsetsAndPreservesMalformedLines()
    {
        const string content =
            "#KVLOG 1\n" +
            "ts=2026-12-18T09:15:30.123 level=INFO component=Billing message=\"Invoice sent\"\n" +
            "not a valid line\n";
        byte[] bytes = Encoding.UTF8.GetBytes(content);
        var sink = new TestSink(bytes);

        new LegacyParserAdapter(_parser).ParseBlock(bytes, 0, 1, sink);

        Assert.Equal(2, sink.Records.Count);
        Assert.Equal(2, sink.Records[0].LineNumber);
        Assert.Equal("Invoice sent", sink.Message(0));
        Assert.Equal(LogLevel.Info, sink.Level(0));
        Assert.True(sink.Records[0].HasTimestamp);
        Assert.Equal(3, sink.Records[1].LineNumber);
        Assert.Equal(LogLevel.Unknown, sink.Level(1));
        Assert.False(sink.Records[1].HasTimestamp);
        Assert.Equal("not a valid line", sink.Message(1));
        Assert.Equal("not a valid line", sink.Raw(1));
    }
}
```

Run just these tests with:

```powershell
dotnet test Tests/LumeLite.Tests.csproj --filter "FullyQualifiedName~KeyValueLogParserTests"
```

`Tests/TestSink.cs` is the shared in-memory `ILogRecordSink` used by parser tests: it
stores records and resolves raw text, messages, interned fields and levels without
building a slice. `Tests/Parsers/UniversalTextLogParserSpanTests.cs`,
`Tests/Parsers/CmTraceLogParserTests.cs` and `Tests/Parsers/ParserRobustnessTests.cs`
show the patterns for span parsers, culture-independent date tests and fuzz-style
malformed input checks. `Tests/Plugins/PluginLoaderTests.cs` shows how plugin loading
and parser registration are tested. If you add an `ILogParser` to the repository,
consider adding it to the legacy parser list in `ParserRobustnessTests` as well.

## Common pitfalls

- **`CanParse` too greedy.** Matching any timestamp or `level=` text makes your parser
  claim files owned by Universal Text or other plugins. Require a distinctive marker
  and remember it is also called for `.log` files.
- **Wrong extension format.** Entries must be lower-case with a leading dot; the
  registry compares them against the lower-cased extension by exact match. Forgetting
  the extension excludes the parser; including `.log` without a strict `CanParse`
  makes it too broad.
- **Wrong priority or fallback.** Specific formats use a positive priority; Universal
  Text stays at `0` and must keep the literal name `Universal Text` because fallback
  selection uses that name. Ties are resolved alphabetically by parser name. Never
  register a parser named `Universal Text` for a non-fallback format.
- **Local time not converted to UTC.** Storing wall-clock ticks as UTC shifts entries
  by the machine's UTC offset and puts them hours away from other sources on the shared
  timeline. Convert exactly once per entry, and use invariant culture; add a regression
  test that expects `DateTimeKind.Utc` / compares UTC ticks.
- **Mutable parser state.** `SliceIndexer` parses blocks in parallel; instance fields
  written during `Parse` are a data race and make results nondeterministic. Keep the
  parser immutable. If there is per-file state (such as a reference timestamp), override
  `ForFile` to return a new immutable instance.
- **Wrong line numbers.** Skipping the header or blank lines without incrementing
  `lineNumber` shifts the legacy adapter's raw-line mapping and shows wrong line
  numbers or raw lines.
- **Wrong folder or file name.** The plugin must be at
  `plugins/<Name>/<Name>.dll`; the folder name must match the DLL name (and your
  `AssemblyName`). A folder with a differently named DLL is silently ignored. Expose
  exactly one public parameterless `ILogViewerPlugin` class.
- **Bundling Core or missing dependencies.** Do not copy `LumeLite.Core.dll` into the
  plugin folder; the loader intentionally resolves `LumeLite.*` from the host. If your
  plugin uses private NuGet packages, copy or publish those DLLs next to your plugin
  DLL, otherwise type loading fails and the loader reports
  `Plugin <Name> could not be loaded.`
- **Encoding and line endings.** The host maps and decodes the file and hands your
  legacy parser strings with line terminators already removed (`\n` split, trailing
  `\r` trimmed). Do not assume CRLF, do not decode bytes yourself, and handle empty or
  whitespace-only lines without throwing.
- **Exceptions on malformed lines.** Never let `int.Parse`, `DateTime.Parse`, indexing
  or regex blow up on corrupt/truncated/binary input. Validate lengths and ranges, use
  `TryParseExact` with `CultureInfo.InvariantCulture`, avoid catastrophic regex
  backtracking, and fall back to a raw `Unknown` entry or a skip.
- **Reconstructed `RawLine`.** Pass the original line through as `RawLine`; do not trim
  or rewrite it. The raw line is what the detail view and export show, and the adapter
  maps raw byte offsets back to it.
- **Adding WPF/UI references.** Parser plugins are loaded in the TUI and PowerShell as
  well; keep them dependent only on Core and base .NET libraries. Analyzers are not a
  plugin contribution point; adding one requires a change in Core composition.

Related pages: [Plugin System](Plugin-System),
[Install Plugins](Install-Plugins), [Supported Formats](Supported-Formats),
[Developer Overview](Developer-Overview),
[Build a Recording Plugin](Build-a-Recording-Plugin).
