# Primitive compiler: the x86-64 compiler for the primitive language level (Linux)

`primitive_x86_64` is a single-pass, no-AST, no-IR compiler for the `Vetra-0` language, written in x86-64 assembly (GNU `as`, Intel syntax). It reads one `.vtra` source and writes a static Linux ELF64 executable. It is the first link of the bootstrap chain (master spec `docs/vetra/vetra-asm-self-hosting-bootstrap.md`, sections 3 and 15; architecture `docs/vetra/vetra-bootstrap-arch-x86-64.md`; per-spec tables `docs/vetra/x86_64/`).

## Build and run

```sh
sh build.sh release [outdir]     # primitive_x86_64            (no debug flags)
sh build.sh debug   [outdir]     # primitive_x86_64-debug      (--dump-tokens --dump-symbols --dump-code --dump-source-len --write-source)
sh build.sh selftest [outdir]    # primitive_x86_64-selftest   (in-binary known-answer tests, prints "SELFTEST <n> failures")
primitive_x86_64 prog.vtra -o prog [--arena-mb N] [--eol-semicolons]      # N in 17..64, default 17
```

Needs only GNU `as` and `ld` (binutils >= 2.38). Exit status: 0 success, 1 diagnostic (`[ERR_BOOT_nnn] message (file:line)` on stderr), 2 usage error.

## Layout

`primitive_x86_64.asm` is one translation unit made of `src/*.inc` parts (`definitions` constants and the STATE state block; `entry` entry and arguments; `syscalls` raw syscalls; `diagnostics` diagnostics; `arena` the single 17 MiB mmap and region table; `strings`; `hash` FNV-1a; `lexer`; `symbols`; `emitter` byte emitters and fix-ups; `expressions`; `statements`; `declarations`; `intrinsics`; `elf_writer` runtime prelude, layout and ELF writer; `output`; `debug_dump` (reserved); `selftest`). `INTERFACES.md` is the module contract.

## Tests

`sh ../../../tests/platform/vdk/seed/run.sh` builds the three variants and runs 14 layers (base, lex, symtab, bytes, parse, codegen, disasm, end_to_end, arith, diag, limits, fuzz, determinism, selfhost). `FUZZ_ITER=20000 FUZZ_SEED=n` for the long campaign. Only POSIX sh, coreutils, binutils, awk, strace and setarch are used.

## Design decisions and deviations found while building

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

Deviations from the original design, found while building (each is covered by tests):
1. Call arguments are evaluated **left to right** and popped in reverse into `RDI..R9` (a one-pass compiler cannot reorder code it already emitted; the design said right to left). Only side effects between arguments are observable.
2. `//` and `%` on unsigned left operands use `div` with only the zero check; the signed floor block and both traps (zero divisor, `INT64_MIN // -1`) are as in the design.
3. The fix-up table (65,536 records at 17 MiB) holds one record for the `_start` call to `main` until `main` is finished, so 65,535 forward calls fit when the program has no string or `$buf` uses (each use also takes one record).
4. Lowercase `0x`/`0b` prefixes only; `_` only between digits; NUL, a UTF-8 BOM, raw CR/LF inside a string are rejected.
5. A diagnostic's line is the offending token's line (for an unterminated block comment: the line where it opened; for an undefined function: the line of its first call; for a missing `main`: the end of the file).
6. The symbol dump is in table-slot order (deterministic), not definition order.
7. No guard pages in debug builds (they would need gaps between the regions).

## Typing, scoping and limits (settled during review; each point has tests)

- **Types:** `int64 uint64 uint8 bool ptr void` and struct names (a struct-typed variable is a pointer). Integer literals have a flexible type that adopts the other operand's type (so `5 < big` with `big` uint64 is an unsigned compare); two literals stay a literal; a negative literal compared with a `uint8`/`uint64` operand compares unsigned, as in C. Comparison, `>&s`, `//` and `%` signedness follows the (effective) left type: signed only for `int64`. `ptr - ptr` is a signed `int64` distance; `ptr +/- int` is `ptr`.
- **Narrowing** happens when a value is stored into a `uint8` (low 8 bits) or `bool` (`!= 0`) variable, parameter, field or returned from such a function; intermediate expression results are not narrowed (`d + 100` with `d` uint8 = 200 is 300 inside the expression, 44 once stored). Unary `-` and `~` on `bool`/`uint8` give `int64`.
- **Scoping:** a `{ }` block opens a scope; names declared in it are invisible afterwards, sibling blocks may reuse a name; redeclaring a name that is still visible in the function is an error; slots are not reused. `name(args)` is always a call to the function `name` (a local of the same name does not shadow it).
- **Declarations may appear in any order:** a token-only pre-scan registers structs (mutually recursive by pointer), function signatures and `$buf` objects before code generation, so calls, struct types and buffers may be used before their definition. A lexical error anywhere in the file is therefore reported before an earlier grammar error (the pre-scan lexes the whole file first), and a declaration the pre-scan cannot read may surface as "function X is not defined" instead of the underlying error.
- **Void functions** (including `main`) return 0. A program's exit status is `main`'s return value & 0xFF.
- **Division:** `//` and `%` floor; a zero divisor and `INT64_MIN // -1` (and `INT64_MIN % -1`) end the program with `vetra: runtime trap (arithmetic)` and status 1.
- **Limits:** 16,384 live symbols at the default arena (`capacity/2`; the table is a power of two, so the ceiling is 32,768 live symbols at any `--arena-mb` >= 34); the symbol table is never truncated, so every local of every function counts; 6 call arguments / parameters; nesting depth (expressions, blocks, statements) is bounded and reported as `ERR_BOOT_002`; forward-call fix-ups 65,535 at 17 MiB; the function-name pool is a fixed 1 MiB.
- **Input:** the source is read to EOF; a FIFO with no writer therefore blocks like any compiler reading a pipe (use a regular file). The output file is `fchmod(0755)`-ed only when it is a regular file (devices such as `/dev/null` keep their mode), which is why `fstat` is in the allowed-syscall set of the release binary (`execve mmap openat read write close fstat fchmod exit_group`).
- **Budgets measured:** release `.text` 21.7 KiB (< 64 KiB), `.bss` 6.2 KiB (budget raised to 8 KiB), about 8,900 source lines including debug, selftest and test hooks.

## Branches, CI and releases

Work flows `dev` -> `main` -> `v0.0.0`, in that order only. CI, tests and the long fuzz campaign (`.github/workflows/primitive-ci.yml`, `primitive-fuzz.yml`) run on `main`; releases (`primitive-release.yml`) are cut from `v0.0.0`. Merging into `v0.0.0` publishes nothing by itself: to release, bump `VERSION` on `dev`, merge `dev` -> `main` -> `v0.0.0`, then either push the tag `primitive-v<version>` on a `v0.0.0` commit or run the release workflow manually on `v0.0.0`. The release carries a tarball (static binary, README, INTERFACES, LICENSE), the bare binary, `SHA256SUMS` and a build-provenance attestation.

## Not done in this component

The self-hosted compiler, the final compiler and the reproducibility hash gate belong to later components; `tests/platform/vdk/seed/selfhost/` holds three Vetra-0 workloads (a lexer that lexes its own source, a symbol table with FNV-1a, an ELF-header writer) that primitive compiles and runs correctly. Win64 PE32+ and macOS Mach-O output (planned for later) are not implemented.

## Instruction encoder (complete x86-64 instruction set for bootstrapping)

The seed carries a full, data-driven x86-64 instruction encoder, so that an assembler written in Vetra can be bootstrapped from it and the construct emitters need no hand-written byte sequences:

- `src/encoder.inc` is the small core (about 1,100 lines): legacy prefixes (lock, rep, repne, segment, address size, 66, mandatory F2/F3), REX (with forced REX for `spl bpl sil dil`), VEX (2-byte C5 and 3-byte C4), EVEX (R', V', masking, zeroing, broadcast, rounding and sae, disp8*N compression for every tuple class), opcode maps 0F, 0F38, 0F3A, ModRM, SIB (base/index/scale, VSIB, rip-relative, absolute, forced SIB for AMX tile loads), displacements and all immediate kinds (imm8/16/32/64, 16-or-32 by operand size, rel8/rel32, is4, enter).
- `src/encoder_tables.inc` is the instruction set: one 16-byte row per form, **generated** by `platform/vdk/tools/encoder_forms.awk` from `platform/vdk/tools/encoder_forms_{integer,x87,sse,avx,evex}.table` (`sh platform/vdk/tools/gen_encoder_tables.sh`); the same tables generate the test cases. The generated file is committed because building the seed needs only `as` and `ld`.
- `src/emitter_forms.inc` + `src/emitter_forms_data.inc` (generated from `tools/encoder_classes.table`): 93 construct emitter classes (`prim_ef_emit(EF_<name>)`): loads and stores of all widths (u8 i8 u16 i16 u32 i32 i64), integer to float and float to integer conversions, float32/float64 arithmetic, compare and conversion, 128/256/512-bit vector loads, stores and arithmetic, `lock xadd/cmpxchg/cmpxchg16b/inc/dec/add`, `xchg`, fences, `pause rdtsc rdtscp cpuid xgetbv syscall`, `popcnt lzcnt tzcnt bsf bsr bswap`, `rdrand rdseed aesenc pclmulqdq`.
- `src/encoder_driver.inc` (variant `sh build.sh enctest`): reads encoder cases on stdin and prints the bytes; `names` lists every form with its feature; `classes` emits every construct class. It exists only in this variant.

Coverage (counts computed from the tables; every mnemonic and form is listed in `docs/vetra/x86_64/7-encoder-coverage.md`): 4,915 forms, 1,731 mnemonics: base integer (arithmetic, logic, shifts, rotates, double shifts, bit tests, mul/div, cmov/set/jcc, string and I/O operations with rep, stack, call/ret, far transfers, system and privileged instructions, `syscall cpuid rdtsc rdtscp xgetbv xsetbv`, fences, `lock`, `xchg cmpxchg cmpxchg8b cmpxchg16b xadd`, `popcnt lzcnt tzcnt`, BMI1/BMI2, ADX, `movbe crc32`, `rdrand rdseed rdpid`, `fsgsbase`, `xsave` family, `prefetch*`, `clflush*`, segment, control and debug register moves, CET shadow stack, TSX, VMX, SVM, UINTR, WAITPKG, MOVDIR, 32-bit-only forms), x87 (131 forms), MMX, SSE, SSE2, SSE3, SSSE3, SSE4.1, SSE4.2, AES-NI, PCLMUL, SHA, GFNI (383), AVX, AVX2, FMA, F16C, VAES, mask registers, AMX tiles (737), AVX-512 F VL BW DQ CD VNNI BF16 VPOPCNTDQ BITALG (1,196), AVX-512 VBMI VBMI2 IFMA, AVX512-FP16 (maps 5 and 6), vector GFNI/VAES/VPCLMULQDQ, AVX-VNNI (INT8, INT16), AVX-IFMA, AVX-NE-CONVERT, SHA512, SM3, SM4 (306), XOP and FMA4 (139), APX: REX2 (D5, registers r16..r31 on every legacy form), promoted EVEX map 4 with new data destination, no-flags `{nf}`, `ccmp`/`ctest`, `push2`/`pop2`, `jmpabs` (619). The encoder mode field (`ob+11`: 0 64-bit, 1 32-bit, 2 16-bit) toggles operand-size prefixes, selects 16-bit ModRM addressing, rel16 and far pointers.

Verification: `tests/platform/vdk/seed/encoder/` holds 338,948 known answers computed with GNU as 2.46 + objdump (one instruction per case; register numbers 0..31, 32 memory shapes covering every ModRM/SIB/disp8/disp32/rip/absolute/VSIB case, masks, zeroing, broadcast, rounding, prefixes, immediates, 64/32/16-bit mode, REX2 registers, APX no-flags and conditions) plus the 93 classes, and a decode check; every one of the 4,915 forms is covered. Forms that GNU as would encode differently are tested through the alternate GNU spelling (flag `N` memory-only forms; `movabs` for moffs; `enter`; x87 reversed `st(i)` forms as GNU as assembles them: `fsub st(i),st` is `dc e8+i`; EVEX `vmovq` store `d6` compared by disassembly text because GNU as prefers `66 W1 7e`).

Also covered since the last revision: AVX10.1/10.2, AMX-FP8/TF32/MOVRS, VP2INTERSECT, 4FMAPS/4VNNIW, AVX512PF/ER, 3DNow/3DNow+, APX `cfcmov setzu imulzu pushp popp`, HRESET, PCONFIG, SGX leaves, PREFETCHI, RAO-INT, CMPccXADD, MSRLIST, WRMSRNS, LKGS, WAITPKG/MONITORX/MWAITX/CLZERO/RDPRU, SEV-SNP and FRED instructions, and VEX/EVEX/XOP forms in 32-bit mode. MPX is encoded from the Intel opcode map and checked by disassembly because neither GNU as nor llvm-mc can assemble it.

Not covered, with reason: AMX-TRANSPOSE and the pre-final AVX10.2 spellings (GNU as 2.46 rejects them; no second assembler on the host); the EVEX-promoted forms of `bsf bsr tzcnt lzcnt popcnt movbe crc32 adcx adox` (their REX2 forms are encoded); vector (VEX/EVEX/XOP) encodings in 16-bit mode (illegal); x87/SSE forms in 16/32-bit mode are encoded by the same legacy rows but only the integer rows are tested in those modes; the parser is unchanged (the six intrinsics and the Vetra-0 language emit the same bytes as before): the construct classes are the building blocks for the self-hosted compiler.
