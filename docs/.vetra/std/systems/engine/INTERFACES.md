# engine: interfaces and conventions

Facade `../engine.vtra`, parts `errors`, `fsm`, `logic`, `model`, `surface` and sub-modules `exec`, `jit`, `pipeline` in this folder. Import `$import: $stdlib::engine;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-engine-library.md`. Covers VPU, dispatch, JIT, traps, pipeline. Nothing here calls the operating system or touches hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, engineError]` | `int64` status (0 success, else the band code `ERR_*`) or `EngRes[T]` (`Ok`/`Err(code)`) with `eng_res_or`, `eng_res_code` | payload enums in the signature |
| classes with methods | functions `<class_snake>_<method>(...)`; state is a struct (`Vpu`, `GuestMem`, `InstrDispatcher`, `JitState`, `CodeArena`, `PipeExec`, `NanoSched`) passed by reference | classes and handles |
| `$stmac` machine | state and event id constants and `engine_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| `$handle[Result[...]]` of run, execute_block, compile and dispatch_batch | direct result | async handles |
| instruction cell (12 bytes) | packed word: op bits 0..7, rd 8..15, ra 16..23, rb 24..31, imm 32..63 (`vpu_encode`) | cell structs |
| trap hook `fn(&TrapContext) -> TrapAction` | `fn(uint64 pc, uint64 err) -> uint64`: 0 deliver, 1 abort, 2 + next_pc resume | enum payloads |
| snapshot `$buf[u8]` | `&[uint64]` of 146 words (layout in `exec/snapshot`) | byte buffers |
| arena sizes | code words (eight bytes each) | typed pages |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 37 exported symbols of the document; every function of the manifest has a body (`model` and the sub-modules). Faults are precise: a faulting instruction restores pc, cycles and steps (`exec/trap`); guest memory and snapshot restores check everything before the first write.

Model part (`model`, level nine): see `GAPS.md`. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum or a status, callbacks are closures. Tests import at `$lang: 9`.
