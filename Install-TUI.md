# Install TUI

The TUI is LumeLite's full-screen terminal interface. It shows open files on the left, the merged log in the center, statistics on the right, and the timeline along the bottom. It is a native Windows executable built on Terminal.Gui, so it runs in Windows Terminal or the classic console.

## Prerequisites

| Requirement | Details |
|---|---|
| Operating system | Windows 10 or Windows 11, x64 |
| Runtime | .NET 10 Runtime (x64). The .NET 10 Desktop Runtime also includes it. See [Download .NET 10](https://dotnet.microsoft.com/en-us/download/dotnet/10.0). |
| Terminal | **Windows Terminal is recommended** for mouse support, Unicode rendering, and crisp borders. The classic console works but is less comfortable. |
| Font | A **Nerd Font** is optional. It is only needed for the panel icons. Without it, text labels remain readable and symbol glyphs appear as replacement characters. |
| Rights | A normal user account. No elevation is required. |

## 1. Download the release

From the [LumeLite releases page](https://github.com/Skulkx/LumeLite/releases), download for version `1.0.0` (or your chosen version):

- `LumeLite-<version>-tui-win-x64.zip` – `LumeLite.TUI.exe` and the `samples` folder
- the parser plugin ZIPs you need, at least `ParserUniversalText-<version>-win-x64.zip` for the fallback
- optionally `SHA256SUMS.txt`

> **Important:** The TUI release ZIP contains **no parser plugins**. Parser plugins ship as separate ZIPs and must be unpacked into the TUI folder. The `PerfCounterRecorder` plugin is WPF-only and has no toolbar or metric store in the TUI.

## 2. Unblock and extract

If Windows marked the ZIP as downloaded from the internet, unblock it before extracting (if it is not blocked, this is harmless):

```pwsh
Unblock-File .\LumeLite-1.0.0-tui-win-x64.zip
Expand-Archive -Path .\LumeLite-1.0.0-tui-win-x64.zip -DestinationPath C:\Apps\LumeLiteTui
```

You can also use Explorer's **Extract All…**. After extraction, the folder contains:

```text
C:\Apps\LumeLiteTui\
├── LumeLite.TUI.exe
├── LumeLite.Core.dll
├── ... other application files ...
├── samples\
│   ├── sample-android-logcat.log
│   ├── sample-app-universal.log
│   ├── sample-ccmexec-cmtrace.log
│   └── sample-service-jsonlines.json
└── plugins\                        (created when you unpack plugin ZIPs)
    └── ParserUniversalText\
        └── ParserUniversalText.dll
```

The executable is `LumeLite.TUI.exe`. The plugin rule is the same as in WPF: `plugins\<Name>\<Name>.dll` next to the executable.

## 3. Install parser plugins

At least install `ParserUniversalText`. For full format coverage, install all eight parser plugin ZIPs. See [Install Plugins](Install-Plugins) for the complete family list and [Supported Formats](Supported-Formats) for what each plugin covers.

Install the minimum fallback plugin:

```pwsh
Set-Location C:\Apps\LumeLiteTui
Expand-Archive -Path C:\Downloads\ParserUniversalText-1.0.0-win-x64.zip -DestinationPath . -Force
```

Or install all parser plugins:

```pwsh
Get-ChildItem C:\Downloads\Parser*-1.0.0-win-x64.zip |
    ForEach-Object { Expand-Archive -Path $_.FullName -DestinationPath . -Force }
```

Each ZIP creates its own `plugins\<PluginName>\` subfolder. Restart the TUI after adding or updating plugins.

## 4. Launch the TUI

Open **Windows Terminal** in the installation folder and start the executable:

```pwsh
Set-Location C:\Apps\LumeLiteTui
.\LumeLite.TUI.exe
```

You can pass log files as arguments to load them immediately:

```pwsh
.\LumeLite.TUI.exe C:\Logs\app.log C:\Logs\api.log
```

Without arguments, the empty workspace appears. Its clickable empty-state lines are:

- `O  Open files` – opens the file dialog (or press `O` anywhere)
- `Load sample logs` – loads the `sample-*` logs from the `samples` folder next to the executable
- `Recently opened:` – the last five files you opened; select with the arrow keys and `Enter` or click
- `F10 opens the menu.` – opens the menu bar

The TUI's menus, status messages, and inline help are in English; the keys and layout match the descriptions in this wiki.

![LumeLite TUI workspace with four demo logs and English labels for Sources, Log, Statistics, and Timeline](assets/screenshots/tui/tui-workspace.png)

The workspace shows sources on the left, the merged log in the center, statistics on the right, and the timeline along the bottom. The status line shows loading and auto-scroll state, and the footer shows the active area's key hints.

## 5. First-time terminal setup

- **Use Windows Terminal.** It handles the mouse wheel, resizing, and Unicode box drawing much better than the legacy console host.
- **Optional Nerd Font:** install any Nerd Font (for example from nerd-fonts.com or your package manager), then set it for your Windows Terminal profile under **Settings → Profiles → Appearance → Font face**. Without a Nerd Font, source and panel icons appear as replacement boxes, but labels such as `Sources`, `Log`, `Statistics`, and `Timeline` stay readable.
- **Mouse:** clicking focuses a pane; the mouse wheel scrolls the pane under the pointer; double-clicking a log line opens the detail view. While LumeLite captures the mouse, use `Shift`+drag in Windows Terminal to select text, or press `M` to release the mouse to the terminal (press `M` again to re-enable it).
- **Help:** press `F1` or `?` for the in-app key reference.

## 6. Verify

1. The sources panel lists the sample files with their parser names (`Universal Text`, `CMTrace`, `JSON Lines`, `Android Logcat`) when all parser plugins are installed.
2. The status line reports loaded entry counts.
3. `F1` opens the help overlay.

If only `ParserUniversalText` is installed, the empty-state **Load sample logs** action will report load errors for the CMTrace, JSON Lines, and Logcat samples because their parsers are missing; the Universal Text sample loads.

## Update

1. Quit the TUI with `Ctrl+Q` so the recent-files list is saved.
2. Download the new TUI ZIP and plugin ZIPs.
3. For a clean update, extract into a fresh folder and copy your `plugins` folder across. Or keep `plugins\` and update individual parser plugins in place:

   ```pwsh
   Set-Location C:\Apps\LumeLiteTui
   Expand-Archive -Path C:\Downloads\ParserUniversalText-1.0.0-win-x64.zip -DestinationPath . -Force
   ```

4. Your recent-files list is stored in `%APPDATA%\LumeLite\tui-session.json` and survives updates.

## Uninstall

1. Quit the TUI.
2. Delete the unpacked folder (`C:\Apps\LumeLiteTui`).
3. Optional: delete `%APPDATA%\LumeLite\tui-session.json` (or `%APPDATA%\LumeLite` if you no longer use LumeLite at all).

```pwsh
Remove-Item -Recurse -Force C:\Apps\LumeLiteTui
Remove-Item -Force "$env:APPDATA\LumeLite\tui-session.json" -ErrorAction SilentlyContinue
```

For controls, filtering, search, and timeline behavior, continue with the [TUI Guide](TUI-Guide) and the [Keyboard and Mouse Reference](Reference-Keyboard-Shortcuts).
