# STANDARD PROFILING, COMPLEXITY ESTIMATION, LEAK & EFFICIENCY LIBRARY ($std::profiler)

- **NOTE**: This specification defines the complete Standard Code Profiling, Resource Utilization, Sub-Sampling Complexity Estimation, Memory Leak & Efficiency Library (`$std::profiler`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.profiler" get .`).
- **NOTE**: Provides unified hardware/software instrumentation for measuring **CPU & GPU utilization**, **CPU RAM & GPU VRAM consumption**, **sub-nanosecond & cycle-accurate execution time**, **empirical Big-O / Big-Theta time & space complexity estimation via sub-sampling and extrapolation**, **memory/VRAM leak detection**, and **roofline / parallel scaling efficiency audits**, usable both imperatively and via one-line **`$@` decorators**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_...`.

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

## 1. Sub-Namespace Layout Inside `$std::profiler`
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

## 2. `$default` Ingestion & Implicit `$@` Prelude Resolution
```vetra
# Wildcard or selective ingestion from the built-in $default standard library
at $env:$path::$default <- "std.profiler" get .
at $env:$path::$default <- "std.profiler.complexity" get { "TimeAndSpaceComplexityEstimator", "estimate_complexity" }
at $env:$path::$default <- "std.profiler.leak" get { "LeakDetector", "detect_leaks" }
```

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
    RefCountCycle,           # Shared<T> cycle without Weak<T> breaker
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
    $iterations: uint64;
    $warmup_iterations: uint32;
    $outliers_trimmed: uint32;
    $min_ns: uint64;
    $max_ns: uint64;
    $mean_ns: float64;
    $median_p50_ns: float64;
    $p90_ns: float64;
    $p95_ns: float64;
    $p99_ns: float64;
    $p99_9_ns: float64;
    $stddev_ns: float64;
    $cv_pct: float64;
    $cycles_mean: uint64;
    $ops_per_sec: float64;
}

$struct: CpuUsageSnapshot {
    $wall_ns: uint64;
    $user_ns: uint64;
    $sys_ns: uint64;
    $utilization_pct: float64;
    $active_cores: uint16;
    $smt_sibling_pct: float64;
    $instructions_retired: uint64;
    $cycles_elapsed: uint64;
    $ipc: float64;
    $l1d_miss_rate: float64;
    $l2_miss_rate: float64;
    $l3_miss_rate: float64;
    $branch_mispredict_rate: float64;
    $context_switches_vol: uint64;
    $context_switches_invol: uint64;
    $tc_steals: uint64;
    $pipeline_stall_cycles: uint64;
}

$struct: GpuUsageSnapshot {
    $device_id: uint16;
    $kernel_time_ns: uint64;
    $sm_occupancy_pct: float64;
    $warp_exec_efficiency_pct: float64;
    $branch_divergence_pct: float64;
    $tensor_core_util_pct: float64;
    $pcie_h2d_gbps: float64;
    $pcie_d2h_gbps: float64;
    $mem_stall_pct: float64;
    $barrier_stall_pct: float64;
    $achieved_gflops: float64;
}

$struct: MemoryUsageSnapshot {
    $cpu_rss_bytes: uint64;
    $cpu_vms_bytes: uint64;
    $cpu_heap_live_bytes: uint64;
    $cpu_heap_peak_bytes: uint64;
    $cpu_stack_peak_bytes: uint64;
    $routine_slab_bytes: uint64;
    $alloc_count: uint64;
    $free_count: uint64;
    $fragmentation_ratio: float64;
    $gpu_vram_used_bytes: uint64;
    $gpu_vram_peak_bytes: uint64;
    $gpu_vram_reserved_bytes: uint64;
    $gpu_shared_sram_bytes: uint64;
    $gpu_pinned_host_bytes: uint64;
}

$struct: SubSamplePoint {
    $input_size_n: uint64;
    $trials_run: uint32;
    $median_time_ns: float64;
    $cpu_cycles: uint64;
    $peak_cpu_ram_bytes: uint64;
    $peak_gpu_vram_bytes: uint64;
    $cpu_util_pct: float64;
    $gpu_util_pct: float64;
}

$struct: ComplexityFitResult {
    $estimated_time_class: ComplexityClass;
    $estimated_space_class: ComplexityClass;
    $time_formula_str: string;
    $space_formula_str: string;
    $r_squared_time: float64;
    $r_squared_space: float64;
    $aicc_score: float64;
    $confidence_pct: float64;
    $exponent_alpha: float64;
    $is_memory_bound: bool;
}

$struct: ExtrapolationForecast {
    $target_n: uint64;
    $predicted_time_ns: float64;
    $time_ci95_low_ns: float64;
    $time_ci95_high_ns: float64;
    $predicted_cpu_ram_bytes: uint64;
    $predicted_gpu_vram_bytes: uint64;
    $exceeds_sla: bool;
    $exceeds_ram_cap: bool;
    $exceeds_vram_cap: bool;
}

$struct: LeakRecord {
    $alloc_id: uint64;
    $domain: MemoryDomain;
    $bytes_leaked: uint64;
    $alloc_count: uint32;
    $leak_kind: LeakKind;
    $callsite_hash: uint64;
    $symbol_trace: string;
    $age_ms: uint64;
}

$struct: LeakReport {
    $total_leaked_cpu_bytes: uint64;
    $total_leaked_gpu_vram_bytes: uint64;
    $definite_leaks: uint32;
    $cycles_detected: uint32;
    $drift_warnings: uint32;
    $records: $list<LeakRecord>;
}

$struct: EfficiencyScorecard {
    $overall_score_0_100: float64;
    $ipc_efficiency_pct: float64;
    $vram_bw_efficiency_pct: float64;
    $cache_locality_score: float64;
    $false_sharing_hotspots: uint32;
    $parallel_scaling_efficiency_pct: float64;
    $arithmetic_intensity_flop_per_byte: float64;
    $primary_bottleneck: BottleneckBound;
    $recommendations: $list<string>;
}

$struct: FullProfileBundle {
    $label: string;
    $timing: TimingStats;
    $cpu: CpuUsageSnapshot;
    $gpu: GpuUsageSnapshot;
    $memory: MemoryUsageSnapshot;
    $efficiency: EfficiencyScorecard;
    $leaks: LeakReport;
    $complexity: Option<ComplexityFitResult>;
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
    $attr: samples: $list<SubSamplePoint>;

    $build: (SamplingStrategy strategy, uint64 time_budget_ms) {
        $ins.strategy = strategy;
        $ins.time_budget_ms = time_budget_ms;
    }

    $method: "run_subsample_sweep"[Arg]($fn target_fn, $fn gen_input_of_size, $list<uint64> sizes) -> ComplexityFitResult {}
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
    $method: "scaling_sweep"[F](F parallel_fn, $list<uint16> worker_counts) -> $list<float64> {}
    $method: "scan_false_sharing"() -> $list<string> {}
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
  2. **`RefCountCycle`**: Walks live `Shared<T>` graphs using trial decrement / Tarjan SCC detection to locate uncollected cycles missing `Weak<T>`.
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
$fn:"estimate_complexity"($fn target_fn, $fn gen_input, $list<uint64> sizes, SamplingStrategy strat <- SamplingStrategy.GeometricDoubling) -> ComplexityFitResult {}
$fn:"extrapolate_cost"(ComplexityFitResult fit, uint64 target_n, uint64 sla_ns, uint64 ram_cap, uint64 vram_cap) -> ExtrapolationForecast {}
$fn:"detect_leaks"[F](F workload_fn, bool track_gpu_vram <- true) -> LeakReport {}
$fn:"analyze_efficiency"(CpuUsageSnapshot cpu, GpuUsageSnapshot gpu, MemoryUsageSnapshot mem) -> EfficiencyScorecard {}
$fn:"scaling_sweep"[F](F parallel_fn, $list<uint16> workers) -> $list<float64> {}
$fn:"export_report"(FullProfileBundle bundle, ReportFormat fmt, string path) -> Result[bool, string] {}
```

---

# 10. BUILT-IN `$@` PROFILER DECORATORS (`$dec` FROM `$std::decorators`)

Built directly using the flat `$dec` convention from [`std-decorators-library.md`](std-decorators-library.md), every profiler capability attaches effortlessly via `$@` above **any** function, routine, class, struct, container, pipeline, state machine, or usage block:

```vetra
$dec: "Profile"(bool cpu <- true, bool gpu <- true, bool mem <- true) for [Function, Routine, Class, Pipeline, StateMachine, UsageBlock] {
    $around($proceed): {
        $var: FullProfileBundle rep <- profile_code("decorated_target", $proceed, warmup: 3, iters: 50);
        log(rep.$label, "time_p50_ns:", rep.$timing.$median_p50_ns, "cpu%:", rep.$cpu.$utilization_pct,
            "gpu_sm%:", rep.$gpu.$sm_occupancy_pct, "ram_peak:", rep.$memory.$cpu_heap_peak_bytes,
            "vram_peak:", rep.$memory.$gpu_vram_peak_bytes);
        $ret $proceed();
    }
}

$dec: "Bench"(uint32 warmup <- 10, uint32 iters <- 500) for [Function, Routine, UsageBlock] {
    $around($proceed): {
        $var: TimingStats st <- benchmark_fn($proceed, warmup: warmup, iters: iters);
        log("BENCH p50:", st.$median_p50_ns, "ns | p99:", st.$p99_ns, "ns | ops/s:", st.$ops_per_sec);
        $ret $proceed();
    }
}

$dec: "LeakCheck"(bool track_gpu_vram <- true, bool fail_on_leak <- true) for [Function, Routine, Class, Container, UsageBlock] {
    $around($proceed): {
        $var: LeakDetector ld <- LeakDetector { $track_gpu_vram: track_gpu_vram; $track_routine_slabs: true; $detect_cycles: true; };
        ld.start_capture();
        $var: auto out <- $proceed();
        $var: LeakReport lr <- ld.stop_and_diff();
        if (lr.$total_leaked_cpu_bytes > 0 || lr.$total_leaked_gpu_vram_bytes > 0) {
            log("LEAK DETECTED CPU:", lr.$total_leaked_cpu_bytes, "VRAM:", lr.$total_leaked_gpu_vram_bytes);
            if (fail_on_leak) { $panic("Memory/VRAM leak check failed"); }
        }
        $ret out;
    }
}

$dec: "EstimateComplexity"($list<uint64> sizes <- [128, 256, 512, 1024, 4096], uint64 target_n <- 1_000_000) for [Function, Routine, Pipeline] {
    $before: { log("Running sub-sampling complexity sweep across sizes:", sizes); }
}

$dec: "GpuTrace"(uint16 device_id <- 0) for [Function, Routine, Pipeline, UsageBlock] {
    $around($proceed): {
        $var: GpuMonitor gm <- GpuMonitor { $device_id: device_id; };
        gm.start(device_id);
        $var: auto out <- $proceed();
        $var: GpuUsageSnapshot gs <- gm.stop();
        log("GPU SM%:", gs.$sm_occupancy_pct, "WarpEff%:", gs.$warp_exec_efficiency_pct, "VRAM_H2D_GBs:", gs.$pcie_h2d_gbps);
        $ret out;
    }
}

$dec: "EfficiencyAudit"(float64 min_ipc <- 1.5) for [Function, Routine, Class, Pipeline, UsageBlock] {
    $before: { log("Auditing IPC, cache locality, false sharing & roofline bound..."); }
}
```

---

# 11. EXHAUSTIVE END-TO-END USAGE EXAMPLES

## 1. Sub-Sampling Big-O Complexity Estimator & Production Extrapolation
```vetra
at $env:$path::$default <- "std.profiler" get .

$fn:"gen_random_array"(uint64 n) -> Arr[float32:n] { $ret alloc_random_f32(n); }
$fn:"candidate_algorithm"(Arr[float32:n] data) -> void { sort_and_transform(data); }

$fn:"run_complexity_forecast"() -> void {
    $var: ComplexityFitResult fit <- estimate_complexity(
        target_fn: candidate_algorithm,
        gen_input: gen_random_array,
        sizes: [128, 256, 512, 1024, 2048, 4096, 8192],
        strat: SamplingStrategy.GeometricDoubling
    );

    # Extrapolate cost & RAM/VRAM to N = 10,000,000 against a 500ms SLA and 16GB RAM limit
    $var: ExtrapolationForecast f <- extrapolate_cost(
        fit: fit,
        target_n: 10_000_000,
        sla_ns: 500_000_000,
        ram_cap: 16 * 1024 * 1024 * 1024,
        vram_cap: 8 * 1024 * 1024 * 1024
    );

    log("Time Complexity:", fit.$time_formula_str, "R2:", fit.$r_squared_time);
    log("Space Complexity:", fit.$space_formula_str, "R2:", fit.$r_squared_space);
    log("Predicted @ 10M ms:", f.$predicted_time_ns / 1_000_000.0, "Exceeds SLA:", f.$exceeds_sla);
}
```

## 2. One-Line `$@` Stacked Decorators: CPU/GPU Telemetry + Leak Check + Parallel Scaling Audit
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

Provides complete **`torch.profiler` (`ProfilerActivity`, `schedule`, `record_function`, `FlopCounterMode`)** and **`tf.summary` / `torch.utils.tensorboard.SummaryWriter`** parity integrated cleanly with [`$std::dl`](../ml-dl/std-dl-library.md):

```vetra
$enum: ProfilerActivity { CPU, CUDA, XPU, MTIA }

$struct: ProfilerSchedule { u32 wait <- 0u; u32 warmup <- 1u; u32 active <- 3u; u32 repeat <- 0u; u32 skip_first <- 0u; }

$cls: "DlTraceProfiler" {
    $mtd: "new"(&$arr[ProfilerActivity] activities, &ProfilerSchedule schedule, bool record_shapes <- false, bool profile_memory <- false, bool with_stack <- false, bool with_flops <- false) -> DlTraceProfiler;
    $mtd: "start"($mut self) -> void;
    $mtd: "step"($mut self) -> void;
    $mtd: "stop"($mut self) -> void;
    $mtd: "record_function"(str name, Fn[void()] body) -> void;
    $mtd: "export_chrome_trace"($self_ref, str path) -> void;
    $mtd: "export_stacks"($self_ref, str path, str metric <- "self_cuda_time_total") -> void;
    $mtd: "key_averages"($self_ref, bool group_by_input_shape <- false, bool group_by_stack_n <- 0u) -> $list[$dict];
}

$cls: "FlopCounterMode" {
    $mtd: "new"(bool display <- true, u32 depth <- 2u) -> FlopCounterMode;
    $mtd: "get_total_flops"($self_ref) -> u64;
    $mtd: "get_flop_counts"($self_ref) -> $dict;
}

$cls: "SummaryWriter" {
    $mtd: "new"(str log_dir <- "runs/", u64 flush_secs <- 120u) -> SummaryWriter;
    $mtd: "add_scalar"($mut self, str tag, float64 scalar_value, u64 global_step) -> void;
    $mtd: "add_scalars"($mut self, str main_tag, $dict tag_scalar_dict, u64 global_step) -> void;
    $mtd: "add_histogram"($mut self, str tag, &$param[float32] values, u64 global_step) -> void;
    $mtd: "add_image"($mut self, str tag, &TorchTensor[uint8] img_tensor, u64 global_step) -> void;
    $mtd: "add_hparams"($mut self, $dict hparam_dict, $dict metric_dict) -> void;
    $mtd: "add_text"($mut self, str tag, str text_string, u64 global_step) -> void;
    $mtd: "add_embedding"($mut self, &TorchTensor[float32] mat, Option[$list[str]] metadata <- None, u64 global_step <- 0u) -> void;
    $mtd: "flush"($mut self) -> void;
    $mtd: "close"($mut self) -> void;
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
        SummaryWriter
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
        ProfilerActivity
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
| `PROF_SLA_EXCEEDED` | Extrapolated $T(N_{	ext{target}}) > 	ext{SLA}_{	ext{ns}}$ | Emits warning in `ExtrapolationForecast` and CI gate |
| `PROF_LEAK_DETECTED` | Non-zero `total_leaked_cpu_bytes` or `total_leaked_gpu_vram_bytes` | Dumps callsite stack trace and triggers `$panic` if `fail_on_leak` |
| `PROF_BUDGET_GUARD` | Sub-sample iteration exceeds adaptive timeout budget | Halts geometric doubling early and fits collected points safely |

- **Sub-3% Instrumentation Overhead**: Hardware PMU counters and thread-local `$tier0_cache` stack-hash tables avoid global locks during timing loops (`TimingStats` reads pure invariant `RDTSC`/`CNTVCT_EL0` outside the inner measurement window when unhooked).
- **Safe Runaway Complexity Protection**: `AdaptiveTimeBudgeted` guards ensure sub-sampling an accidental $O(2^N)$ or $O(N^3)$ implementation never triggers runaway hang or host OOM.
- **Zero Production Overhead Opt-Out**: Profiling hooks compile to zero instructions when disabled or built under stripped `realtime` telemetry-off profiles.

---

# 9. NON-INTRUSIVE PROFILING VIA `$std::hooks` (`HookProfilerBridge`)

`$std::profiler` integrates directly with [`std-hooks-library.md`](std-hooks-library.md) (`$std::hooks`) so `FlopCounterMode`, `DlTraceProfiler`, and `$vmem` tier-migration tracers attach dynamically to any `Module`, `$fn`, loop, `$stmac`, or `$ppl` stage via `RemovableHandle` / `HookGuard` without modifying user source code:

```vetra
$cls: "HookProfilerBridge" {
    $field: HookGuard active_probes;
    $field: bool capture_flops;
    $field: bool capture_vmem_migrations;

    $mtd: "attach_module_probe"($mut self, &Module m) -> RemovableHandle;
    $mtd: "attach_slab_migration_probe"($mut self, u64 slab_id) -> RemovableHandle;
    $mtd: "detach_all"($mut self) -> u64;
}
```


---

# 14. EXTENDED API REFERENCE: ERROR CODES, THREAD-SAFETY, PLATFORM PMU & PARITY (`$std::profiler`)

## 1. Error Codes (`ERR_PROF_001`–`ERR_PROF_006`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_PROF_001` | `PMU_PERMISSION_DENIED` | Hardware PMU counter access denied (`perf_event_paranoid > 1`; falls back to wall-clock TSC) |
| `ERR_PROF_002` | `SESSION_ALREADY_ACTIVE` | Starting a second overlapping `ProfilerSession` on the same exclusive PMU group |
| `ERR_PROF_003` | `INSUFFICIENT_SAMPLES_FOR_FIT` | Fewer than 3 distinct `N` points collected before timeout in complexity estimator |
| `ERR_PROF_004` | `LEAK_ASSERTION_FAILED` | Non-zero leaked bytes detected with `fail_on_leak == true` (`PROF_LEAK_DETECTED`) |
| `ERR_PROF_005` | `TRACE_EXPORT_FAILED` | Failed writing Chrome Trace / Perfetto JSON or SummaryWriter event file |
| `ERR_PROF_006` | `GPU_CUPTI_UNAVAILABLE` | GPU kernel hardware trace requested without CUDA/ROCm profiling runtime |

## 2. Thread-Safety, Memory Ownership & Platform Notes

- **Thread-safety**: hot-path sample recording writes into thread-local `$vmem.$tier0_cache` SPSC ring buffers (`< 12 ns` per span, zero mutex contention); the background collector drains and merges spans on `stop()` or `flush()`.
- **Platform PMU notes**: Linux uses `perf_event_open` (falls back to `CLOCK_MONOTONIC_RAW` + `RDTSCP` when unprivileged); macOS uses `mach_absolute_time` + `kdebug`; Windows uses `QueryPerformanceCounter` + ETW.

## 3. Parity with Other Standard Libraries & Test Guidance

| Feature | C / C++ | Python | Rust | Java | Vetra (`$std::profiler`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Sampling / span profiler | Tracy / `perf` | `cProfile` | `pprof` / `tracing` | JFR / async-profiler | `ProfilerSession`, `$@ Profile` |
| Big-O complexity fit | Google Benchmark | `big-O` | `criterion` | JMH | `ComplexityEstimator` |
| Memory leak tracking | ASan / Valgrind | `tracemalloc` | `dhat` | Heap dump | `LeakDetector`, `$@ LeakCheck` |
| DL FLOP / GPU trace | NSight / CUPTI | `torch.profiler` | – | – | `FlopCounterMode`, `DlTraceProfiler` |

- **Test guidance**: verify complexity estimator classifies `O(1)`, `O(n)`, `O(n log n)`, and `O(n^2)` kernels within `R^2 > 0.95` on synthetic workloads; verify `HookProfilerBridge.detach_all()` leaves zero active hooks.
