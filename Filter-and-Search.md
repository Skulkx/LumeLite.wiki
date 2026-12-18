# Filter and Search

A large session quickly reaches tens of thousands of entries; the demo logs alone hold 74,519 across four sources. Filters narrow the log list to the rows you care about, and the Find bar jumps between matches inside what is left.

![Text filter and Find bar in the workspace](assets/screenshots/wpf/wpf-filter-search.png)

## Narrow down an incident

The usual workflow starts broad and adds one filter at a time until the list is small enough to read:

```mermaid
flowchart TD
    A["Start broad: all sources visible, Severity: All"] --> B{"Too many rows to read?"}
    B -->|"No"| G["Click a row and read it in the Detail area"]
    B -->|"Yes"| C["Pick a severity preset such as Errors & Critical"]
    C --> D["Type a keyword in Filter logs…, or prefix ! to exclude a term"]
    D --> E{"Still too wide?"}
    E -->|"Yes"| F["Zoom the timeline, then drag a time range around the event"]
    E -->|"No"| G
    F --> G
    G --> H{"Need the next matching row?"}
    H -->|"Yes"| I["Open the Find bar with Ctrl+F, type the term, press F3 or Shift+F3"]
    I --> G
    H -->|"No"| J["Remove one chip or click Clear all when finished"]
```

## The text filter box

The box labeled **Filter logs…** sits on the toolbar after the export button. Press **Ctrl+L** to jump to it and select its contents. Type a word and the list updates shortly after you pause typing.

- It matches a **case-insensitive literal substring** against each entry's raw text (the message and any other text as written in the file) and its category.
- The whole text in the box is **one term**. There is no AND, OR, or wildcard syntax; spaces are part of the term. For regular expressions, use the Find bar's **Regex** option or a highlight rule.
- A leading **`!`** excludes matching rows instead of keeping them. `timeout` keeps rows containing "timeout"; `!timeout` hides them. A lone `!` does not restrict anything.
- The **✕** button beside the box clears the text filter only, not severity, focus, or time ranges.

There is a pause of about 150 ms after the last keystroke before the filter runs.

| Text in the box | Result |
|-----------------|--------|
| `timeout` | Entries whose raw text or category contains "timeout", in any letter case |
| `!PolicyAgent` | Every entry whose raw text or category does not contain "PolicyAgent" |
| `Scheduled job failed` | Entries containing that exact phrase, spaces included |

The row right-click menu and the Detail area's **Filter ▾** menu fill this box for you with **Filter by this category** and **Exclude this category** (which adds the leading `!`).

## Filter by severity

The severity button shows the current state, for example **Severity: All ▾**. Click it for presets and individual levels.

| Preset | Levels shown |
|--------|--------------|
| **All levels** | Verbose (Trace), Debug, Info, Warning, Error, Critical, Unparsed (Unknown) |
| **Errors & Critical** | Critical and Error |
| **Warnings & worse** | Critical, Error, and Warning |
| **Info & worse** | Critical, Error, Warning, and Info |

After a preset the button reads **Severity: Errors+**, **Severity: Warnings+**, or **Severity: Info+**; **All levels** returns it to **Severity: All**. The presets always switch Verbose and Unparsed off together with the lower levels, because those two are not part of the four severity tiers.

Below the presets are checkboxes for each level with counts covering all loaded sources: **Critical (N)**, **Error (N)**, **Warning (N)**, **Info (N)**, **Debug (N)**, and a **+2 more** submenu with **Verbose (N)** and **Unparsed (N)**. Each level is independent, so you can uncheck Warning while leaving Error checked. The counts reflect all loaded entries, not just rows matching your text filter.

In the log list these levels are displayed as **Trace** and **Unknown**, while the severity menu calls them **Verbose** and **Unparsed**; they are the same levels. When your selection matches a preset exactly, the button shows that preset's name; any other combination shows **Severity: Custom**.

## Active filter chips and Clear all

When any filter is active, a chip line appears under the toolbar so you can see why the list is narrowed:

| Chip | Appears when | Clearing it |
|------|--------------|-------------|
| **Severity: Errors+** (or other summary) | The level selection is not "All levels" | Its **✕** or choose **All levels** |
| **source: filename.log** | A source is focused | Its **✕**, click the card again, **✕ Focus**, or **Esc** |
| **time: 09:03–09:42** or **time: 2 ranges** | A time range is selected | Its **✕** or **Clear** in the timeline header |
| **Clear all** button | Any text, severity, focus, or time filter is active | Clears text, severity, focus, and time range |

The text filter is not repeated as a chip because it is visible in its box. Source visibility is not a filter chip either; the muted card in the Sources panel shows it. **Clear all** does not close the Find bar, change search text, or unhide sources.

## Focus is not a filter

Focus (clicking a source card in **LOG SOURCES**) adds a **source: ...** chip, dims rows from other sources, and dims the rest of each timeline bar. No row is removed and shown counts stay the same. Only severity, text, time range, and the visibility dot change which rows exist. Source cards, focus, and visibility are covered in [Open and Manage Logs](Open-and-Manage-Logs).

## Find in the filtered rows

Find searches inside the rows that are currently shown. The filter decides which rows exist; Find moves you between matches.

1. Open the Find bar with **Ctrl+F**, the toolbar button **🔍 Find**, or **View → Find Bar**. The bar appears under the toolbar with the label **Find**, a text box, a **Regex** checkbox, **◀** and **▶** buttons, a match counter, and **✕**.
2. Type your term. The search runs as you type and updates the counter.
3. Tick **Regex** to treat the text as a regular expression. Matching is case-insensitive in both modes. An invalid regular expression produces **No matches**; a pattern that times out while matching shows **Search failed: ...**.
4. Press **▶** or **F3** for the next match, or **◀** or **Shift+F3** for the previous one. The list scrolls to the row and selects it, so the Detail area follows.

Details to know:

- Find searches only the **Message** text of entries, not the raw line, category, source, or timestamp. It also searches only rows passing the current filters; hidden or filtered-out rows' matches vanish from the count.
- The counter reads **current / total**, for example **1 / 501** in the demo for `timeout`. Nothing matching shows **No matches**. When a search finds more than 100,000 matches, only the first 100,000 are collected for navigation and the counter shows the collected count followed by **+** (for example **1 / 100,000+**).
- Navigation wraps around: **▶** at the last match returns to the first.
- Typing a new term updates the counter but does not scroll the list by itself; press **▶** or **F3** to jump to a match.
- Closing the Find bar with **✕**, unchecking **View → Find Bar**, or clicking the toolbar **🔍 Find** again clears the search text and matches. **Ctrl+F** always opens and focuses the bar; it does not close it when pressed again.
- Changing a filter while the Find bar is open re-runs the search on the new filtered rows.
- There is no "find from selection" command, and the WPF log list does not paint search hits inside row text; jumping selects the row instead. The TUI highlights matches in place; see [TUI Guide](TUI-Guide).

## Combining filters

All filter types combine with **AND**: a row must pass the severity selection, come from a visible source, match the text filter (or not match it when negated), and fall inside the selected time range if one exists. Multiple time ranges combine with **OR** between themselves, so a row may be in any of them. Focus applies last as a visual highlight and never removes rows.

For example, choose **Errors & Critical**, type `timeout`, and drag a time range around the 09:00–09:40 peak: the list then holds only error rows containing "timeout" inside that range, and the status bar reports how many of the total that is. Order does not matter.

When a filter change removes or adds rows, the row selection is cleared. A change that leaves the same rows in place, such as switching focus, keeps the selection.

## How filters affect the rest of the workspace

| Part of the workspace | Follows filters? | Notes |
|-----------------------|------------------|-------|
| Log list | Yes | Only rows from visible sources passing severity, text, and time range |
| Severity counts in the popover | No | Cover all loaded sources |
| Status bar counts | Yes for **shown** | **sources** and **entries** stay at whole-session totals; **shown** reflects filters and hidden sources |
| Timeline bars and overview strip | Yes | Buckets count matching rows; rows outside a time range stay as dimmed bars for context |
| Scrollbar density map | Yes | Painted only from rows in the current filtered result; focus and timeline zoom do not change it |
| Find bar | Yes | Searches only the currently filtered rows |
| Statistics tab | No | Computed for all open log sources; refreshed after a load or close, not on filter changes |
| Analysis tab | No | Analyzers run over all open log sources |
| Export | Yes | Exports selected rows if any, otherwise all filtered rows |
| Highlight rules | Visual only | Recolor matching rows; they neither filter nor change counts |

The status bar's shown count is the fastest confirmation. In the demo screenshot, the `timeout` filter reduces the list from 74,519 entries to 501 shown.

## Highlight rules in brief

If you only want certain rows to stand out while keeping everything visible, use highlight rules instead of a filter. Open the right panel's **🎨 Rules** tab (or **Tools → Highlight Rules**).

1. Click **+ New** to add a rule.
2. Give it a name and choose a match mode: **Contains**, **Regex**, or **Exact**.
3. Enter the pattern, choose background and text colors, optionally tick **Bold**, and leave the checkbox enabled.
4. The message cell updates to the rule's colors. **🔄 Refresh** re-applies all rules on demand.
5. Remove a rule with **✕**.

Rules are evaluated in order and the **first matching enabled rule wins**. They are stored with your session and are purely visual: they hide no rows and do not change the timeline or statistics. More in [Bookmarks and Highlights](Bookmarks-and-Highlights).

## Shortcuts and other front ends

| Keys | Action |
|------|--------|
| **Ctrl+L** | Focus the **Filter logs…** box and select its text |
| **Ctrl+F** | Open the Find bar and focus its text box |
| **F3** / **Shift+F3** | Next / previous match |
| **Esc** | Clear source focus (closes a flown-out panel first) |
| **Ctrl+O** / **Ctrl+Shift+O** | Load files / add files |

The complete list is in [Reference: Keyboard Shortcuts](Reference-Keyboard-Shortcuts). This page describes the WPF app; the TUI and PowerShell module offer filtering and searching through their own controls and cmdlets. See [TUI Guide](TUI-Guide), [PowerShell Guide](PowerShell-Guide), and [PowerShell Cmdlet Reference](PowerShell-Cmdlet-Reference).
