# kernel: interfaces and conventions

Facade `../kernel.vtra`, parts `errors`, `fsm`, `logic`, `surface` in this folder. Import `$import: $stdlib::kernel;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-kernel-library.md`. Covers capabilities, virtual memory, IPC, scheduler, activations, interrupt capabilities. Nothing here calls the operating system or touches hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, kernelError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`) | generics and payload enums |
| classes with methods | functions `<class_snake>_<method>(...)` taking the class state as a record reference (part `host`; kernel: part `model_ext`) | classes and handles |
| `$stmac` machine | state and event id constants and `kernel_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 27 exported symbols of the document; no stub function is left in `surface`.

Model part (`model`, level nine): capability table (mint, badge, copy, move, delete, revoke), address space map and translate, IPC port ring, notification word, fixed priority and EDF scheduler, IRQ binding. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.

## Container adapters

Part `container` (`kernel_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: kernel_call, kernel_result. First two children: schema name (text) and version (uint 1).

## Model extension (part `model_ext`)

`kernel_untyped_install(&KCapTable, &KUntypedPool, slot, base, size_bits, rights)` and `capability_manager_retype(&KCapTable, &KUntypedPool, src_slot, kind, size_bits, count, dst_first)` (objects aligned to their size from the watermark, kind 0 Untyped .. 13 AsidPool, count on success); `address_space_manager_map_page_ex(&KAddrSpace, va, pa, rights, memory_type)` (memory type in entry bits 9..11, `address_space_manager_memory_type` reads it); `address_space_manager_map_huge_page(&KAddrSpace, va, pa, size_kind, rights)` (1 = 2 MiB, 2 = 1 GiB, size in entry bits 56 and 57; translate and page fault use `kas_find_covering`); `address_space_manager_switch_to(&KAddrSpace, &KCpu)` (0 live ASID, 1 flushed, `kernel_cpu_retire_asid`); `ipc_port_send_rendezvous(&KIpcPort, msg)` (0 delivered to a registered receiver, 1 sender parked; `ipc_port_register_receiver`, `ipc_port_blocked_senders`; parked messages are received after the buffered ones). Statuses are the registered band codes (positive), as in `model`.
