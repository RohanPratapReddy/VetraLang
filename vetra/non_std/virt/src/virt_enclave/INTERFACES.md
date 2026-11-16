# virt_enclave module: interfaces and conventions

Facade `../virt_enclave.vtra`, parts `errors`, `fsm`, `logic`. Import `$import: $ns::virt_enclave;` (compile with `--root ns=<vetra>/non_std/virt/src`). Statuses are `int64` (0 or the band number of the document error enum); payload carrying variants carry no payload. State machines are transition functions `en_next(state, event)` returning the new state or -1. Host operations are stubs.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, Error]` | status `int64` | payload enums and generics |
| `$stmac` and per state structs | state and event constants, `en_next` | state machine support in the compiler |
| `Option[T]` fields | value 0 means not set | generics |

`typed` (level 8): `Option`, `Result`, `TeeDriver`, `NoTee`, `en_attest`, `en_build`, `en_measure_chunks`, `en_tcb_margin`.
