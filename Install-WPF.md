# Install WPF

The WPF app is the primary LumeLite interface. It ships as a framework-dependent ZIP for Windows x64: there is no installer, no registry setup, and no elevation prompt. You extract it, add the parser plugins you need, and run `LumeLite.exe`.

## Prerequisites

| Requirement | Details |
|---|---|
| Operating system | Windows 10 or Windows 11, x64 |
| Runtime | [.NET 10 Desktop Runtime (x64)](https://dotnet.microsoft.com/en-us/download/dotnet/10.0). It includes the .NET Runtime, so you do not need to install both. |
| Disk and memory | Enough space for the extracted app, plugins, and your logs. As a rule of thumb, about 30 million log entries use roughly 1.2 GB of RAM. |
| Rights | A normal user account. No administrator rights are needed to run LumeLite. The optional recorder may need membership in the local **Performance Log Users** group to read counters. |

To check which runtimes are installed:

```pwsh
dotnet --list-runtimes
```

You should see a `Microsoft.WindowsDesktop.App 10.x` entry. If the app does not start because the runtime is missing, install the .NET 10 Desktop Runtime from Microsoft and try again.

## 1. Download the release

Open the [LumeLite releases page](https://github.com/Skulkx/LumeLite/releases) and download these assets for the version you want, for example `1.0.0`:

- `LumeLite-<version>-wpf-win-x64.zip` – the WPF application and its `samples` folder
- the parser plugin ZIPs you need, for example `ParserUniversalText-<version>-win-x64.zip`
- optionally `PerfCounterRecorder-<version>-win-x64.zip` for live performance recording
- optionally `SHA256SUMS.txt` to verify the downloads

> **Important:** The WPF release ZIP contains **no parser plugins** and **no recorder plugin**. Without at least `ParserUniversalText`, files whose format is not claimed by another loaded parser fail with a clear error message. To load all four included sample logs, unpack all eight parser plugin ZIPs.

Each plugin ZIP contains a `plugins\<Name>\` folder, so extracting it into the app folder creates the expected plugin layout automatically.

## 2. Unblock and extract

If Windows marked the downloaded ZIP as coming from the internet, clear that mark before extracting. This is standard Windows guidance for downloaded archives; if the file is not blocked, `Unblock-File` does nothing harmful.

```pwsh
Unblock-File .\LumeLite-1.0.0-wpf-win-x64.zip
```

Optional integrity check against the published checksum file:

```pwsh
(Get-FileHash .\LumeLite-1.0.0-wpf-win-x64.zip -Algorithm SHA256).Hash
Get-Content .\SHA256SUMS.txt
```

Extract the application to a folder you control, for example `C:\Apps\LumeLite`:

```pwsh
Expand-Archive -Path .\LumeLite-1.0.0-wpf-win-x64.zip -DestinationPath C:\Apps\LumeLite
```

If you prefer Explorer, use **Extract All…** and, if the ZIP's Properties dialog shows an **Unblock** checkbox, tick it before extracting.

### Folder layout

After extracting the app (and optionally plugins), the folder looks like this:

```text
C:\Apps\LumeLite\
├── LumeLite.exe
├── LumeLite.Core.dll
├── ... other application files ...
├── samples\
│   ├── sample-android-logcat.log
│   ├── sample-app-universal.log
│   ├── sample-ccmexec-cmtrace.log
│   └── sample-service-jsonlines.json
└── plugins\                        (created when you unpack plugin ZIPs)
    ├── ParserUniversalText\
    │   └── ParserUniversalText.dll
    ├── ParserCmTrace\
    ├── ... other parser plugins ...
    └── PerfCounterRecorder\        (optional, WPF only)
```

The executable is named `LumeLite.exe`. Do not rename the plugin folders or DLLs: the loader looks for `plugins\<Name>\<Name>.dll`.

## 3. Install parser plugins

At minimum, install the Universal Text fallback plugin. It handles unknown text formats and is required whenever no specialized parser matches a file. Install the other parser plugins for the formats you work with; the [Supported Formats](Supported-Formats) page shows which plugin covers which format.

| Plugin ZIP | Adds support for |
|---|---|
| `ParserUniversalText` | Universal Text fallback for arbitrary text logs (**required for unknown formats**) |
| `ParserCmTrace` | Microsoft ConfigMgr / CMTrace logs |
| `ParserLogcat` | Android Logcat (`threadtime` and `brief`) |
| `ParserJson` | Docker/Kubernetes JSON and JSON Lines |
| `ParserCsv` | ETW CSV (`tracerpt`) and CSV auto-detection |
| `ParserWeb` | W3C Extended, Apache/Nginx Combined, Log4j/Log4net/NLog |
| `ParserLinuxLogs` | Syslog and Journald |
| `ParserWindowsLogs` | EVTX, SQL Server ERRORLOG, Windows Event Log text/CSV |

From the app folder, extract the plugin ZIPs you downloaded. Repeat for each ZIP, or extract all parser plugin ZIPs at once:

Install the minimum fallback plugin:

```pwsh
Set-Location C:\Apps\LumeLite
Expand-Archive -Path C:\Downloads\ParserUniversalText-1.0.0-win-x64.zip -DestinationPath . -Force
```

Or install all eight parser plugins at once (adjust the source path as needed):

```pwsh
Get-ChildItem C:\Downloads\Parser*-1.0.0-win-x64.zip |
    ForEach-Object { Expand-Archive -Path $_.FullName -DestinationPath . -Force }
```

Each extraction creates `plugins\<PluginName>\` next to `LumeLite.exe`.

### Optional: performance counter recorder

The `PerfCounterRecorder` plugin adds the **Record** / **Stop** toolbar button that samples CPU, memory, disk, and GPU counters once per second and draws them on the timeline. It is optional and only works in WPF.

```pwsh
Set-Location C:\Apps\LumeLite
Expand-Archive -Path C:\Downloads\PerfCounterRecorder-1.0.0-win-x64.zip -DestinationPath . -Force
```

Reading performance counters may require your account to be a member of the local **Performance Log Users** group. If no counters can be opened, LumeLite shows a status message explaining this; add the account to the group, sign out, and sign back in. On machines or VMs without GPU counters, the recorder still works and notes which counters are unavailable.

## 4. First start

Start the app by double-clicking `LumeLite.exe` or from PowerShell:

```pwsh
& C:\Apps\LumeLite\LumeLite.exe
```

You can also pass files on the command line or drag files onto the window at any time:

```pwsh
& C:\Apps\LumeLite\LumeLite.exe C:\Logs\app.log C:\Logs\setup.log
```

The empty workspace appears in the dark theme (the **Dark** / **Light** button switches themes):

![LumeLite start screen](assets/screenshots/wpf/wpf-start.png)

The screenshot above was captured with the optional recorder installed, so it shows the **Record** button. In a fresh release ZIP without the recorder plugin, that button is absent until you unpack `PerfCounterRecorder`.

### Try the samples

Select **Try the sample logs →** on the start screen. This loads the `sample-*` files from the `samples` folder next to the executable:

- `sample-app-universal.log` – Universal Text
- `sample-ccmexec-cmtrace.log` – CMTrace
- `sample-service-jsonlines.json` – JSON Lines
- `sample-android-logcat.log` – Android Logcat

If only `ParserUniversalText` is installed, open `samples\sample-app-universal.log` directly; the other three samples need their respective parser plugins. With all parser plugins installed, all four load and merge onto one timeline.

## 5. Verify the installation

- The status bar shows `4 sources · 74,519 entries` after loading all samples.
- **LOG SOURCES** cards show the detected parser name, for example `Universal Text`, `CMTrace`, `JSON Lines`, and `Android Logcat`.
- **Analysis** on the right lists findings; **Statistics** shows level counts.
- If the recorder plugin is installed, the **Record** button appears in the toolbar.
- **Help → About** shows the version and the project tagline.

If a plugin fails to load, the status bar shows `Plugin <Name> could not be loaded.` and the rest of the app continues to work. See [Troubleshooting](Troubleshooting).

## Update

1. Close LumeLite so the session is saved and files are released.
2. Download the new `LumeLite-<newversion>-wpf-win-x64.zip` and the matching plugin ZIPs from the releases page.
3. For a clean update, extract the new app ZIP into a fresh folder and copy your `plugins` folder from the old installation into it. Alternatively, remove the old application files in place (keep `plugins\`) and extract the new app ZIP over the folder.
4. Update individual plugins by extracting their new ZIP into the app folder with `-Force`, then restart LumeLite.

Your settings and session stay in `%APPDATA%\LumeLite\session.json` and are not touched by app or plugin updates. Plugins can be updated independently from the app.

## Uninstall

1. Close LumeLite.
2. Delete the unpacked application folder (for example `C:\Apps\LumeLite`). There is no Windows uninstall entry because the ZIP does not install anything.
3. Optional: delete `%APPDATA%\LumeLite\session.json`, or the whole `%APPDATA%\LumeLite` folder if you also used the TUI and want to remove all LumeLite settings.

```pwsh
Remove-Item -Recurse -Force C:\Apps\LumeLite
Remove-Item -Force "$env:APPDATA\LumeLite\session.json" -ErrorAction SilentlyContinue
```

## Alternative: run from a local build

If you have the .NET SDK 10 and the source repository, `dotnet build LumeLite.slnx` builds WPF together with the parser plugins and the recorder plugin, generating the sample logs if they are missing and copying everything next to the WPF executable. This is a developer workflow; see [Developer Overview](Developer-Overview) for build and test commands.
