# Metrics and Performance Data

Performance logs are numeric time series: CPU load, memory, disk activity, GPU usage, or battery readings over time. LumeLite draws them as curves over the same time axis as your log entries, so you can connect a spike in errors with what the machine was doing at that moment.

Performance logs are **separate from log sources**. They live in their own list under **PERFORMANCE LOGS** in the left panel, never appear as rows in the log list, and are not affected by the text filter, level filter, source focus, or time filter. They also work with no log file open at all: the timeline then shows only the curves and their time axis. Performance logs are not saved in your session; reopen the file or save a recording to keep it.

![Workspace with a performance log card under PERFORMANCE LOGS and the metric legend above the timeline](assets/screenshots/wpf/wpf-workspace-dark.png)

## Where performance logs come from

There are four ways performance data reaches the viewer:

1. **Android Logcat battery curves.** When you load a Logcat file, the analysis pass extracts battery readings and adds a performance log named `<log file> — Battery` with four counters: `Battery Level`, `Temperature`, `Voltage`, and `Current`. It appears under **PERFORMANCE LOGS** once analysis finishes, and it disappears when you close the matching log source. See [Analysis-and-Analyzers](Analysis-and-Analyzers).
2. **PDH-CSV files.** These are CSV files exported by Windows Performance Monitor. Open them with **Load…**, **+ Add**, drag and drop, or the file dialog filter **Performance Logs (*.csv, *.blg)**. A file is recognized by its first line starting with `(PDH-CSV` rather than by extension; any other `.csv` goes through the normal log parsers.
3. **`.blg` files.** These are PerfMon's binary logs. LumeLite converts them with Windows' built-in `relog.exe` (`C:\Windows\System32\relog.exe`) into a temporary PDH-CSV and reads that. Conversion has a five-minute timeout; the temporary file (`%TEMP%\mlv2-relog-<guid>.csv`) is deleted when you close the performance log, when you use **Load…** to replace the session, or when the app exits.
4. **A live recording.** The optional **PerfCounterRecorder** plugin adds a **● Record** button to the toolbar. It samples counters on this Windows machine once per second. See the recording section below and [Plugin-System](Plugin-System).

Opening a performance log that is already open is refused with a status message (`name is already open.`), so the same file is never listed twice. If a file is claimed as a performance log but cannot be read, the error is shown in the status bar or as an error notification and the file does not fall through to the log parsers:

| Situation | Message shown |
|---|---|
| `.blg` cannot be converted | `<name> could not be converted: <reason>` (for example when `relog.exe` is missing or reports an error) |
| CSV is not PDH format | `<name> is not a PDH performance log.` |
| No usable data rows | `<name> holds no usable row.` |
| File cannot be read | `<name> could not be read: <reason>` |

## Read a performance log card

Each performance log gets a card under **PERFORMANCE LOGS** in the left panel with the same visual style as log source cards:

- **Color dot** — the color used for the source's legend group; assigned when the source is added.
- **Display name** — the file name for CSV and BLG files, `<log file> — Battery` for Logcat battery curves, or `Live — HH:mm:ss` for a recording.
- **Summary line** — `<N> counters · <start> – <end>` in local time, or `no data` when no samples are available.
- **Red note** — shown when a recording started with missing counters, for example `2 of 8 counters unavailable`.
- **⤓ (Save)** — saves the performance log as a PDH-CSV file.
- **✕ (Close)** — removes the performance log and its curves.

There is no rename command. A performance log keeps the display name it was given; for saved recordings you choose the file name in the save dialog, and that name is shown if you open the saved file later.

## The metric overlay and legend

When at least one performance log is open, a legend row appears directly above the timeline. Chips are grouped by performance log, with the source name as the group heading.

![Metric legend with selected and unselected chips and curves drawn over the timeline bars](assets/screenshots/wpf/wpf-timeline-metrics.png)

Each chip shows a color dot, a short label, and the latest value:

- The short label combines the component and a shortened counter name, for example `CPU·%Proc`, `RAM·Commit`, `RAM·Avail`, or `HDD1·Read`. A real instance name such as a disk name is used as the component; long instance names are shown as-is. Hovering a chip shows the full counter name and source.
- The value on the right is the most recent sample formatted with its unit (%, bytes, bytes/s, ms, °C, mV, mA, or a plain count) in your Windows regional format.
- Click a chip to toggle its curve on or off. The dot keeps the curve's fixed color even when the curve is hidden; switching curves never changes colors.
- Up to **12 curves** can be drawn at once. If you select more, extra chips are marked with a gray dot and a warning at the right of the legend says how many more are selected than the 12 that can be drawn at once.
- When a performance log opens, up to **three** curves are preselected. Preference goes to counters matching `Battery Level`, `% Processor Time`, `Available MBytes`, `Committed Bytes`, `GPU Utilization`, or `% Usage`; if fewer than three match, the remaining slots are filled in the file's counter order. For the Logcat battery performance log this selects `Battery Level`, `Temperature`, and `Voltage`; `Current` starts off.

On the timeline itself (see [Timeline](Timeline)):

- Each curve is scaled to its own vertical range so percentages, bytes, and milliseconds can share one plot. Percentage curves are pinned to 0–100% unless a value exceeds 100% (summed GPU utilization can).
- The solid line shows the average per pixel column; a translucent band shows the min–max range so short spikes stay visible when zoomed out.
- Gaps in a recording break the line instead of drawing a straight segment across the gap.
- While curves are shown, the log bars behind them are drawn at reduced opacity so the curves stay readable.

![Timeline with curves over log bars](assets/screenshots/wpf/wpf-timeline.png)

## Save a performance log as PDH-CSV

Any performance log card can be saved, including a live recording before or after you stop it.

1. Click the **⤓** button on the card (tooltip: "Save this recording as a performance log").
2. In the **Save metrics** dialog choose a file name and location. The suggested name is `<display name>.csv`; the filter defaults to `Performance Log (*.csv)`.
3. LumeLite writes a PDH-CSV file (UTF-8 without BOM) containing every counter column, a UTC header, timestamps, and empty fields where a counter had no sample at a given instant. A message `Saved N counters to <file>` confirms it.
4. Reopen the saved file later through **Load…** or **+ Add** — it is recognized as a performance log — or hand it to someone who uses Windows Performance Monitor. The saved recording is the only part of a live recording that survives closing the app, because performance logs themselves are not part of the session.

## Record live counters

The recorder is a plugin: the toolbar shows a **● Record** button when `plugins\PerfCounterRecorder\PerfCounterRecorder.dll` is present next to the WPF executable. Normal WPF builds include it; release downloads may ship the plugin as a separate ZIP that must be extracted so the DLL sits in `plugins\PerfCounterRecorder\`, and a build without the plugin simply has no Record button. It is currently a WPF feature; the TUI has no recorder button. See [Install-Plugins](Install-Plugins) and [Plugin-System](Plugin-System).

![Toolbar with the plugin-contributed red Stop button](assets/screenshots/wpf/wpf-plugin-toolbar.png)

### Record step by step

1. Click **● Record** in the toolbar. The button turns into a red **Stop** button (with a focus outline) and the status bar reads `Recording performance counters.`
2. LumeLite creates a new live performance log named `Live — HH:mm:ss` with a `live://...` identity. The counter series are created on the first tick, and the legend chips appear as the first samples arrive.
3. Once per second the recorder reads the machine's counters and appends one sample to each series. The legend and timeline refresh at most four times per second; the chip values update with the newest sample.
4. Click **Stop** to freeze the recording. The button returns to **Record** and the status reads `Recording stopped`. The performance log stays open with all samples collected so far.
5. Click **⤓** on the live card to save the recording as a PDH-CSV file if you want to keep it for later. Stopping alone does not write a file.
6. Clicking **Record** again starts a second, separate live performance log.

![Live recording in progress with many metric chips grouped under the live source](assets/screenshots/wpf/wpf-recorder.png)

### What is recorded

The recorder tries to open eight Windows counter specs on every tick:

- Processor Information: `% Processor Time` (`_Total`)
- Memory: `Committed Bytes` and `Available MBytes`
- Paging File: `% Usage` (`_Total`)
- PhysicalDisk: `Avg. Disk sec/Transfer` (`_Total`, shown as ms) and `Disk Bytes/sec` (`_Total`)
- GPU Engine: `Utilization Percentage` for all engines, summed per engine type (such as 3D or Copy)
- GPU Adapter Memory: `Dedicated Usage` for all adapter instances

Counter names are looked up in the installed Windows language through the registry, so German or other localized Windows installations work. A first reading of a rate counter (disk bytes per second) has no baseline and is skipped; a counter that disappears for a tick and returns also skips its first reading after the gap.

### Permissions and unavailable counters

Reading performance counters usually requires membership in the **"Performance Log Users"** group. If none of the counters can be opened, recording does not start and the status bar explains:

> No performance counters could be opened. Add your account to the "Performance Log Users" group and sign out and back in.

A fresh group membership only takes effect after signing out and back in. If only some counters fail — for example GPU counters are missing on older Windows versions, in virtual machines, or in an RDP session — the recording still starts and the card shows a red note such as `2 of 8 counters unavailable`. That note matters because an absent curve would otherwise look like a flat one.

Each live series holds at most 28,800 samples, which is eight hours at one sample per second. After that the oldest sample is dropped so memory use stays bounded. If the counter source throws an unexpected error during a tick, the sampler stops the recording rather than crashing the app.

### Recording workflow

```mermaid
sequenceDiagram
    actor User
    participant Toolbar as Record button
    participant Recorder as PerfCounterRecorder plugin
    participant Store as Metric store
    participant Legend as Metric legend
    participant Chart as Timeline
    User->>Toolbar: Click Record
    Toolbar->>Recorder: Start recording
    Recorder->>Store: Add live performance log
    loop Every second
        Recorder->>Store: Append counter samples
        Store-->>Legend: Rebuild chips at most 4 times per second
        Store-->>Chart: Redraw curves and time axis
    end
    User->>Toolbar: Click Stop
    Toolbar->>Recorder: Stop recording
    Note over Store: Performance log stays open and readable
    User->>Store: Click Save on the card
    Store-->>User: Write PDH-CSV file
```

## Closing and session notes

- Clicking **✕** on a performance log card removes it and its curves. For `.blg` sources, the temporary CSV is deleted at the same time.
- Using **Load…** replaces the whole session: all open log sources and all performance logs are closed first (after the confirmation prompt), and `.blg` temporary files are deleted.
- Closing the Logcat source that produced `<log file> — Battery` removes that battery performance log too.
- Performance logs are not restored at the next start. To keep one, save it as a file.
- Unreadable or unavailable counters are never written as zero. PDH-CSV fields like `n/a` or empty values are skipped, and saved recordings write an empty field for a gap, so a missing sample never masquerades as a real reading of zero.

Related pages: [Timeline](Timeline), [Analysis-and-Analyzers](Analysis-and-Analyzers), [Plugin-System](Plugin-System), [Install-Plugins](Install-Plugins), [Live-Mode-and-Sessions](Live-Mode-and-Sessions).
