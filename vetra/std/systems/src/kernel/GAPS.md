# std-kernel-library: coverage by `std/systems/src/kernel`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | rights algebra, derivation depth, PTE encode and decode, address splitting, W^X check, EDF admission |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): capability table (mint, badge, copy, move, delete, revoke), address space map and translate, IPC port ring, notification word, fixed priority and EDF scheduler, IRQ binding; 40 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| stubs | blocked | 6 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
