# LumeLite

**LumeLite – Your spotlight on errors.**

LumeLite is a fast Windows log viewer for large files and many sources at once. It merges multiple log files onto one shared, chronologically sorted timeline, then helps you filter, search, and analyze them without losing sight of where each line came from.

![LumeLite workspace with sample logs in the dark theme](assets/screenshots/wpf/wpf-workspace-dark.png)

## What it does

- **Multiple logs, one timeline.** Open CMTrace, Android Logcat, JSON Lines, Windows event logs, CSV, and other formats together. Every row carries a color marker for its source, and the timeline shows the whole incident at a glance.
- **Built for huge files.** Files are memory-mapped and indexed in parallel using compact 40-byte records, so roughly 30 million entries need about 1.2 GB of memory. Text files are supported up to 32 GB per individual file.
- **Three interfaces, one core.** Use the desktop app on Windows, the interactive terminal UI in Windows Terminal, or the PowerShell module for scripts and automation. All three share the same parser plugins and log engine; WPF and PowerShell also run the analyzer packages.
- **From raw lines to answers.** Filter by text and severity, search with regular expressions, inspect parsed fields and neighboring lines, bookmark interesting entries, highlight patterns, read statistics, and run built-in analysis packages.
- **Performance data on the same axis.** Open PerfMon PDH-CSV or `.blg` files and overlay metric curves on the log timeline. The optional recorder plugin captures live CPU, memory, disk, and GPU counters.
- **Local and private.** No telemetry, no cloud, no network connections. LumeLite runs with normal user rights and treats log files, session files, and patterns as untrusted input.

## Who is this wiki for?

This wiki is written mainly for **Windows administrators, support engineers, and developers who read logs**. The installation and feature pages assume no programming knowledge. Technical detail appears where setup or plugins require it, and the developer quickstarts are clearly separated at the end of the navigation.

## Choose your interface

```mermaid
flowchart TD
    Start["How do you want to work?"] --> Desktop["Desktop with mouse and panels"]
    Start --> Terminal["Keyboard in a terminal"]
    Start --> Scripts["Scripts and automation"]
    Start --> Extend["Custom format or recorder"]
    Desktop --> WPF["WPF app - primary interface"]
    Terminal --> TUI["TUI in Windows Terminal"]
    Scripts --> PS["PowerShell 7.6 module"]
    Extend --> Dev["Plugin developer quickstarts"]
```

| If you want to... | Start with |
|---|---|
| Try LumeLite in five minutes | [Introduction and Quick Start](Introduction-and-Quick-Start) |
| Install the desktop app | [Install WPF](Install-WPF) |
| Work in a terminal | [Install TUI](Install-TUI) |
| Automate log queries | [Install PowerShell](Install-PowerShell) |
| Add formats or the recorder | [Install Plugins](Install-Plugins) |

## Start here

### First steps

- [Introduction and Quick Start](Introduction-and-Quick-Start) – what LumeLite solves and a five-minute tour with the included sample logs
- [Install WPF](Install-WPF) – the desktop application
- [Install TUI](Install-TUI) – the interactive terminal interface
- [Install PowerShell](Install-PowerShell) – the PowerShell module
- [Install Plugins](Install-Plugins) – parser plugins and the performance counter recorder

### WPF feature guides

- [Workspace Tour](Workspace-Tour) – the start screen, panels, and status bar
- [Open and Manage Logs](Open-and-Manage-Logs) – opening files, sources, visibility, and source focus
- [Filter and Search](Filter-and-Search) – text filter, severity, find bar, and filter chips
- [Timeline](Timeline) – zoom, pan, time ranges, and the overview strip
- [Scrollbar and Indicators](Scrollbar-and-Indicators) – the density map beside the scrollbar
- [Statistics](Statistics) – level breakdown, time span, and per-source numbers
- [Analysis and Analyzers](Analysis-and-Analyzers) – built-in findings and Android packages
- [Details and Neighbors](Details-and-Neighbors) – parsed fields, raw line, and ±30 s context
- [Bookmarks and Highlights](Bookmarks-and-Highlights) – marking entries and coloring patterns
- [Metrics and Performance Data](Metrics-and-Performance-Data) – PDH-CSV, `.blg`, overlays, and recording
- [Live Mode and Sessions](Live-Mode-and-Sessions) – tailing files and what is restored on startup
- [Export](Export) – CSV, TXT, and HTML output
- [Appearance and Layout](Appearance-and-Layout) – themes, panels, docking, and persistence

### TUI, PowerShell, and reference

- [TUI Guide](TUI-Guide) – the terminal workspace, keys, and mouse
- [PowerShell Guide](PowerShell-Guide) – loading, querying, analyzing, and exporting from `pwsh`
- [PowerShell Cmdlet Reference](PowerShell-Cmdlet-Reference) – every cmdlet and parameter
- [Plugin System](Plugin-System) – how plugins fit into each interface
- [Supported Formats](Supported-Formats) – format overview, detection, and limits
- [Keyboard and Mouse Reference](Reference-Keyboard-Shortcuts) – every shortcut for WPF and TUI
- [Troubleshooting](Troubleshooting) – common symptoms and fixes
- [Security and Privacy](Security-and-Privacy) – local processing, trust boundaries, and reporting
- [Glossary](Glossary) – terms used across the wiki

### Developer quickstarts

- [Developer Overview](Developer-Overview) – build, test, and project layout
- [Build a Parser Plugin](Build-a-Parser-Plugin) – add a log format
- [Build a Recording Plugin](Build-a-Recording-Plugin) – contribute a toolbar/metric feature

## Documentation version

This wiki describes **LumeLite v1.0.0** and the current `main` branch. Download release packages and checksums from the [LumeLite releases page](https://github.com/Skulkx/LumeLite/releases).
