# virt_cgroup module: interfaces and conventions

Facade `../virt_cgroup.vtra`, parts `errors`, `fsm`, `logic`. Import `$import: $ns::virt_cgroup;` (compile with `--root ns=<vetra>/non_std/virt/src`). Statuses are `int64` (0 or the band number of the document error enum); payload carrying variants carry no payload. State machines are transition functions `cg_next(state, event)` returning the new state or -1. Host operations are stubs.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, Error]` | status `int64` | payload enums and generics |
| `$stmac` and per state structs | state and event constants, `cg_next` | state machine support in the compiler |
| `Option[T]` fields | value 0 means not set | generics |

`typed` (compile level 8): `Option`, `Result`, `CgDriver`, `HostCgroup`, `cg_setup`, `cg_parse_decimal`, `cg_psi_avg10`, `cg_cpu_fraction`, `cg_limits_each`. Facade and its users compile at level 8.
