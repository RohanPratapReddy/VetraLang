# END-TO-END TESTING, BENCHMARKING & FORMAL VERIFICATION SPECIFICATION

- **NOTE**: This specification defines the complete test harness framework, cycle-accurate hardware benchmarking, coverage-guided fuzz testing, property-based testing, snapshot/golden testing, mutation testing and mathematical formal verification engine (`$verify`) of **Vetra**. For domain-specific test harnesses (Headless Web DOM/A11y, `MockTerminalBackend` TUI snapshots, QEMU/Renode Firmware `HIL`, Kernel/Driver QEMU & `VirtPci` fuzzing, and GUI GPU `SSIM` snapshots), see [`$std::devtools`](../std/devtools/std-devtools-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; engine-only `__xxx__` tokens never appear in user-facing test code ([`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the command-line surface of this engine (`vetra test`, `vetra bench`, `vetra fuzz`, flags, exit codes `0/4/5/10`) is specified normatively in [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) Section 3.4; where this document names a flag it uses the spelling of that section (`--timeout`, `--test-threads`, `--shuffle --seed`, `--sched-fuzz`, `--junit`, `--baseline/--save-baseline/--compare`). Execution classes: every API below is `ASYNC` (returns `$handle[T]` or completes through `$intr`/`$intr_cycle`) or `COMPUTE` (runs on the caller, never parks) unless it is labelled `SYNC-GATE`; the only SYNC-GATEs of this engine are listed in Section 8.7.
- **NOTE**: Error enums of this document carry `@error_band("E9202..E9219")` (`TestError`; `E9201` stays a legacy numeric code) as registered for the toolchain engines in [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 8; see Section 17 and gap `R2-B4-02`.

# 0. COMPILE-SPEED BENCHMARK TARGETS (STREAMING PIPELINE)

| Benchmark | Metric | Target |
| :--- | :--- | :--- |
| `compile_lines_per_second` | source lines/s through lex, parse, lower, baseline back end, single core | at least `500000` |
| `compile_cold_large` | wall time for a `100000` line program, all cores, no cache | under `1 s` |
| `compile_incremental` | one function body edited in a `100000` line program | under `50 ms` to runnable |
| `compile_working_set` | peak resident compiler working data, independent of program size | at most `compile_threads x 16 MiB` plus buffers; checked at `10x` size growth stays flat |
| `first_call_latency` | time from stub to executing tier-one code | under `1 ms` per average function |

The benchmarks run with `vetra bench --suite compile`, compare against the stored baseline, and fail on a regression above `10 percent` (existing regression rule). Pipeline: [`compilation-engine.md`](compilation-engine.md) section 0.


## Table of Contents

0. [COMPILE-SPEED BENCHMARK TARGETS (STREAMING PIPELINE)](#0-compile-speed-benchmark-targets-streaming-pipeline)
1. Unit & integration testing harness (`$test`): 1.1 declarations, 1.2 attributes, 1.3 assertion catalog, 1.4 async/pipeline tests, 1.5 fixtures & lifecycle, 1.6 test discovery & naming, 1.7 test isolation
2. Hardware micro-benchmarking (`$bench`): 2.1 cycle-accurate benchmarking, 2.2 histograms & PMU, 2.3 benchmark statistics, 2.4 regression gate
3. Coverage-guided fuzz testing (`$fuzz`): 3.1 targets, 3.2 corpus, dictionaries & minimization, 3.3 structure-aware fuzzing, 3.4 sanitizers
4. Formal verification (`$verify`): 4.1 contracts, 4.2 SMT proof engine, 4.3 bounded model checking & results
5. State machine verification & fault testing (`$stmac`)
6. Concurrent race detection, PMU pipeline benchmarking & SMT proofs
7. Profiling, complexity estimation & leak audit (`$std::profiler`)
8. Hyper-async test harness, minimal sync gates, rate limiter benchmarking & panic fallback
9. Reference supplement: runner & benchmark contracts, assertion rules, edge cases, parity
10. Property-based testing (`$prop`-style generators & shrinking)
11. Snapshot / golden-file testing
12. Test doubles: mocks, stubs, fakes, clock & entropy injection
13. Coverage and mutation testing
14. Test-time sanitizers & instrumentation
15. Reports, output formats & CI integration
16. Determinism, flakiness and quarantine policy
17. Error band `TestError` (`E9202..E9219`)
18. Migration table: C / C++ / Java / Python / Rust -> Vetra
19. Upstream coverage summary
20. Cross-links and `$export`

---

# 1. UNIT & INTEGRATION TESTING HARNESS ($test)

Vetra features a first-class, built-in test runner supporting parallel execution, test isolation, and hardware simulation. Tests are *items*: they are discovered at compile time (never by runtime reflection), registered in the frozen test registry (Section 8.7) and compiled out of every non-`test` profile ([`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) Section 11.2).

## 1.1 Test Declarations & Assertions ($test)
- `$test` declares an isolated test case executed by the native runner. A test is a block with no parameters and no return value; failure is reported through the assertion catalog (Section 1.3), `$fail`, a `$panic`, or an `Err` propagated with `?` out of a `Result[void, E]`-typed test (Section 1.1.1).
- A test body runs on its own `$routine` with its own `$vmem` arena (Section 1.7). It may suspend (`await`, `$yield`) like any routine; the runner does not occupy an OS thread while a test is parked.

```vetra
$test: "matrix_vector_dot_product" {
    $var: Arr[float32:4] a <- [1.0, 2.0, 3.0, 4.0];
    $var: Arr[float32:4] b <- [2.0, 0.5, 1.0, -1.0];

    $var: float32 result <- dot_product(a, b);

    # Multi-scale assertion checks
    assert_close(result, 2.0, 1e-4, 0.0, "dot(a, b)");   # |a-b| <= atol + rtol*|b|  (Section 9.2)
    assert_exact(result !== 0.0, "result must not be +-0");   # strict bitwise check
}
```

### 1.1.1 Fallible tests and the `?` operator
A `$test` whose last statement position allows `?` is typed `Result[$void, E]` implicitly when the body contains `?`; an `Err(e)` fails the test and prints `e` through its `Display` form plus the error chain (`ErrorChain`, [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 1.6). This replaces Rust's `fn test() -> Result<(), E>` and Python's "uncaught exception fails the test" idiom.

```vetra
$test: "parse_config_roundtrip" {
    $var: Config c <- Config::parse("port = 8080\ntls = true\n")?;     # Err(..) fails the test with the chain
    assert_eq(c.port, 8080);
    assert_eq(Config::parse(c.render().as_str())?, c);
}
```

## 1.2 Test Attributes (`@ignore`, `@should_panic`, `@timeout`, `@tags`, `@serial`)

> **PENDING CONVENTION (R2-B4-01)**: the conventions define `$test`, `$bench`, `$fuzz`, `$kat`, `$test_concurrent` items but no attributes controlling them. The CLI document ([`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) Section 3.4) already names an "ignore attribute defined in the testing doc". The attributes below follow the existing `@name(args)` attribute syntax of the conventions (`@warn.allow(...)`, `@inline`, `@requires(...)`). See `gaps/B4.md`.

| Attribute | Applies to | Effect | Upstream equivalent |
| :--- | :--- | :--- | :--- |
| `@ignore` / `@ignore("reason")` | `$test`, `$bench`, `$fuzz`, `$kat`, `$test_concurrent` | skipped unless `--ignored` / `--include-ignored`; the reason is printed in the report | Rust `#[ignore]`, JUnit `@Disabled`, `pytest.mark.skip`, gtest `DISABLED_` |
| `@should_panic` / `@should_panic(expected: "substr")` | `$test` | passes only if the body raises a `$panic` (whose message contains `expected`); an `Err` or a normal return fails | Rust `#[should_panic]`, `pytest.raises`, JUnit `assertThrows` |
| `@timeout(5s)` | all test items | per-item wall-clock budget; overrides `--timeout` (default `60s`, CLI Section 3.4) for this item only; timeout is a failure (`ERR_TEST_TIMEOUT`, exit `4`) | JUnit `@Timeout`, `pytest-timeout`, gtest none |
| `@tags("slow", "net")` | all test items | selection with `--filter-tag`; used by `--suite=exhaustive` | pytest markers, JUnit `@Tag`, Catch2 `[tags]` |
| `@serial("group")` | `$test` | tests sharing a group name never run concurrently (global resources: ports, files); different groups still run in parallel | `serial_test`, gtest `--gtest_shuffle` ordering caveats, JUnit `@ResourceLock` |
| `@skip_if(cond)` | `$test` | `cond` is a `$comptime` expression over `--cfg` keys (`target_arch == "aarch64"`); false-at-compile-time tests are not registered | `#[cfg_attr(..., ignore)]`, `pytest.mark.skipif` |
| `@flaky(retries: 2)` | `$test` | rerun on failure up to `retries` times; a pass after a failure is reported `FLAKY` and exits `0` only with `--allow-flaky` (Section 16) | `pytest-rerunfailures`, JUnit `@RepeatedTest`, Maven Surefire `rerunFailingTestsCount` |

```vetra
@tags("net", "slow")
@timeout(30s)
@serial("loopback_ports")
$test: "echo_server_roundtrip" {
    $var: EchoServer srv <- await EchoServer::bind("127.0.0.1:0")?;      # ASYNC bind
    $var: Conn c <- await Conn::connect(srv.local_addr())?;
    await c.write_all(b"ping")?;
    assert_eq(await c.read_exact(4)?, b"ping");
}

@should_panic(expected: "index out of bounds")
$test: "slice_oob_panics" {
    $var: Arr[uint8:4] a <- [1, 2, 3, 4];
    $var: usize i <- black_box(9);
    $var: uint8 _x <- a[i];
}
```

## 1.3 Assertion Catalog (`$std::testing`)

All assertions are `COMPUTE` (inline, never park) and **trap only the isolated test fiber** (Section 1.7). They are kept in `$release` test builds (they are test tools, [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 2.6). The full signature table with complexity and ownership lives in Section 9.2; this table is the user-level catalog.

| Assertion | Passes when | Failure report | Upstream |
| :--- | :--- | :--- | :--- |
| `assert_true(c, msg)` / `assert_false(c, msg)` | `c` is `true` / `false` | `msg` + source span + evaluated sub-expressions of `c` (power-assert style) | gtest `ASSERT_TRUE`, JUnit `assertTrue`, pytest `assert`, Rust `assert!` |
| `assert_eq(a, b, msg)` / `assert_ne` | `a == b` / `a != b` via `PartialEq` | `left`/`right` printed with `Debug`; for `Slice`/`str`/`Vec` a unified diff with first differing index | gtest `ASSERT_EQ`, JUnit `assertEquals`, Rust `assert_eq!`, pytest `==` |
| `assert_close(a, b, rtol, atol, msg)` | `|a-b| <= atol + rtol*|b|` (Section 9.2) | both values, absolute and relative error, ULP distance | `numpy.testing.assert_allclose`, gtest `ASSERT_NEAR`, `pytest.approx`, Rust `approx` |
| `assert_ulps(a, b, max_ulps, msg)` | distance in representable floats `<= max_ulps` | ULP distance, both bit patterns in hex | gtest `ASSERT_FLOAT_EQ` (4 ULP), `approx::assert_ulps_eq` |
| `assert_exact(c, msg)` | alias of `assert_true` kept for bitwise-comparison idioms | as `assert_true` | (Vetra spelling) |
| `assert_lt/le/gt/ge(a, b, msg)` | ordering via `PartialOrd` | both operands | gtest `ASSERT_LT`, Rust `assert!(a < b)` |
| `assert_matches(v, pattern, msg)` | `v` matches the `$match` pattern (with optional guard) | the value's `Debug` form and the pattern text | Rust `assert_matches!`, JUnit `assertInstanceOf` |
| `assert_err(r)` / `assert_ok(r)` | `Result` is `Err` / `Ok`; returns payload | the unexpected variant's `Debug` form + error chain | Rust `unwrap_err`, JUnit `assertThrows` |
| `assert_panics(f)` / `assert_panics_with(f, "substr")` | closure raises `$panic` (optionally containing text); panic is recovered (`$recover`) | the unexpected return value | Rust `catch_unwind`, JUnit `assertThrows`, gtest `EXPECT_DEATH` (in-process) |
| `assert_contains(c, x)` / `assert_empty(c)` / `assert_len(c, n)` | collection predicate | collection `Debug` (truncated to 64 elements) | pytest `in`, JUnit Hamcrest `hasItem` |
| `assert_str_eq_ignore_ws(a, b)` | equal after collapsing ASCII whitespace | both strings, escaped | JUnit `assertLinesMatch`, doctest `NORMALIZE_WHITESPACE` |
| `assert_snapshot(name, v)` | rendering of `v` equals stored snapshot (Section 11) | unified diff | `insta`, Jest `toMatchSnapshot`, `pytest-regressions` |
| `assert_no_leak(scope)` | `$vmem` live-allocation delta over `scope` is zero | leaked allocations with owning source spans | gtest heap checker, Valgrind `--leak-check`, `LeakSanitizer` |
| `assert_eventually(pred, within)` | `pred()` true before `within` elapses (polling on the mock/real clock; ASYNC) | last observed state | `awaitility`, `pytest-timeout` + polling |
| `$fail(msg)` | never passes: diverges (`-> !`) | `msg` + span | gtest `FAIL()`, Rust `panic!`, JUnit `fail()` |
| `$skip(msg)` | marks the test `SKIPPED` at runtime and diverges | `msg` | `pytest.skip`, JUnit `Assumptions.assumeTrue` |

Rules shared by all assertions:
1. Operand expressions are evaluated **exactly once**.
2. A failing assertion collects *all* diagnostics (operand values, span, active test name, `$vmem` tier of the first operand when it is a tensor) before unwinding the fiber, so a CI log has everything needed without re-running.
3. `msg` is an optional `str`; formatting uses `f"..."` literals and is evaluated lazily (only on failure).
4. Soft assertions: `$std::testing::soft { ... }` collects failures of all assertions in the block and fails once at its end with the list (JUnit `assertAll`, AssertJ `SoftAssertions`).

```vetra
$test: "soft_assertions_report_all" {
    $var: Packet p <- decode(fixture_bytes("hello.pkt"))?;
    $std::testing::soft {
        assert_eq(p.version, 2);
        assert_eq(p.flags & 0x0F, 0b0101);
        assert_lt(p.payload.len(), 1500);
        assert_matches(p.kind, PacketKind::Data { seq: 0..=255 });
    }   # all four evaluated; one combined failure if any fail
}
```

## 1.4 Asynchronous Pipeline & State Machine Testing
- Tests can directly simulate clock ticks and async pipeline streams. `await` parks only the test routine; the runner keeps executing other tests on the same `$worker_pool`:

```vetra
$test: "async_pipeline_throughput" {
    $var: $handle[Packet] out <- data_ingest_pipeline.run(mock_sensor_packet);
    $var: Packet result <- await out;
    assert_eq(result.status, 200);
}
```

- **Deterministic time**: tests that depend on timers use the injected clock of Section 12.3, never wall-clock sleeps. `advance(duration)` fires timer-wheel entries in deterministic order and returns a `$handle[$void]` that completes when all callbacks that became due have run.
- **Stepping a `$stmac`**: `clock sm` / `trigger sm.signal` return handles; `await` them, then assert on `sm.$state` and `sm.$telemetry` (Section 5.1).

## 1.5 Fixtures, Setup/Teardown & Lifecycle

Vetra has no implicit global fixture mechanism (no `setUp`/`tearDown` method pairs, no `conftest.py` injection): fixtures are ordinary values whose lifetime is a lexical scope, and teardown is **`$drop` (RAII)** — deterministic, runs on normal exit, on failed assertion unwind and on `$panic`.

| Need | Vetra idiom | Upstream replaced |
| :--- | :--- | :--- |
| per-test setup | construct a local `$var:` fixture struct; destructor does teardown | `setUp`/`tearDown`, `@Before/@After`, `pytest` fixtures, gtest `SetUp()` |
| shared expensive setup | `$static` lazily initialised with `$once` ([`std-sync-library.md`](../std/core/std-sync-library.md)); dropped at runner exit | `@BeforeAll`, `pytest` session fixtures, `std::sync::OnceLock` |
| parametrised tests | `$for` over a `$const` table generating `$test` items at compile time (`$comptime $for`) | `pytest.mark.parametrize`, JUnit `@ParameterizedTest`, gtest `INSTANTIATE_TEST_SUITE_P` |
| temp files/dirs | `$std::testing::TempDir` (removed in `$drop`; created under `$tier5_storage`-backed tmpfs when available) | `tempfile`, JUnit `@TempDir`, `pytest tmp_path` |
| expected failure cleanup | `$defer { ... }` for ad-hoc teardown | Go `defer`, `contextlib.ExitStack` |

```vetra
$struct: Db {
    str path;
    Handle h;
}

$impl: Db {
    $fn: "open_temp"() -> Result[Db, IoError] {
        $var: str p <- $std::testing::TempDir::unique("db_")?;
        $ret Ok(Db { path: p, h: Handle::create(p)? });
    }
}

$impl: $drop for Db {
    $fn: "drop"() { $cslf.h.close(); $std::fs::remove_dir_all($cslf.path); }
}

$comptime $for ($var: (str, uint32) t in [("tiny", 1), ("small", 64), ("big", 4096)]) {
    $test: f"insert_{t.0}" {
        $var: Db db <- Db::open_temp()?;           # dropped (and the dir removed) even if an assertion fails
        $for ($var: uint32 i in 0..t.1) { db.insert(i, i * 2)?; }
        assert_eq(db.len(), t.1);
    }
}
```

## 1.6 Test Discovery, Naming & Selection
- **Discovery** is static: the compiler collects every `$test`/`$bench`/`$fuzz`/`$kat`/`$verify`/`$test_concurrent` item of a package into `tests.registry` (content-addressed, part of the build cache). `vetra test --list` prints ids and exits `0` without executing anything.
- **Id** = `<module path>::<name>`; duplicates inside a module are `ERR_TEST_DUPLICATE_NAME` (a compile error, band `E9202..E9219`). Parametrised items append their `$comptime` parameters to the id.
- **Selection**: positional `filter` is a substring on the id (`--exact` for equality), `--skip=<filter>` removes, `--filter-tag=<tag>` selects by `@tags`. Order within a run is declaration order unless `--shuffle` (then deterministic from `--seed`, which is always printed).
- **Integration tests** live in `tests/` of a package and see only the package's `$export` surface (black-box), unlike unit tests which sit beside the code and see private items (`@namespace`-scoped). Doctests (`--doc`) come from docstring fences ([`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) Section 9.2).

## 1.7 Test Isolation Model
Every test item executes under the following isolation contract (the reason one failing test cannot corrupt another):

| Resource | Isolation | Mechanism |
| :--- | :--- | :--- |
| Control flow | per-test `$routine`; panic/trap unwinds only that routine | `$recover` boundary ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 6.1) |
| Heap / `$vmem` | per-test arena; freed in bulk when the test ends; `assert_no_leak` and the end-of-test leak check compare live-allocation tables | arena allocator over `$tier2_dram` (default), tensor tests may bind `$tier1_vram` |
| Global mutable state | forbidden to share silently: `$static` mutable items are test-local copies unless declared `$shared_test_state` | compile-time check (`ERR_TEST_SHARED_STATE`) |
| Environment variables, cwd | snapshotted at test start and restored at end | runner wrapper |
| Clock / entropy | injectable (Section 12); default is real time but every `$test_concurrent` and `--sched-fuzz` run uses virtual time | `$std::testing::clock` |
| Processes / ports | `@serial(group)` serialises; ports bind to `:0` | convention + `$std::testing::free_port()` |
| Failure propagation | a test failure never aborts the runner; the runner exits with the numerically smallest class that applies (CLI Section 1.2) | exit-code arithmetic |

---

# 2. HARDWARE MICRO-BENCHMARKING & LATENCY PROFILING ($bench)

For high-frequency trading, real-time avionics, and deep learning kernels, Vetra provides bare-metal micro-benchmarking.

## 2.1 Cycle-Accurate Micro-Benchmarking ($bench)
- Measures execution duration using hardware Performance Monitoring Units (PMU) and CPU timestamp counters (`RDTSC` on x86-64 with an invariant-TSC check, `CNTVCT_EL0` on ARM64):

```vetra
$bench: "simd_vector_normalization"(iterations: 1000000, warmup: 5000) {
    # Benchmarked kernel executed in tight hardware loop
    black_box(vector_normalize(benchmark_vector));
}
```

- **Parameters**: `iterations` (measured iterations per sample, CLI `--iters`, default `1000`), `warmup` (unmeasured iterations, CLI `--warmup`, default `10`), `samples` (number of timing samples, default `100`), `batch` (`auto` | n: iterations per timer read; `auto` grows the batch until one read costs `<= 1%` of the sample). A `$bench` argument overrides the CLI default; an explicit CLI flag (`--iters`, `--warmup`) overrides both (flag-resolution order, CLI Section 5.1).
- **Setup excluded from timing**: `$bench` supports per-iteration setup through `$bench_setup { ... } -> S` + `|S s|` body so allocation of inputs is not measured (Criterion `iter_batched`, JMH `@Setup(Level.Invocation)`, Google Benchmark `PauseTiming`).

```vetra
$bench: "sort_1k_random_u64"(samples: 200, iterations: 1) {
    $bench_setup { $ret random_vec_u64(1024, seed <- 0xC0FFEE); } -> Vec[uint64]
    |Vec[uint64] v| {
        v.sort_unstable();
        black_box(v);                    # keeps the result observable (Section 9.3, edge case 4)
    }
}
```

- **Throughput and parametrisation**: `$bench: "name"(..., bytes_per_iter: n)` reports `GB/s`; `elems_per_iter: n` reports `Melem/s`; `$comptime $for` over a size table generates one benchmark per size so a scaling curve (`vetra bench --big-o`) can be fit.
- **Execution class**: `$bench` bodies run as `COMPUTE` on a pinned worker; the timer read, PMU arm/read and sample commit are the SYNC-GATE of Section 8.7. The measured region itself never contains a gate.

## 2.2 Statistical Latency Histograms & Cache Miss Profiling
- The benchmark runner automatically computes statistical percentiles and PMU cache metrics:
  - p50, p90, p99, p99.9, and maximum latency outliers (HDR histogram with 3 significant digits, so memory is bounded regardless of sample count).
  - L1 Data Cache misses, L3 LLC misses, and branch misprediction rates.
- PMU events are selected by `--pmu=<events>` or `$measure: [...]` and are architecture-neutral names mapped per ISA:

| Neutral name | x86-64 (Intel/AMD) | AArch64 (Arm PMUv3) | Notes |
| :--- | :--- | :--- | :--- |
| `cycles` | `CPU_CLK_UNHALTED.THREAD` / `LsNotHaltedCyc` | `CPU_CYCLES (0x11)` | core cycles, not TSC ticks |
| `instructions` | `INST_RETIRED.ANY` / `ExRetInstr` | `INST_RETIRED (0x08)` | |
| `ipc` | derived: instructions / cycles | derived | |
| `branch_misses` | `BR_MISP_RETIRED.ALL_BRANCHES` | `BR_MIS_PRED_RETIRED (0x22)` | |
| `l1d_misses` | `L1D.REPLACEMENT` / `LsDcRefillsFromSys` | `L1D_CACHE_REFILL (0x03)` | |
| `llc_misses` | `LONGEST_LAT_CACHE.MISS` | `LL_CACHE_MISS_RD (0x37)` where implemented | |
| `stall_frontend` / `stall_backend` | `IDQ_UOPS_NOT_DELIVERED.CORE` / `CYCLE_ACTIVITY.STALLS_TOTAL` | `STALL_FRONTEND (0x23)` / `STALL_BACKEND (0x24)` | |
| `dtlb_misses` | `DTLB_LOAD_MISSES.MISS_CAUSES_A_WALK` | `L1D_TLB_REFILL (0x05)` | |

- If the PMU is unavailable (virtual machines, restricted `perf_event_paranoid`, Windows ring-3), the runner degrades to timestamp-only mode and prints `W_BENCH_NO_PMU`; it never silently reports zeros.

## 2.3 Benchmark Statistics & Methodology
1. **Warm-up** runs until the coefficient of variation of three consecutive batches is `< 2%` or `warmup` iterations elapse, whichever is later; frequency scaling and cache effects are thus excluded.
2. **Sampling**: `samples` independent samples, each of `iterations` iterations; the sample statistic is mean time per iteration.
3. **Outlier classification** by Tukey fences on the sample distribution: *mild* outliers outside `[Q1 - 1.5 IQR, Q3 + 1.5 IQR]`, *severe* outside 3 IQR; counts are reported, outliers are kept in raw data but excluded from the summary mean when `--reject-outliers` (MAD-based) is on.
4. **Confidence interval**: bootstrap (`10_000` resamples, percentile method) 95% CI of the median and of the mean. The report shows `median [lo, hi]`.
5. **Change detection** against a baseline uses a two-sided Mann-Whitney U test at `p < 0.01` *and* a relative change above `--noise-threshold` (default `5%`); both conditions must hold to flag a regression (Criterion-style), so noise alone never fails CI.
6. **Environment capture**: CPU model, microcode, governor, SMT state, `$vmem` tier of the benchmarked buffers, compiler `--target/--mcpu`, `vetrac` version and `-O` level are stored with each baseline; a comparison across different environments prints `W_BENCH_ENV_MISMATCH`.

## 2.4 Regression Gate (`--baseline`, `--save-baseline`, `--compare`)
- `vetra bench --save-baseline=main` writes `target/bench/main/<id>.json` (raw samples + environment); `--compare=main` loads it and applies Section 2.3 step 5; a regression exits `4`. Output formats: `human`, `json` (`--bench-format=json` (proposed; CLI has `--json`)), `csv`, `github-benchmark` (the `customSmallerIsBetter` array consumed by `github-action-benchmark`).

---

# 3. COVERAGE-GUIDED FUZZ TESTING ($fuzz)

To uncover edge cases, memory boundary violations, and assertion panics, Vetra integrates a native coverage-guided fuzzer.

## 3.1 Fuzz Target Definition ($fuzz)
- The fuzzer instruments binary branches (edge coverage with counter buckets `1,2,3,4-7,8-15,16-31,32-127,128+`, AFL++ style), compare operands (`cmp`/`switch` values fed to the mutator, libFuzzer `-use_value_profile`) and mutates input byte buffers to maximize code coverage. The canonical form is the one defined in [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) Section 11.2: `$fuzz: "name"(max_len: N) { |Slice[uint8] data| ... }`; the older fixed-array form below remains accepted for tiny fixed-size inputs.

```vetra
$fuzz: "packet_parser_fuzz_target"(Arr[uint8:1024] mutated_input) {
    # If the parser panics or violates memory safety, fuzzer saves artifact
    $var: Result[Packet, Error] res <- parse_network_packet(mutated_input);
}

$fuzz: "packet_parser_slice_target"(max_len: 4096) { |Slice[uint8] data|
    $match (parse_network_packet(data)) {
        Ok(p)  => assert_eq(parse_network_packet(p.encode().as_slice()), Ok(p)),   # round-trip oracle
        Err(_) => {}                                                                # rejection is fine; panics are not
    }
}
```

- **Oracles**: a fuzz target fails on (a) `$panic`, (b) a sanitizer report (Section 14), (c) a failed assertion, (d) exceeding `--timeout` per input (default `10s` per input; libFuzzer `-timeout`), (e) exceeding `--rss-limit-mb`, (f) `$vmem` leak at the end of the input (`--detect-leaks`). Differential oracles (two implementations must agree) are written as ordinary assertions.
- **Execution class**: the engine loop is ASYNC (`vetra fuzz --jobs=N` runs N isolated worker routines, each with its own `$vmem` arena and coverage map in `$tier2_dram`); the shared corpus merge is a single atomic publish (`COMPUTE`, lock-free).

## 3.2 Corpus, Dictionaries, Minimization & Artifacts
- **Corpus**: `--corpus=./corpus` (directory of inputs, content-addressed by SHA-256 file name). New inputs that add coverage are appended; `--cmin` performs corpus minimisation (smallest set preserving total coverage; libFuzzer `-merge=1`, AFL `afl-cmin`).
- **Dictionary**: `--dict=<file>` tokens in AFL/libFuzzer dictionary syntax (`kw1="GET "`); the mutator inserts/overwrites with tokens. Dictionaries can be derived automatically from string/`cmp` constants in the target (`--auto-dict`).
- **Artifacts**: a crashing input is minimised (`--minimize=<artifact>`: delta debugging on bytes, then on structure) and persisted to `tests/fuzz/artifacts/<name>/<sha256>` with the stack trace and the seed; re-running the artifact is a regular `$test` (`vetra fuzz <target> --replay=<artifact>`); exit status `10` (CLI Section 1.2).
- **Seeding**: `--seed=<u64>` fixes the mutation RNG so a campaign is reproducible *per worker count*; the seed is printed.
- **Limits**: `--max-len` (default `4096` bytes), `--max-time`, `--runs`, `--jobs`.

## 3.3 Structure-Aware Fuzzing
- A target may take a typed value instead of bytes when its type implements `Arbitrary` ([`std-generics-and-templates-library.md`](../std/core/std-generics-and-templates-library.md) trait conventions): the engine decodes the byte stream with the `ArbitraryReader` (consumes bytes to choose enum variants, lengths, and scalar values) so mutations stay structurally valid (Rust `arbitrary`/`cargo-fuzz`, libprotobuf-mutator).

```vetra
@derive(Arbitrary, Debug, PartialEq)
$enum: Op { Push(int64), Pop, Add, Dup }

$fuzz: "vm_never_panics"(max_len: 512) { |Vec[Op] prog|
    $var: VmResult r <- Vm::new().run(prog.as_slice(), fuel <- 10_000);     # fuel bounds non-termination
    assert_true(r.is_ok() || r.is_err());                                   # must return, never trap
}
```

## 3.4 Fuzzing Sanitizers
`--sanitizer=none|address|memory|thread|vmem-ecc` (CLI Section 3.4); `address` enables bounds/use-after-free/double-free checks over `$vmem` arenas; `memory` tracks uninitialised reads; `thread` runs the happens-before race detector; `vmem-ecc` injects ECC faults into `$vmem` pages (`E8312`) to exercise scrubbers. Full list in Section 14.

---

# 4. FORMAL VERIFICATION & THEOREM PROVING ($verify)

For safety-critical systems where software bugs are unacceptable, Vetra incorporates **Formal Verification** powered by integrated SMT solvers (Z3 / CVC5, linked as external solver processes, never in the bootstrap path).

## 4.1 Design-by-Contract: Preconditions & Postconditions
- `@requires(expr)`: logical precondition that MUST hold upon function entry (blame: the caller).
- `@ensures(expr)`: logical postcondition guaranteed upon function exit (blame: the callee); `$ret` names the returned value inside `@ensures`, `old(e)` evaluates `e` at entry.
- `@invariant(expr)`: property that remains true across all loop iterations / transitions (loop invariant on a loop, type invariant on a `$struct`, machine invariant on a `$stmac`).
- `@decreases(expr)`: termination measure (well-founded, non-negative integer expression that strictly decreases each iteration / recursive call).

> **PENDING CONVENTION (R2-A3-14 / R2-B4-03)**: the conventions only propose `@requires`/`@ensures`/`@invariant` ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 2.6) and the `contracts = off|observe|enforce` profile key. The earlier spelling `$requires(...)`/`$ensures(...)`/`$invariant(...)` used in this document is retired in favour of the `@` form; `@decreases`, `old(e)` and `$ret` inside contracts are additions proposed here. See `gaps/B4.md`.

Contract-checking modes (runtime, independent of `--verify`): `contracts=off` (no code), `observe` (log once per site), `enforce` (`$panic`). `--verify` proves them statically; an unproven contract that the solver cannot refute stays a runtime check in `enforce` mode.

```vetra
@requires(denominator != 0)
@requires(!(numerator == INT64_MIN && denominator == -1))      # the only overflowing quotient of two's-complement division
@ensures(abs($ret * denominator) <= abs(numerator))           # truncation toward zero (round-toward-zero division)
@ensures(numerator - $ret * denominator == numerator % denominator)
$fn:"safe_divide"(int64 numerator, int64 denominator) -> int64 {
    $ret numerator / denominator;
}
```

> **Correction (round 2)**: the earlier postcondition `$ret * denominator <= numerator` is false for negative operands (`-7 / 2 == -3`, `-3 * 2 == -6 > -7`) and the earlier contract ignored `INT64_MIN / -1`, which overflows. The integer `/` semantics (truncating vs floor vs true division) are an open convention item (`R2-A6-09`); the contract above states truncation explicitly so it is correct whichever operator spelling is finally chosen for truncating division.

## 4.2 SMT Verification Proof Engine ($verify)
- During compilation with `--verify`, the compiler translates functions and contracts into First-Order Logic SMT formulas (verification-condition generation by weakest-precondition over VIR, `QF_BV` for fixed-width integers so wraparound is modelled exactly, `QF_ABV` for arrays/memory, `QF_FP` for IEEE-754 floating point, `UF` for opaque callee summaries):
  - Formally proves freedom from integer overflows, out-of-bounds array access, division by zero, and non-terminating loops (with `@decreases`) without running the code.
  - Callees are summarised by their contracts (modular verification); a callee without contract is havocked and flagged `W_VERIFY_NO_CONTRACT`.
  - Memory model: byte-addressed array theory over `$vmem` regions; aliasing is discharged by the borrow checker's facts (`$mut_ref` exclusive, `$ref` shared), which the verifier assumes as axioms.

```vetra
$verify: "ring_buffer_bounds_proof" {
    @invariant(head_index < buffer_capacity)
    @invariant(tail_index < buffer_capacity)
    # a `$verify` block lists the properties to discharge for the named model; the model itself is the
    # `$struct` / `$stmac` referenced in `$model <- ...` (omitted here: the enclosing module's RingBuffer).
}
```

- **Execution class**: `ASYNC`. Each proof obligation is dispatched to a solver worker (`$handle[ProofCert]`); results are cached by obligation hash in the build cache (`.vtramk`), so unchanged functions are never re-proved. Solver invocation never blocks the compiler's critical path.

## 4.3 Results, Timeouts & Counterexamples
| Result | Meaning | CI policy |
| :--- | :--- | :--- |
| `Proved` | the solver returned `unsat` for the negated obligation; a certificate (`.proof`: SMT-LIB script + solver proof / DRAT-style core) is stored | pass |
| `Refuted(cex)` | `sat`: a concrete counterexample model is decoded to source variables and replayed as a generated `$test` (`cex_<hash>`) | fail (`ERR_TEST_VERIFY_REFUTED`) |
| `Unknown(reason)` | timeout / incompleteness / nonlinear arithmetic | fail only with `--strict-verify`; the exact unverified `@invariant`/`@ensures` line is reported |
| `Vacuous` | preconditions are unsatisfiable (a contract that proves everything) | warning `W_VERIFY_VACUOUS`, fail in `--strict-verify` |

Per-obligation budget `--verify-timeout=<dur>` (default `30s`) and memory limit `--verify-mem-mb` (default `4096`). Proof-carrying results can be re-checked independently with `vetra verify --check-cert <file>` (no solver heuristics, only the checker).

---

# 5. STATE MACHINE VERIFICATION & FAULT TESTING ($stmac)

State machine test harnesses verify that every state transition is deterministic and reachable:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

## 5.1 The Test-Runner State Machine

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

## 5.2 Testing a `$stmac` (reachability, determinism, transition coverage)
- **Reachability**: `vetra check --strict-stmac` computes the reachable set from `$init` over the declared transitions; an unreachable state struct is `E4000`-range diagnostic ([`state-machines.md`](../conventions/state-machines.md)); a test can assert it dynamically with `assert_reachable(sm, StateType)` which model-checks the guard graph with guards abstracted to booleans.
- **Determinism**: two transitions leaving the same state with overlapping guards are a compile error unless ordered (first-match, documented in the state-machines document); `assert_deterministic(sm)` re-verifies after `@stmac.add/chg/rm` hot-patches.
- **Transition coverage**: `vetra test --coverage` reports `$stmac`-transition coverage (every declared transition taken at least once) beside line/branch coverage (Section 13).
- **Checkpoint round-trip**: `--ckpt-roundtrip` saves/restores a checkpoint after every transition and compares the active state struct plus counters (`E8314` on mismatch).
- **Fault injection**: `$std::testing::inject(sm, Fault::DropEvent | Fault::DuplicateEvent | Fault::Reorder(k) | Fault::Crash)` drives the machine through hostile event streams; used with `--sched-fuzz` for interleavings.

```vetra
$test: "power_sequencer_full_cycle" {
    $var: $stmac sm <- power_sequencer::new();
    await start sm;
    assert_matches(sm.$state, FsmOffState {..});
    sm.signal.pwr_switch <- true;
    await trigger sm;
    $for ($var: uint32 i in 0..100) { await clock sm; }            # boot_progress advances per clock
    assert_matches(sm.$state, FsmReadyState {..});
    assert_eq(sm.$telemetry.transition_count, 2);
}
```

---

# 6. CONCURRENT ROUTINE RACE DETECTION, PMU PIPELINE BENCHMARKING & SMT FORMAL PROOFS

## 6.1 Deterministic Schedule-Permutation Race Detector (`$test_concurrent`)
- **`$test_concurrent`**: Systematically explores preemptive interleavings, Chase-Lev `$steal` edges, and `$select` arm selections under controlled virtual seeds to expose data races, lost wakeups, and livelocks deterministically. It runs under virtual time and a *controlled scheduler*: at every scheduling point (atomic op, channel op, `$yield`, `$select`, lock acquire/release) the scheduler picks the next runnable routine from a PRNG seeded by `seed`; `permutations` independent schedules are explored. Strategies (`strategy: "random" | "pct" | "dfs"`, default `random`): *random walk*, *PCT* (probabilistic concurrency testing: random priorities with `d` change points, bounds bug depth), *dfs* (bounded exhaustive search with partial-order reduction, loom/CHESS style).

```vetra
$test_concurrent: "verify_mpmc_chan_and_steal"(permutations: 10_000, seed: 0x9E3779B9) {
    $var: $chan[u64, cap: 64] ch <- $chan[u64, cap: 64]::new();
    $var: $atomic[u64] total_sum <- $atomic[u64]::new(0);
    # Spawns 64 $micro_routine producers & 16 $routine consumers across simulated SMT workers
    $var: Vec[$handle[$void]] hs <- Vec::new();
    $for ($var: u64 i in 0..64) { hs.push(~> $micro_routine:"producer"(&ch, i)); }
    $for ($var: u64 j in 0..16) { hs.push(~> $routine:"consumer"(&ch, &total_sum)); }
    $for ($var: $handle[$void] h in hs) { await h; }
    assert_eq(total_sum.load(MemoryOrder::SeqCst), expected_checksum);
}
```

- **Findings**: data race (two non-atomic accesses without happens-before, at least one write) -> `ERR_TEST_DATA_RACE` with both stack traces and the minimal schedule (a replayable `schedule=<hex>` string, `vetra test --replay-schedule=<hex>`); deadlock (all routines blocked, none runnable, no timer pending) -> `ERR_TEST_DEADLOCK` with the wait-for graph; lost wakeup/livelock -> bounded-step watchdog `ERR_TEST_LIVELOCK`.
- **Memory-model coverage**: litmus tests (MP, SB, LB, IRIW, 2+2W; [`language-keywords-and-state-machines-reference.md`](../conventions/language-keywords-and-state-machines-reference.md) Section 15) run with the *operational* model of the target ISA: x86-64 TSO store buffers and ARMv8 weak ordering are both simulated so weak-ordering bugs are exposed on an x86 host (x86-64 alone cannot expose them natively).

## 6.2 PMU Microprocessor Pipeline & `$tc` Scaling Benchmarks (`$bench`)
- Hardware performance counters (`RDTSC` / `CNTVCT_EL0`, PMU `INST_RETIRED`, `STALL_FRONTEND`, `STALL_BACKEND`, `BR_MISP_RETIRED`) compare unpipelined vs. serial latched vs. parallel superscalar throughput:

```vetra
$bench: "pipeline_bulk_speedup"(iterations: 100_000) {
    $measure: [ "ipc", "stall_cycles", "rob_retire_rate", "tc_steal_count" ];
    # Benchmarks $pipelining: none vs serial vs parallel at width = 8 under $tc
}
```

- `rob_retire_rate` and `tc_steal_count` are Vetra runtime counters read from the `$tc` / `$rob` statistics page (wait-free loads); they are reported next to the PMU events with the same statistical treatment (Section 2.3).

## 6.3 Formal SMT Verification of `$chan` Deadlock Freedom & `$rob` Invariants (`$verify`)
```vetra
$verify: "rob_in_order_retirement_and_chan_liveness" {
    @requires(rob.capacity > 0 && is_power_of_two(rob.capacity))
    @invariant(rob.head_seq <= rob.tail_seq)
    @invariant(forall i in rob: committed(i) ==> committed(i - 1))
    @ensures(chan.closed == true ==> senders_unblocked && receivers_drained)
}
```

---

# 7. STANDARD PROFILING, COMPLEXITY ESTIMATION & LEAK AUDIT INTEGRATION (`$std::profiler`)

For deep runtime resource measurement, `$bench` harnesses and `$test` suites integrate directly with the built-in `$default` library [`std-profiler-library.md`](../std/core/std-profiler-library.md) (`$std::profiler`); performance *assertions inside tests* (instruction and allocation budgets, tag `perf`) are specified in [`std-testing-library.md`](../std/core/std-testing-library.md) Section 12:

- **CPU/GPU & RAM/VRAM Telemetry**: `profile_code`, `measure_cpu_gpu_usage`, and `measure_ram_vram` collect PMU IPC, cache misses, GPU SM/warp occupancy, host RSS/heap/stack, and GPU VRAM peaks (`$tier1_vram`).
- **Empirical Big-O & Extrapolation**: `estimate_complexity` and `extrapolate_cost` fit O(1)-O(N!) models via budgeted sub-sampling and AICc selection, projecting execution time and RAM/VRAM costs to production scale N. `vetra bench --big-o` runs this over `$comptime`-parametrised benchmark families.
- **See also (round 13)**: quick in-code timing and memory helpers (`time_it`, `traced_memory`, `peak_scope`), line-level attribution, allocation tracebacks and the profile export formats are in [`std-profiling-and-inspection-library.md`](../std/core/std-profiling-and-inspection-library.md); static analysis, lint rules and dead-code checks that complement the test harness are in [`std-lint-and-analysis-library.md`](../std/core/std-lint-and-analysis-library.md).
- **Leak & Efficiency Audits**: `detect_leaks` and `analyze_efficiency` (or one-line `$@ Profile` / `$@ LeakCheck` / `$@ EstimateComplexity` decorators) flag unfreed host/VRAM buffers, `Shared[T]` cycles, and false-sharing hotspots automatically inside CI test runs.

---

# 8. HYPER-ASYNC TEST HARNESS, MINIMAL SYNC GATES, RATE LIMITER BENCHMARKING & PANIC FALLBACK

The Vetra Testing & Benchmarking Engine executes unit, property, fuzz, KAT, and performance test suites using a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** harness ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (test-registry & deterministic seed commit, PMU hardware counter arming, `$panic` unwind/abort trap capture, and Ring-0 `__pipeline__` slot commits), while **everything else**—`$test`, `$bench`, `$fuzz`, `$kat`, `$verify`, `$spec_predict` profiling, and elastic worker scaling—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 8.1 Non-Blocking Asynchronous Test Execution
- **Concurrent Test Streams**: Tests evaluate asynchronously across distributed worker pools without sequential blocking (`--test-threads=<n>`; default `auto` = hardware concurrency).
- **Asynchronous Property-Based Assertions**: Property checks stream thousands of randomized test vectors in non-blocking pipelines (Section 10).

## 8.2 Benchmarking the Ring-0 `__pipeline__`
- The benchmarking suite measures the performance of the internal Ring-0 waitlist pipeline: **`__pipeline__`** (engine-only; reached from tests only through `$std::testing::engine_probe`, never by naming the dunder).
- Evaluates **PB-FCFE Scheduling Latency**: Benchmarks the microsecond overhead of priority ordering and dependency resolution under simulated heavy traffic surges.

## 8.3 Profiling Multi-Step Lookahead Accuracy (`$spec_predict`)
- Quantifies predictive staging efficiency:
  - Measures execution speedups from pre-arming MPU matrix units and GPU warps K steps ahead.
  - Verifies the **Zero-Loss Near-Miss Locality Retention Invariant**: Analyzes cache-line hits and memory bandwidth savings when speculative branches diverge slightly, proving no penalty occurs.

## 8.4 Benchmarking Kernel Rate Limiting & Elastic Worker Pools
- Stress-tests the autonomous kernel rate limiter under synthetic saturation to verify that CPU/GPU queues do not thrash or overheat.
- Validates that elastic worker pools scale up dynamically under load and terminate idle workers asynchronously down to baseline without memory leaks.
- Profiles Traffic Controller OS giveaway times, ensuring background host OS tasks remain responsive.

## 8.5 Catastrophic Assertion Panic & Synchronous Diagnostic Reporting
- If a test triggers a catastrophic hardware exception, double fault, or fatal panic:
  1. The Test Harness intercepts the failure and isolates the offending test fiber without terminating the test runner process.
  2. Initiates **Deterministic Synchronous Diagnostic Fallback**: captures a full synchronous register and memory trace.
  3. Formats an exhaustive failure report and safely advances to the next asynchronous test suite.
- A fault that cannot be contained in-process (corrupted runner heap, `$vmem` ECC double-bit error outside the test arena, stack overflow of the runner itself) terminates the *worker process*; `vetra test` runs each test shard in a child process by default (`--isolate=process`) so the parent records `CRASHED`, exits `5` for `$vmem`/ECC/`PWR_FAIL` traps (CLI Section 1.2) and reruns the remaining shard.

## 8.6 Formal Asynchronous Test Harness State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Test State Machine Phase (E4001 compliance)
$struct: $state_atest_idle {
    uint64 timestamp;
}

$struct: $state_atest_async_running {
    uint32 active_suite_id;
    uint32 concurrent_tests;
}

$struct: $state_atest_pipeline_benchmarking {
    uint32 suite_id;
    uint32 waitlist_stress_load;
}

$struct: $state_atest_lookahead_profiling {
    uint32 suite_id;
    uint64 sample_iterations;
}

$struct: $state_atest_rate_limiter_testing {
    uint32 synthetic_token_pressure;
}

$struct: $state_atest_catastrophic_panic_trapped {
    uint32 failing_test_id;
    uint32 panic_code;
}

$struct: $state_atest_sync_report_fallback {
    uint32 isolated_test_id;
    uint64 report_bytes;
}

$stmac: ($name <- "AsyncTestHarnessFSM"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_atest_idle,
        $struct:$state_atest_async_running,
        $struct:$state_atest_pipeline_benchmarking,
        $struct:$state_atest_lookahead_profiling,
        $struct:$state_atest_rate_limiter_testing,
        $struct:$state_atest_catastrophic_panic_trapped,
        $struct:$state_atest_sync_report_fallback
    ];
    $init: $struct:$state_atest_idle;

    $transition: (from: $state_atest_idle, to: $state_atest_async_running, on: start_test_suite);
    $transition: (from: $state_atest_async_running, to: $state_atest_pipeline_benchmarking, on: benchmark_pipeline);
    $transition: (from: $state_atest_pipeline_benchmarking, to: $state_atest_lookahead_profiling, on: profile_lookahead);
    $transition: (from: $state_atest_lookahead_profiling, to: $state_atest_rate_limiter_testing, on: test_rate_limiter);
    $transition: (from: $state_atest_rate_limiter_testing, to: $state_atest_async_running, on: benchmarks_complete);
    $transition: (from: $state_atest_async_running, to: $state_atest_catastrophic_panic_trapped, on: fatal_test_panic);
    $transition: (from: $state_atest_catastrophic_panic_trapped, to: $state_atest_sync_report_fallback, on: engage_sync_report_recovery);
    $transition: (from: $state_atest_sync_report_fallback, to: $state_atest_async_running, on: test_isolated_suite_continued);
}
```

## 8.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Test-Registry & Seed Commit Gate** | **SYNC-GATE (Vetra-internal)** | Registers `$test`/`$bench`/`$fuzz` targets and commits deterministic PRNG schedule seeds before concurrent execution begins. |
| **PMU Counter Arm & `$panic` Trap Capture** | **SYNC-GATE (backend)** | Arms hardware PMU counters (`cycles`, `LLC-misses`) and captures `$panic` unwind/abort traps synchronously so register state is never lost. |
| **Ring-0 `__pipeline__` Slot Commit** | **SYNC-GATE (Vetra-internal)** | Commits PB-FCFE test-fiber waitlist slots (`cmpxchg16b`/`ldaxp`) and isolates faulted test fibers before diagnostic dump. |
| **`$test`, `$bench`, `$fuzz`, `$kat` & `$verify`** | **ASYNC (`$async`, `$handle[T]`)** | Unit suites, property vectors, coverage-guided fuzzers, and SMT proofs execute non-blockingly across elastic worker pools via `$handle[TestReport]`. |
| **PMU Overflow & Elastic Pool Scaling** | **ASYNC, interrupt-driven (`$intr`, `$intr_cycle`)** | PMU counter overflows fire `$intr` sample aggregation; `$intr_cycle` drives `$spec_predict` hit-rate profiling and elastic worker scale-down. |

```vetra
# Hyper-Async Test & Benchmark Harness with Minimal Registry/Trap Sync Gates.
# `$std::testing::harness` is the user-visible facade of the engine-internal histogram/pool objects;
# engine-only dunder tokens never appear in these bodies.
$intr:"on_pmu_bench_sample"(uint32 bench_id, uint64 cycles) -> $void {
    $std::testing::harness::record_sample_nonblocking(bench_id, cycles);
}

$intr_cycle:"harness_elastic_pool_tick"(uint64 tick_ns) -> $void {
    $std::testing::harness::reclaim_idle_workers(tick_ns);
}

$async $fn:"run_suite_hyper_async"(TestRegistry reg, uint64 seed) -> Result[SuiteReport, TestError] {
    # SYNC-GATE: freeze registry & commit deterministic schedule seed
    $var: FrozenSuite suite <- reg.freeze_and_seed(seed)?;
    # ASYNC: execute $test/$bench/$fuzz/$kat concurrently; `await` yields the final report
    $var: $handle[SuiteReport] report_fut <- suite.execute_all();
    $ret Ok(await report_fut?);
}
```

**Failure & Stability Invariants**:
1. A `$panic` or hardware exception inside one test fiber is isolated by the synchronous trap gate, preventing cross-suite corruption while preserving full register/memory diagnostics.
2. Deterministic `$test_concurrent` schedule permutations remain reproducible because `freeze_and_seed` commits the seed before any `$intr` or `$async` worker runs.

---

# 9. REFERENCE SUPPLEMENT: TEST RUNNER & BENCHMARK CONTRACTS, ASSERTION CATALOG, EDGE CASES & CROSS-LANGUAGE PARITY

> **Normative `$std::testing` & Engine Harness Contract (`ENG-API-SIG`, `GAP-ML-03`, `GAP-ML-06`)**: The `$std::testing` assertion primitives and `TestRunner` / `$bench` harness signatures below are normative and complement declarative `$test`, `$bench`, `$fuzz`, `$kat`, and `$verify` blocks. Module path: `$std::testing` (re-exports `$std::testing::{harness, clock, snapshot, mock, prop}`), imported via `$import: { $std::testing; }`.

## 9.1 Cross-Language Testing, Benchmarking & Verification Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`$test` / `$bench` / `$fuzz` / `$verify`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Unit & integration tests | CTest / Unity / Check | GoogleTest / Catch2 / doctest | `unittest` / `pytest` | `#[test]` / `cargo test` | JUnit 5 / TestNG | `$test` + `$test_concurrent` (built-in) |
| Parametrised tests | Unity `TEST_CASE` | gtest `TEST_P`, Catch2 `GENERATE` | `pytest.mark.parametrize` | `rstest`, `test-case` | `@ParameterizedTest` | `$comptime $for` generating `$test` items (Section 1.5) |
| Fixtures | Check `tcase_add_checked_fixture` | gtest fixtures | pytest fixtures / `setUp` | RAII, `ctor` | `@BeforeEach` | RAII `$drop`, `$once` statics |
| Death tests | `fork` + signal | `EXPECT_DEATH` | `pytest.raises(SystemExit)` | `#[should_panic]`, `trybuild` | `assertThrows`, `System.exit` hooks | `@should_panic`, `assert_panics`, process isolation `--isolate=process` |
| Mocking | CMock, fff | gmock, trompeloeil | `unittest.mock`, `pytest-mock` | `mockall` | Mockito | `$std::testing::mock` trait-object doubles (Section 12) |
| Micro-benchmarking | custom `rdtsc` | Google Benchmark | `timeit` / `pytest-benchmark` | `criterion` / `divan` | JMH | `$bench` (PMU IPC, cache misses, p50/p99/p99.9) |
| Coverage-guided fuzzing | libFuzzer / AFL++ | libFuzzer | Atheris | `cargo-fuzz` / `bolero` | Jazzer | `$fuzz` (built-in sanitizers + `$vmem` leak check) |
| Property testing | theft | RapidCheck | Hypothesis | proptest / quickcheck | jqwik / QuickTheory | Section 10 |
| Snapshot testing | n/a | ApprovalTests.cpp | `syrupy`, `pytest-regressions` | `insta` | ApprovalTests | Section 11 |
| Mutation testing | Mull | Mull, Dextool | `mutmut`, `cosmic-ray` | `cargo-mutants` | PIT | Section 13 |
| Formal verification | CBMC / Frama-C | CBMC | CrossHair | Kani / Prusti / Verus | JML / KeY | `$verify` (`@requires`, `@invariant`, `@ensures` via SMT) |
| Concurrency race test | TSan | TSan | n/a (no GIL equivalent; `pytest-xdist` isolation) | `loom` / TSan | JCStress | `$test_concurrent` deterministic schedule permutation |
| Coverage | gcov / llvm-cov | gcov / llvm-cov | `coverage.py` | `cargo-llvm-cov` / `tarpaulin` | JaCoCo | `vetra test --coverage` (line/branch/`$stmac` transition) |
| Not provided | N-A: `setjmp`-based test frameworks; JUnit classpath scanning; Python monkeypatching of module globals (no runtime-mutable module namespaces, use Section 12 injection) | | | | | |

## 9.2 Testing & Benchmarking API Reference & Contracts

| Symbol / Construct | Signature / Form | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :---: | :--- | :--- |
| `assert_eq` | `$fn:"assert_eq"[T: PartialEq + Debug](T left, T right, str msg = "") -> $void` | `O(1)` / `O(n)` | Thread-safe panic capture | Borrows `left`, `right`, `msg`; prints diff & traps fiber on `!=` |
| `assert_ne` | `$fn:"assert_ne"[T: PartialEq + Debug](T left, T right, str msg = "") -> $void` | `O(1)` / `O(n)` | Thread-safe panic capture | Borrows operands; traps fiber on `==` |
| `assert_true` | `$fn:"assert_true"(bool cond, str msg = "") -> $void` | `O(1)` | Thread-safe panic capture | Borrows `msg`; traps fiber on `false` |
| `assert_false` | `$fn:"assert_false"(bool cond, str msg = "") -> $void` | `O(1)` | Thread-safe panic capture | Borrows `msg`; traps fiber on `true` |
| `assert_close` | `$fn:"assert_close"[F: Float](F a, F b, F rtol = 1e-5, F atol = 1e-8, str msg = "") -> $void` | `O(1)` | Thread-safe | IEEE-754 NaN/Inf-safe; checks `|a - b| <= atol + rtol * |b|` |
| `assert_ulps` | `$fn:"assert_ulps"[F: Float](F a, F b, uint32 max_ulps = 4, str msg = "") -> $void` | `O(1)` | Thread-safe | compares total-order integer images of the bit patterns; NaN fails; `+0.0` and `-0.0` are 0 ULP apart |
| `assert_lt` / `le` / `gt` / `ge` | `$fn:"assert_lt"[T: PartialOrd + Debug](T a, T b, str msg = "") -> $void` | `O(1)` | Thread-safe | Borrows operands |
| `assert_matches` | `$fn:"assert_matches"[T: Debug](T v, $pattern p, str msg = "") -> $void` | `O(1)` | Thread-safe | `$pattern` is a compile-time `$match` pattern (guards allowed) |
| `assert_ok` / `assert_err` | `$fn:"assert_ok"[T, E: Debug](Result[T, E] r) -> T` | `O(1)` | Thread-safe | Moves the payload out (`$own`) |
| `assert_panics` | `$fn:"assert_panics"(Fn[() -> $void] f, str expected = "") -> PanicInfo` | `O(f)` | Runs `f` under a `$recover` boundary on the calling routine | Returns the captured payload |
| `assert_no_leak` | `$fn:"assert_no_leak"[R](Fn[() -> R] scope) -> R` | `O(live allocations)` | Per-test arena only | Compares allocation tables before/after; reports owners |
| `assert_eventually` | `$async $fn:"assert_eventually"(Fn[() -> bool] pred, Duration within, Duration poll = 10ms) -> $void` | `O(within / poll)` | Uses the injected clock | ASYNC; parks only the test routine |
| `$fail` | `$fail(str msg) -> !` | `O(1)` | Thread-safe panic capture | Diverging (`-> !`); immediately fails current `$test`/`$kat` fiber with source span |
| `$skip` | `$skip(str msg) -> !` | `O(1)` | Thread-safe | Diverging; marks `SKIPPED` |
| `assert_exact` | `$fn:"assert_exact"(bool cond, str msg = "") -> $void` | `O(1)` | Thread-safe panic capture | Borrows `msg`; traps fiber on `false` (alias of `assert_true`) |
| `assert_approx` | `$fn:"assert_approx"(float64 a, float64 b, float64 abs_tol, float64 rel_tol) -> $void` | `O(1)` | Thread-safe | IEEE-754 NaN-safe (NaN != NaN fails; legacy parameter order of `assert_close`) |
| `black_box` | `$fn:"black_box"[T](T val) -> T` | `O(1)` | Pure compiler fence | Prevents DCE / constant-folding in `$bench`; identity at run time |
| `fuzz_input_bytes` | `$fn:"fuzz_input_bytes"($ref FuzzCtx ctx) -> Slice[uint8]` | `O(1)` | Per-worker isolated | Borrows fuzzer-managed `$vmem` input page |
| `smt_prove` | `$fn:"smt_prove"($ref VerifyGoal goal) -> Result[ProofCert, VerifyCounterexample]` | Decidable/bounded | Stateless solver process | Returns counterexample witness on failure |
| `TestRunner::run` | `$async $fn:"run"(RunConfig cfg) -> Result[SuiteReport, TestError]` | `O(tests)` | Shards onto `$worker_pool` | owns report; ASYNC (`$handle[SuiteReport]`) |

### 9.2.1 Normative Assertion Rules & `$match` Test-Arm Semantics (`GAP-ML-03`, `GAP-ML-06`)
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
   - When an unexpected variant is matched (e.g., `Err(e) -> $fail(f"unexpected error: {e}")`), the test runner preserves the arm's source location and formatted payload `e` in both text and `--error-format=json` test reports.

```vetra
$import: { $std::testing; }

$test: "quantization_dequant_close_and_match" {
    $var: Result[float64, ModelFormatError] res <- dequantize_scalar_q8(42);
    $match (res) {
        Ok(val) => $std::testing::assert_close(val, 0.330708, 1e-4, 1e-6, "Q8 dequant drift"),
        Err(e) => $fail(f"dequantize_scalar_q8 failed unexpectedly: {e}")
    }
    $std::testing::assert_ne(42, 0, "non-zero token check");
    $std::testing::assert_false(false);
}
```

## 9.3 Edge Cases, Failure Modes & Required Behavior

1. **Test panic isolation**: A `$panic` or `assert_exact(false)` inside one `$test` fiber is trapped by `AsyncTestHarnessFSM` (`$state_atest_catastrophic_panic_trapped`), records the backtrace, frees the fiber's `$vmem` arena, and continues remaining tests.
2. **Timeout / infinite loop in `$test` or `$fuzz`**: A watchdog timer cooperatively cancels (through `CancelToken`) and then force-tears-down hung routines after the per-item budget (`--timeout`, default `60s` per test; `10s` per fuzz input; `@timeout` overrides) and marks the test failed without hanging CI. A CPU-bound loop with no safepoint is preempted by the loop-backedge safepoints the compiler inserts (compilation engine Section 12.2).
3. **Flaky `$bench` timer noise**: `$bench` runs automatic warmup iterations, rejects outliers via MAD/IQR filtering, and verifies `RDTSC` invariant-TSC / `CNTVCT_EL0` monotonicity.
4. **Dead-code elimination in `$bench`**: Values passed to `black_box(x)` are treated as opaque volatile side-effects so `-O3` never optimizes away the benchmarked kernel.
5. **SMT solver timeout in `$verify`**: Bounded unrolling emits `VerifyResult::Unknown` (treated as CI failure in `--strict-verify` mode) with the exact unverified `@invariant` line.
6. **Empty selection**: a filter matching nothing exits `0` with `W_CLI_NO_TESTS` (`4` with `--fail-if-empty`).
7. **Test mutating shared state**: detected at compile time (Section 1.7) or, for `unsafe` shared memory, by the race detector when `--sched-fuzz` is on.
8. **Assertion in a detached routine**: a failure in a routine spawned with `~>` and never awaited is attributed to the spawning test at the next scheduling point and the test fails (`ERR_TEST_DETACHED_FAILURE`); un-awaited routines still running at test end are cancelled and reported as `W_TEST_LEAKED_ROUTINE`.
9. **Non-deterministic output**: tests that print timestamps/addresses to a snapshot are rejected at snapshot comparison (Section 11.3 redactions).

## 9.4 Pure-Vetra Worked Example: `$test`, `$bench` & `$verify` Together

```vetra
$struct: $state_ring_empty {
    uint32 cap;
}

$struct: $state_ring_active {
    uint32 head;
    uint32 tail;
}

$stmac: ($name <- "test_ring_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ring_empty;
    $transition: ($from <- &$state_ring_empty, $to <- &$state_ring_active, $guard <- (pushed == true)) {
        $current_state <- &$state_ring_active;
    }
}

$test: "ring_index_wrap_exact" {
    $var: uint32 cap <- 16;
    $var: uint32 next <- (15 + 1) & (cap - 1);
    assert_exact(next == 0, "power-of-two ring wrap must land at 0");
}

$bench: ($name <- "ring_step_latency"; $measure <- ["cycles", "ipc"]) {
    $var: uint32 idx <- 0;
    $for ($var: uint32 i in 0..1024) {
        idx = black_box((idx + 1) & 15);
    }
}
```

## 9.5 Performance, Platform & Test Guidance

- **Performance notes**: Always compile `$bench` targets with `-O3` and CPU pinning (`--pin-core`); keep `$test` unit suites fast (`< 5 s` total) by gating heavy `$fuzz` and `$verify` runs behind `--suite=exhaustive`.
- **Platform notes**: x86-64 uses `RDTSC`/`RDPMC` for cycle-accurate `$bench`; ARM64 uses `CNTVCT_EL0`/`PMCCNTR_EL0`; Windows uses `QueryPerformanceCounter` when PMU ring-3 access is restricted; macOS has no user-space PMU for third-party code, so `$bench` there reports time only.
- **Test & benchmark guidance**: Run `$test_concurrent` on every `$chan_ring` / `$tc` lock-free structure; publish `--error-format=json` and `--bench-format=json` (proposed; CLI has `--json`) artifacts in CI to catch regressions automatically.

---

# 10. PROPERTY-BASED TESTING

A property test states a law over *all* inputs of a type and lets the engine search for a counterexample, then **shrink** it to a minimal one (QuickCheck, Hypothesis, proptest, jqwik). It is an ordinary `$test` whose body calls `$std::testing::prop::check`.

## 10.1 Generators (`Gen[T]`)
| Combinator | Meaning | Upstream |
| :--- | :--- | :--- |
| `any[T]()` | the type's `Arbitrary` generator (ints biased to edge values `0, 1, -1, MIN, MAX`, floats to `0, -0, 1, inf, NaN, subnormals`) | proptest `any::<T>()`, Hypothesis `from_type` |
| `range(lo, hi)` | uniform integer / float in the closed interval | `st.integers(lo, hi)`, `lo..=hi` |
| `vec_of(g, len_range)` / `map_of` / `set_of` | collections | `st.lists`, `proptest::collection::vec` |
| `one_of([g1, g2])` / `weighted([(w, g)...])` | choice | `st.one_of`, `prop_oneof!` |
| `g.map(f)` / `g.filter(p)` / `g.flat_map(f)` | transform; `filter` rejects > 90% => `ERR_TEST_PROP_FILTER_TOO_STRICT` | `st.map`, `prop_filter` |
| `recursive(base, extend, depth)` | trees/ASTs with bounded depth | `st.recursive` |
| `stateful(model, commands)` | state-machine property: random command sequences against a model, checking `model == real` after each step | proptest-state-machine, Hypothesis `RuleBasedStateMachine`, QuickCheck `quickcheck-state-machine` |

## 10.2 Execution, Shrinking & Reproducibility
- `check(cases: 256, seed: auto, max_shrink_steps: 4096, gen, $lambda(args): property)`: runs `cases` random cases (ASYNC across `--test-threads`); the seed is printed and persisted with each failure in `tests/prop/regressions/<test>.seeds`, replayed first on the next run (proptest persistence, Hypothesis example database).
- **Shrinking** is *integrated*: every generator carries its own shrinker (integers toward 0 by binary search, collections by removing chunks then shrinking elements, enums toward the first variant), as in Hypothesis/proptest, so `map`/`filter` preserve shrinkability without user code.
- Failures report the minimal case, the original case, the seed and the shrink path length.

```vetra
$import: { $std::testing::prop; }

$test: "sort_is_sorted_and_a_permutation" {
    prop::check(cases: 512, gen: prop::vec_of(prop::any[int32](), 0..=64), |Vec[int32] xs| {
        $var: Vec[int32] ys <- xs.clone();
        ys.sort();
        assert_true(ys.windows(2).all($lambda(w): w[0] <= w[1]), "sorted");
        assert_eq(multiset(&xs), multiset(&ys));                     # permutation law
        assert_eq(ys.sort_clone(), ys);                              # idempotence
    });
}

$test: "u8_add_commutes_and_wraps_consistently" {
    prop::check(gen: (prop::any[uint8](), prop::any[uint8]()), |(uint8 a, uint8 b)| {
        assert_eq(a.wrapping_add(b), b.wrapping_add(a));
        assert_eq(a.checked_add(b).is_some(), (a as uint16) + (b as uint16) <= 255);
    });
}
```

## 10.3 Execution class & limits
`prop::check` returns `$handle[PropReport]`; `await` is implicit at the end of the `$test`. A single case that exceeds `--timeout` fails the property with the offending input recorded. Deterministic seeds make every failure replayable with `vetra test <name> --seed=<n> --prop-case=<k>`.

> **PENDING CONVENTION (R2-B4-18)**: the API forms of Sections 10-13 (`$std::testing::prop::check`, `Gen[T]` combinators, `$std::testing::soft { }`, `$bench_setup { } -> S |S s| { }`, `@mock`, `@derive(Arbitrary)`, `@no_coverage`, `@no_mutate`, `$std::testing::TempDir`, `MockClock`) are defined by this document because `$std::testing` has no other specification file; the conventions only name `assert_eq/ne/true/close` and `$fail`. They follow QuickCheck/proptest/Hypothesis, Criterion `iter_batched`/JMH, gmock/`mockall`, `insta`, and `cargo-mutants`/PIT precedent. See `gaps/B4.md`.

---

# 11. SNAPSHOT / GOLDEN-FILE TESTING

## 11.1 Model
`assert_snapshot("name", value)` renders `value` with its `Debug` form (or an explicit renderer: `render::json`, `render::hex`, `render::table`) and compares against `tests/snapshots/<module>/<test>@<name>.snap`. A snapshot file has a YAML-style header (`source`, `expression`, `renderer`, `schema_version`) and the body. Missing snapshot: the test fails with `ERR_TEST_SNAPSHOT_MISSING` and writes `<file>.snap.new`. Mismatch: unified diff, fails, writes `.snap.new`.

## 11.2 Review workflow
`vetra test --snapshots=review` lists pending `.snap.new` files with diffs; `--snapshots=accept` moves them into place (a conscious, reviewable git change); `--snapshots=reject` deletes them; `--snapshots=check` (CI default) fails on any pending/new snapshot and never writes files. This mirrors `insta` (`cargo insta review`), Jest `--ci`, `pytest --snapshot-update`.

## 11.3 Redactions & determinism
Values that vary per run (timestamps, absolute paths, addresses, UUIDs, random seeds) must be redacted: `assert_snapshot("x", v, redact: [r"\d{4}-\d{2}-\d{2}T[\d:.]+Z" -> "<TS>", $std::testing::redact::addr("<ADDR>")])`; an unredacted pointer-looking value in a snapshot is `W_TEST_SNAPSHOT_NONDETERMINISTIC`. Diagnostics goldens use `--error-format=json` (compilation engine Section 15.4); binary goldens use `render::hex` with `16`-byte rows and an ASCII gutter. Image/GUI snapshots use `SSIM` thresholds from `$std::devtools` rather than byte equality.

```vetra
$test: "diagnostic_for_undeclared_symbol_golden" {
    $var: Diagnostics d <- $std::testing::compile_fragment("$fn:\"f\"() { $ret nope; }")?;
    assert_snapshot("undeclared", d.render_json(), redact: [$std::testing::redact::path("<SRC>")]);
}
```

---

# 12. TEST DOUBLES: MOCKS, STUBS, FAKES, CLOCK & ENTROPY INJECTION

Vetra has no runtime monkeypatching (modules are immutable after link, [`imports-and-exports.md`](../conventions/imports-and-exports.md)); test doubles are injected through **traits** (static or `dyn`) and constructor parameters. `$std::testing::mock` generates doubles at compile time.

## 12.1 `@mock` trait doubles
`@mock($trait: Clock)` on a `$trait` generates `MockClock` implementing it with recordable expectations:
- `expect(Method).times(n | at_least(n) | never).with(matchers...).returns(v | $lambda(args): expr)`; unmet expectations fail at `$drop` of the mock (gmock `EXPECT_CALL`, Mockito `verify`, `mockall`).
- Argument matchers: `eq(v)`, `any()`, `lt(v)`, `pred($lambda(x): ...)`, `matches(pattern)`; ordering with `in_sequence(seq)`.
- Strict vs lenient: unexpected calls panic by default (`strict`); `.lenient()` records and returns `Default`.
- Execution class: a mock method call is `COMPUTE`; an `async` trait method mock returns a ready `$handle[T]` (or a pending one controlled by the test: `pending().resolve_later()`).

```vetra
@mock
$trait: Mailer {
    $async $fn: "send"(str to, str body) -> Result[$void, MailError];
}

$test: "retry_policy_sends_exactly_three_times" {
    $var: MockMailer m <- MockMailer::new();
    m.expect(Mailer::send).with(eq("a@example.org"), any()).times(3).returns($lambda(_): Err(MailError::Timeout));
    $var: Result[$void, MailError] r <- await retry(3, $lambda: m.send("a@example.org", "hi"));
    assert_err(r);
}                                   # m.$drop(): fails the test if send was not called exactly 3 times
```

## 12.2 Stubs & fakes
A *stub* is a hand-written `$impl` with canned results; a *fake* is a simplified working implementation (in-memory `Db`, `MemFs`). `$std::testing::fakes` ships `MemFs` (for `$std::fs`), `FakeNet` (loopback with latency/loss injection), `FakeRng`, `FakeEnv` and `FakeProc`.

## 12.3 Clock & entropy injection
`$std::testing::clock::MockClock` implements the `$std::time::Clock` trait: `now()`, `advance(d)` (ASYNC: completes after due timers have fired, in `(deadline, creation-order)` order), `set(t)`. Library code takes `$ref dyn Clock`; production passes `SystemClock`. `$std::testing::rng::SeededRng(seed)` replaces the OS CSPRNG for deterministic tests (never for production crypto; see [`security-and-cryptography.md`](security-and-cryptography.md) Section 5 on KAT-only RNG injection).

```vetra
$test: "token_expires_after_ttl" {
    $var: MockClock clk <- MockClock::at(Instant::from_unix(1_700_000_000));
    $var: Cache c <- Cache::new(&clk, ttl <- 60s);
    c.put("k", 1);
    await clk.advance(59s);  assert_eq(c.get("k"), Some(1));
    await clk.advance(2s);   assert_eq(c.get("k"), None);
}
```

---

# 13. COVERAGE AND MUTATION TESTING

## 13.1 Coverage
`vetra test --coverage[=line|branch|stmac|all]` instruments VIR (counter increments in a per-worker `$tier0_cache`-resident table, merged at exit): **line**, **branch** (each `$if`/`$match` arm/short-circuit operand), **`$stmac`-transition**, and **region** coverage (rustc `-C instrument-coverage` style, source ranges rather than lines). Formats `--coverage-format=lcov|cobertura|json|html|sarif`; thresholds `--coverage-min=line:90,branch:80` exit `4` below the floor. Source-based (mapping from VIR counters to source spans), not debugger-based; unreachable code removed by the optimiser still counts as uncovered because instrumentation runs before DCE (compilation engine Section 4.1). Instrumented builds disable `-O2` inlining across `@no_coverage` boundaries (`@no_coverage` excludes an item, like `# pragma: no cover`, `#[coverage(off)]`, `LCOV_EXCL`).

## 13.2 Mutation testing
`vetra test --mutate` applies small semantic mutations to the code under test and checks that at least one test fails ("kills" the mutant). Operators: relational (`<`->`<=`, `==`->`!=`), arithmetic (`+`<->`-`, `*`<->`/`), boolean (`&&`<->`||`, negate guard), constant (`n`->`n+1`, `0`->`1`), statement deletion, `$ret` value replacement (`Default`), `$match` arm removal, bound off-by-one. Mutants are generated on VIR with a source map back to spans, run in parallel shards (each mutant executes only tests whose coverage includes the mutated line, from the coverage map), and reported as *mutation score* = killed / (total - equivalent-suspected - timeouts counted as killed). Equivalent mutants cannot be decided in general: the report lists survivors for review; `@no_mutate` excludes an item. Output formats: `json`, `html`, `stryker` (mutation-testing-report-schema). Execution class: ASYNC; wall-clock cost `O(mutants * affected tests)`, so `--mutate --since=<git-ref>` restricts to changed lines (PIT `scmMutationCoverage`, `cargo-mutants --in-diff`).

## 13.3 Coverage Merge and Mutation Gate: Worked Example

Each test worker owns a private counter table (`$tier0_cache`, no sharing, no atomics on the hot path); at worker exit the tables are summed into one `.vcov` per codegen unit by a single reducer routine (`ASYNC`; the final report write is the only strict-durability fence). Branch coverage merges by adding counters of identical `(unit_hash, region_id)`; a region whose unit hash changed between runs is dropped from the merge with a warning so stale counters never inflate coverage.

```vetra
$fn:"clamp_percent"(i32 v) -> i32 {
    $if (v < 0) { $ret 0; }
    $if (v > 100) { $ret 100; }
    $ret v;
}

$test: "clamp_percent_edges" {
    assert_eq(clamp_percent(-1), 0);
    assert_eq(clamp_percent(0), 0);
    assert_eq(clamp_percent(100), 100);
    assert_eq(clamp_percent(101), 100);
}
```

Running `vetra test --coverage=branch --coverage-min=branch:100` over the module above covers every branch arm (`v < 0` taken and not taken, `v > 100` taken and not taken). Under `vetra test --mutate` the relational mutants `v < 0` -> `v <= 0` and `v > 100` -> `v >= 100` are both killed by the boundary inputs `0` and `100`; deleting the `-1` assertion would let the first mutant survive and the mutation score drops below 1.0 because the survivor list then contains that mutant, which is exactly the review signal the survivor list exists to give.

| Report field | Meaning | Gate flag | Exit code |
| :--- | :--- | :--- | :--- |
| `line_pct`, `branch_pct`, `stmac_pct`, `region_pct` | covered / total for each kind | `--coverage-min=line:90,branch:80` | `4` below floor |
| `mutation_score` | killed / (total - equivalent-suspected) | `--mutation-min=0.8` (see PENDING note) | `4` below floor |
| `survivors[]` | span, operator, original, mutant | none (informational) | n/a |

> **PENDING CONVENTION (R2-B4-20)**: `--mutation-min` is a proposed CLI flag mirroring `--coverage-min`; the CLI document does not list it yet.

| `timeouts` | mutants whose run exceeded `3x` baseline test time, counted as killed | none | n/a |

---

# 14. TEST-TIME SANITIZERS & INSTRUMENTATION

Selected with `--sanitize=<list>` (build, [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)) / `--sanitizer` (fuzz). Each sanitizer is a VIR instrumentation pass plus a runtime library in `$std::testing::sanitize`; none is combinable with `address`+`thread` (rejected by the CLI, `ERR_CLI_BAD_CODEGEN_OPTION`).

| Sanitizer | Detects | Mechanism | Overhead | Upstream |
| :--- | :--- | :--- | :--- | :--- |
| `address` | OOB (heap/stack/global), use-after-free, double free, use-after-scope | shadow memory (1 byte per 8), redzones around `$vmem` slab objects, quarantine on free | `~2x` time, `~2-3x` memory | ASan |
| `undefined` | signed overflow (when overflow-checks off), shift count, misaligned access, invalid enum/bool, null deref, `$unreachable` reached | inline checks, diagnostic `E1000`-range runtime form | `~1.2x` | UBSan |
| `thread` | data races via happens-before (vector clocks over routines, not OS threads) | shadow cells per 8 bytes, per-routine clocks, edges from atomics/channels/locks/`$steal` | `~5-15x` | TSan, Go race detector |
| `memory` | reads of uninitialised memory | shadow bits + origin tracking | `~3x` | MSan |
| `leak` | unreachable live `$vmem` allocations at exit | root scan of stacks/globals | exit-time only | LSan, Valgrind memcheck |
| `vmem` | `$vmem` tier/ownership violations (`E8301`-`E8317`: tier mismatch, borrowed-after-free across tiers, allocated-space violation `E8316`) | page-table + tag checks, ECC fault injection | `~1.3x` | (Vetra) |
| `cfi` | indirect-call/`dyn Trait` vtable misuse | type-id check at call sites | `~1.05x` | LLVM CFI |
| `shadow-stack` | return-address overwrite | CET (`INCSSP`/`RSTORSSP`) on x86-64, PAC/BTI on AArch64 | `~1%` | CET, `-mbranch-protection=standard` |
| `hwaddress` / `memtag` | tag-based memory errors | AArch64 TBI/MTE | `~1.1x` / `~1.05x` | HWASan, MTE |

Reports are structured diagnostics (`--error-format=json`) with the sanitizer id, access kind, size, the `$vmem` tier of the address, allocation and free stack traces. A sanitizer report is a test failure (exit `4`) except `vmem` ECC traps in a test process, which exit `5`.

---

# 15. REPORTS, OUTPUT FORMATS & CI INTEGRATION

| Format | Flag | Content | Consumers |
| :--- | :--- | :--- | :--- |
| human | default | colourised progress line per test, failure details, summary `N passed; M failed; K ignored; T s` | terminals |
| JSON Lines | `--message-format=json` / `--json` | one event object per line: `suite_started`, `test_started`, `test_ok`, `test_failed{message, span, stdout}`, `test_ignored`, `bench_sample`, `suite_finished` (cargo `--format json`) | IDEs, dashboards |
| JUnit XML | `--junit=<path>` | `<testsuite>/<testcase>` with `time`, `failure`, `skipped`, `system-out` | Jenkins, GitLab, GitHub Actions |
| TAP 13/14 | `--tap` | `ok 1 - name` lines | Perl `prove`, TAP consumers |
| SARIF 2.1.0 | `--sarif` | failed assertions as results with source locations | GitHub code scanning |
| LCOV / Cobertura | `--coverage-format` | coverage (Section 13) | Codecov, Coveralls, SonarQube |
| Benchmarks | `--bench-format=json|csv|github-benchmark` | Section 2.4 | `github-action-benchmark`, Bencher |

CI contract: exit codes `0` all passed, `4` any failure/timeout/regression/sanitizer finding, `5` `$vmem`/ECC/`PWR_FAIL` trap, `10` fuzz artifact written, `1` compile error (CLI Section 1.2); `--fail-fast` stops scheduling after the first failure; `--shard=<i>/<n>` deterministically partitions the registry by test-id hash for matrix builds (gtest `GTEST_SHARD_INDEX`, `pytest-split`, Bazel `TEST_SHARD_INDEX`).

---

# 16. DETERMINISM, FLAKINESS AND QUARANTINE POLICY

> **PENDING CONVENTION (R2-B4-15)**: the CLI document defines the flag set of `vetra test|bench|fuzz` (Section 3.4 there). This document additionally uses the following flags, which are *proposed*, not yet defined: `--filter-tag`, `--suite=exhaustive`, `--isolate=process`, `--shard=<i>/<n>`, `--repeat`, `--stress`, `--allow-flaky`, `--hermetic`, `--tap`, `--snapshots=review|accept|reject|check`, `--mutate`/`--since`, `--coverage-min`, `--replay-schedule`, `--prop-case`, `--verify-timeout`/`--verify-mem-mb`/`--strict-verify`, `--reject-outliers`, `--bench-format`, `--pin-core`, `--jit-warmup`, `--detect-leaks`/`--rss-limit-mb`/`--auto-dict`/`--replay` (fuzz). Each follows upstream precedent (pytest, cargo test, Bazel, libFuzzer) and is listed in `gaps/B4.md`.

1. **Reproducibility key**: every run prints `seed`, `--test-threads`, target triple, `-O` level; `vetra test --seed=<s> --test-threads=1` reproduces ordering-dependent failures.
2. **Detection**: `--repeat=<n>` reruns each test `n` times; `--stress` reruns until first failure or `--max-time`; `--sched-fuzz` perturbs interleavings (Section 6.1); a test that both passes and fails in one campaign is `FLAKY`.
3. **Retry is opt-in** (`@flaky(retries)`); retried passes are reported `FLAKY` and counted in the summary, never silently green.
4. **Quarantine**: `tests/quarantine.yml` lists ids with an owner and an expiry date; quarantined tests run but never fail the gate until expiry, after which they fail the build (`ERR_TEST_QUARANTINE_EXPIRED`), forcing repair or deletion.
5. **Hermeticity checks**: `--hermetic` denies network and wall-clock access (capabilities not granted to the test routine), flagging tests that silently depend on them.

---

# 17. ERROR BAND `TestError` (`E9202..E9219`)

> **Registry**: §8.12 allocates `TestError` `E9202..E9219` and `CompileError` `E9220..E9229` inside the toolchain band `E9200`-`E9299`. `E9201` = `ERR_TEST_INVALID_TOLERANCE` is a registry-reserved *legacy numeric* code (emitted by `assert_close`, Section 9.2.1) and stays outside the enum; `TestError` uses 18 codes, 15 variants used. See `gaps/B4.md`.

```vetra
@error_band("E9202..E9219")
$enum: TestError : uint16 {
    ERR_TEST_TIMEOUT = 9202,                     # per-item wall-clock budget exceeded (exit 4)
    ERR_TEST_DUPLICATE_NAME = 9203,              # two items with the same module-qualified id (compile time)
    ERR_TEST_SHARED_STATE = 9204,                # non-isolated mutable global touched (Section 1.7)
    ERR_TEST_DATA_RACE = 9205,                   # race found by $test_concurrent / TSan-class detector
    ERR_TEST_DEADLOCK = 9206,                    # no runnable routine, no pending timer
    ERR_TEST_LIVELOCK = 9207,                    # step watchdog exceeded under controlled scheduler
    ERR_TEST_DETACHED_FAILURE = 9208,            # failure in un-awaited routine
    ERR_TEST_VERIFY_REFUTED = 9209,              # $verify counterexample found
    ERR_TEST_VERIFY_UNKNOWN = 9210,              # solver unknown/timeout under --strict-verify
    ERR_TEST_SNAPSHOT_MISSING = 9211,            # no stored snapshot (CI mode)
    ERR_TEST_SNAPSHOT_MISMATCH = 9212,           # stored snapshot differs
    ERR_TEST_PROP_FILTER_TOO_STRICT = 9213,      # generator rejects > 90% of candidates
    ERR_TEST_QUARANTINE_EXPIRED = 9214,          # quarantine entry past its expiry
    ERR_TEST_MOCK_UNMET = 9215,                  # mock expectation count not satisfied at drop
    ERR_TEST_VECTOR_FILE = 9216                  # $kat vectors unreadable (see also E8600-range file diagnostics)
}
```

`E9201` (legacy numeric, outside the enum) is the only code of this family that other documents reference by number today; every enum variant is new in round 2 and is listed in the worker report.

---

# 18. MIGRATION TABLE: C / C++ / JAVA / PYTHON / RUST -> VETRA

| Source construct | Source language | Vetra |
| :--- | :--- | :--- |
| `TEST(Suite, Name) { ASSERT_EQ(a, b); }` | C++ gtest | `$test: "name" { assert_eq(a, b); }` |
| `TEST_P` / `INSTANTIATE_TEST_SUITE_P` | gtest | `$comptime $for` generating `$test` items (Section 1.5) |
| `EXPECT_*` (non-fatal) | gtest | `$std::testing::soft { ... }` |
| `ASSERT_NEAR(a, b, eps)` | gtest | `assert_close(a, b, 0.0, eps)` |
| `EXPECT_DEATH(stmt, regex)` | gtest | `assert_panics_with($lambda: stmt, "text")` or `@should_panic` |
| `TEST_CASE(..., "[tag]")` / `SECTION` | Catch2 | `$test` + `@tags`; sections as separate tests sharing a `$once` fixture |
| `@Test @Timeout @ParameterizedTest @Disabled` | JUnit 5 | `$test`, `@timeout`, `$comptime $for`, `@ignore` |
| `assertAll(...)` | JUnit | `$std::testing::soft` |
| `@BeforeEach/@AfterEach` | JUnit | RAII local fixtures (Section 1.5) |
| `Mockito.mock/when/verify` | Java | `@mock` + `expect(...).times(n)` |
| `def test_x(): assert a == b` | pytest | `$test: "x" { assert_eq(a, b); }` |
| `pytest.raises(E)` | pytest | `assert_panics` / `assert_err` |
| `@pytest.fixture(scope=...)` | pytest | local RAII / `$once` static |
| `@pytest.mark.parametrize` | pytest | `$comptime $for` |
| `tmp_path`, `monkeypatch`, `capsys` | pytest | `TempDir`, trait injection (Section 12), `$std::testing::capture_stdout()` |
| `hypothesis.given(st.integers())` | Hypothesis | `prop::check(gen: prop::any[int64](), ...)` |
| `#[test] fn t() -> Result<(), E>` | Rust | `$test` with `?` (Section 1.1.1) |
| `#[should_panic(expected = "..")]` | Rust | `@should_panic(expected: "..")` |
| `#[bench]` / `criterion_group!` | Rust | `$bench` (Section 2) |
| `proptest!` / `quickcheck!` | Rust | Section 10 |
| `cargo insta` | Rust | Section 11 |
| `cargo fuzz run t` | Rust | `vetra fuzz t` |
| `loom::model(|| ...)` | Rust | `$test_concurrent` |
| `kani::proof` / `#[requires]` | Rust (Kani/Prusti) | `$verify` / `@requires` |
| `__builtin_expect`-free microbench via `rdtsc` | C | `$bench` + `black_box` |

---

# 19. UPSTREAM COVERAGE SUMMARY

The per-item triage of upstream test facilities (gtest/gmock, Catch2, doctest, Unity, CTest; JUnit 5, TestNG, AssertJ, Mockito, JMH, jqwik, PIT, JaCoCo; unittest, pytest, hypothesis, coverage.py, mutmut, `timeit`; libtest, criterion, proptest, insta, cargo-fuzz, loom, Kani, cargo-mutants, llvm-cov; libFuzzer, AFL++, Honggfuzz, Jazzer, Atheris; ASan/UBSan/TSan/MSan/LSan/CFI/MTE; Z3, CVC5, CBMC, Frama-C) is recorded in the coverage ledger `ledgers/engines__testing-and-benchmarking.md` of the round-2 working set. Items without a Vetra counterpart: gtest global environments (replaced by `$once`), `setjmp/longjmp`-based frameworks, JUnit reflection discovery, Python import-hook assertion rewriting (replaced by compile-time span capture in assertions), JMH forked-JVM warmup (no JIT warmup: the AOT/JIT tiers of Vetra are measured with `--jit-warmup` only for JIT-compiled `$translate` bridges).

## 19.1 Upstream Facility Families and Vetra Mapping (summary)

| Upstream family | Representative tools | Vetra counterpart | Section |
| :--- | :--- | :--- | :--- |
| Unit frameworks | gtest, Catch2, JUnit 5, unittest, pytest, libtest | `$test` + `assert_*`, `@ignore` / `@should_panic` / `@timeout` / `@tags` | 1 |
| Mocking | gmock, Mockito, `unittest.mock`, mockall | test doubles, clock and entropy injection | 12 |
| Property / fuzz | proptest, Hypothesis, jqwik, libFuzzer, AFL++, cargo-fuzz | `Gen[T]` + shrinking, `$fuzz` | 10, 14 |
| Benchmarks | Criterion, JMH, `timeit`, Google Benchmark | `$bench` + `black_box`, `$measure` | 6.2 |
| Coverage / mutation | llvm-cov, JaCoCo, coverage.py, PIT, cargo-mutants, mutmut | `--coverage`, `--mutate` | 13 |
| Sanitizers | ASan, UBSan, TSan, MSan, LSan | `--sanitize=...` test profile | 14 |
| Formal | Z3, CVC5, CBMC, Frama-C, Kani | `$verify`, `@requires` | 4, 6.3 |
| Concurrency | loom, Java Pathfinder, TSan schedules | `$test_concurrent` | 6.1 |

---

# 20. CROSS-LINKS AND `$export`
[`compilation-engine.md`](compilation-engine.md) · [`debug-engine.md`](debug-engine.md) · [`execution-engine.md`](execution-engine.md) · [`security-and-cryptography.md`](security-and-cryptography.md) · [`translational-engine.md`](translational-engine.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) · [`../conventions/directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) · [`../conventions/state-machines.md`](../conventions/state-machines.md) · [`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md)

See also: the library tier of this engine (fixtures with scopes, `@cases`, `--select`, scheduling and determinism rules, property-testing health checks and stateful models, spies and `@seam` patching, inline snapshots, fakes, coverage contexts, mutation scheduling, doctest directives, reporting event model) is [`../std/core/std-testing-library.md`](../std/core/std-testing-library.md); in-source debugging helpers are [`../std/core/std-debug-library.md`](../std/core/std-debug-library.md).

```vetra
$export: {
    assert_eq, assert_ne, assert_true, assert_false, assert_close, assert_ulps, assert_exact,
    assert_approx, assert_lt, assert_le, assert_gt, assert_ge, assert_matches, assert_ok, assert_err,
    assert_panics, assert_no_leak, assert_eventually, black_box, soft,
    TestRunner, RunConfig, SuiteReport, TestError, MockClock, TempDir
}
```
