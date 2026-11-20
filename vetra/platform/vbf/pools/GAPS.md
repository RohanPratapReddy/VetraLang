# vbf_pools: status against docs/platform/vbf/4-pools-types-and-symbol-tables.md

The document was consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| META (version, profile, optimisation, pointer width, endianness, language, entry) | done |
| IMPI import table (sorted, unique, ordinal deltas, dep-only, native identities) | done structurally; V4.05 (resolution against the imported module) skipped |
| TYPS rows: int, ptr, array, struct, void, never, fn, intptr; no duplicates, no forward references | done |
| TYPS float rows f16, bf16, f32, f64 | done (tag 2, kind byte) |
| TYPS rows of other tags (f80, f128, vectors, unions, recursive types) | blocked: refused with V5.04 or V5.06 |
| ENTY rows for local and imported functions, KEEP, EXT words | done |
| ENTY rows for globals and imported data (kinds 1, 9): flags, alignment, initializer, V7.02 and V7.03 rules | done |
| ENTY rows for variable sets and capability functions (kinds 2, 10) | blocked: refused with V7.11 |
| EXPT runs | done (maximal runs, V2-05) |
| CNST (int, float, dataaddr, zero, aggregate) and DATA sections, rules V6.01 to V6.10 | done (consts.vtra); `wideint` constants blocked (V6.01) |
| GRPH section | blocked: refused with V7.11 (no producer in the prototype) |
| 64 bit uids (feature UID64) | blocked |
| capacities (table sizes) | subset: fixed arrays, limits reported as V16.03 to V16.06; the format limits are larger |
| rigorous tests (every row with a mutated section, duplicate and ordering cases) | open |
