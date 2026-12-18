# Appearance and Layout

LumeLite has a dark and a light theme and four dockable panels around the log list. You can resize the panels, unpin them to edge tabs that slide out on demand, or close them entirely to give the log entries more room. Theme and panel state are saved in your session and restored at the next start.

![Workspace in the dark theme](assets/screenshots/wpf/wpf-workspace-dark.png)

![Workspace in the light theme](assets/screenshots/wpf/wpf-workspace-light.png)

## Switch between dark and light theme

The viewer starts in the **dark theme**.

1. Click the theme button on the far right of the toolbar. It shows the currently active theme: **🌙 Dark** in dark mode, **☀️ Light** in light mode. Clicking it switches to the other theme.
2. Alternatively use **View > Light Theme** or **View > Dark Theme** in the menu bar.
3. The change applies immediately to the whole window: toolbar, lists, panels, timeline, and dialogs. There is no restart required.
4. The chosen theme is stored in your session (`IsLightTheme` in `%APPDATA%\LumeLite\session.json`) and restored at startup, including when files are opened from the command line. See [Live-Mode-and-Sessions](Live-Mode-and-Sessions).

Highlight rule colors are fixed ARGB values and do not automatically adapt to the theme, so check the rule preview when switching. Log level colors and metric curve colors are separate fixed colors as well.

## The workspace layout

The area below the menu, toolbar, and optional find bar is divided into four panels and the log list:

| Panel | Default position | Default size | Minimum when docked | Menu title |
|---|---|---|---|---|
| **Log Sources** | Left side, full height of the content area | 200 px wide | 140 px | `Log Sources` |
| **Analysis** (right panel with Statistics, Rules, and Analysis tabs) | Right side, full height | 290 px wide | 200 px | `Analysis` |
| **Detail** | Bottom of the center column, directly below the log list | 120 px high | 60 px | `Detail` |
| **Timeline** | Bottom of the window, full width; the metric legend row sits directly above it | 150 px high | 90 px | `Timeline` |

The status bar runs along the very bottom. The Detail panel shares the width of the log list column rather than the whole window. The **Analysis** menu title refers to the whole right-hand panel, not just the Analysis tab.

### Resize panels

- Drag the vertical splitter between **Log Sources** and the log list to change the Sources width.
- Drag the vertical splitter between the log list and the right panel to change the right panel's width.
- Drag the horizontal splitter above **Detail** to change the detail height.
- Drag the thin horizontal handle above the timeline (and its metric legend) to change the timeline height.
- Each splitter is visible only while its panel is docked. The new size is stored when you release the drag and restored the next time the panel is docked or opened as a flyout. Pressing **Escape** during the drag cancels it without saving the temporary size.

## Dock, unpin, and close panels

Every panel header has a pin button (**📌**) and a close button (**✕**) on its right side. A panel can be in one of three states:

| State | What you see |
|---|---|
| **Docked** | The panel sits in its normal slot with a visible splitter |
| **Auto-hidden** | The panel is collapsed into a slim edge tab carrying its title |
| **Closed** | Nothing is shown for the panel and there is no edge tab |

### Unpin a panel into an edge tab

1. Click **📌** in the panel header while the panel is docked. The panel collapses into an edge tab. Its pin button is dimmed and its tooltip changes to the German `Panel lösen — klappt an den Rand ein` while docked; on the edge tab the tooltip is `Panel ausfahren`.
2. Where the tab appears depends on the panel: **Log Sources** on the left edge, **Analysis** on the right edge, **Detail** at the bottom-left of the log list column, and **Timeline** at the bottom-left just above the status bar.
3. Click the edge tab to slide the panel out as a flyout over the workspace, sized to the panel's remembered size and aligned to its edge. Sources and Analysis flyouts stretch over the full content height; Detail and Timeline flyouts slide up from the bottom.
4. Close the flyout in any of these ways:
   - Click the edge tab again.
   - Click anywhere outside the flyout. That click dismisses the flyout and does not also act on the row or control underneath.
   - Press **Escape**. Escape closes a flyout first; only the next Escape clears the source focus.
   - Open a different panel's edge tab. Only one flyout is open at a time, and the new one replaces the old.
5. To dock the panel again, click **📌** in its header while the flyout is open (tooltip `Panel anheften`). The panel returns to its slot at its saved size. Pinning a closed panel is not possible because it has no header; use the View menu instead.

### Close a panel and bring it back

1. Click **✕** in the panel header. The panel and its splitter disappear and the remaining content reclaims the space. Tooltips on the panel buttons are still in German (`Panel schließen — zurück über View → Panels`), even though the rest of the panel labels are English.
2. Reopen it with **View > Panels** and click the panel's name: `Log Sources`, `Analysis`, `Detail`, or `Timeline`. Choosing a panel from the menu docks it again, so it returns as a normal docked panel rather than an edge tab.
3. The **View > Panels** entries are checkable. Unchecking an entry closes that panel. An auto-hidden panel still shows its menu entry checked, because it is not closed; use the edge tab or the pin button to tell it apart from a docked panel.

### Right-hand panel tabs

The right-hand panel (menu title **Analysis**) has three tabs in its header:

- **📊 Statistics** — see [Statistics](Statistics)
- **🎨 Rules** — highlight rules, see [Bookmarks-and-Highlights](Bookmarks-and-Highlights)
- **🔬 Analysis** — analysis findings, see [Analysis-and-Analyzers](Analysis-and-Analyzers)

The active tab is saved in the session and restored at startup. **Tools > Highlight Rules** selects the Rules tab, but it does not reopen the right panel if the panel itself is closed; use **View > Panels > Analysis** for that.

## The start screen

When no log source and no performance log is open and no load is in progress, the workspace shows the start screen over the content area. The menu and toolbar stay available, and dropping files anywhere on the window still works.

The start screen offers:

- The heading **Drop log files anywhere** and a short explanation that multiple logs are merged onto a shared timeline and the format is detected per file.
- A badge with the large-file design: `Built for huge logs: memory-mapped I/O, 40-byte records — 30M entries in ~1.2 GB RAM`.
- **Open files…** — loads a new selection and replaces the session (asks before closing open files).
- **+ Add files…** — adds files to what is already open.
- A **Recent:** row of up to five recently opened files when there are any; click a file name to open it again (see [Live-Mode-and-Sessions](Live-Mode-and-Sessions)).
- **Try the sample logs →** — opens the bundled sample files if they are available next to the executable.
- A format hint line: `CMTrace · Logcat · JSON Lines · Windows Event Log · CSV · PerfMon`.

The Detail panel shows **Select a row to inspect it.** until an entry is selected. The **PERFORMANCE LOGS** section in the Log Sources panel stays hidden while no performance log is open, so a log-only workspace looks simpler. Opening a performance log while no log file is open keeps the workspace active and hides the start screen.

## What is remembered

When you close the window, these appearance and layout choices are saved to `%APPDATA%\LumeLite\session.json` and restored on the next start:

- The active theme (dark or light).
- The state and last dragged size of each of the four panels: Log Sources, Analysis, Detail, and Timeline.
- The active right-hand tab (Statistics, Rules, or Analysis).

On startup the saved panel slots are applied before the first layout, so a panel that was closed stays closed and a panel that was pinned to an edge comes back as an edge tab. Unknown panel names or states in an older or newer session file are ignored and those panels use their defaults: docked, at the default sizes above. A missing session file gives the default layout: dark theme, all four panels docked, Analysis tab active.

## Practical layout tips

- **More room for log entries:** unpin or close **Log Sources** and the right panel so they collapse to edge tabs, close **Detail** while browsing, or drag the timeline splitter down.
- **Correlate logs and metrics:** keep the timeline visible; the metric legend row above it grows upward automatically with many chips without stealing from the timeline height.
- **Quick look at a source or finding:** open it from its edge tab; click outside or press Escape to slide it away again without permanently changing your layout.
- **Restore a tidy layout:** use **View > Panels** to check all four entries; each returns docked at its last saved size.

Related pages: [Workspace-Tour](Workspace-Tour), [Live-Mode-and-Sessions](Live-Mode-and-Sessions), [Bookmarks-and-Highlights](Bookmarks-and-Highlights), [Analysis-and-Analyzers](Analysis-and-Analyzers), [Timeline](Timeline).
