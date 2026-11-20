# testing: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `test_run` (converted from pytest)

Part `test_run` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, PytestError]` | status `int64` (0 success, else `ERR_TEST_RUN_*`), out parameters `&uint64` | payload enums and generics |
| `ExitCode` enum | `TEST_RUN_EXIT_*` constants | enums |
| fixtures, marks, plugins | stubs return `ERR_TEST_RUN_NOT_IMPLEMENTED` | closures, modules, processes |

Functions: `test_run_exit_code`, `test_run_nodeid_split`, `test_run_name_matches`, `test_run_outcome_letter`; stubs `test_run_main`, `test_run_collect`, `test_run_fixture_request`, `test_run_parametrize`, `test_run_raises`, `test_run_approx`.

## Part `unit_test` (converted from unittest)

Part `unit_test` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, UnittestError]` | status `int64` (0 success, else `ERR_UNIT_TEST_*`) and out parameters | payload enums and generics |
| `TestCase` classes, `TestSuite`, `TextTestRunner` | stubs return `ERR_UNIT_TEST_NOT_IMPLEMENTED` | classes, closures, exceptions |
| `float` places of assertAlmostEqual | integers scaled by 10^value_digits | float support |

Functions: `unit_test_fnmatch`, `unit_test_is_test_method`, `unit_test_test_id_parts`, `unit_test_almost_equal`, `unit_test_exit_code`; stubs `unit_test_main`, `unit_test_discover`, `unit_test_run_suite`, `unit_test_assert_raises`, `unit_test_sub_test`, `unit_test_mock_patch`.

## Part `property_test` (converted from hypothesis)

Part `property_test` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, HypothesisError]` | status `int64` and out parameters | payload enums and generics |
| `SearchStrategy[T]` | stubs return `ERR_PROPERTY_TEST_NOT_IMPLEMENTED`; integers only in `property_test_draw_range` | generics, closures, floats |
| engine byte stream (ConjectureData) | splitmix64 words from `property_test_next` | the full choice sequence engine |

Functions: `property_test_next`, `property_test_draw_range`, `property_test_shrink_key`, `property_test_shrink_step`, `property_test_filter_too_much`; stubs `property_test_given`, `property_test_strategy`, `property_test_settings`, `property_test_assume`, `property_test_stateful_run`, `property_test_database_load`.

## Part `coverage_plugin` (converted from pytest-cov)

Part `coverage_plugin` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, CovError]` | status `int64` and out parameters | payload enums and generics |
| float percentage | integer scaled by 10^precision (`coverage_plugin_cov_percent_scaled`) | float support |
| report text | caller buffer `&[uint8]` plus `&uint64` length | strings as values |

Functions: `coverage_plugin_cov_percent_scaled`, `coverage_plugin_cov_fail_under`, `coverage_plugin_cov_missing_ranges`; stubs `coverage_plugin_cov_start`, `coverage_plugin_cov_stop`, `coverage_plugin_cov_combine`, `coverage_plugin_cov_report`, `coverage_plugin_cov_parse_options`.

## Part `test_mock` (converted from pytest-mock)

Part `test_mock` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Mock`, `MagicMock`, `AsyncMock` objects | counters and argument word lists held by the caller | classes, dynamic attributes |
| `Result[T, MockError]` | status `int64` and out parameters | payload enums and generics |
| `assert_called*` family | `test_mock_mock_assert_called` with a mode constant | methods on objects |

Functions: `test_mock_mock_assert_called`, `test_mock_mock_side_effect_next`, `test_mock_mock_args_match`, `test_mock_mock_find_call`; stubs `test_mock_mock_patch`, `test_mock_mock_patch_object`, `test_mock_mock_spy`, `test_mock_mock_stub`, `test_mock_mock_async_mock`, `test_mock_mock_stopall`.

## Part `parallel_test` (converted from pytest-xdist)

Part `parallel_test` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, XdistError]` | status `int64` and out parameters | payload enums and generics |
| `--dist` choices | `PARALLEL_TEST_DIST_*` constants | enums |
| scheduler classes (LoadScheduling, LoadScopeScheduling, ...) | initial batch, scope key and least loaded choice functions | classes, event loop |

Functions: `parallel_test_parse_numprocesses`, `parallel_test_parse_dist`, `parallel_test_initial_batch`, `parallel_test_each_total`, `parallel_test_scope_key`, `parallel_test_least_loaded`; stubs `parallel_test_spawn_workers`, `parallel_test_schedule`, `parallel_test_worker_restart`, `parallel_test_worker_input`, `parallel_test_steal`.

## Part `async_test` (converted from pytest-asyncio)

Part `async_test` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, AsyncioPluginError]` | status `int64` and out parameters | payload enums and generics |
| mode and loop scope strings | `ASYNC_TEST_MODE_*`, `ASYNC_TEST_SCOPE_*` constants | enums |
| event loop and coroutine objects | `uint64` handles in the stubs | async, classes |

Functions: `async_test_parse_mode`, `async_test_parse_scope`, `async_test_effective_scope`, `async_test_should_wrap`, `async_test_loop_usable`; stubs `async_test_new_loop`, `async_test_run_until_complete`, `async_test_async_fixture`, `async_test_close_loop`, `async_test_set_policy`.

## Part `benchmark` (converted from pytest-benchmark)

Part `benchmark` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `float` seconds | `uint64` nanoseconds | floats |
| `Stats` object with named fields | `&[uint64]` of 13 slots: min, max, mean, stddev, median, q1, q3, iqr, iqr_outliers, stddev_outliers, total, rounds, ops times 1000 | records |
| metric, unit, sort key names | numbers (metric 0 min .. 5 iqr, unit 0 ns .. 3 s, sort 0 name .. 5 stddev) | enums |
| `Result[T, E]` | status `int64` (0 success, else `ERR_BENCHMARK_*`) | generics |

Functions: `benchmark_stats`, `benchmark_rounds`, `benchmark_unit_for`, `benchmark_compare_parse`, `benchmark_regression`, `benchmark_sort_parse` (helpers `benchmark_isqrt`, `benchmark_median_range`, `benchmark_name_is` are internal); stubs `benchmark_run`, `benchmark_pedantic`, `benchmark_save`, `benchmark_compare`, `benchmark_histogram`, `benchmark_timer`, `benchmark_main`. Existing modules reused: none (the timer will use the `core/profiler` monotonic ticks).

## Part `line_coverage` (converted from coverage)

Part `line_coverage` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `set[int]` of lines | strictly increasing `&[uint64]` plus a count | sets, generics |
| `float` percent | integer percent times 10 to the precision (`line_coverage_percent_scaled`) | floats |
| report text | caller's `&[uint8]` buffer and a length out parameter | strings as values |
| `Result[T, E]` | status `int64` (0 success, else `ERR_LINE_COVERAGE_*`) | generics |

Functions: `line_coverage_format_ranges`, `line_coverage_percent_scaled`, `line_coverage_has_pragma_no_cover`, `line_coverage_fail_under_check` (helpers `line_coverage_put_u64`, `line_coverage_lower`, `line_coverage_match_ci`, `line_coverage_skip_ws` are internal); stubs `line_coverage_start`, `line_coverage_stop`, `line_coverage_combine`, `line_coverage_report`, `line_coverage_main`. Existing modules reused: none (the tracer will use the `core/profiling_inspection` event stream).

## Part `session_run` (converted from nox)

Part `session_run` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, NoxError]` | status `int64` and out parameters | payload enums and generics |
| `@nox.session`, `@nox.parametrize` decorators | axis sizes `&[uint64]` and an index | decorators, lists of values |
| `Session` object | `uint64` handle in the stubs | classes |

Functions: `session_run_matrix_size`, `session_run_matrix_combo`, `session_run_session_selected`, `session_run_exit_code`; stubs `session_run_load_session_file`, `session_run_session_run`, `session_run_session_install`, `session_run_create_venv`, `session_run_session_notify`, `session_run_main`.

## Part `environment_matrix` (converted from tox)

Part `environment_matrix` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, ToxError]` | status `int64` and out parameters | payload enums and generics |
| `ToxEnv` objects, config sections | stubs return `ERR_ENVIRONMENT_MATRIX_NOT_IMPLEMENTED` | classes, strings as values |
| envlist generator | count only (`environment_matrix_envlist_count`) | lists of strings |

Functions: `environment_matrix_envlist_count`, `environment_matrix_has_factor`, `environment_matrix_condition_match`; stubs `environment_matrix_load_config`, `environment_matrix_provision`, `environment_matrix_create_env`, `environment_matrix_run_commands`, `environment_matrix_run_parallel`, `environment_matrix_main`.

## Part `disposable_container` (converted from testcontainers)

Part `disposable_container` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, TestcontainersError]` | status `int64` and out parameters | payload enums and generics |
| `DockerContainer`, `DockerCompose` | `uint64` handles in the stubs | classes, sockets |
| text results | caller buffer `&[uint8]` plus `&uint64` length | strings as values |

Functions: `disposable_container_parse_port_binding`, `disposable_container_image_split`, `disposable_container_backoff_ms`, `disposable_container_timeout_check`, `disposable_container_reaper_filter`, `disposable_container_reaper_is_ack`; stubs `disposable_container_start`, `disposable_container_stop`, `disposable_container_exposed_port`, `disposable_container_wait_for_logs`, `disposable_container_compose_up`, `disposable_container_reaper_connect`.

## Part `web_request_mock` (converted from respx)

Part `web_request_mock` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, RespxError]` | status `int64` and out parameters | payload enums and generics |
| `Route`, `MockRouter`, `Call` objects | bit masks of routes (up to 64) and `uint64` handles in the stubs | classes |
| pattern lookups (`eq`, `startswith`, ...) | `WEB_REQUEST_MOCK_OP_*` constants | enums |

Functions: `web_request_mock_method_match`, `web_request_mock_path_match`, `web_request_mock_query_get`, `web_request_mock_first_match`, `web_request_mock_assert_all_called`; stubs `web_request_mock_mock`, `web_request_mock_route`, `web_request_mock_route_respond`, `web_request_mock_side_effect`, `web_request_mock_pass_through`, `web_request_mock_regex_match`.

## Part `web_response_mock` (converted from responses)

Part `web_response_mock` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, ResponsesError]` | status `int64` and out parameters | payload enums and generics |
| `Response`, `RequestsMock`, registries | bit masks (up to 64 registered responses) and `uint64` handles in the stubs | classes |
| `match_querystring` bool or matcher | `WEB_RESPONSE_MOCK_URL_*` mode | matcher callbacks |

Functions: `web_response_mock_url_equal`, `web_response_mock_assert_all_fired`, `web_response_mock_is_redirect`, `web_response_mock_status_class`; stubs `web_response_mock_activate`, `web_response_mock_add`, `web_response_mock_add_callback`, `web_response_mock_add_passthru`, `web_response_mock_calls`, `web_response_mock_registry`.

## Part `browser_automation` (converted from playwright)

Part `browser_automation` of the module `testing`; all parts share the facade `vpi.vtra`. `$import: $sd::testing;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, PlaywrightError]` | status `int64` and out parameters | payload enums and generics |
| `Page`, `Locator`, `Browser` objects | `uint64` handles in the stubs | classes, async |
| driver JSON messages | only the 4 byte length framing is built | strings as values, JSON codec |

Functions: `browser_automation_selector_kind`, `browser_automation_poll_delay_ms`, `browser_automation_timeout_check`, `browser_automation_frame_encode`, `browser_automation_frame_decode`; stubs `browser_automation_launch`, `browser_automation_new_page`, `browser_automation_goto`, `browser_automation_locator_click`, `browser_automation_locator_fill`, `browser_automation_expect`, `browser_automation_route`, `browser_automation_tracing_start`.
