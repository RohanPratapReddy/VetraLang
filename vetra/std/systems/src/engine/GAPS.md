# std-engine-library: coverage by `std/systems/src/engine`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | flags and ALU add and sub, register, stack, cycle, memory, W^X and privilege checks, tier and inline cache rules |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): VPU interpreter (float64 vector registers, closure opcodes), guest memory, inline caches, tier counters, code arena, hazards, reorder buffer; 46 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| stubs | blocked | 19 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
