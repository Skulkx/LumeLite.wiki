# Export

Export saves log entries to a file so you can share them, attach them to a ticket, open them in a spreadsheet, or archive an investigation. LumeLite writes **TXT**, **CSV**, or **HTML**, and includes a short metadata header that records which filter, severity, time range, and sources produced the file.

Export never includes analysis findings, statistics, timelines, or performance logs — only log entries (plus the metadata header describing how they were selected).

## Where to find Export

There are three entry points, and all of them run the same export command:

1. **Toolbar** — the **💾 Export ▾** button next to **+ Add**. When rows are selected, its label changes to **💾 Export selected ▾**, and its menu items change from `Export as TXT/CSV/HTML` to `Export selected as TXT/CSV/HTML`.
2. **File > Export** — a submenu with **CSV**, **TXT**, and **HTML**. These labels are static, but the command still behaves the same way: if rows are selected, only the selection is exported.
3. **Selection bulk bar** — when at least one row is selected, a bar above the list shows **Copy**, **Export ▾**, **Bookmark**, and **Clear selection**. The **Export ▾** button exports the selected rows and has the same format menu.

| Entry point | Visible when | What it exports |
|---|---|---|
| Toolbar **Export ▾ / Export selected ▾** | Always | Selection if rows are selected, otherwise all currently filtered rows |
| **File > Export** submenu | Always | Same rule: selection first, otherwise all filtered rows |
| Bulk bar **Export ▾** | At least one row selected | The selected rows only |

Because the toolbar and **File > Export** follow the same rule, there is no way to export "all filtered rows" while rows are still selected. Clear the selection first with **Clear selection** in the bulk bar (or Ctrl+click rows to deselect them) if you want the full filtered view.

## What gets exported

- **With a row selection:** only the selected entries, sorted into global chronological order. The metadata header says `selected`.
- **Without a selection:** every entry that currently passes the active filters — text filter, level filter, hidden sources, and time ranges — across all visible sources. Source focus only dims other rows and does not exclude them. The metadata header says `filtered`.
- **Not affected:** the row currently highlighted or the scroll position. Filtered-out entries and entries from hidden sources are not exported.
- **Not included:** performance logs, highlights, bookmarks, or analysis findings.

### Save dialog and overwrite behavior

1. Choose a format from any export menu.
2. A standard Windows **Save** dialog opens with a default name like `export_20260803_120000.csv` (or `.txt` / `.html`) and a format-appropriate filter (`CSV|*.csv`, `Text|*.txt`, `HTML|*.html`, plus **All files**).
3. If you pick an existing file, Windows asks whether to overwrite it. Confirming replaces the file completely; export always creates a new file and never appends to an existing one.
4. While writing, the status bar shows `Exporting N entries…`. On success the status and a notification read `Exported N entries to <file name>`. On failure (for example, the file is locked) an error notification `Export failed: <reason>` stays until dismissed.

Files are written as **UTF-8 without a byte-order mark**. Export streams entries directly to disk, so exporting millions of filtered rows does not load them all into memory.

## Format details

All three formats use these columns: **Timestamp** (`yyyy-MM-dd HH:mm:ss`, local time, seconds precision), **Level** (`Critical`, `Error`, `Warning`, `Info`, `Debug`, `Trace`, or `Unknown`), **Category**, **Source** (file name only), and **Message**.

> **Note:** The export timestamp format stops at whole seconds even though the list shows milliseconds. If you need millisecond precision, the Raw Line column is not part of exports either — copy the raw line from the detail panel instead.

### Metadata header

Every export from the UI starts with the same header, adapted to the format:

- `Exported` — date and time of the export (`yyyy-MM-dd HH:mm:ss`)
- `Filter` — the filter text, or `(none)`
- `Severity` — `All` or the active severity summary such as `Severity: Errors+`, `Severity: Warnings+`, `Severity: Info+`, or `Severity: Custom`
- `Time range` — `All`, a `time: HH:mm:ss–HH:mm:ss` range, or `time: N ranges`
- `Focus` — included only when a source is focused; shows the focused source's display name
- `Sources` — comma-separated display names of the currently visible sources, or `(none)`
- `Entries` — for example `1,234 filtered of 74,519 shown, 74,519 total` or `12 selected of 74,519 shown, 74,519 total`

### CSV

- The metadata header comes first as lines starting with `# `, followed by the column header `Timestamp,Level,Category,Source,Message`, then one row per entry.
- Fields containing a comma, double quote, or line break are wrapped in double quotes, and embedded quotes are doubled.
- **Formula neutralization:** every cell that starts with `=`, `+`, `-`, `@`, a tab, or a line break — or starts with whitespace followed by `=`, `+`, `-`, or `@` — gets an apostrophe (`'`) prepended. This prevents spreadsheet programs from treating log text as a formula or a DDE command when the file is opened. For example, a message `=SUM(A1:A5)` is written as `'=SUM(A1:A5)`, and a message beginning with a dash bullet such as `- retry failed` is written with a leading apostrophe as well. If the cell also needs CSV quoting (because it contains a comma, quote, or newline), the apostrophe sits inside the quotes.
- Because the metadata lines start with `#`, spreadsheet programs do not automatically treat them as comments. Delete them or import with `#` as a comment prefix if you want a pure data table.

Example:

```csv
# LumeLite Export
# Exported: 2026-08-03 12:00:00
# Filter: timeout
# Severity: All
# Time range: All
# Sources: sample-app-universal.log, sample-service-jsonlines.json
# Entries: 2 filtered of 74,519 shown, 74,519 total
Timestamp,Level,Category,Source,Message
2026-08-03 08:01:01,Error,Worker,sample-app-universal.log,Connection to backend refused after 3 retries
2026-08-03 08:01:01,Error,Scheduler,sample-service-jsonlines.json,Scheduled job failed: timeout after 74s
```

### TXT

- Metadata header as `# Label: Value` lines, then one blank line.
- Each entry is a fixed-width text line: timestamp (or 19 spaces when the entry has no timestamp), two spaces, the level padded to 8 characters, two spaces, the category padded to 20 characters or truncated at 20 characters, two spaces, and the unmodified message.
- No escaping is applied and long categories are cut off at 20 characters; the format is meant for reading and pasting into chat or tickets, not for round-tripping.

### HTML

- A complete standalone HTML page with a title `LumeLite Export`, inline dark CSS, no external files, and a metadata block at the top.
- The entries appear in a table with the same five columns. All metadata labels and values, timestamps, categories, source names, and messages are HTML-encoded, so angle brackets and markup in log text are displayed literally and cannot break the page.
- Levels are colored with CSS classes (`CRITICAL`, `ERROR`, `WARNING`, `INFO`, `DEBUG`, `TRACE`), and messages wrap with `pre-wrap` up to 800 px width so long lines stay readable in a browser.
- The page uses its own dark styling regardless of the app theme, which makes it convenient to attach to a ticket or open from a file share.

## Choosing a format

```mermaid
flowchart TD
    A["Pick Export from toolbar, File menu, or selection bar"] --> B{"Any rows selected?"}
    B -->|Yes| C["Only selected rows are exported"]
    B -->|No| D["All currently filtered rows are exported"]
    C --> E{"How will you read the file?"}
    D --> E
    E -->|Spreadsheet or data analysis| F["CSV"]
    E -->|Reading, pasting, or plain-text archive| G["TXT"]
    E -->|Shareable report in a browser| H["HTML"]
```

| Use case | Best format | Why |
|---|---|---|
| Open in Excel, filter and pivot, join with other data | **CSV** | Explicit columns and header; formula neutralization protects against spreadsheet injection. Remember to skip or remove the `#` header lines |
| Paste evidence into a ticket, chat, or email | **TXT** | Compact monospaced layout, readable without tools; watch the 20-character category cut-off |
| Attach a report that should look the same on any machine | **HTML** | Self-contained page with encoded content, colored levels, metadata block, and no external assets |
| Export exactly the rows you highlighted | Any (select rows first) | Selection wins over the filter and is exported chronologically |

## Practical steps

1. Optional: narrow the list with the filter box, level filter, hidden sources, or timeline time filter; see [Filter-and-Search](Filter-and-Search).
2. Optional: select specific rows with Ctrl/Shift+click if you want only those. The bulk bar appears; the toolbar button now reads **Export selected**.
3. Click **Export ▾** (or use **File > Export**) and choose **TXT**, **CSV**, or **HTML**.
4. Confirm or change the file name in the save dialog and confirm the overwrite prompt if needed.
5. Check the success notification and open the exported file. For CSV, remember the metadata lines at the top and the possible leading apostrophe in formula-like cells.

Related pages: [Details-and-Neighbors](Details-and-Neighbors), [Filter-and-Search](Filter-and-Search), [Security-and-Privacy](Security-and-Privacy).
