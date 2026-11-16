# Testing module: interfaces and conventions

Facade `../testing.vtra`; import `$stdlib::testing` from a level 3 unit (it uses the profiler clock and the hash module for item seeds). All storage is the caller's.

| Final spelling | Spelling here |
| :--- | :--- |
| `$test`, `@cases`, `@tags`, `@xfail`, `@skip` | `testing_register`, `testing_register_cases`, `testing_item_tags`, `testing_item_mark` over a `TestRegistry` with a function pointer body `$fn(&TestCtx) -> int64` |
| assertion intrinsics with source text | `testing_assert_*(ctx, expr_text, ...) -> bool` (false after a recorded failure; the body returns early) |
| `$fixture` and `TestCtx::fixture` | `Fixture` table, `testing_fixture_add`, `testing_item_needs`, values in `ctx.fx_vals[idx]` |
| `Result[T, TestingLibError]` | status `int64`, 0 success, otherwise the code (`TESTING_E_*`) |
| `TestOutcome` | `OUT_*` constants; lifecycle `ST_*` and `testing_state_next(state, event)` |
| report sinks | `testing_report_tap/junit/json/summary`, `testing_exit_class` into a `DebugTx` |

Parts: `errors`, `assert` (also line diff), `registry`, `select`, `runner` (fixtures, schedule, serial run), `report`, `snapshot`.
Selection language and glob rules: header of `select.vtra`. A test id is `<module>::<name>`; a case id is `name[id]`, default id `case_<index>`.
`property` (level 8): `testing_prop_check[T]`, `TestMock`, `testing_mock_new/call/verify_times`.
