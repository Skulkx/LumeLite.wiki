# Analysis and Analyzers

The **Analysis** tab turns loaded log entries into concrete findings: known error patterns, repeating messages, a log profile, and Android-specific checks. Each finding tells you what was detected, often proposes a next step, and can jump straight to the matching entries so you do not have to hunt for them.

Analysis complements filtering and statistics. Filters narrow what you see, statistics summarize volumes, and analysis looks for patterns you might not think to search for. The analysis runs over **all loaded log entries**, not just the rows that currently pass your filter or visible sources.

![Analysis tab with findings and suggested fixes](assets/screenshots/wpf/wpf-analysis.png)

## Run analysis step by step

1. Open one or more log files, or click **Try the sample logs →** on the start screen. See [Supported-Formats](Supported-Formats) for the formats the viewer understands.
2. In the right-hand panel, select the **🔬 Analysis** tab. It is the default tab in a fresh session. If the panel is closed, reopen it with **View > Panels > Analysis**.
3. Watch the status line above the findings. While the background pass runs, the panel shows **Analyzing N entries…**. There is no Run button; analysis starts automatically about half a second after a load finishes.
4. When the pass ends, the findings appear. With no issues you see **No issues detected in N entries.**; if the current severity filter hides everything you see **No findings match this filter.** With no log open at all, the panel offers **Open a log to run analysis.** and an **Open files…** button.
5. Analysis runs again after you load or add a file and after you close a source. It does **not** rerun on every keystroke in the filter, and live mode appends do not trigger a new pass. To refresh after live data arrives, close and reopen the file or load it again.

## Read a finding card

Findings are grouped **by source file** in alphabetical order, with the most severe findings first within a group. Sources are derived from the entries linked to a finding; the group **General** holds findings with no linked entries, and findings spanning several files appear under **Multiple sources**. There is no grouping by analyzer or category; the analyzer's identity shows up in the finding title and content.

Each card contains:

| Element | What it shows |
|---|---|
| Severity dot and title | Color-coded level (red for Critical/Error, yellow for Warning, blue for Info) and the finding title, usually with a count like `(12x)` |
| Meta line | Source file (or General), timestamp of the first linked entry as `HH:mm:ss.fff` (or `—`), and the severity name |
| Description | What was detected, often including the first occurrence, count, or worst value |
| Suggested fix | Shown in green when the analyzer has a recommendation |
| **↗ Jump to entry** | Only on findings linked to entries. Selects and scrolls to the first linked entry |
| **Copy finding** | Copies the finding as plain text |

The card's timestamp is resolved from the linked entries, so a finding without linked entries shows `General` and no time.

![Close-up of finding cards with source, severity, description, suggested fix and copy action](assets/screenshots/wpf/wpf-analysis-detail.png)

### Severity filter

The three buttons above the findings only change what the panel displays; counts inside titles stay the full count over all loaded entries.

| Button | What it shows |
|---|---|
| **All** | Every finding, including informational ones |
| **Critical** | Critical **and** Error findings (the tooltip says "Show Critical and Error findings") |
| **Warning** | Warning findings only. Errors and Critical findings are hidden, as are Info findings |

Info findings (such as the log profile, battery wear, or informational Android signals) are visible only under **All**.

### Copy finding and Jump to entry

- **Copy finding** copies a block in this shape: `[Severity] Title (SourceName, yyyy-MM-dd HH:mm:ss.fff)`, followed by the description, and, if present, a line `Suggested fix: ...`. The timestamp is omitted when the finding has none.
- **Jump to entry** exists only when the finding has linked entries. It jumps to the **first** linked entry. Each finding keeps at most 50 linked entries, while the count in its title is the full number of hits. If the target entry is hidden by your current filter, the jump does nothing; clear the filter first (see [Filter-and-Search](Filter-and-Search)). The jump selects the row in the list; it does not force the detail panel open.

> **Note:** Some analyzer titles, descriptions, and suggested fixes are still in German in the current version, even though the panel labels are English. The quotes below reproduce the text as it appears.

## What the analyzers look for

### Known Error Patterns

- **Question it answers:** Does the log contain familiar failure signatures such as out-of-memory, timeouts, refused connections, certificate errors, or crashes?
- **How it works:** Ten built-in patterns are matched case-insensitively against each entry's raw line. Each matching pattern produces one finding with the total count, the first occurrence, and up to 50 linked entries.

| Finding title | Severity | Triggers on phrases such as |
|---|---|---|
| `Out of Memory` | Critical | "out of memory", `OutOfMemoryException`, "cannot allocate memory" |
| `Disk Full` | Critical | "no space left", "disk full", `ENOSPC`, "not enough disk space" |
| `Crash / Segfault` | Critical | "segmentation fault", `SIGSEGV`, "core dumped", "fatal signal", "process crash" |
| `Connection Refused` | Error | "connection refused", `ECONNREFUSED`, "connection reset by peer" |
| `NullPointerException` | Error | `NullPointerException`, `NullReferenceException`, "null pointer", "object reference not set" |
| `SSL/TLS Error` | Error | "SSL error", "TLS handshake", "certificate verify fail", "self-signed cert", `SSL_ERROR` |
| `Database Connection` | Error | "cannot connect to database", "database connection fail", "SQL Server does not exist", "unable to open database" |
| `Permission Denied` | Error | "permission denied", "access is denied", `EPERM`, `EACCES`, "insufficient privileges" |
| `Authentication Failure` | Warning | "authentication fail", "invalid credentials", "access denied", "logon failure", "incorrect password" |
| `Timeout` | Warning | "timed out", "time out", "timeout", "operation timed out", "request timeout" |

- **How to act:** Use **↗ Jump to entry** to read the first matching line, then check the surrounding entries and the suggested fix on the card (for example, verify the service is running for a refused connection, or check heap and memory limits for out-of-memory).
- **Limits and false positives:** These are keyword and regex matches, not a diagnosis. Words such as "timeout" or "access denied" can appear in configuration dumps, tests, or harmless informational messages, and one line can match more than one pattern. Confirm the match in context before acting.

### Repeated Message Detection

- **Question it answers:** Is a warning or error message repeating in a loop or storm?
- **How it works:** Only Warning, Error, and Critical entries are considered. Messages are normalized first: GUIDs become `<GUID>`, numbers become `<N>`, Windows and Unix paths become `<PATH>`, and the text is trimmed and lowercased. A group is reported when it occurs at least 10 times **or** makes up at least 5% of all entries. The five largest groups are shown, each with a sample count and share.
- **Error burst:** If more than 20 timestamped Warning/Error/Critical entries exist, the analyzer also looks for the first 60-second window containing at least 20 such entries and reports `Error burst: N errors in 60s` as Critical. "Errors" in this finding includes warnings, errors, and critical entries.
- **How to act:** Open the linked entries and check whether the repetition is expected periodic logging or a feedback loop. The suggestion mentions finding the root cause and considering circuit-breaker logic or rate limiting for logging.
- **Limits and false positives:** Normalization deliberately merges messages that differ only by IDs, numbers, or paths (for example "batch 17" and "batch 42"), so the grouped count can be larger than any single exact message. Normal periodic messages can legitimately cross the 5% threshold. Only the top five groups are reported, so smaller repeats are omitted.

### Log-Profil

- **Question it answers:** What does the overall log look like, regardless of format: who logs most, where does the clock jump, and where is the biggest pause?
- **How it works:** Runs on every loaded log, not only Android logs.

| Finding title | Severity | Meaning |
|---|---|---|
| `Haeufigste Tags` | Info | Top five tags/categories with count and share of all entries |
| `Haeufigste PIDs` | Info | Top five source IDs (for Logcat, process IDs) with count and share |
| `Puffer-Neustarts (Nx)` | Info | Lines starting with `--------- beginning of ` (ring-buffer boundaries in Logcat dumps). Linked to the marker lines |
| `Uhr springt rueckwaerts (Nx)` | Warning | Places in file order where timestamps jump back by more than 2 seconds. The list is sorted by time, the file is not. Names the first affected line |
| `Zeitluecke im Log` | Info | Largest gap between consecutive timestamped entries when it is more than 20 times the typical (median) interval. Reports duration, start time, and typical interval |

- **How to act:** Use tag and PID rankings to see which components dominate. For buffer restarts, remember that lines from different buffers do not necessarily belong to the same event. Treat timestamps before a backwards clock jump with caution.
- **Limits:** Tag, PID, clock-jump, and gap findings have no linked entries, so they offer **Copy finding** only. The gap is measured on the merged, time-sorted timeline, so combining sources with different coverage can produce a gap that exists only in the combined view. A pause under 20 times the typical interval is not reported, and backwards jumps under 2 seconds are treated as normal interleaving.

### Android analyzer packages

The five Android packages run **only on entries parsed by the Android Logcat parser**. In mixed sessions with other formats, non-Logcat entries are ignored by these packages. All of their finding cards are written in German.

![Analysis panel scrolled down to the Android findings from the bundled Logcat sample](assets/screenshots/wpf/wpf-analysis-android.png)

#### Android Stability (`Android-Stabilitaet`)

- **Question it answers:** Did apps or system services crash, hang, or get killed?
- **Findings:** `ANR (App reagiert nicht)` (Critical, needs the `ActivityManager` tag and "ANR in "), `Java-Absturz` (Critical, "FATAL EXCEPTION"), `Nativer Absturz` (Critical, `DEBUG` tag with a signal such as `SIGSEGV`, `SIGABRT`, or `SIGBUS`), `Tombstone geschrieben` (Critical, `tombstoned` tag), `Watchdog schlaegt zu` (Critical, "WATCHDOG KILLING" or "Blocked in handler on"), `Speicherkiller aktiv` (Warning, `lmkd` tag with "Killing '"), and `Prozesse beendet` (Info, "has died" with "(pid ").
- **How to act:** Start from **↗ Jump to entry** and read the stack trace or following lines. The suggested fixes point to the stack trace, `/data/tombstones`, handler names for watchdog blocks, and memory pressure for the low-memory killer.
- **Limits:** `Prozesse beendet` is normal Android behavior and only worth following up for foreground apps. The analyzers match message forms and exact tags to avoid false hits from service names containing words like "Watchdog", but a matched line is still a pointer to inspect, not a proven root cause.

#### Android Performance (`Android-Performance`)

- **Question it answers:** Where does the device stutter, block, start slowly, or churn memory?
- **Findings:** `Ruckler beim Zeichnen` (Warning, "Skipped N frames"; the description gives the worst frame drop and an approximate duration at an assumed 60 fps), `Blockierende Aufrufe` (Warning, "Slow operation", "Slow dispatch", or "Slow delivery"), `StrictMode-Verstoesse` (Info), `GC-Druck` (Info, "GC freed"), `Speicherwarnungen` (Info, "onTrimMemory"), and `Kaltstarts` (Info, "Displayed " with a `: +` timing such as `+237ms`).
- **How to act:** Use the linked rows for the actual operation names and start times. The suggestions focus on moving work off the main thread and reducing allocations while drawing.
- **Limits:** The frame-to-milliseconds estimate assumes 60 fps. StrictMode violations, GC messages, memory warnings, and cold starts are informational; they appear whenever present, not only when a threshold is crossed.

#### Android Security and Radio (`Android-Security und Funk`)

- **Question it answers:** Were permissions denied, did security checks fail, and what did Bluetooth and Wi-Fi do?
- **Findings:** `Verweigerte Berechtigung` (Warning, "Permission Denial"), `SecurityException` (Warning), `Bluetooth-Aktivitaet` (Info, tags starting with `bt_` or the `BtGatt` and `BluetoothAdapter` tags), and `WLAN-Aktivitaet` (Info, `WifiService`, `wpa_supplicant`, and tags starting with `SemWifi`).
- **How to act:** For permission and security findings, check caller, target, and the stack trace in following lines, then verify the app's manifest. Bluetooth and WLAN activity findings are explicitly "not a fault"; they are an entry point for investigating connection state changes and disconnects.
- **Limits:** Presence of Bluetooth or Wi-Fi lines depends on what the device logged. Absence of a finding only means no matching line existed in the loaded logcat source.

#### Android Resource Health (`Android-Ressourcen`)

- **Question it answers:** Did the device run out of memory, hit storage errors, or lose the graphics driver?
- **Findings:** `Arbeitsspeicher knapp` (Warning, `OutOfMemoryError`, `onLowMemory`, or the `kswapd` tag), `Speichermedium auffaellig` (Critical, kernel storage errors such as `EXT4-fs error`, `F2FS-fs error`, `I/O error`, `ENOSPC`, `SQLITE_CORRUPT`, `remount-ro`), and `Grafik gestoert` (Warning, `GPU HANG`, `gpu fault`, `EGL_BAD`).
- **How to act:** The suggestions point to memory consumers, checking the storage device and free space, and checking graphics driver and app. Findings are phrased as indicators, not diagnoses ("check the storage device", not "the disk is broken").
- **Limits:** Silent means no matching pattern, not proof of health. The storage patterns are narrow indicators, and the code's own notes say that the storage/ROM branch is exercised only by synthetic test data, so treat those findings as a reason to verify.

#### Android Battery (`Android-Akku`)

- **Question it answers:** How did the battery age, heat up, and report its health during the recording?
- **Data source:** Structured `BatteryService` lines (`ACTION_BATTERY_CHANGED` with `level`, `temperature` in tenths of a degree, `voltage`, `current_now` or `current_avg`, `status`, `health`) and Samsung `asoc` lines for absolute state of charge.
- **Findings:**
  - `Akkuverschleiss` reports the lowest remaining capacity from `asoc`. Below 80% it becomes Warning and suggests that a noticeably shorter runtime is normal and a replacement is worth considering; at 80% or above it is Info.
  - `Akkuzustand gemeldet` reports each non-GOOD health state (for example `OVERHEAT`, `DEAD`, `COLD`, `OVER_VOLTAGE`) with its count. `DEAD` is Critical; other states are Warning.
  - `Akku wird heiss` is Warning when the peak temperature reaches 45 °C or more and names the peak value.
- **Curves:** In the same run, the battery analyzer builds four curves — `Akkustand`, `Temperatur`, `Spannung`, and `Strom` — and publishes them as a performance log named `<log file> — Akku`. See [Metrics-and-Performance-Data](Metrics-and-Performance-Data).
- **How to act:** Use the curves on the timeline to correlate temperature and current with events. For health findings outside GOOD, check temperature, charger, and cable.
- **Limits:** Battery findings have no linked entries, so they offer **Copy finding** only. They depend on the device logging battery broadcasts and the vendor's `asoc` value; absence of those lines means no battery findings and no battery curves.

## About the bundled samples

The sample logs that **Try the sample logs →** opens are generated, synthetic demonstration data. Three desktop formats cover a shared 90-minute incident with deliberately repeated errors ("connection refused", "timeout"), and the Android Logcat sample spans four hours with 480 battery readings, a deliberate clock jump and buffer restart, a heat spike, an overheat health state, and one trigger for each Android analysis package. The curves and findings are meant to exercise the UI; they are not evidence about a real device.

## Which tool when?

| Tool | Best for | Scope |
|---|---|---|
| **Statistics** | Overall counts, error rates, busiest periods, per-source and top-category/top-error summaries | All loaded entries, updated with each analysis pass (see [Statistics](Statistics)) |
| **Analysis** | Finding known problems, repeated messages, structural oddities, and Android-specific patterns with suggested fixes and linked entries | All loaded entries, across hidden sources and filters |
| **Filter and Search** | Narrowing the list and finding exact text or a regex in the currently filtered rows | The visible rows, see [Filter-and-Search](Filter-and-Search) |

## From finding to investigation

```mermaid
flowchart TD
    A["Read a finding card in Analysis"] --> B{"Has linked entries?"}
    B -->|Yes| C["Click Jump to entry"]
    B -->|No| D["Click Copy finding"]
    C --> E["Inspect Parsed Fields and Raw Line"]
    E --> F["Open Neighbors ±30 s"]
    F --> G["Filter by category or Focus ±30 s"]
    G --> H["Copy or export the evidence"]
    D --> H
    H --> I["Check Statistics for overall scope"]
```

The linked entry is only the first of up to 50 linked rows, so use the neighbors and filters to see what happened just before and after it. For the panel controls themselves, see [Details-and-Neighbors](Details-and-Neighbors) and [Export](Export).
