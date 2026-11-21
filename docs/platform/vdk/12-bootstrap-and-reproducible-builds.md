# VDK: BOOTSTRAP, SELF-HOSTING & REPRODUCIBLE BUILDS (PRIMITIVE COMPILER, BOOTSTRAP COMPILER LEVELS 0 TO 1C, THE CHAIN, GATES, TRUST)

- **NOTE**: This file documents the bootstrap and reproducibility story of the VDK: why the toolchain is built from a small assembly seed, what the implemented chain is (primitive compiler, bootstrap compiler, three generations, gate programs), what the language levels are, how the chain is verified, how it relates to the six-step design of the bootstrap document, how determinism is enforced and tested, the trust analysis, and the interpreter track as an independent implementation. The normative design documents are [`../../vetra/vetra-asm-self-hosting-bootstrap.md`](../../vetra/vetra-asm-self-hosting-bootstrap.md) ("the bootstrap document"), [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 11, the x86-64 architecture document and [`../../vetra/targets.md`](../../vetra/targets.md) (read-only). The implementation is `vetra/platform/vdk/` and `vetra/platform/vvm/interpreter/`. This file is a **product view** and does not restate the architecture or the seed specification.
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/` and tested; **DOCUMENTED** = specified in the bootstrap or compilation documents, not built; **PLATFORM** = defined by this set; **PENDING CONVENTION (R6-VDK-nn)** = see [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9. Each statement about the implementation was checked against the sources, not only the READMEs; where they disagree the source evidence is used and the disagreement is listed (Section 14).
- **NOTE (no host language)**: the lineage contains no C, Rust, Python or LLVM seed. The only tools in the build path are GNU `as` and `ld` (to build the primitive compiler from its assembly), `sh`, coreutils and `awk`; `sha256sum`, `objdump`, `readelf`, `strace` and `setarch` appear only as **observers** in tests.
- **NOTE (JDK mapping)**: the JDK is built by a previous JDK ("boot JDK") and `javac` is written in Java. Vetra instead roots trust in a few thousand lines of auditable assembly and requires a byte-identical fixed point.

## Table of Contents

1. [Why a Bootstrap Chain](#1-why-a-bootstrap-chain)
2. [The Designed Six-Step Pipeline](#2-the-designed-six-step-pipeline)
3. [The Implemented Chain](#3-the-implemented-chain)
4. [The Primitive Compiler](#4-the-primitive-compiler)
5. [The Bootstrap Compiler](#5-the-bootstrap-compiler)
6. [The Language Ladder](#6-the-language-ladder)
7. [The Gate Programs and `build_chain.sh`](#7-the-gate-programs-and-build_chainsh)
8. [Reproducibility Rules](#8-reproducibility-rules)
9. [Mapping the Design to the Implementation](#9-mapping-the-design-to-the-implementation)
10. [Trust Analysis, DDC and the `hex0` Anchor](#10-trust-analysis-ddc-and-the-hex0-anchor)
11. [The Interpreter Track](#11-the-interpreter-track)
12. [Bootstrap Diagnostics: `ERR_BOOT_*`](#12-bootstrap-diagnostics-err_boot_)
13. [`vetra bootstrap`](#13-vetra-bootstrap)
14. [Source Conflicts Found](#14-source-conflicts-found)
15. [Testing the Chain](#15-testing-the-chain)
16. [Branch Flow, CI and Releases of the Bootstrap Components](#16-branch-flow-ci-and-releases-of-the-bootstrap-components)
17. [Pending Conventions](#17-pending-conventions)
18. [Cross-Links](#18-cross-links)

---

# 1. Why a Bootstrap Chain

A self-hosting compiler needs a first compiler that is not itself. The choices of the other toolchains (GCC: a host C++ compiler; Rust: a previous release binary; OCaml: a checked-in bytecode seed; Go: a previous release; Zig: a checked-in WebAssembly blob; Guix and `live-bootstrap`: a few-hundred-byte `hex0`) are compared in the bootstrap document Section 18.1. Vetra's decisions (Section 18.3 there):

| Decision | Choice |
| :--- | :--- |
| seed language | hand-written assembly (x86-64, AArch64), auditable, no compiler in the trust path |
| seed semantics | `Vetra-0`: 64-bit words, no heap, no floats, no generics |
| first self-host | a compiler written in `Vetra-0`, compiled by the seed |
| fixed point | per architecture `sha256(stage2) == sha256(stage3)` |
| independent check | diverse double-compiling (DDC) against the seed lineage rebuilt on another host with two assemblers |
| seed binaries in the repository | forbidden; previous `vetrac` binaries are caches verified against the source lineage |

---

# 2. The Designed Six-Step Pipeline

| Step | Content | Product |
| :-: | :--- | :--- |
| 1 | define `Vetra-0` (Language-0) | the seed language |
| 2 | write the Stage-0 host compiler in assembly (`primitive_x86_64.asm`, `primitive_aarch64.s`) | `Vetra-0` to native ELF64, PE32+, Mach-O |
| 3 | write the Stage-1 bootstrap compiler in `Vetra-0` (`compiler.vtra`) | the compiler with Phase-0, lexer, AST, `$stmac`, anti-dunder, VIR, back ends |
| 4 | compile it with Stage 0 | `stage1_vetrac` |
| 5 | write the final compiler in full Vetra (`compiler/`, `engines/`, `std/`, `non_std/`) | source |
| 6 | self-hosting test: `stage1_vetrac` builds the final compiler to `stage2_vetrac`, which builds it again to `stage3_vetrac`; pass iff the SHA-256 are equal on **both** x86-64 and AArch64, including the cross round trip | retire the assembly host |

The bootstrap document states: once the check passes on both architectures "Vetra is 100% self-hosting", the Stage-0 binaries are retired from active build dependencies, and "future releases bootstrap directly from the previous verified `vetrac` binary" (Section 6.2). The commands are `vetra bootstrap [--stage=0|1|2|3] [--verify-sha256] [--cross-arch=x86_64,aarch64] [--attest=<out.seal>] [--keep-stages] [--seed-dir=<dir>]`, exit `7` on mismatch.

`Vetra-0` constructs (bootstrap document Section 2.1): types `int64 uint64 uint8 bool ptr void`; POD `$struct` with one 8-byte slot per field; `$buf[uint8:N]` file-scope byte arrays; `$var` and `<-` assignment; `$fn:"name"(...) -> T` with at most six register arguments; `$if/$else`, `$while`, `$break`, `$continue`; operators `+ - * // % & | ^ ~ <&s >&s == != < <= > >= && || !`; memory intrinsics `load_u8`, `store_u8`, `load_i64`, `store_i64`, `addr_of`; the six raw I/O intrinsics `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit`. Forbidden (`ERR_BOOT_001`): `$cls`, `$trait`, `$stmac`, `$routine*`, `$pl`, generics, closures, exceptions, `$vmem` tiering, `$async`, floats, strings as a type, casts, Phase-0 dunders. These are documented as **PENDING CONVENTION R2-I2-01** (seed intrinsics defined only in the bootstrap document) and **R2-I2-02** (integer `/` not accepted; use `//`).

---

# 3. The Implemented Chain

```text
primitive_x86_64 (assembly, GNU as + ld)
      |  compiles
      v
compiler.vtra (committed amalgam of part files, written in Vetra-0 plus language levels)
      |  first generation  (built by the primitive compiler)
      v
first_generation  --compiles the same unit-->  second_generation  --compiles it again-->  third_generation
                                      all three must be byte identical
```

| # | Step of `build_chain.sh` | Result |
| :-: | :--- | :--- |
| 1 | primitive compiler built by `primitive/build.sh` (needs only GNU `as` and `ld`) | `primitive_x86_64` |
| 2 | gate programs built by the primitive compiler **only** | `sha256sum`, `compare_files`, `verify_reproducibility` |
| 3 | committed unit equals the parts (`tools/amalgam.sh --check`) | `unit/compiler.vtra` is current |
| 4 | first generation: the primitive compiler builds the unit | `first_generation` |
| 5 | second generation: the first generation builds the unit | `second_generation` |
| 6 | third generation: the second generation builds the unit | `third_generation` |
| 7 | verification: SHA-256 of all three, byte comparison of (first, second) and (second, third) by the gate programs | exit `0`, or `7` on a mismatch |

Exit statuses of `build_chain.sh`: `0` verified; `7` reproducibility mismatch (the generations differ); `2` usage error; `1` any other failure. Options: `--out DIR` (keep products; default a private temporary directory removed on exit), `--arena-mb N` (17 to 64, default 24, given to every compiler of the chain), `--keep`, `--verify-only FIRST SECOND THIRD` (skip the bootstrap builds; build the primitive compiler and the gate programs, then verify three given executables; this is how the tests check that a tampered copy is detected).

Properties proved by the chain: the bootstrap compiler can compile itself; compiling it with itself is a fixed point at generation two; the primitive compiler and the bootstrap compiler agree on the bytes (the differential layer, Section 15).

---

# 4. The Primitive Compiler

Source: `vetra/platform/vdk/seed/` (`primitive_x86_64.asm` as one unit of `.include` parts `src/*.inc`; `INTERFACES.md`, `README.md`, `VERSION` `0.1.0`, `build.sh`). It is a single-pass, no-AST, no-IR compiler for `Vetra-0`: one `.vtra` in, one static Linux ELF64 executable out.

## 4.1 Command line

```text
sh build.sh release|debug|selftest [outdir]
primitive_x86_64 prog.vtra -o prog [--arena-mb N] [--eol-semicolons]       # N in 17..64, default 17
```

Variants: release (no debug flags), debug (`--dump-tokens --dump-symbols --dump-code --dump-source-len --write-source`), selftest (in-binary known-answer tests printing `SELFTEST <n> failures`). Exit `0` success, `1` diagnostic `[ERR_BOOT_nnn] message (file:line)`, `2` usage. The allowed system calls of the release binary: `execve mmap openat read write close fstat fchmod exit_group`.

## 4.2 Parts

`definitions` (constants and the state block), `entry`, `syscalls`, `diagnostics`, `arena` (the single 17 MiB mmap and region table), `strings`, `hash` (FNV-1a), `lexer`, `symbols`, `emitter` (byte emitters and fix-ups), `expressions`, `statements`, `declarations`, `intrinsics`, `elf_writer` (runtime prelude, layout, ELF writer), `output`, `debug_dump`, `selftest`.

## 4.3 Decisions and typing (README summary)

| Topic | Rule |
| :--- | :--- |
| entry | `$fn:"main"(int64 argc, ptr argv) -> int64`; the exit status is `main`'s return value, low 8 bits |
| statements | explicit `;` by default; `--eol-semicolons` enables the conventions' end-of-line rule |
| symbols | keyed by `FNV-1a64(name) ^ (scope * golden)`, never deleted; the table holds at most `capacity/2` symbols (16,384 live symbols at the default arena) |
| types | `int64 uint64 uint8 bool ptr void` and struct names (a struct-typed variable is a pointer); literals have a flexible type that adopts the other operand's type |
| narrowing | at stores into `uint8` (low 8 bits) or `bool` (`!= 0`), never at intermediate results |
| arithmetic | wraps (two's complement); `//` and `%` floor and trap on zero divisor and `INT64_MIN // -1` (`vetra: runtime trap (arithmetic)`, status 1) |
| declarations | any order (a token-only pre-scan registers structs, signatures and buffers first) |
| limits | 6 call arguments, forward-call fix-ups 65,535 at 17 MiB, function-name pool 1 MiB, nesting bounded (`ERR_BOOT_002`) |
| budgets measured | release `.text` 21.7 KiB (under 64 KiB), `.bss` 6.2 KiB, about 8,900 source lines including debug, selftest and test hooks |
| output file | created only after the whole compile succeeded; `fchmod(0755)` only when it is a regular file |
| ELF | static, 176-byte header including program headers, 93-byte runtime prelude, second `PT_LOAD` for `.bss` always present |

The primitive compiler is **frozen except for bug fixes**; a fix needs a test that fails first and changes the language and layout documents, the tables and the replacement together (contract Section 7). Win64 PE32+ and macOS Mach-O output are planned and not implemented.

## 4.4 Specification documents

`platform/vdk/compiler/spec/primitive_language.md` (the accepted language, typing, limits and diagnostics, with 13 quirks), `primitive_code_layout.md` (the output bytes), `primitive_messages.table` and `primitive_templates.table` (generated by the extraction tools from the compiler). `spec/bootstrap_compiler_contract.md` states what the replacement must reproduce: same acceptance, same bytes, same exit status, one-line diagnostics with the same tag, line and text, no output file on failure, determinism, and six waivers (output mode W1, capacity messages W2, symbol dump order W3, error races W4, arena option W5, input source W6).

---

# 5. The Bootstrap Compiler

Source: `vetra/platform/vdk/compiler/parts/` (68 lines of `order.txt` entries including comments; parts listed in file 3, Section 12), the committed unit `vetra/platform/vdk/compiler/unit/compiler.vtra` and `src/verify_reproducibility.vtra`. It is a compiler for the primitive language level written **in that same level** (so the primitive compiler can build it) and extended by language levels.

## 5.1 Why part files

The primitive compiler reads exactly one source file and has no import mechanism. The compiler is therefore written as small part files in dependency order, and `tools/amalgam.sh` joins them into the one generated unit (`../compiler.vtra`), which is committed and never edited by hand; `amalgam.sh --check` proves it equals the parts. Constants (the primitive level has no constant declarations) are substituted textually from `constants.tbl` by `subst_consts.awk`, which rejects unknown constant-like words and skips strings and comments.

## 5.2 Part conventions

Every part starts with a header: `# PART <name>`, `# LEVEL L0..L3` (optional), `# OWNER <id>` (optional), `# REQUIRES <part>,...` or `none`, `# PROVIDES <prefix>_*,...`. Rules checked by `lint_names.sh` and `amalgam.sh`: module-prefixed names; one-word lowercase locals; constants ALL-CAPS from `constants.tbl`; at most 6 parameters and 60-character identifiers; no function above 120 lines; state in `$buf` blocks of 8-byte slots reached through accessors; no numbers or ordinals in names. The symbol budget printed by `amalgam.sh` is 3,110 of 32,768 for the compiler with both rungs 1a and 1b (the ceiling is 16,384 live symbols at the default arena and 32,768 from `--arena-mb 34`); the tests build with `--arena-mb 24`.

## 5.3 Command line

```text
bootstrap_compiler <source> -o <output> [--arena-mb N] [--eol-semicolons] [--dump-tokens] [--dump-code] [--no-emit]
                   [--lang N] [--feat F1.01,...|NAME,...] [--root name=dir]
```

`--dump-tokens` and `--dump-code` print what the primitive debug build prints; `--no-emit` checks without writing the output. The three options `--lang`, `--feat`, `--root` are development options that are **not part of the usage text**. Exit `0`, `1`, `2` as the primitive compiler. Region sizes are the compiler's own (waiver W2).

## 5.4 Generated parts and tools

| Tool | Generates |
| :--- | :--- |
| `gen_messages.sh` | `messages.vtra` and the message constants of `constants.tbl` from the primitive message table and `messages_extra.table` |
| `generate_templates.sh` | `templates.vtra`, `template_extensions.vtra`, `memory_templates.vtra`, `aggregate_templates.vtra` from the byte tables, after verifying each row |
| `extract_messages.sh`, `extract_templates.sh` | the tables themselves, from the primitive compiler |
| `amalgam.sh` | the committed unit |
| `lint_names.sh` | naming laws |
| `decls.awk`, `amalgam_check.awk` | shared helpers |

All tools have `--check` modes (regenerate, compare, fail on drift). The tool tests are `tests/platform/vdk/compiler/tools`.

---

# 6. The Language Ladder

(Specification: `docs/.vetra/platform/vdk/compiler/spec/language_ladder.md`, `level_one_{a,b,c}_*.md`, `level_two_*.md`, `ladder_owner_decisions*.md`.) A level is a **syntactic superset** of the level below; level 0 never changes (byte-identical output, exit status, diagnostics); a level is delivered in rungs; a feature ships with a specification paragraph, a lowering to the back end templates, conformance cases and an independent oracle.

| Level | Features | Pinned spellings (examples) | State |
| :--- | :--- | :--- | :--- |
| 0 | primitive language | | built, frozen |
| 1a | `F1.01`..`F1.12`: level pragma, `$import`, constants, sized integers, casts, literals, assignment operators, inference, loops, switch, many parameters, traps | `$lang: 1;`, `$import: ./dir/name;`, `$const: T NAME <- cexpr;`, `e as T`, `$var: x <- e;`, `$loop {}`, `$for (i in a..b)`, `$switch (e) { $case 1, 2..5: {} else: {} }`, `$panic(msg);` | implemented |
| 1b | `F1.20`..`F1.26`: `pointers buffers arrays slices strings sizeof foreach` | `&T`, `&[T]`, `Arr[T:N]`, `str`, `a[lo:hi]`, `$slice(p, n)`, `$sizeof(T)`; trap text `vetra: runtime trap (bounds)` | implemented |
| 1c | `F1.30`..`F1.34`: `structvalues aggregateliterals staticdata functionpointers enumerations` | struct literals `S { f: e }`, `$static: T name <- c;`, `$fn(T, ...) -> R`, `&name`, `$enum: Name : T { A, B = 5 }` | implemented (Section 14, C-11) |
| 2 | `F2.01`..`F2.07`: payload enums, constructors, matches, exhaustiveness, preludes, methods, overloads | `$match`, UFCS | contract and corpus skeleton; parts are placeholders |
| 3 | generics, `Option`, `Result`, `?` | | later |

Selection: `--lang N` (0 to `LV_MAX`, which is `2`) or the pragma `$lang: N;` as the first statement of the root unit; the effective level is the pragma if present, else `--lang`, else 0; a pragma above `--lang` or above `LV_MAX` is `ERR_BOOT_001` (`lang.exceeds`, `lang.unavailable`); `--feat` restricts features during development; every imported unit is compiled at the root's level.

Deliberate differences from level 0 (the only ones): names `int8 int16 int32 uint16 uint32 usize isize` become reserved type names; `as` and `in` become keywords; the `$`-lexemes of the levels become keywords; `'`, `+=`, `..` become tokens. Level 1c adds the one semantic change: **structs become values** (`structvalues`, `F1.30`), with a way to keep level-1 programs written for the pointer meaning compiling by disabling the feature (owner decision `OC-01`).

Level-1c value model: by-value structs and arrays with natural layout (declaration order, size rounded to alignment), aggregates passed as the address of a private copy and returned through a hidden first argument. Decisions are rows `OC-01`..`OC-33` of `ladder_owner_decisions_c.md`, each naming a default, an alternative and a source conflict.

Libraries written at the levels (`platform/vdk/lib/`): `mem`, `str`, `hash`, `fmt`, `diag` (memory, strings, hashes, formatting, diagnostics).

---

# 7. The Gate Programs and `build_chain.sh`

| Program | Role | Built from |
| :--- | :--- | :--- |
| `sha256sum` | SHA-256 of files | `sha256.vtra` + `gate_common.vtra` + `sha256sum.vtra` |
| `compare_files` | byte comparison with first-difference report | `gate_common.vtra` + `compare_files.vtra` |
| `verify_reproducibility` | compares two executables by SHA-256, prints both digests; `PASS identical` (exit 0) or `FAIL [ERR_BOOT_012] executables differ (first differing byte <offset>)` (exit 7); exit 2 on a usage error or an unreadable file | `sha256.vtra` + `gate_common.vtra` + `../src/verify_reproducibility.vtra` |

`gate/build_gate.sh <primitive-compiler> <outdir> [program ...]` concatenates the parts (Vetra-0 has no import; declarations may appear in any order) and compiles each with the primitive compiler **only**: "nothing here depends on any later compiler of the chain". This is the DDC-style property in miniature: the verifier is compiled by the oldest, smallest compiler, not by the compiler under test.

---

# 8. Reproducibility Rules

## 8.1 Rules of the seed (bootstrap document Section 15.4)

| # | Rule |
| :-: | :--- |
| 1 | no uninitialized reads: the arena regions are zero-filled by the kernel |
| 2 | the hash function is fixed (no per-process seed); probe order deterministic; symbols emitted in definition order |
| 3 | no timestamps, pids, paths or environment access: Stage 0 reads only the source and output arguments and options |
| 4 | output creation sets the mode explicitly, so the file mode does not depend on `umask` (waiver W1 allows the bootstrap compiler to use the creation mask) |
| 5 | the generated binary embeds no address of the compiler's own arena |

## 8.2 Rules of the ladder (language_ladder.md Section 4)

Output bytes and diagnostics are a **pure function** of the source bytes of all units, the options and the `--root` map, never of paths other than as spelled, directory listing order, time or environment. Ordinary expressions are never folded (`lad.nofold`), so level-0 twins of level-1 programs have identical bytes. The first error ends the run (`lad.single`).

## 8.3 The wider contract of the full compiler (documented)

Sorted inputs, hash-derived identities, no timestamps, `--deterministic`, `--remap-path-prefix`, `SOURCE_DATE_EPOCH`, no `--mcpu=native`, `codegen-units = 1` (file 3, Section 10; file 5, Section 8). `vetra build` guarantees "identical `pkg.lock`, sources, `--profile`, `--target`, `--mcpu` and toolchain version give bit-identical output" (CLI document Section 6.5).

## 8.4 What the chain does not prove

| Not proved | Why |
| :--- | :--- |
| the fixed point for the final compiler | the final compiler does not exist; the chain covers the bootstrap compiler only |
| cross-architecture parity | only x86-64 exists |
| absence of a trusting-trust attack | DDC needs an independent second implementation of the seed |
| equality across hosts | the chain is checked on one host class (Linux x86-64) |

## 8.5 VBF Output and Sealing in the Determinism Gate (DESIGN)

Once the compiler can write VBF (file 3 Section 5.4), the reproducibility gate gains a second artifact class next to the object and executable bytes. All rows are DESIGN; the VBF format and the seal container are specified in [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) and [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 9.

| Gate item | Rule |
| :--- | :--- |
| Stage 2 versus Stage 3 emit identical VBF | for the same source, flags and `--remap-path-prefix`, the VBF module written by the Stage 2 compiler and by the Stage 3 compiler must be byte identical; this is checked on the module bytes and on `core_hash` and `full_hash` (a cheap, host-independent comparison); with section compression the stored bytes are also identical because the VLZ reference encoder fixes them (no pinned third-party encoder is needed, [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) Section 5); the `core_hash` includes the import closure, so equal hashes also mean equal dependencies |
| `core_hash` as an attestation input | `vetra bootstrap --attest` includes the `core_hash` of the emitted VBF module of the shipped compiler's own test programs in the sorted list of input hashes; a mismatch is reported as the Stage mismatch `ERR_BOOT_012` (exit `7`); this input is a **proposal** of the VDK set |
| VBF lowering reproducibility | `vetra vbf lower --verify-reproducible` lowers twice (in different thread orders) and requires byte-identical output; given identical lowering build id, pass bit vector and library set, repeated lowering on the same target is byte identical ([`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md) Section 8); `--mcpu native` is forbidden with `--deterministic` |
| sealing is outside the fixed point | the bootstrap stages run with **all seal scopes off**; sealing is never part of the bootstrap fixed point ([`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 10) |
| deterministic sealing flags | a sealed container is not byte-reproducible across runs (fresh nonces and content key) unless `--seal-deterministic` is given (with `--deterministic` for the build); the reproducibility check compares **plaintext** hashes (`pt_sha256`, `core_hash`), never ciphertext, and `ERR_CLI_NONDETERMINISTIC_BUILD` (`E9243`, exit `7`) applies to the plaintext comparison only; `--seal-deterministic` is for tests and release checks, and its nonce derivation is the one of the seal set |
| recovery sections | a DCVBF module carries a random `rec_id`, random nonce prefixes and an encrypted payload, so it is **not** byte-reproducible as specified; reproducibility is checked on `plain_core_hash` (the stable identity of the code in both forms) and on the plaintexts; deterministic derivation of `rec_id`, the recovery key and the nonces under `--deterministic` is not specified (**PENDING CONVENTION R6-VDK-21**) |

---

# 9. Mapping the Design to the Implementation

| Design (bootstrap document) | Implementation |
| :--- | :--- |
| Stage 0 (assembly host compiler, `Vetra-0`) | `primitive_x86_64` (AArch64 seed specified, not built) |
| Stage 1 (bootstrap compiler in `Vetra-0`, "implements full Phase-0, lexer, AST, `$stmac`, anti-dunder, VIR, x86-64 and AArch64 back ends") | `bootstrap_compiler`: lexer, parser, types, templates for x86-64 level-0 to 1c; **no** VIR, no `$stmac`, no AArch64 back end, no Phase-0 engine |
| `stage1_vetrac` | `first_generation` |
| Final compiler in full Vetra | not started: `vetra/compiler/` does not exist |
| `stage2_vetrac`, `stage3_vetrac` built from the final compiler | `second_generation`, `third_generation` built from the **bootstrap compiler's own unit** |
| `sha256(stage2) == sha256(stage3)` on both ISAs | the same check on x86-64 only, over the bootstrap compiler |
| `vetra bootstrap --stage=N --verify-sha256 --cross-arch --attest` | `sh build_chain.sh`; no seal |
| attestation seal (`ERR_BOOT_016`) | not implemented |
| DDC | not implemented (design only) |
| `rehost_compiler.vtra` (Step 5) | not present (`platform/vdk/compiler/unit` holds `compiler.vtra`, `verify_reproducibility.vtra`, `compiler/`) |

The bootstrap compiler is, in the design's vocabulary, the **Stage 1** compiler grown through language levels so that it can compile ever larger parts of the final compiler and the standard library: plan 2 defines the ladder, plan 7 the library modules written on it (file 13). The **rehost** step (build the full compiler with the bootstrap compiler) is gated on the ladder reaching the rungs listed in plan 7 Section 4.1.

---

# 10. Trust Analysis, DDC and the `hex0` Anchor

| Topic | Rule (bootstrap document Sections 18, 19; compilation engine Section 11.4) |
| :--- | :--- |
| trust root | hand-written assembly; optionally anchored one level lower by an annotated `hex0` listing of each seed (`stage0_<arch>.hex0`), proved equal to the assembled bytes in CI |
| seed size budget | about 2,000 instructions per ISA; CI fails above 3,000 (the implemented x86-64 seed: about 8,900 source lines including debug, selftest and hooks; release `.text` 21.7 KiB) |
| DDC | `cT` (an independently built trusted compiler: the seed lineage rebuilt on another host or architecture family with two independent assemblers, or an independently written second Vetra implementation) compiles the source `S` to `X1`; `X1` compiles `S` to `X2`; `X2` must equal the shipped Stage 2 `cA` bit for bit; `--attest` seals the digests of `cA`, `X1`, `X2` and the cross-architecture comparison (`ERR_BOOT_016` if missing) |
| observers | `nasm`, `as`, `objdump`, `readelf`, `ndisasm`, `qemu-aarch64`, Intel SDE, `wine`, `sha256sum` read bytes and report; their output never feeds back into the lineage |
| verification procedures | assembler agreement (`nasm -f bin` and GNU `as` render identical bytes), disassembly sanity, format conformance (`readelf`, kernel `execve`, `wine`), emulation of unavailable ISAs, determinism (build twice with different cwd, time, ASLR, environment), fixed point on both ISAs plus cross round trip, DDC |

Implemented evidence: the repository's tests use GNU `as` to assemble each byte-template row and `objdump` to decode it (the template tables are checked this way), and the chain's determinism layer runs the compilers under changed directory, umask, environment (`env -i`), `setarch -R` and arena size and requires identical bytes.

---

# 11. The Interpreter Track

`vetra/platform/vvm/interpreter` is a **second, independent implementation** of the platform's execution of Vetra-0 programs, and is part of the bootstrap story in three ways:

| Role | Detail |
| :--- | :--- |
| independent oracle | a Vetra-0 program compiled by the primitive compiler (native ELF) and the same program compiled by the bytecode generator and run on the VM must give identical exit status and output; layers `differential` and `random_programs` compare 3,200 generated programs and 1,200 mutants |
| metacircular check | the VM runs `selfhost`-class programs (a lexer that lexes its own source, a symbol table with FNV-1a, an ELF-header writer) and the front end the generator uses is the bootstrap compiler's own |
| portable seed | an image is architecture-neutral; the VM could run the bootstrap compiler on a host for which no assembly seed exists (an idea of plan 6, not built) |

Components (file 3, Section 7; VVM set): container reader and writer (`container.vtra`), verifier (13 checks, 149 reject cases), integer-profile machine (`machine_*.vtra` with a generated decision-tree dispatch because the primitive level has neither `switch` nor function pointers), disassembler, assembler (awk), monitor, bytecode compiler. Build: `sh build.sh [outdir]` regenerates the tables, amalgamates the parts with the **same** `platform/vdk/tools/amalgam.sh`, appends `unit/entry.vtra` and compiles with the primitive compiler (`--arena-mb 48`); `--check` verifies everything generated is current. The VVM set's conformance file lists the VM layers.

---

# 12. Bootstrap Diagnostics: `ERR_BOOT_*`

Tool-level string tags printed as `[ERR_BOOT_nnn] message (file:line)`; "no numeric registry band is allocated". Numbers 003, 005, 007, 009, 011, 013, 015 are reserved and never reused. The bootstrap compilers and the primitive compiler use only the tags `001`, `002`, `004`, `006`.

| Tag | Step | Condition | Used by the implementation |
| :--- | :--- | :--- | :-: |
| `ERR_BOOT_001` | 1, 2 | unsupported Language-1 construct, dunder, or a level violation inside a lower level | yes |
| `ERR_BOOT_002` | 2 | arena or capacity exhaustion (source above 4 MiB, code above 8 MiB in the design; budgets of the implementation differ, waiver W2); nesting too deep; bytecode table full | yes |
| `ERR_BOOT_004` | 2 | unresolved forward symbol or branch offset overflow | yes |
| `ERR_BOOT_006` | 2 | unsupported host OS or ABI target; host I/O failure | yes |
| `ERR_BOOT_008` | 4 | `compiler.vtra` compilation failed or produced a non-executable Stage 1 | no |
| `ERR_BOOT_010` | 5 | Stage 1 failed to lower Language-1 in `compiler/` | no |
| `ERR_BOOT_012` | 6 | `sha256(stage2) != sha256(stage3)` (printed by `verify_reproducibility`); CLI exit `7`; registry-coded companion `ERR_CLI_BOOTSTRAP_STAGE_MISMATCH` (`E9242`) | yes (gate) |
| `ERR_BOOT_014` | 6 | cross-architecture parity mismatch | no |
| `ERR_BOOT_016` | 6 | missing or corrupted attestation seal | no |

Related: `ERR_CLI_NONDETERMINISTIC_BUILD` (`E9243`, exit `7`), `ERR_MK_027`, `E9301` (Stage 0 on an offload target), `E9302` (Apple Silicon page alignment).

---

# 13. `vetra bootstrap`

| Flag | Meaning (CLI document Section 3.5) |
| :--- | :--- |
| `--workspace ./vetra/registrar.pkg.yml` | the workspace to bootstrap |
| `--stage=0\|1\|2\|3` | re-run only stage N of the pipeline |
| `--verify-sha256` | compare `sha256(stage2_vetrac)` with `sha256(stage3_vetrac)`; mismatch exit `7` |
| `--cross-arch=x86_64,aarch64` | additionally require both architectures' digests to agree |
| `--keep-stages` | keep intermediate compilers |
| `--attest=<out.seal>` | write the attestation seal |
| `--seed-dir=<dir>` | seed location |

The profile `$bootstrap` fixes `$opt: 2`, `$deterministic_sha256: true`, `$stages: [0, 1, 2, 3]` (scaffolding manifest) and in the packaging view `opt_level: 2, panic: "abort", lto: "off", codegen_units: 1, deterministic: true`. Resource limits: `vetra build --profile=$bootstrap` is restricted to the Stage-0/Stage-1 arena budget (`ERR_BOOT_002`). `--mcpu=native` is forbidden. The bootstrap state machines of the documents (`$BootstrapStageFSM`, `$AsyncBootstrapStageFSM`, `$MultiArchBootstrapFSM`) are DOCUMENTED designs; the implementation is a shell script. Command status: DOCUMENTED; the nearest executable is `sh vetra/platform/vdk/compiler/build_chain.sh`.

---

# 14. Source Conflicts Found

| Id | Conflict | Evidence | Treatment |
| :-: | :--- | :--- | :--- |
| C-10 | the design describes a chain over the **final compiler**; the implementation chains the **bootstrap compiler** | bootstrap document Section 6.1; `build_chain.sh` | Section 9 mapping |
| C-11 | level 1c: `platform/vdk/compiler/README.md` says "levels 0, 1a and 1b are implemented and tested; the next rung (aggregates) is not started" and `language_ladder.md` says 1c "later"; but `order.txt` contains the `aggregate_*` parts with 3,000 lines of code, the layers `ladder_aggregate_front` (154 cases), `aggregate_types` and `aggregate_stress` exist, `LADDER_INTERFACES_C.md` and `level_one_c_*.md` are written, plan 7 says "1a, 1b, 1c done", and `tests/tools/rungs.table` says `1c\|available` | those files | this set reports 1c as implemented per source evidence and flags the lagging documents (documents are not edited) |
| C-12 | `LV_MAX` is `2` while level 2 has only placeholder parts | `constants.tbl`, `sum_*` parts | reported |
| C-13 | the primitive README says `ERR_BOOT_nnn` exit statuses 0, 1, 2; the gate program exits `7` for a mismatch, matching the CLI `7` | primitive README, `verify_reproducibility.vtra` | no conflict, both quoted |
| C-14 | the bootstrap document's seed budget (about 2,000 instructions) versus the implemented source size | Section 10 | design budget, not enforced by CI yet |
| C-15 | the bootstrap document lists `rehost_compiler.vtra` as Step 5 and the scaffolding shows it under `platform/vdk/compiler/unit` | scaffolding Section 2 | not present |
| C-16 | the primitive compiler's windows and macOS flavours are specified but not built | primitive README | Section 4 |
| C-17 | the scaffolding says `primitive_aarch64.s` is part of the tree; it is not present | `ls vetra/platform/vdk/seed` | not built |

---

# 15. Testing the Chain

| Suite | Layers | What it proves |
| :--- | :--- | :--- |
| `tests/platform/vdk/seed` | `base lex symtab bytes parse codegen disasm end_to_end arith diag limits fuzz determinism selfhost scale` | the seed compiler's behaviour, bytes and limits; 29 determinism scenarios; three self-hosting workloads |
| `tests/platform/vdk/compiler` | `backend chain core differential driver frontend gate lexical tools` and the ladder layers `ladder_levels ladder_memory_front ladder_options ladder_types memory_types ladder_aggregate_front aggregate_types aggregate_stress` | contract conformance against the primitive compiler byte for byte; the three-generation chain; the gate programs including a tampered copy; the conformance corpus of the levels (`ladder_levels/FORMAT.md`, categories such as `pointer_types buffers arrays slices strings bounds_checks sizeof_alignof foreach library_memory library_strings library_hashes byte_templates_memory level_one_a_unchanged memory_interactions`) |
| `tests/platform/vvm/interpreter` | the layers of the VVM conformance file | the independent second implementation |
| `tests/tools` | doc and layout tooling | the repository rules |

Protocol: each runner builds the primitive compiler (release, debug, selftest) into a private temporary directory unless `PRIMITIVE`, `PRIMITIVE_DEBUG`, `PRIMITIVE_SELFTEST` are preset, exports them and a private `TMPDIR`, runs each layer's `run.sh`, prints one summary line, exits `0` only if every layer exited `0` and at least one ran. Long campaigns: `FUZZ_ITER=20000 FUZZ_SEED=n`. Only POSIX `sh`, coreutils, binutils, `awk`, `strace` and `setarch` are used.

---

# 16. Branch Flow, CI and Releases of the Bootstrap Components

Work flows `dev` to `main` to `v0.0.0`, in that order only. CI, tests and the long fuzz campaign run on `main`; releases are cut from `v0.0.0`; merging into `v0.0.0` publishes nothing by itself. To release the primitive compiler: bump `VERSION` on `dev`, merge `dev` to `main` to `v0.0.0`, then push the tag `primitive-v<version>` on a `v0.0.0` commit or run the release workflow manually on `v0.0.0`. The release carries a tarball (static binary, README, interface document, license), the bare binary, `SHA256SUMS` and a build-provenance attestation. Naming laws for everything inside `vetra/`: no numbers, phases, plans or stage words in names or documents.

---

# 17. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-19 | mapping of bootstrap language levels to editions of the full compiler |
| R6-VDK-21 | deterministic emission of DCVBF recovery sections (`rec_id`, recovery key, nonces under `--deterministic`) and the VBF `core_hash` as an attestation input |
| R6-VDK-14 | signing and attestation of release artifacts (sealing determinism flags and the VBF gate rows of Section 8.5 are owned by `R7-SEAL-18` and `R8-VBF-26`) |
| R6-VDK-11 | VDK versioning with the bootstrap level and stage in the release descriptor |

Inherited: `R2-I2-01`, `R2-I2-02` (seed dialect conventions), the ladder's `OD-nn`, `OB-nn`, `OC-nn` decision rows.

---

# 18. Cross-Links

[`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) · [`10-cross-compilation-and-target-matrices.md`](10-cross-compilation-and-target-matrices.md) · [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) · [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) · [`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md) · [`../../vetra/vetra-asm-self-hosting-bootstrap.md`](../../vetra/vetra-asm-self-hosting-bootstrap.md) · [`../../vetra/vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md) · [`../../vetra/targets.md`](../../vetra/targets.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
