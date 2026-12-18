# Bookmarks and Highlights

Two features help you keep track of important entries and make patterns visible at a glance across many sources: **bookmarks** mark entries you want to come back to, and **highlight rules** paint matching rows in colors of your choice. Both are stored in your session and survive a restart.

## Bookmarks

Bookmarks record the selected entries with a snapshot of the source file, timestamp, and message. They are saved when you close the window and restored at startup, even when you start the viewer by opening files from the command line.

### Add or remove a bookmark

1. Select the entry you are interested in and open the Detail panel if it is not visible (double-click the row, press **Enter**, or use **Show details**).
2. Click **☆ Bookmark** in the detail header. The star fills to **★** and the entry is bookmarked. Click it again to remove the bookmark.
3. Alternative routes for the selected entry or selection:
   - Press **Ctrl+B** while focus is not inside a text box.
   - Right-click the row and choose **Toggle bookmark**.
   - With several rows selected, click **Bookmark** in the bulk bar above the list. If every selected row is already bookmarked, all of those bookmarks are removed; otherwise a bookmark is added to every selected row that does not have one yet.
4. The toolbar and menus are unchanged; there is no separate bookmark manager window in the WPF app yet.

### What bookmarks do and do not do today

| Topic | Current behavior |
|---|---|
| Persistence | Saved to `%APPDATA%\LumeLite\session.json` when the app exits and loaded on the next start (see [Live-Mode-and-Sessions](Live-Mode-and-Sessions)) |
| Where the mark is visible | The detail header's Bookmark button shows **★** when the selected entry is bookmarked. Listed rows are not marked with a star or icon |
| Filtering | There is no "show only bookmarked rows" filter and no bookmark list panel in the WPF UI |
| Multiple rows | The bulk **Bookmark** button and **Ctrl+B** toggle the whole selection as described above |
| Stale entries | Bookmarks are stored by entry ID together with a snapshot of the source, time, and message. If files change or are no longer opened, saved entries can simply no longer match a loaded row. Removing stale entries has no dedicated screen yet |

In short: bookmarks are reliable markers on the current entry and are preserved across sessions, but the visible workflow is currently limited to the star on the detail header and the toggle actions.

## Highlight rules

Highlight rules style the **Message** cell of matching rows in the log list. Each rule has a name, a pattern, a match mode, background and text colors, an optional **Bold** setting, and an enabled checkbox. Rules apply as rows are rendered, so changing them updates the visible list immediately.

![Rules tab with no rules configured](assets/screenshots/wpf/wpf-highlight-rules.png)

### Open the Rules tab

1. In the right-hand panel, click the **🎨 Rules** tab. If the right-hand panel is closed, reopen it with **View > Panels > Analysis**; it holds Statistics, Rules, and Analysis.
2. You can also jump there with **Tools > Highlight Rules**.
3. A fresh session has no rules. The header shows **HIGHLIGHT RULES**, a **?** help button, **🔄 Refresh**, and **+ New**.

### Create and edit a rule step by step

1. Click **+ New**. A rule card appears with these defaults:
   - enabled checkbox checked
   - name `New Rule`
   - match mode `Contains`
   - pattern `error`
   - background `#3CFF5252` (translucent red)
   - text color `#FFFFFFFF` (white)
   - **Bold** unchecked
2. Edit the name. The name is only a label and does not affect matching.
3. Type the pattern in the monospaced field and leave the field (or press Tab) to commit it. Editing the pattern does not refresh the list on every keystroke; it applies when the field loses focus.
4. Choose the match mode from the dropdown: **Contains**, **Regex**, or **Exact** (see the table below).
5. Pick a background and a text color from the two swatch dropdowns. A **Preview text** sample next to them shows the current colors and bold weight.
6. Optionally check **Bold** so matching messages are drawn in bold.
7. Uncheck the checkbox to disable a rule without deleting it, or click **✕** to remove it.
8. Use **🔄 Refresh** if you ever want to re-apply every rule and redraw the list manually; checkbox clicks, color or mode changes, and committed pattern edits already refresh automatically.

### Match modes

The rule's pattern is matched case-insensitively in every mode.

| Mode | Applied to | Behavior |
|---|---|---|
| **Contains** | Message **and** raw line | Matches when the pattern is a substring of either the message or the raw line. This is the default; a pattern can therefore also match a timestamp, tag, or PID in the raw line |
| **Regex** | Message only | .NET regular expression, case-insensitive, compiled. Invalid patterns are silently skipped and produce no error message. A pattern that takes longer than 250 ms on a row is skipped for the rest of that rule set until the rules are re-applied |
| **Exact** | Message only | The trimmed message must equal the trimmed pattern, case-insensitively |

The raw line is the untouched original line from the source file; the message is the parsed message shown in the Message column.

### Colors

Both color pickers share the same ten presets: translucent red, yellow, blue, green, purple, orange, cyan, and pink, plus white and black (stored as WPF ARGB values such as `#50FF5252`). The translucent presets let the underlying row tint show through. The preview shows exactly how the text will look. Highlight colors are fixed values and do not change when you switch between the dark and light themes, so check the preview for contrast.

### Overlapping rules and priority

Rules are evaluated in ascending priority, and a later match overwrites an earlier one. Higher priority therefore wins; when rules have the same priority, the rule lower in the list wins. New rules are all created with the same priority (`0`), so **the bottom-most matching enabled rule determines the final colors** in the current version.

> **Note:** The small **?** button's tooltip in the panel says "First matching enabled rule wins." That wording does not match how the current code resolves overlapping rules; the last matching rule wins as described above. The **?** button shows that tooltip and opens no other help.

Disabled rules and rules with an empty or whitespace-only pattern are ignored.

### Persistence and scope

- Highlight rules are stored in your session file and restored at the next start, including when files are opened from the command line.
- Rules apply to entries from every source and are not tied to a source or to the active filter; only visible rows are evaluated at render time, which keeps the cost low even for millions of entries.
- Each rule is one of the built-in presets; custom RGB entry is not available in the panel.

## Quick reference

| Task | Action |
|---|---|
| Bookmark selected entry | **☆ Bookmark** in the detail header, **Ctrl+B**, or right-click **Toggle bookmark** |
| Bookmark many rows | Select rows, then **Bookmark** in the bulk bar or **Ctrl+B** |
| Add a highlight rule | **🎨 Rules** tab > **+ New**, then edit pattern, mode, colors, and Bold |
| Disable a rule temporarily | Uncheck its checkbox |
| Delete a rule | Click **✕** on the rule card |
| Re-apply manually | **🔄 Refresh** |
| Persist both features | Close the app normally; the session saves bookmarks and rules |

Related pages: [Details-and-Neighbors](Details-and-Neighbors), [Filter-and-Search](Filter-and-Search), [Appearance-and-Layout](Appearance-and-Layout), [Live-Mode-and-Sessions](Live-Mode-and-Sessions).
