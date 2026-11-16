# hw_control engine: interfaces

Import `$import: $en::hw_control;` with roots `en` (`engines/hw_control/src`), `bt` (`bootstrap/lib`), `tk` (test kit) for tests. Status values are `int64`: 0 success, else an error code of the `errors` part.

| Part | Functions and records |
| :-- | :-- |
| errors | `ERR_PROC_*`, `proc_error_name` |
| process | `ProcDecl`, `proc_decl_check`, `proc_control`, `proc_should_restart`, `proc_exit_success` |
| timers | `HwCounter`, `hwc_*`, `timer_due`, `timer_next_deadline`, `Watchdog`, `wd_*` |
| critical | `CritState`, `crit_*`, `irq_vector_check` |
| stubs | `proc_spawn/signal/wait/checkpoint_write/migrate_hw`, `pmu_open`, `hw_timer_open` |

Enums are `$const` values with a name function; `Result[T, E]` is an `int64` status with out parameters (no payload enums at this language level).
