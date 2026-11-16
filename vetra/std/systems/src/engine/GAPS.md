# std-engine-library: coverage by `std/systems/src/engine`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | flags and ALU add and sub, register, stack, cycle, memory, W^X and privilege checks, tier and inline cache rules |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | VPU object, dispatch tables, JIT, code allocator, pipeline executor: 65 stubs answering `ERR_ENGINE_JIT_COMPILE_FAILED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
