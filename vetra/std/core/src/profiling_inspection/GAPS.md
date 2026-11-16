# Profiling and inspection module: status per section of std-profiling-and-inspection-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 update versus new | informative | |
| 2 sampling, tracing, instrumentation | subset | `CallTracer` calling context tree with calls, wall, CPU, self times; sampler itself is runtime work |
| 3 time domains | subset | wall, CPU (second clock) and idle (difference); GPU and off-CPU waits blocked |
| 4 line level attribution | subset | table keyed by (file, line), ranking, text; collecting lines needs the debug line table |
| 5 native code and GPU time | blocked | frame classes and CUPTI need the runtime |
| 6 attach, live views | blocked | needs a debug right on another process (`ERR_PROFI_ATTACH_*` declared only) |
| 7 memory tracebacks, peaks, budgets | subset | snapshots, diffs, peak site, budget check over `AllocProf` sites; no stack tracebacks |
| 8 export and import | subset | folded import and export, speedscope, pprof bytes; callgrind, Perfetto, OTLP, HTML flame graph are `ERR_PROFI_EXPORT_UNSUPPORTED`; speedscope and pprof import not built |
| 9 quick helpers | subset | integer median timing, ratio permille, budget; no closure based `timeit` |
| 10 instruction simulation | blocked | design only |
| 11 overhead budgets | subset | scripted clock keeps tests deterministic |
| 13 errors | done | codes declared, used where reachable |

Tests still needed (final pass): tracer under recursion and table overflow, folded round trip property, importer hostile lines, line ranking ties, snapshot mismatch cases, clock going backwards.
