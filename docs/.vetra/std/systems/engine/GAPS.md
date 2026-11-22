# std-engine-library: coverage by `std/systems/engine`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | flags and ALU add and sub, register, stack, cycle, memory, W^X and privilege checks, tier and inline cache rules |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model`: VPU interpreter (float64 vector registers, closure opcodes), guest memory (zeroed on creation; bounds and permission faults answered), inline caches, tier counters, code arena (with flush state), hazards, reorder buffer |
| guest bytes, snapshots, traps, dispatcher | done | `exec/bytes`, `exec/snapshot` (146 word image with CRC-32, all-or-nothing restore), `exec/trap` (precise traps, host trap hook: deliver, abort, resume), `exec/dispatch` (new, standard map, user and privileged registration, block verifier, block execution, per opcode counts) |
| JIT | subset | `jit/compile` (baseline and optimizing translation into the code arena with relocated targets; optimizing tier removes NOP words, threads and drops jumps), `jit/install` (install seals the arena, flush_icache state, compiled run refuses unsealed or unflushed code) |
| pipeline | done | `pipeline/executor` (cycle model: unpipelined, in-order five stage with forwarding on or off, superscalar with dispatch width, reorder buffer, ports, in-order commit, flush, stats) and `pipeline/nano` (nano ALU scheduler with port claiming, 27 ALU opcodes) |
| stubs | none | every function of the manifest has a body; the old `surface` stubs are gone |

Not built, and why (exact blockers):

- No native machine code: the translator targets the engine's own packed code in the arena (relocated, verified once, optimized). Emitting and jumping to host machine code needs executable memory and a call-through-address primitive, neither of which the language offers (language feature request in docs/std/language-feature-requests.md). `jit_compiled_run` runs the arena words through the interpreter step.
- User opcode closures cannot be placed in arena code, so blocks with opcodes 128..135 are refused by the translator (`ERR_ENGINE_JIT_COMPILE_FAILED`); the dispatcher runs them.
- `execute_block`, `run`, `compile_*` and `dispatch_batch` answer directly instead of `$handle[Result[...]]` and do not slice by `quantum_cycles`: async handles are a language gate.
- The optimizing tier takes blocks of at most 256 words; the pipeline model has no branch predictor tables and takes an executed trace (a mispredict is `flush_speculative`).
- Opcodes are the sixteen of the model (0..15) and eight user slots (128..135), not the document's 16 bit opcode map and 12 byte cell; guest memory is 512 bytes in four regions; CSRs, rings and the `ERET` trap flow are not modelled.
- Pipeline and nano configuration errors reuse `ERR_ENGINE_REGISTER_OUT_OF_RANGE` (the band has no configuration code).

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. Tests of the model parts and sub-modules: tests/stdlib/systems/engine_model and engine/exec, jit, pipeline, nano (hand derived answers; CRC-32 values taken from the gzip trailer of the same bytes; interpreter versus compiled code differential).
