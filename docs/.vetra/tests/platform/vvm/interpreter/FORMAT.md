# tests/platform/vvm/interpreter : layers and case formats

`sh run.sh [layer ...]` builds the primitive compiler and `vmtool` once (or uses `$PRIMITIVE`, `$VMTOOL`) and runs the layers. Output: one `FAIL <layer>/<case>: detail` line per failure, a summary per layer. All cases run in private directories under `timeout`; no timestamps or paths enter expectations.

| Layer | Content | Oracle |
| :-- | :-- | :-- |
| `tables` | generated files and unit current; 87 doc byte/mnemonic pairs against `docs/engines/interpreter-engine.md`; row counts; handlers; assembler word encodings and errors | the document, hand-computed words |
| `machine` | hand-written programs `<name>.vasm` with `.out` (stdout, byte exact), `.rc` (status, default 0), `.err` (stderr, optional), `.opts` (vmtool run options), `.args`, `.in`, `.dat` | hand-derived values, `bc` for 21! wrap, known values (fib, Ackermann, Collatz 27, primes below 100) |
| `arithmetic` | 111 generated programs `<op>_<set>.vasm/.out` (37 instructions x edge, random, small operand sets), regenerate with `gen.sh`, `ARITHMETIC_REGEN_CHECK=1` verifies | exact 64-bit routines of `tests/platform/vdk/seed/arith/u_sixty_four.awk` |
| `verifier` | `accept/*.vasm` (header line `# checks: ...` tags the checks it exercises) and `reject/<case>.vasm` + `.expect` (exact payload) + optional `.opts`, `.patch` (`set OFFSET HEX`, `truncate N`, `rehash`); two limit cases generated in `run.sh`; coverage table: every one of the 13 checks needs accepting and rejecting cases | the rules of `spec/verifier.md`, hand-written payloads |
| `container` | SHA-256 against `sha256sum`, CRC-32C against published check values, writer == assembler byte for byte (`canon`), `rehash` idempotent, section CRCs and code digest recomputed independently with `dd`/`od` | `sha256sum`, RFC 3720 vectors |
| `fuzz` | 192000 mutated containers (re-sealed 75% of the time) through verifier and machine; no crash or hang; counters repeat for a seed | invariant |
| `determinism` | assembler, canon, run, trace and verifier output identical across directory, umask, `env -i`, `setarch -R`, arena size | self comparison |
| `differential` | the machine against the primitive compiler on the end_to_end, disasm, codegen, arith and selfhost corpora, and compile parity on the diag, parse and lex corpora (see `differential/FORMAT.md`) | the natively compiled program |
| `random_programs` | 3200 generated programs run natively and on the machine, 1200 mutants compiled by both (see `random_programs/FORMAT.md`) | the natively compiled program |
| `bytecode_compiler` | construct listings, probe table, container hashes, behaviours (see `bytecode_compiler/FORMAT.md`) | the language document, `sha256sum` |
| `debugger` | 40 scripted sessions (see `debugger/FORMAT.md`) | transcripts read against the programs |
| `selfcheck` | a deliberately wrong expectation (stdout, status, stderr, arithmetic result, verifier payload, accept case) must make the layer fail | the harness itself |

Assembler texts: `platform/vvm/interpreter/spec/assembler.md`.
