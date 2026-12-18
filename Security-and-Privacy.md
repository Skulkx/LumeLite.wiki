# Security and Privacy

LumeLite is a local Windows log viewer. It processes logs on your machine, runs with the rights of the signed-in user, requires no elevation, makes no network connections, and sends no telemetry. This page summarizes the security posture and privacy-relevant behavior from the repository's [`SECURITY.md`](https://github.com/Skulkx/LumeLite/blob/main/SECURITY.md) for users and administrators.

## Local by design

- **No network access at runtime.** LumeLite does not call home, check for updates, or upload data. Downloading releases from GitHub is the only network step, and you do that with your browser.
- **No telemetry or cloud service.** Nothing about your files, searches, or usage is sent anywhere.
- **Normal user rights.** The app does not request administrator elevation. It only reads the log files you open (plus files needed for conversion or transcoding) and writes session files, exports, and temporary files where described below.
- **Your log files stay untouched.** Logs are opened read-only. LumeLite never edits or deletes your source logs.

## Trust boundaries

LumeLite distinguishes between untrusted input and trusted executable code:

```mermaid
flowchart LR
    subgraph Trusted["Trusted zone: your user context"]
        Host["LumeLite host"]
        Plugins["Plugins under plugins/ (unsandboxed code)"]
    end
    subgraph Untrusted["Untrusted input"]
        Logs["Log files, EVTX, PDH-CSV, BLG"]
        Patterns["Search, filter, highlight patterns"]
        Sessions["Session files"]
    end
    subgraph Local["Stays on this PC"]
        Store["In-memory store and temp files"]
        Exports["CSV, TXT, HTML exports"]
    end
    Logs --> Host
    Patterns --> Host
    Sessions --> Host
    Plugins --> Host
    Host --> Store
    Host --> Exports
```

| Input or role | Trust level | What LumeLite does |
|---|---|---|
| Log files (text, JSON, CSV, EVTX, CMTrace, Logcat, and others) | Untrusted | Parsers handle corrupt, binary, oversized, or mutated input without crashing. Malformed lines are kept as raw text/`Unknown` or skipped. |
| PerfMon PDH-CSV and `.blg` files | Untrusted | Format and size checks; `.blg` is converted only through the system `relog.exe` with an argument list and a timeout; temporary files are cleaned up. |
| Search, filter, and highlight patterns | Untrusted | Regular expressions run with a finite **250 ms** timeout so catastrophic backtracking cannot freeze the app. Invalid patterns or timeouts are reported or skipped for the run. |
| Session files (`session.json`, `tui-session.json`) | Local, error-prone configuration | Size limit **4 MiB**, JSON depth limit **64**. Corrupt, oversized, or deeply nested files are treated as an empty session. |
| Plugins under `plugins\<Name>\<Name>.dll` | **Your executable code** | Deliberately loaded without signature verification or sandbox. Only unpack plugins from a trusted source into the program folder. |
| Exported files (CSV, TXT, HTML) | Leave the application | HTML is fully encoded; CSV formula-leading cells are neutralized; TXT is raw plain text. |

Not part of the threat model: an attacker who already has write permissions to the program folder, your user profile, or temp directories. Such an attacker could directly replace the application, plugins, or configuration.

## Plugins are executable code

Plugins are the most important trust decision you make with LumeLite:

- A plugin DLL runs in the LumeLite process with **your full user rights**. It can read and write anything you can, start processes, and access the network if it chooses.
- LumeLite does **not** verify publisher signatures, does **not** sandbox plugins, and has **no** permission prompt. Each plugin gets its own isolated assembly load context, which prevents dependency collisions but is not a security boundary.
- Load **only** plugin ZIPs from a source you trust. Treat plugin updates the same as installing new software.
- A broken plugin does not block startup, but a malicious one is not stopped by LumeLite. See the [Plugin System](Plugin-System) and [Install Plugins](Install-Plugins) pages for folder rules and diagnostics.

## What LumeLite stores on your PC

| Location | Written by | Contents and notes |
|---|---|---|
| `%APPDATA%\LumeLite\session.json` | WPF | Open source paths and live flags, bookmarks (including source file, entry timestamp, and a short message excerpt), highlight rules, recent files (up to 5), auto-scroll, theme, filter text, severity mask, active right panel, and panel layout/sizes. Written when the window closes. |
| `%APPDATA%\LumeLite\tui-session.json` | TUI | Recent-files list (up to 5 existing paths). Written on exit. Separate from the WPF session. |
| `%TEMP%\mlv2-*.u8` | Core / WPF / TUI / PowerShell | UTF-16 or non-UTF-8 text transcoded to UTF-8 for memory mapping. Removed when the source closes or normally on exit. |
| `%TEMP%\mlv2-relog-*.csv` | WPF `.blg` reader | Temporary CSV produced by `relog.exe`. Removed when the performance log closes or on normal app exit. |
| Export files you choose | WPF / PowerShell | CSV, TXT, or HTML containing the exported log rows and metadata header. Existing target files are overwritten. |
| Clipboard | WPF | Copied messages, raw lines, or JSON leave the app into the local user clipboard when you copy. |

Notes:

- Session files are **local configuration, not log archives**, but bookmarks can contain short excerpts of log messages. Treat them as potentially sensitive.
- PowerShell does not write a session file; loaded sources live only in the memory of the current `pwsh` process.
- After a **hard crash** (power loss, forced termination), temporary `mlv2-*` files can remain in `%TEMP%`. They are safe to delete once no LumeLite process is running.
- Logs often contain personal or third-party data. LumeLite displays and exports log content by design; protecting, sharing, and retaining exported files and session data is your responsibility.

## Exports and untrusted content

Log content can contain HTML, scripts, spreadsheet formulas, and control characters. LumeLite treats exported files as leaving the application into other programs:

- **HTML exports** encode metadata and every cell value with HTML encoding, so markup in a log line is displayed as text and not interpreted by the browser.
- **CSV exports** neutralize cells that begin with `=`, `+`, `-`, `@`, a tab, a carriage return, or a line feed, even after leading whitespace, by prefixing an apostrophe. Commas, quotes, and line breaks are quoted correctly. This prevents spreadsheet formula/DDE injection when the CSV is opened in Excel or similar tools.
- **TXT exports** are raw plain text and are not intended for execution or rendering by third-party programs.
- **Export scope:** WPF exports the selected rows if you have a row selection, otherwise all filtered rows. PowerShell `Export-Log` streams matching entries. Files are overwritten without a backup. See [Export](Export).

## Built-in safeguards

- **Memory and input limits:** text files are memory-mapped read-only; individual files over **32 GB** are rejected. Every offset and length is bounds-checked before access (including on live remapping), block lengths are capped, and `GetSpan`/`GetString` validate offsets and mapping state.
- **Parser and analyzer robustness:** deterministic xUnit fuzz tests run all parsers and analyzers against empty, truncated, binary, deeply nested, and randomly mutated input, guarding against crashes on malicious log content.
- **Regex safety:** user regexes in WPF search, highlight rules, and PowerShell use the shared 250 ms match timeout. On timeout, search yields no matches with a message; highlight rules are skipped for the rest of the run while other rules continue.
- **Safe `.blg` conversion:** LumeLite invokes `relog.exe` only through the absolute system path `%SystemRoot%\System32\relog.exe`, passes arguments via `ProcessStartInfo.ArgumentList` (never a concatenated command string), enforces a five-minute timeout, and kills the process tree on overrun.
- **Session hardening:** oversized, extremely nested, or syntactically corrupt session files are discarded instead of exhausting memory or crashing startup.
- **Supply chain and release integrity:** NuGet packages are pinned with lock files, NuGet audit is enabled, Dependabot monitors NuGet and GitHub Actions, and workflow actions are pinned to commit SHAs. Release builds run with warnings as errors, attest build provenance for release artifacts, and publish `SHA256SUMS.txt`.

Verify a downloaded release ZIP against the published checksum:

```pwsh
(Get-FileHash .\LumeLite-1.0.0-wpf-win-x64.zip -Algorithm SHA256).Hash
Get-Content .\SHA256SUMS.txt
```

## Deliberate residual risks

| Residual risk | What it means for you |
|---|---|
| Plugins execute arbitrary code | Design decision: no signature check or sandbox. Only use trusted plugins. |
| Temp files after a hard crash | `mlv2-*` files can remain in `%TEMP%`; they are only removed on normal close/exit. Delete them manually if needed. |
| EVTX via Windows `EventLogReader` | Permissions and error behavior depend on the Windows event log system; corrupt files are reported as load errors. |
| Logs contain personal or third-party data | The viewer displays and exports log contents (with HTML encoding/CSV formula protection). Sharing and retention are your responsibility. |
| Clipboard copies | Copied content leaves the app into the local user's clipboard. |
| Local attacker with write access | Someone who can write to the program, temp, or AppData directories can control the app and plugins; this is outside the threat model. |

## Reporting a security vulnerability

Please do **not** open a public issue for security problems. Use **Private Vulnerability Reporting** on GitHub:

1. Open the repository's **Security** tab: <https://github.com/Skulkx/LumeLite/security>
2. Select **Report a vulnerability**.
3. Include the LumeLite version, your operating system, reproduction steps, and the affected file or format.

The full policy and verification notes are in [`SECURITY.md`](https://github.com/Skulkx/LumeLite/blob/main/SECURITY.md).

## Related pages

- [Install Plugins](Install-Plugins) – plugin folder rules and trust warning
- [Plugin System](Plugin-System) – how plugins are loaded and why there is no sandbox
- [Troubleshooting](Troubleshooting) – session guards, CSV neutralization, and regex timeouts in practice
- [Live Mode and Sessions](Live-Mode-and-Sessions) – what is restored and where it lives
