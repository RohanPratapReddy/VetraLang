# profiler: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Marking a program automatically (`vprof`, `stdlib/devtools/instrument`)

`vprof calls|tree|lines|memory|resource program.vtra` inserts the marks below into a copy of the program, compiles it and runs it, so nothing is marked by hand. It is the counterpart of `python -m cProfile`, `pyinstrument`, `kernprof -l -v`, `mprof run` and `scalene`. Checked by `tests/vdk/vlib_run/data/vprof_check.py`. Limits: the instrumentation is in the source, so only the functions of the given file are marked (not those of imported files); a program that ends through an exit call loses the report; a return through `?` is not seen; at most 512 functions.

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
| `run`, `python -m cProfile script` | built | `vprof calls`; `-o name.stats` writes the statistics file |
| `runctx`, `runcall`, `builtins`, `subcalls` options | out-of-scope | need callables and an interpreter |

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
| `open_in_browser` | built | `call_tree_open_in_browser` (xdg-open); checked with a stand-in by `data/open_browser_check.py` |
| `pyinstrument` command | built | `vprof tree`; `-o` ending `.html` or `.json` picks the renderer |
| sampling mode, `interval`, async mode, processors, Django/Flask hooks, `%%pyinstrument` | out-of-scope | need a sampler thread, callables or a host application |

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
| `run`, `kernprof` script runner | built | `vprof lines`; `-o name.lprof` writes the statistics file |
| `runcall`, decorators, autoprofile, IPython magics, TOML config | out-of-scope | need callables or a host application |

## Part `line_resource` (converted from scalene)

Per line figures need explicit marks; a run program is sampled over time from `/proc`. Checked by `tests/vdk/vlib_run/line_resource_test.vtra`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| per line time, CPU time, memory growth and shrink | subset | explicit marks (`line_resource_mark`) |
| running a script under the profiler | subset | any program; user and system time and memory over time, no lines |
| GPU utilisation | subset | mean utilisation from `nvidia-smi`; not tested here (no GPU) |
| text, HTML, JSON reports | subset | own layout |
| time split, growth trigger, leak score, copy rate arithmetic | built | `core.vtra` |
| signal-based CPU sampling, Python/native split per line, copy volume collection, allocator interposition, LLM optimisation proposals | out-of-scope | need interpreter and allocator hooks or a model service |

`line_resource_gpu_sample` has been checked only against a stand-in `nvidia-smi` (`data/remote_paths_check.py`), never against a GPU.

## Part `memory_line` (converted from memory_profiler)

Reads `/proc`. Line profiling uses line marks (`vprof memory` inserts them; the language has no trace hook). Checked by `tests/vdk/vlib_run/memory_line_test.vtra`.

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

x86_64 Linux: ptrace stop. A CPython 3.14 process (with the GIL) shows its Python frames as `qualname (file:line)`; any other thread is unwound with the `.eh_frame` call frame tables, so no frame pointers are needed (frame pointer chain where there are no tables), and named from ELF symbols. Checked by `tests/vdk/vlib_run/data/stack_sampler_check.py` (C, `-O2`, no frame pointers) and `stack_sampler_python_check.py`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `dump`, `record`, `top` | subset | all threads of one process; record writes folded stacks |
| flamegraph, speedscope output | built | SVG and "sampled" profile |
| process memory reading | built | `/proc/PID/mem` |
| native unwinding | built | `.eh_frame`, else frame pointers |
| maps line, version, supported versions, line table, interval | built | `target.vtra` |
| CPython frame decoding | subset | 3.14 only, through `_Py_DebugOffsets`; free threaded builds and older versions show the native stack |
| `--native` (C and Python frames mixed), DWARF expressions in call frame tables | not built | a frame with an expression rule is walked by the frame pointer |
| `--subprocesses`, `--idle`, `--gil`, chrome trace output, interactive top screen, other architectures | not built | |

