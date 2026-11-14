# Stage 0: the x86-64 phase-0 compiler (Linux)

`stage0_x86_64` is a single-pass, no-AST, no-IR compiler for the `Vetra-0` language, written in x86-64 assembly (GNU `as`, Intel syntax). It reads one `.vtra` source and writes a static Linux ELF64 executable. It is the first link of the bootstrap chain (master spec `docs/vetra/vetra-asm-self-hosting-bootstrap.md`, sections 3 and 15; architecture `docs/vetra/vetra-bootstrap-arch-x86-64.md`; plan `.dmp/plans/x86_64-phase0-stage0-compiler-plan.md`; per-spec tables `docs/vetra/x86_64/`).

## Build and run

```sh
sh build.sh release [outdir]     # stage0_x86_64            (no debug flags)
sh build.sh debug   [outdir]     # stage0_x86_64-debug      (--dump-tokens --dump-symbols --dump-code --dump-source-len --write-source)
sh build.sh selftest [outdir]    # stage0_x86_64-selftest   (in-binary known-answer tests, prints "SELFTEST <n> failures")
stage0_x86_64 prog.vtra -o prog [--arena-mb N] [--eol-semicolons]      # N in 17..64, default 17
```

Needs only GNU `as` and `ld` (binutils >= 2.38). Exit status: 0 success, 1 diagnostic (`[ERR_BOOT_nnn] message (file:line)` on stderr), 2 usage error.

## Layout

`stage0_x86_64.asm` is one translation unit made of `src/*.inc` parts (`00_defs` constants and the S0 state block; `01_start` entry and arguments; `02_sys` raw syscalls; `03_errors` diagnostics; `04_arena` the single 17 MiB mmap and region table; `05_strings`; `06_hash` FNV-1a; `07_lexer`; `08_symtab`; `09_emit` byte emitters and fix-ups; `10_expr`; `11_stmt`; `12_decl`; `13_intrinsics`; `14_elf` runtime prelude, layout and ELF writer; `15_out`; `16_dump` (reserved); `17_selftest`). `INTERFACES.md` is the module contract.

## Tests

`sh ../../tests/stage0/run.sh` builds the three variants and runs 14 layers (base, lex, symtab, bytes, parse, codegen, disasm, e2e, arith, diag, limits, fuzz, determinism, stage1). `FUZZ_ITER=20000 FUZZ_SEED=n` for the long campaign. Only POSIX sh, coreutils, binutils, awk, strace and setarch are used.

## Decisions taken (plan section 14) and deviations found while building

| Id | Decision |
| :--- | :--- |
| D-1/D-2 | GNU as Intel syntax; one unit of `.include` parts; `.asm` extension. |
| D-1b | entry is `$fn:"main"(int64 argc, ptr argv) -> int64`; the program's exit status is main's return value (low 8 bits). |
| D-3 | symbols keyed by `FNV-1a64(name) ^ (scope * golden)`, never deleted; locals use the function ordinal as scope, struct fields `2^32 + struct slot`. The table holds at most `capacity/2` symbols. |
| D-4 | 16-byte stack alignment at every call via a compile-time push-depth pad. |
| D-5 | explicit `;` by default; `--eol-semicolons` enables the conventions' EOL rule (only `( )` and `[ ]` depth count; continuation mask `0x1FFCE003` ported as written, so a line ending in `//`, `%` or `==` ends the statement: to be confirmed by the owner). |
| D-6 | any dunder identifier is `ERR_BOOT_001`. |
| D-7 | `$buf` addresses and string literals are `mov rax, imm64` with a fix-up resolved at the end; the output has no relocations. |
| D-8 | host/output I/O failures are `ERR_BOOT_006`; arena/limit exhaustion `ERR_BOOT_002`. |
| D-9 | the second `PT_LOAD` (bss) is always present (`memsz >= 0x1000`). |
| D-10 | a string literal evaluates to the address of its NUL-terminated bytes (no length pair). |
| D-11 | arithmetic wraps (two's complement). |

Deviations from the plan, found while building (each is covered by tests):
1. Call arguments are evaluated **left to right** and popped in reverse into `RDI..R9` (a one-pass compiler cannot reorder code it already emitted; the plan said right to left). Only side effects between arguments are observable.
2. `//` and `%` on unsigned left operands use `div` with only the zero check; the signed floor block and both traps (zero divisor, `INT64_MIN // -1`) are as in plan 8.4.
3. The fix-up table (65,536 records at 17 MiB) holds one record for the `_start` call to `main` until `main` is finished, so 65,535 forward calls fit.
4. Lowercase `0x`/`0b` prefixes only; `_` only between digits; NUL, a UTF-8 BOM, raw CR/LF inside a string are rejected.
5. A diagnostic's line is the offending token's line (for an unterminated block comment: the line where it opened; for undefined function / missing main: the end of the file).
6. The symbol dump is in table-slot order (deterministic), not definition order.
7. No guard pages in debug builds (they would need gaps between the regions).

## Not done in this component

The Stage-1 compiler `stage1_boot.vtra`, the Stage 2 compiler and the Stage 2 == Stage 3 hash gate belong to the next plans; `tests/stage0/stage1/` holds three Vetra-0 workloads (a lexer that lexes its own source, a symbol table with FNV-1a, an ELF-header writer) that Stage 0 compiles and runs correctly. Win64 PE32+ and macOS Mach-O output (plan M13/M14) are not implemented.
