# testing_bench engine: status

Rigorous tests: written (tests/engines/testing_bench/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1.2 attributes | subset | the seven attributes recognised, arguments mostly not parsed (tags, serial group, skip_if condition); a bad attribute answers 9201 (no attribute error in the band) |
| 1.6 selection | subset | substring name and tag filters; no regex, no module paths |
| 1 harness, isolation, fixtures, async tests | blocked | needs the compiler and routines; stubs answer ERR_TEST_NOT_IMPLEMENTED |
| 2 benchmarking | subset | integer min, max, mean, median and the regression percent gate; float64 mean, stddev, percentile, histogram and relative regression done (fstats part); no cycle counters |
| 3 fuzzing, 4 verify, 5 stmac tests, 6 race detection | blocked | stubs |
| 17 TestError | done | 9201..9216; 9219 used for not implemented (request a registry name) |
