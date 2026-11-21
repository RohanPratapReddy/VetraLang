# devtools_webui: status of the document sections

`done`, `subset`, `blocked`. Rigorous pass done (tests/stdlib/devtools rigorous_*): seeded differential tests against an independent oracle (zlib, hashing formula, CSS specificity, source map VLQ, Kahn order, optimal string alignment), edge corpora, mutation_check.sh. Still open: reference tool comparison and the blocked sections. Known subset: tui_wcwidth is a range table and misses most of the wide characters of the Unicode tables (for example everything above U+2FFFF).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 11 WebuiError | done | codes 10640 .. 10659 |
| 4.1 specificity | subset | no functional pseudo-class arguments |
| 8.2 source map | subset | VLQ decoder only |
| 4.1 OKLCH, 6 contrast (WCAG, APCA) | blocked | needs floats; stub `webui_contrast_ratio` |
| 2, 3 signals, vdom, ssr, components | blocked | needs generics, closures, lists |
| 5 router, forms, i18n; 7 platform; 8.1 hmr | blocked | needs strings as values, sockets |
