# profiler: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `allocation_profile` (converted from memray)

Allocations are reported by the program. Checked by `tests/vdk/vlib_run/allocation_parts_test.vtra`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `Tracker`, capture file, `FileReader` | subset | own `MRAY` file of zigzag and LEB128 records |
| `flamegraph`, `table`, `tree`, `summary`, `stats`, `transform` | subset | at the high water mark or for leaks; flamegraph is a foldable HTML tree |
| temporary allocations | subset | freed by the very next record |
| zigzag, varint, high water mark, size bucket | built | `records.vtra` |
| `run`, `attach`, `live`, `serve`, native frames, Python allocator tracing | out-of-scope | need process injection and allocator hooks |

## Part `allocation_timing` (converted from tracemalloc and timeit)

The language has no allocator hook, so allocations are reported by the program. Checked by `tests/vdk/vlib_run/allocation_parts_test.vtra`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `start`, `stop`, `is_tracing`, traced memory, peak reset, clear, overhead, object traceback | built | over reported allocations (`memory_trace_alloc`/`free`) |
| `Snapshot.statistics`, `compare_to`, `dump`, `load` | subset | grouped by site text; own text format |
| size formatting, filename pattern match | built | `measure.vtra` |
| `Timer.timeit`, `repeat`, `autorange`, command line | subset | times runs of a program, not a statement |
| filters in snapshots, `Traceback` objects, automatic tracing | out-of-scope | need allocator and frame hooks |

## Part `call_count` (converted from cProfile, profile and pstats)

The language has no profile hook, so functions are marked explicitly (`call_count_enter` / `call_count_exit` on a `CallStats`). The table is checked against `pstats` by `tests/vdk/vlib_run/data/call_count_check.py`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `Profile`, `enable`, `disable`, collection | subset | explicit marks; no automatic hook |
| `tottime`, `cumtime`, `ncalls` (total/primitive), recursion | built | monotonic clock; cumulative time counts the outermost activation |
| `print_stats`, `sort_stats`, legacy sort names | built | `call_count_print_stats`, `call_count_sort_key` |
| `print_callers`, `print_callees` | subset | own text layout |
| `dump_stats`, `Stats(file)`, `Stats.add` | subset | own text file (`CALLSTATS 1`), not marshal; load adds |
| `strip_dirs` | built | names of the form `path/file:line(function)` |
| `calibrate`, `bias` | built | mean cost of an enter/exit pair |
| `python -m pstats file` | subset | `call_count_main("file [sortkey]")` prints the table; no interactive browser |
| `run`, `runctx`, `runcall`, `builtins`, `subcalls` options, `python -m cProfile script` | out-of-scope | need a profile hook and callables |

## Part `call_tree` (converted from pyinstrument)

The language has no profile hook or sampler thread, so functions are marked explicitly (`call_tree_enter` / `call_tree_exit` on a `CallTree`). Checked by `tests/vdk/vlib_run/data/call_tree_check.py`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `Profiler.start`, `stop`, sessions | subset | explicit marks instead of sampling |
| console text output | subset | tree with times, call counts, [self]; no colour, timeline or unicode options |
| HTML output | subset | self-contained foldable tree |
| speedscope JSON renderer | built | evented format, nanoseconds |
| flat statistics | built | calls, self, total per function |
| `filter_threshold` | built | permille argument of the renderers |
| percentages, self time, sample count arithmetic | built | `frames.vtra` |
| sampling mode, `interval`, async mode, processors, `open_in_browser`, `pyinstrument` command, Django/Flask hooks, `%%pyinstrument` | out-of-scope | need a profile hook, callables or a host application |

## Part `line_cost` (converted from line_profiler)

The language has no trace hook, so lines are marked explicitly (`line_cost_line` on a `LineProfile`). Checked by `tests/vdk/vlib_run/line_cost_test.vtra`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `LineProfiler.add_function`, `enable`, `disable` | built | explicit function registration |
| collection of line hits and times | subset | explicit marks; time to the next mark in the same function, callees included |
| `print_stats` table | built | line_profiler column layout, microseconds, source read from the file |
| `dump_stats`, `load_stats`, stats addition | subset | own text file (`LINESTATS 1`), not pickle |
| `kernprof -l -v` viewing | subset | `line_cost_runner_main(statsfile)` prints a dumped file |
| timer unit, `% Time`, `Per Hit`, merge, hottest line, total | built | `stats.vtra` |
| `run`, `runcall`, decorators, `kernprof` script runner, autoprofile, IPython magics, TOML config | out-of-scope | need a trace hook, callables or a host application |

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

Reads `/proc`. Line profiling uses explicit marks (the language has no trace hook). Checked by `tests/vdk/vlib_run/memory_line_test.vtra`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `memory_usage(pid)` | subset | one VmRSS reading per call; no children or timestamps options |
| `mprof run` | built | `memory_line_run(args, interval_ms, dat)`; own `.dat` in mprofile form |
| `mprof plot` | subset | ASCII chart, `memory_line_plot` |
| `mprof list`, `clean` | built | `mprofile_*.dat` in the current folder |
| `profile` decorator, `show_results` | subset | `memory_line_mark` / `memory_line_show_results`, memory_profiler column layout |
| `choose_backend` | subset | only `proc`/`posix` |
| Increment, MiB text, peak, VmRSS parse, pages to KiB | built | `usage.vtra` |
| `tracemalloc`/`psutil` backends, `include_children`, `multiprocess`, decorators, IPython magics, graphical plot | out-of-scope | need hooks, libraries or a display |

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
