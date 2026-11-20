# STANDARD DEVTOOLS PROFILER LIBRARY ($std::devtools::profiler)

- **NOTE**: This specification defines **`$std::devtools::profiler`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.profiler" get .`. One facade `vetra/std/devtools/profiler/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`profiler/GAPS.md`, `profiler/INTERFACES.md`, `tests/stdlib/devtools_profiler`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `allocation_profile` | allocation recording and reports | `allocation_profile_` | memray | `allocation_profiler` |
| `allocation_timing` | allocation tracing and snippet timing | `allocation_timing_` | tracemalloc and timeit | `allocation_timing` |
| `call_count` | deterministic call count profile and statistics | `call_count_` | cProfile, profile and pstats | `call_count_profiler` |
| `call_tree` | statistical call tree profile | `call_tree_` | pyinstrument | `call_tree_profiler` |
| `line_cost` | per line time cost | `line_cost_` | line_profiler | `line_cost_profiler` |
| `line_resource` | per line CPU, memory and copy cost | `line_resource_` | scalene | `line_resource_profiler` |
| `memory_line` | per line memory usage | `memory_line_` | memory_profiler | `memory_line_profiler` |
| `stack_sampler` | out of process stack sampling | `stack_sampler_` | py-spy | `stack_sampler` |

---

## PART 1: ALLOCATION PROFILE (module part `allocation_profile`, converted from memray)

- **NOTE**: This specification defines **`$std::devtools::profiler`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.profiler" get .`). It is the reverse engineered conversion of the Python memory profiler `memray` (allocation tracker with native frames, capture files and reporters).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64` returns with registered `ERR_` codes, out parameters).
- **NOTE**: Allocation profiling, the sample set and flamegraph exporters exist in `$std::core::profiler`; memory snapshots and budgets in `$std::core::profiling_inspection`. This module imports them; it adds the capture record arithmetic.

#### Table of contents

1. Purpose and public surface
2. Architecture
3. Capture record format
4. Allocation analysis (high water mark, leaks, temporary allocations, histogram)
5. Command line interface
6. Internals: allocator hooks, native unwinding
7. Edge cases
8. Platform notes
9. Security notes
10. Converted design in Vetra
11. Real code (`vetra/std/devtools/profiler`)
12. Export declarations (`$export`)

---

### 1. PURPOSE AND PUBLIC SURFACE

Memray records every allocation of a Python program (and optionally of native code) into a binary capture file, then renders it. Python API: `memray.Tracker(file_name, *, native_traces=False, memory_interval_ms=10, follow_fork=False, trace_python_allocators=False, file_format=...)` as a context manager; `memray.FileReader(path)` with `get_allocation_records()`, `get_high_watermark_allocation_records(merge_threads=True)`, `get_leaked_allocation_records()`, `get_temporary_allocation_records(threshold)`, `metadata`, `get_memory_snapshots()`; `memray.AllocationRecord` (`tid`, `address`, `size`, `allocator`, `stack_id`, `n_allocations`, `stack_trace()`, `native_stack_trace()`); `memray.AllocatorType` (MALLOC, FREE, CALLOC, REALLOC, POSIX_MEMALIGN, ALIGNED_ALLOC, MEMALIGN, VALLOC, PVALLOC, MMAP, MUNMAP, PYMALLOC_MALLOC, PYMALLOC_CALLOC, PYMALLOC_REALLOC, PYMALLOC_FREE); `memray.dump_all_records`; `memray.Metadata`.

### 2. ARCHITECTURE

```
 target process                                         analysis
 +--------------------+  record stream  +-------------+   +-------------------------+
 | allocator hooks    | --------------> | writer      |-->| .bin capture file       |
 | (PLT patching)     |                 | background  |   +-----------+-------------+
 | python allocators  |                 | thread      |               v
 | RSS sampler        |                 +-------------+   FileReader -> reporters
 +--------------------+                                    flamegraph table tree summary stats transform live
```

Hooks patch the dynamic symbol tables (PLT/GOT) of every loaded object so `malloc`, `free`, `calloc`, `realloc`, `mmap`, `munmap` and friends call a recording shim; the shim writes into a thread-local buffer drained by a writer thread, so the program never blocks on file I/O.

### 3. CAPTURE RECORD FORMAT

The file starts with a header (magic `memray`, version, native-traces flag, command line, start and end time, python allocator). The body is a sequence of tagged records: allocation, free, frame push and pop (a frame index table keeps stacks small), context switch (thread id change), memory record (timestamp and RSS), mapping records for native symbol resolution. Integer fields are written as deltas against the previous record of the same kind, zigzag mapped to unsigned, then as little endian base-128 varints (`allocation_profile_zigzag_encode`, `allocation_profile_varint_put`, `allocation_profile_varint_get`). Zigzag maps `0, -1, 1, -2` to `0, 1, 2, 3`: `z = 2v` for `v >= 0`, `z = -2v - 1` otherwise. A varint is at most ten bytes for 64 bits; the eleventh continuation is `ERR_ALLOCATION_PROFILE_VARINT_OVERFLOW`, a truncated tail is `ERR_ALLOCATION_PROFILE_INVALID_ARGUMENT`.

### 4. ALLOCATION ANALYSIS

High water mark: a pass keeps the live total, `+size` on allocations and `-size` on frees, and keeps the first event where the total is maximal (`allocation_profile_high_water`). A free larger than the live total means the stream is not coherent (capture started late or records were dropped): `ERR_ALLOCATION_PROFILE_INCONSISTENT_STREAM`. Leaks are allocations with no matching free by address at the end; temporary allocations are those freed within a threshold number of subsequent allocations on the same thread. The stats report buckets sizes into a histogram on powers of two: bucket is `floor(log2(size))` (`allocation_profile_size_bucket`; size 0 is bucket 0).

### 5. COMMAND LINE INTERFACE

| Command | Options |
| :--- | :--- |
| `memray run` | `-o FILE`, `-f/--force`, `-m MODULE`, `-c CODE`, `--live`, `--live-port`, `--live-remote`, `--native`, `--follow-fork`, `--trace-python-allocators`, `--aggregate`, `--compress-on-exit` |
| `memray attach PID` | `--method gdb/lldb`, `--heap-size`, `-o`, `--native`, `--follow-fork`, `--aggregate` |
| `memray flamegraph FILE` | `-o`, `-f`, `--leaks`, `--temporary-allocations`, `--temporal`, `--split-threads`, `--max-memory-records`, `--no-web` |
| `memray table`, `tree`, `summary`, `stats`, `transform` | `--leaks`, `--max-rows`, `--sort-by`, `--json`, `--num-largest`, `--temporary-allocations`, `--temporary-allocation-threshold` |
| `memray live` | `PORT`, `--server`/`--client` roles |
| `memray parse`, `memray --version`, `-v`, `-q` | housekeeping |

### 6. INTERNALS

Native stacks are captured with `libunwind` (or frame-pointer walking) at each allocation and resolved lazily from the mapping records. Python frames are tracked with `sys.setprofile` (or `sys.monitoring` on 3.12 and newer) pushing and popping frame records. `trace_python_allocators` also hooks pymalloc. `attach` injects the tracker into a running process through a debugger (gdb or lldb) executing `PyRun_SimpleString`. The live mode runs a TUI fed through a socket. The pytest plugin adds `limit_memory` and `limit_leaks` markers.

### 7. EDGE CASES

Frees of addresses allocated before tracking began; `realloc` is recorded as free plus allocation; `mmap` regions are tracked by address range; fork duplicates the writer state; a size of zero is bucket 0; `merge_threads=False` yields per-thread peaks.

### 8. PLATFORM NOTES

Linux and macOS only (PLT patching and unwinding); no Windows. Containers need ptrace capability for `attach`.

### 9. SECURITY NOTES

Capture files contain function names, file paths and sizes, treat them as sensitive. `attach` runs code in another process and needs the same user or root. Reading an untrusted capture must bound every varint and length (the reader checks ten byte varints and slice limits).

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::allocation_profiler;
$export: { allocation_profile_zigzag_encode, allocation_profile_zigzag_decode, allocation_profile_varint_put, allocation_profile_varint_get, allocation_profile_high_water, allocation_profile_size_bucket };

$fn:"allocation_profile_zigzag_decode"(uint64 z) -> int64 {
    $if ((z & 1) == 0) { $ret (z // 2) as int64; }
    $ret 0 - (((z + 1) // 2) as int64);
}

$fn:"allocation_profile_high_water"(&[uint64] sizes, &[uint64] is_free, &uint64 peak, &uint64 peak_index) -> int64 {
    $var: uint64 i <- 0; $var: uint64 live <- 0;
    $if (sizes.len != is_free.len) { $ret ERR_ALLOCATION_PROFILE_INVALID_ARGUMENT; }
    *peak <- 0; *peak_index <- 0;
    $while (i < sizes.len) {
        $if (is_free[i] == 1) { $if (sizes[i] > live) { $ret ERR_ALLOCATION_PROFILE_INCONSISTENT_STREAM; } live -= sizes[i]; }
        $else { live += sizes[i]; $if (live > *peak) { *peak <- live; *peak_index <- i; } }
        i += 1;
    }
    $ret 0;
}
```

Allocator hooks become `AllocProf_as_allocator` of `core/profiler` used as the allocator of the traced program; leak and site statistics are its `memprof` functions; flamegraph output is `prof_export_folded` and `prof_export_speedscope`; snapshots are `profi_mem_*`.

### 11. REAL CODE (`vetra/std/devtools/profiler`)

Files: `vpi.vtra`, `errors.vtra` (band 11788 to 11795), `records.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `allocation_profile_zigzag_encode`, `allocation_profile_zigzag_decode` | built | exact mapping |
| `allocation_profile_varint_put`, `allocation_profile_varint_get` | built | bounded, ten byte limit |
| `allocation_profile_high_water` | built | live total pass |
| `allocation_profile_size_bucket` | built | floor log2 |
| file header and section layout | out-of-scope | not needed for the arithmetic |
| `allocation_profile_tracker_start`, `allocation_profile_tracker_stop`, `allocation_profile_run_script`, `allocation_profile_attach` | stub | hooks, process control |
| `allocation_profile_read_allocations`, `allocation_profile_transform` | stub | file I/O |
| `allocation_profile_flamegraph`, `allocation_profile_table`, `allocation_profile_tree`, `allocation_profile_summary`, `allocation_profile_stats` | stub | reporters |
| `allocation_profile_live_serve` | stub | network TUI |

### 12. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_ALLOCATION_PROFILE_INVALID_ARGUMENT, ERR_ALLOCATION_PROFILE_INCONSISTENT_STREAM, ERR_ALLOCATION_PROFILE_BUFFER_TOO_SMALL, ERR_ALLOCATION_PROFILE_NOT_IMPLEMENTED,
    ERR_ALLOCATION_PROFILE_VARINT_OVERFLOW, allocation_profile_zigzag_encode, allocation_profile_zigzag_decode, allocation_profile_varint_put, allocation_profile_varint_get,
    allocation_profile_high_water, allocation_profile_size_bucket, allocation_profile_tracker_start, allocation_profile_tracker_stop, allocation_profile_run_script, allocation_profile_read_allocations,
    allocation_profile_flamegraph, allocation_profile_table, allocation_profile_tree, allocation_profile_summary, allocation_profile_stats, allocation_profile_transform, allocation_profile_live_serve, allocation_profile_attach };
```

---

## PART 2: ALLOCATION TIMING (module part `allocation_timing`, converted from tracemalloc and timeit)

- **NOTE**: This specification defines **`$std::devtools::memory_trace_timer`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the two Python builtin modules `tracemalloc` (allocation tracing) and `timeit` (micro benchmark timing) as one library. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.memory_trace_timer" get .`.
- **NOTE**: Public surface covered: every function and class of `tracemalloc` (`start`, `stop`, `is_tracing`, `take_snapshot`, `get_traced_memory`, `reset_peak`, `Snapshot`, `Statistic`, `StatisticDiff`, `Trace`, `Traceback`, `Frame`, `Filter`, `DomainFilter`) and of `timeit` (`timeit`, `repeat`, `default_timer`, `Timer`, `main`, the command line).
- **NOTE**: snake_case, status `int64` with registered `ERR_TRACEMALLOC_TIMEIT_*` codes (band E11456..E11463), out parameters; sizes in bytes, times in integer nanoseconds. Size and time formatting, the autorange sequence and the filename filter are built and tested in `vetra/std/devtools/profiler`; the allocator hooks and clocks are stubs. Counters and snapshot tools of the profiler plane (`$std::core::profiler`, `$std::core::profiling_inspection`) are used, not duplicated.

#### Table of contents

1. Purpose and architecture
2. Public surface of `tracemalloc`
3. How `tracemalloc` works internally
4. Public surface of `timeit`
5. How `timeit` works internally
6. Edge cases, platform and security notes
7. Converted design in Vetra
8. Real code
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`tracemalloc` records, for every memory block allocated through the Python allocators, the size and the traceback of the allocation; snapshots can be compared to find leaks. The core is C (`Python/tracemalloc.c`, `_tracemalloc`), the analysis is Python (`Lib/tracemalloc.py`). `timeit` measures the run time of a small statement many times and reports the best repeat (`Lib/timeit.py`).

### 2. PUBLIC SURFACE OF `tracemalloc`

| Name | Behaviour |
| :--- | :--- |
| `start(nframe=1)` | install the allocator hooks; keep up to `nframe` frames per trace (1..65535) |
| `stop()` | remove the hooks and free traces |
| `is_tracing()` | bool |
| `get_traceback_limit()` | the `nframe` in force |
| `get_traced_memory()` | `(current, peak)` bytes |
| `reset_peak()` | set peak to current (3.9+) |
| `get_tracemalloc_memory()` | bytes used by tracemalloc itself |
| `clear_traces()` | forget all traces |
| `take_snapshot()` | `Snapshot`; `RuntimeError` when not tracing |
| `get_object_traceback(obj)` | `Traceback` or `None` |
| `Snapshot(traces, traceback_limit)` | `statistics(key_type, cumulative=False)`, `compare_to(old, key_type, cumulative=False)`, `filter_traces(filters)`, `dump(filename)`, `load(filename)`, attributes `traces`, `traceback_limit` |
| `Statistic` | `traceback`, `size`, `count`; `StatisticDiff` adds `size_diff`, `count_diff` |
| `Trace` | `domain`, `size`, `traceback` |
| `Traceback` | `total_nframe`, `format(limit=None, most_recent_first=False)`, sequence of `Frame` |
| `Frame` | `filename`, `lineno` |
| `Filter(inclusive, filename_pattern, lineno=None, all_frames=False, domain=None)` | trace filter; `DomainFilter(inclusive, domain)` |
| key types | `'lineno'`, `'filename'`, `'traceback'` |
| start-up | environment `PYTHONTRACEMALLOC=nframe`, option `-X tracemalloc=nframe` |

### 3. HOW `tracemalloc` WORKS INTERNALLY

`start` calls `PyMem_SetAllocator` for the raw, mem and object domains with wrappers: `tracemalloc_alloc`, `tracemalloc_realloc`, `tracemalloc_free` call the original allocator and, on success, `tracemalloc_add_trace(domain, ptr, size)`. A trace stores the size and a deduplicated `traceback_t` (hash of the frame array, interned in a hash table) in a hash table keyed by `(domain, ptr)`. `traced_memory` and `peak_traced_memory` counters are updated on every add/remove. A reentrancy guard avoids tracing the allocations made by the tracer itself. The tables are protected by the GIL for the object/mem domains and by a dedicated lock for the raw domain. `take_snapshot` copies the table into tuples `(domain, size, traceback_tuple, total_nframe)`. Frames are stored as `(filename, lineno)` with the most recent frame first in the C structure.

`Snapshot.statistics(key_type)` groups traces by the key (the first frame line, the file, or the whole traceback), sums size and count, sorts by `size` descending, then `count`, then key. `compare_to` subtracts the old groups and sorts by absolute `size_diff`. `Filter._match_frame` matches the filename with `fnmatch.fnmatch` after mapping a `.pyc` or `.pyo` extension to `.py` and (on Windows) lower casing; `inclusive=False` inverts; with `all_frames` any frame may match, otherwise only the most recent one. The text of a size, `_format_size(size, sign)`:

```
for unit in ('B', 'KiB', 'MiB', 'GiB', 'TiB'):
    if abs(size) < 100 and unit != 'B':   # three digits, one decimal
        return "%.1f %s"  (with "%+.1f" when sign)
    if abs(size) < 10 * 1024 or unit == 'TiB':   # four or five digits, none
        return "%.0f %s"  (with "%+.0f" when sign)
    size /= 1024
```

### 4. PUBLIC SURFACE OF `timeit`

| Name | Behaviour |
| :--- | :--- |
| `timeit(stmt='pass', setup='pass', timer=default_timer, number=1000000, globals=None)` | total seconds for `number` executions |
| `repeat(stmt, setup, timer, repeat=5, number=1000000, globals=None)` | list of totals; `repeat` default 5 since 3.7 |
| `default_timer` | `time.perf_counter` |
| `Timer(stmt, setup, timer, globals)` | `timeit(number)`, `repeat(repeat, number)`, `autorange(callback=None)`, `print_exc(file=None)`; the statement may be a string or a callable |
| `main(args=None, *, _wrap_timer=None)` | the command line |
| command line | `python -m timeit [-n N] [-r N] [-u unit] [-s setup] [-p] [-v] [-h] [statement ...]`; `-n` loop count, `-r` repeat (default 5), `-s` setup (repeatable), `-p` use `process_time`, `-v` verbose (raw times, repeat for more digits), `-u` unit `nsec usec msec sec`, `-h` help |
| `dummy_src_name`, `template`, `reindent` | internals: the template `def inner(_it, _timer{init}): {setup}; _t0 = _timer(); for _i in _it: {stmt}; _t1 = _timer(); return _t1 - _t0` |

### 5. HOW `timeit` WORKS INTERNALLY

`Timer.__init__` compiles source from the template (statements indented with `reindent`) and `exec`s it to get `inner`; a callable statement is placed in a namespace. `timeit(number)` creates `itertools.repeat(None, number)` (so the loop has minimal overhead), disables the garbage collector (`gc.disable()`, restored after) and returns `inner(it, timer)`. `autorange` tries `number` = 1, 2, 5, 10, 20, 50, 100, ... (`for i in 1, 2, 5: ...` scaled by powers of ten) until a run takes at least 0.2 seconds and returns `(number, time_taken)`. The command line takes the best of `repeat` (the minimum, because other processes only add time), picks the unit as the largest of `nsec usec msec sec` that the time is not below, and prints `"%d loop%s, best of %d: %s per loop"` with the time formatted `"%.*g %s"` with precision 3 (`--precision`, `-p` in older versions), `autorange` when `-n` is absent.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- `tracemalloc` slows allocation by a factor of two or more and uses memory proportional to live blocks times `nframe`; leave it off in production.
- Tracing starts at `start`: blocks allocated before are unknown (`get_object_traceback` is `None`); `free` of an untraced block is ignored.
- Free threaded builds need per-thread tables; the design keeps the single lock.
- `timeit` executes strings: the setup and statement are code; never take them from untrusted input. The gc is disabled during timing, so cyclic garbage is not collected.
- Clock resolution differs: `perf_counter` is monotonic, high resolution (about 1 ns on Linux `clock_gettime(CLOCK_MONOTONIC)`, QPC on Windows). `process_time` excludes sleeps.
- `%g` with precision 3 can print `1e+03` for 999.5 to 999.99 in the three digit range; a faithful port must treat that case.
- `Snapshot.dump` writes a pickle; `load` of an untrusted file executes arbitrary code (pickle). The converted design uses a plain record format.
- Sorting ties are resolved by key; results are deterministic across runs given equal traces.

### 7. CONVERTED DESIGN IN VETRA

```vtra
$lang: 1;
$import: ./errors;
$const: uint64 TIMED_RUN_AUTORANGE_LIMIT_NS <- 200000000;

# "%.1f KiB" style text, exact half to even rounding; sizes above 10^18 are ERR_MEMORY_TRACE_TIMER_BAD_ARGUMENT
$fn:"timing_text_format_size"(uint64 size, &[uint8] out, &uint64 n) -> int64;
$fn:"timing_text_format_size_diff"(int64 diff, &[uint8] out, &uint64 n) -> int64;      # "+1.5 KiB", "-2 B"
$fn:"timed_run_autorange_number"(uint64 index, &uint64 number) -> int64;         # 1 2 5 10 20 50 100 ...
$fn:"timed_run_autorange_done"(uint64 elapsed_ns) -> uint64;
$fn:"timed_run_pick_unit"(uint64 ns, &uint64 unit, &uint64 milli) -> int64;
$fn:"timed_run_format_time"(uint64 ns, &[uint8] out, &uint64 n) -> int64;        # "1.5 usec"
$fn:"timing_text_glob_match"(&[uint8] pat, &[uint8] name) -> uint64;                   # '*' and '?'
```

The allocator hooks become a wrapper allocator in the memory plane: the profiler counters (`current`, `peak`, `traces`) already exist in `$std::core::profiler`; `start`, `stop`, `get_traced_memory` map onto them and are stubs here until the allocator plane exposes the hook. Snapshots are handles to a copy of the trace table; `statistics` and `compare_to` use the sort and group functions of `profiling_inspection`.

### 8. REAL CODE

Folder `vetra/std/devtools/profiler` (`vpi.vtra`, `errors.vtra`, `measure.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `timing_text_format_size`, `timing_text_format_size_signed`, `timing_text_format_size_diff`, `timing_text_div_round_even` | built | exact integer rounding |
| `timed_run_autorange_number`, `timed_run_autorange_done` | built | pure |
| `timed_run_pick_unit`, `timed_run_format_time` | subset | three digits, no `1e+03` form |
| `timing_text_glob_match` | subset | `*` and `?` only |
| `memory_trace_*` (14 names), `timed_run_timer`, `timed_run_repeat`, `timed_run_autorange`, `timed_run_default_timer`, `timed_run_main` | stub | allocator hooks, clock, code execution |
| `Snapshot`/`Statistic`/`Trace`/`Traceback`/`Frame`, `Timer` class, `DomainFilter` | out-of-scope | object model |

Error band: E11456..E11463.

### 9. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_MEMORY_TRACE_TIMER_BUFFER_TOO_SMALL, ERR_MEMORY_TRACE_TIMER_BAD_ARGUMENT, ERR_MEMORY_TRACE_TIMER_NOT_TRACING,
    ERR_MEMORY_TRACE_TIMER_BAD_PATTERN, ERR_MEMORY_TRACE_TIMER_NO_CLOCK, ERR_MEMORY_TRACE_TIMER_NO_SNAPSHOT,
    ERR_MEMORY_TRACE_TIMER_BAD_STATE, ERR_MEMORY_TRACE_TIMER_NOT_IMPLEMENTED, TIMED_RUN_AUTORANGE_LIMIT_NS, TIMING_TEXT_UNIT_NSEC,
    TIMING_TEXT_UNIT_USEC, TIMING_TEXT_UNIT_MSEC, TIMING_TEXT_UNIT_SEC, timing_text_put, timing_text_put_dec, timing_text_div_round_even, timing_text_format_size_signed, timing_text_format_size,
    timing_text_format_size_diff, timed_run_autorange_number, timed_run_autorange_done, timed_run_pick_unit, timed_run_format_time, timing_text_glob_match,
    memory_trace_start, memory_trace_stop, memory_trace_is_tracing, memory_trace_get_traceback_limit, memory_trace_get_traced_memory,
    memory_trace_reset_peak, memory_trace_get_overhead_memory, memory_trace_clear_traces, memory_trace_take_snapshot,
    memory_trace_snapshot_statistics, memory_trace_snapshot_compare_to, memory_trace_snapshot_dump, memory_trace_snapshot_load,
    memory_trace_get_object_traceback, timed_run_timer, timed_run_repeat, timed_run_autorange, timed_run_default_timer, timed_run_main };
```

---

## PART 3: CALL COUNT (module part `call_count`, converted from cProfile, profile and pstats)

- **NOTE**: This specification defines **`$std::devtools::profiler`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.profiler" get .`). It is the reverse engineered conversion of the Python standard deterministic profilers `cProfile` and `profile` and the statistics module `pstats`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64` returns with registered `ERR_` codes, out parameters).
- **NOTE**: The call tracer and tree exporters exist in `$std::core::profiling_inspection` (`profi_tracer_*`) and `$std::core::profiler`; this module imports them and adds the `pstats` rules.

#### Table of contents

1. Purpose and public surface
2. Architecture
3. Event model and statistics keys
4. `pstats`: sort keys, columns, recursion
5. Command line interface
6. Internals: C profiler, pure Python profiler, calibration
7. Edge cases
8. Platform and security notes
9. Converted design in Vetra
10. Real code (`vetra/std/devtools/profiler`)
11. Export declarations (`$export`)

---

### 1. PURPOSE AND PUBLIC SURFACE

`cProfile.Profile(timer=None, timeunit=0.0, subcalls=True, builtins=True)` (C implementation) and `profile.Profile(timer=None, bias=None)` (pure Python, same interface) record every function call and return. Methods: `enable()`, `disable()`, `run(cmd)`, `runctx(cmd, globals, locals)`, `runcall(func, *args)`, `create_stats()`, `snapshot_stats()`, `dump_stats(file)`, `print_stats(sort=-1)`, `calibrate(m, verbose=0)` and the `bias` attribute (`profile` only), context manager use. Module functions `cProfile.run(statement, filename=None, sort=-1)`, `runctx`, `main`. `pstats.Stats(*filenames_or_profiles, stream=sys.stdout)` with `add`, `dump_stats`, `strip_dirs`, `sort_stats`, `reverse_order`, `print_stats(*restrictions)`, `print_callers`, `print_callees`, `get_stats_profile()`; `pstats.SortKey` (CALLS, CUMULATIVE, FILENAME, LINE, NAME, NFL, PCALLS, STDNAME, TIME); `FunctionProfile`, `StatsProfile`; `python -m pstats` browser.

### 2. ARCHITECTURE

```
 enable -> PyEval_SetProfile(C callback) -> per (file, line, name) entry {callcount, reccallcount, tottime, cumtime, callers}
 create_stats -> stats dict -> Stats -> sort_stats -> print_stats / print_callers / print_callees
```

### 3. EVENT MODEL AND STATISTICS KEYS

Each profiled function is keyed by `(filename, line, function name)`; built-ins use `("~", 0, "<built-in method ...>")`. Stats value: `(cc, nc, tt, ct, callers)` where `nc` is total calls, `cc` primitive (non-recursive) calls, `tt` time inside the function excluding subcalls, `ct` cumulative time including subcalls, `callers` a dictionary caller key to the same four numbers. The profiler keeps a stack of contexts; on a call event the clock is read and the time since the previous event is charged to the caller's `tt`; on return the context's elapsed time is added to `ct` once (a recursion guard avoids double counting `ct` for nested instances of the same function), and the callee's total is subtracted from the caller's subtotal bookkeeping.

### 4. PSTATS: SORT KEYS, COLUMNS, RECURSION

**Sort keys.** `sort_stats(*keys)` takes `SortKey` members, or legacy strings resolved by unique prefix over the dictionary: `calls`, `cumulative`, `cumtime`, `file`, `filename`, `module`, `line`, `name`, `nfl`, `pcalls`, `stdname`, `time`, `tottime`. Words mapping to the same key count once, so `cum`, `fi`, `t` are unique while `c` (calls, cumulative) and `n` (name, nfl) are ambiguous; an unmatched word is invalid (`call_count_sort_key` with `call_count_sort_try`; constants `CPROFILE_SORT_*`; `ERR_CALL_COUNT_UNKNOWN_SORT_KEY`, `ERR_CALL_COUNT_AMBIGUOUS_SORT_KEY`). Numeric keys sort descending; names ascending.

**Columns.** `ncalls` is `nc` when `nc == cc`, else `nc/cc` (`call_count_format_ncalls`; `cc > nc` invalid; destination too short `ERR_CALL_COUNT_BUFFER_TOO_SMALL`); `tottime` is `tt`; `percall` is `tt / nc`; `cumtime` is `ct`; second `percall` is `ct / cc`; division by zero yields a blank, here 0 (`call_count_percall`). `filename:lineno(function)` closes the row.

**Recursion.** Total calls count every entry, primitive calls only entries at depth zero for that function: events `1` enter and `2` exit give `(total, primitive)`; an exit at depth zero or a non-zero final depth is `ERR_CALL_COUNT_UNBALANCED_EVENTS` (`call_count_recursion_counts`).

**Restrictions.** `print_stats(*restrictions)` filters in order: an integer (count), a float below 1 (fraction), a string (regular expression on `filename:lineno(function)`). `strip_dirs` removes directory prefixes and merges entries that collide. `Stats.add` merges counts and times key by key.

### 5. COMMAND LINE INTERFACE

`python -m cProfile [-o output_file] [-s sort_order] [-m module | scriptfile] [arg ...]`. Without `-o` it prints the report on exit sorted by `-s` (default `stdname`). `python -m pstats file` opens a `cmd` shell with `read`, `add`, `sort`, `stats`, `callers`, `callees`, `strip`, `reverse`, `quit`.

### 6. INTERNALS

The C profiler (`_lsprof`) uses `PyEval_SetProfile` with `PyTrace_CALL/RETURN/C_CALL/C_RETURN/C_EXCEPTION` events and a hash table of entries; the default timer is `perf_counter` ticks (`timeunit` converts a custom integer timer). On Python 3.12 and newer it registers through `sys.monitoring`. The pure Python `profile` module dispatches on the same events with Python dictionaries, calibrates a constant `bias` (time spent in the profiler itself) with `calibrate(m)` and subtracts it per event. `marshal` serialises the stats dictionary for `dump_stats`.

### 7. EDGE CASES

A function called zero times has no percall; exceptions unwinding frames emit return events; generators and coroutines show a call per resume; threads need `threading.setprofile` for other threads; times of C functions are only inclusive; `snapshot_stats` can be called while profiling is running.

### 8. PLATFORM AND SECURITY NOTES

All platforms. `pstats` files are `marshal` data: loading an untrusted file can crash the interpreter; the Vetra design uses a plain record file with bounded lengths. `-m cProfile script` executes the script.

### 9. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::call_count_profiler;
$export: { call_count_sort_key, call_count_format_ncalls, call_count_recursion_counts, call_count_percall };

$fn:"call_count_percall"(uint64 time_ns, uint64 ncalls) -> uint64 {
    $if (ncalls == 0) { $ret 0; }
    $ret time_ns // ncalls;
}

$fn:"call_count_recursion_counts"(&[uint64] events, &uint64 total, &uint64 primitive) -> int64 {
    $var: uint64 i <- 0; $var: uint64 depth <- 0; $var: uint64 t <- 0; $var: uint64 p <- 0;
    $while (i < events.len) {
        $if (events[i] == 1) { $if (depth == 0) { p += 1; } t += 1; depth += 1; }
        $else { $if (events[i] != 2 || depth == 0) { $ret ERR_CALL_COUNT_UNBALANCED_EVENTS; } depth -= 1; }
        i += 1;
    }
    $if (depth != 0) { $ret ERR_CALL_COUNT_UNBALANCED_EVENTS; }
    *total <- t; *primitive <- p;
    $ret 0;
}
```

Event collection is `profi_tracer_*` (call tracer with node self time and tree text) of `core/profiling_inspection`, timing via the `core/profiler` clock; the call tree to `pprof`/folded is `prof_export_pprof` and `prof_export_folded`.

### 10. REAL CODE (`vetra/std/devtools/profiler`)

Files: `vpi.vtra`, `errors.vtra` (band 11820 to 11827), `pstats.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `call_count_sort_key`, `call_count_sort_try`, `CPROFILE_SORT_*` | built | prefix resolution |
| `call_count_format_ncalls`, `call_count_put_u64` | built | `total/primitive` column |
| `call_count_recursion_counts` | built | depth rule |
| `call_count_percall` | built | integer division |
| `call_count_enable`, `call_count_disable`, `call_count_run`, `call_count_runcall`, `call_count_calibrate` | stub | profile hook |
| `call_count_create_stats`, `call_count_dump_stats`, `call_count_load_stats`, `call_count_stats_add`, `call_count_strip_dirs` | stub | stats dictionary, files, strings |
| `call_count_print_stats`, `call_count_print_callers`, `call_count_print_callees` | stub | text tables |
| `call_count_main` | stub | command line |

### 11. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_CALL_COUNT_INVALID_ARGUMENT, ERR_CALL_COUNT_UNKNOWN_SORT_KEY, ERR_CALL_COUNT_AMBIGUOUS_SORT_KEY,
    ERR_CALL_COUNT_UNBALANCED_EVENTS, ERR_CALL_COUNT_BUFFER_TOO_SMALL, ERR_CALL_COUNT_NOT_IMPLEMENTED, CALL_COUNT_SORT_CALLS,
    CALL_COUNT_SORT_CUMULATIVE, CALL_COUNT_SORT_FILENAME, CALL_COUNT_SORT_LINE, CALL_COUNT_SORT_NAME, CALL_COUNT_SORT_NFL,
    CALL_COUNT_SORT_PCALLS, CALL_COUNT_SORT_STDNAME, CALL_COUNT_SORT_TIME, call_count_sort_try, call_count_sort_key, call_count_put_u64,
    call_count_format_ncalls, call_count_recursion_counts, call_count_percall, call_count_enable, call_count_disable, call_count_run, call_count_runcall,
    call_count_create_stats, call_count_dump_stats, call_count_load_stats, call_count_print_stats, call_count_print_callers, call_count_print_callees,
    call_count_stats_add, call_count_strip_dirs, call_count_calibrate, call_count_main };
```

---

## PART 4: CALL TREE (module part `call_tree`, converted from pyinstrument)

- **NOTE**: This specification defines **`$std::devtools::profiler`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.profiler" get .`). It is the reverse engineered conversion of the Python call stack profiler `pyinstrument`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64` returns with registered `ERR_` codes, out parameters).
- **NOTE**: The sampler, sample set, call tree and exporters exist in `$std::core::profiler` and `$std::core::profiling_inspection`; this module imports them and adds the frame filtering arithmetic.

#### Table of contents

1. Purpose and public surface
2. Architecture
3. Sampling and the frame tree
4. Processors and filtering
5. Renderers
6. Command line interface
7. Internals: `setstatprofile`, timing thread, async mode
8. Edge cases
9. Platform and security notes
10. Converted design in Vetra
11. Real code (`vetra/std/devtools/profiler`)
12. Export declarations (`$export`)

---

### 1. PURPOSE AND PUBLIC SURFACE

`pyinstrument` records the Python call stack every `interval` seconds (default 0.001) and reports where wall-clock time goes as a tree, hiding fast frames. Public API: `Profiler(interval=0.001, async_mode="enabled", use_timing_thread=None)` with `start()`, `stop()`, `reset()`, `is_running`, `last_session`, `output_text(unicode, color, show_all, timeline, ...)`, `output_html()`, `output(renderer)`, `open_in_browser()`, `write_html(path)`, `print()`, context manager and decorator use; `pyinstrument.Session` (`frame_records`, `start_time`, `duration`, `sample_count`, `cpu_time`, `root_frame()`, `save`, `load`, `combine`); `Frame` (`function`, `file_path`, `line_no`, `time`, `self_time`, `total_self_time`, `children`, `parent`, `await_time`, `group`, `class_name`, `is_application_code`, `is_synthetic`, `await_time`); `FrameGroup`; `pyinstrument.renderers` (`ConsoleRenderer`, `HTMLRenderer`, `JSONRenderer`, `SpeedscopeRenderer`, `PstatsRenderer`, `JSRenderer`); `pyinstrument.processors`; the IPython magic; web middleware.

### 2. ARCHITECTURE

```
 Profiler.start --> setstatprofile(callback, interval) --> frame_records (stack, time delta)
                                                              |
                          Session --> root Frame tree --> processors --> renderer
```

### 3. SAMPLING AND THE FRAME TREE

A C extension calls the callback on interpreter events; the callback only takes a sample when at least `interval` has elapsed since the previous one, so cheap events cost one clock read. Each sample is a stack of identifiers plus the time since the previous sample (the sample carries its own duration, so irregular sampling still adds up). Samples are folded into a tree: a frame's `time` is the sum of the deltas of all samples whose stack contains it, `self_time` is `time` minus the sum of child times (`call_tree_self_time`; children exceeding the total are `ERR_CALL_TREE_INCONSISTENT_TREE`). The number of samples of a run is `duration // interval` (`call_tree_sample_count`). A frame's share is `time / root time`, kept as hundredths of a percent (`call_tree_percent_x100`, floor; total 0 invalid).

### 4. PROCESSORS AND FILTERING

Processors are applied in order to the root frame: `remove_importlib` (drops import machinery), `remove_tracebackhide` (frames marked hidden), `aggregate_repeated_calls` (merge identical sibling calls), `group_library_frames_processor` (collapse library code into groups), `merge_consecutive_self_time` (merge adjacent self-time), `remove_unnecessary_self_time_nodes`, `remove_irrelevant_nodes` (threshold), `remove_first_pyinstrument_frames_processor`. The threshold rule: a node is dropped when its time is under `filter_threshold` (default 0.01) of the root: `time * 1000 < threshold_permille * total` (`call_tree_should_hide`, default `CALL_TREE_DEFAULT_FILTER_PERMILLE = 10`); dropped time is added to the parent's self time so totals stay consistent. `show_all` disables dropping.

### 5. RENDERERS

`ConsoleRenderer(show_all, timeline, processor_options, unicode, color, short_mode, flat, time_mode)` prints an indented tree with `time`, percentage bar and function names, coloured by share via ANSI SGR (red above 30 percent). `HTMLRenderer` embeds JSON data in an interactive page. `JSONRenderer` writes the tree. `SpeedscopeRenderer` writes the evented or sampled speedscope file. `PstatsRenderer` produces a `pstats` compatible file. `show_regex`/`hide_regex` filter frames by file path.

### 6. COMMAND LINE INTERFACE

`pyinstrument [options] script.py args`; `-m module`, `-c code`, `-r renderer`, `-o file`, `--show-all`, `--timeline`, `--interval`, `--from-path`, `--unicode`, `--color`, `--hide`, `--hide-regex`, `--show`, `--show-regex`, `--flat`, `--async-mode`, `--use-timing-thread`, `-p/--processor-option`, `--load`, `--load-prev`, `--render-option`.

### 7. INTERNALS

The profiler uses a C extension around `PyEval_SetProfile`/`sys.setstatprofile`; on Python 3.12 and newer it uses `sys.monitoring` events. A timing thread can update a shared timestamp so the callback avoids clock calls (`use_timing_thread`). Async mode follows `contextvars` to attribute time across `await` points and tracks `await_time` for frames that were suspended.

### 8. EDGE CASES

Total time zero (no samples) has no percentages; a child sum larger than the parent signals a corrupted tree; interval 0 is invalid; sampling interval larger than the run yields zero samples; recursion collapses via `aggregate_repeated_calls`.

### 9. PLATFORM AND SECURITY NOTES

Pure Python plus one C extension on Linux, macOS and Windows. HTML output embeds code paths and names; the renderer must escape them. The web middleware must be disabled in production.

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::call_tree_profiler;
$export: { call_tree_percent_x100, call_tree_should_hide, call_tree_sample_count, call_tree_self_time };

$fn:"call_tree_should_hide"(uint64 time_ns, uint64 total_ns, uint64 threshold_permille) -> uint64 {
    $if (time_ns * 1000 < threshold_permille * total_ns) { $ret 1; }
    $ret 0;
}

$fn:"call_tree_self_time"(uint64 total_ns, &[uint64] children, &uint64 out) -> int64 {
    $var: uint64 i <- 0; $var: uint64 sum <- 0;
    $while (i < children.len) { sum += children[i]; i += 1; }
    $if (sum > total_ns) { $ret ERR_CALL_TREE_INCONSISTENT_TREE; }
    *out <- total_ns - sum;
    $ret 0;
}
```

The sampler is the `core/profiler` sample set (`prof_sample_add`, frame interning) fed by the Vetra timer; the call tree and its text rendering are `profi_tracer_*` of `core/profiling_inspection`; `SpeedscopeRenderer` is `prof_export_speedscope`; console colour is the SGR builders of `core/pretty_print`.

### 11. REAL CODE (`vetra/std/devtools/profiler`)

Files: `vpi.vtra`, `errors.vtra` (band 11796 to 11803), `frames.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `call_tree_percent_x100` | built | share in hundredths of a percent |
| `call_tree_should_hide` | built | threshold rule |
| `call_tree_sample_count` | built | duration over interval |
| `call_tree_self_time` | built | with consistency check |
| other processors | subset | only the threshold test |
| `call_tree_start`, `call_tree_stop`, `call_tree_run_script` | stub | sampler hook |
| `call_tree_output_text`, `call_tree_output_html`, `call_tree_output_viewer_json`, `call_tree_output_statistics` | stub | renderers |
| `call_tree_open_in_browser` | stub | desktop access |

### 12. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_CALL_TREE_INVALID_ARGUMENT, ERR_CALL_TREE_INCONSISTENT_TREE, ERR_CALL_TREE_NOT_IMPLEMENTED,
    ERR_CALL_TREE_BUFFER_TOO_SMALL, CALL_TREE_DEFAULT_INTERVAL_NS, CALL_TREE_DEFAULT_FILTER_PERMILLE, call_tree_percent_x100,
    call_tree_should_hide, call_tree_sample_count, call_tree_self_time, call_tree_start, call_tree_stop, call_tree_output_text,
    call_tree_output_html, call_tree_output_viewer_json, call_tree_output_statistics, call_tree_open_in_browser,
    call_tree_run_script };
```

---

## PART 5: LINE COST (module part `line_cost`, converted from line_profiler)

- **NOTE**: This specification defines **`$std::devtools::profiler`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.profiler" get .`). It is the reverse engineered conversion of the Python `line_profiler` package and its `kernprof` runner.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64` returns with registered `ERR_` codes, out parameters).
- **NOTE**: The per line record store, clock and spans exist in `$std::core::profiling_inspection` (`profi_line_*`) and `$std::core::profiler`; this module imports them and adds the report arithmetic.

#### Table of contents

1. Purpose and public surface
2. Architecture
3. Trace hook and timer
4. Report columns
5. kernprof command line
6. Internals: C tracer, code objects, `sys.monitoring`
7. Edge cases
8. Platform and security notes
9. Converted design in Vetra
10. Real code (`vetra/std/devtools/profiler`)
11. Export declarations (`$export`)

---

### 1. PURPOSE AND PUBLIC SURFACE

`line_profiler` measures, for chosen functions, the hits and time of every source line. API: `LineProfiler(*functions)` with `add_function(func)`, `enable()`, `disable()`, `enable_by_count()`, `disable_by_count()`, `wrap_function`, `__call__(func)` decorator form, `run(cmd)`, `runctx(cmd, globals, locals)`, `runcall(func, *args)`, `print_stats(stream, output_unit, stripzeros, details, summarize, sort, rich)`, `get_stats()`, `dump_stats(filename)`; `LineStats(timings, unit)`; `show_func`, `show_text`, `load_stats`, `load_ipython_extension` (`%lprun`, `%%lprun_all`); module `line_profiler.autoprofile`; `explicit_profiler` with the builtin `profile` and `LINE_PROFILE=1`. The `kernprof` command wraps a script with `-l`.

### 2. ARCHITECTURE

```
 @profile / add_function -> code objects registered
 enable -> C tracer (PyEval_SetTrace / sys.monitoring LINE events) -> timings[(file, firstlineno, funcname)] = [(lineno, nhits, ticks)]
 print_stats -> show_text -> columns
```

### 3. TRACE HOOK AND TIMER

The tracer is a C extension: on each `line` event for a registered code object it reads a high resolution clock, charges the elapsed ticks to the previously executing line, and records a hit for the new line. Time between two events therefore belongs to the earlier line. Calls and returns update the stack of "last time" values so a callee's time is excluded from the caller's line only through the callee's own lines; the caller line still contains the call duration. The clock tick length is the `timer_unit`, in seconds, default `1e-6` (microseconds); ticks are integers in the stats. Converting ticks to nanoseconds is `ticks * unit_ns` with overflow checking (`line_cost_ticks_to_ns`, default `LINE_COST_DEFAULT_UNIT_NS = 1000`; `ERR_LINE_COST_OVERFLOW`; unit 0 invalid).

### 4. REPORT COLUMNS

| Column | Rule | Function |
| :--- | :--- | :--- |
| Line # | source line number | from the code object line table |
| Hits | count of `line` events | summed by `line_cost_merge` |
| Time | ticks, scaled by the unit | `line_cost_ticks_to_ns` |
| Per Hit | `time / hits`, blank without hits | `line_cost_per_hit` |
| % Time | `time * 100 / function total` | `line_cost_percent_permille` (permille; time above total invalid) |
| Line Contents | source text | from `linecache` |

`Total time` is the sum of the line times (`line_cost_total_time`); the hottest line is the first maximal one (`line_cost_hottest_line`; empty input invalid). `LineStats` objects from several runs add per line: hits and time add, with `ERR_LINE_COST_OVERFLOW` on 64-bit overflow (`line_cost_merge`). `stripzeros` removes functions with no hits; `summarize` prints only totals; `sort` orders functions by time; `rich=True` colours via the Rich library.

### 5. KERNPROF COMMAND LINE

`kernprof [options] script.py args` or `-m module`. `-l/--line-by-line` use line_profiler (otherwise cProfile), `-b/--builtin` install `profile` into builtins, `-o/--outfile`, `-v/--view` print stats at exit, `-z/--skip-zero`, `-u/--unit`, `-p/--prof-mod` modules to autoprofile, `--prof-imports`, `-s/--setup`, `-c/--config`, `-r/--rich`, `-i/--output-interval`, `-q/--quiet`, `--no-preimports`, `--line-by-line`. Config may come from `pyproject.toml` `[tool.line_profiler]`.

### 6. INTERNALS

`add_function` stores the code object (and, for wrapped functions, patches `__code__` of generator/coroutine helpers). The C struct `LineProfilerObject` holds a dictionary from code object to `LineTiming` arrays; `enable_by_count` keeps a reference count so nested enables are safe. On 3.12 and newer `sys.monitoring` LINE, PY_START and PY_RETURN events replace `PyEval_SetTrace`. The `autoprofile` AST transformer inserts decorators into the target script's functions and imports before running.

### 7. EDGE CASES

A line never executed has zero hits and is shown only with `stripzeros` off; per hit with zero hits is 0 (blank in the text); a profile with total 0 has no percent column; multi-line statements report on the first line; list comprehensions are separate code objects before 3.12.

### 8. PLATFORM AND SECURITY NOTES

All platforms with a C compiler or wheels. Profiling adds large overhead (tens of times). `kernprof` executes the target script; stats files are pickles and must not be loaded from untrusted sources (the Vetra design uses a plain record file).

### 9. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::line_cost_profiler;
$export: { line_cost_ticks_to_ns, line_cost_percent_permille, line_cost_per_hit, line_cost_merge, line_cost_hottest_line, line_cost_total_time };

$fn:"line_cost_per_hit"(uint64 time, uint64 hits, &uint64 out) -> int64 {
    $if (hits == 0) { *out <- 0; $ret 0; }
    *out <- time // hits;
    $ret 0;
}

$fn:"line_cost_merge"(uint64 time_a, uint64 hits_a, uint64 time_b, uint64 hits_b, &uint64 time, &uint64 hits) -> int64 {
    $if (time_a > LINE_COST_MAX_U64 - time_b || hits_a > LINE_COST_MAX_U64 - hits_b) { $ret ERR_LINE_COST_OVERFLOW; }
    *time <- time_a + time_b; *hits <- hits_a + hits_b;
    $ret 0;
}
```

Collection is the `LineProfile` of `core/profiling_inspection` (`profi_line_*`) fed by a line event of the Vetra runtime hook; the clock is `prof_clock_native`; text columns reuse `profi_self_table`.

### 10. REAL CODE (`vetra/std/devtools/profiler`)

Files: `vpi.vtra`, `errors.vtra` (band 11812 to 11819), `stats.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `line_cost_ticks_to_ns` | built | overflow checked |
| `line_cost_percent_permille`, `line_cost_per_hit` | built | column rules |
| `line_cost_merge` | built | `LineStats` addition |
| `line_cost_hottest_line`, `line_cost_total_time` | built | array scans |
| `line_cost_add_function`, `line_cost_enable`, `line_cost_disable`, `line_cost_run` | stub | trace hook |
| `line_cost_print_stats`, `line_cost_dump_stats`, `line_cost_load_stats` | stub | text, files |
| `line_cost_runner_main` | stub | runner |
| autoprofile, IPython extension, TOML config | out-of-scope | AST rewriting, notebook, config format |

### 11. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_LINE_COST_INVALID_ARGUMENT, ERR_LINE_COST_OVERFLOW, ERR_LINE_COST_NOT_IMPLEMENTED,
    ERR_LINE_COST_BUFFER_TOO_SMALL, LINE_COST_DEFAULT_UNIT_NS, LINE_COST_MAX_U64, line_cost_ticks_to_ns,
    line_cost_percent_permille, line_cost_per_hit, line_cost_merge, line_cost_hottest_line, line_cost_total_time, line_cost_add_function, line_cost_enable,
    line_cost_disable, line_cost_run, line_cost_print_stats, line_cost_dump_stats, line_cost_load_stats, line_cost_runner_main };
```

---

## PART 6: LINE RESOURCE (module part `line_resource`, converted from scalene)

- **NOTE**: This specification defines **`$std::devtools::profiler`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.profiler" get .`). It is the reverse engineered conversion of the Python profiler `scalene` (CPU, memory, GPU and copy volume sampling with per line attribution).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case names, `$import`/`$export`, status `int64` returns with registered `ERR_` codes, out parameters). Dunder syntax is converted to the `$xxx` form.
- **NOTE**: The sampler, sample set, exporters, clock and allocation profiler already exist in `$std::core::profiler` and `$std::core::profiling_inspection`; this module imports them and adds only scalene's attribution rules.

#### Table of contents

1. Purpose and public surface
2. Architecture
3. CPU attribution (python, native, system)
4. Memory, leak and copy attribution
5. Command line options and configuration keys
6. Internals: signals, allocator interposition, line mapping
7. Edge cases
8. Platform notes
9. Security notes
10. Converted design in Vetra
11. Real code (`vetra/std/devtools/profiler`)
12. Export declarations (`$export`)

---

### 1. PURPOSE AND PUBLIC SURFACE

Scalene is a sampling profiler that reports for every source line: percent of CPU time spent in Python code, in native code and in system calls, average memory growth and its Python-versus-native split, a memory-use sparkline over time, a copy volume rate in MB/s, GPU utilisation and an optional leak verdict. It is driven by the `scalene` command (`scalene script.py args`, `python -m scalene`), by the module `scalene.scalene_profiler` (`start()`, `stop()`, `enable_profiling()` context manager, class `Scalene` with `main()`, `start()`, `stop()`, `is_done()`) and by the notebook magics `%scrun` and `%%scalene`. Output goes to a text table (`--cli`), HTML (`--html`), JSON (`--json`) or a browser viewer (`--web`, `--viewer`).

### 2. ARCHITECTURE

```
  scalene CLI --> Scalene.main --> runs target under the profiler
                     |
   +-----------------+-------------------------------+
   | signal sampler  | allocator interposer (native) | copy / GPU samplers
   | ITIMER_VIRTUAL  | malloc/free/memcpy hooks      | memcpy hook, NVML
   +--------+--------+---------------+---------------+----------+
            v                        v                          v
        per line stats  (cpu_python, cpu_native, cpu_sys, malloc, free, copy, gpu)
            |
            +--> JSON / HTML / table renderers --> viewer
```

The signal sampler (`ITIMER_VIRTUAL`, plus `ITIMER_REAL` for wall clock) interrupts the interpreter; the handler computes the elapsed interval since the previous signal. Time beyond the nominal sampling interval is native (the interpreter could not run the handler while a C extension held the thread); time the process was not on the CPU (real minus virtual) is system. The allocator interposer is a preloaded shared library (`libscalene` via `LD_PRELOAD` / `DYLD_INSERT_LIBRARIES`) wrapping `malloc`, `free`, `realloc` and `memcpy`; it samples by byte count, not by time.

### 3. CPU ATTRIBUTION

For one sample with elapsed virtual time `v`, elapsed wall time `w` and nominal interval `i`: `python = min(v, i)`, `native = v - python`, `system = w - v`. Per line totals are accumulated per `(file, line)`. Reported percentages are shares of the total of the three for the whole program. `line_resource_time_split` implements the share computation in permille with the rounding remainder added to python so the three always sum to 1000; a zero total is `ERR_LINE_RESOURCE_INVALID_ARGUMENT`.

### 4. MEMORY, LEAK AND COPY ATTRIBUTION

Memory sampling is threshold based. The interposer keeps `mallocs` and `frees` byte counters and raises a sample when `|mallocs - frees|` reaches the window; the default window is the prime `10485767` (a prime avoids lock-step with periodic allocations). A growth sample is recorded when mallocs lead, a shrink sample when frees lead (`line_resource_growth_trigger`, direction constants `SCALENE_DIR_*`). The Python fraction of a line's allocations is told apart by which allocator entered (the Python allocator hook versus the native wrapper): `line_resource_interpreter_fraction`.

The leak detector tracks, per line, how many sampled allocations were never freed. With `m` mallocs and `f` frees the probability of a leak follows Laplace's rule of succession, `1 - (f + 1) / (m - f + 2)`, and a line is reported when it reaches `0.95` (`line_resource_leak_probability`, `line_resource_is_leak`, `LINE_RESOURCE_LEAK_THRESHOLD_PERMILLE = 950`); `f > m` is `ERR_LINE_RESOURCE_BAD_SAMPLE`; the quotient is clamped so the result is never negative. Copy volume counts bytes passed to `memcpy` between samples; the rate is `bytes * 1000 / elapsed_ns` MB/s (`line_resource_copy_rate`).

### 5. COMMAND LINE OPTIONS AND CONFIGURATION KEYS

| Option | Meaning |
| :--- | :--- |
| `--cpu`, `--cpu-only`, `--gpu`, `--memory`, `--stacks` | choose what is collected; stacks adds flame data |
| `--profile-all` | profile every file, not only the program directory |
| `--profile-only P`, `--profile-exclude P` | comma separated path filters |
| `--profile-system-libraries` | include stdlib and site-packages |
| `--reduced-profile` | only lines above thresholds |
| `--outfile F`, `--html`, `--json`, `--cli`, `--web`, `--no-browser`, `--viewer`, `--column-width N` | output control |
| `--cpu-percent-threshold N` | hide lines below N percent |
| `--cpu-sampling-rate S` | sampling interval in seconds |
| `--malloc-threshold N` | memory sample window in bytes |
| `--use-virtual-time` | exclude blocking time (I/O, sleep) |
| `--pid N`, `--ipython`, `--memory-leak-detector`, `--program-path`, `--on`, `--off` | process and mode switches |
| `--suppress-profile-errors`, `--version`, `--help` | housekeeping |

### 6. INTERNALS

The Python side installs a `signal` handler for `SIGVTALRM` and `SIGALRM` and a `sys.setprofile`-free design: line attribution is by walking the interrupted frame to the first frame whose file passes the profile filters. For native samples the interrupted Python line is the one that called into native code. Threads are sampled by a helper thread that queues signals to each thread (`pthread_kill`) because only the main thread runs Python signal handlers. `sys.monitoring` replaces `sys.settrace` style tracing on Python 3.12 and newer for the "line executed" bookkeeping that decides which lines belong to the program. Allocation callbacks communicate with the profiler through a memory-mapped file and a signal (`SIGXCPU`, `SIGXFSZ`, `SIGPROF` family) rather than calling Python from inside `malloc`.

### 7. EDGE CASES

Zero total time (a profile with no samples) must produce no percentages instead of a division; `frees` larger than `mallocs` in a window (memory allocated before profiling started) is rejected as a bad sample; a threshold of zero is invalid; rates with zero elapsed time are rejected; native time can never be negative, so the `min(v, i)` split is clamped; multiprocessing children need their own interposer environment.

### 8. PLATFORM NOTES

Linux and macOS are supported with allocator interposition; Windows lacks the interposer, so memory and copy columns are absent there. GPU counters need NVIDIA NVML or Apple Metal. Containers need no extra capabilities (no ptrace use).

### 9. SECURITY NOTES

`LD_PRELOAD` injection executes native code in the target process; the Vetra design requires a signed interposer. The `--allow-llm` style optimisation feature sends source lines to a remote model: out of scope here, it must be an explicit capability grant. HTML reports embed source text and must escape it.

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::line_resource_profiler;
$export: { line_resource_time_split, line_resource_growth_trigger, line_resource_interpreter_fraction, line_resource_leak_probability, line_resource_is_leak, line_resource_copy_rate };

$const: int64 ERR_LINE_RESOURCE_INVALID_ARGUMENT <- 11780;
$const: int64 ERR_LINE_RESOURCE_NOT_IMPLEMENTED <- 11783;

$fn:"line_resource_time_split"(uint64 interpreter_ns, uint64 native_ns, uint64 system_ns, &uint64 interpreter_pm, &uint64 nat_pm, &uint64 sys_pm) -> int64 {
    $var: uint64 total <- interpreter_ns + native_ns + system_ns;
    $if (total == 0) { $ret ERR_LINE_RESOURCE_INVALID_ARGUMENT; }
    *nat_pm <- native_ns * 1000 // total;
    *sys_pm <- system_ns * 1000 // total;
    *interpreter_pm <- 1000 - *nat_pm - *sys_pm;
    $ret 0;
}
```

The profiler facade follows the package facade `vpi.vtra`: `line_resource_start`, `line_resource_stop`, `line_resource_run_script` drive the `core/profiler` sample set (`prof_sample_add`) from a Vetra timer interrupt; renderers use `prof_export_speedscope`, `prof_export_folded`; per line records use `profi_line_*`. Allocation sampling uses the `AllocProf` wrapper of `core/profiler` as the allocator, so no preloaded library exists.

### 11. REAL CODE (`vetra/std/devtools/profiler`)

Files: `vpi.vtra` (facade), `errors.vtra` (band 11780 to 11787), `core.vtra` (arithmetic), `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `line_resource_time_split` | built | permille split |
| `line_resource_growth_trigger` | built | window rule |
| `line_resource_interpreter_fraction` | built | permille |
| `line_resource_leak_probability`, `line_resource_is_leak` | subset | rule of succession, no per-line velocity |
| `line_resource_copy_rate` | built | MB/s |
| `line_resource_start`, `line_resource_stop`, `line_resource_run_script`, `line_resource_sample_cpu_signal` | stub | signals, process control |
| `line_resource_gpu_sample` | stub | vendor libraries |
| `line_resource_render_html`, `line_resource_render_json` | stub | renderers |
| `line_resource_optimize_with_llm` | out-of-scope | remote model |

### 12. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_LINE_RESOURCE_INVALID_ARGUMENT, ERR_LINE_RESOURCE_BAD_SAMPLE, ERR_LINE_RESOURCE_BUFFER_TOO_SMALL, ERR_LINE_RESOURCE_NOT_IMPLEMENTED,
    ERR_LINE_RESOURCE_PARSE_FAILED, LINE_RESOURCE_DEFAULT_WINDOW, LINE_RESOURCE_LEAK_THRESHOLD_PERMILLE, LINE_RESOURCE_DIR_NONE, LINE_RESOURCE_DIR_GROWTH,
    LINE_RESOURCE_DIR_SHRINK, line_resource_time_split, line_resource_growth_trigger, line_resource_interpreter_fraction, line_resource_leak_probability,
    line_resource_is_leak, line_resource_copy_rate, line_resource_start, line_resource_stop, line_resource_run_script, line_resource_sample_cpu_signal,
    line_resource_gpu_sample, line_resource_render_html, line_resource_render_json, line_resource_optimize_with_llm };
```

---

## PART 7: MEMORY LINE (module part `memory_line`, converted from memory_profiler)

- **NOTE**: This specification defines **`$std::devtools::profiler`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.profiler" get .`). It is the reverse engineered conversion of the Python package `memory_profiler`, which is legacy (upstream is no longer maintained; `memray`, `scalene` and `tracemalloc` replace it).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64` returns with registered `ERR_` codes, out parameters).
- **NOTE**: Memory snapshots and the line record store exist in `$std::core::profiling_inspection` (`profi_mem_*`, `profi_line_*`), allocation profiling in `$std::core::profiler` (`AllocProf`). This module imports them and keeps only the legacy report arithmetic.

#### Table of contents

1. Purpose and public surface
2. Architecture
3. Backends and sampling
4. Line report and the `mprof` files
5. Command line interface (`mprof`)
6. Internals
7. Edge cases
8. Platform and security notes
9. Converted design in Vetra
10. Real code (`vetra/std/devtools/profiler`)
11. Export declarations (`$export`)

---

### 1. PURPOSE AND PUBLIC SURFACE

`memory_profiler` reports the resident memory of a process over time and per source line. API: `memory_usage(proc=-1, interval=0.1, timeout=None, timestamps=False, include_children=False, multiprocess=False, max_usage=False, retval=False, stream=None, backend=None, max_iterations=None)`; the `profile` decorator (`profile(func=None, stream=None, precision=1, backend="psutil")`); `LineProfiler` (`add_function`, `enable`, `disable`, `__call__`, `code_map`), `CodeMap`, `show_results(prof, stream, precision)`, `choose_backend`, `MemTimer`, `TimeStamper`, `exec_with_profiler`, `run_module_with_profiler`, `magic_mprun`, `magic_memit`, `load_ipython_extension`, `memory_profiler.profile`. The `mprof` command (`run`, `plot`, `list`, `clean`, `rm`) records and plots time series.

### 2. ARCHITECTURE

```
 memory_usage --> MemTimer child process --> samples every interval --> pipe --> list of MiB (or max)
 @profile --> LineProfiler trace hook --> sample before each line --> increment per line --> show_results
 mprof run --> writes mprofile_YYYYMMDDHHMMSS.dat --> mprof plot (matplotlib)
```

### 3. BACKENDS AND SAMPLING

`choose_backend` picks the first available among `psutil` (RSS), `psutil_pss`, `psutil_uss` (Linux), `posix` (`ps -o rss` through `subprocess`) and `tracemalloc` (Python-managed bytes only). The posix and /proc paths read the resident set. `/proc/PID/status` contains a line `VmRSS:\t   12345 kB` (`memory_line_parse_vmrss`: the label must match, spaces and tabs are skipped, digits give KiB; a wrong label or no digits is `ERR_MEMORY_LINE_PROFILER_PARSE_FAILED`). `/proc/PID/statm` field two is resident pages; KiB is `pages * page_size / 1024` (`memory_line_pages_to_kib`, page size 0 or overflow invalid). `memory_usage` with `max_usage=True` returns the maximum of the samples (`memory_line_peak`: value and first index; empty input invalid). With `include_children` the child RSS values are added.

### 4. LINE REPORT AND THE `mprof` FILES

Each profiled line row has `Line #`, `Mem usage`, `Increment`, `Occurrences`, `Line Contents`. Memory is sampled in KiB before each line event; `Increment` is the signed change from the previous sample, `cur - prev` (`memory_line_increment`, can be negative). Memory text is MiB with one decimal, rounded half up from KiB: `x10 = (kib * 10 + 512) / 1024`, printed `whole.decimal MiB` (`memory_line_format_mib`, for example 39424 KiB is `38.5 MiB`; too small a buffer is `ERR_MEMORY_LINE_PROFILER_BUFFER_TOO_SMALL`). The `.dat` file holds `CMDLINE` once, then `MEM value timestamp`, `FUNC name start_mem start_ts end_mem end_ts`, `CHLD pid value timestamp` and `MARK` lines.

### 5. COMMAND LINE INTERFACE (`mprof`)

`mprof run [--python] [--interval S] [--include-children] [--multiprocess] [--timestamp] [--backend B] [--output F] script args`; `mprof plot [--title T] [--no-function-ts] [--output F] [--flame] [--slope] [--backend B] [--window W] file`; `mprof list`; `mprof clean`; `mprof rm file...`. `python -m memory_profiler script.py` runs the line profiler on `@profile` functions.

### 6. INTERNALS

`LineProfiler` installs a `sys.settrace` function; for each registered code object it records line events into `CodeMap`, calling the backend for current memory on each. `MemTimer` is a `multiprocessing.Process` sampling in a loop, sending values through a `Pipe` until stopped; it exists because sampling must continue while the target runs a long C call. `TimeStamper` appends start and end timestamps per function for the plot. Overhead is large (every line is sampled).

### 7. EDGE CASES

Samples of equal value report the first index as the peak; the first line has no previous sample so its increment is the memory at that point minus the function entry sample; RSS can shrink, producing negative increments; page sizes other than 4096 (64 KiB pages on some ARM systems) change the statm conversion; processes that exit during sampling lose their last sample.

### 8. PLATFORM AND SECURITY NOTES

Linux, macOS, Windows through `psutil`; `ps` fallback on POSIX. `exec_with_profiler` executes a script. Written `.dat` files contain command lines, which can hold secrets.

### 9. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::memory_line_profiler;
$export: { memory_line_increment, memory_line_format_mib, memory_line_peak, memory_line_parse_vmrss, memory_line_pages_to_kib };

$fn:"memory_line_increment"(uint64 prev_kib, uint64 cur_kib) -> int64 {
    $ret (cur_kib as int64) - (prev_kib as int64);
}

$fn:"memory_line_pages_to_kib"(uint64 pages, uint64 page_size, &uint64 kib) -> int64 {
    $if (page_size == 0 || pages > 18446744073709551615 // page_size) { $ret ERR_MEMORY_LINE_PROFILER_INVALID_ARGUMENT; }
    *kib <- pages * page_size // 1024;
    $ret 0;
}
```

Sampling is `profi_mem_*` snapshots of `core/profiling_inspection`; line records are `profi_line_*`; allocation attribution uses `AllocProf` of `core/profiler`. New code should use those modules or `$std::devtools::memray`; this module exists for migration.

### 10. REAL CODE (`vetra/std/devtools/profiler`)

Files: `vpi.vtra`, `errors.vtra` (band 11828 to 11835), `usage.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `memory_line_increment` | built | signed difference |
| `memory_line_format_mib` | subset | rounding and text, no width padding |
| `memory_line_peak` | built | first maximum |
| `memory_line_parse_vmrss` | built | `/proc` line |
| `memory_line_pages_to_kib` | built | statm conversion |
| `memory_line_memory_usage`, `memory_line_choose_backend` | stub | process reads, backends |
| `memory_line_profile_function`, `memory_line_show_results` | stub | trace hook, text table |
| `memory_line_run`, `memory_line_plot`, `memory_line_list`, `memory_line_clean` | stub | command line, files, plotting |
| magics, `CodeMap`, `.dat` format | out-of-scope | notebook, records, floats |

### 11. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_MEMORY_LINE_PROFILER_INVALID_ARGUMENT, ERR_MEMORY_LINE_PROFILER_PARSE_FAILED, ERR_MEMORY_LINE_PROFILER_BUFFER_TOO_SMALL,
    ERR_MEMORY_LINE_PROFILER_NOT_IMPLEMENTED, memory_line_increment, memory_line_format_mib, memory_line_peak, memory_line_parse_vmrss, memory_line_pages_to_kib,
    memory_line_memory_usage, memory_line_profile_function, memory_line_show_results, memory_line_run, memory_line_plot, memory_line_list, memory_line_clean,
    memory_line_choose_backend };
```

---

## PART 8: STACK SAMPLER (module part `stack_sampler`, converted from py-spy)

- **NOTE**: This specification defines **`$std::devtools::stack_sampler_spy`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.stack_sampler_spy" get .`). It is the reverse engineered conversion of `py-spy`, an out-of-process sampling profiler for Python written in Rust. Its public surface is its command line.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (snake_case, `$import`/`$export`, status `int64` returns with registered `ERR_` codes, out parameters).
- **NOTE**: The sample set and the folded, speedscope and flamegraph exporters exist in `$std::core::profiler`; the live table in `$std::core::profiling_inspection`. This module imports them and adds target process decoding.

#### Table of contents

1. Purpose and public surface
2. Architecture
3. Finding the interpreter and its version
4. Reading stacks and line numbers
5. Command line options
6. Internals: ptrace, `process_vm_readv`, native unwinding
7. Edge cases
8. Platform notes
9. Security notes
10. Converted design in Vetra
11. Real code (`vetra/std/devtools/profiler`)
12. Export declarations (`$export`)

---

### 1. PURPOSE AND PUBLIC SURFACE

`py-spy` attaches to a running Python process (or launches one) without modifying it, samples the stack of every thread at a fixed rate, and reports. Subcommands: `record` (collect then write flamegraph, speedscope, raw folded or chrometrace output), `top` (live table of functions by own and total time), `dump` (one snapshot of every thread's stack, optionally with locals).

### 2. ARCHITECTURE

```
  py-spy -> pid -> /proc/PID/maps + binary symbols -> interpreter state address
          -> loop at rate: suspend (ptrace) -> process_vm_readv structures -> resume
          -> stack traces -> aggregate -> record | top | dump
```

The target is never instrumented: every datum is read from its memory with the interpreter's structure layouts (bindings generated per Python version).

### 3. FINDING THE INTERPRETER AND ITS VERSION

1. Read `/proc/PID/maps`; each line is `START-END PERMS OFFSET DEV INODE PATH` with hexadecimal addresses and a permission string such as `r-xp` (`stack_sampler_parse_maps_line`: start, end, bits `STACK_SAMPLER_PERM_R`=1, `W`=2, `X`=4, `SHARED`=8 for `s`; reversed ranges, bad digits and short lines are `ERR_STACK_SAMPLER_PARSE_FAILED`).
2. Locate the Python binary or `libpythonX.Y` mapping and read its ELF symbols for `_PyRuntime` (3.7 and newer) or `interp_head` (older); a stripped binary falls back to scanning the BSS for a valid-looking interpreter structure.
3. Determine the version: from the library file name (`libpython3.11.so.1.0`) or by reading the `Py_GetVersion` string from memory; the parser takes `MAJOR.MINOR[.PATCH]` and ignores trailing text such as ` (main, ...)` or `+` (`stack_sampler_parse_version`).
4. Pick the layout: supported are 2.3 to 2.7 and 3.3 to 3.13 (`stack_sampler_version_supported`); anything else is `ERR_STACK_SAMPLER_UNSUPPORTED_VERSION`.

### 4. READING STACKS AND LINE NUMBERS

From the interpreter state follow the thread state list; for each thread read the current frame chain (on 3.11 and newer the interpreter frame chain, with the `_PyInterpreterFrame` layout), each frame's code object (`co_name`, `co_filename`, `co_firstlineno`, line table) and the instruction pointer. Line numbers before 3.10 come from `co_lnotab`: a byte string of pairs `(address increment, line increment)` with the line increment a signed byte. Starting at `co_firstlineno`, add address increments until they exceed the instruction offset, applying each line increment (values of 128 and over are negative: `line -= 256 - inc`) (`stack_sampler_line_table_line`; odd length is `ERR_STACK_SAMPLER_INVALID_ARGUMENT`). Python 3.10 uses `co_linetable` with a different encoding, and 3.11 and newer use `co_linetable` locations with varint entries (not built). The sampling period is `1e9 / rate` nanoseconds (`stack_sampler_interval_ns`, default `STACK_SAMPLER_DEFAULT_RATE_HZ = 100`, rate 0 invalid).

### 5. COMMAND LINE OPTIONS

| Option | Applies to | Meaning |
| :--- | :--- | :--- |
| `-p/--pid PID`, trailing `-- command` | all | target process, or launch a command |
| `-r/--rate N` | record, top | samples per second, default 100 |
| `-d/--duration S` | record | seconds, default until exit |
| `-f/--format F` | record | `flamegraph`, `raw`, `speedscope`, `chrometrace` |
| `-o/--output FILE` | record | output path |
| `-n/--native` | all | merge native frames via unwinding |
| `-g/--gil` | record, top | only samples where the thread holds the GIL |
| `-i/--idle` | record, top | include idle threads |
| `-t/--threads` | record | show thread ids |
| `-s/--subprocesses` | record, top | follow child processes |
| `--nonblocking` | all | do not suspend the target (races possible) |
| `-F/--function` | record | aggregate by function, not line |
| `--no-line-numbers` | record | omit line numbers |
| `-l/--locals` | dump | print local variables |
| `-j/--json` | dump | JSON output |
| `--full-filenames` | dump, record | show full paths |
| `-H/--hideprocess` | record | hide process names |
| `--capture`, `--pythonpath` | all | output capture and path hints |

### 6. INTERNALS

Suspension uses `PTRACE_SEIZE`/`PTRACE_INTERRUPT` (or `SIGSTOP`), reads use `process_vm_readv` with a `ptrace` fallback, resume with `PTRACE_DETACH`. Native unwinding uses `libunwind` remote unwinding and symbolises through `addr2line`/gimli. The GIL owner is found by comparing thread states with the `_PyRuntime.gilstate` pointer. Idle detection reads `/proc/PID/task/TID/stat`. Output: collapsed stacks `a;b;c COUNT` for `raw`/flamegraph.

### 7. EDGE CASES

Stack chains torn by a running target (non-blocking mode) are validated (pointer plausibility, depth limits) and the sample is dropped on failure; stripped binaries; PIE and ASLR (offsets from the maps base); Python in a container with a different mount namespace; permissions (`ptrace_scope`).

### 8. PLATFORM NOTES

Linux (x86_64, aarch64, arm, powerpc), macOS (needs root, uses `task_for_pid`), Windows (`ReadProcessMemory`), FreeBSD. Docker needs `--cap-add SYS_PTRACE`.

### 9. SECURITY NOTES

Reading another process requires `CAP_SYS_PTRACE` or the same user with permissive Yama `ptrace_scope`. All target memory is untrusted: every pointer, length and depth is bounded before use.

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::stack_sampler;
$export: { stack_sampler_parse_maps_line, stack_sampler_parse_version, stack_sampler_version_supported, stack_sampler_line_table_line, stack_sampler_interval_ns };

$fn:"stack_sampler_version_supported"(uint64 major, uint64 minor) -> uint64 {
    $if (major == 2 && minor >= 3 && minor <= 7) { $ret 1; }
    $if (major == 3 && minor >= 3 && minor <= 13) { $ret 1; }
    $ret 0;
}

$fn:"stack_sampler_interval_ns"(uint64 rate_hz, &uint64 out) -> int64 {
    $if (rate_hz == 0 || rate_hz > 1000000000) { $ret ERR_STACK_SAMPLER_INVALID_ARGUMENT; }
    *out <- 1000000000 // rate_hz;
    $ret 0;
}
```

Collection becomes a control daemon style call: the process reader is a native service (`stack_sampler_read_process_memory`, a stub until the system call layer exists); aggregation uses the `core/profiler` sample set (`prof_sample_add`, `prof_ss_fold`) and output `prof_export_folded`, `prof_export_speedscope`; `top` uses `profi_self_table`.

### 11. REAL CODE (`vetra/std/devtools/profiler`)

Files: `vpi.vtra`, `errors.vtra` (band 11804 to 11811), `target.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_profiler`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `stack_sampler_parse_maps_line`, `stack_sampler_hexval` | built | maps line decoding |
| `stack_sampler_parse_version`, `stack_sampler_digits`, `stack_sampler_version_supported` | built | version rules |
| `stack_sampler_line_table_line` | subset | pre 3.10 table only |
| `stack_sampler_interval_ns` | built | rate to period |
| `stack_sampler_record`, `stack_sampler_top`, `stack_sampler_dump` | stub | process access |
| `stack_sampler_read_process_memory`, `stack_sampler_find_interpreter_state`, `stack_sampler_native_unwind` | stub | ptrace, ELF, unwinder |
| `stack_sampler_render_flamegraph`, `stack_sampler_render_viewer_json` | stub | renderers (reuse `core/profiler` exporters) |

### 12. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_STACK_SAMPLER_INVALID_ARGUMENT, ERR_STACK_SAMPLER_PARSE_FAILED, ERR_STACK_SAMPLER_UNSUPPORTED_VERSION, ERR_STACK_SAMPLER_NOT_IMPLEMENTED,
    ERR_STACK_SAMPLER_BUFFER_TOO_SMALL, STACK_SAMPLER_PERM_R, STACK_SAMPLER_PERM_W, STACK_SAMPLER_PERM_X, STACK_SAMPLER_PERM_SHARED, STACK_SAMPLER_DEFAULT_RATE_HZ,
    stack_sampler_hexval, stack_sampler_parse_maps_line, stack_sampler_digits, stack_sampler_parse_version, stack_sampler_version_supported, stack_sampler_line_table_line,
    stack_sampler_interval_ns, stack_sampler_record, stack_sampler_top, stack_sampler_dump, stack_sampler_read_process_memory, stack_sampler_find_interpreter_state,
    stack_sampler_native_unwind, stack_sampler_render_flamegraph, stack_sampler_render_viewer_json };
```
