# Developer Overview

LumeLite is a Windows desktop log viewer built on .NET 10. Three front-ends share one
Core library: a WPF application (the primary interface), a Terminal.Gui TUI, and a
binary PowerShell module. Log parsers and optional recording features ship as plugin
assemblies under `plugins/<Name>/<Name>.dll` and are loaded at runtime.

This page orients contributors and plugin authors: repository layout, build and test
commands, the data path, and exactly how plugins are discovered, loaded and hosted.
For hands-on walkthroughs, continue with
[Build a Parser Plugin](Build-a-Parser-Plugin) and
[Build a Recording Plugin](Build-a-Recording-Plugin).

## Repository layout

| Path | Responsibility |
|---|---|
| `Core/` | The shared library (`LumeLite.Core.csproj`, `net10.0-windows`, nullable and unsafe enabled). Contains the parser contract (`ILogParser`, `ISpanLogParser`, `IParserRegistry`), storage (`MappedLogFile`, `SliceIndexer`, `LogRecord`, `LogFileSlice`, `LogStore`, `FilterEngine`), services (`LogService`, `SearchService`, `ParserRegistry`, `AnalyzerRegistry`, `PdhCsvWriter`), record analyzers, metrics (`MetricStore`, `MetricSource`, `MetricSeries`, `MetricUnit`, `MetricPalette`), and the plugin contract plus loader (`Core/Plugins`). |
| `WPF/` | The primary desktop application (assembly `LumeLite`, `UseWPF`). `App.xaml.cs` is the composition root, `MainViewModel` holds session/filter/metric state, `MainWindow.xaml` renders plugin toolbar items. |
| `TUI/` | Interactive Terminal.Gui 2.6 application. Window-free state lives in `TuiWorkspace`; `WorkspaceView` draws and dispatches input; `Program.cs` composes Core and loads plugins. |
| `PowerShell/` | Binary PowerShell 7.6 module `LumeLite.PowerShell` (`LumeLite.PowerShell.psd1`) with cmdlets such as `Open-LogFile`, `Get-LogEntries`, `Get-LogParser` and `Get-LogPlugin`. `Infrastructure/ServiceLocator.cs` is its composition root and plugin host wiring. |
| `Plugins/Parser*` | Eight parser plugin projects (`ParserCmTrace`, `ParserCsv`, `ParserJson`, `ParserLinuxLogs`, `ParserLogcat`, `ParserUniversalText`, `ParserWeb`, `ParserWindowsLogs`) providing 15 log format parsers. |
| `Plugins/LumeLite.Plugins.PerfCounterRecorder/` | Optional recording plugin (assembly `PerfCounterRecorder`) that samples Windows performance counters into a live metric source and contributes a toolbar toggle. |
| `Tests/` | xUnit test project covering Core, WPF view-model logic, parsers, metrics, analyzers and plugin loading. It references Core, WPF and every plugin project directly. |
| `Tests.Tui/` | Separate xUnit project for the TUI and its windowless workspace, including ANSI-driven UI tests. Kept separate because it references the TUI executable. |
| `build/ParserPlugins.targets` | MSBuild integration imported by WPF, TUI and PowerShell to build and copy parser plugins into each host output. |
| `docs/`, `.github/workflows/` | Design/user documentation and CI/release automation. |

## Prerequisites

- Windows 10/11 (win-x64).
- .NET SDK 10 to build (the projects target `net10.0-windows`; CI uses `10.0.x`).
- To run framework-dependent release archives: .NET 10 Runtime (the .NET 10 Desktop
  Runtime for WPF).
- PowerShell 7.6 or newer for the PowerShell module.
- Optional: `relog.exe` from Windows for `.blg` metric sources.
- No linter or formatter is configured. The build warning count is the gate: 0 errors
  and 0 warnings.

## Build and test

From the repository root, these are the documented local/CI commands:

```powershell
dotnet restore LumeLite.slnx --locked-mode
dotnet restore Tests/LumeLite.Tests.csproj --locked-mode
dotnet restore Tests.Tui/LumeLite.TuiTests.csproj --locked-mode

dotnet build LumeLite.slnx -c Release --no-restore -warnaserror
dotnet build Tests/LumeLite.Tests.csproj -c Release --no-restore -warnaserror
dotnet build Tests.Tui/LumeLite.TuiTests.csproj -c Release --no-restore -warnaserror

dotnet test Tests/LumeLite.Tests.csproj -c Release --no-build --filter "Category!=Performance"
dotnet test Tests.Tui/LumeLite.TuiTests.csproj -c Release --no-build
```

Notes:

- `LumeLite.slnx` contains Core, WPF, TUI, PowerShell and the plugin projects, but
  **not** the test projects. Always pass a test project path explicitly;
  `dotnet test LumeLite.slnx` exits successfully without running any tests.
- During incremental work the simpler AGENTS.md commands also work
  (`dotnet build LumeLite.slnx`, then
  `dotnet test Tests/LumeLite.Tests.csproj --filter "Category!=Performance"` and
  `dotnet test Tests.Tui/LumeLite.TuiTests.csproj`). CI and releases build in Release
  with `-warnaserror`.
- Check for stuck `testhost` processes before a test run; they block the build.
- The performance tests in `Tests/Performance/LargeFileLoadTests.cs` write up to
  800 MB of temporary files. They are excluded by `Category!=Performance` and run
  separately with `--filter "Category=Performance"`. They skip only when free disk is
  below 4 GB per file.
- The first WPF build runs `samples/generate-samples.ps1` and copies generated sample
  logs next to the executable. `samples/*.log` and `samples/*.json` are gitignored;
  missing samples on a clean checkout are normal.
- Do not launch the WPF app as a verification step unless explicitly requested.

## Architecture at a glance

```mermaid
flowchart LR
    File["Log file"] --> Mapped["MappedLogFile memory map"]
    Mapped --> Indexer["SliceIndexer parallel blocks"]
    Indexer --> Parser["ISpanLogParser or LegacyParserAdapter"]
    Parser --> Slice["LogFileSlice of 40-byte LogRecord"]
    Slice --> Store["LogStore global chronological order"]
    Store --> Filter["FilterEngine single pass"]
    Filter --> Result["Filtered rows, timeline buckets, scrollbar density"]
    Result --> Rows["VirtualizedEntryList visible LogEntry rows"]
    Store --> Analyzers["Record analyzers and statistics"]
    MetricStore["MetricStore"] --> MetricSeries["MetricSource and MetricSeries ring buffers"]
    MetricSeries --> Overlay["Metric legend and timeline overlay"]
    Loader["PluginLoader"] --> PluginHost["PluginHost"]
    PluginHost -->|"AddParser"| Registry["ParserRegistry"]
    PluginHost -->|"AddToolbarItem"| Toolbar["WPF toolbar items"]
    PluginHost -->|"Services"| MetricStore
    Registry --> Parser
```

- **Open and index:** `MappedLogFile` maps a text file read-only (UTF-16 is transcoded
  once to UTF-8 in `%TEMP%`; a BOM is stripped; invalid UTF-8 falls back to Latin-1;
  maximum 32 GiB per file). `LogService.SelectParser` reads the first 8 KiB, splits the
  first 10 non-empty lines, asks `ParserRegistry.GetBestParser`, calls `ForFile`, and
  wraps non-span parsers in `LegacyParserAdapter`.
- **Parse in parallel:** `SliceIndexer` splits the file at record boundaries into blocks
  of at most 1 GiB and parses them in parallel (for files of 4 MiB and above). Span
  parsers read byte spans directly; legacy parsers receive lines as strings.
- **Compact records:** Each entry becomes a fixed 40-byte `LogRecord` (asserted by
  `RecordIsExactly40Bytes`): file offset (`RawPosition`, 35 bits), length, line number,
  message slice, interned string IDs, UTC timestamp ticks, level and flags. Do not add
  fields casually: 30 million entries are about 1.2 GB.
- **Order, filter, display:** `LogStore` merges all slices into one chronological order
  (entries without a timestamp sort to the front). `FilterEngine.Apply` computes the
  filtered rows, timeline buckets and scrollbar density in a single pass.
  `VirtualizedEntryList` materialises only the visible `LogEntry` rows.
- **Timestamps:** `LogRecord.TimestampUtcTicks` is UTC; `LogRecord.NoTimestamp`
  (`long.MinValue`) marks entries without a timestamp. A parser converts local
  wall-clock time to UTC exactly once. Never compare levels with `>= LogLevel.Error`
  because `Unknown` is declared last; use `IsAtLeastError()` /
  `IsWarningOrWorse()`.
- **Analyze and export:** Analyzers run on the record level through `LogScanContext`;
  `ExportService` streams CSV/TXT/HTML. The approved analysis baseline
  `Tests/Fixtures/analysis-equivalence.approved.txt` is frozen; change report call
  sites, never the baseline.
- **Metrics:** `MetricStore` holds `MetricSource` objects independent of any open log
  file. A source holds `MetricSeries` ring buffers of ascending UTC timestamps and float
  values. `MetricUnit` selects axis scaling and formatting. WPF renders a legend and
  timeline overlay from the store.

## How plugins are discovered and loaded

The loader is `Core/Plugins/PluginLoader.cs`; WPF, TUI and PowerShell all call the same
`PluginLoader.LoadAll(pluginsDirectory, host)`.

| Host | Plugins directory |
|---|---|
| WPF (`App.xaml.cs`) | `Path.Combine(AppContext.BaseDirectory, "plugins")` next to `LumeLite.exe` |
| TUI (`Program.cs`) | `Path.Combine(AppContext.BaseDirectory, "plugins")` next to `LumeLite.TUI.exe` |
| PowerShell (`ServiceLocator.cs`) | `Path.Combine(moduleDirectory, "plugins")` next to `LumeLite.PowerShell.dll` |

Exact loader behavior:

1. If the `plugins` directory does not exist, `LoadAll` returns an empty list without
   error. Otherwise it enumerates immediate subdirectories sorted case-insensitively.
2. For each subdirectory `<Name>` it looks for `<Name>.dll` (the folder name and DLL
   file name must match). A folder without that file is silently skipped. There is no
   recursive search and files placed directly in `plugins/` are ignored.
3. The DLL is loaded with `AssemblyLoadContext.LoadFromAssemblyPath` into its own
   **collectible** `AssemblyLoadContext`, using an `AssemblyDependencyResolver` for the
   plugin path.
   Dependencies are resolved next to the plugin first; unmanaged libraries go through
   the resolver.
4. Assemblies named `LumeLite.Core` or starting with `LumeLite.` are **always** resolved
   from the host's default context (the load context returns `null` for them). This
   keeps `ILogViewerPlugin`, `IPluginHost` and the rest of the contract type-identical
   between host and plugin. Plugins must not ship their own `LumeLite.Core.dll`;
   release packaging deletes it from plugin folders.
5. The loader reflects over the assembly and finds concrete, non-abstract types that
   implement `ILogViewerPlugin` and have a public parameterless constructor. The
   contract requires **exactly one public parameterless implementation** per assembly;
   if several qualify, the loader takes the first by `FullName` (ordinal) and ignores
   the rest. If none qualifies, the load context is unloaded and the folder is skipped
   silently.
6. The entry type is instantiated with `Activator.CreateInstance` and
   `plugin.Initialize(host)` is called once. On success the instance is returned as a
   `LoadedPlugin` that owns its load context.
7. Any exception during assembly load, type discovery, activation or `Initialize` is
   caught: the load context is unloaded, the host's status callback receives exactly
   `Plugin <Name> could not be loaded.`, and remaining plugins still load. A broken
   plugin never blocks startup. `GetLoadableTypes` handles `ReflectionTypeLoadException`
   by keeping whatever types did load, so one bad type in the assembly does not hide
   the entry point.
8. On shutdown WPF (`App.OnExit`) and TUI (`finally` in `Program.cs`) dispose loaded
   plugins in reverse order. `LoadedPlugin.Dispose` calls `plugin.Shutdown()` inside a
   swallowed `try/catch`, then unloads the load context; a failing `Shutdown` never
   blocks exit. PowerShell composes its runtime lazily on first cmdlet use in a static
   `Lazy<Runtime>` (`ServiceLocator.cs`); it keeps loaded plugins for the lifetime of
   the PowerShell process and has no explicit unload/dispose hook.

Status message routing differs by host: WPF writes it to `MainViewModel.StatusText`,
TUI calls `TuiWorkspace.SetStatusMessage`, and PowerShell collects it in
`ServiceLocator.PluginStatusMessages`, which `Get-LogPlugin` emits as PowerShell
warnings together with the list of loaded plugins. Successfully loaded plugins produce
no status message.

Plugins are executable code loaded without a signature or sandbox; they run with the
user's privileges. Only install plugins from a trustworthy source. See
[Security and Privacy](Security-and-Privacy) and
[Install Plugins](Install-Plugins).

## Parser plugins versus recording plugins

| Aspect | Parser plugin | Recording plugin |
|---|---|---|
| Contribution point | `host.AddParser(ILogParser)` in `Initialize` | `host.AddToolbarItem(IPluginToolbarItem)` and `MetricStore` access via `host.Services` |
| What Core does with it | `PluginHost.AddParser` resolves `IParserRegistry` (registered by `AddLogViewerCore`) and calls `Register`. Duplicate names are ignored case-insensitively; parsers are sorted by `Priority` descending, then `Name` ascending. | `PluginHost` stores toolbar items in load order; WPF binds them to toggle buttons. The plugin adds/updates `MetricSource` and `MetricSeries` in the shared `MetricStore` and calls `host.NotifyMetricDataChanged()` after each sample. |
| Host support | **WPF, TUI and PowerShell.** All three register `IParserRegistry` through `AddLogViewerCore` and load `plugins/`. | **WPF only.** WPF is the only host that registers `MetricStore` (`App.xaml.cs`: `sc.AddSingleton<MetricStore>()`) and the only host that renders `PluginHost.ToolbarItems` (`MainWindow.xaml.cs` sets `PluginToolbarItems.ItemsSource = pluginHost.ToolbarItems`). |
| Visible result | Source card shows the chosen parser name (WPF `FileSourceViewModel.ParserName`, TUI `WorkspaceView.Render.cs`); PowerShell lists parsers with `Get-LogParser` and exposes `ParserName` on `Get-LogSource`. | Toolbar toggle button (glyph with accent color, `Label` or `ActiveLabel` depending on `IsChecked`), live source card in the WPF sidebar under `PERFORMANCE LOGS`, legend chip and timeline curve. |
| Metrics refresh | Not applicable. | `host.NotifyMetricDataChanged()` invokes the host's callback. In WPF the `PluginHost` is created as `new PluginHost(_services, text => vm.StatusText = text, vm.OnSampled)`, so it calls `MainViewModel.OnSampled()`: updates data bounds, keeps a right-edge-pinned view following new data, throttles redraws to at most four per second (250 ms), rebuilds the metric legend and raises `TimelineChanged`. |

### TUI and PowerShell limits for recording plugins

TUI and PowerShell compose Core with `AddLogViewerCore` only. Neither registers
`MetricStore`; both pass a no-op metric-refresh callback (`() => { }`); and neither has
any code that renders `host.ToolbarItems` (TUI only calls `SetStatusMessage` from the
host; PowerShell only collects status messages and lists loaded plugins). If a
recording plugin that resolves `MetricStore` in `Initialize` is copied next to TUI or
PowerShell, `Initialize` throws `InvalidOperationException("MetricStore is not
registered.")`, the loader catches it, unloads the plugin and reports
`Plugin <Name> could not be loaded.` through the status callback. The rest of the
application and all parser plugins continue normally.

Recording plugins that use `System.Windows.Threading.DispatcherTimer` also require a
WindowsDesktop/WPF host. TUI and PowerShell only carry the `Microsoft.NETCore.App`
framework, which does not include `WindowsBase`. A hypothetical non-WPF host that did
register a `MetricStore` would load the plugin but fail with a `FileNotFoundException`
for `WindowsBase` as soon as the recording starts. The built-in `PerfCounterRecorder`
uses `UseWPF` for the same reason. See
[Build a Recording Plugin](Build-a-Recording-Plugin) for a full example and workarounds.

### What plugins cannot do yet

- Analyzers are **not** a plugin contribution point. `AddLogViewerCore` registers the
  record analyzer factories (`Func<IRecordAnalyzer>`) in
  `LogViewerServiceCollectionExtensions.cs`: known error patterns, repeated messages,
  log profile and the Android analyzers. Adding an analyzer requires a source change in
  Core composition. `IPluginHost` exposes only `Services`, `AddToolbarItem`,
  `AddParser`, `SetStatus` and `NotifyMetricDataChanged`. The older `ILogAnalyzer`
  interface remains because TUI and PowerShell reference it, but new analyzers
  implement `IRecordAnalyzer`.
- There is no plugin contribution point for panels, menus, detail fields, custom
  export formats or settings pages.
- The plugin contract itself is UI-free: `ILogViewerPlugin`, `IPluginHost` and
  `IPluginToolbarItem` live in Core and use only base .NET types (`ICommand` and
  `INotifyPropertyChanged` are available without a WPF reference). Only features that
  need WPF mechanics, such as `DispatcherTimer`, require `UseWPF` in the plugin project.

## Packaging and release

- **Local builds:** WPF and TUI import `build/ParserPlugins.targets`, which builds the
  eight parser projects and copies each output into
  `$(OutDir)plugins\<AssemblyName>\`, excluding `*.pdb` and `LumeLite.Core.dll`.
  PowerShell imports the same targets. Passing `/p:IncludeParserPlugins=false` excludes
  parser plugins from a host output. WPF additionally builds and copies
  `PerfCounterRecorder` into `$(OutDir)plugins\PerfCounterRecorder\` (replacing the
  folder each build) unless `/p:IncludePerfCounterRecorderPlugin=false` is passed.
- **Adding a plugin project in the repository:** add it to `LumeLite.slnx` so the
  solution builds it; add an entry to `build/ParserPlugins.targets` if parser plugins
  should be auto-copied into host outputs; add a project reference in
  `Tests/LumeLite.Tests.csproj` if tests should reference it. `Directory.Build.props`
  enables `RestorePackagesWithLockFile`, so commit the generated `packages.lock.json`
  for the new project or locked-mode CI restore will fail. The release workflow
  discovers every `Plugins/**/*.csproj` automatically.
- **CI (`.github/workflows/ci.yml`):** restores all three projects in locked mode,
  builds Release with `-warnaserror`, then runs the fast Core test suite
  (`Category!=Performance`) and the TUI tests.
- **Release (`.github/workflows/release.yml`, triggered by tags `v*.*.*`):** publishes
  framework-dependent win-x64 artifacts. WPF is published with
  `IncludeParserPlugins=false` and `IncludePerfCounterRecorderPlugin=false`; TUI with
  `IncludeParserPlugins=false`; PowerShell with `IncludeParserPlugins=true` so its ZIP
  bundles all parser plugins. Every project under `Plugins/` is published separately
  into `plugins/<AssemblyName>/` with `LumeLite.Core.dll` removed and zipped as
  `<AssemblyName>-<version>-win-x64.zip` whose archive root is `plugins/`. A new plugin
  project under `Plugins/` therefore needs no workflow change to be packaged. Release
  archives are `LumeLite-<version>-wpf-win-x64.zip`,
  `LumeLite-<version>-tui-win-x64.zip`,
  `LumeLite-<version>-powershell-win-x64.zip` and the per-plugin
  `<Name>-<version>-win-x64.zip`; `SHA256SUMS.txt` is published alongside them.

## Contributor notes

- Commit messages are English Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`,
  `refactor:`). The repository ships a commit hook; enable it once per clone with
  `git config core.hooksPath .githooks`.
- Design documents under `docs/` are German; comments follow the predominant language
  of the file (English in `Core/Storage`, often German in newer WPF/analyzer code).
- `.superpowers/sdd/` is gitignored and holds local task briefs/reports. Wayfinder maps
  and tickets live in `.scratch/<effort>/`.
- Keep logic in Core or window-free view models. Changes to shared behavior should be
  checked against both WPF and TUI; if something is implemented in only one front-end,
  record the open point and mention it.
- `Tests/Fixtures/analysis-equivalence.approved.txt` is frozen, and
  `Tests/Fixtures/.gitattributes` keeps fixtures byte-exact.
- Date/time parsing must be culture-invariant; tests switch between `de-DE` and
  `en-US`.

Technical repository documents:

- [Architecture](https://github.com/Skulkx/LumeLite/blob/main/docs/ARCHITECTURE.md)
- [Parsers](https://github.com/Skulkx/LumeLite/blob/main/docs/PARSERS.md)
- [Operations](https://github.com/Skulkx/LumeLite/blob/main/docs/OPERATIONS.md)
- [Security](https://github.com/Skulkx/LumeLite/blob/main/SECURITY.md)
- [AGENTS.md](https://github.com/Skulkx/LumeLite/blob/main/AGENTS.md)

Related wiki pages: [Plugin System](Plugin-System),
[Build a Parser Plugin](Build-a-Parser-Plugin),
[Build a Recording Plugin](Build-a-Recording-Plugin),
[Install Plugins](Install-Plugins), [Supported Formats](Supported-Formats),
[Metrics and Performance Data](Metrics-and-Performance-Data).
