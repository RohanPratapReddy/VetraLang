# kernel: interfaces and conventions

Facade `../kernel.vtra`, parts `errors`, `fsm`, `logic`, `surface` in this folder. Import `$import: $stdlib::kernel;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-kernel-library.md`. Covers capabilities, virtual memory, IPC, scheduler, activations, interrupt capabilities. Nothing here calls the operating system or touches hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, kernelError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`) | generics and payload enums |
| classes with methods | stub functions `<class_snake>_<method>(uint64, uint64) -> int64` in `surface` | classes and handles |
| `$stmac` machine | state and event id constants and `kernel_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 27 exported symbols of the document; 46 stub functions return `ERR_KERNEL_NOT_SUPPORTED_ON_ARCH`.

Model part (`model`, level nine): capability table (mint, badge, copy, move, delete, revoke), address space map and translate, IPC port ring, notification word, fixed priority and EDF scheduler, IRQ binding. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.

## Container adapters

Part `container` (`kernel_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: kernel_call, kernel_result. First two children: schema name (text) and version (uint 1).
