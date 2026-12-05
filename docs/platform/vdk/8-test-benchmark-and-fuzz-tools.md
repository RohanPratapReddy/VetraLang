# VDK: TEST, BENCHMARK, FUZZ & VERIFICATION TOOLS (`vetra test`, `bench`, `fuzz`, `$test`, `$bench`, `$fuzz`, `$verify`)

- **NOTE**: This file describes the testing tools of the VDK as a product: the runner commands, the item kinds a program declares, discovery and isolation, assertions, benchmarking statistics and the regression gate, fuzzing, property and snapshot testing, test doubles, coverage and mutation testing, formal verification, report formats and the CI contract. The normative documents are [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) ("the testing document") and Section 3.4 of [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) (flags and exit statuses). This file **cross-references them and does not redefine** them; it adds the kit view, what exists under `vetra/tests`, and the JDK mapping. How the VDK's own components are tested is [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 6.
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/`; **DOCUMENTED** = specified in the testing or CLI documents, not built (`vetra/cli/src/cmd_test_bench.vtra` and `vetra/engines/testing_bench/` do not exist; `$test`, `$bench`, `$fuzz` need language rungs the bootstrap compiler lacks); **PLATFORM** = defined by this set; **PENDING CONVENTION** = a proposal marked by the testing document (`R2-B4-nn`) or this set (`R6-VDK-nn`).
- **NOTE (rules)**: examples are Vetra in `vetra` fences with `$xxx` syntax; item kinds are `$test`, `$bench`, `$fuzz`, `$kat`, `$test_concurrent`, `$verify`.
- **NOTE (JDK mapping)**: `vetra test` to JUnit plus Surefire; `vetra bench` to JMH; `vetra fuzz` to Jazzer; `$verify` to OpenJML or KeY; coverage to JaCoCo; mutation to PIT; snapshots to Approvals; mocks to Mockito.

## Table of Contents

1. [Tool Overview and Item Kinds](#1-tool-overview-and-item-kinds)
2. [`vetra test`](#2-vetra-test)
3. [Test Items, Attributes and Fixtures](#3-test-items-attributes-and-fixtures)
4. [Assertions](#4-assertions)
5. [Discovery, Selection and Isolation](#5-discovery-selection-and-isolation)
6. [Doctests](#6-doctests)
7. [`vetra bench`](#7-vetra-bench)
8. [`vetra fuzz`](#8-vetra-fuzz)
9. [Property, Snapshot and Double-Based Testing](#9-property-snapshot-and-double-based-testing)
10. [Coverage and Mutation Testing](#10-coverage-and-mutation-testing)
11. [Concurrency and State-Machine Testing](#11-concurrency-and-state-machine-testing)
12. [Formal Verification (`$verify`)](#12-formal-verification-verify)
13. [Sanitizers in Tests](#13-sanitizers-in-tests)
14. [Reports, Output Formats and CI](#14-reports-output-formats-and-ci)
15. [Determinism, Flakiness and Quarantine](#15-determinism-flakiness-and-quarantine)
16. [`TestError` and Related Codes](#16-testerror-and-related-codes)
17. [What Exists Under `vetra/tests`](#17-what-exists-under-vetratests)
18. [The Test Harness Pattern of the Repository](#18-the-test-harness-pattern-of-the-repository)
19. [Conflicts, Gaps and Pending Conventions](#19-conflicts-gaps-and-pending-conventions)
20. [Cross-Links](#20-cross-links)

---

# 1. Tool Overview and Item Kinds

| Item or tool | Declares or runs | Command | Status |
| :--- | :--- | :--- | :-: |
| `$test: "name" { ... }` | unit and integration tests | `vetra test` | DOCUMENTED |
| `$test_concurrent: "name"(permutations: N, seed: S) { ... }` | deterministic schedule exploration | `vetra test --sched-fuzz` | DOCUMENTED |
| `$bench: "name"(iterations: N, warmup: W) { ... }` | micro-benchmarks | `vetra bench` | DOCUMENTED |
| `$fuzz: "name"(input) { ... }` | coverage-guided fuzz targets | `vetra fuzz <target_fn>` | DOCUMENTED |
| `$kat` | known-answer vectors | `vetra test` | DOCUMENTED (`ERR_TEST_VECTOR_FILE`) |
| `$verify: "name" { ... }` | formal proof obligations (SMT) | `vetra check --verify` and `vetra test` | DOCUMENTED; `vetra verify --check-cert` named in the testing document and absent from the CLI documents |
| doctests | ` ```vetra ` fences in docstrings | `vetra test --doc`, `vetra doc --test` | DOCUMENTED |
| property tests, snapshots, mocks | library facilities of `$std::testing` | `vetra test` | DOCUMENTED (API forms are proposals, `R2-B4-18`) |
| repository shell harness | `sh vetra/tests/<suite>/run.sh` | | IMPLEMENTED (Sections 17 and 18) |

Tests are *items*: discovered at compile time (never by runtime reflection), registered in the frozen test registry (`tests.registry`, content-addressed, part of the build cache) and compiled out of every non-`test` profile.

---

# 2. `vetra test`

```text
vetra test [filter] [--all] [--vmem-ecc-inject] [--ckpt-roundtrip] [--coverage] [--sarif]
           [--list] [--exact] [--skip=<filter>...] [--ignored|--include-ignored] [--shuffle [--seed=<u64>]]
           [--test-threads=<n>] [--timeout=<dur>] [--fail-fast|--no-fail-fast] [--nocapture]
           [--junit=<path>] [--sched-fuzz] [--deadlock-check] [--fail-if-empty] [--doc] [--package=<m>...]
```

| Flag | Default | Semantics |
| :--- | :--- | :--- |
| `filter` | all `$test` | substring of the test path `module::name`; `--exact` requires equality |
| `--list` | off | print discovered `$test`, `$bench`, `$fuzz` ids, run nothing |
| `--ignored`, `--include-ignored` | off | run only, or also, ignored tests |
| `--shuffle`, `--seed` | off, random | deterministic schedule permutation of test order; the seed is always printed |
| `--test-threads` | `auto`, each test having its own working folder (owner decision of 2026-12-04, second step); `1` with `--shared-folder` | concurrent `$routine` test workers; `1` forces serial. `vtest` as built runs that many tests of one file at once, each in a program of its own |
| `--timeout` | `60s` per test | cooperative cancellation through `CancelToken`, then forced teardown; a timeout is a failure (`4`) |
| `--vmem-ecc-inject` | off | inject single-bit and double-bit ECC faults into `$vmem` pages (`E8312`) to exercise scrubbers |
| `--ckpt-roundtrip` | off | save and restore a checkpoint after every `$stmac` transition and compare state (`E8314`) |
| `--sched-fuzz` | off | the deterministic schedule-permutation race detector |
| `--deadlock-check` | off | monitor `$chan` queues and lock graphs for stall cycles |
| `--coverage` | off | line, branch and `$stmac`-transition coverage; `--coverage-format` selects `lcov`, `cobertura`, `sarif` |
| `--junit` | none | JUnit XML |
| `--fail-if-empty` | off | no tests matched is `4` instead of `0` plus `W_CLI_NO_TESTS` |
| `--doc` | off | doctests, reported under the synthetic module `doc::<item>` |

Exit: `0` all passed; `4` any failure or timeout; `5` `$vmem`, ECC or `PWR_FAIL` trap inside a test process; `1` compile error; `0` with `W_CLI_NO_TESTS` when nothing matched. Not in the CLI document but used by the testing document (proposals `R2-B4-15`): `--filter-tag`, `--suite=exhaustive`, `--isolate=process`, `--shard=<i>/<n>`, `--repeat`, `--stress`, `--hermetic`, `--snapshots=review|accept|reject|check`, `--replay-schedule=<hex>`, `--tap`, `--bench-format`.

Execution: a test body runs on its own `$routine` with its own `$vmem` arena; it may suspend (`await`, `$yield`); the runner does not hold an OS thread while a test is parked.

---

# 3. Test Items, Attributes and Fixtures

## 3.1 Declaration

```vetra
$test: "matrix_vector_dot_product" {
    $var: Arr[float32:4] a <- [1.0, 2.0, 3.0, 4.0];
    $var: Arr[float32:4] b <- [2.0, 0.5, 1.0, -1.0];
    $var: float32 result <- dot_product(a, b);
    assert_close(result, 2.0, 1e-4, 0.0, "dot(a, b)");
}
```

A test has no parameters and no return value; failure is an assertion, `$fail`, a `$panic`, or an `Err` propagated with `?` out of the body (a body containing `?` is implicitly `Result[$void, E]`; the error chain is printed).

## 3.2 Attributes

| Attribute | Applies to | Effect |
| :--- | :--- | :--- |
| `@ignore("reason")` | all item kinds | skipped unless `--ignored`; the reason is printed |
| `@should_panic(expected: "substr")` | `$test` | passes only if the body panics with the text |
| `@timeout(5s)` | all | per-item budget; timeout is `ERR_TEST_TIMEOUT` (exit `4`) |
| `@tags("slow", "net")` | all | selection with `--filter-tag` |
| `@serial("group")` | `$test` | tests sharing a group never run concurrently |
| `@skip_if(cond)` | `$test` | `$comptime` condition over `--cfg` keys; false tests are not registered |
| `@flaky(retries: 2)` | `$test` | rerun on failure; a pass after a failure is reported `FLAKY` and exits `0` only with `--allow-flaky` |

The attributes are **PENDING CONVENTION (R2-B4-01)**: the conventions define the item keywords but not these attributes; the CLI document names an "ignore attribute defined in the testing doc".

## 3.3 Fixtures and lifecycle

Setup and teardown follow the testing document Section 1.5 (scoped fixtures, `$drop` for teardown, per-test arenas). Integration tests live in `tests/` of a package and see only its `$export` surface; unit tests sit beside the code and see private items.

---

# 4. Assertions

The `$std::testing` catalog (testing document Section 1.3). All assertions are `COMPUTE`, evaluate operands exactly once, trap only the isolated test fiber, collect all diagnostics before unwinding, and evaluate `msg` lazily.

| Assertion | Passes when |
| :--- | :--- |
| `assert_true`, `assert_false` | the condition holds or not; report shows evaluated sub-expressions |
| `assert_eq`, `assert_ne` | `PartialEq`; slices and strings print a unified diff with the first differing index |
| `assert_close(a, b, rtol, atol)` | `abs(a-b) <= atol + rtol*abs(b)`; invalid tolerance is `E9201` (`ERR_TEST_INVALID_TOLERANCE`, legacy numeric code outside the enum) |
| `assert_ulps(a, b, max_ulps)` | distance in representable floats within the bound |
| `assert_exact` | alias of `assert_true` for bitwise idioms |
| `assert_lt`, `assert_le`, `assert_gt`, `assert_ge` | ordering |
| `assert_matches(v, pattern)` | `$match` pattern with optional guard |
| `assert_ok`, `assert_err` | `Result` variant; returns the payload |
| `assert_panics`, `assert_panics_with` | the closure panics (optionally with text); the panic is recovered |
| `assert_contains`, `assert_empty`, `assert_len` | collection predicates |
| `assert_str_eq_ignore_ws` | equal after collapsing ASCII whitespace |
| `assert_snapshot(name, v)` | rendering equals the stored snapshot |
| `assert_no_leak(scope)` | the `$vmem` live-allocation delta over the scope is zero |
| `assert_eventually(pred, within)` | the predicate holds before the deadline (`ASYNC`) |
| `$fail(msg)`, `$skip(msg)` | diverge; the latter marks the test `SKIPPED` |

Soft assertions: `$std::testing::soft { ... }` evaluates all assertions of the block and fails once with the list.

---

# 5. Discovery, Selection and Isolation

| Topic | Rule |
| :--- | :--- |
| id | `<module path>::<name>`; duplicates inside a module are `ERR_TEST_DUPLICATE_NAME` (compile error); parameterized items append their `$comptime` parameters |
| order | declaration order unless `--shuffle` (deterministic from `--seed`) |
| selection | positional filter (substring), `--exact`, `--skip`, `--filter-tag` |

Isolation model (testing document Section 1.7):

| Resource | Isolation |
| :--- | :--- |
| control flow | per-test `$routine`; panic or trap unwinds only that routine (`$recover` boundary) |
| heap and `$vmem` | per-test arena freed in bulk when the test ends; end-of-test leak check compares live-allocation tables |
| global mutable state | `$static` mutable items are test-local copies unless declared `$shared_test_state`; violation is `ERR_TEST_SHARED_STATE` |
| environment variables, cwd | snapshotted at test start and restored; `vtest` as built starts every test in a new empty working folder, removed after it, its program standing in another folder of its own, with only `VETRA_TEST_SOURCE_FOLDER`, `VETRA_TEST_START_FOLDER` and `TMPDIR` in its environment (`--shared-folder` runs in the starting folder) |
| clock and entropy | injectable; every `$test_concurrent` and `--sched-fuzz` run uses virtual time |
| processes and ports | `@serial(group)`; ports bind to `:0` (`$std::testing::free_port()`) |
| failure propagation | a test failure never aborts the runner; exit is the numerically smallest class |

---

# 6. Doctests

`vetra test --doc` and `vetra doc --test` compile and run every ` ```vetra ` fence of a docstring (first statement `'''` or `"""`; `$keep_docs` is required to keep docs in `$release` binaries). `vetra doc --test` failures exit `11`; `vetra test --doc` failures are test failures (`4`). The repository applies the same rule to its own documentation with a shell-and-awk census (`tests/tools/doc_examples.sh`, 3,354 blocks classified for plan 7, see [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) Section 11).

---

# 7. `vetra bench`

```text
vetra bench [filter] [--warmup=10] [--iters=1000] [--big-o] [--baseline=main]
            [--save-baseline=<name>] [--compare=<name>] [--noise-threshold=<pct>] [--json] [--pmu=<events>] [--no-run]
```

## 7.1 Items

```vetra
$bench: "sort_1k_random_u64"(samples: 200, iterations: 1) {
    $bench_setup { $ret random_vec_u64(1024, seed <- 0xC0FFEE); } -> Vec[uint64]
    |Vec[uint64] v| {
        v.sort_unstable();
        black_box(v);
    }
}
```

Parameters: `iterations` (CLI `--iters`, default `1000`), `warmup` (`--warmup`, default `10`), `samples` (default `100`), `batch`, `bytes_per_iter` (reports `GB/s`), `elems_per_iter` (`Melem/s`). Setup is excluded from timing. Timing uses the hardware timestamp counter (`RDTSC` with an invariant-TSC check on x86-64, `CNTVCT_EL0` on ARM64) and the PMU. Execution class `COMPUTE` on a pinned worker; the timer read, PMU arm and sample commit are the only gate.

## 7.2 Statistics

| Step | Rule |
| :--- | :--- |
| warm-up | until the coefficient of variation of three consecutive batches is under 2% or `warmup` elapses, whichever is later |
| sampling | `samples` independent samples of `iterations` each; the statistic is mean time per iteration |
| outliers | Tukey fences (mild outside 1.5 IQR, severe outside 3 IQR); counts reported; MAD-based exclusion with `--reject-outliers` |
| intervals | bootstrap (10,000 resamples) 95% confidence interval of median and mean |
| change detection | two-sided Mann-Whitney U at `p < 0.01` **and** a relative change above `--noise-threshold` (default `5%`); both must hold |
| environment capture | CPU model, microcode, governor, SMT state, `$vmem` tier of buffers, `--target`/`--mcpu`, `vetrac` version, `-O` level; a cross-environment comparison prints `W_BENCH_ENV_MISMATCH` |
| histograms | HDR histogram with 3 significant digits: p50, p90, p99, p99.9, maximum |
| PMU | neutral event names mapped per ISA (`cycles`, `instructions`, `ipc`, `branch_misses`, `l1d_misses`, `llc_misses`, `stall_frontend`, `stall_backend`, `dtlb_misses`); without a PMU the runner degrades to timestamp-only and prints `W_BENCH_NO_PMU`, never silent zeros |

## 7.3 Regression gate

`--save-baseline=main` writes `target/bench/main/<id>.json` (raw samples and environment); `--compare=main` applies the change rule; a regression exits `4`. Formats: human, JSON, CSV, `github-benchmark`. `--big-o` fits the scaling class over size tables generated by `$comptime $for`.

---

# 8. `vetra fuzz`

```text
vetra fuzz <target_fn> [--max-time=60s] [--seed=42] [--corpus=./corpus]
           [--runs=<n>] [--jobs=<n>] [--dict=<file>] [--max-len=<bytes>] [--minimize=<artifact>] [--cmin]
           [--sanitizer=none|address|memory|thread|vmem-ecc] [--artifact-dir=<dir>]
```

| Topic | Rule |
| :--- | :--- |
| instrumentation | edge coverage with counter buckets `1,2,3,4-7,8-15,16-31,32-127,128+`; compare operands fed to the mutator |
| oracles | `$panic`; a sanitizer report; a failed assertion; `--timeout` per input (default `10s`); `--rss-limit-mb`; `$vmem` leak at the end of an input (`--detect-leaks`) |
| corpus | directory of inputs named by SHA-256; new coverage-adding inputs appended; `--cmin` minimizes (libFuzzer `-merge`, AFL `afl-cmin`) |
| dictionary | `--dict` in AFL or libFuzzer syntax; `--auto-dict` derives tokens from constants |
| artifacts | crashing input minimized (`--minimize`, delta debugging on bytes then structure), stored at `tests/fuzz/artifacts/<name>/<sha256>` with stack and seed, re-run as a regular test with `--replay=<artifact>`; exit `10` when written |
| seed | `--seed` fixes mutation RNG, reproducible per worker count; printed |
| limits | `--max-len` default `4096` bytes, `--max-time`, `--runs`, `--jobs` |
| structure aware | a typed target (`Arbitrary`) decodes bytes into values (`@derive(Arbitrary)`) |
| class | engine loop `ASYNC`; `--jobs=N` isolated worker routines each with its own arena and coverage map; corpus merge is one atomic lock-free publish |

Targets are `$fuzz` items taking a byte buffer or a typed value:

```vetra
$fuzz: "packet_parser_slice_target"(max_len: 4096) { |Slice[uint8] data|
    $match (parse_network_packet(data)) {
        Ok(p)  => assert_eq(parse_network_packet(p.encode().as_slice()), Ok(p)),
        Err(_) => {}
    }
}
```

The kit's own fuzz targets (compiler lexer and parser, `.vir`, `.virb` and object readers, linker input, bundle header parser, `.vttd` reader, `--tier-budget` and duration grammars) are listed in the compilation and debug CLI documents; the implemented fuzz layers are shell and awk drivers (Section 17).

## 8.1 Fuzz Targets of the Portable-Format Parsers (DESIGN)

The platform design sets add parsers that read **untrusted bytes before any signature is checked**, so each is a mandatory `$fuzz` target of the kit (names are proposals; the strategies and properties are owned by the cited documents). Every target runs under the sanitizers of this Section, keeps a crash corpus by hash that becomes a permanent negative test, and must satisfy the common property: **never crash, hang or allocate in proportion to an unchecked length field; always return a defined rule id or error**.

| Target | Input | Owner of strategy and properties |
| :--- | :--- | :--- |
| `vbf_reader_target` | 96-byte header, variable section table, `ULEB`/`SLEB`, `IMPI`, `ENTY`, flow bodies, decompression (ratio cap 1024) of a `.vbf` | [`../vbf/20-conformance-and-test-plan.md`](../vbf/20-conformance-and-test-plan.md) Section 4 |
| `vbf_vlz_target` | VLZ streams (`props`, `dict_id`, `raw_len`, range-coder bytes; at most 5 virtual bytes, ratio cap 1024); replaces the first-draft 6-bit name pool target, since a plain module holds no names | same |
| `vbfs_parser_target` | `.vbfs` text | same (diagnostics with line and column) |
| `seal_container_target` | fixed header, manifest TLV, signature, key-wrap and recovery-wrap tables, section table, trailer; mutations of a sealed container | [`../seal/10-conformance-failure-modes-and-pending.md`](../seal/10-conformance-failure-modes-and-pending.md) Section 4 (malicious manifest rows); the parser allocates at most `meta_len` plus small constants before the signature verifies ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 11) |
| `vc_parser_target` | VC, CSR, `VRL`, PEM-style armor, approval files | [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md) Section 3 |
| `dcvbf_sections_target` | `DCVM`, `DCVW` and each recovery section parser under the limits | [`../dcvbf/15-conformance-tests.md`](../dcvbf/15-conformance-tests.md) |
| `vbf_pipeline_target` | mutate the inner VBF of a sealed container through a test key | verification fails closed ([`../vbf/20-conformance-and-test-plan.md`](../vbf/20-conformance-and-test-plan.md)) |

The cryptographic parts (signature verification, AEAD, key wrap) are not fuzz targets of their own: they are covered by the known-answer vectors of [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md) and [`../seal/20-vc-test-vectors-and-worked-example.md`](../seal/20-vc-test-vectors-and-worked-example.md). Status: DESIGN; no owner of the test layers is assigned (build waves: file 13 Section 9.1).

---

# 9. Property, Snapshot and Double-Based Testing

| Facility | Contract (testing document Sections 10 to 12) |
| :--- | :--- |
| property tests | `prop::check(cases: 256, seed: auto, max_shrink_steps: 4096, gen, property)`; generators `any`, `range`, `vec_of`, `map_of`, `set_of`, `one_of`, `weighted`, `map`, `filter` (above 90% rejection is `ERR_TEST_PROP_FILTER_TOO_STRICT`), `flat_map`, `recursive`, `stateful`; integrated shrinking; failing seeds persisted in `tests/prop/regressions/<test>.seeds` |
| snapshots | `assert_snapshot("name", value, redact: [...])` against `tests/snapshots/<module>/<test>@<name>.snap`; modes `review`, `accept`, `reject`, `check` (CI default); missing is `ERR_TEST_SNAPSHOT_MISSING`, differing `ERR_TEST_SNAPSHOT_MISMATCH`; unredacted volatile values are errors |
| mocks | `@mock` on a `$trait` generates `Mock<Trait>` with `expect(...).times(...).with(...).returns(...)`; unmet expectations fail at `$drop` (`ERR_TEST_MOCK_UNMET`); strict by default |
| stubs and fakes | hand-written `$impl`; `$std::testing::fakes` ships `MemFs`, `FakeNet` (latency and loss injection) and others |
| clock and entropy | `MockClock` implements the `$std::time::Clock` trait (`now`, `advance`, `set`); entropy is injected the same way; modules are immutable after link, so doubles are injected through traits and constructor parameters |

Proposal status: the API forms of Sections 10 to 13 of the testing document are `R2-B4-18`.

---

# 10. Coverage and Mutation Testing

| Facility | Contract |
| :--- | :--- |
| coverage | `vetra test --coverage[=line\|branch\|stmac\|all]` instruments VIR (per-worker counter table in `$tier0_cache`, merged at exit into one `.vcov` per codegen unit by a single reducer routine); kinds line, branch, `$stmac` transition and region; formats `lcov`, `cobertura`, `sarif` (`--coverage-format`); the compiler's build-time `--coverage=<line\|branch\|mcdc>` emits `.vprof` counters; `@no_coverage` excludes items |
| coverage gate | `--coverage-min=line:90,branch:80`: below the floor exits `4` |
| mutation | `vetra test --mutate` applies small mutations (relational, arithmetic, boolean, constant, statement) and checks that at least one test fails (a kill); report fields `mutation_score`, `survivors[]`, `timeouts` (mutants running above 3x the baseline count as killed); `@no_mutate` excludes items |
| mutation gate | `--mutation-min=0.8` is a proposed flag (`R2-B4-20`), exit `4` below the floor |
| JDK analogue | JaCoCo, PIT |

Status: DOCUMENTED. The repository's traceability gate (`tests/tools/cover.sh`) is a *document-to-test* coverage tool, not code coverage; see Section 17.

---

# 11. Concurrency and State-Machine Testing

| Facility | Contract |
| :--- | :--- |
| `$test_concurrent` | systematically explores preemptive interleavings, `$steal` edges and `$select` arm choices under controlled virtual seeds; a finding is `ERR_TEST_DATA_RACE` with both stack traces and a replayable `schedule=<hex>`; a stuck system is `ERR_TEST_DEADLOCK`; a watchdog is `ERR_TEST_LIVELOCK`; a failure in an un-awaited routine is `ERR_TEST_DETACHED_FAILURE` |
| memory-model litmus tests | MP, SB, LB, IRIW, 2+2W under the operational model of the target ISA |
| `$stmac` testing | reachability, determinism and transition coverage of a state machine; the runner is itself a `$stmac` (`$TestRunnerFSM`) with explicit `$state_*` structs |
| PMU and `$tc` scaling benchmarks | `$measure: ["ipc", "stall_cycles", "rob_retire_rate", "tc_steal_count"]` |
| hyper-async harness | tests run non-blocking; the Ring-0 `__pipeline__`, lookahead accuracy and rate limiter have dedicated benchmarks; a catastrophic assertion panic falls back to synchronous diagnostic reporting |

---

# 12. Formal Verification (`$verify`)

| Topic | Rule (testing document Section 4) |
| :--- | :--- |
| contracts | `@requires`, `@ensures` (`$ret`, `old(e)`), `@invariant`, `@decreases`; runtime modes `contracts=off\|observe\|enforce` |
| engine | the compiler generates verification conditions by weakest precondition over VIR (`QF_BV` for fixed-width integers) and sends them to Z3 or CVC5 run as **external solver processes, never in the bootstrap path** |
| proves | freedom from integer overflow, out-of-bounds access, division by zero, non-termination (with `@decreases`) |
| modular | callees are summarized by contracts; a callee without a contract is havocked and flagged `W_VERIFY_NO_CONTRACT` |
| results | `Proved` (certificate `.proof` stored), `Refuted(cex)` (counterexample replayed as a generated `$test`; `ERR_TEST_VERIFY_REFUTED`), `Unknown(reason)` (fails under `--strict-verify`; `ERR_TEST_VERIFY_UNKNOWN`), `Vacuous` (`W_VERIFY_VACUOUS`) |
| budgets | `--verify-timeout=<dur>` (default `30s`), `--verify-mem-mb` (default `4096`) |
| caching | obligations cached by hash in the build cache; unchanged functions are never re-proved |
| certificates | re-checkable with `vetra verify --check-cert <file>` (not in the CLI documents) |

The VDK therefore **depends on an external solver** for `$verify`; its packaging (bundled or detected on `PATH`) is not defined: **PENDING CONVENTION R6-VDK-12** (with conformance terms), and the solver is never part of the reproducible release path.

---

# 13. Sanitizers in Tests

`--sanitize=<list>` (build) and `--sanitizer=<...>` (fuzz) add instrumentation; `vetra test --vmem-ecc-inject` and `--sched-fuzz` are the test-time forms. The sanitizer table (`address`, `undefined`, `thread`, `memory`, `leak`, `vmem`, `cfi`, `shadow-stack`, `hwaddress`, `memtag`) is in [`7-debugger-profiler-and-checkpoint-tools.md`](7-debugger-profiler-and-checkpoint-tools.md) Section 10. A sanitizer report is a test failure (`4`); `vmem` ECC traps in a test process exit `5`. Combination rule: `address` with `thread` is rejected (`ERR_CLI_BAD_CODEGEN_OPTION`, `E9234`).

---

# 14. Reports, Output Formats and CI

| Format | Flag | Content | Consumers |
| :--- | :--- | :--- | :--- |
| human | default | progress line per test, failure details, summary `N passed; M failed; K ignored; T s` | terminals |
| JSON Lines | `--message-format=json`, `--json` | events `suite_started`, `test_started`, `test_ok`, `test_failed{message, span, stdout}`, `test_ignored`, `bench_sample`, `suite_finished` | IDEs, dashboards |
| JUnit XML | `--junit=<path>` | `<testsuite>`/`<testcase>` | Jenkins, GitLab, GitHub Actions |
| TAP | `--tap` | `ok 1 - name` | `prove` |
| SARIF 2.1.0 | `--sarif` | failed assertions as results | code scanning |
| LCOV, Cobertura | `--coverage-format` | coverage | Codecov, SonarQube |
| benchmarks | `--bench-format` | JSON, CSV, `github-benchmark` | `github-action-benchmark`, Bencher |

CI contract: `0` all passed; `4` any failure, timeout, regression or sanitizer finding; `5` `$vmem`/ECC/`PWR_FAIL` trap; `10` fuzz artifact written; `1` compile error. `--fail-fast` stops scheduling after the first failure; `--shard=<i>/<n>` partitions deterministically (proposal).

---

# 15. Determinism, Flakiness and Quarantine

| Rule | Statement (testing document Section 16) |
| :--- | :--- |
| reproducibility key | every run prints `seed`, `--test-threads`, target triple, `-O` level; `vetra test --seed=<s> --test-threads=1` reproduces ordering failures |
| detection | `--repeat=<n>`, `--stress`, `--sched-fuzz`; a test that both passes and fails in one campaign is `FLAKY` |
| retry | opt-in only (`@flaky`); retried passes are counted, never silently green |
| quarantine | `tests/quarantine.yml` lists ids with owner and expiry; quarantined tests run but never fail the gate until expiry, then fail (`ERR_TEST_QUARANTINE_EXPIRED`) |
| hermeticity | `--hermetic` denies network and wall-clock access to the test routine |

---

# 16. `TestError` and Related Codes

`TestError` is `@error_band("E9202..E9219")` (registry Section 8.12); `E9201` is a legacy numeric code outside the enum.

| Code | Variant | Condition |
| :--- | :--- | :--- |
| `E9202` | `ERR_TEST_TIMEOUT` | per-item budget exceeded (exit `4`) |
| `E9203` | `ERR_TEST_DUPLICATE_NAME` | two items with one module-qualified id |
| `E9204` | `ERR_TEST_SHARED_STATE` | non-isolated mutable global touched |
| `E9205` | `ERR_TEST_DATA_RACE` | race found by `$test_concurrent` or the race detector |
| `E9206` | `ERR_TEST_DEADLOCK` | no runnable routine, no pending timer |
| `E9207` | `ERR_TEST_LIVELOCK` | step watchdog exceeded |
| `E9208` | `ERR_TEST_DETACHED_FAILURE` | failure in an un-awaited routine |
| `E9209` | `ERR_TEST_VERIFY_REFUTED` | `$verify` counterexample found |
| `E9210` | `ERR_TEST_VERIFY_UNKNOWN` | solver unknown or timeout under `--strict-verify` |
| `E9211` | `ERR_TEST_SNAPSHOT_MISSING` | no stored snapshot (CI mode) |
| `E9212` | `ERR_TEST_SNAPSHOT_MISMATCH` | stored snapshot differs |
| `E9213` | `ERR_TEST_PROP_FILTER_TOO_STRICT` | generator rejects more than 90% of candidates |
| `E9214` | `ERR_TEST_QUARANTINE_EXPIRED` | quarantine entry past its expiry |
| `E9215` | `ERR_TEST_MOCK_UNMET` | mock expectation count not satisfied at drop |
| `E9216` | `ERR_TEST_VECTOR_FILE` | `$kat` vectors unreadable |

---

# 17. What Exists Under `vetra/tests`

Everything below is shell, awk and Vetra-0 programs; none of it needs `vetra test`. Protocols: output is one `FAIL <layer>/<case>: detail` per failure plus a summary per layer; exit `0` only when every layer exited `0` and at least one ran.

| Suite | Runner | Layers | Oracle |
| :--- | :--- | :--- | :--- |
| `tests/platform/vdk/seed` | `sh run.sh` (builds release, debug and selftest compilers) | 14 layers: `base lex symtab bytes parse codegen disasm end_to_end arith diag limits fuzz determinism selfhost` (plus `scale`) | spec tables, hand-derived values, GNU `as` and `objdump` as observers |
| `tests/platform/vdk/compiler` | `sh run.sh [layer...]` | `backend chain core differential driver frontend gate ladder_levels ladder_memory_front ladder_options ladder_types lexical memory_types tools` and the aggregate layers `ladder_aggregate_front`, `aggregate_types`, `aggregate_stress` | the primitive compiler byte for byte; corpus categories of `ladder_levels/FORMAT.md` |
| `tests/platform/vvm/interpreter` | `sh run.sh [layer...]` | `tables machine arithmetic verifier container fuzz determinism differential random_programs bytecode_compiler debugger selfcheck` (the table of the VVM conformance file) | the document, `bc`, `sha256sum`, the natively compiled program |
| `tests/tools` | `sh run.sh` | doc tooling tests: `check_layout`, `cover`, `doc_examples`, `doc_sections`, `doc_exports`, `stamp`, `toolprobe`, `vtest` (each has a `_test.sh` with deliberately wrong inputs that must fail) | the tools' own contracts |
| `tests/stdlib` | `doc_examples.manifest`, `trace/` | the trace maps and the example manifest of plan 7 | the documents |

Counts reported by the suites' own documents: 133 opcode rows and 149 verifier reject cases (interpreter), 192,000 mutated containers (fuzz layer), 3,200 generated programs plus 1,200 mutants (random layer), 40 scripted debugger sessions, 29 determinism scenarios (primitive). Not yet existing: `tests/conventions`, `tests/backends`, `tests/vmem_resilience`, `tests/stdlib` suites for the library (they are plan 7 and plan 5 deliverables).

---

# 18. The Test Harness Pattern of the Repository

The repository's rules (plan 7, Section 1 and the harness `tests/tools/vtest.sh`) are the working precursor of `vetra test`:

| Rule | Statement |
| :--- | :--- |
| independent oracles | expected values come from something other than the code under test: the document text, awk or `sh` arithmetic, GNU tools, standard vectors typed from the standard, golden files from another implementation of the same contract |
| deliberately wrong expectation fails | every suite has a selftest layer proving the harness detects a wrong stdout, status, stderr, arithmetic result, verifier payload and accept case |
| determinism | no timestamps, pids, paths, addresses, hash-iteration order or unfixed seeds in any output; each case runs twice |
| clean | a unit that leaves untracked files fails |
| two paths | path A builds with the bootstrap compiler and runs natively; path B runs the same program on the VM (`vmtool exec`); results must be equal |
| skip honesty | an absent oracle tool makes the dependent check `SKIP(tool)` and is listed in the report (`toolprobe.sh need ...`); device tests without hardware are `SKIP`, never `PASS` |
| harness | `vtest.sh SUITE [case ...]` with `VTEST_PATH_A` and `VTEST_PATH_B` selecting the paths; exit `0` only if every case passed on every configured path |

---

# 19. Conflicts, Gaps and Pending Conventions

| Id | Item | Resolution |
| :-: | :--- | :--- |
| T-1 | the testing document uses flags not in the CLI document (`R2-B4-15`) | listed in Section 2 as proposals |
| T-2 | attributes `@ignore`, `@timeout`, ... are undefined by the conventions (`R2-B4-01`) | proposals |
| T-3 | `vetra verify --check-cert` and `vetra audit ct` (constant-time audit) are named by the engine documents and absent from the CLI | gap: R6-VDK-12 until the CLI owner adds them |
| T-4 | the debug CLI document lists `vetra test` exit `5` for ECC traps, the testing document also `4` for sanitizer reports | both quoted |
| T-5 | `$test` needs rungs the bootstrap compiler lacks (floats, sum types, generics, closures) | plan 7 stamps and gates; see file 13 |
| T-6 | solver and device dependencies of `$verify` and GPU tests | R6-VDK-12 |

Pending conventions of this file: **R6-VDK-12** (solver packaging; conformance and certification suite of the VDK, names and terms); inherited `R2-B4-01`, `R2-B4-15`, `R2-B4-18`.

---

# 20. Cross-Links

[`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`7-debugger-profiler-and-checkpoint-tools.md`](7-debugger-profiler-and-checkpoint-tools.md) · [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) · [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) · [`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md) · [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../std/core/std-testing-library.md`](../../std/core/std-testing-library.md)
