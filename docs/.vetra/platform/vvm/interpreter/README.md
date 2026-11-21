# Interpreter engine (integer profile: compiler, container, verifier, machine, debugger)

Written in Vetra-0 and compiled by the primitive compiler. What exists: the instruction set table and its documentation, the `.vmar` container writer and reader, the 13-check bytecode verifier, the integer-profile machine with trace hook, exact traps, per-function counters, a safepoint hook and replay support, an assembler in awk, a disassembler, the compiler from Vetra-0 to bytecode (it reuses the bootstrap compiler's front end, so programs are accepted and rejected exactly as the primitive compiler does), a debugger monitor with reverse execution, and the test layers under `tests/platform/vvm/interpreter`. The dispatch table, compile queue, baseline lowering and simulated compiled entries are in `jit_slots.vtra` (off unless `--jit on`; machine code entries and the optimizing tier are in `../jit`). Not built here: the REPL.

| Path | Content |
| :-- | :-- |
| `spec/instruction_set.md`, `spec/isa.tbl` | opcode table (single source), formats, WIDE, frames, calls, traps |
| `spec/container_format.md` | header, section table, sections |
| `spec/verifier.md`, `spec/verifier_messages.tbl` | the checks, the kind lattice, every failure text |
| `spec/machine.md`, `spec/assembler.md` | machine and tool, `.vasm` syntax |
| `spec/bytecode_compiler.md` | register layout, construct map, container sections, limits of the compiler |
| `spec/debugger.md` | monitor commands, reverse execution, machine support (counters, polls) |
| `jit_slots.vtra` | function dispatch table (entry slots, versions), compile queue, baseline lowering to operation records, simulated compiled tier, OSR and deopt landing; options `--jit on/off --tierup T1:T2 --async-compile on/off --jit-tier zero/one/two/auto --osr on/off --jit-stats` |
| `*.vtra` | parts (see `order.txt`, front end roots in `frontend_order.txt`, completed from the part headers by `tools/front_closure.awk`; `front_stubs` stands in for back end functions the front end hooks call); `isa_tables`, `dispatch_tree`, `verify_messages`, `opcodes.tbl`, `messages.tbl` are generated |
| `tools/` | `assemble.sh`/`.awk`, `expand.awk`, `gen_isa.sh`, `gen_messages.sh` |
| `unit/` | generated amalgamated unit (front end parts and interpreter parts) and the entry point |
| `build.sh` | generate, stage both part directories, amalgamate, compile |

Commands: `vmtool compile src.vtra -o out.vmar`, `vmtool exec [options] src.vtra [args]` (compile, verify, run), `vmtool run`, `vmtool verify`, `vmtool dis`, `vmtool debug`, `canon`, `rehash`, `sha256`, `crc32c`, `fuzz` (usage text of `vmtool` without arguments; details in `spec/machine.md`).

## Speed (machine against the natively compiled program)

Median of three runs (collatz: longest chain below 100,000; fib(30); ten million loop iterations; sieve below 2,000,000) on the development host, `sh tests/platform/vvm/interpreter/differential/perf.sh`; the machine is a switch-tree interpreter written in Vetra-0 and compiled by the primitive compiler, whose code generator is a template compiler without optimisation.

| Program | Native ms | Machine ms | Machine / native | Exit status (equal) |
| :-- | --: | --: | --: | :-: |
| collatz | 293 | 9754 | 33x | 94 (yes) |
| fib | 20 | 1822 | 91x | 40 (yes) |
| loop_sum | 49 | 5385 | 110x | 192 (yes) |
| sieve | 46 | 5410 | 118x | 197 (yes) |

## Tests

`sh tests/platform/vvm/interpreter/run.sh [layer]`; layers `tables machine arithmetic verifier container fuzz determinism selfcheck differential random_programs bytecode_compiler debugger` (see `tests/platform/vvm/interpreter/FORMAT.md`). Programs of the tests run in private scratch directories and the runner fails if a run leaves new untracked files in the repository.

Symbol budget: about 3,100 of 32,768 live symbols for the combined unit (front end parts plus interpreter parts).

Limits worth knowing: frames have at most 255 registers (an expression nested deeper than that is rejected with a diagnostic); guest addresses are not host addresses, so programs that print or compare pointers differ from native runs; the comparison corpora exclude 22 snippets whose result is a host address (`tests/platform/vvm/interpreter/differential/skip.txt`).
