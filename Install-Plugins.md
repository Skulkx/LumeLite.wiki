# Install Plugins

LumeLite ships its optional features as plugins. There is no installer or plugin manager: a plugin is a folder under `plugins\` next to the host application, and LumeLite picks it up at startup. This page explains which plugins exist, where they go in each interface, and how to check, update, or remove them.

> **Security first:** Plugins are executable code. They run with your user rights, are loaded without a signature check or sandbox, and can do anything your account can do. Only unpack plugin ZIPs from a trustworthy source. See [Security and Privacy](Security-and-Privacy) for the trust model.

## Plugin families

LumeLite has two plugin families.

### Parser plugins (8)

Parser plugins teach LumeLite to read log formats. Each plugin registers one or more parsers automatically at startup. They ship on the releases page as individual ZIPs named `<AssemblyName>-<version>-win-x64.zip`.

| Plugin name (folder and DLL) | Parsers contributed | Formats |
|---|---|---|
| `ParserUniversalText` | Universal Text | Fallback for arbitrary text logs; **required for unknown formats** |
| `ParserCmTrace` | CMTrace | Microsoft Configuration Manager / CMTrace logs |
| `ParserLogcat` | Android Logcat | Android Logcat `threadtime` and `brief` |
| `ParserJson` | Docker/Kubernetes JSON, JSON Lines | Container logs and JSONL/ndjson |
| `ParserCsv` | ETW CSV (tracerpt), CSV Auto-Detect | ETW traces and generic CSV logs |
| `ParserWeb` | W3C Extended, Apache/Nginx Combined, Log4j/Log4net/NLog | Web server and application logs |
| `ParserLinuxLogs` | Syslog, Journald | Linux and systemd logs |
| `ParserWindowsLogs` | Windows Event Log (EVTX), SQL Server Error Log, Windows Event Log (text/CSV) | Windows event and SQL Server logs |

All eight together provide the full set of 15 parsers listed on [Supported Formats](Supported-Formats).

### Recording plugin (1)

`PerfCounterRecorder` adds live performance counter recording to the WPF toolbar (`Record` / `Stop`) and writes samples into a live performance log that overlays the timeline. It is optional and **WPF-only**: the TUI and PowerShell module do not host the metric store or render plugin toolbar items.

## Where plugins live

The rule is the same for every host:

```text
<host folder>\plugins\<Name>\<Name>.dll
```

- `<host folder>` is the folder containing `LumeLite.exe` (WPF), `LumeLite.TUI.exe` (TUI), or `LumeLite.PowerShell.dll` (PowerShell module).
- `<Name>` is the plugin assembly name, such as `ParserUniversalText` or `PerfCounterRecorder`.
- The DLL file name must match the folder name. If the folder is named differently or the DLL is missing, the plugin is ignored.

Each plugin ZIP already contains a `plugins\<Name>\` folder, so extracting a plugin ZIP **into the host folder** creates the correct layout. A plugin folder may also contain extra dependency DLLs next to the main `<Name>.dll`; keep the folder contents together.

```mermaid
flowchart TB
    ZIP["ParserUniversalText-1.0.0-win-x64.zip"] -->|"Extract into host folder"| PL["plugins/"]
    HOST["LumeLite.exe / LumeLite.TUI.exe / PowerShell module folder"] --> PL
    PL --> D1["ParserUniversalText/"]
    D1 --> DLL1["ParserUniversalText.dll"]
    PL --> D2["ParserCmTrace/ + other parser plugins"]
    PL --> D3["PerfCounterRecorder/ (WPF only)"]
```

## Host differences at a glance

| Host | Parser plugins in release ZIP? | Recorder plugin? | How plugins are added |
|---|---|---|---|
| **WPF** (`LumeLite.exe`) | No | No (separate ZIP) | Unpack the desired plugin ZIPs into the app folder |
| **TUI** (`LumeLite.TUI.exe`) | No | Not supported | Unpack the desired parser plugin ZIPs into the app folder |
| **PowerShell** (`LumeLite.PowerShell.psd1`) | **Yes, all 8 bundled** under `plugins\` | Not supported | Already included; individual plugins can be updated by unpacking their ZIP into the module folder |

## Install parser plugins in WPF or TUI

1. Close LumeLite.
2. Download the plugin ZIPs you want from the [releases page](https://github.com/Skulkx/LumeLite/releases), for example `ParserUniversalText-1.0.0-win-x64.zip`. At minimum download `ParserUniversalText`; download all eight for complete format coverage.
3. Unblock the ZIPs if Windows marked them as downloaded (optional, harmless if not blocked).
4. Extract each plugin ZIP into the host folder so that `plugins\<Name>\` appears next to the executable.

The following WPF example installs one plugin; use the folder containing `LumeLite.TUI.exe` for the TUI:

```pwsh
Set-Location C:\Apps\LumeLite
Expand-Archive -Path C:\Downloads\ParserUniversalText-1.0.0-win-x64.zip -DestinationPath . -Force
```

Or install all parser plugins at once:

```pwsh
Get-ChildItem C:\Downloads\Parser*-1.0.0-win-x64.zip |
    ForEach-Object { Expand-Archive -Path $_.FullName -DestinationPath . -Force }
```

5. Start the host again. Parsers are registered during startup; a running instance does not pick up new plugins.

### Optional: install the recorder in WPF

```pwsh
Set-Location C:\Apps\LumeLite
Expand-Archive -Path C:\Downloads\PerfCounterRecorder-1.0.0-win-x64.zip -DestinationPath . -Force
```

Restart WPF. A `Record` button appears in the toolbar (it changes to `Stop` while recording). If your account cannot read performance counters, LumeLite reports that no counters could be opened and mentions the local **Performance Log Users** group.

## PowerShell: bundled parsers and individual updates

The PowerShell release ZIP already contains all eight parser plugins under `plugins\` inside the module folder, so there is nothing to unpack for normal use:

```pwsh
Expand-Archive -Path .\LumeLite-1.0.0-powershell-win-x64.zip -DestinationPath C:\Tools\LumeLite.PowerShell
Import-Module C:\Tools\LumeLite.PowerShell\LumeLite.PowerShell.psd1
Get-LogPlugin
```

To update a single parser independently, extract that plugin's new ZIP into the **module folder** (the folder containing `LumeLite.PowerShell.psd1`) with `-Force`, then start a new PowerShell session:

```pwsh
Expand-Archive -Path .\ParserLogcat-1.0.0-win-x64.zip -DestinationPath C:\Tools\LumeLite.PowerShell -Force
```

Extracting into the module folder overwrites the files under `plugins\ParserLogcat\`. Because loaded module DLLs are locked by `pwsh`, do this before importing the module or in a new session.

## Check which plugins are loaded

### PowerShell

```pwsh
Get-LogPlugin   # Id, DisplayName, Version, AssemblyName; warnings for failed plugins
Get-LogParser   # Name, Priority, SupportedExtensions for every registered parser
```

`Get-LogPlugin` prints each loaded plugin and writes load failures as warnings. `Get-LogParser` shows the parsers that are actually available, sorted by priority.

### WPF

WPF has no plugin list or plugin manager. Visible indicators are:

- the source card's parser name after opening a file (for example `Universal Text` or `CMTrace`);
- the **Record** button when `PerfCounterRecorder` loaded;
- the status bar message `Plugin <Name> could not be loaded.` when a plugin fails during startup.

### TUI

The TUI also has no plugin manager. Parser names appear on the source cards once files are loaded, and a plugin load failure appears in the status line. The TUI has no toolbar for plugin items.

## Updating plugins

- **Individual plugin:** close the host, extract the new `<Name>-<newversion>-win-x64.zip` into the host folder (or PowerShell module folder) with `-Force`, and restart the host. Each plugin can be updated independently of the app and of other plugins.
- **App update:** extracting a new host ZIP does not delete your existing `plugins\` folder. For a clean update, extract the new app into a fresh folder and copy `plugins\` across, or extract over the old folder keeping plugins.
- Old files in a plugin folder can linger if a newer plugin version renamed or removed a dependency. If you suspect a stale-file problem, delete that plugin's folder under `plugins\` and extract the new ZIP again.

## Removing plugins

1. Close the host.
2. Delete the plugin folder `plugins\<Name>\`.
3. Restart the host.

Removing `PerfCounterRecorder` removes the `Record` button. Removing a parser plugin removes its formats; removing `ParserUniversalText` removes the fallback, so files that no remaining parser claims fail with an error explaining that the Universal Text plugin is not loaded.

## Broken or missing plugins

LumeLite is designed to start even when plugins are missing or broken:

- If the `plugins` folder does not exist, the app starts with no plugins. Without `ParserUniversalText`, formats not claimed by any loaded parser fail with a clear message.
- If a plugin DLL is missing from its folder, has no public plugin entry point, or was extracted to the wrong path, the loader skips it.
- If a plugin throws while loading or initializing, the loader unloads it and reports `Plugin <Name> could not be loaded.` in the status bar (or as a warning from `Get-LogPlugin` in PowerShell). Remaining plugins continue to load and the app keeps working.
- A missing fallback parser produces a load error for the affected file only; other open files stay usable.

Restart the host after fixing a plugin folder. For symptoms and fixes, see [Troubleshooting](Troubleshooting).

## Next steps

- [Plugin System](Plugin-System) – how parser and recorder plugins work in each interface
- [Build a Parser Plugin](Build-a-Parser-Plugin) – create your own format plugin
- [Build a Recording Plugin](Build-a-Recording-Plugin) – create your own toolbar/metric plugin
