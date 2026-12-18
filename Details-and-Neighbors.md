# Details and Neighbors

The log list shows one line per entry. The **Detail** panel opens the selected entry and shows its parsed fields, its unchanged raw line, and the entries from all sources that happened within 30 seconds before or after it. That makes it the place to move from "something failed here" to "what else was going on at that moment".

![Detail panel with a selected error entry and Parsed Fields](assets/screenshots/wpf/wpf-detail.png)

## Select an entry

1. Click any row in the log list. Click again or use the arrow keys to move the selection.
2. To inspect several rows at once, hold **Ctrl** while clicking to toggle individual rows, or **Shift** to select a contiguous range. The list supports extended selection.
3. The Detail panel, when open, follows the selected entry. If the panel is closed or hidden, select the row first, then open it with one of these:
   - Double-click the row.
   - Press **Enter** while the log list has keyboard focus and a row is selected.
   - Right-click the row and choose **Show details**.
   - Use **View > Panels > Detail**.
4. Selecting a row when the panel is closed does not open it by itself. The panel remembers its last state and size between sessions; see [Appearance-and-Layout](Appearance-and-Layout).

With no selected entry the panel shows **Select a row to inspect it.**

## Detail header and actions

When an entry is selected, the header shows its time as `HH:mm:ss.fff` (hover for the full date and time), a color-coded level badge, and the source file name (hover for the full path). On the right are the panel's pin and close buttons.

The action buttons in the header are:

| Button | What it does |
|---|---|
| **Copy ▾** | Menu with **Copy message**, **Copy raw line**, and **Copy as JSON** |
| **☆ Bookmark / ★ Bookmark** | Adds or removes a bookmark for the selected entry. The star fills when the entry is bookmarked. See [Bookmarks-and-Highlights](Bookmarks-and-Highlights) |
| **Filter ▾** | Menu described in the next section |
| **◀ Error** | Jumps to the previous Error or Critical entry in the currently filtered rows |
| **Error ▶** | Jumps to the next Error or Critical entry in the currently filtered rows |

### Copy options

- **Copy message** copies only the parsed message text.
- **Copy raw line** copies the original line as it appears in the file.
- **Copy as JSON** copies an indented JSON object with these fields: `timestamp` (ISO 8601, or `null`), `level`, `message`, `category`, `source`, `sourceFile` (full path), and `lineNumber`.

A successful copy shows a short notification; if the clipboard is unavailable an error notification appears and stays until you dismiss it.

### The Filter menu

| Menu item | Effect |
|---|---|
| **Focus this source** | Makes the source visible and focuses it. Other rows are dimmed, not removed, and a **source: name** chip appears above the list. Escape or the **✕ Focus** button in the Log Sources header clears it |
| **Hide this source** | Turns off the source's visibility dot, removing all of its entries from the list. If it held focus, focus is cleared |
| **Filter by this category** | Writes the entry's Category into the text filter box |
| **Exclude this category** | Writes `!` followed by the Category into the text filter box |
| **Focus ±30 s around this entry** | Sets a timeline time filter from 30 seconds before to 30 seconds after the entry's timestamp, replacing any existing time ranges. Does nothing when the entry has no timestamp |

Two details are worth knowing:

- The category commands write plain text into the regular filter box. The text filter matches the raw line, message, or category case-insensitively, so it is a quick narrowing step rather than a category-only constraint. If the entry has no category, nothing happens. Clear it with the ✕ in the filter box or **Clear all**.
- **Focus ±30 s around this entry** is a time filter, not a source focus. The active range appears as a `time: HH:mm:ss–HH:mm:ss` chip and can be cleared there or with **Clear** in the timeline toolbar. See [Timeline](Timeline) and [Filter-and-Search](Filter-and-Search) for the full filter model.

### Previous and next error

**◀ Error** and **Error ▶** scan only the currently filtered rows and only rows whose level is **Error** or **Critical** (Warning is not included). Starting from the selected row they move to the next or previous match and stop at the ends of the list. With no row selected, **Error ▶** starts at the first error and **◀ Error** at the last.

## The three detail tabs

### Parsed Fields

Shows what the parser extracted from the entry:

- **Timestamp** — full local date and time with milliseconds
- **Level** — color-coded badge
- **Category** — tag, component, or category depending on the format
- **Source** — source file name (hover for the full path)
- **Thread/PID** — thread ID and process ID separated by a slash; either value can be empty when the format does not provide it
- **Line #** — the entry's line number in its source file
- **Message** — the parsed message, wrapped and selectable

### Raw Line

Shows the unchanged original line in a monospaced, read-only, wrapped text box. This is the place to check exactly what the parser saw, including delimiters, encoding artifacts, or fields the parser did not map.

### Neighbors ±30 s

![Neighbors tab listing entries from all sources within 30 seconds](assets/screenshots/wpf/wpf-detail-neighbors.png)

The **Neighbors ±30 s** tab lists entries in the full time window from 30 seconds before to 30 seconds after the selected entry's timestamp.

- **Which entries:** every entry in the loaded store in that window, **across all sources**, in global chronological order. The window is inclusive and includes the selected entry itself.
- **Filters and hidden sources:** the list ignores your active text filter, level mask, source focus, hidden source dots, and time filter. It reads the whole store, so entries that are currently hidden still appear here. This is intentional: it lets you see a hidden source's side of the story.
- **Cap and count:** at most 200 entries are materialized. The line above the list reads `N entries within ±30 s`, or `N of M entries within ±30 s` when the window holds more than 200. A very busy 30 seconds can therefore be truncated.
- **No timestamp:** an entry without a timestamp shows `This entry has no timestamp.` and an empty list.
- **Columns:** each row shows `HH:mm:ss.fff`, the level, the source file name, the message (ellipsized), and a **↗** button.

The **↗** button jumps to that row in the main log list: it selects and scrolls to the entry. The jump only works if the target is visible under the current filter. Because the neighbors list deliberately includes filtered-out and hidden-source entries, a **↗** click on such a row does nothing until you clear or adjust the filter or re-show the source. Right-clicking the row and using **Focus ±30 s around this entry** first is an easy way to narrow the main list to the same window.

## Working with multiple selected rows

When at least one row is selected, a bulk bar appears above the log list and the status bar adds the selected count. The bar shows **N selected** on the left and these buttons on the right:

| Button | What it does |
|---|---|
| **Copy** | Copies the raw lines of all selected entries, one per line (also **Ctrl+C** while focus is not in a text box) |
| **Export ▾** | Opens the export format menu for the selected entries only: TXT, CSV, HTML. See [Export](Export) |
| **Bookmark** | Toggles bookmarks on the selection (also **Ctrl+B**). If every selected row is already bookmarked, all are removed; otherwise bookmarks are added to the rows that do not have one yet |
| **Clear selection** | Clears the row selection |

While rows are selected, the toolbar's main export button also changes to **💾 Export selected ▾**. The context menu and header actions still act on the single selected entry.

## Row context menu

Right-clicking a row selects the row under the cursor (rather than acting on a previous selection elsewhere) and opens this menu:

- **Copy message**, **Copy raw line**, **Copy as JSON**
- **Toggle bookmark**
- **Focus this source**, **Hide this source**
- **Filter by this category**, **Exclude this category**
- **Focus ±30 s around this entry**
- **Show details**

The right-click menu contains the same actions as the header's **Copy ▾** and **Filter ▾** menus plus bookmark and **Show details**.

## Keyboard shortcuts in this area

These shortcuts are verified in the WPF window:

| Keys | Action |
|---|---|
| **Enter** | With the log list focused and a row selected: show details (opens the Detail panel if closed) |
| **Ctrl+B** | Toggle bookmark on the current selection or selected entry. Ignored while a text box has focus |
| **Ctrl+C** | Copy raw lines of the selection. Ignored inside text boxes so normal text copying still works |
| **Ctrl+Shift+C** | Copy messages of the selection (no toolbar button for this one) |
| **Escape** | Close an open panel flyout first; otherwise clear the source focus |

Double-clicking a row also opens details. For a complete list see [Reference-Keyboard-Shortcuts](Reference-Keyboard-Shortcuts).

## Practical workflow

1. Click the error you care about; press **Enter** or double-click to bring up the Detail panel if it is closed.
2. Check **Parsed Fields** for level, category, and message, then **Raw Line** when something looks misparsed.
3. Switch to **Neighbors ±30 s** to see what other sources logged around that moment.
4. Use **Filter ▾** or a neighbors row's context menu to focus the source or the ±30 s window, then clear the filter when you are done.

Related pages: [Bookmarks-and-Highlights](Bookmarks-and-Highlights), [Filter-and-Search](Filter-and-Search), [Export](Export), [Timeline](Timeline).
