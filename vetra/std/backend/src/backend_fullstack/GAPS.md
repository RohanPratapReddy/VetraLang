# backend_fullstack: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 app router segments | subset | bfs_segment_kind, routable, priority; no filesystem scan, no resolution algorithm |
| 2 conventions, metadata, i18n | blocked | needs records of strings, filesystem; stubs |
| 3 RSC Flight, server actions | blocked | needs async streams, crypto ids; stubs |
| 4 caches, ISR/PPR machine | subset | bfs_isr_next transition table; caches blocked |
| 5 middleware, assets | blocked | needs images, async; stubs |
| 6 pages router compat | blocked | stub |
