# devtools_tui: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, edge corpora, comparison with reference tools, property tests.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 12 TuiError | done | codes 10620 .. 10634 |
| 3.1 wcwidth | subset | range table, no grapheme clusters |
| 3.3 diff algorithm | subset | changed cell count only |
| 4.1 braille canvas | subset | dot bit and code point |
| 5.1 layout solver | subset | length, percentage, min, fill; no ratio, max, flex, spacing |
| 1, 2, 7, 8 session, input parser, runtime, vt | blocked | needs termios, async; stubs |
| 6 widget suite | subset | `TuiWidget` trait with label, progress, rule and generic `tui_render_all[T: TuiWidget]` (widgets part, level eight); table, tree, input widgets and styled text blocked |
| 9 console, 10 snapshot tests, 19 curses layer | blocked | need styled text values, terminal |
