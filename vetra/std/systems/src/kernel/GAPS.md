# std-kernel-library: coverage by `std/systems/src/kernel`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | rights algebra, derivation depth, PTE encode and decode, address splitting, W^X check, EDF admission |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | capability manager, page table walks, IPC endpoints, scheduler objects: 46 stubs answering `ERR_KERNEL_NOT_SUPPORTED_ON_ARCH`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
