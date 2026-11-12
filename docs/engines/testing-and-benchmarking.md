# END-TO-END TESTING, BENCHMARKING & FORMAL VERIFICATION SPECIFICATION

- **NOTE**: This specification defines the complete test harness framework, cycle-accurate hardware benchmarking, coverage-guided fuzz testing, and mathematical formal verification engine (`$verify`) of **Vetra**. For domain-specific test harnesses (Headless Web DOM/A11y, `MockTerminalBackend` TUI snapshots, QEMU/Renode Firmware `HIL`, Kernel/Driver QEMU & `VirtPci` fuzzing, and GUI GPU `SSIM` snapshots), see [`$std::devtools`](../std/devtools/std-devtools-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. UNIT & INTEGRATION TESTING HARNESS ($test)

Vetra features a first-class, built-in test runner supporting parallel execution, test isolation, and hardware simulation.

## 1. Test Declarations & Assertions ($test)
- `$test` declares an isolated test suite or individual test case executed by the native runner:

```vetra
$test: "matrix_vector_dot_product" {
    Arr[float32:4] a = [1.0, 2.0, 3.0, 4.0];
    Arr[float32:4] b = [2.0, 0.5, 1.0, -1.0];

    float32 result = dot_product(a, b);

    # Multi-scale assertion checks
    assert_similar(result, 2.0, tolerance <- 0.0001); # verifies within epsilon
    assert_exact(result !== 0.0);                     # strict bitwise check
}
```

## 2. Asynchronous Pipeline & State Machine Testing
- Tests can directly simulate clock ticks and async pipeline streams:

```vetra
$test: "async_pipeline_throughput" {
    $async out = data_ingest_pipeline.run(mock_sensor_packet);
    Packet result = await out;
    assert_eq(result.status, 200);
}
```

---

# 2. HARDWARE MICRO-BENCHMARKING & LATENCY PROFILING ($bench)

For high-frequency trading, real-time avionics, and deep learning kernels, Vetra provides bare-metal micro-benchmarking.

## 1. Cycle-Accurate Micro-Benchmarking ($bench)
- Measures execution duration using hardware Performance Monitoring Units (PMU) and CPU timestamp counters (`RDTSC` on x86-64, `CNTVCT_EL0` on ARM64):

```vetra
$bench: "simd_vector_normalization"(iterations: 1000000, warmup: 5000) {
    # Benchmarked kernel executed in tight hardware loop
    black_box(vector_normalize(benchmark_vector));
}
```

## 2. Statistical Latency Histograms & Cache Miss Profiling
- The benchmark runner automatically computes statistical percentiles and PMU cache metrics:
  - $p50$, $p90$, $p99$, $p99.9$, and maximum latency outliers.
  - L1 Data Cache misses, L3 LLC misses, and branch misprediction rates.

---

# 3. COVERAGE-GUIDED FUZZ TESTING ($fuzz)

To uncover edge cases, memory boundary violations, and assertion panics, Vetra integrates a native coverage-guided fuzzer.

## 1. Fuzz Target Definition ($fuzz)
- The fuzzer instruments binary branches and mutates input byte buffers to maximize code coverage:

```vetra
$fuzz: "packet_parser_fuzz_target"(Arr[uint8:1024] mutated_input) {
    # If the parser panics or violates memory safety, fuzzer saves artifact
    Result[Packet, Error] res = parse_network_packet(mutated_input);
}
```

---

# 4. FORMAL VERIFICATION & THEOREM PROVING ($verify)

For safety-critical systems where software bugs are unacceptable, Vetra incorporates **Formal Verification** powered by integrated SMT solvers (Z3 / CVC5).

## 1. Design-by-Contract: Preconditions & Postconditions
- `$requires`: Defines logical preconditions that MUST hold upon function entry.
- `$ensures`: Defines logical postconditions guaranteed to hold upon function exit.
- `$invariant`: Defines state properties that remain true across all loop iterations and transitions.

```vetra
$fn:"safe_divide"(int64 numerator, int64 denominator) -> int64
    $requires(denominator != 0)
    $ensures(ret * denominator <= numerator)
{
    ret numerator / denominator;
}
```

## 2. SMT Verification Proof Engine ($verify)
- During compilation with `--verify`, the compiler translates functions and contracts into First-Order Logic SMT formulas:
  - Formally proves freedom from integer overflows, out-of-bounds array access, and non-terminating loops without running the code.

```vetra
$verify: "ring_buffer_bounds_proof" {
    $invariant(head_index < buffer_capacity);
    $invariant(tail_index < buffer_capacity);
}
```

---

# 5. STATE MACHINE VERIFICATION & FAULT TESTING ($stmac)

State machine test harnesses verify that every state transition is deterministic and reachable:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_testing {
    $id: 0;
    $name: "TESTING";
}

$struct: $state_passed {
    $id: 1;
    $name: "PASSED";
}

$struct: $state_failed {
    $id: 2;
    $name: "FAILED";
}

$struct: $state_fuzz_mutating {
    $id: 3;
    $name: "FUZZ_MUTATING";
    $corpus_size: uint32;
}

$struct: $state_smt_proving {
    $id: 4;
    $name: "SMT_PROVING";
    $constraints_checked: uint32;
}

$struct: $state_bench_profiling {
    $id: 5;
    $name: "BENCH_PROFILING";
    $rdtsc_cycles: uint64;
}

# Test runner state machine
$stmac: ($name <- "test_suite_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_testing;

    $transition: ($from <- &$state_testing, $to <- &$state_passed, $guard <- (all_asserts_true == true)){
        $current_state <- &$state_passed;
    }

    $transition: ($from <- &$state_testing, $to <- &$state_fuzz_mutating, $guard <- (fuzz_enabled == true)){
        $current_state <- &$state_fuzz_mutating;
    }

    $transition: ($from <- &$state_fuzz_mutating, $to <- &$state_smt_proving, $guard <- (verify_contracts == true)){
        $current_state <- &$state_smt_proving;
    }

    $transition: ($from <- &$state_smt_proving, $to <- &$state_bench_profiling, $guard <- (proof_discharged == true)){
        $current_state <- &$state_bench_profiling;
    }

    $transition: ($from <- &$state_testing, $to <- &$state_failed, $guard <- (has_assertion_failure == true)){
        $current_state <- &$state_failed;
    }
}
```

---

# 6. CONCURRENT ROUTINE RACE DETECTION, PMU PIPELINE BENCHMARKING & SMT FORMAL PROOFS

## 1. Deterministic Schedule-Permutation Race Detector (`$test_concurrent`)
- **`$test_concurrent`**: Systematically explores preemptive interleavings, Chase-Lev `$steal` edges, and `$select` arm selections under controlled virtual seeds to expose data races, lost wakeups, and livelocks deterministically:

```vetra
$test_concurrent: "verify_mpmc_chan_and_steal"(permutations: 10_000, seed: 0x9E3779B9) {
    $chan[u64, cap: 64] ch;
    $var: atomic[u64] total_sum <- 0;
    # Spawns 64 $micro_routine producers & 16 $routine consumers across simulated SMT workers
    assert(total_sum.load() == expected_checksum);
}
```

## 2. PMU Microprocessor Pipeline & `$tc` Scaling Benchmarks (`$bench`)
- Hardware performance counters (`RDTSC` / `CNTVCT_EL0`, PMU `INST_RETIRED`, `STALL_FRONTEND`, `STALL_BACKEND`, `BR_MISP_RETIRED`) compare unpipelined vs. serial latched vs. parallel superscalar throughput:

```vetra
$bench: "pipeline_bulk_speedup"(iterations: 100_000) {
    $measure: [ "ipc", "stall_cycles", "rob_retire_rate", "tc_steal_count" ];
    # Benchmarks $pipelining: none vs serial vs parallel at width = 8 under $tc
}
```

## 3. Formal SMT Verification of `$chan` Deadlock Freedom & `$rob` Invariants (`$verify`)
```vetra
$verify: "rob_in_order_retirement_and_chan_liveness" {
    $requires(rob.capacity > 0 && is_power_of_two(rob.capacity));
    $invariant(rob.head_seq <= rob.tail_seq);
    $invariant(forall i in rob: committed(i) ==> committed(i - 1));
    $ensures(chan.closed == true ==> senders_unblocked && receivers_drained);
}
```

---

# 7. STANDARD PROFILING, COMPLEXITY ESTIMATION & LEAK AUDIT INTEGRATION (`$std::profiler`)

For deep runtime resource measurement, `$bench` harnesses and `$test` suites integrate directly with the built-in `$default` library [`std-profiler-library.md`](../std/core/std-profiler-library.md) (`$std::profiler`):

- **CPU/GPU & RAM/VRAM Telemetry**: `profile_code`, `measure_cpu_gpu_usage`, and `measure_ram_vram` collect PMU IPC, cache misses, GPU SM/warp occupancy, host RSS/heap/stack, and GPU VRAM peaks.
- **Empirical Big-O & Extrapolation**: `estimate_complexity` and `extrapolate_cost` fit $O(1)$–$O(N!)$ models via budgeted sub-sampling and AICc selection, projecting execution time and RAM/VRAM costs to production scale $N$.
- **Leak & Efficiency Audits**: `detect_leaks` and `analyze_efficiency` (or one-line `$@ Profile` / `$@ LeakCheck` / `$@ EstimateComplexity` decorators) flag unfreed host/VRAM buffers, `Shared<T>` cycles, and false-sharing hotspots automatically inside CI test runs.



---

# 8. HYPER-ASYNC TEST HARNESS, MINIMAL SYNC GATES, RATE LIMITER BENCHMARKING & PANIC FALLBACK

The Vetra Testing & Benchmarking Engine executes unit, property, fuzz, KAT, and performance test suites using a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** harness ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (test-registry & deterministic seed commit, PMU hardware counter arming, `$panic` unwind/abort trap capture, and Ring-0 `__pipeline__` slot commits), while **everything else**—`$test`, `$bench`, `$fuzz`, `$kat`, `$verify`, `$spec_predict` profiling, and elastic worker scaling—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 1. Non-Blocking Asynchronous Test Execution
- **Concurrent Test Streams**: Tests evaluate asynchronously across distributed worker pools without sequential blocking.
- **Asynchronous Property-Based Assertions**: Property checks stream thousands of randomized test vectors in non-blocking pipelines.

## 2. Benchmarking the Ring-0 `__pipeline__`
- The benchmarking suite measures the performance of the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- Evaluates **PB-FCFE Scheduling Latency**: Benchmarks the microsecond overhead of priority ordering and dependency resolution under simulated heavy traffic surges.

## 3. Profiling Multi-Step Lookahead Accuracy (`$spec_predict`)
- Quantifies predictive staging efficiency:
  - Measures execution speedups from pre-arming MPU matrix units and GPU warps $K$ steps ahead.
  - Verifies the **Zero-Loss Near-Miss Locality Retention Invariant**: Analyzes cache-line hits and memory bandwidth savings when speculative branches diverge slightly, proving no penalty occurs.

## 4. Benchmarking Kernel Rate Limiting & Elastic Worker Pools
- Stress-tests the autonomous kernel rate limiter under synthetic saturation to verify that CPU/GPU queues do not thrash or overheat.
- Validates that elastic worker pools scale up dynamically under load and terminate idle workers asynchronously down to baseline without memory leaks.
- Profiles Traffic Controller OS giveaway times, ensuring background host OS tasks remain responsive.

## 5. Catastrophic Assertion Panic & Synchronous Diagnostic Reporting
- If a test triggers a catastrophic hardware exception, double fault, or fatal panic:
  1. The Test Harness intercepts the failure and isolates the offending test fiber without terminating the test runner process.
  2. Initiates **Deterministic Synchronous Diagnostic Fallback**: captures a full synchronous register and memory trace.
  3. Formats an exhaustive failure report and safely advances to the next asynchronous test suite.

## 6. Formal Asynchronous Test Harness State Machine (`$stmac`)

```vetra
// Explicit Structs for Each Test State Machine Phase (E4001 compliance)
$struct: $state_atest_idle {
    $field: timestamp: u64
}

$struct: $state_atest_async_running {
    $field: active_suite_id: u32,
    $field: concurrent_tests: u32
}

$struct: $state_atest_pipeline_benchmarking {
    $field: suite_id: u32,
    $field: waitlist_stress_load: u32
}

$struct: $state_atest_lookahead_profiling {
    $field: suite_id: u32,
    $field: sample_iterations: u64
}

$struct: $state_atest_rate_limiter_testing {
    $field: synthetic_token_pressure: u32
}

$struct: $state_atest_catastrophic_panic_trapped {
    $field: failing_test_id: u32,
    $field: panic_code: u32
}

$struct: $state_atest_sync_report_fallback {
    $field: isolated_test_id: u32,
    $field: report_bytes: u64
}

$stmac: AsyncTestHarnessFSM {
    $states: [
        $state_atest_idle,
        $state_atest_async_running,
        $state_atest_pipeline_benchmarking,
        $state_atest_lookahead_profiling,
        $state_atest_rate_limiter_testing,
        $state_atest_catastrophic_panic_trapped,
        $state_atest_sync_report_fallback
    ]

    $transition: ($state_atest_idle -> $state_atest_async_running) on "start_test_suite"
    $transition: ($state_atest_async_running -> $state_atest_pipeline_benchmarking) on "benchmark_pipeline"
    $transition: ($state_atest_pipeline_benchmarking -> $state_atest_lookahead_profiling) on "profile_lookahead"
    $transition: ($state_atest_lookahead_profiling -> $state_atest_rate_limiter_testing) on "test_rate_limiter"
    $transition: ($state_atest_rate_limiter_testing -> $state_atest_async_running) on "benchmarks_complete"
    $transition: ($state_atest_async_running -> $state_atest_catastrophic_panic_trapped) on "fatal_test_panic"
    $transition: ($state_atest_catastrophic_panic_trapped -> $state_atest_sync_report_fallback) on "engage_sync_report_recovery"
    $transition: ($state_atest_sync_report_fallback -> $state_atest_async_running) on "test_isolated_suite_continued"
}
```

## 7. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Test-Registry & Seed Commit Gate** | **Minimal Internal Sync Gate** | Registers `$test`/`$bench`/`$fuzz` targets and commits deterministic PRNG schedule seeds before concurrent execution begins. |
| **PMU Counter Arm & `$panic` Trap Capture** | **Minimal Backend Sync Gate** | Arms hardware PMU counters (`cycles`, `LLC-misses`) and captures `$panic` unwind/abort traps synchronously so register state is never lost. |
| **Ring-0 `__pipeline__` Slot Commit** | **Minimal Internal Sync Gate** | Commits PB-FCFE test-fiber waitlist slots (`cmpxchg16b`/`ldaxp`) and isolates faulted test fibers before diagnostic dump. |
| **`$test`, `$bench`, `$fuzz`, `$kat` & `$verify`** | **Hyper-Async (`$async`, `$handle[T]`)** | Unit suites, property vectors, coverage-guided fuzzers, and SMT proofs execute non-blockingly across elastic worker pools via `$handle[TestReport]`. |
| **PMU Overflow & Elastic Pool Scaling** | **Interrupt-Driven (`$intr`, `$intr_cycle`)** | PMU counter overflows fire `$intr` sample aggregation; `$intr_cycle` drives `$spec_predict` hit-rate profiling and elastic worker scale-down. |

```vetra
// Hyper-Async Test & Benchmark Harness with Minimal Registry/Trap Sync Gates
$intr:"on_pmu_bench_sample"(uint32 bench_id, uint64 cycles) -> $void {
    __bench_hist__.record_sample_nonblocking(bench_id, cycles);
}

$intr_cycle:"harness_elastic_pool_tick"(uint64 tick_ns) -> $void {
    __test_pool__.reclaim_idle_workers(tick_ns);
}

$async $fn:"run_suite_hyper_async"(TestRegistry reg, uint64 seed) -> Result[$handle[SuiteReport], TestError] {
    // Minimal Internal Sync Gate: freeze registry & commit deterministic schedule seed
    FrozenSuite suite = reg.freeze_and_seed_sync(seed)?;
    // Hyper-Async: execute $test/$bench/$fuzz/$kat concurrently via $handle[T]
    $handle[SuiteReport] report_fut <- suite.execute_all_async();
    ret Ok(report_fut);
}
```

**Failure & Stability Invariants**:
1. A `$panic` or hardware exception inside one test fiber is isolated by the synchronous trap gate, preventing cross-suite corruption while preserving full register/memory diagnostics.
2. Deterministic `$test_concurrent` schedule permutations remain reproducible because `freeze_and_seed_sync` commits the seed before any `$intr` or `$async` worker runs.

---

# 9. REFERENCE SUPPLEMENT: TEST RUNNER & BENCHMARK CONTRACTS, ASSERTION CATALOG, EDGE CASES & CROSS-LANGUAGE PARITY

> **Normative `$std::testing` & Engine Harness Contract (`ENG-API-SIG`, `GAP-ML-03`, `GAP-ML-06`)**: The `$std::testing` assertion primitives and `TestRunner` / `$bench` harness signatures below are normative and complement declarative `$test`, `$bench`, `$fuzz`, `$kat`, and `$verify` blocks.

## 1. Cross-Language Testing, Benchmarking & Verification Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`$test` / `$bench` / `$fuzz` / `$verify`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Unit & integration tests | CTest / Unity / Check | GoogleTest / Catch2 | `unittest` / `pytest` | `#[test]` / `cargo test` | JUnit 5 | `$test` + `$test_concurrent` (built-in) |
| Micro-benchmarking | custom `rdtsc` | Google Benchmark | `timeit` / `pytest-benchmark` | `criterion` / `divan` | JMH | `$bench` (PMU IPC, cache misses, p50/p99/p99.9) |
| Coverage-guided fuzzing | libFuzzer / AFL++ | libFuzzer | Atheris | `cargo-fuzz` / `bolero` | Jazzer | `$fuzz` (built-in sanitizers + `$vmem` leak check) |
| Formal verification | CBMC / Frama-C | CBMC | CrossHair | Kani / Prusti / Verus | JML / KeY | `$verify` (`$requires`, `$invariant`, `$ensures` via SMT) |
| Concurrency race test | TSan | TSan | n/a (GIL) | `loom` / TSan | JCStress | `$test_concurrent` deterministic schedule permutation |

## 2. Testing & Benchmarking API Reference & Contracts

| Symbol / Construct | Signature / Form | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :---: | :--- | :--- |
| `assert_eq` | `$fn:"assert_eq"[T: PartialEq + Debug](T left, T right, str msg = "") -> void` | `O(1)` / `O(n)` | Thread-safe panic capture | Borrows `left`, `right`, `msg`; prints diff & traps fiber on `!=` |
| `assert_ne` | `$fn:"assert_ne"[T: PartialEq + Debug](T left, T right, str msg = "") -> void` | `O(1)` / `O(n)` | Thread-safe panic capture | Borrows operands; traps fiber on `==` |
| `assert_true` | `$fn:"assert_true"(bool cond, str msg = "") -> void` | `O(1)` | Thread-safe panic capture | Borrows `msg`; traps fiber on `false` |
| `assert_false` | `$fn:"assert_false"(bool cond, str msg = "") -> void` | `O(1)` | Thread-safe panic capture | Borrows `msg`; traps fiber on `true` |
| `assert_close` | `$fn:"assert_close"[F: Float](F a, F b, F rtol = 1e-5, F atol = 1e-8, str msg = "") -> void` | `O(1)` | Thread-safe | IEEE-754 NaN/Inf-safe; checks `|a - b| <= atol + rtol * |b|` |
| `$fail` | `$fail(str msg) -> !` | `O(1)` | Thread-safe panic capture | Diverging (`-> !`); immediately fails current `$test`/`$kat` fiber with source span |
| `assert_exact` | `$fn:"assert_exact"(bool cond, str msg) -> void` | `O(1)` | Thread-safe panic capture | Borrows `msg`; traps fiber on `false` (alias of `assert_true`) |
| `assert_approx` | `$fn:"assert_approx"(float64 a, float64 b, float64 abs_tol, float64 rel_tol) -> void` | `O(1)` | Thread-safe | IEEE-754 NaN-safe (NaN != NaN fails; legacy parameter order of `assert_close`) |
| `black_box` | `$fn:"black_box"[T](T val) -> T` | `O(1)` | Pure compiler fence | Prevents DCE / constant-folding in `$bench` |
| `fuzz_input_bytes` | `$fn:"fuzz_input_bytes"($ref FuzzCtx ctx) -> Slice[uint8]` | `O(1)` | Per-worker isolated | Borrows fuzzer-managed `$vmem` input page |
| `smt_prove` | `$fn:"smt_prove"($ref VerifyGoal goal) -> Result[ProofCert, VerifyCounterexample]` | Decidable/bounded | Stateless solver process | Returns counterexample witness on failure |

### Normative Assertion Rules & `$match` Test-Arm Semantics (`GAP-ML-03`, `GAP-ML-06`)
1. **Floating-Point Tolerance (`assert_close(a, b, rtol, atol)`)**:
   - Evaluates `abs(a - b) <= (atol + rtol * abs(b))`.
   - **NaN**: Any `NaN` in `a` or `b` unconditionally fails the assertion (even `assert_close(NaN, NaN, ...)` fails).
   - **Infinities**: `+Inf` matches `+Inf` and `-Inf` matches `-Inf`; mismatched signs or `Inf` vs finite fails (`|Inf - Inf|` is `NaN`, so equality of signed infinities is checked before subtraction).
   - **Negative tolerances**: Passing `rtol < 0.0` or `atol < 0.0` fails immediately with engine error `E9201` (`ERR_TEST_INVALID_TOLERANCE`).
2. **Unconditional Failure (`$fail`)**:
   - `$fail("reason")` has return type `!` (`$never`), allowing it to appear in any `$match` arm, `if` branch, or `Result` unwrap without type-unification errors.
   - Inside `$test` / `$kat`, `$fail` records the failure message, source `file:line:col`, and active test name, then unwinds only the isolated test fiber (`$state_atest_catastrophic_panic_trapped`).
3. **`$match` Test-Arm Semantics**:
   - `$match` inside `$test` / `$kat` is strictly exhaustive; any arm may evaluate an assertion (`assert_eq`, `assert_close`, etc.) or diverge via `$fail(...)`.
   - When an unexpected variant is matched (e.g., `Err(e) -> $fail(f"unexpected error: {e}")`), the test runner preserves the arm's source location and formatted payload `e` in both text and `--diag-format=json` test reports.

```vetra
$import: { $std::testing; }

$test: "quantization_dequant_close_and_match" {
    $var: Result[float64, ModelFormatError] res <- dequantize_scalar_q8(42);
    $match (res) {
        Ok(val) -> $std::testing::assert_close(val, 0.330708, 1e-4, 1e-6, "Q8 dequant drift"),
        Err(e) -> $fail(f"dequantize_scalar_q8 failed unexpectedly: {e}")
    }
    $std::testing::assert_ne(42, 0, "non-zero token check");
    $std::testing::assert_false(false);
}
```

## 3. Edge Cases, Failure Modes & Required Behavior

1. **Test panic isolation**: A `$panic` or `assert_exact(false)` inside one `$test` fiber is trapped by `AsyncTestHarnessFSM` (`$state_atest_catastrophic_panic_trapped`), records the backtrace, frees the fiber's `$vmem` arena, and continues remaining tests.
2. **Timeout / infinite loop in `$test` or `$fuzz`**: Watchdog timer preempts hung fibers after `--test-timeout-ms` (default `10_000 ms`) and marks the test failed without hanging CI.
3. **Flaky `$bench` timer noise**: `$bench` runs automatic warmup iterations, rejects outliers via MAD/IQR filtering, and verifies `RDTSC` invariant-TSC / `CNTVCT_EL0` monotonicity.
4. **Dead-code elimination in `$bench`**: Values passed to `black_box(x)` are treated as opaque volatile side-effects so `-O3` never optimizes away the benchmarked kernel.
5. **SMT solver timeout in `$verify`**: Bounded unrolling emits `VerifyResult::Unknown` (treated as CI failure in `--strict-verify` mode) with the exact unverified `$invariant` line.

## 4. Pure-Vetra Worked Example: `$test`, `$bench` & `$verify` Together

```vetra
$struct: $state_ring_empty {
    $var: uint32 cap;
}

$struct: $state_ring_active {
    $var: uint32 head;
    $var: uint32 tail;
}

$stmac: ($name <- "test_ring_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ring_empty;
    $transition: ($from <- &$state_ring_empty, $to <- &$state_ring_active, $guard <- (pushed == true)) {
        $current_state <- &$state_ring_active;
    }
}

$test: "ring_index_wrap_exact" {
    uint32 cap = 16;
    uint32 next = (15 + 1) & (cap - 1);
    assert_exact(next == 0, "power-of-two ring wrap must land at 0");
}

$bench: ($name <- "ring_step_latency"; $measure <- ["cycles", "ipc"]) {
    uint32 idx = 0;
    for (uint32 i = 0; i < 1024; i++) {
        idx = black_box((idx + 1) & 15);
    }
}
```

## 5. Performance, Platform & Test Guidance

- **Performance notes**: Always compile `$bench` targets with `-O3` and CPU pinning (`--pin-core`); keep `$test` unit suites fast (`< 5 s` total) by gating heavy `$fuzz` and `$verify` runs behind `--suite=exhaustive`.
- **Platform notes**: x86-64 uses `RDTSC`/`RDPMC` for cycle-accurate `$bench`; ARM64 uses `CNTVCT_EL0`/`PMCCNTR_EL0`; Windows uses `QueryPerformanceCounter` when PMU ring-3 access is restricted.
- **Test & benchmark guidance**: Run `$test_concurrent` on every `$chan_ring` / `$tc` lock-free structure; publish `--diag-format=json` and `--bench-format=json` artifacts in CI to catch regressions automatically.

## 6. Cross-Links
[`compilation-engine.md`](compilation-engine.md) · [`debug-engine.md`](debug-engine.md) · [`execution-engine.md`](execution-engine.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) · [`../conventions/directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)

