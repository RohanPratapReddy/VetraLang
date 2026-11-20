# STANDARD DEVTOOLS TESTING LIBRARY ($std::devtools::testing)

- **NOTE**: This specification defines **`$std::devtools::testing`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`. One facade `vetra/std/devtools/testing/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`testing/GAPS.md`, `testing/INTERFACES.md`, `tests/stdlib/devtools_testing`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `test_run` | test runner | `test_run_` | pytest | `test_runner` |
| `unit_test` | unit test framework | `unit_test_` | unittest | `unit_test_framework` |
| `property_test` | property based testing | `property_test_` | hypothesis | `property_testing` |
| `coverage_plugin` | coverage plugin for the test runner | `coverage_plugin_` | pytest-cov | `test_coverage_plugin` |
| `test_mock` | mocking helpers | `test_mock_` | pytest-mock | `test_mocking` |
| `parallel_test` | parallel test execution | `parallel_test_` | pytest-xdist | `parallel_test_runner` |
| `async_test` | asynchronous test support | `async_test_` | pytest-asyncio | `async_test_support` |
| `benchmark` | benchmark fixture and regression compare | `benchmark_` | pytest-benchmark | `benchmark_regression` |
| `line_coverage` | line and branch coverage | `line_coverage_` | coverage | `line_coverage` |
| `session_run` | session runner | `session_run_` | nox | `session_runner` |
| `environment_matrix` | environment matrix runner | `environment_matrix_` | tox | `environment_matrix_runner` |
| `disposable_container` | disposable test containers | `disposable_container_` | testcontainers | `disposable_containers` |
| `web_request_mock` | HTTP client request mocking | `web_request_mock_` | respx | `web_request_mock` |
| `web_response_mock` | HTTP response mocking | `web_response_mock_` | responses | `web_response_mock` |
| `browser_automation` | browser automation | `browser_automation_` | playwright | `browser_automation` |

---

## PART 1: TEST RUN (module part `test_run`, converted from pytest)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of the Python `pytest` test framework (collection, fixtures, marks, parametrization, assertion reporting, plugins, exit codes).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`. Dunder syntax is converted (`__init__` is `$new`).
- **NOTE**: The native Vetra framework `std/core/testing` stays the way Vetra tests itself; this module models the pytest **contract** (node ids, exit codes, outcome letters, `-k` selection) so a Vetra tool can drive or report on a pytest style run.
- **NOTE**: Built logic is pure (integers and byte slices); collection, fixtures, plugins and the main loop are stubs that return `ERR_TEST_RUN_NOT_IMPLEMENTED` (see section 8).

#### Table of contents

1. Purpose and architecture
2. Public surface: commands, options, classes, functions
3. Collection tree and node ids
4. Fixtures, marks, parametrization
5. Assertion rewriting and reporting
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

pytest discovers test callables, builds a tree of nodes (`Session > Dir/Package > Module > Class > Function`), computes for each item a closure of fixtures, runs the **runtest protocol** (`setup -> call -> teardown` as three phases, each producing a `TestReport`) and prints a terminal report. Everything that varies is a **hook** (`test_run_*` functions dispatched by pluggy): `pytest_collection_modifyitems`, `pytest_runtest_protocol`, `pytest_runtest_makereport`, `pytest_terminal_summary`. Built in plugins (`terminal`, `junitxml`, `logging`, `capture`, `skipping`, `mark`, `python`, `runner`, `fixtures`, `assertion`, `cacheprovider`, `doctest`, `unittest`, `faulthandler`, `monkeypatch`, `tmpdir`, `warnings`) are all ordinary plugins registered at start.

Layers of the converted design: **config** (ini, command line, environment `PYTEST_ADDOPTS`, `PYTEST_PLUGINS`, `PYTEST_DISABLE_PLUGIN_AUTOLOAD`), **collect** (node tree and ids), **run** (protocol and reports), **report** (terminal letters and summary), **exit** (ExitCode). Only exit, node id and selection arithmetic is built; the rest is specified here and stubbed.

### 2. PUBLIC SURFACE

#### 2.1 Command line options (`pytest [options] [file_or_dir ...]`)

| Option | Meaning |
| :--- | :--- |
| `-k EXPR` | select by name substring/expression (`and`, `or`, `not`, parentheses), case insensitive |
| `-m MARKEXPR` | select by marker expression |
| `-x`, `--exitfirst`, `--maxfail=N` | stop after the first / N-th failure |
| `-q`, `-v`, `-vv`, `-s`, `-ra`, `-rA`, `-rfE`... | verbosity, capture off, short summary letters |
| `--lf`, `--ff`, `--nf`, `--sw`, `--sw-skip`, `--cache-clear`, `--cache-show` | cache plugin (last failed, failed first, new first, stepwise) |
| `--tb=auto/long/short/line/native/no`, `--showlocals`, `--full-trace` | traceback style |
| `--co`, `--collect-only`, `--fixtures`, `--fixtures-per-test`, `--markers`, `--setup-show`, `--setup-plan`, `--setup-only` | inspection |
| `--durations=N`, `--durations-min` | slowest tests |
| `-p NAME`, `-p no:NAME`, `-c FILE`, `--rootdir`, `--confcutdir`, `--import-mode=prepend/append/importlib`, `-o ini=val` | plugins and configuration |
| `--junitxml=PATH`, `--junit-prefix`, `--log-level`, `--log-cli-level`, `--capture=fd/sys/no/tee-sys`, `-W`, `--strict-markers`, `--strict-config`, `--disable-warnings`, `--pdb`, `--trace`, `--doctest-modules`, `--basetemp` | reporters, capture, warnings, debugger, doctest |
| `--version`, `-h` | information |

#### 2.2 API (the `pytest` namespace)

`pytest.main`, `pytest.fixture`, `pytest.mark.{parametrize,skip,skipif,xfail,usefixtures,filterwarnings,<custom>}`, `pytest.param`, `pytest.raises`, `pytest.warns`, `pytest.deprecated_call`, `pytest.approx`, `pytest.fail`, `pytest.skip`, `pytest.xfail`, `pytest.exit`, `pytest.importorskip`, `pytest.fixture` options (`scope`, `params`, `autouse`, `ids`, `name`), `pytest.hookimpl`, `pytest.hookspec`, `pytest.Item`, `Collector`, `Session`, `Config`, `Parser`, `ExitCode`, `UsageError`, `MonkeyPatch`, `Pytester`, `CaptureFixture`, `LogCaptureFixture`, `TempPathFactory`, `RaisesExc`, `ExceptionInfo`.
Built-in fixtures: `request`, `monkeypatch`, `tmp_path`, `tmp_path_factory`, `tmpdir`, `capsys`, `capfd`, `capsysbinary`, `capfdbinary`, `caplog`, `recwarn`, `cache`, `pytestconfig`, `doctest_namespace`, `record_property`, `record_xml_attribute`, `testdir`/`pytester`.
Ini keys: `addopts`, `testpaths`, `python_files`, `python_classes`, `python_functions`, `norecursedirs`, `minversion`, `markers`, `xfail_strict`, `filterwarnings`, `log_*`, `junit_*`, `cache_dir`, `consider_namespace_packages`, `pythonpath`, `required_plugins`, `tmp_path_retention_count`, `tmp_path_retention_policy`.

#### 2.3 ExitCode

| Value | Name | When |
| :--- | :--- | :--- |
| 0 | OK | all collected tests passed |
| 1 | TESTS_FAILED | some failed or errored |
| 2 | INTERRUPTED | KeyboardInterrupt, `pytest.exit`, collection error with `-x` |
| 3 | INTERNAL_ERROR | exception in pytest or a plugin |
| 4 | USAGE_ERROR | bad command line, `UsageError` |
| 5 | NO_TESTS_COLLECTED | nothing selected |

Outcome letters in the progress line: `.` passed, `F` failed, `E` error (in setup/teardown), `s` skipped, `x` xfailed, `X` xpassed.

### 3. COLLECTION TREE AND NODE IDS

A node id is `relative/path.py::Class::function[param_id]`. Segments are separated by `::`; the parametrize id is a bracket suffix on the last segment and may itself contain `::` (it is opaque text up to the closing `]`). Parametrize ids derive from values: numbers and strings as text, other objects `argname + index`, joined by `-` for several arguments. Collection imports modules (in `prepend` mode inserting the first directory without `__init__.py` into `sys.path`), asserts file names against `python_files` (default `test_*.py`, `*_test.py`), classes against `Test*` (and no `__init__`), functions against `test*`. Duplicate ids are made unique by suffixes `0`, `1`.

### 4. FIXTURES, MARKS, PARAMETRIZATION

Fixtures are resolved per item from `request.fixturenames`; scopes `function < class < module < package < session` decide caching; a higher scoped fixture may not request a lower scoped one (`ScopeMismatch`). Finalizers run in reverse creation order; yield fixtures run the code after `yield` as finalizer. `autouse` fixtures are added for every item in their scope. Parametrized fixtures reorder items to minimise setup (`reorder_items`). Marks are metadata (`Mark(name, args, kwargs)`), unknown marks warn (`PytestUnknownMarkWarning`) or error under `--strict-markers`. `skipif` conditions evaluate Python expressions in the module namespace. `xfail(strict=True)` turns an unexpected pass into a failure.

### 5. ASSERTION REWRITING AND REPORTING

An import hook (`AssertionRewritingHook`, a `sys.meta_path` finder) rewrites `assert` statements of test modules and registered plugins at AST level into code that records sub-expression values, so a failure prints the operands and a diff (`-v` shows full diffs of sequences, dicts, sets and text). Rewritten bytecode is cached in `__pycache__/*.pyc` tagged `-pytest-<version>`. The terminal reporter writes a header (platform, rootdir, plugins), the progress letters, then `FAILURES`, `ERRORS`, `warnings summary` and the short summary line `N failed, M passed in 1.23s`.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- A node id with an unmatched `[`, an empty segment (`a.py::`, `::t`) or an empty string is invalid; `-k` is a case insensitive substring over the item name and the names of its parents and marks.
- Exit code precedence: interrupted, then failures/errors, then empty collection (5), else OK; `--suppress-no-test-exit-code` plugin variants map 5 to 0.
- Windows: path ids use `/` after normalisation; `tmp_path` retention differs; `capfd` uses file descriptor duplication (dup2) on every platform, not available when stdout is not a file descriptor.
- Security: `conftest.py` and `-p` plugins execute arbitrary code at collection; `PYTEST_PLUGINS` and entry points are an injection surface; `skipif("expr")` string conditions are `eval`ed; untrusted repositories must not be collected.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::test_runner;

$fn:"run_gate"(uint64 failed, uint64 errors, uint64 collected) -> int64 {
    # status int64 returns, out parameters for payloads, ExitCode as integers
    $var: uint64 parts <- 0; $var: uint64 param_at <- 0;
    $var: int64 st <- test_run_nodeid_split("tests/test_a.py::TestX::test_y[1-2]", &parts, &param_at);
    $if (st != 0) { $ret st; }                      # ERR_TEST_RUN_BAD_NODEID
    $if (test_run_name_matches("test_login_ok", "LOGIN")) { $ret test_run_exit_code(failed, errors, collected, false); }
    $ret TEST_RUN_EXIT_NO_TESTS_COLLECTED;
}
```

Final spelling (after generics, closures and strings as values): `$fn:"test_run_main"(args <- $list[string]) -> Result[ExitCode, PytestError]`, fixtures as `$@fixture(scope <- "module")` decorated functions, parametrization as `$@parametrize("a,b", [(1,2),(3,4)])`, `$raises(Error) { ... }` as a context block. Each status maps to `PytestError` (`ERR_TEST_RUN_USAGE` -> `UsageError`, `ERR_TEST_RUN_INTERNAL` -> internal error, `ERR_TEST_RUN_BAD_NODEID` -> `ValueError`).

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11470..11477. Files: `vpi.vtra` (facade), `errors.vtra`, `logic.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`; gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `test_run_exit_code`, `TEST_RUN_EXIT_*` | built | ExitCode selection |
| `test_run_nodeid_split` | built | `::` and `[param]` grammar |
| `test_run_name_matches` | subset | plain substring form of `-k` |
| `test_run_outcome_letter`, `PYTEST_OUT_*` | built | progress letters |
| `test_run_main`, `test_run_collect`, `test_run_fixture_request`, `test_run_parametrize`, `test_run_raises`, `test_run_approx` | stub | `ERR_TEST_RUN_NOT_IMPLEMENTED` |
| built-in fixtures, assertion rewriting, hooks, reporters | out-of-scope | Python runtime features |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_TEST_RUN_BAD_NODEID, ERR_TEST_RUN_USAGE, ERR_TEST_RUN_NO_TESTS, ERR_TEST_RUN_INTERRUPTED, ERR_TEST_RUN_INTERNAL,
    ERR_TEST_RUN_NOT_IMPLEMENTED, TEST_RUN_EXIT_OK, TEST_RUN_EXIT_TESTS_FAILED, TEST_RUN_EXIT_INTERRUPTED, TEST_RUN_EXIT_INTERNAL_ERROR,
    TEST_RUN_EXIT_USAGE_ERROR, TEST_RUN_EXIT_NO_TESTS_COLLECTED, TEST_RUN_OUT_PASSED, TEST_RUN_OUT_FAILED, TEST_RUN_OUT_ERROR,
    TEST_RUN_OUT_SKIPPED, TEST_RUN_OUT_XFAIL, TEST_RUN_OUT_XPASS, test_run_exit_code, test_run_nodeid_split, test_run_name_matches,
    test_run_outcome_letter, test_run_main, test_run_collect, test_run_fixture_request, test_run_parametrize, test_run_raises, test_run_approx };
```

---

## PART 2: UNIT TEST (module part `unit_test`, converted from unittest)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of the Python standard library `unittest` (xUnit TestCase, TestSuite, TestLoader, TextTestRunner, mock).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case` (`assertEqual` becomes `assert_equal`, `setUp` becomes `set_up`).
- **NOTE**: Built logic: discovery pattern match, method prefix, dotted test ids, almost-equal on fixed point values, exit code. The class machinery is stubbed with `ERR_UNIT_TEST_NOT_IMPLEMENTED` (section 8). The native framework stays `std/core/testing`.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Loader and discovery algorithm
4. TestCase protocol and assertions
5. Runner, result, signals
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`unittest` follows xUnit: a **TestCase** subclass groups test methods (names starting with `test`); a **TestSuite** is a composite of cases and suites; a **TestLoader** builds suites from names, modules or directories; a **TestRunner** (`TextTestRunner`) runs a suite into a **TestResult** and prints a report; `unittest.main()` (`TestProgram`) wires them to the command line and `sys.exit`. Fixtures are methods: `setUp/tearDown` per test, `setUpClass/tearDownClass` per class, `setUpModule/tearDownModule` per module, `addCleanup` (LIFO), `enterContext`.

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Command line | `python -m unittest [tests...]`, `discover -s DIR -p PATTERN -t TOP`, `-v`, `-q`, `-f/--failfast`, `-c/--catch`, `-b/--buffer`, `-k PATTERN` (substring or glob `*x*`), `--locals`, `--durations N` |
| Classes | `TestCase`, `IsolatedAsyncioTestCase`, `FunctionTestCase`, `TestSuite`, `TestLoader`, `TextTestRunner`, `TextTestResult`, `TestResult`, `TestProgram`, `SkipTest`, `defaultTestLoader` |
| Decorators | `skip(reason)`, `skipIf`, `skipUnless`, `expectedFailure`, `addModuleCleanup`, `enterModuleContext` |
| Assertions | `assertEqual/NotEqual`, `assertTrue/False`, `assertIs/IsNot/IsNone/IsNotNone`, `assertIn/NotIn`, `assertIsInstance`, `assertRaises/Regex`, `assertWarns/Regex`, `assertLogs/NoLogs`, `assertAlmostEqual/NotAlmostEqual(places, delta)`, `assertGreater(Equal)/Less(Equal)`, `assertRegex/NotRegex`, `assertCountEqual`, `assertMultiLineEqual`, `assertSequenceEqual`, `assertListEqual/TupleEqual/SetEqual/DictEqual`, `fail`, `subTest`, `skipTest` |
| Mock | `Mock`, `MagicMock`, `AsyncMock`, `NonCallableMock`, `PropertyMock`, `patch` (+`.object .dict .multiple`), `create_autospec`, `sentinel`, `call`, `ANY`, `DEFAULT`, `seal`, `mock_open` |
| Loader attributes | `testMethodPrefix` ("test"), `sortTestMethodsUsing`, `suiteClass`, `testNamePatterns` |
| Result API | `wasSuccessful`, `failures`, `errors`, `skipped`, `expectedFailures`, `unexpectedSuccesses`, `testsRun`, `addSubTest`, `startTest/stopTest`, `shouldStop`, `buffer`, `failfast` |

### 3. LOADER AND DISCOVERY ALGORITHM

`discover(start_dir, pattern="test*.py", top_level_dir)`: walk the directory in sorted order; files whose name matches `pattern` (`fnmatch`: `*`, `?`, `[seq]`, `[!seq]`) are imported as modules; packages (directories with `__init__.py`) are recursed into if they match; a name or path is converted to a dotted module name relative to the top level (`pkg/sub/test_x.py` -> `pkg.sub.test_x`). Within a module every `TestCase` subclass contributes its methods satisfying `name.startswith(testMethodPrefix)` and callable, ordered by `sortTestMethodsUsing` (string comparison). A test id is the dotted path `module.Class.method`; `loadTestsFromName("pkg.mod.Class.method")` resolves each component by import then attribute lookup. `-k` filters by substring (or `fnmatch` when the pattern contains `*`) over the full id.

### 4. TESTCASE PROTOCOL AND ASSERTIONS

`run(result)` calls `startTest`, then in order `setUp`, the test method, `tearDown`, `doCleanups`, mapping exceptions: `AssertionError` -> failure; `SkipTest` -> skipped; any other exception -> error; with `expectedFailure` the sense is inverted (`addExpectedFailure`/`addUnexpectedSuccess`). `subTest(msg, **params)` runs a block as an independent outcome without aborting the test. `assertAlmostEqual(first, second, places=7)` passes when `round(abs(first - second), places) == 0` (Python rounding is half to even, so a difference of exactly half a unit still passes); with `delta` it passes when `abs(first - second) <= delta`; giving both is a `TypeError`. `assertEqual` dispatches on type to type-specific equality functions (list, tuple, dict, set, multi-line string) which build the diff message (`difflib.ndiff`).

### 5. RUNNER, RESULT, SIGNALS

`TextTestRunner.run(suite)` prints `.`, `F`, `E`, `s`, `x`, `u` (unexpected success) per test (or full lines with `-v`), then the failure tracebacks, `Ran N tests in 0.012s` and `OK` / `FAILED (failures=2, errors=1, skipped=3)`. `unittest.main` exits with `0` when `result.wasSuccessful()` (no failures, errors or unexpected successes) else `1`; usage errors exit 2. `-c` installs a SIGINT handler (`installHandler`) so the first Ctrl-C lets the current test finish and reports the results; `-b` swaps `sys.stdout/stderr` with buffers shown only for failures.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- A dotted test id with an empty component (`a..b`, leading or trailing dot) cannot be resolved (`ValueError`/`ImportError`).
- `fnmatch` is case sensitive on POSIX, case folded on Windows (`fnmatch` vs `fnmatchcase`).
- Test discovery imports every matching file: untrusted trees execute code. `unittest.mock.patch` of a `target` string imports it.
- Async: `IsolatedAsyncioTestCase` creates one event loop per test; `setUp` may be `asyncSetUp`.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::unit_test_framework;

$fn:"discover_gate"(&[uint8] file_name, &[uint8] method_name) -> int64 {
    $if (!unit_test_fnmatch("test*.py", file_name)) { $ret ERR_UNIT_TEST_BAD_PATTERN; }
    $if (!unit_test_is_test_method(method_name, "test")) { $ret ERR_UNIT_TEST_SKIP; }
    $var: uint64 parts <- 0;
    $ret unit_test_test_id_parts("pkg.mod.Case.test_a", &parts);   # 0, parts = 4
}
# assertAlmostEqual(1.0000004, 1.0, places=5) on values scaled by 10^7: unit_test_almost_equal(10000004, 10000000, 7, 5) -> true
```

Final spelling: `$@test_case` struct with methods `$fn:"test_x"(&self)`, `self.assert_equal(a, b)`, `$sub_test("msg") { ... }`; `unit_test_main(args) -> Result[ExitCode, UnittestError]`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11478..11485. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `unit_test_fnmatch` | subset | `*` `?` only |
| `unit_test_is_test_method` | built | prefix rule |
| `unit_test_test_id_parts` | built | dotted id grammar |
| `unit_test_almost_equal` | subset | fixed point integers, half to even |
| `unit_test_exit_code` | built | wasSuccessful rule |
| `unit_test_main`, `unit_test_discover`, `unit_test_run_suite`, `unit_test_assert_raises`, `unit_test_sub_test`, `unit_test_mock_patch` | stub | `ERR_UNIT_TEST_NOT_IMPLEMENTED` |
| decorators, signals, async case, mock classes | out-of-scope | Python runtime features |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_UNIT_TEST_BAD_TEST_ID, ERR_UNIT_TEST_ASSERTION, ERR_UNIT_TEST_SKIP, ERR_UNIT_TEST_BAD_PATTERN, ERR_UNIT_TEST_NOT_IMPLEMENTED,
    unit_test_fnmatch, unit_test_is_test_method, unit_test_test_id_parts, unit_test_almost_equal, unit_test_exit_code, unit_test_main,
    unit_test_discover, unit_test_run_suite, unit_test_assert_raises, unit_test_sub_test, unit_test_mock_patch };
```

---

## PART 3: PROPERTY TEST (module part `property_test`, converted from hypothesis)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of the Python `hypothesis` property-based testing library.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: `std/core/testing/property.vtra` already offers generic property checks; this module adds the Hypothesis specific parts: seed replay, ranged draws, shrink order, health check rules. Strategies, `given` and the database are stubs (`ERR_PROPERTY_TEST_NOT_IMPLEMENTED`).

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Engine: choice sequence, generation, shrinking
4. Health checks, settings, database
5. Stateful testing
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

Hypothesis generates inputs for a test from **strategies**, runs the test many times (`max_examples`, default 100), and on failure **shrinks** the input to a minimal counterexample, replayable from a database or a printed `@reproduce_failure`. The engine (`hypothesis.internal.conjecture`) works on a **choice sequence**: every strategy draws primitive choices (integers, booleans, floats, bytes, strings) from a `ConjectureData`; shrinking edits the sequence, never the values, so all strategies shrink for free.

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Decorators | `given(*strategies, **kw)`, `example(...)` (+`.xfail`), `seed(n)`, `settings(...)`, `reproduce_failure(version, blob)`, `reject()`, `assume(cond)`, `note(msg)`, `event(msg)`, `target(value, label)`, `find(strategy, condition)` |
| settings | `max_examples`, `deadline`, `derandomize`, `database`, `phases`, `verbosity`, `suppress_health_check`, `stateful_step_count`, `report_multiple_bugs`, `print_blob`, `backend`, profiles (`register_profile`, `load_profile`) |
| Enums | `Phase` (explicit, reuse, generate, target, shrink, explain), `Verbosity` (quiet, normal, verbose, debug), `HealthCheck` (data_too_large, filter_too_much, too_slow, return_value, large_base_example, not_a_test_method, function_scoped_fixture, differing_executors) |
| Strategies | `integers`, `booleans`, `floats`, `fractions`, `decimals`, `complex_numbers`, `text`, `characters`, `binary`, `lists`, `sets`, `frozensets`, `dictionaries`, `tuples`, `fixed_dictionaries`, `iterables`, `one_of`, `sampled_from`, `permutations`, `just`, `none`, `nothing`, `builds`, `from_type`, `from_regex`, `from_lark`, `register_type_strategy`, `recursive`, `deferred`, `composite`, `data`, `shared`, `runner`, `datetimes`, `dates`, `times`, `timedeltas`, `timezones`, `uuids`, `emails`, `ip_addresses`, `functions`, `randoms`, `slices`, `text` alphabets, `SearchStrategy` (`map`, `filter`, `flatmap`, `example`) |
| Stateful | `RuleBasedStateMachine`, `rule`, `initialize`, `invariant`, `precondition`, `Bundle`, `consumes`, `multiple`, `run_state_machine_as_test` |
| Errors | `Unsatisfiable`, `Flaky`, `FailedHealthCheck`, `InvalidArgument`, `DeadlineExceeded`, `HypothesisException`, `HypothesisWarning` |
| Extras | `hypothesis.extra.numpy/pandas/django/dateutil/pytz/lark/ghostwriter/cli/codemods` |
| CLI | `hypothesis write MODULE`, `hypothesis fuzz` |

### 3. ENGINE: CHOICE SEQUENCE, GENERATION, SHRINKING

**Generation.** A random source seeded from the example database, `@seed` or system entropy fills choices; ranged integers use a bit mask and rejection (`draw_integer(min, max)`): the mask is the smallest `2^k - 1 >= max - min`, a draw above the span is retried so the distribution is uniform. Small integers and boundary values are favoured by a bias mixture (weights toward 0, +-1, min, max).

**Shrinking.** Passes (`ShrinkPass`) minimise the choice sequence in "shortlex" order (shorter first, then lexicographically smaller): `pass_to_descendant`, `adaptive_example_deletion`, `minimize_individual_choices` (integers binary-search toward their shrink target, zero by default), `reorder_examples`, `lower_common_node_offset`, `redistribute_numeric_pairs`. For an integer the order is magnitude first and positive before negative, i.e. 0, 1, -1, 2, -2; candidates are the target, then the midpoint between current and target, then one step toward it. A shrink is accepted only if the test still fails with the **same** interesting origin (exception type and location).

### 4. HEALTH CHECKS, SETTINGS, DATABASE

`filter_too_much` fires when many examples are rejected by `filter`/`assume` before enough valid ones are found (50 invalid before 10 valid); `too_slow`, `data_too_large` (examples above the 8 KiB buffer) and `large_base_example` are the other generation checks. `deadline` (default 200 ms) raises `DeadlineExceeded`, rerun to detect `Flaky` when the failure does not reproduce. The `ExampleDatabase` (`DirectoryBasedExampleDatabase` under `.hypothesis/examples`, `InMemoryExampleDatabase`, `MultiplexedDatabase`, `ReadOnlyDatabase`, `GitHubArtifactDatabase`) stores failing choice sequences keyed by function and replays them first (phase `reuse`).

### 5. STATEFUL TESTING

A `RuleBasedStateMachine` subclass declares rules (steps with strategy arguments), `initialize` rules (run once, first), `invariant`s (checked after every step), `precondition`s (guards) and `Bundle`s (named pools of generated values, `consumes` removes an entry). The engine draws a sequence of up to `stateful_step_count` (50) rule applications and shrinks it like any other input.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- `integers(lo, hi)` with `lo > hi` is `InvalidArgument`; with no bounds the range is a large symmetric interval with bias to small values.
- Float draws include NaN, infinities and subnormals unless excluded; `deadline` makes slow CI flaky, hence profiles.
- The database directory stores replay data: it may contain sensitive inputs; sharing it publishes them. `@reproduce_failure` blobs are version locked.
- `from_regex` and `builds` execute user type constructors; `find()` and `ghostwriter` import user modules.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::property_testing;

$fn:"fuzz_sum"(uint64 seed, uint64 cases) -> int64 {
    $var: uint64 st <- seed; $var: int64 v <- 0; $var: uint64 i <- 0;
    $while (i < cases) {
        $var: int64 s <- property_test_draw_range(&st, 0 - 100, 100, &v);   # integers(-100, 100)
        $if (s != 0) { $ret s; }
        $if (v > 90) { $ret ERR_PROPERTY_TEST_FALSIFIED; }                  # a failing property, then shrink:
        i += 1;
    }
    $ret 0;
}
# shrink candidates for a failing 97 with target 0: 0, 48, 96 (attempts 0, 1, 2)
```

Final spelling: `$@given(a <- integers(0, 100))` on a test function, `$strategy[T]` generic with `.map`/`.filter`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11486..11493. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `property_test_next` | subset | splitmix64 stream, verified against an independent oracle |
| `property_test_draw_range` | subset | mask and rejection draw |
| `property_test_shrink_key`, `property_test_shrink_step` | subset | integer shrink order, no predicate loop |
| `property_test_filter_too_much` | built | 50 / 10 rule |
| `property_test_given`, `_strategy`, `_settings`, `_assume`, `_stateful_run`, `_database_load` | stub | `ERR_PROPERTY_TEST_NOT_IMPLEMENTED` |
| float, text, regex, extras, ghostwriter, CLI | out-of-scope | float and third party scope |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_PROPERTY_TEST_BAD_RANGE, ERR_PROPERTY_TEST_UNSATISFIABLE, ERR_PROPERTY_TEST_FALSIFIED, ERR_PROPERTY_TEST_FLAKY,
    ERR_PROPERTY_TEST_NOT_IMPLEMENTED, property_test_next, property_test_draw_range, property_test_shrink_key, property_test_shrink_step,
    property_test_filter_too_much, property_test_given, property_test_strategy, property_test_settings, property_test_assume,
    property_test_stateful_run, property_test_database_load };
```

---

## PART 4: COVERAGE PLUGIN (module part `coverage_plugin`, converted from pytest-cov)

- **NOTE**: This specification defines **`$std::devtools::coverage_plugin_cov`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.coverage_plugin_cov" get .`). It is the reverse engineered Vetra form of the `pytest-cov` plugin and the reporting rules of `coverage.py` it drives.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`, the module name `coverage_plugin_cov` uses an underscore.
- **NOTE**: Built logic: percentage with the never-0/never-100 clamps, fail-under, missing line range text. Tracing, data files and reporters are stubs (`ERR_COVERAGE_PLUGIN_COV_NOT_IMPLEMENTED`). Execution tracing hooks for Vetra live in `std/core/profiler` and `std/core/debug`.

#### Table of contents

1. Purpose and architecture
2. Public surface: options, ini keys, API
3. Tracing mechanisms
4. Data files, combine, subprocess and xdist support
5. Reports and arithmetic
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`pytest-cov` is a pytest plugin that starts a `coverage.Coverage` object before collection (`pytest_load_initial_conftests`), so import-time lines of the code under test are measured, and stops it after the run (`pytest_terminal_summary` reports). Classes: `CovPlugin` (session control, report production, fail-under), `CovController` (`Central`, `DistMaster`, `DistWorker` for xdist), `StoreReport`, helper `embed` (the `pytest-cov.pth` startup file and `COV_CORE_SOURCE/CONFIG/DATAFILE/BRANCH/CONTEXT` environment variables for subprocesses).

### 2. PUBLIC SURFACE

| Option | Meaning |
| :--- | :--- |
| `--cov[=SOURCE]` | enable, measure package/path SOURCE (repeatable); bare `--cov` = current directory |
| `--cov-report=TYPE[:DEST]` | `term`, `term-missing` (`:skip-covered`), `annotate`, `html`, `xml`, `json`, `lcov`; repeatable |
| `--cov-config=FILE` | coveragerc / pyproject / tox.ini / setup.cfg |
| `--no-cov-on-fail`, `--no-cov` | skip report after failures / disable |
| `--cov-reset`, `--cov-append` | erase old data / add to existing data file |
| `--cov-fail-under=MIN` | exit status 1 when the total is below MIN |
| `--cov-branch` | branch coverage |
| `--cov-context=test` | per test dynamic contexts |
| `COVERAGE_FILE`, `COV_CORE_*` | data file path, subprocess activation |

`coverage.py` settings used: `[run] source, include, omit, branch, parallel, concurrency, data_file, relative_files, dynamic_context, plugins, sigterm`; `[report] precision, fail_under, show_missing, skip_covered, skip_empty, exclude_lines (default `pragma: no cover`), exclude_also, omit, sort`; `[html] directory, title`; `[xml] output`; `[json] output, pretty_print`.

### 3. TRACING MECHANISMS

coverage.py picks a tracer by Python version: the C tracer (`CTracer`) or the pure Python `PyTracer` using `sys.settrace`, which records `(filename, lineno)` pairs on `line` events; on Python 3.12+ the `sys.monitoring` tool id `COVERAGE_ID` with `LINE` (and `BRANCH` for arcs) events replaces it, returning `DISABLE` for lines already seen. Files are mapped to code objects: the **analysis** compiles the source and extracts executable statements from `co_lines`/`co_lnotab`, minus `exclude_lines` regexes and docstrings; executed lines are a set; branch mode collects arcs `(from_line, to_line)` and compares with possible arcs.

### 4. DATA FILES, COMBINE, SUBPROCESS AND XDIST SUPPORT

The data file `.coverage` is a SQLite database (tables `file`, `line_bits` (numbits blobs), `arc`, `context`, `tracer`, `meta`). With `parallel = true` each process writes `.coverage.<host>.<pid>.<rand>`; `coverage combine` merges them, remapping paths (`[paths]`). Subprocess support: the `.pth` file calls `coverage_plugin_cov.embed.init()`, which starts coverage when `COV_CORE_SOURCE` is set and registers `atexit` and SIGTERM handlers. With xdist `DistMaster` collects worker data into the master's data file.

### 5. REPORTS AND ARITHMETIC

`Numbers.pc_covered = 100.0 * (n_executed + n_executed_branches) / (n_statements + n_branches)`; 100 when there is nothing to execute. `pc_covered_str` rounds to `precision` decimals but **never reports 0 for a non-zero value and never 100 for a value below 100**: a value that rounds to 0 is shown as `10^-precision` (`1` at precision 0), one that rounds to 100 as `100 - 10^-precision` (`99`). `fail_under` compares the total, rounded to `precision`, with the threshold. The **Missing** column compacts sorted line numbers into runs: `1-3, 7, 9-10` (`format_lines`; with branches `7->9` arcs). Terminal table columns: `Name Stmts Miss [Branch BrPart] Cover [Missing]`, then `TOTAL`.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- A descending or repeated line number list is invalid input to the range compactor; a zero statement file counts as 100 % unless `skip_empty`.
- `--cov` bare with xdist on Windows needs `COVERAGE_PROCESS_START`; sigterm handling differs on Windows (no SIGTERM trace flush).
- Data files are SQLite: untrusted `.coverage` files from CI artifacts must not be combined blindly (paths and plugin names inside); `coverage.py` plugins (`plugins =` setting) load arbitrary modules; the `.pth` startup file executes at every interpreter start in that environment.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::test_coverage_plugin;

$buf[uint8:64] text;

$fn:"coverage_gate"(uint64 hit, uint64 total) -> int64 {
    $var: uint64 pct <- 0; $var: uint64 n <- 0;
    $var: int64 st <- coverage_plugin_cov_percent_scaled(hit, total, 2, &pct);     # 1 of 3 -> 3333 (33.33)
    $if (st != 0) { $ret st; }
    $ret coverage_plugin_cov_fail_under(pct, 8000);                                # --cov-fail-under=80.00
}
# coverage_plugin_cov_missing_ranges("1,2,3,7,9,10", text[0:64], &n) -> "1-3, 7, 9-10"
```

Final spelling: `cov_session.start(source <- $list["pkg"], branch <- true)` returning `Result[CoverageData, CovError]`, reports as `report_term_missing(&data) -> string`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11494..11501. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `coverage_plugin_cov_percent_scaled` | subset | half up rounding, precision 0..4 |
| `coverage_plugin_cov_fail_under` | built | threshold compare |
| `coverage_plugin_cov_missing_ranges` | built | run compaction |
| `coverage_plugin_cov_start`, `_stop`, `_combine`, `_report`, `_parse_options` | stub | `ERR_COVERAGE_PLUGIN_COV_NOT_IMPLEMENTED` |
| tracers, SQLite data, html/xml reports, xdist merge | out-of-scope | Python runtime and storage formats |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_COVERAGE_PLUGIN_COV_BAD_PERCENT, ERR_COVERAGE_PLUGIN_COV_BELOW_THRESHOLD, ERR_COVERAGE_PLUGIN_COV_BAD_LINES, ERR_COVERAGE_PLUGIN_COV_NOT_IMPLEMENTED,
    coverage_plugin_cov_percent_scaled, coverage_plugin_cov_fail_under, coverage_plugin_cov_missing_ranges, coverage_plugin_cov_start, coverage_plugin_cov_stop,
    coverage_plugin_cov_combine, coverage_plugin_cov_report, coverage_plugin_cov_parse_options };
```

---

## PART 5: TEST MOCK (module part `test_mock`, converted from pytest-mock)

- **NOTE**: This specification defines **`$std::devtools::test_mock_mock`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.test_mock_mock" get .`). It is the reverse engineered Vetra form of the `pytest-mock` plugin (the `mocker` fixture) over `unittest.mock`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: call count assertions, `side_effect` iteration, argument matching with `ANY`, `assert_any_call` search over int64 argument words. Patching and mock objects are stubs (`ERR_TEST_MOCK_MOCK_NOT_IMPLEMENTED`).

#### Table of contents

1. Purpose and architecture
2. Public surface
3. How patching and spying work
4. Mock object semantics (calls, side effects, matching)
5. Cleanup and teardown
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`pytest-mock` wraps `unittest.mock.patch` into a function scoped fixture, `mocker`, which undoes every patch at test end (so no `with` blocks or decorators). Classes: `MockerFixture` (the `mocker` object, with `_Patcher` as `mocker.patch`), `MockType` aliases, `PytestMockWarning`. Module level fixtures `class_mocker`, `module_mocker`, `package_mocker`, `session_mocker` provide wider scopes.

### 2. PUBLIC SURFACE

| Name | Meaning |
| :--- | :--- |
| `mocker.patch(target, new=DEFAULT, spec, create, spec_set, autospec, new_callable, **kw)` | replace an attribute by dotted path |
| `mocker.patch.object(obj, name, ...)` | replace an attribute of an object |
| `mocker.patch.multiple(target, **kw)`, `mocker.patch.dict(dict, values, clear)` | several attributes / a dictionary |
| `mocker.spy(obj, name)` | wrap preserving behaviour; attributes `spy_return`, `spy_return_list`, `spy_exception` |
| `mocker.stub(name=None)`, `mocker.async_stub(name=None)` | `MagicMock(spec=lambda *args, **kwargs: None)` stubs |
| `mocker.Mock`, `MagicMock`, `NonCallableMock`, `PropertyMock`, `AsyncMock`, `call`, `ANY`, `DEFAULT`, `sentinel`, `mock_open`, `create_autospec`, `seal` | re-exports of `unittest.mock` |
| `mocker.resetall(*, return_value=False, side_effect=False)`, `mocker.stopall()`, `mocker.stop(mock)` | reset call history / undo patches |
| ini `mock_traceback_monkeypatch` (default true), `mock_use_standalone_module` (use the `mock` backport) | configuration |
| Assertions on mocks | `assert_called()`, `assert_called_once()`, `assert_called_with(...)`, `assert_called_once_with(...)`, `assert_any_call(...)`, `assert_has_calls(calls, any_order)`, `assert_not_called()`, `assert_awaited*()` |
| Mock attributes | `called`, `call_count`, `call_args`, `call_args_list`, `method_calls`, `mock_calls`, `return_value`, `side_effect`, `reset_mock()`, `configure_mock()`, `attach_mock()` |

### 3. HOW PATCHING AND SPYING WORK

`patch(target)` splits `"pkg.mod.attr"` at the last dot, imports the module (`importer`), saves the original with `getattr`, and `setattr`s the replacement (a `MagicMock` by default, created with `spec` or `autospec` signatures when requested); `stop()` restores it (or deletes it if `create=True` made it). `mocker.patch` records each started patcher in `_patches_and_mocks` and `mocker.stopall()` stops them in reverse order. `mocker.spy` builds a wrapper with `functools.wraps` (async functions get an async wrapper) around the original, binds `autospec=True` so `self` is handled for methods, records return value or exception, then forwards the call: `spy.side_effect` is the wrapper itself.

### 4. MOCK OBJECT SEMANTICS

A mock stores each call as `call(*args, **kwargs)` in `call_args_list`; `call_count` is its length. `assert_called_once()` requires exactly one call; `assert_not_called()` requires zero; `assert_called()` at least one. Argument comparison is positional equality with the sentinel `ANY` equal to anything. `side_effect` may be an exception (raised), a callable (its return value is used unless `DEFAULT`), or an **iterable** (each call takes the next item; an item that is an exception instance is raised; exhaustion raises `StopIteration`). `assert_any_call` searches the whole list, `assert_has_calls(calls)` needs the calls as a contiguous subsequence (any order when `any_order=True`). `MagicMock` configures all supported magic methods; `autospec` enforces the real signature.

### 5. CLEANUP AND TEARDOWN

The fixture registers `request.addfinalizer(self.stopall)`-like behaviour: patches are undone in reverse order even on failure. Wider scoped `*_mocker` fixtures must not be combined with function scoped state. `resetall` clears history and optionally `return_value`/`side_effect` of every mock created through the fixture.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- Patch the name where it is **looked up**, not where it is defined (`from m import f` binds a new name).
- `spy` on a `staticmethod`/`classmethod` or on a C function needs `autospec` support; spying on a `property` is unsupported.
- `mock_traceback_monkeypatch` removes mock frames from tracebacks by monkeypatching `unittest.mock`, which fails on interpreters with a changed layout.
- Platform neutral. Security: `patch("pkg.mod.attr")` imports modules named by strings; never build targets from untrusted input.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::test_mocking;

$fn:"check_calls"(&[int64] recorded, &[int64] expected) -> int64 {
    # recorded: calls back to back, 2 words each; ANY wildcard in expected
    $var: uint64 at <- 0;
    $var: int64 st <- test_mock_mock_find_call(recorded, 2, expected, &at);   # assert_any_call; ERR_TEST_MOCK_MOCK_ARGS_MISMATCH
    $if (st != 0) { $ret st; }
    $ret test_mock_mock_assert_called(3, 3, TEST_MOCK_MOCK_MODE_EXACT);           # call_count == 3
}
```

Final spelling: `$mocker.patch("pkg.mod.attr", new <- mock)` returning `Result[MockHandle, MockError]`, calls as `$list[Call]`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11502..11509. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `test_mock_mock_assert_called` | built | modes called, never, once, exact |
| `test_mock_mock_side_effect_next` | built | iterable side effect |
| `test_mock_mock_args_match` | subset | int64 words, `TEST_MOCK_MOCK_ANY`, no kwargs |
| `test_mock_mock_find_call` | subset | `assert_any_call` |
| `test_mock_mock_patch`, `_patch_object`, `_spy`, `_stub`, `_async_mock`, `_stopall` | stub | `ERR_TEST_MOCK_MOCK_NOT_IMPLEMENTED` |
| Mock class family, autospec | out-of-scope | dynamic Python objects |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_TEST_MOCK_MOCK_CALL_COUNT, ERR_TEST_MOCK_MOCK_ARGS_MISMATCH, ERR_TEST_MOCK_MOCK_STOP_ITERATION, ERR_TEST_MOCK_MOCK_NOT_CALLED,
    ERR_TEST_MOCK_MOCK_NOT_IMPLEMENTED, TEST_MOCK_MOCK_MODE_CALLED, TEST_MOCK_MOCK_MODE_NEVER, TEST_MOCK_MOCK_MODE_ONCE, TEST_MOCK_MOCK_MODE_EXACT,
    TEST_MOCK_MOCK_ANY, test_mock_mock_assert_called, test_mock_mock_side_effect_next, test_mock_mock_args_match, test_mock_mock_find_call,
    test_mock_mock_patch, test_mock_mock_patch_object, test_mock_mock_spy, test_mock_mock_stub, test_mock_mock_async_mock, test_mock_mock_stopall };
```

---

## PART 6: PARALLEL TEST (module part `parallel_test`, converted from pytest-xdist)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of the `pytest-xdist` plugin (distributed and parallel pytest runs over `execnet`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: `-n` and `--dist` parsing, the initial batch rule, scope keys, least loaded choice. Worker processes and the scheduler loop are stubs (`ERR_PARALLEL_TEST_NOT_IMPLEMENTED`).

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Schedulers
4. Worker protocol (execnet)
5. Crash handling, reporting
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

The controller process (`DSession`, in `xdist/dsession.py`) starts **workers** through `NodeManager` (`xdist/workermanage.py`): each worker is an `execnet` gateway (`popen`, `ssh`, `socket`) running `xdist.remote` which executes a full pytest session over the same configuration, collects the items, and reports the collection to the controller. The controller checks that every worker collected the **same list of node ids in the same order** (otherwise `Different tests were collected` error), then a **scheduler** hands out indices of tests, and workers send back test reports that the controller feeds to the normal terminal reporter.

### 2. PUBLIC SURFACE

| Option | Meaning |
| :--- | :--- |
| `-n N`, `--numprocesses N` | N workers; `auto` = physical CPU count (`psutil` or `os.cpu_count`), `logical` = logical CPUs; `0` disables distribution |
| `--maxprocesses N` | cap for `auto` |
| `--max-worker-restart N` | crashes tolerated (default 4 x workers) |
| `--dist MODE` | `load` (default with `-n`), `loadscope`, `loadfile`, `loadgroup`, `worksteal`, `each`, `no` |
| `-d`, `--tx SPEC`, `--rsyncdir` (removed), `--boxed` (removed), `--looponfail` (moved) | explicit gateways, legacy |
| `-f` | `--looponfail` (pytest-xdist 3 moved to `pytest-looponfail`) |
| `--testrunuid`, `--basetemp` per worker | identification, temp directory per worker `popen-gw0` |
| API | `pytest.mark.parallel_test_group(name)`, fixtures `worker_id` ("master", "gw0"...), `testrunuid`, `request.config.workerinput`, `workeroutput`, hooks `pytest_xdist_setupnodes`, `pytest_configure_node`, `pytest_testnodeready`, `pytest_testnodedown`, `pytest_xdist_node_collection_finished`, `pytest_xdist_auto_num_workers`, `pytest_xdist_make_scheduler`, `pytest_handlecrashitem` |

### 3. SCHEDULERS

- **LoadScheduling** (`load`): pending list of indices; at start each worker gets an initial batch `max(len(pending) // 4 // len(nodes), 2)` items; whenever a worker's queue falls below a low-water mark (`items_per_node_min = max(2, len(collection) // len(nodes) // 4)`) it receives more, so fast workers take more.
- **LoadScopeScheduling** (`loadscope`): groups tests by **scope** = `nodeid.rsplit("::", 1)[0]` (module or module plus class); all tests of a scope go to one worker; a free worker takes the next whole scope (assignment to the least loaded node); `LoadFileScheduling` (`loadfile`) scopes by the file path (text before the first `::`); **LoadGroupScheduling** (`loadgroup`) scopes by the suffix `@name` of the node id (`parallel_test_group` mark) and falls back to the node id itself.
- **WorkStealingScheduling** (`worksteal`): static initial split by contiguous ranges; when a worker runs dry it sends `steal` for half of the longest queue of another worker; the victim confirms which items it had not started.
- **EachScheduling** (`each`): every worker runs every test (n tests x w workers executions).
- **no**: run in the controller as a plain pytest run.

### 4. WORKER PROTOCOL (EXECNET)

Controller to worker commands: `runtests(indices)`, `runtests_all`, `steal(indices)`, `shutdown`, `pytest_xdist.remote` initial `workerinput` dict (`workerid`, `workercount`, `testrunuid`, `mainargv`). Worker to controller events: `workerready`, `collectionstart`, `collectionfinish` (ids, `topdir`), `logstart`, `testreport` (serialised `TestReport` through `report_to_serializable`), `unscheduled`, `logfinish`, `workerfinished` (with `workeroutput`). execnet serialises basic Python values with its own binary format over the channel.

### 5. CRASH HANDLING, REPORTING

A worker that dies mid test is reported as `worker 'gw3' crashed while running 'path::test'` (a failure of the running item through `pytest_handlecrashitem`), replaced by a new worker (`--max-worker-restart` limit; beyond it `maximum crashed workers reached`), and the remaining items are rescheduled. Output: progress letters per completed test prefixed with `[gw0]` in verbose, summary `created: 4/4 workers`.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- `-n auto` on a machine with 0 detectable CPUs uses 1; `-n 0` runs in-process; non numeric values other than `auto`/`logical` are a usage error; `--dist loadgroup` without marks degrades to per-test granularity.
- Non deterministic collection (set iteration, random parametrize ids) fails the collection equality check; session scoped fixtures run once per worker, not once overall.
- Windows spawns workers with `spawn` semantics (`popen` gateways, no fork). Security: `--tx ssh=host` and `socket=` execute code on remote machines; execnet channels are not authenticated or encrypted.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::parallel_test_runner;

$fn:"plan_workers"(&[uint8] n_arg, &[uint8] dist_arg, uint64 pending) -> int64 {
    $var: uint64 workers <- 0; $var: uint64 mode <- 0;
    $var: int64 st <- parallel_test_parse_numprocesses(n_arg, 8, 16, &workers);     # "auto" -> 8
    $if (st != 0) { $ret st; }
    st <- parallel_test_parse_dist(dist_arg, &mode);                                # "loadscope"
    $if (st != 0) { $ret st; }
    $ret parallel_test_initial_batch(pending, workers) as int64;                    # max(pending // 4 // workers, 2)
}
```

Final spelling: workers as `$tc` threads or senvirtd processes exchanging typed messages; `$trait Scheduler` with `LoadScheduling`, `LoadScopeScheduling` implementations.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11534..11541. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `parallel_test_parse_numprocesses` | built | auto, logical, N |
| `parallel_test_parse_dist`, `PARALLEL_TEST_DIST_*` | built | mode table |
| `parallel_test_initial_batch`, `parallel_test_each_total` | built | scheduler arithmetic |
| `parallel_test_scope_key` | subset | loadfile, loadscope, loadgroup keys |
| `parallel_test_least_loaded` | subset | scope to worker choice |
| `parallel_test_spawn_workers`, `_schedule`, `_worker_restart`, `_worker_input`, `_steal` | stub | `ERR_PARALLEL_TEST_NOT_IMPLEMENTED` |
| execnet gateways, ssh and socket workers, looponfail | out-of-scope | external transport |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_PARALLEL_TEST_BAD_NUMPROCESSES, ERR_PARALLEL_TEST_BAD_DIST, ERR_PARALLEL_TEST_NO_WORKERS, ERR_PARALLEL_TEST_NOT_IMPLEMENTED, PARALLEL_TEST_DIST_LOAD,
    PARALLEL_TEST_DIST_LOADSCOPE, PARALLEL_TEST_DIST_LOADFILE, PARALLEL_TEST_DIST_LOADGROUP, PARALLEL_TEST_DIST_WORKSTEAL, PARALLEL_TEST_DIST_EACH, PARALLEL_TEST_DIST_NO,
    parallel_test_parse_numprocesses, parallel_test_parse_dist, parallel_test_initial_batch, parallel_test_each_total, parallel_test_scope_key, parallel_test_least_loaded,
    parallel_test_spawn_workers, parallel_test_schedule, parallel_test_worker_restart, parallel_test_worker_input, parallel_test_steal };
```

---

## PART 7: ASYNC TEST (module part `async_test`, converted from pytest-asyncio)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of the `pytest-asyncio` plugin (running coroutine tests and async fixtures on managed event loops).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: `async_test_mode` and loop scope tables, effective scope, wrap rule, loop usability. Loop creation and coroutine running are stubs (`ERR_ASYNC_TEST_NOT_IMPLEMENTED`); the Vetra runtime for tasks is `std/core/concurrency`.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Modes and the wrap decision
4. Loop scopes and event loop lifecycle
5. Async fixtures
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

pytest has no native support for `async def` tests (a coroutine function test would never be awaited). The plugin hooks `pytest_pycollect_makeitem` to recognise coroutine tests and wraps them (`_synchronize_coroutine`) into synchronous functions that call `loop.run_until_complete(coro)`; async fixtures (coroutines and async generators) are wrapped likewise. Runner objects (`asyncio.Runner` since 0.23/1.0) are created per **loop scope** and stored in fixtures named `_function_scoped_runner`, `_class_scoped_runner`, `_module_scoped_runner`, `_package_scoped_runner`, `_session_scoped_runner`.

### 2. PUBLIC SURFACE

| Name | Meaning |
| :--- | :--- |
| `pytest.mark.asyncio` (`loop_scope="function"|"class"|"module"|"package"|"session"`) | mark a coroutine test (and in classes/modules apply to all) |
| `@pytest_asyncio.fixture(scope=..., loop_scope=..., params, autouse, ids, name)` | async fixture decorator |
| `pytest_asyncio.is_async_test(item)` | helper used with `pytest_collection_modifyitems` to mark all |
| `event_loop_policy` fixture (session) | override to choose the loop policy / uvloop |
| `unused_tcp_port`, `unused_tcp_port_factory`, `unused_udp_port`, `unused_udp_port_factory` | helper fixtures |
| `event_loop` fixture | deprecated in 0.23, removed in 1.0 |
| ini `async_test_mode` (`strict` default, `auto`; `legacy` removed in 1.0) | CLI `--asyncio-mode` |
| ini `async_test_default_fixture_loop_scope` | loop scope for async fixtures without `loop_scope` (unset = fixture scope, with a deprecation warning) |
| ini `async_test_default_test_loop_scope` | loop scope for tests (default `function`) |
| `pytest.mark.asyncio(scope=...)` | old spelling (removed) |

### 3. MODES AND THE WRAP DECISION

**strict**: only tests carrying `@pytest.mark.asyncio` and fixtures decorated with `@pytest_asyncio.fixture` are handled; other coroutine tests are skipped or fail with a warning from pytest itself, so the plugin can coexist with other async frameworks (anyio, trio). **auto**: every coroutine test is marked automatically and every `@pytest.fixture` that is a coroutine or async generator is treated as an asyncio fixture. Non coroutine items are never wrapped in either mode.

### 4. LOOP SCOPES AND EVENT LOOP LIFECYCLE

Scopes ordered narrow to wide: function, class, module, package, session. A test runs on the loop of its **loop scope**; an async fixture runs on the loop of its fixture loop scope, and **a test and the fixtures it uses share the wider of the scopes** (effective scope = max), so that a session scoped fixture's loop can serve a function scoped test only when the test is configured for the session loop. The runner for a scope is created at first use and closed (`Runner.close()`: cancels pending tasks, shuts down async generators and the default executor) when the scope's fixture finalizes; using a closed loop raises `RuntimeError: Event loop is closed`. Policy comes from `event_loop_policy` (default `asyncio.get_event_loop_policy()`), applied before the runner starts and restored after.

### 5. ASYNC FIXTURES

A coroutine fixture is wrapped into a function that runs `runner.run(coro)`; an async generator fixture is advanced once for setup (`anext`), and a finalizer advances it again for teardown, expecting `StopAsyncIteration`. A fixture must not request a fixture of narrower loop scope than itself in a way that mixes loops (error: `Task got Future attached to a different loop`). Parametrised async fixtures work like sync ones.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- `async_test_mode = legacy` and the `event_loop` fixture override raise configuration errors from 1.0; unknown mode or scope names are usage errors.
- Windows defaults to `ProactorEventLoop`; some policies (uvloop) are POSIX only. Python 3.12 changed the get-event-loop semantics; the plugin always sets the loop explicitly.
- Tests that leak tasks across loop scopes produce `Task was destroyed but it is pending` warnings. Security: the plugin executes test and fixture code only; `event_loop_policy` overrides can load arbitrary event loop implementations.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::async_test_support;

$fn:"loop_plan"(&[uint8] mode_text, &[uint8] test_scope, &[uint8] fixture_scope, bool marked, bool coroutine) -> int64 {
    $var: uint64 mode <- 0; $var: uint64 ts <- 0; $var: uint64 fs <- 0; $var: uint64 eff <- 0;
    $var: int64 st <- async_test_parse_mode(mode_text, &mode);
    $if (st != 0) { $ret st; }                                              # ERR_ASYNC_TEST_BAD_MODE
    st <- async_test_parse_scope(test_scope, &ts);       $if (st != 0) { $ret st; }
    st <- async_test_parse_scope(fixture_scope, &fs);    $if (st != 0) { $ret st; }
    st <- async_test_effective_scope(ts, fs, &eff);      $if (st != 0) { $ret st; }
    $if (!async_test_should_wrap(mode, marked, coroutine)) { $ret 0; }
    $ret eff as int64;                                                       # scope of the shared loop
}
```

Final spelling: `$@async_test(loop_scope <- "module")` on async functions; the loop as a `$tc` scheduler value owned by a fixture scope.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11542..11549. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `async_test_parse_mode`, `ASYNC_TEST_MODE_*` | built | strict and auto |
| `async_test_parse_scope`, `ASYNC_TEST_SCOPE_*` | built | five scopes |
| `async_test_effective_scope` | built | wider scope wins |
| `async_test_should_wrap` | built | wrap decision |
| `async_test_loop_usable` | built | closed loop rule |
| `async_test_new_loop`, `_run_until_complete`, `_async_fixture`, `_close_loop`, `_set_policy` | stub | `ERR_ASYNC_TEST_NOT_IMPLEMENTED` |
| legacy mode, event_loop fixture, port helper fixtures | out-of-scope | removed or host specific |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_ASYNC_TEST_BAD_MODE, ERR_ASYNC_TEST_BAD_SCOPE, ERR_ASYNC_TEST_LOOP_CLOSED, ERR_ASYNC_TEST_NOT_IMPLEMENTED, ASYNC_TEST_MODE_STRICT,
    ASYNC_TEST_MODE_AUTO, ASYNC_TEST_SCOPE_FUNCTION, ASYNC_TEST_SCOPE_CLASS, ASYNC_TEST_SCOPE_MODULE, ASYNC_TEST_SCOPE_PACKAGE, ASYNC_TEST_SCOPE_SESSION,
    async_test_parse_mode, async_test_parse_scope, async_test_effective_scope, async_test_should_wrap, async_test_loop_usable, async_test_new_loop,
    async_test_run_until_complete, async_test_async_fixture, async_test_close_loop, async_test_set_policy };
```

---

## PART 8: BENCHMARK (module part `benchmark`, converted from pytest-benchmark)

- **NOTE**: This specification defines **`$std::devtools::testing`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered and converted design of the Python plugin `pytest-benchmark` (the `benchmark` fixture, calibration, statistics, storage and comparison).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_BENCHMARK_*`); results travel in out parameters. Times are integer nanoseconds.
- **NOTE**: Running code under a timer, JSON storage and histograms need the runtime; the statistics (integer arithmetic), calibration rounds, unit choice, compare-fail rule and option parsing are built.

#### Table of contents

1. Purpose and architecture
2. Public surface (fixture, options, commands, stored data)
3. Internals (calibration, statistics, comparison)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`pytest-benchmark` adds the `benchmark` fixture to pytest. A test hands the function under measurement to the fixture, the plugin *calibrates* how many iterations make one timing round long enough for the clock, runs a number of rounds, computes statistics and prints a comparison table at the end of the session. Results can be saved as JSON and compared with earlier runs, failing the build on regressions.

Components:

- `pytest_benchmark.plugin`: hooks (`pytest_addoption`, `pytest_configure`, `pytest_runtest_call` handling of `benchmark_only/skip`, `pytest_terminal_summary`, `pytest_benchmark_group_stats`, `pytest_benchmark_generate_machine_info`, `pytest_benchmark_update_json`, `pytest_benchmark_compare_machine_info`, `pytest_benchmark_scale_unit`) and the fixtures `benchmark`, `benchmark_weave`.
- `pytest_benchmark.fixture.BenchmarkFixture`: `__call__(function_to_benchmark, *args, **kwargs)`, `pedantic(target, args, kwargs, setup, rounds, warmup_rounds, iterations)`, `weave(target, **kw)`, `_calibrate_timer`, `_make_runner`, `_raw`, `_raw_pedantic`, attributes `group`, `name`, `fullname`, `param`, `params`, `extra_info`, `stats`, `has_error`, `disabled`, `cprofile_stats`.
- `pytest_benchmark.stats`: `Stats` (data list to statistics), `Metadata`, `BenchmarkStats`, `Benchmark`.
- `pytest_benchmark.session.BenchmarkSession`: groups, compare, save, histogram, failure thresholds.
- `pytest_benchmark.storage.file.FileStorage`: `.benchmarks/<machine>/<NNNN>_<commit>_<timestamp>.json`.
- `pytest_benchmark.table.TableResults`, `histogram.make_histogram` (pygal), `cli` (`pytest-benchmark list|compare|help`), `utils` (`get_commit_info`, `get_machine_id`, `time_unit`, `format_time`, `parse_save`, `parse_warmup`, `parse_columns`, `parse_name_format`, `parse_timer`, `parse_rounds`, `slugify`, `NameWrapper`).

### 2. PUBLIC SURFACE

#### 2.1 Fixture

`benchmark(function, *args, **kwargs)` returns the function's result and stores the stats; `benchmark.pedantic(target, args=(), kwargs=None, setup=None, rounds=1, warmup_rounds=0, iterations=1)` disables calibration; `benchmark.extra_info` is a dict saved with the result; `benchmark.group`, `benchmark.name`, `benchmark.fullname`, `benchmark.stats` (a `Metadata` with `.stats.min/max/mean/stddev/median/iqr/q1/q3/ops/rounds/iterations/total/outliers/iqr_outliers/stddev_outliers/ld15iqr/hd15iqr`), `benchmark.disabled`.

#### 2.2 Options

`--benchmark-min-time` (default 0.000005 s), `--benchmark-max-time` (1.0 s), `--benchmark-min-rounds` (5), `--benchmark-timer` (`time.perf_counter`), `--benchmark-calibration-precision` (10), `--benchmark-warmup` (`auto|on|off`), `--benchmark-warmup-iterations` (100000), `--benchmark-disable-gc`, `--benchmark-skip`, `--benchmark-only`, `--benchmark-enable`, `--benchmark-disable`, `--benchmark-sort` (`min max mean stddev name fullname`), `--benchmark-group-by` (`group name fullname func fullfunc param param:NAME`), `--benchmark-columns`, `--benchmark-name` (`short normal long trial`), `--benchmark-histogram`, `--benchmark-json`, `--benchmark-save`, `--benchmark-autosave`, `--benchmark-save-data`, `--benchmark-storage`, `--benchmark-verbose`, `--benchmark-compare[=NUM]`, `--benchmark-compare-fail=EXPR` (`mean:5%`, `min:0.001`), `--benchmark-cprofile`, `--benchmark-cprofile-loops`, `--benchmark-cprofile-top`, `--benchmark-time-unit` (`ns us ms s auto`). INI keys use the same names without the prefix in `[tool:pytest]` / `pyproject.toml [tool.pytest.ini_options]`.

#### 2.3 Commands

`pytest-benchmark list`, `compare [glob...]` with `--sort`, `--group-by`, `--columns`, `--name`, `--histogram`, `--csv`, `--time-unit`, `--storage`.

#### 2.4 Stored JSON

`machine_info` (node, processor, machine, python_compiler, python_implementation, python_version, release, system, cpu), `commit_info` (id, time, author_time, dirty, project, branch), `benchmarks` (list of `group`, `name`, `fullname`, `params`, `param`, `extra_info`, `options` (disable_gc, timer, min_rounds, max_time, min_time, warmup), `stats` (min, max, mean, stddev, rounds, median, iqr, q1, q3, iqr_outliers, stddev_outliers, outliers, ld15iqr, hd15iqr, ops, total, iterations, data when `--benchmark-save-data`)), `datetime`, `version`.

### 3. INTERNALS

#### 3.1 Calibration

`compute_timer_precision(timer)` measures the smallest observable difference of the timer. `_calibrate_timer(runner)`: with `min_time = max(min_time, precision * calibration_precision)`, run the function `loops = 1, 10, 100 ...` (multiplying by 10, and by an estimate after the first measurement) until one runner call lasts at least `min_time`; the result is `(duration, iterations)`. Then `rounds = max(min_rounds, ceil(max_time / duration))`. Warmup runs for `warmup_iterations` or up to about 1 second when `auto` (on PyPy only), garbage collection is disabled during rounds with `--benchmark-disable-gc`.

#### 3.2 Statistics (`Stats`)

Data is the list of per-iteration times (round time divided by iterations). Fields: `min`, `max`, `mean`, `stddev` (sample standard deviation, `n-1`; 0 for one round), `median`, `q1`, `q3` (medians of the lower and upper halves, the median element excluded for odd counts), `iqr = q3 - q1`, `iqr_outliers` (values below `q1 - 1.5 iqr` or above `q3 + 1.5 iqr`), `stddev_outliers` (values further than one stddev from the mean), `ld15iqr`/`hd15iqr` (lowest/highest datum within the 1.5 iqr fences), `ops = 1 / mean`, `total = sum`, `rounds`, `iterations`. The terminal shows outliers as `stddev_outliers;iqr_outliers`.

#### 3.3 Units

`time_unit(min)`: values below 1 microsecond display in nanoseconds, below 1 millisecond in microseconds, below 1 second in milliseconds, else seconds; the unit is picked from the best (smallest) value of the table and applied to all columns of one group.

#### 3.4 Compare and fail

`--benchmark-compare-fail=mean:5%` fails the session when `new_mean > old_mean * 1.05` for any benchmark that exists in the compared run; an absolute threshold `mean:0.001` fails when `new - old > 0.001` seconds. Metric names: `min max mean stddev median iqr`.

#### 3.5 Sorting and grouping

`--benchmark-sort` orders rows inside a group by the metric ascending (or by name); `--benchmark-group-by` partitions the results (default `group`).

### 4. EDGE CASES, PLATFORM, SECURITY

- `--benchmark-disable` runs the function once and records nothing; `--benchmark-skip` skips the test; `--benchmark-only` skips non benchmark tests.
- Time spent in `pedantic` setup is not timed.
- On Windows the default timer is `perf_counter` (QPC); resolution differences change calibration.
- Nanosecond integer statistics of this module are exact for samples below about 67 milliseconds each (the squares must fit 64 bits); larger samples return a status.
- Security: stored JSON is data only; machine and commit info are metadata and can identify the host, avoid publishing them.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::testing;

# out slots: 0 min, 1 max, 2 mean, 3 stddev, 4 median, 5 q1, 6 q3, 7 iqr, 8 iqr_outliers, 9 stddev_outliers, 10 total, 11 rounds, 12 ops_x1000
$fn:"benchmark_stats"(&[uint64] samples_ns, uint64 count, &[uint64] out) -> int64 { ... }
$fn:"benchmark_rounds"(uint64 duration_ns, uint64 min_rounds, uint64 max_time_ns, &uint64 rounds) -> int64 { ... }
$fn:"benchmark_unit_for"(uint64 min_ns) -> uint64 { ... }                           # 0 ns, 1 us, 2 ms, 3 s
$fn:"benchmark_compare_parse"(&[uint8] text, &uint64 metric, &uint64 kind, &uint64 value) -> int64 { ... }
$fn:"benchmark_regression"(uint64 old_value, uint64 new_value, uint64 kind, uint64 value, &uint64 failed) -> int64 { ... }
$fn:"benchmark_sort_parse"(&[uint8] text, &uint64 key) -> int64 { ... }

$fn:"benchmark_run"(&[uint8] name, &uint64 handle) -> int64 { $ret ERR_BENCHMARK_BENCHMARK_NOT_IMPLEMENTED; }
$fn:"benchmark_save"(&[uint8] path) -> int64 { $ret ERR_BENCHMARK_BENCHMARK_NOT_IMPLEMENTED; }
```

Timers come from the runtime clock (`core/profiler` provides monotonic ticks) and the run loop needs closures, which the stubs mark.

### 6. REAL CODE

Folder `vetra/std/devtools/testing/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11768..11775). Checklist summary (full table in `GAPS.md`): built 6 (`benchmark_stats`, `benchmark_rounds`, `benchmark_unit_for`, `benchmark_compare_parse`, `benchmark_regression`, `benchmark_sort_parse`), subset 3 (integer nanoseconds and 64 sample limit, absolute compare thresholds in nanoseconds, `ld15iqr`/`hd15iqr` not computed), stub 7 (`benchmark_run`, `benchmark_pedantic`, `benchmark_save`, `benchmark_compare`, `benchmark_histogram`, `benchmark_timer`, `benchmark_main`), out-of-scope 6 (plugin hooks, JSON storage layout, git commit info, table rendering, pygal histogram, cprofile integration).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { benchmark_stats, benchmark_rounds, benchmark_unit_for, benchmark_compare_parse, benchmark_regression, benchmark_sort_parse,
           benchmark_run, benchmark_pedantic, benchmark_save, benchmark_compare, benchmark_histogram, benchmark_timer, benchmark_main };
}
```

---

## PART 9: LINE COVERAGE (module part `line_coverage`, converted from coverage)

- **NOTE**: This specification defines **`$std::devtools::testing`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered and converted design of the Python package `coverage` (coverage.py): measurement, data storage and reporting.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_LINE_COVERAGE_*`); results travel in out parameters.
- **NOTE**: Tracing hooks and the SQLite data file need the runtime; the report arithmetic (line range formatting, percent rounding, pragma exclusion, fail-under) is built.

#### Table of contents

1. Purpose and architecture
2. Public surface (commands, options, configuration keys, API)
3. Internals (tracers, data model, report arithmetic)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`coverage` measures which lines (and optionally branches) of a program run. It has three layers:

1. **Measurement**: a *tracer* observes execution. `CTracer` (C extension) installs a trace function with `sys.settrace` and records `(file, line)` pairs; `PyTracer` is the pure Python fallback; on Python 3.12+ the `sysmon` core uses `sys.monitoring` (events `LINE`, `BRANCH`, `PY_START`, `JUMP`) which has much lower overhead and no per-frame trace function. The *file tracer* plugin interface lets plugins (for example Django templates) map non-Python execution to source lines.
2. **Data**: `CoverageData` stores results in a SQLite file (`.coverage`) with tables `meta`, `file`, `context`, `line_bits`, `arc`, `tracer`. Line sets are packed as *numbits* (a bit set blob: byte `n` holds lines `8n..8n+7`). `coverage combine` merges data files written by parallel processes (`.coverage.host.pid.random`), remapping paths with `[paths]` aliases.
3. **Reporting**: `PythonParser` finds executable lines (statements) and excluded lines (regex based, default pragma `# pragma: no cover`); `Analysis` subtracts executed from statements; reporters (`report`, `html`, `xml`, `json`, `lcov`, `annotate`) format the results with `Numbers` arithmetic.

### 2. PUBLIC SURFACE

#### 2.1 Commands

`run` (`--branch`, `--source`, `--include`, `--omit`, `--parallel-mode/-p`, `--concurrency`, `--context`, `--timid`, `--data-file`, `-m`, `--rcfile`, `--debug`), `combine` (`--append`, `--keep`, `--data-file`), `report` (`--fail-under`, `--show-missing/-m`, `--skip-covered`, `--skip-empty`, `--precision`, `--sort`, `--format text|markdown|total`, `--include`, `--omit`, `--contexts`, `--ignore-errors`), `html` (`--directory`, `--title`, `--show-contexts`), `xml` (`-o`), `json` (`--pretty-print`, `--show-contexts`), `lcov`, `annotate`, `erase`, `debug`.

#### 2.2 Configuration keys

`[run]` `branch`, `command_line`, `concurrency`, `context`, `cover_pylib`, `data_file`, `debug`, `disable_warnings`, `dynamic_context`, `parallel`, `plugins`, `relative_files`, `source`, `source_pkgs`, `omit`, `include`, `timid`, `sigterm`; `[report]` `exclude_lines` (default `#\s*(pragma|PRAGMA)[:\s]?\s*(no|NO)\s*(cover|COVER)`), `exclude_also`, `fail_under`, `ignore_errors`, `include`, `omit`, `partial_branches`, `precision`, `show_missing`, `skip_covered`, `skip_empty`, `sort`; `[paths]` aliases; `[html]`, `[xml]`, `[json]`, `[lcov]` output keys.

#### 2.3 Python API

`Coverage(data_file, source, branch, ...)` with `start()`, `stop()`, `erase()`, `save()`, `load()`, `combine()`, `report()`, `html_report()`, `xml_report()`, `json_report()`, `lcov_report()`, `analysis2(morf)`, `get_data()`, `exclude()`, `set_option`, `get_option`, `current()`; `CoverageData` with `measured_files()`, `lines(f)`, `arcs(f)`, `contexts_by_lineno`, `update(other)`, `write()`; `numbits_to_nums`, `nums_to_numbits`, `numbits_union`, `numbits_intersection`, `numbits_any_intersection`, `num_in_numbits`; `CoveragePlugin`, `FileTracer`, `FileReporter`; `Numbers`.

### 3. INTERNALS

#### 3.1 Line event path

The trace function receives `call`, `line`, `return`, `exception` events per frame. The tracer keeps `(filename -> set of lines)` and a per code object cache so files outside `source`/`include` are skipped after the first call. Branch mode records arcs `(from_line, to_line)` with negative numbers for entry/exit.

#### 3.2 Format of missing lines (`format_lines`)

Given the statement lines and the executed lines, missing lines are collapsed into ranges: a run of consecutive numbers `a..b` prints `a-b` (two lines print `a-b` too), an isolated line prints `a`, items joined with `", "`. With branches, partial branch arcs print `a->b` and `a->exit`.

#### 3.3 Percent arithmetic (`Numbers`)

`n_statements`, `n_missing = n_statements - n_executed`, `n_branches`, `n_missing_branches`, `n_partial_branches`. `pc_covered = 100 * (n_executed + n_executed_branches) / (n_statements + n_branches)` where `n_executed_branches = n_branches - n_missing_branches`; zero denominator gives 100. Display (`pc_covered_str`, precision p): `near0 = 10^-p`, `near100 = 100 - near0`; if `0 < pc < near0` show `near0`; if `near100 < pc < 100` show `near100`; else `round(pc, p)` (round half to even). A project never shows 0 unless nothing ran and never 100 unless everything ran.

#### 3.4 Exclusion pragma

A source line is excluded when the regex `#\s*(pragma|PRAGMA)[:\s]?\s*(no|NO)\s*(cover|COVER)` matches. A matched `if`/`def`/`class` line excludes its whole block.

#### 3.5 Fail under

`report --fail-under N` exits with status 2 when the total percent (display rounded to the precision) is below N; `COVERAGE_FAIL_UNDER`. Exit 1 on command errors, 0 on success.

### 4. EDGE CASES, PLATFORM, SECURITY

- `os.fork`, multiprocessing and subprocesses need `parallel = true` and a `.pth` or `sitecustomize` hook; threads use `threading.settrace`; greenlet/gevent need `concurrency = greenlet`.
- Frozen or compiled code without source lines is reported as `No source for code`.
- Data files from different Python versions combine, but arcs need the same file contents (hash check via `CoverageData.update`).
- Windows: filenames compare case-insensitively after `relative_files` normalisation.
- Security: the HTML report escapes source text; data files are SQLite and must not come from untrusted sources (query injection is not possible, but combine trusts path aliases).

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::testing;

$fn:"line_coverage_format_ranges"(&[uint64] lines, uint64 count, &[uint8] out, &uint64 len) -> int64 { ... }   # "1-3, 5, 7-9"
$fn:"line_coverage_percent_scaled"(uint64 statements, uint64 missing, uint64 branches, uint64 missing_branches,
                         uint64 precision, &uint64 scaled) -> int64 { ... }                         # pc * 10^precision
$fn:"line_coverage_has_pragma_no_cover"(&[uint8] line) -> uint64 { ... }
$fn:"line_coverage_fail_under_check"(uint64 pct_scaled, uint64 threshold_scaled, &uint64 exit_code) -> int64 { ... }

$fn:"line_coverage_start"(&[uint8] source, &uint64 handle) -> int64 { $ret ERR_LINE_COVERAGE_NOT_IMPLEMENTED; }   # tracer
$fn:"line_coverage_combine"(&[uint8] dir) -> int64 { $ret ERR_LINE_COVERAGE_NOT_IMPLEMENTED; }                     # data files
```

In Vetra the tracer is the interpreter's execution hook (`core/profiling_inspection` provides the event stream); the stub marks the missing link. Numbits are a natural fit for `Arr[uint8:N]` bit sets.

### 6. REAL CODE

Folder `vetra/std/devtools/testing/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11712..11719). Checklist summary (full table in `GAPS.md`): built 4 (`line_coverage_format_ranges`, `line_coverage_percent_scaled`, `line_coverage_has_pragma_no_cover`, `line_coverage_fail_under_check`), subset 1 (arc ranges `a->b` not formatted), stub 5 (`line_coverage_start`, `line_coverage_stop`, `line_coverage_combine`, `line_coverage_report`, `line_coverage_main`), out-of-scope 5 (CTracer, PyTracer, sysmon core, SQLite schema, HTML/XML/JSON/LCOV reporters).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { line_coverage_format_ranges, line_coverage_percent_scaled, line_coverage_has_pragma_no_cover, line_coverage_fail_under_check,
           line_coverage_start, line_coverage_stop, line_coverage_combine, line_coverage_report, line_coverage_main };
}
```

---

## PART 10: SESSION RUN (module part `session_run`, converted from nox)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of `nox`, the flexible test automation tool driven by a `noxfile.py`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: parametrize matrix size and decoding, `-s` session selection, exit code. Noxfile loading, virtual environments and running commands are stubs (`ERR_SESSION_RUN_NOT_IMPLEMENTED`).

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Session discovery and the manifest
4. Session execution and environments
5. Reports and exit codes
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`nox` imports a `noxfile.py`; each function decorated with `@nox.session` becomes a **session**, optionally multiplied over Python versions and parameters. Pipeline (`nox/tasks.py`): `load_nox_module` -> `discover_manifest` (builds the `Manifest` of `SessionRunner`s) -> `filter_manifest` (`-s`, `-p`, `-k`, `-t`) -> `honor_list_request` (`-l`) -> `run_manifest` (create environment, call the function with a `Session`, record `Result`) -> `print_summary` -> `create_report` -> `final_reduce` (exit code).

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Command line | `nox [-f noxfile] [-s sessions] [-p pythons] [-k keywords] [-t tags] [-l] [--json] [-r/--reuse-existing-virtualenvs] [-R] [--no-reuse-existing-virtualenvs] [-N/--no-install] [--install-only] [-v/-q] [--no-color] [--forcecolor] [--default-venv-backend] [-db] [--force-venv-backend] [--no-venv] [--extra-pythons] [--force-python] [--error-on-missing-interpreters] [--error-on-external-run] [--report FILE] [--non-interactive] [--stop-on-first-error] [--add-timestamp] [-- posargs]` |
| Decorators | `@nox.session(name, python, py, reuse_venv, venv_backend, venv_params, tags, default, requires, download_python)`, `@nox.parametrize(argnames, argvalues, ids)`, `nox.param(*values, id=, tags=)`, `nox.project.load_toml`, `nox.project.python_versions`, `nox.needs_version`, `nox.options` (`sessions`, `pythons`, `keywords`, `default_venv_backend`, `reuse_existing_virtualenvs`, `error_on_missing_interpreters`, `stop_on_first_error`, `report`...) |
| Session | `run(*args, env, silent, success_codes, external, log, interrupt_timeout, terminate_timeout)`, `run_install`, `run_always`, `install(*args)`, `conda_install`, `install_and_run_script`, `notify(target, posargs)`, `chdir`, `cd`, `create_tmp`, `skip(reason)`, `error(reason)`, `log/debug/warn`, `posargs`, `env`, `python`, `bin`, `bin_paths`, `virtualenv`, `invoked_from`, `name`, `venv_backend` |
| Backends | `virtualenv`, `venv`, `uv`, `conda`, `mamba`, `micromamba`, `none` |
| Errors | `CommandFailed`, `SessionFailed`, `_SessionQuit`, `_SessionSkip` |

### 3. SESSION DISCOVERY AND THE MANIFEST

Each registered function expands into **signatures**: for every python in `python=[...]` and every combination of stacked `@nox.parametrize` decorators (cartesian product; with several decorators the product order follows the decorator application order, the **last axis varying fastest** in the Vetra model) a `SessionRunner` with a **signature** such as `tests-3.11(django='4.2')` (name, python, parameters). A session with no axis yields one signature. An axis with an empty values list produces no sessions. `-s tests` selects every signature whose **name** (`tests`) or full signature equals a token; `-k expr` filters with a keyword expression; `-t tag` filters by tag; `default=False` sessions run only when named; `requires=[...]` adds prerequisite sessions. Without `-s`, `nox.options.sessions` or all default sessions.

### 4. SESSION EXECUTION AND ENVIRONMENTS

A `SessionRunner` creates a virtual environment (`.nox/<name>-<python>`) by the backend (`virtualenv` module, `uv venv`, `conda create`), re-using it with `-r`; `session.run` executes a command with `PATH` prefixed by the environment `bin` (Scripts on Windows) through `nox.command.run` (`subprocess.Popen`, `shutil.which` to resolve, warning or error for programs outside the environment unless `external=True`); `silent=True` captures output; non-zero exit not in `success_codes` raises `CommandFailed` and fails the session. Environment variables `NOX_CURRENT_SESSION` is set; `posargs` are the arguments after `--`.

### 5. REPORTS AND EXIT CODES

Summary lines `* tests-3.11: success`, `failed`, `skipped`; JSON report with `--report` (`result`, `sessions: [{name, signatures, args, result, result_code, duration}]`). Exit code: `0` all selected sessions passed (or were skipped), `1` a session failed, `2` the noxfile could not be loaded or a command line error, `3` **no sessions selected** (`No sessions selected. Please select a session with -s <session name>.`).

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- Axis product overflow is not a real concern in Python (bigints); the Vetra model reports `ERR_SESSION_RUN_MATRIX_OVERFLOW` above 2^64 - 1.
- A python version missing on the host skips the session unless `--error-on-missing-interpreters`; on Windows the `py` launcher is probed, on POSIX `pythonX.Y` in `PATH`.
- Security: the noxfile is Python code executed in full; `session.run` with untrusted `posargs` runs arbitrary programs; `install` pulls packages from the index.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::session_runner;

$fn:"plan"(&[uint64] axes, &[uint8] wanted, &[uint8] signature, uint64 base_len, uint64 failed) -> int64 {
    $var: uint64 total <- 0;
    $var: int64 st <- session_run_matrix_size(axes, &total);                          # python x parameter axes
    $if (st != 0) { $ret st; }
    $var: uint64 selected <- 0;
    $if (session_run_session_selected(signature, base_len, wanted)) { selected <- 1; }  # -s tests / tests-3.11
    $ret session_run_exit_code(selected, failed);                                      # 0, 1 or 3
}
```

Final spelling: `$@session(python <- ["3.11","3.12"])` on a function taking `&Session`; `session.run("pytest", "-q")` returning `Result[Output, NoxError]`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11518..11525. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `session_run_matrix_size`, `session_run_matrix_combo` | built | product and mixed radix decoding |
| `session_run_session_selected` | built | `-s` rule |
| `session_run_exit_code`, `SESSION_RUN_EXIT_*` | built | 0 / 1 / 3 |
| `session_run_load_session_file`, `_session_run`, `_session_install`, `_create_venv`, `_session_notify`, `_main` | stub | `ERR_SESSION_RUN_NOT_IMPLEMENTED` |
| conda/uv backends, JSON report, python discovery | out-of-scope | host tooling |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_SESSION_RUN_MATRIX_OVERFLOW, ERR_SESSION_RUN_BAD_INDEX, ERR_SESSION_RUN_EMPTY_AXIS, ERR_SESSION_RUN_NO_SESSIONS, ERR_SESSION_RUN_NOT_IMPLEMENTED,
    SESSION_RUN_EXIT_OK, SESSION_RUN_EXIT_SESSION_FAILED, SESSION_RUN_EXIT_NO_SESSIONS, session_run_matrix_size, session_run_matrix_combo, session_run_session_selected,
    session_run_exit_code, session_run_load_session_file, session_run_session_run, session_run_session_install, session_run_create_venv, session_run_session_notify, session_run_main };
```

---

## PART 11: ENVIRONMENT MATRIX (module part `environment_matrix`, converted from tox)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of `tox` (generic virtualenv management and test command line tool, version 4 architecture).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: envlist generative expansion count, factor membership, factor conditions. Configuration loading, provisioning, environments and runs are stubs (`ERR_ENVIRONMENT_MATRIX_NOT_IMPLEMENTED`).

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Configuration model and substitution
4. Environment names, factors, generative lists
5. Execution: provision, create, install, run
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

tox 4 is a plugin based application (`pluggy`): `tox.run` -> `tox.session.cmd.*` (commands `run`, `run-parallel`, `list`, `config`, `exec`, `legacy`, `devenv`, `depends`, `quickstart`, `schema`) -> `State` (`Options`, `Config` sets, `EnvSelector`). Config comes from `tox.ini`, `setup.cfg`, `pyproject.toml` (`[tool.tox]` ini or toml) or `tox.toml`, read by `tox.config.source`. Each environment is a `ToxEnv` backed by a `Python` runner (`tox.tox_env.python.virtual_env` uses `virtualenv`; plugins add `conda`, `uv`, `docker`). The `provision` step re-executes tox inside an environment satisfying `requires`/`min_version`.

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Commands | `tox [r|run]`, `tox p|run-parallel`, `tox l|list`, `tox c|config`, `tox e|exec`, `tox d|devenv`, `tox de|depends`, `tox q|quickstart`, `tox le|legacy` |
| Options | `-e envlist`, `-f factors`, `-m labels`, `--skip-env regex`, `-c file`, `--workdir`, `--root`, `-p [N|auto]`, `--parallel-no-spinner`, `--parallel-live`, `-r/--recreate`, `-x section.key=value` (override), `--notest`, `--skip-pkg-install`, `--installpkg path`, `--develop`, `--sdistonly`, `--skip-missing-interpreters`, `--no-provision`, `--override`, `-v/-q`, `--colored`, `--result-json`, `--hashseed`, `--list-dependencies`, `--discover`, `--exit-and-dump-after`, `-- posargs` |
| Core settings (`[tox]`) | `env_list`, `requires`, `min_version`, `provision_tox_env`, `labels`, `skip_missing_interpreters`, `work_dir`, `no_package`, `tox_root`, `package_root` |
| Env settings (`[testenv]`) | `base_python`, `deps`, `extras`, `dependency_groups`, `commands`, `commands_pre`, `commands_post`, `allowlist_externals`, `change_dir`, `set_env`, `pass_env`, `passenv`, `setenv`, `description`, `depends`, `package` (`sdist`, `wheel`, `editable`, `skip`), `skip_install`, `usedevelop`, `install_command`, `ignore_errors`, `ignore_outcome`, `recreate`, `parallel_show_output`, `suicide_timeout`, `interrupt_timeout`, `terminate_timeout`, `platform`, `args_are_paths`, `env_dir`, `env_tmp_dir`, `pip_pre`, `constrain_package_deps`, `use_frozen_constraints`, `system_site_packages`, `always_copy`, `download`, `list_dependencies_command`, `package_env`, `wheel_build_env`, `pylock`, `runner` |
| Substitutions | `{envname}`, `{envdir}`, `{envbindir}`, `{envpython}`, `{envsitepackagesdir}`, `{toxinidir}`, `{toxworkdir}`, `{homedir}`, `{tmpdir}`, `{posargs[:default]}`, `{env:KEY[:default]}`, `{[section]key}`, `{/}`, `{:}`, `{glob:...}`, `{tty:on:off}` |
| Plugin hooks | `tox_add_option`, `tox_add_core_config`, `tox_add_env_config`, `tox_register_tox_env`, `tox_extend_envs`, `tox_before_run_commands`, `tox_after_run_commands`, `tox_on_install`, `tox_env_teardown` |

### 3. CONFIGURATION MODEL AND SUBSTITUTION

Settings are lazily converted from source text by typed converters (`str`, `bool`, `list`, `command`, `path`, `dict`); a value is first **replaced** (`tox.config.loader.replacer`): `{...}` expressions resolved recursively with loop detection, escapes `\{`. A command line is split with `shlex` (POSIX) or the Windows rules; a leading `-` ignores the exit code, `!` inverts it (`!python -m x` style via `tox.execute`). Overrides (`-x testenv.deps+=foo`) apply to sections by name and factor.

### 4. ENVIRONMENT NAMES, FACTORS, GENERATIVE LISTS

An environment name is a dash separated list of **factors** (`py39-django4`); `py\d+` and `pypy` factors choose the interpreter. **Generative** names expand brace groups into the cartesian product, comma separated top level items concatenate: `py{38,39}-django{3,4},lint` is `py38-django3, py38-django4, py39-django3, py39-django4, lint` (5 environments). **Factor conditions** prefix a settings line: `py39: pytest-cov` applies when the factor is present; `py39-django4: x` needs all factors (dash = AND); `py38,py39: x` is OR (comma); `!win: x` negates a factor. `-f factor` selects every environment containing the factor.

### 5. EXECUTION: PROVISION, CREATE, INSTALL, RUN

Order: provision check -> `EnvSelector` -> for each environment `setup` (create/recreate virtualenv, install `deps`, build the package (`sdist` or `wheel` via `pyproject-api` and the build backend in an isolated `.pkg` environment), install it) -> `commands_pre` -> `commands` -> `commands_post` (always attempted) -> `teardown`. Parallel mode schedules environments by `depends` in threads with a spinner; results summary prints `  py39: OK (1.2 seconds)`, `FAIL code 1`, `SKIP`. Exit code is the number class of failure (0 all passed, 1 failure, 2 usage or provision error).

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- Unbalanced `{`/`}` in an envlist is a configuration error; nesting braces is a tox 4 extension handled recursively, but the Vetra count rejects nested groups. Empty items between commas are skipped.
- `platform = linux|darwin` regex restricts environments; Windows uses `Scripts/` and `;` in `PATH`; `{:}` is `:` or `;`.
- Security: `commands` run through the shell-less executor but with the user's environment; `{env:...}` substitutes secrets into logs unless masked; a hostile `tox.ini` can specify `requires` and `deps` that install arbitrary packages; `allowlist_externals` guards non-environment programs.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::environment_matrix_runner;

$fn:"select"(&[uint8] spec, &[uint8] env, &[uint8] cond) -> int64 {
    $var: uint64 n <- 0;
    $var: int64 st <- environment_matrix_envlist_count(spec, &n);              # "py{38,39}-django{3,4},lint" -> 5
    $if (st != 0) { $ret st; }                                  # ERR_ENVIRONMENT_MATRIX_BAD_ENVLIST / ERR_ENVIRONMENT_MATRIX_UNBALANCED_BRACES
    $if (environment_matrix_condition_match(env, cond)) { $ret n as int64; }   # "py39-!win" against "py39-django4"
    $ret 0;
}
```

Final spelling: `$env_list("py{38,39}-django{3,4}")` yielding `$list[string]`; `ToxEnv` handles as structs with `run_commands(&env) -> Result[ExitCode, ToxError]`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11526..11533. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `environment_matrix_envlist_count` | subset | count only, one brace level |
| `environment_matrix_has_factor` | built | factor membership |
| `environment_matrix_condition_match` | built | dash AND, comma OR, `!` NOT |
| `environment_matrix_load_config`, `_provision`, `_create_env`, `_run_commands`, `_run_parallel`, `_main` | stub | `ERR_ENVIRONMENT_MATRIX_NOT_IMPLEMENTED` |
| substitution engine, plugins, packaging | out-of-scope | strings as values, Python packaging |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_ENVIRONMENT_MATRIX_BAD_ENVLIST, ERR_ENVIRONMENT_MATRIX_UNBALANCED_BRACES, ERR_ENVIRONMENT_MATRIX_BAD_CONDITION, ERR_ENVIRONMENT_MATRIX_NOT_IMPLEMENTED, environment_matrix_envlist_count,
    environment_matrix_has_factor, environment_matrix_condition_match, environment_matrix_load_config, environment_matrix_provision, environment_matrix_create_env, environment_matrix_run_commands, environment_matrix_run_parallel, environment_matrix_main };
```

---

## PART 12: DISPOSABLE CONTAINER (module part `disposable_container`, converted from testcontainers)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of `testcontainers-python` (throwaway Docker containers for integration tests).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: port binding text, image reference split, readiness timing rules, Ryuk reaper lines. Everything that talks to a container engine is a stub (`ERR_DISPOSABLE_CONTAINER_NOT_IMPLEMENTED`). Container engines belong to the senvirtd plane.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Container lifecycle and the Docker client
4. Wait strategies
5. Ryuk reaper protocol
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`testcontainers` starts the real dependencies of a test (databases, brokers, browsers) as Docker containers, waits until they are ready, hands out connection data (mapped host ports), and removes them afterwards, even when the test process dies. Structure: `DockerContainer` (generic builder, context manager), `DockerClient` (thin wrapper over `docker` SDK, honours `DOCKER_HOST`, `~/.docker/config.json`), `Reaper` (Ryuk sidecar), `waiting_utils` (`wait_for_logs`, `wait_container_is_ready`, `wait_for`), module classes (`PostgresContainer`, `MySqlContainer`, `RedisContainer`, `MongoDbContainer`, `KafkaContainer`, `MinioContainer`, `LocalStackContainer`, `ElasticSearchContainer`, `RabbitMqContainer`, `ChromeContainer`, ...), `DockerCompose`, `Network`.

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Builder | `DockerContainer(image, docker_client_kw, command, env, name, ports, volumes, **kwargs)`, `.with_env(k, v)`, `.with_envs`, `.with_exposed_ports(*ports)`, `.with_bind_ports(container, host)`, `.with_command`, `.with_name`, `.with_volume_mapping(host, container, mode)`, `.with_kwargs`, `.with_network`, `.with_network_aliases`, `.with_kwargs(...)` |
| Lifecycle | `start()`, `stop(force=True, delete_volume=True)`, `__enter__/__exit__`, `get_exposed_port(port)`, `get_container_host_ip()`, `get_docker_client()`, `get_wrapped_container()`, `exec(command)`, `get_logs()`, `reload()`, `status` |
| Waiting | `wait_for_logs(container, predicate, timeout=120, interval=1, predicate_streams_and=False, raise_on_exit=False)`, `@wait_container_is_ready(*transient_exceptions)` (retries with `TIMEOUT=120`, `WAIT_TIME=1`, `MAX_TRIES`), `wait_for(callable)`, `LogMessageWaitStrategy`, `HttpWaitStrategy`, `PortWaitStrategy`, `HealthcheckWaitStrategy` (newer versions) |
| Compose | `DockerCompose(context, compose_file_name, pull, build, wait, env_file, services, profiles)`, `start()`, `stop()`, `get_service_host(service, port)`, `get_service_port`, `exec_in_container`, `get_logs`, `wait_for(url)` |
| Config | `testcontainers.core.config` (`TC_HOST`, `TESTCONTAINERS_HOST_OVERRIDE`, `TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE`, `TESTCONTAINERS_RYUK_DISABLED`, `TESTCONTAINERS_RYUK_PRIVILEGED`, `RYUK_RECONNECTION_TIMEOUT`, `TC_MAX_TRIES`, `TC_POOLING_INTERVAL`, `TESTCONTAINERS_CONTAINER_STARTUP_TIMEOUT`), `~/.testcontainers.properties` (`tc.host`, `docker.host`, `ryuk.disabled`) |
| Errors | `ContainerStartException`, `ContainerConnectException`, `NoSuchPortExposed`, `TimeoutError`, `DockerException` |

### 3. CONTAINER LIFECYCLE AND THE DOCKER CLIENT

`start()`: (1) make sure the **Reaper** exists, (2) pull the image if absent (`images.pull`, the image reference is split into `repository`, `tag` default `latest`, optional `@sha256:digest`), (3) `containers.run(image, command, detach=True, environment, ports, volumes, labels={"org.testcontainers": "true", "org.testcontainers.session-id": SESSION_ID, "org.testcontainers.lang": "python"})`, (4) reload to read the **port bindings** (`NetworkSettings.Ports`, e.g. `"5432/tcp": [{"HostIp": "0.0.0.0", "HostPort": "49153"}]`; the same shape prints as `0.0.0.0:49153->5432/tcp` in `docker ps`/`docker port`), (5) wait strategies. `get_exposed_port(5432)` returns the mapped host port, or raises `NoSuchPortExposed`. `get_container_host_ip()` is `localhost` or the Docker host from `DOCKER_HOST`/gateway when running inside a container.

### 4. WAIT STRATEGIES

`wait_for_logs` polls `container.logs()` every `interval` seconds until the predicate (regex or callable) matches both stdout/stderr or the **timeout** (default 120 s) expires, raising `TimeoutError`; `wait_container_is_ready` decorates connection attempts, swallowing the declared transient exceptions and sleeping `WAIT_TIME` (1 s) between tries up to the timeout. Newer strategy classes add an exponential component for HTTP and port checks; the Vetra model offers a doubling backoff with cap (`base`, `cap`).

### 5. RYUK REAPER PROTOCOL

Ryuk (`testcontainers/ryuk` image) runs privileged with the Docker socket mounted and listens on TCP port 8080 (mapped). The client opens a socket, sends one filter line per resource group terminated by `\n`, e.g. `label=org.testcontainers.session-id=<id>\n`, expects the reply `ACK\n`, and **keeps the connection open**. When the connection closes (the test process exited) and the reconnection timeout (default 10 s) passes, Ryuk deletes every container, network and volume matching the filters. `TESTCONTAINERS_RYUK_DISABLED=true` skips the reaper.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- Port binding text with ranges (`49153-49155->80`), a missing arrow, ports 0 or above 65535, or an unknown protocol is invalid; IPv6 host addresses print as `[::]:8080->53/udp`. An image with an empty tag (`app:`) or whitespace is invalid; a registry port colon (`localhost:5000/app`) is not a tag.
- Docker Desktop (macOS/Windows) maps ports through a VM and `localhost`; rootless Docker and Podman need `TESTCONTAINERS_RYUK_DISABLED` or the socket override; Windows containers are mostly unsupported.
- Security: Ryuk needs the Docker socket (root equivalent on the host); containers run unauthenticated services on random host ports; `with_env` secrets appear in `docker inspect`; pulled images are untrusted code.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::disposable_containers;

$buf[uint8:96] line;

$fn:"start_plan"(&[uint8] image, &[uint8] binding, uint64 elapsed_s, uint64 attempt) -> int64 {
    $var: uint64 tag_at <- 0; $var: uint64 digest_at <- 0; $var: uint64 host <- 0; $var: uint64 cont <- 0; $var: uint64 proto <- 0; $var: uint64 n <- 0;
    $var: int64 st <- disposable_container_image_split(image, &tag_at, &digest_at);          # "postgres:16"
    $if (st != 0) { $ret st; }                                                         # ERR_DISPOSABLE_CONTAINER_BAD_IMAGE
    st <- disposable_container_parse_port_binding(binding, &host, &cont, &proto);             # "0.0.0.0:49153->5432/tcp"
    $if (st != 0) { $ret st; }
    st <- disposable_container_reaper_filter("session", line[0:96], &n);                        # "label=org.testcontainers.session-id=session\n"
    $if (st != 0) { $ret st; }
    $if (disposable_container_timeout_check(elapsed_s, 120) != 0) { $ret ERR_DISPOSABLE_CONTAINER_TIMEOUT; }
    $ret disposable_container_backoff_ms(attempt, 100, 1000) as int64;                        # wait before the next poll
}
```

Final spelling: `with container.start(image <- "postgres:16") { ... }` returning `Result[Container, TestcontainersError]`; containers as senvirtd resources with scope guards instead of a reaper socket.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11566..11573. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `disposable_container_parse_port_binding`, `DISPOSABLE_CONTAINER_PROTO_*` | built | docker port text |
| `disposable_container_image_split` | built | repository, tag, digest offsets |
| `disposable_container_backoff_ms` | subset | doubling with cap (Vetra choice) |
| `disposable_container_timeout_check` | built | 120 s rule |
| `disposable_container_reaper_filter`, `disposable_container_reaper_is_ack` | built | reaper lines |
| `disposable_container_start`, `_stop`, `_exposed_port`, `_wait_for_logs`, `_compose_up`, `_ryuk_connect` | stub | `ERR_DISPOSABLE_CONTAINER_NOT_IMPLEMENTED` |
| module catalogue, docker client, compose, networks | out-of-scope | container engine and per-product images |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_DISPOSABLE_CONTAINER_BAD_PORT_BINDING, ERR_DISPOSABLE_CONTAINER_BAD_IMAGE, ERR_DISPOSABLE_CONTAINER_TIMEOUT, ERR_DISPOSABLE_CONTAINER_BUFFER_TOO_SMALL,
    ERR_DISPOSABLE_CONTAINER_NOT_IMPLEMENTED, DISPOSABLE_CONTAINER_PROTO_TCP, DISPOSABLE_CONTAINER_PROTO_UDP, DISPOSABLE_CONTAINER_PROTO_SCTP,
    disposable_container_parse_port_binding, disposable_container_image_split, disposable_container_backoff_ms, disposable_container_timeout_check,
    disposable_container_reaper_filter, disposable_container_reaper_is_ack, disposable_container_start, disposable_container_stop, disposable_container_exposed_port,
    disposable_container_wait_for_logs, disposable_container_compose_up, disposable_container_reaper_connect };
```

---

## PART 13: WEB REQUEST MOCK (module part `web_request_mock`, converted from respx)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of `respx`, the mock library for the `httpx` and `httpcore` HTTP clients.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: method and path lookups, query lookup, first match, assert-all-called. The router, transports and responses are stubs (`ERR_WEB_REQUEST_MOCK_NOT_IMPLEMENTED`). HTTP message parsing lives in `std/net`.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Pattern algebra and lookups
4. Routing, responses, side effects
5. Transport patching
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`respx` mocks outgoing HTTP by installing a **router** in place of the client's transport. A `MockRouter` owns an ordered list of `Route`s; each route has a **pattern** (what a request must look like), an optional **side effect** or a static **response**, and a call log. When a request arrives, the first route whose pattern matches handles it; if none matches and `assert_all_mocked` is true the router raises `AllMockedAssertionError`; with `assert_all_called` it raises `AssertionError` at exit if some route was never called.

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Entry | `respx.mock` (decorator and context manager, usable bare or as `respx.mock(base_url=..., assert_all_called=..., assert_all_mocked=..., using="httpcore"|"httpx")`), `respx.mock(...)` instances, `respx.MockRouter`, `respx.Router`, `respx.routes`, `respx.calls`, `respx.stats`, `respx.reset()`, `respx.clear()`, `respx.pass_through()`, `respx.add()`, `respx.route(...)`, `respx.get/post/put/patch/delete/head/options(url, **lookups)` |
| Route | `Route(*patterns, **lookups)`, `.mock(return_value | side_effect)`, `.respond(status_code, headers, content, text, html, json, stream)`, `.pass_through(value=True)`, `.called`, `.call_count`, `.calls` (`CallList`, `.last`, `.last.request`, `.last.response`), `.name`, `.resolve(request)`, `.return_value`, `.side_effect`, `.rest`, `.reset()` |
| Patterns | `respx.patterns.M(...)`, `Method`, `Scheme`, `Host`, `Port`, `Path`, `Params`, `Headers`, `Cookies`, `Content`, `Data`, `JSON`, `URL`, `Lookup` classes; lookups `eq`, `in`, `contains`, `startswith`, `endswith`, `regex`, `iregex`; combination `&`, `|`, `~` |
| Side effects | callable `(request, **groups) -> Response | Request | None`, exception class/instance, iterable of responses/exceptions (`StopIteration` as `StopIteration` when exhausted), `httpx.Response`, `httpx.Request` (pass to next) |
| Errors | `AllMockedAssertionError`, `SideEffectError`, `PatternError` |
| Pytest | fixture `web_request_mock_mock` (plugin entry point), parametrised via marks `respx(base_url=..., using=...)` |

### 3. PATTERN ALGEBRA AND LOOKUPS

`M(method="GET", host="example.org", path__startswith="/api", params={"a": "1"})` builds a pattern; keyword suffix `__lookup` chooses the operator (default `eq`; `path` default allows `eq`, `regex`, `startswith`, `in`; `host`... see the `Pattern.lookups` tuples). Matching of a request: `method` compared **case insensitively**, `ALL` (or `*`) matches any; `url` is split into scheme, host, port, path and params and each part compared; patterns on **params** use `multidict` semantics (`eq` compares the whole set of pairs, `contains` a subset); `base_url` prefixes paths. Matching returns a `Match(matches, **context)` with captured regex groups, passed to side effects as keyword arguments. `a & b` requires both, `a | b` either, `~a` negation; the **first route in registration order** that matches wins.

### 4. ROUTING, RESPONSES, SIDE EFFECTS

`Route.resolve` evaluates, in order, the side effect (call or next element), the static `return_value`, else `pass_through` or a `404` default; a callable result of `None` means "no match, try the next route". Each handled request appends a `Call(request, response)` to the route's and the router's lists. `route.respond(json=...)` builds an `httpx.Response` with `Content-Type: application/json`; `stream=` accepts byte iterators. `side_effect=httpx.ConnectError` raises with the request attached.

### 5. TRANSPORT PATCHING

`using="httpcore"` (default) patches `httpcore._sync/_async` connection pool `handle_request(_async)` through `unittest.mock`-like replacement of the pool's `request`; `using="httpx"` patches `httpx.HTTPTransport.handle_request` / `AsyncHTTPTransport.handle_async_request`. Patching starts on `router.start()` / context entry and is undone on `stop()`; nested routers stack, innermost first.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- A pattern with an empty method means ALL; `startswith` with a pattern longer than the path never matches; a query key without `=` has an empty value; `in` and `regex` lookups need a regex engine (a Vetra gap, stubbed).
- `assert_all_called` counts routes (the Vetra model supports up to 64 per mask); routes with `pass_through` count as called when a request reaches them.
- Security: `pass_through` sends real network traffic from a test; side effects run arbitrary callbacks; recorded `calls` hold request bodies and headers (credentials) until reset.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::web_request_mock;

$fn:"route_gate"(&[uint8] method, &[uint8] path, uint64 matching_routes, uint64 called_mask, uint64 routes) -> int64 {
    $if (!web_request_mock_method_match("GET", method)) { $ret ERR_WEB_REQUEST_MOCK_NO_MATCH; }
    $if (!web_request_mock_path_match(WEB_REQUEST_MOCK_OP_STARTSWITH, "/api/", path)) { $ret ERR_WEB_REQUEST_MOCK_NO_MATCH; }
    $var: uint64 first <- 0;
    $var: int64 st <- web_request_mock_first_match(matching_routes, &first);            # first registered route wins
    $if (st != 0) { $ret st; }
    $ret web_request_mock_assert_all_called(called_mask, routes);                        # ERR_WEB_REQUEST_MOCK_NOT_CALLED
}
```

Final spelling: `$@mock(base_url <- "https://api.test")` around a test, `router.get("/users").respond(status <- 200, json <- body)` returning `Route`, patterns as `$list[Pattern]` combined with `&`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11550..11557. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `web_request_mock_method_match` | built | case insensitive, ALL |
| `web_request_mock_path_match`, `WEB_REQUEST_MOCK_OP_*` | subset | eq, startswith, endswith, contains |
| `web_request_mock_query_get` | subset | first value |
| `web_request_mock_first_match` | built | first route wins |
| `web_request_mock_assert_all_called` | built | mask of routes |
| `web_request_mock_mock`, `_route`, `_route_respond`, `_side_effect`, `_pass_through`, `_regex_match` | stub | `ERR_WEB_REQUEST_MOCK_NOT_IMPLEMENTED` |
| httpx/httpcore patching, pytest fixture | out-of-scope | Python HTTP client internals |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_WEB_REQUEST_MOCK_NO_MATCH, ERR_WEB_REQUEST_MOCK_NOT_CALLED, ERR_WEB_REQUEST_MOCK_BAD_PATTERN, ERR_WEB_REQUEST_MOCK_NOT_IMPLEMENTED, WEB_REQUEST_MOCK_OP_EQ,
    WEB_REQUEST_MOCK_OP_STARTSWITH, WEB_REQUEST_MOCK_OP_ENDSWITH, WEB_REQUEST_MOCK_OP_CONTAINS, web_request_mock_method_match, web_request_mock_path_match, web_request_mock_query_get,
    web_request_mock_first_match, web_request_mock_assert_all_called, web_request_mock_mock, web_request_mock_route, web_request_mock_route_respond, web_request_mock_side_effect,
    web_request_mock_pass_through, web_request_mock_regex_match };
```

---

## PART 14: WEB RESPONSE MOCK (module part `web_response_mock`, converted from responses)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of `responses`, the mock library for the Python `requests` package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: registered-versus-request URL comparison in three query modes, assert-all-fired, redirect and status class rules. Registries, callbacks and the adapter patch are stubs (`ERR_WEB_RESPONSE_MOCK_NOT_IMPLEMENTED`). URL parsing is in `std/core/url_tools`.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. URL matching rules
4. Registries, callbacks, passthru
5. Call recording and assertions
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`responses` replaces `requests.adapters.HTTPAdapter.send` with a function of a `RequestsMock` object (`responses.mock` is the shared default instance; `responses.activate` and the context manager start it). Registered **responses** (`BaseResponse` subclasses `Response`, `CallbackResponse`) live in a **registry** (`FirstMatchRegistry` by default; `OrderedRegistry` enforces order). For each request the mock finds matching registered responses; none matches and `assert_all_requests_are_fired` aside, it raises `requests.exceptions.ConnectionError("Connection refused: GET http://...")` listing the registered URLs.

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Activation | `responses.activate` (decorator, `registry=`, `assert_all_requests_are_fired=`), `responses.mock`, `RequestsMock(assert_all_requests_are_fired=True, response_callback=None, passthru_prefixes=(), target="requests.adapters.HTTPAdapter.send", registry=FirstMatchRegistry)`, `start()`, `stop(allow_assert=True)`, `reset()`, `__enter__/__exit__` |
| Registering | `add(method|Response, url, body, json, status, headers, content_type, match_querystring, match, auto_calculate_content_length, stream)`, `get/post/put/patch/delete/head/options`, `add_callback(method, url, callback, match_querystring, content_type, match)`, `upsert`, `replace`, `remove`, `add_passthru(prefix)`, `registered()`, `assert_call_count(url, count)` |
| Response classes | `Response(method, url, body, json, status, headers, stream, content_type, auto_calculate_content_length, match_querystring, match)`, `CallbackResponse`, `BaseResponse`, `responses.HEAD ...` method constants, `responses.DELETE` |
| Matchers (`responses.matchers`) | `json_params_matcher`, `urlencoded_params_matcher`, `query_param_matcher(params, strict_match)`, `query_string_matcher`, `request_kwargs_matcher`, `multipart_matcher`, `header_matcher(headers, strict_match)`, `fail_on_missing_body`, `body_matcher` |
| Recording | `calls` (`CallList`: `Call(request, response)`, `len`, indexing, `reset`), `responses.calls[0].request.url`, `responses._recorder`, `responses.recorder.record(file_path)`, `_add_from_file` |
| Registries | `responses.registries.FirstMatchRegistry`, `OrderedRegistry`, `find`, `add`, `registered`, `reset`, `replace`, `remove` |
| Errors | `requests.ConnectionError` for unmatched requests, `AssertionError` for unfired responses, `UnmockedError` for `fail_on_missing` |

### 3. URL MATCHING RULES

`BaseResponse._url_matches(url, other)`: for string URLs the two URLs are parsed; **the fragment is dropped**; with `match_querystring` false (the default for URLs without a query) only the part before `?` is compared (scheme, host, path, with default ports and a trailing slash normalised); when the registered URL contains a query string, or `match_querystring=True`, the query must match: `_url_matches_strict` compares the **query parameters as a multiset regardless of order** (`parse_qsl` pairs sorted). A compiled regex URL is matched with `re.match`. The Vetra model has three modes: IGNORE_QUERY (text before `?`/`#`), EXACT (full text without fragment) and QUERY_SET (same base and the same multiset of `name=value` pieces; more than 64 pieces never match).

### 4. REGISTRIES, CALLBACKS, PASSTHRU

`find(request)` of `FirstMatchRegistry` returns the first match, **removing it** when other matches remain (so repeated registrations act as a queue: the last one stays); `OrderedRegistry` returns responses strictly in registration order and fails with an `ConnectionError` ("not in the expected order") otherwise. `CallbackResponse` calls `callback(request)` returning `(status, headers, body)`. `add_passthru("http://localhost")` lets requests with that prefix reach the real adapter.

### 5. CALL RECORDING AND ASSERTIONS

Every handled request appends a `Call` to `responses.calls`; each registered response counts its own `call_count`. On `stop()`/context exit with `assert_all_requests_are_fired=True`, any response with zero calls raises `AssertionError: Not all requests have been executed [...]`. **Redirects**: the adapter returns the mocked response; `requests`' session follows it when the status is **301, 302, 303, 307 or 308** and a `Location` header exists (`resolve_redirects`). Status classes: 1xx informational to 5xx server error.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- `url` with a query and `match_querystring` unspecified triggers a deprecation path in newer versions in favour of `matchers.query_param_matcher`; the Vetra model keeps the three explicit modes.
- Header and body matchers are strict by default for the keys listed; fragments never take part in matching; IDN hosts compare after punycode.
- Platform neutral. Security: `passthru` and `add_passthru` send real traffic; recorded calls retain request bodies and Authorization headers; `_recorder` writes responses of real services to a file (may contain secrets).

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::web_response_mock;

$fn:"request_gate"(&[uint8] registered, &[uint8] request, uint64 fired_mask, uint64 n) -> int64 {
    $if (!web_response_mock_url_equal(registered, request, WEB_RESPONSE_MOCK_URL_QUERY_SET)) { $ret ERR_WEB_RESPONSE_MOCK_CONNECTION_ERROR; }
    $if (web_response_mock_is_redirect(302)) { $ret 0; }
    $ret web_response_mock_assert_all_fired(fired_mask, n);                          # ERR_WEB_RESPONSE_MOCK_UNFIRED when a response never fired
}
```

Final spelling: `responses.activate { responses.get("http://h/p", json <- body, status <- 200) ... }` with `Response` structs in a `$list`, callbacks as closures returning `Result[(int, headers, body), ResponsesError]`.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11558..11565. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `web_response_mock_url_equal`, `WEB_RESPONSE_MOCK_URL_*` | built | three modes |
| `web_response_mock_assert_all_fired` | built | mask of at most 64 responses |
| `web_response_mock_is_redirect`, `web_response_mock_status_class` | built | status rules |
| `web_response_mock_activate`, `_add`, `_add_callback`, `_add_passthru`, `_calls`, `_registry` | stub | `ERR_WEB_RESPONSE_MOCK_NOT_IMPLEMENTED` |
| matchers, recorder, adapter patch, pytest glue | out-of-scope | Python runtime features |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_WEB_RESPONSE_MOCK_CONNECTION_ERROR, ERR_WEB_RESPONSE_MOCK_UNFIRED, ERR_WEB_RESPONSE_MOCK_BAD_URL, ERR_WEB_RESPONSE_MOCK_NOT_IMPLEMENTED,
    WEB_RESPONSE_MOCK_URL_IGNORE_QUERY, WEB_RESPONSE_MOCK_URL_EXACT, WEB_RESPONSE_MOCK_URL_QUERY_SET, web_response_mock_url_equal, web_response_mock_assert_all_fired,
    web_response_mock_is_redirect, web_response_mock_status_class, web_response_mock_activate, web_response_mock_add, web_response_mock_add_callback,
    web_response_mock_add_passthru, web_response_mock_calls, web_response_mock_registry };
```

---

## PART 15: BROWSER AUTOMATION (module part `browser_automation`, converted from playwright)

- **NOTE**: This specification defines **`$std::devtools::testing`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.testing" get .`). It is the reverse engineered Vetra form of Playwright for Python (`playwright` package: sync and async API over a Node.js driver).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; names are `snake_case`.
- **NOTE**: Built logic: selector prefix classification, action retry schedule, timeout rule, driver pipe framing. Browser control is stubbed (`ERR_BROWSER_AUTOMATION_NOT_IMPLEMENTED`). Rendering of web UI trees is covered by `std/devtools/webui`.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Transport and protocol
4. Selectors, auto-waiting, retries
5. Network, tracing, codegen
6. Edge cases, platform and security notes
7. Converted design in Vetra syntax
8. Real code (`vetra/std/devtools/testing`)
9. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

The Python package is a thin client: `sync_playwright()` / `async_playwright()` spawn the **driver** (a bundled Node.js program, `playwright/driver/package/cli.js run-driver`) and talk to it over stdio. The driver implements the server side (`Playwright`, `BrowserType`, `Browser`, `BrowserContext`, `Page`, `Frame`, `ElementHandle`) and speaks to browsers through the Chrome DevTools Protocol (Chromium), the Juggler protocol (Firefox) and a WebKit inspector protocol, all over a pipe to the browser process or a WebSocket. The Python side keeps a **connection** with object ids (guids), dispatches `__create__`, `__dispose__`, event messages and call results to proxy objects; the sync API runs the async client on a greenlet.

### 2. PUBLIC SURFACE

| Group | Names |
| :--- | :--- |
| Entry | `sync_playwright()`, `async_playwright()`, `playwright.chromium/firefox/webkit`, `playwright.devices`, `playwright.request`, `playwright.selectors` |
| BrowserType | `launch(headless, channel, executable_path, args, proxy, downloads_path, slow_mo, timeout, env)`, `launch_persistent_context`, `connect`, `connect_over_cdp`, `executable_path`, `name` |
| Browser / Context | `new_context(viewport, user_agent, locale, timezone_id, geolocation, permissions, storage_state, record_video_dir, record_har_path, http_credentials, ignore_https_errors, base_url, ...)`, `new_page`, `close`, `cookies`, `add_cookies`, `storage_state`, `set_default_timeout`, `set_default_navigation_timeout`, `route`, `expose_function`, `add_init_script`, `tracing`, `request` |
| Page / Frame | `goto`, `reload`, `go_back/forward`, `content`, `set_content`, `title`, `url`, `evaluate`, `evaluate_handle`, `wait_for_selector/load_state/url/function/timeout/event`, `screenshot`, `pdf`, `locator`, `get_by_role/text/label/placeholder/alt_text/title/test_id`, `frame_locator`, `click/dblclick/fill/type/press/check/uncheck/select_option/hover/focus/drag_and_drop`, `keyboard`, `mouse`, `touchscreen`, `on(event)` (`console`, `dialog`, `download`, `request`, `response`, `pageerror`, `popup`, `close`...) |
| Locator | `click`, `fill`, `type`, `press`, `check`, `select_option`, `hover`, `text_content`, `inner_text`, `input_value`, `is_visible/enabled/checked`, `count`, `nth`, `first`, `last`, `filter(has_text, has)`, `and_`, `or_`, `all`, `wait_for`, `screenshot`, `evaluate` |
| Assertions | `expect(page).to_have_title/url`, `expect(locator).to_be_visible/hidden/enabled/checked/focused/empty`, `to_have_text/value/attribute/class/css/count`, `to_contain_text`, `.not_` |
| Network | `Route.fulfill/continue_/abort/fetch`, `Request`, `Response`, `WebSocketRoute`, `APIRequestContext.get/post/...` |
| Tools | CLI `playwright install [browser] [--with-deps]`, `codegen`, `open`, `show-trace`, `show-report`, `uninstall`; ini and environment `PLAYWRIGHT_BROWSERS_PATH`, `PWDEBUG`, `DEBUG=pw:api`, `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD` |

### 3. TRANSPORT AND PROTOCOL

Driver pipe framing: each message is a JSON object preceded by a **4 byte little endian length** (`struct.pack("<I", len)`), written to the driver's stdin and read from its stdout; messages carry `id`, `guid`, `method`, `params` (call) or `id`, `result`/`error` (response) and `guid`, `method`, `params` (event). A length above 256 MiB is rejected. Values are serialised in a tagged form (`{"n": 1}`, `{"s": "x"}`, `{"o": [...]}`, `{"v": "undefined"}`, dates `{"d": ...}`) so JavaScript types round trip.

### 4. SELECTORS, AUTO-WAITING, RETRIES

A selector string starts with an **engine prefix** `css=`, `text=`, `xpath=`, `id=`, `data-testid=`, `role=`, `internal:`... ; without one: starts with `//` or `..` is XPath, starts with a quote is text, otherwise CSS; engines chain with `>>`. Actions auto-wait for the element to be attached, visible, stable, enabled and receiving events, retrying with the delay schedule **0, 20, 100, 100, 500 ms** (500 forever) until the **timeout** (default 30 000 ms for actions and navigation, 5 000 ms for `expect`); a timeout of 0 disables the limit. `TimeoutError` carries a call log.

### 5. NETWORK, TRACING, CODEGEN

`route(url_glob, handler)` intercepts matching requests (glob grammar with `**`, `*`, `{a,b}`); `Route.fulfill(status, headers, body, json, path)` answers locally. Tracing records actions, DOM snapshots, screenshots and network into a zip (`context.tracing.start(screenshots, snapshots, sources)` / `stop(path)`), viewed with `show-trace`. HAR record and replay (`route_from_har`) and video use the same plumbing. `codegen` instruments page events and prints scripts.

### 6. EDGE CASES, PLATFORM AND SECURITY NOTES

- An empty selector, or an engine prefix with an empty body (`text=`), is invalid; `data-testid` attribute name is configurable (`selectors.set_test_id_attribute`).
- Linux needs system libraries (`install --with-deps`); WebKit on Windows is unsupported for some features; headed mode needs a display (or `xvfb`).
- Security: `evaluate` runs strings as page script; `connect` to untrusted WebSocket endpoints and downloaded browser binaries (checksum verified from the CDN) are trust boundaries; storage state files hold session cookies.

### 7. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::browser_automation;

$fn:"click_plan"(&[uint8] selector, uint64 attempt, uint64 elapsed_ms) -> int64 {
    $var: uint64 kind <- 0; $var: uint64 skip <- 0;
    $var: int64 st <- browser_automation_selector_kind(selector, &kind, &skip);        # "text=Save" -> TEXT, skip 5
    $if (st != 0) { $ret st; }
    $if (browser_automation_timeout_check(elapsed_ms, BROWSER_AUTOMATION_DEFAULT_TIMEOUT_MS) != 0) { $ret ERR_BROWSER_AUTOMATION_TIMEOUT; }
    $ret browser_automation_poll_delay_ms(attempt) as int64;                            # wait before retry
}
```

Final spelling: `$await page.goto(url)` returning `$handle[Result[Response, PlaywrightError]]`; locators as `page.locator("css=.btn").click()`; the pipe as a `$tc` channel with the framing functions.

### 8. REAL CODE (`vetra/std/devtools/testing`)

Band 11510..11517. Gate `vetra/tests/stdlib/devtools_testing`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `browser_automation_selector_kind`, `PLAYWRIGHT_SEL_*` | subset | prefix classification only |
| `browser_automation_poll_delay_ms` | built | retry schedule |
| `browser_automation_timeout_check`, `BROWSER_AUTOMATION_*_TIMEOUT_MS` | built | timeout rule |
| `browser_automation_frame_encode`, `browser_automation_frame_decode` | built | 4 byte LE length |
| `browser_automation_launch`, `_new_page`, `_goto`, `_locator_click`, `_locator_fill`, `_expect`, `_route`, `_tracing_start` | stub | `ERR_BROWSER_AUTOMATION_NOT_IMPLEMENTED` |
| codegen, install, trace viewer, pytest-playwright | out-of-scope | separate tools |

### 9. EXPORT DECLARATIONS (`$export`)

```vetra
$export: { ERR_BROWSER_AUTOMATION_BAD_SELECTOR, ERR_BROWSER_AUTOMATION_TIMEOUT, ERR_BROWSER_AUTOMATION_BAD_FRAME, ERR_BROWSER_AUTOMATION_TARGET_CLOSED,
    ERR_BROWSER_AUTOMATION_NOT_IMPLEMENTED, BROWSER_AUTOMATION_SEL_CSS, BROWSER_AUTOMATION_SEL_TEXT, BROWSER_AUTOMATION_SEL_XPATH, BROWSER_AUTOMATION_SEL_ID,
    BROWSER_AUTOMATION_SEL_TEST_ID, BROWSER_AUTOMATION_SEL_ROLE, BROWSER_AUTOMATION_SEL_INTERNAL, BROWSER_AUTOMATION_DEFAULT_TIMEOUT_MS, BROWSER_AUTOMATION_EXPECT_TIMEOUT_MS,
    browser_automation_selector_kind, browser_automation_poll_delay_ms, browser_automation_timeout_check, browser_automation_frame_encode, browser_automation_frame_decode,
    browser_automation_launch, browser_automation_new_page, browser_automation_goto, browser_automation_locator_click, browser_automation_locator_fill, browser_automation_expect,
    browser_automation_route, browser_automation_tracing_start };
```
