# profiler: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `allocation_profile` (converted from memray)

Part `allocation_profile` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


Reuse: the allocation profiler (`AllocProf`, leak and site statistics), the sample set and the flamegraph/folded exporters are `core/profiler`; memory snapshots and budgets are `core/profiling_inspection` (`profi_mem_*`). This module adds the capture record arithmetic (varint, zigzag, high water mark, size histogram) and imports those modules once the stubs are filled in.

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, MemrayError]` | status `int64` and out parameters |
| class `Tracker`, `FileReader`, `AllocationRecord` | `memray_*` functions and plain arrays of fields |
| address and size fields | `uint64` |

Functions: `allocation_profile_zigzag_encode`, `allocation_profile_zigzag_decode`, `allocation_profile_varint_put`, `allocation_profile_varint_get`, `allocation_profile_high_water`, `allocation_profile_size_bucket`; stubs `allocation_profile_tracker_start`, `allocation_profile_tracker_stop`, `allocation_profile_run_script`, `allocation_profile_read_allocations`, `allocation_profile_flamegraph`, `allocation_profile_table`, `allocation_profile_tree`, `allocation_profile_summary`, `allocation_profile_stats`, `allocation_profile_transform`, `allocation_profile_live_serve`, `allocation_profile_attach`.

## Part `allocation_timing` (converted from tracemalloc and timeit)

Part `allocation_timing` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `float` seconds from `timeit.default_timer()` | `uint64` nanoseconds | float support in the compiler |
| `Snapshot`, `Statistic`, `Trace`, `Traceback` objects | handles (`uint64`), stubs | objects |
| `Result[T, E]` | status `int64` + out parameters | generics |

Built: `timing_text_format_size`, `timing_text_format_size_signed`, `timing_text_format_size_diff`, `timing_text_div_round_even`, `timing_text_put`, `timing_text_put_dec`, `timed_run_autorange_number`, `timed_run_autorange_done`, `timed_run_pick_unit`, `timed_run_format_time`, `timing_text_glob_match`, constants `TIMED_RUN_AUTORANGE_LIMIT_NS`, `TT_UNIT_*`. Stubs: `tracemalloc_*` (14 names) and `timed_run_timer`, `timed_run_repeat`, `timed_run_autorange`, `timed_run_default_timer`, `timed_run_main`.

## Part `call_count` (converted from cProfile, profile and pstats)

Part `call_count` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


Reuse: the call tracer (`CallTracer`, `profi_tracer_*`, node self time, tree text) and the call tree exporters are `core/profiling_inspection` and `core/profiler` (`prof_start/stop`, `prof_export_pprof`, clock); this module adds the `pstats` column and sort key rules and imports those modules once the stubs are filled in.

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `f64` seconds | integer nanoseconds |
| `Result[T, CProfileError]` | status `int64` and out parameters |
| class `Profile`, `Stats`, enum `SortKey` | `cprof_*` functions, `CPROFILE_SORT_*` constants |

Functions: `call_count_sort_try`, `call_count_sort_key`, `call_count_put_u64`, `call_count_format_ncalls`, `call_count_recursion_counts`, `call_count_percall`; stubs `call_count_enable`, `call_count_disable`, `call_count_run`, `call_count_runcall`, `call_count_create_stats`, `call_count_dump_stats`, `call_count_load_stats`, `call_count_print_stats`, `call_count_print_callers`, `call_count_print_callees`, `call_count_stats_add`, `call_count_strip_dirs`, `call_count_calibrate`, `call_count_main`.

## Part `call_tree` (converted from pyinstrument)

Part `call_tree` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


Reuse: the statistical sampler, the sample set with frame interning, the call tree and the speedscope/folded/pprof/chrome exporters are `core/profiler` (`prof_sample_add`, `prof_ss_fold`, `prof_export_*`) and `core/profiling_inspection` (`profi_tracer_*`, `profi_node_self`, `profi_quick_*`). This module adds only the frame filter arithmetic and imports those modules when the stubs are filled in.

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `f64` seconds, ratios | integer nanoseconds, hundredths of a percent, permille |
| `Result[T, PyinstrumentError]` | status `int64` and out parameters |
| class `Profiler`, `Frame`, renderers | `pyi_*` and `pyinstrument_*` functions |

Functions: `call_tree_percent_x100`, `call_tree_should_hide`, `call_tree_sample_count`, `call_tree_self_time`; stubs `call_tree_start`, `call_tree_stop`, `call_tree_output_text`, `call_tree_output_html`, `call_tree_output_viewer_json`, `call_tree_output_statistics`, `call_tree_open_in_browser`, `call_tree_run_script`.

## Part `line_cost` (converted from line_profiler)

Part `line_cost` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


Reuse: the per line record store (`LineProfile`, `profi_line_*`) and the report table are `core/profiling_inspection`; the clock and spans are `core/profiler`. This module adds the timer unit and column arithmetic of the original report and imports those modules once the stubs are filled in.

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `f64` seconds and the timer unit | integer ticks, nanoseconds per tick, permille |
| `Result[T, LineProfilerError]` | status `int64` and out parameters |
| class `LineProfiler`, `LineStats` | `lprof_*` functions over caller arrays |

Functions: `line_cost_ticks_to_ns`, `line_cost_percent_permille`, `line_cost_per_hit`, `line_cost_merge`, `line_cost_hottest_line`, `line_cost_total_time`; stubs `line_cost_add_function`, `line_cost_enable`, `line_cost_disable`, `line_cost_run`, `line_cost_print_stats`, `line_cost_dump_stats`, `line_cost_load_stats`, `line_cost_runner_main`.

## Part `line_resource` (converted from scalene)

Part `line_resource` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


Reuse: the real sampler, sample set, folded/speedscope/pprof exporters, clock and allocation profiler are `core/profiler` (`$stdlib::profiler`: `prof_sample_add`, `prof_export_*`, `AllocProf`); the per line and memory snapshot parts are `core/profiling_inspection` (`profi_line_*`, `profi_mem_*`). This module adds only scalene's attribution arithmetic and imports those two modules when the stubs are filled in; nothing is duplicated.

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `f64` seconds, percentages | integer nanoseconds, permille |
| `Result[T, ScaleneError]` | status `int64` and out parameters |
| class `Scalene`, decorators, context managers | `scalene_*` functions; stubs for OS parts |

Functions: `line_resource_time_split`, `line_resource_growth_trigger`, `line_resource_interpreter_fraction`, `line_resource_leak_probability`, `line_resource_is_leak`, `line_resource_copy_rate`; stubs `line_resource_start`, `line_resource_stop`, `line_resource_run_script`, `line_resource_sample_cpu_signal`, `line_resource_gpu_sample`, `line_resource_render_html`, `line_resource_render_json`, `line_resource_optimize_with_llm`.

## Part `memory_line` (converted from memory_profiler)

Part `memory_line` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


Reuse: `profi_mem_*` (snapshots, budgets), `profi_line_*` (per line records) from `core/profiling_inspection`, `AllocProf` from `core/profiler`. Nothing is duplicated.

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `f64` MiB | integer KiB, one decimal MiB text |
| `Result[T, MemoryProfilerError]` | status `int64` and out parameters |
| `memory_usage`, decorators, `mprof` command | `mprof_*` stubs |

Functions: `memory_line_increment`, `memory_line_format_mib`, `memory_line_peak`, `memory_line_parse_vmrss`, `memory_line_pages_to_kib`; stubs `memory_line_memory_usage`, `memory_line_profile_function`, `memory_line_show_results`, `memory_line_run`, `memory_line_plot`, `memory_line_list`, `memory_line_clean`, `memory_line_choose_backend`.

## Part `stack_sampler` (converted from py-spy)

Part `stack_sampler` of the module `profiler`; all parts share the facade `vpi.vtra`. `$import: $sd::profiler;`  (`--root sd=<vetra>/std/devtools`).


Reuse: the folded stack, speedscope and flamegraph writers and the sample set are `core/profiler` (`prof_sample_add`, `prof_export_folded`, `prof_export_speedscope`); the live `top` table is `core/profiling_inspection` (`profi_self_table`). `process_vm_readv`, `ptrace` and the unwinder are the native part: not built, listed as stubs. This module adds the decoding of the target process (maps line, version, line table).

| Final spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, PySpyError]` | status `int64` and out parameters |
| `Pid`, `Address` (usize) | `uint64` |
| `PythonSpy`, `StackTrace`, `Frame` | records filled by the stubs; not defined here |

Functions: `stack_sampler_hexval`, `stack_sampler_parse_maps_line`, `stack_sampler_digits`, `stack_sampler_parse_version`, `stack_sampler_version_supported`, `stack_sampler_line_table_line`, `stack_sampler_interval_ns`; stubs `stack_sampler_record`, `stack_sampler_top`, `stack_sampler_dump`, `stack_sampler_read_process_memory`, `stack_sampler_find_interpreter_state`, `stack_sampler_native_unwind`, `stack_sampler_render_flamegraph`, `stack_sampler_render_viewer_json`.
