# Profiler module: status per section of std-profiler-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 architecture, `$default` prelude | informative | folder mirrors the parts |
| 2, 3 enums and structs | subset | session states, spans, counters, histogram, sample set; no PMU or GPU structs |
| 4 classes (profiler, leak, efficiency) | subset | `ProfSession`, `AllocProf` leak and peak data; no classes |
| 5 complexity estimation | subset (`fit`, level 8) | log log exponent `prof_estimate_exponent`, least squares `prof_linear_fit`; class labels and confidence not built |
| 6 leak, drift, efficiency analysis | subset | live block table and leak assertion; drift slope `prof_drift_slope` |
| 7 `$pl` pipelines | blocked | pipelines not in the language rung |
| 8 state machines | subset | session lifecycle IDLE, RUNNING, PAUSED, STOPPED (second start is `ERR_PROF_SESSION_ALREADY_ACTIVE`) |
| 9 convenience functions, 10 decorators | subset | `prof_timed_call[A, R]` over a clock closure; attributes blocked |
| 11A deep learning trace | blocked | tensors and GPU counters |
| 11B benchmark engine | subset | see profiling_inspection `quick` (median, min, max in integer ns) |
| 11C sampler, spans, allocation profiler | subset | data model, fold, exporters, allocation wrapper; the signal or timer sampler is runtime work |
| 11D PMU and GPU tables, 11E mathematics | blocked | hardware access and floats |
| 12 exports | subset | folded, speedscope, Chrome trace text, pprof bytes (not gzip: needs the compress module in a streaming pass, not wired) |
| 13 overhead and determinism | subset | scripted clock gives byte identical exports |
| 14 hooks bridge, 15 errors and parity | subset | codes declared; PMU, CUPTI codes unused |

Tests still needed (final pass): histogram bucket bounds property over all uint64 magnitudes, fold determinism with hostile names, pprof decode round trip with an independent protobuf reader, speedscope and Chrome JSON validity, allocation wrapper under failing allocators, native clock monotonicity under load.
