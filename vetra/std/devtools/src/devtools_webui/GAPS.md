# devtools_webui: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, edge corpora, comparison with reference tools, property tests.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 11 WebuiError | done | codes 10640 .. 10659 |
| 4.1 specificity | subset | no functional pseudo-class arguments |
| 8.2 source map | subset | VLQ decoder only |
| 4.1 OKLCH, 6 contrast (WCAG, APCA) | blocked | needs floats; stub `webui_contrast_ratio` |
| 2, 3 signals, vdom, ssr, components | blocked | needs generics, closures, lists |
| 5 router, forms, i18n; 7 platform; 8.1 hmr | blocked | needs strings as values, sockets |
