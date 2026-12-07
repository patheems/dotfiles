# File Imports (Excel, CSV)

Files are the least reliable source: every customer's export is slightly different.
Detect and validate instead of assuming.

## Template

- Publish a versioned import template (columns, types, formats, example rows) and
  accept a version marker so old templates can still be read or clearly rejected.
- Match columns by header name, not position; tolerate case, surrounding spaces, and
  known aliases. Report missing required columns up front, before reading rows.

## CSV pitfalls

- **Encoding**: accept UTF-8 with or without BOM; detect Windows-1252 (common from
  Dutch Excel exports) rather than producing mangled characters (ë, é, ï).
- **Delimiter**: Dutch-locale Excel writes `;`, not `,`. Detect from the header row.
- **Decimals and thousands**: `1.234,5` vs `1,234.5`. Decide per file, not per value.
- **Quotes and line breaks** inside fields: use a real CSV parser, never string splits.
- **Dates**: `dd-mm-yyyy` (Dutch), `yyyy-mm-dd`, and ambiguous `03/04/2026`. Require
  one documented format or detect per file; reject ambiguous values rather than guess.

## Excel pitfalls

- **Leading zeros lost**: personnel numbers, postcodes, and phone numbers stored as
  numbers. Read identifier columns as text and warn when a value looks truncated.
- **Dates as serial numbers**: Excel stores dates as day counts; convert explicitly and
  watch the 1900/1904 date systems.
- **Multiple sheets**: name the sheet to read in the template; don't take the first one
  blindly.
- **Merged cells, title rows, totals rows, hidden rows and columns**: locate the header
  row explicitly; ignore rows after a blank separator or a "Totaal" row only when the
  template says so.
- **Formulas**: read stored values, not formulas.

## Size and safety

- Set a maximum file size and row count; stream large files instead of loading them
  whole.
- Treat uploads as untrusted: check the real file type, not the extension.
- **Formula injection on export**: when writing data back to CSV/Excel, prefix cells
  starting with `=`, `+`, `-`, `@`, tab, or carriage return with a single quote so
  spreadsheet apps don't execute them.

## Error report for files

Reference the original row number as the user sees it in Excel (header = row 1), the
column header, the value, and the expected format. Offer the rejected rows back as a
downloadable file with an extra error column when the product supports downloads.
