# testing: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `test_run` (converted from pytest)

Built: pure logic over integers and byte slices (exit code selection, node id splitting, -k substring matching, progress letters). Everything that needs modules, closures, floats, strings as values or processes is a stub that returns `ERR_TEST_RUN_NOT_IMPLEMENTED`. Small known answer tests only (tests/stdlib/test_runner).

| Name | Status | Reason |
| :--- | :--- | :--- |
| ExitCode OK..NO_TESTS_COLLECTED | built | `TEST_RUN_EXIT_*`, `test_run_exit_code` |
| nodeid grammar (`::`, `[param]`) | built | `test_run_nodeid_split` |
| `-k` substring | subset | no `and/or/not` expression grammar |
| progress letters `. F E s x X` | built | `test_run_outcome_letter` |
| pytest.main, console script | stub | `test_run_main`; process and plugin manager |
| collection (Session, Package, Module, Class, Function) | stub | `test_run_collect`; needs import of Python modules |
| fixture, request, scopes, autouse, yield fixtures | stub | `test_run_fixture_request`; closures |
| mark.parametrize, usefixtures, skip, skipif, xfail, filterwarnings | stub | `test_run_parametrize`; decorators |
| raises, warns, deprecated_call, approx, fail, skip, xfail, importorskip | stub | `test_run_raises`, `test_run_approx`; floats and exceptions |
| monkeypatch, tmp_path, tmpdir, capsys, capfd, caplog, recwarn, request, cache | out-of-scope | built-in fixtures of the Python runtime |
| assertion rewriting (AST import hook) | out-of-scope | rewrites Python bytecode |
| hooks pytest_* (hookspec/hookimpl), conftest.py, entry point plugins | out-of-scope | pluggy over the Python import system |
| junitxml, resultlog, pastebin, faulthandler, unraisableexception, doctest, unittest bridge | out-of-scope | reporters and plugins of the Python runtime |
| options (-x, --maxfail, -q, -v, --lf, --ff, --tb, --durations, --co, -p, -c, --rootdir) | stub | `test_run_main` parses them; no command line model yet |

## Part `unit_test` (converted from unittest)

Built: pure logic over integers and byte slices. Everything needing classes, closures, exceptions, floats or the import system is a stub returning `ERR_UNIT_TEST_NOT_IMPLEMENTED`. Small known answer tests only (tests/stdlib/unit_test_framework).

| Name | Status | Reason |
| :--- | :--- | :--- |
| TestLoader.testMethodPrefix | built | `unit_test_is_test_method` |
| discover pattern (`-p "test*.py"`, fnmatch) | subset | `unit_test_fnmatch`: `*` and `?` only, no `[seq]` |
| dotted test id (`pkg.mod.Class.method`) | built | `unit_test_test_id_parts` |
| assertAlmostEqual(places) | subset | `unit_test_almost_equal` on fixed point integers, half to even; no delta form |
| TestResult.wasSuccessful, main exit code | built | `unit_test_exit_code` |
| unittest.main, TestProgram | stub | `unit_test_main`; command line and exit |
| TestLoader.discover, loadTestsFromName/Module | stub | `unit_test_discover`; Python import system |
| TestSuite, TextTestRunner, TextTestResult | stub | `unit_test_run_suite`; classes, streams |
| TestCase.assert* family (Equal, True, In, Is, Raises, Regex, Count, Dict, Sequence, Warns, Logs) | stub | `unit_test_assert_raises`; need values of any type |
| subTest | stub | `unit_test_sub_test`; context managers |
| skip, skipIf, skipUnless, expectedFailure, setUp/tearDown, addCleanup, setUpClass | out-of-scope | decorators and hooks of Python classes |
| IsolatedAsyncioTestCase | out-of-scope | asyncio runtime |
| unittest.mock (Mock, MagicMock, patch, sentinel, call, ANY) | stub | `unit_test_mock_patch`; partly modelled in pytest_mock |
| signals (installHandler, removeHandler), `-b` buffer, `-f` failfast, `-c` catch | out-of-scope | process signal and stream redirection |

## Part `property_test` (converted from hypothesis)

Built: seeded draws and the integer shrinking order. The engine proper (choice sequences, strategies, database) needs generics, closures and floats and is stubbed. Small known answer tests only (tests/stdlib/property_testing).

| Name | Status | Reason |
| :--- | :--- | :--- |
| integers(min_value, max_value) draw | subset | `property_test_draw_range`; splitmix64 not the engine's own byte stream |
| seed / derandomize replay | subset | `property_test_next` state is the seed |
| integer shrink order and candidates | subset | `property_test_shrink_key`, `property_test_shrink_step`; no predicate loop |
| HealthCheck.filter_too_much | built | `property_test_filter_too_much` |
| given, example, reproduce_failure, seed, find | stub | `property_test_given`; closures |
| strategies (booleans, floats, text, binary, lists, sets, dictionaries, tuples, one_of, sampled_from, builds, just, none, recursive, deferred, composite, data, permutations, from_regex, from_type, dates, times, uuids, ip_addresses, emails, characters, fractions, decimals, complex_numbers) | stub | `property_test_strategy`; generics, strings, floats |
| settings, profiles, run steps enum, Verbosity, HealthCheck, Database | stub | `property_test_settings` |
| assume, note, event, target, reject | stub | `property_test_assume`; control flow by exception |
| RuleBasedStateMachine, rule, invariant, precondition, initialize, Bundle | stub | `property_test_stateful_run`; classes |
| ExampleDatabase (directory, in-memory, multiplexed) | stub | `property_test_database_load`; files |
| extras (numpy, pandas, django, lark, ghostwriter, cli, pytz, dateutil) | out-of-scope | third party integrations |
| pytest plugin, `--hypothesis-*` options | out-of-scope | pytest hook system |
| Flaky, Unsatisfiable, FailedHealthCheck, InvalidArgument, DeadlineExceeded | built | codes `ERR_PROPERTY_TEST_FLAKY`, `ERR_PROPERTY_TEST_UNSATISFIABLE`, `ERR_PROPERTY_TEST_FALSIFIED`, `ERR_PROPERTY_TEST_BAD_RANGE` (constants; raised by the stubs' future bodies) |

## Part `coverage_plugin` (converted from pytest-cov)

Built: percentage arithmetic, threshold check and missing-line range text. Tracing, data files and reporters are stubs. Small known answer tests only (tests/stdlib/test_coverage_plugin).

| Name | Status | Reason |
| :--- | :--- | :--- |
| coverage percentage, `--cov-precision` | subset | `coverage_plugin_cov_percent_scaled`; half up, precision 0..4 |
| never-0 / never-100 clamp | built | same function |
| `--cov-fail-under` | built | `coverage_plugin_cov_fail_under` |
| "Missing" column (`1-3, 7`) | built | `coverage_plugin_cov_missing_ranges` |
| `--cov=SOURCE`, `--cov-report`, `--cov-config`, `--cov-branch`, `--cov-append`, `--no-cov`, `--cov-context` | stub | `coverage_plugin_cov_parse_options`; command line model |
| CovPlugin start/stop, `pytest_load_initial_conftests` | stub | `coverage_plugin_cov_start`, `coverage_plugin_cov_stop`; tracer needs the runtime |
| data file combine, `.coverage.*`, `COV_CORE_*` env, subprocess support | stub | `coverage_plugin_cov_combine`; files and processes |
| reports term, term-missing, html, xml, json, lcov, annotate | stub | `coverage_plugin_cov_report`; strings, files |
| xdist and `--dist` merge (DistMaster / DistWorker) | out-of-scope | needs pytest_xdist workers |
| branch coverage arcs, contexts, `# pragma: no cover` | out-of-scope | live in coverage.py tracer |

## Part `test_mock` (converted from pytest-mock)

Built: call count assertions, side_effect iteration, argument matching with ANY and call search over int64 words. Patching and object mocks are stubs. Small known answer tests only (tests/stdlib/test_mocking).

| Name | Status | Reason |
| :--- | :--- | :--- |
| assert_called, assert_not_called, assert_called_once, call_count | built | `test_mock_mock_assert_called` |
| side_effect iterable, StopIteration | built | `test_mock_mock_side_effect_next` |
| call args compare, `mock.ANY` | subset | `test_mock_mock_args_match`; int64 words only, no kwargs |
| assert_any_call, call_args_list.index | subset | `test_mock_mock_find_call` |
| assert_called_with, assert_called_once_with, assert_has_calls(any_order) | subset | built from `test_mock_mock_find_call` by the caller |
| mocker.patch, patch.object, patch.dict, patch.multiple | stub | `test_mock_mock_patch`, `test_mock_mock_patch_object`; live attribute replacement |
| mocker.spy, spy_return, spy_exception | stub | `test_mock_mock_spy`; wrapping callables |
| mocker.stub, mocker.async_stub | stub | `test_mock_mock_stub`, `test_mock_mock_async_mock` |
| mocker.stopall, resetall, `mock_traceback_monkeypatch` | stub | `test_mock_mock_stopall` |
| Mock, MagicMock, NonCallableMock, PropertyMock, create_autospec, sentinel, call, seal | out-of-scope | dynamic Python objects |
| mocker.patch assertion rewriting of messages | out-of-scope | pytest assertion rewrite hook |

## Part `parallel_test` (converted from pytest-xdist)

Built: option parsing and the arithmetic of the schedulers. Worker processes and the scheduling loop are stubbed. Small known answer tests only (tests/stdlib/parallel_test_runner).

| Name | Status | Reason |
| :--- | :--- | :--- |
| `-n auto`, `-n logical`, `-n N`, `-n 0` | built | `parallel_test_parse_numprocesses` |
| `--dist load, loadscope, loadfile, loadgroup, worksteal, each, no` | built | `parallel_test_parse_dist` |
| LoadScheduling initial batch `max(n // 4 // nodes, 2)` | built | `parallel_test_initial_batch` |
| EachScheduling total | built | `parallel_test_each_total` |
| loadscope / loadfile / loadgroup scope key (`parallel_test_group` suffix `@name`) | subset | `parallel_test_scope_key`; no `--loadscope-reorder` |
| scope assignment to the least loaded worker | subset | `parallel_test_least_loaded` |
| worker spawn (`--tx`, execnet gateways, popen, ssh, socket) | stub | `parallel_test_spawn_workers`; processes |
| scheduler event loop (add_node, remove_node, mark_test_complete, check_schedule) | stub | `parallel_test_schedule` |
| worker crash handling `--max-worker-restart` | stub | `parallel_test_worker_restart` |
| `workerinput`, `workeroutput`, `worker_id`, `testrunuid` | stub | `parallel_test_worker_input` |
| work stealing | stub | `parallel_test_steal`; shared queues |
| `--maxprocesses`, `--numprocesses`, `-d`, `--looponfail`, `--boxed`, `--rsyncdir` | out-of-scope | deprecated or removed features |
| remote and ssh execution (execnet) | out-of-scope | external transport library |

## Part `async_test` (converted from pytest-asyncio)

Built: mode and scope tables and the wrap rule. Loop creation and coroutine running are stubbed. Small known answer tests only (tests/stdlib/async_test_support).

| Name | Status | Reason |
| :--- | :--- | :--- |
| `async_test_mode` strict, auto | built | `async_test_parse_mode` |
| loop scopes function, class, module, package, session | built | `async_test_parse_scope` |
| `async_test_default_fixture_loop_scope`, `async_test_default_test_loop_scope`, `loop_scope=` | subset | parsed by `async_test_parse_scope`; ini lookup is in the pytest module |
| effective scope of shared loops | built | `async_test_effective_scope` |
| marker and coroutine wrap decision | built | `async_test_should_wrap` |
| loop closed / scope ended check | built | `async_test_loop_usable` |
| `@pytest.mark.asyncio(loop_scope=...)`, `@pytest_asyncio.fixture` | stub | `async_test_async_fixture`; decorators |
| event_loop fixture, `event_loop_policy`, `_session_event_loop`, `loop_factory` | stub | `async_test_new_loop`, `async_test_set_policy` |
| running coroutines (`run_until_complete`, Runner) | stub | `async_test_run_until_complete`; coroutines |
| loop teardown, pending task cancel, `shutdown_asyncgens` | stub | `async_test_close_loop` |
| legacy mode, `event_loop` fixture override | out-of-scope | removed in the 1.0 series |
| async generator fixtures finalizers ordering | out-of-scope | pytest fixture machinery |

## Part `benchmark` (converted from pytest-benchmark)

Statistics, calibration rounds, unit choice, compare-fail rule and option names are built; timed runs, storage, comparison, histograms and plugin hooks are stubs. Document: `docs/std/devtools/std-devtools-testing-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `Stats` min, max, mean, stddev, median, q1, q3, iqr, total, rounds, ops | subset | integer nanoseconds, 64 samples, each at most 2^26 ns, stddev floored |
| `iqr_outliers`, `stddev_outliers` | built | `benchmark_stats` |
| `ld15iqr`, `hd15iqr`, `outliers` string, `iterations` | out-of-scope | derived text and iteration bookkeeping of the runner |
| calibration `rounds` rule | built | `benchmark_rounds` |
| `_calibrate_timer`, `compute_timer_precision` | stub | needs a timer (`benchmark_timer`) |
| `time_unit`, `--benchmark-time-unit` | built | `benchmark_unit_for` (auto choice) |
| `--benchmark-compare-fail` | subset | percent and nanosecond thresholds (`benchmark_compare_parse`, `benchmark_regression`); seconds as floats not parsed |
| `--benchmark-sort` | built | `benchmark_sort_parse` |
| `--benchmark-group-by`, `--benchmark-columns`, `--benchmark-name`, `--benchmark-warmup`, `--benchmark-timer` parsers | out-of-scope | option parsing of strings and callables |
| `benchmark(...)`, `benchmark.pedantic`, `benchmark.weave`, `benchmark_weave` | stub | needs closures and calls (`benchmark_run`, `benchmark_pedantic`) |
| `--benchmark-save`, `--benchmark-autosave`, `--benchmark-json`, `FileStorage`, `--benchmark-storage` | stub | needs files and JSON (`benchmark_save`) |
| `--benchmark-compare`, `pytest-benchmark compare`, `list` | stub | needs files (`benchmark_compare`, `benchmark_main`) |
| `--benchmark-histogram` | stub | needs charts (`benchmark_histogram`) |
| plugin hooks `pytest_addoption`, `pytest_configure`, `pytest_terminal_summary`, `pytest_benchmark_*` | out-of-scope | host test runner protocol |
| `TableResults`, terminal table | out-of-scope | rendering |
| `get_commit_info`, `get_machine_id`, `machine_info` | out-of-scope | git and host inspection |
| `--benchmark-cprofile*` | out-of-scope | profiler integration |
| `--benchmark-disable-gc`, `--benchmark-skip`, `--benchmark-only`, `--benchmark-enable`, `--benchmark-disable`, `--benchmark-verbose` | out-of-scope | runner behaviour flags |

## Part `line_coverage` (converted from coverage)

Report arithmetic is built; measurement, data files, reporters and the command line are stubs. Document: `docs/std/devtools/std-devtools-testing-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `format_lines` (missing ranges) | subset | line ranges built; branch arcs `a->b` not formatted |
| `Numbers.pc_covered_str`, `precision` | built | `line_coverage_percent_scaled` (integer scaled percent) |
| `exclude_lines` default pragma | built | `line_coverage_has_pragma_no_cover` (custom regexes are out of scope) |
| `report --fail-under` | built | `line_coverage_fail_under_check` |
| `Coverage.start`, `stop` | stub | needs execution hook |
| `Coverage.combine`, `CoverageData.update`, `erase` | stub | needs data files |
| `Coverage.report`, `html_report`, `xml_report`, `json_report`, `lcov_report`, `annotate` | stub | needs text building and files |
| `main`, commands `run report combine html xml json lcov erase debug` | stub | argv and files |
| numbits helpers `numbits_to_nums`, `nums_to_numbits`, `numbits_union`, `numbits_intersection`, `numbits_any_intersection`, `num_in_numbits` | out-of-scope | bit set blobs belong to the SQLite layer |
| `CTracer`, `PyTracer`, sysmon core, `FileTracer` | out-of-scope | interpreter hooks |
| `PythonParser`, `Analysis`, `CoverageData` SQLite schema | out-of-scope | Python source analysis and SQLite |
| config keys of `[run]`, `[report]`, `[paths]`, `[html]`, `[xml]`, `[json]`, `[lcov]` | out-of-scope | TOML/INI reader |

## Part `session_run` (converted from nox)

Built: parametrize matrix arithmetic, session selection and exit code. Noxfile execution is stubbed. Small known answer tests only (tests/stdlib/session_runner).

| Name | Status | Reason |
| :--- | :--- | :--- |
| parametrize product size and decoding | built | `session_run_matrix_size`, `session_run_matrix_combo` (last axis fastest) |
| `-s/--sessions` name or signature selection | built | `session_run_session_selected` |
| exit codes 0, 1, 3 | built | `SESSION_RUN_EXIT_*`, `session_run_exit_code` |
| `-p/--pythons`, `-k`, `-t/--tags`, `-l/--list` filters | stub | `session_run_main`; command line model |
| `@nox.session(python, venv_backend, reuse_venv, tags, default, name, requires)` | stub | `session_run_load_session_file`; decorators and the Python import system |
| session.run, run_install, run_always, install, conda_install, chdir, env, posargs, log, error, skip, notify | stub | `session_run_session_run`, `session_run_session_install`, `session_run_session_notify` |
| venv backends virtualenv, venv, uv, conda, mamba, micromamba | stub | `session_run_create_venv`; processes |
| `--install-only`, `--no-install`, `--force-python`, `--error-on-missing-interpreters`, `--report` | stub | `session_run_main` |
| nox.options, noxfile.py hooks | out-of-scope | Python module state |
| session.create_tmp, python version discovery (py launcher, pyenv) | out-of-scope | host Python environment |

## Part `environment_matrix` (converted from tox)

Built: generative envlist counting, factors and factor conditions. Configuration, environments and runs are stubbed. Small known answer tests only (tests/stdlib/environment_matrix_runner).

| Name | Status | Reason |
| :--- | :--- | :--- |
| envlist `py{38,39}-django{3,4}` expansion | subset | `environment_matrix_envlist_count`; count only, one brace level |
| factors, `-e factor` selection | built | `environment_matrix_has_factor` |
| factor conditions (`py39-django4:`, `!win`, comma OR) | built | `environment_matrix_condition_match` |
| tox.ini, setup.cfg, pyproject.toml, tox.toml loading, `{[section]key}` substitution, `{env:X}`, `{posargs}`, `{toxinidir}` | stub | `environment_matrix_load_config`; files, strings as values |
| provisioning (`requires`, `min_version`, tox in tox) | stub | `environment_matrix_provision` |
| environment create, recreate, `deps`, `extras`, `package`, `skip_install`, `usedevelop` | stub | `environment_matrix_create_env`; packaging and processes |
| commands, `commands_pre`, `commands_post`, `allowlist_externals`, `ignore_errors`, `-`prefix | stub | `environment_matrix_run_commands` |
| `-p/--parallel`, `-e ALL`, `--notest`, `--sdistonly`, `--skip-missing-interpreters`, `-r`, `-l`, `--devenv` | stub | `environment_matrix_run_parallel`, `environment_matrix_main` |
| plugins (pluggy hooks), `tox-gh-actions`, `tox-uv` | out-of-scope | Python plugin system |
| virtualenv and pip internals, wheel build, sdist | out-of-scope | external packaging tools |

## Part `disposable_container` (converted from testcontainers)

Built: text formats and timing rules around containers. Everything that talks to the engine is stubbed. Small known answer tests only (tests/stdlib/disposable_containers).

| Name | Status | Reason |
| :--- | :--- | :--- |
| port binding text `0.0.0.0:49153->5432/tcp` | built | `disposable_container_parse_port_binding` |
| image reference (`repo:tag@digest`) | built | `disposable_container_image_split` |
| readiness poll backoff | subset | `disposable_container_backoff_ms`; the library polls at a fixed interval, doubling is the Vetra choice |
| wait timeout (default 120 s) | built | `disposable_container_timeout_check` |
| Ryuk reaper filter line and ACK | built | `disposable_container_reaper_filter`, `disposable_container_reaper_is_ack` |
| DockerContainer start, stop, `with`, `get_exposed_port`, `get_container_host_ip`, env, volumes, ports, command | stub | `disposable_container_start`, `disposable_container_stop`, `disposable_container_exposed_port` |
| wait strategies (`wait_for_logs`, `LogMessageWaitStrategy`, port, healthcheck, http) | stub | `disposable_container_wait_for_logs` |
| DockerCompose | stub | `disposable_container_compose_up` |
| Ryuk connection and session reaping | stub | `disposable_container_reaper_connect` |
| modules (postgres, mysql, redis, mongodb, kafka, minio, localstack, selenium, ...) | out-of-scope | per-product images; configured by caller |
| docker client, auth config, `DISPOSABLE_CONTAINER_*` env, `.testcontainers.properties`, network, `Reaper` lifecycle | out-of-scope | container engine and host environment |
| pytest fixtures wrapping containers | out-of-scope | pytest fixture system |

## Part `web_request_mock` (converted from respx)

Built: lookup operators, query lookup, route selection and the called assertion. The router, transports and responses are stubbed. Small known answer tests only (tests/stdlib/web_request_mock).

| Name | Status | Reason |
| :--- | :--- | :--- |
| `method` pattern, `respx.ALL` | built | `web_request_mock_method_match` |
| `path`, `url`, `host`, `scheme` lookups eq, startswith, endswith, contains | subset | `web_request_mock_path_match`; `in` and `regex` lookups are gaps |
| `params` lookup | subset | `web_request_mock_query_get`; first value, no multi-value contains |
| first matching route wins, AllMockedAssertionError | built | `web_request_mock_first_match` |
| `assert_all_called`, `assert_all_mocked` | built | `web_request_mock_assert_all_called`, status `ERR_WEB_REQUEST_MOCK_NO_MATCH` |
| `regex` lookup, `M(...)` pattern algebra (`&`, `|`, `~`) | stub | `web_request_mock_regex_match`; regex engine needs strings as values |
| `respx.mock`, `MockRouter`, `base_url`, `using`, decorators | stub | `web_request_mock_mock` |
| `router.route(...)`, `get/post/...`, `Route.mock`, `.respond`, `.pass_through` | stub | `web_request_mock_route`, `web_request_mock_route_respond`, `web_request_mock_pass_through` |
| `side_effect` (callable, iterable, exception) | stub | `web_request_mock_side_effect`; closures |
| `route.calls`, `call_count`, `called`, `router.calls` | stub | handles only; counts are kept by the caller |
| httpx and httpcore transport patching, async/sync | out-of-scope | Python HTTP client internals |
| pytest plugin `web_request_mock_mock` fixture | out-of-scope | pytest fixture system |

## Part `web_response_mock` (converted from responses)

Built: URL comparison modes and small rules. Registries, callbacks and the adapter patch are stubbed. Small known answer tests only (tests/stdlib/web_response_mock).

| Name | Status | Reason |
| :--- | :--- | :--- |
| URL match ignoring query, fragment dropped | built | `web_response_mock_url_equal` mode IGNORE_QUERY |
| strict query (`match_querystring=True`) | built | mode EXACT |
| query as parameter set (order free) | built | mode QUERY_SET (up to 64 pieces) |
| `assert_all_requests_are_fired` | built | `web_response_mock_assert_all_fired` |
| redirect detection (301, 302, 303, 307, 308) | built | `web_response_mock_is_redirect` |
| status class | built | `web_response_mock_status_class` |
| `ConnectionError` for unmatched request | built | constant `ERR_WEB_RESPONSE_MOCK_CONNECTION_ERROR` |
| `responses.activate`, `RequestsMock`, `responses.mock` context | stub | `web_response_mock_activate`; patches the requests adapter |
| `add`, `get/post/put/delete/patch/head/options`, `Response(...)`, `upsert`, `replace`, `remove` | stub | `web_response_mock_add` |
| `add_callback`, `CallbackResponse`, `BaseResponse` | stub | `web_response_mock_add_callback` |
| `add_passthru`, `passthru_prefixes` | stub | `web_response_mock_add_passthru` |
| `calls`, `CallList`, `assert_call_count` | stub | `web_response_mock_calls` |
| registries (`FirstMatchRegistry`, `OrderedRegistry`), `registries` module | stub | `web_response_mock_registry` |
| matchers (`json_params_matcher`, `query_param_matcher`, `header_matcher`, `multipart_matcher`, `urlencoded_params_matcher`) | stub | strings and JSON as values |
| `responses.registered`, `start/stop/reset`, `_recorder`, `RequestsMock(response_callback)`, `pytest-responses` | out-of-scope | Python runtime and plugin glue |

## Part `browser_automation` (converted from playwright)

Built: selector prefix classification, retry delay schedule, timeout rule, pipe framing. Browser control is stubbed. Small known answer tests only (tests/stdlib/browser_automation).

| Name | Status | Reason |
| :--- | :--- | :--- |
| selector engines css, text, xpath, id, data-testid, role, internal | subset | `browser_automation_selector_kind`; prefix only, no engine evaluation, no `>>` chaining |
| retry intervals 0, 20, 100, 100, 500 | built | `browser_automation_poll_delay_ms` |
| default timeout 30000, expect timeout 5000, timeout 0 = none | built | constants and `browser_automation_timeout_check` |
| driver pipe framing (4 byte LE length) | built | `browser_automation_frame_encode`, `browser_automation_frame_decode` |
| chromium, firefox, webkit launch, connect, persistent context | stub | `browser_automation_launch`; processes, CDP, WebSocket |
| Browser, BrowserContext, Page, Frame, new_page | stub | `browser_automation_new_page` |
| goto, reload, go_back, wait_for_*, evaluate | stub | `browser_automation_goto`; protocol round trips |
| Locator (click, fill, type, press, check, select_option, hover, drag_to, filter, nth) | stub | `browser_automation_locator_click`, `browser_automation_locator_fill` |
| expect(...) web-first assertions | stub | `browser_automation_expect` |
| route, unroute, request/response events, APIRequestContext | stub | `browser_automation_route` |
| tracing, video, screenshot, pdf, har | stub | `browser_automation_tracing_start` |
| codegen, inspector, `playwright install`, `show-trace`, CLI | out-of-scope | separate tools and downloads |
| pytest-playwright fixtures (page, context, browser_name, base_url) | out-of-scope | pytest fixture system (pytest module) |
| sync and async API duality, greenlet bridge | out-of-scope | Python runtime |
