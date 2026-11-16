# std-interrupts-library: coverage by `std/systems/src/interrupts`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | compact ISR vectors, x86 error code and names, RISC-V cause, NVIC mapping, priority and preemption, coalescing, storm and ring loss, affinity, MSI address |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | controller programming, IDT building, IPIs, remapping, builders and decorators: 187 stubs answering `ERR_INTR_REMAP_NOT_SUPPORTED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
