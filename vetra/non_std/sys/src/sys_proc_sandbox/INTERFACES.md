# sys_proc_sandbox: interfaces

Facade `../sys_proc_sandbox.vtra`, parts `errors`, `logic`. Import `$import: $ns::sys_proc_sandbox;` (`--root ns=<vetra>/non_std/sys/src`).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `SysProcError` | `int64` status, band 10780 .. 10799 | enum payloads |
| `$stmac` process lifecycle | `proc_next(state, event)` table | state machine constructs |
| `Result[T, E]` | status `int64` | generics |

Functions: `proc_next`, `proc_quota_reserve/release`, `proc_signal_step`, `proc_mount_check`, `proc_stub_unsupported`, `sys_proc_error_is_retryable`.

Part `rich`/`swim` (language level 9): generic Option and Result enums, traits and closures; importers compile at `--lang 9` (`$lang: 9;` in the unit).
