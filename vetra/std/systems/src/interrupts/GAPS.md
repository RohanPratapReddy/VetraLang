# std-interrupts-library: coverage by `std/systems/src/interrupts`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | compact ISR vectors, x86 error code and names, RISC-V cause, NVIC mapping, priority and preemption, coalescing, storm and ring loss, affinity, MSI address |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): guard, IDT, PIC, local APIC, IO-APIC, MSI-X, PLIC, NVIC, shared chain, soft IRQ, custom interrupt hooks, timer, storm breaker, IRQ domain, latency probe (float64), IRTE; 68 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| stubs | blocked | 119 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
