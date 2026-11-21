# VVM ARCHITECTURE & GOALS (THE VETRA VIRTUAL MACHINE)

- **NOTE**: The **VVM** (Vetra Virtual Machine) is the engine that executes Vetra bytecode images (`.vmar`). It is the layer that the JVM is in the Java platform: it knows nothing about source text, libraries or tools, it only loads, verifies, links and runs images. The Runtime Environment (VRE, `vre/`) wraps it with the standard libraries; the Development Kit (VDK, `vdk/`) wraps that with the compiler and tools. Layering and glossary: [`0-index.md`](../0-index.md), [`1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md).
- **NOTE (execution modes, added)**: the VM path and the native path are both first-class and selectable per program (`interpret`, `tiered`, `native`, `auto`); see [`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md) (DESIGN).
- **NOTE (executor status, added)**: the VBF executor of path A is **IMPLEMENTED** in `vetra/platform/vvm/vbf_interpreter` (an interpreter of the core operations, the vector family, atomics, number theory and 57 of the 70 float math operations over the verified VBF module, with the mode policy and the tier-up controller; the complex family, 13 special functions, installed tier-up code and streaming start are open): the list, the measured numbers and the open points are in [`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md) Section 17 and in the package files `INTERFACES.md` and `GAPS.md`. The earlier integer-profile machine in `platform/vvm/interpreter` is unchanged and does not run VBF.
- **NOTE**: This file is the architecture entry of the VVM set (`vvm/`). It does not repeat what the engine specifications already say; it fixes the *machine* view and points at the normative owners: [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) (ISA, tiers, JIT, sessions), [`../engines/memory-safety.md`](../../engines/memory-safety.md) (`$vmem`), [`../engines/execution-engine.md`](../../engines/execution-engine.md) (scheduler, `$tc`), [`../engines/debug-engine.md`](../../engines/debug-engine.md), and the implemented slice `vetra/platform/vvm/interpreter/` (spec folder `spec/`).
- **NOTE (status marks)**: every capability in the VVM set is marked **IMPLEMENTED** (exists in `vetra/platform/vvm/interpreter`, integer profile, "Track A"), **DESIGN** (specified in `docs/engines`, not built) or **PLATFORM** (new in this documentation set, defined only here). Where the implemented slice deviates from the engine document, the implemented behaviour is stated and the deviation listed in the conflict table of Section 10.
- **NOTE**: All code fences follow the `$xxx` standard. Assembly never appears in `docs/platform`; the `.vasm` text form of the bytecode is described in prose and tables only.
- **NOTE (error codes)**: no error code is invented in the VVM set. Runtime failures reuse `InterpError` (`E9460..E9477`), `VmemFailure` (`E8301..E8355`), `ExecEngineError` (`E9440..E9457`), `DebugError` (`E9400..E9418`) and `CliToolError` (`ERR_CLI_*`). Undefined conventions are marked **PENDING CONVENTION (R6-VVM-nn)**; the full list is in [`14-versioning-and-compatibility.md`](14-versioning-and-compatibility.md) Section 9.

## Execution flow (JVM-style tiers)

```text
 Source/VBF ──> [Loader] ──> [VBF Verifier] ──> [Interpreter]   (always the first executor)
                  class-loader      │                 ▲
                  role              │ dashed          │ dashed
                                    ▼                 ┆
                                  [JIT] ┄┄┄┄┄┄┄┄┄┄┄┄┄┘
   verifier -> JIT (dashed): verified VBF, hot-candidate hints, profile data
   JIT -> interpreter (dashed): compiled code installed into the interpreter's function dispatch table,
        entered on the next call or by on-stack replacement; a guard failure deoptimizes back to the interpreter
   everything is async: compile queue, install, deopt notifications
```

Components of the flow: loader (class-loader role), verifier, interpreter (always first), JIT (`vetra/platform/vvm/jit`: queue, profile, baseline, optimizing, install, deopt, osr). Details in [doc 5](5-execution-engine-interpreter-and-tiered-jit.md) section 0.

## Table of Contents

1. [Purpose, Scope and Non-Scope](#1-purpose-scope-and-non-scope)
2. [Goals and Design Principles](#2-goals-and-design-principles)
3. [Component Architecture](#3-component-architecture)
4. [The Machine Model](#4-the-machine-model)
5. [Execution Tiers](#5-execution-tiers)
6. [VM Instance Lifecycle](#6-vm-instance-lifecycle)
7. [Execution Classes and Gates](#7-execution-classes-and-gates)
8. [Determinism and Tier Equivalence](#8-determinism-and-tier-equivalence)
9. [Implemented Versus Design Map](#9-implemented-versus-design-map)
10. [Conflicts and Deviations Between Sources](#10-conflicts-and-deviations-between-sources)
11. [Relationship to the Other Engines](#11-relationship-to-the-other-engines)
12. [Cross-Links](#12-cross-links)

---

# 1. Purpose, Scope and Non-Scope

## 1.1 What the VVM is

The VVM is a process-hosted, register-based virtual machine with a tiered execution pipeline:

| Aspect | VVM |
| :--- | :--- |
| Input | a verified `.vmar` image ([`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md)) |
| Instruction set | 32-bit fixed-width words, 256 opcode slots, 133 defined rows in ISA revision 1 ([`3-instruction-set-reference.md`](3-instruction-set-reference.md)) |
| Machine model | untagged 64-bit registers, frames overlapping call windows, one guest arena with a null page ([Section 4](#4-the-machine-model)) |
| Execution | Tier 0 AST evaluator, Tier 1 bytecode machine, Tier 2 copy-and-patch JIT, Tier 3 optimizing JIT, with OSR and deoptimization between them ([`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md)) |
| Memory | one guest address space backed by the `$vmem` model ([`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md)) |
| Concurrency | green fibers, `$routine` scales, channels, `$pl` pipelines, `$tc` lanes ([`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md)) |
| Outside world | `CALL_NATIVE` through a capability-checked native table ([`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md)) |
| Safety | verifier before first execution, traps instead of crashes, capability classes ([`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md)) |

The VVM is *one* of the engines described under `docs/engines`. The interpreter engine document calls itself the "Code Interpreter & JIT Engine"; this documentation set uses the platform name **VVM** for the same machine seen as a product: the thing you ship, version and certify, independent of the compiler that produced the image.

## 1.2 What the VVM is not

| Not part of the VVM | Where it lives |
| :--- | :--- |
| Lexer, parser, semantic analysis, VIR optimizer, bytecode generator | VDK (`vdk/`), compilation engine ([`../engines/compilation-engine.md`](../../engines/compilation-engine.md)) |
| Standard library (`$std::*`), package resolution at run time | VRE (`vre/`) |
| Native ahead-of-time code generation for x86-64, AArch64 and the other targets | compilation engine and `docs/vetra` bootstrap architecture documents |
| Debugger front ends (command line, DAP) beyond the agent interface | VDK; the VVM only exposes the agent interface ([`11-debugging-profiling-and-checkpoint-interfaces.md`](11-debugging-profiling-and-checkpoint-interfaces.md)) |
| Build system (`vetra make`, `registrar.pkg.yml`) | VDK, [`../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) |
| Host operating-system services | host, reached only through the native bridge |

## 1.3 Position in the three-product stack

```text
+--------------------------------------------------------------+
| VDK  compiler, debugger front ends, profiler, packager, ...   |
|  +--------------------------------------------------------+  |
|  | VRE  standard libraries, module path, launcher, config  |  |
|  |  +--------------------------------------------------+  |  |
|  |  | VVM  loader, verifier, interpreter, JIT, memory,  |  |  |
|  |  |      scheduler, native bridge, agent interface    |  |  |
|  |  +--------------------------------------------------+  |  |
|  +--------------------------------------------------------+  |
+--------------------------------------------------------------+
```

A program needs the VVM and whatever the VRE adds to find its libraries; it never needs the VDK. See [`1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) for the full contract between the three layers.

---

# 2. Goals and Design Principles

## 2.1 Goals

| # | Goal | Consequence in the design |
| :-: | :--- | :--- |
| G1 | **Deterministic by construction** (Tier 1) | no ASLR dependence, no wall clock, arena-relative guest addresses; two runs of one image give the same result and the same trace |
| G2 | **Verify, then trust** | nothing unverified is ever executed; the tiers assume verified code and only add guards for speculation |
| G3 | **Traps, not crashes** | every violation (arithmetic, memory, stack, native, fuel) becomes a structured trap with a reason code; the host process never receives a raw signal because of guest code |
| G4 | **Small trusted core** | the integer profile is 55 opcodes; richer profiles are additive and gated by a header mask |
| G5 | **Tiering without semantic drift** | all tiers produce bit-identical observable results ([Section 8](#8-determinism-and-tier-equivalence)) |
| G6 | **Bootstrappable** | the Tier 1 machine is written in the first language level (Vetra-0) and compiled by the primitive compiler; it is an independent execution path for differential testing of the compiler |
| G7 | **Non-blocking contract** | the executing routine never waits for the compiler; the only synchronous steps are bounded gates ([Section 7](#7-execution-classes-and-gates)) |
| G8 | **Capability-bounded** | every native call carries a capability class; the session decides which classes are granted |
| G9 | **Inspectable** | breakpoints, reverse execution, counters and checkpoints are properties of the machine, not bolt-ons |
| G10 | **Portable images** | a `.vmar` is little-endian, deterministic and host-independent; the same bytes run on x86-64 and AArch64 hosts |

## 2.2 Non-goals

| Non-goal | Reason |
| :--- | :--- |
| Binary compatibility with the JVM, CPython or WebAssembly bytecode | different value model (untagged registers, no object header requirement in the integer profile) |
| A garbage collector for everything | Vetra reclaims by ownership first; see Section 4.4 and [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) |
| A global interpreter lock | none exists; interpreter state is per routine |
| Hand-written JIT code from user programs | executable memory is created only by the engine under W^X |
| Raw physical-address access | every pointer is a logical `$vmem` coordinate or a guest address |

## 2.3 Design principles

1. **One source of truth per table.** The opcode table has one machine-readable source (`isa.tbl`) from which the dispatch tree, the disassembler tables and the document tables are generated or checked. The VVM documentation follows that rule: the instruction table in [`3-instruction-set-reference.md`](3-instruction-set-reference.md) is generated from it, not retyped.
2. **Constants are data.** Limits (registers per frame, functions per module, table sizes) are written once in a table in the owning file and referenced everywhere else.
3. **The verifier is the contract.** Anything a loader or a tier needs to assume about an image is a verifier check; there are no implicit assumptions ([`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md)).
4. **Degrade, never abort.** Failures of optional machinery (JIT compile, code cache full, deopt storm) are degrade-level: execution continues in a lower tier. Only a W^X violation is fatal to a session.
5. **Everything observable is replayable.** The results of host natives are loggable, so the machine can be restarted and re-run to an earlier step with identical output.

---

# 3. Component Architecture

## 3.1 Component map

```mermaid
graph TD
    IMG[".vmar image"] --> LD["Loader"]
    LD --> VER["Verifier (13 checks)"]
    VER --> LNK["Linker: function table, constants, globals, natives"]
    LNK --> INIT["Initializer: arena, DATA image, globals, entry frame"]
    INIT --> T1["Tier 1 machine (bytecode dispatch)"]
    T1 -->|counters| TIER["Tier policy"]
    TIER -->|compile request| JIT["JIT workers: Tier 2 / Tier 3"]
    JIT -->|seal + publish| CC["W^X code cache"]
    CC --> EXE["Compiled code"]
    EXE -->|deopt / OSR exit| T1
    T1 --> NB["Native bridge (CALL_NATIVE)"]
    EXE --> NB
    T1 --> MEM["Guest arena / $vmem"]
    EXE --> MEM
    SCH["Scheduler (fibers, lanes)"] --> T1
    AG["Agent interface (debug, profile, checkpoint)"] --> T1
    AG --> EXE
```

## 3.2 Components and responsibilities

| Component | Responsibility | Status | Detail file |
| :--- | :--- | :-: | :--- |
| Loader | parse the container, check structure, produce a module object | IMPLEMENTED (reader, writer, seal) | image format, loading |
| Verifier | 13 ordered checks over the whole module, stop at first failure | IMPLEMENTED (integer profile; `SIGNED` images rejected) | loading |
| Linker | resolve function indices, constants, globals, native descriptors against the host table | IMPLEMENTED (single module); DESIGN (multi-module) | loading |
| Initializer | create the arena, copy DATA, lay out globals, push the entry frame, pass `(argc, argv)` | IMPLEMENTED | loading |
| Tier 0 evaluator | AST/VIR evaluation for REPL and `$cmplreval`-class use | DESIGN (shared VIR evaluator, planned) | execution engine |
| Tier 1 machine | fetch, decode, dispatch of the integer profile, exact traps, counters, safepoint poll, trace hook, replay | IMPLEMENTED (switch-tree dispatch) | execution engine |
| Inline caches and quickening | specialize dynamic sites | DESIGN (P1 profile) | execution engine |
| Tier 2 / Tier 3 JIT | copy-and-patch and sea-of-nodes compilers | DESIGN | execution engine |
| Code cache | W^X region, seal, publish, sweep | DESIGN | execution engine, security |
| Memory manager | arena (implemented); `$vmem` tiers, placement, migration (design) | IMPLEMENTED (bump arena); DESIGN (tiers) | memory |
| Scheduler | green fibers, `$p0/$p1/$p2` lanes, work stealing | DESIGN (single-worker deterministic scheduler planned first) | threading |
| Native bridge | `CALL_NATIVE`, capability classes, pointer translation | IMPLEMENTED (6 natives); DESIGN (open table) | native interface |
| Agent interface | breakpoints, stepping, reverse execution, counters, checkpoints, sampling | IMPLEMENTED (monitor with reverse execution, counters); DESIGN (DAP, TTD native, sampling) | debugging |
| Session | symbol table, limits, history, definition versions, REPL | DESIGN | execution engine |
| Launcher | process entry, argument parsing, exit mapping | IMPLEMENTED (`vmtool run`); PLATFORM (`vvm`) | launcher |

## 3.3 Processes and threads

The VVM runs inside one host process. A VM instance owns exactly one guest arena and one control stack. Several instances may live in one process (REPL sessions, tests), each in its own `task_namespace_id` tenant of the host `$vmem` controller (design, Section 4.4). Instances do not share mutable state unless a channel connects them explicitly.

| Thread role | Count | Purpose |
| :--- | :--- | :--- |
| Mutator carriers | one per logical worker (design); exactly one in the implemented machine | run fibers |
| JIT workers | default `max(1, cores/4)` Tier 3, one Tier 2 (design) | compile in the background |
| System monitor | one (design) | retakes workers blocked in native calls, requests preemption, advances epoch reclamation |
| Agent thread | on demand | services debugger and profiler requests |

---

# 4. The Machine Model

## 4.1 Registers and values

Registers are untagged 64-bit slots. The verifier, not a run-time tag, knows what a register holds: it assigns every register one of the *kinds* `BOT`, `I64`, `F64`, `REF`, `HANDLE`, `UNIT`, `TOP` at every program point. 128-bit values occupy a pair `(vN, vN+1)`; vectors and tensors are *handles* into `$vmem`, never inline.

| Kind | Meaning | Produced by profile |
| :--- | :--- | :-: |
| `I64` | 64-bit integer (also booleans, narrowed integers, guest addresses) | P0 |
| `F64` | IEEE binary64 bits | PF |
| `REF` | managed or guest reference, enumerated in reference bitmaps at safepoints | P1 |
| `HANDLE` | `$vmem` handle, `$handle[T]`, channel, state machine | P2 |
| `UNIT` | no value | P0 (void results) |
| `BOT` | undefined on some path (absorbing) | lattice bottom |
| `TOP` | different kinds on different paths | lattice top |

A function's frame has `nregs` registers (at most 255 without the `USES_WIDE` flag, at most 65535 with it). `v0..v(argc-1)` hold arguments; every call clobbers the registers at and above the call window base.

## 4.2 Frames and the call window

The register stack is one contiguous region at the top of the guest arena; the control stack is an array of 64-byte frame records *outside* the arena. A call writes arguments to consecutive registers from window base `W`; the callee's `v0` *is* the caller's register `W` (zero copy). Results come back in `W..W+nret-1` with `nret` of 0, 1 or 2. Frames never move, so `LEA_REG` yields a valid guest address.

## 4.3 The guest address space

| Region (arena offsets) | Content | Access |
| :--- | :--- | :--- |
| `[0, rodata)` | DATA image: string literals, jump tables, binary constants | read-only, stores trap |
| globals | one 16-byte-aligned entry per `GLOBALS` row | read/write |
| heap | bump allocator behind the `mmap` native | read/write |
| register stack | frames, at the top of the arena | read/write |

A guest address is `arena offset + 0x1000`. Every access is checked with one unsigned compare, which also rejects the null page. Default sizes of the implemented machine: 128 MiB arena containing a 32 MiB register stack; the guest never sees a host pointer. At the native boundary the bridge translates `host = arena_base + offset` after the range check.

## 4.4 Memory management policy (what the documents say)

The documents state a **hybrid** policy, not a pure manual one:

| Layer | Policy | Status |
| :--- | :--- | :-: |
| Owned values (`$own`, `$move`, borrows) | reclaimed deterministically at scope end by compile-time ownership; the borrow checker proves no use after free | DESIGN (compile time); the VM only re-checks `$move` discipline in the verifier (IMPLEMENTED, check `ownmove`) |
| `$shared` cyclic graphs | a precise generational collector (`$gc`) scans only designated `$shared` arenas using exact stack maps; compaction through `$dfrag` | DESIGN |
| Regions / arenas | `$vmem` arenas with tier placement | DESIGN; the implemented machine has one bump arena and no free |

The owner-level summary "Vetra is manual/arena based" is accurate for the implemented machine and for the dominant case (more than 90 percent of frees are ownership frees per `memory-safety.md` Section 7.1); the existence of an opt-in collector for `$shared` data is stated in the same document and is therefore repeated here rather than omitted. See Section 10 and [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md).

## 4.5 Calling convention summary

| Item | Rule |
| :--- | :--- |
| Direct call | `CALL_DIRECT f` with an extension word `{W, nret, flags=0}`; function index is the definition order |
| Native call | `CALL_NATIVE` uses the same window for arguments and result |
| Return | `RET A, B` moves `vA` to the callee `v0`, `vB` to `v1`, pops the frame; returning from the entry frame halts with the low 8 bits of `vA` |
| Preserved values | live values must be below `W`; the verifier enforces that registers at and above `W` are `BOT` after a call except the results |
| Depth limit | `--max-frames` (default 1,000,000) and the register stack size end in the stack trap |

---

# 5. Execution Tiers

## 5.1 Tier table

| Tier | Name | Mechanism | Cost per simple op | Entered when | Status |
| :-: | :--- | :--- | :--- | :--- | :-: |
| 0 | AST / VIR evaluator | tree walk, zero compile latency | n/a | `heat = 0`, REPL single steps | DESIGN |
| 1 | Bytecode machine | register VM; direct-threaded or tail-call dispatch target `3-5` cycles; implemented dispatch is a balanced `$if` tree over the opcode byte | see Section 5.3 | `heat > 10` | IMPLEMENTED (integer profile) |
| 2 | Baseline JIT | copy-and-patch stencils per opcode, `< 0.1 ms` per function | `1.5x`-`4x` over Tier 1 | `heat >= 1000` | DESIGN |
| 3 | Optimizing JIT | sea-of-nodes SSA, inlining, escape analysis, vectorization, `1-10 ms` per function in the background | JIT code within `1.5x` of AOT `-O2` on numeric kernels (target) | `heat >= 10000` or hot loop | DESIGN |

`heat = invocations + 8 * back_edges`. The thresholds are the `__vm_tierup__` keys `$t1_to_t2` (default `1000`) and `$t2_to_t3_osr` (default `10000`); the Tier 0 to Tier 1 promotion is a fixed engine constant (`heat > 10`). The compiler document uses different numbers (`2 / 1000 / 100000`); the plan carries them as a named preset (Section 10, [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) Section 6).

## 5.2 Tier movements

| Movement | Trigger | Mechanism |
| :--- | :--- | :--- |
| Up (whole function) | `heat` crosses a threshold | asynchronous compile, atomic swap of the function's entry-point cell |
| Up (loop) | back-edge counter crosses a threshold inside a running loop | OSR at the next `OSR_ENTRY` back-edge safepoint |
| Down | guard failure, debugger attach, redefinition | deoptimization: rebuild Tier 1 frames from scope descriptors and resume at the failing instruction |
| Pin | `:tier fn N`, `Session::pin_tier` | disables automatic tier-up for that function |

## 5.3 Implemented performance

Measured on the development host with the implemented machine (a switch-tree interpreter written in Vetra-0 and compiled by the primitive compiler, whose code generator is a template compiler without optimization), median of three runs:

| Program | Native ms | Machine ms | Machine / native |
| :--- | --: | --: | --: |
| collatz (longest chain below 100,000) | 293 | 9754 | 33x |
| fib(30) | 20 | 1822 | 91x |
| ten million loop iterations | 49 | 5385 | 110x |
| sieve below 2,000,000 | 46 | 5410 | 118x |

These numbers are the baseline of the *implemented* machine, not the design targets of Section 5.1. The design targets (Tier 1 under `5` cycles per simple bytecode, JIT within `1.5x` of AOT) require the backend features listed in the plan (jump-table `$switch`, replicated-tail dispatch, pinned registers).

---

# 6. VM Instance Lifecycle

## 6.1 States

| State | Entered by | Left by | Observable |
| :--- | :--- | :--- | :--- |
| `created` | `Session::new` or launcher start | image bytes supplied | no code |
| `loaded` | container reader accepted the structure | verifier start | module object, no execution |
| `verified` | all 13 checks passed | initialization | cached by content hash (design) |
| `initialized` | arena, DATA, globals, entry frame ready | first instruction | registers hold `(argc, argv)` when the entry takes them |
| `running` | dispatch started | exit, trap, pause | counters, trace |
| `paused` | pending word set by a monitor, a safepoint poll or fuel exhaustion | resume | `RS_PAUSED`; machine stays resumable |
| `trapped` | trap raised | session close | trap record with reason, function, pc, step |
| `exited` | entry frame returned or `exit` native called | none | exit status (0..255) |

Verification failure leaves the instance in `loaded` with a rejection payload; nothing runs.

## 6.2 Session API shape (design)

The embedding interface of the interpreter document (Section 24) is the programmatic form of the lifecycle. Pure-Vetra view:

```vetra
$fn:"run_image_checked"(&mut Session s, str path) -> $handle[Result[ModuleId, InterpError]] {
    $var: $handle[Result[ModuleId, InterpError]] h <- s.load_module(path);
    $ret h;
}

$async $fn:"exit_status_of"(&mut Session s, str fn_path) -> Result[i64, InterpError] {
    $var: $handle[Result[Value, InterpError]] h <- s.call(fn_path, $list:new());
    $match await h {
        Result::Ok(v)  => { $ret Result::Ok(v.as_i64()); }
        Result::Err(e) => { $ret Result::Err(e); }
    }
}
```

`Session`, `SessionConfig`, `SandboxLimits`, `Value` and `InterpError` are defined by [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 24; the VVM does not redefine them.

## 6.3 Process exit status of an image

The exit status of a program is the low 8 bits of the entry function's result (a void entry exits 0). After a trap the status is 1. The implemented tool additionally reports 65 for a verifier rejection, 66 for an unreadable file and 67 for a failure to load (see [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md)).

---

# 7. Execution Classes and Gates

Every operation of the VVM is classified as in the other engines:

| Class | Meaning | VVM operations |
| :--- | :--- | :--- |
| `COMPUTE` | pure, bounded, no waiting | dispatch of bytecode inside one fiber between safepoints, `tier_of`, `stats`, disassembly |
| `ASYNC` | returns a handle or completes through `$intr`; never blocks the worker | load, verify, evaluate, tier-up requests, JIT compilation, code sweeping, checkpointing, image I/O |
| `SYNC-GATE` | bounded, allocation-free, I/O-free atomic commit | listed below |

## 7.1 The gate inventory of the VVM

| Gate | What commits | Bound |
| :--- | :--- | :--- |
| Seal | `RW -> RX` flip and instruction-cache coherence of one blob | `<= seal_blob_max` (default `64 KiB`, PENDING in the interpreter document) |
| Entry publish | one 8-byte atomic store of the function entry cell | O(1) |
| Trap top half / OSR or deopt commit | acknowledge and commit one frame | O(`max_frame_regs`) |
| `__pipeline__` slot commit | one 16-byte compare-and-swap | O(1) |
| Secret-frame zeroization | constant-time wipe of a popped frame | `<= max_secret_frame_bytes` (default `4096`) |
| `$vmem` mapping commit | one page-table update | `<= gate_pin_pages_max` pages (default `512`) |

On Linux x86-64 the plan chooses a `memfd` dual mapping so that the seal gate contains no page flip at all (rule IB-02 of the interpreter document).

## 7.2 Safepoints

A safepoint is a point where the machine may stop, inspect or replace state: every function entry (`SAFEPOINT`), every loop head (`OSR_ENTRY`), every call and every back edge. At each safepoint the machine polls one pending word; the implemented machine counts the poll and, when `cpu.pending` is set, ends the run loop with `RS_PAUSED`. The design adds fuel: one quantum is about 1 ms of work; reaching zero enters a slow path that checks the wall-clock budget, the step budget and the rate limiter, and never blocks the worker.

| Pending bit (design) | Meaning |
| :--- | :--- |
| `TIER_REQ`, `OSR_REQ` | a compile finished or a loop is hot |
| `DEOPT` | a guard failed or code was invalidated |
| `GC` | collector handshake |
| `DBG_STOP`, `STEP` | debugger request |
| `TIMEOUT`, `CANCEL` | budget or cancellation |
| `TRAP` | trap top half recorded, bottom half pending |
| `TABLE_SWAP` | translation table epoch flip |

---

# 8. Determinism and Tier Equivalence

## 8.1 Contract

| Property | Guarantee |
| :--- | :--- |
| Semantic equivalence | all tiers produce bit-identical observable results, including floating-point rounding and `NaN` payload propagation under the active `float_mode`; integer overflow behaviour per profile |
| Tier timing | not deterministic, except under `deterministic_tiering` (tier-up by invocation count only, compile awaited synchronously) used in tests |
| Reproducibility of Tier 1 | identical image, arguments and native results give identical traces: addresses are arena-relative, no wall clock enters the machine |
| Image reproducibility | building the same input twice gives byte-identical `.vmar`: no clock, path or host data |

## 8.2 What differs from a natively compiled program

The implemented machine documents these unavoidable differences from a native build of the same source:

| Difference | Detail |
| :--- | :--- |
| Addresses | guest addresses, not host addresses; programs that print or compare pointers differ (22 corpus snippets are excluded from comparison for this reason) |
| Wild pointers | trap with `memory` or `native` instead of crashing |
| `mmap` | returns page-aligned blocks of the guest arena |
| Speed | `33x`-`118x` slower than native on the measured programs |

## 8.3 Differential execution

Because Tier 1 is deterministic and independent of the native code generator, the VVM doubles as a test oracle: a program run on the machine must give the same exit status as the natively compiled program, and the bytecode compiler reuses the bootstrap front end so that programs are accepted and rejected exactly as the primitive compiler does. See [`13-conformance-and-testing.md`](13-conformance-and-testing.md).

---

# 9. Implemented Versus Design Map

## 9.1 Implemented in `vetra/platform/vvm/interpreter` (Track A)

| Item | Detail |
| :--- | :--- |
| Instruction table | `spec/isa.tbl`, 133 rows; generated dispatch tree and tables; document drift test |
| Container | writer, reader and seal in Vetra, plus an independent awk assembler; both must agree byte for byte |
| Verifier | 13 checks, 149 reject cases compared exactly against `verifier_messages.tbl` |
| Machine | integer profile (55 opcodes: 54 handlers plus the `WIDE` prefix handled by fetch), exact traps, per-function counters, safepoint hook, step hook, replay support, `--trace` |
| Bytecode compiler | Vetra-0 to bytecode, reusing the bootstrap front end |
| Assembler / disassembler | `.vasm` text form, `vmtool dis` |
| Debugger | monitor with breakpoints, watch, stepping and reverse execution |
| Tool | `vmtool compile|exec|run|verify|dis|debug|canon|rehash|sha256|crc32c|fuzz` |
| Tests | layers `tables machine arithmetic verifier container fuzz determinism selfcheck differential random_programs bytecode_compiler debugger` |
| Symbol budget | about 3,100 of 32,768 live symbols for the combined unit |

## 9.2 Not built (design)

| Item | Owner document |
| :--- | :--- |
| Profiles P1 (objects, closures, defer/panic, checked arithmetic, switch table), PF (floating point), P2 (state machines, `$tc`, channels, pipelines, `$vmem` ops, vectors, atomics) | interpreter engine Section 19 |
| Tier 0, Tier 2, Tier 3, OSR transfer, deoptimization, inline caches, quickening | interpreter engine Sections 4, 5, 21, 22 |
| Code cache, W^X management | interpreter engine Sections 6, 22.7 |
| Sessions, REPL, `$inptreval`, `$inptrexec`, `$probe` | interpreter engine Sections 2, 23 |
| Fibers, scheduler, `$tc`, channels | interpreter engine Section 14, execution engine |
| `$vmem` tiers, relocation, ECC, checkpoint | memory-safety |
| Signed images (`SIG` section) | image format |

## 9.3 Capability ladder

The plans define three tracks. Track A needs only the first language level; Tracks B and C need language features (aggregates, function pointers, `$switch`, sum types, modules, floats) and the x86-64 backend.

| Track | Content | Depends on |
| :-: | :--- | :--- |
| A | integer-profile machine, verifier, container, bytecode compiler, VM debugger | the existing Stage 0 / Stage 1 compiler only; **built** |
| B | the same engines in the richer dialect: P1, PF, sessions, REPL, bytecode generator from the full front end | compiler rungs L1 to L3 and later |
| C | JIT tiers, native debugger, native time travel | x86-64 backend with dispatch-loop tail duplication, pinned registers, encoder as a library |

---

# 10. Conflicts and Deviations Between Sources

The VVM set follows the implemented slice where it exists, then the engine documents. Differences found while writing it:

| # | Topic | Engine document / owner statement | Implemented slice | VVM set uses |
| :-: | :--- | :--- | :--- | :--- |
| 1 | Reclamation policy | owner: manual/arena based; `memory-safety.md`: ownership first plus precise generational `$gc` for `$shared` | one bump arena, no collector | hybrid policy as the document states it (Section 4.4) |
| 2 | Registers per frame | `v0..v255`, `v255` scratch | at most 255 registers without `WIDE` (no `v255`); the last register is scratch only in `WIDE` functions | implemented rule |
| 3 | Frames and stack | heap segments of `64 KiB`, chained; limit `1,000,000` frames or `256 MiB` | one contiguous register stack, default `32 MiB` in a `128 MiB` arena, `--max-frames` `1,000,000` | implemented rule; segments are DESIGN |
| 4 | Kind lattice | `BOT` below concrete kinds | `BOT` absorbs (a register defined on one path only is `BOT`, not readable) | implemented rule (the document's order is unsound) |
| 5 | Constant pool | variable pool entries | fixed 16-byte records | implemented rule |
| 6 | `content_sha256` | defined by the container section | SHA-256 over header bytes `0..15`, `96..111` and then every section except `SIG` | implemented rule |
| 7 | Trap reasons | `ERR_INTERP_TRAP` with reasons; plan lists ten | eleven (adds `fuel`) | implemented rule |
| 8 | P0 opcode count | plan: about 62 `P0` rows | 55 integer-profile rows (54 handlers plus `WIDE`) | implemented count |
| 9 | Tier thresholds | interpreter `10 / 1000 / 10000`; compiler `2 / 1000 / 100000` | counters only, no tiering | interpreter numbers, compiler numbers as preset |
| 10 | Trap exit status | `vetra run` family: `$vmem`/ECC trap exits `5` | trap exits `1` with `vetra: runtime trap (<reason>)` | both; mapping in the launcher file (PENDING R6-VVM-09) |
| 11 | Engine selection flag | the plan uses `vetra run --engine=vm`; `docs/cli` defines no `--engine` | `vmtool exec` | PENDING R6-VVM-01 |
| 12 | `vetra exec` input | prebuilt native binary only | `vmtool exec` compiles and runs source | `vvm` launcher defined separately |

Every row is repeated where it matters in the owning file.

---

# 11. Relationship to the Other Engines

| Engine | Relationship |
| :--- | :--- |
| Compilation engine | produces `.vmar` through the bytecode generator; shares the front end and VIR with the VVM Tier 0 and Tier 3; Tier 3 reuses the compiler back end for instruction selection and register allocation ([`../engines/compilation-engine.md`](../../engines/compilation-engine.md)) |
| Execution engine | provides workers, `$tc`, interrupts and the hardware binding the VVM scheduler runs on ([`../engines/execution-engine.md`](../../engines/execution-engine.md)) |
| Memory engine (`$vmem`) | provides logical addresses, tiers and relocation tables ([`../engines/memory-safety.md`](../../engines/memory-safety.md)) |
| Debug engine | attaches through the agent interface; forces Tier 1 for affected functions ([`../engines/debug-engine.md`](../../engines/debug-engine.md)) |
| Translational engine | `$translate` snippets compile into native libraries called through the bridge ([`../engines/translational-engine.md`](../../engines/translational-engine.md)) |
| Security engine | constant-time rules, enclaves and sandboxes outside the VM ([`../engines/security-and-cryptography.md`](../../engines/security-and-cryptography.md)) |
| Process and hardware control | process lifecycle, timers, interrupts ([`../engines/process-and-hardware-control.md`](../../engines/process-and-hardware-control.md)) |

---

# 12. Cross-Links

[`0-index.md`](../0-index.md) · [`1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) · [`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) · [`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md) · [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) · [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md) · [`11-debugging-profiling-and-checkpoint-interfaces.md`](11-debugging-profiling-and-checkpoint-interfaces.md) · [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md) · [`13-conformance-and-testing.md`](13-conformance-and-testing.md) · [`14-versioning-and-compatibility.md`](14-versioning-and-compatibility.md) · [`15-jvm-comparison.md`](15-jvm-comparison.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

The VVM is also the host of **software-level unified memory** (one `$vmem` plane over host, device, pinned and compressed tiers, doc 31) and **unified CPU/GPU compute** (decision layer `__vetragot__` plus mechanism `__pipeline__`, docs 32 and 33), all asynchronous.

Set: [`30`](30-unified-compute-and-memory-backend-targets.md) targets · [`31`](31-unified-compute-and-memory-model.md) memory · [`32`](32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](34-unified-compute-and-memory-worked-example.md) example · [`35`](35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.


---

# 13. Compression Engine in the Component Map (add-only, 2026-11-20)

| Component | Responsibility | Status | Detail file |
| :--- | :--- | :-: | :--- |
| Compression engine (`platform/vvm/compression`) | frame and codec catalog, stores (ranked alphabet, lanes, succinct, columnar), selection by dtype and container, quantized model data and the neural codec, `$vmem` levels, views, async transitions, compressed-memory safety; absorbs the built `engines/vmem_succinct_store` | DESIGN (specified; the absorbed parts are BUILT as a subset) | [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) to [`24-compression-gap-list.md`](24-compression-gap-list.md) |

Parts: `errors`, `codecs`, `registry`, `hybrid_store`, `succinct_store`, `columnar_store`, `llm_weights`, `neural_codec`, `text_code`, `vmem_tiers`, `views`, `safety`, `async_io`. The user-level library on top is `std/core/compress`; the layering rule is that the engine imports nothing from `std/`.
