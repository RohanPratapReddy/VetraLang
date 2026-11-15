# The integer-profile machine and vmtool

`src/machine_*.vtra` implement fetch, decode, the opcode decision tree (`src/dispatch_tree.vtra`, generated: a balanced tree of `$if` over the opcode byte in groups of at most eight, because the primitive level has neither `switch` nor function pointers) and one handler function `vh_<mnemonic>` per integer-profile opcode. `vm_step` executes exactly one instruction (the step hook: a monitor can call it repeatedly); `vm_run` loops it; with `trace` set, `vm_trace` writes `trace step=<n> fn=<id> pc=<word> op=<MNEMONIC> a=.. b=.. c=.. x1=.. x2=..` to descriptor 2 before each instruction (`--trace`, `--trace-limit N`). Semantics of opcodes, frames, calls, memory, natives and traps: `instruction_set.md`.

## vmtool

| Command | Meaning (exit status) |
| :-- | :-- |
| `verify [--caps LIST] f` | prints `ok` (0) or the payload line (65); LIST is a comma list of `none all fs mem exit` |
| `compile src -o out`, `exec [options] src [args]`, `dis f`, `debug [options] f [args]` | the compiler, compile-and-run, a listing, the monitor session (see `bytecode_compiler.md`, `debugger.md`); `exec` and `debug` take the options of `run` plus `--eol-semicolons`, `--no-debug` |
| `run [options] f [args]` | verify, load, run; the guest status (0..255), 1 after a trap, 65 verifier rejection, 66 unreadable, 67 cannot load. Options: `--max-steps N --trace --trace-limit N --diag --arena-mb N --stack-mb N --max-frames N --caps LIST --poison FN:PC --argv0 NAME --counters` (`--poison` writes ILLEGAL after verification: the only way to reach the illegal trap) |
| `canon in out` | reader then writer; a canonical container comes out byte identical |
| `rehash in out` | recompute checksums of an edited image |
| `sha256 f`, `crc32c f` | digests (for known-answer tests) |
| `fuzz f seed count [steps]` | mutation fuzzing of the verifier, accepted mutants run for `steps` (default 2000) with files denied; prints the counters |

The guest receives `(argc, argv)` in `v0`, `v1` when the entry function takes them; `argv[0]` is the container path (`--argv0` overrides it).

## Build

`sh build.sh [outdir]` regenerates the tables, amalgamates `src/*.vtra` in `src/order.txt` order with `bootstrap/tools/amalgam.sh` (constants: `src/constants.tbl` plus the generated `opcodes.tbl` and `messages.tbl`) into `unit/vmtool.vtra`, appends `unit/entry.vtra` (the shared amalgam tool only accepts prefixed names in a part, so the one-line `main` lives there) and compiles with the primitive compiler (`--arena-mb 48`). `--check` verifies everything generated is current; `--budget` prints the symbol budget (about 1185 of 32768 live symbols).
