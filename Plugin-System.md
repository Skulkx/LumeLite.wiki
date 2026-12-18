# Plugin System

Plugins let LumeLite gain capabilities without changing the core application. Today there are two kinds: **parser plugins** that add log formats, and the optional **performance counter recorder** plugin that adds live metric recording. This page explains what plugins do for you, how LumeLite loads them, and where you can see them in each interface. For installation steps, see [Install Plugins](Install-Plugins).

## Parser plugins

A parser plugin contributes one or more log parsers to the shared parser registry. You do not select a parser per file: when you open a log, LumeLite tries the loaded parsers in priority order and uses the first one that accepts the file. The matching parser's name appears on the source card in WPF and TUI (and as `ParserName` on `LogSource` objects in PowerShell), so you can always tell how a file was read.

| Plugin | What it adds |
|---|---|
| `ParserUniversalText` | Universal Text fallback for unknown text formats |
| `ParserCmTrace` | Microsoft Configuration Manager / CMTrace logs |
| `ParserLogcat` | Android Logcat |
| `ParserJson` | Docker/Kubernetes JSON and JSON Lines |
| `ParserCsv` | ETW CSV and CSV auto-detection |
| `ParserWeb` | W3C Extended, Apache/Nginx Combined, Log4j/Log4net/NLog |
| `ParserLinuxLogs` | Syslog and Journald |
| `ParserWindowsLogs` | EVTX, SQL Server Error Log, Windows Event Log text/CSV |

The complete format list, typical extensions, large-file notes, and priority order are on [Supported Formats](Supported-Formats).

> **Analyzers are not plugins.** The general analyzers and the Android analyzer packages are built into LumeLite's core composition, regardless of which parser plugins you installed. WPF (the **Analysis** tab) and PowerShell (`Get-LogAnalysis`) run them; the TUI has no analysis panel. The Android analyzers simply evaluate only entries from sources parsed by `Android Logcat`.

## Recording plugin: PerfCounterRecorder

`PerfCounterRecorder` adds live performance recording to **WPF**:

- **Toolbar button:** a `● Record` button appears in the toolbar. Clicking it starts recording and the button switches to a red `Stop`. Clicking again stops recording.
- **Live source:** every second the plugin reads eight Windows performance counters (CPU, committed and available memory, paging file usage, disk transfer time and throughput, GPU engine utilization, and GPU adapter memory) and appends them to a live source named `Live — HH:mm:ss`. The source appears under **PERFORMANCE LOGS** in the sources panel, and its selected curves are drawn over the timeline. A recording keeps up to 28,800 samples per series (about eight hours at one-second intervals); older samples roll off.
- **Missing counters:** if some counters cannot be opened (for example GPU counters in a VM or RDP session), the source card notes `N of M counters unavailable` and recording still runs. If *no* counter can be opened, LumeLite does not start an empty recording; it shows a status message explaining that the account needs the local **Performance Log Users** group membership and a sign-out/sign-in.
- **Saving:** stopping freezes the live source, but it stays readable. Use the save button on the performance log card (tooltip: save this recording as a performance log) to write it as a PDH-CSV file. You can reopen that CSV in WPF later, or in Windows Performance Monitor. Closing the performance log card removes the source and its curves.

> **WPF only:** The recorder needs the WPF metric store and toolbar rendering. The TUI and PowerShell module do not register the metric store or render plugin toolbar items. If you place `PerfCounterRecorder` next to `LumeLite.TUI.exe` or the PowerShell module, its initialization fails and the loader reports `Plugin PerfCounterRecorder could not be loaded.` in the status line or as a `Get-LogPlugin` warning.

See [Metrics and Performance Data](Metrics-and-Performance-Data) for working with curves, PDH-CSV, and `.blg` files.

## How loading works

In user terms, startup happens in this order:

1. The host looks in the `plugins` folder next to its executable or module DLL.
2. It visits subfolders alphabetically and expects `plugins\<Name>\<Name>.dll`.
3. Each assembly is loaded into its own isolated, collectible load context. LumeLite finds the assembly's public parameterless plugin entry point and calls it once during startup. If several plugin classes exist in one assembly, only one entry point is used; each assembly is expected to expose exactly one.
4. The plugin initializes: parser plugins register their parsers, and the recorder adds its toolbar button and hooks into sampling.
5. On exit, plugins are shut down in reverse order. You do not need to restart the whole system, but adding, removing, or updating a plugin requires restarting LumeLite because the folder is scanned only at startup.

**Isolated does not mean sandboxed.** Separate load contexts keep one plugin's private dependencies from colliding with another's and allow the host's core contract to be shared, but plugins still run in the LumeLite process with your full user rights. There is no signature verification, no permission prompt, and no plugin manager in WPF or TUI.

A broken plugin never blocks startup: the loader catches the error, unloads that plugin, posts `Plugin <Name> could not be loaded.` to the host's status channel, and continues with the remaining plugins. PowerShell exposes these messages as warnings from `Get-LogPlugin`.

```mermaid
sequenceDiagram
    participant User
    participant Host as LumeLite host
    participant Loader as Plugin loader
    participant Plugin as Plugin assembly
    participant View as Log view
    User->>Host: Start LumeLite
    Host->>Loader: Scan plugins folder
    Loader->>Plugin: Load Name.dll and initialize
    Plugin-->>Host: Register parsers or toolbar item
    User->>Host: Open a log file
    Host->>Host: Pick matching parser by priority
    Host->>View: Show entries and timeline
```

## Where plugins are visible

| Interface | Parser plugins | Recorder plugin | Diagnostics |
|---|---|---|---|
| **WPF** | Parser name on each source card; formats become selectable automatically | `Record` / `Stop` toolbar button; live source under **PERFORMANCE LOGS**; curve chips in the timeline legend | Status bar message on plugin load failure |
| **TUI** | Parser name on each source card; same parser plugin loader and folder rule next to `LumeLite.TUI.exe` | Not usable (no toolbar, no metric store) | Status line message on load failure |
| **PowerShell** | Same 15 parsers from the module's `plugins\` folder; `Get-LogParser` lists names, priorities, and extensions | Not usable (no metric store or toolbar) | `Get-LogPlugin` lists Id, DisplayName, Version, AssemblyName and writes load warnings |

![WPF toolbar with the recorder plugin active](assets/screenshots/wpf/wpf-plugin-toolbar.png)

In the WPF toolbar the plugin contributes the toggle button between **Find** and the theme button (`Stop` while recording).

![PowerShell plugin diagnostics](assets/screenshots/powershell/ps-plugin-diagnostics.png)

In PowerShell, `Get-LogPlugin` shows the loaded parser plugins and `Get-LogParser` shows the resulting parser registry.

## Plugin trust

Plugins are deliberately powerful local code, equivalent to running another program as yourself. The trust boundary is simple:

- **Only unpack plugins from a source you trust.** A plugin ZIP can contain arbitrary code.
- **No sandbox, no signature.** The app does not verify publisher signatures and does not restrict what a plugin can read, write, or execute.
- **Keep the program folder protected.** Anyone who can write to the app folder or your user profile can replace plugins or the app itself; this is outside LumeLite's threat model.
- **Updates are code changes too.** Treat plugin updates with the same care as installing a new plugin.

Read more in [Security and Privacy](Security-and-Privacy) and the full [`SECURITY.md`](https://github.com/Skulkx/LumeLite/blob/main/SECURITY.md) in the repository.

## Next steps

- [Install Plugins](Install-Plugins) – install, update, remove, and verify plugins in each host
- [Build a Parser Plugin](Build-a-Parser-Plugin) – implement `ILogViewerPlugin` and register `ILogParser` implementations
- [Build a Recording Plugin](Build-a-Recording-Plugin) – build a plugin with a toolbar item and host services
- [Developer Overview](Developer-Overview) – project layout, build, and tests
