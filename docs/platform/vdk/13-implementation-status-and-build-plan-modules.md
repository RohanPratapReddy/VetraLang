# VDK: IMPLEMENTATION STATUS & THE BUILD PLAN'S MODULES (WHAT EXISTS UNDER `vetra/`, WAVES W0 TO W8, LANGUAGE GATES, TRACEABILITY)

- **NOTE**: This file answers one question for the VDK: *what of the kit exists today, and in what order will the rest be built?* It states the contents of the repository tree under `vetra/` (verified against the files), the state of each of the seven build plans, and the **build plan 7**: the mapping of the 167 documents of `docs/cli`, `docs/conventions`, `docs/engines`, `docs/others` and `docs/std` to Vetra modules, the language-feature gates that decide which module can be written when, the waves W0 to W8, the per-module test layers, the traceability and coverage gates, and the doc-example census. It is the status companion to the product files of this set; every other VDK file marks IMPLEMENTED and DOCUMENTED rows by the facts recorded here.
- **NOTE (sources)**: the tree under `vetra/`, `vetra/bootstrap/README.md`, `.dmp/plans/0-master-roadmap.md` and plans 1 to 7 (read-only inputs; the plans are private working notes that no document links). Plan numbers: 1 primitive compiler, 2 bootstrap compiler and language ladder, 3 language front end, 4 VIR, optimizer, back ends, objects, driver, 5 runtime, 6 interpreter, JIT, debugger, testing, 7 CLI, engines, conventions, rule books, standard library. The master roadmap (2026-11-14) fixes the rules; plan 7 is dated 2026-11-15.
- **NOTE (status marks)**: **IMPLEMENTED**, **DOCUMENTED** (specified in `docs/`), **PLAN** (planned in `.dmp/plans`, not built), **PLATFORM**, **PENDING CONVENTION (R6-VDK-nn)**.
- **NOTE (dates)**: facts are as of 2026-11-15.

## Table of Contents

1. [The Repository Tree Today](#1-the-repository-tree-today)
2. [State of the Seven Plans](#2-state-of-the-seven-plans)
3. [Component Status Table](#3-component-status-table)
4. [Build Plan 7: Scope and Hard Rules](#4-build-plan-7-scope-and-hard-rules)
5. [Division of Labour Between Plans](#5-division-of-labour-between-plans)
6. [The Inventory: 167 Documents](#6-the-inventory-167-documents)
7. [Language-Feature Gates](#7-language-feature-gates)
8. [The Bootstrap-Subset Strategy](#8-the-bootstrap-subset-strategy)
9. [The Waves](#9-the-waves)
10. [Per-Module Test Layers](#10-per-module-test-layers)
11. [Doc-Example Census](#11-doc-example-census)
12. [Traceability and the Coverage Gate](#12-traceability-and-the-coverage-gate)
13. [W0 Tooling: What Exists](#13-w0-tooling-what-exists)
14. [Risks and Owner Decisions](#14-risks-and-owner-decisions)
15. [Size and Calendar](#15-size-and-calendar)
16. [Pending Conventions](#16-pending-conventions)
17. [Cross-Links](#17-cross-links)

---

# 1. The Repository Tree Today

Verified listing of `vetra/` (top level and the first levels below it); the remaining directories of the scaffolding do not exist.

| Path | Content | Status |
| :--- | :--- | :-: |
| `vetra/build.vtramk` | root build file, 0 bytes | placeholder |
| `vetra/*.dis` | an empty file literally named `*.dis` (a leftover) | n/a |
| `vetra/bootstrap/primitive/` | `primitive_x86_64.asm`, `src/*.inc` (18 parts), `INTERFACES.md`, `README.md`, `VERSION` (0.1.0), `build.sh` | IMPLEMENTED |
| `vetra/bootstrap/src/` | `bootstrap_compiler.vtra` (generated, committed), `verify_reproducibility.vtra`, `compiler/` (about 70 part files plus interface documents `INTERFACES.md`, `FRONTEND_INTERFACES.md`, `BACKEND_INTERFACES.md`, `LADDER_INTERFACES{,_B,_C,_D}.md`, `order.txt`, `constants.tbl`, `messages_extra.table`) | IMPLEMENTED |
| `vetra/bootstrap/gate/` | `sha256.vtra`, `sha256sum.vtra`, `compare_files.vtra`, `gate_common.vtra`, `build_gate.sh` | IMPLEMENTED |
| `vetra/bootstrap/lib/` | `mem.vtra`, `str.vtra`, `hash.vtra`, `fmt.vtra`, `diag.vtra`, `README.md` | IMPLEMENTED |
| `vetra/bootstrap/spec/` | 27 documents and tables: contract, ladder, level grammars and semantics, owner decisions, primitive language and code layout, generated tables | IMPLEMENTED (documentation) |
| `vetra/bootstrap/tools/` | `amalgam.sh`, `amalgam_check.awk`, `decls.awk`, `subst_consts.awk`, `lint_names.sh`, `lint_names.allow`, `gen_messages.sh`, `generate_templates.sh`, `extract_messages.sh`, `extract_templates.sh`, `README.md` | IMPLEMENTED |
| `vetra/bootstrap/build_chain.sh` | the reproducibility chain | IMPLEMENTED |
| `vetra/bootstrap/a.vtra`, `b.vtra` | two 70-byte scratch programs | scratch |
| `vetra/engines/interpreter/` | `spec/` (`isa.tbl`, `instruction_set.md`, `container_format.md`, `verifier.md`, `verifier_messages.tbl`, `machine.md`, `debugger.md`, `bytecode_compiler.md`, `assembler.md`), `src/` (container, verifier, machine, disassembler, monitor, bytecode compiler, fuzz, generated tables), `tools/` (`assemble.sh`, `assemble.awk`, `expand.awk`, `gen_isa.sh`, `gen_messages.sh`), `unit/` (`vmtool.vtra`, `entry.vtra`), `build.sh` | IMPLEMENTED |
| `vetra/tests/primitive/` | 14 layers plus `scale` | IMPLEMENTED |
| `vetra/tests/bootstrap_compiler/` | 17 layer directories | IMPLEMENTED |
| `vetra/tests/interpreter/` | 12 layers | IMPLEMENTED |
| `vetra/tests/tools/` | doc and layout tooling with self-tests, `rungs.table`, `compiler_requests.table`, `doc_waves.table`, `gate_keywords.table`, `layout.allow`, `layout_digit_names.table`, `vtest.{sh,lib}`, `toolprobe.sh`, `stamp.awk` | IMPLEMENTED (W0) |
| `vetra/tests/stdlib/` | `doc_examples.manifest`, `trace/planned.table` | IMPLEMENTED (data) |
| `vetra/registrar.pkg.yml`, `engine_controls/`, `compiler/`, `cli/`, `std/`, `non_std/`, `data/`, `examples/`, `engines/{execution,memory_safety,debug,testing_bench,...}` | not present | PLAN |

Size: the tree holds on the order of 19,000 files, dominated by test case files (generated corpora and fixtures) rather than source.

---

# 2. State of the Seven Plans

| Plan | Subject | State at 2026-11-15 |
| :-: | :--- | :--- |
| 1 | x86-64 primitive compiler | **built**, frozen except bug fixes; 14 test layers green (about 2,100 checks plus a 20,000-iteration fuzz) per the master roadmap |
| 2 | bootstrap compiler and language ladder | **built through levels 0, 1a, 1b and 1c** (plan 7 Section 2: "built through level 1c"); level 2 contract and corpus skeleton in place; level 3 planned |
| 3 | language-1 front end (`compiler/{diagnostics,lexer,ast,parser,sema}`) | PLAN only; "Nothing under `vetra/compiler/` has been built" |
| 4 | VIR, optimizer, x86-64 back end, object layer and built-in linker, driver and CLI | PLAN only; 18 milestones M0..M17, about 152,000 lines of Vetra and 213 agent-days; critical path M0 to M5 |
| 5 | runtime: dunder engine, `$vmem`, Ring-0 `__pipeline__`, Hyper-Async executor, safety, security, hardware, testing engines | PLAN only |
| 6 | interpreter (tiers 0 to 3, JIT, REPL), debugger, testing tooling | partly built: **track A** (the bytecode machine for level-0 programs: container, verifier, integer-profile machine, bytecode compiler, monitor with reverse execution) is IMPLEMENTED; JIT, REPL, debugger front end, `vetra test|bench|fuzz` are PLAN |
| 7 | CLI, engines, conventions, rule books, standard library (167 documents) | PLAN; W0 tooling IMPLEMENTED |

Plan 4's own summary: the minimal first path is a `.vir`-input, `-O0`, spill-all x86-64 path writing a static ELF64 (milestone M2), then the local allocator, then the reproducibility gate at the `-O0` pass set (M5), then the O1 kernel passes and linear scan (M7); Win64 PE32+ and Mach-O are specified and built late (M13, M14); AArch64 is a separate plan; GPU, TPU and Neuron only as scaffolding. Its determinism rule: output bytes are a pure function of source bytes, flags, the pass bit vector and the compiler build id.

The master roadmap's decisions that shape the kit (defaults the owner may override): R1 independent bootstrap compiler with the amalgam path kept open; R2 the `$bootstrap` profile is amended to the bootstrap pass set (template code generation) and an optimized fixed point is gated separately; R6 the build driver sets the output mode with `chmod` (no `fchmod` intrinsic in the six-intrinsic language); R8 large units are built with `--arena-mb 40..64`.

---

# 3. Component Status Table

| VDK component (file) | Status | What exists |
| :--- | :-: | :--- |
| native compiler for level-0 to 1c Vetra, x86-64 Linux (3) | IMPLEMENTED | `bootstrap_compiler` and the primitive compiler |
| language front end for the full language (3) | PLAN | plan 3 |
| VIR, optimizer, other back ends (3, 10) | PLAN | plan 4 |
| built-in linker, native writers (4) | PLAN | plan 4 |
| bytecode generator (3) | IMPLEMENTED for level 0 | `vmtool compile` |
| assembler, disassembler, image tools (4) | IMPLEMENTED | `assemble.sh`, `vmtool` |
| build system (5) | PLAN | plan 7 W2 lane B |
| package manager and registry client (6) | PLAN | plan 7 W2 lane C |
| debugger for native code, DAP (7) | PLAN | plan 6 (TTD monitor) and plan 7 W3 |
| VM monitor with reverse execution (7) | IMPLEMENTED | `vmtool debug` |
| profiler, checkpoint tools (7) | PLAN | plans 5 and 6, plan 7 W3 |
| test, benchmark, fuzz runners (8) | PLAN | plan 6 core, plan 7 W3 `testing_bench` |
| repository test harness (8) | IMPLEMENTED | `vtest.sh`, the layer runners |
| formatter, linter, doc generator (9) | PLAN | plan 7 W2 lane E and W8 devtools |
| flowchart and regex engines (9) | PLAN | plan 7 W4 |
| standard library (all) | PLAN | plan 7 W1, W5 to W8 |
| installed layout, release descriptor (1) | PLATFORM | this set |
| VBF writer and tools, sealing, key, certificate and recovery tools (2, 3, 4) | DESIGN | no code; module families in Section 9.1 |
| bootstrap chain (12) | IMPLEMENTED | `build_chain.sh` |

---

# 4. Build Plan 7: Scope and Hard Rules

Scope: the 167 documents of `docs/cli` (3), `docs/conventions` (17), `docs/engines` (16), `docs/others` (2) and `docs/std` (129) turned into `.vtra` modules in the folder layout of the scaffolding document; out of scope: `docs/non-std` (16 documents, a later plan), `docs/adv-math-calc` (owner-locked, structure only), the compiler pipeline (plans 3 and 4), and the runtime and interpreter built by plans 5 and 6, which plan 7 only gates and extends.

| # | Hard rule (plan 7 Section 1, copied into every agent prompt) |
| :-: | :--- |
| 1 | **Language**: all code built from the docs is Vetra `.vtra`; no Python, C, Rust, Go, Java, JavaScript in product code, generators, tests or examples; assembly only for low-level conversion tables and bootstrapping (none planned here); repository tooling is `sh` and `awk` |
| 2 | **Names inside `vetra/`**: no digits or ordinals in file or folder names (spec-mandated names such as `x86_64`, `elf64`, `uint8`, `sha256` excepted); no `phase`, `plan`, `stage<N>` words in names, comments or docs; never mention `.dmp/` from `vetra/` |
| 3 | **Branch and agents**: commit to `dev` only; at most 5 agents at once; one owner per file; new files only unless the module owner says otherwise |
| 4 | **Tests first, independent oracles, deterministic**: expected values come from something other than the code under test; a deliberately wrong expectation must fail the harness; no timestamps, pids, paths, addresses, hash-iteration order or unfixed random seeds in output |
| 5 | **Layout**: the scaffolding document is law: module file names exactly those of its Section 3 tables, folders exactly those of Section 2; a doc needing more than one file gets a thin facade plus parts in a sibling folder named after the module, parts named by function, never by number (symbol ceiling of the bootstrap path: 32,768) |
| 6 | **Primitive compiler frozen**; bootstrap compiler changes belong to plan 2, full compiler changes to plans 3 and 4; plan 7 files a compiler request instead of editing them (`tests/tools/compiler_requests.table`) |

Terminology note: the task text says `vetra.mk`; the documents and scaffolding spell it `.vtramk` (`vetra make`, root file `vetra/build.vtramk`).

---

# 5. Division of Labour Between Plans

| Document | Built by plan 7 | Built by another plan | Plan 7 contribution |
| :--- | :--- | :--- | :--- |
| `compilation-engine.md` | nothing (acceptance only) | plans 3, 4 | acceptance corpus from its examples, trace rows, `cmd_compile` front |
| `interpreter-engine.md` | REPL command front | plan 6 | doctest census, trace rows; `repl_session`, `eval_single_step`, `dispatch_async` (new files only) |
| `execution-engine.md`, `memory-safety.md` | parts plan 5 leaves out (`async_clones`, `elastic_routing`, `vetragot_dedup`, `tc_os_giveaway`, `sync_fallback_engine`, `async_worker_pool`, `async_rate_limiter`; `vmem_boundary_guard`, borrow audit, ARC, slab guard, MTE/MPK front, generational GC, compaction FSM) | plan 5 (`vmem_controller`, `stackpointer_trans`, `ecc_bitflip`, `hot_checkpoint`, `ring0_pipeline`) | trace rows, `tests/vmem_resilience` extension tests |
| `debug-engine.md`, `testing-and-benchmarking.md` | everything beyond plan 6's TTD monitor and `$test`/`$bench`/`$fuzz` core: sanitizer front, `$verify`, property, mutation, snapshot, doubles | plan 6 | breakpoints, watchpoints, unwinding, inspectors, `test_runner`, `bench_timers`, `fuzz_pool`, `property_testing`, `snapshot_golden`, `test_doubles`, `coverage_mutation`, `verify_front`, `sanitizer_hooks` |
| conventions (17) | acceptance libraries and the `std/core` halves (`collections`, `errors`, `strings_format`, `linalg_containers`) | plans 3, 4 (lexer, parser, sema, VIR targets) | the `tests/conventions` suite, lint and check libraries |

---

# 6. The Inventory: 167 Documents

13.8 MB, 7,523 headings (levels 1 to 3 outside fences), 3,354 ` ```vetra ` examples. Per row of the inventory table: document path, size, headings, examples, target module paths exactly as the scaffolding gives them, dependencies, first-cut rung (lowest compiler rung at which a useful concrete subset can be written), full rung (highest gate any section needs), wave.

| Family | Documents | Target (relative to `vetra/`) |
| :--- | :-: | :--- |
| `docs/cli` | 3 | `cli/src/{cli_main, cmd_makefile, cmd_compile, cmd_execute, cmd_debug, cmd_checkpoint_load, cmd_pkg, cmd_test_bench, cmd_translate, completions}.vtra`, root `build.vtramk` |
| `docs/conventions` | 17 | acceptance suites `tests/conventions/<doc>/`, check and lint libraries, `std/core/src/{collections, errors, strings_format}`, `linalg_containers` |
| `docs/engines` | 16 | `engines/<name>/src/*` (15 runtime engine directories; the compilation engine is realized by `compiler/`) |
| `docs/others` | 2 | rule tables `engines/{regex_parser,flowchart_parser}/rules/` |
| `docs/std/core` | 33 | `std/core/src/*` |
| `docs/std/math` | 17 | `std/math/src/*` |
| `docs/std/ml-dl` | 15 | `std/ml_dl/src/*` |
| `docs/std/file` | 12 | `std/file/src/*` |
| `docs/std/crypto` | 9 | `std/crypto/src/*` |
| `docs/std/systems` | 9 | `std/systems/src/*` |
| `docs/std/science` | 7 | `std/science/src/*` |
| `docs/std/devtools` | 7 | `std/devtools/src/*` |
| `docs/std/backend` | 6 | `std/backend/src/*` |
| `docs/std/db` | 5 | `std/db/src/*` |
| `docs/std/net` | 4 | `std/net/src/*` |
| `docs/std/graphs` | 3 | `std/graphs/src/{graph_tree, trees_containers, graphs_algorithms}.vtra` |
| `docs/std/graphics-flow` | 2 | `std/graphics_flow/src/*` |

Mapping notes: engine rows with `*` fix only the folder; the owner names part files by function from the doc's top-level sections. `std/graphs` rows build only the three module files (tree, shadow and generator folders are owner-locked or provisional). `linalg_containers.vtra` is a scaffolding target without a module doc of its own, built in W6 and traced to `containers-vector,matrix,tensor-and-polynomials.md`. Doc sections inside one document differ in gate: every std doc ends with a "freestanding" or "reference" layer that needs nothing beyond rung 1c, while its `$stmac`, `$export`, hyper-async and `$vmem` sections need higher gates; the coverage tooling tags each section by heading keyword and the wave exit counts only sections whose gate is available.

---

# 7. Language-Feature Gates

Existing rungs: 0 primitive, 1a structure and sized scalars, 1b typed memory, 1c by-value structs, function pointers, fieldless enums, `$static` (**available**, `tests/tools/rungs.table`). The table is plan 7 Section 4.1.

| Rung | Adds | Provider | Modules gaining a first cut | Modules whose full gate it is |
| :-: | :--- | :--- | -: | -: |
| 1c | by-value structs, function pointers, fieldless enums, `$static` | bootstrap compiler (done) | 93 | 0 |
| G2a | payload enums, `$match`, exhaustiveness, hand-written `Option`/`Result` as ordinary enums | bootstrap compiler (level 2) | +25 | 4 |
| G2b | UFCS and `$impl` inherent methods (sugar) | bootstrap compiler | 0 | 0 |
| G2f | `f32`/`f64`, float literals, SSE2 code generation, compare and convert, `$sys_raw`, bit-cast intrinsics `f64_bits`/`bits_f64` | bootstrap compiler with plan 4's SSE2 encoder | +23 | 4 |
| G3a | template-style generics for `$fn`, `$struct`, `$enum` | bootstrap compiler (level 3) | +26 | 29 |
| G3b | `Option`, `Result`, `?`, `$spec` | bootstrap compiler | 0 | 21 |
| G4a | module resolution `$import: $std::<domain>::<module>`, `$export` lists, `registrar.pkg.yml` reader | full front end | 0 | 2 |
| G4b | `$const`/`$comptime` tables, `@cfg` pruning | full compiler | 0 | 2 |
| G5a | traits, `$impl X for T`, `$dyn` | full compiler | 0 | 8 |
| G5b | `$cls` with anti-dunder rules, inheritance | full compiler | 0 | 5 |
| G6 | closures `$lambda`, `$defer`, `$recover`, attributes, `$test`/`$bench`/`$fuzz` items, decorators | full compiler | 0 | 11 |
| G7 | `$stmac` with `$struct: $state_*` states (`E4001`) | full compiler | 0 | 2 |
| G8 | atomics, threads, futex, `$routine`, `$async`/`$await`/`$handle`, `$chan`, `$pl`/`$ppl` | runtime plus full compiler | 0 | 31 |
| G9 | `$vmem` tiers, `__xxx__` controls, `$tc`, `$tier` | plan 5 | 0 | 17 |
| G10 | SIMD vector types, `$einsum`/`$diagconv`, GPU and TPU intrinsics | plan 4 back ends | 0 | 21 |
| G11 | arbitrary-width `int4..int8k`, `uint4..uint16k`, `float4..float16k`, `cmplx` | full lexer and scalars | 0 | 10 |

Cumulative modules fully writable at each gate: G2a 4, G2f 8, G3a 37, G3b 58, G4 62, G5 75, G6 86, G7 88, G8 119, G9 136, G10 157, G11 167. State in the repository: only `1c` is `available`; every other row of `rungs.table` is `pending`. **93 of 167 modules have a useful first cut at rung 1c; 74 need level 2 or 3 features even for a first cut** (25 sum types, 23 floats, 26 generics).

Order of rungs proposed (plan 7 Section 4.2): start W1 at 1c at once (93 modules), then G2a and G2f in parallel (different compiler parts, +48 first cuts, 141), then G3a and G3b (the last 26 first cuts and 50 full gates), then the minimal runtime G8 (31 modules), G10, G9, then G5a, G5b, G6, G7, then G4a, G4b, G11. Until G4a the driver ships a `--root` map so module authors write the final `$std::` spelling in a one-line import-header file per family that the build rewrites (decision D5).

---

# 8. The Bootstrap-Subset Strategy

| # | Rule |
| :-: | :--- |
| 1 | **One interface, two bodies**: each module first appears as a concrete-typed subset behind the exact exported names and signatures of the doc, using the nearest concrete spelling (`Vec[T]` becomes `Vec_u8`, `Vec_i64`, `Vec_ptr`; `Result[T,E]` becomes a hand-written enum at G2a or a status code plus out-parameter at 1c); a `CONTRACT.md` per family lists the final generic signature, the stand-ins and the removal condition |
| 2 | **Stamping**: until G3a, `tests/tools/stamp.awk` expands one template source (`<module>.stamp`, generic spelling with marker comments) into the concrete instances listed in `stamp.list` (default `uint8 int32 int64 uint64 ptr str`, plus `float64` after G2f); generated files carry `generated by stamp; do not edit` and `stamp_check.sh` regenerates, diffs and fails on drift; at G3a the template becomes the real generic source and the concrete names stay as `$alias` lines |
| 3 | **Subset ladder per module**: sections needing a higher gate are traced `gated:G<rung>` and do not count against a wave until the rung exists; when the rung is recorded in `rungs.table` they turn red automatically |
| 4 | **Compilation paths**: A the bootstrap compiler builds the module and its tests into one amalgamated unit (budget 32,768 symbols; `--arena-mb 40..64`; large families split into several test executables, never several ABIs); B `vmtool exec` for integer-profile programs (slow but independent: the second implementation for differential runs); C after plans 3 and 4, `vetrac build` |
| 5 | **What the full compiler must provide** so that modules compile unchanged: all of Section 7 up to G11 with the pinned spellings of `language_ladder.md` Section 6; `$import: $std::..`, `$export` lists, `registrar.pkg.yml` members `std/*`, `engines/*`, `cli`; a driver compiling one family plus its tests (`vetra test --workspace ... --all`); a deterministic mode with no `--emit-ir` dependence; enough symbol capacity that facade-plus-parts families compile without amalgamation; the diagnostics registry |
| 6 | **Compiler requests**: a construct no rung offers is a one-paragraph row (construct, doc section, workaround) in `tests/tools/compiler_requests.table`; no module invents syntax |

---

# 9. The Waves

Parallelism: at most 5 agents (lanes A to E). Single-owner shared files (the wave integrator): `vetra/registrar.pkg.yml`, `vetra/build.vtramk`, `tests/stdlib/trace/*.map`, `tests/stdlib/doc_examples.manifest`, `tests/tools/rungs.table`. Every wave ends with suites green (paths A and B), coverage gate green, name lint green, commit to `dev`.

| Wave | Content | Docs | Size | Entry | Exit |
| :-: | :--- | :-: | :--- | :--- | :--- |
| W0 | doc tooling and gates (`doc_sections.awk`, `doc_examples.sh`, `doc_exports.awk`, `cover.sh`, `check_layout.sh`, `stamp.awk`, `vtest.sh`, `rungs.table`, `compiler_requests.table`, `toolprobe.sh`) | | 1 week, 2 agents | none | the tools pass their own tests with deliberately wrong inputs failing; `cover.sh` runs on the empty trace and reports all 167 docs uncovered; the 3,354-block census generated: **DONE** |
| W1 | std foundation: `std/core/src/{mem, memory_ops_casting, memory_resources, strings_format, encoding, io, fs, hash, time, sync, errors, exceptions, collections, utilities, clib}` and `std/math/src/math` (integer part first) | 16 | 1.2 MB, about 30k to 49k lines, 4 weeks, 5 agents | W0; level 1c | every available section mapped and tested; at least 60% of the census blocks classified `runnable` or `test` pass; 20 sample programs under `examples/` compile on path A and run equal on B; determinism check |
| W2 | conventions libraries and CLI skeleton: lane A `cli_main` with parser, command registry, `$CliDispatchFSM` as a state table until G7, completions generator; B `cmd_makefile` (`.vtramk` reader, Phase-0 first, SHA-256 DAG, `$BuildGraphFSM`) and root `build.vtramk`; C `cmd_execute`, `cmd_debug`, `cmd_checkpoint_load`, `cmd_compile`, `cmd_pkg`, `cmd_test_bench`, `cmd_translate`; D `tests/conventions/<doc>/` suites plus the completion of `collections`, `errors`, `strings_format`; E check and lint libraries (name law, layout checker, dunder placement, `$stmac` front) so `vetra check --verify-scaffolding` runs | 19 (45% plan 7's) | 1.8 MB, 25k to 40k lines, 5 weeks | W1 lanes C and D landed | a `vetra` binary built by path A runs `new init make check run test` against a sample workspace; every flag table of the three CLI documents has a table-driven test (flag, arity, exit code); one suite per convention doc; `--verify-scaffolding` passes on the repository |
| W3 | engines on the foundation: compilation acceptance corpus; REPL front; the 12 execution files plan 5 does not own; memory-safety parts; debug breakpoint, watchpoint, unwind, frames, inspectors, sanitizer front; hardware control (`process_descriptor`, `numa_pinning`, `affinity`, `clocks_counters`, ...); testing (`test_runner`, `bench_timers`, `fuzz_pool`, ...) | 7 | 0.9 MB, 22k to 36k lines (half plan 7's), 4 weeks | W1, W2; plan 5 and 6 contracts frozen | each engine's available sections mapped and tested; `tests/vmem_resilience` extended; every engine contract has a real and a stub implementation behind one interface; hardware, enclave, DPDK and GPU paths are simulation or capability-probe only (`SKIP(hw)`) |
| W4 | rule books, regex and flowchart engines: `rules_gen.sh` (awk) generates data modules from the two rule books with a `source-sha256` header and a drift check; `engines/regex_parser/src`, `engines/flowchart_parser/src`, `std/core/src/{regex, flowchart}` | 6 | 1.7 MB (1.26 MB data), 11k to 18k hand-written lines plus tables, 4 weeks, 3 agents | W1 (can overlap W2 and W3) | rule tables checked; regex against `grep -E` and `awk` and the rule book's case tables; flowchart against worked traces and a Mermaid corpus extracted from the rule book |
| W5 | std core rest (16: `algo, collections_abc, compress, concepts_traits, concurrency, decorators, functional_dataclasses, future_typing_annotations, generics_templates, hooks, iterators_algorithms, profiler, routines, serialization_marshal, stl_containers, streams`) and file formats (12) | 28 | 1.7 MB, 42k to 68k lines, 6 weeks | G2a; W1 | oracles: host `gzip xz zstd bzip2 zip unzip`, `jq`, `awk`, RFC and format-spec vectors typed into hex tables, `sqlite3 .dump` |
| W6 | math, graphs, tensor, backprop: `std/math` (16), graphs (3), `linalg_containers`, `engines/tensor`, `engines/backprop_wube` | 22 | 1.7 MB, 42k to 68k lines, 6 weeks | G2f (G3a preferred) | oracles: `awk -lm`, `bc -l` at 20 digits, closed forms, identities, small hand-checked graph cases |
| W7 | crypto (9), net (4), db (5), and the network, database, distributed, translational, security engines | 23 | 1.9 MB, 47k to 76k lines, 7 weeks | W5 `compress`, `streams`; minimal G8 | oracles: NIST and RFC vectors in hex tables, `openssl` and `sha*sum` where present; all network tests on loopback with fixed ports, never external hosts, no web fetches by agents |
| W8 | ml-dl (15), science (7), graphics-flow (2), systems (9), backend (6), devtools (7) | 46 | 2.7 MB, 67k to 108k lines, 10 weeks | W6 for ml-dl, W3 for systems | oracles: hand- or awk-computed fixed datasets, finite-difference gradient checks, closed-form physics, hardware modules against simulators, GUI and TUI against recorded frame buffers |

The standard library's own devtools (`std/devtools`: formatter, linter machinery, LSP and SARIF bridge, watcher, incremental graph) arrive in W8; the `vetra fmt`, `lint`, `check`, `doc` commands of file 9 therefore depend on W2 lane E and W8.

## 9.1 Modules for VBF, Sealing, Certificates and Recovery (Plan Addendum of 2026-11-15; DESIGN)

Plan 7 carries an addendum (Section 11 of the plan file; read-only for this set, quoted here) that adds the platform products to the waves: **W1** std crypto sealing primitives with RFC test vectors as oracles; **W2** the CLI families `seal`, `unseal`, `keys`, `vbf` with the verification hooks in the compile, run, exec and debug paths; **W3** the VBF writer, reader and verifier, the VBF lowering driver, sealed-image verification in the interpreter, execution and debug engines, and the atomic rematerialization transaction; **W4+** the conformance suites of `docs/platform/*`. The table maps the module families that the design sets need onto those waves. Rows marked "not in the addendum" are **recommendations to the plan owner**, not changes to the plan; the plan file is not edited here.

| Module family (proposed names) | Content | Wave | In the addendum | Owner documents |
| :--- | :--- | :-: | :-: | :--- |
| `std/crypto` sealing primitives | Ed25519 (strict verify), X25519 and the Ed25519 conversion, HKDF-SHA256, XChaCha20-Poly1305, SHA-256/512, with the RFC 8032, 7748, 5869, 8439 vectors as independent oracles | W1 | yes | [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md), [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md) |
| `$std::crypto::seal` (seal library) | container builder and parser, manifest TLV codec, section AEAD, key wrap, signature records, trust store and revocation list readers; the vectors of file 9 of the seal set | W1 (after the primitives) | no | seal set, Section 8 of [`../seal/10-conformance-failure-modes-and-pending.md`](../seal/10-conformance-failure-modes-and-pending.md) |
| VC library | VC, CSR and `VRL` codecs, armor, chain validation, trust store extension, issuance policy; the vectors of [`../seal/20-vc-test-vectors-and-worked-example.md`](../seal/20-vc-test-vectors-and-worked-example.md) | W1 to W2 | no | [`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) to file 22 |
| `vbf` library | VLZ codec (range coder, dictionaries, reference encoder), `ULEB`/`SLEB`, container reader and hash checks (96-byte header, variable section table), `.vbfs` printer and parser, canonical writer, verifier checks 1 to 17, `canon`, `strip`, `diff`, `link` | W3 (steps 1 to 4 of the build order need only a hand-built in-memory VIR) | yes (engine part) | [`../vbf/23-implementation-status-and-pending-conventions.md`](../vbf/23-implementation-status-and-pending-conventions.md) Section 4 |
| VBF emission and lowering | writer between phases 8 and 9 of the compiler (file 3 Section 5.4), VM lowering to `.vmar`, native lowering for x86-64 and AArch64, `vbf lower` | W3 (needs the compiler VIR of plan 4) | yes | [`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md) |
| seal agent, materializer, transaction | agent service, IPC, key store adapters, journal, staging, commit, recovery, cache, audit log; verification hooks in the interpreter, execution and debug engines | W3 | yes | [`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md), [`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md) |
| CLI fronts | `cmd_seal`, `cmd_keys`, `cmd_vbf` (the addendum also names `unseal`, which the seal set does not define, file 2 conflict C-13); `cmd_vc`, `cmd_dcvbf`; completion generator additions | W2 lane A | yes for `seal`, `keys`, `vbf`; no for `vc`, `dcvbf` | [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) |
| DCVBF emitter and decompiler | recovery sections, wraps, retained front-end data (file 3 Section 3.4), recompilation check, audit | after W3 (needs the full front end of plan 3 and the VBF writer) | no | [`../dcvbf/8-emission-and-back-conversion-procedures.md`](../dcvbf/8-emission-and-back-conversion-procedures.md) |
| conformance suites | layers `golden`, `canon`, `roundtrip`, `negative`, `fuzz`, `determinism`, `limits` for VBF; known-answer, malicious-manifest, transaction and crash tests for the seal; VC and DCVBF positive and negative tests; fuzz targets of file 8 Section 8.1 | W4+ | yes | [`../vbf/20-conformance-and-test-plan.md`](../vbf/20-conformance-and-test-plan.md), [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md), [`../dcvbf/15-conformance-tests.md`](../dcvbf/15-conformance-tests.md) |

Rules unchanged: product code is `.vtra` only, the test oracles are host tools (`openssl` for Ed25519, SHA-256 and HKDF vectors where present; `SKIP(tool)` otherwise), the hygiene layer applies, and no module name, identifier or comment under `vetra/` carries plan, phase or numbering wording. All rows are DESIGN: nothing of this table exists under `vetra/`.

---

# 10. Per-Module Test Layers

Plan 7 Section 5.9 (all waves):

| # | Layer | What | Oracle |
| :-: | :--- | :--- | :--- |
| 1 | contract | every exported symbol and error code of the doc exists with the doc's signature | `doc_exports.awk` output diffed with a symbol listing of the module |
| 2 | unit | each documented function, table-driven, edge cases from the reference supplement | values from the doc, awk or `bc`, published vectors |
| 3 | differential | module against a host tool or second implementation | `toolprobe.sh` table; path B versus path A |
| 4 | property and fuzz | round trips, algebraic laws, parser robustness | fixed-seed awk generator, fixed case count |
| 5 | doc examples | every ` ```vetra ` block classified and run as far as its class allows | the doc text |
| 6 | determinism | build twice, run twice, byte-compare outputs and the unit hash | `sha256` from `bootstrap/gate` |
| 7 | hygiene | no untracked files after the run, name lint, no private-folder mention, no digits in names | `lint_names.sh`, `check_layout.sh` |

Absent oracle tools make the dependent checks `SKIP(tool)` and are listed in the report; the oracle table of host tools is `sha256sum sha1sum md5sum cksum gzip xz zstd bzip2 base64 od printf date bc awk jq sqlite3 openssl nc` (`toolprobe.sh`).

---

# 11. Doc-Example Census

The census tool extracts and classifies every ` ```vetra ` fence of the document families `cli conventions engines others std` (default `DOC_DIRS`), never reading headings inside fences.

```text
sh tests/tools/doc_examples.sh index|manifest|census DOCS OUT
```

| Mode | Output |
| :--- | :--- |
| `index` | one line per block: `block-id\|doc\|section\|ordinal\|first line\|last line\|sha256\|class\|reason` |
| `manifest` | the format of `tests/stdlib/doc_examples.manifest`: `block-id\|class\|status\|sha256\|reason` with `status` `gated:<rung>`, `pseudo` or `unrun` |
| `census` | counts per class, per status and per document family, and the total |

Block classes: runnable, test, fragment (parsed only), gated, pseudo. Output is sorted by document path then line and holds no time, process id or absolute path: two runs give the same bytes. Block ids are `<doc stem>/<section dir>/<ordinal>`; the blocks are written under `OUT` as `.vtra` files (outside the repository). Exit `0`, `1` on a malformed document (unterminated block), `2` usage.

Doc-specified behaviours become differential tests: tables of expected results inside documents (error-band tables, keyword and operator tables, flag tables) are turned into test vectors by awk (plan 7 Section 6.4).

---

# 12. Traceability and the Coverage Gate

## 12.1 Section ids and trace maps

Every heading of a document gets an id `<doc-stem>#<n.m>`; headings inside fences are never read. `tests/stdlib/trace/<family>.map` has one line per rule, eight `|`-separated fields:

| Field | Content |
| :-: | :--- |
| 1 | doc stem |
| 2 | section id glob |
| 3 | kind: `auto`, `normative`, `example`, `table`, `errors`, `informative`, `gated-by-heading`, or `informative:<justification>` |
| 4 | module path (file, folder/ or glob; `-` is not accepted) |
| 5 | symbols |
| 6 | test suite folder under `tests/` |
| 7 | status: `done`, `partial`, `informative`, `gated:G..`, `external:<owner>` |
| 8 | lane A to E |

The first matching rule wins. `planned.table` already exists under `tests/stdlib/trace`.

## 12.2 The coverage gate `tests/tools/cover.sh`

```text
sh cover.sh [-d DOCS] [-m MAPDIR] [-r VETRA] [-M MANIFEST] [-w WAVE] [-c WAVE] [-e] [-q]
```

Checks: (1) section list of every document, (2) UNMAPPED, (3) NOMODULE, (4) NOTEST, (5) ORPHAN, (6) ORPHANMODULE, (7) example check, (8) MISSINGSYM, (9) MISSINGCODE, (10) STALEPARTIAL and GATEOPEN, (11) per-wave and per-document summary whose total must equal the heading count; BADRULE and BADINFO report malformed rules. `-e` is expected-failing mode (exit 0 when the gate fails because the code is not built yet; exit 1 when it unexpectedly passes). Exit `0` clean, `1` violations, `2` usage.

## 12.3 Other drift gates (plan 7 Section 7.5)

`check_layout.sh` (codes `EXTRAFILE`, `EXTRADIR`, `CASE`, `DIGITS`, `DMPREF`, `MISSING` with `-c`), `stamp_check.sh`, `rules_check.sh` (regenerate rule tables in scratch and diff), the generators' `--check` modes, `lint_names.sh`. A trace row marked `gated:<rung>` turns into an error in `cover.sh` as soon as the rung is `available` in `rungs.table`.

---

# 13. W0 Tooling: What Exists

| Tool | File | Purpose | Test |
| :--- | :--- | :--- | :--- |
| section ids | `tests/tools/doc_sections.awk`, `doc_common.awk` | headings to ids, kind and gate tags | `doc_sections_test.sh` |
| examples | `doc_examples.sh`, `doc_examples.awk`, `doc_examples_check.sh` | extract, classify, manifest, census | `doc_examples_test.sh` |
| exports | `doc_exports.awk` | `$export` lists and error-code tables of each doc as the expected-symbol oracle | `doc_exports_test.sh` |
| coverage gate | `cover.sh`, `cover.awk` | Section 12.2 | `cover_test.sh` |
| layout | `check_layout.sh`, `check_layout.awk` | tree against the scaffolding tables; exceptions in `layout.allow`; digit-name tokens in `layout_digit_names.table` | `check_layout_test.sh` |
| stamping | `stamp.awk`, `stamp_check.sh` | concrete-instance generation and drift check | `stamp_test.sh` |
| harness | `vtest.sh`, `vtest.lib` | build with path A, run with paths A and B, compare to `expect` files, run twice, fail on leftover files; `--selftest` proves wrong expectations, nondeterminism, bad statuses and dirty runs all fail | `vtest_test.sh` |
| oracle probe | `toolprobe.sh` | `present`/`absent` per host tool; `need TOOL...` prints `SKIP(<tool>)` and exits 3 | `toolprobe_test.sh` |
| tables | `rungs.table`, `compiler_requests.table`, `doc_waves.table` (owning wave, first-cut and full gate per doc), `gate_keywords.table` | state | |
| runner | `tests/tools/run.sh` | runs the above | |

---

# 14. Risks and Owner Decisions

Plan 7 Section 8 lists risks (symbol ceiling of the bootstrap path, the size of the library, compiler-rung timing, oracle availability, hardware-only behaviours) and Section 10 the owner decisions with defaults, among them: floats pulled forward (D2), the `$std::` import spelling through a root map (D5), simulation-only hardware tests (D10), no web fetches by agents (D11). Master roadmap decisions R1 to R9 are summarized in Section 2. All are defaults the owner may override; nothing blocks wave W1.

| Risk | Mitigation recorded |
| :--- | :--- |
| the 32,768-symbol ceiling of the bootstrap path | facade-plus-parts families, several test executables, `--arena-mb 40..64`, no amalgamation once the full compiler exists |
| 74 modules need higher rungs | concrete subsets plus stamping; `gated:` status |
| documents lag implementation (for example the level-1c README) | this set records the lag instead of editing the documents |
| no hardware | simulation, capability probes, `SKIP`, never `PASS` |
| the two Python test generators in `tests/primitive/{codegen,disasm}` | known exceptions to be rewritten (master roadmap rule 6) |

---

# 15. Size and Calendar

| Quantity | Value |
| :--- | :--- |
| documents mapped | 167 (3 cli, 17 conventions, 16 engines, 2 others, 129 std) |
| volume of `.vtra` modules | about 275k to 445k lines (25 to 40 lines per doc KB, only what plan 7 owns) plus about the same of tests |
| calendar | about 47 weeks at 5 agents in sequence; 25 to 40 weeks when waves overlap with compiler rungs |
| gate on every wave | `sh tests/tools/cover.sh` and the census green, plus the module suites, committed to `dev` |
| plan 4 | about 152,000 lines of Vetra, 213 agent-days, milestones M0 to M17 |

---

# 16. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-11 | the VDK release scheme and how component readiness (rungs, waves) is reported in a release |
| R6-VDK-19 | the mapping of levels to editions |

---

# 17. Cross-Links

[`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) · [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) · [`8-test-benchmark-and-fuzz-tools.md`](8-test-benchmark-and-fuzz-tools.md) · [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) · [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) · [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)


- **Addendum (catalog, add-only)**: `docs/std/math` gained 3 catalog host specs (`advmath_discrete_math`, `advmath_discrete_calculus`, `advmath_discrete_transforms`) + index `std-advmath-catalog-index.md`; module build order PENDING; `std/math` is now 20 specs.
