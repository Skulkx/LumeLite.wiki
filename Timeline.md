# Timeline

The timeline at the bottom of the WPF workspace is the visual index to your logs. Instead of scrolling through tens of thousands of rows, you see one strip that shows when entries occurred, where warnings and errors cluster, and how the current view relates to the whole file. It also filters the list by time range and draws metric curves on the same time axis.

![Timeline with a selected time range](assets/screenshots/wpf/wpf-timeline.png)

## What the timeline shows

![Annotated timeline](assets/screenshots/wpf/wpf-timeline-annotated.png)

The callouts in the annotated screenshot point to:

1. **Time filter chip** in the toolbar, for example **time: 09:03–09:42**, with **✕** to clear it.
2. **Metric chips** in the legend above the timeline, one per curve.
3. **Zoom, fit, and clear controls** in the timeline header.
4. **Selected range** drawn as a translucent blue band with a blue border.
5. **Warning and error bars** inside the selected range. Bars outside the range are dimmed, not gone.

The chart has three horizontal bands:

- **Overview strip** across the top. It always shows the whole loaded time span with coarse bars. Blue is ordinary entries; the red foot of a bar is its error share. Parts outside the selected time range are dimmed. A rectangle marks the current view window.
- **Plot area** in the middle. Each vertical bar is one time bucket, stacked from the bottom: **errors in red** (Error and Critical), **warnings in amber**, and **ordinary entries in blue**. Heights are relative to the busiest bucket in the current view, and every non-empty section is at least one pixel tall, so a single error stays visible in a zoomed-out log.
- **Time axis** along the bottom, in local time. Labels are spaced about 90 pixels apart and use seconds, minutes, or date and hour depending on bucket width.

Bars count entries that pass the current filters: hidden sources, severity selection, and text filter all change what the buckets contain. A time range selection dims entries outside the range to about 25% opacity (15% when metric curves are also shown over a focused source), so you keep your bearings while the list shows only the selected range.

Other marks in the plot:

- **Selected row marker**: a solid blue vertical line with a small head at the top, at the timestamp of the selected list row.
- **Hover line**: a dotted vertical line under the mouse with a tooltip showing bucket start time, total entries, errors, warnings, and how many entries of the bucket lie outside the current time selection (labeled **outside**).
- **Bucket callouts**: error count in red and warning count in amber at the top of a bucket when bars are at least 24 pixels wide. Callouts count only entries inside the time selection.

## Header controls

| Control | What it does |
|---------|--------------|
| **Resolution** | Bucket width: **Auto**, **1 s**, **10 s**, **1 min**, **5 min**, or **1 h** |
| **−** / **+** | Zoom out or in around the center of the visible window (each step widens the span by 25% or narrows it to 80%) |
| **Fit** | Zoom out to the full loaded time span (same as double-clicking the chart) |
| **Clear** | Remove all selected time ranges |
| Range readout | Visible window in local time, for example **03.08.2026 08:00:00 – 13:43:11** |
| **?** | Tooltip: **Wheel = zoom · Shift+wheel / middle-drag = pan · drag = filter · right-click = clear** |
| Pin / **✕** | Dock or auto-hide the panel, or close it. Reopen from **View → Panels → Timeline** or its edge tab |

Drag the horizontal splitter between the workspace and the metric legend to resize the timeline; it keeps a minimum height while docked. These controls belong to the WPF app; see [TUI Guide](TUI-Guide) and [PowerShell Guide](PowerShell-Guide) for the other front ends.

## Chart gestures

| Gesture | Action |
|---------|--------|
| Mouse wheel over the plot | Zoom in or out around the pointer, so the timestamp under the cursor stays in place |
| **Shift** + mouse wheel | Pan the visible window by 15% of its span per notch |
| Middle mouse button drag | Pan the visible window |
| Left mouse button drag across the plot | Select a time range and filter the list to it (drags under 4 pixels are ignored) |
| **Shift** + left mouse drag | Add another range instead of replacing the current one |
| Right-click on the chart | Clear all time ranges, same as **Clear** |
| Double-click on the chart | Fit the view back to the full time span |
| Click or drag in the overview strip | Center the visible window on that point in time, keeping the zoom width |

The chart defines no keyboard shortcuts for zooming, panning, or selecting; use the header buttons (reachable with **Tab**) or mouse gestures. Zooming in is limited to a one-second window, and the view can never be wider than the loaded data or leave its bounds.

## Zoom is not a filter

- **Zooming** changes only what the timeline draws. The visible window narrows or widens, and axis and buckets follow, but the log list and shown count do not change.
- **Selecting a time range** changes which entries exist in the list. The range appears as a blue overlay and a **time:** chip, and rows outside it leave the list, density map, and status bar's **shown** count.

While the view is at its default fit state, it follows the loaded data as new files arrive or live sources grow. Once you zoom or pan, it stays where you put it; **Fit** or a double-click returns to the full span.

## Time range filter

1. Drag across the part of the plot you care about. A blue band follows the cursor and stays as the selected range on release.
2. The toolbar gains a chip such as **time: 09:03–09:42** (local time of day), the status message reads **Timeline filter: 09:03:00 – 09:42:00**, and the list shrinks to entries inside the range. In the demo, selecting 09:03 to 09:42 leaves 11,449 of 74,519 entries shown.
3. To keep a second range, hold **Shift** while dragging. Ranges combine with OR, the chip changes to **time: 2 ranges**, and the first row of each range gets a blue top border in the list.
4. Clear the filter with **Clear** in the timeline header, right-click on the chart, the **✕** on the time chip, or **Clear all** in the toolbar.

Details to know:

- Both bounds are inclusive, and overlapping ranges never produce duplicate rows.
- Entries without a timestamp always pass the time filter. They sort to the top of the list.
- The time filter combines with the other filters using AND: a row must also match severity, text, and source visibility.
- The chip shows only the time of day, not the date, even across midnight; the status message and timeline range readout carry full local timestamps.
- **Focus ±30 s around this entry** (row right-click menu and Detail **Filter ▾** menu) creates a 30-second range around the selected entry, replacing existing ranges.
- Statistics and analysis are not affected by the time range; they still cover the whole loaded session. See [Filter and Search](Filter-and-Search) and [Statistics](Statistics).

## Bucket resolution: Auto and fixed widths

- **Auto** follows the zoom level and picks the smallest step from a fixed ladder that keeps the visible window at about 200 buckets or fewer: 1 s, 2 s, 5 s, 10 s, 15 s, 30 s, 1 minute, 2, 5, 15, 30 minutes, 1 hour, 3, 6, 12 hours, 1 day, then doubling for very long spans.
- Fixed options pin the width to **1 s**, **10 s**, **1 min**, **5 min**, or **1 h**. This keeps buckets comparable while you zoom or pan: a five-minute bar always means five minutes.
- Buckets align to local wall-clock boundaries, so a 15-minute bucket starts at :00, :15, :30, or :45.
- A fixed width is honored only while the visible window needs at most 4,096 buckets. If you zoom far out with **1 s** selected, LumeLite falls back to an automatic width and the picker returns to **Auto**; choose the fixed width again after zooming back in.

## Metric overlay and legend

When a performance log or recording is open, curve chips appear in a legend strip between the workspace and the timeline header, grouped under the source name. Each chip shows a colored dot, a short counter label, and the latest value, for example **Temperature 33,1 °C**. Hovering a chip shows the full counter name and source.

![Metric legend, timeline controls, and curves](assets/screenshots/wpf/wpf-timeline-metrics.png)

- Click a chip to toggle its curve. Colors are fixed per counter, so switching a curve off and on never changes its color.
- Up to **12 curves** are drawn at once. If you select more, extra chips turn gray and a warning appears on the right of the legend: **N more selected than the 12 that can be drawn at once**. Switch some chips off to draw the others.
- Each curve has a line for the averaged value per pixel column and a translucent band for the minimum and maximum in that column, which keeps short spikes visible when many samples share a pixel.
- Every curve scales to its own vertical range, because percent, bytes, and seconds do not share a scale. Percent curves are pinned to 0–100 unless values exceed 100; real values and units are in the chips.
- While curves are visible, the log bars behind them are drawn at reduced opacity so both stay readable.
- Live recordings refresh the legend and chart up to four times per second. A session with only performance logs and no log files shows the axis and curves without bars.

See [Metrics and Performance Data](Metrics-and-Performance-Data) for file types, recording, and saving.

## Finding the error spike

```mermaid
flowchart TD
    A["I want to find the error spike"] --> B{"Do I see a red cluster in the chart or overview strip?"}
    B -->|"No"| C["Click Fit or double-click the chart to show the whole span"]
    C --> B
    B -->|"Yes"| D["Zoom toward the red cluster: mouse wheel over it, or the + button"]
    D --> E{"Is the spike still on screen?"}
    E -->|"No"| F["Pan: drag in the overview strip, Shift+wheel, or middle-drag"]
    F --> D
    E -->|"Yes"| G["Optional: pin a fixed Resolution such as 1 min to compare buckets"]
    G --> H["Drag across the spike to filter the list to that time range"]
    H --> I["Optional: Shift+drag to add a second range"]
    I --> J["Inspect the rows, click one to open Details"]
    J --> K["Clear the range: Clear button, right-click chart, or chip X"]
```

Tips for this workflow:

- The overview strip is the fastest way to jump across a long log while zoomed in: click or drag where the red cluster sits and the view centers there without changing zoom. When the view already shows the full span, the strip has nowhere to move.
- The red foot of a bar is the error share of that bucket, not the raw count. A tall bar means a busy bucket; a red foot means part of it was errors.
- Narrowing by severity first, for example **Errors & Critical**, makes remaining red bars and the density map easier to read.
- Hover before selecting to see total count, errors, and warnings. The tooltip counts the whole bucket; callouts above bars count only the part inside the time selection.
- Once the list is narrowed, use **◀ Error** and **Error ▶** in the Detail area, or open [Details and Neighbors](Details-and-Neighbors).

## Status, tooltips, and limitations

- The status bar briefly reports **Timeline filter: HH:mm:ss – HH:mm:ss** when a range is applied; the next filter pass replaces it with **N of M entries shown**. The persistent **shown** count on the right is the reliable number.
- The hover tooltip labels entries outside the current time selection **outside**. Panel button tooltips read **Open panel**, **Pin panel**, **Unpin panel — collapses to the edge**, and **Close panel — reopen via View → Panels**.
- Bar heights normalize against the busiest bucket in the current view, so zooming or filtering changes relative bar heights; the time axis stays an absolute ruler.
- The timeline and metric overlay are WPF features. For the terminal and PowerShell equivalents, see [TUI Guide](TUI-Guide) and [PowerShell Guide](PowerShell-Guide).
