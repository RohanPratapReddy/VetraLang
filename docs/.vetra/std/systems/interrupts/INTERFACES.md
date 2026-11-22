# interrupts: interfaces and conventions

Facade `../interrupts.vtra`, parts `errors`, `fsm`, `logic`, `model`, `surface`, `container` and the sub-modules `regbus`, `hostsig`, `pc_hardware`, `gic`, `riscv`, `armm`, `dispatch` in this folder (each described under `docs/.vetra/std/systems/interrupts/<module>/`). Import `$import: $stdlib::interrupts;` (compile with `--root stdlib=<vetra>/std/systems` and `--root sc=<vetra>/std/core`). Specification: `docs/std/systems/std-interrupts-library.md`. Covers vectors, controllers, dispatch, custom interrupts, errors, domains, remapping.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, interruptsError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`); the model part uses the `IntrRes[T]` enum | generics and payload enums everywhere |
| classes with methods | functions `<class_snake>_<method>(&State, ...)` over a state struct (controller drivers take `&RegBus` first, then their state) | classes and handles |
| `$stmac` machine | state and event id constants and `interrupts_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| `$handle[T]` results | status plus out parameters, waits take an explicit timeout | async handles |
| floating point values | integers (fixed point as named in each function comment), `float64` only in the latency probe | floats at every level |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 99 exported symbols of the document; `surface` holds no stub.

Model part (`model`, level nine): guard, IDT, PIC, local APIC, IO-APIC, MSI-X, PLIC, NVIC, shared chain, soft IRQ, custom interrupt hooks, timer, storm breaker, IRQ domain, latency probe (float64), IRTE. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures (expression bodies, captured variables are shared by reference). Tests import at `$lang: 9`.

## Container adapters

Part `container` (`interrupts_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: irq_event. First two children: schema name (text) and version (uint 1).
