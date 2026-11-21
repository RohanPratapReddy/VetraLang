# unified_memory: status

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 to 3 plane, states, protocol | built | per extent (one tile), table driven |
| 4 granularity slabs | not built | rows are per extent |
| 5 eviction, compression | subset | victim choice and demotion order; no codec work |
| 6 views, 7 versions, 8 safety | built | zeroize is a state, not an async job; no encryption at rest |
