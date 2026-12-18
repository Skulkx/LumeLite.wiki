# Scrollbar and Indicators

LumeLite's log list can hold tens of thousands of rows, most of which are unremarkable. The slim column at the right edge of the list solves two problems at once: the scrollbar tells you where you are and how much there is, and a narrow density strip beside it shows where warnings and errors sit across the whole log, long before you scroll there.

![Annotated scrollbar density strip](assets/screenshots/wpf/wpf-scrollbar-annotated.png)

![Close-up of the list edge and density strip](assets/screenshots/wpf/wpf-scrollbar-detail.png)

## The scrollbar column

The right edge of the log list is a 20-pixel-wide column divided into two parts:

- A **6-pixel density strip** on the left, immediately beside the rows.
- A **14-pixel scrollbar** on the right, with a small arrow at the top and bottom, a faint track, and a draggable thumb.

The list's built-in vertical scrollbar is hidden so the custom scrollbar and density strip can sit side by side. The two are kept in sync: dragging the thumb or using the arrow buttons scrolls the rows, and scrolling the list with the mouse wheel moves the thumb.

| Part | How to use it |
|------|---------------|
| Top and bottom arrows | Scroll one line up or down per click |
| Faint track | Click above or below the thumb to page up or down |
| Thumb | Drag it to scroll; its position shows where you are and its length shows how much of the list fits on screen |
| Mouse wheel over the list | Scrolls the rows as usual |
| Density strip | Read-only map; clicking it does not jump. Use the thumb, the wheel, or the timeline to navigate |

The thumb has a minimum height of 28 pixels. On very large logs the proportional thumb would shrink below a usable size, so the minimum keeps it grabbable; the position along the track still tells you where you are.

## The density map

The strip beside the scrollbar answers a different question than the thumb: not "where am I?" but "where are the problems?".

Its rules are simple:

- **Two lanes.** The left lane shows **warnings** in amber. The right lane shows **errors** in red, where errors include Error and Critical entries. The lanes are separate so a noisy stream of warnings can never hide the errors.
- **Brightness means density.** A faint tick means one or very few matching entries at that position; a bright tick means a cluster. The faintest a non-empty row can be is 15% opacity, so even a lone error remains findable, while a burst becomes solid color.
- **Each lane is scaled to its own busiest row.** The brightest red row is the row with the most errors in the current view; the brightest amber row is the row with the most warnings. Brightness therefore compares positions within the same lane, not error volume against warning volume.
- **It covers the whole filtered log, top to bottom.** The strip uses the full height of the list area, not just the rows currently on screen. The top of the strip is the start of the list and the bottom is the end.
- **Ticks line up with the thumb.** The drawable height is inset by half a thumb at each end, matching the distance the thumb's center can travel, so a tick near the top or bottom still points at the right place.
- **It sits beside the scrollbar, not over it.** The thumb and track stay fully visible, so the strip reads as a map and never as an alarm covering the scrollbar.

### Filtered vs. unfiltered

The density map is recomputed on every filter pass and counts only rows in the current filtered result:

- With no filters, it maps warnings and errors across the whole session. In the demo that is all 74,519 entries across four sources.
- Hide a source with its dot, pick a severity preset, type a text filter, or select a time range, and ticks from rows that no longer pass disappear. Filter the demo for `timeout` and the map paints only the warnings and errors among those 501 rows.
- Focusing a source does not change the map, because focus dims rows but removes none. Zooming the timeline does not change it either, because zoom changes only the chart's view window. Selecting a time range does change it, because a time range filters rows.
- If the filtered rows contain no warnings (or no errors), that lane simply stays empty.

## How to read a bright red tick

Imagine you filtered the demo logs to `timeout`, so the status bar shows 501 of 74,519 entries shown. The scrollbar thumb is now small but larger than before, sitting near the top of the track.

1. You notice one bright red tick in the right lane about one third of the way down the strip, with almost no amber beside it.
2. Because the strip spans the whole filtered log, you know that a dense cluster of errors sits about one third of the way into the filtered rows, not just wherever the screen happens to be.
3. Drag the scrollbar thumb down to that height, or look at the timeline: the red bars and the overview strip show the same cluster in time, around the 09:03–09:42 peak in the demo.
4. Drag a time range around that peak on the timeline to narrow the list to the spike, or click a row near the thumb and inspect it in the Detail area.
5. Press **Clear** in the timeline header or click **Clear all** to remove the filter. The density map immediately redraws for all rows again.

## Other indicators in the workspace

Many small visual cues work together. This table summarizes what each one means.

| Indicator | Where | What it tells you |
|-----------|-------|-------------------|
| Source color strip | Left edge of every log row; tooltip is the file name | Which source the row came from; matches the dot on the source card |
| Source color dot | Source card in **LOG SOURCES**; metric card; Statistics per-source row; metric legend chip | The same source color everywhere. On a log source card, filled means visible and a ring means hidden |
| Level badge | Level column of the list, Detail header, finding cards | Critical and Error red, Warning amber, Info blue, Debug green, Trace and Unknown neutral gray |
| Row tint | Whole log row | Subtle background for errors, warnings, and critical entries |
| Highlight rule colors | Message cell background, text, and bold | A rule matched the message. Purely visual; the first matching enabled rule wins |
| Selected row | Log list | Drives the Detail area and the timeline's selected-row marker |
| Bulk selection bar | Above the log list when rows are selected | **N selected** with **Copy**, **Export ▾**, **Bookmark**, and **Clear selection** |
| Focus chrome | Focused source card, toolbar chip **source: ...**, **✕ Focus** button | Focus is active. Other sources' rows are dimmed and their level badges lose their tint |
| Filter chips | Line under the toolbar | Severity, focus, and time filters currently narrowing the rows, each with **✕**, plus **Clear all** |
| E/W source badges | Source card, e.g. **E358 W771** | Errors (including Critical) and warnings found in that source |
| Live toggle | Source card and **LOG SOURCES** header: **○ LIVE OFF** / **● LIVE ON** | Live mode off, or on with a red filled badge. The header switch covers all sources |
| Loading card and progress | Pending card at the top of **LOG SOURCES**; progress bar in the status bar | A file is still being indexed; the card's thin bar fills as loading progresses |
| Time selection band | Timeline plot and overview strip | The selected time range; bars and overview portions outside it are dimmed |
| Selected-entry marker | Timeline plot: solid blue line with a small head at the top | Where the selected row sits in time |
| Hover line and tooltip | Timeline plot under the mouse | Bucket start time, entry count, errors, warnings, and entries outside the current time selection |
| Bucket callouts | Top of the timeline plot over wide bars | Error count in red and warning count in amber for entries inside the time selection |
| Overview window rectangle | Top overview strip of the timeline | Which slice of the whole log is currently zoomed in |
| Metric chips | Legend above the timeline, grouped by source | Color dot, short counter label, latest value. Click to show or hide the curve; gray chips mean the 12-curve limit refused them |
| Timeline block separators | Blue top border on the first row of each range | Shown when two or more time ranges are active |
| Status counts | Right side of the status bar | Sources, total entries, shown entries, and selected count |
| Notifications | Bottom right above the status bar | Success messages disappear after about five seconds; errors stay until dismissed with **✕** |
| Find counter | Find bar next to **◀** and **▶** | Current match position and total, for example **1 / 501**, or **No matches** |

## Practical notes

- The density strip and scrollbar show the filtered list, so they are also a quick way to confirm a filter worked: if typing a keyword empties both lanes, no warnings or errors remain in the shown rows.
- The strip never replaces the timeline. The strip is ordered by position in the log; the timeline is ordered by clock time and shows the distribution as bars you can zoom and select. Use the strip to spot that something is there and the timeline to see when it happened and to filter it.
- The density lanes and the tone of the strip follow the current theme, so they stay readable in both dark and light mode.
- The sidebar's live indicator, timeline, density strip, and detail features are part of the WPF app. For the terminal interface and the PowerShell module, see [TUI Guide](TUI-Guide) and [PowerShell Guide](PowerShell-Guide). For the statistics that summarize the same log, see [Statistics](Statistics).
