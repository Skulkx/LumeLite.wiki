# Install PowerShell

The LumeLite PowerShell module lets you load log files once and query them from `pwsh`: filter and search entries, compute statistics, run analysis, render timeline bars, and export results. It is a binary module built on the same core as WPF and TUI, and its release ZIP includes all eight parser plugins.

## Prerequisites

| Requirement | Details |
|---|---|
| Operating system | Windows 10 or Windows 11, x64 |
| PowerShell | **PowerShell 7.6 or newer** (`pwsh`). The module targets .NET 10 and its manifest requires PowerShell 7.6. Windows PowerShell 5.1 is not supported. |
| Rights | A normal user account. No elevation is required. |

Check your PowerShell version:

```pwsh
$PSVersionTable.PSVersion
```

If you are on an older version, install the current PowerShell 7 release from Microsoft or GitHub, then open a new `pwsh` window.

## 1. Download the release

From the [LumeLite releases page](https://github.com/Skulkx/LumeLite/releases), download:

- `LumeLite-<version>-powershell-win-x64.zip` (for example `LumeLite-1.0.0-powershell-win-x64.zip`)
- optionally `SHA256SUMS.txt` to verify the downloads

> **Note:** The PowerShell ZIP bundles the module and all eight parser plugins under `plugins\`. It does **not** include the `samples` folder that ships with the WPF and TUI ZIPs.

## 2. Unblock and extract

If Windows marked the ZIP as downloaded from the internet, unblock it before extracting (harmless if it was not blocked):

```pwsh
Unblock-File .\LumeLite-1.0.0-powershell-win-x64.zip
Expand-Archive -Path .\LumeLite-1.0.0-powershell-win-x64.zip -DestinationPath C:\Tools\LumeLite.PowerShell
```

The extracted folder contains the module manifest and its files:

```text
C:\Tools\LumeLite.PowerShell\
├── LumeLite.PowerShell.psd1        (module manifest)
├── LumeLite.PowerShell.dll
├── LumeLite.PowerShell.ps1xml      (table and list formatting)
├── README.md
├── ... private dependency DLLs ...
└── plugins\
    ├── ParserCmTrace\
    │   └── ParserCmTrace.dll
    ├── ParserCsv\
    ├── ParserJson\
    ├── ParserLinuxLogs\
    ├── ParserLogcat\
    ├── ParserUniversalText\
    ├── ParserWeb\
    └── ParserWindowsLogs\
```

The manifest filename is `LumeLite.PowerShell.psd1`. Keep the `plugins` folder next to `LumeLite.PowerShell.dll`; the module loads its parsers from there with the same plugin loader as WPF and TUI.

## 3. Import the module and verify

```pwsh
Import-Module C:\Tools\LumeLite.PowerShell\LumeLite.PowerShell.psd1
```

Check the loaded plugins, parsers, and cmdlets:

```pwsh
Get-LogPlugin    # loaded plugins: Id, DisplayName, Version, AssemblyName
Get-LogParser    # available parsers: Name, Priority, SupportedExtensions
Get-Command -Module LumeLite.PowerShell
```

`Get-LogPlugin` should list eight parser plugins. If a plugin fails to load, `Get-LogPlugin` writes the load diagnostic as a warning while the remaining plugins stay available.

![Get-LogPlugin and Get-LogParser output](assets/screenshots/powershell/ps-plugin-diagnostics.png)

To import the module by name without a path, place the extracted folder under your user module directory in the standard versioned layout, for example `Documents\PowerShell\Modules\LumeLite.PowerShell\1.0.0\`, and then run `Import-Module LumeLite.PowerShell`.

## 4. Load a log and run your first query

You can open any log file on your machine. For a quick test, use the synthetic samples from the WPF/TUI release ZIP (`samples\sample-app-universal.log`, `sample-service-jsonlines.json`, `sample-ccmexec-cmtrace.log`) or your own logs. The PowerShell ZIP has no samples of its own.

```pwsh
Open-LogFile C:\Logs\app.log
Get-LogSource
```

`Open-LogFile` outputs one `LogSource` summary per file (display name, parser, entry count, live flag, path). Then query the loaded store:

```pwsh
Get-LogEntries -Level Error,Warning -Pattern timeout | Select-Object -First 20

Search-Log -Pattern 'failed after \d+s' -UseRegex | Select-Object -First 10

Get-LogStatistics | Format-List
Get-LogAnalysis -Analyzer 'Known*' | Format-List Severity, AnalyzerName, Title
Get-LogTimeline -BucketCount 48 -Color -Width 60

Get-LogEntries -Level Error -Pattern timeout |
    Export-Log -Path .\errors.csv -Format Csv
```

The first command filters errors and warnings containing `timeout`, the second searches with a regular expression, and the middle commands show statistics, analysis findings, and colored timeline bars. The last command exports matching entries to CSV.

![Querying loaded sources and entries](assets/screenshots/powershell/ps-query.png)

### Session behavior

The PowerShell module keeps loaded sources **in memory only** for the lifetime of the `pwsh` process. There is no session file and no persistence between PowerShell processes: opening a new window starts with no files loaded. Sources stay open until you close them or exit PowerShell:

```pwsh
Close-LogFile -All
```

`Close-LogFile` supports `-WhatIf` and `-Confirm` because it uses PowerShell's confirmation framework; pass `-Confirm:$false` if your session is configured to prompt for medium-impact actions.

## 5. Update

Because a loaded module's DLLs are locked by `pwsh`, update in a fresh PowerShell session:

1. Close the current `pwsh` session (or run `Remove-Module LumeLite.PowerShell`).
2. Extract the new `LumeLite-<newversion>-powershell-win-x64.zip` to a new folder (or over the old folder while no session has it loaded).
3. Start a new `pwsh` and import the module again.

The module can update an individual parser independently: extract that plugin's ZIP into the module folder (it creates `plugins\<Name>\`) and restart PowerShell:

```pwsh
Expand-Archive -Path .\ParserCmTrace-1.0.0-win-x64.zip -DestinationPath C:\Tools\LumeLite.PowerShell -Force
```

Do not add `PerfCounterRecorder` to the module folder and expect recording: the recorder plugin requires the WPF metric store and toolbar, so it fails to initialize in PowerShell and shows up as a load warning in `Get-LogPlugin`.

## Uninstall

Close PowerShell (or run `Remove-Module LumeLite.PowerShell`), then delete the extracted module folder:

```pwsh
Remove-Item -Recurse -Force C:\Tools\LumeLite.PowerShell
```

The module does not write a session file or install anything into your profile. Temp files created for UTF-16 transcoding are normally removed when sources close or when PowerShell exits.

Continue with the [PowerShell Guide](PowerShell-Guide) for workflows and the [PowerShell Cmdlet Reference](PowerShell-Cmdlet-Reference) for all parameters and examples.
