# devtools: status of the document sections

`done`, `subset`, `blocked`. Rigorous pass done (tests/stdlib/devtools rigorous_*): seeded differential tests against an independent oracle (zlib, hashing formula, CSS specificity, source map VLQ, Kahn order, optimal string alignment), edge corpora, mutation_check.sh. Still open: reference tool comparison and the blocked sections. Known subset: tui_wcwidth is a range table and misses most of the wide characters of the Unicode tables (for example everything above U+2FFFF).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 6 DevtoolsError | done | codes 10520 .. 10539 |
| 5 build graph | subset | topological order and cycle check, 32 nodes; content key is FNV-1a 64 not a cryptographic digest |
| 2.1 watcher debouncer | subset | quiet-period rule only |
| 2.1 watcher, diagnostics, SARIF, LSP | blocked | needs OS notify, JSON writers, strings as values; stubs |
| 2.2 telemetry bridge | blocked | needs sockets, rings of records; stub |
| 1 package manifest, 3 workbench state machine, 4 examples | blocked | needs $pkg and $stmac support |
