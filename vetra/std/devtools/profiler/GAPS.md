# profiler: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `allocation_profile` (converted from memray)

Statuses: `built`, `subset`, `stub`, `out-of-scope`. Small gate: `tests/stdlib/allocation_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `Tracker` (context manager), `memray.Tracker.__enter__`/`__exit__` | stub | `allocation_profile_tracker_start`/`stop`; allocator hooks |
| `Tracker(file_name, native_traces, memory_interval_ms, follow_fork, trace_python_allocators)` options | stub | runtime options |
| `memray.FileReader`, `get_allocation_records`, `get_high_watermark_allocation_records` | stub | `allocation_profile_read_allocations`; high water mark arithmetic is built |
| `memray.FileReader.get_leaked_allocation_records`, `get_temporary_allocation_records` | stub | needs address matching over records |
| `memray.AllocationRecord`, `Metadata`, `AllocatorType` | out-of-scope | record classes; fields are plain arrays |
| `memray.dump_all_records` | stub | file output |
| high water mark of live bytes | built | `allocation_profile_high_water` |
| varint / zigzag record encoding | subset | `allocation_profile_varint_put/get`, `memray_zigzag_*`; file header and section layout not built |
| size histogram bucket (`stats`) | built | `allocation_profile_size_bucket` |
| `memray run`, `-o`, `--live`, `--native`, `--follow-fork`, `--trace-python-allocators`, `--aggregate`, `--force` | stub | `allocation_profile_run_script`, `allocation_profile_live_serve` |
| `memray attach` | stub | `allocation_profile_attach`, needs debugger injection |
| `memray flamegraph`, `--leaks`, `--temporary-allocations`, `--temporal` | stub | `allocation_profile_flamegraph`, HTML output |
| `memray table`, `tree`, `summary`, `stats`, `transform` | stub | reporters |
| `memray live`, `--port`, `--live-remote` | stub | network TUI |
| `memray.pytest_plugin`, `--memray`, `limit_memory`, `limit_leaks` | out-of-scope | pytest integration |
| `memray` IPython magic | out-of-scope | notebook front end |

## Part `allocation_timing` (converted from tracemalloc and timeit)

Status values: `built`, `subset`, `stub`, `out-of-scope`. Tests: `tests/stdlib/allocation_timing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `tracemalloc.start(nframe)`, `stop()`, `is_tracing()`, `get_traceback_limit()` | stub | allocator hooks |
| `tracemalloc.get_traced_memory()`, `reset_peak()`, `get_tracemalloc_memory()`, `clear_traces()` | stub | allocator counters (`ERR_..._NOT_TRACING`) |
| `tracemalloc.take_snapshot()`, `get_object_traceback(obj)` | stub | needs traces |
| `Snapshot.statistics`, `compare_to`, `dump`, `load`, `filter_traces` | stub | `tracemalloc_snapshot_*` |
| `Statistic`, `StatisticDiff`, `Trace`, `Traceback`, `Frame` classes | out-of-scope | object model |
| `Filter(inclusive, filename_pattern, lineno, all_frames, domain)` | subset | filename pattern match only (`timing_text_glob_match`, `*` and `?`) |
| `DomainFilter` | out-of-scope | needs traces |
| size text `_format_size` | built | `timing_text_format_size`, exact half-even rounding |
| statistics diff text `+1.5 KiB` | built | `timing_text_format_size_diff` |
| `PYTHONTRACEMALLOC`, `-X tracemalloc` | out-of-scope | interpreter start options |
| `timeit.timeit`, `repeat`, `Timer.timeit`, `Timer.repeat` | stub | executes code |
| `Timer.autorange` | subset | count sequence 1 2 5 10 .. and the 0.2 s stop rule built; the loop itself is a stub |
| `default_timer` (`perf_counter`) | stub | `ERR_..._NO_CLOCK`; the clock is a platform service |
| `Timer(stmt, setup, timer, globals)`, `print_exc` | out-of-scope | callables, strings as code |
| command line `python -m timeit` (`-n -r -u -s -p -v -h`) | stub | `timed_run_main` |
| result unit choice and `%.3g` text | subset | `timed_run_pick_unit`, `timed_run_format_time`; `1e+03` form not produced |
| `-u` unit option, `--precision` | out-of-scope | fixed three digits, caller chooses unit |

## Part `call_count` (converted from cProfile, profile and pstats)

Covers `cProfile`, `profile` and `pstats`. Statuses: `built`, `subset`, `stub`, `out-of-scope`. Small gate: `tests/stdlib/call_count_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `cProfile.Profile`, `profile.Profile` | stub | profile hook |
| `Profile.enable`, `disable` | stub | `call_count_enable`, `call_count_disable` |
| `Profile.run`, `runctx`, `runcall` | stub | `call_count_run`, `call_count_runcall` |
| `Profile.create_stats`, `snapshot_stats` | stub | `call_count_create_stats` |
| `Profile.dump_stats`, `print_stats` | stub | `call_count_dump_stats`, `call_count_print_stats` |
| `profile.Profile.calibrate`, `bias` | stub | `call_count_calibrate` |
| `cProfile.run`, `runctx`, `main`, `-o`, `-s`, `-m` | stub | `call_count_run`, `call_count_main` |
| `pstats.Stats` (constructor, `add`, `dump_stats`) | stub | `call_count_load_stats`, `call_count_stats_add` |
| `Stats.strip_dirs` | stub | `call_count_strip_dirs`, string rewriting |
| `Stats.sort_stats`, `pstats.SortKey` | built | `call_count_sort_key`, `CPROFILE_SORT_*` |
| legacy sort names and prefix match | built | `call_count_sort_try`, ambiguous and unknown codes |
| `Stats.reverse_order` | out-of-scope | list reversal by the caller |
| `Stats.print_stats`, `print_callers`, `print_callees` | stub | text tables; `cprof_print_*` |
| `Stats.get_stats_profile`, `FunctionProfile`, `StatsProfile` | out-of-scope | records, caller arrays |
| `ncalls` column (`total/primitive`) | built | `call_count_format_ncalls` |
| primitive and recursive call counts | built | `call_count_recursion_counts` |
| `percall` columns | built | `call_count_percall` |
| `tottime`, `cumtime` accumulation | out-of-scope | `core/profiling_inspection` tracer |
| marshal stats file format | out-of-scope | `marshal` dump of the stats dictionary |
| `pstats` interactive browser (`python -m pstats`) | out-of-scope | `cmd.Cmd` shell |
| `timer` argument, `timeunit`, `subcalls`, `builtins` | stub | profile hook options |

## Part `call_tree` (converted from pyinstrument)

Statuses: `built`, `subset`, `stub`, `out-of-scope`. Small gate: `tests/stdlib/call_tree_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `Profiler(interval, async_mode, use_timing_thread)` | stub | `call_tree_start`; sampler thread and `setstatprofile` hook |
| `Profiler.start`, `stop`, `reset`, `is_running`, `last_session` | stub | runtime state |
| `Profiler.__enter__` / `__exit__`, `profile` decorator | stub | context manager |
| `Profiler.output_text`, `output_html`, `output`, `open_in_browser`, `write_html`, `print` | stub | renderers need strings, files |
| `renderers.ConsoleRenderer` (`unicode`, `color`, `show_all`, `timeline`, `short_mode`) | stub | ANSI text output |
| `renderers.HTMLRenderer`, `JSONRenderer`, `SpeedscopeRenderer`, `PstatsRenderer`, `JSRenderer` | stub | file formats |
| `processors.remove_importlib`, `remove_irrelevant_nodes`, `group_library_frames_processor`, `merge_consecutive_self_time`, `aggregate_repeated_calls`, `remove_first_pyinstrument_frames_processor` | subset | only the threshold test `call_tree_should_hide` is built |
| `filter_threshold` (default 0.01) | built | `CALL_TREE_DEFAULT_FILTER_PERMILLE`, `call_tree_should_hide` |
| default `interval` (0.001 s) | built | `CALL_TREE_DEFAULT_INTERVAL_NS`, `call_tree_sample_count` |
| `Frame`, `FrameGroup`, `Session` | subset | `call_tree_percent_x100`, `call_tree_self_time` for the time columns |
| `Frame.self_time`, `time`, `total_self_time` | built | `call_tree_self_time` |
| `pyinstrument` command, `-r`, `-o`, `-m`, `-c`, `--show-all`, `--timeline`, `--interval`, `--from-path`, `--load` | stub | `call_tree_run_script` |
| `--async-mode`, `--use-timing-thread`, `--unicode`, `--color`, `--hide`, `--show`, `--show-regex`, `--hide-regex`, `--flat` | stub | renderer options |
| `pyinstrument.magic` (`%%pyinstrument`) | out-of-scope | notebook front end |
| `pyinstrument.middleware`, Django/Flask/FastAPI hooks | out-of-scope | web frameworks |

## Part `line_cost` (converted from line_profiler)

Statuses: `built`, `subset`, `stub`, `out-of-scope`. Small gate: `tests/stdlib/line_cost_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `LineProfiler.add_function` | stub | `line_cost_add_function` |
| `LineProfiler.enable`, `disable`, `enable_by_count`, `disable_by_count` | stub | trace hook |
| `LineProfiler.__call__`, `wrap_function`, `wrap_generator`, `wrap_coroutine` | out-of-scope | decorator wrapping |
| `LineProfiler.run`, `runctx`, `runcall` | stub | `line_cost_run` |
| `LineProfiler.print_stats`, `get_stats`, `dump_stats` | stub | `line_cost_print_stats`, `line_cost_dump_stats` |
| `LineStats` (`timings`, `unit`) | subset | time arithmetic built, record is caller arrays |
| `show_func`, `show_text`, `load_stats` | stub | `line_cost_load_stats`, text rendering |
| timer unit conversion | built | `line_cost_ticks_to_ns`, `LINE_COST_DEFAULT_UNIT_NS` |
| `% Time` column | built | `line_cost_percent_permille` |
| `Per Hit` column | built | `line_cost_per_hit` |
| `Hits`, `Time` aggregation across runs | built | `line_cost_merge` |
| hottest line, total time | built | `line_cost_hottest_line`, `line_cost_total_time` |
| `kernprof` command | stub | `line_cost_runner_main` |
| `kernprof -l`, `-v`, `-o`, `-z`, `-b`, `-p`, `-s`, `-c`, `-r`, `-i`, `-q` | stub | runner options |
| `@profile` builtin injection, `LINE_PROFILE=1`, `profile` explicit profiler | stub | start-up hooks |
| `line_profiler.autoprofile`, `--prof-mod`, `--prof-imports` | out-of-scope | AST rewriting of the target |
| `pyproject.toml` `[tool.line_profiler]` | out-of-scope | TOML config file |
| `%lprun`, `%%lprun_all`, `load_ext line_profiler` | out-of-scope | notebook front end |

## Part `line_resource` (converted from scalene)

Statuses: `built` (real logic, tested), `subset` (real logic for part of the behaviour), `stub` (registered not-implemented status), `out-of-scope` (no Vetra equivalent wanted). Small gate: `tests/stdlib/line_resource_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| CPU split python / native / system | built | `line_resource_time_split`, permille |
| memory sampling threshold (malloc window) | built | `line_resource_growth_trigger` |
| python fraction of allocations | built | `line_resource_interpreter_fraction` |
| leak probability and threshold | subset | `line_resource_leak_probability`, `line_resource_is_leak`; no per-line velocity |
| copy volume rate | built | `line_resource_copy_rate` |
| `scalene_profiler.start` / `stop` | stub | signals, interposed allocator |
| `scalene_profiler.enable_profiling` | stub | context manager, needs start/stop |
| `Scalene.main`, `scalene` command | stub | script runner |
| `--cpu` `--cpu-only` `--gpu` `--memory` `--stacks` | stub | collection switches of the runtime |
| `--profile-all` `--profile-only` `--profile-exclude` `--profile-system-libraries` `--reduced-profile` | stub | file filters need strings as values |
| `--html` `--json` `--cli` `--web` `--viewer` `--no-browser` `--outfile` `--column-width` | stub | renderers need strings and files |
| `--cpu-percent-threshold` `--cpu-sampling-rate` `--malloc-threshold` | subset | threshold values feed the built functions; parsing is a stub |
| `--use-virtual-time` `--pid` `--ipython` `--memory-leak-detector` `--off` `--on` | stub | runtime switches |
| `--version` `--help` | out-of-scope | handled by the CLI library |
| GPU utilisation counters (NVIDIA, Apple) | stub | `line_resource_gpu_sample`, vendor libraries |
| LLM optimisation suggestions (`--allow-llm`) | out-of-scope | network service, not a profiler function |
| IPython magics `%scrun`, `%%scalene` | out-of-scope | notebook front end |

## Part `memory_line` (converted from memory_profiler)

Legacy library. Statuses: `built`, `subset`, `stub`, `out-of-scope`. Small gate: `tests/stdlib/memory_line_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `memory_usage` (`proc`, `interval`, `timeout`, `timestamps`, `include_children`, `multiprocess`, `max_usage`, `retval`, `stream`, `backend`) | stub | `memory_line_memory_usage`, process reads |
| `profile` decorator (`precision`, `stream`, `backend`) | stub | `memory_line_profile_function` |
| `LineProfiler`, `LineProfiler.add_function`, `enable`, `disable`, `__call__` | stub | trace hook |
| `show_results` | stub | `memory_line_show_results`, text table |
| `choose_backend`, backends `psutil`, `psutil_pss`, `psutil_uss`, `posix`, `tracemalloc` | stub | `memory_line_choose_backend` |
| `MemTimer`, `_get_memory`, `_get_child_memory` | stub | sampler process |
| `TimeStamper`, `timestamp` decorator | stub | `mprof` timing |
| `CodeMap`, `LineProfiler.code_map` | out-of-scope | record store; `core/profiling_inspection` |
| `memory_profiler.exec_with_profiler`, `run`, `run_module_with_profiler` | stub | `memory_line_run` |
| `%mprun`, `%memit`, `load_ext memory_profiler` | out-of-scope | notebook front end |
| `mprof run`, `--interval`, `--multiprocess`, `--include-children`, `--timestamp`, `--backend`, `--python` | stub | `memory_line_run` |
| `mprof plot`, `--output`, `--flame`, `--slope`, `--title`, `--window` | stub | `memory_line_plot`, graphics |
| `mprof list`, `clean`, `rm` | stub | `memory_line_list`, `memory_line_clean`, file listing |
| `Increment` column | built | `memory_line_increment` |
| `Mem usage` text, `%6.1f MiB` | subset | `memory_line_format_mib`, no width padding |
| peak of a series (`max_usage`) | built | `memory_line_peak` |
| `VmRSS` of `/proc/PID/status` | built | `memory_line_parse_vmrss` |
| `statm` pages to KiB (posix backend) | built | `memory_line_pages_to_kib` |
| `.dat` mprofile files (`MEM`, `FUNC`, `CHLD`, `CMDLINE` lines) | out-of-scope | floats, files |

## Part `stack_sampler` (converted from py-spy)

py-spy is a Rust command line tool; its public surface is the three subcommands and their options. Statuses: `built`, `subset`, `stub`, `out-of-scope`. Small gate: `tests/stdlib/stack_sampler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `py-spy record` | stub | `stack_sampler_record`, needs ptrace |
| `py-spy top` | stub | `stack_sampler_top`, terminal |
| `py-spy dump` | stub | `stack_sampler_dump` |
| `--pid`, `-p` | stub | process id argument; target access is a stub |
| `--rate`, `-r` (default 100) | built | `stack_sampler_interval_ns`, `STACK_SAMPLER_DEFAULT_RATE_HZ` |
| `--duration`, `-d` | stub | run control |
| `--format`, `-f` (flamegraph, speedscope, raw, chrometrace) | stub | `py_spy_render_*` |
| `--output`, `-o` | stub | file output |
| `--native`, `-n` | stub | `stack_sampler_native_unwind` |
| `--gil`, `-g` | stub | needs thread state reads |
| `--idle`, `-i` | stub | thread activity |
| `--threads`, `-t`, `--subprocesses`, `-s` | stub | process tree walk |
| `--nonblocking` | stub | process suspend control |
| `--full-filenames`, `--locals`, `-l`, `--json` | stub | dump options |
| `--function`, `--no-line-numbers` | stub | aggregation options |
| `--hideprocess`, `--capture`, `--pythonpath` | stub | output options |
| `/proc/PID/maps` parsing | built | `stack_sampler_parse_maps_line` |
| interpreter version detection | built | `stack_sampler_parse_version`, `stack_sampler_version_supported` |
| line number from the line table (before 3.10) | subset | `stack_sampler_line_table_line`; the 3.10 and newer table forms are not built |
| `process_vm_readv`, `ptrace` memory reads | stub | `stack_sampler_read_process_memory`, system calls |
| interpreter state search (`_PyRuntime`, symbols) | stub | `stack_sampler_find_interpreter_state`, ELF reading |
| Windows and macOS targets | out-of-scope | other process APIs |
| docker / `--cap-add SYS_PTRACE` notes | out-of-scope | deployment advice |
