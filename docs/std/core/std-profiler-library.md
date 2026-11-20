# STANDARD PROFILING, COMPLEXITY ESTIMATION, LEAK & EFFICIENCY LIBRARY ($std::profiler)

- **NOTE**: This specification defines the complete Standard Code Profiling, Resource Utilization, Sub-Sampling Complexity Estimation, Memory Leak & Efficiency Library (`$std::profiler`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.profiler" get .`).
- **NOTE**: Provides unified hardware/software instrumentation for measuring **CPU & GPU utilization**, **CPU RAM & GPU VRAM consumption**, **sub-nanosecond & cycle-accurate execution time**, **empirical Big-O / Big-Theta time & space complexity estimation via sub-sampling and extrapolation**, **memory/VRAM leak detection**, and **roofline / parallel scaling efficiency audits**, usable both imperatively and via one-line **`$@` decorators**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_...`.
- **NOTE (see also)**: assertions on performance inside tests (instruction/allocation budgets, `perf` tag, `bench::measure`) are in [`std-testing-library.md`](std-testing-library.md) Section 12; the tracer that shares this library's span ring and `ChromeTrace` exporter (`$@ Snoop`, `TraceSession`) is [`std-debug-library.md`](std-debug-library.md) Section 6.
- **NOTE (round 2)**: struct fields now use the conventions form `type name;` (the earlier `$name: type;` spelling made field names look like keywords) and enum members are qualified with `::`. Errors are the typed `$enum` [`ProfilerError`](#151-error-enum-profilererror-e11000e11005) (`E11000..E11005`); the legacy ordinals `ERR_PROF_001`..`ERR_PROF_006` (still quoted by the CLI document) survive as the mapping table of 15.1. The `$dec` decorator form and `$@` application form are those of [`std-higher-order-functions-library.md`](std-higher-order-functions-library.md) (gap `R2-C5-07`).
- **NOTE (see also, round 13)**: the sibling [`std-profiling-and-inspection-library.md`](std-profiling-and-inspection-library.md) extends this library without redefining it: sampling versus deterministic tracing with measured evidence, wall-clock and async-aware attribution, **line-level** CPU/memory/copy-volume attribution, the native-code and GPU split, **attach** to a running PID, allocation **tracebacks** and peak attribution, the byte-level export formats (speedscope, pprof, Chrome trace, callgrind) and the quick in-code helpers (`time_it`, `traced_memory`). Its errors are `ProfInspectError` (`E14530..E14549`); this library's `ProfilerError` (`E11000..E11005`) is reused there.

## Table of contents

1. Architecture, `$default` registration, sub-namespaces, execution classes & overhead budget
2. Core enumerations
3. Measurement, telemetry & complexity structs
4. Core profiler, complexity, leak & efficiency classes
5. Sub-sampling & extrapolation complexity estimation engine
6. Memory leak, drift & efficiency analysis internals
7. Built-in attachable profiling pipelines (`$pl`)
8. Formal state machines (`$stmac`)
9. Top-level convenience functions
10. Built-in `$@` profiler decorators
11. End-to-end usage examples; 11A DL trace profiler, FLOP counter, `SummaryWriter`; 11B statistical benchmark engine; 11C sampling profiler, tracing spans, allocation profiler; 11D PMU & GPU counter tables; 11E complexity-estimation mathematics
12. Export declarations & `$default` prelude manifest
13. Overhead guarantees, determinism & diagnostic events
14. Non-intrusive profiling via `$std::hooks`
15. Extended API reference: errors (15.1), thread-safety & platform PMU (15.2), parity (15.3), migration (15.4), tests (15.5)

---

# 1. ARCHITECTURE, `$default` REGISTRATION & SUB-NAMESPACE LAYOUT

`$std::profiler` unifies OS resource accounting, hardware Performance Monitoring Units (PMUs), GPU performance counters, allocator hooks, and statistical regression models inside a single cohesive `$default` standard library:

```text
+------------------------------------------------------------------------------------------------------+
| User Code ($fn / $routine / $micro_routine / $cls / $pl / $stmac / $buf / Usage Block)              |
+------------------------------------------------------------------------------------------------------+
   |                              |                              |                             |
   v ($@ Profile / $fn)           v ($@ EstimateComplexity)      v ($@ LeakCheck)              v ($@ EfficiencyAudit)
+----------------------+   +----------------------------+   +------------------------+   +---------------------------+
| CPU/GPU & Time/Mem   |   | Sub-Sampling & Extrapolate |   | Allocator Stack Ledger |   | Roofline & Amdahl Engine  |
| - RDTSC / Instant    |   | - Geometric / Stratified   |   | - Host Heap + $vmem    |   | - IPC & Cache Locality    |
| - PMU + SMT Counters |   | - IRLS / OLS + AICc/BIC    |   | - $routine Stack/Slab  |   | - False-Sharing Scan      |
| - GPU SM/Warp/PCIe   |   | - T(N) & S(N) + 95% CI     |   | - GPU VRAM Buffers     |   | - Strong/Weak Scaling     |
+----------------------+   +----------------------------+   +------------------------+   +---------------------------+
```

## 1.1 Sub-Namespace Layout Inside `$std::profiler`
| Sub-Namespace | Core Responsibilities | Hardware / Memory Binding |
| :--- | :--- | :--- |
| **`$std::profiler::timer`** | Monotonic nanosecond clocks (`$std::time`), `RDTSC`/`CNTVCT_EL0` CPU cycles, warmup, percentile statistics (`p50..p99.9`) | Registers / L1 (`$tier0_cache`) |
| **`$std::profiler::cpu`** | Core & SMT hyperthread `%`, retired instructions, `IPC`, L1/L2/L3 cache misses, branch mispredicts, `$tc` steals, pipeline stalls | CPU PMU + OS `perf_event` |
| **`$std::profiler::gpu`** | SM/CU occupancy `%`, warp execution efficiency, branch divergence `%`, Tensor/Vector utilization, PCIe H2D/D2H bandwidth, GPU timestamps | GPU Perf Counters / Driver Events |
| **`$std::profiler::mem`** | CPU RSS/VMS, peak heap/stack/`$micro_frame` slabs, `$vmem` tier breakdown, fragmentation, GPU global/shared/pinned VRAM | `$std::mem` + VM / GPU Allocators |
| **`$std::profiler::complexity`** | Budgeted sub-sampling schedule, Big-O basis regression, AICc/BIC model selection, production `$N` extrapolation & OOM/SLA alerts | Multi-worker `$worker_pool` |
| **`$std::profiler::leak`** | Stack-hashed allocation ledger (`$vmem.$tier0_cache`), before/after snapshots, cycle scan, drift detection, GPU VRAM leaks | Zero-lock Allocator Hooks |
| **`$std::profiler::efficiency`** | Arithmetic intensity (`FLOP/B`), roofline bound classifier, SMT false-sharing scanner, Amdahl scaling sweep, tuning hints | PMU + `$tc` Telemetry |
| **`$std::profiler::report`** | Structured exporters for human summary, JSON, CSV, Markdown scorecards, and folded flamegraphs | Buffered `$std::io` |

## 1.2 `$default` Ingestion & Implicit `$@` Prelude Resolution
```vetra
# Wildcard or selective ingestion from the built-in $default standard library
at $env:$path::$default <- "std.profiler" get .
at $env:$path::$default <- "std.profiler.complexity" get { "TimeAndSpaceComplexityEstimator", "estimate_complexity" }
at $env:$path::$default <- "std.profiler.leak" get { "LeakDetector", "detect_leaks" }
```

---

## 1.3 Execution Classes & Overhead Budget

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** (synchronous, never parks) | `now_ns()`/cycle reads (`RDTSC`/`CNTVCT_EL0`), PMU counter reads (`rdpmc` / `mrs PMEVCNTR`), `TimingStats` math, `MemoryTracker.snapshot/diff`, span begin/end (`<= 12 ns`), `LeakDetector` allocator hooks, report *formatting* into a buffer | runs inline on the calling `$routine`; no syscall on the hot path (counters are mmap'd); never takes a lock |
| **ASYNC** | `CodeProfiler.run`, `benchmark_fn`, `profile_code`, `TimeAndSpaceComplexityEstimator.run_subsample_sweep`, `check_steady_state_drift`, `scaling_sweep`, `GpuMonitor.start/stop` (driver event completion), `export_report`, `SummaryWriter.flush`, `DlTraceProfiler.export_*` | the workload runs for milliseconds to minutes: each returns `$handle[T]` and uses `await`; measured *workload calls* run on the calling routine or on `$worker_pool` workers so the scheduler (`$tc`) is never starved (a `$yield` is **not** inserted inside the timed window; between iterations the harness yields) |
| **SYNC-GATE** | none | PMU programming is a privileged setup done once per session (`perf_event_open` / driver ioctl, an ordinary ASYNC syscall), not a Hyper-Async gate |

Overhead budget (normative, enforced by the test of 15.5): disabled profiler = 0 instructions; `$@ Bench` loop overhead <= 1.2 ns/iteration after calibration; span enter+exit <= 12 ns with PMU off, <= 45 ns with 4 PMU counters read; allocator hook <= 20 ns per alloc/free; sampling at 99 Hz <= 1 percent CPU; total instrumentation overhead stays below 3 percent on the reference workloads.

---

# 2. CORE ENUMERATIONS (`$enum`)

```vetra
$enum: ComplexityClass {
    Constant_O1,             # O(1)
    Logarithmic_OLogN,       # O(log N)
    SublinearPower_ONa,      # O(N^alpha), 0 < alpha < 1 (e.g., O(sqrt(N)))
    Linear_ON,               # O(N)
    Linearithmic_ONLogN,     # O(N log N)
    PolyLog_ONLog2N,         # O(N log^2 N)
    Quadratic_ON2,           # O(N^2)
    Cubic_ON3,               # O(N^3)
    Exponential_O2N,         # O(2^N) / c^N
    Factorial_ONFact,        # O(N!)
    UnknownNoise             # High variance / non-monotonic noise
}

$enum: SamplingStrategy {
    GeometricDoubling,       # N_k = N_0 * 2^k up to budget cap
    LogarithmicGrid,         # Log-spaced sizes between N_min and N_max
    StratifiedSlice,         # Sub-slices sampled from user's real dataset without synthetic bias
    AdaptiveTimeBudgeted     # Stops adding larger N points once marginal time/RAM budget is reached
}

$enum: MemoryDomain {
    CpuHeap,
    CpuStack,
    RoutineSlab,
    VmemTier0,
    VmemTier2,
    GpuGlobalVram,
    GpuSharedSram,
    GpuPinnedHost
}

$enum: LeakKind {
    DefiniteUnfreed,         # Reachable pointer lost and never freed
    PossibleInteriorPtr,     # Only interior offset references remain
    RefCountCycle,           # Shared[T] cycle without Weak[T] breaker
    MonotonicGrowthDrift,    # Live bytes grow monotonically across repeated steady-state runs
    GpuUnfreedBuffer,        # Device VRAM buffer / stream / texture never destroyed
    DoubleFreeOrUaf          # Duplicate free or dangling access caught by shadow tags
}

$enum: BottleneckBound {
    ComputeBound,
    MemoryBandwidthBound,
    CacheLatencyBound,
    BranchMispredictBound,
    LockContentionBound,
    FalseSharingBound,
    PciTransferBound,
    BalancedOptimal
}

$enum: ReportFormat {
    SummaryText,
    Json,
    Csv,
    Markdown,
    FoldedFlamegraph
}
```

---

# 3. MEASUREMENT, TELEMETRY & COMPLEXITY STRUCTS (`$struct`)

```vetra
$struct: TimingStats {
    uint64 iterations;
    uint32 warmup_iterations;
    uint32 outliers_trimmed;
    uint64 min_ns;
    uint64 max_ns;
    float64 mean_ns;
    float64 median_p50_ns;
    float64 p90_ns;
    float64 p95_ns;
    float64 p99_ns;
    float64 p99_9_ns;
    float64 stddev_ns;
    float64 cv_pct;
    uint64 cycles_mean;
    float64 ops_per_sec;
}

$struct: CpuUsageSnapshot {
    uint64 wall_ns;
    uint64 user_ns;
    uint64 sys_ns;
    float64 utilization_pct;
    uint16 active_cores;
    float64 smt_sibling_pct;
    uint64 instructions_retired;
    uint64 cycles_elapsed;
    float64 ipc;
    float64 l1d_miss_rate;
    float64 l2_miss_rate;
    float64 l3_miss_rate;
    float64 branch_mispredict_rate;
    uint64 context_switches_vol;
    uint64 context_switches_invol;
    uint64 tc_steals;
    uint64 pipeline_stall_cycles;
}

$struct: GpuUsageSnapshot {
    uint16 device_id;
    uint64 kernel_time_ns;
    float64 sm_occupancy_pct;
    float64 warp_exec_efficiency_pct;
    float64 branch_divergence_pct;
    float64 tensor_core_util_pct;
    float64 pcie_h2d_gbps;
    float64 pcie_d2h_gbps;
    float64 mem_stall_pct;
    float64 barrier_stall_pct;
    float64 achieved_gflops;
}

$struct: MemoryUsageSnapshot {
    uint64 cpu_rss_bytes;
    uint64 cpu_vms_bytes;
    uint64 cpu_heap_live_bytes;
    uint64 cpu_heap_peak_bytes;
    uint64 cpu_stack_peak_bytes;
    uint64 routine_slab_bytes;
    uint64 alloc_count;
    uint64 free_count;
    float64 fragmentation_ratio;
    uint64 gpu_vram_used_bytes;
    uint64 gpu_vram_peak_bytes;
    uint64 gpu_vram_reserved_bytes;
    uint64 gpu_shared_sram_bytes;
    uint64 gpu_pinned_host_bytes;
}

$struct: SubSamplePoint {
    uint64 input_size_n;
    uint32 trials_run;
    float64 median_time_ns;
    uint64 cpu_cycles;
    uint64 peak_cpu_ram_bytes;
    uint64 peak_gpu_vram_bytes;
    float64 cpu_util_pct;
    float64 gpu_util_pct;
}

$struct: ComplexityFitResult {
    ComplexityClass estimated_time_class;
    ComplexityClass estimated_space_class;
    string time_formula_str;
    string space_formula_str;
    float64 r_squared_time;
    float64 r_squared_space;
    float64 aicc_score;
    float64 confidence_pct;
    float64 exponent_alpha;
    bool is_memory_bound;
}

$struct: ExtrapolationForecast {
    uint64 target_n;
    float64 predicted_time_ns;
    float64 time_ci95_low_ns;
    float64 time_ci95_high_ns;
    uint64 predicted_cpu_ram_bytes;
    uint64 predicted_gpu_vram_bytes;
    bool exceeds_sla;
    bool exceeds_ram_cap;
    bool exceeds_vram_cap;
}

$struct: LeakRecord {
    uint64 alloc_id;
    MemoryDomain domain;
    uint64 bytes_leaked;
    uint32 alloc_count;
    LeakKind leak_kind;
    uint64 callsite_hash;
    string symbol_trace;
    uint64 age_ms;
}

$struct: LeakReport {
    uint64 total_leaked_cpu_bytes;
    uint64 total_leaked_gpu_vram_bytes;
    uint32 definite_leaks;
    uint32 cycles_detected;
    uint32 drift_warnings;
    $list[LeakRecord] records;
}

$struct: EfficiencyScorecard {
    float64 overall_score_0_100;
    float64 ipc_efficiency_pct;
    float64 vram_bw_efficiency_pct;
    float64 cache_locality_score;
    uint32 false_sharing_hotspots;
    float64 parallel_scaling_efficiency_pct;
    float64 arithmetic_intensity_flop_per_byte;
    BottleneckBound primary_bottleneck;
    $list[string] recommendations;
}

$struct: FullProfileBundle {
    string label;
    TimingStats timing;
    CpuUsageSnapshot cpu;
    GpuUsageSnapshot gpu;
    MemoryUsageSnapshot memory;
    EfficiencyScorecard efficiency;
    LeakReport leaks;
    Option[ComplexityFitResult] complexity;
}
```

---

# 4. CORE PROFILER, COMPLEXITY, LEAK & EFFICIENCY CLASSES (`$cls` / `$obj`)

```vetra
$cls: ($name <- "CpuMonitor") {
    $attr: sample_interval_us: uint32;
    $method: "start"() -> void {}
    $method: "stop"() -> CpuUsageSnapshot {}
    $method: "read_pmu_ipc"() -> float64 { $ret 0.0; }
}

$cls: ($name <- "GpuMonitor") {
    $attr: device_id: uint16;
    $method: "start"(uint16 dev_id) -> void {}
    $method: "stop"() -> GpuUsageSnapshot {}
    $method: "query_vram_live"() -> uint64 { $ret 0; }
}

$cls: ($name <- "MemoryTracker") {
    $method: "snapshot"() -> MemoryUsageSnapshot {}
    $method: "reset_peaks"() -> void {}
    $method: "diff"(MemoryUsageSnapshot before, MemoryUsageSnapshot after) -> MemoryUsageSnapshot {}
}

$cls: ($name <- "TimeAndSpaceComplexityEstimator") {
    $attr: strategy: SamplingStrategy;
    $attr: time_budget_ms: uint64;
    $attr: max_ram_cap_bytes: uint64;
    $attr: samples: $list[SubSamplePoint];

    $build: (SamplingStrategy strategy, uint64 time_budget_ms) {
        $cslf.strategy = strategy;
        $cslf.time_budget_ms = time_budget_ms;
    }

    $method: "run_subsample_sweep"[Arg]($fn target_fn, $fn gen_input_of_size, $list[uint64] sizes) -> ComplexityFitResult {}
    $method: "extrapolate"(ComplexityFitResult fit, uint64 target_n, uint64 sla_ns, uint64 ram_cap, uint64 vram_cap) -> ExtrapolationForecast {}
}

$cls: ($name <- "LeakDetector") {
    $attr: track_gpu_vram: bool;
    $attr: track_routine_slabs: bool;
    $attr: detect_cycles: bool;

    $method: "start_capture"() -> void {}
    $method: "stop_and_diff"() -> LeakReport {}
    $method: "check_steady_state_drift"[F](F workload_fn, uint32 repeats) -> LeakReport {}
}

$cls: ($name <- "EfficiencyAnalyzer") {
    $method: "evaluate"(CpuUsageSnapshot cpu, GpuUsageSnapshot gpu, MemoryUsageSnapshot mem) -> EfficiencyScorecard {}
    $method: "scaling_sweep"[F](F parallel_fn, $list[uint16] worker_counts) -> $list[float64] {}
    $method: "scan_false_sharing"() -> $list[string] {}
}

$cls: ($name <- "CodeProfiler") {
    $attr: enable_cpu: bool;
    $attr: enable_gpu: bool;
    $attr: enable_mem: bool;
    $attr: enable_leaks: bool;

    $method: "run"[F](string label, F workload_fn, uint32 warmup, uint32 iters) -> FullProfileBundle {}
    $method: "$wrap"[Target](Target target) -> Target { @preserve_meta; $ret target; }
}

$cls: ($name <- "ProfileReportExporter") {
    $method: "export"(FullProfileBundle bundle, ReportFormat fmt, string out_path) -> Result[bool, string] {
        $ret Ok(true);
    }
}
```

---

# 5. SUB-SAMPLING & EXTRAPOLATION COMPLEXITY ESTIMATION ENGINE

`TimeAndSpaceComplexityEstimator` determines both **time complexity $T(N)$** and **space complexity $S(N)$** automatically from empirical measurements without requiring full production-scale runs:

1. **Budgeted Sub-Sampling & Exponential Runaway Guard**:
   - Samples $N_1 < N_2 < \dots < N_m$ via `GeometricDoubling` ($64, 128, 256, \dots$), `LogarithmicGrid`, or `StratifiedSlice` (taking stratified sub-slices of large real user inputs).
   - Before scheduling size $N_{k+1}$, checks the doubling ratio $r = T(N_k)/T(N_{k-1})$: if predicted $T(N_{k+1})$ exceeds remaining `time_budget_ms` or `max_ram_cap_bytes` (e.g., for $O(2^N)$ or $O(N^3)$), the guard halts safely without hanging or OOM-crashing.
2. **Median Aggregation & Noise Filtering**:
   - Each size $N_k$ performs warmup runs plus repeated trials; records median elapsed time $T(N_k)$, CPU cycles, peak CPU RAM $M_{\text{cpu}}(N_k)$, and peak GPU VRAM $M_{\text{gpu}}(N_k)$, rejecting OS jitter spikes via Median Absolute Deviation (`MAD`).
3. **IRLS / OLS Basis Fitting & AICc Model Selection**:
   - Fits candidate basis functions $\{\, 1,\ \log_2 N,\ N^\alpha,\ N,\ N\log_2 N,\ N\log_2^2 N,\ N^2,\ N^3,\ 2^N,\ N! \,\}$ separately for Time and Space using Huber-weighted Iteratively Reweighted Least Squares (IRLS).
   - Scores every candidate with **Corrected Akaike Information Criterion (`AICc`)** plus **$R^2$** and normalized RMSE so simpler models ($O(N)$) win cleanly over noisy over-parameterized curves ($O(N \log N)$ / $O(N^2)$) unless growth justifies the higher complexity term!
4. **Target-Scale Extrapolation & SLA/OOM Risk Forecasting**:
   - Projects predicted runtime $T(N_{\text{prod}})$ with **$95\%$ confidence interval** $[T_{\text{low}}, T_{\text{high}}]$, predicted CPU RAM bytes, and predicted GPU VRAM bytes at production sizes ($N = 10^5, 10^6, 10^8$), automatically flagging `exceeds_sla`, `exceeds_ram_cap`, or `exceeds_vram_cap`.

---

# 6. MEMORY LEAK, DRIFT & EFFICIENCY ANALYSIS INTERNALS

- **Call-Site Stack Ledger (`$vmem.$tier0_cache`)**: Lightweight hash table maps `(alloc_ptr -> {size, domain, stack_hash, timestamp})` across system heap (`malloc`), `$std::mem` custom allocators (`Arena`/`Slab`/`Buddy`), `$routine` stack expansions, `$micro_frame` slabs, and GPU device allocations (`GpuGlobalVram`, `GpuPinnedHost`).
- **Leak Classification Rules**:
  1. **`DefiniteUnfreed` / `GpuUnfreedBuffer`**: Allocations created inside the captured region still live after scope teardown without escaping via return value or channel handoff.
  2. **`RefCountCycle`**: Walks live `Shared[T]` graphs using trial decrement / Tarjan SCC detection to locate uncollected cycles missing `Weak[T]`.
  3. **`MonotonicGrowthDrift`**: Executes repeated warmup/steady iterations (`check_steady_state_drift`); uses Theil-Sen linear slope check on post-GC/post-iteration live bytes to prove leak-free stability (`slope ~ 0`) vs. slow leak (`slope > 0 bytes/iter`).
- **Efficiency & False-Sharing Diagnostics**:
  - Computes **Arithmetic Intensity** $I = \text{FLOPs} / \text{Bytes\_Transferred}$ to place code cleanly on the hardware CPU/GPU **Roofline**.
  - Audits per-core L1D snoop invalidations (`HITM`) to flag cache-line false sharing across SMT hyperthreads and recommends `@align(64)` / `CachePaddedWorkerSlotArray` fixes.
  - Runs automated strong/weak scaling sweeps across `1, 2, 4, 8, ...` workers (`$worker_pool` / `$tc`) to report parallel speedup $S(P)$ and Amdahl serial fraction.

---

# 7. BUILT-IN ATTACHABLE PROFILING PIPELINES (`$pl`)

```vetra
$pl: ($name <- "pl_profile_telemetry_capture"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $stage: "WARMUP"   <- $fn:"warmup_target"()              |> $latch[IF_ID];
    $stage: "SNAP_PRE" <- $fn:"capture_pre_snapshots"()      |> $latch[ID_EX];
    $stage: "EXEC_PMU" <- $fn:"timed_exec_with_pmu_gpu"()    |> $latch[EX_MEM];
    $stage: "SNAP_POST"<- $fn:"capture_post_and_stats"()     |> $latch[MEM_WB];
    $stage: "REPORT"   <- $fn:"assemble_full_profile_bundle"();
}

$pl: ($name <- "pl_complexity_subsample_extrapolate"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $stage: "GEN_N"    <- $fn:"build_subsample_sizes"()      |> $latch[IF_ID];
    $stage: "MEASURE"  <- $worker_pool:"default_ht_pool"     ||> $latch[ID_EX];
    $stage: "FIT_IRLS" <- $fn:"fit_candidate_big_o_models"() |> $latch[EX_MEM];
    $stage: "SELECT"   <- $fn:"select_aicc_best_model"()     |> $latch[MEM_WB];
    $stage: "FORECAST" <- $fn:"extrapolate_production_n"();
}

$pl: ($name <- "pl_leak_and_efficiency_audit"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $stage: "HOOKS"    <- $fn:"enable_stack_alloc_hooks"()   |> $latch[IF_ID];
    $stage: "RUN"      <- $fn:"execute_target_under_audit"() |> $latch[ID_EX];
    $stage: "DIFF"     <- $fn:"diff_heap_vram_and_cycles"()  |> $latch[EX_MEM];
    $stage: "ROOFLINE" <- $fn:"compute_efficiency_scorecard"();
}
```

---

# 8. FORMAL STATE MACHINES (`$stmac`)

Strictly adhering to the **State Struct Invariant**, every state across all three profiler state machines is declared individually as a `$struct: $state_...`:

```vetra
# 1. Profiler Session Lifecycle FSM (stmac_profiler_session_fsm)
$struct: $state_prof_idle        { $id: 0; $name: "PROF_IDLE";        }
$struct: $state_prof_warmup      { $id: 1; $name: "PROF_WARMUP";      }
$struct: $state_prof_sampling    { $id: 2; $name: "PROF_SAMPLING";    }
$struct: $state_prof_aggregating { $id: 3; $name: "PROF_AGGREGATING"; }
$struct: $state_prof_reported    { $id: 4; $name: "PROF_REPORTED";    }
$struct: $state_prof_aborted     { $id: 5; $name: "PROF_ABORTED";     }

$stmac: ($name <- "stmac_profiler_session_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_prof_idle;
    $transition: ($from <- &$state_prof_idle, $to <- &$state_prof_warmup, $guard <- (start_cmd == true)) { $current_state <- &$state_prof_warmup; }
    $transition: ($from <- &$state_prof_warmup, $to <- &$state_prof_sampling, $guard <- (warmup_done == true)) { $current_state <- &$state_prof_sampling; }
    $transition: ($from <- &$state_prof_sampling, $to <- &$state_prof_aggregating, $guard <- (iters_done == true)) { $current_state <- &$state_prof_aggregating; }
    $transition: ($from <- &$state_prof_aggregating, $to <- &$state_prof_reported, $guard <- (bundle_ready == true)) { $current_state <- &$state_prof_reported; }
    $transition: ($from <- &$state_prof_sampling, $to <- &$state_prof_aborted, $guard <- (budget_exceeded == true)) { $current_state <- &$state_prof_aborted; }
}

# 2. Complexity Sub-Sampling & Extrapolation FSM (stmac_complexity_estimator_fsm)
$struct: $state_cmp_init          { $id: 0; $name: "CMP_INIT";           }
$struct: $state_cmp_subsampling   { $id: 1; $name: "CMP_SUBSAMPLING";    }
$struct: $state_cmp_budget_guard  { $id: 2; $name: "CMP_BUDGET_GUARD";   }
$struct: $state_cmp_fitting       { $id: 3; $name: "CMP_FITTING_MODELS"; }
$struct: $state_cmp_extrapolating { $id: 4; $name: "CMP_EXTRAPOLATING";  }
$struct: $state_cmp_complete      { $id: 5; $name: "CMP_COMPLETE";       }

$stmac: ($name <- "stmac_complexity_estimator_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cmp_init;
    $transition: ($from <- &$state_cmp_init, $to <- &$state_cmp_subsampling, $guard <- (sizes_ready == true)) { $current_state <- &$state_cmp_subsampling; }
    $transition: ($from <- &$state_cmp_subsampling, $to <- &$state_cmp_budget_guard, $guard <- (sample_recorded == true)) { $current_state <- &$state_cmp_budget_guard; }
    $transition: ($from <- &$state_cmp_budget_guard, $to <- &$state_cmp_subsampling, $guard <- (more_sizes == true && within_budget == true)) { $current_state <- &$state_cmp_subsampling; }
    $transition: ($from <- &$state_cmp_budget_guard, $to <- &$state_cmp_fitting, $guard <- (more_sizes == false || within_budget == false)) { $current_state <- &$state_cmp_fitting; }
    $transition: ($from <- &$state_cmp_fitting, $to <- &$state_cmp_extrapolating, $guard <- (fit_selected == true)) { $current_state <- &$state_cmp_extrapolating; }
    $transition: ($from <- &$state_cmp_extrapolating, $to <- &$state_cmp_complete, $guard <- (forecast_ready == true)) { $current_state <- &$state_cmp_complete; }
}

# 3. Leak Detector FSM (stmac_leak_detector_fsm)
$struct: $state_leak_disabled      { $id: 0; $name: "LEAK_DISABLED";      }
$struct: $state_leak_hooking_allocs{ $id: 1; $name: "LEAK_HOOKING_ALLOCS";}
$struct: $state_leak_diffing       { $id: 2; $name: "LEAK_DIFFING";       }
$struct: $state_leak_cycle_scan    { $id: 3; $name: "LEAK_CYCLE_SCAN";    }
$struct: $state_leak_clean         { $id: 4; $name: "LEAK_CLEAN";         }
$struct: $state_leak_detected      { $id: 5; $name: "LEAK_DETECTED";      }

$stmac: ($name <- "stmac_leak_detector_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_leak_disabled;
    $transition: ($from <- &$state_leak_disabled, $to <- &$state_leak_hooking_allocs, $guard <- (capture_started == true)) { $current_state <- &$state_leak_hooking_allocs; }
    $transition: ($from <- &$state_leak_hooking_allocs, $to <- &$state_leak_diffing, $guard <- (capture_stopped == true)) { $current_state <- &$state_leak_diffing; }
    $transition: ($from <- &$state_leak_diffing, $to <- &$state_leak_cycle_scan, $guard <- (diff_done == true)) { $current_state <- &$state_leak_cycle_scan; }
    $transition: ($from <- &$state_leak_cycle_scan, $to <- &$state_leak_clean, $guard <- (leak_bytes == 0)) { $current_state <- &$state_leak_clean; }
    $transition: ($from <- &$state_leak_cycle_scan, $to <- &$state_leak_detected, $guard <- (leak_bytes > 0)) { $current_state <- &$state_leak_detected; }
}
```

---

# 9. TOP-LEVEL CONVENIENCE FUNCTIONS (`$fn`)

```vetra
$fn:"profile_code"[F](string label, F workload_fn, uint32 warmup <- 5, uint32 iters <- 100) -> FullProfileBundle {}
$fn:"benchmark_fn"[F](F workload_fn, uint32 warmup <- 10, uint32 iters <- 1000) -> TimingStats {}
$fn:"measure_cpu_gpu_usage"[F](F workload_fn) -> (CpuUsageSnapshot, GpuUsageSnapshot) {}
$fn:"measure_ram_vram"[F](F workload_fn) -> MemoryUsageSnapshot {}
$fn:"estimate_complexity"($fn target_fn, $fn gen_input, $list[uint64] sizes, SamplingStrategy strat <- SamplingStrategy::GeometricDoubling) -> ComplexityFitResult {}
$fn:"extrapolate_cost"(ComplexityFitResult fit, uint64 target_n, uint64 sla_ns, uint64 ram_cap, uint64 vram_cap) -> ExtrapolationForecast {}
$fn:"detect_leaks"[F](F workload_fn, bool track_gpu_vram <- true) -> LeakReport {}
$fn:"analyze_efficiency"(CpuUsageSnapshot cpu, GpuUsageSnapshot gpu, MemoryUsageSnapshot mem) -> EfficiencyScorecard {}
$fn:"scaling_sweep"[F](F parallel_fn, $list[uint16] workers) -> $list[float64] {}
$fn:"export_report"(FullProfileBundle bundle, ReportFormat fmt, string path) -> Result[bool, string] {}
```

---

# 10. BUILT-IN `$@` PROFILER DECORATORS (`$dec` FROM `$std::decorators`)

Built directly using the flat `$dec` convention from [`std-higher-order-functions-library.md`](std-higher-order-functions-library.md), every profiler capability attaches effortlessly via `$@` above **any** function, routine, class, struct, container, pipeline, state machine, or usage block:

```vetra
$dec: "Profile"(bool cpu <- true, bool gpu <- true, bool mem <- true) for [Function, Routine, Class, Pipeline, StateMachine, UsageBlock] {
    $around($proceed): {
        $var: FullProfileBundle rep <- profile_code("decorated_target", $proceed, warmup: 3, iters: 50);
        log(rep.label, "time_p50_ns:", rep.timing.median_p50_ns, "cpu%:", rep.cpu.utilization_pct,
            "gpu_sm%:", rep.gpu.sm_occupancy_pct, "ram_peak:", rep.memory.cpu_heap_peak_bytes,
            "vram_peak:", rep.memory.gpu_vram_peak_bytes);
        $ret $proceed();
    }
}

$dec: "Bench"(uint32 warmup <- 10, uint32 iters <- 500) for [Function, Routine, UsageBlock] {
    $around($proceed): {
        $var: TimingStats st <- benchmark_fn($proceed, warmup: warmup, iters: iters);
        log("BENCH p50:", st.median_p50_ns, "ns | p99:", st.p99_ns, "ns | ops/s:", st.ops_per_sec);
        $ret $proceed();
    }
}

$dec: "LeakCheck"(bool track_gpu_vram <- true, bool fail_on_leak <- true) for [Function, Routine, Class, Container, UsageBlock] {
    $around($proceed): {
        $var: LeakDetector ld <- LeakDetector { track_gpu_vram: track_gpu_vram, track_routine_slabs: true, detect_cycles: true };
        ld.start_capture();
        $var: auto out <- $proceed();
        $var: LeakReport lr <- ld.stop_and_diff();
        if (lr.total_leaked_cpu_bytes > 0 || lr.total_leaked_gpu_vram_bytes > 0) {
            log("LEAK DETECTED CPU:", lr.total_leaked_cpu_bytes, "VRAM:", lr.total_leaked_gpu_vram_bytes);
            if (fail_on_leak) { $panic("Memory/VRAM leak check failed"); }
        }
        $ret out;
    }
}

$dec: "EstimateComplexity"($list[uint64] sizes <- [128, 256, 512, 1024, 4096], uint64 target_n <- 1_000_000) for [Function, Routine, Pipeline] {
    $before: { log("Running sub-sampling complexity sweep across sizes:", sizes); }
}

$dec: "GpuTrace"(uint16 device_id <- 0) for [Function, Routine, Pipeline, UsageBlock] {
    $around($proceed): {
        $var: GpuMonitor gm <- GpuMonitor { device_id: device_id };
        gm.start(device_id);
        $var: auto out <- $proceed();
        $var: GpuUsageSnapshot gs <- gm.stop();
        log("GPU SM%:", gs.sm_occupancy_pct, "WarpEff%:", gs.warp_exec_efficiency_pct, "VRAM_H2D_GBs:", gs.pcie_h2d_gbps);
        $ret out;
    }
}

$dec: "EfficiencyAudit"(float64 min_ipc <- 1.5) for [Function, Routine, Class, Pipeline, UsageBlock] {
    $before: { log("Auditing IPC, cache locality, false sharing & roofline bound..."); }
}
```

---

# 11. EXHAUSTIVE END-TO-END USAGE EXAMPLES

## 11.1 Sub-Sampling Big-O Complexity Estimator & Production Extrapolation
```vetra
at $env:$path::$default <- "std.profiler" get .

$fn:"gen_random_array"(uint64 n) -> Arr[float32:n] { $ret alloc_random_f32(n); }
$fn:"candidate_algorithm"(Arr[float32:n] data) -> void { sort_and_transform(data); }

$fn:"run_complexity_forecast"() -> void {
    $var: ComplexityFitResult fit <- estimate_complexity(
        target_fn: candidate_algorithm,
        gen_input: gen_random_array,
        sizes: [128, 256, 512, 1024, 2048, 4096, 8192],
        strat: SamplingStrategy::GeometricDoubling
    );

    # Extrapolate cost & RAM/VRAM to N = 10,000,000 against a 500ms SLA and 16GB RAM limit
    $var: ExtrapolationForecast f <- extrapolate_cost(
        fit: fit,
        target_n: 10_000_000,
        sla_ns: 500_000_000,
        ram_cap: 16 * 1024 * 1024 * 1024,
        vram_cap: 8 * 1024 * 1024 * 1024
    );

    log("Time Complexity:", fit.time_formula_str, "R2:", fit.r_squared_time);
    log("Space Complexity:", fit.space_formula_str, "R2:", fit.r_squared_space);
    log("Predicted @ 10M ms:", f.predicted_time_ns / 1_000_000.0, "Exceeds SLA:", f.exceeds_sla);
}
```

## 11.2 One-Line `$@` Stacked Decorators: CPU/GPU Telemetry + Leak Check + Parallel Scaling Audit
```vetra
$@ Profile(cpu <- true, gpu <- true, mem <- true)
$@ LeakCheck(track_gpu_vram <- true, fail_on_leak <- true)
$@ EfficiencyAudit(min_ipc <- 2.0)
$fn:"hybrid_matrix_kernel"(Arr[float32:65536] a, Arr[float32:65536] b) -> float32 {
    $ret gpu_cpu_fused_dot(a, b);
}
```

---

# 11A. DEEP LEARNING TRACE PROFILER, FLOP COUNTER & TENSORBOARD SUMMARY WRITER (`$std::profiler::dl`)

Provides complete **`torch.profiler` (`ProfilerActivity`, `schedule`, `record_function`, `FlopCounterMode`)** and **`tf.summary` / `torch.utils.tensorboard.SummaryWriter`** parity integrated cleanly with [`$std::dl`](../ml-dl/std-deep-learning-library.md):

```vetra
$enum: ProfilerActivity { CPU, CUDA, XPU, MTIA }

$struct: ProfilerSchedule { u32 wait <- 0u; u32 warmup <- 1u; u32 active <- 3u; u32 repeat <- 0u; u32 skip_first <- 0u; }

$cls: "DlTraceProfiler" {
    $mtd: "new"(&$arr[ProfilerActivity] activities, &ProfilerSchedule schedule, bool record_shapes <- false, bool profile_memory <- false, bool with_stack <- false, bool with_flops <- false) -> DlTraceProfiler;
    $mtd: "start"() -> void;
    $mtd: "step"() -> void;
    $mtd: "stop"() -> void;
    $mtd: "record_function"(str name, Fn[void()] body) -> void;
    $mtd: "export_chrome_trace"(str path) -> void;
    $mtd: "export_stacks"(str path, str metric <- "self_cuda_time_total") -> void;
    $mtd: "key_averages"(bool group_by_input_shape <- false, bool group_by_stack_n <- 0u) -> $list[$dict];
}

$cls: "FlopCounterMode" {
    $mtd: "new"(bool display <- true, u32 depth <- 2u) -> FlopCounterMode;
    $mtd: "get_total_flops"() -> u64;
    $mtd: "get_flop_counts"() -> $dict;
}

$cls: "SummaryWriter" {
    $mtd: "new"(str log_dir <- "runs/", u64 flush_secs <- 120u) -> SummaryWriter;
    $mtd: "add_scalar"(str tag, float64 scalar_value, u64 global_step) -> void;
    $mtd: "add_scalars"(str main_tag, $dict tag_scalar_dict, u64 global_step) -> void;
    $mtd: "add_histogram"(str tag, &$param[float32] values, u64 global_step) -> void;
    $mtd: "add_image"(str tag, &TorchTensor[uint8] img_tensor, u64 global_step) -> void;
    $mtd: "add_hparams"($dict hparam_dict, $dict metric_dict) -> void;
    $mtd: "add_text"(str tag, str text_string, u64 global_step) -> void;
    $mtd: "add_embedding"(&TorchTensor[float32] mat, Option[$list[str]] metadata <- None, u64 global_step <- 0u) -> void;
    $mtd: "flush"() -> void;
    $mtd: "close"() -> void;
}
```

---

# 11B. STATISTICAL BENCHMARK ENGINE (`$std::profiler::bench`)

Parity with Python `timeit`/`pyperf`, Rust `criterion`, Java JMH, C++ Google Benchmark, Go `testing.B`. Used by `$bench:` blocks and `$@ Bench`.

```vetra
$struct: BenchConfig {
    u32 warmup_iters;               # default 10; adaptive warmup stops when 3 consecutive batches differ < 1 percent
    u32 min_samples;                # default 30 batches
    u64 target_batch_ns;            # batch size is chosen so one batch lasts >= this (default 10 ms; defeats timer granularity)
    u64 max_total_ns;               # hard budget (default 5 s)
    f64 confidence;                 # default 0.95
    u32 bootstrap_resamples;        # default 10_000 (seeded: deterministic)
    bool pin_cpu;                   # pin to one core and disable migration during the run
    Option[string] baseline_file;   # JSON from an earlier run for regression detection
    f64 noise_threshold;            # relative change below this is "unchanged" (default 0.02)
}

$enum: ChangeVerdict : u8 { Improved = 0, Unchanged = 1, Regressed = 2, Inconclusive = 3 }
$enum: OutlierClass : u8 { None = 0, LowMild = 1, LowSevere = 2, HighMild = 3, HighSevere = 4 }   # Tukey fences 1.5 / 3.0 IQR

$struct: BenchResult {
    TimingStats stats;
    f64 mean_ci_low_ns;  f64 mean_ci_high_ns;     # percentile bootstrap CI of the mean
    f64 median_ci_low_ns; f64 median_ci_high_ns;
    f64 slope_ns_per_iter;                         # OLS slope of batch-time vs batch-iterations (cancels fixed overhead)
    f64 r_squared;
    $list[Tuple[OutlierClass, u32]] outliers;
    Option[ChangeVerdict] verdict;                 # when baseline_file given
    Option[f64] change_pct;                        # + = slower
    Option[f64] p_value;                           # Mann-Whitney U against the baseline samples
}

$fn:"bench"[F](string name, F f, BenchConfig cfg) -> $handle[Result[BenchResult, ProfilerError]];
$fn:"black_box"[T](T v) -> T;                      # opaque barrier: the optimiser must assume v is read and modified (asm volatile-equivalent, zero instructions)
$fn:"bench_with_input"[I, F](string name, I input, F f, BenchConfig cfg) -> $handle[Result[BenchResult, ProfilerError]];
$fn:"bench_compare"(&BenchResult a, &BenchResult b, f64 alpha <- 0.05) -> ChangeVerdict;
```
Method: (1) calibrate the clock (read cost, resolution) and subtract the empty-loop cost; (2) choose batch size `k` so a batch >= `target_batch_ns`; (3) collect `min_samples` batches of `k` calls, record `time/k`; (4) classify outliers with Tukey fences, *report but do not drop* them (only `TimingStats.outliers_trimmed` counts values excluded from the mean when `trim_outliers <- true`); (5) bootstrap the mean/median CI with a seeded `Rng` (seed = hash of the benchmark name, so results are reproducible); (6) regression test: Mann-Whitney U on batch means vs baseline plus a relative-change gate `|change| > noise_threshold`. `$bench` blocks that allocate or perform I/O must wrap results with `black_box`. The harness never uses wall-clock (`CLOCK_REALTIME`); it uses the monotonic raw clock plus cycle counter.

---

# 11C. SAMPLING PROFILER, TRACING SPANS & ALLOCATION PROFILER (`$std::profiler::trace`)

```vetra
$struct: SamplerConfig {
    u32 hz;                           # default 99 (avoids lockstep with 100 Hz timers); max 10_000
    bool wall_clock;                  # false = CPU-time sampling (SIGPROF / perf cpu-clock); true = wall-clock incl. blocked time (off-CPU)
    u32 max_stack_depth;              # default 128
    bool include_native_frames;       # resolve via DWARF/CFI (.eh_frame); false = frame-pointer walk only
    bool include_routine_ids;         # tag each sample with $routine / $micro_routine / $nano_routine id and the worker core
}

$struct: StackSample { u64 timestamp_ns; u32 core; u64 routine_id; $list[u64] frames; }          # frames are return addresses, leaf first

$class: "SamplingProfiler" {
    $fn:"start"(SamplerConfig cfg) -> $handle[Result[void, ProfilerError]];
    $fn:"stop"() -> $handle[Result[SampleSet, ProfilerError]];
    $fn:"snapshot"() -> SampleSet;                                                    # non-destructive, COMPUTE
}
$struct: SampleSet { $list[StackSample] samples; u64 duration_ns; u32 dropped; }
$fn:"fold_stacks"(&SampleSet s, bool by_routine <- false) -> string;                  # collapsed stacks "a;b;c 17" for flamegraph.pl / speedscope / inferno
$fn:"top_functions"(&SampleSet s, u32 n <- 20) -> $list[Tuple[string, f64, f64]];     # (symbol, self %, total %) = pprof `top`

# tracing spans (Rust `tracing`, OpenTelemetry spans, Chrome trace events)
$struct: SpanId { u64 id; }
$fn:"span_begin"(str name, str category <- "") -> SpanId;                             # <= 12 ns; writes into the thread-local $tier0_cache SPSC ring
$fn:"span_end"(SpanId id) -> void;
$fn:"span_event"(str name, $list[Tuple[str, str]] fields <- []) -> void;              # instant event
$fn:"counter_sample"(str name, f64 value) -> void;                                    # Chrome "C" counter track
$enum: TraceFormat : u8 { ChromeJson = 0, Perfetto = 1, Pprof = 2, Speedscope = 3, CollapsedStacks = 4, OtlpSpans = 5 }
$fn:"export_trace"(&SampleSet s, TraceFormat fmt, string path) -> $handle[Result[u64, ProfilerError]];

# allocation profiler (heaptrack / dhat / tracemalloc parity)
$struct: AllocSite { u64 stack_hash; u64 live_bytes; u64 live_count; u64 total_bytes; u64 total_count; u64 peak_bytes; }
$class: "AllocProfiler" {
    $fn:"start"(u32 sample_rate_bytes <- 524288) -> Result[void, ProfilerError];       # statistical: ~1 sample per 512 KiB allocated (unbiased by size weighting)
    $fn:"snapshot"() -> AllocSnapshot;                                                # tracemalloc.take_snapshot
    $fn:"compare"(&AllocSnapshot before, &AllocSnapshot after) -> $list[AllocSite];   # tracemalloc compare_to, sorted by growth
    $fn:"stop"() -> $list[AllocSite];
}
```
The sampler is *signal-free*: on Linux it uses `perf_event_open(PERF_COUNT_SW_CPU_CLOCK, sample_period)` with `PERF_SAMPLE_CALLCHAIN` into an mmap'd ring read by a collector routine (no SIGPROF interrupts the workload, no async-signal-safety constraints); without PMU permission it falls back to a timer thread that reads each worker's published frame pointer (lower accuracy, flagged `degraded: true` in the `SampleSet`). Symbolisation is lazy and offline (`fold_stacks`/`export_trace` resolve addresses through the object's `.debug` / `vetra_obj` symbol table; stripped binaries show addresses). Stack sampling is **statistical**: with `hz = 99` and a 10 s run, a function holding 5 percent of CPU time has a 95 percent CI of about +-1.4 percentage points (binomial); the report prints this error bar.

---

# 11D. PMU EVENT & GPU COUNTER TABLES

| Metric (`CpuUsageSnapshot` field) | x86-64 Intel | x86-64 AMD (Zen) | ARM64 (Neoverse/Apple) |
| :--- | :--- | :--- | :--- |
| `instructions_retired` | `INST_RETIRED.ANY` (fixed ctr 0) | `RETIRED_INSTRUCTIONS` | `INST_RETIRED` (0x08) |
| `cycles_elapsed` | `CPU_CLK_UNHALTED.THREAD` (fixed ctr 1) | `CYCLES_NOT_IN_HALT` | `CPU_CYCLES` (0x11) |
| `l1d_miss_rate` | `L1D.REPLACEMENT` / `MEM_INST_RETIRED.ALL_LOADS` | `L1_DC_REFILLS_*` | `L1D_CACHE_REFILL` (0x03) / `L1D_CACHE` (0x04) |
| `l2_miss_rate` | `L2_RQSTS.MISS` / `L2_RQSTS.REFERENCES` | `L2_CACHE_REQ_STAT.*` | `L2D_CACHE_REFILL` (0x17) / `L2D_CACHE` (0x16) |
| `l3_miss_rate` | `LONGEST_LAT_CACHE.MISS` / `.REFERENCE` | `L3LookupState` (uncore) | `LL_CACHE_MISS_RD` (0x37) / `LL_CACHE_RD` (0x36) |
| `branch_mispredict_rate` | `BR_MISP_RETIRED.ALL_BRANCHES` / `BR_INST_RETIRED.ALL_BRANCHES` | `RETIRED_BRANCH_INSTRUCTIONS_MISPREDICTED` | `BR_MIS_PRED_RETIRED` (0x22) / `BR_RETIRED` (0x21) |
| `pipeline_stall_cycles` | `CYCLE_ACTIVITY.STALLS_TOTAL` / top-down slots | `DISPATCH_RESOURCE_STALL_CYCLES` | `STALL_FRONTEND` (0x23) + `STALL_BACKEND` (0x24) |
| HITM (false sharing) | `MEM_LOAD_L3_HIT_RETIRED.XSNP_HITM` | `ls_dmnd_fills_from_sys.*` | `L1D_CACHE_REFILL_OUTER` + SPE |

Only 4 programmable + 3 fixed counters exist per core (Intel); the profiler time-multiplexes larger metric sets in groups of <= 4 events and *scales* each count by `time_enabled / time_running` (the `perf` convention), reporting `scaled: true`. Top-down (`Retiring`/`BadSpec`/`FrontendBound`/`BackendBound`) is computed from the architectural events when available. Under virtualisation without PMU passthrough, counters read 0 and the snapshot carries `pmu_available: false` (`ERR_PROF_PMU_PERMISSION_DENIED` is raised only if PMU data was *requested as mandatory*).

| GPU metric (`GpuUsageSnapshot` field) | NVIDIA (CUPTI / Nsight Compute) | AMD (rocprofiler / rocprof-sdk) | Intel (Level Zero metrics) |
| :--- | :--- | :--- | :--- |
| `sm_occupancy_pct` | `sm__warps_active.avg.pct_of_peak_sustained_active` | `Occupancy` / `VALUUtilization` | `EuActive` |
| `warp_exec_efficiency_pct` | `smsp__thread_inst_executed_per_inst_executed.ratio` | `VALUUtilization` | `EuThreadOccupancy` |
| `branch_divergence_pct` | `smsp__sass_branch_targets_threads_divergent` / `..._targets` | `SALUInsts` vs `VALUInsts` | – |
| `tensor_core_util_pct` | `sm__pipe_tensor_op_hmma_cycles_active.avg.pct_of_peak` | `MfmaUtil` (MI300) | `XmxActive` |
| `pcie_h2d_gbps` / `d2h_gbps` | `pcie__read_bytes` / `pcie__write_bytes` over time, NVML | `pcie_bw` (SMI) | `PcieBandwidth` |
| `mem_stall_pct` | `smsp__warp_issue_stalled_long_scoreboard_per_warp_active` | `MemUnitStalled` | `LoadStoreStalls` |
| `achieved_gflops` | `sm__sass_thread_inst_executed_op_*` weighted by FLOPs per op | `SQ_INSTS_VALU` x lanes | `GpuBusy` x `EuFlops` |

Absence of CUPTI/rocprofiler/Level Zero metrics runtime is `ERR_PROF_GPU_CUPTI_UNAVAILABLE` (generalised to any vendor). Kernel timings use device timestamp events (`cudaEventRecord`-class) and complete asynchronously (ASYNC).

---

# 11E. COMPLEXITY-ESTIMATION MATHEMATICS

For sizes `N_1..N_m` and median times `T_i` the estimator fits each candidate basis `g_j` in `y = a + b * g_j(N)` (two parameters, so `k = 2`; the power-law candidate `N^alpha` has `k = 3`, fitted by log-log regression then refined by Gauss-Newton on `alpha in (0.05, 0.95)`), weights from Huber IRLS (`delta = 1.345 * 1.4826 * MAD`), and scores

`AICc_j = m * ln(RSS_j / m) + 2k + 2k(k+1) / (m - k - 1)`

(requires `m >= k + 2`; with fewer than 3 distinct sizes the fit is refused, `ERR_PROF_INSUFFICIENT_SAMPLES_FOR_FIT`). The winner is the lowest `AICc`; a challenger must beat the incumbent simpler model by `Delta AICc >= 2` to replace it (Occam gate). `confidence_pct` is the Akaike weight `w_j = exp(-Delta_j / 2) / sum(exp(-Delta_i / 2))`. Candidate set (time and space separately): `1, log2 N, N^alpha, N, N log2 N, N log2^2 N, N^2, N^3, 2^N, N!`; the last two are only fitted if the measured doubling ratio exceeds 6 (otherwise they would overflow numerically and cannot win on small `m`). A basis is **rejected** if its slope `b <= 0` (time cannot decrease with N) except for `Constant_O1`.

Doubling-ratio sanity table (used by the budget guard and as a cross-check): for `N -> 2N` the expected time ratio is `~1` (O(1)), `~1.1` (O(log N)), `~1.41` (O(sqrt N)), `~2` (O(N)), `~2.1-2.2` (O(N log N) for N in 10^3..10^6), `~4` (O(N^2)), `~8` (O(N^3)), `2^N` (exponential: ratio itself doubles each step). The prediction at target size `N*` is `T(N*) = a + b g(N*)` with a 95 percent prediction interval from the residual standard error `s` and leverage `h*`: `T +- t_{0.975, m-k} * s * sqrt(1 + h*)`; because extrapolating by more than 100x leaves the data range, intervals are *widened by a factor `1 + log10(N*/N_m)/4`* and the forecast carries `extrapolation_factor` so callers can see how far outside the measured range it is. Cache and memory-tier effects create **regime changes** (L2 -> L3 -> DRAM at ~`10^5`, ~`10^7` elements): if the residuals show a significant knee (piecewise fit improves AICc by >= 10), the estimator reports the *largest-N regime* and sets `is_memory_bound`.

```vetra
$test: "complexity_classifies_linear_and_quadratic" {
    $var: ComplexityFitResult lin <- estimate_complexity(sum_array, gen_array, [1024, 2048, 4096, 8192, 16384, 32768], SamplingStrategy::GeometricDoubling).await.unwrap();
    assert_eq(lin.estimated_time_class, ComplexityClass::Linear_ON);
    assert_true(lin.r_squared_time > 0.95);
    $var: ComplexityFitResult quad <- estimate_complexity(all_pairs_count, gen_array, [128, 256, 512, 1024, 2048], SamplingStrategy::GeometricDoubling).await.unwrap();
    assert_eq(quad.estimated_time_class, ComplexityClass::Quadratic_ON2);
    $var: ExtrapolationForecast f <- extrapolate_cost(quad, 1_000_000, 500_000_000, 16 << 30, 0);
    assert_true(f.exceeds_sla);                                        # 10^12 pair operations cannot meet 500 ms
}

$test: "bench_detects_2x_regression_and_ignores_noise" {
    $var: BenchResult base <- bench("fast", $lambda: black_box(sum_range(1000)), BenchConfig::default()).await.unwrap();
    $var: BenchResult slow <- bench("slow", $lambda: black_box(sum_range(1000)); black_box(sum_range(1000)), BenchConfig::default()).await.unwrap();
    assert_eq(bench_compare(&base, &slow, 0.05), ChangeVerdict::Regressed);
    $var: BenchResult again <- bench("fast", $lambda: black_box(sum_range(1000)), BenchConfig::default()).await.unwrap();
    assert_eq(bench_compare(&base, &again, 0.05), ChangeVerdict::Unchanged);
}
```

---

# 12. EXPORT DECLARATIONS (`$export`) & `$default` PRELUDE MANIFEST

Public APIs exported by [`std-profiler-library.md`](std-profiler-library.md) conforming to the 22-category `$export` taxonomy (available globally under `$default` via `at $env:$path::$default <- "std.profiler" get .`):

```vetra
$export: {
    $obj: {
        CpuMonitor,
        GpuMonitor,
        MemoryTracker,
        TimeAndSpaceComplexityEstimator,
        LeakDetector,
        EfficiencyAnalyzer,
        CodeProfiler,
        ProfileReportExporter,
        DlTraceProfiler,
        FlopCounterMode,
        SummaryWriter,
        SamplingProfiler,
        AllocProfiler,
        HookProfilerBridge
    };
    $fn: {
        profile_code,
        benchmark_fn,
        measure_cpu_gpu_usage,
        measure_ram_vram,
        estimate_complexity,
        extrapolate_cost,
        detect_leaks,
        analyze_efficiency,
        scaling_sweep,
        export_report,
        bench,
        bench_with_input,
        bench_compare,
        black_box,
        fold_stacks,
        top_functions,
        span_begin,
        span_end,
        span_event,
        counter_sample,
        export_trace,
        Profile,
        Bench,
        LeakCheck,
        EstimateComplexity,
        GpuTrace,
        EfficiencyAudit
    };
    $pl: {
        pl_profile_telemetry_capture,
        pl_complexity_subsample_extrapolate,
        pl_leak_and_efficiency_audit
    };
    $struct: {
        TimingStats,
        CpuUsageSnapshot,
        GpuUsageSnapshot,
        MemoryUsageSnapshot,
        SubSamplePoint,
        ComplexityFitResult,
        ExtrapolationForecast,
        LeakRecord,
        LeakReport,
        EfficiencyScorecard,
        FullProfileBundle,
        ProfilerSchedule,
        BenchConfig,
        BenchResult,
        SamplerConfig,
        StackSample,
        SampleSet,
        SpanId,
        AllocSite,
        $state_prof_idle,
        $state_prof_warmup,
        $state_prof_sampling,
        $state_prof_aggregating,
        $state_prof_reported,
        $state_prof_aborted,
        $state_cmp_init,
        $state_cmp_subsampling,
        $state_cmp_budget_guard,
        $state_cmp_fitting,
        $state_cmp_extrapolating,
        $state_cmp_complete,
        $state_leak_disabled,
        $state_leak_hooking_allocs,
        $state_leak_diffing,
        $state_leak_cycle_scan,
        $state_leak_clean,
        $state_leak_detected
    };
    $enum: {
        ComplexityClass,
        SamplingStrategy,
        MemoryDomain,
        LeakKind,
        BottleneckBound,
        ReportFormat,
        ProfilerActivity,
        ChangeVerdict,
        OutlierClass,
        TraceFormat,
        ProfilerError
    };
    $stmac: {
        stmac_profiler_session_fsm,
        stmac_complexity_estimator_fsm,
        stmac_leak_detector_fsm
    }
}
```

---

# 13. OVERHEAD GUARANTEES, DETERMINISM & DIAGNOSTIC CODES

| Diagnostic / Event | Trigger Condition | Action |
| :--- | :--- | :--- |
| `PROF_SLA_EXCEEDED` | Extrapolated `T(N_target) > SLA_ns` | Emits warning in `ExtrapolationForecast` and CI gate |
| `PROF_LEAK_DETECTED` | Non-zero `total_leaked_cpu_bytes` or `total_leaked_gpu_vram_bytes` | Dumps callsite stack trace and triggers `$panic` if `fail_on_leak` |
| `PROF_BUDGET_GUARD` | Sub-sample iteration exceeds adaptive timeout budget | Halts geometric doubling early and fits collected points safely |

- **Sub-3% Instrumentation Overhead**: Hardware PMU counters and thread-local `$tier0_cache` stack-hash tables avoid global locks during timing loops (`TimingStats` reads pure invariant `RDTSC`/`CNTVCT_EL0` outside the inner measurement window when unhooked).
- **Safe Runaway Complexity Protection**: `AdaptiveTimeBudgeted` guards ensure sub-sampling an accidental $O(2^N)$ or $O(N^3)$ implementation never triggers runaway hang or host OOM.
- **Zero Production Overhead Opt-Out**: Profiling hooks compile to zero instructions when disabled or built under stripped `realtime` telemetry-off profiles.

---

# 14. NON-INTRUSIVE PROFILING VIA `$std::hooks` (`HookProfilerBridge`)

`$std::profiler` integrates directly with [`std-hooks-library.md`](std-hooks-library.md) (`$std::hooks`) so `FlopCounterMode`, `DlTraceProfiler`, and `$vmem` tier-migration tracers attach dynamically to any `Module`, `$fn`, loop, `$stmac`, or `$ppl` stage via `RemovableHandle` / `HookGuard` without modifying user source code:

```vetra
$cls: "HookProfilerBridge" {
    $field: HookGuard active_probes;
    $field: bool capture_flops;
    $field: bool capture_vmem_migrations;

    $mtd: "attach_module_probe"(&Module m) -> RemovableHandle;
    $mtd: "attach_slab_migration_probe"(u64 slab_id) -> RemovableHandle;
    $mtd: "detach_all"() -> u64;
}
```


---

# 15. EXTENDED API REFERENCE: ERRORS, THREAD-SAFETY, PLATFORM PMU, PARITY & MIGRATION (`$std::profiler`)

## 15.1 Error enum `ProfilerError` (`E11000..E11005`)

> **Registry note (was R2-C5-01)**: band `E11000..E11005` (`ProfilerError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E11000..E11005")
$enum: ProfilerError : u16 {
    ERR_PROF_PMU_PERMISSION_DENIED         = 11000,
    ERR_PROF_SESSION_ALREADY_ACTIVE        = 11001,
    ERR_PROF_INSUFFICIENT_SAMPLES_FOR_FIT  = 11002,
    ERR_PROF_LEAK_ASSERTION_FAILED         = 11003,
    ERR_PROF_TRACE_EXPORT_FAILED           = 11004,
    ERR_PROF_GPU_CUPTI_UNAVAILABLE         = 11005
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_PROF_001` | `ERR_PROF_PMU_PERMISSION_DENIED` | Hardware PMU counter access denied (`perf_event_paranoid > 1`) *and* PMU data was requested as mandatory; otherwise the profiler falls back to wall-clock TSC and reports `pmu_available: false` |
| `ERR_PROF_002` | `ERR_PROF_SESSION_ALREADY_ACTIVE` | Starting a second overlapping `CodeProfiler`/`SamplingProfiler`/`AllocProfiler` session on the same exclusive PMU group |
| `ERR_PROF_003` | `ERR_PROF_INSUFFICIENT_SAMPLES_FOR_FIT` | Fewer than 3 distinct `N` points collected before timeout in complexity estimator (also `min_samples` not reached in `bench`) |
| `ERR_PROF_004` | `ERR_PROF_LEAK_ASSERTION_FAILED` | Non-zero leaked bytes detected with `fail_on_leak == true` (diagnostic `PROF_LEAK_DETECTED`) |
| `ERR_PROF_005` | `ERR_PROF_TRACE_EXPORT_FAILED` | Failed writing Chrome Trace / Perfetto JSON / pprof / `SummaryWriter` event file (the `IoError` is the cause) |
| `ERR_PROF_006` | `ERR_PROF_GPU_CUPTI_UNAVAILABLE` | GPU kernel hardware trace requested without CUDA/ROCm/Level Zero profiling runtime |

The ordinals are names only (error document section 8.9): they never appear as numeric codes; the CLI document's `--leaks`, `--trace` and `--gpu` rows quote them by ordinal and mean these variants. `PROF_SLA_EXCEEDED`, `PROF_LEAK_DETECTED` and `PROF_BUDGET_GUARD` of section 13 are *events* (lint-class diagnostics), not error codes.

## 15.2 Thread-Safety, Memory Ownership & Platform Notes

- **Thread-safety**: hot-path sample recording writes into thread-local `$vmem.$tier0_cache` SPSC ring buffers (`< 12 ns` per span, zero mutex contention); the background collector drains and merges spans on `stop()` or `flush()`.
- **Platform PMU notes**: Linux uses `perf_event_open` (falls back to `CLOCK_MONOTONIC_RAW` + `RDTSCP` when unprivileged); macOS uses `mach_absolute_time` + `kdebug`; Windows uses `QueryPerformanceCounter` + ETW.

## 15.3 Parity with Other Standard Libraries

| Feature | C / C++ | Python | Rust | Java | Vetra (`$std::profiler`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Sampling / span profiler | Tracy / `perf` | `cProfile`, `py-spy` | `pprof` / `tracing` | JFR / async-profiler | `SamplingProfiler`, `span_begin`, `$@ Profile` |
| Statistical micro-benchmark | Google Benchmark | `timeit`, `pyperf` | `criterion` | JMH | `bench`, `$bench`, `$@ Bench` |
| Big-O complexity fit | Google Benchmark `BigO` | `big-O` | `criterion` (regression) | JMH | `TimeAndSpaceComplexityEstimator` |
| Memory leak tracking | ASan LeakSanitizer / Valgrind memcheck | `tracemalloc` | `dhat`, `heaptrack` | Heap dump, JFR allocation events | `LeakDetector`, `AllocProfiler`, `$@ LeakCheck` |
| Hardware counters | `perf stat`, PAPI, `likwid` | – | `perf-event` crate | JFR hardware events | `CpuMonitor` (11D) |
| DL FLOP / GPU trace | NSight / CUPTI | `torch.profiler` | – | – | `FlopCounterMode`, `DlTraceProfiler` |

- **See also**: line-level attribution, `CallTracer` (deterministic call profile), `AttachSession` (py-spy parity), `MemTracer` (Memray/`tracemalloc` parity with tracebacks and peak report), `SimProfiler` (callgrind parity, design) and the exact export formats are specified in [`std-profiling-and-inspection-library.md`](std-profiling-and-inspection-library.md) Section 14 (parity tables for Scalene, Memray, pyinstrument, py-spy, `cProfile`, `timeit`, `tracemalloc`, `perf`, Valgrind).
- **Test guidance**: verify complexity estimator classifies `O(1)`, `O(n)`, `O(n log n)`, and `O(n^2)` kernels within `R^2 > 0.95` on synthetic workloads; verify `HookProfilerBridge.detach_all()` leaves zero active hooks.

## 15.4 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source | Idiom | Vetra |
| :--- | :--- | :--- |
| C | `clock_gettime(CLOCK_MONOTONIC_RAW)` pairs | `benchmark_fn(f)` (calibrated, batch-corrected) |
| C | `perf stat -e cycles,instructions ./a.out` | `CpuMonitor.start()` ... `stop()` -> `ipc`, miss rates |
| C | `perf record -F 99 -g` + `flamegraph.pl` | `SamplingProfiler.start(SamplerConfig { hz: 99, .. })` + `fold_stacks` |
| C | Valgrind `--leak-check=full`, LeakSanitizer | `$@ LeakCheck` / `detect_leaks(f)` |
| C++ | `benchmark::State` loop, `DoNotOptimize`, `->Complexity()` | `$bench:` block, `black_box`, `estimate_complexity` |
| Java | JMH `@Benchmark @Warmup @Measurement` | `$bench: "n"(iterations: .., warmup: ..)` / `BenchConfig` |
| Java | JFR `jcmd JFR.start` | `SamplingProfiler` + `export_trace(Perfetto)` |
| Python | `timeit.timeit(stmt, number=N)` | `benchmark_fn(f, warmup, iters)` |
| Python | `cProfile.run(...)`; `pstats` | `profile_code(label, f)`; `top_functions(samples)` (statistical, not deterministic tracing) |
| Python | `tracemalloc.take_snapshot().compare_to(...)` | `AllocProfiler.snapshot()` / `compare` |
| Python | `torch.profiler.profile(...)` | `DlTraceProfiler` (11A) |
| Rust | `criterion::black_box`, `bench_function` | `black_box`, `bench` |
| Rust | `#[tracing::instrument]`, spans | `span_begin`/`span_end`, `$@ Profile` |
| Rust | `dhat::Profiler::new_heap()` | `AllocProfiler.start()` |

## 15.5 Test & Benchmark Guidance

- **Accuracy**: verify the complexity estimator classifies `O(1)`, `O(log n)`, `O(n)`, `O(n log n)`, `O(n^2)` and `O(n^3)` synthetic kernels with `R^2 > 0.95` and the right class on at least 28 of 30 seeded trials (noise injected at 5 percent CV); verify `HookProfilerBridge.detach_all()` leaves zero active hooks.
- **Overhead**: the budget of section 1.3 is a test: an empty-loop `$@ Bench` calibrates to <= 1.2 ns/iteration; with the profiler disabled the disassembly of a decorated `$fn` equals the undecorated one (0 added instructions); span enter+exit <= 12 ns (PMU off) measured over 10^7 spans.
- **Determinism**: two runs of `bench` with the same name and seed produce identical bootstrap intervals for identical sample vectors; `fold_stacks` output is byte-identical for identical `SampleSet`s (sorted stacks, stable tie-break).
- **Leaks**: a workload that leaks 1 KiB per call is flagged at `repeats >= 5` with slope 1024 +- 8 bytes/iter; a workload that retains then frees is `Clean`.
- **Sampling bias**: a busy loop split 70/30 between two functions yields self-percentages within 70 +- 3 / 30 +- 3 at 99 Hz over 20 s.
- **Fallbacks**: with `perf_event_paranoid = 3` the profiler still returns timing and memory data, `pmu_available == false`, and no error unless PMU was mandatory.
- **Graceful abort**: a complexity sweep over an `O(2^N)` function with a 200 ms budget halts after <= 220 ms and returns a fit from the collected points (or `ERR_PROF_INSUFFICIENT_SAMPLES_FOR_FIT` with < 3 points); host RSS never exceeds `max_ram_cap_bytes`.

```vetra
$test: "leak_detector_flags_linear_leak_and_passes_clean_code" {
    $var: $list[$buf[u8]] sink <- $list::new();
    $var: LeakReport bad <- detect_leaks($lambda: sink.push($buf[u8].new(1024u)), false).await.unwrap();
    assert_true(bad.definite_leaks > 0 || bad.drift_warnings > 0);
    $var: LeakReport good <- detect_leaks($lambda: $var: $buf[u8] tmp <- $buf[u8].new(1024u); black_box(tmp), false).await.unwrap();
    assert_eq(good.total_leaked_cpu_bytes, 0u64);
}

$bench: "span_begin_end_pair"(iterations: 20, warmup: 3) {
    for (i in 0..1_000_000u64) { span_end(span_begin("hot", "bench")); }
}
```

---

# 16. PYTHON STANDARD LIBRARY PARITY ADDITIONS (`cProfile`, `profile`, `pstats`, `trace`) (add-only)

Namespace `$std::profiler::compat`. New errors extend `ProfilerError` (numbers PENDING, request `R13-PROF-compat`): `ERR_PROF_COMPAT_BAD_SORT_KEY`, `ERR_PROF_COMPAT_BAD_STATS_FILE`, `ERR_PROF_COMPAT_BAD_RESTRICTION`, `ERR_PROF_COMPAT_ALREADY_ENABLED`, `ERR_PROF_COMPAT_TRACE_CONFLICT`, `ERR_PROF_COMPAT_COUNTS_FILE`.

## 16.1 `cProfile`

| Python | Vetra | Signature or notes |
| :--- | :--- | :--- |
| `run(statement, filename=None, sort=-1)` | `run` | `(str statement, Option[str] filename, SortKey|int32 sort) -> Result[$void, ProfilerError]` |
| `runctx(statement, globals, locals, filename=None, sort=-1)` | `runctx` | `(str statement, Map globals, Map locals, Option[str] filename, SortKey|int32 sort) -> Result[$void, ProfilerError]` |
| `label(code)` | `label` | `(CodeRef code) -> (str file, uint32 line, str name)` |
| `Profile(timer=None, timeunit=0.0, subcalls=True, builtins=True)` | `Profile` `$cls` | `timer`, `timeunit` (`Duration`, float form behind float gate), `subcalls`, `builtins`; `enable(subcalls=True, builtins=True)`, `disable()`, `clear()`, `getstats() -> ProfilerEntry[]` -> `get_stats`, `create_stats()`, `snapshot_stats()`, `print_stats(sort=-1)`, `dump_stats(file)`, `run(cmd)`, `runctx(cmd, globals, locals)`, `runcall(func, *args, **kw)`, `$enter`/`$exit` (scoped), `_lsprof` internals not exposed |
| `profiler_entry` (`_lsprof.profiler_entry`) | `ProfilerEntry` `$struct` | `code`, `callcount`, `reccallcount`, `totaltime`, `inlinetime`, `calls: ProfilerSubentry[]` (snake_case `rec_call_count`, `total_time`, `inline_time`) |
| `profiler_subentry` | `ProfilerSubentry` `$struct` | `code`, `callcount`, `reccallcount`, `totaltime`, `inlinetime` |
| `main()` CLI `-o -s -m` | `vetra profile` options `--out`, `--sort`, `--module` | |

## 16.2 `profile` (pure implementation; same public names)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `run`, `runctx`, `help()` | `run`, `runctx`, `help_text` | |
| `Profile(timer=None, bias=None)` | `PureProfile` `$cls` (alias `Profile` inside `profile` namespace) | attrs `bias`, `timings`, `cur`, `cmd`, `c_func_name`, `dispatch`, `timer`, `dispatcher`, `t`, `simulate_call`/`simulate_cmd_complete`; methods `calibrate(m, verbose=0) -> Duration`, `trace_dispatch`, `dispatch_event`, `trace_dispatch_i`, `trace_dispatch_mac`, `trace_dispatch_l`, `trace_dispatch_exception`, `trace_dispatch_call`, `trace_dispatch_c_call`, `trace_dispatch_return`, `set_cmd`, `simulate_call`, `simulate_cmd_complete`, `print_stats(sort=-1)`, `dump_stats(file)`, `create_stats`, `snapshot_stats`, `run`, `runctx`, `runcall`, `calibrate`; class attribute `bias` default `0` |
| `Profile.fake_code`, `Profile.fake_frame` | `FakeCode`, `FakeFrame` `$struct`s | |
| `Profile._get_time_*` | internal | |

`profile` and `cProfile` share the data format of `Stats` (16.3); `PureProfile` documents the deterministic fallback when hooks are unavailable.

## 16.3 `pstats`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `SortKey` (`StrEnum`) | `SortKey` `$enum` | `CALLS`, `CUMULATIVE`, `FILENAME`, `LINE`, `NAME`, `NFL`, `PCALLS`, `STDNAME`, `TIME`; values `calls cumulative filename line name nfl pcalls stdname time`; method `$str` |
| `FunctionProfile` | `FunctionProfile` `$struct` | `ncalls`, `tottime`, `percall_tottime`, `cumtime`, `percall_cumtime`, `file_name`, `line_number` |
| `StatsProfile` | `StatsProfile` `$struct` | `total_tt`, `func_profiles: Map[str, FunctionProfile]` |
| `Stats(*filenames, stream=None)` | `Stats` `$cls` | attrs `all_callees`, `files`, `fcn_list`, `total_tt`, `total_calls`, `prim_calls`, `max_name_len`, `top_level`, `stats`, `stream`, `sort_arg_dict`; methods `init`, `load_stats(arg)`, `get_top_level_stats()`, `add(*arg_list)`, `dump_stats(filename)`, `get_sort_arg_defs()`, `sort_stats(*field)`, `reverse_order()`, `strip_dirs()`, `calc_callees()`, `eval_print_amount(sel, list, msg)`, `get_stats_profile()`, `get_print_list(sel_list)`, `print_stats(*amount)`, `print_callees(*amount)`, `print_callers(*amount)`, `print_call_heading(name_size, column_title)`, `print_call_line(name_size, source, call_dict, arrow)`, `print_title()`, `print_line(func)`, `func_std_string(func_name)`; sort_stats accepts `SortKey` or legacy string with abbreviation rules (ambiguity `ERR_PROF_COMPAT_BAD_SORT_KEY`); restrictions in `print_*` are int count, float fraction (float gate) or regex string |
| `func_strip_path`, `func_get_function_name`, `func_std_string`, `add_func_stats`, `add_callers`, `count_calls` | same names, snake_case | `(FuncKey key) -> FuncKey` etc. |
| `f8(x)` | `f8` | `(float x) -> str` (float gate) |
| `TupleComp` | `TupleComp` `$cls` | `comparator_list`; `compare(left, right) -> int32`; internal helper for multi-key sort |
| `ProfileBrowser`/`cmd` shell (`python -m pstats`) | `StatsBrowser` `$cls` over `Cmd` of `std-interactive-shell-library.md` | commands `add`, `callees`, `callers`, `help`, `quit`, `read`, `reverse`, `sort`, `stats`, `strip`; `do_*` names as in `Cmd` |
| stats file format | marshal of the legacy dict in Python; Vetra writes the `$serialize` form (`ProfileStatsFile` record) and reads Vetra files only; Python pickled stats files not read (`ERR_PROF_COMPAT_BAD_STATS_FILE`) | |

## 16.4 `trace`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `PRAGMA_NOCOVER` | `PRAGMA_NOCOVER` | `str` = `"#pragma NO COVER"` |
| `_usage`, `main` | `vetra trace` options `--count --trace --listfuncs --trackcalls --report --missing --summary --ignore-module --ignore-dir --coverdir --file --timing` | |
| `_Ignore(modules=None, dirs=None)` | `Ignore` `$cls` | `names(filename, modulename) -> bool` |
| `_modname`, `_fullmodname`, `_find_executable_linenos`, `_find_lines`, `_find_strings`, `_find_lines_from_code`, `_unsettrace` | `module_name`, `full_module_name`, `find_executable_linenos`, `find_lines`, `find_strings`, `find_lines_from_code` | public helpers |
| `CoverageResults(counts=None, calledfuncs=None, infile=None, callers=None, outfile=None)` | `CoverageResults` `$cls` | attrs `counts` (`Map[(str, uint32), uint32]`), `counter`, `calledfuncs` (`Map[(str, str, str), bool]`), `callers` (`Map[((str,str,str),(str,str,str)), bool]`), `infile`, `outfile`, `module`, `pathtobasename`; methods `is_ignored_filename(filename)`, `update(other)`, `write_results(show_missing=True, summary=False, coverdir=None, *, ignore_missing_files=False)`, `write_results_file(path, lines, lnotab, lines_hit, encoding=None) -> (uint32 hit, uint32 total)`; counts file I/O with `ERR_PROF_COMPAT_COUNTS_FILE` |
| `Trace(count=1, trace=1, countfuncs=0, countcallers=0, ignoremods=(), ignoredirs=(), infile=None, outfile=None, timing=False)` | `Trace` `$cls` | attrs `inifile`, `outfile`, `ignore`, `counts`, `pathtobasename`, `donothing`, `trace`, `start_time`, `globaltrace`, `localtrace`, `globaltrace_trackcallers`, `globaltrace_countfuncs`, `globaltrace_lt`, `localtrace_trace_and_count`, `localtrace_trace`, `localtrace_count`; methods `run(cmd)`, `runctx(cmd, globals=None, locals=None)`, `runfunc(func, *args, **kw)`, `file_module_function_of(frame) -> (str, str, str)`, `globaltrace_trackcallers(frame, why, arg)`, `globaltrace_countfuncs`, `globaltrace_lt`, `localtrace_*`, `results() -> CoverageResults`; coverage hooks from `std-hooks-library.md`; conflicting `count`/`trace` combos with `listfuncs` `ERR_PROF_COMPAT_TRACE_CONFLICT` |
| coverage file output | `.cover` text files named by module (annotated lines prefixed by count or `>>>>>>`); `--missing` lines marked `>>>>>>` | same layout |

## 16.5 Tests

`Profile` enable/disable/clear/get_stats with nested and recursive calls (counts and `reccallcount`), `run`/`runctx` with and without filename, `PureProfile` determinism and `calibrate` using a fake clock, every `SortKey` and legacy string sort with abbreviations, `Stats` add/strip/reverse/print_callers/callees/restrictions (count, fraction under float gate, regex), `get_stats_profile`, stats dump and load round trip, `StatsBrowser` commands, `Trace` count/trace/listfuncs/trackcallers modes, `CoverageResults` update and `write_results` with missing lines and `PRAGMA_NOCOVER`, `Ignore` rules.
