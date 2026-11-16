# Profiling and inspection module: interfaces and conventions

Facade `../profiling_inspection.vtra`; import `$stdlib::profiling_inspection` together with `$stdlib::profiler` (its clock, spans, sample set, exporters and allocation profiler are reused). Units importing it are level 3 (the profiler clock).

Names use the prefix `profi_`. Status convention: `int64`, 0 success, otherwise the code (`PROFI_E_*`). Formats are the constants `PROFI_SPEEDSCOPE`, `PROFI_PPROF`, `PROFI_CALLGRIND`, `PROFI_CHROME`, `PROFI_COLLAPSED`, `PROFI_JSON`; time domains `PROFI_WALL`, `PROFI_CPU`, `PROFI_IDLE`.

Parts: `errors`; `tracer` (`CallTracer`, `profi_tracer_*`, `profi_node_self`, tree text, sample set conversion); `line` (`LineProfile`, `profi_line_*`); `memtrace` (`MemSnapshot`, `profi_mem_*`, budgets); `quick` (`profi_quick_*`, `profi_import_folded`, `profi_export`, `profi_self_table`).
