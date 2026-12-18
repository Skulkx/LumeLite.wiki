# Build a Recording Plugin

This walkthrough builds a complete recording plugin that samples the log viewer's own
process working set once per second and publishes it as a live metric source in WPF.
It needs no Windows performance-counter permissions, no extra NuGet packages, and no
reference to the built-in `PerfCounterRecorder` project. The plugin adds a toolbar
toggle, creates a `MetricSource` with a `MetricSeries` in `MetricStore`, appends UTC
timestamps on every tick, and refreshes the sidebar, legend and timeline overlay.

The code on this page is verified to build with 0 warnings and has been exercised
through the real `PluginLoader`, a toolbar command, manual ticks, start/stop/restart and
a PDH-CSV save/reload round-trip.

**Current host limitation:** recording plugins are a **WPF feature only**. WPF is the
only host that registers `MetricStore` and renders plugin toolbar items. TUI and
PowerShell load plugins, but do not register `MetricStore`, do not render
`IPluginToolbarItem`s, and pass a no-op metric refresh callback. See the limitations
section below for exactly what happens when the plugin is copied next to TUI or
PowerShell. For plugin loading basics see [Plugin System](Plugin-System) and
[Developer Overview](Developer-Overview); for the metric data model and UI see
[Metrics and Performance Data](Metrics-and-Performance-Data).

## How recording plugins fit into WPF

The built-in `PerfCounterRecorder` plugin establishes the pattern this example follows:

- **Registration:** `WPF/App.xaml.cs` registers `MetricStore` as a singleton, then
  creates `new PluginHost(_services, text => vm.StatusText = text, vm.OnSampled)` and
  loads `plugins/` through `PluginLoader.LoadAll`. The plugin resolves the store with
  `host.Services.GetService(typeof(MetricStore)) as MetricStore`.
- **Toolbar:** `MainWindow.xaml.cs` assigns `PluginToolbarItems.ItemsSource =
  pluginHost.ToolbarItems`. The WPF data template renders each `IPluginToolbarItem` as
  a toggle button bound one-way to `IsChecked`, with `Command`, `ToolTip`, a colored
  glyph (`Glyph` + `AccentBrushHex`), and either `Label` (unchecked) or `ActiveLabel`
  (checked). The plugin owns the state and raises `PropertyChanged` for `IsChecked`.
- **Sidebar and overlay:** `MetricStore.Add` raises `Changed`. `MainViewModel` listens
  and calls `CacheDataBounds()`, `RebuildMetricLegend()`, `RebuildMetricSources()` and
  raises `TimelineChanged`. The sidebar's `PERFORMANCE LOGS` section binds to
  `MetricSources`; every source card shows its color dot, `DisplayName`, series count,
  time span, optional `Note`, and buttons to save (`⤓`) or close (`✕`).
- **Live refresh:** after every sample the plugin calls
  `host.NotifyMetricDataChanged()`, which invokes `MainViewModel.OnSampled()`. That
  updates cached bounds, keeps a view pinned at the right edge following new data,
  rebuilds the metric legend and raises `TimelineChanged`. Redraws are throttled to four
  per second (250 ms), so calling it once per sample is fine.
- **Lifecycle:** `MetricSampler` in `PerfCounterRecorder` adds a new `MetricSource`
  with a synthetic `live://<guid>` path and `isLive: true` when recording starts, clears
  per-run state, and leaves the source in the store when recording stops. Starting
  again adds a second source rather than appending to the frozen one, so separate
  recordings remain comparable. The example below does the same directly in the plugin
  with a single series.

The example code stays in one source file for clarity; the plugin project layout is:

```text
Plugins/ProcessMemoryRecorder/
  ProcessMemoryRecorder.csproj
  ProcessMemoryRecorderPlugin.cs
```

## Lifecycle at a glance

```mermaid
sequenceDiagram
    participant User
    participant Toolbar as Toolbar toggle
    participant Plugin as ProcessMemoryRecorderPlugin
    participant Store as MetricStore
    participant Timer as DispatcherTimer
    participant VM as MainViewModel
    participant App as Host shutdown

    User->>Toolbar: Click "Record RAM"
    Toolbar->>Plugin: Command.Execute(null)
    Plugin->>Plugin: Create MetricSource and MetricSeries
    Plugin->>Store: Add(source)
    Store-->>VM: Changed, rebuild sidebar and legend
    Plugin->>Timer: Start with 1 s interval
    Plugin-->>Toolbar: IsChecked = true
    Plugin->>Plugin: host.SetStatus("Recording process memory.")
    loop Every second
        Timer->>Plugin: Tick(DateTime.UtcNow.Ticks)
        Plugin->>Plugin: append Working Set Bytes sample
        Plugin->>Plugin: host.NotifyMetricDataChanged()
        Plugin->>VM: OnSampled()
        VM-->>VM: bounds, legend, TimelineChanged (throttled)
    end
    User->>Toolbar: Click "Stop RAM"
    Toolbar->>Plugin: Command.Execute(null)
    Plugin->>Timer: Stop
    Plugin->>Plugin: dispose Process
    Plugin-->>Toolbar: IsChecked = false
    Plugin->>Plugin: host.SetStatus("Recording stopped")
    Note over Store: Recording stays frozen in MetricStore
    App->>Plugin: LoadedPlugin.Dispose calls Shutdown()
    Plugin->>Timer: Stop again (safe)
```

## Step 1: Create the project

Create `Plugins/ProcessMemoryRecorder/ProcessMemoryRecorder.csproj`:

```xml
<Project Sdk="Microsoft.NET.Sdk">

  <PropertyGroup>
    <TargetFramework>net10.0-windows</TargetFramework>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>enable</Nullable>
    <RootNamespace>LumeLite.Plugins.ProcessMemoryRecorder</RootNamespace>
    <AssemblyName>ProcessMemoryRecorder</AssemblyName>
    <!-- WindowsBase for System.Windows.Threading.DispatcherTimer. -->
    <UseWPF>true</UseWPF>
  </PropertyGroup>

  <ItemGroup>
    <ProjectReference Include="..\..\Core\LumeLite.Core.csproj" />
  </ItemGroup>

</Project>
```

Notes:

- `<UseWPF>true</UseWPF>` is required because `DispatcherTimer` lives in
  `WindowsBase`, which is part of the WindowsDesktop/WPF framework. The
  `IPluginToolbarItem` contract itself only uses `INotifyPropertyChanged` and
  `System.Windows.Input.ICommand`; those are available in base .NET libraries and Core
  itself compiles them without `UseWPF`. If you avoid WPF timer types you could avoid
  `UseWPF`, but the plugin would still be hosted only by WPF today (see limitations).
- Keep `<AssemblyName>` equal to the project and plugin folder name. The loader expects
  `plugins/ProcessMemoryRecorder/ProcessMemoryRecorder.dll`.
- The built-in `PerfCounterRecorder` project additionally sets
  `CopyLocalLockFileAssemblies` because it uses NuGet packages with runtime assets.
  This example uses only Core and framework types, so no extra assemblies are needed
  in the plugin folder. If you add NuGet packages, publish the plugin or copy those
  dependency DLLs beside your plugin DLL.
- If you add this project inside the main repository, add it to `LumeLite.slnx` and
  run `dotnet restore` once to generate `packages.lock.json` for locked-mode CI.
  Local WPF builds only auto-copy the built-in `PerfCounterRecorder` through its
  dedicated `CopyPerfCounterRecorderPlugin` target; there is no generic auto-copy for
  arbitrary recording plugins, so either add a similar target to `WPF/LumeLite.WPF.csproj`
  or copy the plugin folder manually. The release workflow automatically discovers
  every `Plugins/**/*.csproj` and packages it as
  `ProcessMemoryRecorder-<version>-win-x64.zip` containing
  `plugins/ProcessMemoryRecorder/`, with `LumeLite.Core.dll` removed.

## Step 2: The recording plugin

Create `Plugins/ProcessMemoryRecorder/ProcessMemoryRecorderPlugin.cs`:

```csharp
using System.ComponentModel;
using System.Diagnostics;
using System.Windows.Input;
using System.Windows.Threading;
using LumeLite.Core.Metrics;
using LumeLite.Core.Plugins;

namespace LumeLite.Plugins.ProcessMemoryRecorder;

/// <summary>
/// Records the log viewer's own working set once a second into a live MetricSource.
/// The recording is a WPF feature: it needs a UI thread to drive the DispatcherTimer
/// and a MetricStore registered in the host's service provider.
/// </summary>
public sealed class ProcessMemoryRecorderPlugin : ILogViewerPlugin
{
    private const int Capacity = 28_800; // eight hours at one second

    private IPluginHost? _host;
    private MetricStore? _store;
    private DispatcherTimer? _timer;
    private Process? _process;
    private RecorderToolbarItem? _item;
    private MetricSeries? _series;
    private bool _recording;

    public string Id => "process-memory-recorder";
    public string DisplayName => "Process memory recorder";

    public bool IsRecording => _recording;

    public void Initialize(IPluginHost host)
    {
        _host  = host;
        _store = host.Services.GetService(typeof(MetricStore)) as MetricStore
                 ?? throw new InvalidOperationException("MetricStore is not registered.");

        _item = new RecorderToolbarItem(Toggle);
        host.AddToolbarItem(_item);
    }

    private void Toggle()
    {
        if (_recording)
        {
            StopRecording();
            _item?.SetChecked(false);
            _host?.SetStatus("Recording stopped");
        }
        else
        {
            StartRecording();
        }
    }

    private void StartRecording()
    {
        if (_host is null || _store is null || _item is null) return;

        var source = new MetricSource(
            filePath:    $"live://{Guid.NewGuid():N}",
            displayName: $"Live \u2014 {DateTime.Now:HH:mm:ss}",
            colorHex:    MetricPalette.ColorAt(_store.Sources.Count),
            isLive:      true);

        _series = new MetricSeries("Working Set Bytes", "", MetricUnit.Bytes, Capacity);
        source.Add(_series);
        _store.Add(source);

        _process ??= Process.GetCurrentProcess();
        _timer ??= CreateSampleTimer();
        _recording = true;
        _timer.Start();
        _item.SetChecked(true);
        _host.SetStatus("Recording process memory.");
    }

    private void StopRecording()
    {
        _recording = false;
        _timer?.Stop();
        _process?.Dispose();
        _process = null;
        _series = null;
    }

    private DispatcherTimer CreateSampleTimer()
    {
        var timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        timer.Tick += (_, _) => Tick(DateTime.UtcNow.Ticks);
        return timer;
    }

    /// <summary>Appends one sample. Public so tests can drive ticks without a dispatcher.</summary>
    public void Tick(long utcTicks)
    {
        if (!_recording || _series is null || _process is null || _host is null) return;

        try
        {
            _process.Refresh();
            _series.Append(utcTicks, (float)_process.WorkingSet64);
        }
        catch (Exception)
        {
            // A failed read must never reach the timer tick. End the recording cleanly.
            StopRecording();
            _item?.SetChecked(false);
            _host.SetStatus("Process memory recording stopped unexpectedly.");
            return;
        }

        _host.NotifyMetricDataChanged();
    }

    public void Shutdown()
    {
        StopRecording();
        _item?.SetChecked(false);
    }

    private sealed class RecorderToolbarItem : IPluginToolbarItem
    {
        private bool _isChecked;

        public RecorderToolbarItem(Action toggle)
        {
            Command = new RelayCommand(toggle);
        }

        public string Label          => "Record RAM";
        public string ActiveLabel    => "Stop RAM";
        public string Glyph          => "\u25CF";
        public string AccentBrushHex => "#4FC3F7";
        public string ToolTip        => "Record the log viewer's own working set once a second";
        public ICommand Command      { get; }

        public bool IsChecked
        {
            get => _isChecked;
            private set
            {
                if (_isChecked == value) return;
                _isChecked = value;
                PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(nameof(IsChecked)));
            }
        }

        public void SetChecked(bool value) => IsChecked = value;

        public event PropertyChangedEventHandler? PropertyChanged;
    }

    private sealed class RelayCommand : ICommand
    {
        private readonly Action _execute;

        public RelayCommand(Action execute) => _execute = execute;

        public bool CanExecute(object? parameter) => true;

        public void Execute(object? parameter) => _execute();

        public event EventHandler? CanExecuteChanged
        {
            add { }
            remove { }
        }
    }
}
```

### Why the plugin is structured this way

- **Resolve `MetricStore` in `Initialize`.** The store is a service in the host's
  `IServiceProvider`, so `host.Services.GetService(typeof(MetricStore)) as MetricStore`
  is the supported lookup. Throwing a clear exception when it is missing lets
  `PluginLoader` report `Plugin ProcessMemoryRecorder could not be loaded.` instead of
  failing later in a timer tick. Do not start recording in `Initialize`; just create
  the toolbar item and register it.
- **Create the source on Start, not in `Initialize`.** A recording only exists when
  the user starts one. `MetricSource` takes a synthetic unique path
  (`live://<guid>`), a human-readable display name such as `Live — HH:mm:ss`, a color
  from `MetricPalette.ColorAt(_store.Sources.Count)`, and `isLive: true`. The path must
  be unique because `MetricStore.Find` and `Remove` look up sources by `FilePath` and
  remove only the first match; a fixed path would collide across recordings.
- **One series per recording.** `new MetricSeries("Working Set Bytes", "", MetricUnit.Bytes,
  Capacity)` uses a ring buffer sized for eight hours at one second (`28_800` samples,
  roughly 346 KB per series; when full, the oldest sample is overwritten). `MetricUnit`
  drives Y-axis scaling and legend formatting; `Bytes` is displayed as B/KB/MB/GB. The
  series name `Working Set Bytes` deliberately contains `Bytes`: when a stopped
  recording is saved as PDH-CSV and reopened, `PdhCsvMetricReader` infers the unit from
  the counter name, so the name preserves `MetricUnit.Bytes` across that round-trip.
  Add the series to the source with `source.Add(series)` **before** `_store.Add(source)`.
- **`_store.Add(source)` raises `MetricStore.Changed`.** WPF rebuilds the sidebar cards
  and the metric legend immediately, even when no log file is open. `MetricSource` and
  `MetricSeries` are plain mutable objects; all access stays on the UI thread.
- **Sample on timer ticks.** `DispatcherTimer` fires on the UI thread and passes
  `DateTime.UtcNow.Ticks` to `Tick`. `Process.GetCurrentProcess()` returns the viewer's
  own process; `Refresh()` rereads `WorkingSet64` (bytes). `MetricSeries.Append` ignores
  timestamps that are not strictly newer than the last sample, which keeps the binary
  search invariant intact if the clock steps backwards or a tick repeats. The value is
  cast to `float` because `MetricSeries` stores `float` values.
- **Refresh after every sample.** `host.NotifyMetricDataChanged()` invokes
  `MainViewModel.OnSampled()` in WPF. The view model updates bounds and redraws at most
  four times per second; it also keeps the chart following the right edge when the user
  has not scrolled away.
- **Catch read failures.** A failed process read must never propagate out of a
  `DispatcherTimer.Tick` handler. The plugin stops recording, unchecks the toggle and
  reports a status message instead.
- **Stop freezes, does not delete.** `StopRecording` stops the timer, disposes the
  `Process` handle and clears the plugin's series reference, but leaves the
  `MetricSource` in `MetricStore` with all recorded samples. The card remains in the
  sidebar and can be saved or closed with its own buttons. Starting again creates a
  second live source instead of appending to the first, so two recordings can be
  compared and are not connected by a misleading straight line. `Shutdown` stops
  everything idempotently; `PluginLoader` disposes plugins on host exit.
- **Toolbar item.** `RecorderToolbarItem` implements all `IPluginToolbarItem` members:
  labels for checked/unchecked state, a glyph and accent hex color, tooltip, command
  and `IsChecked`. WPF's toggle button binds `IsChecked` one-way, so the plugin must
  raise `PropertyChanged` for `IsChecked` after changing it. `RelayCommand` implements
  `System.Windows.Input.ICommand`; `CanExecute` always returns true and
  `CanExecuteChanged` has empty add/remove accessors.

## Step 3: Build and install

Build the plugin in Release:

```powershell
dotnet build Plugins/ProcessMemoryRecorder/ProcessMemoryRecorder.csproj -c Release
```

The output is in `Plugins/ProcessMemoryRecorder/bin/Release/net10.0-windows/` and
contains `ProcessMemoryRecorder.dll`, `ProcessMemoryRecorder.deps.json`, a `.pdb` and a
copy of `LumeLite.Core.dll`. Copy only the plugin files into a folder whose name
matches the DLL name inside the WPF application folder:

```powershell
$wpf = 'C:\Tools\LumeLite'   # folder containing LumeLite.exe
New-Item -ItemType Directory -Force "$wpf\plugins\ProcessMemoryRecorder" | Out-Null
Copy-Item .\Plugins\ProcessMemoryRecorder\bin\Release\net10.0-windows\ProcessMemoryRecorder.dll "$wpf\plugins\ProcessMemoryRecorder\"
Copy-Item .\Plugins\ProcessMemoryRecorder\bin\Release\net10.0-windows\ProcessMemoryRecorder.deps.json "$wpf\plugins\ProcessMemoryRecorder\"
```

Do not copy `LumeLite.Core.dll` or the `.pdb`. If you built the project standalone
outside the repository, use its `bin\Release\net10.0-windows\...` paths instead.
Restart LumeLite WPF: plugins are loaded once during startup, so there is no hot
reload. If you use a local in-repo build and added a copy target, rebuilding WPF places
it under `plugins\ProcessMemoryRecorder\` automatically.

### Using the recording in WPF

1. After restart, a toggle button with the light-blue dot glyph and label **Record RAM**
   appears in the toolbar next to the built-in toolbar items. (If you install both
   recorder plugins, both toggles appear in plugin load order.)
2. Click **Record RAM**. The label switches to **Stop RAM**, the status bar shows
   `Recording process memory.`, and the sidebar's **PERFORMANCE LOGS** section gets a
   card such as `Live — 10:15:30` with `1 counters · no data`.
3. After the first timer tick, the metric legend gets a chip named **Working Set
   Bytes** and the curve is drawn over the timeline; if the chip is not selected, click
   it to show the curve. The curve is drawn in the palette color WPF assigns per
   series; the source's `ColorHex` is used for the sidebar card's dot. Note that the
   sidebar card is a snapshot rebuilt only on `MetricStore.Changed` (source add/remove),
   so its time-span text stays `no data` while a live recording runs until the source
   list changes or the recording is saved and reopened; the legend chip and curve do
   update live through `OnSampled()`.
4. Click **Stop RAM**. The source stays in the sidebar and keeps its recorded samples;
   a new click on **Record RAM** creates a second live card and leaves the first
   untouched. The frozen card's displayed time span refreshes when the source list is
   rebuilt (for example after saving and reopening the recording).
5. Use the card's save button (`⤓`, "Save this recording as a performance log") to
   write it as PDH-CSV. The file can be reopened in LumeLite through the normal open
   dialog or read with PerfMon. Close (`✕`) removes the source from the store.
6. Live metric sources are **not** saved in the session file
   (`%APPDATA%\LumeLite\session.json` only stores log sources, bookmarks, highlight
   rules and UI state). Save a recording you want to keep before closing WPF.

### Host limitation: TUI and PowerShell

| Host | `MetricStore` registered | Renders `ToolbarItems` | Metric refresh callback |
|---|---|---|---|
| WPF | Yes (`sc.AddSingleton<MetricStore>()` in `App.xaml.cs`) | Yes (`PluginToolbarItems.ItemsSource = pluginHost.ToolbarItems`) | `MainViewModel.OnSampled` |
| TUI | No (`AddLogViewerCore` only in `Program.cs`) | No (`ToolbarItems` is never bound) | No-op `() => { }` |
| PowerShell | No (`AddLogViewerCore` only in `ServiceLocator.cs`) | No | No-op `() => { }` |

Consequences, all verified against the real loader:

- Copying `ProcessMemoryRecorder` into the TUI or PowerShell `plugins` folder does not
  enable recording. Because `MetricStore` is not registered, `Initialize` throws
  `InvalidOperationException("MetricStore is not registered.")`; `PluginLoader` catches
  it, unloads the load context and reports `Plugin ProcessMemoryRecorder could not be
  loaded.` The TUI shows that status message; PowerShell records it in
  `PluginStatusMessages` and `Get-LogPlugin` emits it as a warning. TUI and PowerShell
  still start normally and all parser plugins keep working.
- `DispatcherTimer` requires `WindowsBase` from the WindowsDesktop/WPF runtime. The TUI
  and PowerShell hosts only carry `Microsoft.NETCore.App`; a hypothetical non-WPF host
  that did register a `MetricStore` would load the plugin, but executing the toolbar
  command would throw `FileNotFoundException` for `WindowsBase` when the timer is
  created. Supporting recording in TUI or PowerShell would first require host changes
  (registering `MetricStore`, rendering or otherwise triggering toolbar items, a metric
  refresh path, and a timer strategy that does not require WPF). None of that exists
  today, so keep recording plugins WPF-only.
- Analyzers are also not a plugin contribution point; they are registered as factories
  in Core composition (`AddLogViewerCore`). `IPluginHost` offers only toolbar items,
  parsers, status text, service access and the metric-refresh notification.

## Testing tips

- The plugin exposes `Tick(long utcTicks)` as a public test seam so tests do not need a
  running WPF dispatcher or real-time waiting. `IsRecording` is public as well.
- Test through a fake `IServiceProvider` that returns a `MetricStore` (and, if you use
  real `PluginHost`, an `IParserRegistry` when needed), or load the built DLL through
  `PluginLoader.LoadAll` with a `PluginHost` whose status callback collects messages
  and whose metric callback counts refresh calls. `Tests/Plugins/PluginLoaderTests.cs`
  and `Tests/ViewModels/TestBed.cs` show both styles; `Tests/ViewModels/RecordingTests.cs`
  and `Tests/Metrics/MetricSamplerTests.cs` show recording assertions.
- Good assertions: the source is added only after the command executes; the source is
  live; the series receives ascending UTC ticks; `NotifyMetricDataChanged` runs once per
  tick; the second command stops the timer, sets `IsChecked` false and leaves the source
  frozen in the store; a second start adds a separate source; duplicate/older timestamps
  do not append; `Shutdown` is safe to call even when not recording.
- The `Tests` project references `Plugins/LumeLite.Plugins.PerfCounterRecorder` directly;
  the same pattern works for a new recording plugin project:
  `<ProjectReference Include="..\Plugins\ProcessMemoryRecorder\ProcessMemoryRecorder.csproj" />`.
- Add the plugin to the repository's solution and tests if you want CI to build and test
  it. Remember `packages.lock.json` for new projects under `Directory.Build.props`.

## Threading and lifecycle traps

- **Everything touches the UI thread.** `MetricStore`, its `Sources` list, each
  `MetricSource.Series` list and the `MetricSeries` ring buffers have no locks.
  `Initialize`, toolbar commands and `DispatcherTimer.Tick` all run on the WPF UI
  thread, so appending samples there is safe. Do not append from a
  `System.Timers.Timer`, `System.Threading.Timer` or background task: it races with
  sidebar/legend rebuilds and timeline rendering. If a measurement is expensive, run
  only the read on a worker and marshal the resulting `(ticks, value)` to the UI thread
  before calling `MetricSeries.Append` and `NotifyMetricDataChanged`.
- **Stop the timer and dispose resources.** Stop the timer in both the Stop path and
  `Shutdown`; `LoadedPlugin.Dispose` calls `Shutdown` on exit and swallows exceptions,
  so `Shutdown` must still be safe if called twice or while idle. Dispose
  `Process`/handles you hold, and do not keep a timer running that references a
  finished recording.
- **Keep timestamps strictly ascending.** `MetricSeries.Append` drops any sample whose
  timestamp is less than or equal to the last one. Use `DateTime.UtcNow.Ticks` and
  never mix local ticks into the series; UTC ticks are what the timeline overlay and
  `PdhCsvWriter` expect.
- **Capacity is a ring buffer.** At one sample per second, `28_800` samples cover eight
  hours; older values are overwritten, not an error. Choose capacity based on cadence
  and desired retention; very high-frequency recording needs a larger buffer or
  downsampling.
- **Use a unique synthetic source path per recording.** `MetricStore.Find`/`Remove` key
  on `FilePath`; reusing a fixed `live://` path makes closing or looking up a source
  ambiguous. Also do not add a source on every tick; add once per recording start.
- **Unit and scale.** Store the value in the unit you declare. `MetricUnit.Bytes` expects
  bytes; if you store megabytes, declare a consistent unit or scale before appending.
  `MetricUnitFormatter` formats bytes as B/KB/MB/GB with two decimals above 1024.
  Keep `"Bytes"` in a bytes counter's name if you want PDH-CSV reloads to infer
  `MetricUnit.Bytes` instead of falling back to `MetricUnit.Count`.
- **Refresh cadence.** Calling `NotifyMetricDataChanged()` once per sample is the
  expected pattern; WPF throttles redraws to 250 ms and still updates data bounds on
  each call. If you append several series in one tick, call it once after the tick.
- **Missing services or runtime.** Resolve `MetricStore` in `Initialize` and fail with a
  clear exception if it is absent; use `UseWPF`/`DispatcherTimer` only if you accept the
  WPF-only runtime requirement.

Related pages: [Plugin System](Plugin-System),
[Metrics and Performance Data](Metrics-and-Performance-Data),
[Developer Overview](Developer-Overview), [Install Plugins](Install-Plugins),
[Build a Parser Plugin](Build-a-Parser-Plugin).
