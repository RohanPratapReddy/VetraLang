# daemon: interfaces and conventions

Facade `../daemon.vtra`, parts `errors`, `fsm`, `logic`, `surface` in this folder. Import `$import: $stdlib::daemon;` (compile with `--root stdlib=<vetra>/std/systems/src`). Specification: `docs/std/systems/std-daemon-library.md`. Covers daemonize, PID lock, notify, socket activation, signals, supervision, logging. Nothing here calls the operating system or touches hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, daemonError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`) | generics and payload enums |
| classes with methods | stub functions `<class_snake>_<method>(uint64, uint64) -> int64` in `surface` | classes and handles |
| `$stmac` machine | state and event id constants and `daemon_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 40 exported symbols of the document; 49 stub functions return `ERR_DAEMON_NOT_SUPPORTED`.
