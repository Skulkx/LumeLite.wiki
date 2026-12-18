# Statistics

Before you start filtering rows one by one, it helps to see the shape of a session as a whole: how many errors there are, how busy each hour was, which source produces the most noise, and which error message keeps repeating. The **Statistics** tab in the WPF workspace gives you that overview.

![Statistics tab in the right panel](assets/screenshots/wpf/wpf-statistics.png)

## Open the Statistics tab

1. Look at the tabs at the top of the right panel: **📊 Statistics**, **🎨 Rules**, and **🔬 Analysis**.
2. Click **📊 Statistics** and scroll down to see every section.
3. If the right panel is not visible:
   - When auto-hidden, it appears as a vertical edge tab labeled **Analysis** on the right edge. Click it to fly the panel out; click outside it or press **Esc** to close it again.
   - When closed with its **✕** button, open **View → Panels → Analysis**. That menu entry and the edge tab use the panel's overall title **Analysis**, even though the panel contains all three tabs.
4. Click the pin button to dock the panel, or drag the splitter on its left to make it wider.

The active tab is remembered with your session. If no log file is open, the tab shows **Open log files to see statistics.** A session with only performance logs shows the same message, because these statistics describe log entries.

![Level breakdown, overview, and time span](assets/screenshots/wpf/wpf-statistics-detail.png)

## What the numbers cover

Before reading any value, it is important to know the scope:

- Statistics cover **all open log sources and every entry in them**. They do not change when you type a text filter, pick a severity preset, select a time range on the timeline, focus a source, hide a source with its dot, or run a search. Hidden sources are included.
- The numbers are refreshed by the analysis pass that runs after files finish loading and after a source is closed (it is debounced briefly, so it may lag a moment behind the load). Changing a filter does not recompute them.
- The status bar's **shown** count and the Statistics **Total log lines** value can therefore differ; for example, 501 shown versus 74,519 total log lines means a filter is active, not that statistics are broken.

The demo session used for the screenshots has four sources and 74,519 entries. Its values are used below as examples.

## LOG LEVEL BREAKDOWN

This section shows how many entries carry each severity, with a colored bar and a count:

| Row | Color | Right-hand value | Meaning |
|-----|-------|------------------|---------|
| **Critical** | Red | Percentage | Count of Critical entries. The bar and percentage show the combined error share, (Critical + Error) ÷ total entries |
| **Error** | Red | Errors per hour | Count of Error entries. The rate is (Critical + Error) ÷ total duration in hours |
| **Warning** | Amber | Percentage | Count of Warning entries and their share of all entries |
| **Info** | Blue | (none) | Count of Info entries, with a bar and count |
| **Debug** | Green | (none) | Count of Debug entries, with a bar and count |

The level names match the log list. In the severity menu, Trace is called **Verbose** and Unknown is called **Unparsed**; those two levels are **not listed as their own rows** in the breakdown. They still count toward **Total log lines** in the Overview section.

In the demo, the breakdown reads: Critical 1, Error 2,121, Warning 4,820, Info 49,328, Debug 15,208. The Critical row shows **2.8 %** because (1 + 2,121) ÷ 74,519 ≈ 2.85%, and the Error row shows **371.0/h**. The five listed rows add up to 74,478; the remaining 41 entries are Trace and Unknown entries that only appear in the total.

Decimals and thousands separators follow your Windows regional format. The demo screenshots were captured on a German-locale system, so they display **2,8 %** and **371,0/h**. Notes on the two ratio bars: the Critical and Error rows share the same combined error share, and the Info and Debug rows show only a short bar and their count, without a printed percentage.

## OVERVIEW

The overview summarizes volume and rates for the whole session:

| Row | Demo value | Meaning |
|-----|------------|---------|
| **Total log lines** | 74519 | Every entry in all open log sources |
| **With timestamp** | 74517 | Entries whose format provided a timestamp. The difference (2 in the demo) are untimestamped entries, which sort to the top of the log list and are never hidden by a time range |
| **Entries / hour** | 13028.2 | Total entries divided by the duration from first to last timestamp |
| **Entries / minute** | 217.14 | The same volume expressed per minute |
| **Errors / hour** | 371.0 | Critical plus Error entries divided by the same duration |
| **Log sources** | 4 | Number of open log files, including hidden ones |

Rates need at least two timestamped entries and a non-zero time span; if they cannot be computed, the row shows **—** instead of a number.

## TIME SPAN

This section tells you when the session starts and ends and where the activity peaks:

| Row | Demo value | Meaning |
|-----|------------|---------|
| **First entry** | 2026-08-03 08:00:00 | Local timestamp of the earliest entry with a timestamp |
| **Last entry** | 2026-08-03 13:43:11 | Local timestamp of the latest entry with a timestamp |
| **Total duration** | 5h 43m | Time from first to last timestamp, formatted as days/hours/minutes/seconds depending on length |
| **Busiest minute** | 10:09 · 315 entries | The minute with the most entries, with its count |
| **Busiest hour** | 10:00 · 17426 entries | The hour with the most entries, with its count |
| **Longest silence** | 1.2s | The largest gap between two consecutive timestamped entries; shows **—** when every gap is under one second |

Things to keep in mind:

- Times are local wall-clock time, matching the timeline axis.
- **Busiest minute** and **Busiest hour** show only the time of day (`HH:mm` and `HH:00`), not the date. In a log that spans several days, compare the value with the timeline to see which day it belongs to.
- If several minutes or hours tie for the highest count, the earliest one is reported.
- **Longest silence** is computed from entries that carry a timestamp. A long silence can mean nothing happened, or it can mean logging stopped or a service restarted.

![Per source, top components, and top recurring errors](assets/screenshots/wpf/wpf-statistics-sources.png)

## PER SOURCE

This section appears only when more than one log source is open (it is hidden for a single source). Each card shows:

- The source's colored dot, matching the card in **LOG SOURCES** and the row strips in the log list.
- The file name and its line count.
- A thin red bar whose length is the share of that source's entries that are errors (Error plus Critical).

In the demo the four cards show the same totals as the sidebar cards: `sample-ccmexec-cmtrace.log` 9848 lines, `sample-app-universal.log` 30480 lines, `sample-android-logcat.log` 19963 lines, and `sample-service-jsonlines.json` 14228 lines. Use this section to spot an outlier source quickly: one file with a noticeably longer red bar is usually the first place to look.

## TOP COMPONENTS

This section lists up to eight categories or components with the most entries, each with a blue share bar and its count. A "component" is whatever the parser fills into the Category field: for CMTrace and universal logs that is often a component or module name, while Android logs use tags. Entries without a category are skipped. The section is hidden if no entry has a category.

The demo shows **PolicyAgent** (2484), **CcmExec** (2473), **UpdatesDeploymentAgent** (2460), **ContentTransferManager** (2431), **ActivityManager** (1681), **PowerManagerService** (1673), **NetworkScheduler.Stats** (1653), and **SensorService** (1644). A dominant component tells you where the log volume comes from; combined with the other sections, it helps you decide which keyword to filter for.

## TOP RECURRING ERRORS

This section collects Error and Critical messages, groups identical-looking ones, and shows up to five groups as cards with a count badge. Messages are normalized for grouping: numbers, GUIDs, Windows paths, and Unix-style paths are replaced with `<N>`, and case and surrounding whitespace are ignored. That is why messages such as "Scheduled job failed: timeout after 74s" and "... after 111s" land in the same group instead of appearing as separate one-off errors.

Each card shows a sample of the first matching message, shortened to 90 characters with an ellipsis if needed, and the number of entries in the group. The section is hidden when there are no errors. A high count here points to a systematic problem rather than a one-time glitch; copy the message wording into the filter box to see every occurrence in context.

## What to look for

| Signal | Where to see it | What it can mean | Suggested next step |
|--------|-----------------|------------------|---------------------|
| High error share or high errors per hour | LOG LEVEL BREAKDOWN, OVERVIEW | The session is error-heavy overall | Switch severity to **Errors & Critical** and find the peak on the timeline |
| Errors concentrated in a short window | Busiest minute / hour, then Timeline | An incident or restart happened then | Zoom the timeline around the peak and drag a time range |
| Longest silence much larger than normal gaps | TIME SPAN | Logging paused, a service was down, or the log rolled over | Look at rows just before and after the gap |
| One source has a far longer red bar | PER SOURCE | The problem is specific to one file | Focus or hide that source and apply **Errors & Critical** |
| One error repeats hundreds of times | TOP RECURRING ERRORS | A systematic failure rather than isolated events | Filter by part of the message and inspect one occurrence in Detail |
| One component dominates | TOP COMPONENTS | A chatty module or job creates most of the noise | Filter by that term or exclude it |
| "With timestamp" below "Total log lines" | OVERVIEW | Some entries have no timestamp (headers, continuation lines) | Those rows sit at the top of the list and pass time filters |

## Limitations and related pages

- Statistics are whole-session numbers. For filtered counts, read the status bar's **shown** count or the Find bar counter.
- Trace (Verbose) and Unknown (Unparsed) entries are counted in totals but have no individual rows in the level breakdown.
- Busiest minute and hour show the time of day only, not the date.
- The Statistics panel is a WPF feature. For the terminal interface and PowerShell, including statistics cmdlets, see [TUI Guide](TUI-Guide), [PowerShell Guide](PowerShell-Guide), and [PowerShell Cmdlet Reference](PowerShell-Cmdlet-Reference).
- For finding interpretation and the findings shown on the **🔬 Analysis** tab, continue with [Analysis and Analyzers](Analysis-and-Analyzers). For narrowing the list to the values you found here, see [Filter and Search](Filter-and-Search) and [Timeline](Timeline).
