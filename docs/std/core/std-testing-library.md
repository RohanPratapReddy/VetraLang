# STANDARD TESTING LIBRARY: FIXTURES, PARAMETRISATION, SELECTION, PARALLEL RUNS, PROPERTY TESTS, DOUBLES, SNAPSHOTS, COVERAGE & MUTATION ($std::testing)

- **NOTE**: This specification defines the **library tier** of Vetra's test framework: the `$std::testing` modules a programmer imports to write, organise, select, run, report and measure tests. The **engine tier** (the `$test` / `$bench` / `$fuzz` / `$verify` item kinds, the runner contract, the assertion catalog, isolation model, fuzzer, sanitizers, error band `TestError`) is [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) and is **not redefined here**; every section below says which engine section it extends and links to it. The command line (`vetra test`, `vetra bench`, `vetra fuzz`) is [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 3.4 and is transcribed, never edited, here.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Names are strict snake_case ([`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md)); test names, tag names, fixture names and snapshot names obey the same identifier grammar (Section 3.2). Foreign-language material (pytest, unittest, Hypothesis, doctest, `unittest.mock`, coverage.py, `cargo test`, Go `testing`, JUnit) appears only as prose and tables, never as code fences.
- **NOTE (execution classes)**: every API is `COMPUTE` (inline, never parks) or `ASYNC` (returns `$handle[T]`, parks only the test routine) as labelled in the signature blocks; this library adds **no** `SYNC-GATE`. The gates of the engine (timer read, PMU arm, sample commit; Section 8.7 there) are only *used* by Section 12.
- **NOTE (errors)**: library failures are values of the typed `$enum` [`TestingLibError`](#21-error-enum-testingliberror-e14550e14567) (band `E14550..E14569`, 18 variants); engine failures keep `TestError` (`E9202..E9219`, reused, not extended). Test *failures* (assertion, panic, timeout) are outcomes, not errors of this library.
- **NOTE (what is built)**: nothing of `$std::testing` is built yet. What exists in the repository today is a POSIX-shell and awk harness (`vetra/tests/tools/vtest.sh`, `vtest.lib`, `doc_examples.sh`, `cover.sh`, `run.sh`) and a tiny Vetra check library (`vetra/tests/stdlib/support_runtime/chk.vtra`). They are **repository tooling**, not the product framework; Section 24 states precisely what they do, how the product framework relates to them, and the plan to absorb them.
- **NOTE (survey source)**: the library was designed against a saved LLM survey of Python testing and debugging tools (`.dmp/.oth/pylib.pdf`). That survey was checked critically on a host with Python 3.14.4 (standard library only; no third-party package was installed); Section 1.4 lists the claims that are wrong, imprecise or incomplete and what this library does about each.

## Table of Contents

1. Scope, Layering, What Already Exists vs What This Document Adds, Survey Corrections
2. Module Layout, `$default` Registration & Execution Classes
3. Test Items, Discovery, Naming & Parametrisation (`@cases`)
4. Assertions: Introspection, Rich Diffs & Extra Matchers
5. Fixtures: Scopes, Teardown, Composition, Factories & Resource Guards
6. Markers, Tags, Skip, Xfail & Test Selection (`--select` Expression Language)
7. Execution: Parallelism, Ordering, Determinism Rules, Timeouts
8. Property-Based Testing: Strategies, Shrinking, Example Database, Health Checks, Stateful Testing
9. Mocking, Spying & Patching under the Ownership Model
10. Snapshot & Golden Testing (Inline Snapshots, Serializers)
11. Test Doubles for Time, Filesystem & Network
12. Benchmark Tests
13. Coverage Measurement
14. Mutation Testing
15. Fuzz Targets as Tests
16. Flaky Tests, Quarantine & Order-Dependence Bisection
17. Reporting: Console, TAP, JUnit XML, JSON Lines, Exit Codes
18. Doctests of `vetra` Fences
19. Test Lifecycle State Machine (`$stmac`)
20. Worked Examples
21. Error Enum `TestingLibError`
22. API Reference (Signatures)
23. Parity & Migration Tables
24. Implementation Status & Relation to the Repository Shell Harness
25. Tests & Benchmarks of the Library Itself
26. PENDING Register (`R13-TEST-nn`)
27. Cross-Links & `$export`

---

# 1. SCOPE, LAYERING, WHAT ALREADY EXISTS VS WHAT THIS DOCUMENT ADDS, SURVEY CORRECTIONS

## 1.1 Layering

```text
+------------------------------------------------------------------------------------------+
| user code: $test / $bench / $fuzz / $kat items, @attributes, `$import: { $std::testing; }`|
+------------------------------------------------------------------------------------------+
        | library tier (THIS document)                       | engine tier (engines/testing-and-benchmarking.md)
        v                                                    v
+--------------------------------------------+   +------------------------------------------+
| $std::testing::{fixture, cases, mark,      |   | item kinds, tests.registry, TestRunner,  |
|   select, schedule, prop, mock, seam,      |-->| assert_* catalog, isolation model,       |
|   snapshot, double, cov, mutate, doctest,  |   | $bench / $fuzz / $verify, sanitizers,    |
|   flaky, report)                           |   | TestError E9202..E9219, exit classes     |
+--------------------------------------------+   +------------------------------------------+
        | uses                                               | driven by
        v                                                    v
 $std::{io, fs, time, hooks, profiler, errors}           vetra test | vetra bench | vetra fuzz
```

`$std::testing` is one module path with the engine's facade (`harness`, `clock`, `snapshot`, `mock`, `prop` re-exports, engine Section 9 header); this document is the full specification of what those re-exports contain beyond the engine's minimal contracts. When a name is defined in both places the **engine signature is normative** and this document only adds behaviour (never a competing signature).

## 1.2 What already exists in the documents vs what this document adds

| Topic | Already in the documents (do not duplicate) | Added here |
| :--- | :--- | :--- |
| `$test` item, `?` in tests, attributes `@ignore @should_panic @timeout @tags @serial @skip_if @flaky` | engine Sections 1.1, 1.2 | `@xfail`, `@cases`, `@resource`, `@requires_capability`, `@seam`, `@no_shrink`; tag declaration and strict-tag rule (Section 6) |
| Assertion catalog (`assert_eq` ... `assert_eventually`, `soft`) | engine Sections 1.3, 9.2, 9.2.1 | diff engine and rendering contract, extra matchers (`assert_unordered_eq`, `assert_json_eq`, `assert_err_matches`, `assert_logs`, `assert_output`, `assert_file_eq`), `Matcher[T]` combinators (Section 4) |
| Fixtures: RAII, `$once`, `TempDir`, `$comptime $for` parametrisation | engine Section 1.5 (idioms only) | scoped fixture registry with dependency order, factories, `EnvGuard` / `CwdGuard`, `$defer` rules, `@cases` sugar and case ids (Sections 3, 5) |
| Discovery, ids, selection by substring / `--exact` / `--skip` / `--filter-tag` | engine Section 1.6, CLI Section 3.4 | id grammar, naming lint, `--select` boolean expression language (Section 6.4) |
| Isolation model, `--test-threads`, `@serial`, `--shuffle --seed`, `--sched-fuzz`, `--timeout` | engine Sections 1.7, 6.1, 16; CLI Section 3.4 | scheduling algorithm, shard function, resource locks, determinism rules D1-D8, timeout escalation (Section 7) |
| Property testing: `Gen[T]` combinators, `check`, integrated shrinking, seed persistence | engine Section 10 | strategy catalogue extension, choice-sequence shrinker contract, example database format, `@example`, `assume`, settings profiles, health checks, stateful testing API (Section 8) |
| `@mock` trait doubles, `MockClock`, `SeededRng`, `MemFs`, `FakeNet` named | engine Section 12 | spies, argument capture under ownership, `@seam` patching, autospec rules, `FakeFs` / `FakeNet` fault injection API, auto-advancing clock (Sections 9, 11) |
| Snapshot model, review workflow, redaction | engine Section 11 | inline snapshots, serializer trait, directory-tree snapshots (Section 10) |
| `$bench` statistics, regression gate | engine Section 2; profiler Section 11B | benchmark *tests* (budget assertions with instruction counts), pairing with `$bench` (Section 12) |
| Coverage line/branch/region/`$stmac`, formats, thresholds; mutation testing and score | engine Section 13 | path coverage, MC/DC, contexts per test, diff coverage, merge rules; mutant scheduling, operator ids, equivalence handling, cache (Sections 13, 14) |
| Fuzz targets, corpus, sanitizers | engine Section 3 | corpus replay as a test, promotion of artifacts to regression tests (Section 15) |
| Flaky policy, quarantine file | engine Section 16 | history database, verdict algorithm, order-dependence bisection (Section 16) |
| Report formats and CI contract | engine Section 15 | event schema, JUnit mapping, TAP mapping, console layout contract (Section 17) |
| Doctests (`--doc`, `vetra doc --test`) | CLI Sections 3.3, 3.4 (one sentence each) | fence directives, expected-output comparison, option flags (Section 18) |
| Per-run state machine (`test_suite_fsm`) | engine Sections 5.1, 8.6 | per-item lifecycle `$stmac` (Section 19) |
| Error band | `TestError` `E9202..E9219` | `TestingLibError` `E14550..E14567` (Section 21) |

## 1.3 Design principles

1. **No hidden injection.** Vetra has no name-based fixture injection (`conftest.py`) and no runtime monkeypatching. A fixture is a typed value obtained explicitly from the routine-local `TestCtx`; a patch is an RAII guard over a declared `@seam`. Everything a test depends on is visible in its body.
2. **Determinism first.** A test run is a function of `(registry, seed, threads, target)`; every source of randomness (order, property cases, mutation order, fuzz mutation) draws from one printed seed (Section 7.3).
3. **Compile-time registration.** Items, tags, cases and fixtures' scopes are collected by the compiler into `tests.registry` (engine Section 1.6); nothing is discovered by importing modules or scanning names at run time.
4. **Failure is data.** Every failure carries the evaluated sub-expressions, the span, the active fixtures, the seed and a one-line reproduction command.
5. **Zero cost outside `test`.** In `$release` no item, tag, case table, seam indirection or coverage counter exists (engine Section 1, profile `test`).

## 1.4 Corrections to the survey (`pylib.pdf`, testing section)

Each row was checked against the real tools (documentation knowledge, plus experiments on Python 3.14.4 for the standard-library parts).

| # | Survey statement | Verdict | Correction and consequence for Vetra |
| :-: | :--- | :--- | :--- |
| T1 | pytest is "the undisputed gold standard" | opinion, not a fact | `unittest` ships with Python, supports `subTest`, `IsolatedAsyncioTestCase`, `unittest.mock`, and pytest itself runs `unittest` suites. Vetra takes the *ideas* (plain assertions with introspection, fixtures, parametrisation, markers) and fits them to static registration and RAII |
| T2 | `pytest-cov` "measures exact line/branch coverage" | imprecise | branch coverage is **opt-in** (`--cov-branch`; coverage.py `branch = true`); the default is line coverage only. Vetra's `--coverage` default is `line`; `branch` is explicit (Section 13.1) |
| T3 | `pytest -n auto` runs "across all CPU cores" | imprecise | pytest-xdist `auto` counts *physical* cores when `psutil` is importable and logical cores otherwise (a silent behaviour difference). Vetra's `--test-threads=auto` is defined once: logical CPUs available to the process (cgroup- and affinity-aware), printed in the run header (Section 7.1) |
| T4 | `pip install nox` is given as the install line for "nox / tox" | wrong for tox | tox is a separate package (`pip install tox`); both are environment-matrix automation, not only "multiple Python versions" (they also run linters, docs, packaging). Vetra maps the concept to `vetra test --matrix` over `--profile` and `--target` (Section 7.6) |
| T5 | `pytest-asyncio` "is required" for async tests | overstated | alternatives exist (`anyio` plugin, `IsolatedAsyncioTestCase`, Trio plugins); and pytest-asyncio's `strict` mode needs an explicit marker. In Vetra an `$async` test needs no plugin: the runner parks only the test routine (engine Section 1.1) |
| T6 | `playwright` "replaces Selenium" | overstated | it is a competing tool, and `pytest-playwright` is the pytest plugin. Out of scope here: browser tests are [`std-devtools-webui-library.md`](../devtools/std-devtools-webui-library.md) (engine header) |
| T7 | Hypothesis "actively searches" and shrinks to "the simplest possible example" | correct but incomplete | shrinking yields a *locally minimal* example, not a global one; Hypothesis also keeps an example database and has health checks (too-slow data generation, filter rejects, large base examples); the survey omits all three. Sections 8.3-8.5 specify equivalents |
| T8 | the Hypothesis example `reversed(list(reversed(xs))) == xs` | correct, trivial | works, but proves little: the law holds for any list. Vetra's examples use laws with a model (sort is sorted and a permutation) |
| T9 | `respx` / `responses` / `testcontainers` listed as essentials | correct as tools, wrong layer | they are third-party doubles for `httpx`, `requests` and Docker. Vetra ships `FakeNet` and a `ServiceFixture` hook (Section 11.3) instead of per-client mock libraries |
| T10 | pytest plugins treated as one bundle ("essential") | incomplete | the survey omits plugins that matter for CI hygiene: `pytest-timeout`, `pytest-randomly` (reseeds `random` per test and shuffles order), `pytest-rerunfailures`, `pytest-benchmark`, snapshot plugins (`syrupy`, `pytest-regressions`), `pytest-mock`. Each has a mapped counterpart in Section 23.1 |
| T11 | no mention of mutation testing, doctest, fuzzing | omission (in the user's list of topics) | specified in Sections 13-15 and 18 |

Facts verified on this host (Python 3.14.4, standard library): `unittest.mock.Mock(spec=[...])` rejects unknown attributes while `MagicMock()` invents any attribute (the reason Vetra has no `MagicMock`: Section 9.5); `create_autospec` enforces call arity with a `TypeError` (Vetra enforces it at compile time); `doctest` exposes the option flags `ELLIPSIS`, `NORMALIZE_WHITESPACE`, `IGNORE_EXCEPTION_DETAIL`, `SKIP`, `FAIL_FAST`, `REPORT_UDIFF`, `REPORT_NDIFF`, `REPORT_CDIFF`, `DONT_ACCEPT_TRUE_FOR_1`, `DONT_ACCEPT_BLANKLINE` (mapped in Section 18.3); `PYTHONBREAKPOINT=0` makes `breakpoint()` a no-op (debug library, Section 6).

---

# 2. MODULE LAYOUT, `$default` REGISTRATION & EXECUTION CLASSES

`$std::testing` is **not** part of the `$default` prelude (test code imports it explicitly; a `$release` build has no reference to it). It is registered as a hosted, lazily loaded module (`.vlib`, capabilities `clock, fs, thr`; see [`../../platform/vre/4-standard-library-as-shipped.md`](../../platform/vre/4-standard-library-as-shipped.md)); target source file `vetra/std/core/testing.vtra` with parts in `vetra/std/core/testing/` ([`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) Section 3.3).

```vetra
$import: { $std::testing; }                        # everything below, plus the engine assertion catalog
$import: { $std::testing::prop; }                  # property testing (qualified use: prop::check)
$import: { $std::testing::fixture::{TestCtx, Scope, Factory}; }
```

| Sub-module | Responsibility | Class | Engine tie |
| :--- | :--- | :-: | :--- |
| `$std::testing::assert` | extra matchers, `Matcher[T]`, diff engine | `COMPUTE` | engine 1.3, 9.2 |
| `$std::testing::fixture` | `TestCtx`, `Scope`, `FixtureRegistry`, `Factory[T]`, `EnvGuard`, `CwdGuard`, `capture_*` | `COMPUTE` (setup of an async fixture is `ASYNC`) | engine 1.5, 1.7 |
| `$std::testing::cases` | `CaseTable[C]`, case ids, `@cases` lowering | compile time | engine 1.6 |
| `$std::testing::mark` | `Tag`, `Capability`, xfail policy | compile time + `COMPUTE` | engine 1.2 |
| `$std::testing::select` | selection expression parser and evaluator | `COMPUTE` | CLI 3.4 |
| `$std::testing::schedule` | ordering, sharding, resource locks, timeouts | `ASYNC` | engine 6.1, 16 |
| `$std::testing::prop` | strategies, `PropSettings`, shrinker, example database, stateful testing | `ASYNC` | engine 10 |
| `$std::testing::mock` | `Spy`, `MockOf[T]`, matchers, call records | `COMPUTE` | engine 12.1 |
| `$std::testing::seam` | `@seam` seams, `patch`, `PatchGuard` | `COMPUTE` | engine 12 |
| `$std::testing::snapshot` | renderers, inline snapshots, review | `ASYNC` | engine 11 |
| `$std::testing::double` | `FakeFs`, `FakeNet`, `ManualClock` extras, `FakeEnv`, `ServiceFixture` | `ASYNC` | engine 12.2-12.3 |
| `$std::testing::bench` | `measure`, `Budget`, `assert_within_budget` | `ASYNC` | engine 2; profiler 11B |
| `$std::testing::cov` | coverage API, merge, diff coverage | `ASYNC` | engine 13.1 |
| `$std::testing::mutate` | mutation plan, scheduler, report | `ASYNC` | engine 13.2 |
| `$std::testing::flaky` | history, verdicts, bisection | `ASYNC` | engine 16 |
| `$std::testing::report` | event model, TAP / JUnit / JSON Lines / console sinks | `COMPUTE` formatting, `ASYNC` file writes | engine 15 |
| `$std::testing::doctest` | fence extraction, directives, runner | `ASYNC` | CLI 3.3-3.4 |

---

# 3. TEST ITEMS, DISCOVERY, NAMING & PARAMETRISATION (`@cases`)

## 3.1 Items (reference to the engine)

The item kinds are those of engine Section 1: `$test`, `$bench`, `$fuzz`, `$kat`, `$verify`, `$test_concurrent`. This library adds no item kind. Discovery is static (engine Section 1.6): the compiler records every item in `tests.registry`; `vetra test --list` prints ids and exits `0` (pytest `--collect-only`, `cargo test -- --list`, Go `go test -list`).

## 3.2 Naming rules (normative for this library)

| Entity | Rule | Example | Diagnostic |
| :--- | :--- | :--- | :--- |
| test name (the string after `$test:`) | one identifier of the naming grammar (`[a-z_][a-z0-9_]*`, at most 63 symbols recommended) | `parse_config_roundtrip` | lint `test_name_not_snake_case` (`naming` group, `warn`; `deny` under `--strict-naming`) |
| test id | `<module path>::<name>` plus the case suffix (3.3) | `net::codec::decodes_empty_frame[case_two]` | duplicate id is `ERR_TEST_DUPLICATE_NAME` (engine) |
| tag | identifier, declared in the manifest (6.2) | `slow`, `net` | `ERR_TESTING_TAG_UNDECLARED` |
| fixture type | `$struct` / `$cls` named in snake_case (naming document `R11-NAME-01` default) | `temp_db` | `non_snake_case` |
| snapshot name | identifier; file `<test>@<name>.snap` | `undeclared` | `ERR_TEST_SNAPSHOT_MISSING` when absent in CI |
| test file | `<unit>_test.vtra` beside the code (unit tests) or any file under `tests/` (integration tests) | `codec_test.vtra` | none; the compiler, not the file name, decides what is an item |

Conventions (not enforced): name tests as a sentence of the behaviour, `<subject>_<behaviour>_<condition>` (`parser_rejects_nul_byte_in_key`); no `test_` prefix is needed because the `$test` keyword already marks the item (pytest and `unittest` need the prefix for name-based discovery; Vetra does not).

## 3.3 Parametrisation: `$comptime $for` and the `@cases` sugar

The engine form is `$comptime $for` over a `$const` table generating `$test` items (engine Section 1.5). `@cases(table)` is the **declarative shorthand** with stable ids and per-case marks.

```vetra
$struct: add_case { str label; int32 a; int32 b; int32 want; }

$const: Arr[add_case:4] ADD_CASES <- [
    add_case { label: "small",        a: 2,  b: 3, want: 5 },
    add_case { label: "negative",     a: -1, b: 1, want: 0 },
    add_case { label: "zero",         a: 0,  b: 0, want: 0 },
    add_case { label: "overflow_edge", a: 2147483647, b: 1, want: -2147483648 },   # wrapping add by contract
];

@cases(ADD_CASES, id: label)                 # one $test item per row; id suffix is the `label` field
$test: "wrapping_add_matches_table" {
    |add_case c|
    assert_eq(wrapping_add(c.a, c.b), c.want);
}
```

| Rule | Definition |
| :-: | :--- |
| P1 | `@cases(table, id: field)` lowers to `$comptime $for` generating `$test: f"{name}[{row.id}]"`; the generated ids appear in `--list`, JUnit `name`, snapshots (`<test>[<id>]@<name>.snap`) and the example database key |
| P2 | `id:` is optional; when absent the id is `case_<index>` (zero-based, decimal). Ids must be unique within the item (`ERR_TEST_DUPLICATE_NAME`) and obey the identifier grammar |
| P3 | an empty table is `ERR_TESTING_CASES_EMPTY` (a compile error; pytest silently skips with a warning, which hides a broken data source) |
| P4 | per-case marks: a row type that implements `CaseMarks` may return `@ignore`, `@xfail(reason)` or extra `@tags` for itself (pytest `pytest.param(..., marks=...)`) |
| P5 | several `@cases` on one item form the **cartesian product**, ids joined with `-` in attribute order (pytest stacked `parametrize`); a product larger than `4096` items is a warning `W_TEST_CASES_PRODUCT` |
| P6 | tables are `$const` and evaluated at compile time; a runtime-computed case list is expressed as a property test (Section 8) or a loop inside one `$test` with `$std::testing::soft` (engine Section 1.3) |
| P7 | a case row is passed to the body by shared reference; the body must not mutate it (rows are `.rodata`) |

```vetra
$trait: CaseMarks {
    $fn: "marks"($ref self) -> CaseMarkSet;      # extra tags / ignore / xfail for this row
}
```

---

# 4. ASSERTIONS: INTROSPECTION, RICH DIFFS & EXTRA MATCHERS

The catalog (`assert_true`, `assert_eq`, `assert_close`, `assert_ulps`, `assert_matches`, `assert_ok`/`assert_err`, `assert_panics`, `assert_contains`, `assert_snapshot`, `assert_no_leak`, `assert_eventually`, `$fail`, `$skip`, `soft`) is engine Sections 1.3 and 9.2. This section adds the diff contract and the matchers that are missing there.

## 4.1 Failure introspection (power-assert style, normative)

pytest rewrites `assert` statements at import time to print sub-expressions. Vetra needs no rewriting hook: the assertion functions are **macro-like compiler intrinsics** (`$comptime` expansion into the call plus a captured span table), so introspection is a compile-time property of the call site.

| Rule | Definition |
| :-: | :--- |
| I1 | operands are evaluated exactly once, left to right (engine rule 1); the intrinsic stores each operand's *source text* (from the span table) and *value* (a `Debug` rendering made lazily, only on failure) |
| I2 | for `assert_true(a < b && c)` a failure prints the tree of the boolean expression with each leaf value, e.g. `a < b` -> `false (a = 7, b = 3)` |
| I3 | operand renderings are bounded: `max_depth = 8`, `max_items = 64` per collection, `max_str = 512` bytes (each truncation marked `...` plus the original length); the limits are fields of `DiffConfig` (4.2) |
| I4 | values whose type carries the `$secret` taint render as `<redacted>` in every failure report, JUnit file and JSON event (debug library redaction rules apply, [`std-debug-library.md`](std-debug-library.md) Section 12) |
| I5 | the failure record has the shape `AssertFailure { str kind; str expr_text; Span span; $list[Operand] operands; Option[Diff] diff; str message; }` and is the only thing a reporter sees |

## 4.2 Rich diffs

```vetra
$enum: DiffKind : u8 { None = 0, Text = 1, Lines = 2, Sequence = 3, Map = 4, Set = 5, Struct = 6, Float = 7, Bytes = 8, Tree = 9 }

$struct: DiffConfig {
    u32  max_depth;              # default 8
    u32  max_items;              # default 64
    u32  max_str;                # default 512
    u32  context_lines;          # unified-diff context, default 3
    bool color;                  # default: stdout is a terminal and NO_COLOR is unset
    bool word_level;             # intra-line highlighting for Text / Lines, default true
}

$struct: DiffHunk { u64 left_start; u64 left_len; u64 right_start; u64 right_len; $list[str] lines; }
$struct: Diff { DiffKind kind; $list[DiffHunk] hunks; str summary; }
```

| Value class | Algorithm | Output |
| :--- | :--- | :--- |
| `str`, multi-line | Myers `O(ND)` line diff; word level inside changed lines | unified diff with `context_lines` |
| `Vec[T]`, `Arr[T:N]`, `$list[T]` | Myers diff over elements compared with `PartialEq`; the first differing index is always printed | `- left[3] = 4` / `+ right[3] = 5` hunks; lengths printed when they differ |
| `$dict`, `$map` | key-wise: only-left, only-right, differing values | three sections; keys sorted by `Ord` or insertion order when `K` is not `Ord` (stated in the header) |
| `$set` | symmetric difference | `only in left: {..}` / `only in right: {..}` |
| `$struct`, `$cls`, tuples | field-wise recursion by declaration order | `field: left != right`, nested up to `max_depth` |
| `float32`/`float64` | no textual diff: both values, abs and relative error, ULP distance (engine `assert_close` report) | one line |
| `Slice[uint8]`, `$buf[u8]` | hexdump diff, 16-byte rows, offset column | rows with changed bytes marked |
| `$tree`, `$graph` | structural diff by node key, then payload | path-qualified lines (`root/child[2]/name`) |

Determinism: a diff is a pure function of `(left, right, DiffConfig)`; two runs produce byte-identical output (needed for snapshot-of-failure tests, Section 25).

## 4.3 Extra matchers (new)

```vetra
$fn: "assert_unordered_eq"[T: Eq + Hash + Debug](Slice[T] left, Slice[T] right, str msg = "") -> $void;     # multiset equality, O(n) expected
$fn: "assert_set_eq"[T: Eq + Hash + Debug]($ref $set[T] left, $ref $set[T] right, str msg = "") -> $void;
$fn: "assert_json_eq"(str left, str right, str msg = "") -> $void;                  # parsed, key order ignored, numbers compared exactly
$fn: "assert_err_matches"[T: Debug, E: Debug](Result[T, E] r, $pattern p, str msg = "") -> E;   # Err variant matching a $match pattern; returns the error by move
$fn: "assert_approx_seq"[F: Float](Slice[F] a, Slice[F] b, F rtol = 1e-5, F atol = 1e-8) -> $void;   # element-wise assert_close, reports worst index
$fn: "assert_file_eq"(str path_left, str path_right) -> $void;                      # bytes; text diff when both are valid UTF-8
$fn: "assert_logs"[R](Level min_level, Fn[() -> R] scope) -> (R, $list[LogRecord]);   # captures $std::errors / logging ring records emitted inside `scope`
$async $fn: "assert_output"[R](Fn[() -> R] scope, str expected_stdout, str expected_stderr = "") -> R;   # capture_stdout / capture_stderr + compare
$fn: "assert_warns"[R](Fn[() -> R] scope, str code) -> R;                           # a W_* diagnostic or deprecation event with this code was emitted
```

`Matcher[T]` combinators (used by `mock` argument matching, `assert_that`, and `$std::testing::soft`):

```vetra
$trait: Matcher[T] {
    $fn: "matches"($ref self, $ref T value) -> bool;
    $fn: "describe"($ref self) -> str;                # used in failure text
}

$fn: "assert_that"[T: Debug](T value, $ref Matcher[T] m, str msg = "") -> $void;
$fn: "eq"[T: Eq + Debug](T v) -> $impl Matcher[T];   $fn: "any"[T]() -> $impl Matcher[T];
$fn: "lt"[T: Ord + Debug](T v) -> $impl Matcher[T];  $fn: "gt"[T: Ord + Debug](T v) -> $impl Matcher[T];
$fn: "pred"[T](Fn[(&T) -> bool] f, str text) -> $impl Matcher[T];
$fn: "all_of"[T](Slice[$ref Matcher[T]] ms) -> $impl Matcher[T];   $fn: "any_of"[T](Slice[$ref Matcher[T]] ms) -> $impl Matcher[T];
$fn: "not"[T]($ref Matcher[T] m) -> $impl Matcher[T];
$fn: "contains_matching"[T]($ref Matcher[T] m) -> $impl Matcher[Slice[T]];
```

`assert_that` replaces Hamcrest / AssertJ chains and `pytest.raises(match=...)`: `assert_err_matches(r, $pattern ParseError::Syntax { line: 3, .. })`.

## 4.4 Assertion-failure behaviour

- A failed assertion unwinds only the test routine (`$recover` boundary, engine 1.7); `$defer` blocks and `$drop` of every live fixture run before the failure is reported, so teardown output precedes the failure summary in capture order.
- `soft { ... }` collects `AssertFailure` records and reports once (engine 1.3 rule 4); nested `soft` blocks flatten into the outermost.
- `assert_panics` / `@should_panic` catch `$panic` payloads only; they do **not** catch a `Result::Err`, a timeout, or a sanitizer report (those are different outcomes).

---

# 5. FIXTURES: SCOPES, TEARDOWN, COMPOSITION, FACTORIES & RESOURCE GUARDS

Engine Section 1.5 states the idioms: local value + `$drop`, `$once` statics, `$comptime $for`. This section adds a **typed, explicit fixture registry** for the cases the idioms do not cover well: expensive resources shared by many tests, with deterministic setup/teardown order across scopes.

## 5.1 Scopes

```vetra
$enum: Scope : u8 {
    Test    = 0,     # built per test routine, dropped when the test ends (default, equals a local $var)
    Module  = 1,     # built at the first use inside the module, dropped after the last test of the module on this worker
    Package = 2,     # built once per worker for the package, dropped at package end
    Session = 3      # built once per run (shared across workers only when `Send + Sync`), dropped at runner exit
}
```

| Scope | pytest | JUnit 5 | `unittest` | Rust | Go |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Test` | `function` | `@BeforeEach` | `setUp` | local value | local value + `t.Cleanup` |
| `Module` | `module` (and `class`) | `@BeforeAll` per class | `setUpClass` / `setUpModule` | `OnceLock` per file | `TestMain` |
| `Package` | `package` | extension scope | none | `OnceLock` per crate | `TestMain` |
| `Session` | `session` | root extension store | none | `OnceLock` | `TestMain` |

## 5.2 The registry and `TestCtx`

A fixture is a type implementing `Fixture`. The routine-local `TestCtx` builds it on first request, caches it at its declared scope, and registers its teardown.

```vetra
$trait: Fixture {
    $fn: "scope"() -> Scope;                                       # $comptime constant of the type
    $async $fn: "setup"($ref TestCtx ctx) -> Result[Self, FixtureError];   # may request other fixtures through `ctx`
    # teardown is the type's $drop (RAII); an async teardown implements `AsyncDrop` (engine 1.5, sync library)
}

$cls: "TestCtx" {
    $mtd: "fixture"[F: Fixture]() -> $handle[Result[$ref F, TestingLibError]];     # ASYNC: builds on first use
    $mtd: "name"() -> str;                       # the id of the running test
    $mtd: "seed"() -> u64;                       # the run seed mixed with the test id (Section 7.3)
    $mtd: "tags"() -> Slice[str];
    $mtd: "defer_cleanup"(Fn[() -> $void] f);    # LIFO after the test body, before wider-scope fixtures; runs on pass, fail, panic, timeout
    $mtd: "temp_dir"() -> Result[$ref TempDir, IoError];   # shorthand for the engine TempDir, owned by the test scope
}

$fn: "current"() -> $ref TestCtx;                # the TestCtx of the calling test routine; calling outside a test is a compile error when the call is in a non-test profile
```

Rules:

| Rule | Definition |
| :-: | :--- |
| F1 | **Order.** Fixtures are set up in first-request order and torn down in exact reverse order of *completed* setup. A fixture whose `setup` failed is not torn down; fixtures set up before it are |
| F2 | **Scope rule.** A fixture may only depend on fixtures of the same or a wider scope (a `Package` fixture requesting a `Test` fixture is `ERR_TESTING_FIXTURE_SCOPE_VIOLATION`, checked at registry-build time through the `$comptime` dependency graph where the request is a constant type, otherwise at first run) |
| F3 | **Cycles.** `A` requests `B` requests `A` is `ERR_TESTING_FIXTURE_CYCLE`, reported with the cycle path |
| F4 | **Failure.** `setup` returning `Err` fails the test as `ERROR` (not `FAILED`; the distinction pytest and JUnit make between a failing test and a broken setup), reports `ERR_TESTING_FIXTURE_SETUP_FAILED`, and skips the body. A wider-scope setup failure marks every test that requested it `ERROR` once (cached failure, not rebuilt per test) |
| F5 | **Teardown failure.** a panic or `Err` in teardown never masks the test body outcome: the outcome is kept and `ERR_TESTING_FIXTURE_TEARDOWN_FAILED` is added as a secondary diagnostic (the run is red either way); remaining teardowns still run |
| F6 | **Sharing.** `Module`, `Package` and `Session` fixtures handed to concurrent tests are shared by `$ref`; if the type is not `Sync`, the compiler forces `@serial` on every user (a test using a non-`Sync` wide fixture is serialised within its worker) |
| F7 | **Per worker.** `Module` and `Package` fixtures are built once **per worker routine**, so two workers never share a mutable fixture; `Session` is built once per run on the coordinator and requires `Send + Sync` |
| F8 | **No autouse.** There is no implicit fixture; a "setup for every test in a module" is a `$defer` in a shared helper or a `Module` fixture each test requests by one line. This is the deliberate loss of pytest `autouse=True` |
| F9 | **Parametrised fixtures.** a fixture over several values is a `@cases` table on the *test*, passed into `setup` through `ctx`; there is no fixture-level parametrisation (it makes test counts invisible) |

## 5.3 `$defer`, RAII and ad-hoc cleanup

- Prefer RAII (`$drop`): the cleanup lives with the resource and cannot be forgotten.
- `$defer { ... }` ([`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md)) is the right tool for one-off cleanup inside a test body (closing a socket the test opened). It runs on normal exit, failed assertion, panic and timeout cancellation, LIFO.
- `ctx.defer_cleanup` is for helpers that are not inside the test's lexical scope (a fixture `setup` registering an undo). Its closures run after the body's `$defer`s and before wider-scope teardown.

```vetra
$struct: temp_db { str path; Handle h; }

$impl: Fixture for temp_db {
    $fn: "scope"() -> Scope { $ret Scope::Test; }
    $async $fn: "setup"($ref TestCtx ctx) -> Result[temp_db, FixtureError] {
        $var: $ref TempDir dir <- ctx.temp_dir()?;
        $var: str p <- dir.join("db");
        $ret Ok(temp_db { path: p, h: Handle::create(p)? });
    }
}
$impl: $drop for temp_db {
    $fn: "drop"() { $cslf.h.close(); }               # the directory itself is removed by the TempDir owner
}

$test: "insert_then_len" {
    $var: $ref temp_db db <- await current().fixture[temp_db]()?;
    db.h.insert(1, 2)?;
    assert_eq(db.h.len(), 1);
}                                                    # db dropped, then the temp dir removed, in this order
```

## 5.4 Factories (deterministic test-data builders)

A factory builds valid instances with unique values and overridable fields (factory_boy, Rust `fake`, Java Instancio). Uniqueness comes from a **sequence counter owned by the factory**, never from time or global state.

```vetra
$cls: "Factory"[T] {
    $static $mtd: "new"(Fn[(u64) -> T] build) -> Factory[T];           # `build` receives the sequence number 0, 1, 2, ...
    $mtd: "with"(Fn[(&mut T) -> $void] tweak) -> Factory[T];           # returns a derived factory; the receiver is unchanged
    $mtd: "build"() -> T;                                              # next sequence number
    $mtd: "build_many"(u32 n) -> Vec[T];
    $mtd: "seeded"(u64 seed) -> Factory[T];                            # sequence starts at `seed` (same seed -> same data)
}
```

```vetra
$struct: user { str name; str email; u8 age; }

$test: "factory_makes_unique_valid_users" {
    $var: Factory[user] users <- Factory::new($lambda(n): user { name: f"user_{n}", email: f"user_{n}@example.org", age: 30 });
    $var: Vec[user] v <- users.with($lambda(u): u.age <- 17).build_many(3);
    assert_eq(v[0].email, "user_0@example.org");
    assert_ne(v[0].email, v[1].email);
    assert_true(v.iter().all($lambda(u): u.age == 17));
}
```

## 5.5 Resource guards (replace `monkeypatch.setenv/chdir`, `capsys`, `caplog`)

The runner already snapshots and restores environment variables and the working directory at test boundaries (engine 1.7). Guards restore at *narrower* scope:

```vetra
$cls: "EnvGuard" {
    $static $mtd: "set"(str key, str value) -> EnvGuard;              # restores the previous value (or absence) in $drop
    $static $mtd: "remove"(str key) -> EnvGuard;
}
$cls: "CwdGuard" { $static $mtd: "enter"(str path) -> Result[CwdGuard, IoError]; }   # restores the previous directory in $drop

$cls: "CaptureGuard" {
    $static $mtd: "stdout"() -> CaptureGuard;   $static $mtd: "stderr"() -> CaptureGuard;
    $static $mtd: "log"(Level min_level) -> CaptureGuard;
    $mtd: "take"() -> str;                       # text captured so far; `log` guards expose `records()` instead
}
```

Environment and cwd are **process-wide**, so two tests changing them concurrently would race: constructing an `EnvGuard` or `CwdGuard` makes the compiler add an implicit `@serial("process_env")` to the test (rule F6 style). Captures are per test routine (the runner redirects the routine's standard streams) and need no serialisation.

---

# 6. MARKERS, TAGS, SKIP, XFAIL & TEST SELECTION (`--select` EXPRESSION LANGUAGE)

## 6.1 Attribute set (engine attributes plus additions)

The engine attributes `@ignore`, `@should_panic`, `@timeout`, `@tags`, `@serial`, `@skip_if`, `@flaky` are defined in engine Section 1.2 and are not repeated. Added here:

| Attribute | Applies to | Effect | Upstream equivalent |
| :--- | :--- | :--- | :--- |
| `@xfail("reason")` / `@xfail("reason", strict: true)` | `$test`, `$test_concurrent` | the test is **expected to fail**: a failure is reported `XFAIL` and is green; a pass is `XPASS`, which is green unless `strict: true` (then `ERR_TESTING_XFAIL_STRICT_PASSED`, red). The default is `strict: true` under `--profile ci`, `false` otherwise (pytest's default is non-strict and a known source of forgotten xfails) | `pytest.mark.xfail(strict=)`, JUnit `@Disabled` + tracking, Rust `#[ignore]` + issue |
| `@requires_capability("net", "clock_real")` | all items | skipped (not failed) when the host does not grant the capability to the test routine (`--hermetic` removes `net` and `clock_real`, engine 16 rule 5) | `pytest.importorskip`, `skipif(not has_network)`, JUnit `assumeTrue` |
| `@resource("name", shared)` / `@resource("name", exclusive)` | `$test` | reader/writer lock by name across the whole run: `exclusive` never overlaps any user of `name`; `shared` overlaps only other `shared` users. `@serial("g")` equals `@resource("g", exclusive)` | xdist `xdist_group`, JUnit `@ResourceLock(mode)` |
| `@no_shrink` | property tests | disables shrinking (the failing input is reported as found) | Hypothesis `phases` without `shrink` |
| `@seam` | `$fn` (production code) | makes the function patchable in the `test` profile (Section 9.3) | `unittest.mock.patch` target |

`@xfail` + `@ignore` on the same item is a compile error (contradictory); `@xfail` without a reason string is a compile error (a bare xfail is never reviewable).

## 6.2 Tag declaration (strict tags)

pytest warns about unknown markers (`--strict-markers` makes it an error); Vetra makes it an error always. Tags are declared in the package manifest:

```yaml
# registrar.pkg.yml (excerpt)
test:
  tags:
    slow:     "runs longer than 1 s on the reference machine"
    net:      "needs loopback networking"
    gpu:      "needs a device"
    perf:     "asserts a performance budget (Section 12)"
  default_deselect: [slow, perf]       # not run unless selected explicitly
```

An `@tags("x")` whose `x` is not declared is `ERR_TESTING_TAG_UNDECLARED` at compile time. `default_deselect` tags are skipped by a plain `vetra test` and run with `--select "tag(slow)"` or `--suite=exhaustive` (engine 1.2).

## 6.3 Outcomes

```vetra
$enum: TestOutcome : u8 {
    Passed = 0, Failed = 1, Error = 2,          # Error: setup/teardown or harness failure, not an assertion failure
    Skipped = 3, Ignored = 4,                   # Skipped: runtime ($skip, capability); Ignored: @ignore, not selected
    XFailed = 5, XPassed = 6,
    TimedOut = 7, Flaky = 8,                    # Flaky: passed after retry (engine 16 rule 3)
    Panicked = 9                                # unwound by $panic that is not an assertion failure
}
```

| Outcome | Counts as green | Exit class contribution |
| :--- | :-: | :--- |
| `Passed`, `Skipped`, `Ignored`, `XFailed` | yes | none |
| `XPassed` | yes (non-strict), no (strict) | `4` when strict |
| `Flaky` | only with `--allow-flaky` | `4` otherwise |
| `Failed`, `Error`, `TimedOut`, `Panicked` | no | `4` |
| sanitizer / `$vmem` trap in the test process | no | `5` (engine 14) |

## 6.4 Selection expression language (`--select`)

Substring filters, `--exact`, `--skip` and `--filter-tag` are the CLI surface (CLI Section 3.4). `--select <expr>` is a **proposed** richer form (pytest `-k` and `-m` combined, Go `-run` with `/` subtests, Gradle test filters); `R13-TEST-01`.

```ebnf
select_expr  = or_expr ;
or_expr      = and_expr , { "or" , and_expr } ;
and_expr     = not_expr , { "and" , not_expr } ;
not_expr     = [ "not" ] , atom ;
atom         = "(" , select_expr , ")" | predicate ;
predicate    = "tag" , "(" , ident , ")"                (* item carries the tag *)
             | "path" , "(" , glob , ")"                (* module path glob: `net::*`, `**::codec` *)
             | "name" , "(" , glob , ")"                (* last id segment glob, including [case] suffix *)
             | "kind" , "(" , kind_name , ")"           (* test | bench | fuzz | kat | verify | concurrent *)
             | "outcome" , "(" , outcome_name , ")"     (* from the last run's history: failed | flaky | slow *)
             | "changed" , "(" , "since" , ":" , rev , ")" ;   (* items whose covered code changed since the revision (Section 13.5) *)
ident        = letter , { letter | digit | "_" } ;
glob         = { glob_char } ;                          (* `*` any segment chars, `**` any segments, `?` one char *)
```

| Rule | Definition |
| :-: | :--- |
| S1 | `and` binds tighter than `or`; `not` tighter than `and`; evaluation is a pure function of registry metadata (plus history for `outcome`), never of test bodies |
| S2 | an unknown predicate name or malformed expression is `ERR_TESTING_SELECT_SYNTAX` with the byte offset; exit class `2` (CLI usage) |
| S3 | `--select` composes with the positional filter by `and`; `--skip` always wins |
| S4 | `--list --select <expr>` prints exactly the items that would run (the selection is observable without running) |
| S5 | `outcome(failed)` selects the last run's failures (pytest `--lf`), `outcome(flaky)` the flaky set, `--failed-first` (pytest `--ff`) reorders instead of filtering |

```text
vetra test --select "kind(test) and tag(net) and not tag(slow)"
vetra test --select "path(net::codec::*) or name(*_roundtrip)"
vetra test --select "outcome(failed)" --fail-fast
vetra test --select "changed(since: origin/main)" --coverage=line
```

---

# 7. EXECUTION: PARALLELISM, ORDERING, DETERMINISM RULES, TIMEOUTS

## 7.1 Mapping onto `$pl`, `$async`, and the execution engine

| Concern | Vetra mechanism | Note |
| :--- | :--- | :--- |
| Test body | one `$routine` per item (engine 1.7), scheduled by the `$worker_pool` of the execution engine ([`../../engines/execution-engine.md`](../../engines/execution-engine.md)) | an `$async` test parks only its routine; the OS thread keeps running other tests |
| Worker count | `--test-threads=<n>` (CLI), `auto` = logical CPUs available to the process (affinity- and cgroup-aware), printed in the run header | pytest-xdist `-n`, `cargo test --test-threads`, Go `-parallel` / `GOMAXPROCS` |
| Pipeline of a run | the run is a `$pl` of stages `discover -> select -> schedule -> execute -> collect -> report` (each stage a `$stage`; the stage boundaries are the only places the runner's own state changes) | the stage list is observable through `vetra test --trace-stages` (proposed) |
| Structured concurrency | a test that spawns routines owns them: leaving the test with an un-awaited routine failing is `ERR_TEST_DETACHED_FAILURE` (engine) | like Go `t.Parallel` + `errgroup`, JUnit `@Timeout` |
| Process isolation | `--isolate=process` runs each item in a child process (engine 16): needed for global-state tests and death tests | pytest-xdist `--forked` (legacy), `pytest-forked` |
| Sharding | `--shard=<i>/<n>`: item `x` belongs to shard `hash64(id(x)) mod n` (SipHash-1-3 with the fixed key of the registry format), so shards are stable under adding unrelated tests | gtest `GTEST_SHARD_INDEX`, `pytest-split`, Bazel `TEST_SHARD_INDEX` |

## 7.2 Scheduling algorithm (normative)

1. Build the selected item list `L` in **declaration order** (module order from the registry, then source order).
2. If `--shuffle`: permute with a Fisher-Yates over the PRNG `splitmix64(run_seed)`, **module-aware** by default (shuffle modules, then items within each module, so `Module` fixtures are still built once per contiguous run); `--shuffle=flat` shuffles items globally.
3. Partition for `--shard`.
4. Assign to workers by **work stealing from a single FIFO**: each worker takes the next ready item whose `@resource` locks can be acquired; an item whose lock is busy is deferred (not skipped) and retried when a lock releases. Deadlock is impossible because an item acquires all its locks atomically in name order (`ERR_TEST_DEADLOCK` stays reserved for deadlocks *inside* user code).
5. Items with `@serial` or `@resource(.., exclusive)` run alone on their resource but never block unrelated items.
6. The run ends when `L` is empty and all workers are idle; `--fail-fast` stops *scheduling* after the first red outcome (running items finish).

Wall-clock order of *completion* is nondeterministic with more than one worker; the **report order is deterministic** (Section 17.1 rule R1): results are emitted sorted by registry position, not by completion time.

## 7.3 Determinism rules (D1-D8)

| Rule | Statement | Mechanism |
| :-: | :--- | :--- |
| D1 | one run seed `S` (u64) is the only entropy source of the harness; it is printed in the header (`--seed` sets it, otherwise it is drawn from the OS once) | header line `seed: 0x...` |
| D2 | per-item seed `S_i = splitmix64(S xor hash64(id_i))`: independent of order, thread count and other items | `TestCtx::seed()` |
| D3 | `SeededRng`, `prop::check`, `Factory::seeded` default, fuzz mutation and mutant order all derive from `S_i` | engine 10.2, 12.3, 3.2 |
| D4 | no wall-clock read in the harness decision path; timeouts use the monotonic clock only for *enforcement* and never feed a result (a timeout outcome is the one place real time changes a result, and it is labelled) | `TimedOut` |
| D5 | environment, cwd, standard streams and temp dirs are per test (engine 1.7) | restored at boundaries |
| D6 | same `(registry, S, --test-threads=1, target)` gives the same sequence of outcomes and byte-identical failure reports | the reproduction contract |
| D7 | with `--test-threads=n > 1` the *set* of outcomes is the same for a race-free suite; a differing set is itself a finding (`--repeat`, Section 16) | flake detector |
| D8 | every failure report ends with a reproduction line: `vetra test <id> --exact --seed=<S> --test-threads=1` | printed by the reporter |

## 7.4 Timeouts (extends engine `--timeout` / `@timeout`)

```vetra
$struct: TimeoutPolicy {
    Duration soft;        # cooperative: CancelToken fires, the routine may clean up (default: the item budget)
    Duration grace;       # after soft: wait for cooperative exit (default 2 s)
    bool     dump_stacks; # on expiry print every routine's stack of the stuck test (default true)
}
```

| Step | Action | Outcome |
| :-: | :--- | :--- |
| 1 | budget elapses (default `60s`, `@timeout`, `--timeout`) | `CancelToken` fires inside the test routine |
| 2 | the routine reaches a suspension point and returns | `TimedOut` with the stacks captured at step 1 |
| 3 | still running after `grace` | the routine is torn down by the scheduler (`$routine` teardown); `$drop` of fixtures runs on a best-effort basis; outcome `TimedOut` plus `W_TEST_TIMEOUT_FORCED` |
| 4 | a *non-cooperative* hang (a native loop that never yields) | only `--isolate=process` can kill it; otherwise the worker is reported `stuck` and replaced |

pytest-timeout's `signal` and `thread` methods are the closest relatives; unlike a signal-based timeout, Vetra's step 3 never interrupts arbitrary instructions.

## 7.5 Fail-fast, repeat, stress, rerun

`--fail-fast` / `--no-fail-fast` (CLI), `--repeat=<n>` and `--stress` (engine 16, proposed `R2-B4-15`), and `@flaky(retries: n)` (engine 1.2). This library adds only the history-backed `--select "outcome(failed)"` (6.4) and `--failed-first`.

## 7.6 Matrix runs (tox / nox concept)

tox and nox create isolated environments and run a command in each. Vetra's equivalent is a **matrix of profiles and targets over one registry**, not virtual environments (there is no per-run dependency install; dependencies are content-addressed in the build cache).

```text
vetra test --matrix "profile=$dev,$release;target=x86_64-linux,aarch64-linux"
```

| Rule | Definition |
| :-: | :--- |
| X1 | `--matrix` (proposed, `R13-TEST-02`) builds and runs the selected items once per Cartesian cell; the cell is part of the report header and of the JUnit `testsuite` name |
| X2 | cells run sequentially by default (builds are the cost); `--matrix-jobs=<n>` runs cells in parallel, each with its own `--test-threads` share |
| X3 | the exit class is the numerically smallest class over all cells (CLI 1.2); a skipped cell (target without an emulator) is reported `SKIPPED(cell)` and never green-by-omission |
| X4 | environment-matrix needs that are not profile/target (Python-version style) are expressed as `@cfg` features (engine 1.2 `@skip_if`) |

---

# 8. PROPERTY-BASED TESTING: STRATEGIES, SHRINKING, EXAMPLE DATABASE, HEALTH CHECKS, STATEFUL TESTING

Engine Section 10 gives `Gen[T]`, `prop::check`, integrated shrinking and the seed persistence file. This section specifies the pieces that make a property engine reliable in practice. The model follows Hypothesis' design (a generator reads from a recorded **choice sequence**; shrinking edits the sequence), which is why `map` and `filter` need no user shrinkers.

## 8.1 Strategy catalogue (additions to engine 10.1)

| Strategy | Meaning | Upstream |
| :--- | :--- | :--- |
| `prop::text(alphabet, len_range)` | strings from a named alphabet (`ascii`, `printable`, `unicode_bmp`, `unicode_all_valid`, `identifier`); invalid UTF-8 is **never** produced by `text` (use `bytes`) | `st.text`, proptest regex strategies |
| `prop::bytes(len_range)` | arbitrary byte vectors | `st.binary` |
| `prop::from_regex(pattern)` | strings matching an RE of `$std::regex` (bounded repetition) | `st.from_regex`, proptest regex |
| `prop::float(range, nan, inf, subnormal)` | floats with explicit flags (default: finite only, subnormals allowed) | `st.floats(allow_nan=, allow_infinity=)` |
| `prop::datetime(range)`, `prop::duration(range)` | `$std::time` values inside a range; leap years and month ends are boosted | `st.datetimes` |
| `prop::sampled_from(slice)` | one element of a slice, shrinks toward index 0 | `st.sampled_from` |
| `prop::just(v)` / `prop::none_of_type()` | constants / the empty case | `st.just`, `st.none` |
| `prop::tuple_of(g1, g2, ..)`, `prop::struct_of[T]({field: g, ..})` | products | `st.tuples`, `st.builds` |
| `prop::permutation(vec)` | a shuffled copy | `st.permutations` |
| `prop::unique_vec(g, len_range)` | no duplicates (rejection with a fast path) | `st.lists(unique=True)` |
| `prop::shared(key, g)` | the same draw reused across several strategies of one case | `st.shared` |
| `prop::deferred(Fn[() -> Gen[T]])` | recursion without infinite types | `st.deferred` |
| `prop::from_trait[T]()` | any type implementing `Arbitrary` (derive: `@derive(Arbitrary)`) | `st.from_type` |

Generator contract: `Gen[T]` is a pure function `(&mut ChoiceSource) -> Option[T]`; `None` is a rejection (counts toward the health check). A generator must not read time, environment or global state (rule D3).

## 8.2 Shrinking contract

```vetra
$cls: "ChoiceSource" {
    $mtd: "draw_u64"(u64 lo, u64 hi) -> u64;        # recorded: the shrinker edits these values
    $mtd: "draw_bool"(f64 p_true) -> bool;
    $mtd: "reject"() -> $void;                      # abandons this case (counts as filtered)
}
```

| Rule | Definition |
| :-: | :--- |
| H1 | the **choice sequence** of a failing case is the list of values drawn from its `ChoiceSource`; replaying it must reproduce the case exactly (the generator is deterministic given the sequence) |
| H2 | shrink passes, in order, until none makes progress or `max_shrink_steps` (default `4096`) is reached: (1) delete a block of choices, (2) zero a choice, (3) binary-search a choice toward its lower bound, (4) sort adjacent choices, (5) swap-reduce. A pass is kept only when the property **still fails** with the same failure kind |
| H3 | "same failure kind" means same `AssertFailure.kind` and same panic message class; a shrink that changes failure kind is rejected, so shrinking never reports a *different* bug than the one found |
| H4 | the result is **locally minimal** w.r.t. H2, not necessarily the global minimum (stated in the report: `shrunk after <k> steps (locally minimal)`) |
| H5 | `@no_shrink` or `PropSettings.shrink = false` skips H2 (useful when the property is expensive) |
| H6 | shrinking runs on the worker that found the failure, one candidate at a time, with the per-case timeout of 10.3 of the engine |

## 8.3 Settings and profiles

```vetra
$struct: PropSettings {
    u32  cases;               # default 100 under $dev, 256 under ci, 5000 under --suite=exhaustive
    u64  seed;                # default: per-item seed S_i (Section 7.3); `derandomize: true` fixes it to a hash of the item id
    bool derandomize;         # same inputs every run, no database use (CI reproducibility)
    u32  max_shrink_steps;    # default 4096
    u32  max_rejects_ratio;   # health check bound, percent, default 90
    Duration case_deadline;   # per case, default 200 ms (health check `TooSlow`)
    bool use_database;        # default true except under derandomize
    bool shrink;              # default true
    $list[HealthCheck] suppress;
}
```

Named profiles (Hypothesis `register_profile`): `dev` (100 cases), `ci` (256 cases, `derandomize: false`, database read-only), `thorough` (5000 cases). The profile is chosen by `vetra test --prop-profile=<name>` (proposed, `R13-TEST-03`) or the build profile default.

## 8.4 Example database

| Property | Definition |
| :--- | :--- |
| Location | `tests/prop/regressions/` (engine 10.2); per property: `<item id>.seeds` (u64 seeds, one per line, already specified) and **`<item id>.choices`** (new: minimised choice sequences, one hex line each) |
| Key | the item id plus the `registry content hash` of the property's generator expression; a changed generator invalidates choice sequences (they are re-tried and dropped when they no longer fail) but never the seeds |
| Replay order | database entries first (newest first), then fresh cases; a replayed entry that passes is kept for `20` further runs then pruned |
| Writing | only on failure and only when `use_database` and the run is not `--hermetic`; written atomically (write-temp-then-rename, `$std::fs`) |
| Sharing | the folder is meant to be committed (small text files); CI runs with a **read-only** database so a failure found by CI is reproducible locally from the printed seed and not hidden by a stale entry |
| Corruption | an unreadable `.choices` line is skipped with `ERR_TESTING_PROP_DB_CORRUPT` as a warning; the property still runs |

## 8.5 `@example`, `assume`, targeting, health checks

```vetra
@example(xs: [])                               # an explicit case, always run first (Hypothesis @example)
@example(xs: [0, 0])
$test: "sort_is_sorted_and_a_permutation" {
    prop::check(gen: prop::vec_of(prop::any[int32](), 0..=64), |Vec[int32] xs| {
        prop::assume(xs.len() < 60);           # reject (not fail) cases outside the property's domain
        $var: Vec[int32] ys <- xs.clone();
        ys.sort();
        assert_true(ys.windows(2).all($lambda(w): w[0] <= w[1]), "sorted");
        assert_eq(multiset(&xs), multiset(&ys));
    });
}
```

| Facility | Definition |
| :--- | :--- |
| `prop::assume(c)` | `c == false` rejects the case; counts toward the reject ratio |
| `prop::target(label, score)` | guides the search toward higher `score` (Hypothesis `target()`); the search keeps the best cases per label and mutates them (a simple hill climb; no coverage feedback) |
| `prop::note(text)` / `prop::event(label)` | text printed only for the *final* failing case; named events counted in the report statistics (Hypothesis `note`, `event`) |
| `HealthCheck::FilterTooMuch` | reject ratio above `max_rejects_ratio` after at least `20` attempts (also engine `ERR_TEST_PROP_FILTER_TOO_STRICT`) |
| `HealthCheck::TooSlow` | generating (not running) a case exceeds `case_deadline` for 5 consecutive cases |
| `HealthCheck::DataTooLarge` | a single generated value exceeds `4 MiB` (rendered or in-memory estimate) |
| `HealthCheck::NondeterministicProperty` | replaying the recorded choice sequence of a case yields a different outcome (the property reads hidden state) |
| `HealthCheck::ExampleTooLarge` | a base `@example` exceeds the size bound |

A tripped health check is `ERR_TESTING_PROP_HEALTH_CHECK` (outcome `Error`, with the check name); it is suppressible only per property via `PropSettings.suppress`, never globally.

## 8.6 Stateful (model-based) testing

A stateful test drives random **command sequences** against the system under test and a simple **model**, checking agreement after each step (Hypothesis `RuleBasedStateMachine`, proptest-state-machine, QuickCheck state machines).

```vetra
$trait: StatefulModel {
    $type: Command;                                   # an enum of operations, with `Arbitrary` or an explicit generator
    $type: Sut;                                       # the real system
    $fn: "init_sut"() -> Self::Sut;
    $fn: "init_model"() -> Self;
    $fn: "commands"($ref self) -> Gen[Self::Command]; # may depend on the model state (preconditions by construction)
    $fn: "precondition"($ref self, $ref Self::Command c) -> bool;
    $fn: "apply"(&mut self, &mut Self::Sut sut, Self::Command c) -> $void;   # applies to both and asserts the observable result
    $fn: "invariant"($ref self, $ref Self::Sut sut) -> $void;                # checked after every step
}
$fn: "check_stateful"[M: StatefulModel](u32 max_steps = 50, PropSettings s = PropSettings::default()) -> $handle[PropReport];
```

Rules: a failing run is shrunk by removing commands (as H2 pass 1, with `precondition` re-checked) and by shrinking command arguments; the report prints the minimal command list as a replayable `$test` skeleton; `Sut` setup/teardown follows the fixture rules (F1); a model with no applicable command at a state ends the run normally, and a model with *no rule applicable at the start* is `ERR_TESTING_STATEFUL_NO_RULE`. The deterministic `$stmac` testing hooks (reachability, transition coverage, fault injection) of engine 5.2 are the specialised instance for `$stmac`.

## 8.7 Seeds and reproducibility

A property failure prints `seed: <S_i>`, `case: <k>`, the choice-sequence hex, and the reproduction line `vetra test <id> --exact --seed=<S> --prop-case=<k>` (engine 10.3). With `derandomize: true` the same inputs are generated on every run (reviewable CI behaviour); without it every run explores new inputs and the database turns past finds into permanent regressions.

---

# 9. MOCKING, SPYING & PATCHING UNDER THE OWNERSHIP MODEL

Engine Section 12 gives `@mock` trait doubles (expectations, matchers, strict vs lenient). This section specifies spies, call records, and patching. The central constraint is Vetra's ownership model: **a double cannot keep a borrowed argument, and a moved argument is gone**.

## 9.1 Call records and argument capture

| Argument form | What the record can hold | Rule |
| :--- | :--- | :--- |
| `T` by move (`$own`) | the **`Debug` rendering** taken at call time; the value itself is moved into the callee as usual | unless the mock is declared `@mock(capture: clone)` and `T: Clone`, in which case a clone is stored (`$list[T]` in `calls()`) |
| `$ref T` (shared borrow) | the `Debug` rendering at call time, or a clone with `capture: clone`; **never** the reference (it would outlive the borrow: compile error `E1-borrow`-class if attempted) | borrow rules need no special case |
| `&mut T` | the `Debug` rendering before and after the call (`before`, `after`) | the double may mutate through the reference when `returns` supplies a closure taking `&mut T` |
| `Copy` types | the value | no rendering needed |
| return value | produced by `returns(v | $lambda(args))`; moved out on the call; a double with no `returns` for a non-`Default` type panics `strict` (engine 12.1) |

```vetra
$struct: CallRecord {
    str   method;               # "send"
    u64   seq;                  # global call sequence within the double (0-based)
    $list[str] args_debug;      # one rendering per argument (redacted for $secret values)
    Option[$list[Any]] args_cloned;   # present only with capture: clone
    u64   tc_coord;             # monotonic time coordinate when the clock is the MockClock
}
$cls: "Spy"[F] {
    $static $mtd: "wrap"(F f) -> Spy[F];                      # forwards to `f`, records every call; F is Fn[(A..) -> R]
    $mtd: "calls"() -> $ref $list[CallRecord];
    $mtd: "call_count"() -> u64;
    $mtd: "last"() -> Option[$ref CallRecord];
    $mtd: "reset"();
}
```

A **spy** records and forwards (pytest-mock `mocker.spy`, Mockito `spy`); a **mock** replaces (`@mock`). A spy borrows nothing from its target: `Spy::wrap` takes the closure by value.

## 9.2 Verifying calls

```vetra
$fn: "assert_called"[F]($ref Spy[F], $list[$ref Matcher[Any]] args = []) -> $void;
$fn: "assert_called_times"[F]($ref Spy[F], u64 n) -> $void;
$fn: "assert_called_in_order"(Slice[$ref CallRecord] calls, Slice[str] methods) -> $void;     # across several doubles, by `seq`
$fn: "assert_not_called"[F]($ref Spy[F]) -> $void;
```

Mock expectations (`expect(..).times(..)`) are verified at `$drop` of the mock (engine 12.1, `ERR_TEST_MOCK_UNMET`). A mock that is `forget`-ed or leaked is itself reported by the end-of-test leak check.

## 9.3 Patching with `@seam`

Python patches names in module namespaces at run time (`unittest.mock.patch`, `monkeypatch.setattr`). Vetra modules are immutable after link, so patching is limited to **declared seams**.

```vetra
@seam
$fn: "now_utc"() -> Instant {                  # production code: one attribute, no other change
    $ret SystemClock::now();
}

$test: "report_stamped_with_patched_time" {
    $var: PatchGuard g <- $std::testing::seam::patch(now_utc, $lambda(): Instant::from_unix(1_700_000_000));
    assert_eq(make_report().stamp, Instant::from_unix(1_700_000_000));
}                                               # g dropped: the original is restored
```

| Rule | Definition |
| :-: | :--- |
| SM1 | `@seam` on a `$fn` is honoured only in the `test` profile: there the function is compiled with an **indirect call through a per-routine overlay table**; in `$release` the attribute is stripped and the call is direct (zero cost, nothing patchable in production) |
| SM2 | `patch(seam, replacement)` requires `replacement` to have **exactly the seam's signature** (checked by the compiler: this is `create_autospec` as a type rule, not a run-time arity check) |
| SM3 | the overlay is **per test routine** (and routines it spawns through the test's structured scope): two parallel tests can patch the same seam differently without `@serial` |
| SM4 | patching an item that is not a `@seam` is `ERR_TESTING_SEAM_UNDECLARED` (a compile error when the target is a constant path) |
| SM5 | two live `PatchGuard`s on the same seam in one routine nest LIFO; dropping out of order is `ERR_TESTING_PATCH_CONFLICT` |
| SM6 | seams cannot patch generic items per instantiation, `$const` items, or methods called through a `$dyn` vtable (use `@mock` on the trait instead) |
| SM7 | prefer a trait + `@mock` for anything with more than one call site; use `@seam` for free functions that reach the outside world (clock, random, env) where adding a parameter is intrusive |

## 9.4 Mapping `unittest.mock` and friends

| Python tool | Purpose | Vetra |
| :--- | :--- | :--- |
| `Mock`, `MagicMock` | any attribute, any call | not provided: an unknown member is a compile error (Section 9.5) |
| `Mock(spec=...)`, `create_autospec` | restrict to the real interface and arity | `@mock` on a `$trait`: interface and signatures come from the trait, checked at compile time |
| `patch("mod.name")`, `patch.object`, `patch.dict` | replace a name for the duration of a block | `patch(seam, f)` (9.3); environment dict: `EnvGuard`; `patch.dict(os.environ)` equals `EnvGuard::set` |
| `side_effect`, `return_value` | scripted results | `.returns(v)` and `.returns($lambda ...)`; sequences: `.returns_seq([a, b, c])` |
| `assert_called_with`, `call_args_list` | verify calls | `expect(..).with(..)`, `Spy::calls`, `assert_called` |
| `AsyncMock` | mock an `async def` | `@mock` on an `$async $fn` of a trait (engine 12.1: ready or pending `$handle`) |
| `mock_open` | fake a file | `FakeFs` (Section 11.2) |
| `pytest-mock` `mocker` | patch with automatic undo | the `PatchGuard` / `EnvGuard` RAII guards (undo is `$drop`) |
| `responses`, `respx`, `requests-mock` | fake HTTP client | `FakeNet` HTTP routes (Section 11.3) |

## 9.5 Why there is no `MagicMock`

A double that answers every member silently turns typos into passing tests (`mock.assert_calld()` passes because `assert_calld` is just another attribute; Python 3.5+ added a guard for names starting with `assert`, but only for those). Vetra generates doubles from a trait, so a member that the trait does not have **does not compile**.

---

# 10. SNAPSHOT & GOLDEN TESTING (INLINE SNAPSHOTS, SERIALIZERS)

Engine Section 11 defines `assert_snapshot`, the `.snap` file format, the `--snapshots=review|accept|reject|check` workflow and redaction. Added here:

## 10.1 Inline snapshots

```vetra
$test: "version_banner_is_stable" {
    assert_inline_snapshot(render_banner(), "vetra 1.0.0 (stage 3)\ntarget: x86_64-linux");
}
```

`vetra test --snapshots=accept` **rewrites the string literal in the source file** (a source edit located by the span table; `ERR_TESTING_INLINE_SNAPSHOT_REWRITE` when the literal is not a plain string literal at the recorded span or the file changed since compilation). The rewrite is a single minimal text replacement; the formatter (`vetra fmt`) is run on the touched hunk only. insta's `assert_snapshot!` inline form and Jest's `toMatchInlineSnapshot` are the models.

## 10.2 Serializer trait

```vetra
$trait: SnapshotRender[T] {
    $fn: "render"($ref self, $ref T v) -> str;          # deterministic, newline-normalised (LF), no trailing spaces
    $fn: "extension"($ref self) -> str;                  # "snap", "json", "hex", "txt"
}
$fn: "assert_snapshot_with"[T](str name, $ref T v, $ref SnapshotRender[T] r) -> $void;
```

Built-in renderers (engine 11.1): `render::debug`, `render::json`, `render::hex`, `render::table`. Rule: a renderer must be a pure function of its input; map-like values render with **sorted keys** (otherwise `W_TEST_SNAPSHOT_NONDETERMINISTIC`).

## 10.3 Directory-tree snapshots

`assert_tree_snapshot(name, dir)` renders a directory as a sorted listing (`path  mode  size  sha256-prefix`) plus text bodies below a size limit (`16 KiB`), for generator and installer tests. Absolute paths and timestamps are redacted by default.

## 10.4 Review hygiene

An accepted snapshot is a reviewable diff of a `.snap` file; `--snapshots=check` (CI default) never writes and treats an **unreferenced** `.snap` file as `W_TEST_SNAPSHOT_STALE`. GUI/image snapshots with `SSIM` thresholds are in [`std-devtools-gui-library.md`](../devtools/std-devtools-gui-library.md) (engine header).

---

# 11. TEST DOUBLES FOR TIME, FILESYSTEM & NETWORK

Engine 12.2-12.3 name `MockClock`, `SeededRng`, `MemFs`, `FakeNet`, `FakeRng`, `FakeEnv`, `FakeProc`. This section fixes their contracts against the std modules they replace. Production code depends on **traits** (`Clock`, an fs/net backend), tests supply doubles.

## 11.1 Time ([`std-time-library.md`](std-time-library.md))

```vetra
$cls: "MockClock" {                                 # implements $std::time::Clock (engine 12.3: now, advance, set)
    $static $mtd: "at"(Instant t) -> MockClock;
    $mtd: "advance"(Duration d) -> $handle[$void];  # fires due timers in (deadline, creation order)
    $mtd: "set_autoadvance"(bool on);               # when true, an idle runtime (all routines parked on timers) jumps to the next deadline
    $mtd: "pending_timers"() -> u64;
}
```

| Rule | Definition |
| :-: | :--- |
| C1 | **auto-advance**: with `set_autoadvance(true)`, a test that `await`s `sleep(10s)` completes instantly in real time because the scheduler advances the mock clock when every routine is parked on a mock timer (tokio `time::pause`/`advance`; the survey's `freezegun` is the Python equivalent, which patches `datetime` globally; Vetra injects instead) |
| C2 | with auto-advance off, a parked-forever test is reported `ERR_TEST_DEADLOCK` only when no timer is pending (engine) |
| C3 | the monotonic and the wall clocks are separate (`Clock::monotonic`, `Clock::realtime`); `set` moves wall time only, `advance` moves both |
| C4 | a `MockClock` never reads the host clock; a code path that bypasses the injected clock is found by `--hermetic` (`clock_real` capability denied) |
| C5 | timeouts of the harness itself (Section 7.4) always use the host monotonic clock, never the mock |

## 11.2 Filesystem ([`std-fs-library.md`](std-fs-library.md), [`std-io-library.md`](std-io-library.md))

```vetra
$cls: "FakeFs" {                                     # in-memory $std::fs backend (engine `MemFs` is its default configuration)
    $static $mtd: "new"() -> FakeFs;
    $mtd: "write_file"(str path, Slice[uint8] bytes) -> Result[$void, IoError];
    $mtd: "fail_next"(FsOp op, str path_glob, IoError e);      # the next matching operation fails once with `e`
    $mtd: "fail_always"(FsOp op, str path_glob, IoError e);    # until `clear_faults`
    $mtd: "set_latency"(FsOp op, Duration d);                  # advances the injected clock, never sleeps
    $mtd: "snapshot"() -> FsImage;                             # for before/after comparison and rollback
    $mtd: "ops"() -> $ref $list[FsEvent];                      # ordered log: (op, path, bytes, result)
}
$enum: FsOp : u8 { Open = 0, Read = 1, Write = 2, Fsync = 3, Rename = 4, Unlink = 5, Mkdir = 6, Stat = 7, ReadDir = 8, Lock = 9 }
```

Contract: semantics match `$std::fs` (atomic rename, `fsync` ordering is **recorded** so a test can assert write-then-fsync-then-rename); permission and case-sensitivity are configurable per `FakeFs::with_profile(posix | windows | macos_ci)`; a code path that opens a real path while a `FakeFs` is injected is not intercepted (only `--hermetic` flags filesystem access outside `TempDir`). Real-filesystem tests use `TempDir` (engine 1.5).

## 11.3 Network and services

```vetra
$cls: "FakeNet" {                                    # loopback fabric with deterministic faults (engine 12.2)
    $static $mtd: "new"(u64 seed) -> FakeNet;
    $mtd: "listen"(str addr) -> $handle[Result[FakeListener, IoError]];
    $mtd: "link"(str from, str to, LinkProfile p);             # latency, jitter, loss %, reorder %, bandwidth, partition
    $mtd: "partition"(Slice[str] side_a, Slice[str] side_b);   # until `heal`
    $mtd: "heal"();
    $mtd: "http_route"(str method, str path_glob, Fn[(&HttpRequest) -> HttpResponse] handler);   # fake HTTP server for client tests
}
$struct: LinkProfile { Duration latency; Duration jitter; f64 loss_pct; f64 reorder_pct; u64 bytes_per_sec; }
```

All randomness (jitter, loss, reorder) draws from the seed given at construction (rule D3), and delays use the injected clock, so a lossy-network test is exactly reproducible. Real sockets in tests bind to port `0` and use `free_port()` (engine 1.7); loopback tests that need it use `@serial` or `@resource`.

`ServiceFixture` (container/process fixtures; the testcontainers idea) is a `Session`-scope fixture that starts a disposable service through `$std::process` (or the virtualization plane when the host has it), waits for a readiness probe, and tears down in `$drop`; it requires `@requires_capability("proc")` and is specified only as a hook (`R13-TEST-09`): the product runner does not start containers by itself.

---

# 12. BENCHMARK TESTS

`$bench` items, `black_box`, statistics and the regression gate are specified in engine Section 2 and the statistical engine in [`std-profiler-library.md`](std-profiler-library.md) Section 11B. Do not duplicate them; this section covers **performance assertions inside tests** (pytest-benchmark's `benchmark` fixture and `--benchmark-compare-fail`, Go `testing.B` plus `benchstat`).

| Need | Mechanism | Determinism |
| :--- | :--- | :--- |
| a timing report, no assertion | `$bench` (engine 2.1); `vetra bench --save-baseline / --compare` (CLI) | statistical; never fails a plain `vetra test` |
| a CI gate on regressions | `vetra bench --compare=main --noise-threshold=5` (engine 2.3 step 5) | Mann-Whitney and threshold |
| a **budget assertion in a test** | `bench::assert_within_budget` | prefers **instruction counts** (PMU `instructions`) over time; falls back to a time budget with a wide margin and tag `perf` |
| scaling law (`O(n log n)`) | `profiler::estimate_complexity` inside a `$test` tagged `perf` | `R^2` threshold |

```vetra
$struct: Budget {
    Option[u64] max_instructions;     # deterministic where the PMU is available
    Option[u64] max_allocations;      # from the allocation profiler; fully deterministic
    Option[Duration] max_p99;         # time budget: only with tag `perf`
}
$async $fn: "measure"[R](str label, Fn[() -> R] f, u32 iterations = 1000) -> BenchStats;       # same engine as $bench; returns, never prints
$fn: "assert_within_budget"($ref BenchStats s, $ref Budget b) -> $void;       # fails with the measured vs budgeted values
```

Rules: (1) a time budget is only legal in a test tagged `perf` (the tag is `default_deselect`, Section 6.2) so a loaded CI machine never turns a unit run red; (2) allocation and instruction budgets are portable across machines up to the compiler/target, and are the recommended form; (3) with `W_BENCH_NO_PMU` (engine 2.2) an instruction budget degrades to `Skipped(no pmu)`, never to a pass; (4) `measure` runs in the benchmark pinned-worker class and is not run concurrently with other tests (implicit `@resource("bench_cpu", exclusive)`).

---

# 13. COVERAGE MEASUREMENT

Instrumentation, line / branch / region / `$stmac` kinds, formats and `--coverage-min` are engine Section 13.1 and CLI 3.4. coverage.py's model is the reference for the vocabulary (statements, arcs, contexts). Added here:

## 13.1 Kinds and their definitions

| Kind | Unit counted | On by default | Notes |
| :--- | :--- | :-: | :--- |
| `line` | executable source lines | yes | the only kind on by default (correction T2) |
| `branch` | each outcome of `$if`, `$match` arm, `&&`/`||` operand, `$for`/`$while` entry and exit | no | arcs, as in coverage.py `branch = true` |
| `region` | source ranges (LLVM source-based coverage style) | no | handles several statements per line and macro-like expansions |
| `stmac` | declared `$stmac` transitions taken | no | engine 5.2 |
| `path` | distinct **bounded acyclic paths** through one function (loops counted as taken 0, 1, many) | no | proposed: `--coverage=path[:k]`, `k` = max paths per function (default `64`); beyond `k` the function is reported `path_unbounded` instead of a percentage (`R13-TEST-04`) |
| `mcdc` | modified condition/decision coverage: every condition of a decision shown to independently change the outcome | no | for safety-critical profiles; `--coverage=mcdc` over decisions with at most `8` conditions (DO-178C level A style) |

## 13.2 Contexts (which test covered this line)

`--coverage-contexts=test` records, per covered line or arc, the **set of item ids** that executed it (coverage.py `dynamic_context = test_function`). The cost is a bit set per counter (about `1 bit` per test per counter at report time; counters keep their `u32` hot-path form, and contexts are attributed by a per-test snapshot/delta, so the hot path does not change). Contexts enable: (a) "which tests cover this function" lookups, (b) mutation scheduling (Section 14.2), (c) `--select "changed(since: ..)"` (13.5).

## 13.3 Merge rules

Worker tables merge by adding counters of identical `(unit_hash, region_id)` (engine 13.3). Additional rules: (M1) merging runs from different **profiles** is allowed only for `line` and `region` kinds keyed by source range, never for `branch`/`path` (different lowering gives different regions); a mismatch is `ERR_TESTING_COVERAGE_MERGE_MISMATCH`; (M2) merging is commutative and associative (a CI matrix can merge in any order); (M3) a `.vcov` file stores the source file SHA-256 per unit, and a unit whose source changed between runs is dropped with a warning (engine 13.3).

## 13.4 Exclusions

`@no_coverage` (engine 10 header) excludes an item; `$coverage_off` / `$coverage_on` regions are **not** provided (coverage.py `# pragma: no cover` comments are the model, rejected because comment-driven exclusion is invisible to the compiler). Exclusions are listed in every report (`excluded: <n> items`) so they cannot hide silently.

## 13.5 Diff coverage and reports

`--coverage-since=<rev>` computes coverage **only over lines changed** relative to `rev` (diff-cover style) and applies `--coverage-min=diff:90`. Report formats are those of engine 13.1 (`lcov`, `cobertura`, `json`, `html`, `sarif`); the `json` schema is `{ "format": "vcov-json/1", "files": [{ "path", "sha256", "lines": [{n, hits, contexts?}], "branches": [..], "summary": {...} }], "totals": {...} }`. Exit class `4` below a floor.

---

# 14. MUTATION TESTING

Operators, `--mutate`, the score and `--mutation-min` are engine Section 13.2-13.3. Mutation testing asks "would my tests notice if this code were slightly wrong?" (mutmut and cosmic-ray apply AST-level mutations to Python source and rerun the suite; PIT does it on JVM bytecode; cargo-mutants on Rust source). Vetra mutates **VIR** with a source map, so no source file is rewritten and no mutant needs a separate compile of the whole program.

## 14.1 Operator catalogue (ids stable for reports and suppressions)

| Id | Family | Mutation | Typical equivalent-mutant risk |
| :--- | :--- | :--- | :--- |
| `MUT-REL-01` | relational | `<` -> `<=`, `<=` -> `<`, `>` -> `>=`, `>=` -> `>` | boundary inside a loop bound already guarded elsewhere |
| `MUT-REL-02` | relational | `==` -> `!=`, `!=` -> `==` | low |
| `MUT-ARI-01` | arithmetic | `+` <-> `-`, `*` <-> `/`, `%` -> `*` | `x + 0`, `x * 1` forms |
| `MUT-BOO-01` | boolean | `&&` <-> `||` | short-circuit order with pure operands |
| `MUT-BOO-02` | boolean | negate a guard (`c` -> `!c`) | none |
| `MUT-CON-01` | constant | `n` -> `n + 1`, `n` -> `n - 1`, `0` <-> `1`, `true` <-> `false` | constants used only in logging |
| `MUT-DEL-01` | deletion | remove a statement (not a declaration) | statements with no observable effect |
| `MUT-RET-01` | return | replace `$ret v` with `$ret Default` | functions already returning the default |
| `MUT-ARM-01` | `$match` | remove an arm / swap arm bodies | unreachable arms |
| `MUT-BND-01` | bounds | off-by-one on range ends and slice bounds | ranges over empty inputs |
| `MUT-ERR-01` | errors | replace `?` by `.unwrap()`-style unconditional forward, or swallow an `Err` | none; high value |
| `MUT-ORD-01` | concurrency | drop a `$sync`/ordering annotation to the weakest legal one | needs `$test_concurrent` to kill |

## 14.2 Scheduling and cost control

1. **Baseline first.** The suite must be green (and non-flaky, `--repeat=2`) before any mutation: a red baseline is `ERR_TESTING_MUTATION_BASELINE_RED` (mutation scores over a failing suite are meaningless).
2. **Targeted test selection.** For each mutant, run only the tests whose coverage context (13.2) includes the mutated line, in ascending historical duration order; the first failing test kills the mutant and stops the run for it.
3. **Timeouts.** A mutant whose run exceeds `3x` the covering tests' baseline is counted *killed by timeout* (engine 13.3; an infinite loop is a detected behaviour change).
4. **Survivors.** A mutant with no covering test is `not_covered` (reported separately; it is a coverage gap, not a weak test); a covered mutant that no test kills is `survived` and is listed with span, operator id, original and mutated text.
5. **Incremental cache.** The result of `(function VIR hash, operator id, mutant index, covering test set hash)` is cached in `target/mutate/`; a re-run recomputes only mutants whose function or covering tests changed.
6. **Parallelism.** Mutants run as ordinary items on the scheduler (Section 7), each mutant in a private `$vmem` arena over the already-built test image; mutant order is shuffled with `S_i` (rule D3), so a time-boxed run samples uniformly.
7. **Equivalent mutants** cannot be decided in general; `@no_mutate("reason")` on an item or `mutation.ignore: [MUT-CON-01@logging]` in the manifest excludes them, and the report counts exclusions.

## 14.3 Score and gate

`score = killed / (total - not_covered - suppressed - suspected_equivalent)`; `--mutation-min=<ratio>` fails the run (exit `4`) below the floor. A ratio gate for the whole code base is a poor target (coverage-style 100% chasing); the recommended use is **diff mutation testing**: `--mutate --since=<rev>` mutates only changed functions (the same changed-set as 13.5).

```text
vetra test --mutate --since=origin/main --mutation-min=0.80
```

---

# 15. FUZZ TARGETS AS TESTS

Fuzz targets, corpus, dictionaries, minimisation and sanitizers are engine Section 3. A fuzzer is **not** a replacement for property tests: a property test checks a stated law over *typed* generated values in a fixed time budget on every commit; a fuzzer explores **byte-level** inputs guided by coverage feedback over a long budget and is usually run out-of-band. Both are used; this section connects the fuzzer to the ordinary test run.

| Mechanism | Definition |
| :--- | :--- |
| Corpus replay as a test | every `$fuzz` target also runs as a `$test` item `<target>[corpus]` that replays all inputs of `tests/fuzz/corpus/<target>/` and `tests/fuzz/artifacts/<target>/` once (Go native fuzzing runs `testdata/fuzz` seeds in `go test` the same way). Cost is bounded by the corpus size; `--cmin` keeps it small |
| Promotion | `vetra fuzz --promote=<artifact>` writes the minimised crashing input into `tests/fuzz/artifacts/<target>/` **and** emits a named regression `$test` skeleton (`<target>_regression_<hash8>`) that calls the target body on the embedded bytes, so the bug stays fixed without the corpus folder |
| Seeds | `@fuzz_seed(b"...")` on a `$fuzz` target adds a literal seed; seeds are part of the registry |
| Structure-aware | `Arbitrary` values (engine 3.3); the same type may be used with `prop::from_trait` so one `Arbitrary` implementation serves both tools |
| Budget in CI | `vetra fuzz <target> --max-time=60s --seed=<S>` (CLI); exit `10` writes an artifact |
| Basics (for the unfamiliar) | *coverage-guided*: the engine keeps inputs that reach new code edges and mutates them; *oracle*: a panic, a sanitizer report, a timeout or a failed assertion; *minimisation*: delta-debugging to the smallest crashing input; *dictionary*: tokens that guide mutation of text formats |

---

# 16. FLAKY TESTS, QUARANTINE & ORDER-DEPENDENCE BISECTION

Policy (`--repeat`, `--stress`, `@flaky`, `tests/quarantine.yml`, `--hermetic`) is engine Section 16. Added: the **history** and the **verdict**.

## 16.1 History database

Each run appends one JSON line per item to `target/test/history.jsonl`: `{ "id", "outcome", "dur_ms", "seed", "threads", "rev", "cell" }`. The file is a local cache (never committed) used by `--select "outcome(...)"`, `--failed-first`, duration-ordered scheduling and the verdict below.

## 16.2 Verdict

```vetra
$enum: FlakeVerdict : u8 { Stable = 0, FlakyNondeterministic = 1, OrderDependent = 2, ResourceContention = 3, TimeDependent = 4, Unknown = 5 }
$async $fn: "classify"(str id, $ref FlakeConfig cfg) -> FlakeReport;
```

| Experiment (each is a bounded rerun) | Result | Verdict |
| :--- | :--- | :--- |
| `n` isolated reruns (`--isolate=process`, `--test-threads=1`, fixed seed) all agree | pass or fail every time | `Stable` |
| same, fixed seed, outcomes differ | in-test nondeterminism (hidden entropy, unordered iteration, time) | `FlakyNondeterministic`; re-run under `--hermetic` and the `MockClock`: if it then stabilises, `TimeDependent` |
| isolated pass, fails with neighbours | order-dependence: run the bisection of 16.3 | `OrderDependent` |
| isolated pass, fails only with `--test-threads>1` | shared resource: list the `@resource` candidates from the failing co-runners | `ResourceContention` |
| none of the above reproduces | `Unknown` (reported with the failing seeds) |

## 16.3 Order-dependence bisection

`vetra test --bisect-order=<id>` (proposed, `R13-TEST-05`) takes a failing order `[t1 .. tn, victim]` from the history, then by delta debugging over the **prefix set** finds a minimal subset of earlier tests that makes `victim` fail, and prints it (pytest-randomly plus `pytest-bisect-tests`, Gradle's test-order retry). Complexity `O(k log n)` runs for `k` polluters. Because Vetra isolates mutable globals (engine 1.7, `ERR_TEST_SHARED_STATE`), the remaining polluters are `$shared_test_state` items and `--isolate=thread` leaks; the result names the shared item.

## 16.4 Rules

(1) a verdict other than `Stable` never silently greens a test; (2) `@flaky` is allowed only with an issue reference string (`@flaky(retries: 2, issue: "VTR-123")`, `issue` required under `--profile ci`); (3) quarantine entries expire (engine rule 4) and the expiry check runs in `vetra test` itself, not in a separate job.

---

# 17. REPORTING: CONSOLE, TAP, JUNIT XML, JSON LINES, EXIT CODES

Flags and the format list are engine Section 15 and CLI 3.4. This section fixes the **event model** all formats are projections of.

## 17.1 Event model and ordering

```vetra
$enum: EventKind : u8 {
    SuiteStarted = 0, ItemStarted = 1, ItemOutput = 2, ItemFinished = 3,
    SuiteFinished = 4, BenchSample = 5, CoverageReady = 6, DiagnosticEmitted = 7
}
$struct: ItemFinished {
    str id; TestOutcome outcome; u64 dur_ns; u32 attempt; u64 seed;
    Option[AssertFailure] failure; Option[str] error_chain; $list[str] secondary_diagnostics; str stdout; str stderr;
}
$trait: ReportSink {
    $async $fn: "event"(&mut self, $ref Event e) -> Result[$void, TestingLibError];
    $async $fn: "finish"(&mut self, $ref SuiteReport r) -> Result[$void, TestingLibError];
}
```

| Rule | Definition |
| :-: | :--- |
| R1 | **deterministic order**: sinks receive `ItemFinished` events sorted by registry position, buffered until all earlier positions finished (a bounded reorder window of `4 x threads`; a stalled earlier item is reported as `ItemStarted ... running` heartbeat lines in the console sink only) |
| R2 | stdout/stderr of an item are captured into the item's event, never interleaved with another item's lines |
| R3 | `$secret` values and values matching `redact:` rules never reach any sink (rule I4); a sink write failure is `ERR_TESTING_REPORT_SINK` (the run continues; the exit class becomes `1`'s infrastructure class only if no result was lost) |
| R4 | every sink is a pure function of the event stream, so JUnit/TAP/JSON for the same run are consistent |

## 17.2 Projections

| Format | Mapping |
| :--- | :--- |
| Console | header (`seed`, threads, target, profile, filter), per item `ok / FAILED / ERROR / skipped / xfail / XPASS / FLAKY`, failures with diff, footer `N passed; M failed; ...; T s` and the reproduction line (D8). Colour only on a terminal without `NO_COLOR` |
| JSON Lines | one `Event` per line; stable key order; `{"event":"item_finished","id":"..","outcome":"failed","dur_ns":..,"seed":..,"failure":{"kind":"eq","expr":"a == b","left":"..","right":".."}}`; schema version in `suite_started` (`"schema":"vtest-events/1"`) |
| JUnit XML | `testsuite` per module (or per matrix cell), `testcase` with `classname` = module path and `name` = item name plus `[case]`, `time` in seconds; `Failed` -> `<failure message= type=>`, `Error` and `TimedOut` -> `<error>`, `Skipped`/`Ignored`/`XFailed` -> `<skipped message="xfail: ...">`, `XPassed` strict -> `<failure>`, `Flaky` -> passed with `<system-out>` note and a property `flaky=true`; stdout/stderr in `system-out`/`system-err` (this is the format Jenkins, GitLab, GitHub Actions and Surefire consume) |
| TAP 14 | `TAP version 14`, `1..N` plan, `ok n - id`, `not ok n - id` with a YAML diagnostic block (`message`, `severity`, `at`), `# SKIP reason` for skipped/ignored, `# TODO reason` for xfail |
| SARIF 2.1.0 | failures as results with the assertion span (engine 15) |

## 17.3 Exit codes (transcribed from the CLI document, Section 1.2)

`0` all green; `4` any red outcome, strict XPASS, flaky without `--allow-flaky`, timeout, regression, coverage/mutation floor missed; `5` `$vmem`/ECC/`PWR_FAIL` trap in a test process; `10` fuzz artifact written; `11` doctest failure of `vetra doc --test`; `1` compile error; `2` flag error (including `ERR_TESTING_SELECT_SYNTAX`); `0` plus `W_CLI_NO_TESTS` when nothing matched (`--fail-if-empty` makes it `4`). The smallest applicable class wins, except traps and signals (CLI 1.2). pytest's own codes (`1` failures, `2` interrupted, `3` internal error, `4` usage, `5` no tests) are *different*; migration scripts must remap (Section 23.1).

---

# 18. DOCTESTS OF `vetra` FENCES

A doctest is a fenced code example inside documentation that is **compiled and run** so the documentation cannot rot. Sources: (a) fences inside the `$doc` text of an item ([`../../conventions/constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md) Section 9.2), reported under the synthetic module `doc::<item>` by `vetra test --doc`; (b) fences in the Markdown documents of a package (`vetra doc --test`, exit `11` on failure; CLI 1.2, 3.3). Python's `doctest` (interactive `>>>` transcripts) and rustdoc (fenced blocks wrapped into `fn main`) are the two models; Vetra follows rustdoc, because Vetra examples are real programs, not shell transcripts.

## 18.1 What counts as a block

Exactly the rule of the repository tool `doc_examples.awk`: a fence that starts in column one with the info string **exactly** `vetra`. Indented fences (under a list item) are displayed but not run. Blocks in `text`, `yaml`, `json`, `ebnf`, `mermaid` fences are never run.

## 18.2 Block classes and how each is treated

The classifier of the repository tooling (`vetra/tests/tools/doc_examples.awk`, `gate_keywords.table`, `rungs.table`) is the specification of the classes; the product doctest runner reuses it unchanged so the repository census and the product agree.

| Class | Rule (first match wins) | Doctest treatment |
| :--- | :--- | :--- |
| `pseudo` | a line consisting only of `...` | skipped (`SKIPPED(pseudo)`) |
| `gated` | the code uses a construct above the compiler rungs available today (`$match`, floats, generics, `$cls`, `$stmac`, `$async`, `$vmem`, `$trait`, `$comptime`, `$lambda`, ...) | skipped with the gate named (`SKIPPED(G7:$stmac)`); becomes **mandatory** the moment the rung's state in `rungs.table` turns `available` (the same rule `cover.sh` enforces for `gated:<rung>` manifest rows); never silently green |
| `program` | a top-level `$fn:"main"` (or `$main`) | compiled and run as a program; exit status `0` expected |
| `test` | contains `$test:` | compiled as a test item |
| `module` | top-level `$import` / `$export` / functions other than main | compiled (type-checked), not run |
| `decl-only` | type, trait, constant or alias declarations | compiled |
| `fragment` | statements or expressions | wrapped into a `$test` body and run |

## 18.3 Directives (first-line comments of a block)

Directives are comments (`# doctest: ...`) in the **first line** of a block, so they are invisible to a reader of rendered documentation and need no change to the fence info string (which must stay exactly `vetra`). Several directives are comma-separated.

| Directive | Meaning | Python `doctest` / rustdoc equivalent |
| :--- | :--- | :--- |
| `skip` | do not compile or run | `# doctest: +SKIP`, rustdoc `ignore` |
| `no_run` | compile (type-check) only | rustdoc `no_run` |
| `compile_fail(E1000)` | compilation must fail with that code (the diagnostic list must contain it) | rustdoc `compile_fail,E0308` |
| `should_panic(expected: "text")` | the run must `$panic`, message containing `text` | rustdoc `should_panic`; `IGNORE_EXCEPTION_DETAIL` is the *opposite* (it ignores the text) |
| `expect_out` | compare stdout with the block's `# out:` lines | `>>>` expected-output lines |
| `ellipsis` | `...` inside an `# out:` line matches any text | `ELLIPSIS` (off by default there; also opt-in here) |
| `normalize_ws` | runs of whitespace compare equal | `NORMALIZE_WHITESPACE` |
| `continue` | the block shares the declarations of the previous block of the same item | doctest globs shared per docstring (Vetra default is isolation) |
| `hidden_setup` | lines starting with `# ^` are compiled but hidden from rendered docs | rustdoc `# ` hidden lines |
| `tag(slow)` | the doctest item carries tag `slow` | pytest marker on a doctest |

Expected output uses `# out:` comment lines directly after the statement that prints; `...` matches only with `ellipsis`. Python's `DONT_ACCEPT_TRUE_FOR_1` and `DONT_ACCEPT_BLANKLINE` have no counterpart (values are typed; an empty expected line is simply an empty `# out:` line). `FAIL_FAST` is `--fail-fast`; `REPORT_UDIFF` / `REPORT_NDIFF` / `REPORT_CDIFF` are selected by `DiffConfig` (4.2: unified is the default, others by `--diff-style`, proposed).

```text
$doc of an item (shown as text because it is a docstring, not a fence):

    '''
    Clamp a percentage into [0, 100].

    ```vetra
    # doctest: expect_out
    $var: i32 a <- clamp_percent(-5);
    $var: i32 b <- clamp_percent(120);
    print(f"{a} {b}");
    # out: 0 100
    ```
    '''
```

## 18.4 API

```vetra
$struct: DoctestBlock { str doc_path; str section; u32 ordinal; u32 first_line; u32 last_line; str class; $list[str] directives; str code; }
$fn: "extract_blocks"(str markdown_or_doc_text, str origin) -> Result[$list[DoctestBlock], TestingLibError];
$async $fn: "run_doctests"(Slice[DoctestBlock] blocks, $ref RunConfig cfg) -> Result[SuiteReport, TestingLibError];
$fn: "parse_directives"(str first_line) -> Result[$list[str], TestingLibError];       # ERR_TESTING_DOCTEST_DIRECTIVE on an unknown directive
```

An unknown directive is `ERR_TESTING_DOCTEST_DIRECTIVE` (a typo must not turn a block into an unchecked one). Each block runs in its own routine with the isolation of engine 1.7 and a `15 s` default budget.

---

# 19. TEST LIFECYCLE STATE MACHINE (`$stmac`)

The engine's `test_suite_fsm` (engine 5.1) models a **run** (testing, passed, failed, fuzz, prove, bench) and the hyper-async harness machine of engine 8.6 models the scheduler. This machine models **one item**, which is what reporters, fixtures and retries need. Every state is an individual `$struct` (`E4001` rule).

```vetra
$struct: $state_item_selected     { $id: 0;  $name: "SELECTED"; }
$struct: $state_item_queued       { $id: 1;  $name: "QUEUED"; }
$struct: $state_item_locked       { $id: 2;  $name: "LOCKED"; $resources: $list[str]; }
$struct: $state_item_setting_up   { $id: 3;  $name: "SETTING_UP"; $fixtures_built: u32; }
$struct: $state_item_running      { $id: 4;  $name: "RUNNING"; $attempt: u32; }
$struct: $state_item_tearing_down { $id: 5;  $name: "TEARING_DOWN"; $pending_outcome: u8; }
$struct: $state_item_retrying     { $id: 6;  $name: "RETRYING"; $attempt: u32; }
$struct: $state_item_reported     { $id: 7;  $name: "REPORTED"; $outcome: u8; }

$stmac: ($name <- "test_item_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_item_selected;

    $transition: ($from <- &$state_item_selected,     $to <- &$state_item_queued,       $guard <- (scheduler_accepts == true)) { $current_state <- &$state_item_queued; }
    $transition: ($from <- &$state_item_queued,       $to <- &$state_item_locked,       $guard <- (locks_acquired == true))    { $current_state <- &$state_item_locked; }
    $transition: ($from <- &$state_item_locked,       $to <- &$state_item_setting_up,   $guard <- (worker_assigned == true))   { $current_state <- &$state_item_setting_up; }
    $transition: ($from <- &$state_item_setting_up,   $to <- &$state_item_running,      $guard <- (setup_ok == true))          { $current_state <- &$state_item_running; }
    $transition: ($from <- &$state_item_setting_up,   $to <- &$state_item_tearing_down, $guard <- (setup_ok == false))         { $current_state <- &$state_item_tearing_down; }   # outcome Error
    $transition: ($from <- &$state_item_running,      $to <- &$state_item_tearing_down, $guard <- (body_finished == true))     { $current_state <- &$state_item_tearing_down; }   # pass, fail, panic, timeout
    $transition: ($from <- &$state_item_tearing_down, $to <- &$state_item_retrying,     $guard <- (red == true && attempts_left > 0)) { $current_state <- &$state_item_retrying; }
    $transition: ($from <- &$state_item_retrying,     $to <- &$state_item_locked,       $guard <- (locks_acquired == true))    { $current_state <- &$state_item_locked; }
    $transition: ($from <- &$state_item_tearing_down, $to <- &$state_item_reported,     $guard <- (final_outcome_known == true)) { $current_state <- &$state_item_reported; }
}
```

| State | Outcome set when leaving | Invariant |
| :--- | :--- | :--- |
| `SELECTED` -> `QUEUED` | none | selection (Section 6.4) done; the item is in the registry order |
| `LOCKED` | none | all `@resource` locks are held atomically (7.2 step 4); at most one item holds an exclusive lock |
| `SETTING_UP` | `Error` when a fixture setup fails | fixtures built in first-request order (F1) |
| `RUNNING` | `Passed`, `Failed`, `Panicked`, `TimedOut`, `Skipped`, `XFailed`, `XPassed` | body executes on its own routine, isolation of engine 1.7 |
| `TEARING_DOWN` | adds a secondary diagnostic on teardown failure (F5) | `$defer` blocks and `$drop` run LIFO, always |
| `RETRYING` | none | only `@flaky` / `--repeat`; a pass after a failure sets `Flaky` |
| `REPORTED` | final | exactly one `ItemFinished` event is emitted (R1) |

Reachability and determinism of the machine are tested with `assert_reachable` / `assert_deterministic` (engine 5.2, Section 25); transition coverage of this machine is part of the library's own coverage gate.

---

# 20. WORKED EXAMPLES

## 20.1 Service test with a scoped fixture, tags and a timeout

```vetra
$struct: echo_server_fx { EchoServer srv; }
$impl: Fixture for echo_server_fx {
    $fn: "scope"() -> Scope { $ret Scope::Module; }
    $async $fn: "setup"($ref TestCtx ctx) -> Result[echo_server_fx, FixtureError] {
        $ret Ok(echo_server_fx { srv: await EchoServer::bind("127.0.0.1:0")? });     # port 0: no clash between workers
    }
}

@tags("net")
@timeout(10s)
$test: "echo_roundtrip_uppercase" {
    $var: $ref echo_server_fx fx <- await current().fixture[echo_server_fx]()?;
    $var: Conn c <- await Conn::connect(fx.srv.local_addr())?;
    await c.write_all(b"ping")?;
    assert_eq(await c.read_exact(4)?, b"PING");
}
```

## 20.2 Property plus stateful model: a bounded queue

```vetra
$enum: q_cmd { Push(i32), Pop, Len }
$struct: q_model { Vec[i32] items; u32 cap; }

$impl: StatefulModel for q_model {
    $type: Command <- q_cmd;
    $type: Sut <- BoundedQueue[i32];
    $fn: "init_sut"() -> BoundedQueue[i32] { $ret BoundedQueue::with_capacity(4); }
    $fn: "init_model"() -> q_model { $ret q_model { items: Vec::new(), cap: 4 }; }
    $fn: "commands"($ref self) -> Gen[q_cmd] { $ret prop::one_of([prop::map(prop::any[i32](), q_cmd::Push), prop::just(q_cmd::Pop), prop::just(q_cmd::Len)]); }
    $fn: "precondition"($ref self, $ref q_cmd c) -> bool { $ret true; }
    $fn: "apply"(&mut self, &mut BoundedQueue[i32] sut, q_cmd c) -> $void {
        $match (c) {
            q_cmd::Push(x) => { $var: bool full <- self.items.len() == self.cap as usize;
                                assert_eq(sut.push(x).is_err(), full);
                                $if (!full) { self.items.push(x); } },
            q_cmd::Pop     => { assert_eq(sut.pop(), if (self.items.is_empty()) { None } else { Some(self.items.remove(0)) }); },
            q_cmd::Len     => { assert_eq(sut.len(), self.items.len()); },
        }
    }
    $fn: "invariant"($ref self, $ref BoundedQueue[i32] sut) -> $void { assert_le(sut.len(), self.cap as usize); }
}

$test: "bounded_queue_agrees_with_vec_model" { await prop::check_stateful[q_model](max_steps: 40); }
```

## 20.3 Spy and seam together

```vetra
@seam
$fn: "read_env_flag"(str name) -> Option[str] { $ret $std::process::env(name); }

$test: "feature_enabled_by_env_and_logged_once" {
    $var: PatchGuard g <- seam::patch(read_env_flag, $lambda(n): if (n == "VETRA_FEATURE_X") { Some("1") } else { None });
    $var: Spy[Fn[(str) -> $void]] log <- Spy::wrap($lambda(m): sink_log(m));
    assert_true(feature_x_enabled(&log));
    assert_true(feature_x_enabled(&log));
    assert_called_times(&log, 1);                      # the second call hits the cache
}
```

---

# 21. ERROR ENUM `TestingLibError` (`E14550..E14567`)

> **Registry**: slot `E14550..E14569` (`TestingLibError`) is allocated in the core-std overflow band `E14000..E14999` ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Sections 8.2 and 8.12); 18 of 20 codes are used (`E14568`, `E14569` free). Engine failures keep `TestError` `E9202..E9219` (reused: `ERR_TEST_DUPLICATE_NAME`, `ERR_TEST_TIMEOUT`, `ERR_TEST_SNAPSHOT_*`, `ERR_TEST_MOCK_UNMET`, `ERR_TEST_PROP_FILTER_TOO_STRICT`, `ERR_TEST_DETACHED_FAILURE`).

```vetra
@error_band("E14550..E14569")
$enum: TestingLibError : u16 {
    ERR_TESTING_FIXTURE_CYCLE = 14550,               # fixture A requests B requests A (F3); payload: the cycle path
    ERR_TESTING_FIXTURE_SCOPE_VIOLATION = 14551,     # wider-scope fixture requested a narrower one (F2)
    ERR_TESTING_FIXTURE_SETUP_FAILED = 14552,        # `setup` returned Err (F4); outcome Error, body skipped
    ERR_TESTING_FIXTURE_TEARDOWN_FAILED = 14553,     # teardown panicked or failed (F5); secondary diagnostic
    ERR_TESTING_CASES_EMPTY = 14554,                 # @cases table has no rows (P3), compile time
    ERR_TESTING_TAG_UNDECLARED = 14555,              # @tags names a tag absent from registrar.pkg.yml (6.2), compile time
    ERR_TESTING_SELECT_SYNTAX = 14556,               # --select expression malformed (S2); exit class 2
    ERR_TESTING_XFAIL_STRICT_PASSED = 14557,         # a strict @xfail test passed (XPASS)
    ERR_TESTING_SEAM_UNDECLARED = 14558,             # patch target is not an @seam (SM4)
    ERR_TESTING_PATCH_CONFLICT = 14559,              # PatchGuards on one seam dropped out of order (SM5)
    ERR_TESTING_PROP_HEALTH_CHECK = 14560,           # a property health check tripped (8.5); payload: check name
    ERR_TESTING_PROP_DB_CORRUPT = 14561,             # unreadable example-database entry (warning severity, 8.4)
    ERR_TESTING_STATEFUL_NO_RULE = 14562,            # model has no applicable command at the initial state (8.6)
    ERR_TESTING_INLINE_SNAPSHOT_REWRITE = 14563,     # cannot rewrite the inline snapshot literal (10.1)
    ERR_TESTING_COVERAGE_MERGE_MISMATCH = 14564,     # merge across incompatible profiles or kinds (13.3 M1)
    ERR_TESTING_MUTATION_BASELINE_RED = 14565,       # suite is red or flaky before mutation (14.2)
    ERR_TESTING_DOCTEST_DIRECTIVE = 14566,           # unknown or malformed doctest directive (18.3)
    ERR_TESTING_REPORT_SINK = 14567                  # a report sink failed to write (R3)
}
```

| Code | Severity | Where raised | Exit class |
| :--- | :--- | :--- | :-: |
| `E14550`, `E14551` | error | registry build (`$comptime` when the request is a constant type) or first run | `4` |
| `E14552`, `E14553` | error (`Error` outcome / secondary) | `TestCtx::fixture`, teardown | `4` |
| `E14554`, `E14555` | compile error | attribute expansion | `1` |
| `E14556` | usage error | `--select` parsing | `2` |
| `E14557` | red outcome | strict xfail evaluation | `4` |
| `E14558` | compile error (constant target) or run error | `seam::patch` | `1` / `4` |
| `E14559` | red outcome | `PatchGuard::drop` | `4` |
| `E14560`, `E14562` | `Error` outcome | `prop::check`, `check_stateful` | `4` |
| `E14561`, `E14563` | warning / error | database load, snapshot accept | `0` / `4` |
| `E14564`, `E14565` | error | `cov::merge`, `mutate::run` | `4` |
| `E14566` | error | `doctest::parse_directives` | `11` |
| `E14567` | infrastructure error | report sinks | `1` |

---

# 22. API REFERENCE (SIGNATURES)

Signatures not already shown in Sections 4-18 follow. Receivers are implicit (`$cslf`); the shape follows the `$cls` / `$mtd` form of the debug-engine API reference. Execution class: `C` = `COMPUTE`, `A` = `ASYNC`.

```vetra
# ---- failure, event and diff records -------------------------------------------------------------------------------
$struct: Operand { str text; str rendering; }                  # source text from the span table, Debug rendering (redacted for $secret)
$struct: AssertFailure { str kind; str expr_text; Span span; $list[Operand] operands; Option[Diff] diff; str message; }
$struct: FixtureError { str fixture; str reason; Option[str] cause_chain; }
$struct: FsEvent { FsOp op; str path; u64 bytes; bool ok; u64 seq; }
$struct: Event { EventKind kind; u64 seq; Option[ItemFinished] item; Option[str] text; }
$fn: "diff_values"[T: Debug + PartialEq]($ref T left, $ref T right, DiffConfig cfg) -> Diff;      # C, pure (4.2)
$fn: "diff_text"(str left, str right, DiffConfig cfg) -> Diff;                                     # C, pure, Myers O(ND)

# ---- metadata, selection ------------------------------------------------------------------------------------------
$struct: ItemMeta { str id; str module_path; str name; str kind; $list[str] tags; Option[str] ignore_reason; Option[str] xfail_reason; bool strict_xfail; Option[Duration] timeout; $list[ResourceLock] resources; Option[u32] retries; u64 registry_pos; }
$struct: ResourceLock { str name; bool exclusive; }
$struct: CaseMarkSet { Option[str] ignore_reason; Option[str] xfail_reason; $list[str] extra_tags; }
$struct: SelectExpr { $list[u8] bytecode; str source; }
$fn: "parse_select"(str text) -> Result[SelectExpr, TestingLibError];                          # C
$fn: "select_matches"($ref SelectExpr e, $ref ItemMeta m, $ref History h) -> bool;            # C, pure

# ---- scheduling ---------------------------------------------------------------------------------------------------
$struct: ShardSpec { u32 index; u32 count; }
$fn: "shard_of"(str id, u32 count) -> u32;                                                       # C: SipHash-1-3(id) mod count
$fn: "shuffle_order"(Slice[ItemMeta] items, u64 run_seed, bool module_aware) -> Vec[u32];       # C: Fisher-Yates over splitmix64
$fn: "item_seed"(u64 run_seed, str id) -> u64;                                                   # C: splitmix64(run_seed xor hash64(id))

# ---- property testing ----------------------------------------------------------------------------------------------
$enum: HealthCheck : u8 { FilterTooMuch = 0, TooSlow = 1, DataTooLarge = 2, NondeterministicProperty = 3, ExampleTooLarge = 4 }
$struct: PropReport { u32 cases_run; u32 rejected; u32 shrink_steps; Option[Vec[u8]] minimal_choices; Option[str] minimal_rendering; u64 seed; $list[(str, u64)] events; }
$async $fn: "check"[T](PropSettings s, Gen[T] gen, Fn[(T) -> $void] property) -> $handle[PropReport];   # A; (the engine form with named arguments lowers to this)
$fn: "assume"(bool c) -> $void;   $fn: "target"(str label, f64 score) -> $void;
$fn: "note"(str text) -> $void;   $fn: "event"(str label) -> $void;

# ---- spies, seams ---------------------------------------------------------------------------------------------------
$cls: "PatchGuard" { $mtd: "restore"() -> $void; }                                               # explicit early restore; also done in $drop
$fn: "patch"[F](F seam_fn, F replacement) -> PatchGuard;                                         # C; F must be identical function types (SM2)

# ---- coverage -------------------------------------------------------------------------------------------------------
$struct: CoverageReport { $list[FileCoverage] files; CoverageTotals totals; $list[str] excluded; str format_version; }
$struct: FileCoverage { str path; str sha256; $list[LineHit] lines; $list[BranchHit] branches; }
$struct: LineHit { u32 line; u64 hits; Option[$list[str]] contexts; }
$struct: BranchHit { u32 line; u32 arm; u64 hits; }
$struct: CoverageTotals { f64 line_pct; Option[f64] branch_pct; Option[f64] region_pct; Option[f64] stmac_pct; Option[f64] path_pct; Option[f64] mcdc_pct; }
$async $fn: "merge"(Slice[str] vcov_paths, str out_path) -> Result[CoverageReport, TestingLibError];           # A
$async $fn: "diff_coverage"($ref CoverageReport r, str rev) -> Result[CoverageTotals, TestingLibError];          # A: only lines changed since `rev`

# ---- mutation -------------------------------------------------------------------------------------------------------
$enum: MutantStatus : u8 { Killed = 0, KilledByTimeout = 1, Survived = 2, NotCovered = 3, Suppressed = 4, SuspectedEquivalent = 5 }
$struct: Mutant { u64 id; str operator_id; str file; u32 line; str original; str mutated; MutantStatus status; Option[str] killed_by; }
$struct: MutationReport { $list[Mutant] mutants; f64 score; u32 killed; u32 survived; u32 not_covered; u32 suppressed; }
$struct: MutationPlan { Option[str] since_rev; $list[str] operators; Option[Duration] time_box; u64 seed; }
$async $fn: "run_mutation"(MutationPlan plan, $ref RunConfig cfg) -> Result[MutationReport, TestingLibError];   # A

# ---- flaky ----------------------------------------------------------------------------------------------------------
$struct: FlakeConfig { u32 reruns; bool hermetic_probe; bool bisect; u64 seed; }
$struct: FlakeReport { FlakeVerdict verdict; $list[str] polluters; $list[str] contended_resources; $list[u64] failing_seeds; }
$struct: History { Vec[HistoryRow] rows; }
$struct: HistoryRow { str id; TestOutcome outcome; u64 dur_ns; u64 seed; u32 threads; str rev; str cell; }
$async $fn: "load_history"(str path) -> Result[History, TestingLibError];                       # A
```

| Symbol | Class | Complexity | Thread-safety | Ownership |
| :--- | :-: | :--- | :--- | :--- |
| `TestCtx::fixture` | A | `O(1)` cached; setup cost once per scope | per-routine ctx; wide scopes behind a mutex keyed by type id | returns `$ref` into the registry-owned fixture |
| `Factory::build` | C | `O(1)` + `build` closure | `&mut self` (one owner) | returns the value by move |
| `Spy::wrap` / `calls` | C | `O(1)` record append, `O(rendering)` | lock-free per-spy ring; safe from several routines | records own their renderings; never borrow arguments |
| `seam::patch` | C | `O(1)` overlay insert | overlay per routine (SM3) | `PatchGuard` owns the previous overlay entry |
| `parse_select` / `select_matches` | C | `O(len)` / `O(len)` per item | pure | allocates `SelectExpr` bytecode |
| `shuffle_order`, `shard_of`, `item_seed` | C | `O(n)`, `O(len id)`, `O(1)` | pure | none |
| `prop::check` | A | `O(cases x case)` + shrink `O(max_shrink_steps x case)` | cases run on the item's routine (property bodies are not parallelised inside one item) | owns the example database entry it writes |
| `cov::merge` | A | `O(total counters)`, streaming | single reducer routine | reads inputs, writes one output atomically |
| `run_mutation` | A | `O(mutants x covering tests)` | mutants are ordinary scheduler items | owns `target/mutate/` cache |
| `classify` | A | `O(reruns + k log n)` | serial per item | owns history appends |
| `assert_*` extra matchers | C | `O(n)` in operand size (`O(1)` expected for unordered via hashing) | pure | borrow operands; failure record owns renderings |

Execution-class summary: no `SYNC-GATE` is introduced. `measure` and `run_mutation` use the engine's benchmark pinned-worker and scheduler classes unchanged.

---

# 23. PARITY & MIGRATION TABLES

## 23.1 pytest (and plugins) -> Vetra

| pytest / plugin | Vetra |
| :--- | :--- |
| `def test_x(): assert a == b` | `$test: "x" { assert_eq(a, b); }` (introspection built in, Section 4.1) |
| name-based discovery (`test_*.py`, `Test*`) | static registry: `$test` items (3.1); no name convention needed |
| `pytest.mark.parametrize("a,b", [...])`, `ids=` | `@cases(TABLE, id: field)` (3.3) or `$comptime $for` |
| `pytest.param(..., marks=pytest.mark.xfail)` | `CaseMarks::marks` (3.3 P4) |
| `@pytest.fixture(scope=...)`, `yield` teardown | `Fixture` + `Scope`; teardown is `$drop` (5.2) |
| `autouse=True`, `conftest.py` | not provided: explicit `current().fixture[T]()` (F8) |
| `request.addfinalizer` | `ctx.defer_cleanup` / `$defer` (5.3) |
| `tmp_path`, `tmp_path_factory` | `ctx.temp_dir()` / `TempDir` |
| `monkeypatch.setenv/chdir` | `EnvGuard`, `CwdGuard` (5.5) |
| `monkeypatch.setattr` | `@seam` + `seam::patch` (9.3) |
| `capsys`, `capfd`, `caplog` | `CaptureGuard`, `assert_output`, `assert_logs` (4.3, 5.5) |
| `pytest.raises(E, match=...)` | `assert_err_matches`, `assert_panics_with` |
| `pytest.warns` | `assert_warns` |
| `pytest.approx` | `assert_close`, `assert_approx_seq`, `assert_ulps` |
| `pytest.skip`, `skipif`, `importorskip` | `$skip`, `@skip_if`, `@requires_capability` |
| `pytest.mark.xfail(strict=)` | `@xfail(reason, strict:)` (6.1) |
| `-k expr`, `-m markexpr`, `--strict-markers` | `--select` (6.4), tag declaration (6.2) |
| `--lf`, `--ff`, `--sw` | `--select "outcome(failed)"`, `--failed-first` (6.4 S5) |
| `-x`, `--maxfail=n` | `--fail-fast` (`--maxfail` not provided; use `--fail-fast`) |
| `--collect-only` | `--list` |
| `--durations=n` | console footer lists the `n` slowest items from history (`--durations` proposed) |
| `-p no:randomly`, `pytest-randomly` | `--shuffle --seed`; per-item reseeding is built in (D2) |
| `pytest-xdist` `-n auto`, `--dist loadgroup`, `xdist_group` | `--test-threads=auto`, work-stealing queue, `@resource` (7.1-7.2) |
| `pytest-timeout` `--timeout`, `signal`/`thread` | `--timeout`, `@timeout`, `TimeoutPolicy` (7.4) |
| `pytest-rerunfailures` `--reruns` | `@flaky(retries:)` (engine 1.2), never silent (16.4) |
| `pytest-repeat` | `--repeat` (engine 16) |
| `pytest-cov` `--cov --cov-branch --cov-report --cov-fail-under` | `--coverage=line,branch`, `--coverage-format`, `--coverage-min` (13) |
| `pytest-mock` `mocker.patch/spy` | `@mock`, `Spy`, `@seam` (9) |
| `pytest-benchmark` `benchmark`, `--benchmark-compare-fail` | `$bench`, `--compare`, `--noise-threshold` (engine 2, Section 12) |
| `pytest-asyncio`, `anyio` | `$async` tests need no plugin (T5) |
| `syrupy`, `pytest-regressions`, `--snapshot-update` | `assert_snapshot`, `--snapshots=accept` (engine 11, Section 10) |
| `pytest-socket` (disable network) | `--hermetic` (engine 16) |
| `pytest-subtests`, `unittest.subTest` | `$std::testing::soft` over a loop (engine 1.3) |
| `pytest-bisect-tests` | `--bisect-order` (16.3) |
| `pytest --junitxml`, `pytest-tap` | `--junit`, `--tap` (17) |
| pytest exit codes `0,1,2,3,4,5` | `0` ok, `4` red, `2` usage, `1` compile/infrastructure, `0`+`W_CLI_NO_TESTS` for "no tests" (pytest `5`) |
| `testcontainers` | `ServiceFixture` hook (11.3, `R13-TEST-09`) |

## 23.2 `unittest`, `doctest`

| Python | Vetra |
| :--- | :--- |
| `class T(unittest.TestCase)`, `setUp/tearDown` | local fixture values + `$drop`; no classes needed |
| `setUpClass/tearDownClass`, `setUpModule` | `Module`-scope `Fixture` (5.1) |
| `self.assertEqual/NotEqual/True/False/Is/In/IsNone/IsInstance` | `assert_eq/ne/true/false`, `assert_contains`, `assert_matches` |
| `assertAlmostEqual(places=, delta=)` | `assert_close(rtol, atol)` |
| `assertRaises`, `assertRaisesRegex` | `assert_panics_with`, `assert_err_matches` |
| `assertLogs`, `assertWarns` | `assert_logs`, `assert_warns` |
| `assertCountEqual` | `assert_unordered_eq` |
| `assertDictEqual/ListEqual` with diff | `assert_eq` with the diff of 4.2 |
| `subTest` | `soft { }` over a loop |
| `skip`, `skipIf`, `expectedFailure` | `@ignore`, `@skip_if`, `@xfail` |
| `IsolatedAsyncioTestCase` | `$async` `$test` |
| `unittest.mock` | Section 9.4 |
| `python -m unittest discover` | `vetra test` |
| `doctest.testmod()`, `testfile()` | `vetra test --doc`, `vetra doc --test` (18) |
| `doctest` option flags | directives of 18.3 |

## 23.3 Hypothesis -> `$std::testing::prop`

| Hypothesis | Vetra |
| :--- | :--- |
| `@given(st.lists(st.integers()))` | `prop::check(gen: prop::vec_of(prop::any[int64](), ..), ..)` |
| `settings(max_examples, deadline, derandomize, suppress_health_check, database)` | `PropSettings` (8.3) |
| `register_profile` / `load_profile` | `--prop-profile` (8.3) |
| `@example(..)` | `@example(..)` (8.5) |
| `assume`, `target`, `note`, `event` | `prop::assume/target/note/event` |
| `st.builds`, `st.from_type`, `st.composite` | `struct_of`, `from_trait`, a `$fn` returning `Gen[T]` |
| `RuleBasedStateMachine` (`@rule`, `@invariant`, `@precondition`, `Bundle`) | `StatefulModel` (8.6); bundles = model state fields |
| `.hypothesis/examples` directory | `tests/prop/regressions/*.choices` (8.4) |
| `HealthCheck.*` | `HealthCheck` (8.5) |
| `--hypothesis-seed` | `--seed` (the run seed, D1) |

## 23.4 coverage.py, mutmut/cosmic-ray, tox/nox

| Tool | Vetra |
| :--- | :--- |
| `coverage run`, `.coveragerc` `branch=True`, `source`, `omit`, `exclude_lines` | `--coverage=line,branch`, package scope, `@no_coverage` (13.4) |
| `coverage report --fail-under`, `coverage html/xml/json/lcov` | `--coverage-min`, `--coverage-format` (13.5) |
| `dynamic_context = test_function`, `--contexts` | `--coverage-contexts=test` (13.2) |
| `coverage combine`, `parallel = True` | `cov::merge` (13.3) |
| `diff-cover` | `--coverage-since` (13.5) |
| `mutmut run/results/show/apply` | `vetra test --mutate`, report survivors with spans, no source rewriting (14) |
| `cosmic-ray init/exec/report` (sqlite session) | `target/mutate/` cache keyed by VIR hash (14.2) |
| `tox -e py312,lint`, `nox -s tests` | `--matrix` over profile and target (7.6); lint is `vetra lint` (separate command) |

## 23.5 Other ecosystems -> Vetra

| Source | Idiom | Vetra |
| :--- | :--- | :--- |
| Rust `cargo test` | `#[test]`, `#[should_panic]`, `#[ignore]`, `--nocapture`, `--test-threads`, doc tests | `$test`, `@should_panic`, `@ignore`, `--nocapture`, `--test-threads`, `--doc` |
| Rust | `rstest` `#[case]` | `@cases` |
| Rust | `proptest!`, `insta`, `cargo-mutants`, `cargo-llvm-cov`, `cargo-nextest` (per-test process, retries, partitions) | Sections 8, 10, 14, 13, 7 (`--isolate=process`, `--shard`) |
| Go `testing` | `func TestX(t *testing.T)`, `t.Run` subtests, `t.Parallel()`, `t.Cleanup`, table tests | `$test`, `@cases` / `soft`, default parallelism with `@serial`, `$defer` / `ctx.defer_cleanup`, `@cases` |
| Go | `go test -run`, `-count`, `-race`, `-cover`, `-fuzz`, `-bench` | `--select`/filter, `--repeat`, `--sanitize=thread`, `--coverage`, `vetra fuzz`, `vetra bench` |
| JUnit 5 | `@Test`, `@ParameterizedTest`, `@Nested`, `@Tag`, `@Timeout`, `@Disabled`, `@RepeatedTest`, `@TempDir`, `@ExtendWith`, `assertAll` | `$test`, `@cases`, modules (no nesting), `@tags`, `@timeout`, `@ignore`, `--repeat`, `TempDir`, `Fixture`, `soft` |
| JUnit | Surefire XML, `rerunFailingTestsCount` | `--junit`, `@flaky` |
| gtest | `TEST_F`, `SetUp`, `EXPECT_*` | fixtures, `soft` |

---

# 24. IMPLEMENTATION STATUS & RELATION TO THE REPOSITORY SHELL HARNESS

## 24.1 What is implemented today (checked in the tree)

| Piece | Location | Status |
| :--- | :--- | :--- |
| `$std::testing` library, `vetra test`, `$test` items, registry | none | **design only** (no `testing.vtra`, no CLI); every statement above about behaviour is specification |
| Shell test harness `vtest.sh` + `vtest.lib` | `vetra/tests/tools/` | **implemented** (POSIX sh + coreutils): a *suite* is a folder of cases `<name>.vtra` (or `.parts`), `.expect` (exact stdout), `.rc` (status), `.args`; two execution paths from environment variables (`VTEST_PATH_A` build then run, `VTEST_PATH_B` interpret; at least one must run); per case and path: build twice and require byte-identical executables, run twice and require identical stdout and status, compare with the expectation, and require the suite folder to hold exactly the files it held before; `--selftest` proves wrong expectations, nondeterminism, bad status and stray files all fail |
| Doc example tooling `doc_examples.sh` (+ `doc_common.awk`, `doc_examples.awk`, `gate_keywords.table`, `rungs.table`, `doc_exports.awk`, `doc_sections.awk`) | `vetra/tests/tools/` | **implemented**: extracts every ```` ```vetra ```` block, classifies it (pseudo / gated / program / test / module / decl-only / fragment), writes an `index`, a `manifest` (`tests/stdlib/doc_examples.manifest`) and a `census`; blocks stay `unrun` (classified, not executed) |
| Traceability gate `cover.sh` | `vetra/tests/tools/` | **implemented**: documents, module files and their tests are tied by trace maps; a gated row turns into an error when its rung becomes available |
| Tool test runner `run.sh` | `vetra/tests/tools/` | **implemented**: runs each `*_test.sh`, then `vtest.sh --selftest`, then a **mutation check of the tools themselves** (each tool is copied, one line is altered, and its test must fail) and an integration check |
| Module gate `module_gate.sh`, `contract.sh`, `run_suite.sh` | `vetra/tests/stdlib/support_runtime/` | **implemented**: layers contract (symbols of the documents' `$export` lists must be declared or named in the module's `GAPS.md`), generated cases (drift check), unit/differential/property layers through `vtest.sh`; `--selftest` includes an injected-fault check (`mutation.table`) |
| Check library `chk.vtra` | `vetra/tests/stdlib/support_runtime/chk.vtra` | **implemented** (language level 1c): `chk_begin`, `chk_group`, `chk_u`, `chk_i`, `chk_true`, `chk_str`, `chk_end`; prints `ok <group> <count>` or `fail <group> <case> <detail>` and exits `1` on failure |
| Interpreter suites `tests/platform/vvm/interpreter/` | `vetra/tests/platform/vvm/interpreter/` | **implemented**: layers (`tables`, `machine`, `arithmetic`, `verifier`, `container`, `fuzz`, `determinism`, `differential`, `random_programs`, `bytecode_compiler`, `debugger`, `selfcheck`); the `fuzz` layer (192000 mutated containers) and `random_programs` layer are fixed-seed fuzz and differential tests written in shell |
| Debugger transcripts | `vetra/tests/platform/vvm/interpreter/debugger/` | **implemented**: scripted `vmtool debug` sessions (see [`std-debug-library.md`](std-debug-library.md) Section 17) |

## 24.2 How the product framework relates to the shell harness

The shell harness is **repository tooling** whose job is to test the toolchain *before* a language-level test framework can exist (the compiler that would build `$std::testing` is itself under test). It stays the gate until the replacement conditions below hold; the product framework is designed so that every property the harness enforces is expressible in it.

| Harness property (vtest.sh / run.sh) | Product equivalent | Condition to switch |
| :--- | :--- | :--- |
| case = unit + `.expect` + `.rc` + `.args` | `$test` item + `assert_eq` / `$kat`; stdout comparison: `assert_output` | rungs for `$test` items (attributes `G4b`, traits `G5a`) available |
| expectation written by an independent oracle, never by running the program | `$kat` vectors and `assert_eq` literals; golden files marked `@oracle("source")`: `--snapshots=accept` **refuses** to overwrite them (`R13-TEST-10`) | `@oracle` accepted by the conventions |
| path A (build) / path B (interpret) | `--matrix "engine=native,vm"` cell dimension (7.6; the `vetra run --engine` front doors, CLI 7.3) | `vetra run --engine` built |
| build twice, byte-identical | `vetra test --repro-check` (build twice, compare content hashes; proposed, `R13-TEST-11`) | compiler determinism gate in the build system |
| run twice, identical stdout and status | `--repeat=2` with output comparison (engine 16 `--repeat`; determinism rule D6) | none |
| suite folder unchanged after a case | isolation contract (engine 1.7) + `--hermetic` + `TempDir`; the check "no new files outside the temp dir" is part of `--hermetic` | `--hermetic` built |
| `--selftest` (the harness can fail) | the library's own tests are `$test` items that run the runner on seeded-wrong fixtures (Section 25) | framework bootstrapped |
| tool mutation check (`run.sh`) | `vetra test --mutate` over the tooling once the tooling is ported | `--mutate` built |
| `doc_examples.sh` census, gated classes | `vetra doc --test` / `vetra test --doc` using the same classifier (Section 18.2) | `vetra doc` built |
| `cover.sh` traceability (docs <-> modules <-> tests) | stays repository tooling; may be absorbed as `vetra doc --trace` | decided later (`R13-TEST-12`) |
| `module_gate.sh` contract layer (`$export` symbols) | `vetra check --exports` against the registry | `vetra check` built |

## 24.3 Plan to replace and absorb (ordered, each step keeps the previous gate green)

1. **Now.** The shell harness is the only runner. This document fixes names and semantics so the module can be implemented to match, and `chk.vtra` keeps its text protocol (`ok <group> <count>` / `fail ...`).
2. **First library step (language level 1c, no generics, no traits).** Implement the **assertion core** as plain functions over `int64`, `uint64`, `str` and byte buffers (`assert_eq_i64`, `assert_eq_str`, `assert_true`, `diff_text`), as a superset of `chk.vtra` that emits the same output lines; `chk.vtra` becomes a thin wrapper. No behaviour of any existing suite changes.
3. **Item kinds.** When the compiler provides attributes and compile-time registration (`$comptime`, rung `G4b`), `$test` items are registered in `tests.registry` and `vetra test` runs them in-process. New unit-level tests are written as `$test` items; the shell suites keep running the toolchain-level cases.
4. **Fixtures, selection, scheduling, reports** (Sections 5-7, 17) once routines (`G8`) exist.
5. **Property, mock, snapshot, coverage, mutation** (Sections 8-14) last; they need generics (`G3a`), traits (`G5a`) and VIR instrumentation.
6. **Retire** `vtest.sh` only for suites whose every case is expressible as a `$test` item, and keep it for the **bootstrap** tier (the compiler cannot depend on the framework that it builds); the shell tools that check *documents* (`doc_examples.sh`, `cover.sh`) remain until `vetra doc --test` exists.

---

# 25. TESTS & BENCHMARKS OF THE LIBRARY ITSELF

The library tests itself with the rule of the engine (a test that cannot fail proves nothing): every behavioural claim has a case that must fail when the behaviour is broken.

```vetra
$test: "diff_of_unequal_vectors_reports_first_index_and_lengths" {
    $var: Diff d <- diff_values(&[1, 2, 3, 4], &[1, 2, 9, 4, 5], DiffConfig::default());
    assert_eq(d.kind, DiffKind::Sequence);
    assert_true(d.summary.contains("first difference at index 2"));
    assert_true(d.summary.contains("lengths 4 and 5"));
}

$test: "fixture_teardown_runs_in_reverse_order_even_when_body_fails" {
    $var: Vec[str] log <- Vec::new();
    $var: SuiteReport r <- await run_isolated_items(&[item_with_fixtures_a_then_b_and_failing_body(&log)]);
    assert_eq(r.outcome_of("probe"), TestOutcome::Failed);
    assert_eq(log, ["setup a", "setup b", "body", "teardown b", "teardown a"]);
}

$test: "fixture_cycle_is_reported_with_path" {
    $var: TestingLibError e <- assert_err(build_registry(&[fixture_a_requests_b(), fixture_b_requests_a()]));
    assert_eq(e, TestingLibError::ERR_TESTING_FIXTURE_CYCLE);
    assert_true(e.payload().contains("a -> b -> a"));
}

$test: "select_expression_precedence_and_errors" {
    $var: ItemMeta m <- meta_with_tags("t", ["net"]);
    assert_true(select_matches(&parse_select("tag(net) or tag(slow) and not tag(net)")?, &m, &History::empty()));   # and binds tighter
    assert_eq(parse_select("tag(").unwrap_err(), TestingLibError::ERR_TESTING_SELECT_SYNTAX);
}

$test: "shard_function_is_stable_when_unrelated_tests_are_added" {
    $var: u32 before <- shard_of("net::codec::decodes_empty_frame", 8);
    assert_eq(shard_of("net::codec::decodes_empty_frame", 8), before);
    assert_ne(shard_of("a", 8) + shard_of("b", 8) + shard_of("c", 8), 0);   # not degenerate
}

$test: "report_order_is_registry_order_regardless_of_completion_order" {
    $var: Vec[str] seen <- run_with_reverse_completion_and_collect_ids();
    assert_eq(seen, ["m::a", "m::b", "m::c"]);
}

$test: "inline_snapshot_accept_rewrites_only_the_literal" {
    $var: str src <- "assert_inline_snapshot(f(), \"old\");";
    assert_eq(rewrite_inline_snapshot(src, 0, "new")?, "assert_inline_snapshot(f(), \"new\");");
}

$test: "mock_clock_autoadvance_completes_sleep_instantly" {
    $var: MockClock clk <- MockClock::at(Instant::from_unix(0));
    clk.set_autoadvance(true);
    $var: Instant real_start <- SystemClock::now_monotonic();
    await sleep_on(&clk, 3600s);
    assert_lt(SystemClock::now_monotonic().since(real_start), 1s);
    assert_eq(clk.now(), Instant::from_unix(3600));
}

$test: "lifecycle_fsm_reachable_and_deterministic" {
    assert_reachable(test_item_fsm::new(), $state_item_reported);
    assert_deterministic(test_item_fsm::new());
}

$bench: "diff_text_10k_lines_one_edit"(samples: 100, iterations: 1) {
    $bench_setup { $ret (lines(10_000), lines_with_one_change(10_000, 5_000)); } -> (str, str)
    |(str a, str b)| { black_box(diff_text(&a, &b, DiffConfig::default())); }
}
```

Required coverage of the library's own gate: `line` 90, `branch` 80, `stmac` transitions of `test_item_fsm` 100, mutation score `0.8` on the scheduler and selection modules (`--mutate --since`). Required negative tests (each must fail the stated way): xfail strict pass is `E14557`; undeclared tag is `E14555`; empty `@cases` is `E14554`; a `Session` fixture requesting a `Test` fixture is `E14551`; `patch` on a non-seam is `E14558`; two guards dropped out of order are `E14559`; a property that rejects 95% of cases trips `FilterTooMuch`; a replayed choice sequence with a different outcome trips `NondeterministicProperty`; an unredacted `$secret` in a failure report fails the redaction test.

---

# 26. PENDING REGISTER (`R13-TEST-nn`)

| Id | Question / proposal | Default adopted here |
| :-: | :--- | :--- |
| `R13-TEST-01` | `--select <expr>` selection language (6.4) is not in the CLI document | defined here; the CLI document is the authority for flags and must adopt or reject it |
| `R13-TEST-02` | `--matrix`, `--matrix-jobs` (7.6) | proposed flags; engine and CLI do not define them |
| `R13-TEST-03` | `--prop-profile=<name>` and the named property profiles (8.3) | proposed; defaults `dev` / `ci` / `thorough` |
| `R13-TEST-04` | `--coverage=path[:k]` and `mcdc` kinds (13.1) | proposed; not in the engine's `line|branch|stmac|all` list |
| `R13-TEST-05` | `--bisect-order=<id>` (16.3) | proposed |
| `R13-TEST-06` | the attributes `@xfail`, `@cases`, `@resource`, `@requires_capability`, `@no_shrink`, `@seam`, `@example`, `@fuzz_seed`, `@oracle`, `@no_mutate` (the engine already names `@no_coverage`, `@no_mutate`, `@derive(Arbitrary)`, `@mock`) | defined here following the engine's attribute syntax (engine `R2-B4-01`); conventions must register them |
| `R13-TEST-07` | the lint `test_name_not_snake_case` in the `naming` group (3.2) | defined here; the naming document's lint table must add it |
| `R13-TEST-08` | `$test` body parameter form `{ \|T row\| ... }` for `@cases` (3.3) | follows the `$fuzz` form (`{ \|Slice[uint8] data\| ... }`) of the directives document |
| `R13-TEST-09` | `ServiceFixture` (disposable service/container fixtures, 11.3) | hook only; the runner never starts services by itself |
| `R13-TEST-10` | `@oracle("source")` on golden files and the refusal of `--snapshots=accept` (24.2) | proposed to keep the repository's "oracle, never a run" rule inside the product |
| `R13-TEST-11` | `--repro-check` (build twice, compare hashes) | proposed |
| `R13-TEST-12` | absorb `cover.sh` traceability into `vetra doc --trace`, or keep it as repository tooling | kept as repository tooling |
| `R13-TEST-13` | the stable JSON schemas `vtest-events/1` and `vcov-json/1` (13.5, 17.2) need a registry entry in the output-contract section of the CLI document | defined here |
| `R13-TEST-14` | `TestCtx` obtained by `current()` instead of a body parameter: the engine says a `$test` has no parameters (1.1) | routine-local context; no change to the engine form |
| `R13-TEST-15` | doctest directive syntax `# doctest: ...` (18.3) and `# out:` lines | defined here; `directives-and-build-profiles.md` Section 11 does not define doctests |
| `R13-TEST-16` | `E14550..E14569` registry rows (done in the registry document) and engine band `TestError` spare codes `E9217..E9219` kept for the engine | recorded |

---

# 27. CROSS-LINKS & `$export`

[`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) · [`../../engines/debug-engine.md`](../../engines/debug-engine.md) · [`../../engines/execution-engine.md`](../../engines/execution-engine.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) · [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) · [`../../platform/vdk/8-test-benchmark-and-fuzz-tools.md`](../../platform/vdk/8-test-benchmark-and-fuzz-tools.md) · [`std-profiler-library.md`](std-profiler-library.md) · [`std-debug-library.md`](std-debug-library.md) · [`std-hooks-library.md`](std-hooks-library.md) · [`std-decorators-library.md`](std-decorators-library.md) · [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) · [`std-time-library.md`](std-time-library.md) · [`std-fs-library.md`](std-fs-library.md) · [`std-io-library.md`](std-io-library.md) · [`../devtools/std-devtools-library.md`](../devtools/std-devtools-library.md)

```vetra
$export: {
    TestCtx, Scope, Fixture, FixtureError, Factory, EnvGuard, CwdGuard, CaptureGuard, current,
    CaseMarks, CaseMarkSet, ItemMeta, ResourceLock, SelectExpr, parse_select, select_matches,
    TestOutcome, TimeoutPolicy, ShardSpec, shard_of, shuffle_order, item_seed,
    DiffKind, DiffConfig, DiffHunk, Diff, diff_values, diff_text, Operand, AssertFailure, FsEvent, Event, Matcher, assert_that,
    assert_unordered_eq, assert_set_eq, assert_json_eq, assert_err_matches, assert_approx_seq,
    assert_file_eq, assert_logs, assert_output, assert_warns,
    PropSettings, HealthCheck, ChoiceSource, StatefulModel, PropReport, check_stateful,
    CallRecord, Spy, PatchGuard, patch, assert_called, assert_called_times, assert_called_in_order, assert_not_called,
    SnapshotRender, assert_inline_snapshot, assert_snapshot_with, assert_tree_snapshot,
    FakeFs, FsOp, FakeNet, LinkProfile,
    Budget, measure, assert_within_budget,
    CoverageReport, FileCoverage, LineHit, BranchHit, CoverageTotals, merge, diff_coverage,
    MutantStatus, Mutant, MutationReport, MutationPlan, run_mutation,
    FlakeVerdict, FlakeConfig, FlakeReport, History, HistoryRow, classify, load_history,
    EventKind, ItemFinished, ReportSink,
    DoctestBlock, extract_blocks, run_doctests, parse_directives,
    TestingLibError
}
```

---

# 28. PYTHON STANDARD LIBRARY PARITY ADDITIONS (`unittest`, `unittest.mock`, `doctest`) (add-only)

Names not already mapped in Section 23.2 and Section 9.4. They live in the compatibility namespace `$std::testing::compat` (`TestCase` style API kept for source migration; native tests use sections 3 to 9). New failures use `TestingLibError` additions named below (numbers PENDING, request `R13-TEST-compat`).

## 28.1 `unittest` classes

| Python | Vetra | Signature or members |
| :--- | :--- | :--- |
| `TestSuite(tests=())`, `BaseTestSuite` | `TestSuite` `$cls` | `addTest` -> `add_test(Test t)`, `addTests` -> `add_tests(Test[] ts)`, `run(TestResult r, bool debug) -> TestResult`, `debug() -> $void`, `countTestCases() -> uint32` -> `count_test_cases`, `$iter`, `$call`, `_removeTestAtIndex` internal; class attribute `class_set_up_failed` internal |
| `TestLoader` | `TestLoader` `$cls` | attrs `test_method_prefix` (`"test"`), `sort_test_methods_using` (`$fn(str, str) -> int32`), `suite_class`, `errors`; `loadTestsFromTestCase` -> `load_tests_from_test_case($type_id) -> TestSuite`, `loadTestsFromModule` -> `load_tests_from_module(ModuleRef, bool pattern_unused) -> TestSuite`, `loadTestsFromName` -> `load_tests_from_name(str name, Option[ModuleRef] m) -> Result[TestSuite, TestingLibError]`, `loadTestsFromNames` -> `load_tests_from_names(str[] names, Option[ModuleRef] m)`, `getTestCaseNames` -> `get_test_case_names($type_id) -> str[]`, `discover(start_dir, pattern="test*.py", top_level_dir=None) -> Result[TestSuite, TestingLibError]` (pattern default `"test*.vtra"`) |
| `defaultTestLoader` | `default_test_loader` | `TestLoader` singleton |
| `findTestCases`, `makeSuite`, `getTestCaseNames` | `find_test_cases`, `make_suite`, `get_test_case_names` | module functions (deprecated kept) |
| `TestResult(stream=None, descriptions=None, verbosity=None)` | `TestResult` `$cls` | attrs `failfast`, `failures`, `errors`, `testsRun` -> `tests_run`, `skipped`, `expectedFailures` -> `expected_failures`, `unexpectedSuccesses` -> `unexpected_successes`, `shouldStop` -> `should_stop`, `buffer`, `tb_locals`, `collectedDurations` -> `collected_durations`; methods `printErrors`, `startTest`, `stopTest`, `startTestRun`, `stopTestRun`, `addError`, `addFailure`, `addSubTest`, `addSuccess`, `addSkip`, `addExpectedFailure`, `addUnexpectedSuccess`, `addDuration`, `wasSuccessful`, `stop` (snake_case: `print_errors`, `start_test`, ... `was_successful`) |
| `TextTestResult` | `TextTestResult` `$cls` | `separator1` (`"=" * 70`), `separator2` (`"-" * 70`), `getDescription` -> `get_description(Test t)`, `printErrorList` -> `print_error_list(str flavour, (Test, str)[] errors)` |
| `TextTestRunner(stream=None, descriptions=True, verbosity=1, failfast=False, buffer=False, resultclass=None, warnings=None, *, tb_locals=False, durations=None)` | `TextTestRunner` `$cls` | attrs `resultclass`, `stream`, `descriptions`, `verbosity`, `failfast`, `buffer`, `tb_locals`, `warnings`, `durations`; `_makeResult` -> `make_result()`, `run(Test t) -> TestResult`, `printDurations` -> `print_durations(TestResult r)`; `_WritelnDecorator` internal |
| `TestProgram` / `main` | `TestProgram` `$cls`, `main` | `main` is alias of `TestProgram`; attrs `module`, `argv`, `defaultTest`, `testRunner`, `testLoader`, `exit`, `verbosity`, `failfast`, `catchbreak`, `buffer`, `progName`, `warnings`, `testNamePatterns`, `tb_locals`, `durations`, `result`; methods `usageExit`, `parseArgs`, `createTests`, `runTests` (snake_case); options `-v -q --locals -f -c -b -k --durations`, `-s -p -t` discovery |
| `TestCase(methodName='runTest')` | `TestCase` `$cls` | attrs `failureException` -> `failure_exception`, `longMessage` -> `long_message` (default true), `maxDiff` -> `max_diff` (default 640), `_testMethodName`, `_testMethodDoc`; methods `setUp`, `tearDown`, `setUpClass`, `tearDownClass`, `run(Option[TestResult] r)`, `__call__` -> `$call`, `skipTest(reason)`, `debug()`, `subTest(msg, **params)` (scoped guard), `id()`, `shortDescription()`, `countTestCases()`, `defaultTestResult()`, `addCleanup(fn, *args, **kw)`, `enterContext(cm)`, `doCleanups()`, `addClassCleanup`, `enterClassContext`, `doClassCleanups`, `addTypeEqualityFunc(type, fn)`, `fail(msg)`, `assertEqual`, `assertNotEqual`, `assertTrue`, `assertFalse`, `assertIs`, `assertIsNot`, `assertIsNone`, `assertIsNotNone`, `assertIn`, `assertNotIn`, `assertIsInstance`, `assertNotIsInstance`, `assertAlmostEqual`, `assertNotAlmostEqual`, `assertGreater`, `assertGreaterEqual`, `assertLess`, `assertLessEqual`, `assertRegex`, `assertNotRegex`, `assertCountEqual`, `assertSequenceEqual`, `assertListEqual`, `assertTupleEqual`, `assertSetEqual`, `assertDictEqual`, `assertMultiLineEqual`, `assertRaises`, `assertRaisesRegex`, `assertWarns`, `assertWarnsRegex`, `assertLogs`, `assertNoLogs`, `assertDictContainsSubset` (removed, not provided), deprecated aliases `assertEquals` etc. (not provided; `ERR_TESTING_COMPAT_REMOVED_ALIAS`); all in snake_case (`assert_equal`, `assert_raises_regex`, ...) |
| `FunctionTestCase(testFunc, setUp=None, tearDown=None, description=None)` | `FunctionTestCase` `$cls` | `run_test`, `id`, `short_description` |
| `IsolatedAsyncioTestCase` | `AsyncTestCase` `$cls` | `asyncSetUp`, `asyncTearDown`, `addAsyncCleanup`, `enterAsyncContext`, `loop_factory` -> async variants run on one `$routine` scope |
| `_Outcome`, `_ShouldStop`, `_UnexpectedSuccess`, `_SubTest`, `_AssertRaisesContext`, `_AssertWarnsContext`, `_AssertLogsContext`, `_CapturingHandler`, `_BaseTestCaseContext`, `_AssertRaisesBaseContext`, `_ModuleCleanup`... | internal, except context objects `RaisesContext` (`exception`, `$enter`, `$exit`), `WarnsContext` (`warning`, `warnings`, `filename`, `lineno`), `LogsContext` (`records`, `output`) |

## 28.2 `unittest` functions, decorators, constants, exceptions

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `skip(reason)`, `skipIf(cond, reason)`, `skipUnless(cond, reason)`, `expectedFailure` | `skip`, `skip_if`, `skip_unless`, `expected_failure` | `$dec` forms; map to `@ignore`, `@skip_if`, `@xfail` |
| `SkipTest` | `SkipTest` `$struct { str reason }` | raised by `skip_test`; also `_ShouldStop` internal |
| `addModuleCleanup`, `doModuleCleanups`, `enterModuleContext` | `add_module_cleanup`, `do_module_cleanups`, `enter_module_context` | |
| `setUpModule`, `tearDownModule` | `set_up_module`, `tear_down_module` | module hooks |
| `load_tests(loader, tests, pattern)` | `load_tests` | protocol hook |
| `registerResult(result)`, `removeResult(result)`, `removeHandler(method=None)`, `installHandler()` | `register_result`, `remove_result`, `remove_handler`, `install_handler` | SIGINT: first interrupt stops the run after the current test, second raises `ERR_TESTING_INTERRUPTED` |
| `unittest.util`: `safe_repr`, `strclass`, `sorted_list_difference`, `unorderable_list_difference`, `three_way_cmp`, `_common_shorten_repr`, `_count_diff_all_purpose`, `_count_diff_hashable`, `_Mismatch`, `_MAX_LENGTH`, `_PLACEHOLDER_LEN`, `_MIN_BEGIN_LEN`, `_MIN_END_LEN`, `_MIN_COMMON_LEN`, `_MIN_DIFF_LEN` | `safe_repr`, `strclass`, `sorted_list_difference`, `unorderable_list_difference`, `three_way_cmp`, `common_shorten_repr`, `Mismatch`, and the five numeric constants as `MAX_LENGTH` etc. | |
| `__unittest` frame marker | `$test_internal` attribute hides frames from failure traces | |
| `IsolatedAsyncioTestCase` | above | |
| `unittest.case.DIFF_OMITTED`, `unittest.util.*` | `DIFF_OMITTED` | `str` constant |

## 28.3 `unittest.mock` additions

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `PropertyMock(*args, **kwargs)` | `PropertyMock` `$cls` | `$call(Option[Any] value) -> Any` (set when value given, get otherwise); installed on the type, `$get`/`$set` forwarders (`_get_child_mock`, `__get__`, `__set__`) |
| `Mock`, `NonCallableMock`, `MagicMock`, `NonCallableMagicMock`, `AsyncMock`, `ThreadingMock` | `Mock`, `NonCallableMock`, `MagicMock`, `NonCallableMagicMock`, `AsyncMock`, `ThreadingMock` | attrs `return_value`, `side_effect`, `called`, `call_count`, `call_args`, `call_args_list`, `mock_calls`, `method_calls`, `await_count`, `await_args`, `await_args_list`, `await_count`; methods `assert_called`, `assert_not_called`, `assert_called_once`, `assert_called_with`, `assert_called_once_with`, `assert_any_call`, `assert_has_calls`, `assert_awaited`, `assert_awaited_once`, `assert_awaited_with`, `assert_awaited_once_with`, `assert_any_await`, `assert_has_awaits`, `assert_not_awaited`, `reset_mock(visited=None, *, return_value=False, side_effect=False)`, `mock_add_spec(spec, spec_set=False)`, `attach_mock(mock, attribute)`, `configure_mock(**kw)`, `_mock_add_spec`, `_get_child_mock`; constructor args `spec, side_effect, return_value, wraps, name, spec_set, unsafe, **kwargs`; `ThreadingMock`: `wait_until_called(timeout)`, `wait_until_any_call_with(*args, **kw)`, `DEFAULT_TIMEOUT`; unsafe attributes `assert*`, `assret*` guard `ERR_TESTING_MOCK_UNSAFE_ATTR` |
| `patch(target, new=DEFAULT, spec=None, create=False, spec_set=None, autospec=None, new_callable=None, **kwargs)` | `patch` | scoped guard or `$dec`; patching is by explicit seam handle (Section 9.4), string targets resolved through the module table; `patch.object`, `patch.dict(in_dict, values=(), clear=False, **kwargs)`, `patch.multiple(target, spec=None, create=False, spec_set=None, autospec=None, new_callable=None, **kwargs)`, `patch.stopall()`, `patch.TEST_PREFIX` (`"test"`); class `_patch` -> `Patcher` with `start()`, `stop()`, `$enter`, `$exit`, `copy()`, `decorate_callable`, `decorate_class`, `decorate_async_callable`, `attribute_name`, `additional_patchers`; `_patch_dict` -> `DictPatcher` with `start`, `stop`, `$enter`, `$exit` |
| `call`, `_Call` | `call`, `Call` `$cls` | `Call(value=(), name='', parent=None, two=False, from_kall=True)`; `call_list()`, `$call` chaining, `$eq`, attrs `args`, `kwargs` (`Call.args`, `Call.kwargs`), `$index` tuple compat |
| `ANY` | `ANY` | equals everything |
| `DEFAULT` | `DEFAULT` | sentinel |
| `sentinel` | `sentinel` | `_SentinelObject(name)`, `_Sentinel` -> `SentinelObject`, `Sentinel` with `$get_member` creating unique named objects |
| `create_autospec(spec, spec_set=False, instance=False, _parent=None, _name=None, *, unsafe=False, **kwargs)` | `create_autospec` | `(Any spec, bool spec_set, bool instance, bool unsafe, ...) -> Mock` signature checked against the type table |
| `mock_open(mock=None, read_data='')` | `mock_open` | `(Option[Mock] mock, str|bytes read_data) -> MagicMock` supports `read`, `readline`, `readlines`, `write`, iteration, context manager |
| `seal(mock)` | `seal` | `(Mock m) -> $void`; further attribute creation `ERR_TESTING_MOCK_SEALED` |
| `FILTER_DIR` | `FILTER_DIR` | `bool` |
| `_ANY`, `_CallList`, `_MockIter`, `_AsyncIterator`, `_AwaitEvent`, `_ANY` | `AnyMatcher`, `CallList` (`$contains` subsequence test, `$repr`), others internal |
| magic methods table `_magics`, `_non_defaults`, `_calculate_return_value`, `_side_effect_methods`, `MagicProxy`, `MagicMixin`, `_all_magics`, `_all_sync_magics`, `_async_method_magics`, `_async_magics`, `_non_defaults`, `_unsupported_magics` | `MAGIC_METHODS` (`str[]`), `NON_DEFAULT_MAGICS`, `MagicProxy` | operator hooks `$add`, `$eq`, `$iter`, `$contains`, `$len`, `$hash`, `$repr`, `$str`, `$bool`, `$enter`, `$exit` etc. with sensible defaults; unsupported `$new`, `$init`, `$get_member` |
| `mock.call_args.args` etc. | `call_args.args`, `.kwargs` | |
| `iscoroutinefunction`, `_is_async_func` | `is_routine_function` | |
| `_must_skip`, `_check_sig`, `_set_signature`, `_copy_func_details`, `_setup_func`, `_setup_async_mock`, `_callable`, `_is_list`, `_instance_callable`, `_get_signature_object` | internal | |
| `mock.__version__`, `__all__` | `LIBRARY_VERSION`, export list | |

## 28.4 `doctest`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| flags: `OPTIONFLAGS_BY_NAME`, `DONT_ACCEPT_TRUE_FOR_1`, `DONT_ACCEPT_BLANKLINE`, `NORMALIZE_WHITESPACE`, `ELLIPSIS`, `SKIP`, `IGNORE_EXCEPTION_DETAIL`, `COMPARISON_FLAGS`, `REPORT_UDIFF`, `REPORT_CDIFF`, `REPORT_NDIFF`, `REPORT_ONLY_FIRST_FAILURE`, `FAIL_FAST`, `REPORTING_FLAGS`, `register_optionflag(name) -> uint32` | same names, `uint32` bit constants (`DOC_` prefix not needed); `OPTIONFLAGS_BY_NAME: Map[str, uint32]`; directive text `# doctest: +ELLIPSIS` kept as in 18.3 |
| `BLANKLINE_MARKER` (`"<BLANKLINE>"`), `ELLIPSIS_MARKER` (`"..."`) | `BLANKLINE_MARKER`, `ELLIPSIS_MARKER` | |
| `Example(source, want, exc_msg=None, lineno=0, indent=0, options=None)` | `Example` `$struct` | fields `source`, `want`, `exc_msg`, `lineno`, `indent`, `options (Map[uint32, bool])`; `$eq`, `$hash` |
| `DocTest(examples, globs, name, filename, lineno, docstring)` | `DocTest` `$struct` | fields `examples`, `globs`, `name`, `filename`, `lineno`, `docstring`; `$repr`, `$eq`, `$hash`, `$lt` (ordering by name, filename, lineno, id) |
| `DocTestParser` | `DocTestParser` `$cls` | `get_doctest(string, globs, name, filename, lineno) -> DocTest`, `get_examples(string, name='<string>') -> Example[]`, `parse(string, name='<string>') -> (str|Example)[]`; internal `_parse_example`, `_parse_options`, `_min_indent`, `_check_prompt_blank`, `_check_prefix` and regexes `_EXAMPLE_RE`, `_OPTION_DIRECTIVE_RE`, `_IS_BLANK_OR_COMMENT` |
| `DocTestFinder(verbose=False, parser=DocTestParser(), recurse=True, exclude_empty=True)` | `DocTestFinder` `$cls` | `find(obj, name=None, module=None, globs=None, extraglobs=None) -> DocTest[]`; internal `_from_module`, `_find`, `_get_test`, `_find_lineno`, `_is_routine`; module `$doc` tables supply docstrings |
| `DocTestRunner(checker=None, verbose=None, optionflags=0)` | `DocTestRunner` `$cls` | attrs `DIVIDER`, `optionflags`, `original_optionflags`, `checker`, `tries`, `failures`, `skips`, `test`, `debugger`, `save_linecache_getlines`, `_name2ft`, `_fakeout`; methods `report_start`, `report_success`, `report_failure`, `report_unexpected_exception`, `run(test, compileflags=None, out=None, clear_globs=True) -> TestResults`, `summarize(verbose=None) -> TestResults`, `merge(other)`, `_run`, `_failure_header`, `_patched_linecache_getlines`, `__run` -> `run_examples` |
| `DebugRunner` | `DebugRunner` `$cls` | `run` raises `DocTestFailure` or `UnexpectedException` |
| `DocTestFailure(test, example, got)`, `UnexpectedException(test, example, exc_info)` | `$struct`s | |
| `OutputChecker` | `OutputChecker` `$cls` | `check_output(want, got, optionflags) -> bool`, `output_difference(example, got, optionflags) -> str`, `_do_a_fancy_diff` -> `do_fancy_diff` |
| `TestResults(failed, attempted, skipped=0)` | `TestResults` `$struct` | named tuple |
| `testmod(m=None, name=None, globs=None, verbose=None, report=True, optionflags=0, extraglobs=None, raise_on_error=False, exclude_empty=False)` | `testmod` | returns `TestResults` |
| `testfile(filename, module_relative=True, name=None, package=None, globs=None, verbose=None, report=True, optionflags=0, extraglobs=None, raise_on_error=False, parser=DocTestParser(), encoding=None)` | `testfile` | |
| `run_docstring_examples(f, globs, verbose=False, name="NoName", compileflags=None, optionflags=0)` | `run_docstring_examples` | |
| `DocTestSuite(module=None, globs=None, extraglobs=None, test_finder=None, **options)`, `DocFileSuite(*paths, **kw)` | `doc_test_suite`, `doc_file_suite` | return `TestSuite` (28.1); `DocTestCase`, `SkipDocTestCase`, `DocFileCase` as `TestCase` subclasses with `setUp`, `tearDown`, `runTest`, `format_failure`, `debug`, `id`, `shortDescription` |
| `set_unittest_reportflags(flags)` | `set_unittest_reportflags` | returns old flags |
| `script_from_examples(s)`, `testsource(module, name)`, `debug_src(src, pm=False, globs=None)`, `debug_script(src, pm=False, globs=None)`, `debug(module, name, pm=False)` | same snake_case | `debug*` launch `std-debug-library.md` REPL |
| `_SpoofOut`, `_OutputRedirectingPdb`, `_extract_future_flags`, `_normalize_module`, `_load_testfile`, `_indent`, `_exception_traceback`, `_module_relative_path`, `_comment_line`, `_ellipsis_match`, `_strip_exception_details` | internal; `_ellipsis_match` behaviour documented in `OutputChecker` |
| `TestResults`, `__test__` dict | `$doc_tests` module table | extra named docs for finder |

## 28.5 New names (PENDING numbers)

`ERR_TESTING_COMPAT_REMOVED_ALIAS`, `ERR_TESTING_INTERRUPTED`, `ERR_TESTING_MOCK_UNSAFE_ATTR`, `ERR_TESTING_MOCK_SEALED`, `ERR_TESTING_LOAD_FAILED`, `ERR_TESTING_DOCTEST_FAILURE`, `ERR_TESTING_DOCTEST_UNEXPECTED_EXCEPTION`, `ERR_TESTING_BAD_OPTIONFLAG`; all additions to `TestingLibError` (band `E14550..E14569` has 2 free slots, the remaining names take the next free overflow range, request `R13-TEST-compat`).

## 28.6 Tests for 28

Loader discover and name resolution, suite iteration and counting, result counters for every outcome, text runner output shape and durations, `TestProgram` options, cleanup order (instance, class, module), `subTest`, each mock assertion and `reset_mock` options, `patch` forms and `stopall`, `PropertyMock` get/set, `seal`, `mock_open` reads, `ThreadingMock` waits, doctest parser edge cases (blank-line marker, ellipsis, directives, exception messages), runner counters and `FAIL_FAST`, `DebugRunner` exceptions, `DocTestSuite` integration.


## Additional source libraries: test runner (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `factory-boy` | test data factories | testing module fixtures and factories |
| `testify` | assertions and suites for Go | testing module asserts |
| `mockery` | generates mocks for Go | testing module doubles |
| `gomock` | mock framework for Go | testing module doubles |
| `go-cmp` | deep comparison with diffs | testing module structural equality with diffs |
| `ginkgo` | behavior style test framework | testing module describe and it blocks |
| `gomega` | matcher library | testing module matchers |
| `mockall` | mock objects for Rust traits | testing module doubles |
| `divan` | benchmark framework for Rust | testing module bench |
| `wiremock` | http mock server | testing module http doubles |
| `RestAssured` | http api test dsl for Java | testing module http assertions |
| `WireMock` | http mock server for Java | testing module http doubles |
| `vitest` | test runner for TypeScript | testing module runner |
| `cypress` | browser end to end testing | testing module browser driver over the scraping module |
| `GoogleTest` | unit test framework for C++ | testing module runner |
| `Catch2` | test framework for C++ | testing module runner |
| `test-drive` | test framework for Fortran | testing module runner |
| `pFUnit` | unit tests for Fortran | testing module runner |
