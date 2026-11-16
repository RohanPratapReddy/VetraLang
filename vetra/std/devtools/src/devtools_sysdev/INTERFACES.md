# devtools_sysdev module: interfaces and conventions

Facade `../devtools_sysdev.vtra`, parts in this folder. Import `$import: $sd::devtools_sysdev;` (compile with `--root sd=<vetra>/std/devtools/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, typed error enum with payloads | status `int64` (0 success, else the band code `ERR_*` of `errors.vtra`) and out parameters | payload enums and generics |
| classes, builders, traits, async handles | records and `*_` functions; operating system parts are stubs | classes, async, OS access |

Functions: `sysdev_lockdep_check`, `sysdev_pt_index`, `sysdev_pte_audit`, stubs `sysdev_daemon_control`, `sysdev_qemu_run`, `sysdev_uki_pack`, `sysdev_jit_trace`, `sysdev_mmio_trace`.
