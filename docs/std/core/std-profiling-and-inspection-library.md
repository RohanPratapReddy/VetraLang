# STANDARD PROFILING & INSPECTION LIBRARY: SAMPLING VERSUS TRACING, LINE-LEVEL ATTRIBUTION, NATIVE & GPU TIME, ATTACH, ALLOCATION TRACEBACKS, EXPORT FORMATS & QUICK BENCHMARKS ($std::profiler::inspect)

- **NOTE**: This specification is the **sibling** of [`std-profiler-library.md`](std-profiler-library.md). It does **not** replace it and does not redefine anything in it. `$std::profiler` already specifies CPU/GPU/RAM/VRAM telemetry, PMU counters, the statistical benchmark engine (`bench`), the signal-free sampling profiler (`SamplingProfiler`, `fold_stacks`, `top_functions`), tracing spans, the statistical allocation profiler (`AllocProfiler`), leak and drift detection, Big-O estimation, DL traces and the `$@` decorators. This document specifies **what was missing** after comparing that library with the surveyed Python tooling (Scalene, Memray, pyinstrument, py-spy, `cProfile`, `timeit`, `tracemalloc`, `line_profiler`, `pytest-benchmark`) and with `perf` and Valgrind: the sampling-versus-deterministic comparison with measured evidence, wall-clock and async-aware attribution, **line-level** CPU plus memory plus copy-volume attribution, the native-code and GPU split, **attaching** to a running process, **allocation tracebacks** and peak attribution, the exact **export formats** (speedscope, pprof, Chrome trace, callgrind, collapsed stacks), and the quick **in-code helpers** (`Stopwatch`, `time_it`, `traced_memory`).
- **NOTE (status)**: **DESIGN**. Nothing in this document is implemented. The only numbers presented as measured are the CPython overhead figures of Section 2.3, taken with the interpreter's own `cProfile`, `tracemalloc` and `timeit` on the development host (no packages installed). Vetra budgets elsewhere in this document are **design targets**.
- **NOTE (reuse)**: errors are the existing [`ProfilerError`](std-profiler-library.md#151-error-enum-profilererror-e11000e11005) (`E11000..E11005`) plus the new `ProfInspectError` (`E14530..E14549`, Section 13); overhead classes, `$handle[T]`, `$tier0_cache` rings, `SampleSet`, `StackSample`, `SpanId`, `TraceFormat` and `ReportFormat` are those of the base document. The benchmark **harness** (`$bench`, regression gates, baselines) is [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) Section 2; this document only adds the in-code helpers that complement it.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard and strict snake_case. Foreign-language code appears only as tables and prose.
- **NOTE (siblings)**: [`std-lint-and-analysis-library.md`](std-lint-and-analysis-library.md) (static analysis, dead code), [`std-syntax-highlighting-library.md`](std-syntax-highlighting-library.md) (used to colour source listings in line reports), [`std-debug-library.md`](std-debug-library.md) (attach and inspection by a debugger), [`std-testing-library.md`](std-testing-library.md) (test decorators that wrap the budgets of Section 7.6).

## Table of contents

1. Update-versus-new decision: what exists, what this document adds
2. Sampling, deterministic tracing, instrumentation, statistical memory: comparison and measured evidence
3. Time domains: CPU, wall, off-CPU, async-aware attribution
4. Line-level attribution: CPU, memory growth, copy volume
5. Native code and GPU time: frame classes and correlation
6. Attaching to a running process; live views
7. Memory: allocation tracebacks, leaks, peak attribution, lifetimes
8. Export and import formats
9. Quick in-code helpers (`Stopwatch`, `time_it`, `traced_memory`)
10. Instruction-level simulation (Valgrind-class), design only
11. Overhead budgets, determinism, thread-safety
12. Export declarations (`$export`)
13. Errors: `ProfInspectError` (`E14530..E14549`)
14. Parity and migration tables
15. Tests and benchmarks
16. Corrections to the source survey
17. PENDING conventions `R13-PROF-nn`

---

# 1. UPDATE-VERSUS-NEW DECISION

`std-profiler-library.md` (1041 lines) was read in full. **Decision: keep it as the base and add this sibling**; the base already covers CPU and memory profiling, so rewriting it would only duplicate. The table records what is covered and what this document adds.

| Topic of the survey | Already in `$std::profiler` | Added here |
| :--- | :--- | :--- |
| CPU time, wall time, percentiles, cycles | `TimingStats`, `CpuMonitor`, `timer` namespace (section 1.1, 3, 4) | time **domains** and async-aware attribution (3) |
| statistical sampler (signal-free, `perf_event_open`) | `SamplingProfiler`, `SamplerConfig.wall_clock`, `fold_stacks`, `top_functions` (11C) | the comparison with deterministic tracing and when each is right (2); line resolution (4) |
| deterministic call counts and timings | spans (`span_begin`/`span_end`), `$@ Profile` | call-graph **tracer** with exact call counts and `pstats`-style tables (2.2) |
| line-by-line CPU, memory growth, copy volume | none | `LineProfiler` (4) |
| native-code versus managed time, GPU time per line | PMU and GPU counter tables (11D) | `FrameClass`, native/GPU split, launch correlation (5) |
| attach to a live PID, `top`-like live view | none (`HookProfilerBridge` instruments cooperating code only) | `AttachSession`, `LiveTop` (6) |
| allocation profiler | `AllocProfiler` (statistical, `snapshot`/`compare`), `LeakDetector` (ledger, drift, cycles) | **allocation tracebacks** for live blocks, peak attribution, lifetime histograms, native interposition, growth diff (7) |
| flame graph and trace export | `TraceFormat` enum; `fold_stacks` | the **byte-level shape** of speedscope, pprof, Chrome trace, callgrind, collapsed stacks; importers; renderers (8) |
| quick in-code benchmarks | `bench`, `benchmark_fn`, `$bench` | `Stopwatch`, `time_it`, `repeat`, `autorange`, `traced_memory`, `peak_scope` (9) |
| `valgrind` / callgrind / massif parity | table row in 15.3 only | instruction-level simulation design (10) |

Cross-links back to this document are inserted in `std-profiler-library.md` as "see also" lines (header note and Section 15.3).

---

# 2. SAMPLING, DETERMINISTIC TRACING, INSTRUMENTATION, STATISTICAL MEMORY

## 2.1 Four ways to observe a program

| Technique | How it observes | Cost grows with | Bias | Blind spots | Vetra API |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Sampling** (py-spy, pyinstrument, `perf record`, Scalene time) | interrupts or reads the stack at a fixed rate (Hz) | **time** (rate x depth) | statistical error `~ 1/sqrt(n)`; lockstep with periodic work if the rate is a round number (hence `99` Hz); safepoint bias when sampling only at safe points | calls shorter than the period; **no exact call counts** | `SamplingProfiler` (base 11C), `LineProfiler` (4) |
| **Deterministic tracing** (`cProfile`, `profile`, `sys.setprofile`, Valgrind callgrind) | hooks every call and return | **number of calls** | high overhead and distortion for call-dense code (inlined functions become expensive) | time inside one long function is attributed whole; no line detail | `CallTracer` (2.2) |
| **Instrumentation** (spans, `tracing`, OpenTelemetry) | the program marks regions itself | number of marked regions | none for unmarked code; marks are explicit | everything not marked | spans (base 11C) |
| **Statistical memory sampling** (Scalene memory, `dhat`, heaptrack with sampling) | records one in `N` allocated bytes with stack | **bytes allocated** | unbiased by size weighting (a block of `s` bytes is sampled with probability `1 - exp(-s/N)`) | tiny short-lived allocations are rarely seen | `AllocProfiler` (base 11C) |
| **Exact allocation tracking** (Memray, `tracemalloc`) | interposes the allocator, records every block | **number of allocations** and stack depth | none (complete) | cost; memory held by the tracker itself | `MemTracer` (7) |

## 2.2 `CallTracer`: the deterministic profiler Vetra was missing

`std-profiler-library.md` is deliberately statistical ("`profile_code` ... statistical, not deterministic tracing", base Section 15.4). Deterministic tracing still answers questions a sampler cannot (how **many** times is `f` called, exact caller-callee edges for tests). It is therefore added as a **separate, explicitly costly** tool:

```vetra
$struct: CallEdge { u64 caller_symbol; u64 callee_symbol; u64 calls; u64 total_ns; u64 self_ns; }

$struct: CallProfile {
    $list[CallEdge] edges;
    $map[u64, str] symbols;          # symbol id -> qualified name
    u64 duration_ns;
    u64 calibrated_overhead_ns;      # per call, subtracted from every edge (as cProfile does with its calibration constant)
    bool inlined_attribution;        # true when frames hidden by inlining were attributed to the outermost non-inlined function
}

$class: "CallTracer" {
    $fn:"start"(TracerConfig cfg) -> Result[void, ProfilerError];           # ERR_PROF_SESSION_ALREADY_ACTIVE if another exclusive tracer is active
    $fn:"stop"() -> $handle[Result[CallProfile, ProfilerError]];
    $fn:"table"(&CallProfile p, SortKey key, u32 limit) -> str;             # pstats-style: ncalls, tottime, percall, cumtime, filename:function
    $fn:"callers_of"(&CallProfile p, str symbol) -> $list[CallEdge];
    $fn:"callees_of"(&CallProfile p, str symbol) -> $list[CallEdge];
}

$struct: TracerConfig {
    bool include_native;            # also trace `$extern` calls (as c_call events)
    bool per_routine;               # separate profiles per `$routine` id
    $list[str] only_packages;       # restrict instrumentation to these packages (reduces cost)
    u32 max_symbols;                # budget, default 1_000_000 (ERR_PROFI_BUDGET_EXCEEDED)
}
$enum: SortKey : u8 { Calls = 0, SelfTime = 1, CumulativeTime = 2, Name = 3 }
```

Mechanism: probe sites patched in through the `$std::hooks` function-entry/exit probes (base Section 14), **armed only for the session** (zero instructions when disarmed). Because probing every call perturbs timing, `CallTracer` is **never** used for time ranking in the default workflow: use it for call counts and edges, and cross-check time with the sampler (the `vetra profile --cpu` default). A report that mixes both labels each column with its source.

## 2.3 Measured evidence for the Python figures of the survey

The survey asserts that older profilers "slow code down by 10x to 1,000x". Measured with the interpreter's own tools (CPython 3.14.4, one run each of identical workloads; ratios of wall time to an unprofiled run; indicative only, not a benchmark):

| Tool / mode | Workload | Slowdown |
| :--- | :--- | :-: |
| `cProfile` (deterministic) | loop-dominated function (few calls) | about 1.1x to 1.3x |
| `cProfile` | call-dominated recursion (`fib(24)`) | about 6x |
| in-process sampler at 99 Hz (a thread reading the frame table) | the same mixed workload | about 1.0x (within noise) |
| `tracemalloc`, 1 frame per allocation | allocation-heavy integer loop | about 7x to 9x |
| `tracemalloc`, 10 or more frames | same loop | about 50x |

Conclusions that shape this design: (1) deterministic tracing overhead is **proportional to call density**, not a fixed multiple, so the claim is wrong for loop-dominated code and understated for tight recursion in a compiled language where calls are nanoseconds; (2) exact allocation tracking with deep stacks **is** very expensive on allocation-heavy code, which is the reason `AllocProfiler` is statistical by default and `MemTracer` (7) offers `stack_depth` and `sample_rate_bytes` controls; (3) a sampler's overhead is independent of the program's call or allocation density, which is why base 1.3 can budget `<= 1 percent CPU` at 99 Hz.

## 2.4 Choosing (decision table)

| Question | Use |
| :--- | :--- |
| where does the time go in a production-like run | `SamplingProfiler` (CPU or wall) |
| why is this request slow including waiting | wall-clock sampling with async attribution (3) |
| which line of this function is hot | `LineProfiler` (4) |
| how many times is it called, who calls it | `CallTracer` (2.2) |
| is this slice of code faster after my change | `bench` of the base document, then the regression gate of the testing engine |
| memory is growing | `MemTracer` snapshots and `diff` (7) |
| which allocation site holds the peak | `MemTracer.peak_report` (7.3) |
| a process in production is spinning | `AttachSession` (6) |
| hardware cause (cache, branches) | `CpuMonitor` PMU events (base 11D), `perf` parity |
| exact instruction counts, cache simulation, no noise | `SimProfiler` (10) |

---

# 3. TIME DOMAINS

```vetra
$enum: TimeDomain : u8 {
    Cpu = 0,            # on-CPU time of the thread (CPU clock samples)
    Wall = 1,           # elapsed time including blocking (wall-clock samples, base SamplerConfig.wall_clock = true)
    OffCpu = 2,         # time blocked or descheduled, attributed to the blocking call site
    Async = 3           # wall time of a routine, with await time attributed to the awaiting call path
}

$struct: DomainSample { TimeDomain domain; u64 weight_ns; $list[u64] frames; u64 routine_id; Option[WaitReason] wait; }
$enum: WaitReason : u8 { None = 0, Lock = 1, Channel = 2, Io = 3, Sleep = 4, HandleAwait = 5, Join = 6, Gpu = 7, PageFault = 8, Scheduler = 9 }
```

**Async-aware attribution** (pyinstrument parity, which attributes `asyncio` waits to the awaiting code). A Vetra routine that awaits a `$handle[T]` is parked and consumes no CPU; a CPU sampler sees nothing and a plain wall sampler sees the **scheduler** rather than the logical call path. `Async` domain samples therefore record, for a parked routine, the stack **captured at the park point** (cheap: the routine's saved frame chain is already in its slab, base `include_routine_ids`) and charge the wait time to it, with `wait` naming the cause (`HandleAwait` carries the awaited handle's creation site). The reports (`wait_tree`) then show `request -> db.query (3.2 s waiting for handle created at store.vtra:88)` instead of "idle".

Idle filtering: samples whose leaf is the scheduler's idle loop are dropped unless `include_idle` is set (htop-style). Domain mixing in one report is allowed only through separate columns, never summed (CPU 40 percent and wall 100 percent of the same interval are different quantities).

---

# 4. LINE-LEVEL ATTRIBUTION (`$std::profiler::line`)

The base library resolves samples to **functions** (`top_functions`). Scalene and `line_profiler` resolve to **lines**; Scalene additionally splits managed-versus-native time, memory growth and copy volume per line. Vetra resolves lines from the compiler's debug line table (DWARF `.debug_line` in the object and the VBF source map, [`../../engines/debug-engine.md`](../../engines/debug-engine.md) Section 4.1 for the unwinder), so no program change and no per-line instrumentation is needed.

```vetra
$struct: LineKey { u32 file_id; u32 line; u32 inline_depth; }

$struct: LineRecord {
    LineKey key;
    u64 cpu_vetra_ns;               # samples whose leaf frame is Vetra code on this line
    u64 cpu_native_ns;              # time in `$extern`/foreign/runtime code called from this line (self + callees)
    u64 gpu_ns;                     # device time of kernels launched from this line (Section 5)
    u64 wall_blocked_ns;            # Wall/OffCpu domain time attributed to this line
    i64 mem_net_bytes;              # sampled net allocation growth attributed to the line (alloc minus free of its blocks)
    u64 mem_peak_bytes;             # contribution to the high-water mark
    u64 copy_bytes;                 # bytes moved by memcpy-class operations and `$vmem` tier migrations triggered here
    f64 copy_mb_per_s;
    u32 samples;                    # statistical weight; the report shows the count so noise is visible
}

$struct: LineProfileConfig {
    u32 hz;                         # default 99
    bool memory;                    # enable the allocation sampler (rate below)
    u32 alloc_sample_rate_bytes;    # default 524288; Scalene-style threshold sampling
    bool copy_volume;               # interpose memcpy/memmove and `$vmem` migration events
    bool gpu;                       # correlate kernel launches (Section 5)
    $list[str] only_files;          # report filter, never an instrumentation filter
    u32 min_samples;                # lines below this are folded into "other" (default 3)
}

$struct: LineProfile { $map[u32, $list[LineRecord]] by_file; u64 duration_ns; u64 total_samples; u32 dropped; }

$class: "LineProfiler" {
    $fn:"start"(LineProfileConfig cfg) -> $handle[Result[void, ProfilerError]];
    $fn:"stop"() -> $handle[Result[LineProfile, ProfilerError]];
    $fn:"report_text"(&LineProfile p, u32 file_id, &SourceFile src, bool color) -> str;       # annotated source; colours via the highlighter
    $fn:"hottest"(&LineProfile p, u32 n, LineMetric m) -> $list[LineRecord];
    $fn:"merge"(&$list[LineProfile] runs) -> LineProfile;                                       # combine several runs (variance by line)
}
$enum: LineMetric : u8 { CpuVetra = 0, CpuNative = 1, Gpu = 2, MemNet = 3, MemPeak = 4, CopyBytes = 5, WallBlocked = 6 }
```

Rules (normative):

1. **Resolution**: each sample's leaf PC maps through the line table; inlined frames carry `inline_depth` and the report attributes to the **outermost source line that the user wrote** by default (`--inline=expand` shows the inlined callee lines).
2. **Statistical honesty**: every line carries `samples`; the text report prints the count next to each percentage and marks lines under `min_samples` as noise. A line with fewer than 3 samples is not ranked.
3. **Native split**: `cpu_native_ns` is time inside frames of class `Native`/`Foreign`/`Runtime` (Section 5) *called from* the line; an arithmetic-heavy library call that dominates a line is therefore visible as "native", the case where optimising the Vetra line is pointless (Scalene's most useful distinction, which needs no special treatment in a compiled language other than frame classification).
4. **Memory per line**: `mem_net_bytes` uses threshold-based sampling (a sample fires each time `alloc_sample_rate_bytes` have been allocated; the sample charges the **allocation site** and later frees of that block credit it back), giving per-line **net growth** and a leak signal without recording every allocation.
5. **Copy volume** (Scalene's "silent copy" detector): bytes moved by `memcpy`-class calls and by `$vmem` tier migrations (`$tier2` to `$tier1`, host to device) are charged to the line that caused them (`$ret` of a large struct by value, an accidental `.clone()`, an implicit host-device transfer). `copy_mb_per_s` over the line's wall time above `lint.perf.copy_threshold` is flagged in the report; the static counterpart is the lint `needless_copy` ([`std-lint-and-analysis-library.md`](std-lint-and-analysis-library.md) Section 4.4).
6. **Determinism**: two runs differ statistically, never structurally; `merge` reports per-line variance. The report ordering is by metric then by `(file, line)` for ties.

---

# 5. NATIVE CODE AND GPU TIME

## 5.1 Frame classes

```vetra
$enum: FrameClass : u8 {
    Vetra = 0,          # compiled or interpreted Vetra code
    Runtime = 1,        # scheduler, allocator, `$vmem` manager, GC-free runtime services
    Native = 2,         # `$extern` C-ABI code, system libraries
    Foreign = 3,        # `$lang` bridges (a foreign interpreter running inside the process)
    Kernel = 4,         # GPU/TPU kernel (device side)
    Os = 5,             # kernel-mode time (syscalls, page faults), from `perf` or the OS accounting
    Idle = 6
}
$struct: ClassifiedFrame { u64 address; str symbol; FrameClass class; Option[SourceLoc] loc; bool inlined; }
```

Classification is by address range: Vetra module images (known to the runtime's module table), the runtime's own mappings, other shared objects (by `dl_iterate_phdr`-style walk), foreign-bridge arenas (declared by the bridge, [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Section 3), device kernels (from the driver event stream). A report for a mixed workload therefore always states how the CPU time splits across classes, e.g. `Vetra 22 %, Native 68 %, Runtime 7 %, Os 3 %`.

## 5.2 GPU time

Host sampling cannot see device time; CUPTI-class and rocprofiler-class interfaces produce **asynchronous** kernel and copy records with a **correlation id** shared with the host-side launch call ([`std-profiler-library.md`](std-profiler-library.md) Section 11D lists the counters; absence of the runtime is `ERR_PROF_GPU_CUPTI_UNAVAILABLE`).

```vetra
$struct: GpuActivity {
    u64 correlation_id;             # equals the id captured at the host launch call
    str kind;                       # "kernel", "memcpy_h2d", "memcpy_d2h", "memcpy_d2d", "memset"
    str name;
    u64 start_ns;                   # device timestamp converted to the host clock by the calibrated offset
    u64 end_ns;
    u32 device_id;
    u32 stream_id;
    u64 bytes;                      # for copies
}

$class: "GpuCorrelator" {
    $fn:"attach"(&LineProfiler p) -> Result[void, ProfInspectError];
    $fn:"launch_site"(u64 correlation_id) -> Option[LineKey];             # the host line that issued the launch
    $fn:"overlap"(&$list[GpuActivity] a, u32 device) -> OverlapStats;      # kernel/copy overlap, idle gaps, stream concurrency
}
$struct: OverlapStats { f64 busy_pct; f64 copy_hidden_pct; f64 idle_gap_ms_p99; u32 concurrent_streams_max; }
```

Rules: a kernel's `gpu_ns` is charged to the **launch line** (so the same report that shows host lines shows device cost); the clock offset between device and host timestamps is **calibrated per session** (a handshake of `N` host/device timestamp pairs; the median offset, with drift tracked) and the calibration error is part of the report (`+- x us`); if a correlation id has no host launch (record lost) the activity is shown as `gpu_unattributed` with count and time (`ERR_PROFI_GPU_CORRELATION_LOST` as a warning). Device time is **never** added to CPU time: wall-clock of the launching routine includes it only when the routine awaited the stream.

---

# 6. ATTACHING TO A RUNNING PROCESS; LIVE VIEWS (`$std::profiler::attach`)

py-spy attaches to an existing PID with no code change by reading the target's memory and walking its interpreter structures. A compiled Vetra process has no interpreter structures, so attach is specified in terms of two **cooperating** facilities of the Vetra runtime:

1. a **read-only introspection channel**: the runtime exports a versioned *debug-offsets table* (symbol `vetra_debug_offsets`, a fixed-layout record naming where the routine table, the module table, the line tables and the stack-walker CFI live), the analogue of the table py-spy needs for each CPython version; and
2. the **debug-engine attach path** ([`../../engines/debug-engine.md`](../../engines/debug-engine.md) Section 1.3 and the `vetra debug` attach flow) for the privileged stop-and-read operation.

```vetra
$enum: AttachMode : u8 { Blocking = 0, NonBlocking = 1 }
$struct: AttachConfig {
    u32 pid;
    AttachMode mode;                 # Blocking: stop the target for each sample (exact consistency); NonBlocking: read while running (may see torn frames, retried)
    u32 hz;                          # default 99
    bool include_native;
    bool include_idle;
    bool subprocesses;               # follow children (`--inherit`)
    TimeDomain domain;
}

$class: "AttachSession" {
    $fn:"open"(AttachConfig cfg) -> $handle[Result[AttachSession, ProfInspectError]];
    $fn:"sample_for"(u64 duration_ns) -> $handle[Result[SampleSet, ProfInspectError]];     # a SampleSet of the base document: feeds fold_stacks, export_trace
    $fn:"dump"() -> $handle[Result[$list[StackTrace], ProfInspectError]];                  # one stack per routine/thread now (py-spy dump)
    $fn:"live"(&LiveTopSink sink) -> $handle[Result[void, ProfInspectError]];             # periodic aggregated view
    $fn:"close"() -> void;                                                                  # always releases the target (never leaves it stopped)
}

$struct: StackTrace { u64 routine_id; str name; $list[ClassifiedFrame] frames; str state; }   # state: running, parked(WaitReason), runnable

$class: "LiveTop" {
    $fn:"render"(&TopSnapshot s, u16 cols, u16 rows) -> Text;              # table: own%, total%, own time, total time, function; for the TUI library
    $fn:"run_tui"(AttachConfig cfg) -> $handle[Result[void, ProfInspectError]];   # interactive: sort keys, pause, reset, per-routine filter
}
```

| Requirement | Rule |
| :--- | :--- |
| privilege | the OS gate applies (`ptrace` scope on Linux, task-port rights on macOS, debug privilege on Windows); a refusal is `ERR_PROFI_ATTACH_DENIED` with the OS cause and the way to relax it, never a silent fallback to partial data |
| non-Vetra target | no `vetra_debug_offsets` symbol: `ERR_PROFI_ATTACH_NO_RUNTIME` (native-only profiling of a foreign process is the job of `perf`; the library can drive `perf_event_open` with `pid` as in base 11C but then only addresses and symbols are available) |
| version | the offsets table carries a layout version; a newer-than-known version is `ERR_PROFI_ATTACH_VERSION_MISMATCH` |
| target safety | blocking mode stops the target for at most `max_stop_us` per sample (default 200) and sheds samples beyond a stop-time budget (2 percent of wall time); `close` and a crash of the profiler release the target (the stop is a bounded `PTRACE_INTERRUPT`-class operation with an always-resume guard) |
| live view | `LiveTop` is a terminal screen of the TUI library ([`../devtools/base/std-devtools-tui-library.md`](../devtools/base/std-devtools-tui-library.md)); with no TTY it prints periodic plain text lines |
| security | attach reads memory; it requires the same capability as a debugger and is subject to the sandbox and audit rules of the debug engine; secrets in the target's memory are **not** captured (only stack addresses, symbols and routine states are read, never heap data) |

CLI mapping (**PENDING R13-PROF-05**, the CLI document is not edited): `vetra profile --attach=<pid> [--duration] [--nonblocking]`, `vetra profile top --pid=<pid>`, `vetra profile dump --pid=<pid>`.

---

# 7. MEMORY: ALLOCATION TRACEBACKS, LEAKS, PEAK ATTRIBUTION (`$std::profiler::memtrace`)

## 7.1 What the base library has and what it lacks

The base `AllocProfiler` is **statistical** and keyed by `stack_hash` (`AllocSite`); `LeakDetector` keeps a stack-hashed ledger with before/after diffs, cycle scan and drift detection. Missing: the **full traceback of each live block** at the moment of interest, exact tracking when the user wants it, attribution of the **high-water mark**, **lifetime** distributions, and visibility of **native** allocations. The survey makes the point with Python's `tracemalloc`, which is "blind to non-Python memory": confirmed on the development host, where a 50 MB `malloc` made through the C library was invisible to `tracemalloc` (traced size grew by 32 bytes), while the same tool reported the Python dictionary's 13.0 MB current and 14.7 MB peak for 100 000 string entries. Vetra's allocator hooks see `$vmem` and the Vetra heap; native allocations from `$extern` code need **interposition**.

## 7.2 `MemTracer`

```vetra
$struct: MemTraceConfig {
    u32 stack_depth;                 # frames kept per allocation (default 16; 0 = site id only)
    u32 sample_rate_bytes;           # 0 = exact (every allocation), else threshold sampling as AllocProfiler
    bool native_interpose;           # interpose malloc/free/mmap of loaded native libraries (Section 7.5)
    bool track_vmem_tiers;           # attribute tier ($tier0..$tier5) and migrations
    bool track_gpu;                  # device allocations (cudaMalloc-class), base MemoryDomain::GpuGlobalVram
    u64 max_tracker_bytes;           # self-limit (the tracker's own memory); beyond it: ERR_PROFI_BUDGET_EXCEEDED, tracking degrades to sampling
    bool keep_freed;                 # keep records of freed blocks for lifetime statistics (costly)
}

$struct: LiveBlock { u64 address; u64 size; MemoryDomain domain; u64 alloc_ns; u64 stack_id; bool native; u8 tier; }

$struct: AllocTrace { u64 stack_id; $list[ClassifiedFrame] frames; }

$struct: MemSnapshot {
    u64 taken_ns;
    u64 live_bytes; u64 live_blocks;
    u64 peak_bytes;                  # high-water mark so far
    $list[LiveBlock] blocks;         # only when requested (`full`), else aggregated by site
    $map[u64, AllocTrace] traces;
    $list[SiteTotals] sites;
}
$struct: SiteTotals { u64 stack_id; u64 live_bytes; u64 live_blocks; u64 total_bytes; u64 total_blocks; u64 peak_bytes; u64 mean_lifetime_ns; }

$class: "MemTracer" {
    $fn:"start"(MemTraceConfig cfg) -> Result[void, ProfilerError];
    $fn:"snapshot"(bool full) -> MemSnapshot;                                              # COMPUTE: consistent view (epoch-based)
    $fn:"stop"() -> $handle[Result[MemSnapshot, ProfilerError]];
    $fn:"diff"(&MemSnapshot before, &MemSnapshot after, u32 limit) -> $list[GrowthSite];   # sorted by net growth; Err(ERR_PROFI_SNAPSHOT_MISMATCH) across sessions
    $fn:"peak_report"() -> PeakReport;                                                     # Section 7.3
    $fn:"lifetimes"() -> LifetimeHistogram;                                                # log2 buckets of block lifetime, per site
    $fn:"leaks_at_exit"() -> $list[SiteTotals];                                            # blocks still live at stop, with their tracebacks
    $fn:"top_by"(&MemSnapshot s, SiteMetric m, u32 n) -> $list[SiteTotals];
    $fn:"fragmentation"() -> FragmentationReport;
}
$struct: GrowthSite { u64 stack_id; i64 delta_bytes; i64 delta_blocks; AllocTrace trace; }
$enum: SiteMetric : u8 { LiveBytes = 0, TotalBytes = 1, PeakBytes = 2, Blocks = 3, MeanLifetime = 4 }
```

## 7.3 Peak attribution

Memray's most used report is the flame graph **at peak** rather than at exit: the question "what held the memory when the process was largest" has a different answer than "what is still allocated at the end". `MemTracer` keeps, besides the current ledger, the identity of the **snapshot at which `live_bytes` was maximal** (updated lazily: when `live_bytes` exceeds the stored peak by `peak_resolution_bytes`, default 1 MiB, the ledger is copied copy-on-write into the peak slot). `peak_report` returns that snapshot's sites. A workload that grows to 8 GiB and frees everything shows an empty `leaks_at_exit` and a full `peak_report`.

```vetra
$struct: PeakReport { u64 peak_bytes; u64 peak_at_ns; $list[SiteTotals] sites_at_peak; $map[u64, AllocTrace] traces; }
```

## 7.4 Leak detection workflow (tracebacks included)

1. `start` with `stack_depth >= 8`, `sample_rate_bytes = 0` (exact) for short runs or the default sample rate for long ones.
2. Reach a **steady state**, take `s1 <- snapshot(false)`, run the suspected operation `N >= 5` times, take `s2`.
3. `diff(s1, s2)` lists sites with positive net growth; **a leak is growth that is proportional to `N`** (the slope test of the base library's `check_steady_state_drift`). Each result carries its allocation traceback.
4. `lifetimes()` separates a leak (block lifetimes right-skewed to "until exit") from a cache (bounded plateau) and from fragmentation (`fragmentation()`: free bytes inside live arenas).
5. For reference cycles of `Shared[T]` use the base `LeakDetector` cycle scan (`LeakKind::RefCountCycle`), which this tracer does not duplicate.

## 7.5 Native allocations

| Mechanism | Used when | Cost | Limits |
| :--- | :--- | :--- | :--- |
| symbol interposition of `malloc`, `calloc`, `realloc`, `free`, `mmap`, `munmap`, `posix_memalign` in loaded libraries (GOT/PLT patching or a preloaded shim chosen by the loader) | dynamic linking | one hook per call (`<= 20 ns` base budget) | static allocators and custom pools inside a library are seen only at their `mmap` level |
| `$extern` call boundary accounting | any native call | none | records only net `$vmem` change across the call, no per-block data |
| OS accounting (`mallinfo`-class, RSS) | fallback | negligible | no site attribution: `ERR_PROFI_NATIVE_INTERPOSE_FAILED` explains the downgrade |

`LiveBlock.native` marks the origin so reports can state "68 percent of live bytes at peak were allocated by native code".

## 7.6 Budgets as test assertions

`@limit_memory` and `@limit_allocations` (decorators of [`std-testing-library.md`](std-testing-library.md), parity with `pytest-memray`) are thin wrappers over `MemTracer`: they start a scoped tracer, run the test body and fail with the top allocation sites when `peak_bytes` or the block count exceeds the limit. The error is reported through the testing library's assertion path; this library only provides `peak_scope` (Section 9).

---

# 8. EXPORT AND IMPORT FORMATS (`$std::profiler::export`)

The base `TraceFormat` enum names six formats without specifying their bytes. This section fixes **what each carries** and how the base structures map. All exporters are COMPUTE into a buffer plus ASYNC file write (error `ERR_PROF_TRACE_EXPORT_FAILED` of the base).

| Format | Container | Fields used from the library | Fidelity notes |
| :--- | :--- | :--- | :--- |
| **collapsed stacks** (`a;b;c 17`) | text, one line per distinct stack, count at the end after the last space | `fold_stacks` of the base; weight = samples or `weight_ns` | split on the **last** space; frames must not contain `;` (escaped as `:`) or newline; stacks sorted for determinism; loses time order and per-sample metadata |
| **speedscope** | JSON with `$schema` (`https://www.speedscope.app/file-format-schema.json`), `shared.frames[]` (`name`, optional `file`, `line`, `col`), `profiles[]` | `type: "sampled"` with `samples` (arrays of frame indices, root first), `weights` and `unit` (`nanoseconds`, `microseconds`, `milliseconds`, `seconds`, `bytes`, `none`); or `type: "evented"` with `events` (`O`pen/`C`lose frame at `at`) for traced spans | one profile per thread or routine; memory profiles use `unit: "bytes"` |
| **pprof** | gzip-compressed protobuf of `profile.proto`: `sample_type[]` (type, unit), `sample[]` (`location_id[]` leaf first, `value[]`, `label[]`), `location[]`, `function[]`, `mapping[]`, `string_table[]` (index 0 is the empty string), `time_nanos`, `duration_nanos`, `period_type`, `period` | CPU: `samples/count` and `cpu/nanoseconds`; allocation: `alloc_objects/count`, `alloc_space/bytes`, `inuse_objects/count`, `inuse_space/bytes`; labels carry `routine`, `class`, `domain` | the **leaf-first** location order is the opposite of collapsed stacks and speedscope (root first): the exporters own the reversal |
| **Chrome trace events** | JSON `{ "traceEvents": [...], "displayTimeUnit": "ns" }`; each event `name`, `cat`, `ph`, `ts` (**microseconds**), `pid`, `tid`, `args` | spans -> `ph: "X"` complete events with `dur` (microseconds); `B`/`E` pairs for open spans; `C` counters from `counter_sample`; `i` instants from `span_event`; `M` metadata for routine and thread names | timestamps are truncated to microseconds: sub-microsecond spans are kept with `dur = 0` and a `args.ns` exact value |
| **Perfetto** | protobuf trace (`TracePacket`: `track_event`, `track_descriptor`, `interned_data`, `perf_sample`, `heap_graph`) | spans, counters, CPU samples (`perf_sample` with callstack interning), GPU slices | per-routine tracks; interning tables keep size linear |
| **callgrind** | text, header `events: Ir Cycles ...`, then blocks `fl=(id) file`, `fn=(id) name`, `<line> <cost...>`, `cfn=`, `calls=<count> <target line>` | `CallProfile` edges and `SimProfiler` (Section 10) counters; `LineProfile` as one-event files | consumed by KCachegrind/QCachegrind; name compression via `(id)` references; costs are integers |
| **OTLP spans** | OpenTelemetry protobuf/JSON | spans with parent ids and attributes | one trace id per `AttachSession` run |
| **HTML / SVG flame graph** | self-contained file | folded stacks; widths proportional to weight; colour by `FrameClass` | deterministic layout (sorted by frame name), no network access, accessible text for every box; colours from the highlighter theme's contrast-checked palette |
| **terminal** | `Text` of the TUI library | top-N table, flame-graph rows with block characters | respects `NO_COLOR` and the terminal width |

```vetra
$struct: ExportOptions {
    TimeUnit unit;                   # for speedscope/Chrome
    bool include_native;
    bool include_idle;
    Option[str] name;
    bool deterministic;              # sorted tables, fixed string-table order, no wall-clock stamps (golden tests)
}
$enum: TimeUnit : u8 { Nanoseconds = 0, Microseconds = 1, Milliseconds = 2, Seconds = 3, Bytes = 4, None = 5 }

$fn:"export_samples"(&SampleSet s, TraceFormat fmt, ExportOptions o, str path) -> $handle[Result[u64, ProfilerError]];
$fn:"export_line_profile"(&LineProfile p, ProfFormat fmt, str path) -> $handle[Result[u64, ProfilerError]];
$fn:"export_mem"(&MemSnapshot s, ProfFormat fmt, str path) -> $handle[Result[u64, ProfilerError]];
$fn:"import_profile"(str path) -> $handle[Result[ImportedProfile, ProfInspectError]];       # collapsed, speedscope, pprof, Chrome JSON; ERR_PROFI_FORMAT_INVALID
$fn:"render_flamegraph"(&SampleSet s, FlameFormat fmt, FlameOptions o) -> str;               # COMPUTE: svg or html text
$enum: ProfFormat : u8 { Speedscope = 0, Pprof = 1, Callgrind = 2, ChromeJson = 3, Collapsed = 4, Json = 5 }
$enum: FlameFormat : u8 { Svg = 0, Html = 1, Text = 2 }
$struct: FlameOptions { u32 width; u32 min_pct_x100; bool reverse; bool by_class; Option[str] title; }
```

Round-trip requirement (tested): `import_profile(export_samples(S, fmt))` reproduces the multiset of stacks and the total weight of `S` for the lossless formats (collapsed, speedscope sampled, pprof); lossy formats (Chrome, callgrind) round-trip to the call tree up to their integer-unit rounding.

---

# 9. QUICK IN-CODE HELPERS (`$std::profiler::quick`)

For the "compare two small snippets or watch memory inside a script" case the survey solves with `timeit` and `tracemalloc`. The statistical `bench` engine of the base document is the right tool for results that must stand; these helpers are for **fast, rough, in-code** answers and say so in their output.

```vetra
$class: "Stopwatch" {
    $fn:"start"() -> Stopwatch;                                  # monotonic clock; COMPUTE
    $fn:"lap"() -> u64;                                          # ns since the previous lap
    $fn:"elapsed_ns"() -> u64;
    $fn:"stop"() -> u64;
}

$struct: QuickTiming {
    u64 loops;                       # iterations per repeat chosen by autorange
    u32 repeats;
    f64 best_ns_per_loop;            # the minimum is the least noisy estimator of the true cost (timeit's convention)
    f64 worst_ns_per_loop;
    f64 spread_pct;                  # (worst - best) / best; a large spread is printed as a warning
    bool quiesced;                   # background rotation/compaction was paused during the measurement
}

$fn:"time_it"[F](F f, u32 repeats <- 5u32, f64 min_total_s <- 0.2f64) -> QuickTiming;            # autorange: loops grow 1,2,5,10,20,50,... until one repeat takes >= min_total_s
$fn:"autorange"[F](F f, f64 min_total_s <- 0.2f64) -> (u64, f64);                              # (loops, seconds): the loop count and its total time
$fn:"repeat"[F](F f, u64 loops, u32 repeats) -> $list[f64];                                    # raw seconds per repeat, no statistics
$fn:"compare"[F, G](F a, G b) -> QuickComparison;                                              # runs both interleaved (ABAB) to cancel drift, reports ratio of bests

$struct: MemoryReading { u64 current_bytes; u64 peak_bytes; u64 rss_bytes; u64 native_untracked_bytes; }
$fn:"traced_memory"() -> MemoryReading;                          # (current, peak) of the tracked allocator, plus RSS: the tracemalloc `get_traced_memory` shape
$fn:"reset_peak"() -> void;
$fn:"peak_scope"[F, T](F f) -> (T, MemoryReading);               # runs f, returns its result and the peak above the starting level
$struct: QuickComparison { QuickTiming a; QuickTiming b; f64 ratio_a_over_b; bool significant; }
```

Properties:

1. `time_it` follows the `timeit` convention of reporting the **minimum** over repeats (the lowest value has the least interference) and the spread, so noisy runs announce themselves. The default `min_total_s` of `0.2` seconds matches the `autorange` of `timeit` (checked on the host: its loop counts progress 1, 2, 5, 10, ... and stop at the first count whose single run lasts at least 0.2 s).
2. **Garbage-collector interference**: `timeit` **disables the collector** during timing by default (checked in its source). Vetra has no tracing collector, but it has background `$vmem` rotation and compaction ([`../../engines/memory-safety.md`](../../engines/memory-safety.md)); `quiesced == true` records that the helpers paused them for the measured window (with a hard cap of `100 ms` per pause), and an un-quiescable system reports `false` rather than hiding it.
3. `traced_memory` reports **tracked** allocations plus `rss_bytes` and `native_untracked_bytes = rss - tracked` so the Python pitfall (a tracked figure that silently excludes native memory) is visible by construction.
4. These helpers never replace `bench`: no bootstrap intervals, no outlier classes, no baseline comparison. They print `rough:` before the number when `spread_pct > 10`.
5. For regression gates and CI baselines use `$bench` and `vetra bench --baseline` ([`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) Section 2.4, [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 3.4).

```vetra
$fn:"demo_quick"() -> void {
    $var: QuickTiming a <- time_it($lambda: sum_squares(1000u32));
    $var: QuickTiming b <- time_it($lambda: sum_squares_unrolled(1000u32));
    $std::io::println(f"a {a.best_ns_per_loop} ns, b {b.best_ns_per_loop} ns, spread {a.spread_pct} %");
    $var: (list_t, MemoryReading) r <- peak_scope($lambda: build_index(100000u32));
    $std::io::println(f"peak {r.1.peak_bytes} bytes, native untracked {r.1.native_untracked_bytes}");
}
```

---

# 10. INSTRUCTION-LEVEL SIMULATION (`SimProfiler`, DESIGN ONLY)

Valgrind's callgrind and cachegrind do not sample: they **simulate** and count every instruction and cache event, so results are exact and repeatable, at a slowdown of tens of times. Hardware counters (`CpuMonitor`) are exact for the totals but cannot attribute per instruction without sampling. A third option fits Vetra: because Vetra owns its code generator, a **counting build** (`--profile=count`) can insert block counters (basic-block entry counts) at compile time; combined with the static instruction mix per block this yields **exact instruction counts per line** at about 1.2x to 2x cost (design estimate), and an optional **cache model** replays the memory-access trace of a short run through a configurable L1/LL simulator.

```vetra
$struct: SimConfig { bool basic_block_counts; bool cache_model; u32 l1_kib; u32 l1_ways; u32 ll_mib; u32 ll_ways; u32 line_bytes; bool branch_model; }
$struct: SimLineCost { LineKey key; u64 instructions; u64 data_reads; u64 data_writes; u64 l1_miss; u64 ll_miss; u64 branch_mispredicts_est; }
$class: "SimProfiler" {
    $fn:"run"[F](F f, SimConfig cfg) -> $handle[Result[$list[SimLineCost], ProfInspectError]];
    $fn:"to_callgrind"(&$list[SimLineCost] c) -> str;                # Section 8 format
}
```

Status: design; parity table in Section 14; PENDING R13-PROF-07 (counting-build contract with the compilation engine) and R13-PROF-08 (cache model accuracy against hardware counters).

---

# 11. OVERHEAD BUDGETS, DETERMINISM, THREAD-SAFETY

Design targets (**not measured**; extend the budget of the base Section 1.3, which stays normative for everything it covers):

| Facility | Target |
| :--- | :--- |
| `LineProfiler` CPU only at 99 Hz | `<= 1.5 %` over the unprofiled run (same as the sampler plus line-table lookup done **offline** at `stop`, never on the hot path) |
| `LineProfiler` with memory sampling at 512 KiB | `<= 4 %` on allocation-heavy code |
| `LineProfiler` with copy volume | `<= 6 %` (interposed `memcpy` adds one counter update) |
| `CallTracer` | proportional to call density; documented per call (`<= 25 ns` per call and return pair on the reference core); never `on` by default |
| `MemTracer` exact, depth 16 | `<= 120 ns` per allocation (stack unwinding by frame pointer; DWARF unwinding only when `include_native_frames`) |
| `MemTracer` sampled | `<= 20 ns` per allocation on the fast path (same as the base allocator hook) |
| `AttachSession` non-blocking at 99 Hz | target process overhead `<= 0.5 %`; profiler process `<= 3 %` of one core |
| export | linear in samples; 1 M samples to speedscope `<= 2 s` |
| disabled | 0 instructions (probe sites unpatched, no hook installed) |

Determinism: with `ExportOptions.deterministic` and `SampleSet`s equal, every exporter produces byte-identical output (stable string tables, sorted stacks, fixed field order, no timestamps of the export moment). Profiles themselves are statistical and differ between runs; `LineProfiler.merge` quantifies that.

Thread-safety: recording writes thread-local `$tier0_cache` SPSC rings as in the base (no locks on the hot path); `MemTracer.snapshot` is epoch-based and never blocks allocators; `AttachSession` is single-owner (one session per target PID, `ERR_PROF_SESSION_ALREADY_ACTIVE` otherwise). Profiling data never contains target heap contents (Section 6).

---

# 12. EXPORT DECLARATIONS (`$export`)

Public APIs of this document, conforming to the 22-category taxonomy and registered lazily under the existing `$std::profiler` namespace (`at $env:$path::$default <- "std.profiler.inspect" get .`):

```vetra
$export: {
    $obj: {
        CallTracer, LineProfiler, GpuCorrelator, AttachSession, LiveTop,
        MemTracer, SimProfiler, Stopwatch
    };
    $fn: {
        export_samples, export_line_profile, export_mem, import_profile, render_flamegraph,
        time_it, autorange, repeat, compare, traced_memory, reset_peak, peak_scope
    };
    $struct: {
        CallEdge, CallProfile, TracerConfig, DomainSample,
        LineKey, LineRecord, LineProfileConfig, LineProfile,
        ClassifiedFrame, GpuActivity, OverlapStats,
        AttachConfig, StackTrace,
        MemTraceConfig, LiveBlock, AllocTrace, MemSnapshot, SiteTotals, GrowthSite, PeakReport,
        ExportOptions, FlameOptions, QuickTiming, QuickComparison, MemoryReading,
        SimConfig, SimLineCost
    };
    $enum: {
        SortKey, TimeDomain, WaitReason, LineMetric, FrameClass, AttachMode, SiteMetric,
        TimeUnit, ProfFormat, FlameFormat,
        ProfInspectError
    }
}
```

---

# 13. ERRORS: `ProfInspectError` (`E14530..E14549`)

One new `@error_band` enum in the registry style ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12: core-std overflow band `E14000..E14999`, slot `E14530..E14549`, 13 variants used, width 20). The base `ProfilerError` (`E11000..E11005`) is reused for PMU permission, session conflicts, export failures and missing GPU runtimes.

```vetra
@error_band("E14530..E14549")
$enum: ProfInspectError : u16 {
    ERR_PROFI_ATTACH_DENIED            = 14530,
    ERR_PROFI_ATTACH_NO_RUNTIME        = 14531,
    ERR_PROFI_ATTACH_VERSION_MISMATCH  = 14532,
    ERR_PROFI_LINE_INFO_MISSING        = 14533,
    ERR_PROFI_FORMAT_INVALID           = 14534,
    ERR_PROFI_EXPORT_UNSUPPORTED       = 14535,
    ERR_PROFI_SNAPSHOT_MISMATCH        = 14536,
    ERR_PROFI_BUDGET_EXCEEDED          = 14537,
    ERR_PROFI_NATIVE_INTERPOSE_FAILED  = 14538,
    ERR_PROFI_GPU_CORRELATION_LOST     = 14539,
    ERR_PROFI_CLOCK_UNSTABLE           = 14540,
    ERR_PROFI_LIVE_SINK_CLOSED         = 14541,
    ERR_PROFI_TRACKING_OFF             = 14542
}
```

| Variant | Trigger | Severity |
| :--- | :--- | :--- |
| `ERR_PROFI_ATTACH_DENIED` | the OS refused the debug/attach right | error |
| `ERR_PROFI_ATTACH_NO_RUNTIME` | the target exports no `vetra_debug_offsets` | error |
| `ERR_PROFI_ATTACH_VERSION_MISMATCH` | offsets layout newer than this library knows | error |
| `ERR_PROFI_LINE_INFO_MISSING` | no line table for the module (stripped binary, `$release` without debug info): the report degrades to function level | warning |
| `ERR_PROFI_FORMAT_INVALID` | `import_profile` could not parse the file | error |
| `ERR_PROFI_EXPORT_UNSUPPORTED` | a requested field cannot be represented in the chosen format (for example line numbers in collapsed stacks) | warning |
| `ERR_PROFI_SNAPSHOT_MISMATCH` | `diff` of snapshots from different sessions | error |
| `ERR_PROFI_BUDGET_EXCEEDED` | the tracker's own memory cap was reached; tracking continues in sampled mode | warning |
| `ERR_PROFI_NATIVE_INTERPOSE_FAILED` | interposition not possible; native memory accounted at OS level only | warning |
| `ERR_PROFI_GPU_CORRELATION_LOST` | device activity without a host launch record | warning |
| `ERR_PROFI_CLOCK_UNSTABLE` | device-to-host clock offset drifted beyond the calibration bound | warning |
| `ERR_PROFI_LIVE_SINK_CLOSED` | the live view's consumer went away | info (session ends cleanly) |
| `ERR_PROFI_TRACKING_OFF` | a memory query without a running `MemTracer` | error |

---

# 14. PARITY AND MIGRATION TABLES

## 14.1 Tool parity

| Tool | Capability | Vetra |
| :--- | :--- | :--- |
| Scalene | line-level CPU split (Python vs native), GPU, memory growth, copy volume, leak scoring | `LineProfiler` with `cpu_vetra_ns`/`cpu_native_ns`/`gpu_ns`/`mem_net_bytes`/`copy_bytes` |
| Memray | exact allocation tracking incl. native, flame graph at peak, live TUI, `pytest-memray` limits, `--leaks` | `MemTracer` (`native_interpose`, `peak_report`, `leaks_at_exit`), `LiveTop`, `@limit_memory` |
| pyinstrument | wall-clock sampling at 1 ms, async-aware, readable call tree | `Wall`/`Async` domains, `wait_tree`, `SamplerConfig.hz` (default 99) |
| py-spy | attach to a PID (Rust, no code change), `top`, `dump`, `record -o flamegraph.svg` | `AttachSession`, `LiveTop`, `render_flamegraph` |
| `cProfile` / `profile` / `pstats` | deterministic call profile, call counts | `CallTracer`, `table`, `callers_of`/`callees_of` |
| `line_profiler` | exact per-line timing of decorated functions (deterministic, per-line tracing) | `LineProfiler` is **statistical** (no per-line hook); exact per-line counts are `SimProfiler` |
| `timeit` | calibrated loop timing, minimum over repeats, GC disabled | `time_it`, `autorange`, `quiesced` |
| `tracemalloc` | tracked Python allocations, snapshots, `compare_to`, `get_traced_memory`, `nframe` | `MemTracer` + `diff`, `traced_memory`, `stack_depth` |
| `memory_profiler` | per-line RSS sampling | `LineProfiler` memory mode (allocation sites, not RSS), `MemoryReading.rss_bytes` |
| `pytest-benchmark` | statistical benchmark and regression gate | `bench` (base 11B), `$bench`, `vetra bench --baseline` |
| `perf` (`stat`, `record`, `report`, `top`) | PMU counters, sampling with callchains, system-wide view | `CpuMonitor`, `SamplingProfiler` (base), `AttachSession` (hardware events by pid) |
| Valgrind callgrind / cachegrind | simulated exact instruction and cache counts, callgrind file format | `SimProfiler`, callgrind export |
| Valgrind massif / heaptrack | heap over time, peak snapshot | `MemTracer.peak_report`, memory timeline counters in Chrome/Perfetto export |
| Valgrind memcheck / LeakSanitizer | leak at exit with tracebacks | `MemTracer.leaks_at_exit`; sanitizer-based detection is the debug engine's `$asan` family |
| Go `pprof` | CPU/heap/goroutine profiles, protobuf | pprof export/import; `AttachSession` for live processes |
| async-profiler, JFR (Java) | sampling incl. allocation, wall-clock | the same two modes; JFR event model corresponds to spans + counters |

## 14.2 Migration idioms

| Source idiom | Vetra |
| :--- | :--- |
| `python -m cProfile -s cumtime script.py` | `vetra profile --trace-calls` (R13-PROF-05) or `CallTracer.table(.., SortKey::CumulativeTime, 20)` |
| `scalene script.py` | `vetra profile --lines --memory` (R13-PROF-05) or `LineProfiler.start(LineProfileConfig{ memory: true, copy_volume: true, .. })` |
| `memray run -o out.bin script.py; memray flamegraph out.bin` | `MemTracer.start`, `stop`, `export_mem(.., ProfFormat::Speedscope, ..)` then `render_flamegraph` |
| `py-spy record -o profile.svg --pid N --duration 30` | `AttachSession::open` + `sample_for(30e9)` + `render_flamegraph(.., FlameFormat::Svg, ..)` |
| `py-spy dump --pid N` | `AttachSession.dump()` |
| `pyinstrument script.py` | `SamplingProfiler` with `wall_clock: true` and the `Async` domain |
| `timeit.timeit("f()", number=N)` | `time_it($lambda: f())` (rough) or `bench` (stands up in review) |
| `tracemalloc.start(); ...; tracemalloc.get_traced_memory()` | `traced_memory()` and `peak_scope` |
| `tracemalloc.take_snapshot().compare_to(old, "lineno")` | `MemTracer.diff(&old, &new, 20)` |
| `perf record -F 99 -g -- cmd; perf script \| stackcollapse-perf.pl \| flamegraph.pl` | `SamplingProfiler` + `fold_stacks` (base) + `render_flamegraph` |
| `valgrind --tool=callgrind cmd; kcachegrind` | `SimProfiler.run` + `to_callgrind` |
| `@pytest.mark.limit_memory("50 MB")` | `@limit_memory("50 MB")` of the testing library |

---

# 15. TESTS AND BENCHMARKS

| Area | Test | Pass criterion |
| :--- | :--- | :--- |
| line attribution | a function whose body is 70 percent one `$for` line and 30 percent another, 20 s at 99 Hz | line shares within 70 +- 4 and 30 +- 4 percent, sample counts printed |
| native split | a line that calls a native routine spending 90 percent of the time | `cpu_native_ns / (native + vetra)` within 90 +- 4 percent |
| copy volume | a function copying a 64 MiB buffer 10 times by value | `copy_bytes` within 5 percent of 640 MiB on that line |
| memory net | a line that allocates and retains 1 KiB per call, 100 000 calls | `mem_net_bytes` within 10 percent of 100 MB |
| GPU correlation | 1000 launches from one line | all activities attributed to that line; lost-record warning appears only when records are dropped by the test harness |
| async attribution | a routine awaiting a 100 ms handle | the wait is charged to the awaiting path with `HandleAwait`, not to the scheduler |
| call tracer | a workload with known call counts (`f` 1000, `g` 10) | exact counts; calibrated overhead subtracted; edges match the call graph |
| attach | a spinning Vetra process; sample 5 s non-blocking | stacks contain the spinning function; the target's CPU time rises by `<= 1 percent`; `close` always resumes the target (kill the profiler mid-sample: target keeps running) |
| attach errors | a target without the offsets table; insufficient privilege | `ERR_PROFI_ATTACH_NO_RUNTIME`; `ERR_PROFI_ATTACH_DENIED` |
| mem tracer | a leaking loop (1 KiB per iteration, 5 iterations) versus a bounded cache | the leak is flagged with its traceback; the cache plateau is not |
| peak report | allocate 8 MiB, free, allocate 2 MiB | `peak_report.peak_bytes` about 8 MiB, `leaks_at_exit` about 2 MiB |
| native blind spot | a native allocation of 50 MB with interposition on and off | on: tracked; off: `ERR_PROFI_NATIVE_INTERPOSE_FAILED` warning and `native_untracked_bytes` shows it |
| formats | export then import for collapsed, speedscope, pprof | multiset of stacks and total weight identical |
| formats | validate the speedscope file against its schema; the pprof string table starts with the empty string; the Chrome `ts` is microseconds | as stated |
| determinism | two exports of the same `SampleSet` with `deterministic` | byte-identical |
| quick | `time_it` on a function with a known 1 ms sleep | `best_ns_per_loop` within 5 percent; `autorange` loop counts follow 1, 2, 5, 10 |
| overhead | the targets of Section 11 | reported; gated through `--baseline` |

```vetra
$test: "peak_report_distinguishes_peak_from_exit" {
    $var: MemTracer t <- MemTracer::new();
    t.start(MemTraceConfig { stack_depth: 8u32, sample_rate_bytes: 0u32, native_interpose: false, track_vmem_tiers: false, track_gpu: false, max_tracker_bytes: 67108864u64, keep_freed: false }).unwrap();
    $var: $buf[u8] big <- $buf[u8]::new(8388608u);
    drop(big);
    $var: $buf[u8] small <- $buf[u8]::new(2097152u);
    $var: PeakReport pr <- t.peak_report();
    assert_true(pr.peak_bytes >= 8388608u64);
    $var: MemSnapshot end <- t.stop().await.unwrap();
    assert_true(end.live_bytes < 4194304u64);
    black_box(small);
}

$test: "collapsed_stacks_round_trip" {
    $var: SampleSet s <- synthetic_samples(["a;b;c", "a;b;c", "a;d"]);
    $var: u64 n <- export_samples(&s, TraceFormat::CollapsedStacks, ExportOptions::deterministic(), "/tmp/p.folded").await.unwrap();
    assert_true(n > 0u64);
    $var: ImportedProfile back <- import_profile("/tmp/p.folded").await.unwrap();
    assert_eq(back.total_weight(), s.samples.len() as u64);
    assert_eq(back.weight_of("a;b;c"), 2u64);
}

$bench: "time_it_overhead_floor"(iterations: 20, warmup: 3) {
    for (i in 0..1000u64) { black_box(time_it($lambda: black_box(1u64), 1u32, 0.001f64)); }
}
```

---

# 16. CORRECTIONS TO THE SOURCE SURVEY

| Claim in the survey | Finding |
| :--- | :--- |
| "Older tools like memory_profiler and cProfile can slow code down by 10x to 1,000x" | `cProfile` measured on the host (CPython 3.14.4): about 1.1x to 1.3x on loop-dominated code and about 6x on call-dominated recursion; the figure depends on call density, it is not a fixed multiple. `tracemalloc` is the costly one: about 7x to 9x with one frame and about 50x with ten or more frames on an allocation-heavy loop (Section 2.3) |
| "Modern profilers ... almost zero overhead" | true of sampling at a modest rate (an in-process sampler at 99 Hz measured within noise) and false for exact allocation tracking; the survey conflates the two families |
| `tracemalloc` "blind to non-Python memory" | confirmed: a 50 MB C `malloc` raised the traced size by 32 bytes. (Note: extension libraries that explicitly report their allocations to the tracer, as some array libraries do, are visible; arbitrary native allocations are not) |
| the `tracemalloc` snippet's output "Current RAM ... Peak RAM" | the figures are **traced Python allocations**, not process RAM; the label "RAM" is misleading (Vetra's `MemoryReading` separates tracked, RSS and native-untracked) |
| `time.perf_counter()` pair as a benchmark | acceptable for a rough figure; one run, no warmup, no repeats: the survey's own snippet times a single execution, so it cannot support a comparison (`time_it` repeats and reports the minimum and the spread) |
| `timeit` as a plain stopwatch | `timeit` also **disables the garbage collector** during timing by default (checked in its source) and chooses loop counts with `autorange`; the survey omits both |
| py-spy "attaches ... with zero code changes" | true, but requires OS privilege (`sudo` in the survey's own examples) and, by default, **pauses the target** for each sample unless run in its non-blocking mode; Section 6 states both as design rules |
| pyinstrument "samples the call stack every millisecond" | its default interval is 1 ms (consistent); the base Vetra default is `99 Hz` for the lockstep reason of Section 2.1 |
| Scalene "web UI or terminal table" / "Python vs native time" | consistent with its documented features; the *mechanism* (signal-based sampling and allocator interposition) was not verified offline |
| Memray "tracks every allocation ... Linux/macOS" | consistent with its documented scope; Windows is unsupported; the claim that it "hooks directly into the OS allocator" is better stated as interposition of the C allocation functions |

---

# 17. PENDING CONVENTIONS (`R13-PROF-nn`)

| Id | Subject | State |
| :--- | :--- | :--- |
| `R13-PROF-01` | whether `CallTracer` is part of the default `vetra profile` modes or a separate flag, and its probe contract with `$std::hooks` function probes | proposed |
| `R13-PROF-02` | the `vetra_debug_offsets` table: layout, versioning, who owns it (execution engine) | not designed; blocks attach |
| `R13-PROF-03` | debug line table availability in `$release` builds (without it `ERR_PROFI_LINE_INFO_MISSING` degrades every line report) | to be decided with the compilation engine |
| `R13-PROF-04` | copy-volume interposition scope (`memcpy` family only, or also compiler-emitted block moves) | proposed |
| `R13-PROF-05` | CLI flags and subcommands: `vetra profile --lines --memory --trace-calls --attach=<pid>`, `vetra profile top`, `vetra profile dump`, `vetra profile --export=speedscope\|pprof\|callgrind` | proposed; the CLI documents are linked, not edited |
| `R13-PROF-06` | the `.vprof` native binary profile's relation to pprof (store pprof inside, or convert) | proposed: `.vprof` wraps a pprof payload plus Vetra labels |
| `R13-PROF-07` | counting-build (`--profile=count`) contract for exact per-line instruction counts | design only |
| `R13-PROF-08` | accuracy requirement of the simulated cache model against hardware counters | design only |
| `R13-PROF-09` | quick helpers: whether `quiesced` pauses may be requested from the `$vmem` manager and under which cap | proposed (100 ms) |
| `R13-PROF-10` | GPU clock calibration protocol and the accepted drift bound | proposed |

Cross-links: [`std-profiler-library.md`](std-profiler-library.md) · [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) · [`../../engines/debug-engine.md`](../../engines/debug-engine.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`std-hooks-library.md`](std-hooks-library.md) · [`std-mem-library.md`](std-mem-library.md) · [`std-memory-resources-library.md`](std-memory-resources-library.md) · [`std-time-library.md`](std-time-library.md) · [`../devtools/base/std-devtools-tui-library.md`](../devtools/base/std-devtools-tui-library.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md).
