# vdk_status: status against docs/platform/vdk/13 and 15

| Part of the documents | Status |
| :--- | :--- |
| 13 section 3 component status | done as a table (19 rows) with counts; it is a snapshot of the document and drifts as products land |
| 13 section 7 language gates | done: sixteen rungs with first-cut and full-gate counts, cumulative sums checked against the document (4, 8, 37, 58, 62, 75, 86, 88, 119, 136, 157, 167) |
| 13 section 9 waves | done: nine waves, document total 167 |
| 13 section 9.1 module families of the platform products | open: not tabulated |
| 13 sections 10 to 13 test layers, doc census, traceability, tooling | open: owned by `tests/tools` |
| 15 section 6.1 conformance levels | done: D0 to D7 with the state met for D0 to D2 |
| 15 section 7 release checks | subset: ten checks with a coarse state; no check is executed |
| 15 section 9 pending conventions | done: R6-VDK-01 to R6-VDK-21 as a table |
| 15 sections 8 and 10 deprecation, source conflicts | open |

Rigorous tests needed later: status table against the repository (components marked implemented exist and pass their suites), gate counts against the rung table of the tests, a consistency check that every pending id of the documents appears in the table.

Typed forms (Result/Option/closures) of part of this module: `vdk_typed/GAPS.md`.
