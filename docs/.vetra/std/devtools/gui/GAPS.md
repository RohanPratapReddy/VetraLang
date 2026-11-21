# devtools_gui: status of the document sections

`done`, `subset`, `blocked`. Rigorous pass done (tests/stdlib/devtools rigorous_*): seeded differential tests against an independent oracle (zlib, hashing formula, CSS specificity, source map VLQ, Kahn order, optimal string alignment), edge corpora, mutation_check.sh. Still open: reference tool comparison and the blocked sections. Known subset: tui_wcwidth is a range table and misses most of the wide characters of the Unicode tables (for example everything above U+2FFFF).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 7 DevtoolsGuiError | done | codes 10600 .. 10619 |
| 2.1 layout debugger | subset | rect overlap |
| 6 overdraw auditor | subset | area ratio |
| 5.2 snapshots | subset | byte tolerance compare, no SSIM (floats) |
| 4 input | subset | duplicate chord check |
| 1 architectures, 3 shell, 5.1 inspector, a11y bridge | blocked | needs windowing, OS, closures; stubs |
