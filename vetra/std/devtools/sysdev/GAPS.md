# devtools_sysdev: status of the document sections

`done`, `subset`, `blocked`. Rigorous pass done (tests/stdlib/devtools rigorous_*): seeded differential tests against an independent oracle (zlib, hashing formula, CSS specificity, source map VLQ, Kahn order, optimal string alignment), edge corpora, mutation_check.sh. Still open: reference tool comparison and the blocked sections. Known subset: tui_wcwidth is a range table and misses most of the wide characters of the Unicode tables (for example everything above U+2FFFF).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 7 SysdevError | done | codes 10560 .. 10579 |
| 3.2 lockdep | subset | order cycle check, 32 locks |
| 3.1 page table auditor | subset | W^X rule on one entry, index split |
| 2 daemon tools, 3.1 qemu runner and uki packer, 4 engine tools, 5 drivers | blocked | needs OS, sockets, images; stubs |
