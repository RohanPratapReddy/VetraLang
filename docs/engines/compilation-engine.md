# END-TO-END COMPILATION ENGINE SPECIFICATION (CISC & RISC ARCHITECTURES)

- **NOTE**: This specification defines the complete end-to-end compilation pipeline of Vetra, encompassing lexical analysis, streaming per-declaration parsing, target-independent SSA intermediate representation (`VIR`), domain-specific optimization passes, and native machine code generation across both CISC (x86-64 / AMD64) and RISC (ARM64 / AArch64 / Apple Silicon / Neoverse) hardware architectures, plus accelerator (PTX / AMDGPU / Xe) lowering and object-file emission. For the **6-step x86-64 & ARM64 assembly-rooted self-hosting bootstrap specification** (`Vetra-0` -> Stage-0 ASM -> Stage-1 -> Stage-2 == Stage-3 SHA-256), see [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md); the machine-level register/ABI primitives of the bootstrap compiler are in [`vetra-bootstrap-arch-x86-64.md`](../vetra/vetra-bootstrap-arch-x86-64.md) and [`vetra-bootstrap-arch-aarch64.md`](../vetra/vetra-bootstrap-arch-aarch64.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 engine-only `__xxx__` controls (`12`/`28`/`60` inner char limit, closed registry, zero function/class exceptions) and class anti-dunder visibility markers (`$_` prefix / `_$` suffix) are specified in [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md); compiler-internal functions in this document therefore have **plain names** (`comp_verify_dag_acyclic`, never `__comp_..._sync__`).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: Wave-A conventions are authoritative for everything the compiler consumes: function/struct syntax ([`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md)), the error-code registry and `@error_band` ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 8), the six-tier `$vmem` model and its alias table ([`containers-and-constants.md`](../conventions/containers-and-constants.md)), directives and build profiles ([`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)), and the CLI/driver flag set ([`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md), [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3). Where the older text of this document disagreed (4-stage C-seeded bootstrap, `--diag-format`, `--lto=fat`, exit status `70`, LLVM-IR emission for AMD GPUs, assembly listings in `vetra` fences), the conventions win and the change is recorded in the section it affects.
- **NOTE**: Execution classes. The compiler follows the Hyper-Async model: every pass and every long-latency step is `ASYNC` (a `$handle[T]` on the compiler worker pool, completion by `$intr`/`$intr_cycle`); the only `SYNC-GATE`s are the three O(1) *publish* gates of Section 15.7 (module-DAG verdict publish, per-shard symbol-table epoch CAS, final link publish); every gate is bounded and obeys the Non-Blocking Contract NB-01..NB-10 of Section 15.8, and no stage, including link-edit, is a blocking barrier (Section 15.9). Short pure functions on one compilation unit (type-unification, constant folding) are `COMPUTE`.
- **NOTE**: Assembly mnemonics in this document appear in **tables and inline code spans only**; per the repository rule, `vetra` fences contain pure Vetra, `text` fences contain IR dumps / diagrams, and assembly *listings* live in the `docs/vetra/` architecture documents.

# 0. STREAMING ARCHITECTURE: `.vtra source -> VBF/DCVBF -> machine code -> execution` (SUPERSEDES THE BOUNDED-AST PIPELINE)

**Decision (owner order, default ON, flag `--stream`, no off switch in release builds).** The compiler no longer builds a whole-program or whole-file AST. The front end is a single streaming recursive-descent pass that handles **one declaration (function, type, trait, impl, global, top-level statement) at a time**, lowers it at once into **VBF function records** (with a **DCVBF** side record for debug/source/diagnostic data), runs optimization passes over that function's private working data, emits machine code (or lets the executor JIT it from VBF), then **frees the function's working data**. Format details live in `docs/platform/vbf` and `docs/platform/dcvbf`; this document only states how the pipeline uses them. Every statement in the older chapters that says "AST", "parse tree" or "tree walk" is read as "the per-declaration working data of the streaming front end" unless it is in the AST-removal table below.

## 0.1 End-to-end pipeline (text diagram; `~>` = async hand-off through a bounded `$channel`, `->` = synchronous call in the same task)

```text
 .vtra bytes (mmap / include stack)
   |
   v
 [lexer: streaming, zero-copy tokens, include/import pushes a buffer on a stack]
   |  -> (token window, no token array)
   v
 [parser: recursive descent, ONE declaration at a time; interns names into the symbol table]
   |  -> decl signature published to the symbol table at once (enables forward use by hash)
   |  ~> body_job(function_hash) queued
   v
 [lower: sema + type check + borrow/lifetime check + macro/generic resolution, on the function's arena]
   |  -> emits VBF function record (instructions, per-function constant pool, relocs by hash)
   |  -> emits DCVBF record (anchors, line map, variable table, inline table, diagnostics)
   |  -> frees function arena (working set bound, see 0.7)
   v
 [VBF function store: content-addressed by function hash, memory + on-disk cache]
   |  ~> verify_job(function_hash)            (VBF verifier; links to vvm verifier docs)
   v
 ==== three consumers of verified VBF (selected by mode) ===========================
   |                      |                              |
   v                      v                              v
 [vbf_exec interpreter] [jit_baseline: 1 linear pass]  [AOT back end: jit_opt passes +
   (tier zero)            (tier one)                   x86-64/arm64/..., object/image]
   |   ^ tier-up counters ~> jit_opt (tier two, background thread, SSA built FROM VBF
   |   |                      per function, discarded after codegen)
   v   |
 [executable memory: W^X pages, code cache keyed by function hash, trampolines patched]
   |
   v
 [executor: lazy VBF load, async task model, run]  <~> [debugger: DCVBF anchors, events]
```

Async hand-offs (every `~>`): parser -> lower (body jobs), lower -> verify, verify -> back end (per function hash), tier counters -> optimizing JIT, code cache -> executor install, executor/debugger events. Nothing in the process blocks on a whole-program barrier except an explicit `link` of an AOT image (see 0.6).

## 0.2 Per-function lowering and optimization on working data (no AST stage)

| Step | Input | Output | Notes |
| :--- | :--- | :--- | :--- |
| `stream` lex+parse | token window | declaration signature + body cursor | body is parsed lazily into the lowering builder, never stored as a tree |
| lower | body cursor + symbol table | linear typed VIR records in function arena | type inference is a constraint set per function, solved at function end |
| function passes | VIR of one function | VIR of one function | constant fold, copy propagation, dead code, simple register allocation (linear scan) on the function; all linear in function size |
| emit | VIR | VBF record + DCVBF record | VIR is dropped after emit; later passes rebuild what they need from VBF |
| back end | VBF record | x86-64 / arm64 / riscv / accelerator bytes | table driven, one function at a time, writes straight into executable memory (JIT) or image buffer (AOT) |

Whole-program transforms (inlining, devirtualization, dead-function elimination, link-time optimization) are performed by `jit_opt` / the AOT back end **on VBF**: callee records are fetched by hash from the function store, inlined into the caller's SSA, and the inline table is written to DCVBF. They are bounded by inline budget (default `64` VBF instructions per callee, `8` levels) and are tier-two or `--opt` only; the default fast path never does them.

## 0.3 AST caveat table (the five reasons modern compilers keep an AST) and the answer in Vetra

| Caveat | Answer without a tree | Default |
| :--- | :--- | :--- |
| Out-of-order declarations and inference | declaration signatures are published at parse time; a call to a not-yet-seen function emits a **forward reference by name hash** resolved at store/link time (like HolyC symbol patching); function-local inference is solved per function; module-level cycles are allowed because only signatures, not bodies, are needed to lower a caller | forward refs on |
| Aggressive optimization | per-function passes in the fast path; inlining/SSA/vectorization run on **VBF** in `jit_opt` (async, tier two) or AOT `--opt`; VBF keeps enough typed structure (basic blocks, typed values, loop markers) to rebuild SSA without the source | tier two optimizes hot code only |
| IDE tooling, formatter, linter, refactoring | **DCVBF** carries spans, types per anchor, symbol/reference table, comments/trivia ranges; the formatter and lint rules are token-stream tools (lossless token stream re-lexed on demand); LSP queries are answered from DCVBF plus an on-demand re-lower of the one function under the cursor | see 0.8 |
| Macros and metaprogramming | macros operate on **token streams** (hygienic token trees with scope marks), not AST: `$macro` expansion happens inside the lexer/parser loop before lowering of the declaration; `$const_eval` runs the interpreter tier on already emitted VBF of earlier declarations | token-tree macros |
| Error messages and recovery | the parser resynchronizes at declaration boundaries and at statement terminators; each function lowers independently so one error never hides errors in other functions; diagnostics are DCVBF-shaped records with span, expected set, and fix-it text edits; "expected X found Y" context comes from the parser's small context stack | per-function recovery |

## 0.4 Generics, traits, closures, async, macros, diagnostics without a tree

- **Generics/templates**: a generic declaration is stored as a **generic VBF record** (type parameters as placeholders, constraint list in DCVBF). Each instantiation is lowered **on first use** by substituting into the generic record (monomorphization keyed by `hash(generic, type_args)`), producing an ordinary function record; instantiations are cached and shared across crates by hash.
- **Traits/impls**: impl headers go in the symbol table at parse time; method resolution uses trait/impl tables keyed by type hash. Dyn dispatch uses vtable records emitted as VBF data records. Coherence is checked when an impl header is published, not by walking trees.
- **Closures**: lowered as a synthesized environment struct plus a function record in the same declaration's arena; capture analysis is a single backward pass over the enclosing function's VIR before emission.
- **`$async` / `$await`** (bootstrap level nine, see `docs/std/core/std-concurrency-library.md` and `std-routines-library.md`): lowered per function into a **state-machine record**: locals live across await points are spilled into a frame struct, each await is a suspension anchor, the function becomes `poll(frame, waker) -> Poll<T>`. The runtime hooks the pipeline itself uses are the same: `Future`, `poll`, `Waker`, `$channel`, `spawn`.
- **Macros**: see table; hygiene via scope marks on tokens; expansion limit `128` nested levels.
- **Diagnostics**: each pipeline stage returns diagnostics to a per-function list, merged into a global ordered sink by `(file, offset)`; DCVBF diagnostic records are kept for LSP.

## 0.5 Async pipeline stages and scheduling by function hash

Stages are tasks on the `$async` runtime (`async_pipeline` module): `lex_parse` (one task per source file, sequential inside a file), `lower` (one task per declaration, parallel), `verify`, `emit_code`, `tier_up`, `install`. Scheduling rules (decisions, defaults in brackets):

1. Work key is the **function hash** (content hash of the signature plus body tokens); a job for a hash already `done`, `running` or `cached` is dropped (deduplication) [on].
2. Worker pool size `--compile-threads` [number of logical cores minus one, at least `1`]; the parse task of the current file always runs on its own task and is never starved.
3. Dependencies: a lowering task needs only the **signatures** of callees (already published); it never waits for callee bodies. Back end tasks need verified VBF of the function only; a call to a function whose code is not yet installed goes through a **stub** that triggers compile on demand (lazy compile) and is then patched.
4. Priority order: on-demand (executor blocked on a stub) > top-level statement > hot tier-up > background warm/AOT [fixed].
5. Backpressure: each `$channel` between stages is bounded [`256` jobs]; a full channel suspends the producer, which bounds the working set.
6. `--async-compile=off` runs all stages inline in one task (deterministic mode, used by conformance tests and the bootstrap compiler).

## 0.6 Incremental and cached compile

Function store key = `hash(function record)`; build cache key = `hash(source token digest of the declaration, hash of every callee signature used, compiler id, flags)`. On edit, only declarations whose digest or used-signature hashes changed are re-lowered; unchanged VBF and machine code are loaded from the cache (`.vtra_cache`, content-addressed, see `docs/platform/vdk/5-build-system-and-vtramk-makefiles.md`). Changing a body re-lowers that function only; changing a signature re-lowers its callers (found through DCVBF reference table). AOT `link` is the only barrier: it lays out functions in call-graph order, resolves hash relocations, and writes the image.

## 0.7 Working-set bound

Per-function arena cap `--fn-arena-limit` [`16 MiB`; exceeding is diagnostic `E_FN_TOO_LARGE`, with a hint to split]. Total live working data is `compile_threads x arena cap + channel buffers`, independent of program size. Source buffers are mmap'd and released after the declaration is lowered. Only VBF, DCVBF and the symbol table grow with program size.

## 0.8 AST-removal summary (each former AST consumer -> replacement)

| Former AST consumer | Replacement |
| :--- | :--- |
| Type checker / semantic analysis | per-function constraint solve inside `lower` over the function arena, using published signatures; results stored as typed VBF values and DCVBF type table |
| Borrow / lifetime checker | linear pass over the function's VIR before emit (CFG exists per function); region data kept in DCVBF for diagnostics |
| Optimizer | function passes on VIR in `lower`; cross-function and SSA passes in `jit_opt` / AOT rebuilt from VBF by hash |
| Code generator | back ends read VBF records directly (x86-64, arm64, riscv, accelerators); no tree walk |
| Formatter / linter | lossless token stream (trivia kept) with a bracket/indent state machine; lint rules run over tokens plus DCVBF symbol/type tables |
| LSP (hover, goto, rename, completion) | DCVBF reference/symbol/type tables; the single function under the cursor is re-lowered on demand (async, cancellable) for completion and live diagnostics |
| Debugger | DCVBF anchors, line map, variable table, inline table (see `debug-engine.md`) |
| Macro expander | token-tree expander in the lexer/parser loop, hygiene by scope marks |
| Documentation extractor | doc-comment tokens attached to declaration signatures and stored in DCVBF |

## 0.9 Compile-speed targets and new modules

Targets (see `testing-and-benchmarking.md`): front end plus per-function passes plus baseline back end at least `500000` lines per second per core on the reference machine; first-run latency of a `100000` line program under `1 s` with all cores; working set bound as in 0.7. New compiler modules (names only): `stream` (streaming lexer/parser/lowering driver), `async_pipeline` (stage tasks, queues, scheduling by hash, cache). The `$state_acomp_*` states below remain; `$state_acomp_async_parsing` now means the parse task.

## 0.10 Decisions

| Decision | Default | Status |
| :--- | :--- | :--- |
| No AST between parser and VBF | yes | decided |
| Forward references by name hash, patched at store/link | yes | decided |
| Macros on token trees | yes | decided |
| Back end input is VBF only | yes | decided |
| Cross-function inlining in the fast path | off (tier two and `--opt` only) | decided |
| Per-function arena cap | `16 MiB` | decided |
| Whole-file semantic edits for refactoring (rename across files) via DCVBF reference table | on | decided |
| Exact lint rules that need whole-file context beyond tokens plus DCVBF | token plus DCVBF only | PENDING review of rule list |


## Table of Contents

0. [STREAMING ARCHITECTURE: `.vtra source -> VBF/DCVBF -> machine code -> execution` (SUPERSEDES THE BOUNDED-AST PIPELINE)](#0-streaming-architecture-vtra-source---vbfdcvbf---machine-code---execution-supersedes-the-bounded-ast-pipeline)
1. Compilation engine architectural overview (1.1 separation, 1.2 modes, 1.3 SSA principles, 1.4 pass pipeline map, 1.5 determinism contract)
2. Front-end: lexing, parsing & type checking (2.1 token stream, 2.2 AST, 2.3 semantic analysis, 2.4 type inference, 2.5 constant evaluation, 2.6 decorators/macros, 2.7 borrow checking, 2.8 error recovery)
3. High- and mid-level intermediate representation (3.1 SSA form, 3.2 domain operations, 3.3 state-machine lowering, 3.4 VIR instruction catalog, 3.5 types, 3.6 verifier, 3.7 IR levels & file formats)
4. Target-independent optimization passes (4.1 classical, 4.2 vectorization, 4.3 cache topology, 4.4 non-temporal stores, 4.5 `$tc` arbitration, 4.6 `$vmem` tier placement, 4.7 inlining/devirtualization/escape analysis, 4.8 loop transforms, 4.9 pass schedule per `-O` level, 4.10 LTO & PGO)
5. CISC back-end: x86-64 / AMD64
6. RISC back-end: ARM64 / AArch64
7. Cross-architectural comparative instruction mapping table
8. Accelerator & GPU code generation
9. Runtime system, linker & binary emission
10. CLI compiler driver & toolchain usage
11. Multi-stage self-hosting compiler bootstrapping pipeline
12. Multi-scale routine lowering & software modulo pipelining
13. `$@` decorator desugaring, monomorphization & the `$pl` VIR-to-MIR pipeline
14. Dual pseudo-parallel-concurrent (delta-offset) compiler front-end
15. Asynchronous compiler pipeline, lookahead instruction emission & Ring-0 `__pipeline__` lowering
16. Reference supplement: driver API, diagnostics, reproducibility & cross-language parity
17. Incremental compilation, query graph & caches
18. JIT tiers & the REPL
19. Debug information, sanitizer & profiling instrumentation
20. Flag parity: gcc / clang / rustc / javac / CPython -> `vetrac`
21. Test strategy for the compiler itself
22. Cross-links and `$export`

---

# 1. COMPILATION ENGINE ARCHITECTURAL OVERVIEW

## 1.1 Front-End, Mid-End, and Target Back-End Separation
The compilation engine is engineered as a three-tier modular pipeline:
1. **Front-End**: Ingests UTF-8 source code files (`.vtra`, plus `.mmd` / `$flowchart` blocks parsed via [flowchart-parser-engine.md](flowchart-parser-engine.md)), performs lexical scanning, parses one declaration at a time into per-function working data (no program-wide tree), conducts semantic analysis, resolves namespaces, and validates type safety.
2. **Mid-End (Optimizer)**: Translates each function's working data into a target-independent Single Static Assignment (SSA) Intermediate Representation (VIR) and writes the result as a VBF function record. Executes machine-independent optimizations, auto-vectorization, cache-line scheduling, Phase-0 `__nete_*__` / `__dbe_*__` JIT table lowering ([network-engine.md](network-engine.md), [database-engine.md](database-engine.md)), and domain-specific graph transformations (e.g. state machine reductions and traffic controller arbitration optimization).
3. **Back-End (Code Generator & Emitter)**: Lowers the optimized SSA VIR into target-specific machine instructions, performs register allocation, stack frame synthesis, and emits binary object files or machine code for CISC (x86-64), RISC (ARM64), or accelerator targets (GPU PTX / AMDGPU / Xe). The back-end is **LLVM-free**: Vetra does not link LLVM; LLVM IR / bitcode appears only as an optional *interchange* format for foreign code (translational engine) and as `--emit=llvm-ir` export for tooling parity.

## 1.2 Compilation Modes
The engine operates across three primary execution modes:
- **Ahead-Of-Time (AOT) Static Compilation**: Compiles native source files directly into standalone native executables or shared dynamic libraries (`.so`, `.dll`, `.dylib`) formatted in standard binary object containers (ELF, PE/COFF, Mach-O). `--emit` selects the artifact (`bin`, `obj`, `lib`, `staticlib`, `cdylib`, `wheel`, `ir`, `asm`, ...; Section 10.4).
- **Just-In-Time (JIT) Dynamic Compilation**: Compiles performance-critical functions, streaming pipelines (`$pl`), or foreign translational blocks (`$translate: true`) into machine code in memory at runtime with link-time optimization (LTO) over the resident module set (Section 18).
- **Interactive REPL & Evaluation Engine**: Evaluates expressions interactively by compiling individual statements into JIT execution blocks ([`interpreter-engine.md`](interpreter-engine.md)).

The same front-end, VIR and optimizer serve all three modes; the modes differ only in the pass schedule (Section 4.9), the object writer (file vs. in-memory `W^X` pages) and the cache policy.

## 1.3 Intermediate Representation (SSA VIR) Design Principles
- Every variable is assigned exactly once (merge points use block parameters, Section 3.1).
- First-class representation of native hardware primitives: streaming pipelines, execution handles (`"h0"`, `"h1"`), buffer shift/rotate operators, hardware registers, traffic controllers, and explicit memory fences.
- The IR is **typed, explicit about memory effects** (every instruction declares `reads`/`writes`/`barrier` sets over memory *regions* so alias analysis is a lookup, not an inference) and **explicit about `$vmem` tiers** (pointer types carry a tier tag, Section 3.5).
- The IR is the single hub for all translations: foreign languages lower into it ([`translational-engine.md`](translational-engine.md) Section 15), and every back-end consumes it.

## 1.4 Pass Pipeline Map

| # | Phase | Input -> Output | Parallel granularity | Execution class | Sync gate? |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 0 | Phase-0 (`__xxx__` engine controls) | token stream -> engine configuration | whole TU, first | COMPUTE | no |
| 1 | Lex + parse | bytes -> token window -> declaration parse | per declaration | ASYNC | no |
| 2 | Module graph + cycle check (incremental, frontier dispatch, Section 15.9.1) | `$import` edges -> DAG verdict per module | per import-edge batch / per module closure | ASYNC | verdict publish only (O(1) CAS, Section 15.7) |
| 3 | Name resolution + `$export` surface | declaration signatures -> symbol tables | per module (sharded) | ASYNC | per-shard epoch CAS (O(1), Section 15.9.2) |
| 4 | Type inference + trait resolution + const-eval | function working data -> typed function data | per function (SCC order for recursion) | ASYNC | no |
| 5 | Borrow / lifetime / `$const_time` / `Send`+`Sync` checking | typed function data -> checked function data | per function | ASYNC | no |
| 6 | Decorator/macro expansion and monomorphization | checked function data -> instantiated function data | per instantiation | ASYNC | no |
| 7 | VIR construction (HIR -> MIR) | function working data -> VIR (SSA CFG) -> VBF function record | per function | ASYNC | no |
| 8 | Optimization (Section 4) | VIR -> VIR | per function; module passes ordered by dependency edges (continuation-chained, never a blocking wait) | ASYNC | no |
| 9 | Instruction selection + scheduling + regalloc | VIR (LIR) -> machine IR | per function | ASYNC | no |
| 10 | Emission + relocation | machine IR -> object bytes | per CGU | ASYNC | no |
| 11 | Link-edit, split into 11a..11e (Section 15.9.3) | objects -> executable/shared object | 11a per object, 11b-11d per sorted chunk, 11e whole output | ASYNC (11a, 11b, 11d), COMPUTE-sliced (11c) | **only 11e**: one O(1) atomic publish |
| 12 | Cache write-back | artifacts -> `.vtramk` store | per artifact | ASYNC | no |

Phases are *dependency edges, not barriers*: stage k+1 of a function or unit starts as soon as stage k of that same function or unit has published its query result; no stage waits for "all of phase k" except through a dependency counter whose last arriver runs the continuation (NB-03), and the only whole-program joins are the two data dependencies named in Section 15.9 ("all objects ingested" before link resolution, and "module closure acyclic" before dispatch of a module). Phases 1-10 are *query-driven* (Section 17): each phase output is a memoized, content-addressed query result, which is what makes incremental builds and the dual-worker front end (Section 14) sound.

## 1.5 Determinism Contract
Given identical inputs, flags (`-C` keys, `--target`, `--mcpu`), pass bitvector and `--remap-path-prefix`, the emitted object bytes MUST be identical on every host. Therefore: no wall-clock, no absolute path, no pointer value, no thread id, no hash-map iteration order, no worker-completion order may influence output. Techniques: all maps that influence output are insertion-ordered or sorted by a stable key (`(module_path, symbol, generic_args_hash)`); the register allocator breaks ties by virtual-register number; the scheduler uses a stable topological order; randomised data structures (`HashMap` seeds) are keyed per compilation by a fixed seed (`SOURCE_DATE_EPOCH`-independent); codegen units are partitioned by a stable hash of the symbol name; parallel results are *committed in sorted order* behind the epoch gate. This contract is what makes `Stage 2 == Stage 3` (Section 11) possible.

---

# 2. FRONT-END: LEXING, PARSING & TYPE CHECKING

## 2.1 Token Stream & Sigil Lexical Rules
The lexer scans source streams into strongly typed tokens governed by sigil semantics and optional-semicolon EOL segmentation:
- **Optional Semicolon & EOL Segmentation (Best-Practice `;`)**: Semicolons (`;`) are optional at line endings—when `\n`/`\r\n` is encountered at balanced `( ) / [ ] / { }` depth without a trailing binary/continuation operator (`+`, `-`, `<-`, `->`, `|>`, `||>`, `&&`, `||`, `.`, `::`, `,`, `\`), the lexer emits a virtual `$TOK_SEMI` and begins the next statement cleanly (while explicit `;` remains required for multi-statement single-line packing and is **strongly recommended as Vetra Best Practice**; see [`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md)).
- **Conditional Symbol-Existence Directives (`$iffn`, `$ifcls`, `$ifstruct`, ... `$endif`)**: Lexer/parser directive evaluator (runs before any declaration is lowered) strips disabled branches after matching kind-aware symbols against Worker 1's `ConcurrentFwdSymTable` (see [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)).
- **Declaration Sigil (`$`)**: Tokens prefixed with `$` identify first-time definitions, module metadata, and architectural declarations (`$struct`, `$cls`, `$fn`, `$var`, `$arr`, `$buf`, `$reg`, `$pl`, `$cl`, `$stmac`, `$tc`, `$cache`, `$pu`, `$mem`, `$store`, `$main`, `$name`, `$file`, `$init`, `$repr`, `$drop`).
- **Anti-Dunder Class Visibility Sigils (`$_` Prefix & `_$` Suffix)**: In `$cls` members, leading **`$_`** (`$_member`) replaces legacy `__` to mark strictly non-inheritable members, while trailing **`_$`** (`member_$`) replaces trailing `__` to mark internal non-object-callable/non-copyable members; combining both produces **`$_member_$`** rather than `__member__` (see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md#44-member-visibility-matrix--object-lifecycle)).
- **Phase-0 Engine-Only Dunder Token (`__xxx__`)**: Executed **first** by `vetrac` in Phase-0 prior to lowering of the first declaration to VBF, closed-registry validated (registry of 70 entries including the required Ring-0 `__pipeline__`; a missing required dunder is `E0814`), SIMD width-bounded (`<=12` chars for 128-bit, `<=28` chars for 256-bit, `<=60` chars for 512-bit), 1-to-1 unique, and **100% forbidden inside `$fn`, `$routine*`, `$cls`, `$struct`, `$trait`, or `$export`** (`E0801`–`E0808`).
- **Modification Sigil (`@`)**: Tokens prefixed with `@` identify in-place modifications, structural mutations, overload versions, or namespace scopes (`@stmac.add`, `@cl.chg`, `@buf.rm`, `@namespace`, `@traffic_controller`); `@name(args)` is also the attribute syntax (`@inline`, `@error_band(...)`, `@repr(C)`, `@abi("c")`).
- **Scope Resolution (`::`)**: Used for explicit namespace traversal (`"{Namespace}"::"{Symbol}"`).
- **Directional Assignment Tokens**: `<-`, `->`, `<--`, `-->`, `<---`, `--->`.
- **Memory Pointer Tokens**: `<-=>`, `<=->`, `<==>`, `<&->`, `<-&>`.

### 2.1.1 Token classes

| Class | Examples | Notes |
| :--- | :--- | :--- |
| Keywords (`$`-prefixed) | `$fn`, `$ret`, `$yld`, `$yield`, `$match`, `$if`, `$for`, `$var`, `$const`, `$import`, `$export` | `$ret` is the only return keyword; bare `ret`/`yld`/`yield` and `$return:` are `E0811` (fix-it suggests `$ret`/`$yld`); `$yield` is the cooperative scheduler yield |
| Identifiers | `reading`, `Sensor_Node`, `_unused` | Unicode identifiers follow the XID rules and NFC normalization of [`strings-and-encoding.md`](../conventions/strings-and-encoding.md); confusable/bidi characters are rejected in identifiers (Trojan-Source defence, `E0xxx` lexical band) |
| Integer / float literals | `0xDEAD_BEEFu64`, `1_000`, `0b1010`, `1.5e-3f32` | `_` separators; suffix gives the width (`u64`, `f32`); literal wider than the target register is multi-limb, never truncated (Section 16.3) |
| String / char / byte literals | `"text"`, `b"bytes"`, `c"cstr"`, `f"fmt {x}"`, `'''doc'''` | `'''...'''` / `"""..."""` multi-line; unterminated = `E0813` |
| Comments | `# line`, `/? block ?/` | `/? ... ?/` does not nest; unterminated = `E0812`; `//` is floor division and `/*`, `*/` are GCF/LCM operators, **not** comments |
| Operators | `+ - * / // % ** <- -> |> ||> <&s >&s <&r >&r` | longest-match scanning (maximal munch) with the context rule that `/?` always opens a block comment outside strings |
| Directional / pointer tokens | `<-=>`, `<&->` | listed above |
| Virtual tokens | `$TOK_SEMI`, `$TOK_INDENT`-free (Vetra is brace-delimited) | emitted by the EOL rule |

Lexer implementation notes: a hand-written DFA over bytes with a 256-entry class table, UTF-8 validated in 16-byte SIMD blocks (`PSHUFB`/`TBL`-style validation, Lemire-Keiser algorithm) so the front end sustains the throughput target of Section 16.6; tokens are `(kind: u16, start: u32, len: u32)` records in a structure-of-arrays token buffer in `$tier2_dram`; source text is a read-only `mmap` (`$tier5_storage` backed, `MAP_PRIVATE`).

## 2.2 Abstract Syntax Tree (AST) Generation
The parser is a **hand-written recursive-descent parser with a Pratt (precedence-climbing) expression parser** (binding powers from the operator table of [`operations.md`](../conventions/operations.md)); statements are LL(1) after the leading `$` keyword. It generates strongly typed nodes of the **per-function working data** (one declaration at a time, in the function arena; not a program-wide tree) preserving semantic hierarchy. Tools that need a tree later obtain it from DCVBF recovery (`RAST`, [`../platform/dcvbf/20-recovery-instead-of-syntax-tree.md`](../platform/dcvbf/20-recovery-instead-of-syntax-tree.md)), not from the compiler:
- StructNode: Encapsulates ordered member types, explicit field offsets, and bit-packing directives.
- FunctionNode / RoutineNode: Encapsulates parameter signatures, return types, and execution blocks.
- PipelineNode (`$pl` / `$pipeline`): Encapsulates threading models (`SISE`, `SIME`, `MISE`, `MIME`), stage sequences, `$std::flowchart` executable graph lowering (inbuilt `$if`/`$for`/`$switch`/`$jump`/`$try` + passed-in constructs), resource bindings (`$pu`, `$tc`), and asynchronous acknowledgements (`ack`).
- ParamPipelineNode (`$ppl` / `$parampipeline`): Differentiable model pipeline node (`$deps <- [$std::dl, $std::flowchart, ../adv-math-calc/calculus/grad/autograd-engine.md]`) for LLMs, Transformers, MoE, and Hybrid ML+DL MoE topologies. The compiler runs `verify_ppl_static_coercion` (forcing all captured or local non-parametric containers `$var`, `$buf`, `$reg`, `$arr`, `$list`, `$dict`, `$queue`, `$set` to immutable `$static`, emitting `E6002` `ERR_PPL_NON_STATIC_CONTAINER` on mutation), `verify_ppl_gradient_continuity` (proving every edge between parametric `$param`/`$pbuf`/`$preg`/`$plist`/`$pdict`/`$pshard`/`$pslice`/`$parray` nodes maintains unbroken VJP backward tape flow, emitting `E6003` `GradientPathCutError` otherwise), and `verify_ppl_ml_dl_disjointness` (partitioning `ml::*` frozen `$static` `$std::ml` lanes from `dl::*` differentiable `$param` lanes and `bridge::*` surrogate-gradient boundaries so step names, expert slots, `$pdict` keys, and `$pl` vs `$ppl` schedulers never collide, emitting `E6004` `ERR_PPL_ML_DL_LANE_COLLISION` on overlap or `E6005` `ERR_PPL_UNFROZEN_ML_ESTIMATOR` on unfitted/mutable ML state), and lowers Phase-0 `__autograd_*__` toggles (`../adv-math-calc/calculus/grad/autograd-engine.md`) into reverse/forward AD tapes, `SelectiveCheckpointPlan` rematerialization subgraphs, or unlocked `DNI`/`FF` local update kernels.
- StateMachineNode (`$stmac`): Encapsulates model typology (all 11 models), transition lists (Form E edge-list or Form G guarded-block, never mixed: `ERR_STMAC_MIXED_SYNTAX`), and explicit state `$struct` registrations.
- Further nodes: `EnumNode` (with `@error_band` attribute node), `TraitNode`/`ImplNode`, `ClsNode`, `ImportNode` (`at $env:$path::$lang:$properties`), `ExportBlockNode` (one authoritative block per module, additive blocks merged), `TestNode` (`$test`/`$bench`/`$fuzz`/`$kat`/`$verify`, compiled only in `test` profiles), `AttrNode`, `DocNode` (docstring, retained under `$keep_docs`).

**Node storage**: arena-allocated, index-addressed (`u32` node ids, no pointers) so one declaration's working data is trivially serializable into the query cache and shareable between the two front-end workers (Section 14) without synchronization of node lifetimes. The arena is freed when the function's VBF and DCVBF records are emitted (Section 0.7).

## 2.3 Semantic Analysis & Namespace Scoping (@namespace)
- Validates variable initialization, mutability guarantees, pointer lifetimes, and memory bounds.
- Resolves symbol visibility:
  - Top-level namespace applies implicitly to file definitions.
  - `@namespace: "{Name}"` scopes specific blocks.
  - Cross-namespace symbol resolution verifies that external targets are explicitly declared in `$export` (otherwise `E_SYMBOL_NOT_EXPORTED`).
- **Directory packages**: front-end import resolution maps a directory to its `vpi.vtra` facade ([`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10). A package is two DAG nodes (declaration node: the items of `vpi.vtra`; export node: its `$export` / `$reexport` surface); child-to-declaration edges are not cycles, `ERR_MOD_003` is reported for real cycles with `dir/vpi.vtra` paths, and `ERR_PKG_VPI_*` ids are reported by the resolver before stage 2. The `.vdep` of a directory package is keyed by its interface hash (export surface plus re-exported children in `$module` order), so a child body change that keeps signatures stable does not recompile importers.
- Name resolution is *two-pass per module*: pass 1 collects item names into the module's symbol table (order-independent, which is why declaration order does not matter, Section 14); pass 2 resolves uses with lexical scoping, imports, `alias`, and `$export:$all` expansion. Glob/`get .` imports that introduce clashing names without an `alias` are `E_AMBIGUOUS_IMPORT`.
- Trait resolution uses coherence rules (orphan rule) and selects impls by unification of the self type and trait arguments; overlapping impls are `E_COHERENCE_OVERLAP`.
- Exhaustiveness of `$match` is checked by the Maranget usefulness algorithm; unreachable arms are warnings.

## 2.4 Static Type Inference for Arbitrary Widths
- The type checker validates operations across the scalar bit-width hierarchy:
  - Signed integers: `int4` through `int8k`.
  - Unsigned integers: `uint4` through `uint16k`.
  - Custom micro-floats: `float4-2e1m`, `float8-3e4m`, `float8-4e3m` (validating exponent bias and mantissa bounds).
  - Extended floats: `float16` through `float16k`.
  - Complex numbers: `cmplx-int8` through `cmplx-float128` (validating real and imaginary parity).
  - Hardware descriptors: `$pu`, `$mem`, `$store`.
- **Algorithm**: bidirectional Hindley-Milner-style inference with unification by union-find (`O(n * alpha(n))`), extended with (a) *integer-literal type variables* with width constraints (a literal gets the narrowest width that fits unless the context fixes it), (b) trait-bound obligations solved by a worklist (deferred until the self type is known), (c) generic parameters `[T]` instantiated with fresh variables and checked against `where`-style bounds written inline, (d) `$tier` tags on pointer types unified as an ordinary type component, (e) lifetime variables (`'a`, GAP-CONV-16) collected as region constraints for the borrow checker. Defaulting rules: an unconstrained integer variable defaults to `int32`, a float variable to `float64`; the defaulting is reported as `W_INFER_DEFAULTED` under `--warn all`.
- **Recursion**: mutually recursive functions form SCCs (Tarjan); all signatures of an SCC must be fully annotated (inference of return types across recursive cycles is rejected: `E_RECURSIVE_INFERENCE`).
- **Width arithmetic**: results of `+`/`*` on `intN`/`uintN` keep width `N` and obey the overflow policy of the profile (`overflow-checks` trap in `$dev`, wrap in `$release` unless `.checked_*`/`.wrapping_*`/`.saturating_*` are used); widening multiplications use the explicit `mul_wide`. Mixed widths are *not* implicitly narrowed (`E1042`).

## 2.5 Constant Evaluation (`$comptime`, `$const`)
A VIR interpreter (the same one used by the REPL's tier-0) evaluates `$const` initializers, `$comptime` blocks, array lengths, generic const arguments, `$comptime $for` unrolling and `@cfg` predicates. Rules: it runs in a *sandbox* (no I/O, no syscalls, no `$unsafe`, no `$vmem` outside the evaluator arena), is deterministic (floating point uses the soft-float implementation with `FE_TONEAREST`), has a step budget (`--const-eval-limit`, default `10_000_000` VIR instructions) and a memory budget (`256 MiB`), and reports overflow/OOB/div-by-zero as compile errors with the evaluation trace (`E5000`-range for `$fenv`-dependent folding). Results are interned (content-addressed) so identical constants share storage and compare by id.

## 2.6 Decorator & Macro Expansion
`$@ D` decorators, `$dec` definitions and attribute macros are expanded **after name resolution and before type inference of the decorated item**, bottom-up (Section 13). Expansion is hygienic (fresh syntax context per expansion, so identifiers introduced by a decorator never capture user bindings); the expansion trace is retained for diagnostics (`note: in the expansion of $@ Retry`). Expansion is itself a *compile-time computation* subject to the const-eval budget; a decorator that fails to terminate in budget is `E_EXPANSION_LIMIT`.

## 2.7 Borrow, Lifetime & Safety Checking
After type inference the checker runs on the **MIR control-flow graph** (non-lexical lifetimes): it computes loans, liveness of references, and region constraints, then reports `E0382` (use after move), `E0502` (aliasing xor mutability), `E0401`-class bounds proofs where decidable, `E2104`-range lifetime errors, plus `Send`/`Sync` verification for values crossing `$routine`/`$handle` boundaries and the `$const_time` secrecy-label analysis ([`security-and-cryptography.md`](security-and-cryptography.md) Section 2.2). The checker runs *per function* in parallel; interprocedural facts come only from signatures (modular). Proven facts are exported to the optimizer as VIR metadata (`noalias`, `readonly`, `nonnull`, `dereferenceable(n)`, `align(n)`, `$tier(k)`), which is the source of the borrow-check elision of Section 4.6.

## 2.8 Error Recovery & Diagnostic Production
- **Lexical/syntax errors**: panic-mode recovery with synchronization tokens (`;` virtual or explicit, `}` at matching depth, the next top-level `$` keyword), so one malformed item does not suppress later diagnostics; at most `--max-errors` (default `100`) are reported.
- **Resilient parsing**: the parser always returns a tree (error nodes `ErrExpr`, `ErrItem`), enabling the language server and `vetra check` on incomplete code; later phases skip subtrees containing error nodes (no cascades: a type error is not reported against a symbol whose declaration failed).
- **Rendering**: diagnostics follow the layout and data model of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 3 (primary span, secondary labels, notes, machine-applicable fix-its); `--error-format=human|short|json|sarif` and `--message-format` select the sink (CLI Section 3.3.4).
- **Suppression & lint levels**: `@warn.allow(...)`, `--deny`, `--forbid` per the diagnostics document; the compiler never suppresses an *error* by lint level.

---

# 3. HIGH-LEVEL & MID-LEVEL INTERMEDIATE REPRESENTATION (IR)

## 3.1 Target-Independent SSA IR Representation
The compiler lowers each function's working data into an explicit SSA instruction format (**VIR**, per function, then serialized as the VBF function record):
- Instructions operate on infinite virtual registers (`%0`, `%1`, `%2`, ... or named `%count`).
- Control flow is represented via basic blocks terminating with explicit conditional branches or jumps.
- **No phi nodes**: merge values are *block parameters* (MLIR/Swift-SIL/Cranelift style): `bb_join(%v: i32)`; predecessors pass arguments in their terminators. This keeps SSA construction and dominance-frontier bookkeeping out of the optimizer and makes phi-elimination a simple parallel-copy insertion.
- Textual form (`--emit=ir`, `.vir`) is stable, line-oriented and parseable; the listing below is a **VIR dump** (a `text` fence, not Vetra source).

```text
# Source:  if (reading > threshold) { trigger_event(101); } else { count += 1; }
fn @classify(f32 %reading, f32 %threshold, ptr<i32, tier2> %count_ptr) -> void {
bb0:
  %cmp = fcmp.ogt f32 %reading, %threshold        # ordered greater-than: false if either operand is NaN
  br %cmp, bb_true, bb_false

bb_true:
  call @trigger_event(i32 101)
  br bb_join

bb_false:
  %c0 = load i32, %count_ptr  !align 4 !noalias
  %c1 = add.ovf i32 %c0, 1                        # overflow-checked in $dev, wrapping in $release
  store i32 %c1, %count_ptr
  br bb_join

bb_join:
  term.ret                                        # VIR terminator; the source-level keyword is `$ret`
}
```

## 3.2 First-Class Domain Representations in IR
The IR explicitly retains domain constructs (so passes can reason about them before they are lowered to machine primitives):
- Buffer Shifts: `buf.shift.left %buf, %elements` or `buf.rot.right %buf, %elements`.
- Traffic Controller Queuing: `tc.route %tc_handle, %packet, priority 0`.
- Memory Barriers: `fence.load`, `fence.store`, `fence.full`.
- Cache Operations: `cache.prefetch %ptr, level 1, intent read`, `cache.clwb %ptr`, `cache.stream_store %ptr, %val`.
- Secret-handling: `ct.select %mask, %a, %b` (never lowered to a branch), `mem.wipe %ptr, %len` (`side_effect=always`, never deleted or merged).
- Asynchrony: `async.spawn @fn(...) -> handle<T>`, `async.await %h`, `async.ack %h`, `intr.raise %vec` (top-half only synchronous).
- `$vmem`: `vmem.alloc tier2, %size, align 64`, `vmem.free`, `vmem.migrate %ptr, tier1` (ASYNC), `vmem.pin`/`vmem.unpin` (page-table commit = SYNC-GATE).

## 3.3 State Machine Lowering (The State Struct Invariant)
- Every state machine model lowers each state directly as a memory block typed by its individual `$struct`.
- State transitions compile to atomic pointer/struct replacements of the active state pointer, ensuring zero allocation overhead during runtime state advancement (the commit is a single CAS: the SYNC-GATE of [`state-machines.md`](../conventions/state-machines.md) Section 1.6.2).
- Form G guards lower to a guarded chain (`O(k)`); when all guards of one source state are equality tests on one discriminant the compiler emits a jump table (`O(1)`), as stated in the state-machine document.
- Reachability is verified at compile time; an unreachable `$state_*` is reported (`E4000`-range) and not emitted.

## 3.4 VIR Instruction Catalog

| Group | Instructions | Semantics notes |
| :--- | :--- | :--- |
| Integer arithmetic | `add`, `sub`, `mul`, `udiv`, `sdiv`, `urem`, `srem`, with flags `.nsw`/`.nuw` (no signed/unsigned wrap = UB-free *poison* is **not** used: violation traps in `$dev`, wraps in `$release`), `.ovf` (checked), `.wrap`, `.sat` | no undefined behaviour: every flag has a defined result in each profile |
| Wide integer | `mul.wide`, `add.carry`, `sub.borrow`, `mulhi`, multi-limb `intN`/`uintN` expansions for `N > 64` | lowered to `adc`/`sbb`/`mulx`/`adcs`/`umulh` chains |
| Bitwise / shifts | `and`, `or`, `xor`, `not`, `shl`, `lshr`, `ashr`, `rotl`, `rotr`, `popcnt`, `clz`, `ctz`, `bswap`, `bitrev`, `bext`/`bdep` | shift count `>= width` is defined (result `0`/sign) in `$release`, trap in `$dev` |
| Floating point | `fadd`, `fsub`, `fmul`, `fdiv`, `frem`, `fma`, `fneg`, `fabs`, `fsqrt`, `fcmp.<pred>`, `fcvt`, with `fast`/`contract` flags | default IEEE-754 strict (no reassociation, no FMA contraction unless `contract` or `$fenv` permits) |
| Conversions | `trunc`, `zext`, `sext`, `fptoui`, `fptosi` (saturating variants `.sat`), `uitofp`, `sitofp`, `bitcast`, `ptrtoint`, `inttoptr` (`$unsafe`) | float-to-int out-of-range is *defined* (`.sat` or trap), never UB |
| Memory | `load`, `store` with `align`, `volatile`, `nontemporal`, `atomic <order>`; `gep` (element/field address); `memcpy`, `memmove`, `memset`; `alloca` (frame), `vmem.alloc` | regions annotated for alias analysis |
| Atomics | `atomic.load/store/xchg/cmpxchg/rmw.{add,sub,and,or,xor,nand,min,max}` with `relaxed/acquire/release/acqrel/seqcst` (`consume` = alias of `acquire`), `fence.<order>` | lowering table in Sections 5.7/6.7 |
| Control | `br`, `switch`, `term.ret`, `term.unreachable`, `call`, `invoke` (call with unwind edge), `tailcall`, `resume` (unwinding) | `invoke` carries the landing-pad block (two-phase unwinding) |
| Vector | `vec.splat`, `vec.extract`, `vec.insert`, `vec.shuffle`, `vec.reduce.<op>`, `vec.gather`, `vec.scatter`, `vec.maskedload`, `vec.maskedstore`, `vec.select`; scalable forms `svec<T, vscale>` | `svec` lowers to SVE2/RVV; fixed vectors to SSE/AVX/NEON |
| Domain | `buf.*`, `tc.*`, `cache.*`, `fence.*`, `async.*`, `intr.*`, `vmem.*`, `ct.select`, `mem.wipe`, `stmac.step`, `chan.send/recv`, `routine.spawn/yield` | see Section 3.2 |
| Debug/meta | `dbg.value`, `dbg.declare`, `!loc`, `!align`, `!noalias`, `!range`, `!nonnull`, `!tier` | metadata never changes semantics except `!noalias`/`!range` assertions (verified by `--sanitize`) |

> **PENDING CONVENTION (R2-B4-17)**: this document uses attribute spellings that the conventions do not list: `@pure`, `@used`, `@hot`, `@no_mono`, `@fast_math`, `@launch_bounds`-style launch hints, and symbolic compile diagnostics without registry numbers (`E_AMBIGUOUS_IMPORT`, `E_COHERENCE_OVERLAP`, `E_RECURSIVE_INFERENCE`, `E_EXPANSION_LIMIT`, `E_MONO_RECURSION`, `W_INFER_DEFAULTED`, `W_OPT_FUNCTION_TOO_LARGE`). They follow upstream precedent (`__attribute__((pure))`, `#[used]`, `#[cold]`, `-ffast-math` scoping) and are listed in `gaps/B4.md`; the `ERR_COMP_*` enum of Section 16.4 is the only numbered family added here.

## 3.5 VIR Types
`i1`, `i8`..`i128` (wider as `iN` multi-limb), `f16`, `bf16`, `f32`, `f64`, `f80` (x87, SysV only), `f128`, `ptr<T, tierK>` (typed pointer with `$vmem` tier tag `0..5`; the tag is an *abstract* annotation, the 256-bit pointer format of [`memory-safety.md`](memory-safety.md) is a lowering detail), `vec<T, N>`, `svec<T, vscale>`, `struct {…}` (laid out by `@repr`), `array<T, N>`, `handle<T>`, `void`, `never`. Tier aliases (`$tier1_hbm`, `$tier1_secure_sram`, `$tier3_nvme`, ...) are resolved to canonical tiers (`tier0`..`tier5`) before VIR construction using the alias table of the conventions; the IR never carries a seventh tier.

## 3.6 VIR Verifier
Run after every pass in `--verify-ir` (default in `$dev` and in `$bootstrap`): (1) SSA dominance (every use dominated by its definition; block-parameter arity/type match at every edge); (2) type consistency of every instruction; (3) terminator discipline (exactly one terminator per block, no code after it); (4) no critical-edge hazards where a pass requires split edges; (5) region/alias metadata sanity (a `noalias` pointer is not passed twice to one call); (6) `$const_time` regions contain no `br` on a `secret` value and no secret-indexed `gep` (re-check after optimization); (7) `mem.wipe`/`ct.select` survive (count monotonic non-decreasing for `side_effect=always`); (8) tier tags legal for the target (`tier1` requires a device); (9) every `invoke` unwind edge reaches a landing pad or `resume`. A verifier failure is the ICE `ERR_COMP_IR_VERIFY_FAILED` and writes a reproducer bundle (Section 16.3).

## 3.7 IR Levels & File Formats
| Level | Name | Properties | Typical passes |
| :--- | :--- | :--- | :--- |
| HIR | high-level IR | typed per-function working data desugared (loops, `?`, `$match`, `$await`), generics instantiated | monomorphization, decorator expansion, `$stmac` lowering |
| MIR | mid-level SSA CFG | VIR with borrow-checker facts, drop elaboration (`$drop` calls explicit), unwind edges | borrow-check, drop elaboration, inlining |
| LIR | low-level target-aware VIR | `vec` widths and `ptr` tiers resolved for the target, calling convention lowered, `gep` folded into addressing-mode candidates | instruction selection input |
| MC | machine IR | virtual-register machine instructions | scheduling, regalloc, emission |

Files: `.vir` (textual VIR, `--emit=ir`), `.virb` (binary VIR, LEB128-encoded, content-hashed; used by the cache and by LTO), `.vobj` (relocatable object container, `--emit=obj`), `.vlib` (metadata + objects for `$import`), `.vdep` (import-closure record), `.vprof` (profile counters). The binary VIR schema is versioned (`virb_version`); a reader rejects a newer major version (`ERR_COMP_CACHE_CORRUPT`).

> **See also (VBF)**: the portable, canonical, target-erased serialization profile of MIR-level VIR that sealed binaries carry instead of source, and that the VRE lowers on another OS or CPU, is specified in [`../platform/vbf/2-relation-to-vir-vmar-and-conversions.md`](../platform/vbf/2-relation-to-vir-vmar-and-conversions.md) (VBF is distinct from the private `.virb` cache format). A VBF 2.0 module is **nameless**: the writer lowers MIR to an entity table (functions, globals, variant sets, imports, with uids assigned by a canonical traversal) and a flow table of function bodies, and stores no type, function or module names. Consequence for Section 9.3: the canonical `$typeid` hash derived from a type name is computed by the front end at compile time and carried as an 8-byte constant in the module's constant pool; VBF stores no name for it ([`../platform/vbf/16-libraries-modules-and-linking.md`](../platform/vbf/16-libraries-modules-and-linking.md) Section 7; **PENDING CONVENTION R14-VBF2-17**: Section 9.3 itself is not yet reworded).

---

# 4. TARGET-INDEPENDENT OPTIMIZATION PASSES

The mid-end optimizer executes sequential optimization passes (each is a pure function `VIR function -> VIR function` except module passes):

## 4.1 Classical Reductions
- **Dead Code Elimination (DCE)**: Prunes unreachable blocks and unused instruction values; *aggressive* DCE (ADCE) marks live from side effects (`mem.wipe`, `fence`, atomic, `call` to non-`@pure`, volatile) so dead computation cycles are removed too.
- **Common Subexpression Elimination (CSE) / Global Value Numbering (GVN)**: Merges duplicate evaluations into shared SSA nodes (dominator-tree-based, includes redundant-load elimination guided by region metadata).
- **Loop-Invariant Code Motion (LICM)**: Hoists static calculations outside loop headers (loads only when no aliasing store in the loop and the loop is guaranteed to execute or the load is `dereferenceable`).
- **Constant Folding & Propagation**: Evaluates compile-time expressions (e.g. bit-shifts, constants `pi`, `tau`, `e`); sparse conditional constant propagation (SCCP) removes branches on constants.
- **Further scalar passes**: instruction combining/peephole (algebraic identities, strength reduction `x*2^k -> shl`, division by constant -> multiply-high sequences), `mem2reg`/SROA (scalar replacement of aggregates, promotes `alloca` to SSA values), jump threading, tail-call elimination (self tail calls; mutual guaranteed TCO is not provided), branch folding, block merging/layout (hot/cold splitting from PGO), bounds-check elimination (range analysis proves `i < len` or hoists the check out of loops), induction-variable simplification and widening, load/store forwarding, dead-store elimination, global DCE and tree-shaking of unused `$export`-less items.

## 4.2 Auto-Vectorization & SIMD Broadening (SIME Optimization)
- Scans `for` loops and SIME bulk blocks.
- Identifies independent contiguous array operations and widens scalar instructions into SIMD vector operations:
  - 128-bit vectors on basic architectures.
  - 256-bit vectors on AVX2 / NEON.
  - 512-bit vectors on AVX-512 / ARM SVE2.
- **Loop vectorizer**: legality via dependence analysis (distance vectors from affine subscripts; reductions recognised for `+ * & | ^ min max` with the reassociation rule that FP reductions are vectorized only under `contract/fast` or `$fenv` permission, integer reductions always); cost model compares scalar vs vector latency on the target's scheduling model (`--mcpu`); remainder handled by masked tail (AVX-512 opmask, SVE `whilelo`) or scalar epilogue.
- **SLP vectorizer**: bottom-up packing of isomorphic independent statements in a basic block (e.g. 4-wide `float32` stencil) with shuffle cost accounting.
- **Interleaved accesses and gathers**: strided loads become `vec.shuffle` sequences or `vec.gather` only when the cost model says gather beats scalar (gather is slow on pre-Skylake and non-SVE Arm).
- Vector width is a *target decision*: `--mcpu=znver4` allows 512-bit with `AVX-512` double-pumped on 256-bit units (prefers 256-bit for some kernels, cost-model driven), `neoverse-v2` selects SVE2 vector-length-agnostic code (Section 6.6).

## 4.3 Cache-Topology Aware Optimization
- Uses `$cache` topology metadata defined in the program to optimize memory access:
  - Injects `prefetch` instructions ahead of compute loops at a distance matching memory bus latency ($distance = \text{latency} \times \text{bandwidth}$ in lines; e.g. `80 ns * 25 GB/s / 64 B = 31` lines ahead).
  - Aligns critical `$struct` declarations to 64-byte or 128-byte cache line boundaries to prevent false sharing across concurrent threads (128 B on Apple M-series and POWER, 64 B on x86-64 and most Arm; adjacent-line prefetchers make 128 B the safe padding on Intel).
  - Blocks (tiles) loop nests for the cache sizes in `$cache` (loop interchange + tiling for `matmul`/stencil patterns).

## 4.4 Non-Temporal Streaming Store Insertion
- Detects large contiguous buffer writes that exceed L2/L3 cache capacities (threshold: `> 0.75 * LLC / threads` by default).
- Converts standard stores into non-temporal streaming stores (`stream_store`), writing directly to RAM via Write-Combining (WC) buffers and preserving hot L1/L2 cache data. A trailing `sfence` (x86) / `dmb ishst` (Arm) is inserted before any subsequent synchronizing store so streamed data is visible in order.

## 4.5 Traffic Controller Arbitration & Barrier Elision
- Analyzes pipeline flow graphs. If two pipeline stages execute on the same thread without concurrent writers, intermediate memory barriers (`mfence` / `dmb`) are safely elided. On x86-64 (TSO) an `acquire`/`release` fence lowers to nothing at all (compiler barrier only); only `seqcst` store->load ordering needs `mfence`/`xchg`.

## 4.6 Unified Virtual Memory ($vmem) Tier Placement & Borrow Optimization
- **Static Tier Assignment**: The mid-end compiler analyzes variable access frequency, tensor dimensions, and compute kernel requirements, assigning allocations to optimal `$vmem` hardware tiers (the six canonical tiers of [`containers-and-constants.md`](../conventions/containers-and-constants.md)):
  - Hot scratch (loop tiles, accumulators, GPU shared memory/SRAM) is tagged for Tier 0 (`$tier0_cache`).
  - Latency-critical matrix buffers are tagged for Tier 1 (GPU HBM3 VRAM, `$tier1_vram`).
  - General streaming collections are tagged for Tier 2 (Host DDR5 DRAM, `$tier2_dram`) - the default.
  - Large, pooled or shared far data is tagged for Tier 3 (CXL-attached memory, `$tier3_cxl`; remote/RDMA memory is reached as a Tier 3 pool or a fabric extension, not a seventh tier).
  - Cold archival data is tagged for Tier 4 (ZRAM compressed pool, `$tier4_zram`) or Tier 5 (Direct NVMe / persistent arrays, `$tier5_storage`).
  Tier hints (`@tier_hint(...)`) override the heuristic; a hint that is impossible on the target (Tier 1 with no device) is a warning and falls back to Tier 2. Secret-labelled data is *never* placed in `$tier4_zram`/`$tier5_storage` (`ERR_SECENG_SECRET_TIER`, [`security-and-cryptography.md`](security-and-cryptography.md)). Tier moves chosen statically are emitted as `vmem.migrate` (ASYNC).
- **Borrow-Check Elision**: Because the compile-time borrow-checker enforces exclusive ownership (`$own`) and single mutable borrows (`$mut_ref`), the optimizer safely eliminates mutex locks, atomic synchronization overhead, and redundant pointer defensive copies across threads (`noalias` on every `$mut_ref` and every `$own` parameter).
- **Cache-Bypass Non-Temporal Stores**: Emits streaming store instructions (`$stream_store`) directly targeting main memory or storage when writing large buffers, preserving Tier 0 CPU/GPU cache lines for hot code.

## 4.7 Inlining, Devirtualization & Escape Analysis
- **Inliner**: bottom-up over the call-graph SCC DAG with a cost model (`inline-threshold`, CLI Section 3.3.2); `@inline(always)`, `@inline(never)`, `@cold`; `$nano_routine` bodies marked `@tc_priority(p0)` are inlined into their dispatcher; inlining decisions are deterministic (cost ties broken by symbol order). Recursion: a function is never inlined into itself; mutually recursive SCCs are inlined at most one level.
- **Devirtualization**: `dyn Trait` and `$cls` virtual calls are resolved when the receiver's concrete type is known (class-hierarchy analysis over the closed world of the LTO unit; RTTI `TypeInfo` hash compare guard for speculative devirtualization with PGO).
- **Escape analysis & stack allocation**: heap allocations (`Box`, `$list` growth buffers) that do not escape are placed in the frame or in the arena; `Shared[T]` whose count never exceeds one is un-counted. Allocation merging coalesces adjacent `slab` allocations of one lifetime.
- **Drop elaboration & unwinding**: `$drop` calls are made explicit on all exits (normal, `?`, panic unwind edges); in `panic = abort` builds unwind edges and landing pads are removed entirely (code-size win).

## 4.8 Loop Transformations
Unrolling (full for small constant trip counts, partial by the cost model, runtime unrolling with remainder), peeling (to hoist first-iteration checks), fusion/fission, interchange and tiling for dense nests, unswitching (hoisting loop-invariant branches), induction-variable strength reduction, loop-closed SSA form maintenance, software prefetch insertion, and software modulo pipelining for `@pipeline` loops (Section 12). Loop nests annotated `$for_par` / `$par_for` are lowered to `$worker_pool` task graphs with chunking (`grain` chosen from cache size).

## 4.9 Pass Schedule per Optimization Level

| `-O` level | Profile default | Passes enabled |
| :--- | :--- | :--- |
| `-O0` | `$dev` | none except mandatory lowering (drop elaboration, `$stmac`/`$pl` lowering, verifier); register allocation = fast local allocator; debug info full |
| `-O1` | | `mem2reg`/SROA, SCCP, DCE, simple CSE, branch folding, inliner for `@inline` + tiny callees; linear-scan allocation |
| `-O2` | `$release` | `-O1` + GVN, LICM, jump threading, loop unrolling (conservative), bounds-check elimination, tail calls, loop vectorizer, devirtualization, escape analysis; second-chance bin-packing allocation |
| `-O3` | `$release` (perf) | `-O2` + aggressive inlining, SLP vectorizer, loop interchange/tiling/unswitching, `--mcpu`-specific scheduling, graph-coloring allocation (Section 5.2) |
| `-Os` / `-Oz` (`-C opt-level=s/z`) | `size_opt` | `-O2` without unrolling/vectorizer widening, outlining of repeated sequences (function merging), `rep movs` for memcpy, `-Oz` also prefers `push`/`pop` encodings and short branches |
| `-Ofast` | (not provided) | N-A: fast-math as a *global* flag is not provided; FP contraction/reassociation is scoped with `contract`/`$fenv`/`@fast_math` on items so it can never silently apply to `$const_time` code |

## 4.10 Link-Time Optimization & Profile-Guided Optimization
- **LTO**: `--lto=off|thin|full` (CLI): `thin` summarizes each module (function sizes, call edges, import candidates) and imports small hot functions across modules in parallel; `full` merges all VIR into one module (whole-program SSA). The older spelling `--lto=fat` is accepted as an alias of `full`. Output determinism is preserved by sorted merge order.
- **PGO**: `--pgo-gen <dir>` inserts edge counters (spanning-tree minimised) writing `.vprof`; `--pgo-use <file>` consumes them for block layout (hot/cold split), inlining, indirect-call promotion, loop unrolling and vectorization decisions; `--sample-profile <file>` accepts `perf`/AutoFDO samples. Profile data is part of the cache key.

---

# 5. CISC ARCHITECTURE BACK-END CODE GENERATION (x86-64 / AMD64)

- **Target Architecture**: Complex Instruction Set Computer (CISC).
- **Key Characteristics**: Variable-length instruction encodings (1 to 15 bytes), register-to-memory and memory-to-register arithmetic, rich addressing modes (`[base + index * scale + displacement]`), flags register (`RFLAGS`), strongly-ordered **TSO** memory model (only store->load reordering is architecturally visible).
- **Feature levels** (`--mcpu` / `-C target-cpu`): `x86-64` (baseline SSE2), `x86-64-v2` (SSE4.2, POPCNT, CX16), `x86-64-v3` (AVX2, BMI1/2, FMA, MOVBE, LZCNT), `x86-64-v4` (AVX-512 F/BW/CD/DQ/VL), plus named cores (`znver4`, `sapphirerapids`, ...). Selecting an instruction the level lacks is never emitted; runtime dispatch is the library's job (`HardwareCryptoCaps`-style), not the compiler's.

## 5.1 Instruction Selection
Selection works on LIR with **bottom-up DAG tiling** per basic block (maximal-munch with a cost-weighted pattern table, BURS-style): patterns fold `gep + load` into a single scaled-index memory operand, `load + op` into register-memory forms, `mul + add` into `lea`, `x*3/5/9` into `lea`, `cmp + br` into `cmp/test + jcc`, `cmp + select` into `cmovcc`/`setcc`, `a & ~b` into `andn` (BMI1), `rotl` into `rol` (or, for a constant count `n`, `rorx dst, src, 64-n` / `32-n` with BMI2: there is no `rolx`, so a left rotate is encoded as a right rotate by the complement), shifts-by-variable into `shlx/shrx/sarx` (no flag writes, no `CL` constraint), `popcnt/lzcnt/tzcnt/bsf/bsr`, and fused multiply-add `vfmadd{132,213,231}`. Division by constant uses magic-number multiply-high (`mul`/`mulx` + shifts); division by variable uses `div/idiv` with a guarded zero/overflow check emitted per the profile. After selection a peephole pass removes redundant `mov`s, `test` after flag-setting ops, and `xor reg,reg` zeroing idioms (dependency-breaking).

## 5.2 Register Allocation Strategy
The x86-64 backend allocates virtual registers across hardware registers. The allocator is **selected by optimization level** (this reconciles earlier statements of "graph-coloring" in this section and "linear-scan `O(n log n)`" in Section 16.2): `-O0`/`-O1` and the JIT tiers use **linear scan** (second-chance bin-packing, `O(n log n)`, one pass, fast compile); `-O2` uses **second-chance bin-packing with live-range splitting**; `-O3` uses **iterated graph-coloring** (Chaitin-Briggs with George-Appel coalescing, `O(n^2)` worst case, bounded by a node limit after which it falls back to bin-packing). Tie-breaking is by virtual-register number so output is deterministic (Section 1.5). Spill-slot sharing uses interval coloring; rematerialization is preferred over spilling for constants and `lea`-derived addresses; secret-labelled spills go to the wiped secret stack arena.
- **General-Purpose Registers (64-bit)**:
  - `RAX`: Accumulator, arithmetic results, primary return register.
  - `RBX`: Callee-saved base register.
  - `RCX`: Counter for loops and shifts, 4th argument (System V) / 1st argument (Windows).
  - `RDX`: Data register for mul/div, 3rd argument (System V) / 2nd argument (Windows).
  - `RSI`: Source index, string/memory operations, 2nd argument (System V).
  - `RDI`: Destination index, string/memory operations, 1st argument (System V).
  - `RBP`: Stack frame base pointer (callee-saved); kept as frame pointer when `force-frame-pointers=on` (profiling builds), otherwise allocatable.
  - `RSP`: Stack pointer (strictly 16-byte aligned before function calls).
  - `R8 - R15`: Extended general-purpose registers. In Vetra-internal routines `R15` is **pinned** as the routine-context register (active `$tc` worker/routine control block, [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) Section 3.6) and is not allocatable; FFI stubs save/restore it.
- **Vector & Floating-Point Registers**:
  - `XMM0 - XMM15`: 128-bit SSE/AVX registers (single/double float scalars and vectors).
  - `YMM0 - YMM15`: 256-bit AVX2 vector registers.
  - `ZMM0 - ZMM31`: 512-bit AVX-512 vector registers with opmask registers `K0 - K7` (`K0` cannot be used as a write mask).
  - x87 `ST0-ST7` only for `f80` (`long double` interop); `AMX` tile registers `TMM0-TMM7` for tensor kernels (`ldtilecfg`, `tileloadd`, `tdpbf16ps`) allocated by a dedicated tile allocator.
- **Calling-convention register constraints** are modeled as pre-colored live ranges at call sites; caller-saved vector registers (`XMM6-15` are callee-saved on Win64 only) influence cost.

## 5.3 Arithmetic & Memory Instruction Lowering
CISC addressing modes allow complex memory dereferences in a single machine instruction. Worked example (the source is Vetra; the lowering is given as a table, not an assembly listing):

```vetra
# Vetra:
$var: int32 dest_val <- array_base[index * 4 + 32] + offset;
```

| Step | VIR | x86-64 (`RDI = array_base`, `RSI = index`, `EDX = offset`) |
| :-: | :--- | :--- |
| address | `%p = gep %array_base, (%index * 4 + 32)` | folded into the operand: `[rdi + rsi*4 + 32]` (scale `4`, displacement `32`) |
| load + add | `%v = load i32, %p`; `%r = add i32 %v, %offset` | `mov eax, dword ptr [rdi + rsi*4 + 32]` then `add eax, edx` (or one `add edx, dword ptr [...]` register-memory form) |
| result | `%r` | `EAX` (return/dest register); 32-bit writes zero the upper half of `RAX` implicitly |

Other lowering rules: 32-bit operations are preferred over 64-bit when the value is known to fit (smaller encoding, implicit zero-extension); `movzx`/`movsx`/`movsxd` for widening loads; `imul r, r/m, imm` for constant multiply; flags-producing arithmetic feeds `jcc` without a separate `cmp` when the VIR `add.ovf`/`sub.ovf` result is consumed by a branch (`jo`/`jc`); wide (`intN`, `N > 64`) arithmetic expands to `add/adc/sbb`, `mulx`/`adcx`/`adox` chains.

## 5.4 Comparison & Branch Lowering
Vetra's comparison and jump keywords lower directly to x86 status flags (ZF, CF, SF, OF, PF):

| Language Keyword | x86 Instruction | Condition Flag Checked | Operational Semantics |
| :--- | :--- | :--- | :--- |
| `cmp a, b` | `cmp rax, rbx` | Sets ZF, CF, SF, OF, PF | Evaluates `rax - rbx` |
| `jz <label>` | `je .L_target` | `ZF == 1` | Jump if Equal / Zero |
| `jnz <label>` | `jne .L_target` | `ZF == 0` | Jump if Not Equal / Not Zero |
| `jc <label>` | `jb .L_target` | `CF == 1` | Jump if Below / Carry (unsigned) |
| `jnc <label>` | `jae .L_target` | `CF == 0` | Jump if Above or Equal / Not Carry |
| `jp <label>` | `jns .L_target` | `SF == 0` | Jump if Positive (Sign flag clear) |
| `jn <label>` | `js .L_target` | `SF == 1` | Jump if Negative (Sign flag set) |
| `jpe <label>` | `jp .L_target` | `PF == 1` | Jump if Parity Even |
| `jpo <label>` | `jnp .L_target` | `PF == 0` | Jump if Parity Odd |
| `jmp <label>` | `jmp .L_target` | None | Unconditional Jump |
| `call <subroutine>` | `call target` | Pushes RIP onto stack | Transfers control to routine |
| `ret` | `ret` | Pops RIP from stack | Returns to caller |
| `hlt` | `hlt` | Privileged / Core Halt | Halts processor core (Ring-0 only; user-mode `hlt` is a `#GP` fault, rejected at compile time outside `$baremetal`/Ring-0 code) |

> Note: the Vetra keyword `jp` means "jump if **p**ositive" (sign flag), *not* x86 `jp` (parity); the parity jumps are `jpe`/`jpo`. The table above is therefore deliberately a keyword mapping, not an x86 mnemonic identity.

### 5.4.1 Typed comparison lowering (what `$if (a < b)` becomes)

| Operand type | VIR predicate | x86-64 condition (after `cmp a, b`) | AArch64 condition (after `cmp a, b`) |
| :--- | :--- | :--- | :--- |
| signed integer `<`, `<=`, `>`, `>=` | `slt`, `sle`, `sgt`, `sge` | `jl`, `jle`, `jg`, `jge` (SF != OF, ZF or SF != OF, ...) | `b.lt`, `b.le`, `b.gt`, `b.ge` |
| unsigned integer `<`, `<=`, `>`, `>=` | `ult`, `ule`, `ugt`, `uge` | `jb`, `jbe`, `ja`, `jae` (CF, ZF) | `b.lo`, `b.ls`, `b.hi`, `b.hs` |
| equality | `eq`, `ne` | `je`, `jne` | `b.eq`, `b.ne` |
| overflow of `add.ovf`/`sub.ovf` (signed) | `ovf` | `jo` / `jno` | `b.vs` / `b.vc` |
| carry of unsigned `add`/`sub` | `carry` | `jc` / `jnc` | `b.cs` / `b.cc` |
| float ordered `==`, `<`, `<=`, `>`, `>=` | `oeq`, `olt`, `ole`, `ogt`, `oge` | `ucomiss/ucomisd` + `jp` (unordered -> false) combined with `je`/`jb`/`jbe`/`ja`/`jae` (swap operands for `<`/`<=` so only `ja`/`jae` are needed) | `fcmp` + `b.eq`, `b.mi`, `b.ls`, `b.gt`, `b.ge` (unordered sets `C=1,V=1`, which makes `mi/ls/gt/ge/eq` all false) |
| float `!=` / unordered-or-equal | `une`, `uno` | `jne` OR `jp` (two branches), `jp` for `uno` | `b.ne` (true for unordered), `b.vs` for `uno` |
| 128-bit wide integer compare | `ult`, `slt` on `intN` | `cmp lo` / `sbb hi` borrow chain then `jb`/`jl` | `cmp lo` / `sbcs hi` then `b.lo`/`b.lt` |

NaN handling is the main source of mis-lowering: `x != x` must lower to the *unordered* test, not to the negation of an *ordered* equality shortcut; the verifier's `fcmp` predicates are therefore always explicit (`o*` vs `u*`).

## 5.5 Shift & Rotate Micro-Operations Lowering
| Language Operator | x86-64 Machine Instruction | Operational Mechanism |
| :--- | :--- | :--- |
| `LS reg, count` / `<&s` | `shl rax, cl` (or `shlx rax, rbx, rcx` with BMI2) | Shift Left (zero-fill LSB) |
| `RS reg, count` / `>&s` | `shr rax, cl` (or `sar` signed; `shrx`/`sarx`) | Shift Right (zero-fill / sign-extend MSB) |
| `LR reg, count` / `<&r` | `rol rax, cl`; constant count `n` with BMI2: `rorx rax, rbx, 64-n` (`rorx` is right-rotate only, takes an imm8, leaves flags untouched; 32-bit form uses `32-n`) | Rotate Left through circular bit cycle |
| `RR reg, count` / `>&r` | `ror rax, cl` | Rotate Right through circular bit cycle |
| Double Shift | `shld rax, rbx, cl` / `shrd` | 64-bit double register shift left/right (wide-integer shifts) |
| Variable shift count `>= width` | explicit `cmp`+`cmov` clamp (x86 masks the count to 5/6 bits, so `x << 64` would be `x << 0`) | Vetra defines the result as `0` (`$release`) or a trap (`$dev`) |

## 5.6 Memory Ordering, Fences & Cache Controls Lowering
| Language Instruction | x86-64 Machine Instruction | Hardware Operational Mechanism |
| :--- | :--- | :--- |
| `lfence` | `lfence` | Serializes load pipeline; drains speculative reads (also a speculation barrier, Spectre v1 mitigation) |
| `sfence` | `sfence` | Orders non-temporal/WC stores; flushes Write-Combining (WC) buffers |
| `mfence` | `mfence` | Full memory barrier ordering both loads and stores (a locked instruction such as `lock or [rsp], 0` is often faster and equivalent for ordering) |
| `clflush(&ptr)` | `clflush byte ptr [rax]` (or `clflushopt`) | Evicts cache line from all cache levels back to RAM |
| `clwb(&ptr)` | `clwb byte ptr [rax]` | Writes back dirty line to RAM while retaining it clean (persistent-memory durability, followed by `sfence`) |
| `stream_store` | `vmovntdq [rdi], zmm0` (`movntdq` for 128-bit `xmm`, `vmovntdq` for `ymm`/`zmm`; `movnti` for scalar) | Non-temporal streaming store bypassing L1/L2 caches; operand must be vector-aligned |
| `prefetch` | `prefetcht0 [rax]` | Prefetches cache line into L1 data cache |
| `prefetch ($locality: $nta)`| `prefetchnta [rax]` | Prefetches into non-temporal buffer avoiding L1/L2 pollution |
| `prefetch ($locality: $t1/$t2)` | `prefetcht1` / `prefetcht2` | L2 / L3 hints |
| `pause` (spin hint) | `pause` | reduces power and memory-order mis-speculation in spin loops (`~140` cycles on Skylake-X+) |
| speculation barrier | `lfence` (Intel/AMD with `LFENCE` serializing) | used by `$hardened` profile ([`security-and-cryptography.md`](security-and-cryptography.md) Section 6) |

Correction (round 2): the previous text listed `movntdq [rdi], zmm0`; `movntdq` is the SSE2 128-bit form (`xmm`), the 256/512-bit encodings are `vmovntdq` (VEX/EVEX).

## 5.7 Atomic Operations Lowering (memory model: x86 TSO)

| VIR operation | x86-64 lowering | Notes |
| :--- | :--- | :--- |
| `atomic.load relaxed/acquire/seqcst` | plain `mov` | TSO gives acquire for free; `seqcst` load is also plain `mov` (the store carries the fence) |
| `atomic.store relaxed/release` | plain `mov` | |
| `atomic.store seqcst` | `xchg [mem], reg` (implicit `lock`) | (or `mov` + `mfence`) |
| `atomic.xchg` | `xchg [mem], reg` | always implicitly locked |
| `atomic.rmw.add/sub` | `lock xadd [mem], reg` (result used) / `lock add` (result unused) | `inc/dec` forms avoided for flag-merge reasons |
| `atomic.rmw.and/or/xor` | `lock and/or/xor` if the result is unused; else `cmpxchg` loop | |
| `atomic.rmw.min/max/nand` | `cmpxchg` loop | |
| `atomic.cmpxchg` (8..64-bit) | `lock cmpxchg [mem], reg` (`RAX` holds expected) | |
| `atomic.cmpxchg` 128-bit | `lock cmpxchg16b [mem]` (needs `CX16`, `x86-64-v2`; 16-byte aligned) | used by the `__pipeline__` slot commit |
| `fence acquire/release/acqrel` | no instruction (compiler barrier only) | |
| `fence seqcst` | `mfence` / `lock or dword ptr [rsp], 0` | |
| `fence` for `clwb`/NT stores | `sfence` | |
| `routine.yield` / spin wait | `pause` | |

## 5.8 Calling Conventions & Stack Frame Synthesis
- **System V AMD64 ABI (Linux, macOS, BSD)**:
  - Integer arguments: `RDI`, `RSI`, `RDX`, `RCX`, `R8`, `R9`.
  - Floating-point arguments: `XMM0` through `XMM7`.
  - Return values: `RAX` (integer), `XMM0` (float); `RAX:RDX` and `XMM0:XMM1` for 128-bit/pairs; hidden pointer in `RDI` for `MEMORY`-class aggregates.
  - Callee-saved: `RBX`, `RSP`, `RBP`, `R12`, `R13`, `R14`, `R15`.
  - Red zone: 128 bytes below `RSP` available to leaf functions (**not used** by Vetra-internal code: async preemption safety; used only in `$extern "C"` stubs when beneficial).
- **Microsoft x64 (Windows)**: first four integer args `RCX, RDX, R8, R9`, floats `XMM0-3` (position-shared); 32-byte shadow space; callee-saved `RBX, RBP, RDI, RSI, R12-R15, XMM6-XMM15`; return `RAX`/`XMM0`; unwind via `.pdata`/`.xdata` with prologue unwind codes (`UWOP_PUSH_NONVOL`, `UWOP_ALLOC_LARGE`, `UWOP_SAVE_XMM128`).
- **Stack Alignment**: The stack pointer `RSP` MUST be 16-byte aligned immediately before any `CALL` instruction (32-byte for functions using aligned `ymm` spills with `vmovaps`; the prologue realigns with `and rsp, -32`).
- **Frame layout**: `[ return address ][ saved callee-saved regs ][ spill slots ][ locals/alloca ][ outgoing argument area ]`; the frame size is computed after register allocation; large frames (`> 4 KiB`) probe each page (`stack probes`, `__chkstk` equivalent) before moving `RSP`, so a guard-page overflow is detected rather than skipped.
- **`$routine` split-stack prologue**: `cmp rsp, [r15 + stack_guard_offset]` / `jb morestack_path` (the pinned `R15` replaces the TLS load; compare Section 12.1).
- **Unwinding**: DWARF CFI in `.eh_frame` on ELF/Mach-O targets (`DW_CFA_def_cfa_offset`, `DW_CFA_offset`, `DW_CFA_def_cfa_register`), `.pdata/.xdata` on PE; the personality routine drives the two-phase search/cleanup of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 4; `panic = abort` removes the tables.
- **Tail calls**: sibling calls with `<=` the caller's incoming stack-argument size lower to `jmp`; the Vetra-internal ABI keeps callee-popped arguments off the stack so more calls qualify.

## 5.9 Vector Code Selection & AVX-512 Specifics
SSE2/SSE4.2 `xmm`; AVX/AVX2 `ymm` with VEX 3-operand forms (avoid SSE/AVX transition penalties: `vzeroupper` before calls to non-AVX code and on function exit when upper halves are dirty); AVX-512 uses `EVEX`, masking `{k1}{z}`, embedded broadcast `{1to16}`, embedded rounding `{rn-sae}`; `vpternlogd` fuses any 3-input bitwise function (used by `ct.select` bit-blends and Keccak); `vpcompress`/`vpexpand`, `vpermt2*`, `vgatherdps`/`vscatter` only when profitable; license-based downclock on pre-Ice Lake Intel is modeled (`--mcpu=skylake-avx512` prefers 256-bit vectors unless loop trip count is large). AMX tile kernels (`tdpbssd`, `tdpbf16ps`) need `arch_prctl(ARCH_REQ_XCOMP_PERM)` permission at startup on Linux (runtime, not compiler, responsibility).

## 5.10 Encoding Notes
Prefixes: legacy (`66`, `F2`, `F3`, segment), `REX` (`0x40-0x4F`: `W`/`R`/`X`/`B` extend operand size and registers), `VEX` (`C5` 2-byte / `C4` 3-byte), `EVEX` (`62`, 4 bytes; compressed `disp8*N`), then opcode (1-3 bytes), `ModRM`, `SIB`, displacement (1/4 bytes), immediate (1/2/4/8). Instruction length is capped at 15 bytes (a longer sequence via redundant prefixes raises `#GP`; the assembler never pads with prefixes, only with multi-byte `nop`s `0F 1F /0` for alignment). Branch relaxation chooses `rel8` vs `rel32` iteratively until a fixed point (monotone growth guarantees termination). Hot loop heads are aligned to 16/32 bytes (`-C` `align-loops`), jump targets avoid crossing 32-byte boundaries on Intel cores with the JCC-erratum (`--mcpu=skylake`..`cascadelake` inserts padding).

---

# 6. RISC ARCHITECTURE BACK-END CODE GENERATION (ARM64 / AARCH64)

- **Target Architecture**: Reduced Instruction Set Computer (RISC).
- **Key Characteristics**: Fixed 32-bit instruction word length, strict **Load-Store architecture** (all data processing instructions operate exclusively on registers; memory access occurs solely via explicit `LDR` and `STR` instructions), weakly-ordered memory model (ARMv8 is *multi-copy atomic* since 8.0 revision, so IRIW anomalies are forbidden).
- **Feature levels**: `armv8-a` baseline (NEON, FP, `LDXR/STXR`), `armv8.1-a` (LSE atomics, RDM), `armv8.2-a` (FP16, DotProd, SHA512/SHA3), `armv8.3-a` (PAuth, `LDAPR`), `armv8.4-a` (DIT, flag manipulation), `armv8.5-a` (BTI, MTE, RNG), `armv9-a` (SVE2 mandatory, `SME` optional), selected via `--mcpu` (`neoverse-v2`, `apple-m3`, `cortex-a78`, ...). x18 is reserved on Apple/Windows targets.

## 6.1 Register Allocation Strategy
The ARM64 backend allocates virtual registers across hardware registers (same allocator selection by `-O` level as Section 5.2):
- **General-Purpose Registers (64-bit `X` / 32-bit `W`)**:
  - `X0 - X7`: Parameter passing and return values (`X0 - X1`).
  - `X8`: Indirect result location pointer (struct return).
  - `X9 - X15`: Temporary caller-saved scratch registers.
  - `X16 - X17`: Intra-procedure-call scratch registers (IP0, IP1) used by veneers/PLT stubs; not allocatable across calls.
  - `X18`: Platform register (reserved on Apple platforms and Windows / TLS pointer); not allocatable on those targets.
  - `X19 - X28`: Callee-saved registers. In Vetra-internal routines `X28` is **pinned** as the routine-context register (counterpart of `R15`, [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) Section 3.6).
  - `X29 (FP)`: Frame Pointer.
  - `X30 (LR)`: Link Register (stores return address for subroutine calls).
  - `SP`: Stack Pointer (must be 16-byte aligned for all loads/stores).
  - `XZR / WZR`: Zero Register (hardwired zero value).
- **SIMD & Floating-Point Registers**:
  - `V0 - V31`: 128-bit vector registers accessible as scalar floats (`S0 - S31` 32-bit, `D0 - D31` 64-bit, `Q0 - Q31` 128-bit quad-word); `V8-V15` low 64 bits (`D8-D15`) are callee-saved.
  - `P0 - P15`: Predicate mask registers for ARM Scalable Vector Extension (SVE / SVE2) (`P0-P7` usable in governing predicates of most instructions); `Z0-Z31` scalable vectors overlaying `V0-V31`; `FFR` first-fault register.

## 6.2 Arithmetic & Load-Store Lowering
Unlike CISC, arithmetic cannot dereference memory directly. Complex memory addressing is broken into explicit address calculation, load, arithmetic, and store (same Vetra source as Section 5.3):

| Step | VIR | AArch64 (`X0 = array_base`, `X1 = index`, `W2 = offset`) |
| :-: | :--- | :--- |
| address | `%p = gep %array_base, (%index * 4 + 32)` | `add x3, x0, x1, lsl #2` (shifted-register add: `X3 = array_base + (index << 2)`); the constant `32` is folded into the load's immediate |
| load | `%v = load i32, %p` | `ldr w4, [x3, #32]` (unsigned scaled 12-bit offset up to `16380` for 32-bit, `ldur` for negatives down to `-256`; `[x0, x1, lsl #2]` register-offset form when no constant) |
| add | `%r = add i32 %v, %offset` | `add w0, w4, w2` |

Constants: `movz`/`movk` sequences up to 4 instructions for 64-bit immediates, `adrp` + `add` for addresses (PC-relative page), logical immediates (`and`/`orr`/`eor` with bitmask-immediates), `mov` aliases of `orr`; conditional ops: `csel/csinc/csinv/csneg/cset/csetm`; compare-and-branch `cbz/cbnz/tbz/tbnz`; `madd/msub/smull/umull/umulh/smulh`; division `sdiv/udiv` (returns 0 on divide-by-zero, no trap: the compiler emits the explicit zero-check required by the profile); bitfield `ubfx/sbfx/bfi/bfxil`, `rbit`, `clz`, `rev`.

## 6.3 Comparison & Branch Lowering
ARM64 evaluates conditions via Condition Flags (N = Negative, Z = Zero, C = Carry, V = Overflow) and branches via conditional branch instructions (`B.<cond>`). Note that on AArch64 `C` after `cmp a, b` means *no borrow* (`a >= b` unsigned) - the **inverse** of the x86 carry flag; the carry-flag keywords below are therefore mapped through the unsigned condition codes, not by copying flag names:

| Language Keyword | ARM64 Instruction | Condition Flag Checked | Operational Semantics |
| :--- | :--- | :--- | :--- |
| `cmp a, b` | `cmp x0, x1` | Sets N, Z, C, V | Evaluates `x0 - x1` |
| `jz <label>` | `b.eq .L_target` (or `cbz x0, .L_target` for a compare with zero) | `Z == 1` | Branch if Equal / Zero |
| `jnz <label>` | `b.ne .L_target` (`cbnz`) | `Z == 0` | Branch if Not Equal / Not Zero |
| `jc <label>` | `b.lo .L_target` (alias `b.cc`) after `cmp` (borrow occurred) | `C == 0` after a subtraction compare (`C == 1` after an addition carry-out: then `b.cs`) | Branch if unsigned Lower (x86 `jb` equivalent) |
| `jnc <label>` | `b.hs .L_target` (alias `b.cs`) | `C == 1` after a compare | Branch if unsigned Higher or Same |
| `jp <label>` | `b.pl .L_target` | `N == 0` | Branch if Plus / Positive |
| `jn <label>` | `b.mi .L_target` | `N == 1` | Branch if Minus / Negative |
| `jmp <label>` | `b .L_target` (`br x16` for indirect) | None | Unconditional Branch (`+-128 MiB` range; farther via veneer `adrp`+`br`) |
| `call <subroutine>` | `bl target` (`blr x16` indirect) | Stores return address in `LR` (`X30`) | Branch with Link (`+-128 MiB`; linker inserts veneers) |
| `ret` | `ret` | Branches to address in `LR` (`X30`) | Return (with PAuth: `retaa`) |
| `hlt` | `wfi` (Ring-0/EL1 idle) or `hlt #0` (debug halt, traps to a debugger at EL0) | Wait For Interrupt / Core Halt | Halts core until interrupt; EL0 `wfi` may trap depending on `SCTLR_EL1.nTWI` |

The earlier text mapped `jc`->`b.cs`/`b.lo` with "(`C == 1` (or `C == 0`))"; the unified rule is: after `cmp a, b`, `jc` == `b.lo`, `jnc` == `b.hs`; after an *add-with-carry-out* test (`adds`), `jc` == `b.cs`.

## 6.4 Shift & Rotate Micro-Operations Lowering
| Language Operator | ARM64 Machine Instruction | Operational Mechanism |
| :--- | :--- | :--- |
| `LS reg, count` / `<&s` | `lsl x0, x0, #count` (variable: `lslv`; the count is taken `mod 64`) | Logical Shift Left |
| `RS reg, count` / `>&s` | `lsr x0, x0, #count` (or `asr` signed) | Logical / Arithmetic Shift Right |
| `LR reg, count` / `<&r` | `ror x0, x0, #(64 - count)` | Rotate Left (synthesized via right rotate) |
| `RR reg, count` / `>&r` | `ror x0, x0, #count` | Rotate Right |
| Bit Extraction | `ubfm` / `sbfm` / `extr` (`ubfx`, `sbfx` aliases) | Bitfield extraction and double register concatenation |
| Count `>= width` | `cmp` + `csel` clamp (hardware masks the count) | defined result `0` in `$release`, trap in `$dev` |

## 6.5 Memory Barriers & Cache Maintenance Emission
ARM utilizes a weakly ordered memory model requiring explicit barrier domains:

| Language Instruction | ARM64 Machine Instruction | Hardware Operational Mechanism |
| :--- | :--- | :--- |
| `lfence` | `dmb ishld` | Data Memory Barrier (Inner Shareable Load-Load/Load-Store) |
| `sfence` | `dmb ishst` | Data Memory Barrier (Inner Shareable Store-Store) |
| `mfence` | `dmb ish` | Full Data Memory Barrier (Inner Shareable any-any) |
| Pipeline Sync | `isb` | Instruction Synchronization Barrier (flushes pipeline; required after writing code before executing it, after `ic ivau`) |
| Speculation barrier | `csdb` (consumption of speculative data barrier) / `sb` (v8.5) | Spectre v1 hardening |
| `clflush(&ptr)` | `dc civac, x0` | Data Cache Clean and Invalidate by VA to Point of Coherency |
| `clwb(&ptr)` | `dc cvac, x0` (`dc cvap` for persistent memory, v8.2) | Data Cache Clean by VA to Point of Coherency (followed by `dsb ish` for durability) |
| `stream_store` | `stnp q0, q1, [x0]` | Store Pair Non-Temporal (hints cache bypass; a hint, not a guarantee) |
| Zero Cache Line | `dc zva, x0` | Clears the block of `DCZID_EL0`-defined size (commonly 64 bytes, `128` on some cores; the runtime reads `DCZID_EL0` once, it is **not** a fixed 64) without memory fetch |
| `prefetch` | `prfm pldl1keep, [x0]` | Prefetch memory into L1 data cache with temporal retention |
| `prefetch ($locality: $nta)`| `prfm pldl1strm, [x0]` | Prefetch streaming data into L1 without polluting cache |
| Code-modification publish | `dc cvau` + `dsb ish` + `ic ivau` + `dsb ish` + `isb` | JIT page publication sequence (Section 18) |

## 6.6 Scalable Vector Extension (SVE / SVE2) for SIME Vectorization
- On ARMv9 / Neoverse / Graviton processors, SIME vector loops are lowered to SVE2:
  - Vector Length Agnostic (VLA): Code executes identically across 128-bit, 256-bit, 512-bit, or 2048-bit hardware vector registers (any multiple of 128 bits up to 2048) without recompilation; the compiler never assumes a vector length (`vscale` is symbolic in `svec<T, vscale>`).
  - Predicate Registers (`P0 - P7`): Direct hardware predication matching SIME lane masking.

Lowered loop structure for `for i in 0..n { c[i] = a[i] + b[i] }` over `int32` (a **table**, not an assembly listing; register roles `X0=a`, `X3=b`, `X4=c`, `X1=i`, `X2=n`):

| Order | Instruction | Role |
| :-: | :--- | :--- |
| prologue | `mov x1, #0` ; `whilelo p0.s, x1, x2` | `i = 0`; build the first predicate: lane `k` active iff `i + k < n` (also sets NZCV: `N` = first lane active) |
| body 1 | `ld1w z0.s, p0/z, [x0, x1, lsl #2]` | predicated contiguous load of `a` (inactive lanes zeroed, no fault) |
| body 2 | `ld1w z1.s, p0/z, [x3, x1, lsl #2]` | predicated load of `b` |
| body 3 | `add z0.s, p0/m, z0.s, z1.s` | predicated vector add (merge-masking) |
| body 4 | `st1w z0.s, p0, [x4, x1, lsl #2]` | predicated store of `c` |
| advance | `incw x1` | `i += (VL / 32)` elements per iteration |
| next predicate | `whilelo p0.s, x1, x2` | **recompute** the predicate for the new `i` (this also refreshes the flags) |
| back-edge | `b.first .L_loop` (alias `b.mi`) | loop while the first lane is still active |

Correction (round 2): the earlier listing branched on `b.mi` after `incw`, but `incw` does not set condition flags, so the branch tested the **stale** flags of the loop-top `whilelo`. The correct form recomputes `whilelo` at the *end* of the body (above) and branches with `b.first`. SVE2 adds bit-permutation (`bdep/bext/bgrp`), histogram (`histcnt`), string-match (`match/nmatch`) and crypto (`aese`, `sm4e`, `rax1`) instructions that the vectorizer uses for popcount-style reductions and Keccak. On non-SVE cores the same loop is NEON (fixed 128-bit) with a scalar epilogue.

## 6.7 Atomic Operations Lowering (memory model: ARMv8 weak, multi-copy atomic)

| VIR operation | AArch64 with LSE (`armv8.1-a`+) | AArch64 baseline (no LSE) |
| :--- | :--- | :--- |
| `atomic.load acquire/seqcst` | `ldar` (`ldapr` for `acquire` with RCpc, v8.3) | `ldar` |
| `atomic.load relaxed` | `ldr` | `ldr` |
| `atomic.store release/seqcst` | `stlr` | `stlr` |
| `atomic.store relaxed` | `str` | `str` |
| `atomic.rmw.add` | `ldadd{a,l,al}` (`stadd{l}` when the result is unused) | `ldaxr` / `add` / `stlxr` / `cbnz` retry loop |
| `atomic.xchg` | `swp{a,l,al}` | `ldaxr`/`stlxr` loop |
| `atomic.cmpxchg` | `cas{a,l,al}` | `ldaxr` / `cmp` / `stlxr` loop with `clrex` on mismatch |
| `atomic.cmpxchg` 128-bit | `casp{a,l,al}` (aligned register pair) | `ldaxp`/`stlxp` loop |
| `atomic.rmw.and/or/xor/min/max` | `ldclr`/`ldset`/`ldeor`/`ldsmax`/`ldumin`... (`and` via `ldclr` with inverted operand) | `ldaxr`/`stlxr` loop |
| `fence seqcst` | `dmb ish` | `dmb ish` |
| `fence acquire` | `dmb ishld` | `dmb ishld` |
| `fence release` | `dmb ish` (there is no store-only release barrier) | `dmb ish` |

The LL/SC loops have a bounded retry hint (`wfe`/`sevl` in contended spins) and must not contain other memory accesses between `ldxr` and `stxr` (the exclusive monitor can be cleared). When the target is not known to have LSE and the binary may run on newer cores, `-C target-feature=+lse` or the **outline-atomics** helper functions (runtime-dispatched `ldadd`/`cas` wrappers selected at load time through `HWCAP_ATOMICS`) are used.

## 6.8 Calling Convention & Frame Management (AAPCS64)
- Arguments: `X0 - X7` (integers/pointers), `V0 - V7` (floats); Homogeneous Floating-point/Short-vector Aggregates (HFA/HVA, up to 4 members) in consecutive `V` registers; aggregates `<= 16 B` in `X` pairs; larger aggregates by reference (copy by caller).
- Return values: `X0` / `V0` (`X0:X1`, `V0-V3` for HFA); `X8` carries the indirect result pointer.
- Return Address: Stored in Link Register `X30`. Leaf functions do not need to push `X30` to the stack, eliminating stack push/pop overhead.
- **Frame**: `stp x29, x30, [sp, #-N]!` / `mov x29, sp` establishes the frame record (the `x29` chain is what unwinders and profilers walk); callee-saved pairs saved with `stp`; stack stays 16-byte aligned at all times (hardware enforces it on `sp`-based accesses).
- **Pointer authentication / BTI** (`armv8.3-a`/`8.5-a`): functions signed with `paciasp` ... `autiasp` + `ret`, indirect branch targets marked `bti c`/`bti j` in the `$hardened` profile.
- **Apple arm64** differences: `x18` reserved, variadic arguments on the stack, 8/16-bit arguments extended by the *caller* to 32 bits; compact unwind (`__unwind_info`) with DWARF fallback; 16 KiB pages (`E9302` misalignment of a `Mach-O` / `$vmem` segment).
- **Unwinding**: `.eh_frame` DWARF CFI on Linux/BSD, compact unwind + `.eh_frame` on macOS, `.pdata`/`.xdata` on Windows-on-Arm.

---

# 7. CROSS-ARCHITECTURAL COMPARATIVE INSTRUCTION MAPPING TABLE

The following table provides the definitive side-by-side lowering from Vetra constructs through SSA VIR down to x86-64 CISC and ARM64 RISC machine code:

| Vetra Construct | Intermediate SSA VIR | x86-64 CISC Lowering | ARM64 RISC Lowering |
| :--- | :--- | :--- | :--- |
| Single Assignment (`x <- y`) | `store %y, %x_ptr` | `mov [rbp-8], rax` | `str x0, [x29, #8]` |
| Group Unpack (`(a,b) <-- (x,y)`) | `store %x, %a; store %y, %b`| `mov [rdi], rax`<br>`mov [rdi+8], rbx` | `stp x0, x1, [x2]` |
| Comparison (`cmp a, b`) | `%f = cmp %a, %b` | `cmp rax, rbx` | `cmp x0, x1` |
| Branch if Equal (`jz target`) | `br %f.eq, label` | `je .L_target` | `b.eq .L_target` |
| Branch if Not Equal (`jnz target`) | `br %f.ne, label` | `jne .L_target` | `b.ne .L_target` |
| Branch if Carry (`jc target`) | `br %f.c, label` | `jb .L_target` | `b.lo .L_target` (after `cmp`; `b.cs` only after an add-carry) |
| Branch if Positive (`jp target`)| `br %f.pos, label` | `jns .L_target` | `b.pl .L_target` |
| Subroutine Call (`call fn`) | `call @fn` | `call fn` (pushes RIP) | `bl fn` (stores to LR / X30) |
| Subroutine Return (`ret`) | `term.ret %val` | `ret` (pops RIP) | `ret` (branches to LR) |
| Left Shift (`LS r, 4`) | `shl %r, 4` | `shl eax, 4` | `lsl w0, w0, #4` |
| Right Shift (`RS r, 2`) | `lshr %r, 2` | `shr eax, 2` | `lsr w0, w0, #2` |
| Left Rotate (`LR r, 8`) | `rotl %r, 8` | `rol eax, 8` | `ror w0, w0, #24` |
| Load Barrier (`lfence`) | `fence.load` | `lfence` | `dmb ishld` |
| Store Barrier (`sfence`) | `fence.store` | `sfence` | `dmb ishst` |
| Full Barrier (`mfence`) | `fence.full` | `mfence` | `dmb ish` |
| Cache Flush (`clflush`) | `cache.flush %ptr` | `clflush [rax]` | `dc civac, x0` |
| Cache Writeback (`clwb`) | `cache.wb %ptr` | `clwb [rax]` | `dc cvac, x0` |
| Streaming Store (`stream_store`)| `store.nt %vec, %ptr` | `vmovntdq [rdi], zmm0` | `stnp q0, q1, [x0]` |
| Prefetch (`prefetch`) | `prefetch %ptr, L1` | `prefetcht0 [rax]` | `prfm pldl1keep, [x0]` |
| Non-Temporal Prefetch | `prefetch %ptr, NTA` | `prefetchnta [rax]` | `prfm pldl1strm, [x0]` |
| Atomic Swap (`x <==> y`) | `atomic.xchg %x, %y`| `xchg rax, [rdi]` | `swp x0, x1, [x2]` (LSE; else `ldaxr`/`stlxr` loop) |
| Atomic add (`x += 1` on `$atomic`) | `atomic.rmw.add seqcst` | `lock xadd [rdi], eax` | `ldaddal w1, w0, [x2]` (LSE) |
| Compare-and-swap | `atomic.cmpxchg` | `lock cmpxchg [rdi], esi` | `casal w0, w1, [x2]` (LSE) |
| `ct.select %m, %a, %b` | `ct.select` | `cmovne`/mask `and`/`andn`/`or` | `csel` / `bsl` |
| `mem.wipe %p, %n` | `mem.wipe` | `rep stosb` / vector stores + compiler barrier | `dc zva` + stores + barrier |
| `$yield` / spin hint | `routine.yield` | `pause` | `yield` (hint) / `wfe` |
| Counter (timestamp) read | `ts.read` | `rdtsc`/`rdtscp` (invariant TSC) | `mrs x0, cntvct_el0` |
| Count leading zeros | `clz` | `lzcnt` (`bsr` fallback) | `clz` |
| Population count | `popcnt` | `popcnt` (`x86-64-v2`) | `cnt v0.8b` + `addv` (NEON), `cnt` (SVE) |

---

# 8. ACCELERATOR & GPU CODE GENERATION

## 8.1 Lowering SIME Pipelines to GPU PTX / AMDGPU / Xe
When a pipeline specifies `$pu: {$type: "gpu"}` and `$threading <- SIME`, the backend switches from CPU code emission to GPU intermediate code generation:
- **NVIDIA GPU Targets**: Generates Parallel Thread Execution (PTX) virtual ISA (`.version`/`.target sm_XX` chosen from `--mcpu=sm_90` etc.), assembled to SASS by the driver's `ptxas` equivalent (JIT) or ahead of time into a `cubin`/fatbin for the listed SMs.
- **AMD GPU Targets**: Generates AMDGPU machine code (GCN/CDNA `gfx90a`/`gfx942`, RDNA `gfx1100`) directly into an HSA code object (ELF, `amdgcn` kernels with `.kd` kernel descriptors); the earlier text said "AMDGPU LLVM IR", which contradicts the LLVM-free back end - LLVM IR is available only as an export format (`--emit=llvm-ir`). See also [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md), which should be aligned to direct GCN emission.
- **Intel Xe Targets**: SPIR-V or native Gen ISA via Level Zero; **Vulkan/OpenCL targets** emit SPIR-V (`spirv64`), **TPU/NPU targets** emit XLA HLO / vendor graph IR (see [`vetra-bootstrap-arch-tpu-soc.md`](../vetra/vetra-bootstrap-arch-tpu-soc.md)). A GPU target cannot run Stage-0 self-hosting (`E9301`).
- **Kernel extraction**: a `$pl` stage with `SIME` on a GPU `$pu` is outlined into a kernel function; the launch configuration (grid/block or workgroup size) is chosen from the occupancy model of the target (registers per thread, shared-memory per block, warp size 32 on NVIDIA / wave32 or wave64 on AMD) unless fixed by `@launch_bounds`-style hints. Host code that launches the kernel is an `ASYNC` stream operation: the launch returns a `$handle[T]` completed by a stream-event `$intr`, never a host `cudaStreamSynchronize` (`E9006`).

## 8.2 GPU Shared Memory ($l1_shared) Allocation
- Local scratchpads map to `.shared` memory space in PTX (`$tier0_cache` class: shared memory/LDS/SLM are Tier 0).
- The compiler lays out variables across 32 banks (4-byte bank width on NVIDIA; 32 banks on CDNA LDS, with 64-bit mode on newer parts) with padding (`+1` element per row for 32x32 tiles of 4-byte data) to guarantee zero-bank-conflict warp access; swizzled layouts (`XOR` of row bits into the column index) are used for `ldmatrix`/MFMA operand tiles where padding would break alignment. Dynamic shared memory size is a launch parameter; static usage is checked against the per-SM limit (`48 KiB` default, up to `227 KiB` opt-in on sm_90) at compile time.

## 8.3 Multi-Level GPU Barrier Lowering
- `barrier($scope <- $warp)`: Lowers to `bar.warp.sync 0xFFFFFFFF` (PTX; `s_barrier` is not needed within a wave on AMD).
- `barrier($scope <- $block)`: Lowers to `bar.sync 0` (workgroup barrier; AMD `s_barrier` preceded by `s_waitcnt lgkmcnt(0) vmcnt(0)` as needed).
- `barrier($scope <- $cluster)`: Lowers to the cluster barrier pair `barrier.cluster.arrive` + `barrier.cluster.wait` (PTX `sm_90`+; thread-block clusters); the earlier text's single `barrier.cluster.sync` is not a PTX instruction.
- `barrier($scope <- $global)`: Lowers to a device-wide memory fence `fence.sc.gpu` (PTX 6.0+; `membar.gl` is its legacy spelling); a *global execution barrier* across blocks additionally requires cooperative launch (`grid.sync` semantics) - a memory fence alone does not synchronize execution.
- Asynchronous copy/barrier primitives used by the staging pipeline: `cp.async` (+ `mbarrier` on sm_80+), TMA bulk tensor copies (`cp.async.bulk.tensor`) and warpgroup MMA (`wgmma.mma_async`, sm_90a); AMD `global_load_lds`/`s_waitcnt`; MFMA (`v_mfma_*`) on CDNA, WMMA (`v_wmma_*`) on RDNA3.
- **Divergence and predication**: branches on lane-varying conditions become predicated execution when both arms are short, else the hardware reconverges at the immediate post-dominator; `$pico_routine` lane vectorization (Section 12.1) maps to warp lanes with explicit `@lane_predicated` masks; subgroup operations (`shfl.sync`, `ballot`, `vote`, `redux.sync`) back `vec.reduce`.
- **Memory spaces**: `global` (`$tier1_vram`), `shared`/LDS (`$tier0_cache`), `local` (register spill / per-thread stack), `const`, `texture/surface`; the optimizer places read-only kernel arguments in `const`/`__ldg` (`ld.global.nc`) paths when `noalias readonly` is proven.

---

# 9. RUNTIME SYSTEM, LINKER & BINARY EMISSION

## 9.1 Binary Object File Emission
The back-end packages compiled machine code into target-native object containers:
- **ELF (Executable and Linkable Format)**: Emitted for Linux, Android, and BSD. Generates `.text`, `.rodata`, `.data`, `.bss`, and `.symtab` sections, plus `.eh_frame`, `.init_array`/`.fini_array`, `.tdata`/`.tbss` (TLS), `.note.gnu.property` (CET/BTI markers), `.comment`, `.debug_*`. Relocations (RELA): x86-64 `R_X86_64_PC32`, `PLT32`, `GOTPCREL`/`GOTPCRELX`/`REX_GOTPCRELX` (relaxable), `64`, `32S`, `TPOFF32`, `GOTTPOFF`, `TLSGD`; AArch64 `R_AARCH64_CALL26`, `JUMP26`, `ADR_PREL_PG_HI21`, `ADD_ABS_LO12_NC`, `LDST64_ABS_LO12_NC`, `ADR_GOT_PAGE`, `LD64_GOT_LO12_NC`, `TLSDESC_*`, `ABS64`.
- **PE/COFF (Portable Executable / Common Object File Format)**: Emitted for Windows x86-64 and ARM64. Synthesizes structured exception handling tables (`.pdata`, `.xdata`) and export directories, import tables (`.idata`) and delay-load thunks, base relocations (`.reloc`) for ASLR, resources, `/GS`-style security cookie, CFG/XFG metadata (`/guard:cf`); relocation kinds `IMAGE_REL_AMD64_REL32`, `ADDR64`, `ADDR32NB`, `IMAGE_REL_ARM64_BRANCH26`, `PAGEBASE_REL21`, `PAGEOFFSET_12A`. Debug info as CodeView in `.debug$S`/`.debug$T` with a PDB (`--emit` option).
- **Mach-O**: Emitted for macOS and iOS (Apple Silicon ARM64 and Intel x86-64). Load commands (`LC_SEGMENT_64`, `LC_MAIN`, `LC_LOAD_DYLIB`, `LC_DYLD_CHAINED_FIXUPS`, `LC_CODE_SIGNATURE`), `__TEXT/__text`, `__DATA`, `__eh_frame`, `__unwind_info`, chained fixups; relocations `ARM64_RELOC_BRANCH26`, `PAGE21`, `PAGEOFF12`, `GOT_LOAD_PAGE21`, `X86_64_RELOC_BRANCH`; ad-hoc code signature mandatory on Apple Silicon (the linker applies it); segment alignment 16 KiB on arm64 (`E9302`).
- **Other containers**: `wasm` (`wasm32-wasip2`), `spirv`, `cubin`/fatbin, HSA code object, `vetra_obj` (`.vobj`); raw binary / bare-metal flat image with a linker script for `$baremetal`.

## 9.2 Memory System Integration (page, vpage, gc, dfrag)
- **`page` & `vpage`**: Compiled directly to MMU translation tables and POSIX `mmap` / Windows `VirtualAlloc` calls with hugepage alignment flags (`MAP_HUGETLB`, `MEM_LARGE_PAGES`). Page-table commits are the TLB/page-table SYNC-GATE of [`memory-safety.md`](memory-safety.md).
- **`gc`**: Generates stack maps recording root pointer locations at every safe point (loop back-edges and calls; the same safepoints give `$tc` preemption points, Section 12.2).
- **`dfrag`**: Emits compacting garbage collection routines for heap arenas.

## 9.3 Run-Time Type Information (`.rodata.rtti`) Emission & DSO Folding
- Unlike C compilation—which discards all source type names and hierarchy links during code generation—the compiler emits immutable `TypeInfo` and `BaseClassDesc` RTTI tables into `.rodata.rtti` whenever a polymorphic `$cls`, `dyn Trait` vtable (`vtable[-1]`), `$typeid`, or `Any` is referenced (unless `$rtti: false` / `--fno-rtti` is active).
- Cross-DSO shared library boundaries (`.so` / `.dll` / `.dylib`) emit `TypeInfo` records in deduplicated `COMDAT` groups and compare canonical 64-bit `hash_id` signatures (`$typeid(A) == $typeid(B)`) so runtime type inspection remains exact across dynamically loaded modules.

## 9.4 The Linker (`vlink`)
The default linker driver is the built-in `vlink` (`-C linker=vlink`; `ld.lld`, `ld`, `link.exe` selectable): (1) **symbol resolution** with strong/weak/COMDAT rules, archive member pull-in in command-line order and *duplicate-symbol detection* across `$export` surfaces (`ERR_COMP_LINK_DUPLICATE_SYMBOL`, undefined = `ERR_COMP_LINK_UNDEFINED_SYMBOL`), (2) **section layout** by a stable sort key `(output section, alignment desc, input order)`, (3) **garbage collection of sections** (`--gc-sections`: reachability from entry + exported + `@used` roots; keeps `.init_array`), (4) **identical-code folding** (`--icf=safe`: merges functions with byte-identical code whose addresses are not taken), (5) **relocation processing** with range checks and *veneer/thunk insertion* (AArch64 `+-128 MiB` branches, x86-64 `rel32` `+-2 GiB`; `ERR_COMP_RELOC_OVERFLOW` when the code model cannot reach), relaxations (GOTPCRELX -> `lea`, TLS model relaxations GD->IE->LE, `call __tls_get_addr` removal), (6) **PLT/GOT synthesis** and lazy/`BIND_NOW` binding (`-z now` default in `$hardened`), (7) `RELRO`, `PIE`, `NX` stack, CET/BTI property notes merged with AND semantics across inputs, (8) **deterministic output**: output order, symbol-table order and padding bytes depend only on inputs; build-id is the SHA-256 of the content (`--build-id=sha256`), (9) map file `--print-map`. Linking is an ASYNC pipeline of five sub-stages (11a..11e, Section 15.9.3); only the final atomic publish (11e) is a SYNC-GATE, and it is O(1). Section layout is computed from the stable sort key above, never from arrival order, and relocation application and section writes are parallel over sorted chunks that complete through dependency counters, not a blocking join.

## 9.5 Debug Information
DWARF 5 on ELF/Mach-O (`.debug_info`, `.debug_abbrev`, `.debug_line`, `.debug_str`, `.debug_line_str`, `.debug_rnglists`, `.debug_loclists`, `.debug_aranges`, `.debug_names`, `.debug_frame`); CodeView/PDB on PE; location lists track values across register moves and spills (`dbg.value` VIR intrinsics survive optimization best-effort); inline-frame and `$micro_routine` state-transition structs (`$micro_frame`) get synthesized types so debuggers show locals of suspended coroutines; `-g0` / `line-tables-only` / `-g2` (CLI `-C debuginfo`); `--remap-path-prefix` rewrites embedded paths (reproducibility); split debug (`.dwo`/`.dSYM`/`.pdb`) with `strip=debuginfo`. The debug engine consumes these ([`debug-engine.md`](debug-engine.md)).

---

# 10. CLI COMPILER DRIVER & TOOLCHAIN USAGE

## 10.1 CLI Driver Command-Line Interface
The compiler driver provides complete command-line control over target architectures, optimization levels, and emission formats. The grammar is `vetrac [GLOBAL_FLAGS] <build|compile|emit-ir|emit-asm|check|bootstrap> [FLAGS] [INPUT...]` ([`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) Section 1); usage examples (shell, not Vetra):

```text
# 1. Compile native executable for host architecture with full optimization
$ vetrac build main.vtra -O3 -o my_app

# 2. Cross-compile for ARM64 Linux (AArch64) from x86-64 host
$ vetrac build main.vtra --target=aarch64-unknown-linux-gnu -O3 -o my_app_arm64

# 3. Cross-compile for Apple Silicon (macOS AArch64)
$ vetrac build main.vtra --target=aarch64-apple-darwin -O3 -o my_app_mac

# 4. Emit intermediate representations for inspection
$ vetrac emit-ir main.vtra -o main.vir                # Target-independent SSA VIR
$ vetrac emit-asm main.vtra --target=x86_64           # Emit x86-64 assembly (.s)
$ vetrac emit-asm main.vtra --target=aarch64          # Emit ARM64 assembly (.s)

# 5. Deterministic release build with LTO and a stack-size report
$ vetrac build main.vtra -O3 --lto=thin --deterministic --remap-path-prefix=$PWD=/src --emit-stack-sizes
```

## 10.2 Target Tuning Flags (--mcpu, --mattr)
- `--mcpu=znver4`: Optimizes for AMD Zen 4 architecture (enables AVX-512, BMI2).
- `--mcpu=neoverse-v2`: Optimizes for AWS Graviton 4 / ARM Neoverse V2 (enables SVE2).
- `--mcpu=apple-m3`: Optimizes for Apple Silicon M3/M4 cores.
- `--mcpu=native`: probes the host (`CPUID` / `ID_AA64*` registers) - **forbidden in `$bootstrap`/`--deterministic` builds** (output would depend on the host).
- `-C target-feature=+avx512f,-sse4a,+sve2,+sme` / `--mattr` (alias): explicit ISA features; unknown feature names are `ERR_CLI_BAD_CODEGEN_OPTION`.

## 10.3 Disassembly & Profiling Inspection
- `--dump-pipeline-graph`: Visualizes `$pl` / `$pipeline` stages, lowered `$std::flowchart` topologies (Mermaid/DOT/SVG/ASCII), and traffic controller routing matrices.
- `--dump-state-machine`: Outputs graphical dot diagrams of state machine `$struct` transitions.
- `--dump-vmem-map`: prints the Phase-0 `__vmem_tiers__` / `__vmem_addrs__` reservation map; `--timings=html|json`: per-phase compile timings; `vetrac print <key>` (`cfg`, `target-list`, `target-features`, `target-cpus`, `file-names`, `diagnostic-codes`).

## 10.4 Output kinds and driver subcommands
`--emit=bin|elf64|pe32+|macho|obj|lib|staticlib|so|dll|dylib|cdylib|wheel|ir|asm|deps|metadata|link` ([`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.3.1); `vetrac check` runs phases 0-5 only (no codegen, `cargo check` analogue); `vetrac compile` is the build-system-facing single-unit compile; `vetrac bootstrap` runs the staged pipeline of Section 11 (`--stage=N`, `--verify-sha256`, `--cross-arch`, `--attest`).

---

# 11. MULTI-STAGE SELF-HOSTING COMPILER BOOTSTRAPPING PIPELINE

> **Correction (round 2)**: earlier revisions of this section described a *four-stage* pipeline seeded by "a minimal portable interpreter or legacy C-based seed compiler". The authoritative design is the **assembly-rooted six-step pipeline** of [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md): there is **no C compiler and no interpreter in the trust root**; the seed is a hand-written x86-64 / AArch64 assembly program (`primitive_x86_64.asm`, `primitive_aarch64.s`). This section is rewritten accordingly; the stage-comparison rule (`Stage 2 == Stage 3`) is unchanged.

## 11.1 Multi-Stage Self-Hosting Pipeline Architecture (6 steps, Stages 0-3)
The Vetra compiler (`vetrac`) is self-hosting: the compiler front-end, mid-end SSA optimizer, and back-end code generators are written entirely in Vetra itself. To establish a self-contained compiler toolchain from scratch on any host, the pipeline is:

```text
[Step 1] Define Vetra-0 (Language-0): minimal variables, arithmetic, loops, $struct, $fn, raw syscalls
    |
    v
[Step 2] Stage-0 host compiler in base assembly: primitive_x86_64.asm / primitive_aarch64.s
    |        (compiles Vetra-0 -> native ELF64 / PE32+ / Mach-O machine code directly; no optimizer)
    v
[Step 3] Stage-1 bootstrap compiler written in Vetra-0: compiler.vtra
    |        (Phase-0, lexer, parser, $stmac, VIR, x86-64 + AArch64 back ends)
    v
[Step 4] Stage-0 compiles compiler.vtra  ->  stage1_vetrac  (native, unoptimized)
    |
    v
[Step 5] Final compiler in full Vetra (Language-1): compiler/ + engines/ + std/ + non_std/
    |
    v
[Step 6] stage1_vetrac compiles the Final Compiler  -> stage2_vetrac   (optimizing)
         stage2_vetrac compiles the Final Compiler  -> stage3_vetrac
         PASS iff sha256(stage2_vetrac) == sha256(stage3_vetrac) on BOTH x86_64 and aarch64  -> retire Stage-0
```

- **Stage 0 (assembly seed)**: ~thousands of lines of audited assembly; ingests only `Vetra-0` source; emits an unoptimized native binary; fixed bump arena, no heap, no dynamic linking (`ERR_BOOT_002` on arena exhaustion).
- **Stage 1 (`stage1_vetrac`, minimal self-hosting compiler)**: the first native binary written in Vetra. It implements the full language front end and both back ends but only the cheap passes (`-O0`/`-O1`, linear-scan allocation); it compiles Vetra's full compiler codebase, generating the Stage 2 binary.
- **Stage 2 (optimizing self-hosted compiler)**: the production compiler binary. Built by Stage 1, Stage 2 incorporates all target-specific vectorizers, cache-line allocators, and dead-code eliminators.
- **Stage 3 (bit-for-bit reproducible validation)**: Stage 2 compiles the identical source code to produce Stage 3. Stage 2 and Stage 3 binaries are cryptographically compared. If `SHA-256(Stage 2) == SHA-256(Stage 3)`, the compiler is proven to be bit-for-bit deterministic and self-hosting is sound. **Stage 1 is not compared with Stage 2**: they are built by *different compilers* (assembly seed vs. Stage 1) with different optimization levels and so legitimately differ; the fixed point is reached at the second self-compile.
- **Driver**: `vetra bootstrap [--stage=0|1|2|3] [--verify-sha256] [--cross-arch=x86_64,aarch64] [--keep-stages] [--attest=<out.seal>] [--seed-dir=<dir>]` (CLI Section 3.5); mismatch exits `7` (`ERR_BOOT_012`), cross-arch mismatch `ERR_BOOT_014`, bad attestation seal `ERR_BOOT_016`.
- **Requirements for the fixed point**: the deterministic-output contract of Section 1.5 (no timestamps, canonical symbol/section order, `--deterministic`, `--remap-path-prefix`, `$bootstrap` profile with `codegen-units=1`, no `--mcpu=native`, no PGO data, no foreign `$translate` imports).

## 11.2 Tombstone Diagrams (T-Diagrams) for Bootstrapping Formalisms
Bootstrapping transformations are formally described by Tombstone Diagrams (T-Diagrams): a compiler is a T with source language **S** (left arm), target language **T** (right arm) and implementation language **I** (stem), written `C[S -> T]@I`. The two bootstrap passes:

```text
 Pass A (Step 4):                          Pass B (Step 6, twice):
   Vetra-0 --> x86-64                          Vetra --> x86-64            Vetra --> x86-64
        \  Stage-0 @ x86-64 asm  /                \  Stage-1 @ x86-64 /       \  Stage-2 @ x86-64 /
   input: compiler.vtra (Vetra-0)          input: Final Compiler (Vetra)  input: Final Compiler (Vetra)
   output: Stage-1 = C[Vetra -> x86-64]@x86-64  output: Stage-2              output: Stage-3
   ---------------------------------------------------------------------------------------------
   Fixed point:  Stage-2 == Stage-3  (byte-identical)  =>  C[Vetra -> x86-64]@x86-64 reproduces itself
```

Algebra: let `V` = Vetra, `V0` = Vetra-0, `A` = assembly, `M` = machine code. Stage-0 is `C[V0 -> M]@A`. Compiling the Vetra-0 source of Stage-1 with Stage-0 gives `C[V -> M]@M` (Stage-1). Compiling the Final Compiler source (`C[V -> M]@V`) with Stage-1 gives `C[V -> M]@M` again (Stage-2), now optimizing. Self-compilation with Stage-2 gives Stage-3; equality shows the translation is independent of which compiler binary did it.

## 11.3 Bootstrap Language Dialect (Circular Dependency Elimination)
To prevent circular dependency locks during early bootstrapping, the compiler defines a strict **Bootstrap Dialect** (`Vetra-0`, specified in [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md) Section 2):
- Excludes complex runtime dependencies: No JIT dynamic linking, no distributed traffic controller schedulers, and no runtime garbage collection.
- Enforces strict linear memory allocations via pre-sized arena buffers (`$buf`) and deterministic stack allocation.
- Uses basic scalar types (`int32`, `int64`, `uint8`, `float64`) and plain structs (`$struct`).
- The lexer, parser, per-function structure builder, and SSA code generator are written strictly within this dialect, guaranteeing they can be compiled by the assembly Stage-0 seed. Using a `Language-1` construct (`$cls`, `$stmac`, any `__xxx__`) inside `Vetra-0` source is `ERR_BOOT_001`.
- **Synchronous seed vs. Hyper-Async compiler**: Stage 0/1 are single-threaded and synchronous (no `$async`, no `$tc`); Stage 2+ runs the Hyper-Async pipeline of Section 15. Determinism makes the two schedules produce identical bytes.

## 11.4 Diverse Double-Compiling (DDC) & Trust Verification
To eliminate the classic "Trusting Trust" (Ken Thompson) compiler backdoor attack, the engine supports Diverse Double-Compiling (David A. Wheeler's DDC). Let `S` be the compiler source, `cA` the compiler binary *under test* (the shipped Stage 2), and `cT` an **independently built, trusted** compiler that is able to compile `S`:
1. `cT` compiles `S` to produce `X1 = cT(S)` (a compiler executable, functionally equivalent to `cA` if `cA` is honest).
2. `X1` compiles `S` to produce `X2 = X1(S)`.
3. Bitwise comparison of `X2` with `cA` (the binary under test): equality demonstrates that `cA` is exactly what `S` specifies, *provided `cT` is trustworthy and the build is deterministic* - a stealth self-propagating backdoor in `cA` would make `cA != X2`.
4. Choice of `cT` for Vetra: the Stage-0 assembly seed lineage rebuilt on a *different host/OS/architecture family* (assembly is small enough to audit and is rebuilt from source with two independent assemblers, e.g. a system assembler and a second implementation), or an independently written second Vetra implementation. The trusted compiler need not be efficient, only correct and independent. `--attest` seals the digests of `cA`, `X1`, `X2` and the cross-arch comparison (`ERR_BOOT_016` if missing/corrupt).
5. This replaces the earlier text's "compile with trusted foreign compiler A (e.g. C seed)" (garbled `B_AA` vs `B_TA` comparison): there is no C seed in the Vetra lineage, and the correct DDC comparison is `X2` against `cA` as above.

## 11.5 Compiler Bootstrap State Machine

Every state in the compiler bootstrap pipeline is defined strictly as an individual `$struct`.

```vetra
$package: $std::compiler::bootstrap;

$struct: $state_bootstrap_stage0_seeding {
    str seed_version;
    $buf[uint8] source_manifest_hash;
    uint64 start_timestamp;
}

$struct: $state_bootstrap_stage1_building {
    str stage0_compiler_id;
    str target_arch;
    uint64 emitted_stage1_bytes;
}

$struct: $state_bootstrap_stage2_optimizing {
    str stage1_compiler_id;
    uint32 optimization_passes_enabled;
    uint64 emitted_stage2_bytes;
}

$struct: $state_bootstrap_stage3_verifying {
    Arr[uint8:32] stage2_binary_hash;
    uint64 stage3_emitted_bytes;
    uint32 verification_pass;
}

$struct: $state_bootstrap_verified_reproducible {
    Arr[uint8:32] stage2_sha256;
    Arr[uint8:32] stage3_sha256;
    bool is_bit_identical;
    uint64 verification_timestamp;
}

$struct: $state_bootstrap_hash_mismatch_failed {
    Arr[uint8:32] stage2_sha256;
    Arr[uint8:32] stage3_sha256;
    uint64 first_differing_byte_offset;
    str failure_reason;
}

$stmac: ($name <- "compiler_bootstrap_stage_fsm"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_bootstrap_stage0_seeding,
        $struct:$state_bootstrap_stage1_building,
        $struct:$state_bootstrap_stage2_optimizing,
        $struct:$state_bootstrap_stage3_verifying,
        $struct:$state_bootstrap_verified_reproducible,
        $struct:$state_bootstrap_hash_mismatch_failed
    ];
    $init: $struct:$state_bootstrap_stage0_seeding;

    $transition: (from: $state_bootstrap_stage0_seeding, to: $state_bootstrap_stage1_building, on: stage0_done);
    $transition: (from: $state_bootstrap_stage1_building, to: $state_bootstrap_stage2_optimizing, on: stage1_done);
    $transition: (from: $state_bootstrap_stage2_optimizing, to: $state_bootstrap_stage3_verifying, on: stage2_done);
    $transition: (from: $state_bootstrap_stage3_verifying, to: $state_bootstrap_verified_reproducible, on: digests_equal);
    $transition: (from: $state_bootstrap_stage3_verifying, to: $state_bootstrap_hash_mismatch_failed, on: digests_differ);
    $transition: (from: $state_bootstrap_hash_mismatch_failed, to: $state_bootstrap_stage1_building, on: retry_after_diagnosis);
}
```

(The earlier `$field:`/`$initial:`/`$transition: A -> B;` spelling mixed field syntax of an older draft with Form E; the machine above uses the canonical Form E of [`state-machines.md`](../conventions/state-machines.md) Section 1.6.1. The numbered FSM of the bootstrap document, `$BootstrapStageFSM`, covers the six *steps*; this machine covers the four *stages*.)

## 11.6 Bootstrap Driver Types & Implementation

```vetra
$package: $std::compiler::bootstrap;

$struct: StageDescriptor {
    uint8 stage_number;              # 0, 1, 2, or 3
    str compiler_executable;
    str output_binary;
    Arr[uint8:32] binary_sha256;
    uint64 build_duration_ms;
}

$struct: CompilerBootstrapper {
    str workspace_root;
    uint8 current_stage;
    Arr[StageDescriptor:4] stages;
    bool is_verified;
}

$impl: CompilerBootstrapper {
    $fn:"new"(str root) -> CompilerBootstrapper {
        $var: StageDescriptor blank <- StageDescriptor {
            stage_number: 0, compiler_executable: "", output_binary: "",
            binary_sha256: [0; 32], build_duration_ms: 0
        };
        $ret CompilerBootstrapper {
            workspace_root: root, current_stage: 0,
            stages: [blank; 4], is_verified: false
        };
    }

    # ASYNC: each stage is a build subprocess; `await` parks only the caller.
    $async $fn:"run_full_bootstrap_cycle"() -> Result[bool, CompileError] {
        await $cslf.compile_stage(0, 1)?;     # Stage 0 (asm seed) compiles compiler.vtra
        await $cslf.compile_stage(1, 2)?;     # Stage 1 compiles the Final Compiler (optimizing)
        await $cslf.compile_stage(2, 3)?;     # Stage 2 compiles the same sources (validation)
        $ret Ok($cslf.verify_reproducibility());
    }

    $async $fn:"compile_stage"(uint8 source_stage, uint8 target_stage) -> Result[$void, CompileError] {
        $cslf.current_stage = target_stage;
        # Invocation: stage[source_stage] compiler build --source=src/ -O3 --deterministic -o bin/stage<target>
        $var: ProcessOutput out <- await run_stage_compiler(&$cslf.stages[source_stage as usize], target_stage)?;
        $cslf.stages[target_stage as usize].binary_sha256 <- sha256_file(out.output_path)?;
        $ret Ok($void);
    }

    $fn:"verify_reproducibility"() -> bool {
        # Compares Stage 2 and Stage 3 only (Section 11.1); constant-time comparison is not required (public data).
        $var: bool match_ok <- ($cslf.stages[2].binary_sha256 == $cslf.stages[3].binary_sha256);
        $cslf.is_verified = match_ok;
        $ret match_ok;
    }
}
```

---

# 12. MULTI-SCALE ROUTINE LOWERING & SOFTWARE MODULO PIPELINING

The compiler lowers all four software/hardware routine scales (`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) and microprocessor pipelines (`none`, `serial`, `parallel`) during SSA VIR lowering and register allocation:

## 12.1 Tiered Routine Frame Lowering
- **Tier 3 `$routine` (Split / Growable Stack)**: Emits compact stack-overflow prologue checks (`cmp rsp, [r15 + stack_guard]` / `jb morestack_path`, with the pinned routine-context register `R15`/`X28` replacing the TLS load; slow path `runtime_morestack` -> `tc_morestack`) allowing thousands of routines to start at `2 KB` and expand seamlessly (segmented or contiguous-copy growth chosen by `$routine` policy; copy growth requires the stack-map of Section 9.2 to rewrite interior pointers).
- **Tier 2 `$micro_routine` (`$mrtn`) Stackless Coroutine Transform**: Performs SSA live-variable analysis across every `$await` / `$select` suspension point, rewriting local control flow into an explicit state-transition `$struct` (`$micro_frame`) addressed by 16-bit `$tny-ptr` indices.
- **Tier 1 `$nano_routine` (`$nrtn`) Zero-Stack Reg-Window Inlining**: Prohibits heap/stack frames; lowers directly into inline ALU/SIMD instruction sequences or `$tc` ring-dispatched micro-ops using caller-saved GPRs (`RAX..R11` / `X0..X15`).
- **Tier 0 `$pico_routine` (`$warp_routine`) Predicated Lane Vectorization**: Lowers element bodies directly into masked `AVX-512` (`k0-k7`), `ARM SVE2` (`P0-P15`), or `PTX` warp lanes.

## 12.2 DAG Stage Scheduling & Software Modulo Pipelining
- When `@pipeline(mode = serial | parallel)` is active:
  1. Inserts `$latch` structural boundaries separating producer/consumer SSA clusters (`IF/ID/EX/MEM/WB`).
  2. Performs **Software Modulo Pipelining** on loop nests to overlap iteration `i`'s `WB` with iteration `i+1`'s `MEM`, `i+2`'s `EX`, and `i+3`'s `IF` (initiation interval `II = max(ResMII, RecMII)`: resource-constrained vs. recurrence-constrained lower bound; schedule found by iterative modulo scheduling with backtracking; kernel + prologue/epilogue emitted, register pressure checked against the allocator budget, falling back to a larger `II` or no pipelining when it spills).
  3. Synthesizes `$forward` bypass edges when loop-carried RAW distance is 1 cycle, or emits `$stall` / `$rob` sequence tags when out-of-order speculation (`width = W`) requires in-order retirement.
  4. Inserts asynchronous preemption safepoint checks at loop backedges and function prologues so `$tc` can preempt long-running CPU loops within `< 50 us` (a safepoint is one load + predictable branch on a per-worker flag; loops with provably bounded `< 1 us` bodies are exempt).

---

# 13. `$@` DECORATOR DESUGARING, MONOMORPHIZATION & THE `$pl` VIR-TO-MIR PIPELINE

## 13.1 Python-style `$@` Decorator Desugaring
1. **Bottom-Up Decorator Desugaring (on the declaration's working data)**: Stacked `$@ D_outer` / `$@ D_inner(args)` decorators desugar identically to Python (`target = D_outer.$wrap(D_inner(args).$wrap(target))`), resolving unqualified symbols against `$std::routines` (`$default`) automatically.
2. **Release/Realtime Monomorphization**: Constant-parameter `$@` decorator chains are folded and inlined directly into SSA VIR prior to modulo pipelining and `$borrow_checker` `Send`/`Sync` verification—incurring zero dynamic wrapper closure overhead.
3. **Monomorphization of generics**: each distinct instantiation `f[T1, T2]` is compiled once per `(symbol, type-args-hash)`; identical machine code is merged by ICF in the linker; `dyn Trait` and `@no_mono` keep one shared body with dictionary passing to bound code size. Instantiation is demand-driven from `$export` roots; a recursion depth beyond `--recursion-limit` (default `128`) is `E_MONO_RECURSION`.

## 13.2 Multi-Pass VIR-to-MIR Lowering & Auto-Vectorization Pipeline (`$pl`)

```vetra
$pl: ($name <- "vir_mir_lowering_pipeline"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $tc: "compiler_pass_tc";
    $rob: ($entries <- 64; $commit_width <- 4; $precise_exceptions <- true);
    $stage: "IF"  <- $micro_routine:"dequeue_CompilationUnit"() |> $latch[IF_ID];
    $stage: "ID"  <- $micro_routine:"construct_ssa_cfg"()       |> $latch[ID_EX];
    $stage: "EX"  <- $worker_pool:"opt_pass_workers"            ||> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"allocate_registers_lsra"() |> $latch[MEM_WB];
    $stage: "WB"  <- $rob_retire(object_artifact_sink);
}
```

The `$rob` guarantees that artifacts retire in *compilation-unit order* even though `EX` workers finish out of order - the same mechanism that satisfies the determinism contract (Section 1.5): results are committed to the object sink strictly in sorted unit order. `allocate_registers_lsra` is the linear-scan allocator used in this stage for `-O0`/`-O1`; `-O3` units route to the coloring allocator stage instead (Section 5.2).

---

# 14. DUAL PSEUDO-PARALLEL-CONCURRENT ($\Delta$-OFFSET) COMPILER FRONT-END (`__par_dep__` / `__dep_delta__`)

Unlike single-pass top-down compilers (such as traditional C) that fail unless every independent `$struct`, `$cls`, `$fn`, or type is declared above its callers/dependents, Vetra's Compilation, Interpreter, and Debug Engines default to **`__par_dep__ <- "on"`**, spawning **2 pseudo-parallel-concurrent workers separated by a slight delta $\Delta$**:

| Worker | Cursor Position | Responsibility & Lock-Free Coordination |
| :--- | :---: | :--- |
| **Worker 1 (`Lead Forward Discovery Indexer`)** | $t + \Delta$ | Scans ahead by `delta = __dep_delta__` tokens (or completes the enclosing module lookahead window immediately upon an unresolved forward hit) to populate **`ConcurrentFwdSymTable`** with prototypes, field layouts, trait bounds, `$stmac` states, `$cls`, `$fn`, `$struct`, `$enum`, `$pl`/`$ppl`, and container descriptors—AND evaluates `$iffn` / `$ifcls` / `$ifstruct`...`$endif` visibility across the full translation unit. |
| **Worker 2 (`Trailing Semantic Resolver & SSA Emitter`)** | $t$ | Trails $\Delta$ behind Worker 1 performing type inference, `$borrow_checker` proofs, SSA lowering, and Tier-0..3 / AOT emission. If Worker 2 references a symbol whose header Worker 1 is still finishing, it waits $\le \Delta$ on a per-symbol atomic readiness flag rather than failing on declaration order. |

1. **Toggling Off Strict Ordering (`__par_dep__ <- "off"`)**: Setting top-level Phase-0 **`__par_dep__ <- "off"`** (or `false`) disables Worker 1 and reverts `vetrac`, the interpreter, and the debugger to strict top-down single-pass declaration checking (requiring manual forward declarations or strict top-to-bottom ordering).
2. **Hard Guards Still Enforced**: Order-independence resolves **declaration ordering**, never infinite by-value self-recursion (`$struct A { B b; }`, `$struct B { A a; }` emits cycle diagnostic) or truly missing symbols (`UndeclaredSymbol`).
3. **Best-Practice Declaration Convention**: Even when `__par_dep__ <- "on"`, **placing independent definitions (`$const`, `$enum`, `$struct`, base `$trait`/`$cls`, leaf `$fn`) at the top and dependent functions/entrypoints at the bottom remains Vetra's strongly recommended Best Practice**—yielding zero Worker-2 synchronization stalls, cleaner architectural readability, and 100% compatibility with strict `__par_dep__ <- "off"` profiles.
4. **Relationship to the query graph (Section 17)**: Worker 1 produces *signature-level* queries (`item_signature(symbol)`), Worker 2 consumes them; since both are memoized pure queries, results are identical whatever the worker interleaving, so the delta never affects output bytes (determinism, Section 1.5). The two workers are two routines on the compiler `$worker_pool`; in `$bootstrap` Stage 0/1 builds the machine degrades to strict top-down (`off`) because Vetra-0 has no concurrency.
5. **Phase-0 placement**: `__par_dep__` and `__dep_delta__` are Phase-0 engine controls and may only appear at the top level of the package root file, never inside a `$fn`/`$cls` (`E0801`/`E0802`); the example below is a root-file excerpt.

```vetra
# Top-level Phase-0 Toggle (default: "on", slight Delta: 64 tokens)
__par_dep__   <- "on"
__dep_delta__ <- 64u

# Dependent function at TOP calling dependent class/struct/fn defined at BOTTOM (Valid!)
$fn:"dispatch_top"(SensorNode n) -> u64 {
    $var: MetricAccumulator acc <- MetricAccumulator::new()
    $ret acc.accumulate_helper(n.reading_id)
}

$cls: "MetricAccumulator" {
    $static $mtd:"new"() -> MetricAccumulator { $ret MetricAccumulator {}; }
    $mtd:"accumulate_helper"(u64 v) -> u64 { $ret leaf_hash(v); }
}

$struct: SensorNode { u64 reading_id; }
$fn:"leaf_hash"(u64 x) -> u64 { $ret x ^ 0x9E37_79B9u64; }
```

## 14.1 Formal Dual-Worker Scheduler State Machine (`compiler_dual_delta_fsm`)

```vetra
$struct: $state_pdep_idle             { $id: 0; bool par_dep_enabled; u32 delta_tokens; }
$struct: $state_pdep_lead_scanning    { $id: 1; u64 lead_token_pos; u64 indexed_symbols; }
$struct: $state_pdep_trailing_resolve { $id: 2; u64 trail_token_pos; u64 resolved_asts; }
$struct: $state_pdep_fwd_sync_wait    { $id: 3; str pending_symbol; bool burst_lookahead; }
$struct: $state_pdep_strict_topdown   { $id: 4; u64 line_cursor; }
$struct: $state_pdep_converged        { $id: 5; u64 total_symbols; u64 ssa_modules; }

$stmac: ($name <- "compiler_dual_delta_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pdep_idle;

    $transition: ($from <- &$state_pdep_idle,             $to <- &$state_pdep_lead_scanning,    $guard <- (par_dep_enabled == true))  { $current_state <- &$state_pdep_lead_scanning; }
    $transition: ($from <- &$state_pdep_idle,             $to <- &$state_pdep_strict_topdown,   $guard <- (par_dep_enabled == false)) { $current_state <- &$state_pdep_strict_topdown; }
    $transition: ($from <- &$state_pdep_lead_scanning,    $to <- &$state_pdep_trailing_resolve, $guard <- (lead_minus_trail >= delta_tokens)) { $current_state <- &$state_pdep_trailing_resolve; }
    $transition: ($from <- &$state_pdep_trailing_resolve, $to <- &$state_pdep_fwd_sync_wait,    $guard <- (forward_symbol_not_yet_ready == true)) { $current_state <- &$state_pdep_fwd_sync_wait; }
    $transition: ($from <- &$state_pdep_fwd_sync_wait,    $to <- &$state_pdep_trailing_resolve, $guard <- (symbol_published_by_worker1 == true))  { $current_state <- &$state_pdep_trailing_resolve; }
    $transition: ($from <- &$state_pdep_trailing_resolve, $to <- &$state_pdep_converged,        $guard <- (all_eof_resolved == true)) { $current_state <- &$state_pdep_converged; }
}
```

---

# 15. ASYNCHRONOUS COMPILER PIPELINE, LOOKAHEAD INSTRUCTION EMISSION & RING-0 `__pipeline__` LOWERING

The Vetra Compilation Engine operates as a **Hyper-Async multi-stage compilation pipeline with Minimal Internal/Backend Synchronous Gates** ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important compiler-internal and backend-necessary tasks—module-DAG cycle detection, global symbol-table lock commits, and final ELF/PE/Mach-O link-edit emission—execute synchronously so dependency order and binary integrity never break. **Everything else**—lexing, parsing, per-module type/borrow checking, VIR/MIR optimization passes, and incremental cache writes—executes **asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls**.

## 15.1 Asynchronous Multi-Stage Compilation
- **Non-Blocking Source-to-VBF Pipeline**: Lexing, parsing, semantic type-checking, optimization, and machine-code emission execute concurrently across elastic compiler worker pools (`-j, --threads`, default `auto`; the pool grows to a jobserver-bounded limit and shrinks by idle timeout).
- **Asynchronous Module Linking**: Symbol tables, relocation records, and GOT entries resolve asynchronously without sequential file blocking; objects are ingested into the link as each one finishes (11a), and only the O(1) epoch CAS and the O(1) final publish are gates (Sections 15.7, 15.9).
- **Backpressure**: the module scheduler bounds in-flight units by memory (each unit's arena size estimate vs. `$vmem` budget) so a large workspace cannot exhaust RAM; units above the budget wait asynchronously.

## 15.2 Emitting Instructions for Ring-0 `__pipeline__`
- The code generator analyzes dependency graphs and marks dependent operations with metadata directing them to the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Invariant**: `__pipeline__` is emitted as a privileged supervisor queue—strictly separated from CPU/GPU silicon execution units, and separated from userland `$pl` and `$ppl`. It is never named in user code (E0801-E0803); the code generator reaches it through the dedicated VIR operations `async.spawn`/`intr.raise`, and the slot commit lowers to `lock cmpxchg16b` (x86-64) / `casp`/`ldaxp`+`stlxp` (AArch64).
- **PB-FCFE Tagging**: Emits Priority-Based First-Come-First-Executed scheduling tags so that at runtime, instructions wait until predecessor handles complete.

## 15.3 Emitting Multi-Step Lookahead Directives (`$spec_predict`)
- The optimizer inserts predictive staging hooks:
  - Generates pre-arming instructions that configure MPU systolic tiles and GPU warps K steps before compute kernels are reached.
  - Emits prefetch hints directing unified virtual memory (`$vmem`) to stage operands into L1/L2 caches and accelerator SRAM.
  - Enforces near-prediction zero-loss invariants by ensuring tiled memory blocks align to adjacent branch targets.

## 15.4 Static Verification of the Strict Free-Only `$vmem` Invariant
- During semantic analysis, the compiler verifies that all memory allocation primitives map **strictly to unallocated, free physical spaces**:
- Rejects any code construct attempting to hard-code or reference memory segments owned or allocated by the host OS or external processes, enforcing the Zero-Violation Law (`E8316` `ERR_VMEM_ALLOCATED_SPACE_VIOLATION`).

## 15.5 Emitting Synchronous Fallback Trampolines
- For every asynchronous block, the compiler emits a fail-safe synchronous fallback trampoline:
- If an unrecoverable hardware exception, ECC failure (`E8312`), or bus fault trips at runtime, execution cleanly jumps to the synchronous trampoline, drains pipelines in lock-step, and avoids application termination where the fault is contained (a double-bit ECC fault in non-recoverable memory still follows the checkpoint-and-shutdown path of [`memory-safety.md`](memory-safety.md)).

## 15.6 Formal Asynchronous Compiler State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Compiler State Machine Phase (E4001 compliance)
$struct: $state_acomp_idle {
    uint64 timestamp;
}

$struct: $state_acomp_async_parsing {
    uint32 module_id;
    uint64 token_count;
}

$struct: $state_acomp_lookahead_optimizing {
    uint32 module_id;
    uint32 lookahead_window_size;
}

$struct: $state_acomp_free_vmem_verifying {
    uint32 module_id;
    uint32 verified_free_blocks;
}

$struct: $state_acomp_pipeline_tagging {
    uint32 module_id;
    uint32 tagged_waitlist_instructions;
}

$struct: $state_acomp_trampoline_emitting {
    uint32 module_id;
    uint32 fallback_trampolines;
}

$struct: $state_acomp_completed {
    uint32 module_id;
    uint64 binary_bytes;
}

$stmac: ($name <- "AsyncCompilerPipelineFSM"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_acomp_idle,
        $struct:$state_acomp_async_parsing,
        $struct:$state_acomp_lookahead_optimizing,
        $struct:$state_acomp_free_vmem_verifying,
        $struct:$state_acomp_pipeline_tagging,
        $struct:$state_acomp_trampoline_emitting,
        $struct:$state_acomp_completed
    ];
    $init: $struct:$state_acomp_idle;

    $transition: (from: $state_acomp_idle, to: $state_acomp_async_parsing, on: start_compilation);
    $transition: (from: $state_acomp_async_parsing, to: $state_acomp_lookahead_optimizing, on: ast_ready);
    $transition: (from: $state_acomp_lookahead_optimizing, to: $state_acomp_free_vmem_verifying, on: lookahead_planned);
    $transition: (from: $state_acomp_free_vmem_verifying, to: $state_acomp_pipeline_tagging, on: free_invariants_proven);
    $transition: (from: $state_acomp_pipeline_tagging, to: $state_acomp_trampoline_emitting, on: waitlist_tags_inserted);
    $transition: (from: $state_acomp_trampoline_emitting, to: $state_acomp_completed, on: binary_emitted);
}
```

One machine instance exists per module (per codegen unit during emission); the `module_id` field makes concurrent instances independent, and checkpointing the build (`vetra checkpoint`) saves only the active state struct per instance.

## 15.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Compiler Stage | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Module dependency DAG verdict publish | **SYNC-GATE (atomic verdict CAS, O(1))** | Incremental Tarjan SCC runs ASYNC on a private graph shard; the verdict `Acyclic`/`Cyclic` of a module closure is published by one CAS | Rejects cyclic `$import` graphs before the affected modules are dispatched (`ERR_COMP_DAG_CYCLE`); unaffected modules are never held back (Section 15.9.1) |
| Per-shard symbol-table epoch commit | **SYNC-GATE (atomic epoch CAS, O(1) per shard)** | One CAS of the shard's version pointer; there is no global lock | Prevents duplicate or torn symbol definitions across concurrent modules without serializing unrelated shards (Section 15.9.2) |
| Final native ELF/PE/Mach-O link publish (11e) | **SYNC-GATE (atomic publish, O(1))** | One atomic rename / CAS of the staged output | The image is complete and checksummed before this gate; the gate only makes it visible, so a reader sees all of it or none of it. Layout and checksums are bit-exact because they come from sorted keys and an ordered streaming hash, not from a barrier (Section 15.9.3) |
| Lexing, parsing & per-module type/borrow check | **ASYNC** (`$async`, `$handle[T]`) | Dual-worker / `$pl` pool | Compiles independent modules in parallel without blocking driver |
| VIR/MIR lowering, auto-vectorization & `$spec_predict` | **ASYNC** + interrupt | `$async` + `$intr_cycle` | Runs optimization passes and notifies dependent stages on completion |
| Incremental `.cache/` artifact & debug-info writes | **ASYNC** background | `$async` + DMA/NVMe IRQ | Flushes object caches asynchronously without stalling codegen |
| Type unification / constant folding of one function | **COMPUTE** | inline | short pure computation; never parks |

### Pure-Vetra Sync-Gate + Async-Compiler Pipeline Example

```vetra
$import: { $std::compiler::driver; }

$async $fn:"compile_module_graph_hyper_async"($ref ModuleGraph dag) -> Result[BinaryArtifact, CompileError] {
    # 1. Minimal Internal SYNC-GATE: verify acyclic module DAG before parallel dispatch
    comp_verify_dag_acyclic(&dag)?;

    # 2. Everything else runs asynchronously: one $handle per module, joined with await_all
    $var: Vec[$handle[ObjectUnit]] units <- comp_dispatch_modules(&dag);       # ASYNC fan-out (returns immediately)
    $var: Vec[ObjectUnit] linked <- await $intr_cycle.await_all(units)?;

    # 3. Minimal Backend-Necessary SYNC-GATE: deterministic final link-edit emit
    $ret Ok(comp_link_emit(&linked)?);
}
```

Compiler-internal helpers are ordinary `$fn`s in `$std::compiler::driver` named without dunders (`comp_verify_dag_acyclic`, `comp_dispatch_modules`, `comp_link_emit`); the earlier example's `__comp_..._sync__` names were Phase-0-shaped dunders inside a `$fn`, which `E0801` forbids with zero exceptions, and its `$handle: "h_build" <- $async $fn:...(dag)` immediately-invoked form is replaced by a plain `$async $fn` returning the result.

### Failure & Stability Invariants
- **No Cyclic Deadlocks**: `comp_verify_dag_acyclic` runs incrementally (ASYNC, per import-edge batch) and a module's workers are spawned only after the verdict of that module's closure is `Acyclic`; the verdict publish is the only synchronous step (Section 15.9.1).
- **Reproducible Emission**: link layout, relocation order and the build-id hash depend only on sorted keys and the ordered streaming hash (Section 15.9.3), so parallel worker scheduling order never alters output binary hashes; no blocking barrier is needed for this.
- **Cancellation**: dropping the `$handle` of a build cancels outstanding module units cooperatively (`CancelToken`); partially written artifacts live in a temp dir and are discarded (atomic rename on success only).


## 15.8 Non-Blocking Contract (NB-01..NB-10; shared with the interpreter)

This contract is the one normative statement of what "non-blocking" means for the compiler; the interpreter engine applies the same rules ([`interpreter-engine.md`](interpreter-engine.md) Section 18.8). "Blocking" means a worker thread (not just a fiber) stops making progress while waiting for another task, a lock, or an unbounded computation.

| Rule | Statement |
| :--- | :--- |
| NB-01 | **Gate bound.** A `SYNC-GATE` body performs at most `gate_ops_max` memory operations (default `256`, **PENDING R3-NB-01**), no loop whose trip count depends on input size, no allocation, no I/O, no wait on a `$handle`, and at most the one platform primitive named in its table row. Work that is O(input) is never a gate. |
| NB-02 | **Gates are commits, not computations.** All computation happens ASYNC into a private staging object; the gate is one atomic publish of it (CAS, pointer swap, or rename). If a step cannot be expressed as a staged publish, it is ASYNC and not a gate. |
| NB-03 | **No blocking join.** Every join is a dependency counter; the task that decrements it to zero runs the continuation. `await` parks only the calling fiber, never the worker thread, and no worker thread ever sleeps on a handle. |
| NB-04 | **COMPUTE is sliced.** A COMPUTE step has a slice budget (default `10_000` IR-node visits, **PENDING R3-NB-01**); when it exceeds the budget it yields at its next safepoint and resumes as an ASYNC continuation, so a COMPUTE step cannot starve ASYNC work. |
| NB-05 | **Backpressure never blocks.** A reservation on a bounded queue or memory budget returns a `Pending` handle; the producer fiber parks and its worker takes other work. |
| NB-06 | **Order by key, not by arrival.** Any ordering that influences output (symbol resolution ties, section layout, diagnostics order) is decided by a deterministic key; completion order and which task is the last arriver never influence output (Section 1.5). |
| NB-07 | **Gates do not nest** and a task holds at most one gate at a time; two gates on different shards may run concurrently. |
| NB-08 | **Cancellation never waits.** Every stage polls a `CancelToken` at yield points; cancelling a stage drops its staging object and returns immediately. |
| NB-09 | **Measurement.** Each gate records its operation count. `vetra check --gates` verifies NB-01 statically on gate bodies; a runtime overrun raises a warning diagnostic (no numeric code yet, **PENDING R3-NB-03**) and never aborts a build. Non-normative target: p99 gate time <= `20 us` on a reference x86-64 host. |
| NB-10 | **Stage order is a data dependency.** No stage is a barrier by itself; the only whole-program joins are the ones listed in Section 15.9, each a dependency counter (NB-03). |

## 15.9 Stage-by-Stage Non-Blocking Redesign of the Three Gates

### 15.9.1 Module graph and cycle check (stage 2): incremental, frontier-dispatched

- Imports are discovered while files are parsed (stage 1); a `$module` line of a `vpi.vtra` is a discovery edge as well (it adds the child to the parse queue, not an import edge). Initialisation order of a package (imports, declaration node, children by `$module` order, optional `$pkg_init`) is fixed by the verdict, never by file-system order ([`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10.5). Each batch of newly discovered `$import` edges is added to a private graph shard and checked by an *incremental* Tarjan SCC in ASYNC tasks; no task waits for the whole program's graph.
- A module is dispatched to stage 3+ as soon as the SCC verdict of its *import closure* is `Acyclic` (published by one CAS, NB-02). Modules whose closure is still being discovered do not hold back modules whose closure is complete.
- Determinism: when a cycle exists, the reported cycle is the lexicographically smallest cycle by canonical module path, independent of discovery order (NB-06); `ERR_COMP_DAG_CYCLE` carries it, and no module on or downstream of the cycle is dispatched.

### 15.9.2 Symbol table (stage 3): sharded epochs, no global lock

- The symbol table is split into hash shards by canonical module path. A module commits its `$export` surface by one CAS of its shard's version pointer to a fully built, immutable table (staged ASYNC first, NB-02); readers pin an epoch vector and never see a torn definition.
- There is no global lock. Two modules in different shards commit concurrently; the gate itself is one CAS attempt (NB-01: no loop); a commit whose CAS fails leaves the gate, re-runs the cheap merge against the new version as an ASYNC continuation, and attempts the gate again, so the retry loop lives outside the gate and never re-runs the module's analysis.

### 15.9.3 Link-edit (stage 11): an ASYNC pipeline with one O(1) publish gate

| Sub-stage | Work | Class | Waits for |
| :--- | :--- | :--- | :--- |
| 11a Ingest | as each object finishes stage 10, its symbols and relocations enter the sharded link symbol table | ASYNC, per object | only that object |
| 11b Resolve + GC + ICF | strong/weak/COMDAT resolution, `--gc-sections`, `--icf=safe`, duplicate/undefined detection; parallel over sorted chunks; ties decided by the `input order` key, never by arrival (NB-06) | ASYNC, per chunk | dependency counter "all inputs ingested" (NB-03) |
| 11c Layout freeze | section layout by the stable key `(output section, alignment desc, input order)`; `O(output sections)` | COMPUTE, sliced (NB-04) | 11b |
| 11d Relocate + write | relocation application, veneer/thunk insertion, PLT/GOT synthesis, section writes into a staging file or `$vmem` buffer; the SHA-256 build-id is computed by a *streaming hasher that consumes completed chunks in order*, so the value is identical to hashing the final file | ASYNC, per chunk | 11c; chunk `i` of the hash waits only on chunks `< i` |
| 11e Publish | one atomic rename / CAS of the staged output to the final path (and cache entry) | **SYNC-GATE, O(1)** | 11d dependency counter |

- **What remains a true dependency.** Whole-program resolution needs every input present. That single dependency is a counter (11a to 11b), not a blocked thread. The compiler hides it by (a) overlapping 11a with codegen of the remaining units, (b) linking independent outputs (several executables or shared objects in one workspace) concurrently, and (c) *incremental relink*: the result of 11b for an unchanged input is cached by content hash (`.vtramk`, Section 17.2), so a one-function change redoes only the affected chunks.
- **External linkers.** For `-C linker=ld.lld|ld|link.exe` the linker runs as a child process behind a `$handle` (the driver does not wait on a thread); the only gate in the driver is the publish of its staged output.
- **Equivalence.** The emitted bytes are identical to the former barrier design (Section 1.5): layout, relocation order, padding, symbol-table order and build-id depend only on sorted keys and the ordered hash.

## 15.10 Non-Blocking Execution Runtime (Threads and Worker Processes)

- **Scheduler.** Work-stealing pool of worker threads running fibers; `$handle` completion resumes the awaiting fiber on any worker. No pass uses a blocking primitive (mutex wait, condition-variable wait, thread join); shared state is immutable-after-publish or updated by CAS.
- **Optional out-of-process workers.** `-C worker_mode=thread` (default) or `process`. In `process` mode a codegen-unit task is sent to a worker process over a non-blocking channel (a `$chan` over a shared `$vmem` ring, or a socket on hosts without shared memory); the driver learns of completion through `$intr`, never by a blocking read. A worker crash or timeout re-issues the task (stages 1-10 are pure functions of their inputs, so a retry is idempotent); output bytes are identical for `thread` and `process` mode, for any worker count (Section 1.5). The mode, channel type and default are **PENDING R3-NB-02**.
- **Streaming between stages.** A function's VIR flows to instruction selection while other functions of the same module are still being optimized (per-function granularity, NB-10); an object flows into link ingest (11a) while other units are still emitting.
- **Bootstrap exception.** Stage 0/1 of the bootstrap (Section 11.3) are single-threaded and synchronous because the seed has no async runtime; this is outside the engine's runtime contract and is the only place NB-01..NB-10 do not apply.

### 15.10.1 Gate inventory after the redesign

| Gate | Primitive | Bound | Moved out of the gate into ASYNC |
| :--- | :--- | :--- | :--- |
| DAG verdict publish | one CAS | O(1) | incremental Tarjan SCC, graph shard updates |
| Symbol shard epoch commit | one CAS per shard | O(1) | table build, merge, duplicate detection |
| Link publish (11e) | atomic rename / CAS | O(1) | resolution, GC, ICF, layout, relocation, section writes, checksum |
| `vmem.pin`/`vmem.unpin` page-table commit | one page-table update | O(pages in one request), request capped at `gate_pin_pages_max` (default `512`, **PENDING R3-NB-01**); larger requests are split into several gates | planning, tier selection, migration (`vmem.migrate` is ASYNC) |
| State-machine transition (Section 15.6) | one CAS of the active state pointer | O(1) | state payload preparation |

---

# 16. REFERENCE SUPPLEMENT: DRIVER API, DIAGNOSTICS, REPRODUCIBILITY & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 16.1 Cross-Language Feature Parity Matrix

| Capability | C (gcc/clang) | C++ | Python | Rust (`rustc`) | Java (`javac`) | Vetra (`vetrac`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Optimization levels | `-O0..-O3,-Os,-Ofast` | same | none (`compile(..., optimize=0/1/2)`) | `-C opt-level=0..3,s,z` | none (JIT decides) | `-O0 -O1 -O2 -O3 -Os` (`-C opt-level=0..3,s,z`); Phase-0 override `__comp_opt__` |
| Link-time optimization | `-flto` | `-flto` | n/a | `-C lto=thin/fat` | n/a | `--lto=thin` / `--lto=full` (alias `fat`; whole-program SSA merge) |
| Profile-guided opt. | `-fprofile-generate/use` | same | n/a | `-C profile-generate/use` | JIT profile | `--pgo-gen <dir>` / `--pgo-use <file>`, `--sample-profile` |
| Sanitizers | `-fsanitize=*` | same | n/a | `-Zsanitizer` | n/a | `--sanitize=address,undefined,thread,memory,leak,vmem,cfi,shadow-stack,hwaddress,memtag` (see [`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 14, [`debug-engine.md`](debug-engine.md)) |
| Conditional compilation | `#if` | `#if`, `constexpr if` | `sys.platform` checks | `#[cfg]` | n/a | `$directive` build profiles, `@cfg(...)`, `--cfg` (see [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)) |
| Incremental build | make/ninja | same | `.pyc` | incremental dir | class files | content-addressed `.vtramk` cache (`__mk_hash__`) and the query graph (Section 17) |
| Cross-compile | `--target`, sysroot | same | n/a | `--target` | n/a | `--target=<triple>`, `--sysroot` (Section 10) |
| Debug info | `-g` DWARF | same | tracebacks | `-C debuginfo` | `-g` | `-g` DWARF/CodeView/DAP (`__dbg_dwarf__`) |
| Machine-readable diagnostics | `-fdiagnostics-format=json` | same | `ast`/`warnings` | `--error-format=json` | `-Xdiags` | `--error-format=json|sarif`, `--message-format=json` (the older `--diag-format` spelling is an alias of `--error-format`) |
| Reproducible output | `-ffile-prefix-map` | same | `PYTHONHASHSEED` | `--remap-path-prefix` | `-Xlint`/reproducible jars | `--deterministic`, `--remap-path-prefix`, deterministic pass order, SHA-256 bit identity (bootstrap Stage 2 == Stage 3) |
| Not provided | N-A: `-Ofast` global fast-math; preprocessor (`#include`/macros; use `$import`, `$comptime`, decorators); JVM-style classpath scanning; `-fpermissive`-style error downgrading; `-Z` unstable flags (use `$experimental` profile features); GCC plugin API |  |  |  |  |  |

## 16.2 Driver Contract (Reference)

| Property | Specification |
| :--- | :--- |
| Entry | `vetrac <subcommand> <inputs> [flags]`; subcommands: `build`, `compile`, `emit-ir`, `emit-asm`, `check`, `bootstrap` (CLI grammar); the `vetra` front-end adds the project-level commands |
| Exit status | the CLI exit-code table (`0` success; `1` compilation/semantic/Phase-0 error; `2` flag/argument error; `3` missing manifest/build file; `7` bootstrap `Stage 2 != Stage 3`; `130` interrupted; `128+signo` signal): see [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) Section 1.2. **ICE** (internal compiler error): exit `1` with `internal_error: true` in the JSON diagnostic and a reproducer bundle (the earlier text used exit `70`, a BSD `sysexits` code the CLI reserves and never emits: gap `R2-B4-14`) |
| Complexity | Lex/parse `O(n)` in source bytes; type inference `O(n * alpha(n))` with union-find; SSA construction `O(n)` (dominance-frontier based, or `O(n)` with the block-parameter construction of Braun et al.); register allocation `O(n log n)` (linear-scan, `-O0..-O2`) or `O(n^2)` bounded (graph-coloring, `-O3`; Section 5.2) |
| Thread-safety | Front-end is data-parallel per translation unit; the shared symbol table is append-only and published via epoch swap; mid-end passes run per-function in parallel, module-level passes are serialized |
| Memory ownership | Each pass owns its output arena; the arena is released to `$vmem` (`$tier2_dram`) in bulk when the next pass commits (no per-node frees); spilled cold arenas may be demoted to `$tier4_zram`/`$tier5_storage` under memory pressure |
| Determinism | Given identical inputs, flags and `__comp_passes__`, the emitted object bytes MUST be identical on every host (no timestamps, no absolute paths, no hash-map iteration order dependence) |
| Execution class | whole-driver call is `ASYNC` (`$handle[BuildResult]`); `vetrac` the process awaits it; the three O(1) publish gates of Section 15.7 are the only SYNC-GATEs, each bounded by NB-01 |

## 16.3 Edge Cases & Required Behavior

1. **Empty translation unit**: compiles to an object with an empty `.text`; no `$main` is an error only for `build` of an executable (`ERR_COMP_ENTRY_MISSING`).
2. **Self-import cycle**: fatal diagnostic that prints the full import cycle (`ERR_COMP_DAG_CYCLE`); compilation of dependent units halts.
3. **Integer literal wider than target register**: promoted through arbitrary-width inference (Section 2.4); lowering to a narrower target emits multi-limb sequences, never silent truncation.
4. **Dead code after `$ret`**: removed in the mid-end, but still type-checked and borrow-checked so errors are never hidden by DCE.
5. **ICE handling**: on internal failure the driver writes a reproducer bundle (sources, flags, pass bitvector, VIR dump at the failing pass) and exits `1` (see above); it MUST NOT emit a partial object file.
6. **Phase-0 dunder misuse** (`__comp_opt__` inside `$fn`): rejected with `E0801` before any lowering.
7. **Mixed-ISA features**: requesting AVX-512 lowering on a target without the feature bit falls back to the widest supported width and emits a `warning`, never an illegal instruction.
8. **Undefined behaviour**: Vetra defines overflow, shifts, out-of-range float->int, null/misaligned access in safe code; the optimizer never exploits UB (there is none); `$unsafe` operations that would be UB in C are *erroneous behaviour* with a defined trap in `$dev`.
9. **Symbol clash after monomorphization or ICF**: resolved by the stable hash suffix; address identity of functions is unspecified (documented).
10. **Very large functions** (`> 100_000` VIR instructions): the optimizer drops to `-O1` for that function (`W_OPT_FUNCTION_TOO_LARGE`) to bound compile time; graph-coloring is disabled above `20_000` live ranges.
11. **Cancelled build** (`SIGINT`): outstanding units cancelled, temp dirs removed, exit `130`.
12. **Out of memory in the compiler**: arena allocation failure is reported as `ERR_COMP_ICE` with the unit name; the compiler never aborts silently.

## 16.4 Diagnostic Catalog (Driver-Level)

| Condition | Severity | Required content |
| :--- | :-: | :--- |
| Unknown flag | error | flag text + nearest valid flag suggestion (`ERR_CLI_BAD_FLAG`) |
| Unsupported `--target` triple | error | list of supported triples |
| Phase-0 length/registry violation | error | `E_DUNDER_LENGTH_EXCEEDED` / `E_UNREGISTERED_DUNDER` |
| Pass pipeline conflict | error | both pass names, bitvector index (`ERR_CLI_BAD_CODEGEN_OPTION`, invalid `-C`/pass combination) |
| Reproducibility violation detected in CI (`--verify-determinism`) | error | first differing section + byte offset (`ERR_MK_027`) |
| IR verifier failure | ICE | pass name, offending instruction, dump path (`ERR_COMP_IR_VERIFY_FAILED`) |
| Unreachable relocation target | error | symbol, section, distance, suggested `-C code-model` (`ERR_COMP_RELOC_OVERFLOW`) |

> **Convention (`ERR-RANGE`)**: Engine diagnostics occupy `E9200`–`E9899` (`E9200`–`E9299` compiler/driver/test toolchain, `E9300`–`E9399` bootstrap targets, `E9500`–`E9599` accelerator gates, `E9600`–`E9699` ML/DL runtime, `E9700`–`E9899` network/process/security) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); engine diagnostics are numeric struct/table codes, and any engine `$enum` MUST carry `@error_band(...)`.

> **Registry**: §8.12 of the error registry now allocates per-enum slots inside the toolchain band `E9200`-`E9299`: `TestError` `E9202..E9219`, `CompileError` `E9220..E9229` (10 variants), the CLI proposal `E9230..E9269` (`R2-A1-01`), `FlowchartError` `E9270..E9289`, `RegexEngineError` `E9290..E9299`. The execution, debug and interpreter engines do **not** share this band: they sit in `E9400..E9499` (`DebugError` `E9400..E9439`, `ExecEngineError` `E9440..E9459`, `InterpError` `E9460..E9499`).

```vetra
@error_band("E9220..E9229")
$enum: CompileError : uint16 {
    ERR_COMP_DAG_CYCLE = 9220,              # cyclic $import graph (Section 15.7 gate)
    ERR_COMP_IR_VERIFY_FAILED = 9221,       # VIR verifier rejected a pass output (ICE)
    ERR_COMP_ICE = 9222,                    # generic internal compiler error incl. compiler OOM (reproducer written)
    ERR_COMP_UNSUPPORTED_TARGET = 9223,     # --target/--mcpu not supported by any back end
    ERR_COMP_LINK_UNDEFINED_SYMBOL = 9224,  # unresolved symbol at link
    ERR_COMP_LINK_DUPLICATE_SYMBOL = 9225,  # two strong definitions of one symbol
    ERR_COMP_RELOC_OVERFLOW = 9226,         # relocation out of range, no veneer possible
    ERR_COMP_CACHE_CORRUPT = 9227,          # query/object cache entry failed integrity check
    ERR_COMP_ENTRY_MISSING = 9228,          # executable build without $main
    ERR_COMP_CT_VIOLATION = 9229            # emitted machine code failed the $const_time audit
}
```

## 16.5 Worked Example: Bootstrap Reproducibility Gate (Pure Vetra)

```vetra
$struct: $state_repro_build {
    $id: 0;
    $name: "REPRO_BUILD";
    $stage: uint8;
}

$struct: $state_repro_compare {
    $id: 1;
    $name: "REPRO_COMPARE";
    $digest_a: uint256;
    $digest_b: uint256;
}

$struct: $state_repro_ok {
    $id: 2;
    $name: "REPRO_OK";
}

$struct: $state_repro_mismatch {
    $id: 3;
    $name: "REPRO_MISMATCH";
    $first_diff_offset: uint64;
}

$stmac: ($name <- "repro_gate_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_repro_build;

    $transition: ($from <- &$state_repro_build, $to <- &$state_repro_compare, $guard <- (stage3_done == true)){
        $current_state <- &$state_repro_compare;
    }
    $transition: ($from <- &$state_repro_compare, $to <- &$state_repro_ok, $guard <- (digests_equal == true)){
        $current_state <- &$state_repro_ok;
    }
    $transition: ($from <- &$state_repro_compare, $to <- &$state_repro_mismatch, $guard <- (digests_equal == false)){
        $current_state <- &$state_repro_mismatch;
    }
}

$test: "stage2_equals_stage3_bit_identity" {
    $var: uint256 d2 <- sha256_file("build/stage2/vetrac")?;
    $var: uint256 d3 <- sha256_file("build/stage3/vetrac")?;
    assert_exact(d2 == d3, "Stage 2 and Stage 3 compilers must be byte-identical (ERR_BOOT_012)");
}

$test: "two_clean_builds_are_byte_identical" {
    $var: BuildResult a <- await build_workspace("fixtures/hello", Flags::deterministic())?;
    $var: BuildResult b <- await build_workspace("fixtures/hello", Flags::deterministic())?;
    assert_eq(a.digest, b.digest);
}
```

## 16.6 Performance, Platform & Benchmark Guidance

- **Throughput targets** (guidance, not guarantees): front-end >= 1 M lines/s/core; SSA construction and `-O2` mid-end >= 200 k lines/s/core on a 3 GHz x86-64 core; `-O0` end-to-end >= 500 k lines/s/core; linking a 50 MB executable < 1 s with `vlink` (parallel relocation).
- **Platform notes**: AArch64 hosts use `CNTVCT_EL0` for pass timing, x86-64 uses `RDTSC` with invariant-TSC check; Windows/macOS/Linux differ only in the linker driver and object format (PE/COFF, Mach-O, ELF).
- **Benchmark**: use `$bench` (see [`testing-and-benchmarking.md`](testing-and-benchmarking.md)) with `$measure: ["ipc","stall_cycles"]` around `vetrac build` of the self-hosting corpus; record per-pass time (`--timings=json`) to detect superlinear passes; track peak RSS and `$vmem` arena high-water.
- **Test guidance**: golden-file tests for every diagnostic (`--error-format=json`), differential tests of Stage 1 vs Stage 2 output (same semantics, different bytes), fuzzing of the lexer with `$fuzz`, and a corpus-based *round-trip* test (`emit-ir` -> parse `.vir` -> `emit-ir` must be a fixed point).

---

# 17. INCREMENTAL COMPILATION, QUERY GRAPH & CACHES

## 17.1 Query model
Every phase of Section 1.4 is a **memoized pure query** `Q(inputs) -> output` keyed by a content hash: `parse(file_hash)`, `item_signature(def_id, tokens_hash)`, `typeck(def_id, signature_hashes)`, `borrowck`, `mono(def_id, type_args)`, `vir(def_id)`, `optimized_vir(def_id, O-level, profile_hash)`, `machine_code(def_id, target, mcpu, features)`. The dependency graph is recorded during execution (red/green algorithm as in rustc and Salsa): on rebuild, a query is *green* (reusable) if all its recorded inputs hash equal; only red queries are re-executed, and an *early cutoff* applies when a recomputed query yields the same output hash as before (so a comment-only edit re-parses one file and stops).

## 17.2 Caches
| Cache | Key | Value | Store |
| :--- | :--- | :--- | :--- |
| Query results (typed per-function data, VIR) | content hash (SHA-256 of inputs + compiler version) | binary VIR / signatures (`.virb`) | local CAS under `target/.cache/` with ECC (build DB, [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 2.10) |
| Object code per codegen unit | unit hash + flags | `.vobj` | local and optional remote CAS |
| Foreign translations | `.cache/$translate/{hash}/` | `bridge.so`, `symbols.map` | [`translational-engine.md`](translational-engine.md) Section 1.3 |
| PGO profiles | profile file hash | `.vprof` | part of key |
| Proof certificates | obligation hash | `.proof` | [`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 4.3 |

Cache entries are written asynchronously (temp file + atomic rename); a corrupted entry is detected by digest check and treated as a miss (`ERR_COMP_CACHE_CORRUPT` logged at `W_` level, rebuild continues). The cache never affects output bytes: a cold and a warm build must produce identical artifacts (checked by `--verify-determinism`).

## 17.3 Granularity and invalidation

A `vpi.vtra` content hash is part of the cache key of every unit in its import closure; a change confined to a child body re-keys only that child and the package's interface hash decides whether importers rebuild ([`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10.7).
Function-level for typeck/VIR/optimization, module-level for name resolution and exports, **codegen-unit level** for object code (`codegen-units`, `16` default; `1` in `$bootstrap`). Changing a function body invalidates that function's typeck/VIR and its CGU; changing a *signature* invalidates all callers' typeck. Generic functions are invalidated per instantiation. Changing a `$const` used in array lengths invalidates dependents of the evaluated value (value-hash, not name-hash).

---

# 18. JIT TIERS & THE REPL

| Tier | Trigger | Pipeline | Code quality | Use |
| :-: | :--- | :--- | :--- | :--- |
| 0 | first execution of a REPL statement / cold function | const-eval VIR interpreter | interpreted | REPL, `$comptime`, debugging |
| 1 | call count `>= 2` (profile counters) | `-O0` fast template codegen (no regalloc beyond local), baseline | `~3-10x` slower than `-O2` | quick warm-up |
| 2 | hot (`>= 1000` calls or loop back-edge count `>= 50_000`) | `-O2` pipeline with profile feedback from tier 1 counters, linear-scan/bin-packing allocation | near AOT | steady state |
| 3 | very hot (`>= 100_000`) or explicit `@hot` | `-O3` + `--mcpu=native` of the *running* host (allowed in JIT: output need not be reproducible) | AOT-class or better (host-specific) | kernels, `$pl` stages |

Mechanics: code is emitted into `W^X` pages (map RW, write, `mprotect` to RX; Apple Silicon `MAP_JIT` + `pthread_jit_write_protect_np`; AArch64 requires the publication sequence of Section 6.5: `dc cvau`, `dsb ish`, `ic ivau`, `dsb ish`, `isb`); call sites are patched through indirection cells updated with a single atomic store (the one SYNC-GATE of the JIT, equivalent to `__pipeline__` slot commit class); *on-stack replacement* (OSR) transfers a running loop from tier 1 to tier 2 at a back-edge safepoint using the stack-map; *deoptimization* returns to a lower tier when a speculative assumption (devirtualization guard, type feedback) fails, reconstructing frames from the same stack maps; compilation of hotter tiers runs on background workers (`ASYNC`), never on the executing routine. The REPL keeps one module per session with incremental re-definition (`@fn.chg`-style redefinition invalidates dependent tier-2/3 code). `--jit-warmup` forces tier 2 for benchmarking. LTO across resident modules uses the same VIR (`.virb`) kept in memory.

## 18.1 JIT Tier Promotion Policy (Normative)

- **Counters**: per-function `call_count: u32` and per-loop `backedge_count: u32` live in a `$tier0_cache`-resident profile slab (one 16-byte record per function, written with relaxed atomic increments by tier-0/1 code; no lock). Counters saturate, never wrap.
- **Promotion is asynchronous**: crossing a threshold enqueues a compile job on the JIT worker pool and the running code **keeps executing the old tier**; the new body replaces the indirection cell by one atomic store when ready (execution class `ASYNC` for the job, one `SYNC-GATE` for the cell store). A promotion never blocks the calling routine.
- **Deoptimization**: a tier-2/3 body carries guards (type-feedback, `$const` assumptions, inlining assumptions). A failed guard writes a deopt record and transfers to the tier-1 body at the matching VIR point (frame state materialized from stack maps); after `3` deopts of one function it is pinned at tier 1 for `60 s` to prevent compile/deopt thrash.
- **Code cache**: capped by `--jit-cache-mib` (default `256`); eviction is LRU over tier-3 then tier-2 bodies; tier-0/1 bodies are never evicted. Evicted bodies free their W^X pages after an epoch grace period (no routine can still be executing them).
- **Determinism**: `$bootstrap` and `$release` AOT builds never use the JIT; a REPL session that must be reproducible runs with `--jit=off` (tier 0 only).

```vetra
# The JIT shares CompileError (E9220..E9229); no new codes are added here.
$fn:"promote_if_hot"(&mut JitFnProfile p, u32 tier_now) -> Option[JitJob] {
    $if (tier_now == 0 && p.call_count >= 2) { $ret Some(JitJob::new(p.def_id, 1, JitOpts::baseline())); }
    $if (tier_now == 1 && (p.call_count >= 1000 || p.backedge_count >= 50000)) {
        $ret Some(JitJob::new(p.def_id, 2, JitOpts::o2_with_feedback(p.feedback)));
    }
    $if (tier_now == 2 && p.call_count >= 100000) { $ret Some(JitJob::new(p.def_id, 3, JitOpts::o3_native_host())); }
    $ret None;
}

$test: "jit_thresholds_match_the_tier_table" {
    $var: JitFnProfile p <- JitFnProfile::new(def_id: 7u64);
    p.call_count <- 1000;
    $assert: promote_if_hot(p, 1).is_some();
    p.call_count <- 999;
    $assert: promote_if_hot(p, 1).is_none();
}
```

> **PENDING CONVENTION (R2-B4-18)**: `JitFnProfile`, `JitJob`, `JitOpts`, the `--jit-cache-mib` / `--jit=off` flags and the deopt pin policy above are engine-level proposals not defined in `docs/conventions/`; the thresholds themselves are the Section 18 table.

## 18.2 REPL Semantics

- Each REPL input is one *compilation unit* `repl_<n>` whose items are appended to the session module; redefining a name creates a new version and keeps old callers bound to the old body unless `:rebind` is used (so a half-finished edit cannot break running routines).
- Incomplete input (open `(`, `[`, `{`, unterminated `'''` or `/?`) is detected by the lexer returning `E0812`/`E0813` *at EOF only* and the REPL prompts for continuation instead of reporting the error; any other lexer error is reported immediately.
- Expressions evaluate through tier 0 first; `$comptime` blocks always use the const-eval VIR interpreter (Section 18 table, tier 0), also inside the REPL.
- A blocking-looking call in the REPL (file read, network) is `ASYNC` like everywhere else: the REPL awaits the `$handle[T]` on its own routine and stays interruptible (`Ctrl-C` raises `$intr` cancellation on that routine only).
- Diagnostics reuse the batch renderer (`--error-format`), so a REPL error and the same error in a file are byte-identical except for the `repl_<n>` file name.

---

# 19. DEBUG INFORMATION, SANITIZER & PROFILING INSTRUMENTATION HOOKS

- **Instrumentation as VIR passes**: sanitizers (`--sanitize=...`), coverage (`--coverage`), PGO counters and `$bench` probes are VIR-to-VIR passes inserted at fixed points of the schedule (after mid-end for coverage/PGO so counters survive; before register allocation for sanitizers) and are part of the cache key. They never run inside `$const_time` regions without a recorded waiver (`ERR_COMP_CT_VIOLATION` if instrumentation introduces secret-dependent branches).
- **Runtime support libraries** (`libvetra_rt`, `libvetra_san`) are built by the same deterministic pipeline and linked statically in `$bootstrap`.
- **Debug-info fidelity at `-O2+`**: variable locations tracked via `dbg.value`; inlined frames described with `DW_TAG_inlined_subroutine`; `$micro_routine` suspended frames and `$stmac` active-state structs get synthetic types so the debug engine can print them; stack maps and DWARF CFI are generated from the same frame-layout data to prevent drift.
- **Frame pointers**: `force-frame-pointers=on` in profiling builds so `perf`/`pprof`-style sampling can walk stacks without DWARF.

## 19.1 Instrumentation Matrix

| Instrumentation | Flag | Inserted | Cost (typical) | Output | Constraint |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Address / memory sanitizer | `--sanitize=address` | before register allocation | ~2x time, ~2-3x memory | shadow map (1 byte per 8), redzones, quarantine | not allowed in `$const_time` regions without waiver (`ERR_COMP_CT_VIOLATION` otherwise) |
| UB sanitizer | `--sanitize=undefined` | mid-end | ~1.2x | per-check `ERR_DEBUG_SANITIZER_REPORT` payload | checks listed in [`debug-engine.md`](debug-engine.md) Section 5 |
| Thread / race sanitizer | `--sanitize=thread` | before register allocation | ~5-15x time | vector-clock reports | `$micro_routine` frames get synthetic thread ids |
| Coverage | `--coverage` | after mid-end | ~1.1-1.3x | `.vcov` region counters (source-region granularity) | counters are per codegen unit and merged by `vetra cov merge` |
| PGO instrumentation | `--pgo-gen` | after mid-end | ~1.3-2x | `.vprof` | profile hash is part of the cache key (Section 17.2) |
| `$bench` probes | implicit under `vetra bench` | VIR call sites | PMU read per probe | per-probe counters | probes are removed from `$release` artifacts |

## 19.2 Worked Example: Verifying That Instrumentation Is Cache-Keyed (Pure Vetra)

```vetra
$test: "instrumentation_changes_the_cache_key" {
    $var: BuildOpts plain <- BuildOpts::default();
    $var: BuildOpts cov   <- BuildOpts::default().with_coverage(true);
    $assert: unit_cache_key(plain, "lib.vtr") != unit_cache_key(cov, "lib.vtr");
    # Same options twice must hit: determinism of the key itself.
    $assert: unit_cache_key(cov, "lib.vtr") == unit_cache_key(cov, "lib.vtr");
}
```

> **PENDING CONVENTION (R2-B4-19)**: `BuildOpts`, `unit_cache_key`, the `.vcov` format and `vetra cov merge` are proposals; the invariant (instrumentation flags are part of the Section 17.2 cache key, and instrumented and plain builds never share objects) is normative.

---

# 20. FLAG PARITY: gcc / clang / rustc / javac / CPython -> `vetrac`

| Concern | gcc / clang | rustc | javac | CPython | `vetrac` / `vetra` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Optimize | `-O0..-O3 -Os -Oz` | `-C opt-level` | none | `-O`, `-OO` | `-O0..-O3 -Os`, `-C opt-level=0..3,s,z` |
| Debug info | `-g`, `-g1`, `-g3`, `-gsplit-dwarf` | `-C debuginfo`, `-C split-debuginfo` | `-g` | tracebacks | `-C debuginfo=0\|line-tables-only\|2`, `-C strip=debuginfo` |
| Target | `--target`, `-march`, `-mcpu`, `-mtune` | `--target`, `-C target-cpu` | `--release` | n/a | `--target`, `--mcpu`, `-C target-cpu`, `-C target-feature` |
| LTO | `-flto=thin\|full` | `-C lto` | n/a | n/a | `--lto=off\|thin\|full` |
| PGO | `-fprofile-instr-generate/-use`, `-fprofile-sample-use` | `-C profile-generate/use` | n/a | n/a | `--pgo-gen`, `--pgo-use`, `--sample-profile` |
| Sanitizers | `-fsanitize=` | `-Zsanitizer` | n/a | `PYTHONDEVMODE` | `--sanitize=` |
| Warnings | `-Wall -Wextra -Werror -Wno-x` | `-W/-A/-D/-F`, `--cap-lints` | `-Xlint`, `-Werror` | `-W` | `--warn/--allow/--deny/--forbid`, `--cap-lints` |
| Diagnostics | `-fdiagnostics-format=json`, `-fcolor-diagnostics` | `--error-format`, `--color` | `-Xdiags` | n/a | `--error-format`, `--message-format`, `--color` |
| Defines/cfg | `-D`, `-U` | `--cfg`, `--check-cfg` | `-D` (properties) | `-X` | `--cfg`, `--check-cfg` |
| Include/search | `-I`, `-L`, `-l`, `--sysroot` | `-L`, `-l`, `--extern`, `--sysroot` | `-cp`, `--module-path` | `PYTHONPATH` | `-L`, `-l`, `--module-path`, `--extern`, `--sysroot` |
| Output kind | `-c`, `-S`, `-E`, `-shared` | `--emit=`, `--crate-type` | `-d` | `py_compile` | `--emit=` kinds (Section 10.4) |
| Reproducibility | `-ffile-prefix-map`, `SOURCE_DATE_EPOCH` | `--remap-path-prefix` | `outputTimestamp` | `PYTHONHASHSEED`, `SOURCE_DATE_EPOCH` | `--deterministic`, `--remap-path-prefix`, `SOURCE_DATE_EPOCH` |
| Preprocess only | `-E` | `-Zunpretty=expanded` | n/a | n/a | `vetrac emit-ir`; decorator/`$comptime` expansion trace via `--timings`/`--dump-*`; N-A: textual preprocessor |
| Dependency info | `-MMD -MF` | `--emit=dep-info` | n/a | `modulefinder` | `--emit=deps` (`.vdep`) |
| Time report | `-ftime-report` | `-Z time-passes` | n/a | `-X importtime` | `--timings=html\|json` |
| Stack usage | `-fstack-usage` | `-Z emit-stack-sizes` | n/a | n/a | `--emit-stack-sizes` |
| Not provided | `-ffast-math` global, `-fpermissive`, `-fplugin`, GNU extensions toggles, `-Z` unstable flags | `-Z` flags | `--enable-preview` | `-X` implementation flags | use scoped `contract/fast_math` attributes and `$experimental` profile features |

> **PENDING CONVENTION (R2-B4-16)**: two flags used in this document are not in the CLI documents: `--verify-ir` (run the VIR verifier after every pass; default on in `$dev`/`$bootstrap`) and `--const-eval-limit` / `--recursion-limit` (compile-time evaluation and instantiation budgets). Proposed as `-C verify-ir=on|off`, `-C const-eval-limit=<n>`, `-C recursion-limit=<n>` following the existing `-C key=value` mechanism. See `gaps/B4.md`.

---

# 21. TEST STRATEGY FOR THE COMPILER ITSELF

1. **Unit/golden tests per phase**: lexer token streams, parser trees (resilient-parse goldens), name-resolution tables, type-inference results, VIR dumps (`--emit=ir` goldens after each pass with `--print-after=<pass>`), assembly goldens per target (instruction selection tables of Sections 5-7).
2. **Differential testing**: Stage 1 vs Stage 2 outputs execute identically on a corpus; `-O0` vs `-O3` equivalence under random programs (a Csmith/YARPGen-style generator over Vetra); x86-64 vs AArch64 (QEMU user-mode) results compared; interpreter tier 0 vs JIT tier 3.
3. **Property tests** ([`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 10): optimizer idempotence (`opt(opt(f)) ~ opt(f)` modulo canonical order), dominance/SSA invariants hold after every pass, `parse(print(ast)) == ast`.
4. **Fuzzing**: `$fuzz` targets for the lexer, parser, `.vir` reader, `.virb` reader, object-file readers/writers, linker input parsing; structure-aware grammar fuzzing of valid programs.
5. **Memory-model litmus tests** (MP, SB, LB, IRIW, 2+2W) on both ISAs, validating the atomic lowering tables of Sections 5.7 / 6.7 under `vetra test --sched-fuzz` and on real hardware.
6. **ABI conformance**: generated aggregate-passing corpus against the platform C compiler for SysV, Win64, AAPCS64 (the same corpus as [`translational-engine.md`](translational-engine.md) Section 18.6).
7. **Reproducibility**: two clean builds identical (`--verify-determinism=100`), cold vs warm cache identical, `-j1` vs `-jN` identical, different host paths with `--remap-path-prefix` identical.
8. **Bootstrap**: full `vetra bootstrap --verify-sha256 --cross-arch=x86_64,aarch64` in CI per release; DDC (Section 11.4) per release candidate.
9. **Constant-time audit**: `vetra audit ct` over emitted binaries of crypto packages ([`security-and-cryptography.md`](security-and-cryptography.md) Section 2.5).
10. **Performance regression**: `$bench` of self-compile time and per-pass timings with the baseline gate of [`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 2.4.

---

> **Sealed code (design, no code built)**: when a sealing scope is on, the compiler verifies the seal of every sealed dependency (signature, trust, revocation, rollback: checks V1 to V8) before reading its interface, uses the cleartext `INTERFACE` section for type checking, and does not decrypt implementation sections unless the signer granted it; as a producer it signs or seals its output after linking and can emit the portable VBF module next to machine slices. Sealing is off by default and never part of the bootstrap fixed point. See [`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) Section 1 and [`../platform/seal/1-overview-goals-and-threat-model.md`](../platform/seal/1-overview-goals-and-threat-model.md). Errors: `SealError` (`E7640..E7659`).

# 22. CROSS-LINKS AND `$export`
[`interpreter-engine.md`](interpreter-engine.md) · [`debug-engine.md`](debug-engine.md) · [`execution-engine.md`](execution-engine.md) · [`memory-safety.md`](memory-safety.md) · [`security-and-cryptography.md`](security-and-cryptography.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md) · [`translational-engine.md`](translational-engine.md) · [`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) · [`../vetra/vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md) · [`../cli/vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)

```vetra
$export: {
    CompileError, CompilerBootstrapper, StageDescriptor,
    $state_bootstrap_stage0_seeding, $state_bootstrap_stage1_building, $state_bootstrap_stage2_optimizing,
    $state_bootstrap_stage3_verifying, $state_bootstrap_verified_reproducible, $state_bootstrap_hash_mismatch_failed,
    $state_acomp_idle, $state_acomp_async_parsing, $state_acomp_lookahead_optimizing,
    $state_acomp_free_vmem_verifying, $state_acomp_pipeline_tagging, $state_acomp_trampoline_emitting,
    $state_acomp_completed
}
```


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

After VBF/DCVBF conversion (Section 0, AST-free pipeline) the compiler writes **placement annotations** into VBF function records: class bits (`data_parallel`, `sequential`, `memory_bound`, `compute_bound`, `control_heavy`, `matmul`, `reduction`, `elementwise`), shape hints, `last_use`/`saved_for_backward` liveness, tile outcomes (`tile_m`, `tile_n`, `tile_k`) and idempotence flags (doc 32 Section 1). Back ends are table-driven (`<target>.sel.tbl`, `<target>.shape.tbl`, doc 30 Section 6). Compilation requests at run time are async `COMPILE` work items; the engine is at `platform/vdk/compilation`.

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
