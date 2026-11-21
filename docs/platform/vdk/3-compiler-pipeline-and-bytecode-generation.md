# VDK: COMPILER PIPELINE & BYTECODE GENERATION (FRONT END, VIR, OPTIMIZER, BACK ENDS, THE `.vmar` GENERATOR)

- **NOTE**: This file describes the compiler of the VDK as a product: its phases, its intermediate representation, its optimizer, its back ends and its bytecode generator, and how they are driven. The normative design text is [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) ("the compilation engine document"); the driver flags are in [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) Section 3. This file does not restate them; it states what the VDK contains, what exists, and how the parts connect to the VVM and the VRE. The architecture documents of the targets are `docs/vetra/` and are read-only here.
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/` and tested; **DOCUMENTED** = specified in the engine, CLI and scaffolding documents, not built (`vetra/compiler/` does not exist); **PLATFORM** = defined by this set; **PENDING CONVENTION (R6-VDK-nn)** = listed in [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9.
- **NOTE (what exists today)**: the compiler that exists is the **bootstrap compiler** (`vetra/platform/vdk/compiler/parts`, a tree of nested modules joined into one unit by `tools/amalgam.sh`): a single-pass-per-function compiler for the language levels of the ladder (levels 0, 1a, 1b; level 1c parts present, see Section 12), written in Vetra, emitting static Linux x86-64 ELF64 executables with the byte templates of the primitive compiler. Plus the **bytecode generator for language level 0** in `vetra/platform/vvm/interpreter`, which reuses the bootstrap compiler's front end unchanged. Everything in Sections 3 to 9 beyond those two is DOCUMENTED design.
- **NOTE (LLVM-free)**: Vetra's back end is LLVM-free; LLVM IR appears only as an optional interchange format for foreign code. The lineage contains no C, Rust or Python seed.

# 0. STREAMING PIPELINE (SUPERSEDES THE AST AND WHOLE-PROGRAM VIR STAGES)

**Decision (default).** The VDK compiler is `.vtra source -> VBF/DCVBF -> machine code -> execution`: the front end streams one declaration at a time into VBF function records plus DCVBF side records, passes run on the single function's working data, back ends read VBF, and nothing keeps a whole-program AST. Full pipeline diagram, caveat answers, replaced-structure table and async scheduling by function hash: [compilation-engine](../../engines/compilation-engine.md) section 0. The Section 2 map lists the steps one function passes through, not program-wide stages: each row runs as an async task (`async_pipeline`) on one function's working data and ends in its VBF record; VIR is per function. The `.vmar` generator packs VBF function records (lazy-loadable, hash-indexed) and DCVBF. Compiler modules: `stream`, `async_pipeline`. New `vetrac` flags (add-only): `--async-compile` [`on`], `--compile-threads` [cores minus one], `--fn-arena-limit` [`16 MiB`].


## Table of Contents

0. [STREAMING PIPELINE (SUPERSEDES THE AST AND WHOLE-PROGRAM VIR STAGES)](#0-streaming-pipeline-supersedes-the-ast-and-whole-program-vir-stages)
1. [Position in the Platform](#1-position-in-the-platform)
2. [Phase Map](#2-phase-map)
3. [Front End](#3-front-end)
4. [VIR: The Intermediate Representation](#4-vir-the-intermediate-representation)
5. [The Optimizer](#5-the-optimizer)
6. [Native Back Ends](#6-native-back-ends)
7. [The Bytecode Generator](#7-the-bytecode-generator)
8. [Compilation Modes and the JIT Relationship](#8-compilation-modes-and-the-jit-relationship)
9. [Incremental Compilation, Query Graph and Caches](#9-incremental-compilation-query-graph-and-caches)
10. [Determinism](#10-determinism)
11. [Diagnostics, Registry Codes and ICE Handling](#11-diagnostics-registry-codes-and-ice-handling)
12. [What Is Implemented: Language Levels and Parts](#12-what-is-implemented-language-levels-and-parts)
13. [Asynchronous Pipeline and the Non-Blocking Contract](#13-asynchronous-pipeline-and-the-non-blocking-contract)
14. [Testing the Compiler](#14-testing-the-compiler)
15. [Pending Conventions](#15-pending-conventions)
16. [Cross-Links](#16-cross-links)

---

# 1. Position in the Platform

```mermaid
graph LR
    S[".vtra source"] --> FE["front end: lexer, parser, sema, borrow check"]
    FE --> HIR["HIR / MIR"]
    HIR --> VIR["VIR (SSA, block parameters)"]
    VIR --> OPT["optimizer"]
    OPT --> NB["native back ends"]
    OPT --> BG["bytecode generator"]
    NB --> OBJ["object writers: ELF64 PE32+ Mach-O device containers"]
    OBJ --> LNK["linker"]
    LNK --> BIN["native executable or library"]
    BG --> VMAR[".vmar image"]
    VMAR --> VVM["VVM: verify and run"]
```

| Output | Producer | Consumer | Status |
| :--- | :--- | :--- | :-: |
| native executable, shared object, static library, wheel | native back end, object writer, linker | the operating system, a foreign build, Python | DOCUMENTED; x86-64 Linux level-0 ELF64 IMPLEMENTED |
| `.vmar` image | bytecode generator | the VVM ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md)) | IMPLEMENTED for language level 0; full generator DESIGN |
| `.vir`, `.virb` | optimizer front | tools, cache, LTO | DOCUMENTED |
| `.vobj`, `.vlib`, `.vdep`, `.vprof` | object writer, deps, PGO | build system, `$import`, profiler | DOCUMENTED |

The bytecode generator "reuses the front end and VIR" ([`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) Section 5). In the implemented slice it reuses the bootstrap compiler's front end and its per-function emitter (the streaming flow writes the VBF function record from the same function data); VIR does not exist yet.

---

# 2. Phase Map

From the compilation engine document Section 1.4 (every phase is a dependency edge, not a barrier):

| # | Phase | Input to output | Granularity | Status |
| :-: | :--- | :--- | :--- | :-: |
| 0 | Phase-0 `__xxx__` engine controls | token stream to engine configuration | whole unit, first | DOCUMENTED |
| 1 | lex and parse | bytes to a token window feeding the declaration parser | per declaration | IMPLEMENTED (levels 0 to 1b) |
| 2 | module graph and cycle check | `$import` edges to a DAG verdict | per module closure | IMPLEMENTED (`units_loader`: once only, post-order, relative paths, roots, depth and unit limits, cycles) |
| 3 | name resolution and `$export` surface | declaration signatures to symbol tables (published at once) | per module | IMPLEMENTED in part (`symbols`, pre-scan) |
| 4 | type inference, trait resolution, const evaluation | function working data to typed function working data | per function | IMPLEMENTED for the level types (`types`, `attribution`, `constants_evaluator`) |
| 5 | borrow, lifetime, `$const_time`, `Send`/`Sync` checking | typed function data to checked function data | per function | DOCUMENTED |
| 6 | decorator and macro expansion, monomorphization | checked function data to instantiated function data | per instantiation | DOCUMENTED |
| 7 | VIR construction (HIR to MIR) | function working data to SSA CFG, then VBF function record | per function | DOCUMENTED |
| 8 | optimization | VIR to VIR | per function; module passes ordered | DOCUMENTED |
| 8b | VBF write (on request; Section 5.4) | MIR-level VIR to a canonical `.vbf` module | per module | DESIGN |
| 9 | instruction selection, scheduling, register allocation | LIR to machine IR | per function | DOCUMENTED; the implemented compiler emits byte templates directly |
| 10 | emission and relocation | machine IR to object bytes | per codegen unit | DOCUMENTED |
| 11 | link-edit (11a to 11e) | objects to executable | 11e is the only whole-output step | DOCUMENTED |
| 12 | cache write-back | artifacts to the `.vtramk` store | per artifact | DOCUMENTED |

The implemented bootstrap compiler is a check-while-parse compiler: parts `prescan`, `expression_parser`, `statement_parser`, `declaration_parser` attribute types while parsing, then `tree_emitter` walks the checked function tree and calls the code-generation hooks in the primitive compiler's order. The mapping of its parts to the phases above is in Section 12.

---

# 3. Front End

## 3.1 Lexing and parsing

| Topic | Rule (compilation engine document Section 2) |
| :--- | :--- |
| input | UTF-8 `.vtra` source; `.mmd` and `$flowchart` blocks are parsed by the flowchart engine |
| tokens | sigils `$`, `@`, `$_`, `_$`, `<-`, `->`, `<-=>`, `<==>`, `<&s`, `>&s`, `\|>`, `\|\|>`; arbitrary-width scalars `int4`..`int8k`, `uint4`..`uint16k`, `float4`..`float16k`, `cmplx` |
| statement end | explicit `;` or the EOL rule (a newline ends a statement unless a continuation operator trails) |
| parsing | recursive descent plus Pratt operators; panic-mode recovery with synchronization tokens; resilient parsing returns a tree with `ErrExpr` and `ErrItem` nodes, "enabling the language server and `vetra check` on incomplete code" |
| error limit | `--max-errors`, default `100` |
| dual worker | an optional Delta-offset pre-scan worker lets the top of a file call definitions at the bottom (`__par_dep__`, `__dep_delta__`) |

### 3.1a Directory packages in the front end

Before parsing a unit the driver resolves its import closure; a directory import resolves to the `vpi.vtra` facade of that directory ([`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 10). The front end therefore reads `vpi.vtra` first, parses its `$module` list and export surface, and queues the declared children; undeclared files are never parsed (orphan warning). A package is two nodes of the module DAG (declaration and export), initialisation order follows the DAG with `$module` order as the tie-break, and the interface record (`.vdep`) of a package is keyed by its interface hash. `ERR_PKG_VPI_*` ids are resolver errors reported before semantic analysis; module cycles stay `ERR_MOD_003`. Pending: the exact `$pkg_init` lowering (one initialisation function per package called from the image's start sequence) is not fixed.

## 3.2 Semantic analysis

| Check | Detail |
| :--- | :--- |
| name resolution | two passes per module: collect names (order-independent), then resolve uses; `@namespace`, `$export`, `$export:$all` expansion |
| types | bidirectional Hindley-Milner-style inference with union-find (`O(n * alpha(n))`), integer-literal type variables, trait-bound obligations by worklist, SCC-wise recursion (recursive cycles need full annotations) |
| width arithmetic | `+` and `*` on `intN`/`uintN` keep width `N`; overflow follows the profile (`overflow-checks` trap in `$dev`, wrap in `$release`); mixed widths are not narrowed implicitly (`E1042`) |
| constants | `$comptime`, `$const`, array lengths, generic const arguments, `@cfg` predicates run in a sandboxed VIR interpreter (the same one as the REPL tier 0): no I/O, no syscalls, no `$unsafe` |
| decorators | `$@` decorators and attribute macros expand after name resolution and before inference of the decorated item, hygienically, bottom-up |
| borrow checking | on the MIR CFG with non-lexical lifetimes: `E0382` (use after move), `E0502` (aliasing xor mutability), bounds proofs where decidable, `Send`/`Sync` |
| state machines | `$stmac` states must each be an individual `$struct: $state_*` (`E4001`); unreachable states are reported and not emitted |
| audits | Phase-0 dunder audit (`E0801`..`E0808`), anti-dunder (`E0809`, `E0810`), `$export` guard (`ERR_MOD_501`, `WARN_MOD_401`), legacy spellings (`E0811`), unterminated comment or docstring (`E0812`, `E0813`), engine dunder (`E0814`) |

`vetra check` runs phases 0 to 5 only, with no code generation.

## 3.3 Implemented front end

The bootstrap compiler implements the front end for levels 0, 1a, 1b (and the parts of 1c) as part files: lexer and token parts (`tokens`, `token_extensions`, `lexer`, `lexer_extensions`), the import loader (`units_loader`), node and symbol tables (`nodes`, `symbols`), types (`types`, `sized_integers`, `memory_types`, `aggregate_types`), attribution, parsers (`expression_parser`, `statement_parser`, `declaration_parser` and their extension parts), and the level and feature selector (`levels`). Its contract is `docs/.vetra/platform/vdk/compiler/spec/bootstrap_compiler_contract.md`: for every program the primitive compiler accepts, the bootstrap compiler produces the identical bytes, diagnostics and exit status, with six listed waivers (output mode, capacity messages, symbol dump order, error races, arena option, input source). The single-error rule holds at every level: the first error ends the run with one line `[ERR_BOOT_0nn] <message> (<source>:<line>)`.

## 3.3a Aggregate layout of payload enums in the converter

The converter in `vetra/platform/vdk/frontend` (the `.vtra` to VBF listing front end) represents a payload enum (`$enum` with at least one variant that carries a payload) as an ordinary listing struct, so size, alignment, by-value copies, parameters, results, struct fields and memory slots follow the struct rules:

| Part | Rule |
| :-- | :-- |
| tag | `uint32` at byte offset 0; the value is the ordinal of the variant in declaration order (explicit values on payload enum variants are not converted) |
| padding | `uint32` at offset 4 (zero filled by the constructor) |
| payload | starts at byte offset 8; the fields of a variant follow in declaration order, each at its natural alignment counted from the payload start; unused bytes of a smaller variant are zero |
| listing type | struct of `uint32`, `uint32` and `k` words of `uint64`, with `k` = the largest payload size rounded up to a multiple of eight divided by eight (at most 14 words) |
| size and alignment | size `8 + 8k`, alignment 8, no niche packing |

Construction (`E::V`, `E::V(a, b)`, `E::V { f: a }`) zeroes the slot, stores the tag and then each field through a byte pointer (`ptrcast`, `gep.elem.pu`, `ptrcast` to the field type). A constructor that initializes a `$var` is built in the variable; a constructor used as an expression is built in a temporary slot allocated in the entry block and the expression is the place of the slot. `$match` over a variable or a field chain loads the tag, compares it with the tag of each pattern (`brcmp.eq.i`) and binds the fields of scalar type named in the pattern (`E::V(x, _)`, `E::V { f, g: h }`) as variables holding loaded copies; nested patterns, bindings of aggregate fields and tag values chosen by the program are outside the converted subset. This is the layout of the bootstrap compiler decision on payload enums (tag word at offset 0, payload at offset 8, size rounded to 8).

## 3.4 Retained Information for DCVBF Emission (DESIGN)

When recoverable emission is requested (`vetrac emit-dcvbf`, `vetra dcvbf emit`, `vetrac compile --emit=vbf` with a DCVBF recovery policy; [`../dcvbf/8-emission-and-back-conversion-procedures.md`](../dcvbf/8-emission-and-back-conversion-procedures.md)), the front end must **retain** what it normally discards after phase 7, so that the writer can fill the recovery sections ([`../dcvbf/3-inventory-of-recovered-information.md`](../dcvbf/3-inventory-of-recovered-information.md)):

| Retained item | Phase of origin | Feeds recovery section |
| :--- | :-: | :--- |
| the **source tree** (the parse structure before decorator, macro and monomorphization expansion, recovered on demand from DCVBF as `RAST` for tools; the compiler itself keeps no program-wide tree, with node kinds per the pending registry R10-DCV-01) | 1 | `RAST` |
| **trivia** (comments, documentation strings, blank-line and layout facts) | 1 | `RTRV`, `RSRC` layout delta |
| **literal tokens** (original spelling of numbers, strings, radix, separators) | 1 | `RLIT` |
| **import statements** in original order and form | 2 | `RIMP` |
| **removed items** (source items absent from the core: unused or compile-time-only items, expanded macros' call sites, dead alternatives) | 3 to 6 | `RRES` |
| source file identities (logical names, never host paths) and the **source map** (core position to source span) | 1, 7 | `RSRC`, `RMAP` |
| original names of locals, temporaries and generated items | 3, 7 | `RNAM` (compiler temporaries: pending R10-DCV-03) |

Rules: the retention is **off** unless requested, so ordinary compilation keeps its memory profile; the retained data never changes `core_hash` (the recovery sections are non-core); the front end's query graph (Section 9) keys the retained artifacts like any other, and the incremental cache must invalidate them when a source byte changes; macro and template expansion trees are not retained in version 1 (R10-DCV-06). Round-trip levels above `semantic` additionally need a frozen formatter identity (`fmt_ident`, file 9 Section 3, PENDING R10-DCV-02).

---

# 4. VIR: The Intermediate Representation

## 4.1 Design

| Property | Statement |
| :--- | :--- |
| form | SSA with infinite virtual registers; merge points use **block parameters**, not phi nodes |
| typing | typed; every instruction declares `reads`, `writes`, `barrier` sets over memory regions, so alias analysis is a lookup |
| `$vmem` | pointer types carry a tier tag `0..5` (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) |
| hub | foreign languages lower into VIR, and every back end consumes it |
| text form | `.vir` (stable, line-oriented, parseable) |
| binary form | `.virb` (LEB128, content-hashed, versioned by `virb_version`; a reader rejects a newer major version with `ERR_COMP_CACHE_CORRUPT`) |

## 4.2 Levels

| Level | Name | Properties |
| :--- | :--- | :--- |
| HIR | high-level IR | typed per-function working data desugared (loops, `?`, `$match`, `$await`), generics instantiated |
| MIR | mid-level SSA CFG | borrow-checker facts, drop elaboration, unwind edges |
| LIR | low-level target-aware | vector widths and pointer tiers resolved, calling convention lowered |
| MC | machine IR | virtual-register machine instructions |

## 4.3 Instruction groups (compilation engine document Section 3.4)

| Group | Instructions |
| :--- | :--- |
| integer | `add sub mul udiv sdiv urem srem` with `.nsw .nuw .ovf .wrap .sat` (violation traps in `$dev`, wraps in `$release`; no poison) |
| wide | `mul.wide add.carry sub.borrow mulhi` |
| bitwise | `and or xor not shl lshr ashr rotl rotr popcnt clz ctz bswap bitrev bext bdep` |
| floating point | `fadd fsub fmul fdiv frem fma fneg fabs fsqrt fcmp fcvt`, strict IEEE by default |
| conversions | `trunc zext sext fptoui fptosi uitofp sitofp bitcast ptrtoint inttoptr` (saturating forms; `inttoptr` is `$unsafe`) |
| memory | `load store gep memcpy memmove memset alloca vmem.alloc` with `align volatile nontemporal atomic` |
| atomics | `atomic.load/store/xchg/cmpxchg/rmw.*` with orders `relaxed acquire release acqrel seqcst`, `fence.<order>` |
| control | `br switch term.ret term.unreachable call invoke tailcall resume` |
| vector | `vec.splat extract insert shuffle reduce.<op> gather scatter maskedload maskedstore select`, scalable `svec` |
| domain | `buf.* tc.* cache.* fence.* async.* intr.* vmem.* ct.select mem.wipe stmac.step chan.send/recv routine.spawn/yield` |
| debug and meta | `dbg.value dbg.declare !loc !align !noalias !range !nonnull !tier` |

VIR types: `i1`, `i8`..`i128` (wider as multi-limb), `f16 bf16 f32 f64 f80 f128`, `ptr<T, tierK>`, `vec<T,N>`, `svec<T,vscale>`, `struct`, `array`, `handle<T>`, `void`, `never`. The **VIR verifier** runs after every pass under `--verify-ir` (default in `$dev` and `$bootstrap`): dominance, type consistency, terminator discipline, critical-edge hazards, region sanity.

## 4.4 Status

VIR is DOCUMENTED. The implemented compiler has typed per-function working data and no VIR; its "level" analogue is the checked function data consumed by `tree_emitter`, which becomes the VBF function record in the streaming flow. The interpreter engine's bytecode (`isa.tbl`, 133 rows) is a *separate* target representation, produced from the same per-function data by `tree_to_bytecode` (in the streaming flow, from the VBF function record).

---

# 5. The Optimizer

## 5.1 Pass families (compilation engine document Section 4)

| Family | Passes |
| :--- | :--- |
| classical | DCE and ADCE, CSE and GVN, LICM, constant folding and SCCP, instruction combining, `mem2reg` and SROA, jump threading, tail-call elimination |
| vectorization | loop vectorizer (dependence analysis, reductions), SLP vectorizer, interleaved accesses and gathers; vector width is a target decision |
| cache-aware | prefetch insertion, 64- or 128-byte struct alignment against false sharing, loop tiling |
| memory | non-temporal store insertion above `0.75 * LLC / threads`, barrier elision between same-thread pipeline stages, `$vmem` tier assignment (`@tier_hint(...)` overrides), borrow-check elision of locks and atomics |
| inlining | bottom-up over the call-graph SCC DAG with a cost model (`inline-threshold`), devirtualization over the LTO closed world, escape analysis |
| loops | unrolling, peeling, fusion, fission, interchange, tiling, unswitching, induction-variable strength reduction |
| link time | `--lto=off\|thin\|full` (`fat` is an alias of `full`) |
| profile guided | `--pgo-gen <dir>`, `--pgo-use <file>`, `--sample-profile <file>`; profile data is part of the cache key |

## 5.2 Pass schedule per level (Section 4.9)

| `-O` | Profile default | Passes |
| :--- | :--- | :--- |
| `-O0` | `$dev` | mandatory lowering only (drop elaboration, `$stmac` and `$pl` lowering, verifier); fast local allocator; full debug info |
| `-O1` | | `mem2reg`/SROA, SCCP, DCE, simple CSE, branch folding, inliner for `@inline` and tiny callees; linear scan |
| `-O2` | `$release` | `-O1` plus GVN, LICM, jump threading, conservative unrolling, bounds-check elimination, tail calls, loop vectorizer, devirtualization, escape analysis; second-chance bin packing |
| `-O3` | `$release` (performance) | `-O2` plus aggressive inlining, SLP vectorizer, interchange, tiling, unswitching, `--mcpu` scheduling, graph-coloring allocation |
| `-Os`, `-Oz` | `size_opt` | `-O2` without unrolling or widening, outlining, function merging |
| `-Ofast` | not provided | fast-math is scoped per item (`contract`, `$fenv`, `@fast_math`), never global |

`--mcpu=native` is "forbidden in `$bootstrap`/`--deterministic` builds" (compilation engine Section 10.2). A function above 100,000 VIR instructions drops to `-O1` (`W_OPT_FUNCTION_TOO_LARGE`); graph coloring is disabled above 20,000 live ranges.

## 5.3 Status

DOCUMENTED, not built. The bootstrap compiler performs no optimization: expressions are never folded (`lad.nofold`), only `$const` initializers, `$case` labels and `$buf` sizes are evaluated, and every program compiles to template bytes (the "no AST, no IR" primitive path extended by typed per-function working data).

## 5.4 The VBF Writer (Between the Optimizer and the Back End; DESIGN)

When a VBF module is requested (`--emit=vbf`, `vetrac emit-vbf`, or implicitly by `--seal-payload=vbf|dcvbf` with a `share` or `cross` scope), a **VBF writer** runs between phase 8 (optimization) and phase 9 (instruction selection): it serializes the MIR-level VIR **before target resolution**, so pointer width, endianness, calling conventions and vector widths are still abstract ([`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md), [`../vbf/7-target-independence-and-layout.md`](../vbf/7-target-independence-and-layout.md)). The native back ends (Section 6) and the `.vmar` generator (Section 7) are the ordinary consumers of the same VIR; the VBF module is the third consumer, and the VRE's lowering of it re-enters the pipeline at step 1 of [`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md) (phases 9 to 11). Properties the VDK requires of the writer:

| Property | Rule |
| :--- | :--- |
| canonical | one byte string per module: sorted arrays, minimal `ULEB`/`SLEB`, the **entity table and flow table** with uids **assigned** by the canonical traversal from the code and its imports, **no names at all** (no name pool, no module, export or import name), no producer string, no host path, no time; the writer computes any `$typeid` hash itself and emits it as constant data ([`../vbf/16-libraries-modules-and-linking.md`](../vbf/16-libraries-modules-and-linking.md) Section 7); optional section compression is VLZ with the normative reference encoder, so stored bytes are reproducible ([`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md)); the writer never needs a post-pass |
| deterministic | same source, flags and `--remap-path-prefix` give byte-identical modules on any host; `core_hash` is an input of the attestation (file 12) |
| profile gate | optimizer passes that make the VIR target-dependent (auto-vectorization to fixed width, tile selection) run **after** the writer, in the lowering; the schedule per level (Section 5.2) records which pass families run before the writer |
| front-end cooperation | the front end exposes target-dependent `$comptime` values as variants or refuses (R8-VBF-03); borrow facts are erased before the writer (R8-VBF-05) |
| recovery | with DCVBF emission the writer also receives the retained information of Section 3.4 and fills kinds 48 to 63; the core sections are identical to the plain module (`plain_core_hash`) |
| verification | the writer's output is verified at the **safe** level in debug builds and at the **canonical** level in release pipelines ([`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md)) |
| status | DESIGN; build order in [`../vbf/23-implementation-status-and-pending-conventions.md`](../vbf/23-implementation-status-and-pending-conventions.md) Section 4 (steps 1 to 4 need only a hand-built in-memory VIR; step 6 needs the compiler's VIR) |

Phase map addition: the writer is **phase 8b** (write VBF, per module, DESIGN) and is not a barrier for the native path. Sealing (`vetra seal`) happens after linking (phase 11), never inside the compiler pipeline ([`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) Section 4.4).

---

# 6. Native Back Ends

## 6.1 Back-end set

| Back end | Directory (scaffolding) | Targets | Containers | Status |
| :--- | :--- | :--- | :--- | :-: |
| x86-64 (CISC) | `compiler/backends/x86_64` | 1 `x86_64`, 9 `INTEL_APPLE_CHIP` | ELF64, PE32+, Mach-O | DOCUMENTED; Linux ELF64 level 0 to 1b IMPLEMENTED by byte templates |
| AArch64 (RISC) | `compiler/backends/aarch64` | 2 `ARM_64`, 8 `QUALCOMM_SNAPDRAGON` host, 10 `APPLE_SILICON` | ELF64, Mach-O | DOCUMENTED; `primitive_aarch64.s` is specified, not built |
| RISC-V RV64GCV | `compiler/backends/riscv64` | `riscv64-unknown-none` (outside `targets.md`) | ELF64 | DOCUMENTED as a gap: "lowering spec is a GAP" |
| GPU PTX and SPIR-V | `compiler/backends/gpu_ptx_spirv` | 3, 5, Adreno | PTX text, cubin, SPIR-V words | DOCUMENTED |
| GPU AMDGCN | `compiler/backends/gpu_amdgcn` | 4 | HSACO (ELF64 `EM_AMDGPU`) | DOCUMENTED |
| TPU and SoC | `compiler/backends/tpu_soc/{google_tpu,apple,qualcomm}` | 6, 8, 10 | TPU-Bin, Hexagon `.so`, metallib | DOCUMENTED |
| Neuron | `compiler/backends/neuron` | 7 | NEFF | DOCUMENTED; no architecture spec yet |
| MPU and NPU | `compiler/backends/npu_mpu` | `vetra-mpu-v1` | MPU image | DOCUMENTED |

Target matrix and cross-compilation rules: [`10-cross-compilation-and-target-matrices.md`](10-cross-compilation-and-target-matrices.md). `docs/vetra/targets.md` and the architecture documents are the normative target specifications; this set does not restate them.

## 6.2 CISC back end (x86-64)

| Topic | Rule (compilation engine document Section 5) |
| :--- | :--- |
| feature levels | `x86-64` (SSE2), `x86-64-v2`, `v3`, `v4`, named cores (`znver4`, `sapphirerapids`); an instruction the level lacks is never emitted |
| selection | bottom-up DAG tiling per block (BURS-style): `gep+load` to scaled-index operands, `mul+add` to `lea`, `cmp+br` to `cmp/test+jcc` |
| allocation | linear scan (`-O0`/`-O1` and JIT tiers), second-chance bin packing (`-O2`), graph coloring (`-O3`); `R15` pinned as the routine-context register in Vetra-internal routines |
| calling conventions | System V AMD64 and Microsoft x64; 16-byte stack alignment before `CALL`; the 128-byte red zone is not used by Vetra-internal code |
| memory model | TSO: `acquire`/`release` fences lower to compiler barriers; `seqcst` store to load needs `mfence` or `xchg` |
| frames | `[ return address ][ saved registers ][ spill slots ][ locals ][ outgoing area ]`; frames above 4 KiB probe each page |
| unwinding | DWARF CFI in `.eh_frame` (ELF, Mach-O), `.pdata`/`.xdata` (PE) |
| vectors | SSE2/SSE4.2, AVX/AVX2, AVX-512 (EVEX, masks), AMX tile registers `TMM0`..`TMM7` |
| split stacks | `$routine` prologue compares `rsp` with the guard held through `R15` |

## 6.3 RISC back end (AArch64)

| Topic | Rule (Section 6) |
| :--- | :--- |
| convention | AAPCS64: arguments `X0`..`X7` and `V0`..`V7`, `X8` indirect result, `X30` link register; frame record `stp x29, x30` |
| memory model | weak ordering, multi-copy atomic: acquire and release forms, `dmb`/`dsb` barriers |
| vectors | NEON, SVE and SVE2 (vector-length agnostic), SME tiles |
| hardening | pointer authentication and BTI in the `$hardened` profile |
| Apple | `x18` reserved, 16 KiB pages (`E9302` on misalignment), ad-hoc code signature mandatory |

## 6.4 Accelerator back ends

PTX (`.version`/`.target sm_XX` from `--mcpu=sm_90` style values, assembled by a `ptxas` equivalent or ahead of time into cubin and fatbin), AMDGCN machine code directly into an HSA code object (no LLVM IR), SPIR-V for Intel Xe and Vulkan, XLA HLO or vendor graph IR for TPU and NPU. A `$pl` stage with `SIME` on a GPU `$pu` is outlined into a kernel; the launch configuration comes from the target's occupancy model; barriers lower per scope (`$warp`, `$block`, `$cluster`, `$global`). A GPU target "cannot run Stage-0 self-hosting" (`E9301`). Without the device the build still works (emit-and-verify tests); `vetra test` marks device tests ignored, never passed.

## 6.5 Cross-architecture mapping

The comparative instruction-mapping table is compilation engine document Section 7; the per-architecture assembly detail (instruction encodings, templates) lives in `docs/vetra/` and the implemented `platform/vdk/seed` sources, and is not reproduced in the platform set (assembly appears only in arch documents).

---

# 7. The Bytecode Generator

## 7.1 Role

The bytecode generator turns checked code into a `.vmar` image for the VVM. It is the VDK component that realizes the **image contract**: a VVM implementing `isa_rev N` and profile mask `M` runs the image with identical observable behaviour. The image format is owned by the VVM set ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md)); the instruction set by [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md). This file covers only the generator.

## 7.2 Implemented generator (`vmtool compile`, `vmtool exec`)

Source: `vetra/platform/vvm/interpreter/{bytecode_emit,tree_to_bytecode,bytecode_compiler}.vtra`; specification: `docs/.vetra/platform/vvm/interpreter/spec/bytecode_compiler.md`. The front end is the bootstrap compiler's, unchanged (list in `src/frontend_order.txt`): a program is accepted exactly when the primitive compiler accepts it. Only language level 0 is covered.

| Aspect | Implemented rule |
| :--- | :--- |
| entry | `vmtool compile src.vtra -o out.vmar`; `vmtool exec src.vtra [args]` compiles, verifies and runs; `--no-debug` leaves out line tables; `--eol-semicolons` as the compilers |
| registers | slot `k` of the tree is register `vk` (parameters first, then each `$var`, never reused); expression temporaries are the registers above the slots, used as a stack; at most 255 registers per function |
| literals | `LOAD_ZERO`, `LOAD_IMM` (16-bit signed), else `LOAD_CONST` with shared 64-bit constants; string literals are `DATA` entries, NUL terminated |
| arithmetic | `ADD_I64 SUB_I64 MUL_I64 AND_I64 OR_I64 XOR_I64`; `x + k` with a signed 8-bit `k` uses `ADD_IMM_I64`; `//` and `%` are `FLOORDIV_I64`/`FLOORMOD_I64` (signed) or `UDIV_I64`/`UREM_I64` |
| shifts | `SHL`; `SAR` when the left operand is `int64` or a literal, else `SHR` |
| conditions | fused compare-and-branch `CMP_LT/LE/EQ/NE/ULT_I64_JMP` (swapped or inverted as needed), else compare plus `JMP_COND`/`JMP_NCOND` |
| loops | `$while` is rotated: jump to the test, loop head `OSR_ENTRY`, body, test at the bottom |
| narrowing | `uint8`: `EXT_I64` kind 3; `bool`: two `LNOT` at initializers, assignments, field stores, returns and parameter prologues |
| memory | `s.f` is `LOAD_MEM`/`STORE_MEM` (field above 255: `LOAD_X`/`STORE_X`); `$buf` names are `LOAD_GLOBAL` of one buffer segment plus offset; `addr_of(x)` is `LEA_REG` (flag `ADDR_TAKEN_REGS`) |
| calls | arguments left to right into the call window, `CALL_DIRECT f` (function index = definition order); `$sys_*` are `CALL_NATIVE` with native ids 0 open, 1 read, 2 write, 3 close, 4 mmap, 5 exit |
| traps and safepoints | every function starts with `SAFEPOINT`; `$ret` is `RET v` |
| tables | `CODE CONSTS FUNCS REFMAP OSRMAP LINES STRTAB DATA GLOBALS META`; `REFMAP` records at every call, native call, safepoint, `OSR_ENTRY` and back edge (all-zero bitmaps); `OSRMAP` one record per loop; conditional branches whose 16-bit offset does not reach make the function compile again in far mode |
| determinism | no path, time or address enters the image |

Runtime behaviour equals the primitive compiler's programs: exit status is the low 8 bits of `main`'s result, arguments arrive as `(argc, argv)` with `argv[0]` the source path (`--argv0` overrides), division traps print `vetra: runtime trap (arithmetic)` and exit 1. Unavoidable differences: addresses are guest addresses, a wild pointer traps (`memory` or `native`) instead of crashing, `mmap` returns page-aligned blocks of the guest arena.

Diagnostics beyond the front end are `ERR_BOOT_002` with: expression too deep for the register file, function needing more than 255 registers, function above 1,048,576 words, constant pool above 65,536 entries, and table-full messages for labels, branches, safepoints, line rows, variables and loops.

## 7.3 Designed generator

| Topic | Design |
| :--- | :--- |
| input | VIR after the optimizer (not the tree) |
| profiles | integer P0 (implemented), object P1, runtime P2, floating point PF (profile mask bits 0 to 3) |
| tier hints | the generator writes `OSRMAP` and `REFMAP` so the JIT tiers can replace loops and deoptimize; inline-cache hint sections are R6-VVM-11 |
| debug sections | `LINES`, `DBGSCOPE`, `SRC` under `HAS_DEBUG`; `--no-debug` equivalent |
| packaging | one module per `.vmar`; multi-module packaging is R6-VVM-04 and R6-VDK-16 |
| signing | the `SIG` section and the `SIGNED` flag are rejected by the implemented VVM; signature format is R6-VVM-06 |

## 7.4 Driver contract (PENDING)

The compiler driver documents define no `--emit` kind and no target for a bytecode image (conflict C-1 of file 2). A consistent design would add the emit kind `vmar` and the target selector for the VVM; this set only records the gap: **PENDING CONVENTION (R6-VDK-06)**. Until then the generator is invoked as `vmtool compile`.

---

# 8. Compilation Modes and the JIT Relationship

| Mode | Output | Pass schedule | Object writer |
| :--- | :--- | :--- | :--- |
| AOT | native executable or library | Section 5.2 | file writers (ELF64, PE32+, Mach-O, device containers) |
| bytecode | `.vmar` | front end and VIR common, bytecode generator at the end | the image writer |
| JIT | machine code in W^X pages | tier pipelines | in-memory writer |
| REPL | tier-0 evaluation, then tier-up | const-eval VIR interpreter first | in memory |

The JIT tiers share the compiler's front end, VIR and optimizer ("the same front-end, VIR and optimizer serve all three modes; the modes differ only in the pass schedule, the object writer and the cache policy"). The tier table of the compilation engine document (Tier 0 const-eval interpreter; Tier 1 at call count `>= 2` with `-O0` template codegen; Tier 2 at `>= 1000` calls or `>= 50,000` back edges with `-O2`; Tier 3 at `>= 100,000` or `@hot` with `-O3` and the running host's CPU) is the compiler's view of the VVM tiers described in [`../vvm/5-execution-engine-interpreter-and-tiered-jit.md`](../vvm/5-execution-engine-interpreter-and-tiered-jit.md); the VVM set records that the interpreter and compiler documents differ on thresholds (index conflict table). `$bootstrap` and `$release` AOT builds never use the JIT; a reproducible REPL session runs with `--jit=off` (a proposal, `R2-B4-18`).

---

# 9. Incremental Compilation, Query Graph and Caches

| Item | Rule |
| :--- | :--- |
| queries | every phase is a memoized pure query keyed by a content hash: `parse(file_hash)`, `item_signature`, `typeck`, `borrowck`, `mono`, `vir`, `optimized_vir(def_id, O-level, profile_hash)`, `machine_code(def_id, target, mcpu, features)` |
| granularity | function level for typeck, VIR and optimization; module level for resolution and exports; codegen-unit level for objects (`codegen-units` default `16`, `1` in `$bootstrap`) |
| invalidation | changing a body invalidates that function and its unit; changing a signature invalidates callers' typeck; generic functions per instantiation |
| stores | query results (`.virb`) and objects (`.vobj`) in the local content-addressed store under `target/.cache/` with ECC, optional remote store; foreign translations in `.cache/$translate/{hash}/`; PGO profiles (`.vprof`); proof certificates (`.proof`) |
| corruption | a failed digest is a miss (`ERR_COMP_CACHE_CORRUPT` logged at warning level) and the rebuild continues |
| invariant | the cache never affects output bytes: a cold and a warm build produce identical artifacts (`--verify-determinism`) |

The build system layer (`.vtramk`, content-hash keys, ECC, hermetic sandbox) is [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md).

---

# 10. Determinism

Given identical inputs, flags (`-C` keys, `--target`, `--mcpu`), pass bit vector and `--remap-path-prefix`, the object bytes must be identical on every host (compilation engine document Section 1.5).

| Technique | Detail |
| :--- | :--- |
| no host leakage | no wall clock, absolute path, pointer value, thread id, hash-map iteration order or worker-completion order may influence output |
| ordering | maps that influence output are insertion-ordered or sorted by a stable key; modules sorted by `(package, module path)`, sections by `(kind, name)`, symbols by mangled name, relocations by `(section, offset)` |
| embedded time | clamped to `SOURCE_DATE_EPOCH` when set; `--deterministic` strips timestamps and random build ids (`true` in `$bootstrap`) |
| paths | `--remap-path-prefix FROM=TO` rewrites debug information and `$file` |
| VBF output | the VBF writer (Section 5.4) is canonical by construction: identical bytes on every host, `core_hash` and `full_hash` stable; the Stage 2 and Stage 3 compilers must emit identical VBF for the same source (file 12) |
| identity | ELF `NT_GNU_BUILD_ID` is SHA-256 (truncated to 20 bytes) of the output excluding the note; Mach-O `LC_UUID` is the first 16 bytes of SHA-256 of `__TEXT`; PE `TimeDateStamp` is hash-derived; no timestamps in any format |
| enforcement | `--verify-determinism=<pct>` re-runs a sample of rules and compares hashes (`ERR_MK_027`); `ERR_CLI_NONDETERMINISTIC_BUILD` (`E9243`, exit `7`) when `--deterministic` produces different bytes twice |
| implemented | the bootstrap chain proves it: three generations of the bootstrap compiler are byte identical (`build_chain.sh`, see [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md)); the bytecode generator's images contain no path, time or address |

---

# 11. Diagnostics, Registry Codes and ICE Handling

| Item | Rule |
| :--- | :--- |
| rendering | per [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 3: primary span, secondary labels, notes, machine-applicable fix-its; `--error-format=human\|short\|json\|sarif` |
| lint levels | `--warn`, `--allow`, `--deny`, `--forbid`, `--cap-lints`; `forbid` cannot be overridden by attributes; the compiler never suppresses an error by lint level |
| ICE | internal compiler error: exit `1` with `internal_error: true` in the JSON diagnostic; a reproducer bundle (sources, flags, pass bit vector, VIR dump at the failing pass) is written; no partial object file is emitted |
| out of memory | arena allocation failure is `ERR_COMP_ICE` with the unit name |
| cancellation | `SIGINT` cancels outstanding units, removes temporary directories, exits `130` |

## 11.1 `CompileError` (`E9220..E9229`)

| Code | Variant | Condition |
| :--- | :--- | :--- |
| `E9220` | `ERR_COMP_DAG_CYCLE` | cyclic `$import` graph |
| `E9221` | `ERR_COMP_IR_VERIFY_FAILED` | VIR verifier rejected a pass output (ICE) |
| `E9222` | `ERR_COMP_ICE` | generic internal compiler error including compiler out-of-memory |
| `E9223` | `ERR_COMP_UNSUPPORTED_TARGET` | `--target` or `--mcpu` not supported by any back end |
| `E9224` | `ERR_COMP_LINK_UNDEFINED_SYMBOL` | unresolved symbol at link |
| `E9225` | `ERR_COMP_LINK_DUPLICATE_SYMBOL` | two strong definitions of one symbol |
| `E9226` | `ERR_COMP_RELOC_OVERFLOW` | relocation out of range, no veneer possible |
| `E9227` | `ERR_COMP_CACHE_CORRUPT` | query or object cache entry failed integrity check |
| `E9228` | `ERR_COMP_ENTRY_MISSING` | executable build without `$main` |
| `E9229` | `ERR_COMP_CT_VIOLATION` | emitted machine code failed the `$const_time` audit |

Related driver entries: `ERR_CLI_BAD_CODEGEN_OPTION` (`E9234`), `ERR_CLI_BAD_TARGET_TRIPLE` (`E9239`), `ERR_CLI_BAD_EMIT_KIND` (`E9240`), `ERR_CLI_OUTPUT_PATH_INVALID` (`E9241`), `ERR_CLI_SYSROOT_INVALID` (`E9247`), `ERR_CLI_DEPENDS_CYCLE` (`E9235`). Symbolic compile diagnostics without registry numbers (`E_AMBIGUOUS_IMPORT`, `E_COHERENCE_OVERLAP`, `E_RECURSIVE_INFERENCE`, `E_EXPANSION_LIMIT`, `E_MONO_RECURSION`, `W_INFER_DEFAULTED`, `W_OPT_FUNCTION_TOO_LARGE`) are marked PENDING in the compilation engine document (R2-B4-17) and are not registry codes.

## 11.2 Edge cases required of the driver (Section 16.3)

| Case | Required behaviour |
| :--- | :--- |
| empty unit | an object with empty `.text`; no `$main` is an error only for an executable (`E9228`) |
| self-import cycle | fatal, prints the cycle (`E9220`), dependents halt |
| literal wider than the target register | multi-limb sequence, never silent truncation |
| dead code after `$ret` | removed in the mid end but still type- and borrow-checked |
| AVX-512 on a target without the feature bit | falls back to the widest supported width with a warning |
| undefined behaviour | none in safe code; `$unsafe` operations are erroneous behaviour with a defined trap in `$dev` |

---

# 12. What Is Implemented: Language Levels and Parts

The bootstrap compiler is built in **parts** and **levels** (`docs/.vetra/platform/vdk/compiler/spec/language_ladder.md`). A level is selected per compilation by `--lang N` or the pragma `$lang: N;`; finer development control is `--feat NAME,...`.

| Level | Name | Adds | State (evidence) |
| :--- | :--- | :--- | :--- |
| 0 | primitive level | `primitive_language.md` exactly | built, frozen (byte-identical to the assembly compiler) |
| 1a | structure and sized scalars | pragma, `$import`/`$export`, `$const`, sized integers, `as`, character, byte and c-string literals, compound assignment, `$var: x <- e;`, `$loop`, `$for`, `$switch`, more than 6 parameters, `$panic`/`$assert`/`$unreachable` | implemented, features `F1.01`..`F1.12` |
| 1b | typed memory | `&T`, `$buf[T:N]`, `Arr[T:N]`, `&[T]` with checked indexing and slicing, `str`, `$slice`, `$sizeof`/`$alignof`, `$for` over collections, runtime trap `vetra: runtime trap (bounds)` | implemented, features `F1.20`..`F1.26` |
| 1c | aggregates | by-value structs (`F1.30`), aggregate literals (`F1.31`), `$static` (`F1.32`), function pointers (`F1.33`), fieldless enums (`F1.34`) | implemented per source evidence: parts `aggregate_*` (about 3,000 lines) in `order.txt`, test layers `ladder_aggregate_front`, `aggregate_types`, `aggregate_stress`, plan 7 "1a, 1b, 1c done", `tests/tools/rungs.table` `1c` available; the bootstrap README and `language_ladder.md` still say "later" or "not started" (conflict C-11 of [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) Section 14) |
| 2 | sum types | payload enums, `$match`, UFCS | contract and corpus skeleton; parts `sum_*` are placeholders that answer "not mine" |
| 3 | generics and results | generics, `Option`/`Result`, `?` | later |
| 10 | state machines | `$stmac` blocks of the version two format (`docs/conventions/state-machine-v2-format.md`): states, events with payloads, machine variables, methods, initial and final states, hooks, guarded rules and the invalid event policy are parsed and checked (undeclared or duplicate states and events, rules out of final states, rules that cannot fire, unreachable states) and lowered to a struct, the transition table, a dispatch switch, a step function and one fire function per event | implemented, feature `F10.01` (`machines`), test layer `ladder_machines` |
| 11 | callable values and references | `$callable` function values (declared or inferred signature, arrays and fields of function addresses, indirect calls), `$obj` object references (`&Struct`, `&name`) and `$ins` class references (one data block per class); features `F11.01 callables`, `F11.02 objrefs`; spec `level_eleven_callables.md`, contract `LADDER_INTERFACES_M.md` |
| 12 | packs and untyped declarations | compile-time packs `$var *name`, `$callable *name`, `$var **name` with monomorphized instances `<fn>__<shape>`, splat calls, lockstep `for`, `pack[n]`, `pack.pop($idx:n)` and the untyped `$var x = v` (the token port of the front end expander); features `F12.01 packs`, `F12.02 varinit`; spec `level_twelve_packs.md`, contract `LADDER_INTERFACES_N.md` |

`LV_MAX` in `constants.tbl` is `2` (the highest level selectable), although level 2 features are not implemented. Levels above 3 belong to the full compiler written later in the language itself.

## 12.1 Parts by compiler phase

| Phase | Parts (prefix) |
| :--- | :--- |
| state, strings, syscalls, hashing, diagnostics, regions | `state st_`, `strings sr_`, `syscalls sy_`, `hashing hs_`, `messages mg_`, `diagnostics dg_`, `regions ar_` |
| lexing | `tokens tk_`, `token_extensions xk_`, `lexer lx_`, `lexer_extensions xl_`, `token_dump td_`, `token_cursor tc_` |
| imports | `units_loader un_` |
| tree and symbols | `nodes nd_`, `symbols sm_` |
| types | `types ty_`, `sized_integers sz_`, `memory_types mt_`, `aggregate_types`, `sum_types su_` |
| attribution, constants | `attribution at_`, `intrinsics in_`, `constants_evaluator ce_` |
| conversions | `memory_conversions mv_`, `aggregate_conversions`, `sum_conversions sc_` |
| parsing | `prescan ps_`, `expression_parser pe_`, `statement_parser pt_`, `declaration_parser pd_` and the `*_extensions`, `memory_*`, `aggregate_*`, `sum_*` parts |
| code generation | `emitter em_`, `templates tp_`, `template_extensions xt_`, `memory_templates xv_`, `aggregate_templates`, `image im_`, `codegen cg_`, `codegen_extensions xg_`, `runtime_stubs rs_`, `memory_codegen xm_`, `aggregate_codegen`, `static_data`, `sum_codegen xu_` |
| per-function emission | `tree_emitter te_`, `tree_extensions xw_`, `memory_walker xy_`, `aggregate_walker`, `sum_walker xj_` |
| driver | `driver dr_` (`dr_run(argc, argv)`), `driver_check dc_` (outside `order.txt`) |

Naming rules (checked by `lint_names.sh`): every function, struct and buffer has a module prefix and underscore matching the part's `PROVIDES` list; every parameter and local is one lowercase word without underscore (the primitive compiler never reclaims a local, so a local named like a global would collide); at most 6 parameters per function, identifiers at most 60 characters, no dunder identifiers, no function above 120 lines; state lives in `$buf` blocks of 8-byte slots reached through accessors.

## 12.2 Value model of the implemented back end

| Shape | Types | Registers | Frame | Memory |
| :--- | :--- | :--- | :--- | :--- |
| scalar | integer kinds, `bool`, `ptr`, `&T`, function pointers, enums | `rax`, canonical (zero- or sign-extended) | 1 slot of 8 bytes | natural width |
| fat | `&[T]`, `str` | `rax` pointer, `rdx` count | 2 slots | 16 bytes |
| array | `Arr[T:N]` | by address | N elements, at most 65,536 bytes | natural |
| aggregate | struct, array by value (level 1c) | by address to a private copy | rounded to slots | natural alignment, declaration order, size rounded to alignment (equals `@repr(C)` on x86-64) |

Calling convention (1c): by-value aggregates travel as the address of a private copy; aggregate results go through a hidden first argument (`sret`). Level-1c decisions that deviate from or leave open the conventions are rows `OC-01`..`OC-33` of `ladder_owner_decisions_c.md` (for example `OC-05`: `$static` is mutable here, while `containers-and-constants.md` calls it strictly immutable).

---

# 13. Asynchronous Pipeline and the Non-Blocking Contract

The compiler is an `ASYNC` driver: each translation unit is a `$handle[UnitResult]`; phases are dependency edges; the only synchronous gates are O(1) publishes (compilation engine document Sections 15.7 to 15.10):

| Gate | Stage | Form |
| :--- | :--- | :--- |
| module-graph verdict | 2 | incremental, frontier-dispatched; verdict publish by a single O(1) CAS |
| symbol-table epoch | 3 | sharded epochs, per-shard CAS, no global lock |
| link-edit publish | 11e | the one whole-output O(1) atomic publish; 11a to 11d are `ASYNC` (11c compute-sliced) |

The non-blocking contract `NB-01..NB-10` is shared with the interpreter engine. The implemented bootstrap compiler is deliberately **synchronous and deterministic** (seed execution, "Stage 0/1 bootstrap seeds run deterministically and synchronously for bit-identical binaries", targets document), and uses no routines or channels.

---

# 14. Testing the Compiler

The compilation engine document Section 21 lists ten strategies; the implemented subset and the planned rest:

| Strategy | Implemented | Where |
| :--- | :-: | :--- |
| golden tests per phase (tokens, trees, dumps, code bytes) | yes for the bootstrap compiler | `tests/platform/vdk/seed` layers `lex parse codegen disasm`; `tests/platform/vdk/compiler` layers `lexical frontend backend core driver` |
| differential: bootstrap versus primitive compiler byte for byte, and VM versus native | yes | layers `differential` of both suites; `tests/platform/vvm/interpreter/differential` |
| determinism: scenarios that must not change a byte | yes | `tests/platform/vdk/seed/determinism` (29 scenarios), chain layer |
| fuzzing | yes for lexer and driver of the primitive compiler; verifier fuzz in the interpreter | `tests/platform/vdk/seed/fuzz`, `tests/platform/vvm/interpreter/fuzz` |
| language-level conformance corpus | yes | `tests/platform/vdk/compiler/ladder_levels` (`FORMAT.md`) |
| property tests (optimizer idempotence, SSA invariants) | no | needs VIR |
| memory-model litmus tests on both ISAs | no | needs atomics lowering |
| ABI conformance against a C compiler | no | |
| reproducibility: two builds, cold vs warm cache, `-j1` vs `-jN` | partly (chain) | `tests/platform/vdk/compiler/chain` |
| bootstrap and DDC per release candidate | partly | [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) |
| constant-time audit `vetra audit ct` | no | the command is named by the compilation engine document and is **not** in the CLI documents (gap) |
| self-compile benchmark with the baseline gate | no | |

Full conformance statement for the VDK: [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 6.

---

# 15. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-06 | `--emit=vmar` and a VVM target selector in the compiler driver |
| R6-VDK-08 | linker selection: built-in `vlink` versus external linkers |
| R6-VDK-16 | packaging of several modules and an application image |
| R6-VDK-19 | mapping of bootstrap language levels (`$lang: N`) to the editions (`$edition`) of the full compiler |

Owned elsewhere and used here: the VBF writer and its tools `R8-VBF-03`, `R8-VBF-05`, `R8-VBF-26` ([`../vbf/23-implementation-status-and-pending-conventions.md`](../vbf/23-implementation-status-and-pending-conventions.md) Section 3), the retained-information inputs `R10-DCV-01`, `R10-DCV-03`, `R10-DCV-06` ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 2); no new `R6-VDK` id.

Inherited: `R6-VVM-04` (multi-module packaging), `R6-VVM-06` (signature chain), `R6-VVM-11` (profile data), `R2-B4-17` and `R2-B4-18` (compilation engine attribute and JIT proposals).

---

# 16. Cross-Links

[`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`4-assembler-linker-and-image-tools.md`](4-assembler-linker-and-image-tools.md) · [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) · [`10-cross-compilation-and-target-matrices.md`](10-cross-compilation-and-target-matrices.md) · [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../vvm/5-execution-engine-interpreter-and-tiered-jit.md`](../vvm/5-execution-engine-interpreter-and-tiered-jit.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) · [`../../vetra/targets.md`](../../vetra/targets.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

The pipeline gains an output after lowering: placement annotations and per-target lowered bodies (doc 30 Section 6, doc 32 Section 1); runtime recompilation is the async `COMPILE` command (doc 33 Section 4) and every device module is sealed (doc 33 Section 8).

Set: [`30`](../vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
