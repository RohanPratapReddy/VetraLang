# virt_container module: interfaces and conventions

Facade `../virt_container.vtra`, parts `errors`, `fsm`, `logic`. Import `$import: $ns::virt_container;` (compile with `--root ns=<vetra>/non_std/virt/src`). Statuses are `int64` (0 or the band number of the document error enum); payload carrying variants carry no payload. State machines are transition functions `ct_next(state, event)` returning the new state or -1. Host operations are stubs.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, Error]` | status `int64` | payload enums and generics |
| `$stmac` and per state structs | state and event constants, `ct_next` | state machine support in the compiler |
| `Option[T]` fields | value 0 means not set | generics |

`typed` (level 8): `Option`, `Result`, `CtRuntime`, `HostRuntime`, `ct_launch`, `ct_uidmap_each`, `ct_uidmap_total`.
