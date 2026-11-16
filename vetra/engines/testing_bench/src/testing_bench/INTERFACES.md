# testing_bench engine: interfaces

Import `$import: $en::testing_bench;` with roots `en` (`engines/testing_bench/src`), `bt` (`bootstrap/lib`), `tk` (test kit) for tests. Status values are `int64`: 0 success, else an error code of the `errors` part.

| Part | Functions and records |
| :-- | :-- |
| errors | `ERR_TEST_*`, `tb_error_name` |
| attrs | `TbAttrs`, `tb_attrs_init`, `tb_attr_apply`, `tb_duration_ms` |
| select | `tb_contains`, `tb_selected` |
| results | `TbSummary`, `tb_summary_init/add`, `tb_exit_status`, `tb_outcome_for`, `tb_stat_min/max/mean/median`, `tb_regress` |
| stubs | `tb_run_suite/bench/fuzz`, `tb_verify`, `tb_cycle_counter` |

Enums are `$const` values with a name function; `Result[T, E]` is an `int64` status with out parameters (no payload enums at this language level).
Part `fstats` (float64 statistics) needs `$lang: 6`; its unit builds at level nine (see tests/engines/testing_bench/build_unit.sh).
