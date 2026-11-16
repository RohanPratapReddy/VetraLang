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

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. Still open: the in-memory model parts and the stubs.
