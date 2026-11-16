# engine: interfaces and conventions

Facade `../engine.vtra`, parts `errors`, `fsm`, `logic`, `surface` in this folder. Import `$import: $stdlib::engine;` (compile with `--root stdlib=<vetra>/std/systems/src`). Specification: `docs/std/systems/std-engine-library.md`. Covers VPU, dispatch, JIT, traps, pipeline. Nothing here calls the operating system or touches hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, engineError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`) | generics and payload enums |
| classes with methods | stub functions `<class_snake>_<method>(uint64, uint64) -> int64` in `surface` | classes and handles |
| `$stmac` machine | state and event id constants and `engine_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 37 exported symbols of the document; 65 stub functions return `ERR_ENGINE_JIT_COMPILE_FAILED`.

Model part (`model`, level nine): VPU interpreter (float64 vector registers, closure opcodes), guest memory, inline caches, tier counters, code arena, hazards, reorder buffer. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.
