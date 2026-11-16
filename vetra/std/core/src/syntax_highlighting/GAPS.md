# Syntax highlighting module: status of std-syntax-highlighting-library.md

Status words: done, subset, blocked-by-rung, not built. Rungs: floats (2f), payload enums and lists, traits and classes (3a, 5), async and TTY probing (8).

| Section | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 1, 3 | scope, two layer model | informative | the layer two merge is not built (needs the resolver) |
| 2.1 | token classes | done | 22 classes and colour keys |
| 2.2, 2.3 | scopes, style and theme | subset | no scope strings; theme with colours, italic and underline masks |
| 4 | layer one classification | subset | tokens to classes, declaration names after `$fn:`, `$struct:`, `$enum:`, primitive types, SCREAMING names, dunders, `@name`, escapes split; no docstrings, f-strings, tier and state tables, legacy spelling flags |
| 5 | incremental | not built | |
| 6 | compiler semantic tokens | blocked-by-rung | compiler side |
| 7.2, 7.3 | LSP encoding, delta | done | UTF-8 byte positions only (no UTF-16 or UTF-32 conversion) |
| 7.1, 7.4, 7.5 | protocol surface, editors, generated grammars | not built | |
| 8.1, 8.2 | colour policy, depth | subset | decision order and depth from given strings; no environment reading, no probing |
| 8.3 | SGR output and downgrade | subset | true colour, 256 (redmean in integers), 16 (hand tuned map), line end reset; no hyperlinks |
| 8.4, 8.5 | pager, options | not built | |
| 9 | renderers | subset | ANSI, HTML and style sheet; SVG, LaTeX not built |
| 10, 11 | custom lexers, REPL, TUI | not built | |
| 12 | contrast and themes | subset | WCAG in fixed point (error under one part in a thousand; rounded to hundredths), three built-in themes with the verified minima 4.77, 4.67, 7.17; no `adjust_lightness`, no theme tooling |
| 13 to 21 | summaries, exports, errors, parity, tests | not built | |

Floats are blocked: contrast, luminance and the 2.4 power use integer fixed point; the ratio is exposed in hundredths, not as `f64`.

Rigorous tests needed later: contrast against a reference over a generated colour grid, the three theme minima over all classes and backgrounds, palette quantisation against a reference, SGR byte exactness per depth, NO_COLOR and force order matrix, HTML escaping, LSP encode and decode round trips and delta apply properties, multi-line spans, classification of every lexical form.
