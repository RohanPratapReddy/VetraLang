# std-kernel-library: coverage by `std/systems/kernel`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | rights algebra, derivation depth, PTE encode and decode, address splitting, W^X check, EDF admission |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): capability table (mint, badge, copy, move, delete, revoke), address space map and translate, IPC port ring, notification word, fixed priority and EDF scheduler, IRQ binding; 40 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| model extension (part `model_ext`) | subset | untyped retype with a watermark allocator (`kernel_untyped_install`, `capability_manager_retype`), `address_space_manager_map_page_ex` with memory types, `address_space_manager_map_huge_page` (2 MiB, 1 GiB; translate and fault handling cover the range), `address_space_manager_switch_to` over a model CPU with live ASIDs, `ipc_port_send_rendezvous` with parked senders and registered receivers |
| stubs | done | `surface` holds only the manifest: the 6 former stubs are real over the in-memory model (the seventh name `nano_reg_window_fastpath_ipc_transfer_6regs` was a digit spelling of the existing `..._six_regs`). The model is not the hardware: loading CR3/TTBR0/SATP, INVLPG and IPIs are the bare metal part of the kernel library, not host reachable here (this host is a virtual machine guest: such code is not run). The Linux kernel interface (uname, sysctl, capget, seccomp filters, eBPF, netlink) is not part of this module nor of its document and has no audit row; it would need its own design document |

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. Still open: the in-memory model parts and the stubs.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters kernel_call, kernel_result | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `kernel_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
